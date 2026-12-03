/**
 * Sarang Semut Webapp — Worker Freebuff Sites.
 *
 * Tugas:
 *  1. Menyajikan build Flutter web (`build/web`) sebagai aset statis, termasuk
 *     teater 3D same-origin di `/theater/`.
 *  2. Meneruskan panggilan API (`/v1`, `/api` non-teater, `/web`, `/scentmod`,
 *     `/scent`, `/alkaff`, `/websocket`) ke backend Sarang Semut/Odoo.
 *  3. Menyediakan endpoint teater live (`/control/*`, `/api/gift-queue`,
 *     `/api/coin-drive`, `/api/health` teater) secara in-memory di Worker,
 *     sehingga tidak memerlukan backend Node teater terpisah. State bersifat
 *     per-isolate (cukup untuk demo/smoke test; produksi sebaiknya D1).
 */
const DEFAULT_API_ORIGIN = 'https://namlah.lokal.or.id';

function isDemoMode(env) {
  return env?.DEMO_MODE === 'true' ||
    env?.SARANG_DEMO_MODE === 'true' ||
    env?.MOCK_V1_ENABLED === 'true';
}

const PROXY_PATHS = ['/v1', '/web', '/scentmod', '/scent', '/alkaff', '/websocket', '/.well-known'];

function isProxyPath(pathname) {
  return PROXY_PATHS.some((prefix) => pathname === prefix || pathname.startsWith(`${prefix}/`));
}

// ---------- In-memory theater live state (no separate Node backend) ----------
const THEATER_STATE = {
  channels: new Map(),
};
function getChannel(name) {
  name = name || 'live';
  if (!THEATER_STATE.channels.has(name)) {
    THEATER_STATE.channels.set(name, { commands: [], cursor: 0, state: { updatedAt: Date.now() } });
  }
  return THEATER_STATE.channels.get(name);
}
const giftQueues = new Map();
function getQueue(name) {
  name = name || 'live';
  if (!giftQueues.has(name)) giftQueues.set(name, []);
  return giftQueues.get(name);
}
const coinDrives = new Map();
function getCoinDrive(name) {
  name = name || 'live';
  if (!coinDrives.has(name)) coinDrives.set(name, { coins: 0, prompts: 0, updatedAt: Date.now() });
  return coinDrives.get(name);
}
const liveEventFeeds = new Map();
function getLiveFeed(name) {
  name = name || 'live';
  if (!liveEventFeeds.has(name)) liveEventFeeds.set(name, { items: [], cursor: 0 });
  return liveEventFeeds.get(name);
}
let liveEventSeq = 0;
function applyTheaterState(ch, body) {
  const incoming = body.state ?? body;
  const { channel: _c, state: _s, ...fields } = incoming;
  ch.state = { ...fields, updatedAt: Date.now() };
}

function json(status, body) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { 'content-type': 'application/json; charset=utf-8' },
  });
}

async function readBody(req) {
  try { return await req.json(); } catch { return {}; }
}

function rewriteSetCookie(headers) {
  const cookies = typeof headers.getSetCookie === 'function' ? headers.getSetCookie() : [];
  if (!cookies.length) return;
  headers.delete('set-cookie');
  for (const raw of cookies) {
    const kept = raw.split(';').map((p) => p.trim()).filter((p) => p && !/^domain=/i.test(p));
    headers.append('set-cookie', kept.join('; '));
  }
}

// ---------- Theater endpoint handler (returns Response or null) ----------
async function handleTheater(req, url) {
  const path = url.pathname;
  const method = req.method;

  // health
  if (path === '/api/health' && method === 'GET') {
    return json(200, { ok: true, service: 'sarang-theater', brand: 'lokal', products: 0, themes: 0, uptimeMs: 0, live: { enabled: false, connected: false } });
  }

  // control POST (push command)
  if (path === '/control' && method === 'POST') {
    const body = await readBody(req);
    const ch = getChannel(body.channel ?? 'live');
    const cmd = { id: ++ch.cursor, command: body.command ?? 'chat', payload: body.payload ?? {}, source: body.source ?? 'sarang', ts: Date.now() };
    ch.commands.push(cmd);
    return json(200, { ok: true, command: cmd });
  }
  // control GET (poll)
  if (path === '/control' && method === 'GET') {
    const ch = getChannel(url.searchParams.get('channel') ?? 'live');
    const since = Number(url.searchParams.get('since') ?? 0);
    const commands = ch.commands.filter((c) => c.id > since);
    return json(200, { commands, cursor: commands.length ? commands[commands.length - 1].id : since });
  }
  // control/state POST
  if (path === '/control/state' && method === 'POST') {
    const body = await readBody(req);
    const ch = getChannel(body.channel ?? 'live');
    applyTheaterState(ch, body);
    return json(200, { ok: true });
  }
  // control/state GET
  if (path === '/control/state' && method === 'GET') {
    const ch = getChannel(url.searchParams.get('channel') ?? 'live');
    return json(200, ch.state);
  }
  // gift-queue GET
  if (path === '/api/gift-queue' && method === 'GET') {
    const name = url.searchParams.get('channel') ?? 'live';
    return json(200, { ok: true, channel: name, items: getQueue(name) });
  }
  // gift-queue POST (enqueue)
  if (path === '/api/gift-queue' && method === 'POST') {
    const body = await readBody(req);
    const name = body.channel ?? 'live';
    const q = getQueue(name);
    const item = { id: q.length + 1, username: body.username ?? 'viewer_demo', nickname: body.nickname ?? '', avatar: body.avatar ?? '', giftName: body.giftName ?? 'Simulasi', diamonds: body.diamonds ?? 1, tier: body.tier ?? 1, served: false, ts: Date.now() };
    q.push(item);
    const ch = getChannel(name);
    ch.commands.push({ id: ++ch.cursor, command: 'gift', payload: { tier: item.tier, username: item.username, nickname: item.nickname, avatar: item.avatar, giftName: item.giftName, diamonds: item.diamonds, queueId: item.id }, source: 'sarang', ts: Date.now() });
    // coin drive
    const cd = getCoinDrive(name);
    cd.coins += (item.diamonds || 1);
    cd.updatedAt = Date.now();
    return json(200, { ok: true, item });
  }
  // gift-queue/serve POST
  if (path === '/api/gift-queue/serve' && method === 'POST') {
    const body = await readBody(req);
    const name = body.channel ?? 'live';
    const q = getQueue(name);
    const idx = q.findIndex((it) => it.id === Number(body.id));
    if (idx === -1) return json(404, { error: 'Antrian tidak ditemukan' });
    const served = { ...q[idx], served: true };
    q.splice(idx, 1);
    const ch = getChannel(name);
    ch.commands.push({ id: ++ch.cursor, command: 'serveGift', payload: { id: served.id, tier: served.tier, username: served.username }, source: 'sarang', ts: Date.now() });
    return json(200, { ok: true, served });
  }
  // coin-drive state GET
  if (path === '/api/coin-drive/state' && method === 'GET') {
    const name = url.searchParams.get('channel') ?? 'live';
    return json(200, { ok: true, ...getCoinDrive(name) });
  }
  // control/state under /api (compat with clients using apiBase)
  if (path === '/api/control/state' && method === 'POST') {
    const body = await readBody(req);
    const ch = getChannel(body.channel ?? 'live');
    applyTheaterState(ch, body);
    return json(200, { ok: true });
  }
  if (path === '/api/control/state' && method === 'GET') {
    const ch = getChannel(url.searchParams.get('channel') ?? 'live');
    return json(200, ch.state);
  }
  // live-events (console polling) — mock TikTok live feed
  if (path === '/api/live-events' && method === 'GET') {
    const name = url.searchParams.get('channel') ?? 'live';
    const feed = getLiveFeed(name);
    const since = Number(url.searchParams.get('since') ?? 0);
    const items = feed.items.filter((e) => e.seq > since);
    return json(200, { ok: true, channel: name, items, cursor: items.length ? items[items.length - 1].seq : since });
  }
  // mock TikTok live simulation
  if (path === '/api/live/simulate' && method === 'POST') {
    const body = await readBody(req);
    const name = body.channel ?? 'live';
    const count = Math.max(1, Math.min(10, Number(body.count ?? 5)));
    const ch = getChannel(name);
    const feed = getLiveFeed(name);
    const q = getQueue(name);
    const comments = ['kopi dingin', 'marbella', '2', 'QUOTE COFFEE', '1', 'parfum rose', 'EDP', 'QUOTE MARBELLA'];
    const users = ['viewer_demo', 'sari_live', 'budi_99', 'nina_parfum', 'raka_kopi'];
    const generated = [];
    for (let i = 0; i < count; i++) {
      const roll = Math.random();
      let event;
      if (roll < 0.55) {
        const username = users[Math.floor(Math.random() * users.length)];
        const comment = comments[Math.floor(Math.random() * comments.length)];
        event = { seq: ++liveEventSeq, type: 'comment', subject: username, data: { comment, avatar: '' }, ts: Date.now() };
        ch.commands.push({ id: ++ch.cursor, command: 'chat', payload: { username, comment, avatar: '' }, source: 'tiktok-mock', ts: Date.now() });
      } else if (roll < 0.8) {
        const username = users[Math.floor(Math.random() * users.length)];
        const giftName = ['Rose', 'Coffee', 'Diamond'][Math.floor(Math.random() * 3)];
        const diamonds = [1, 5, 10][Math.floor(Math.random() * 3)];
        const item = { id: q.length + 1, username, nickname: username, avatar: '', giftName, diamonds, tier: diamonds >= 10 ? 3 : diamonds >= 5 ? 2 : 1, served: false, ts: Date.now() };
        q.push(item);
        event = { seq: ++liveEventSeq, type: 'gift', subject: username, data: { giftName, diamonds, tier: item.tier }, ts: Date.now() };
        ch.commands.push({ id: ++ch.cursor, command: 'gift', payload: { tier: item.tier, username, nickname: username, avatar: '', giftName, diamonds, queueId: item.id }, source: 'tiktok-mock', ts: Date.now() });
        const cd = getCoinDrive(name);
        cd.coins += diamonds;
        cd.updatedAt = Date.now();
      } else {
        const username = users[Math.floor(Math.random() * users.length)];
        event = { seq: ++liveEventSeq, type: 'join', subject: username, data: { message: 'bergabung ke LIVE' }, ts: Date.now() };
        ch.commands.push({ id: ++ch.cursor, command: 'chat', payload: { username, comment: 'halo semua', avatar: '' }, source: 'tiktok-mock', ts: Date.now() });
      }
      feed.items.push(event);
      generated.push(event);
    }
    return json(200, { ok: true, channel: name, count: generated.length, items: generated });
  }
  // live status (console) — connector not available in Worker
  if (path === '/api/live/status' && method === 'GET') {
    return json(200, { ok: true, supported: false, live: { enabled: false, connected: false, reason: 'Connector TikTok tidak aktif di Worker; mode simulasi konsol.' } });
  }
  // capabilities (optional)
  if (path === '/api/capabilities' && method === 'GET') {
    return json(200, { ok: true, theater: true });
  }
  return null;
}

// ---------- Demo/mock fallback for /v1 when backend is unavailable ----------
const MOCK_THEATERS = [{ name: 'Teater Parfum', slug: 'teater-parfum', actions: ['start', 'stop', 'ack'] }];
const MOCK_PRODUCTS = [
  { id: 1, name: 'Parfum Kopi Dingin', code: 'PK-01', price: 150000, currency: 'IDR', category: 'Kopi', description: 'Aroma kopi dingin dengan nuansa karamel.', active: true },
  { id: 2, name: 'Marbella Rose', code: 'MR-02', price: 220000, currency: 'IDR', category: 'Floral', description: 'Rose elegan untuk malam hari.', active: true },
];
const MOCK_SCENES = [{ id: 'scene-1', name: 'Adegan 1' }];

async function handleMockV1(request, url) {
  const path = url.pathname;
  const method = request.method;
  if (path === '/v1/auth/token' && method === 'POST') {
    return json(200, {
      token: 'mock-token',
      refresh_token: 'mock-refresh',
      expires_at: new Date(Date.now() + 3600000).toISOString(),
      worker: { id: 'w1', name: 'Tester', code: 'T1' },
      colony: { id: 'c1', code: 'COL', name: 'Koloni', status: 'active', timezone: 'Asia/Jakarta' },
      roles: ['member', 'steward', 'admin'],
    });
  }
  if (path === '/v1/auth/refresh' && method === 'POST') {
    return json(200, {
      token: 'mock-token',
      refresh_token: 'mock-refresh',
      expires_at: new Date(Date.now() + 3600000).toISOString(),
      worker: { id: 'w1', name: 'Tester', code: 'T1' },
      colony: { id: 'c1', code: 'COL', name: 'Koloni', status: 'active', timezone: 'Asia/Jakarta' },
      roles: ['member', 'steward', 'admin'],
    });
  }
  if (path === '/v1/auth/revoke' && method === 'POST') return json(200, { ok: true });
  if (path === '/v1/workers/me' && method === 'GET') return json(200, { id: 'w1', name: 'Tester', code: 'T1' });
  if (path === '/v1/colony' && method === 'GET') return json(200, { id: 'c1', code: 'COL', name: 'Koloni', status: 'active', timezone: 'Asia/Jakarta' });
  if (path === '/v1/missions' && method === 'GET') {
    return json(200, { items: [{ id: 'm1', title: 'Misi Demo', state: 'assigned', version: 1, proof_required: false, template: 'demo', colony: 'COL', description: 'Data demo', due: null, assigned_to: 'Tester', confirmer: null, updated_at: new Date().toISOString() }], next_cursor: null });
  }
  if (path === '/v1/resources' && method === 'GET') {
    return json(200, { items: [{ id: 'r1', kind: 'tool', name: 'Sumber Daya Demo', active: true, version: 1 }] });
  }
  if (path === '/v1/events' && method === 'GET') return json(200, { items: [], next_cursor: 0 });
  if (path === '/v1/products' && method === 'GET') return json(200, MOCK_PRODUCTS);
  const mProduct = path.match(/^\/v1\/products\/(\d+)$/);
  if (mProduct && method === 'GET') {
    const p = MOCK_PRODUCTS.find((x) => x.id === Number(mProduct[1]));
    if (!p) return json(404, { code: 'not_found', detail: 'not found' });
    return json(200, p);
  }
  if (path === '/v1/theaters' && method === 'GET') return json(200, MOCK_THEATERS);
  const mDetail = path.match(/^\/v1\/theaters\/([^/]+)$/);
  if (mDetail && method === 'GET') return json(200, { name: 'Teater Parfum', slug: mDetail[1], actions: ['start', 'stop', 'ack'] });
  const mScenes = path.match(/^\/v1\/theaters\/([^/]+)\/scenes$/);
  if (mScenes && method === 'GET') return json(200, MOCK_SCENES);
  const mLive = path.match(/^\/v1\/theaters\/([^/]+)\/live$/);
  if (mLive && method === 'POST') {
    const body = await readBody(request);
    return json(200, { name: 'Teater Parfum', slug: mLive[1], lastAction: body.action });
  }
  return null;
}

export default {
  async fetch(request, env) {
    const url = new URL(request.url);

    if (request.method === 'OPTIONS') {
      return new Response(null, { status: 204, headers: { 'access-control-allow-origin': '*', 'access-control-allow-methods': 'GET,POST,OPTIONS', 'access-control-allow-headers': 'content-type' } });
    }

    if (url.pathname === '/favicon.ico' || url.pathname === '/favicon.svg') {
      return new Response(null, { status: 204 });
    }

  if (url.pathname === '/healthz') {
      return new Response(JSON.stringify({ ok: true, proxy: env.SARANG_API_ORIGIN || DEFAULT_API_ORIGIN }), {
        headers: { 'content-type': 'application/json; charset=utf-8' },
      });
    }

    const isV1 = url.pathname === '/v1' || url.pathname.startsWith('/v1/');
    const authHeader = request.headers.get('authorization') || '';
    if (isV1 && authHeader.includes('mock-token') && isDemoMode(env)) {
      const mockRes = await handleMockV1(request, url);
      if (mockRes) return mockRes;
    }

    // Theater live endpoints (handled in Worker, no separate Node backend)
    const theaterRes = await handleTheater(request, url);
    if (theaterRes) return theaterRes;

    if (!isProxyPath(url.pathname)) {
      return env.ASSETS.fetch(request);
    }

    const origin = (env.SARANG_API_ORIGIN || DEFAULT_API_ORIGIN).replace(/\/+$/, '');
    let target;
    try {
      target = new URL(url.pathname + url.search, `${origin}/`);
    } catch (error) {
      return new Response(JSON.stringify({ ok: false, error: `SARANG_API_ORIGIN tidak valid: ${error}` }), {
        status: 500,
        headers: { 'content-type': 'application/problem+json' },
      });
    }

    const headers = new Headers(request.headers);
    headers.delete('host');

    const init = { method: request.method, headers, redirect: 'manual' };
    if (request.method !== 'GET' && request.method !== 'HEAD') {
      init.body = request.body;
      init.duplex = 'half';
    }

    const isAuthEndpoint = url.pathname === '/v1/auth/token' || url.pathname === '/v1/auth/refresh';
    let upstream;
    let useMockFallback = false;
    try {
      upstream = await fetch(target, init);
      if (isAuthEndpoint && upstream.status >= 500 && isDemoMode(env)) useMockFallback = true;
    } catch (error) {
      if (isAuthEndpoint && isDemoMode(env)) useMockFallback = true;
      else {
        return new Response(
          JSON.stringify({ ok: false, code: 'upstream_unreachable', detail: `${error}` }),
          { status: 502, headers: { 'content-type': 'application/problem+json' } },
        );
      }
    }
    if (useMockFallback) {
      const mockRes = await handleMockV1(request, url);
      if (mockRes) return mockRes;
    }

    const responseHeaders = new Headers(upstream.headers);
    responseHeaders.delete('content-encoding');
    responseHeaders.delete('content-length');
    responseHeaders.delete('transfer-encoding');
    responseHeaders.delete('connection');
    rewriteSetCookie(responseHeaders);

    const location = responseHeaders.get('location');
    if (location) {
      try {
        const resolved = new URL(location, target);
        if (resolved.origin === new URL(origin).origin) {
          responseHeaders.set('location', `${url.origin}${resolved.pathname}${resolved.search}`);
        }
      } catch { /* biarkan */ }
    }

    return new Response(upstream.body, { status: upstream.status, headers: responseHeaders });
  },
};
