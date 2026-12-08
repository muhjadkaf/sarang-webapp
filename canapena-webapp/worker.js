/**
 * Sarang Semut Webapp — Worker Freebuff Sites.
 *
 * Tugas:
 *  1. Menyajikan build Flutter web (`build/web`) sebagai aset statis.
 *  2. Menyimpan cermin data aplikasi di D1 (`env.DB`) supaya webapp tetap
 *     hidup dan bisa dipakai saat server Odoo (komputer pemilik) mati.
 *  3. Menyinkronkan cermin itu ke Odoo lewat JSON-RPC `/web/dataset/call_kw`
 *     dari sisi server (tanpa CORS) memakai lampiran `ir.attachment`
 *     (`sarang/<koleksi>/<uuid>.json`), jadi database Odoo yang masih kosong
 *     (modul bawaan saja) tidak butuh addon khusus.
 *  4. Meneruskan `/v1`, `/web`, `/scentmod`, `/scent`, `/alkaff`, `/websocket`,
 *     `/.well-known` ke backend lama bila perlu (cookie Odoo dirapikan).
 *
 * Konfigurasi Odoo disimpan di tabel `settings` dan bisa diubah dari layar
 * Akun aplikasi. URL gagal dihubungi tidak pernah menghapus data lokal.
 */
const DEFAULT_ODOO_URL = 'https://namlah.lokal.or.id';
const SYNC_ATTACHMENT_PREFIX = 'sarang/';
const SYNC_WATERMARK_START = '1970-01-01 00:00:00';
const SESSION_TTL_MS = 1000 * 60 * 60 * 24 * 30;
const MAX_PAYLOAD_BYTES = 48 * 1024;

const PROXY_PATHS = ['/v1', '/api/legacy', '/web', '/scentmod', '/scent', '/alkaff', '/websocket', '/.well-known'];

/** Katalog menu — disaring untuk koloni Canapena (tanpa fitur Sarang yang tidak relevan). */
const MENUS = [
  { key: 'komunitas', label: 'Komunitas', subtitle: 'Kabar, Forum & Chat', category: 'Komunitas', icon: 'groups', roles: [], dedicated: '' },
  { key: 'aktivitas', label: 'Aktivitas', subtitle: 'Kanban tugas & misi', category: 'Koloni', icon: 'view_kanban', roles: [], dedicated: 'aktivitas' },
  { key: 'mobilitas', label: 'Mobilitas', subtitle: 'Peta koloni', category: 'Koloni', icon: 'route', roles: [], dedicated: 'mobilitas' },
  { key: 'misi', label: 'Misi', subtitle: 'Penugasan berbasis role', category: 'Koloni', icon: 'flag', roles: [], dedicated: '' },
  { key: 'akun', label: 'Akun Saya', subtitle: 'Profil & pengaturan', category: 'Akun', icon: 'person', roles: [], dedicated: 'akun' },
];

const COLLECTIONS = new Set([...MENUS.map((menu) => menu.key), 'peta', 'project_activity', 'sarang_membership', 'sarang_event', 'komunitas_lokasi', 'komunitas_rumah', 'donation_intent']);

/**
 * Koleksi terbatas: `read` untuk kurator (ratu) yang menilai, `write` untuk
 * pencatat lapangan (surveyor). Admin selalu boleh.
 */
const COLLECTION_ROLES = {
  website: { read: null, write: ['admin'] },
  web_page: { read: null, write: ['ratu', 'admin'] },
  blog_post: { read: null, write: ['ratu', 'admin'] },
  web_gallery: { read: null, write: ['ratu', 'admin'] },
  project_activity: { read: null, write: ['ratu', 'admin'] },
  pustaka_library: { read: null, write: ['pustakawan', 'admin'] },
  pustaka_author: { read: null, write: ['pustakawan', 'admin'] },
  pustaka_publisher: { read: null, write: ['pustakawan', 'admin'] },
  pustaka_category: { read: null, write: ['pustakawan', 'admin'] },
  pustaka_book: { read: null, write: ['pustakawan', 'admin'] },
  pustaka_copy: { read: null, write: ['pustakawan', 'admin'] },
  pustaka_ebook: { read: null, write: ['pustakawan', 'admin'] },
  pustaka_member: { read: null, write: ['pustakawan', 'admin'] },
  pustaka_loan: { read: null, write: ['semut', 'anggota', 'pustakawan', 'admin'] },
  pustaka_reservation: { read: null, write: ['semut', 'anggota', 'pustakawan', 'admin'] },
  pustaka_fine: { read: null, write: ['pustakawan', 'admin'] },
  theater_quote: { read: null, write: null },
  survey: { read: ['surveyor', 'ratu'], write: ['surveyor'] },
  validasi: { read: ['ratu'], write: ['ratu'] },
  kurasi: { read: ['ratu'], write: ['ratu'] },
  toko: { read: ['ratu'], write: ['ratu'] },
  wa_log: { read: ['ratu'], write: ['ratu'] },
  authenticator: { read: ['ratu'], write: ['ratu'] },
  jejaring: { read: ['ratu'], write: ['ratu'] },
  komunitas_lokasi: { read: null, write: null },
  komunitas_rumah: { read: null, write: null },
  donation_intent: { read: ['ratu', 'admin'], write: ['ratu', 'admin'] },
  koloni: { read: [], write: [] },
  qr: { read: [], write: [] },
  theater_editor: { read: [], write: [] },
  live_theater: { read: ['ratu'], write: ['ratu'] },
  cctv: { read: ['ratu'], write: ['ratu'] },
};

function menuForCollection(collection) {
  return MENUS.find((menu) => menu.key === collection) || null;
}

function canUseCollection(role, collection, mode = 'read') {
  if (role === 'admin') return true;
  if (!COLLECTIONS.has(collection)) return false;
  const rules = COLLECTION_ROLES[collection];
  if (rules) {
    const allowed = rules[mode];
    if (allowed === null) return true;
    return (allowed || []).includes(role);
  }
  // Koleksi tanpa aturan eksplisit: ikuti peran menu (kosong = terbuka untuk semua).
  const menu = menuForCollection(collection);
  if (!menu || !Array.isArray(menu.roles) || !menu.roles.length) return true;
  return menu.roles.includes(role);
}

function menusForRole(role) {
  return MENUS.filter((menu) => {
    if (role === 'admin') return true;
    if (!menu.roles.length) return true;
    return menu.roles.includes(role);
  });
}

// ---------------------------------------------------------------------------
// Utilitas HTTP
// ---------------------------------------------------------------------------

function jsonBody(data, status = 200, extraHeaders = {}) {
  return new Response(JSON.stringify(data), {
    status,
    headers: { 'content-type': 'application/json; charset=utf-8', 'cache-control': 'no-store', ...extraHeaders },
  });
}

function problem(status, code, detail, extraHeaders = {}) {
  return new Response(JSON.stringify({ status, code, detail }), {
    status,
    headers: { 'content-type': 'application/problem+json; charset=utf-8', 'cache-control': 'no-store', ...extraHeaders },
  });
}

function normalizeOrigin(raw) {
  const value = String(raw || '').trim().replace(/\/+$/, '');
  if (!value) return '';
  // URL Odoo sering diisi tanpa skema (mis. `namlah.lokal.or.id`); tanpa
  // https:// `fetch` melempar "Invalid URL" sehingga mode luring tidak jalan.
  return /^https?:\/\//i.test(value) ? value : `https://${value}`;
}

function isProxyPath(pathname) {
  return PROXY_PATHS.some((prefix) => pathname === prefix || pathname.startsWith(`${prefix}/`));
}

// ---------------------------------------------------------------------------
// LiveHub — push WebSocket (tanpa polling) untuk halaman publik.
//
// Satu instance Durable Object per channel (`project:<id>`, `community`).
// Saat pengurus menyimpan RAB/milestone/kabar, Worker memanggil `/broadcast`
// dan DO meneruskan payload ke semua donatur yang sedang membuka halaman.
// Bila salinan terakhir tersedia, pengunjung baru langsung menerimanya ketika
// tersambung, jadi tidak perlu memuat ulang berkala.
// ---------------------------------------------------------------------------
export class LiveHub {
  constructor(state, env) {
    this.state = state;
    this.env = env;
  }

  async fetch(request) {
    const url = new URL(request.url);
    const channel = liveChannel(url.searchParams.get('channel'), 'community');

    if (url.pathname === '/broadcast') {
      const body = await request.text();
      await this.state.storage.put(`last:${channel}`, body);
      let sent = 0;
      for (const socket of this.state.getWebSockets(channel)) {
        try {
          socket.send(body);
          sent += 1;
        } catch {
          /* socket sudah tertutup */
        }
      }
      return jsonBody({ ok: true, channel, sent });
    }

    if (url.pathname === '/last') {
      const body = await this.state.storage.get(`last:${channel}`);
      return jsonBody({ channel, payload: body || null });
    }

    if ((request.headers.get('Upgrade') || '').toLowerCase() !== 'websocket') {
      return problem(426, 'upgrade_required', 'LiveHub hanya melayani WebSocket.');
    }

    const pair = new WebSocketPair();
    this.state.acceptWebSocket(pair[1], [channel]);
    try {
      pair[1].send(JSON.stringify({ type: 'hello', channel, at: new Date().toISOString() }));
      const last = await this.state.storage.get(`last:${channel}`);
      if (last) pair[1].send(last);
    } catch {
      /* klien langsung menutup koneksi */
    }
    return new Response(null, { status: 101, webSocket: pair[0] });
  }

  async webSocketMessage(socket, message) {
    if (message === 'ping' || message === '{"type":"ping"}') {
      try {
        socket.send('pong');
      } catch {
        /* abaikan */
      }
    }
  }

  async webSocketClose(socket, code, reason) {
    try {
      socket.close(code || 1000, reason || '');
    } catch {
      /* sudah tertutup */
    }
  }
}

/** Nama channel aman: huruf kecil, angka, titik dua, garis. */
function liveChannel(value, fallback = 'community') {
  const clean = String(value || '').trim().toLowerCase().replace(/[^a-z0-9:_-]/g, '');
  return clean.slice(0, 64) || fallback;
}

/** Kirim satu event ke semua pendengar channel (diam bila binding belum ada). */
async function broadcastLive(env, channel, payload) {
  if (!env.LIVE) return;
  try {
    const stub = env.LIVE.get(env.LIVE.idFromName(liveChannel(channel)));
    await stub.fetch(`https://livehub/broadcast?channel=${encodeURIComponent(liveChannel(channel))}`, {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify(payload),
    });
  } catch {
    /* live bersifat pelengkap: jangan gagalkan penyimpanan data */
  }
}

/// WebSocket murni ke LiveHub D1 (fallback saat Odoo mati).
async function handlePublicLive(request, env, url) {
  if ((request.headers.get('Upgrade') || '').toLowerCase() !== 'websocket') {
    return problem(426, 'upgrade_required', 'Endpoint live hanya melayani WebSocket.');
  }
  if (!env.LIVE) return problem(503, 'live_unavailable', 'Binding LiveHub belum dipasang.');
  const channel = liveChannel(url.searchParams.get('channel'), 'projects');
  const stub = env.LIVE.get(env.LIVE.idFromName(channel));
  const target = `https://livehub/ws?channel=${encodeURIComponent(channel)}`;
  return stub.fetch(target, { headers: request.headers });
}

async function odooSettingsOrigin(env) {
  const settings = await loadSettings(env);
  return normalizeOrigin(settings['odoo.url'] || env.ODOO_URL || env.SARANG_ODOO_URL || DEFAULT_ODOO_URL);
}

/** Cek cepat apakah server Odoo menyala (timeout pendek, tidak pernah throw). */
async function odooReachable(env) {
  const origin = await odooSettingsOrigin(env);
  if (!origin) return false;
  try {
    const response = await fetch(`${origin}/web/login`, {
      method: 'GET',
      redirect: 'manual',
      signal: AbortSignal.timeout(2000),
    });
    return response.status < 500;
  } catch {
    return false;
  }
}

/** Status live komunitas: Odoo menyala atau mode salinan D1. */
async function handleCommunityStatus(request, env) {
  const online = await odooReachable(env);
  let posts = [];
  try {
    posts = await publicCommunityItems(env);
  } catch {
    posts = [];
  }
  // Ruang LiveKit bisa diatur pengurus lewat tabel settings (`livekit.url`)
  // atau variabel Worker LIVEKIT_URL; tidak perlu kredensial di peramban.
  let livekitUrl = String(env.LIVEKIT_URL || '').trim();
  try {
    const row = await env.DB.prepare("SELECT value FROM settings WHERE key = 'livekit.url'").first();
    if (row && row.value) livekitUrl = String(row.value).trim();
  } catch {
    /* pakai nilai env bila tabel belum siap */
  }
  return corsJsonBody(
    {
      odoo_online: online,
      source: online ? 'odoo' : 'd1',
      discuss_path: online ? '/web' : null,
      livekit_url: livekitUrl,
      livekit_path: '/api/community/livekit',
      ws_path: '/api/community/live',
      generated_at: new Date().toISOString(),
      posts,
    },
    200,
    'no-store',
  );
}

/** WebSocket komunitas: relay Odoo bila hidup, LiveHub D1 bila mati. */
function livekitRoomName(value) {
  const clean = String(value || '').trim().replace(/[^a-zA-Z0-9_-]/g, '');
  return clean.slice(0, 64) || 'canapena-community';
}

/** Buat token akses LiveKit (JWT HS256) di sisi server — kunci tidak keluar. */
async function signLivekitToken(env, { room, identity, name }) {
  const apiKey = String(env.LIVEKIT_API_KEY || '').trim();
  const apiSecret = String(env.LIVEKIT_API_SECRET || '').trim();
  if (!apiKey || !apiSecret) throw new Error('LiveKit belum dikonfigurasi (LIVEKIT_API_KEY/SECRET).');

  const toBase64Url = (bytes) => {
    let binary = '';
    const arr = bytes instanceof Uint8Array ? bytes : new Uint8Array(bytes);
    for (let i = 0; i < arr.length; i += 1) binary += String.fromCharCode(arr[i]);
    return btoa(binary).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
  };
  const encodeJson = (value) => toBase64Url(new TextEncoder().encode(JSON.stringify(value)));

  const now = Math.floor(Date.now() / 1000);
  const header = { alg: 'HS256', typ: 'JWT' };
  const payload = {
    iss: apiKey,
    sub: identity,
    iat: now,
    nbf: now,
    exp: now + 6 * 60 * 60,
    video: {
      room,
      roomJoin: true,
      canPublish: true,
      canSubscribe: true,
      canPublishData: true,
    },
  };
  if (name) payload.name = name;

  const signingInput = `${encodeJson(header)}.${encodeJson(payload)}`;
  const key = await crypto.subtle.importKey(
    'raw',
    new TextEncoder().encode(apiSecret),
    { name: 'HMAC', hash: 'SHA-256' },
    false,
    ['sign'],
  );
  const signature = await crypto.subtle.sign('HMAC', key, new TextEncoder().encode(signingInput));
  return `${signingInput}.${toBase64Url(signature)}`;
}

async function handleLivekitToken(request, env, url) {
  try { await ensureSchema(env); } catch { /* abaikan */ }
  const room = livekitRoomName(url.searchParams.get('room'));
  const requestedIdentity = String(url.searchParams.get('identity') || '').trim();
  const requestedName = String(url.searchParams.get('name') || '').trim();

  let identity = requestedIdentity;
  let displayName = requestedName;
  try {
    const session = await currentSession(request, env);
    if (session && session.login) {
      identity = `user-${session.login}`;
      if (!displayName) displayName = session.name || session.login;
    }
  } catch {
    /* tamu anonim */
  }
  if (!identity) identity = `guest-${crypto.randomUUID().slice(0, 8)}`;
  identity = identity.replace(/[^a-zA-Z0-9_-]/g, '').slice(0, 128);
  if (!identity) identity = `guest-${crypto.randomUUID().slice(0, 8)}`;

  const serverUrl = String(env.LIVEKIT_URL || '').trim();
  if (!serverUrl) {
    return problem(503, 'livekit_unconfigured', 'LIVEKIT_URL belum diisi di Worker.');
  }

  let token;
  try {
    token = await signLivekitToken(env, { room, identity, name: displayName });
  } catch (error) {
    return problem(503, 'livekit_unconfigured', String(error?.message || error));
  }

  return corsJsonBody(
    {
      server_url: serverUrl,
      token,
      room,
      identity,
      expires_in: 6 * 60 * 60,
    },
    200,
    'no-store',
  );
}

async function handleCommunityLive(request, env, url) {
  if ((request.headers.get('Upgrade') || '').toLowerCase() !== 'websocket') {
    return problem(426, 'upgrade_required', 'Endpoint live hanya melayani WebSocket.');
  }
  // Kanal push post komunitas (salinan D1) selalu lewat LiveHub, bukan
  // proxy Odoo — proxy Odoo (/websocket) hanya untuk iframe Discuss.
  if (!env.LIVE) return problem(503, 'live_unavailable', 'Binding LiveHub belum dipasang.');
  const stub = env.LIVE.get(env.LIVE.idFromName('community'));
  return stub.fetch('https://livehub/ws?channel=community', { headers: request.headers });
}

/** Cookie Odoo sering membawa Domain=lokal.or.id; buang agar berlaku di host situs. */
function rewriteSetCookie(headers) {
  const cookies = typeof headers.getSetCookie === 'function' ? headers.getSetCookie() : [];
  if (!cookies.length) return;
  headers.delete('set-cookie');
  for (const raw of cookies) {
    const kept = raw
      .split(';')
      .map((part) => part.trim())
      .filter((part) => part && !/^domain=/i.test(part));
    headers.append('set-cookie', kept.join('; '));
  }
}

function base64EncodeText(text) {
  const bytes = new TextEncoder().encode(text);
  let binary = '';
  for (let index = 0; index < bytes.length; index += 1) binary += String.fromCharCode(bytes[index]);
  return btoa(binary);
}

function base64DecodeText(data) {
  const binary = atob(String(data || '').replace(/\s+/g, ''));
  const bytes = new Uint8Array(binary.length);
  for (let index = 0; index < binary.length; index += 1) bytes[index] = binary.charCodeAt(index);
  return new TextDecoder().decode(bytes);
}

function attachmentName(collection, recordId) {
  return `${SYNC_ATTACHMENT_PREFIX}${collection}/${recordId}.json`;
}

const ATTACHMENT_NAME = /^sarang\/([a-z0-9_]+)\/([0-9a-f-]{36})\.json$/;

function randomToken() {
  const random = new Uint8Array(24);
  crypto.getRandomValues(random);
  return [...random].map((byte) => byte.toString(16).padStart(2, '0')).join('');
}

async function pbkdf2(password, salt) {
  const encoder = new TextEncoder();
  const material = await crypto.subtle.importKey('raw', encoder.encode(password), 'PBKDF2', false, ['deriveBits']);
  const bits = await crypto.subtle.deriveBits(
    { name: 'PBKDF2', salt: encoder.encode(salt), iterations: 60000, hash: 'SHA-256' },
    material,
    256,
  );
  return [...new Uint8Array(bits)].map((byte) => byte.toString(16).padStart(2, '0')).join('');
}

function sameText(left, right) {
  if (left.length !== right.length) return false;
  let diff = 0;
  for (let index = 0; index < left.length; index += 1) diff |= left.charCodeAt(index) ^ right.charCodeAt(index);
  return diff === 0;
}

// ---------------------------------------------------------------------------
// Skema D1
// ---------------------------------------------------------------------------

const SCHEMA = [
  `CREATE TABLE IF NOT EXISTS settings (
     key TEXT PRIMARY KEY,
     value TEXT NOT NULL
   )`,
  `CREATE TABLE IF NOT EXISTS sessions (
     token TEXT PRIMARY KEY,
     login TEXT NOT NULL,
     name TEXT NOT NULL,
     role TEXT NOT NULL,
     expires_at INTEGER NOT NULL,
     created_at INTEGER NOT NULL
   )`,
  `CREATE TABLE IF NOT EXISTS records (
     id TEXT PRIMARY KEY,
     collection TEXT NOT NULL,
     odoo_id INTEGER,
     data TEXT NOT NULL,
     created_at INTEGER NOT NULL,
     updated_at INTEGER NOT NULL,
     dirty INTEGER NOT NULL DEFAULT 1,
     deleted INTEGER NOT NULL DEFAULT 0,
     version INTEGER NOT NULL DEFAULT 1,
     base_version INTEGER,
     conflict_state TEXT NOT NULL DEFAULT 'none',
     conflict_id TEXT
   )`,
  `CREATE INDEX IF NOT EXISTS records_collection_idx ON records (collection, deleted, updated_at)`,
  `CREATE TABLE IF NOT EXISTS outbox (
     id INTEGER PRIMARY KEY AUTOINCREMENT,
     record_id TEXT NOT NULL,
     collection TEXT NOT NULL,
     op TEXT NOT NULL,
     odoo_id INTEGER,
     status TEXT NOT NULL DEFAULT 'pending',
     attempts INTEGER NOT NULL DEFAULT 0,
     last_error TEXT,
     created_at INTEGER NOT NULL,
     mutation_id TEXT,
     base_version INTEGER
   )`,
  `CREATE TABLE IF NOT EXISTS sync_conflicts (
     id TEXT PRIMARY KEY,
     record_id TEXT NOT NULL,
     collection TEXT NOT NULL,
     local_data TEXT NOT NULL,
     remote_data TEXT NOT NULL,
     remote_odoo_id INTEGER,
     status TEXT NOT NULL DEFAULT 'open',
     resolution TEXT,
     created_at INTEGER NOT NULL,
     resolved_at INTEGER
   )`,
  `CREATE INDEX IF NOT EXISTS outbox_status_idx ON outbox (status, id)`,
  `CREATE TABLE IF NOT EXISTS theater_commands (
     id INTEGER PRIMARY KEY AUTOINCREMENT,
     channel TEXT NOT NULL,
     command TEXT NOT NULL,
     payload TEXT NOT NULL,
     source TEXT NOT NULL,
     created_at INTEGER NOT NULL
   )`,
  `CREATE INDEX IF NOT EXISTS theater_commands_channel_idx ON theater_commands (channel, id)`,
  `CREATE TABLE IF NOT EXISTS theater_state (
     channel TEXT PRIMARY KEY,
     state TEXT NOT NULL,
     updated_at INTEGER NOT NULL
   )`,
  `CREATE TABLE IF NOT EXISTS theater_gift_queue (
     id INTEGER PRIMARY KEY AUTOINCREMENT,
     channel TEXT NOT NULL,
     username TEXT NOT NULL,
     nickname TEXT NOT NULL,
     avatar TEXT NOT NULL,
     gift_name TEXT NOT NULL,
     diamonds INTEGER NOT NULL,
     tier INTEGER NOT NULL,
     served INTEGER NOT NULL DEFAULT 0,
     created_at INTEGER NOT NULL
   )`,
  `CREATE INDEX IF NOT EXISTS theater_gift_queue_channel_idx ON theater_gift_queue (channel, served, id)`,
  `CREATE TABLE IF NOT EXISTS theater_coin_drive (
     channel TEXT PRIMARY KEY,
     coins INTEGER NOT NULL DEFAULT 0,
     prompts INTEGER NOT NULL DEFAULT 0,
     updated_at INTEGER NOT NULL
   )`,
  `CREATE TABLE IF NOT EXISTS theater_live_events (
     seq INTEGER PRIMARY KEY AUTOINCREMENT,
     channel TEXT NOT NULL,
     type TEXT NOT NULL,
     subject TEXT NOT NULL,
     data TEXT NOT NULL,
     created_at INTEGER NOT NULL
   )`,
  `CREATE INDEX IF NOT EXISTS theater_live_events_channel_idx ON theater_live_events (channel, seq)`,
  `CREATE TABLE IF NOT EXISTS freebuff_users (
     sub TEXT PRIMARY KEY,
     email TEXT,
     name TEXT,
     picture TEXT,
     colony_code TEXT,
     semut_id TEXT,
     odoo_login TEXT,
     odoo_token TEXT,
     created_at INTEGER NOT NULL,
     updated_at INTEGER NOT NULL
   )`,
  `CREATE INDEX IF NOT EXISTS freebuff_users_colony_idx ON freebuff_users (colony_code)`,
];

// Catatan: jangan cache Promise skema di level modul. Binding D1 `env.DB`
// terikat pada request; Promise yang dibuat di request lama lalu di-await
// di request baru memicu error "this promise was created by a request that
// has since ended". Gunakan flag boolean (tidak mereferensi binding) dan
// jalankan seluruh operasi D1 di dalam konteks request yang memanggilnya.
let schemaReady = false;

async function ensureSchema(env) {
  if (!env.DB) throw new Error('Binding D1 `DB` belum terpasang.');
  if (schemaReady) return;
  await env.DB.batch(SCHEMA.map((sql) => env.DB.prepare(sql)));
  const defaults = {
    'odoo.url': env.ODOO_URL || env.SARANG_ODOO_URL || '',
    'odoo.db': '',
    'odoo.user': 'admin',
    'odoo.password': 'admin',
    'odoo.session': '',
    'odoo.connected': '0',
    'odoo.uid': '',
    'auth.role': 'admin',
    'sync.auto': '0',
    'sync.last_at': '0',
    'sync.last_status': 'belum',
    'sync.last_message': 'Belum pernah sinkron.',
    'sync.watermark': SYNC_WATERMARK_START,
    'sync.running': '0',
  };
  await env.DB.batch(
    Object.entries(defaults).map(([key, value]) =>
      env.DB.prepare('INSERT OR IGNORE INTO settings (key, value) VALUES (?, ?)').bind(key, String(value)),
    ),
  );
  const salt = await env.DB.prepare("SELECT value FROM settings WHERE key = 'auth.salt'").first();
  if (!salt) {
    const value = randomToken();
    const hash = await pbkdf2('admin', value);
    await env.DB.batch([
      env.DB.prepare("INSERT OR IGNORE INTO settings (key, value) VALUES ('auth.login', 'admin')"),
      env.DB.prepare("INSERT OR IGNORE INTO settings (key, value) VALUES ('auth.salt', ?)").bind(value),
      env.DB.prepare("INSERT OR IGNORE INTO settings (key, value) VALUES ('auth.hash', ?)").bind(hash),
    ]);
  }
  // Migrasi kolom tambahan untuk offline-first / konflik (database lama).
  await ensureColumn(env, 'records', 'version', 'INTEGER NOT NULL DEFAULT 1');
  await ensureColumn(env, 'records', 'base_version', 'INTEGER');
  await ensureColumn(env, 'records', 'conflict_state', "TEXT NOT NULL DEFAULT 'none'");
  await ensureColumn(env, 'records', 'conflict_id', 'TEXT');
  await ensureColumn(env, 'outbox', 'mutation_id', 'TEXT');
  await ensureColumn(env, 'outbox', 'base_version', 'INTEGER');
  await env.DB.prepare(`CREATE TABLE IF NOT EXISTS sync_conflicts (
     id TEXT PRIMARY KEY,
     record_id TEXT NOT NULL,
     collection TEXT NOT NULL,
     local_data TEXT NOT NULL,
     remote_data TEXT NOT NULL,
     remote_odoo_id INTEGER,
     status TEXT NOT NULL DEFAULT 'open',
     resolution TEXT,
     created_at INTEGER NOT NULL,
     resolved_at INTEGER
   )`).run();
  await env.DB.prepare(`CREATE TABLE IF NOT EXISTS audit_events (
     id TEXT PRIMARY KEY,
     department_id INTEGER,
     seq INTEGER,
     event_type TEXT NOT NULL,
     subject TEXT,
     actor_user_id INTEGER,
     data TEXT,
     at INTEGER NOT NULL,
     hash TEXT
   )`).run();
  schemaReady = true;
}

async function ensureColumn(env, table, column, definition) {
  try {
    const info = await env.DB.prepare(`PRAGMA table_info(${table})`).all();
    if ((info.results || []).some((row) => row.name === column)) return;
    await env.DB.prepare(`ALTER TABLE ${table} ADD COLUMN ${column} ${definition}`).run();
  } catch (error) {
    // Migrasi best-effort: jangan menggagalkan request bila kolom sudah ada.
    if (!/duplicate column/i.test(String(error || ''))) throw error;
  }
}

/**
 * Variabel environment Worker (Sites -> Settings -> Secrets) yang mengalahkan
 * nilai tersimpan di D1 bila diisi: `ODOO_URL`, `ODOO_DB`, `ODOO_USER`,
 * `ODOO_PASSWORD` (alias lama: `SARANG_ODOO_URL` untuk URL saja). Biarkan
 * kosong untuk mengelola pengaturan Odoo dari layar Akun aplikasi.
 */
function envOdooSettings(env) {
  return {
    'odoo.url': env.ODOO_URL || env.SARANG_ODOO_URL || '',
    'odoo.db': env.ODOO_DB || '',
    'odoo.user': env.ODOO_USER || '',
    'odoo.password': env.ODOO_PASSWORD || '',
    'sarang.api.url': env.SARANG_API_URL || env.SARANG_ODOO_URL || '',
    'sarang.api.token': env.SARANG_API_TOKEN || '',
    'sarang.api.refresh': env.SARANG_API_REFRESH || '',
  };
}

async function loadSettings(env) {
  const result = await env.DB.prepare('SELECT key, value FROM settings').all();
  const settings = {};
  for (const row of result.results || []) settings[row.key] = row.value;
  for (const [key, value] of Object.entries(envOdooSettings(env))) {
    if (value) settings[key] = value;
  }
  return settings;
}

function setSetting(env, key, value) {
  return env.DB.prepare(
    'INSERT INTO settings (key, value) VALUES (?, ?) ON CONFLICT(key) DO UPDATE SET value = excluded.value',
  )
    .bind(key, String(value))
    .run();
}

async function sarangApiCall(env, settings, path, method = 'GET', body = null, extraHeaders = {}) {
  const base = normalizeOrigin(
    settings['sarang.api.url'] ||
      settings['odoo.url'] ||
      env.SARANG_API_URL ||
      env.SARANG_ODOO_URL ||
      env.ODOO_URL ||
      DEFAULT_ODOO_URL ||
      '',
  );
  if (!base) throw new Error('URL Sarang API belum diisi.');
  const token = settings['sarang.api.token'];
  const headers = { accept: 'application/json', ...extraHeaders };
  if (token) headers.authorization = `Bearer ${token}`;
  if (body !== null) headers['content-type'] = 'application/json';
  if (method !== 'GET' && !headers['Idempotency-Key'] && !headers['idempotency-key']) {
    headers['Idempotency-Key'] = `sarang-${Date.now()}-${Math.random().toString(36).slice(2)}`;
  }
  const response = await fetchWithTimeout(`${base}${path}`, {
    method,
    headers,
    body: body !== null ? JSON.stringify(body) : undefined,
  });
  const text = await response.text();
  let payload;
  try { payload = text ? JSON.parse(text) : null; } catch { payload = { raw: text }; }
  if (!response.ok) {
    const err = new Error(`Sarang API ${method} ${path}: HTTP ${response.status}`);
    err.status = response.status;
    err.payload = payload;
    const ra = response.headers.get('retry-after');
    if (ra) err.retryAfter = ra;
    throw err;
  }
  return payload;
}

async function handleSarangToken(request, env) {
  const settings = await loadSettings(env);
  let body;
  try { body = await request.json(); } catch { body = {}; }
  const identifier = String(body.identifier || body.username || body.email || '').trim();
  const password = String(body.password || '');
  const deviceName = String(body.device_name || 'sarang-webapp').trim();
  if (!identifier || !password) return problem(422, 'validation_failed', 'identifier dan password wajib.');
  try {
    const result = await sarangApiCall(env, settings, '/v1/auth/token', 'POST', { identifier, password, device_name: deviceName }, { 'Idempotency-Key': `sarang-${Date.now()}` });
    if (result && result.token) await setSetting(env, 'sarang.api.token', result.token);
    if (result && result.refresh_token) await setSetting(env, 'sarang.api.refresh', result.refresh_token);
    return jsonBody({ ok: true, token: result && result.token ? result.token : null });
  } catch (error) {
    return problem(error.status || 502, 'sarang_api_error', String(error.message || error), error.retryAfter ? { 'retry-after': String(error.retryAfter) } : {});
  }
}

async function handleSarangNotifications(request, env, url) {
  const session = await currentSession(request, env);
  if (!session) return problem(401, 'unauthenticated', 'Sesi berakhir. Masuk lagi.');
  const settings = await loadSettings(env);
  let rest = '';
  if (url.pathname.startsWith('/api/notifications/')) rest = decodeURIComponent(url.pathname.slice('/api/notifications/'.length));
  const target = rest ? `/v1/notifications/${rest}` : '/v1/notifications';
  let body = null;
  if (request.method !== 'GET' && request.method !== 'DELETE') {
    try { body = await request.json(); } catch { body = null; }
  }
  const extraHeaders = {};
  const idempotencyKey = request.headers.get('Idempotency-Key') || request.headers.get('idempotency-key');
  if (idempotencyKey) extraHeaders['Idempotency-Key'] = idempotencyKey;
  if (request.method !== 'GET' && !idempotencyKey) extraHeaders['Idempotency-Key'] = `sarang-${Date.now()}`;
  try {
    const result = await sarangApiCall(env, settings, target, request.method, body, extraHeaders);
    return jsonBody(result);
  } catch (error) {
    return problem(error.status || 502, 'sarang_api_error', String(error.message || error), error.retryAfter ? { 'retry-after': String(error.retryAfter) } : {});
  }
}

async function handleSarangProxy(request, env, url) {
  const session = await currentSession(request, env);
  if (!session) return problem(401, 'unauthenticated', 'Sesi berakhir. Masuk lagi.');
  const settings = await loadSettings(env);
  const rest = url.pathname.slice('/api/sarang/'.length);
  const target = `/v1/${rest}`;
  let body = null;
  if (request.method !== 'GET' && request.method !== 'DELETE') {
    try { body = await request.json(); } catch { body = null; }
  }
  const extraHeaders = {};
  const idempotencyKey = request.headers.get('Idempotency-Key') || request.headers.get('idempotency-key');
  if (idempotencyKey) extraHeaders['Idempotency-Key'] = idempotencyKey;
  try {
    const result = await sarangApiCall(env, settings, target, request.method, body, extraHeaders);
    return jsonBody(result);
  } catch (error) {
    return problem(error.status || 502, 'sarang_api_error', String(error.message || error), error.retryAfter ? { 'retry-after': String(error.retryAfter) } : {});
  }
}

const __rateBuckets = new Map();
function rateLimit(request, key, limit = 60, windowMs = 60000) {
  const ip = request.headers.get('cf-connecting-ip') || request.headers.get('x-forwarded-for') || 'local';
  const bucketKey = `${ip}:${key}`;
  const now = Date.now();
  const bucket = __rateBuckets.get(bucketKey) || { count: 0, reset: now + windowMs };
  if (now > bucket.reset) { bucket.count = 0; bucket.reset = now + windowMs; }
  bucket.count += 1;
  __rateBuckets.set(bucketKey, bucket);
  return bucket.count <= limit;
}

async function currentSession(request, env) {
  const header = request.headers.get('authorization') || '';
  const match = /^Bearer\s+(.+)$/i.exec(header.trim());
  if (!match) return null;
  const row = await env.DB.prepare('SELECT * FROM sessions WHERE token = ?').bind(match[1].trim()).first();
  if (!row) return null;
  if (Number(row.expires_at) < Date.now()) {
    await env.DB.prepare('DELETE FROM sessions WHERE token = ?').bind(row.token).run();
    return null;
  }
  return row;
}

// ---------------------------------------------------------------------------
// Klien Odoo JSON-RPC (sisi server; tidak ada CORS)
// ---------------------------------------------------------------------------

async function fetchWithTimeout(url, init, timeoutMs = 15000) {
  return fetch(url, { ...init, signal: AbortSignal.timeout(timeoutMs) });
}

async function odooListDatabases(origin) {
  try {
    const response = await fetchWithTimeout(
      `${origin}/web/database/list`,
      {
        method: 'POST',
        headers: { 'content-type': 'application/json', accept: 'application/json' },
        body: JSON.stringify({ jsonrpc: '2.0', method: 'call', params: {} }),
      },
      10000,
    );
    const payload = JSON.parse(await response.text());
    const list = payload?.result;
    if (Array.isArray(list)) return { ok: true, databases: list.map(String) };
    return { ok: false, message: payload?.error?.data?.message || 'Daftar database Odoo tidak tersedia.' };
  } catch (error) {
    return { ok: false, message: String(error) };
  }
}

async function odooLogin(env, settings, credentials = {}) {
  const origin = normalizeOrigin(settings['odoo.url']);
  if (!origin) return { ok: false, message: 'URL Odoo belum diisi di layar Akun.' };

  // `Session.authenticate` Odoo mewajibkan nama database. Bila belum diisi,
  // coba temukan otomatis (aman untuk Odoo yang hanya punya satu database).
  let database = settings['odoo.db'] || '';
  if (!database) {
    const discovery = await odooListDatabases(origin);
    if (discovery.ok && discovery.databases.length === 1) {
      database = discovery.databases[0];
      await setSetting(env, 'odoo.db', database);
      settings['odoo.db'] = database;
    } else if (discovery.ok && discovery.databases.length === 0) {
      return { ok: false, message: 'Odoo tidak memiliki database. Buat database baru dulu.' };
    } else if (discovery.ok) {
      return {
        ok: false,
        message: `Odoo memiliki ${discovery.databases.length} database; isi nama database di layar Akun.`,
      };
    }
  }

  const params = {
    login: credentials.login || settings['odoo.user'] || 'admin',
    password: credentials.password !== undefined ? credentials.password : settings['odoo.password'] || '',
  };
  if (database) params.db = database;

  let response;
  try {
    response = await fetchWithTimeout(`${origin}/web/session/authenticate`, {
      method: 'POST',
      headers: { 'content-type': 'application/json', accept: 'application/json' },
      body: JSON.stringify({ jsonrpc: '2.0', method: 'call', params }),
    });
  } catch (error) {
    return { ok: false, offline: true, message: `Odoo tidak bisa dihubungi: ${error}` };
  }

  const text = await response.text();
  let payload;
  try {
    payload = JSON.parse(text);
  } catch {
    // Cloudflare 502/503/504/530 berarti origin Odoo mati, bukan penolakan
    // kredensial: perlakukan sebagai luring supaya hash terakhir dipakai.
    if (response.status >= 500) {
      return { ok: false, offline: true, message: `Odoo tidak bisa dihubungi (HTTP ${response.status}).` };
    }
    return { ok: false, message: `Odoo menjawab bukan JSON (HTTP ${response.status}).` };
  }
  if (payload.error) {
    const detail = payload.error?.data?.message || payload.error?.message || 'Odoo menolak login.';
    const firstLine = String(detail).split('\n')[0];
    if (!database && /required positional argument: 'db'|database.*not.*(found|exist)/i.test(firstLine)) {
      return {
        ok: false,
        message: 'Nama database Odoo wajib diisi di layar Akun (Odoo 20 menutup daftar database).',
      };
    }
    return { ok: false, message: firstLine };
  }
  const result = payload.result || {};
  if (!result.uid) return { ok: false, message: 'Odoo menerima permintaan tetapi tidak memberi uid.' };

  let sessionId = '';
  const cookies = typeof response.headers.getSetCookie === 'function' ? response.headers.getSetCookie() : [];
  for (const raw of cookies) {
    const match = /(?:^|;\s*)session_id=([^;]+)/.exec(raw);
    if (match) sessionId = match[1];
  }
  if (!sessionId) {
    const match = /session_id=([^;]+)/.exec(response.headers.get('set-cookie') || '');
    if (match) sessionId = match[1];
  }
  if (!sessionId) return { ok: false, message: 'Odoo tidak mengirim cookie sesi.' };

  await setSetting(env, 'odoo.session', sessionId);
  await setSetting(env, 'odoo.connected', '1');
  settings['odoo.session'] = sessionId;

  // Peran webapp mengikuti grup Odoo pengguna; disimpan agar login luring
  // memakai peran terakhir yang sah.
  await setSetting(env, 'odoo.uid', String(result.uid));
  const role = await odooRole(env, settings, result.uid);
  await setSetting(env, 'auth.role', role);

  // Simpan hash kredensial terakhir yang berhasil supaya login webapp tetap
  // bisa dipakai saat Odoo sedang mati (mode luring).
  const login = String(credentials.login || params.login || 'admin').trim();
  const salt = settings['auth.salt'] || randomToken();
  const hash = await pbkdf2(String(params.password || ''), salt);
  await env.DB.batch([
    env.DB.prepare("INSERT OR REPLACE INTO settings (key, value) VALUES ('auth.login', ?)").bind(login),
    env.DB.prepare("INSERT OR REPLACE INTO settings (key, value) VALUES ('auth.salt', ?)").bind(salt),
    env.DB.prepare("INSERT OR REPLACE INTO settings (key, value) VALUES ('auth.hash', ?)").bind(hash),
  ]);

  return {
    ok: true,
    uid: result.uid,
    sessionId,
    name: String(result.name || result.username || login),
    role,
  };
}

function normalizeGroupName(name) {
  return String(name || '').toLowerCase().replace(/\s+/g, ' ').trim();
}

/**
 * Peran webapp hanya dari grup yang dikenal, dicocokkan **persis**. Grup buatan
 * sendiri yang namanya sekadar memuat "admin" tidak memberi akses admin.
 */
const ROLE_GROUPS = new Map([
  ['sarang semut: surveyor', 'surveyor'],
  ['sarang semut: ratu koloni', 'ratu'],
  ['sarang semut: kasir', 'kasir'],
  ['sarang semut: admin', 'admin'],
  ['sarang semut: member', 'semut'],
  ['sarang semut: kurir', 'semut'],
  ['sarang pustaka: admin', 'admin'],
  ['sarang pustaka: pustakawan', 'pustakawan'],
  ['sarang pustaka: anggota', 'anggota'],
  ['sarang pustaka: tamu', 'anggota'],
  ['settings', 'admin'],
  ['access rights', 'admin'],
  // Odoo 19/20 mengganti nama grup sistem menjadi "Administrator".
  ['administrator', 'admin'],
  ['role / administrator', 'admin'],
  ['erp manager', 'admin'],
]);

const ROLE_PRECEDENCE = ['admin', 'ratu', 'pustakawan', 'kasir', 'surveyor', 'anggota', 'semut'];

/** Peran webapp dari nama grup Odoo pengguna (best-effort; gagal = semut). */
async function odooRole(env, settings, uid) {
  try {
    // Odoo 20 memakai `group_ids`; versi lama memakai `groups_id`.
    let ids = [];
    try {
      const users = await odooCall(env, settings, 'res.users', 'read', [[uid], ['group_ids']]);
      ids = Array.isArray(users) && users.length ? users[0].group_ids || [] : [];
    } catch {
      const users = await odooCall(env, settings, 'res.users', 'read', [[uid], ['groups_id']]);
      ids = Array.isArray(users) && users.length ? users[0].groups_id || [] : [];
    }
    if (!ids.length) return 'semut';
    const groups = await odooCall(env, settings, 'res.groups', 'read', [ids, ['name']]);
    const found = new Set();
    for (const group of groups || []) {
      const role = ROLE_GROUPS.get(normalizeGroupName(group.name));
      if (role) found.add(role);
    }
    for (const role of ROLE_PRECEDENCE) {
      if (found.has(role)) return role;
    }
  } catch {
    /* grup tidak terbaca: peran bawaan dipakai */
  }
  return 'semut';
}

async function odooCall(env, settings, model, method, args = [], kwargs = {}) {
  const origin = normalizeOrigin(settings['odoo.url']);
  if (!origin) throw new Error('URL Odoo belum diisi.');
  const headers = { 'content-type': 'application/json', accept: 'application/json' };
  if (settings['odoo.session']) headers.cookie = `session_id=${settings['odoo.session']}`;

  const response = await fetchWithTimeout(`${origin}/web/dataset/call_kw`, {
    method: 'POST',
    headers,
    body: JSON.stringify({ jsonrpc: '2.0', method: 'call', params: { model, method, args, kwargs } }),
  });

  const text = await response.text();
  let payload;
  try {
    payload = JSON.parse(text);
  } catch {
    throw new Error(`Odoo ${model}.${method}: jawaban bukan JSON (HTTP ${response.status}).`);
  }
  if (payload.error) {
    const message = payload.error?.data?.message || payload.error?.message || `Odoo menolak ${model}.${method}.`;
    const error = new Error(String(message).split('\n')[0]);
    error.sessionInvalid = response.status === 401 || /session|access denied/i.test(String(message));
    throw error;
  }
  return payload.result;
}

async function odooReady(env, settings) {
  if (!settings['odoo.url']) return { ok: false, message: 'URL Odoo belum diisi.' };
  if (!settings['odoo.session']) return odooLogin(env, settings);
  try {
    await odooCall(env, settings, 'ir.attachment', 'search_read', [[['name', '=', '__sarang_ping__']]], {
      fields: ['id'],
      limit: 1,
    });
    return { ok: true };
  } catch (error) {
    if (error.sessionInvalid) {
      await setSetting(env, 'odoo.session', '');
      delete settings['odoo.session'];
      return odooLogin(env, settings);
    }
    return { ok: false, message: String(error) };
  }
}

// ---------------------------------------------------------------------------
// Konflik sinkronisasi
// ---------------------------------------------------------------------------

async function createSyncConflict(env, existing, remoteSerialized, remoteOdooId) {
  const id = crypto.randomUUID();
  const now = Date.now();
  // Jangan duplikasi konflik terbuka untuk catatan yang sama.
  const open = await env.DB.prepare(
    "SELECT id FROM sync_conflicts WHERE record_id = ? AND status = 'open' LIMIT 1",
  )
    .bind(existing.id)
    .first();
  if (open) {
    await env.DB.prepare('UPDATE sync_conflicts SET remote_data = ?, remote_odoo_id = ?, created_at = ? WHERE id = ?')
      .bind(remoteSerialized, remoteOdooId || null, now, open.id)
      .run();
    await env.DB.prepare('UPDATE records SET conflict_id = ? WHERE id = ?').bind(open.id, existing.id).run();
    return open.id;
  }
  await env.DB.prepare(
    'INSERT INTO sync_conflicts (id, record_id, collection, local_data, remote_data, remote_odoo_id, status, created_at) VALUES (?, ?, ?, ?, ?, ?, ?, ?)',
  )
    .bind(id, existing.id, existing.collection, existing.data, remoteSerialized, remoteOdooId || null, 'open', now)
    .run();
  await env.DB.prepare('UPDATE records SET conflict_id = ?, conflict_state = ? WHERE id = ?')
    .bind(id, 'conflict', existing.id)
    .run();
  return id;
}

async function handleAudit(request, env, url) {
  if (!rateLimit(request, 'audit', 30, 60000)) return problem(429, 'rate_limited', 'Terlalu banyak permintaan.');
  const session = await currentSession(request, env);
  if (!session) return problem(401, 'unauthenticated', 'Sesi berakhir. Masuk lagi.');
  // Audit bersifat read-only: teruskan ke log event Odoo (append-only).
  const settings = await loadSettings(env);
  const target = '/v1/events';
  try {
    const result = await sarangApiCall(env, settings, target, 'GET', null, {});
    return jsonBody(result);
  } catch (error) {
    return problem(error.status || 502, 'sarang_api_error', String(error.message || error), error.retryAfter ? { 'retry-after': String(error.retryAfter) } : {});
  }
}

async function handleConflicts(request, env, url) {
  if (!rateLimit(request, 'conflicts', 30, 60000)) return problem(429, 'rate_limited', 'Terlalu banyak permintaan.');
  const session = await currentSession(request, env);
  if (!session) return problem(401, 'unauthenticated', 'Sesi berakhir. Masuk lagi.');

  if (request.method === 'GET') {
    const rows = await env.DB.prepare(
      "SELECT * FROM sync_conflicts WHERE status = 'open' ORDER BY created_at DESC LIMIT 200",
    ).all();
    return jsonBody({
      items: (rows.results || []).map((row) => ({
        id: row.id,
        record_id: row.record_id,
        collection: row.collection,
        local: safeJson(row.local_data),
        remote: safeJson(row.remote_data),
        created_at: Number(row.created_at || 0),
      })),
    });
  }

  if (request.method !== 'POST') return problem(405, 'method_not_allowed', 'Metode tidak didukung.');

  let body;
  try {
    body = await request.json();
  } catch {
    return problem(400, 'invalid_json', 'Isi permintaan bukan JSON.');
  }
  const conflictId = String(body?.id || url.searchParams.get('id') || '').trim();
  const choice = String(body?.resolution || body?.choice || '').trim().toLowerCase();
  if (!conflictId) return problem(400, 'missing_id', 'id konflik wajib.');
  if (choice !== 'local' && choice !== 'remote') {
    return problem(400, 'invalid_resolution', 'resolution harus local atau remote.');
  }

  const conflict = await env.DB.prepare('SELECT * FROM sync_conflicts WHERE id = ?').bind(conflictId).first();
  if (!conflict) return problem(404, 'not_found', 'Konflik tidak ditemukan.');
  const record = await env.DB.prepare('SELECT * FROM records WHERE id = ?').bind(conflict.record_id).first();
  if (!record) return problem(404, 'not_found', 'Catatan konflik tidak ditemukan.');

  if (choice === 'local') {
    await env.DB.prepare("UPDATE records SET dirty = 1, conflict_state = 'none', conflict_id = NULL, updated_at = ? WHERE id = ?")
      .bind(Date.now(), record.id)
      .run();
    // Antrekan ulang upsert lokal.
    await env.DB.prepare("DELETE FROM outbox WHERE record_id = ? AND op = 'upsert' AND status = 'pending'").bind(record.id).run();
    await env.DB.prepare("INSERT INTO outbox (record_id, collection, op, odoo_id, status, created_at) VALUES (?, ?, 'upsert', ?, 'pending', ?)")
      .bind(record.id, record.collection, record.odoo_id || null, Date.now())
      .run();
  } else {
    let remoteData = {};
    try {
      remoteData = JSON.parse(conflict.remote_data || '{}');
    } catch {
      remoteData = {};
    }
    const serialized = JSON.stringify(remoteData);
    await env.DB.prepare('UPDATE records SET data = ?, dirty = 0, conflict_state = ?, conflict_id = NULL, updated_at = ?, version = ? WHERE id = ?')
      .bind(serialized, 'none', Date.now(), Number(record.version || 1) + 1, record.id)
      .run();
  }

  await env.DB.prepare("UPDATE sync_conflicts SET status = 'resolved', resolution = ?, resolved_at = ? WHERE id = ?")
    .bind(choice, Date.now(), conflictId)
    .run();
  return jsonBody({ ok: true, id: conflictId, resolution: choice });
}

function safeJson(value) {
  try {
    const parsed = JSON.parse(String(value || '{}'));
    return parsed && typeof parsed === 'object' ? parsed : {};
  } catch {
    return {};
  }
}

// ---------------------------------------------------------------------------
// Sinkronisasi cermin lokal <-> Odoo
// ---------------------------------------------------------------------------

function isDedicatedSyncCollection(collection) {
  const value = String(collection || '');
  return (
    value === 'website' ||
    value === 'web_page' ||
    value === 'blog_post' ||
    value.startsWith('pustaka_')
  );
}

async function syncNow(env) {
  const settings = await loadSettings(env);
  const report = { ok: false, status: 'luring', message: '', pushed: 0, pulled: 0, pending: 0, conflicts: 0, connected: false, at: new Date().toISOString() };

  const pendingRow = await env.DB.prepare("SELECT COUNT(*) AS total FROM outbox WHERE status = 'pending'").first();
  report.pending = Number(pendingRow?.total || 0);

  if (!settings['odoo.url']) {
    report.status = 'nonaktif';
    report.message = 'URL Odoo belum diisi. Data tetap tersimpan di D1.';
    await saveSyncState(env, report);
    return report;
  }

  const ready = await odooReady(env, settings);
  if (!ready.ok) {
    report.status = 'luring';
    const detail = String(ready.message || '').replace(/\.+$/, '');
    report.message = `Odoo belum bisa dihubungi: ${detail}. Data tetap tersimpan di D1.`;
    await saveSyncState(env, report);
    return report;
  }

  report.connected = true;

  // --- Dorong perubahan lokal (outbox) -----------------------------------
  try {
    const rows = await env.DB.prepare("SELECT * FROM outbox WHERE status = 'pending' ORDER BY id LIMIT 40").all();
    for (const row of rows.results || []) {
      if (isDedicatedSyncCollection(row.collection)) continue;
      try {
        if (row.op === 'delete') {
          if (row.odoo_id) await odooCall(env, settings, 'ir.attachment', 'unlink', [[row.odoo_id]]);
          await env.DB.prepare('DELETE FROM outbox WHERE id = ?').bind(row.id).run();
          await env.DB.prepare('DELETE FROM records WHERE id = ? AND deleted = 1').bind(row.record_id).run();
          report.pushed += 1;
          continue;
        }

        const record = await env.DB.prepare('SELECT * FROM records WHERE id = ? AND deleted = 0').bind(row.record_id).first();
        if (!record) {
          await env.DB.prepare('DELETE FROM outbox WHERE id = ?').bind(row.id).run();
          continue;
        }

        const name = attachmentName(record.collection, record.id);
        const datas = base64EncodeText(record.data);
        let odooId = row.odoo_id || record.odoo_id;

        if (!odooId) {
          const found = await odooCall(env, settings, 'ir.attachment', 'search_read', [[['name', '=', name]]], {
            fields: ['id'],
            limit: 1,
          });
          if (Array.isArray(found) && found.length) odooId = found[0].id;
        }

        if (odooId) {
          await odooCall(env, settings, 'ir.attachment', 'write', [[odooId], { name, raw: datas }]);
        } else {
          odooId = await odooCall(env, settings, 'ir.attachment', 'create', [
            { name, raw: datas, mimetype: 'application/json' },
          ]);
        }

        await env.DB.prepare("DELETE FROM outbox WHERE record_id = ? AND op = 'upsert' AND id <= ?")
          .bind(record.id, row.id)
          .run();
        const newer = await env.DB.prepare('SELECT COUNT(*) AS total FROM outbox WHERE record_id = ?').bind(record.id).first();
        const remaining = Number(newer?.total || 0);
        await env.DB.prepare('UPDATE records SET odoo_id = ?, dirty = ? WHERE id = ?')
          .bind(odooId, remaining > 0 ? 1 : 0, record.id)
          .run();
        report.pushed += 1;
      } catch (error) {
        const attempts = Number(row.attempts || 0) + 1;
        const message = String(error).split('\n')[0];
        if (/session|access denied/i.test(message)) {
          await setSetting(env, 'odoo.session', '');
          settings['odoo.session'] = '';
          report.message = 'Sesi Odoo berakhir; akan dicoba lagi pada sinkron berikutnya.';
          break;
        }
        await env.DB.prepare(
          "UPDATE outbox SET attempts = ?, last_error = ?, status = CASE WHEN ? >= 6 THEN 'blocked' ELSE 'pending' END WHERE id = ?",
        )
          .bind(attempts, message, attempts, row.id)
          .run();
        report.message = message;
      }
    }
  } catch (error) {
    report.message = String(error);
  }

  // --- Tarik perubahan dari Odoo -----------------------------------------
  try {
    const watermark = String(settings['sync.watermark'] || SYNC_WATERMARK_START);
    const rows = await odooCall(
      env,
      settings,
      'ir.attachment',
      'search_read',
      [[['name', 'like', SYNC_ATTACHMENT_PREFIX], ['write_date', '>', watermark]]],
      { fields: ['id', 'name', 'raw', 'write_date'], limit: 120, order: 'write_date asc' },
    );
    let newest = watermark;
    for (const row of rows || []) {
      const name = String(row.name || '');
      const match = ATTACHMENT_NAME.exec(name);
      if (!match) continue;
      const [, collection, recordId] = match;
      if (String(row.write_date || '') > newest) newest = String(row.write_date);
      if (!COLLECTIONS.has(collection)) continue;
      if (isDedicatedSyncCollection(collection)) continue;

      let data;
      try {
        data = JSON.parse(base64DecodeText(row.raw || row.datas || ''));
        if (!data || typeof data !== 'object' || Array.isArray(data)) continue;
      } catch {
        continue;
      }

      const existing = await env.DB.prepare('SELECT * FROM records WHERE id = ?').bind(recordId).first();
      const serialized = JSON.stringify(data);
      if (!existing) {
        const stamp = Date.now();
        await env.DB.prepare(
          'INSERT INTO records (id, collection, odoo_id, data, created_at, updated_at, dirty, deleted, version, conflict_state) VALUES (?, ?, ?, ?, ?, ?, 0, 0, 1, ?)',
        )
          .bind(recordId, collection, row.id, serialized, stamp, stamp, 'none')
          .run();
        report.pulled += 1;
      } else if (Number(existing.deleted)) {
        if (!existing.odoo_id) await env.DB.prepare('UPDATE records SET odoo_id = ? WHERE id = ?').bind(row.id, recordId).run();
      } else if (!Number(existing.dirty) && existing.data !== serialized) {
        await env.DB.prepare('UPDATE records SET odoo_id = ?, data = ?, updated_at = ?, dirty = 0, version = ?, conflict_state = ?, conflict_id = NULL WHERE id = ?')
          .bind(row.id, serialized, Date.now(), Number(existing.version || 1) + 1, 'none', recordId)
          .run();
        report.pulled += 1;
      } else if (Number(existing.dirty) && existing.data !== serialized) {
        await createSyncConflict(env, existing, serialized, row.id);
        await env.DB.prepare('UPDATE records SET conflict_state = ? WHERE id = ? AND conflict_state != ?')
          .bind('conflict', recordId, 'conflict')
          .run();
        report.conflicts = (report.conflicts || 0) + 1;
      } else if (!existing.odoo_id) {
        await env.DB.prepare('UPDATE records SET odoo_id = ? WHERE id = ?').bind(row.id, recordId).run();
      }
    }
    await setSetting(env, 'sync.watermark', newest);
  } catch (error) {
    if (!/not found|404/i.test(String(error || ''))) report.message = report.message || String(error);
  }

  try {
    await syncWebsiteDomain(env, settings, report);
  } catch (error) {
    if (!/not found|404/i.test(String(error || ''))) report.message = report.message || String(error);
  }

  try {
    await syncPustakaDomain(env, settings, report);
  } catch (error) {
    if (!/not found|404/i.test(String(error || ''))) report.message = report.message || String(error);
  }

  try {
    await syncEventDomain(env, settings, report);
  } catch (error) {
    if (/session|access denied/i.test(String(error))) throw error;
    if (!/not found|404/i.test(String(error || ''))) report.message = report.message || String(error);
  }

  try {
    await syncDonationDomain(env, settings, report);
  } catch (error) {
    if (/session|access denied/i.test(String(error))) throw error;
    if (!/not found|404/i.test(String(error || ''))) report.message = report.message || String(error);
  }

  try {
    await syncColonyDomain(env, settings, report);
  } catch (error) {
    if (/session|access denied/i.test(String(error))) throw error;
    if (!/not found|404/i.test(String(error || ''))) report.message = report.message || String(error);
  }

  try {
    await syncTheaterDomain(env, settings, report);
  } catch (error) {
    if (/session|access denied/i.test(String(error))) throw error;
    if (!/not found|404/i.test(String(error || ''))) report.message = report.message || String(error);
  }

  try {
    await syncProductDomain(env, settings, report);
  } catch (error) {
    if (/session|access denied/i.test(String(error))) throw error;
    if (!/not found|404/i.test(String(error || ''))) report.message = report.message || String(error);
  }

  try {
    await syncMembershipDomain(env, settings, report);
  } catch (error) {
    if (/session|access denied/i.test(String(error))) throw error;
    if (!/not found|404/i.test(String(error || ''))) report.message = report.message || String(error);
  }

  try {
    await syncMissionDomain(env, settings, report);
  } catch (error) {
    if (/session|access denied/i.test(String(error))) throw error;
    if (!/not found|404/i.test(String(error || ''))) report.message = report.message || String(error);
  }

  try {
    await syncResourceDomain(env, settings, report);
  } catch (error) {
    if (!/session|access denied/i.test(String(error || ''))) {
      if (!/not found|404/i.test(String(error || ''))) report.message = report.message || String(error);
    } else {
      throw error;
    }
  }

  const pendingAfter = await env.DB.prepare("SELECT COUNT(*) AS total FROM outbox WHERE status = 'pending'").first();
  report.pending = Number(pendingAfter?.total || 0);
  report.ok = true;
  report.status = 'tersambung';
  report.message =
    report.message ||
    `Tersinkron dengan Odoo — ${report.pushed} dikirim, ${report.pulled} diterima` +
      (report.pending ? `, ${report.pending} menunggu.` : '.');
  await saveSyncState(env, report);
  return report;
}

async function syncWebsiteDomain(env, settings, report) {
  const collections = new Set(['website', 'web_page', 'blog_post']);
  const watermarkKey = 'sync.website_watermark';
  let watermark = String(settings[watermarkKey] || SYNC_WATERMARK_START);

  // --- Push outbox for website collections ---
  try {
    const rows = await env.DB.prepare("SELECT * FROM outbox WHERE status = 'pending' ORDER BY id LIMIT 40").all();
    for (const row of rows.results || []) {
      if (!collections.has(row.collection)) continue;
      try {
        if (row.op === 'delete') {
          if (row.odoo_id) {
            const model = row.collection === 'website' ? 'website' : row.collection === 'web_page' ? 'website.page' : 'blog.post';
            await odooCall(env, settings, model, 'unlink', [[row.odoo_id]]);
          }
          await env.DB.prepare('DELETE FROM outbox WHERE id = ?').bind(row.id).run();
          await env.DB.prepare('DELETE FROM records WHERE id = ? AND deleted = 1').bind(row.record_id).run();
          report.pushed += 1;
          continue;
        }
        const record = await env.DB.prepare('SELECT * FROM records WHERE id = ? AND deleted = 0').bind(row.record_id).first();
        if (!record) { await env.DB.prepare('DELETE FROM outbox WHERE id = ?').bind(row.id).run(); continue; }
        const data = recordData(record);
        let odooId = row.odoo_id || record.odoo_id;

        if (record.collection === 'website') {
          const payload = { name: String(data.name || '').trim() || 'Website', domain: data.domain ? String(data.domain).trim() : false };
          if (odooId) {
            await odooCall(env, settings, 'website', 'write', [[odooId], payload]);
          } else {
            odooId = await odooCall(env, settings, 'website', 'create', [payload]);
          }
        } else if (record.collection === 'blog_post') {
          // ensure a blog per website
          let blogId = data.blog_odoo_id || null;
          const websiteOdooId = await odooIdForCollection(env, 'website', data.website_id);
          if (!blogId && websiteOdooId) {
            const found = await odooCall(env, settings, 'blog.blog', 'search_read', [[['website_id', '=', websiteOdooId]]], { fields: ['id'], limit: 1 });
            if (Array.isArray(found) && found.length) blogId = found[0].id;
            else blogId = await odooCall(env, settings, 'blog.blog', 'create', [{ name: 'Artikel', website_id: websiteOdooId }]);
            data.blog_odoo_id = blogId;
          }
          const payload = {
            name: String(data.title || '').trim() || 'Tanpa judul',
            subtitle: String(data.subtitle || '').trim(),
            content: String(data.body_html || ''),
            is_published: !!data.is_published,
          };
          if (blogId) payload.blog_id = blogId;
          if (websiteOdooId) payload.website_id = websiteOdooId;
          if (odooId) {
            await odooCall(env, settings, 'blog.post', 'write', [[odooId], payload]);
          } else {
            odooId = await odooCall(env, settings, 'blog.post', 'create', [payload]);
          }
        } else if (record.collection === 'web_page') {
          const websiteOdooId = await odooIdForCollection(env, 'website', data.website_id);
          const arch = `<div class="container"><h1>${escapeHtml(String(data.title || ''))}</h1>${String(data.body_html || '')}</div>`;
          let viewId = data.view_odoo_id || null;
          if (!viewId) {
            viewId = await odooCall(env, settings, 'ir.ui.view', 'create', [{ name: String(data.title || 'Halaman'), type: 'qweb', arch_db: arch, website_id: websiteOdooId || false }]);
            data.view_odoo_id = viewId;
          } else {
            await odooCall(env, settings, 'ir.ui.view', 'write', [[viewId], { arch_db: arch }]);
          }
          const pagePayload = { name: String(data.title || '').trim() || 'Halaman', website_id: websiteOdooId || false, view_id: viewId, is_published: !!data.is_published };
          if (odooId) {
            await odooCall(env, settings, 'website.page', 'write', [[odooId], pagePayload]);
          } else {
            odooId = await odooCall(env, settings, 'website.page', 'create', [pagePayload]);
          }
        }

        // persist odoo_id + any enriched data (view_odoo_id, blog_odoo_id)
        const enriched = JSON.stringify(data);
        await env.DB.prepare('UPDATE records SET odoo_id = ?, data = ?, dirty = 0 WHERE id = ?')
          .bind(odooId, enriched, record.id)
          .run();
        await env.DB.prepare("DELETE FROM outbox WHERE record_id = ? AND op = 'upsert' AND id <= ?")
          .bind(record.id, row.id)
          .run();
        report.pushed += 1;
      } catch (error) {
        const attempts = Number(row.attempts || 0) + 1;
        const message = String(error).split('\n')[0];
        await env.DB.prepare(
          "UPDATE outbox SET attempts = ?, last_error = ?, status = CASE WHEN ? >= 6 THEN 'blocked' ELSE 'pending' END WHERE id = ?",
        )
          .bind(attempts, message, attempts, row.id)
          .run();
        if (/session|access denied/i.test(message)) {
          await setSetting(env, 'odoo.session', '');
          settings['odoo.session'] = '';
          throw error;
        }
      }
    }
  } catch (error) {
    if (/session|access denied/i.test(String(error))) throw error;
    if (!/not found|404/i.test(String(error || ''))) report.message = report.message || String(error);
  }

  // --- Pull ---
  // Setiap model ditarik terpisah: modul website/blog mungkin tidak terpasang
  // di Odoo, sehingga satu 404 tidak boleh membatalkan yang lain.
  const isMissingModel = (e) => /not found|404/i.test(String(e || ''));
  // websites
  try {
    const sites = await odooCall(env, settings, 'website', 'search_read', [[['write_date', '>=', watermark]]], { fields: ['id', 'name', 'domain', 'write_date'], limit: 120, order: 'write_date asc' });
    for (const r of sites || []) {
      await upsertOdooRecord(env, 'website', r.id, {
        name: r.name,
        domain: r.domain || '',
        colony_code: colonyCodeFromDomain(r.domain || ''),
        public_url: r.domain ? `https://${r.domain}` : '',
        updated_at: r.write_date,
      }, r.write_date, watermark);
      if (String(r.write_date || '') > watermark) watermark = String(r.write_date);
    }
  } catch (error) {
    if (/session|access denied/i.test(String(error))) throw error;
    if (!isMissingModel(error)) report.message = report.message || String(error);
  }
  // blog posts
  try {
    const posts = await odooCall(env, settings, 'blog.post', 'search_read', [[['write_date', '>=', watermark]]], { fields: ['id', 'name', 'subtitle', 'content', 'is_published', 'website_id', 'write_date'], limit: 120, order: 'write_date asc' });
    for (const r of posts || []) {
      const websiteLocalId = await localIdForOdoo(env, 'website', Array.isArray(r.website_id) ? r.website_id[0] : r.website_id);
      const data = { title: r.name, subtitle: r.subtitle || '', body_html: r.content || '', is_published: !!r.is_published, website_id: websiteLocalId || '', published_at: r.is_published ? (r.write_date || '') : '' };
      await upsertOdooRecord(env, 'blog_post', r.id, data, r.write_date, watermark);
      if (String(r.write_date || '') > watermark) watermark = String(r.write_date);
    }
  } catch (error) {
    if (/session|access denied/i.test(String(error))) throw error;
    if (!isMissingModel(error)) report.message = report.message || String(error);
  }
  // halaman statis
  try {
    const pages = await odooCall(env, settings, 'website.page', 'search_read', [[['write_date', '>=', watermark]]], { fields: ['id', 'name', 'website_id', 'view_id', 'is_published', 'write_date'], limit: 120, order: 'write_date asc' });
    for (const r of pages || []) {
      const websiteLocalId = await localIdForOdoo(env, 'website', Array.isArray(r.website_id) ? r.website_id[0] : r.website_id);
      let bodyHtml = '';
      const viewId = Array.isArray(r.view_id) ? r.view_id[0] : r.view_id;
      if (viewId) {
        try {
          const views = await odooCall(env, settings, 'ir.ui.view', 'read', [[viewId], ['arch_db']]);
          const arch = Array.isArray(views) && views.length ? views[0]?.arch_db : '';
          bodyHtml = String(arch || '');
        } catch {
          bodyHtml = '';
        }
      }
      const data = { title: r.name || '', slug: '', summary: '', body_html: bodyHtml, is_published: !!r.is_published, website_id: websiteLocalId || '', published_at: r.is_published ? (r.write_date || '') : '' };
      await upsertOdooRecord(env, 'web_page', r.id, data, r.write_date, watermark);
      if (String(r.write_date || '') > watermark) watermark = String(r.write_date);
    }
  } catch (error) {
    if (/session|access denied/i.test(String(error))) throw error;
    if (!isMissingModel(error)) report.message = report.message || String(error);
  }
  await setSetting(env, watermarkKey, watermark);
  settings[watermarkKey] = watermark;

}

async function syncPustakaDomain(env, settings, report) {
  const pustakaCollections = [...COLLECTIONS].filter((c) => String(c).startsWith('pustaka_'));
  const pustakaSet = new Set(pustakaCollections);
  const watermarkKey = 'sync.pustaka_watermark';
  let watermark = String(settings[watermarkKey] || SYNC_WATERMARK_START);

  // --- Dorong perubahan lokal pustaka (outbox) ---------------------------
  try {
    const rows = await env.DB.prepare("SELECT * FROM outbox WHERE status = 'pending' ORDER BY id LIMIT 40").all();
    for (const row of rows.results || []) {
      if (!pustakaSet.has(row.collection)) continue;
      try {
        if (row.op === 'delete') {
          if (row.odoo_id) await odooCall(env, settings, 'ir.attachment', 'unlink', [[row.odoo_id]]);
          await env.DB.prepare('DELETE FROM outbox WHERE id = ?').bind(row.id).run();
          await env.DB.prepare('DELETE FROM records WHERE id = ? AND deleted = 1').bind(row.record_id).run();
          report.pushed += 1;
          continue;
        }

        const record = await env.DB.prepare('SELECT * FROM records WHERE id = ? AND deleted = 0').bind(row.record_id).first();
        if (!record) {
          await env.DB.prepare('DELETE FROM outbox WHERE id = ?').bind(row.id).run();
          continue;
        }

        const name = attachmentName(record.collection, record.id);
        const datas = base64EncodeText(record.data);
        let odooId = row.odoo_id || record.odoo_id;

        if (!odooId) {
          const found = await odooCall(env, settings, 'ir.attachment', 'search_read', [[['name', '=', name]]], {
            fields: ['id'],
            limit: 1,
          });
          if (Array.isArray(found) && found.length) odooId = found[0].id;
        }

        if (odooId) {
          await odooCall(env, settings, 'ir.attachment', 'write', [[odooId], { name, raw: datas }]);
        } else {
          odooId = await odooCall(env, settings, 'ir.attachment', 'create', [
            { name, raw: datas, mimetype: 'application/json' },
          ]);
        }

        await env.DB.prepare("DELETE FROM outbox WHERE record_id = ? AND op = 'upsert' AND id <= ?")
          .bind(record.id, row.id)
          .run();
        const newer = await env.DB.prepare('SELECT COUNT(*) AS total FROM outbox WHERE record_id = ?').bind(record.id).first();
        const remaining = Number(newer?.total || 0);
        await env.DB.prepare('UPDATE records SET odoo_id = ?, dirty = ? WHERE id = ?')
          .bind(odooId, remaining > 0 ? 1 : 0, record.id)
          .run();
        report.pushed += 1;
      } catch (error) {
        const attempts = Number(row.attempts || 0) + 1;
        const message = String(error).split('\n')[0];
        await env.DB.prepare(
          "UPDATE outbox SET attempts = ?, last_error = ?, status = CASE WHEN ? >= 6 THEN 'blocked' ELSE 'pending' END WHERE id = ?",
        )
          .bind(attempts, message, attempts, row.id)
          .run();
        if (/session|access denied/i.test(message)) {
          await setSetting(env, 'odoo.session', '');
          settings['odoo.session'] = '';
          throw error;
        }
      }
    }
  } catch (error) {
    if (/session|access denied/i.test(String(error))) throw error;
    if (!/not found|404/i.test(String(error || ''))) report.message = report.message || String(error);
  }

  // --- Tarik perubahan pustaka dari Odoo ---------------------------------
  try {
    const rows = await odooCall(
      env,
      settings,
      'ir.attachment',
      'search_read',
      [[['name', 'like', SYNC_ATTACHMENT_PREFIX], ['write_date', '>', watermark]]],
      { fields: ['id', 'name', 'raw', 'write_date'], limit: 120, order: 'write_date asc' },
    );
    let newest = watermark;
    for (const row of rows || []) {
      const name = String(row.name || '');
      const match = ATTACHMENT_NAME.exec(name);
      if (!match) continue;
      const [, collection, recordId] = match;
      if (!pustakaSet.has(collection)) continue;
      if (String(row.write_date || '') > newest) newest = String(row.write_date);

      let data;
      try {
        data = JSON.parse(base64DecodeText(row.raw || row.datas || ''));
        if (!data || typeof data !== 'object' || Array.isArray(data)) continue;
      } catch {
        continue;
      }

      const existing = await env.DB.prepare('SELECT * FROM records WHERE id = ?').bind(recordId).first();
      const serialized = JSON.stringify(data);
      if (!existing) {
        const stamp = Date.now();
        await env.DB.prepare(
          'INSERT INTO records (id, collection, odoo_id, data, created_at, updated_at, dirty, deleted, version, conflict_state) VALUES (?, ?, ?, ?, ?, ?, 0, 0, 1, ?)',
        )
          .bind(recordId, collection, row.id, serialized, stamp, stamp, 'none')
          .run();
        report.pulled += 1;
      } else if (Number(existing.deleted)) {
        if (!existing.odoo_id) await env.DB.prepare('UPDATE records SET odoo_id = ? WHERE id = ?').bind(row.id, recordId).run();
      } else if (!Number(existing.dirty) && existing.data !== serialized) {
        await env.DB.prepare('UPDATE records SET odoo_id = ?, data = ?, updated_at = ?, dirty = 0, version = ?, conflict_state = ?, conflict_id = NULL WHERE id = ?')
          .bind(row.id, serialized, Date.now(), Number(existing.version || 1) + 1, 'none', recordId)
          .run();
        report.pulled += 1;
      } else if (Number(existing.dirty) && existing.data !== serialized) {
        await createSyncConflict(env, existing, serialized, row.id);
        await env.DB.prepare('UPDATE records SET conflict_state = ? WHERE id = ? AND conflict_state != ?')
          .bind('conflict', recordId, 'conflict')
          .run();
        report.conflicts = (report.conflicts || 0) + 1;
      } else if (!existing.odoo_id) {
        await env.DB.prepare('UPDATE records SET odoo_id = ? WHERE id = ?').bind(row.id, recordId).run();
      }
    }
    await setSetting(env, watermarkKey, newest);
    settings[watermarkKey] = newest;
  } catch (error) {
    if (!/not found|404/i.test(String(error || ''))) report.message = report.message || String(error);
  }
}


async function syncResourceDomain(env, settings, report) {
  const watermarkKey = 'sync.resource_watermark';
  let watermark = String(settings[watermarkKey] || SYNC_WATERMARK_START);

  // --- Push outbox for sarang_resource ---
  try {
    const pending = await env.DB.prepare("SELECT * FROM outbox WHERE status = 'pending' ORDER BY id LIMIT 40").all();
    for (const row of pending.results || []) {
      if (row.collection !== 'sarang_resource') continue;
      try {
        if (row.op === 'delete') {
          if (row.odoo_id) await odooCall(env, settings, 'sarang.resource', 'unlink', [[row.odoo_id]]);
          await env.DB.prepare('DELETE FROM outbox WHERE id = ?').bind(row.id).run();
          await env.DB.prepare('DELETE FROM records WHERE id = ? AND deleted = 1').bind(row.record_id).run();
          report.pushed += 1;
          continue;
        }
        const record = await env.DB.prepare('SELECT * FROM records WHERE id = ? AND deleted = 0').bind(row.record_id).first();
        if (!record) { await env.DB.prepare('DELETE FROM outbox WHERE id = ?').bind(row.id).run(); continue; }
        const data = recordData(record);
        const payload = {
          name: String(data.name || '').trim() || 'Sumber Daya',
          kind: data.kind === 'facility' ? 'facility' : 'commodity',
          unit: data.unit ? String(data.unit).trim() : false,
          active: data.active !== false,
        };
        if (data.department_id) payload.department_id = Number(data.department_id);
        let odooId = row.odoo_id || record.odoo_id;
        if (odooId) {
          await odooCall(env, settings, 'sarang.resource', 'write', [[odooId], payload]);
        } else {
          odooId = await odooCall(env, settings, 'sarang.resource', 'create', [payload]);
        }
        await env.DB.prepare("DELETE FROM outbox WHERE record_id = ? AND op = 'upsert' AND id <= ?").bind(record.id, row.id).run();
        const newer = await env.DB.prepare('SELECT COUNT(*) AS total FROM outbox WHERE record_id = ?').bind(record.id).first();
        const remaining = Number(newer?.total || 0);
        await env.DB.prepare('UPDATE records SET odoo_id = ?, dirty = ? WHERE id = ?').bind(odooId, remaining > 0 ? 1 : 0, record.id).run();
        report.pushed += 1;
      } catch (error) {
        const attempts = Number(row.attempts || 0) + 1;
        const message = String(error).split('\n')[0];
        await env.DB.prepare("UPDATE outbox SET attempts = ?, last_error = ?, status = CASE WHEN ? >= 6 THEN 'blocked' ELSE 'pending' END WHERE id = ?").bind(attempts, message, attempts, row.id).run();
        if (/session|access denied/i.test(message)) throw error;
      }
    }
  } catch (error) {
    if (/session|access denied/i.test(String(error))) throw error;
    if (!/not found|404/i.test(String(error || ''))) report.message = report.message || String(error);
  }

  // --- Pull ---
  try {
    const rows = await odooCall(env, settings, 'sarang.resource', 'search_read', [[['write_date', '>', watermark]]], {
      fields: ['id', 'name', 'kind', 'unit', 'department_id', 'active', 'version', 'sarang_protocol_id', 'write_date'],
      limit: 200,
      order: 'write_date asc',
    });
    for (const r of rows || []) {
      const dept = Array.isArray(r.department_id) ? r.department_id : [r.department_id, ''];
      await upsertOdooRecord(env, 'sarang_resource', r.id, {
        name: r.name,
        kind: r.kind,
        unit: r.unit || '',
        department_id: dept[0] || null,
        department_name: dept[1] || '',
        active: !!r.active,
        version: r.version || 1,
        sarang_protocol_id: r.sarang_protocol_id || '',
        updated_at: r.write_date,
      }, r.write_date, watermark);
      if (String(r.write_date || '') > watermark) watermark = String(r.write_date);
    }
    await setSetting(env, watermarkKey, watermark);
    settings[watermarkKey] = watermark;
  } catch (error) {
    if (/session|access denied/i.test(String(error))) throw error;
    if (!/not found|404/i.test(String(error || ''))) report.message = report.message || String(error);
  }
}


async function odooIdForCollection(env, collection, localId) {
  if (!localId) return null;
  const row = await env.DB.prepare('SELECT odoo_id FROM records WHERE id = ? AND collection = ?').bind(localId, collection).first();
  return row?.odoo_id || null;
}

async function localIdForOdoo(env, collection, odooId) {
  if (!odooId) return null;
  const row = await env.DB.prepare('SELECT id FROM records WHERE collection = ? AND odoo_id = ?').bind(collection, odooId).first();
  return row?.id || null;
}

async function upsertOdooRecord(env, collection, odooId, data, writeDate, watermarkRef) {
  const existing = await env.DB.prepare('SELECT * FROM records WHERE collection = ? AND odoo_id = ?').bind(collection, odooId).first();
  const serialized = JSON.stringify(data);
  const now = Date.now();
  if (!existing) {
    const id = crypto.randomUUID();
    await env.DB.prepare('INSERT INTO records (id, collection, odoo_id, data, created_at, updated_at, dirty, deleted) VALUES (?, ?, ?, ?, ?, ?, 0, 0)')
      .bind(id, collection, odooId, serialized, now, now).run();
  } else if (!Number(existing.dirty) && !Number(existing.deleted) && existing.data !== serialized) {
    await env.DB.prepare('UPDATE records SET data = ?, updated_at = ? WHERE id = ?').bind(serialized, now, existing.id).run();
  }
}

function escapeHtml(s) {
  return String(s).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;');
}

async function saveSyncState(env, report) {
  await env.DB.batch([
    env.DB.prepare("INSERT OR REPLACE INTO settings (key, value) VALUES ('sync.last_at', ?)").bind(String(Date.now())),
    env.DB.prepare("INSERT OR REPLACE INTO settings (key, value) VALUES ('sync.last_status', ?)").bind(report.status),
    env.DB.prepare("INSERT OR REPLACE INTO settings (key, value) VALUES ('sync.last_message', ?)").bind(report.message),
    env.DB.prepare("INSERT OR REPLACE INTO settings (key, value) VALUES ('odoo.connected', ?)").bind(report.connected ? '1' : '0'),
  ]);
}

async function maybeAutoSync(env) {
  try {
    const settings = await loadSettings(env);
    if (settings['sync.auto'] !== '1') return;
    if (!settings['odoo.url']) return;
    const running = Number(settings['sync.running'] || 0);
    if (Date.now() - running < 20000) return;
    await setSetting(env, 'sync.running', String(Date.now()));
    await syncNow(env);
  } catch {
    /* sinkron otomatis bersifat best-effort; status terakhir tetap tersimpan */
  }
}

// ---------------------------------------------------------------------------
// Bentuk data untuk aplikasi
// ---------------------------------------------------------------------------

function publicSettings(settings) {
  return {
    odoo_url: settings['odoo.url'] || '',
    odoo_db: settings['odoo.db'] || '',
    odoo_user: settings['odoo.user'] || 'admin',
    auto_sync: settings['sync.auto'] === '1',
    has_password: (settings['odoo.password'] || '').length > 0,
    connected: settings['odoo.connected'] === '1',
  };
}

function publicSync(settings) {
  return {
    last_at: Number(settings['sync.last_at'] || 0),
    status: settings['sync.last_status'] || 'belum',
    message: settings['sync.last_message'] || '',
    auto: settings['sync.auto'] === '1',
  };
}

function recordData(row) {
  try {
    const parsed = JSON.parse(row?.data || '{}');
    if (parsed && typeof parsed === 'object' && !Array.isArray(parsed)) return parsed;
  } catch {
    /* isi rusak dianggap kosong */
  }
  return {};
}

function recordFromRow(row) {
  const data = recordData(row);
  return {
    id: row.id,
    collection: row.collection,
    odoo_id: row.odoo_id || null,
    data,
    updated_at: Number(row.updated_at || 0),
    dirty: Number(row.dirty) === 1,
    version: Number(row.version || 1),
    conflict_state: String(row.conflict_state || 'none'),
    conflict_id: row.conflict_id || null,
  };
}

/** Tulis catatan + antrekan upsert Odoo (dipakai API dan cermin survei).
 *  Mendukung optimistic concurrency: bila `expectedVersion` diberikan dan
 *  tidak cocok dengan versi lokal, lempar Error dengan code 'conflict'. */
async function writeRecord(env, { id, collection, data, expectedVersion = null, mutationId = null }) {
  const serialized = JSON.stringify(data);
  const now = Date.now();
  let recordId = String(id || '').trim();
  const existing = recordId
    ? await env.DB.prepare('SELECT * FROM records WHERE id = ?').bind(recordId).first()
    : null;

  if (existing && existing.collection !== collection) {
    const error = new Error('Koleksi catatan tidak cocok.');
    error.code = 'collection_mismatch';
    throw error;
  }

  const currentVersion = Number(existing?.version || 1);
  if (existing && expectedVersion !== null && expectedVersion !== undefined && Number(expectedVersion) !== currentVersion) {
    const error = new Error('Versi catatan berubah; muat ulang sebelum menyimpan.');
    error.code = 'conflict';
    error.current = existing;
    throw error;
  }

  const nextVersion = existing ? currentVersion + 1 : 1;

  if (existing) {
    await env.DB.prepare(
      'UPDATE records SET data = ?, updated_at = ?, dirty = 1, deleted = 0, version = ?, base_version = ?, conflict_state = ?, conflict_id = NULL WHERE id = ?',
    )
      .bind(serialized, now, nextVersion, currentVersion, 'none', recordId)
      .run();
    // Antrean upsert digabung: hanya satu mutasi pending per catatan.
    await env.DB.prepare("DELETE FROM outbox WHERE record_id = ? AND op = 'upsert' AND status = 'pending'")
      .bind(recordId)
      .run();
  } else {
    if (!recordId) recordId = crypto.randomUUID();
    await env.DB.prepare(
      'INSERT INTO records (id, collection, odoo_id, data, created_at, updated_at, dirty, deleted, version, base_version, conflict_state) VALUES (?, ?, NULL, ?, ?, ?, 1, 0, ?, ?, ?)',
    )
      .bind(recordId, collection, serialized, now, now, 1, null, 'none')
      .run();
  }

  await env.DB.prepare(
    "INSERT INTO outbox (record_id, collection, op, odoo_id, status, created_at, mutation_id, base_version) VALUES (?, ?, 'upsert', ?, 'pending', ?, ?, ?)",
  )
    .bind(recordId, collection, existing?.odoo_id || null, now, mutationId || null, expectedVersion !== null && expectedVersion !== undefined ? Number(expectedVersion) : currentVersion)
    .run();

  return env.DB.prepare('SELECT * FROM records WHERE id = ?').bind(recordId).first();
}

/** Hapus catatan, atau antrekan hapus Odoo bila sudah pernah tersinkron. */
async function removeRecord(env, record) {
  if (!record) return;
  await env.DB.prepare("DELETE FROM outbox WHERE record_id = ? AND op = 'upsert'").bind(record.id).run();
  if (record.odoo_id) {
    await env.DB.prepare("DELETE FROM outbox WHERE record_id = ? AND op = 'delete'").bind(record.id).run();
    await env.DB.prepare('UPDATE records SET deleted = 1, dirty = 1, updated_at = ? WHERE id = ?')
      .bind(Date.now(), record.id)
      .run();
    await env.DB.prepare(
      "INSERT INTO outbox (record_id, collection, op, odoo_id, status, created_at) VALUES (?, ?, 'delete', ?, 'pending', ?)",
    )
      .bind(record.id, record.collection, record.odoo_id, Date.now())
      .run();
  } else {
    await env.DB.prepare('DELETE FROM records WHERE id = ?').bind(record.id).run();
  }
}

async function surveyQueueRecord(env, surveyId) {
  return env.DB.prepare(
    "SELECT * FROM records WHERE collection = 'validasi' AND deleted = 0 AND json_extract(data, '$.survey_id') = ? LIMIT 1",
  )
    .bind(surveyId)
    .first();
}

/** Status antrean `validasi` (layar generik memakai baru/proses/selesai/batal). */
function surveyQueueStatus(surveyStatus, existingStatus) {
  if (surveyStatus === 'valid') return 'selesai';
  if (surveyStatus === 'ditolak') return 'batal';
  if (surveyStatus !== 'terkirim') return '';
  if (existingStatus === 'selesai' || existingStatus === 'batal') return 'baru';
  return existingStatus || 'baru';
}

/** Cermin survei yang dikirim ke antrean Validasi Produk (koleksi `validasi`). */
async function syncSurveyQueue(env, surveyRow) {
  const surveyId = String(surveyRow?.id || '');
  if (!surveyId) return;
  const survey = recordData(surveyRow);
  const status = String(survey.status || 'draf').trim() || 'draf';
  const existing = await surveyQueueRecord(env, surveyId);
  const existingData = existing ? recordData(existing) : {};
  const queueStatus = surveyQueueStatus(status, String(existingData.status || ''));

  if (!queueStatus) {
    if (existing) await removeRecord(env, existing);
    return;
  }

  const umkm = String(survey.umkm || '').trim();
  const notes = String(survey.description || '').trim();
  const data = {
    name: String(survey.name || '').trim() || 'Tanpa judul',
    description: [umkm ? `UMKM: ${umkm}` : '', notes].filter(Boolean).join(' · '),
    status: queueStatus,
    amount: Number(survey.amount || 0),
    place: String(survey.place || '').trim(),
    category: String(survey.category || '').trim(),
    survey_id: surveyId,
  };
  const merged = existing ? { ...existingData, ...data } : data;
  if (existing && JSON.stringify(merged) === JSON.stringify(existingData)) return;
  await writeRecord(env, { id: existing?.id, collection: 'validasi', data: merged });
}

/** Keputusan kurator di antrean (selesai/batal/proses) kembali ke survei. */
async function syncSurveyDecision(env, queueRow) {
  const queue = recordData(queueRow);
  const surveyId = String(queue.survey_id || '').trim();
  if (!surveyId) return;
  const surveyRow = await env.DB.prepare('SELECT * FROM records WHERE id = ? AND deleted = 0')
    .bind(surveyId)
    .first();
  if (!surveyRow || surveyRow.collection !== 'survey') return;

  const queueStatus = String(queue.status || '').trim();
  const next =
    queueStatus === 'selesai'
      ? 'valid'
      : queueStatus === 'batal'
        ? 'ditolak'
        : queueStatus === 'baru' || queueStatus === 'proses'
          ? 'terkirim'
          : '';
  if (!next) return;

  const survey = recordData(surveyRow);
  if (String(survey.status || '') === next) return;
  await writeRecord(env, {
    id: surveyId,
    collection: 'survey',
    data: { ...survey, status: next, updated: new Date().toISOString() },
  });
}

// ---------------------------------------------------------------------------
// Handler API
// ---------------------------------------------------------------------------

async function handleLogin(request, env) {
  let body;
  try {
    body = await request.json();
  } catch {
    return problem(400, 'invalid_json', 'Isi permintaan bukan JSON.');
  }
  const identifier = String(body?.identifier || '').trim();
  const password = String(body?.password || '');
  if (!identifier || !password) return problem(400, 'missing_credentials', 'Isi nama pengguna dan kata sandi.');

  const settings = await loadSettings(env);
  const odoo = await odooLogin(env, settings, { login: identifier, password });
  if (!odoo.ok) {
    // Odoo menjawab dan menolak kredensial: tolak juga (tidak ada fallback).
    if (!odoo.offline) {
      return problem(401, 'unauthenticated', `Masuk ditolak (Odoo: ${odoo.message}).`);
    }
    // Mode luring: cocokkan dengan kredensial terakhir yang berhasil.
    const cachedLogin = settings['auth.login'] || 'admin';
    const salt = settings['auth.salt'] || '';
    const expected = settings['auth.hash'] || '';
    const hash = salt ? await pbkdf2(password, salt) : '';
    if (identifier.toLowerCase() !== cachedLogin.toLowerCase() || !expected || !sameText(hash, expected)) {
      return problem(401, 'unauthenticated', `Masuk ditolak (Odoo: ${odoo.message}).`);
    }
  }

  const login = identifier;
  const cachedRole = settings['auth.role'] || '';
  const role = odoo.ok ? odoo.role || 'semut' : cachedRole || 'semut';
  const name = odoo.ok ? odoo.name || identifier : identifier;
  const token = randomToken();
  const now = Date.now();
  await env.DB.prepare(
    'INSERT INTO sessions (token, login, name, role, expires_at, created_at) VALUES (?, ?, ?, ?, ?, ?)',
  )
    .bind(token, login, name, role, now + SESSION_TTL_MS, now)
    .run();

  if (odoo.ok) {
    await env.DB.prepare("DELETE FROM sessions WHERE expires_at < ?").bind(now).run();
  }

  return jsonBody({
    token,
    user: { login, name, role },
    odoo: { connected: odoo.ok, message: odoo.ok ? 'Tersambung ke Odoo.' : odoo.message },
  });
}

async function handleState(request, env, ctx) {
  const session = await currentSession(request, env);
  if (!session) return problem(401, 'unauthenticated', 'Sesi berakhir. Masuk lagi.');

  const settings = await loadSettings(env);
  const counts = {};
  const rows = await env.DB.prepare(
    'SELECT collection, COUNT(*) AS total FROM records WHERE deleted = 0 GROUP BY collection',
  ).all();
  for (const row of rows.results || []) counts[row.collection] = Number(row.total || 0);
  const pending = await env.DB.prepare("SELECT COUNT(*) AS total FROM outbox WHERE status = 'pending'").first();

  // Sinkron otomatis dimatikan agar kuota tulis harian D1 tidak terkuras;
  // sinkron dijalankan manual lewat POST /api/sync atau tombol di aplikasi.

  return jsonBody({
    user: { login: session.login, name: session.name, role: session.role },
    menus: menusForRole(session.role),
    counts,
    pending: Number(pending?.total || 0),
    settings: publicSettings(settings),
    sync: publicSync(settings),
  });
}

async function handleRecords(request, env, url) {
  const session = await currentSession(request, env);
  if (!session) return problem(401, 'unauthenticated', 'Sesi berakhir. Masuk lagi.');

  if (request.method === 'GET') {
    const collection = String(url.searchParams.get('collection') || '').trim();
    if (!collection) return problem(400, 'missing_collection', 'Parameter collection wajib diisi.');
    if (!COLLECTIONS.has(collection)) return problem(400, 'unknown_collection', 'Koleksi tidak dikenal.');
    if (!canUseCollection(session.role, collection)) {
      return problem(403, 'forbidden', 'Peran Anda tidak boleh membuka koleksi ini.');
    }
    const rows = await env.DB.prepare(
      'SELECT * FROM records WHERE deleted = 0 AND collection = ? ORDER BY updated_at DESC LIMIT 300',
    )
      .bind(collection)
      .all();
    return jsonBody({ items: (rows.results || []).map(recordFromRow) });
  }

  if (request.method === 'POST') {
    let body;
    try {
      body = await request.json();
    } catch {
      return problem(400, 'invalid_json', 'Isi permintaan bukan JSON.');
    }
    const collection = String(body?.collection || '').trim();
    if (!COLLECTIONS.has(collection)) return problem(400, 'unknown_collection', 'Koleksi tidak dikenal.');
    if (!canUseCollection(session.role, collection, 'write')) {
      return problem(403, 'forbidden', 'Peran Anda tidak boleh mengisi koleksi ini.');
    }
    const data = body?.data;
    if (!data || typeof data !== 'object' || Array.isArray(data)) {
      return problem(400, 'invalid_data', 'Data harus berupa objek.');
    }
    const serialized = JSON.stringify(data);
    if (new TextEncoder().encode(serialized).length > MAX_PAYLOAD_BYTES) {
      return problem(413, 'payload_too_large', 'Data melebihi 48 KB.');
    }

    const id = String(body?.id || '').trim();
    const existing = id
      ? await env.DB.prepare('SELECT * FROM records WHERE id = ?').bind(id).first()
      : null;
    if (existing && existing.collection !== collection) {
      return problem(409, 'collection_mismatch', 'Koleksi catatan tidak cocok.');
    }
    if (existing && !canUseCollection(session.role, existing.collection, 'write')) {
      return problem(403, 'forbidden', 'Peran Anda tidak boleh mengubah catatan ini.');
    }

    const expectedVersion = body?.expected_version ?? body?.base_version ?? body?.if_version ?? null;
    const mutationId =
      String(body?.mutation_id || request.headers.get('Idempotency-Key') || request.headers.get('idempotency-key') || '').trim() ||
      null;

    let row;
    try {
      row = await writeRecord(env, { id, collection, data, expectedVersion, mutationId });
    } catch (error) {
      if (error?.code === 'conflict') {
        return new Response(
          JSON.stringify({
            status: 409,
            code: 'conflict',
            detail: String(error.message || 'Versi catatan berubah.'),
            record: recordFromRow(error.current),
          }),
          { status: 409, headers: { 'content-type': 'application/json; charset=utf-8', 'cache-control': 'no-store' } },
        );
      }
      throw error;
    }
    if (collection === 'survey') await syncSurveyQueue(env, row);
    if (collection === 'validasi') await syncSurveyDecision(env, row);
    if (collection === 'komunitas') {
      try {
        await broadcastLive(env, 'community', { type: 'community', posts: await publicCommunityItems(env) });
      } catch {
        /* live pelengkap */
      }
    }
    return jsonBody({ record: recordFromRow(row) });
  }

  return problem(405, 'method_not_allowed', 'Metode tidak didukung.');
}

async function readWebsiteRecord(env, id) {
  return env.DB.prepare('SELECT * FROM records WHERE id = ?').bind(id).first();
}

function colonyCodeFromDomain(domain) {
  const host = String(domain || '')
    .replace(/^https?:\/\//i, '')
    .split('/')[0]
    .split(':')[0]
    .trim()
    .toLowerCase();
  const first = host.split('.')[0];
  return first && first.length >= 3 ? first : '';
}

function websiteColonyCode(data) {
  return String(data?.colony_code || colonyCodeFromDomain(data?.domain || data?.public_url) || '').toLowerCase();
}

async function sessionOwnsWebsite(env, settings, session, data) {
  if (session.role === 'admin') return true;
  if (session.role !== 'ratu') return false;
  const myColony = await colonyCodeForSession(env, settings, session);
  if (!myColony) return false;
  const code = websiteColonyCode(data);
  return !!code && code === myColony.toLowerCase();
}

/** Kode koloni dari catatan `website` (lewat id), atau null bila tak ada. */
async function websiteColonyForId(env, websiteId) {
  const id = String(websiteId || '').trim();
  if (!id) return null;
  const row = await env.DB.prepare(
    "SELECT * FROM records WHERE id = ? AND deleted = 0 AND collection = 'website'",
  )
    .bind(id)
    .first();
  return row ? websiteColonyCode(recordData(row)) || null : null;
}

/**
 * Id website yang boleh dibuka sesi ini. `null` berarti semua (admin), array
 * kosong berarti tidak ada (ratu tanpa koloni / peran lain).
 */
async function manageableWebsiteIds(env, settings, session) {
  if (session.role === 'admin') return null;
  if (session.role !== 'ratu') return [];
  let colony = null;
  try {
    colony = await colonyCodeForSession(env, settings, session);
  } catch {
    colony = null;
  }
  if (!colony) return [];
  const rows = await env.DB.prepare(
    "SELECT * FROM records WHERE deleted = 0 AND collection = 'website'",
  ).all();
  return (rows.results || [])
    .filter((row) => websiteColonyCode(recordData(row)) === colony.toLowerCase())
    .map((row) => row.id);
}

/** true bila sesi boleh mengelola isi website tertentu (ratu: koloninya sendiri). */
async function canManageWebsite(env, settings, session, websiteId) {
  if (session.role === 'admin') return true;
  if (session.role !== 'ratu') return false;
  let colony = null;
  try {
    colony = await colonyCodeForSession(env, settings, session);
  } catch {
    colony = null;
  }
  if (!colony) return false;
  const code = await websiteColonyForId(env, websiteId);
  return !!code && code === colony.toLowerCase();
}

/** Saring daftar konten website sesuai id yang boleh dibuka. */
function filterByWebsiteIds(items, allowed) {
  if (allowed === null) return items;
  const set = new Set(allowed);
  return items.filter((rec) => set.has(String(rec.data?.website_id || '')));
}

function corsJsonBody(data, status = 200, cache = 'public, max-age=60', extraHeaders = {}) {
  return new Response(JSON.stringify(data), {
    status,
    headers: {
      'content-type': 'application/json; charset=utf-8',
      'cache-control': cache,
      'access-control-allow-origin': '*',
      'access-control-expose-headers': 'retry-after',
      ...extraHeaders,
    },
  });
}

function corsPreflight() {
  return new Response(null, {
    status: 204,
    headers: {
      'access-control-allow-origin': '*',
      'access-control-allow-methods': 'GET, POST, OPTIONS',
      'access-control-allow-headers': 'content-type, authorization, idempotency-key',
      'access-control-expose-headers': 'retry-after',
      'access-control-max-age': '86400',
    },
  });
}

/// Bentuk data proyek yang dipakai situs publik: ringkasan donasi plus
/// rencana kerja (RAB, milestone, misi) dan kabar terbaru dari pengurus.
function publicProjectItem(row, fallbackColony) {
  const data = recordData(row);
  return {
    id: row.id,
    slug: data.slug || row.id,
    title: data.title || '',
    description: data.description || '',
    project_type: data.project_type || '',
    colony_code: data.colony_code || fallbackColony || '',
    template_id: data.template_id || null,
    odoo_project_id: data.odoo_project_id || null,
    budget_total: Number(data.budget_total || 0),
    funding_target: Number(data.funding_target || 0),
    funding_raised: Number(data.funding_raised || 0),
    rab: Array.isArray(data.rab_json) ? data.rab_json : [],
    tasks: Array.isArray(data.tasks) ? data.tasks : [],
    missions: Array.isArray(data.missions) ? data.missions : (Array.isArray(data.tasks) ? data.tasks : []),
    milestones: Array.isArray(data.milestones) ? data.milestones : [],
    updates: Array.isArray(data.updates) ? data.updates : [],
    start_date: data.start_date || null,
    end_date: data.end_date || null,
    status: data.status || '',
    cover_image_url: data.cover_image_url || '',
    published_at: data.published_at || null,
    updated_at: row.updated_at || null,
  };
}

async function sarangPublicProjectMap(env, colony = '') {
  try {
    const settings = await loadSettings(env);
    const q = colony ? `?colony=${encodeURIComponent(colony)}` : '';
    const result = await sarangApiCall(env, settings, `/v1/public/projects${q}`, 'GET');
    const items = Array.isArray(result?.items) ? result.items : (Array.isArray(result) ? result : []);
    const map = new Map();
    for (const it of items) {
      const id = Number(it?.id || 0);
      if (Number.isInteger(id) && id > 0) map.set(id, it);
    }
    map._error = null;
    return map;
  } catch (e) {
    const map = new Map();
    map._error = String(e?.message || e).slice(0, 300);
    return map;
  }
}

function enrichPublicProjectItem(item, sarangMap) {
  const oid = Number(item?.odoo_project_id || 0);
  if (!Number.isInteger(oid) || oid <= 0) return { ...item, sarang_linked: false };
  const sp = sarangMap.get(oid);
  if (!sp) return { ...item, sarang_linked: true, sarang_sync: 'not_found' };
  const fundingTarget = Number(sp.target ?? item.funding_target ?? 0);
  const fundingRaised = Number(sp.raised ?? item.funding_raised ?? 0);
  const percent = fundingTarget > 0 ? (fundingRaised / fundingTarget) * 100 : Number(sp.percent ?? item.percent ?? 0);
  return {
    ...item,
    // Sarang Semut (Odoo) adalah sumber angka donasi/target saat proyek terhubung.
    funding_target: fundingTarget,
    funding_raised: fundingRaised,
    budget_total: Number(item.budget_total || 0) || fundingTarget,
    sarang_linked: true,
    sarang_project_id: oid,
    sarang_currency: sp.currency || item.currency || '',
    sarang_percent: percent,
    sarang_colony: sp.colony || item.colony_code || '',
  };
}

async function handlePublicWebsiteProjects(request, env, domain) {
  try { await ensureSchema(env); } catch { /* ignore */ }
  const host = String(domain || '').replace(/^https?:\/\//i, '').split('/')[0].toLowerCase();
  const colony = colonyCodeFromDomain(host);
  let website = null;
  try {
    website = await env.DB.prepare(
      "SELECT * FROM records WHERE collection = 'website' AND deleted = 0 AND (lower(json_extract(data, '$.domain')) = ? OR lower(json_extract(data, '$.colony_code')) = ?) LIMIT 1",
    ).bind(host, colony).first();
  } catch { website = null; }

  // Program buatan ratu/admin (tanpa template Odoo) juga harus tampil di
  // situs publik selama sudah dipublikasikan.
  let sql = "SELECT * FROM records WHERE collection = 'project_activity' AND deleted = 0 AND json_extract(data, '$.is_published') = 1";
  const binds = [];
  if (website) {
    // Program yang dibuat pengurus dari aplikasi belum tentu punya
    // website_id; selama koloninya sama, tetap tampil di situs ini.
    sql += " AND (json_extract(data, '$.website_id') = ? OR (COALESCE(json_extract(data, '$.website_id'), '') = '' AND lower(COALESCE(json_extract(data, '$.colony_code'), '')) = ?))";
    binds.push(website.id, colony);
  } else {
    sql += " AND lower(json_extract(data, '$.colony_code')) = ?";
    binds.push(colony);
  }
  sql += ' ORDER BY updated_at DESC LIMIT 100';
  let rows = { results: [] };
  try {
    rows = binds.length ? await env.DB.prepare(sql).bind(...binds).all() : await env.DB.prepare(sql).all();
  } catch { rows = { results: [] }; }

  const baseItems = (rows.results || []).map((row) => publicProjectItem(row, colony));
  const sarangMap = await sarangPublicProjectMap(env, colony);
  const items = baseItems.map((item) => enrichPublicProjectItem(item, sarangMap));

  // Tambahkan proyek crowdfunding dari Sarang Semut (Odoo) yang belum ada di D1.
  // Ini integrasi aditif: tidak mengurangi item D1, hanya melengkapi.
  const linkedOdooIds = new Set(items.map((it) => Number(it.odoo_project_id || 0)).filter((n) => n > 0));
  for (const [oid, sp] of sarangMap.entries()) {
    if (linkedOdooIds.has(oid)) continue;
    const target = Number(sp.target || 0);
    const raised = Number(sp.raised || 0);
    items.push({
      id: `sarang-${oid}`,
      slug: `sarang-${oid}`,
      title: String(sp.title || `Program #${oid}`),
      description: String(sp.description || ''),
      project_type: 'odoo',
      colony_code: String(sp.colony || colony || ''),
      template_id: null,
      odoo_project_id: oid,
      budget_total: target,
      funding_target: target,
      funding_raised: raised,
      rab: [],
      tasks: [],
      missions: [],
      milestones: [],
      updates: [],
      start_date: null,
      end_date: null,
      status: 'published',
      cover_image_url: '',
      published_at: null,
      updated_at: null,
      sarang_linked: true,
      sarang_project_id: oid,
      sarang_currency: sp.currency || '',
      sarang_percent: target > 0 ? (raised / target) * 100 : Number(sp.percent || 0),
      sarang_colony: sp.colony || colony || '',
      source: 'sarang_odoo',
    });
  }

  return corsJsonBody({ website: website ? recordFromRow(website) : null, items, sarang_integrated: sarangMap.size > 0, sarang_project_count: sarangMap.size, sarang_error: sarangMap._error || null });
}

/// Detail satu proyek publik — dipakai halaman program untuk memuat ulang
/// RAB, milestone, dan kabar terbaru tanpa memuat seluruh daftar program.
async function handlePublicWebsiteProjectDetail(request, env, domain, projectId) {
  try { await ensureSchema(env); } catch { /* ignore */ }
  const host = String(domain || '').replace(/^https?:\/\//i, '').split('/')[0].toLowerCase();
  const colony = colonyCodeFromDomain(host);
  let website = null;
  try {
    website = await env.DB.prepare(
      "SELECT * FROM records WHERE collection = 'website' AND deleted = 0 AND (lower(json_extract(data, '$.domain')) = ? OR lower(json_extract(data, '$.colony_code')) = ?) LIMIT 1",
    ).bind(host, colony).first();
  } catch { website = null; }

  let row = null;
  try {
    row = await env.DB.prepare(
      "SELECT * FROM records WHERE collection = 'project_activity' AND deleted = 0 " +
      "AND (id = ? OR json_extract(data, '$.slug') = ?) AND json_extract(data, '$.is_published') = 1 LIMIT 1",
    ).bind(projectId, projectId).first();
  } catch { row = null; }

  // Fallback integrasi: proyek Sarang Semut (Odoo) yang belum punya record D1.
  if (!row) {
    const sarangId = String(projectId || '').startsWith('sarang-')
      ? Number(String(projectId).slice('sarang-'.length))
      : Number(projectId);
    if (Number.isInteger(sarangId) && sarangId > 0) {
      const sarangMap = await sarangPublicProjectMap(env, colony);
      const sp = sarangMap.get(sarangId);
      if (sp) {
        const target = Number(sp.target || 0);
        const raised = Number(sp.raised || 0);
        const item = {
          id: `sarang-${sarangId}`,
          slug: `sarang-${sarangId}`,
          title: String(sp.title || `Program #${sarangId}`),
          description: String(sp.description || ''),
          project_type: 'odoo',
          colony_code: String(sp.colony || colony || ''),
          template_id: null,
          odoo_project_id: sarangId,
          budget_total: target,
          funding_target: target,
          funding_raised: raised,
          rab: [],
          tasks: [],
          missions: [],
          milestones: [],
          updates: [],
          start_date: null,
          end_date: null,
          status: 'published',
          cover_image_url: '',
          published_at: null,
          updated_at: null,
          sarang_linked: true,
          sarang_project_id: sarangId,
          sarang_currency: sp.currency || '',
          sarang_percent: target > 0 ? (raised / target) * 100 : Number(sp.percent || 0),
          sarang_colony: sp.colony || colony || '',
          source: 'sarang_odoo',
        };
        return corsJsonBody({ website: website ? recordFromRow(website) : null, item, generated_at: new Date().toISOString() }, 200, 'public, max-age=15');
      }
    }
    return corsJsonBody({ detail: 'Program tidak ditemukan.' }, 404, 'no-store');
  }

  const data = recordData(row);
  const itemColony = String(data.colony_code || '').toLowerCase();
  const websiteId = String(data.website_id || '');
  const belongs = website
    ? websiteId === String(website.id) || (!websiteId && (!colony || !itemColony || itemColony === colony))
    : !colony || !itemColony || itemColony === colony;
  if (!belongs) return corsJsonBody({ detail: 'Program bukan milik situs ini.' }, 403, 'no-store');

  const baseItem = publicProjectItem(row, colony);
  const sarangMap = await sarangPublicProjectMap(env, colony || itemColony);
  const item = enrichPublicProjectItem(baseItem, sarangMap);
  return corsJsonBody(
    { website: website ? recordFromRow(website) : null, item, generated_at: new Date().toISOString() },
    200,
    'public, max-age=15',
  );
}

/// Kabar komunitas yang tersimpan di D1 — dipakai saat Odoo mati.
async function publicCommunityItems(env, limit = 60) {
  const rows = await env.DB.prepare(
    "SELECT * FROM records WHERE collection = 'komunitas' AND deleted = 0 ORDER BY updated_at DESC LIMIT ?",
  ).bind(limit).all();
  return (rows.results || []).map((row) => {
    const data = recordData(row);
    return {
      id: row.id,
      title: String(data.name || '').trim(),
      body: String(data.description || data.detail || data.message || '').trim(),
      author: String(data.author || data.user || '').trim(),
      role: String(data.role || data.author_role || '').trim(),
      status: String(data.status || '').trim(),
      updated: data.updated || new Date(row.updated_at || Date.now()).toISOString(),
      updated_at: row.updated_at || null,
    };
  });
}

async function handlePublicCommunity(request, env, domain) {
  try { await ensureSchema(env); } catch { /* ignore */ }
  let items = [];
  try {
    items = await publicCommunityItems(env);
  } catch {
    items = [];
  }
  return corsJsonBody({ items, generated_at: new Date().toISOString() }, 200, 'public, max-age=15');
}

/// Konfirmasi donasi publik — donatur memilih pos anggaran (RAB) / tugas,
/// pengurus memverifikasi transfer lalu mencatatnya ke Odoo.
/// Jembatan Sarang Semut: bila program terhubung ke Odoo (odoo_project_id),
/// intent ini juga diteruskan ke /v1/public/donations agar tercatat di Odoo.
async function handlePublicDonationIntent(request, env, domain) {
  if (request.method === 'OPTIONS') return corsPreflight();
  if (request.method !== 'POST') return corsJsonBody({ detail: 'Metode tidak didukung.' }, 405, 'no-store');
  let body;
  try { body = await request.json(); } catch { return problem(400, 'invalid_json', 'Isi permintaan bukan JSON.'); }
  const data = (body && typeof body.data === 'object' && !Array.isArray(body.data)) ? body.data : body;
  if (!data || typeof data !== 'object' || Array.isArray(data)) return problem(400, 'invalid_data', 'Data harus berupa objek.');

  const projectId = String(data.project_id || '').trim();
  const budgetLine = String(data.budget_line || '').trim().slice(0, 160);
  const task = String(data.task || '').trim().slice(0, 160);
  const amount = Number(data.amount || 0);
  const donorName = String(data.donor_name || '').trim().slice(0, 120);
  const phone = String(data.phone || '').trim().slice(0, 60);
  const note = String(data.note || '').trim().slice(0, 400);

  if (!projectId) return problem(400, 'missing_project', 'Program wajib dipilih.');
  if (!donorName) return problem(400, 'missing_donor', 'Nama donatur wajib diisi.');
  if (!Number.isFinite(amount) || amount <= 0) return problem(400, 'invalid_amount', 'Nominal donasi harus lebih dari 0.');

  const host = String(domain || '').replace(/^https?:\/\//i, '').split('/')[0].toLowerCase();
  const colony = colonyCodeFromDomain(host);

  let projectRow = null;
  try {
    projectRow = await env.DB.prepare(
      "SELECT * FROM records WHERE collection = 'project_activity' AND deleted = 0 AND id = ? AND json_extract(data, '$.is_published') = 1",
    ).bind(projectId).first();
  } catch { projectRow = null; }

  let odooProjectId = 0;
  let projectColony = String(colony || '').toLowerCase();
  let projectData = {};
  if (projectRow) {
    projectData = recordData(projectRow);
    odooProjectId = Number(projectData.odoo_project_id || 0);
    projectColony = String(projectData.colony_code || colony || '').toLowerCase();
  } else {
    // Izinkan proyek Sarang-only (sintetis `sarang-<id>`) agar donasi bisa langsung ke Odoo.
    const sarangId = String(projectId || '').startsWith('sarang-')
      ? Number(String(projectId).slice('sarang-'.length))
      : Number(projectId);
    if (Number.isInteger(sarangId) && sarangId > 0) {
      const sarangMap = await sarangPublicProjectMap(env, colony);
      if (sarangMap.has(sarangId)) {
        odooProjectId = sarangId;
        const sp = sarangMap.get(sarangId) || {};
        projectColony = String(sp.colony || colony || '').toLowerCase();
        projectData = { title: sp.title || '', odoo_project_id: sarangId, colony_code: projectColony };
      } else {
        return problem(404, 'project_not_found', 'Program tidak ditemukan atau belum dipublikasikan.');
      }
    } else {
      return problem(404, 'project_not_found', 'Program tidak ditemukan atau belum dipublikasikan.');
    }
  }

  const record = {
    project_id: projectId,
    odoo_project_id: Number.isInteger(odooProjectId) && odooProjectId > 0 ? odooProjectId : null,
    colony_code: projectColony,
    budget_line: budgetLine,
    task,
    amount,
    donor_name: donorName,
    phone,
    note,
    status: 'pending',
    created_at: new Date().toISOString(),
  };
  const serialized = JSON.stringify(record);
  if (new TextEncoder().encode(serialized).length > MAX_PAYLOAD_BYTES) return problem(413, 'payload_too_large', 'Data melebihi 48 KB.');

  let saved;
  try {
    saved = await writeRecord(env, { collection: 'donation_intent', data: record });
  } catch (error) {
    return problem(500, 'save_failed', String(error?.message || error));
  }

  // Bridge ke Sarang Semut (Odoo) bila proyek sudah terhubung.
  let sarangSync = { status: 'skipped' };
  if (Number.isInteger(odooProjectId) && odooProjectId > 0) {
    try {
      const settings = await loadSettings(env);
      const messageParts = [note, budgetLine ? `Pos RAB: ${budgetLine}` : '', task ? `Tugas: ${task}` : ''].filter(Boolean);
      const payload = {
        colony: projectColony || colony,
        project_id: odooProjectId,
        amount,
        donor_name: donorName,
        donor_phone: phone,
        is_anonymous: false,
        message: messageParts.join(' | ').slice(0, 500),
        transfer_ref: [budgetLine, task].filter(Boolean).join(' / ').slice(0, 120),
        external_ref: `canapena-intent-${saved.id}`,
      };
      const result = await sarangApiCall(env, settings, '/v1/public/donations', 'POST', payload, {
        'Idempotency-Key': `canapena-intent-${saved.id}`,
      });
      sarangSync = { status: 'synced', donation: result?.donation || result || null };
      try {
        await writeRecord(env, { collection: 'donation_intent', id: saved.id, data: { ...record, sarang_sync: sarangSync } });
      } catch { /* best effort */ }
    } catch (error) {
      const ra = error?.retryAfter ? { retry_after: String(error.retryAfter) } : {};
      const detail = error?.payload?.detail || error?.payload?.title || error?.payload?.raw || null;
      sarangSync = { status: 'pending_odoo', error: String(error?.message || error).slice(0, 300), detail: detail ? String(detail).slice(0, 300) : null, ...ra };
      try {
        await writeRecord(env, { collection: 'donation_intent', id: saved.id, data: { ...record, sarang_sync: sarangSync } });
      } catch { /* best effort */ }
    }
  } else {
    sarangSync = { status: 'no_odoo_project' };
  }

  const statusCode = sarangSync.status === 'synced' ? 201 : 200;
  return corsJsonBody({ ok: true, id: saved.id, status: 'pending', sarang_sync: sarangSync }, statusCode, 'no-store');
}

async function handlePublicWebsiteArticles(request, env, domain) {
  try { await ensureSchema(env); } catch { /* ignore */ }
  const host = String(domain || '').replace(/^https?:\/\//i, '').split('/')[0].toLowerCase();
  const colony = colonyCodeFromDomain(host);
  let website = null;
  try {
    website = await env.DB.prepare(
      "SELECT * FROM records WHERE collection = 'website' AND deleted = 0 AND (lower(json_extract(data, '$.domain')) = ? OR lower(json_extract(data, '$.colony_code')) = ?) LIMIT 1",
    ).bind(host, colony).first();
  } catch { website = null; }

  let sql = "SELECT * FROM records WHERE collection = 'blog_post' AND deleted = 0 AND json_extract(data, '$.is_published') = 1";
  const binds = [];
  if (website) {
    sql += " AND json_extract(data, '$.website_id') = ?";
    binds.push(website.id);
  }
  sql += ' ORDER BY updated_at DESC LIMIT 50';
  let rows = { results: [] };
  try {
    rows = binds.length ? await env.DB.prepare(sql).bind(...binds).all() : await env.DB.prepare(sql).all();
  } catch { rows = { results: [] }; }

  const items = (rows.results || []).map((row) => {
    const data = recordData(row);
    return {
      id: row.id,
      title: data.title || data.name || '',
      summary: data.subtitle || data.summary || '',
      body: data.content || data.body_html || '',
      published_at: row.updated_at,
    };
  });
  return corsJsonBody({ website: website ? recordFromRow(website) : null, items });
}

async function handlePublicWebsiteGallery(request, env, domain) {
  try { await ensureSchema(env); } catch { /* ignore */ }
  const host = String(domain || '').replace(/^https?:\/\//i, '').split('/')[0].toLowerCase();
  const colony = colonyCodeFromDomain(host);
  let website = null;
  try {
    website = await env.DB.prepare(
      "SELECT * FROM records WHERE collection = 'website' AND deleted = 0 AND (lower(json_extract(data, '$.domain')) = ? OR lower(json_extract(data, '$.colony_code')) = ?) LIMIT 1",
    ).bind(host, colony).first();
  } catch { website = null; }

  let sql = "SELECT * FROM records WHERE collection = 'web_gallery' AND deleted = 0";
  const binds = [];
  if (website) {
    sql += " AND json_extract(data, '$.website_id') = ?";
    binds.push(website.id);
  }
  sql += ' ORDER BY updated_at DESC LIMIT 50';
  let rows = { results: [] };
  try {
    rows = binds.length ? await env.DB.prepare(sql).bind(...binds).all() : await env.DB.prepare(sql).all();
  } catch { rows = { results: [] }; }

  const items = (rows.results || []).map((row) => {
    const data = recordData(row);
    return {
      id: row.id,
      title: data.title || data.name || '',
      description: data.description || '',
      image_url: data.image_url || data.url || '',
      published_at: row.updated_at,
    };
  });
  return corsJsonBody({ website: website ? recordFromRow(website) : null, items });
}

async function handlePublicWebsiteMap(request, env, domain) {
  try { await ensureSchema(env); } catch { /* ignore */ }
  const host = String(domain || '').replace(/^https?:\/\//i, '').split('/')[0].toLowerCase();
  const colony = colonyCodeFromDomain(host);
  let website = null;
  try {
    website = await env.DB.prepare(
      "SELECT * FROM records WHERE collection = 'website' AND deleted = 0 AND (lower(json_extract(data, '$.domain')) = ? OR lower(json_extract(data, '$.colony_code')) = ?) LIMIT 1",
    ).bind(host, colony).first();
  } catch { website = null; }

  let rows = { results: [] };
  try {
    rows = await env.DB.prepare(
      "SELECT * FROM records WHERE collection = 'peta' AND deleted = 0 ORDER BY updated_at DESC LIMIT 200",
    ).all();
  } catch { rows = { results: [] }; }

  const points = (rows.results || [])
    .map((row) => {
      const data = recordData(row);
      return {
        id: row.id,
        name: String(data.name || 'Titik peta'),
        description: String(data.description || ''),
        lat: Number(data.lat),
        lng: Number(data.lng),
        place: String(data.place || ''),
        colony_code: String(data.colony_code || '').toLowerCase(),
        updated_at: row.updated_at,
      };
    })
    .filter((point) => Number.isFinite(point.lat) && Number.isFinite(point.lng))
    .filter((point) => !point.colony_code || !colony || point.colony_code === colony);

  let programs = 0;
  try {
    const sql =
      "SELECT COUNT(*) AS total FROM records WHERE collection = 'project_activity' AND deleted = 0 " +
      "AND json_extract(data, '$.is_published') = 1 " +
      "AND json_extract(data, '$.template_id') IS NOT NULL AND json_extract(data, '$.template_id') != '' " +
      (website
        ? "AND json_extract(data, '$.website_id') = ?"
        : "AND lower(json_extract(data, '$.colony_code')) = ?");
    const result = await env.DB.prepare(sql).bind(website ? website.id : colony).first();
    programs = Number(result?.total || 0);
  } catch { programs = 0; }

  // Titik peta dikelola dari aplikasi Sarang Semut (koleksi `peta`), sehingga
  // halaman peta di situs Canapena selalu mengikuti data webapp.
  return corsJsonBody({
    website: website ? recordFromRow(website) : null,
    colony: colony || '',
    points,
    stats: { points: points.length, programs },
    generated_at: new Date().toISOString(),
  });
}

async function handlePublicDonation(request, env, domain) {
  try { await ensureSchema(env); } catch { /* ignore */ }
  const host = String(domain || '').replace(/^https?:\/\//i, '').split('/')[0].toLowerCase();
  const colony = colonyCodeFromDomain(host);
  if (!colony) return corsJsonBody({ detail: 'Domain situs tidak dikenal.' }, 400, 'no-store');

  const length = Number(request.headers.get('content-length') || 0);
  if (length > 8_000_000) return corsJsonBody({ detail: 'Berkas terlalu besar.' }, 413, 'no-store');

  let body;
  try {
    body = await request.json();
  } catch {
    return corsJsonBody({ detail: 'Body JSON tidak sah.' }, 400, 'no-store');
  }
  const rawProjectId = String(body?.project_id || '').trim();
  const amount = Number(body?.amount);
  const donorName = String(body?.donor_name || '').trim();
  if (!rawProjectId) {
    return corsJsonBody({ detail: 'Proyek donasi wajib dipilih.' }, 422, 'no-store');
  }
  if (!Number.isFinite(amount) || amount <= 0 || amount > 1_000_000_000_000) {
    return corsJsonBody({ detail: 'Nominal donasi tidak sah.' }, 422, 'no-store');
  }
  if (!donorName) {
    return corsJsonBody({ detail: 'Nama donatur wajib diisi.' }, 422, 'no-store');
  }

  let project = null;
  try {
    project = await env.DB.prepare(
      "SELECT * FROM records WHERE collection = 'project_activity' AND deleted = 0 " +
      "AND (id = ? OR json_extract(data, '$.odoo_project_id') = ?) AND json_extract(data, '$.is_published') = 1 LIMIT 1",
    ).bind(rawProjectId, rawProjectId).first();
  } catch { project = null; }

  let projectData = {};
  let odooProjectId = 0;
  let projectColony = '';
  if (project) {
    projectData = recordData(project);
    odooProjectId = Number(projectData.odoo_project_id || 0);
    projectColony = String(projectData.colony_code || '').toLowerCase();
  } else {
    // Fallback integrasi: izinkan id sintetis Sarang (`sarang-<id>`) atau id Odoo numerik.
    const sarangId = String(rawProjectId || '').startsWith('sarang-')
      ? Number(String(rawProjectId).slice('sarang-'.length))
      : Number(rawProjectId);
    if (Number.isInteger(sarangId) && sarangId > 0) {
      const sarangMap = await sarangPublicProjectMap(env, colony);
      const sp = sarangMap.get(sarangId);
      if (sp) {
        odooProjectId = sarangId;
        projectColony = String(sp.colony || colony || '').toLowerCase();
        projectData = { odoo_project_id: sarangId, colony_code: projectColony };
      }
    }
  }

  if (!Number.isInteger(odooProjectId) || odooProjectId <= 0) {
    if (!project) return corsJsonBody({ detail: 'Proyek ini tidak sedang membuka donasi.' }, 404, 'no-store');
    return corsJsonBody({ detail: 'Proyek ini belum terhubung ke Odoo.' }, 409, 'no-store');
  }
  if (projectColony && projectColony !== colony) {
    return corsJsonBody({ detail: 'Proyek bukan milik situs ini.' }, 403, 'no-store');
  }

  const settings = await loadSettings(env);
  const origin = normalizeOrigin(settings['odoo.url']);
  if (!origin) return corsJsonBody({ detail: 'Odoo belum terhubung.' }, 503, 'no-store');

  const payload = {
    colony,
    project_id: odooProjectId,
    amount,
    donor_name: donorName,
    donor_email: String(body?.donor_email || '').trim(),
    donor_phone: String(body?.donor_phone || '').trim(),
    is_anonymous: Boolean(body?.is_anonymous),
    message: String(body?.message || '').trim(),
    transfer_ref: String(body?.transfer_ref || '').trim(),
    proof: String(body?.proof || ''),
    proof_name: String(body?.proof_name || 'bukti-transfer').trim(),
    proof_type: String(body?.proof_type || '').trim(),
    external_ref: String(body?.external_ref || `web-${Date.now()}-${Math.random().toString(36).slice(2)}`),
  };

  try {
    const idempotencyKey = request.headers.get('Idempotency-Key') || request.headers.get('idempotency-key') || `web-${Date.now()}-${Math.random().toString(36).slice(2)}`;
    const response = await fetchWithTimeout(`${origin}/v1/public/donations`, {
      method: 'POST',
      headers: { 'content-type': 'application/json', accept: 'application/json', 'Idempotency-Key': idempotencyKey },
      body: JSON.stringify(payload),
    }, 30000);
    let result = {};
    try { result = await response.json(); } catch { result = {}; }
    if (!response.ok) {
      const extra = {};
      const ra = response.headers.get('retry-after');
      if (ra) extra['retry-after'] = ra;
      return new Response(JSON.stringify({ detail: result.detail || result.title || 'Donasi belum dapat dicatat.' }), {
        status: response.status >= 400 ? response.status : 422,
        headers: {
          'content-type': 'application/json; charset=utf-8',
          'cache-control': 'no-store',
          'access-control-allow-origin': '*',
          'access-control-expose-headers': 'retry-after',
          ...extra,
        },
      });
    }
    return corsJsonBody({ ok: true, donation: result.donation || result }, 201, 'no-store');
  } catch (error) {
    return corsJsonBody({ detail: `Odoo tidak dapat dihubungi: ${error.message}` }, 502, 'no-store');
  }
}

async function handleWebsites(request, env, url) {
  const session = await currentSession(request, env);
  if (!session) return problem(401, 'unauthenticated', 'Sesi berakhir. Masuk lagi.');
  const settings = await loadSettings(env);

  if (request.method === 'GET') {
    // Sinkron ringan dari Odoo agar website seperti canapena.lokal.or.id muncul.
    if (settings['odoo.url']) {
      try {
        const loginRes = await odooLogin(env, settings);
        if (loginRes.ok) {
          const sites = await odooCall(env, settings, 'website', 'search_read', [[[]], ['id', 'name', 'domain']], { limit: 20 });
          for (const site of sites || []) {
            if (!site.domain) continue;
            const colony = colonyCodeFromDomain(site.domain);
            await upsertOdooRecord(env, 'website', site.id, {
              name: site.name,
              domain: site.domain,
              colony_code: colony,
              public_url: `https://${site.domain}`,
              updated_at: new Date().toISOString(),
            }, new Date().toISOString(), 'website.lazy');
          }
        }
      } catch { /* Odoo tidak tersedia: pakai cache D1 */ }
    }
    const rows = await env.DB.prepare(
      "SELECT * FROM records WHERE deleted = 0 AND collection = 'website' ORDER BY updated_at DESC LIMIT 300",
    ).all();
    let items = (rows.results || []).map(recordFromRow);
    if (session.role === 'ratu') {
      let myColony = null;
      try { myColony = await colonyCodeForSession(env, settings, session); } catch { myColony = null; }
      items = myColony
        ? items.filter((rec) => websiteColonyCode(rec.data) === myColony.toLowerCase())
        : [];
    } else if (session.role !== 'admin') {
      items = [];
    }
    return jsonBody({ items });
  }

  if (request.method === 'POST') {
    if (session.role !== 'admin') return problem(403, 'forbidden', 'Hanya admin yang boleh membuat website.');
    let body;
    try { body = await request.json(); } catch { return problem(400, 'invalid_json', 'Isi permintaan bukan JSON.'); }
    const data = body?.data;
    if (!data || typeof data !== 'object' || Array.isArray(data)) return problem(400, 'invalid_data', 'Data harus berupa objek.');
    const name = String(data.name || '').trim();
    if (!name) return problem(400, 'missing_name', 'Nama website wajib diisi.');
    const serialized = JSON.stringify(data);
    if (new TextEncoder().encode(serialized).length > MAX_PAYLOAD_BYTES) return problem(413, 'payload_too_large', 'Data melebihi 48 KB.');
    const row = await writeRecord(env, { id: body?.id, collection: 'website', data });
    return jsonBody({ record: recordFromRow(row) });
  }

  return problem(405, 'method_not_allowed', 'Metode tidak didukung.');
}

async function handleWebsiteItem(request, env, id) {
  const session = await currentSession(request, env);
  if (!session) return problem(401, 'unauthenticated', 'Sesi berakhir. Masuk lagi.');
  const record = await readWebsiteRecord(env, id);
  if (!record || record.collection !== 'website') return problem(404, 'not_found', 'Website tidak ditemukan.');

  if (request.method === 'GET') {
    const settings = await loadSettings(env);
    if (!(await sessionOwnsWebsite(env, settings, session, recordData(record)))) {
      return problem(403, 'forbidden', 'Website ini bukan milik koloni Anda.');
    }
    return jsonBody({ record: recordFromRow(record) });
  }

  if (request.method === 'PUT') {
    const settings = await loadSettings(env);
    const current = recordData(record);
    if (!(await sessionOwnsWebsite(env, settings, session, current))) {
      return problem(403, 'forbidden', 'Hanya ratu pemilik koloni atau admin yang boleh mengubah website.');
    }
    let body;
    try { body = await request.json(); } catch { return problem(400, 'invalid_json', 'Isi permintaan bukan JSON.'); }
    const data = body?.data;
    if (!data || typeof data !== 'object' || Array.isArray(data)) return problem(400, 'invalid_data', 'Data harus berupa objek.');
    if (session.role !== 'admin') {
      const before = String(current.colony_code || '').trim().toLowerCase();
      const after = String(data.colony_code || current.colony_code || '').trim().toLowerCase();
      if (before && after !== before) return problem(403, 'forbidden', 'Kode koloni website tidak boleh diubah ratu.');
    }
    const serialized = JSON.stringify(data);
    if (new TextEncoder().encode(serialized).length > MAX_PAYLOAD_BYTES) return problem(413, 'payload_too_large', 'Data melebihi 48 KB.');
    const row = await writeRecord(env, { id, collection: 'website', data });
    return jsonBody({ record: recordFromRow(row) });
  }

  if (request.method === 'DELETE') {
    const settings = await loadSettings(env);
    const current = recordData(record);
    if (!(await sessionOwnsWebsite(env, settings, session, current))) {
      return problem(403, 'forbidden', 'Hanya ratu pemilik koloni atau admin yang boleh menghapus website.');
    }
    await removeRecord(env, record);
    return jsonBody({ ok: true });
  }

  return problem(405, 'method_not_allowed', 'Metode tidak didukung.');
}

async function handleWebPages(request, env, url) {
  const session = await currentSession(request, env);
  if (!session) return problem(401, 'unauthenticated', 'Sesi berakhir. Masuk lagi.');

  if (request.method === 'GET') {
    const websiteId = String(url.searchParams.get('website_id') || '').trim();
    let sql = "SELECT * FROM records WHERE deleted = 0 AND collection = 'web_page'";
    const binds = [];
    if (websiteId) { sql += " AND json_extract(data, '$.website_id') = ?"; binds.push(websiteId); }
    sql += ' ORDER BY updated_at DESC LIMIT 300';
    const stmt = binds.length ? env.DB.prepare(sql).bind(...binds) : env.DB.prepare(sql);
    const rows = await stmt.all();
    const settings = await loadSettings(env);
    let items = (rows.results || []).map(recordFromRow);
    items = filterByWebsiteIds(items, await manageableWebsiteIds(env, settings, session));
    return jsonBody({ items });
  }

  if (request.method === 'POST') {
    if (session.role !== 'ratu' && session.role !== 'admin') return problem(403, 'forbidden', 'Hanya ratu/admin yang boleh membuat halaman.');
    let body;
    try { body = await request.json(); } catch { return problem(400, 'invalid_json', 'Isi permintaan bukan JSON.'); }
    const data = body?.data;
    if (!data || typeof data !== 'object' || Array.isArray(data)) return problem(400, 'invalid_data', 'Data harus berupa objek.');
    const title = String(data.title || '').trim();
    if (!title) return problem(400, 'missing_title', 'Judul halaman wajib diisi.');
    const settings = await loadSettings(env);
    if (!(await canManageWebsite(env, settings, session, data.website_id))) {
      return problem(403, 'forbidden', 'Halaman ini bukan milik website koloni Anda.');
    }
    const serialized = JSON.stringify(data);
    if (new TextEncoder().encode(serialized).length > MAX_PAYLOAD_BYTES) return problem(413, 'payload_too_large', 'Data melebihi 48 KB.');
    const row = await writeRecord(env, { id: body?.id, collection: 'web_page', data });
    return jsonBody({ record: recordFromRow(row) });
  }

  return problem(405, 'method_not_allowed', 'Metode tidak didukung.');
}

async function handleWebPageItem(request, env, id, action) {
  const session = await currentSession(request, env);
  if (!session) return problem(401, 'unauthenticated', 'Sesi berakhir. Masuk lagi.');
  const record = await env.DB.prepare('SELECT * FROM records WHERE id = ?').bind(id).first();
  if (!record || record.collection !== 'web_page') return problem(404, 'not_found', 'Halaman tidak ditemukan.');
  const settings = await loadSettings(env);
  if (!(await canManageWebsite(env, settings, session, recordData(record).website_id))) {
    return problem(403, 'forbidden', 'Konten ini bukan milik website koloni Anda.');
  }

  if (action === 'publish' || action === 'unpublish') {
    if (session.role !== 'ratu' && session.role !== 'admin') return problem(403, 'forbidden', 'Hanya ratu/admin.');
    const data = recordData(record);
    data.is_published = action === 'publish';
    if (action === 'publish' && !data.published_at) data.published_at = new Date().toISOString();
    const row = await writeRecord(env, { id, collection: 'web_page', data });
    return jsonBody({ record: recordFromRow(row) });
  }

  if (request.method === 'GET') return jsonBody({ record: recordFromRow(record) });

  if (request.method === 'PUT') {
    if (session.role !== 'ratu' && session.role !== 'admin') return problem(403, 'forbidden', 'Hanya ratu/admin.');
    let body;
    try { body = await request.json(); } catch { return problem(400, 'invalid_json', 'Isi permintaan bukan JSON.'); }
    const data = body?.data;
    if (!data || typeof data !== 'object' || Array.isArray(data)) return problem(400, 'invalid_data', 'Data harus berupa objek.');
    const serialized = JSON.stringify(data);
    if (new TextEncoder().encode(serialized).length > MAX_PAYLOAD_BYTES) return problem(413, 'payload_too_large', 'Data melebihi 48 KB.');
    const row = await writeRecord(env, { id, collection: 'web_page', data });
    return jsonBody({ record: recordFromRow(row) });
  }

  if (request.method === 'DELETE') {
    if (session.role !== 'ratu' && session.role !== 'admin') return problem(403, 'forbidden', 'Hanya ratu/admin.');
    await removeRecord(env, record);
    return jsonBody({ ok: true });
  }

  return problem(405, 'method_not_allowed', 'Metode tidak didukung.');
}

async function handleBlogPosts(request, env, url) {
  const session = await currentSession(request, env);
  if (!session) return problem(401, 'unauthenticated', 'Sesi berakhir. Masuk lagi.');

  if (request.method === 'GET') {
    const websiteId = String(url.searchParams.get('website_id') || '').trim();
    let sql = "SELECT * FROM records WHERE deleted = 0 AND collection = 'blog_post'";
    const binds = [];
    if (websiteId) { sql += " AND json_extract(data, '$.website_id') = ?"; binds.push(websiteId); }
    sql += ' ORDER BY updated_at DESC LIMIT 300';
    const stmt = binds.length ? env.DB.prepare(sql).bind(...binds) : env.DB.prepare(sql);
    const rows = await stmt.all();
    const settings = await loadSettings(env);
    let items = (rows.results || []).map(recordFromRow);
    items = filterByWebsiteIds(items, await manageableWebsiteIds(env, settings, session));
    return jsonBody({ items });
  }

  if (request.method === 'POST') {
    if (session.role !== 'ratu' && session.role !== 'admin') return problem(403, 'forbidden', 'Hanya ratu/admin yang boleh membuat artikel.');
    let body;
    try { body = await request.json(); } catch { return problem(400, 'invalid_json', 'Isi permintaan bukan JSON.'); }
    const data = body?.data;
    if (!data || typeof data !== 'object' || Array.isArray(data)) return problem(400, 'invalid_data', 'Data harus berupa objek.');
    const title = String(data.title || '').trim();
    if (!title) return problem(400, 'missing_title', 'Judul artikel wajib diisi.');
    const settings = await loadSettings(env);
    if (!(await canManageWebsite(env, settings, session, data.website_id))) {
      return problem(403, 'forbidden', 'Artikel ini bukan milik website koloni Anda.');
    }
    const serialized = JSON.stringify(data);
    if (new TextEncoder().encode(serialized).length > MAX_PAYLOAD_BYTES) return problem(413, 'payload_too_large', 'Data melebihi 48 KB.');
    const row = await writeRecord(env, { id: body?.id, collection: 'blog_post', data });
    return jsonBody({ record: recordFromRow(row) });
  }

  return problem(405, 'method_not_allowed', 'Metode tidak didukung.');
}

async function handleBlogPostItem(request, env, id, action) {
  const session = await currentSession(request, env);
  if (!session) return problem(401, 'unauthenticated', 'Sesi berakhir. Masuk lagi.');
  const record = await env.DB.prepare('SELECT * FROM records WHERE id = ?').bind(id).first();
  if (!record || record.collection !== 'blog_post') return problem(404, 'not_found', 'Artikel tidak ditemukan.');
  const settings = await loadSettings(env);
  if (!(await canManageWebsite(env, settings, session, recordData(record).website_id))) {
    return problem(403, 'forbidden', 'Konten ini bukan milik website koloni Anda.');
  }

  if (action === 'publish' || action === 'unpublish') {
    if (session.role !== 'ratu' && session.role !== 'admin') return problem(403, 'forbidden', 'Hanya ratu/admin.');
    const data = recordData(record);
    data.is_published = action === 'publish';
    if (action === 'publish' && !data.published_at) data.published_at = new Date().toISOString();
    const row = await writeRecord(env, { id, collection: 'blog_post', data });
    return jsonBody({ record: recordFromRow(row) });
  }

  if (request.method === 'GET') return jsonBody({ record: recordFromRow(record) });

  if (request.method === 'PUT') {
    if (session.role !== 'ratu' && session.role !== 'admin') return problem(403, 'forbidden', 'Hanya ratu/admin.');
    let body;
    try { body = await request.json(); } catch { return problem(400, 'invalid_json', 'Isi permintaan bukan JSON.'); }
    const data = body?.data;
    if (!data || typeof data !== 'object' || Array.isArray(data)) return problem(400, 'invalid_data', 'Data harus berupa objek.');
    const serialized = JSON.stringify(data);
    if (new TextEncoder().encode(serialized).length > MAX_PAYLOAD_BYTES) return problem(413, 'payload_too_large', 'Data melebihi 48 KB.');
    const row = await writeRecord(env, { id, collection: 'blog_post', data });
    return jsonBody({ record: recordFromRow(row) });
  }

  if (request.method === 'DELETE') {
    if (session.role !== 'ratu' && session.role !== 'admin') return problem(403, 'forbidden', 'Hanya ratu/admin.');
    await removeRecord(env, record);
    return jsonBody({ ok: true });
  }

  return problem(405, 'method_not_allowed', 'Metode tidak didukung.');
}

async function handleWebGalleries(request, env, url) {
  const session = await currentSession(request, env);
  if (!session) return problem(401, 'unauthenticated', 'Sesi berakhir. Masuk lagi.');

  if (request.method === 'GET') {
    const websiteId = String(url.searchParams.get('website_id') || '').trim();
    let sql = "SELECT * FROM records WHERE deleted = 0 AND collection = 'web_gallery'";
    const binds = [];
    if (websiteId) { sql += " AND json_extract(data, '$.website_id') = ?"; binds.push(websiteId); }
    sql += ' ORDER BY updated_at DESC LIMIT 300';
    const stmt = binds.length ? env.DB.prepare(sql).bind(...binds) : env.DB.prepare(sql);
    const rows = await stmt.all();
    const settings = await loadSettings(env);
    let items = (rows.results || []).map(recordFromRow);
    items = filterByWebsiteIds(items, await manageableWebsiteIds(env, settings, session));
    return jsonBody({ items });
  }

  if (request.method === 'POST') {
    if (session.role !== 'ratu' && session.role !== 'admin') return problem(403, 'forbidden', 'Hanya ratu/admin yang boleh membuat galeri.');
    let body;
    try { body = await request.json(); } catch { return problem(400, 'invalid_json', 'Isi permintaan bukan JSON.'); }
    const data = body?.data;
    if (!data || typeof data !== 'object' || Array.isArray(data)) return problem(400, 'invalid_data', 'Data harus berupa objek.');
    const title = String(data.title || '').trim();
    if (!title) return problem(400, 'missing_title', 'Judul galeri wajib diisi.');
    const settings = await loadSettings(env);
    if (!(await canManageWebsite(env, settings, session, data.website_id))) {
      return problem(403, 'forbidden', 'Galeri ini bukan milik website koloni Anda.');
    }
    const serialized = JSON.stringify(data);
    if (new TextEncoder().encode(serialized).length > MAX_PAYLOAD_BYTES) return problem(413, 'payload_too_large', 'Data melebihi 48 KB.');
    const row = await writeRecord(env, { id: body?.id, collection: 'web_gallery', data });
    return jsonBody({ record: recordFromRow(row) });
  }

  return problem(405, 'method_not_allowed', 'Metode tidak didukung.');
}

async function handleWebGalleryItem(request, env, id, action) {
  const session = await currentSession(request, env);
  if (!session) return problem(401, 'unauthenticated', 'Sesi berakhir. Masuk lagi.');
  const record = await env.DB.prepare('SELECT * FROM records WHERE id = ?').bind(id).first();
  if (!record || record.collection !== 'web_gallery') return problem(404, 'not_found', 'Galeri tidak ditemukan.');
  const settings = await loadSettings(env);
  if (!(await canManageWebsite(env, settings, session, recordData(record).website_id))) {
    return problem(403, 'forbidden', 'Konten ini bukan milik website koloni Anda.');
  }

  if (action === 'publish' || action === 'unpublish') {
    if (session.role !== 'ratu' && session.role !== 'admin') return problem(403, 'forbidden', 'Hanya ratu/admin.');
    const data = recordData(record);
    data.is_published = action === 'publish';
    if (action === 'publish' && !data.published_at) data.published_at = new Date().toISOString();
    const row = await writeRecord(env, { id, collection: 'web_gallery', data });
    return jsonBody({ record: recordFromRow(row) });
  }

  if (request.method === 'GET') return jsonBody({ record: recordFromRow(record) });

  if (request.method === 'PUT') {
    if (session.role !== 'ratu' && session.role !== 'admin') return problem(403, 'forbidden', 'Hanya ratu/admin.');
    let body;
    try { body = await request.json(); } catch { return problem(400, 'invalid_json', 'Isi permintaan bukan JSON.'); }
    const data = body?.data;
    if (!data || typeof data !== 'object' || Array.isArray(data)) return problem(400, 'invalid_data', 'Data harus berupa objek.');
    const serialized = JSON.stringify(data);
    if (new TextEncoder().encode(serialized).length > MAX_PAYLOAD_BYTES) return problem(413, 'payload_too_large', 'Data melebihi 48 KB.');
    const row = await writeRecord(env, { id, collection: 'web_gallery', data });
    return jsonBody({ record: recordFromRow(row) });
  }

  if (request.method === 'DELETE') {
    if (session.role !== 'ratu' && session.role !== 'admin') return problem(403, 'forbidden', 'Hanya ratu/admin.');
    await removeRecord(env, record);
    return jsonBody({ ok: true });
  }

  return problem(405, 'method_not_allowed', 'Metode tidak didukung.');
}

async function handleProjectActivities(request, env, url) {
  const session = await currentSession(request, env);
  if (!session) return problem(401, 'unauthenticated', 'Sesi berakhir. Masuk lagi.');

  if (request.method === 'GET') {
    const websiteId = String(url.searchParams.get('website_id') || '').trim();
    const colonyCode = String(url.searchParams.get('colony_code') || '').trim();
    let sql = "SELECT * FROM records WHERE deleted = 0 AND collection = 'project_activity'";
    const binds = [];
    if (websiteId) { sql += " AND json_extract(data, '$.website_id') = ?"; binds.push(websiteId); }
    if (colonyCode) { sql += " AND json_extract(data, '$.colony_code') = ?"; binds.push(colonyCode); }
    sql += ' ORDER BY updated_at DESC LIMIT 300';
    const stmt = binds.length ? env.DB.prepare(sql).bind(...binds) : env.DB.prepare(sql);
    const rows = await stmt.all();
    const settings = await loadSettings(env);
    let items = (rows.results || []).map(recordFromRow);
    items = filterByWebsiteIds(items, await manageableWebsiteIds(env, settings, session));
    return jsonBody({ items });
  }

  if (request.method === 'POST') {
    if (session.role !== 'ratu' && session.role !== 'admin') return problem(403, 'forbidden', 'Hanya ratu/admin yang boleh mengelola proyek.');
    let body;
    try { body = await request.json(); } catch { return problem(400, 'invalid_json', 'Isi permintaan bukan JSON.'); }
    const data = body?.data;
    if (!data || typeof data !== 'object' || Array.isArray(data)) return problem(400, 'invalid_data', 'Data harus berupa objek.');
    const settings = await loadSettings(env);
    if (session.role === 'ratu') {
      const myColony = await colonyCodeForSession(env, settings, session);
      const dataColony = String(data.colony_code || '').trim().toUpperCase();
      if (dataColony && myColony && dataColony !== myColony) return problem(403, 'forbidden', 'Proyek bukan dari koloni Anda.');
    }
    if (data.website_id && !(await canManageWebsite(env, settings, session, data.website_id))) {
      return problem(403, 'forbidden', 'Proyek ini bukan milik website koloni Anda.');
    }
    const title = String(data.title || '').trim();
    if (!title) return problem(400, 'missing_title', 'Judul proyek wajib diisi.');
    const serialized = JSON.stringify(data);
    if (new TextEncoder().encode(serialized).length > MAX_PAYLOAD_BYTES) return problem(413, 'payload_too_large', 'Data melebihi 48 KB.');
    const row = await writeRecord(env, { id: body?.id, collection: 'project_activity', data });
    if (data.is_published) {
      await broadcastLive(env, `project:${row.id}`, {
        type: 'project',
        item: publicProjectItem(row, String(data.colony_code || '')),
      });
    }
    return jsonBody({ record: recordFromRow(row) });
  }

  return problem(405, 'method_not_allowed', 'Metode tidak didukung.');
}

async function handleProjectActivityItem(request, env, id, action) {
  const session = await currentSession(request, env);
  if (!session) return problem(401, 'unauthenticated', 'Sesi berakhir. Masuk lagi.');
  const record = await env.DB.prepare('SELECT * FROM records WHERE id = ?').bind(id).first();
  if (!record || record.collection !== 'project_activity') return problem(404, 'not_found', 'Proyek tidak ditemukan.');
  const settings = await loadSettings(env);
  if (!(await canManageWebsite(env, settings, session, recordData(record).website_id))) {
    return problem(403, 'forbidden', 'Konten ini bukan milik website koloni Anda.');
  }

  if (action === 'publish' || action === 'unpublish') {
    if (session.role !== 'ratu' && session.role !== 'admin') return problem(403, 'forbidden', 'Hanya ratu/admin.');
    const data = recordData(record);
    data.is_published = action === 'publish';
    if (action === 'publish' && !data.published_at) data.published_at = new Date().toISOString();
    const row = await writeRecord(env, { id, collection: 'project_activity', data });
    if (data.is_published) {
      await broadcastLive(env, `project:${id}`, {
        type: 'project',
        item: publicProjectItem(row, String(data.colony_code || '')),
      });
    }
    return jsonBody({ record: recordFromRow(row) });
  }

  if (request.method === 'GET') return jsonBody({ record: recordFromRow(record) });

  if (request.method === 'PUT') {
    if (session.role !== 'ratu' && session.role !== 'admin') return problem(403, 'forbidden', 'Hanya ratu/admin.');
    let body;
    try { body = await request.json(); } catch { return problem(400, 'invalid_json', 'Isi permintaan bukan JSON.'); }
    const data = body?.data;
    if (!data || typeof data !== 'object' || Array.isArray(data)) return problem(400, 'invalid_data', 'Data harus berupa objek.');
    const settings = await loadSettings(env);
    if (session.role === 'ratu') {
      const myColony = await colonyCodeForSession(env, settings, session);
      const dataColony = String(data.colony_code || '').trim().toUpperCase();
      if (dataColony && myColony && dataColony !== myColony) return problem(403, 'forbidden', 'Proyek bukan dari koloni Anda.');
    }
    if (data.website_id && !(await canManageWebsite(env, settings, session, data.website_id))) {
      return problem(403, 'forbidden', 'Proyek ini bukan milik website koloni Anda.');
    }
    const serialized = JSON.stringify(data);
    if (new TextEncoder().encode(serialized).length > MAX_PAYLOAD_BYTES) return problem(413, 'payload_too_large', 'Data melebihi 48 KB.');
    const row = await writeRecord(env, { id, collection: 'project_activity', data });
    if (data.is_published) {
      await broadcastLive(env, `project:${id}`, {
        type: 'project',
        item: publicProjectItem(row, String(data.colony_code || '')),
      });
    }
    return jsonBody({ record: recordFromRow(row) });
  }

  if (request.method === 'DELETE') {
    if (session.role !== 'ratu' && session.role !== 'admin') return problem(403, 'forbidden', 'Hanya ratu/admin.');
    await removeRecord(env, record);
    await broadcastLive(env, `project:${id}`, { type: 'project-removed', id });
    return jsonBody({ ok: true });
  }

  return problem(405, 'method_not_allowed', 'Metode tidak didukung.');
}

async function colonyCodeForSession(env, settings, session) {
  try {
    const employees = await odooCall(env, settings, 'hr.employee', 'search_read', [[['user_id.login', '=', session.login]], ['department_id']], { limit: 1 });
    if (Array.isArray(employees) && employees.length && employees[0].department_id) {
      const deptId = Array.isArray(employees[0].department_id) ? employees[0].department_id[0] : employees[0].department_id;
      const depts = await odooCall(env, settings, 'hr.department', 'read', [[deptId], ['sarang_code']]);
      if (Array.isArray(depts) && depts.length) return (depts[0].sarang_code || '').toUpperCase();
    }
  } catch { /* ignore */ }
  return null;
}


async function handleSarangProjectTemplateUpdate(request, env, templateId) {
  const session = await currentSession(request, env);
  if (!session) return problem(401, 'unauthenticated', 'Sesi berakhir. Masuk lagi.');
  if (session.role !== 'ratu' && session.role !== 'admin') return problem(403, 'forbidden', 'Hanya ratu/admin.');
  const settings = await loadSettings(env);
  const loginRes = await odooLogin(env, settings);
  if (!loginRes.ok) return problem(503, 'odoo_unavailable', loginRes.message);

  let body = {};
  try { body = await request.json(); } catch { body = {}; }

  let tpl;
  try {
    const rows = await odooCall(env, settings, 'project.project', 'read', [[Number(templateId)], ['id', 'name', 'is_template']]);
    tpl = Array.isArray(rows) && rows.length ? rows[0] : null;
  } catch (e) {
    return problem(500, 'odoo_error', String(e));
  }
  if (!tpl || !tpl.is_template) return problem(404, 'not_found', 'Template project tidak ditemukan.');

  const vals = {};
  if (body?.name) vals.name = String(body.name).trim();
  if (body?.description !== undefined) vals.description = body.description ? String(body.description).trim() : false;
  if (body?.date_start) vals.date_start = String(body.date_start);
  if (body?.date) vals.date = String(body.date);
  if (Object.keys(vals).length) {
    try {
      await odooCall(env, settings, 'project.project', 'write', [[Number(templateId)], vals]);
    } catch (e) {
      return problem(500, 'update_failed', String(e));
    }
  }

  // Tasks
  if (Array.isArray(body?.tasks)) {
    for (const t of body.tasks) {
      const taskVals = {};
      if (t?.name) taskVals.name = String(t.name).trim();
      if (t?.allocated_hours !== undefined) taskVals.allocated_hours = Number(t.allocated_hours || 0);
      if (t?.date_deadline) taskVals.date_deadline = String(t.date_deadline);
      if (t?.id) {
        try { await odooCall(env, settings, 'project.task', 'write', [[Number(t.id)], taskVals]); } catch (e) { return problem(500, 'task_update_failed', String(e)); }
      } else if (taskVals.name) {
        taskVals.project_id = Number(templateId);
        try { await odooCall(env, settings, 'project.task', 'create', [taskVals]); } catch (e) { return problem(500, 'task_create_failed', String(e)); }
      }
    }
  }

  // Milestones
  if (Array.isArray(body?.milestones)) {
    for (const m of body.milestones) {
      const msVals = {};
      if (m?.name) msVals.name = String(m.name).trim();
      if (m?.deadline) msVals.deadline = String(m.deadline);
      if (m?.sequence !== undefined) msVals.sequence = Number(m.sequence || 0);
      if (m?.id) {
        try { await odooCall(env, settings, 'project.milestone', 'write', [[Number(m.id)], msVals]); } catch (e) { return problem(500, 'milestone_update_failed', String(e)); }
      } else if (msVals.name) {
        msVals.project_id = Number(templateId);
        try { await odooCall(env, settings, 'project.milestone', 'create', [msVals]); } catch (e) { return problem(500, 'milestone_create_failed', String(e)); }
      }
    }
  }

  // RAB lines (budget.lines planned_amount)
  if (Array.isArray(body?.rab)) {
    for (const r of body.rab) {
      if (!r?.id) continue;
      const rabVals = {};
      if (r?.planned_amount !== undefined) rabVals.planned_amount = Number(r.planned_amount || 0);
      if (Object.keys(rabVals).length) {
        try { await odooCall(env, settings, 'budget.lines', 'write', [[Number(r.id)], rabVals]); } catch (e) { return problem(500, 'rab_update_failed', String(e)); }
      }
    }
  }

  return jsonBody({ ok: true, id: Number(templateId) });
}

async function handleSarangMemberships(request, env, url) {
  const session = await currentSession(request, env);
  if (!session) return problem(401, 'unauthenticated', 'Sesi berakhir. Masuk lagi.');
  if (session.role !== 'ratu' && session.role !== 'admin' && session.role !== 'semut') {
    return problem(403, 'forbidden', 'Akses ditolak.');
  }
  const settings = await loadSettings(env);
  const loginRes = await odooLogin(env, settings);
  if (!loginRes.ok) return problem(503, 'odoo_unavailable', loginRes.message);

  const colonyParam = String(url.searchParams.get('colony_code') || '').trim().toUpperCase();
  const statusParam = String(url.searchParams.get('status') || '').trim();
  const myColony = await colonyCodeForSession(env, settings, session);
  if (session.role === 'ratu' && !myColony) return problem(403, 'forbidden', 'Koloni ratu tidak ditemukan.');

  let colonyCode = colonyParam;
  if ((session.role === 'ratu' || session.role === 'admin') && myColony) {
    if (session.role === 'ratu' && !myColony) return problem(403, 'forbidden', 'Koloni ratu tidak ditemukan.');
    colonyCode = myColony;
  } else if (session.role === 'semut') {
    // semut hanya melihat miliknya sendiri
    colonyCode = myColony || colonyParam;
  }

  const domain = [];
  if (colonyCode) {
    const depts = await odooCall(env, settings, 'hr.department', 'search', [[['sarang_code', '=', colonyCode.toLowerCase()]], { limit: 1 }]);
    if (Array.isArray(depts) && depts.length) domain.push(['department_id', '=', depts[0]]);
  }
  if (statusParam) domain.push(['status', '=', statusParam]);
  if (session.role === 'semut') {
    // filter by employee of current user
    const emps = await odooCall(env, settings, 'hr.employee', 'search', [[['user_id.login', '=', session.login]], { limit: 1 }]);
    if (Array.isArray(emps) && emps.length) domain.push(['employee_id', '=', emps[0]]);
  }

  let rows = [];
  try {
    rows = await odooCall(env, settings, 'sarang.membership', 'search_read', [domain, ['id', 'employee_id', 'user_id', 'department_id', 'kind', 'status', 'role_code', 'approval_mode', 'valid_until', 'create_date', 'decision_note']], { limit: 200, order: 'create_date desc' });
  } catch (e) {
    return problem(500, 'odoo_error', String(e));
  }
  return jsonBody({ items: Array.isArray(rows) ? rows : [] });
}

const MEMBERSHIP_ROLE_GROUPS = {
  member: ['Sarang Semut: Member', 'Semut (member)'],
  kasir: ['Sarang Semut: Kasir'],
  surveyor: ['Sarang Semut: Surveyor'],
  kurir: ['Sarang Semut: Kurir'],
  steward: ['Sarang Semut: Ratu Koloni', 'Steward (Ratu)'],
  admin: ['Sarang Semut: Admin', 'Admin platform'],
};

async function odooRoleGroupId(env, settings, roleCode) {
  const names = MEMBERSHIP_ROLE_GROUPS[roleCode];
  if (!names) return null;
  for (const name of names) {
    const ids = await odooCall(env, settings, 'res.groups', 'search', [[['name', '=', name]], { limit: 1 }]);
    if (Array.isArray(ids) && ids.length) return ids[0];
  }
  return null;
}

async function applyOdooRoleGroup(env, settings, userId, roleCode) {
  const targetId = await odooRoleGroupId(env, settings, roleCode);
  if (!targetId) throw new Error(`Grup Odoo untuk peran "${roleCode}" tidak ditemukan.`);
  const users = await odooCall(env, settings, 'res.users', 'read', [[userId], ['group_ids']]);
  const current = (Array.isArray(users) && users.length ? users[0].group_ids : []) || [];
  const roleGroups = await odooCall(env, settings, 'res.groups', 'search', [[
    '|', ['name', 'like', 'Sarang Semut:'], ['privilege_id.name', '=', 'Sarang Semut'],
  ]]);
  const roleGroupIds = new Set(Array.isArray(roleGroups) ? roleGroups : []);
  const commands = current.filter((gid) => roleGroupIds.has(gid)).map((gid) => [3, gid]);
  commands.push([4, targetId]);
  await odooCall(env, settings, 'res.users', 'write', [[userId], { group_ids: commands }]);
}

async function handleSarangMembershipItem(request, env, id, action) {
  const session = await currentSession(request, env);
  if (!session) return problem(401, 'unauthenticated', 'Sesi berakhir. Masuk lagi.');
  if (session.role !== 'ratu' && session.role !== 'admin') {
    return problem(403, 'forbidden', 'Hanya ratu/admin yang boleh memutuskan.');
  }
  const settings = await loadSettings(env);
  const loginRes = await odooLogin(env, settings);
  if (!loginRes.ok) return problem(503, 'odoo_unavailable', loginRes.message);

  // fetch membership to validate colony
  let mems;
  try {
    mems = await odooCall(env, settings, 'sarang.membership', 'read', [[Number(id)], ['id', 'department_id', 'employee_id']]);
  } catch (e) {
    return problem(500, 'odoo_error', String(e));
  }
  if (!Array.isArray(mems) || !mems.length) return problem(404, 'not_found', 'Membership tidak ditemukan.');
  const mem = mems[0];
  const deptId = Array.isArray(mem.department_id) ? mem.department_id[0] : mem.department_id;
  const depts = await odooCall(env, settings, 'hr.department', 'read', [[deptId], ['sarang_code']]);
  const memColony = (Array.isArray(depts) && depts.length) ? String(depts[0].sarang_code || '').toUpperCase() : '';

  const myColony = await colonyCodeForSession(env, settings, session);
  if (session.role === 'ratu' && myColony && memColony && myColony !== memColony) {
    return problem(403, 'forbidden', 'Membership bukan dari koloni Anda.');
  }

  let body = {};
  try { body = await request.json(); } catch { body = {}; }

  try {
    if (action === 'approve') {
      const roleCode = String(body?.role_code || 'member').trim();
      if (!Object.prototype.hasOwnProperty.call(MEMBERSHIP_ROLE_GROUPS, roleCode)) {
        return problem(422, 'invalid_role', `Peran "${roleCode}" tidak didukung.`);
      }
      const note = body?.note ? String(body.note) : null;
      // Odoo hanya menerima member/steward/admin pada sarang.membership.role_code.
      const membershipRole = roleCode === 'steward' || roleCode === 'admin' ? roleCode : 'member';
      await odooCall(env, settings, 'sarang.membership', 'write', [[[Number(id)], { role_code: membershipRole }]]);
      await odooCall(env, settings, 'sarang.membership', 'action_approve', [[Number(id)]], note ? { note } : {});

      // Peran aplikasi (kasir/surveyor/kurir) dipetakan ke grup Odoo, bukan role_code.
      const empId = Array.isArray(mem.employee_id) ? mem.employee_id[0] : mem.employee_id;
      if (empId) {
        const employees = await odooCall(env, settings, 'hr.employee', 'read', [[empId], ['user_id']]);
        const userId = Array.isArray(employees) && employees.length && employees[0].user_id
          ? (Array.isArray(employees[0].user_id) ? employees[0].user_id[0] : employees[0].user_id)
          : null;
        if (userId) await applyOdooRoleGroup(env, settings, userId, roleCode);
      }
    } else if (action === 'reject') {
      const note = body?.note ? String(body.note) : null;
      await odooCall(env, settings, 'sarang.membership', 'action_reject', [[Number(id)]], note ? { note } : {});
    } else if (action === 'block') {
      const note = body?.note ? String(body.note) : null;
      await odooCall(env, settings, 'sarang.membership', 'action_block', [[Number(id)]], note ? { note } : {});
    } else {
      return problem(405, 'method_not_allowed', 'Aksi tidak dikenal.');
    }
  } catch (e) {
    return problem(500, 'odoo_error', String(e));
  }

  // return updated
  const updated = await odooCall(env, settings, 'sarang.membership', 'read', [[Number(id)], ['id', 'employee_id', 'user_id', 'department_id', 'kind', 'status', 'role_code', 'approval_mode', 'valid_until', 'decision_note']]);
  return jsonBody({ record: Array.isArray(updated) ? updated[0] : updated });
}

async function handleSarangDonations(request, env, url) {
  const session = await currentSession(request, env);
  if (!session) return problem(401, 'unauthenticated', 'Sesi berakhir. Masuk lagi.');
  if (session.role !== 'ratu' && session.role !== 'admin') return problem(403, 'forbidden', 'Hanya ratu/admin.');
  const settings = await loadSettings(env);
  const loginRes = await odooLogin(env, settings);
  if (!loginRes.ok) return problem(503, 'odoo_unavailable', loginRes.message);

  const myColony = await colonyCodeForSession(env, settings, session);
  if (session.role === 'ratu' && !myColony) return problem(403, 'forbidden', 'Koloni ratu tidak ditemukan.');

  if (request.method === 'POST') {
    let body = {};
    try { body = await request.json(); } catch { body = {}; }
    try {
      const result = await sarangApiCall(env, settings, '/v1/donations', 'POST', body);
      return jsonBody(result);
    } catch (error) {
      return problem(error.status || 502, 'sarang_api_error', String(error.message || error), error.retryAfter ? { 'retry-after': String(error.retryAfter) } : {});
    }
  }

  const stateParam = String(url.searchParams.get('state') || '').trim();
  const projectParam = String(url.searchParams.get('project_id') || '').trim();
  const query = [];
  if (stateParam) query.push(`state=${encodeURIComponent(stateParam)}`);
  if (projectParam) query.push(`project_id=${encodeURIComponent(projectParam)}`);
  const path = query.length ? `/v1/donations?${query.join('&')}` : '/v1/donations';

  let result;
  try {
    result = await sarangApiCall(env, settings, path, 'GET');
  } catch (error) {
    return problem(error.status || 502, 'sarang_api_error', String(error.message || error), error.retryAfter ? { 'retry-after': String(error.retryAfter) } : {});
  }
  const items = Array.isArray(result?.items) ? result.items : (Array.isArray(result) ? result : []);
  const filtered = (session.role === 'ratu' && myColony)
    ? items.filter((item) => String(item.colony || '').toUpperCase() === myColony)
    : items;
  return jsonBody({ items: filtered, next_cursor: result?.next_cursor || null });
}

async function handleSarangDonationItem(request, env, id, action) {
  const session = await currentSession(request, env);
  if (!session) return problem(401, 'unauthenticated', 'Sesi berakhir. Masuk lagi.');
  if (session.role !== 'ratu' && session.role !== 'admin') return problem(403, 'forbidden', 'Hanya ratu/admin.');
  const settings = await loadSettings(env);
  const loginRes = await odooLogin(env, settings);
  if (!loginRes.ok) return problem(503, 'odoo_unavailable', loginRes.message);

  const myColony = await colonyCodeForSession(env, settings, session);
  if (session.role === 'ratu' && !myColony) return problem(403, 'forbidden', 'Koloni ratu tidak ditemukan.');

  // enforce colony ownership for ratu by reading the donation first
  if (session.role === 'ratu') {
    let detail;
    try {
      detail = await sarangApiCall(env, settings, `/v1/donations/${encodeURIComponent(id)}`, 'GET');
    } catch (error) {
      return problem(error.status || 502, 'sarang_api_error', String(error.message || error), error.retryAfter ? { 'retry-after': String(error.retryAfter) } : {});
    }
    if (String(detail?.colony || '').toUpperCase() !== myColony) {
      return problem(403, 'forbidden', 'Donasi bukan dari koloni Anda.');
    }
  }

  let body = null;
  if (request.method !== 'GET' && request.method !== 'DELETE') {
    try { body = await request.json(); } catch { body = {}; }
  }

  const method = action === 'detail' ? 'GET' : 'POST';
  const path = action === 'detail'
    ? `/v1/donations/${encodeURIComponent(id)}`
    : `/v1/donations/${encodeURIComponent(id)}/${action}`;

  try {
    const result = await sarangApiCall(env, settings, path, method, body);
    return jsonBody(result);
  } catch (error) {
    return problem(error.status || 502, 'sarang_api_error', String(error.message || error), error.retryAfter ? { 'retry-after': String(error.retryAfter) } : {});
  }
}

async function handleSarangProjectTemplates(request, env, url) {
  const session = await currentSession(request, env);
  if (!session) return problem(401, 'unauthenticated', 'Sesi berakhir. Masuk lagi.');
  if (session.role !== 'ratu' && session.role !== 'admin') return problem(403, 'forbidden', 'Hanya ratu/admin.');
  const settings = await loadSettings(env);
  const loginRes = await odooLogin(env, settings);
  if (!loginRes.ok) return problem(503, 'odoo_unavailable', loginRes.message);

  let templates = [];
  try {
    templates = await odooCall(env, settings, 'project.project', 'search_read', [[['is_template', '=', true]], ['id', 'name', 'description', 'date_start', 'date', 'account_id']], { limit: 100, order: 'name' });
  } catch (e) {
    return problem(500, 'odoo_error', String(e));
  }
  const items = [];
  for (const tpl of templates || []) {
    const tasks = await odooCall(env, settings, 'project.task', 'search_read', [[['project_id', '=', tpl.id]], ['id', 'name', 'allocated_hours', 'date_deadline', 'milestone_id']], { order: 'sequence, id' });
    const milestones = await odooCall(env, settings, 'project.milestone', 'search_read', [[['project_id', '=', tpl.id]], ['id', 'name', 'deadline', 'sequence']], { order: 'sequence, id' });
    let rabTotal = 0;
    let budgetName = null;
    let rabLines = [];
    const accountId = Array.isArray(tpl.account_id) ? tpl.account_id[0] : tpl.account_id;
    if (accountId) {
      const budgets = await odooCall(env, settings, 'budget.budget', 'search_read', [[['budget_line.analytic_account_id', '=', accountId]], ['name']], { limit: 1 });
      if (Array.isArray(budgets) && budgets.length) {
        budgetName = budgets[0].name;
        const lines = await odooCall(env, settings, 'budget.lines', 'search_read', [[['budget_id', '=', budgets[0].id], ['analytic_account_id', '=', accountId]], ['general_budget_id', 'planned_amount']]);
        rabLines = (lines || []).map((line) => {
          const post = Array.isArray(line.general_budget_id) ? line.general_budget_id[1] : line.general_budget_id;
          return { name: post || 'Lain-lain', planned_amount: Number(line.planned_amount || 0) };
        });
        rabTotal = rabLines.reduce((sum, line) => sum + line.planned_amount, 0);
      }
    }
    items.push({
      ...tpl,
      tasks: Array.isArray(tasks) ? tasks : [],
      milestones: Array.isArray(milestones) ? milestones : [],
      task_count: Array.isArray(tasks) ? tasks.length : 0,
      milestone_count: Array.isArray(milestones) ? milestones.length : 0,
      budget_name: budgetName,
      rab_total: rabTotal,
      rab_lines: rabLines,
    });
  }
  return jsonBody({ items });
}

async function handleSarangProjectTemplateCreate(request, env, templateId) {
  const session = await currentSession(request, env);
  if (!session) return problem(401, 'unauthenticated', 'Sesi berakhir. Masuk lagi.');
  if (session.role !== 'ratu' && session.role !== 'admin') return problem(403, 'forbidden', 'Hanya ratu/admin.');
  const settings = await loadSettings(env);
  const loginRes = await odooLogin(env, settings);
  if (!loginRes.ok) return problem(503, 'odoo_unavailable', loginRes.message);

  let body = {};
  try { body = await request.json(); } catch { body = {}; }
  const name = String(body?.name || '').trim();
  if (!name) return problem(422, 'validation_failed', 'name wajib.');

  // Validasi koloni untuk ratu
  if (session.role === 'ratu') {
    const myColony = await colonyCodeForSession(env, settings, session);
    if (!myColony) return problem(403, 'forbidden', 'Koloni ratu tidak ditemukan.');
    const depts = await odooCall(env, settings, 'hr.department', 'search', [[['sarang_code', '=', myColony.toLowerCase()]], { limit: 1 }]);
    if (!Array.isArray(depts) || !depts.length) return problem(404, 'colony_not_found', 'Koloni tidak ditemukan.');
  }

  let tpl;
  try {
    const rows = await odooCall(env, settings, 'project.project', 'read', [[Number(templateId)], ['id', 'name', 'is_template', 'account_id', 'company_id']]);
    tpl = Array.isArray(rows) && rows.length ? rows[0] : null;
  } catch (e) {
    return problem(500, 'odoo_error', String(e));
  }
  if (!tpl || !tpl.is_template) return problem(404, 'not_found', 'Template project tidak ditemukan.');

  const values = { name, is_template: false };
  if (body?.date_start) values.date_start = String(body.date_start);
  if (body?.date) values.date = String(body.date);

  let projectId;
  try {
    projectId = await odooCall(env, settings, 'project.project', 'action_create_from_template', [[Number(templateId)], values]);
  } catch (e) {
    return problem(500, 'create_failed', String(e));
  }

  // Beri project analytic account sendiri + salin RAB template ke akun tersebut.
  let analyticAccountId = null;
  let budgetId = null;
  let rabTotal = 0;
  const tplAccount = Array.isArray(tpl.account_id) ? tpl.account_id[0] : tpl.account_id;
  if (tplAccount) {
    try {
      const accounts = await odooCall(env, settings, 'account.analytic.account', 'read', [[tplAccount], ['name', 'plan_id', 'company_id']]);
      const src = Array.isArray(accounts) && accounts.length ? accounts[0] : {};
      const planId = Array.isArray(src.plan_id) ? src.plan_id[0] : src.plan_id;
      const companyId = Array.isArray(src.company_id) ? src.company_id[0] : src.company_id;
      analyticAccountId = await odooCall(env, settings, 'account.analytic.account', 'create', [{
        name: `${name}`,
        plan_id: planId,
        company_id: companyId,
      }]);
      await odooCall(env, settings, 'project.project', 'write', [[projectId], { account_id: analyticAccountId }]);

      const budgets = await odooCall(env, settings, 'budget.budget', 'search_read', [[['budget_line.analytic_account_id', '=', tplAccount]], ['name', 'date_from', 'date_to', 'company_id']], { limit: 1 });
      if (Array.isArray(budgets) && budgets.length) {
        const srcBudget = budgets[0];
        const lines = await odooCall(env, settings, 'budget.lines', 'search_read', [[['budget_id', '=', srcBudget.id], ['analytic_account_id', '=', tplAccount]], ['general_budget_id', 'planned_amount', 'date_from', 'date_to']]);
        const budgetCompany = Array.isArray(srcBudget.company_id) ? srcBudget.company_id[0] : srcBudget.company_id;
        budgetId = await odooCall(env, settings, 'budget.budget', 'create', [{
          name: `RAB — ${name}`,
          company_id: budgetCompany || (Array.isArray(tpl.company_id) ? tpl.company_id[0] : tpl.company_id),
          date_from: srcBudget.date_from,
          date_to: srcBudget.date_to,
        }]);
        for (const line of lines || []) {
          const postId = Array.isArray(line.general_budget_id) ? line.general_budget_id[0] : line.general_budget_id;
          const amount = Number(line.planned_amount || 0);
          await odooCall(env, settings, 'budget.lines', 'create', [{
            budget_id: budgetId,
            analytic_account_id: analyticAccountId,
            general_budget_id: postId,
            planned_amount: amount,
            date_from: line.date_from || srcBudget.date_from,
            date_to: line.date_to || srcBudget.date_to,
          }]);
          rabTotal += amount;
        }
      }
    } catch (e) {
      return problem(500, 'budget_copy_failed', String(e));
    }
  }

  // Odoo core copy already duplicates tasks; ensure milestones are copied (not copied by core).
  try {
    const tplMilestones = await odooCall(env, settings, 'project.milestone', 'search_read', [[['project_id', '=', Number(templateId)]], ['name', 'deadline', 'sequence']], { order: 'sequence, id' });
    for (const m of (Array.isArray(tplMilestones) ? tplMilestones : [])) {
      const msVals = { project_id: projectId, name: m.name };
      if (m.deadline) msVals.deadline = String(m.deadline);
      if (m.sequence !== undefined) msVals.sequence = Number(m.sequence || 0);
      await odooCall(env, settings, 'project.milestone', 'create', [msVals]);
    }
  } catch (e) {
    return problem(500, 'structure_copy_failed', String(e));
  }

  const rows = await odooCall(env, settings, 'project.project', 'read', [[projectId], ['id', 'name', 'is_template', 'date_start', 'date', 'account_id']]);
  const project = Array.isArray(rows) && rows.length ? rows[0] : { id: projectId, name };
  return jsonBody({ project, analytic_account_id: analyticAccountId, budget_id: budgetId, rab_total: rabTotal });
}

async function handlePustakaBooks(request, env, url) {
  const session = await currentSession(request, env);
  if (!session) return problem(401, 'unauthenticated', 'Sesi berakhir. Masuk lagi.');

  if (request.method === 'GET') {
    const rows = await env.DB.prepare("SELECT * FROM records WHERE collection = 'pustaka_book' AND deleted = 0 ORDER BY updated_at DESC").all();
    let items = (rows?.results || []).map(recordFromRow);
    const libraryId = String(url.searchParams.get('library_id') || '').trim();
    const query = String(url.searchParams.get('q') || '').trim().toLowerCase();
    if (libraryId) items = items.filter((r) => String(r.data?.library_id || '') === libraryId);
    if (query) {
      items = items.filter((r) => {
        const hay = [r.data?.title, r.data?.author, r.data?.category, r.data?.isbn].join(' ').toLowerCase();
        return hay.includes(query);
      });
    }
    return jsonBody({ items });
  }

  if (request.method === 'POST') {
    if (!canUseCollection(session.role, 'pustaka_book', 'write')) {
      return problem(403, 'forbidden', 'Peran Anda tidak boleh mengelola katalog pustaka.');
    }
    let body;
    try { body = await request.json(); } catch { return problem(400, 'invalid_json', 'Isi permintaan bukan JSON.'); }
    const data = body?.data;
    if (!data || typeof data !== 'object' || Array.isArray(data)) return problem(400, 'invalid_data', 'Data harus berupa objek.');
    const serialized = JSON.stringify(data);
    if (new TextEncoder().encode(serialized).length > MAX_PAYLOAD_BYTES) return problem(413, 'payload_too_large', 'Data melebihi 48 KB.');
    const row = await writeRecord(env, { id: body?.id, collection: 'pustaka_book', data });
    return jsonBody({ record: recordFromRow(row) });
  }

  return problem(405, 'method_not_allowed', 'Metode tidak didukung.');
}

async function handlePustakaBookItem(request, env, id) {
  const session = await currentSession(request, env);
  if (!session) return problem(401, 'unauthenticated', 'Sesi berakhir. Masuk lagi.');
  const record = await env.DB.prepare('SELECT * FROM records WHERE id = ?').bind(id).first();
  if (!record || record.collection !== 'pustaka_book') return problem(404, 'not_found', 'Buku tidak ditemukan.');

  if (request.method === 'GET') return jsonBody({ record: recordFromRow(record) });

  if (request.method === 'PUT') {
    if (!canUseCollection(session.role, 'pustaka_book', 'write')) return problem(403, 'forbidden', 'Peran Anda tidak boleh mengubah katalog pustaka.');
    let body;
    try { body = await request.json(); } catch { return problem(400, 'invalid_json', 'Isi permintaan bukan JSON.'); }
    const data = body?.data;
    if (!data || typeof data !== 'object' || Array.isArray(data)) return problem(400, 'invalid_data', 'Data harus berupa objek.');
    const serialized = JSON.stringify(data);
    if (new TextEncoder().encode(serialized).length > MAX_PAYLOAD_BYTES) return problem(413, 'payload_too_large', 'Data melebihi 48 KB.');
    const row = await writeRecord(env, { id, collection: 'pustaka_book', data });
    return jsonBody({ record: recordFromRow(row) });
  }

  if (request.method === 'DELETE') {
    if (!canUseCollection(session.role, 'pustaka_book', 'write')) return problem(403, 'forbidden', 'Peran Anda tidak boleh menghapus buku.');
    await removeRecord(env, record);
    return jsonBody({ ok: true });
  }

  return problem(405, 'method_not_allowed', 'Metode tidak didukung.');
}

async function handlePustakaLoans(request, env, url) {
  const session = await currentSession(request, env);
  if (!session) return problem(401, 'unauthenticated', 'Sesi berakhir. Masuk lagi.');

  if (request.method === 'GET') {
    const rows = await env.DB.prepare("SELECT * FROM records WHERE collection = 'pustaka_loan' AND deleted = 0 ORDER BY updated_at DESC").all();
    let items = (rows?.results || []).map(recordFromRow);
    const status = String(url.searchParams.get('status') || '').trim().toLowerCase();
    if (status) items = items.filter((r) => String(r.data?.status || '').toLowerCase() === status);
    return jsonBody({ items });
  }

  if (request.method === 'POST') {
    if (!canUseCollection(session.role, 'pustaka_loan', 'write')) {
      return problem(403, 'forbidden', 'Peran Anda tidak boleh membuat peminjaman.');
    }
    let body;
    try { body = await request.json(); } catch { return problem(400, 'invalid_json', 'Isi permintaan bukan JSON.'); }
    const data = body?.data;
    if (!data || typeof data !== 'object' || Array.isArray(data)) return problem(400, 'invalid_data', 'Data harus berupa objek.');
    const serialized = JSON.stringify(data);
    if (new TextEncoder().encode(serialized).length > MAX_PAYLOAD_BYTES) return problem(413, 'payload_too_large', 'Data melebihi 48 KB.');
    const row = await writeRecord(env, { id: body?.id, collection: 'pustaka_loan', data });
    return jsonBody({ record: recordFromRow(row) });
  }

  return problem(405, 'method_not_allowed', 'Metode tidak didukung.');
}

async function handlePustakaLoanItem(request, env, id) {
  const session = await currentSession(request, env);
  if (!session) return problem(401, 'unauthenticated', 'Sesi berakhir. Masuk lagi.');
  const record = await env.DB.prepare('SELECT * FROM records WHERE id = ?').bind(id).first();
  if (!record || record.collection !== 'pustaka_loan') return problem(404, 'not_found', 'Peminjaman tidak ditemukan.');

  if (request.method === 'GET') return jsonBody({ record: recordFromRow(record) });

  if (request.method === 'PUT') {
    if (!canUseCollection(session.role, 'pustaka_loan', 'write')) return problem(403, 'forbidden', 'Peran Anda tidak boleh mengubah peminjaman.');
    let body;
    try { body = await request.json(); } catch { return problem(400, 'invalid_json', 'Isi permintaan bukan JSON.'); }
    const data = body?.data;
    if (!data || typeof data !== 'object' || Array.isArray(data)) return problem(400, 'invalid_data', 'Data harus berupa objek.');
    const serialized = JSON.stringify(data);
    if (new TextEncoder().encode(serialized).length > MAX_PAYLOAD_BYTES) return problem(413, 'payload_too_large', 'Data melebihi 48 KB.');
    const row = await writeRecord(env, { id, collection: 'pustaka_loan', data });
    return jsonBody({ record: recordFromRow(row) });
  }

  if (request.method === 'DELETE') {
    if (!canUseCollection(session.role, 'pustaka_loan', 'write')) return problem(403, 'forbidden', 'Peran Anda tidak boleh menghapus peminjaman.');
    await removeRecord(env, record);
    return jsonBody({ ok: true });
  }

  return problem(405, 'method_not_allowed', 'Metode tidak didukung.');
}

const PUSTAKA_GENERIC_ENTITIES = {
  libraries: 'pustaka_library',
  authors: 'pustaka_author',
  publishers: 'pustaka_publisher',
  categories: 'pustaka_category',
  copies: 'pustaka_copy',
  ebooks: 'pustaka_ebook',
  members: 'pustaka_member',
  reservations: 'pustaka_reservation',
  fines: 'pustaka_fine',
};

async function handlePustakaGeneric(request, env, url, collection) {
  const session = await currentSession(request, env);
  if (!session) return problem(401, 'unauthenticated', 'Sesi berakhir. Masuk lagi.');

  if (request.method === 'GET') {
    const rows = await env.DB.prepare(`SELECT * FROM records WHERE collection = ? AND deleted = 0 ORDER BY updated_at DESC`).bind(collection).all();
    let items = (rows?.results || []).map(recordFromRow);
    const query = String(url.searchParams.get('q') || '').trim().toLowerCase();
    if (query) {
      items = items.filter((r) => JSON.stringify(r.data || {}).toLowerCase().includes(query));
    }
    return jsonBody({ items });
  }

  if (request.method === 'POST') {
    if (!canUseCollection(session.role, collection, 'write')) {
      return problem(403, 'forbidden', 'Peran Anda tidak boleh mengelola data pustaka ini.');
    }
    let body;
    try { body = await request.json(); } catch { return problem(400, 'invalid_json', 'Isi permintaan bukan JSON.'); }
    const data = body?.data;
    if (!data || typeof data !== 'object' || Array.isArray(data)) return problem(400, 'invalid_data', 'Data harus berupa objek.');
    const serialized = JSON.stringify(data);
    if (new TextEncoder().encode(serialized).length > MAX_PAYLOAD_BYTES) return problem(413, 'payload_too_large', 'Data melebihi 48 KB.');
    const row = await writeRecord(env, { id: body?.id, collection, data });
    return jsonBody({ record: recordFromRow(row) });
  }

  return problem(405, 'method_not_allowed', 'Metode tidak didukung.');
}

async function handlePustakaGenericItem(request, env, id, collection) {
  const session = await currentSession(request, env);
  if (!session) return problem(401, 'unauthenticated', 'Sesi berakhir. Masuk lagi.');
  const record = await env.DB.prepare('SELECT * FROM records WHERE id = ?').bind(id).first();
  if (!record || record.collection !== collection) return problem(404, 'not_found', 'Data tidak ditemukan.');

  if (request.method === 'GET') return jsonBody({ record: recordFromRow(record) });

  if (request.method === 'PUT') {
    if (!canUseCollection(session.role, collection, 'write')) return problem(403, 'forbidden', 'Peran Anda tidak boleh mengubah data pustaka ini.');
    let body;
    try { body = await request.json(); } catch { return problem(400, 'invalid_json', 'Isi permintaan bukan JSON.'); }
    const data = body?.data;
    if (!data || typeof data !== 'object' || Array.isArray(data)) return problem(400, 'invalid_data', 'Data harus berupa objek.');
    const serialized = JSON.stringify(data);
    if (new TextEncoder().encode(serialized).length > MAX_PAYLOAD_BYTES) return problem(413, 'payload_too_large', 'Data melebihi 48 KB.');
    const row = await writeRecord(env, { id, collection, data });
    return jsonBody({ record: recordFromRow(row) });
  }

  if (request.method === 'DELETE') {
    if (!canUseCollection(session.role, collection, 'write')) return problem(403, 'forbidden', 'Peran Anda tidak boleh menghapus data pustaka ini.');
    await removeRecord(env, record);
    return jsonBody({ ok: true });
  }

  return problem(405, 'method_not_allowed', 'Metode tidak didukung.');
}

async function handleTheaterQuote(request, env, url) {
  const session = await currentSession(request, env);
  // Quote boleh diakses tanpa sesi (tamu), tetapi write tetap butuh sesi bila ada.

  if (request.method === 'GET') {
    const rows = await env.DB.prepare("SELECT * FROM records WHERE collection = 'theater_quote' AND deleted = 0 ORDER BY updated_at DESC").all();
    const items = (rows?.results || []).map(recordFromRow);
    return jsonBody({ items });
  }

  if (request.method === 'POST') {
    let body;
    try { body = await request.json(); } catch { return problem(400, 'invalid_json', 'Isi permintaan bukan JSON.'); }
    const product = (body && typeof body === 'object') ? body : {};
    const id = `Q-${Date.now().toString(36).toUpperCase()}-${Math.random().toString(36).slice(2, 6).toUpperCase()}`;
    const quote = {
      id,
      productId: product.productId ?? product.id ?? null,
      product: product.name ?? product.product ?? 'Quotation',
      name: product.name ?? 'Quotation',
      variant: product.variant ?? 'EDT',
      family: product.family ?? null,
      notes: product.notes ?? null,
      price: Object.prototype.hasOwnProperty.call(product, 'price') ? product.price : null,
      priceNote: (Object.prototype.hasOwnProperty.call(product, 'price') && product.price != null)
        ? 'Harga eceran referensi katalog — wajib diverifikasi sebelum transaksi.'
        : 'Harga belum tersedia di katalog; silakan DM kak untuk harga resmi.',
      cta: product.cta ?? 'QUOTE',
      userId: product.userId ?? 'guest',
      brand: product.brand ?? 'lokal',
      createdAt: new Date().toISOString(),
      url: `/quote/${id}?brand=${product.brand ?? 'lokal'}`,
      description: product.description ?? '',
      bottle: product.bottle ?? null,
      qrUrl: product.qrUrl ?? null,
      orderUrl: product.orderUrl ?? null,
    };
    const serialized = JSON.stringify(quote);
    if (new TextEncoder().encode(serialized).length > MAX_PAYLOAD_BYTES) return problem(413, 'payload_too_large', 'Data melebihi 48 KB.');
    await writeRecord(env, { id, collection: 'theater_quote', data: quote });
    return jsonBody(quote);
  }

  return problem(405, 'method_not_allowed', 'Metode tidak didukung.');
}

async function handleTheaterQuoteItem(request, env, id) {
  const record = await env.DB.prepare('SELECT * FROM records WHERE id = ?').bind(id).first();
  if (!record || record.collection !== 'theater_quote') return problem(404, 'not_found', 'Quotation tidak ditemukan.');
  if (request.method === 'GET') {
    const data = recordData(record);
    return jsonBody(data && typeof data === 'object' ? data : recordFromRow(record));
  }
  if (request.method === 'DELETE') {
    const session = await currentSession(request, env);
    if (!session) return problem(401, 'unauthenticated', 'Sesi berakhir. Masuk lagi.');
    await removeRecord(env, record);
    return jsonBody({ ok: true });
  }
  return problem(405, 'method_not_allowed', 'Metode tidak didukung.');
}

async function handleDelete(request, env, id) {
  const session = await currentSession(request, env);
  if (!session) return problem(401, 'unauthenticated', 'Sesi berakhir. Masuk lagi.');
  const record = await env.DB.prepare('SELECT * FROM records WHERE id = ?').bind(id).first();
  if (!record) return problem(404, 'not_found', 'Catatan tidak ditemukan.');
  if (!canUseCollection(session.role, record.collection, 'write')) {
    return problem(403, 'forbidden', 'Peran Anda tidak boleh menghapus catatan ini.');
  }
  const url = new URL(request.url);
  const expectedVersion = url.searchParams.get('expected_version');
  if (expectedVersion !== null && Number(expectedVersion) !== Number(record.version || 1)) {
    return new Response(
      JSON.stringify({ status: 409, code: 'conflict', detail: 'Versi catatan berubah; muat ulang sebelum menghapus.', record: recordFromRow(record) }),
      { status: 409, headers: { 'content-type': 'application/json; charset=utf-8', 'cache-control': 'no-store' } },
    );
  }

  if (record.collection === 'survey') {
    const queue = await surveyQueueRecord(env, record.id);
    if (queue) await removeRecord(env, queue);
  }
  await removeRecord(env, record);
  return jsonBody({ ok: true });
}

async function handleSync(request, env) {
  const session = await currentSession(request, env);
  if (!session) return problem(401, 'unauthenticated', 'Sesi berakhir. Masuk lagi.');
  const report = await syncNow(env);
  return jsonBody({ ...report, sync: publicSync(await loadSettings(env)) });
}

async function handleSettings(request, env) {
  const session = await currentSession(request, env);
  if (!session) return problem(401, 'unauthenticated', 'Sesi berakhir. Masuk lagi.');
  if (session.role !== 'admin') return problem(403, 'forbidden', 'Hanya admin yang boleh mengubah pengaturan.');

  if (request.method === 'GET') {
    return jsonBody({ settings: publicSettings(await loadSettings(env)) });
  }
  if (request.method !== 'PUT' && request.method !== 'POST') {
    return problem(405, 'method_not_allowed', 'Metode tidak didukung.');
  }

  let body;
  try {
    body = await request.json();
  } catch {
    return problem(400, 'invalid_json', 'Isi permintaan bukan JSON.');
  }

  const settings = await loadSettings(env);
  if (body?.odoo_url !== undefined) await setSetting(env, 'odoo.url', String(body.odoo_url).trim());
  if (body?.odoo_db !== undefined) await setSetting(env, 'odoo.db', String(body.odoo_db).trim());
  if (body?.odoo_user !== undefined) await setSetting(env, 'odoo.user', String(body.odoo_user).trim() || 'admin');
  if (body?.odoo_password) await setSetting(env, 'odoo.password', String(body.odoo_password));
  if (body?.auto_sync !== undefined) await setSetting(env, 'sync.auto', body.auto_sync ? '1' : '0');
  await setSetting(env, 'odoo.session', '');
  await setSetting(env, 'odoo.connected', '0');

  const fresh = await loadSettings(env);
  const probe = await odooLogin(env, fresh);
  if (probe.ok) {
    await setSetting(env, 'odoo.connected', '1');
  }
  const report = await syncNow(env);

  return jsonBody({
    ok: probe.ok,
    connected: probe.ok,
    message: probe.ok ? 'Odoo tersambung.' : probe.message,
    settings: publicSettings(await loadSettings(env)),
    sync: publicSync(await loadSettings(env)),
    report,
  });
}

// ---------------------------------------------------------------------------
// Proxy lama (kompatibilitas gateway /v1 dsb.)
// ---------------------------------------------------------------------------

async function proxy(request, env, url) {
  const origin = normalizeOrigin(env.SARANG_API_ORIGIN || env.SARANG_ODOO_URL || DEFAULT_ODOO_URL);
  let target;
  try {
    target = new URL(url.pathname + url.search, `${origin}/`);
  } catch (error) {
    return problem(500, 'bad_origin', `SARANG_API_ORIGIN tidak valid: ${error}`);
  }

  if ((request.headers.get('Upgrade') || '').toLowerCase() === 'websocket') {
    try {
      return await proxyWebSocketToOrigin(request, target);
    } catch (error) {
      return problem(502, 'websocket_upstream_failed', String(error));
    }
  }

  const headers = new Headers(request.headers);
  headers.delete('host');

  const init = { method: request.method, headers, redirect: 'manual' };
  if (request.method !== 'GET' && request.method !== 'HEAD') init.body = request.body;

  let upstream;
  try {
    upstream = await fetch(target, init);
  } catch (error) {
    return problem(502, 'upstream_unreachable', `${error}`);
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
    } catch {
      /* biarkan location apa adanya */
    }
  }

  return new Response(upstream.body, { status: upstream.status, headers: responseHeaders });
}

/** Teruskan WebSocket klien ke origin Odoo (dipakai Discuss & LiveKit signaling). */
async function proxyWebSocketToOrigin(request, target) {
  const headers = new Headers();
  headers.set('Upgrade', 'websocket');
  headers.set('Connection', 'Upgrade');
  headers.set('Host', target.host);
  headers.set('Origin', target.origin);
  const cookie = request.headers.get('cookie');
  if (cookie) headers.set('cookie', cookie);
  const protocol = request.headers.get('sec-websocket-protocol');
  if (protocol) headers.set('sec-websocket-protocol', protocol);
  // Teruskan header WS standar agar origin Odoo menerima handshake.
  for (const name of ['sec-websocket-key', 'sec-websocket-version', 'sec-websocket-extensions']) {
    const value = request.headers.get(name);
    if (value) headers.set(name, value);
  }

  const upstream = await fetch(target, { headers });
  const upstreamSocket = upstream.webSocket;
  if (!upstreamSocket) throw new Error(`Odoo menolak WebSocket (HTTP ${upstream.status}).`);

  const pair = new WebSocketPair();
  const client = pair[0];
  const server = pair[1];
  server.accept();
  upstreamSocket.accept();

  const closeBoth = (code, reason) => {
    try { upstreamSocket.close(code || 1000, reason || ''); } catch { /* sudah tutup */ }
    try { server.close(code || 1000, reason || ''); } catch { /* sudah tutup */ }
  };
  server.addEventListener('message', (event) => {
    try { upstreamSocket.send(event.data); } catch { closeBoth(1011, 'relay'); }
  });
  upstreamSocket.addEventListener('message', (event) => {
    try { server.send(event.data); } catch { closeBoth(1011, 'relay'); }
  });
  server.addEventListener('close', (event) => closeBoth(event.code, event.reason));
  upstreamSocket.addEventListener('close', (event) => closeBoth(event.code, event.reason));
  server.addEventListener('error', () => closeBoth(1011, 'client error'));
  upstreamSocket.addEventListener('error', () => closeBoth(1011, 'upstream error'));

  return new Response(null, { status: 101, webSocket: client });
}

// ---------------------------------------------------------------------------
// Teater LIVE same-origin (state di D1 agar bertahan antar-request)
// ---------------------------------------------------------------------------
//
// Dipakai halaman `/theater/` (Vite + Three.js) yang ikut disajikan dari
// `build/web`. State disimpan di D1 (`env.DB`) supaya konsol dan panggung tetap
// sinkron walau request jatuh ke isolate Worker yang berbeda.

function theaterParseJson(raw, fallback) {
  if (!raw) return fallback;
  try {
    const parsed = JSON.parse(raw);
    return parsed && typeof parsed === 'object' ? parsed : fallback;
  } catch {
    return fallback;
  }
}

// Retensi tabel teater di D1. Tanpa pembersihan, `theater_commands`,
// `theater_gift_queue` (baris yang sudah dilayani), dan `theater_live_events`
// tumbuh terus. Baris yang sudah tidak dipakai dihapus paling banyak sekali
// per 5 menit per isolate; kegagalan D1 diabaikan agar API teater tetap jalan.
const THEATER_RETENTION = {
  commandsMs: 30 * 60 * 1000,
  servedGiftsMs: 6 * 60 * 60 * 1000,
  liveEventsMs: 24 * 60 * 60 * 1000,
  pruneEveryMs: 5 * 60 * 1000,
};
let theaterPrunedAt = 0;

async function pruneTheaterData(env, now = Date.now()) {
  if (now - theaterPrunedAt < THEATER_RETENTION.pruneEveryMs) return;
  theaterPrunedAt = now;
  try {
    await env.DB.batch([
      env.DB
        .prepare('DELETE FROM theater_commands WHERE created_at < ?')
        .bind(now - THEATER_RETENTION.commandsMs),
      env.DB
        .prepare('DELETE FROM theater_gift_queue WHERE served = 1 AND created_at < ?')
        .bind(now - THEATER_RETENTION.servedGiftsMs),
      env.DB
        .prepare('DELETE FROM theater_live_events WHERE created_at < ?')
        .bind(now - THEATER_RETENTION.liveEventsMs),
    ]);
  } catch {
    // Jangan sampai pembersihan menggagalkan request teater.
  }
}

// Rute yang sengaja hanya ada di `theater/server` (Node) di venue: connector
// TikTok nyata, quotation/QR, prompt coin drive, dan start/stop LIVE. Worker
// tidak menjalankan connector apa pun, jadi rute ini dibalas 404 (bukan SPA
// fallback dan bukan data D1).
const THEATER_SERVER_ONLY = [
  '/api/namlah-qr',
  '/api/coin-drive/prompt',
];

function isTheaterServerOnly(path) {
  return THEATER_SERVER_ONLY.some((route) => path === route || path.startsWith(`${route}/`));
}

async function pushTheaterCommand(env, channel, command, payload, source) {
  const now = Date.now();
  const result = await env.DB
    .prepare('INSERT INTO theater_commands (channel, command, payload, source, created_at) VALUES (?, ?, ?, ?, ?)')
    .bind(channel, command, JSON.stringify(payload ?? {}), source || 'sarang', now)
    .run();
  return {
    id: Number(result.meta.last_row_id),
    command,
    payload: payload ?? {},
    source: source || 'sarang',
    ts: now,
  };
}

async function theaterCoinDrive(env, channel) {
  const row = await env.DB
    .prepare('SELECT coins, prompts, updated_at FROM theater_coin_drive WHERE channel = ?')
    .bind(channel)
    .first();
  if (!row) return { coins: 0, prompts: 0, updatedAt: Date.now() };
  return {
    coins: Number(row.coins || 0),
    prompts: Number(row.prompts || 0),
    updatedAt: Number(row.updated_at || 0),
  };
}

async function addTheaterCoins(env, channel, coins) {
  const now = Date.now();
  await env.DB
    .prepare(
      `INSERT INTO theater_coin_drive (channel, coins, prompts, updated_at) VALUES (?, ?, 0, ?)
       ON CONFLICT(channel) DO UPDATE SET coins = coins + excluded.coins, updated_at = excluded.updated_at`,
    )
    .bind(channel, Math.max(0, Number(coins) || 0), now)
    .run();
}

async function theaterGiftQueue(env, channel) {
  const { results } = await env.DB
    .prepare(
      'SELECT id, username, nickname, avatar, gift_name, diamonds, tier, created_at FROM theater_gift_queue WHERE channel = ? AND served = 0 ORDER BY id LIMIT 100',
    )
    .bind(channel)
    .all();
  return (results || []).map((row) => ({
    id: Number(row.id),
    username: row.username,
    nickname: row.nickname,
    avatar: row.avatar,
    giftName: row.gift_name,
    diamonds: Number(row.diamonds || 0),
    tier: Number(row.tier || 1),
    served: false,
    ts: Number(row.created_at || 0),
  }));
}

async function enqueueTheaterGift(env, channel, body) {
  const now = Date.now();
  const diamonds = Math.max(1, Number(body.diamonds ?? 1));
  const tier = Math.max(1, Number(body.tier ?? (diamonds >= 10 ? 3 : diamonds >= 5 ? 2 : 1)));
  const username = body.username ?? 'viewer_demo';
  const nickname = body.nickname ?? '';
  const avatar = body.avatar ?? '';
  const giftName = body.giftName ?? 'Simulasi';
  const result = await env.DB
    .prepare(
      'INSERT INTO theater_gift_queue (channel, username, nickname, avatar, gift_name, diamonds, tier, served, created_at) VALUES (?, ?, ?, ?, ?, ?, ?, 0, ?)',
    )
    .bind(channel, username, nickname, avatar, giftName, diamonds, tier, now)
    .run();
  const item = {
    id: Number(result.meta.last_row_id),
    username,
    nickname,
    avatar,
    giftName,
    diamonds,
    tier,
    served: false,
    ts: now,
  };
  await pushTheaterCommand(
    env,
    channel,
    'gift',
    { tier: item.tier, username, nickname, avatar, giftName, diamonds, queueId: item.id },
    'sarang',
  );
  await addTheaterCoins(env, channel, diamonds);
  return item;
}

async function serveTheaterGift(env, channel, id) {
  const row = await env.DB
    .prepare(
      'SELECT id, username, nickname, avatar, gift_name, diamonds, tier, created_at FROM theater_gift_queue WHERE channel = ? AND id = ? AND served = 0',
    )
    .bind(channel, Number(id))
    .first();
  if (!row) return null;
  await env.DB
    .prepare('UPDATE theater_gift_queue SET served = 1 WHERE id = ? AND channel = ?')
    .bind(row.id, channel)
    .run();
  const served = {
    id: Number(row.id),
    username: row.username,
    nickname: row.nickname,
    avatar: row.avatar,
    giftName: row.gift_name,
    diamonds: Number(row.diamonds || 0),
    tier: Number(row.tier || 1),
    served: true,
    ts: Number(row.created_at || 0),
  };
  await pushTheaterCommand(
    env,
    channel,
    'serveGift',
    { id: served.id, tier: served.tier, username: served.username },
    'sarang',
  );
  return served;
}

async function recordTheaterEvent(env, channel, type, subject, data) {
  const now = Date.now();
  const result = await env.DB
    .prepare('INSERT INTO theater_live_events (channel, type, subject, data, created_at) VALUES (?, ?, ?, ?, ?)')
    .bind(channel, type, subject || '', JSON.stringify(data ?? {}), now)
    .run();
  return { seq: Number(result.meta.last_row_id), type, subject: subject || '', data: data ?? {}, ts: now };
}

async function readTheaterState(env, channel) {
  const row = await env.DB
    .prepare('SELECT state, updated_at FROM theater_state WHERE channel = ?')
    .bind(channel)
    .first();
  if (!row) return { updatedAt: Date.now() };
  const state = theaterParseJson(row.state, {});
  return { ...state, updatedAt: Number(row.updated_at || 0) };
}

async function mergeTheaterState(env, channel, body) {
  const incoming = (body && body.state) ?? body ?? {};
  const current = await readTheaterState(env, channel);
  const now = Date.now();
  const next = { ...current, ...incoming, updatedAt: now };
  delete next.channel;
  await env.DB
    .prepare(
      `INSERT INTO theater_state (channel, state, updated_at) VALUES (?, ?, ?)
       ON CONFLICT(channel) DO UPDATE SET state = excluded.state, updated_at = excluded.updated_at`,
    )
    .bind(channel, JSON.stringify(next), now)
    .run();
  return next;
}

async function readTheaterBody(request) {
  try {
    return await request.json();
  } catch {
    return {};
  }
}

async function handleTheater(request, url, env) {
  const path = url.pathname;
  const method = request.method;

  if (path === '/api/live/start' && method === 'POST') {
    const settings = await loadSettings(env);
    let body = {};
    try { body = await request.json(); } catch { body = {}; }
    const slug = String(body.slug || url.searchParams.get('slug') || '').trim();
    if (slug && settings['sarang.api.token']) {
      try {
        const result = await sarangApiCall(env, settings, `/v1/theaters/${encodeURIComponent(slug)}/live`, 'POST', body);
        return jsonBody(result);
      } catch (error) {
        return problem(error.status || 502, 'sarang_api_error', String(error.message || error), error.retryAfter ? { 'retry-after': String(error.retryAfter) } : {});
      }
    }
    return problem(404, 'theater_server_only', 'Rute ini hanya ada di theater/server (Node) di venue.');
  }
  if (path === '/api/live/stop' && method === 'POST') {
    const settings = await loadSettings(env);
    let body = {};
    try { body = await request.json(); } catch { body = {}; }
    const slug = String(body.slug || url.searchParams.get('slug') || '').trim();
    if (slug && settings['sarang.api.token']) {
      try {
        const result = await sarangApiCall(env, settings, `/v1/theaters/${encodeURIComponent(slug)}/live`, 'POST', { ...body, live: false });
        return jsonBody(result);
      } catch (error) {
        return problem(error.status || 502, 'sarang_api_error', String(error.message || error), error.retryAfter ? { 'retry-after': String(error.retryAfter) } : {});
      }
    }
    return problem(404, 'theater_server_only', 'Rute ini hanya ada di theater/server (Node) di venue.');
  }

  if (isTheaterServerOnly(path)) {
    return problem(
      404,
      'theater_server_only',
      'Rute ini hanya ada di theater/server (Node) di venue.',
    );
  }

  if (path === '/api/quote' && (method === 'POST' || method === 'GET')) {
    if (method === 'POST') return await handleTheaterQuote(request, env, url);
    // GET list
    return await handleTheaterQuote(request, env, url);
  }
  const quoteMatch = path.match(/^\/api\/quote\/([A-Za-z0-9-]+)$/);
  if (quoteMatch && method === 'GET') {
    return await handleTheaterQuoteItem(request, env, quoteMatch[1]);
  }

  if (path === '/api/health' && method === 'GET') {
    return jsonBody({
      ok: true,
      service: 'sarang-theater',
      brand: 'lokal',
      products: 0,
      themes: 0,
      uptimeMs: 0,
      live: { enabled: false, connected: false },
    });
  }

  if (path === '/api/capabilities' && method === 'GET') {
    return jsonBody({ ok: true, theater: true });
  }

  if (path === '/api/live/status' && method === 'GET') {
    return jsonBody({
      ok: true,
      supported: false,
      live: {
        enabled: false,
        connected: false,
        reason: 'Connector TikTok tidak aktif di Worker; mode simulasi konsol.',
      },
    });
  }

  const theaterPath =
    path === '/control' ||
    path === '/control/state' ||
    path === '/api/control/state' ||
    path.startsWith('/api/gift-queue') ||
    path === '/api/coin-drive/state' ||
    path === '/api/live-events' ||
    path === '/api/live/simulate';

  if (!theaterPath) return null;

  try {
    await ensureSchema(env);
    await pruneTheaterData(env);
  } catch (error) {
    return problem(503, 'database_unavailable', `D1 belum siap: ${error}`);
  }

  try {
    if (path === '/control' && method === 'POST') {
      const body = await readTheaterBody(request);
      const command = await pushTheaterCommand(
        env,
        body.channel ?? 'live',
        body.command ?? 'chat',
        body.payload ?? {},
        body.source ?? 'sarang',
      );
      return jsonBody({ ok: true, command });
    }

    if (path === '/control' && method === 'GET') {
      const channel = url.searchParams.get('channel') ?? 'live';
      const since = Number(url.searchParams.get('since') ?? 0);
      const { results } = await env.DB
        .prepare(
          'SELECT id, command, payload, source, created_at FROM theater_commands WHERE channel = ? AND id > ? ORDER BY id LIMIT 200',
        )
        .bind(channel, since)
        .all();
      const commands = (results || []).map((row) => ({
        id: Number(row.id),
        command: row.command,
        payload: theaterParseJson(row.payload, {}),
        source: row.source,
        ts: Number(row.created_at || 0),
      }));
      return jsonBody({
        commands,
        cursor: commands.length ? commands[commands.length - 1].id : since,
      });
    }

    if ((path === '/control/state' || path === '/api/control/state') && method === 'POST') {
      const body = await readTheaterBody(request);
      const state = await mergeTheaterState(env, body.channel ?? 'live', body);
      return jsonBody({ ok: true, state });
    }

    if ((path === '/control/state' || path === '/api/control/state') && method === 'GET') {
      return jsonBody(await readTheaterState(env, url.searchParams.get('channel') ?? 'live'));
    }

    if (path === '/api/gift-queue' && method === 'GET') {
      const channel = url.searchParams.get('channel') ?? 'live';
      return jsonBody({ ok: true, channel, items: await theaterGiftQueue(env, channel) });
    }

    if (path === '/api/gift-queue' && method === 'POST') {
      const body = await readTheaterBody(request);
      const item = await enqueueTheaterGift(env, body.channel ?? 'live', body);
      return jsonBody({ ok: true, item });
    }

    if (path === '/api/gift-queue/serve' && method === 'POST') {
      const body = await readTheaterBody(request);
      const served = await serveTheaterGift(env, body.channel ?? 'live', body.id);
      if (!served) return jsonBody({ error: 'Antrian tidak ditemukan' }, 404);
      return jsonBody({ ok: true, served });
    }

    if (path === '/api/coin-drive/state' && method === 'GET') {
      const channel = url.searchParams.get('channel') ?? 'live';
      return jsonBody({ ok: true, ...(await theaterCoinDrive(env, channel)) });
    }

    if (path === '/api/live-events' && method === 'GET') {
      const channel = url.searchParams.get('channel') ?? 'live';
      const since = Number(url.searchParams.get('since') ?? 0);
      const { results } = await env.DB
        .prepare(
          'SELECT seq, type, subject, data, created_at FROM theater_live_events WHERE channel = ? AND seq > ? ORDER BY seq LIMIT 200',
        )
        .bind(channel, since)
        .all();
      const items = (results || []).map((row) => ({
        seq: Number(row.seq),
        type: row.type,
        subject: row.subject,
        data: theaterParseJson(row.data, {}),
        ts: Number(row.created_at || 0),
      }));
      return jsonBody({
        ok: true,
        channel,
        items,
        cursor: items.length ? items[items.length - 1].seq : since,
      });
    }

    if (path === '/api/live/simulate' && method === 'POST') {
      const body = await readTheaterBody(request);
      const channel = body.channel ?? 'live';
      const count = Math.max(1, Math.min(10, Number(body.count ?? 5)));
      const comments = ['kopi dingin', 'marbella', '2', 'QUOTE COFFEE', '1', 'parfum rose', 'EDP', 'QUOTE MARBELLA'];
      const users = ['viewer_demo', 'sari_live', 'budi_99', 'nina_parfum', 'raka_kopi'];
      const generated = [];
      for (let index = 0; index < count; index += 1) {
        const roll = Math.random();
        const username = users[Math.floor(Math.random() * users.length)];
        if (roll < 0.55) {
          const comment = comments[Math.floor(Math.random() * comments.length)];
          const event = await recordTheaterEvent(env, channel, 'comment', username, { comment, avatar: '' });
          await pushTheaterCommand(env, channel, 'chat', { username, comment, avatar: '' }, 'tiktok-mock');
          generated.push(event);
        } else if (roll < 0.8) {
          const giftName = ['Rose', 'Coffee', 'Diamond'][Math.floor(Math.random() * 3)];
          const diamonds = [1, 5, 10][Math.floor(Math.random() * 3)];
          const item = await enqueueTheaterGift(env, channel, {
            username,
            nickname: username,
            giftName,
            diamonds,
            tier: diamonds >= 10 ? 3 : diamonds >= 5 ? 2 : 1,
          });
          const event = await recordTheaterEvent(env, channel, 'gift', username, {
            giftName,
            diamonds,
            tier: item.tier,
          });
          generated.push(event);
        } else {
          const event = await recordTheaterEvent(env, channel, 'join', username, { message: 'bergabung ke LIVE' });
          await pushTheaterCommand(env, channel, 'chat', { username, comment: 'halo semua', avatar: '' }, 'tiktok-mock');
          generated.push(event);
        }
      }
      return jsonBody({ ok: true, channel, count: generated.length, items: generated });
    }

    return null;
  } catch (error) {
    return problem(500, 'theater_error', String(error));
  }
}

// ---------------------------------------------------------------------------
// Router
// ---------------------------------------------------------------------------

async function handleRequest(request, env, ctx) {
    const url = new URL(request.url);

    // Sisa rute Sign in with Freebuff tidak lagi dilayani.
    if (url.pathname.startsWith('/auth/freebuff/')) {
      return problem(410, 'freebuff_auth_removed', 'Login Freebuff tidak dipakai lagi. Masuk lewat /api/auth/login.');
    }

    const theaterResponse = await handleTheater(request, url, env);
    if (theaterResponse) return theaterResponse;

    if (url.pathname === '/healthz') {
      let db = false;
      try {
        await ensureSchema(env);
        db = true;
      } catch {
        db = false;
      }
      return jsonBody({
        ok: true,
        app: 'sarang-webapp',
        db,
        default_odoo: DEFAULT_ODOO_URL,
        at: new Date().toISOString(),
      });
    }

    if (url.pathname === '/api/public/live') return handlePublicLive(request, env, url);
    if (url.pathname === '/api/community/status') return handleCommunityStatus(request, env);
    if (url.pathname === '/api/community/live') return handleCommunityLive(request, env, url);
    if (url.pathname === '/api/community/livekit/token' || url.pathname === '/api/livekit/token') {
      return handleLivekitToken(request, env, url);
    }

    if (url.pathname.startsWith('/api/public/websites/') && url.pathname.endsWith('/community')) {
      const rest = url.pathname.slice('/api/public/websites/'.length, -'/community'.length);
      return handlePublicCommunity(request, env, decodeURIComponent(rest));
    }
    if (url.pathname.startsWith('/api/public/websites/') && url.pathname.endsWith('/articles')) {
      const rest = url.pathname.slice('/api/public/websites/'.length, -'/articles'.length);
      return handlePublicWebsiteArticles(request, env, decodeURIComponent(rest));
    }
    if (url.pathname.startsWith('/api/public/websites/') && url.pathname.endsWith('/gallery')) {
      const rest = url.pathname.slice('/api/public/websites/'.length, -'/gallery'.length);
      return handlePublicWebsiteGallery(request, env, decodeURIComponent(rest));
    }
    if (url.pathname.startsWith('/api/public/websites/') && url.pathname.includes('/projects/')) {
      const rest = url.pathname.slice('/api/public/websites/'.length);
      const marker = rest.lastIndexOf('/projects/');
      if (marker > 0) {
        const domainPart = rest.slice(0, marker);
        const projectPart = rest.slice(marker + '/projects/'.length);
        if (domainPart && projectPart && !projectPart.includes('/')) {
          return handlePublicWebsiteProjectDetail(request, env, decodeURIComponent(domainPart), decodeURIComponent(projectPart));
        }
      }
    }
    if (url.pathname.startsWith('/api/public/websites/') && url.pathname.endsWith('/projects')) {
      const rest = url.pathname.slice('/api/public/websites/'.length, -'/projects'.length);
      return handlePublicWebsiteProjects(request, env, decodeURIComponent(rest));
    }

    if (url.pathname.startsWith('/api/public/websites/') && url.pathname.endsWith('/donation-intents')) {
      if (request.method === 'OPTIONS') return corsPreflight();
      if (request.method === 'POST') {
        const rest = url.pathname.slice('/api/public/websites/'.length, -'/donation-intents'.length);
        return handlePublicDonationIntent(request, env, decodeURIComponent(rest));
      }
      return corsJsonBody({ detail: 'Metode tidak didukung.' }, 405, 'no-store');
    }

    if (url.pathname.startsWith('/api/public/websites/') && url.pathname.endsWith('/donations')) {
      if (request.method === 'OPTIONS') return corsPreflight();
      if (request.method === 'POST') {
        const rest = url.pathname.slice('/api/public/websites/'.length, -'/donations'.length);
        return handlePublicDonation(request, env, decodeURIComponent(rest));
      }
      return corsJsonBody({ detail: 'Metode tidak didukung.' }, 405, 'no-store');
    }

    if (url.pathname.startsWith('/api/public/websites/') && url.pathname.endsWith('/map')) {
      const rest = url.pathname.slice('/api/public/websites/'.length, -'/map'.length);
      return handlePublicWebsiteMap(request, env, decodeURIComponent(rest));
    }

    if (url.pathname.startsWith('/api/')) {
      try {
        await ensureSchema(env);
      } catch (error) {
        return problem(503, 'database_unavailable', `D1 belum siap: ${error}`);
      }

      try {
        if (url.pathname === '/api/auth/login' && request.method === 'POST') return handleLogin(request, env);
        if (url.pathname === '/api/auth/logout' && request.method === 'POST') {
          const token = /^Bearer\s+(.+)$/i.exec((request.headers.get('authorization') || '').trim())?.[1];
          if (token) await env.DB.prepare('DELETE FROM sessions WHERE token = ?').bind(token.trim()).run();
          return jsonBody({ ok: true });
        }
        // Rute sesi/registrasi Freebuff sudah tidak dilayani setelah migrasi
        // keluar dari Freebuff Sites; klien lama diberi 410 agar jelas.
        if (url.pathname === '/api/freebuff/session' || url.pathname === '/api/freebuff/register') {
          return problem(410, 'freebuff_auth_removed', 'Login Freebuff tidak dipakai lagi. Masuk lewat /api/auth/login.');
        }
        if (url.pathname === '/api/freebuff/wallet') {
          if (request.method === 'OPTIONS') return corsPreflight();
          if (request.method === 'GET') return handleFreebuffWallet(request, env);
        }
        if (url.pathname === '/api/freebuff/wallet/debit') {
          if (request.method === 'OPTIONS') return corsPreflight();
          if (request.method === 'POST') return handleFreebuffWalletDebit(request, env);
        }

        if (url.pathname === '/api/state' && request.method === 'GET') return handleState(request, env, ctx);
        if (url.pathname === '/api/records') return handleRecords(request, env, url);
        if (url.pathname.startsWith('/api/records/') && request.method === 'GET') {
          const collection = decodeURIComponent(url.pathname.slice('/api/records/'.length));
          const patched = new URL(url);
          patched.searchParams.set('collection', collection);
          return handleRecords(request, env, patched);
        }
        if (url.pathname.startsWith('/api/records/') && request.method === 'DELETE') {
          return handleDelete(request, env, decodeURIComponent(url.pathname.slice('/api/records/'.length)));
        }
                 if (url.pathname === '/api/audit') return handleAudit(request, env, url);
         if (url.pathname === '/api/conflicts') return handleConflicts(request, env, url);
        if (url.pathname === '/api/sync' && (request.method === 'POST' || request.method === 'GET')) {
          return handleSync(request, env);
        }
        if (url.pathname === '/api/settings') return handleSettings(request, env);

        // Sarang API gateway (device token + proxy ke Odoo /v1/*)
        if (url.pathname === '/api/sarang/token' && request.method === 'POST') return handleSarangToken(request, env);

        // Website Odoo management (domain-specific)
        if (url.pathname === '/api/website/websites') return handleWebsites(request, env, url);
        if (url.pathname.startsWith('/api/website/websites/')) {
          return handleWebsiteItem(request, env, decodeURIComponent(url.pathname.slice('/api/website/websites/'.length)));
        }
        if (url.pathname === '/api/website/pages') return handleWebPages(request, env, url);
        if (url.pathname.startsWith('/api/website/pages/')) {
          const rest = decodeURIComponent(url.pathname.slice('/api/website/pages/'.length));
          const parts = rest.split('/');
          const id = parts[0];
          const action = parts[1] || '';
          if (action === 'publish' || action === 'unpublish') {
            return handleWebPageItem(request, env, id, action);
          }
          if (request.method === 'GET' || request.method === 'PUT' || request.method === 'DELETE') {
            return handleWebPageItem(request, env, id, '');
          }
        }
        if (url.pathname === '/api/website/posts') return handleBlogPosts(request, env, url);
        if (url.pathname.startsWith('/api/website/posts/')) {
          const rest = decodeURIComponent(url.pathname.slice('/api/website/posts/'.length));
          const parts = rest.split('/');
          const id = parts[0];
          const action = parts[1] || '';
          if (action === 'publish' || action === 'unpublish') {
            return handleBlogPostItem(request, env, id, action);
          }
          if (request.method === 'GET' || request.method === 'PUT' || request.method === 'DELETE') {
            return handleBlogPostItem(request, env, id, '');
          }
        }
        if (url.pathname === '/api/website/galleries') return handleWebGalleries(request, env, url);
        if (url.pathname.startsWith('/api/website/galleries/')) {
          const rest = decodeURIComponent(url.pathname.slice('/api/website/galleries/'.length));
          const parts = rest.split('/');
          const id = parts[0];
          const action = parts[1] || '';
          if (action === 'publish' || action === 'unpublish') {
            return handleWebGalleryItem(request, env, id, action);
          }
          if (request.method === 'GET' || request.method === 'PUT' || request.method === 'DELETE') {
            return handleWebGalleryItem(request, env, id, '');
          }
        }
        if (url.pathname === '/api/website/projects') return handleProjectActivities(request, env, url);
        if (url.pathname.startsWith('/api/website/projects/')) {
          const rest = decodeURIComponent(url.pathname.slice('/api/website/projects/'.length));
          const parts = rest.split('/');
          const id = parts[0];
          const action = parts[1] || '';
          if (action === 'publish' || action === 'unpublish') {
            return handleProjectActivityItem(request, env, id, action);
          }
          if (request.method === 'GET' || request.method === 'PUT' || request.method === 'DELETE') {
            return handleProjectActivityItem(request, env, id, '');
          }
        }
        if (url.pathname === '/api/sarang/project-templates') return handleSarangProjectTemplates(request, env, url);
        if (url.pathname.startsWith('/api/sarang/project-templates/')) {
          const rest = decodeURIComponent(url.pathname.slice('/api/sarang/project-templates/'.length));
          const parts = rest.split('/');
          if (parts[1] === 'create') return handleSarangProjectTemplateCreate(request, env, parts[0]);
          if (parts[1] === 'update' && request.method === 'PUT') return handleSarangProjectTemplateUpdate(request, env, parts[0]);
        }
        if (url.pathname === '/api/sarang/memberships') return handleSarangMemberships(request, env, url);
        if (url.pathname.startsWith('/api/sarang/memberships/')) {
          const rest = decodeURIComponent(url.pathname.slice('/api/sarang/memberships/'.length));
          const parts = rest.split('/');
          const id = parts[0];
          const action = parts[1] || '';
          if (action === 'approve' || action === 'reject' || action === 'block') {
            return handleSarangMembershipItem(request, env, id, action);
          }
        }
        if (url.pathname === '/api/sarang/donations/summary') return handleSarangDonationSummary(request, env, url);
        if (url.pathname === '/api/sarang/donations/reconcile' && request.method === 'POST') return handleSarangDonationReconcile(request, env, url);
        if (url.pathname === '/api/sarang/donations') return handleSarangDonations(request, env, url);
        if (url.pathname.startsWith('/api/sarang/donations/')) {
          const rest = decodeURIComponent(url.pathname.slice('/api/sarang/donations/'.length));
          const parts = rest.split('/');
          const id = parts[0];
          const action = parts[1] || 'detail';
          if (action === 'detail' || action === 'verify' || action === 'reject' || action === 'post' || action === 'reverse') {
            return handleSarangDonationItem(request, env, id, action);
          }
        }
        if (url.pathname === '/api/notifications' || url.pathname.startsWith('/api/notifications/')) return handleSarangNotifications(request, env, url);
        // Generic Sarang proxy terakhir agar rute spesifik di atas tidak tertutup.
        if (url.pathname.startsWith('/api/sarang/')) return handleSarangProxy(request, env, url);

        // Pustaka domain (katalog buku & peminjaman)
        if (url.pathname === '/api/pustaka/books') return handlePustakaBooks(request, env, url);
        if (url.pathname.startsWith('/api/pustaka/books/')) {
          return handlePustakaBookItem(request, env, decodeURIComponent(url.pathname.slice('/api/pustaka/books/'.length)));
        }
        if (url.pathname === '/api/pustaka/loans') return handlePustakaLoans(request, env, url);
        if (url.pathname.startsWith('/api/pustaka/loans/')) {
          return handlePustakaLoanItem(request, env, decodeURIComponent(url.pathname.slice('/api/pustaka/loans/'.length)));
        }
        // Pustaka domain generik (library, author, publisher, category, copy, ebook, member, reservation, fine)
        const pustakaGenericMatch = url.pathname.match(/^\/api\/pustaka\/([a-z_]+)(?:\/(.+))?$/);
        if (pustakaGenericMatch) {
          const entity = pustakaGenericMatch[1];
          // normalise entity->key
          const entityKey = entity === 'library' ? 'libraries'
            : entity === 'author' ? 'authors'
            : entity === 'publisher' ? 'publishers'
            : entity === 'category' ? 'categories'
            : entity === 'copy' ? 'copies'
            : entity === 'ebook' ? 'ebooks'
            : entity === 'member' ? 'members'
            : entity === 'reservation' ? 'reservations'
            : entity === 'fine' ? 'fines'
            : entity;
          const coll = PUSTAKA_GENERIC_ENTITIES[entityKey];
          if (coll) {
            const rest = pustakaGenericMatch[2] ? decodeURIComponent(pustakaGenericMatch[2]) : '';
            if (!rest) return handlePustakaGeneric(request, env, url, coll);
            return handlePustakaGenericItem(request, env, rest, coll);
          }
        }
        return problem(404, 'not_found', 'Rute API tidak dikenal.');
      } catch (error) {
        return problem(500, 'internal_error', String(error));
      }
    }

    if (isProxyPath(url.pathname)) return proxy(request, env, url);

    return env.ASSETS.fetch(request);
}

export default {
  fetch(request, env, ctx) {
    return handleRequest(request, env, ctx);
  },
};

// ---------------------------------------------------------------------------
// Identitas pemilik e-wallet
// ---------------------------------------------------------------------------

/**
 * Sumber identitas `/api/freebuff/wallet*` setelah keluar dari Freebuff Sites.
 *
 * Urutan: service token antar-aplikasi (webapp Sarang) lalu sesi internal
 * (`/api/auth/login`). Pengguna sesi internal memakai sub `local:<login>`
 * karena tidak ada lagi klaim `sub` dari Freebuff.
 */
async function walletUser(request, env) {
  const serviceToken = String(request.headers.get('x-canapena-service-token') || '').trim();
  const serviceSub = String(request.headers.get('x-user-sub') || '').trim();
  if (serviceToken && env.CANAPENA_SERVICE_TOKEN && serviceToken === env.CANAPENA_SERVICE_TOKEN && serviceSub) {
    return {
      sub: serviceSub,
      name: request.headers.get('x-user-name') || '',
      email: request.headers.get('x-user-email') || '',
    };
  }
  const session = await currentSession(request, env);
  if (!session) return null;
  return { sub: `local:${session.login}`, name: session.name || session.login, email: '' };
}

async function handleFreebuffWallet(request, env) {
  const user = await walletUser(request, env);
  if (!user) return corsJsonBody({ detail: 'Belum masuk.' }, 401, 'no-store');
  const rows = await env.DB.prepare("SELECT * FROM records WHERE collection = 'ewallet' AND deleted = 0 AND json_extract(data, '$.owner_sub') = ? LIMIT 1").bind(user.sub).all();
  const row = (rows.results || [])[0];
  const data = row ? recordData(row) : null;
  const balance = Number(data?.amount || data?.balance || 0);
  return corsJsonBody({ ok: true, balance, wallet: data, wallet_id: row?.id || null }, 200, 'no-store');
}

async function handleFreebuffWalletDebit(request, env) {
  const user = await walletUser(request, env);
  if (!user) return corsJsonBody({ detail: 'Belum masuk.' }, 401, 'no-store');
  let body;
  try { body = await request.json(); } catch { body = {}; }
  const amount = Number(body?.amount);
  const projectId = String(body?.project_id || '').trim();
  const donorName = String(body?.donor_name || user.name || user.email || 'Semut').trim();
  if (!Number.isFinite(amount) || amount <= 0) return corsJsonBody({ detail: 'Nominal tidak sah.' }, 422, 'no-store');
  if (!projectId) return corsJsonBody({ detail: 'Proyek wajib dipilih.' }, 422, 'no-store');

  let project = null;
  try {
    project = await env.DB.prepare("SELECT * FROM records WHERE collection = 'project_activity' AND deleted = 0 AND (id = ? OR json_extract(data, '$.odoo_project_id') = ?) AND json_extract(data, '$.is_published') = 1 LIMIT 1").bind(projectId, projectId).first();
  } catch { project = null; }
  if (!project) return corsJsonBody({ detail: 'Proyek tidak ditemukan.' }, 404, 'no-store');
  const pdata = recordData(project);
  const odooProjectId = Number(pdata.odoo_project_id || 0);
  if (!Number.isInteger(odooProjectId) || odooProjectId <= 0) return corsJsonBody({ detail: 'Proyek belum terhubung ke Odoo.' }, 409, 'no-store');

  const rows = await env.DB.prepare("SELECT * FROM records WHERE collection = 'ewallet' AND deleted = 0 AND json_extract(data, '$.owner_sub') = ? LIMIT 1").bind(user.sub).all();
  const row = (rows.results || [])[0];
  if (!row) return corsJsonBody({ detail: 'Saldo tidak ditemukan.' }, 404, 'no-store');
  const data = recordData(row);
  const balance = Number(data?.amount || data?.balance || 0);
  if (balance < amount) return corsJsonBody({ detail: 'Saldo tidak cukup.' }, 409, 'no-store');

  const newBalance = balance - amount;
  const updated = { ...data, amount: newBalance, balance: newBalance, updated_at: new Date().toISOString() };
  await writeRecord(env, { id: row.id, collection: 'ewallet', data: updated });

  const settings = await loadSettings(env);
  const origin = normalizeOrigin(settings['odoo.url']);
  if (!origin) return corsJsonBody({ detail: 'Odoo belum terhubung.' }, 503, 'no-store');
  const colony = String(pdata.colony_code || '').toLowerCase();
  const payload = {
    colony,
    project_id: odooProjectId,
    amount,
    donor_name: donorName,
    donor_email: String(user.email || ''),
    donor_phone: '',
    is_anonymous: false,
    message: 'Donasi dari saldo e-wallet',
    transfer_ref: `wallet-${user.sub}-${Date.now()}`,
    proof: 'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
    proof_name: 'wallet-proof.png',
    proof_type: '',
    external_ref: `wallet-${Date.now()}-${Math.random().toString(36).slice(2)}`,
  };
  try {
    const response = await fetchWithTimeout(`${origin}/v1/public/donations`, { method: 'POST', headers: { 'content-type': 'application/json', accept: 'application/json', 'Idempotency-Key': `wallet-${Date.now()}-${Math.random().toString(36).slice(2)}` }, body: JSON.stringify(payload) }, 30000);
    let result = {};
    try { result = await response.json(); } catch { result = {}; }
    if (!response.ok) {
      // rollback balance
      await writeRecord(env, { id: row.id, collection: 'ewallet', data: { ...data, amount: balance, balance } });
      return corsJsonBody({ detail: result.detail || result.title || 'Donasi gagal.' }, response.status >= 400 ? response.status : 422, 'no-store');
    }
    return corsJsonBody({ ok: true, donation: result.donation || result, balance: newBalance }, 201, 'no-store');
  } catch (error) {
    await writeRecord(env, { id: row.id, collection: 'ewallet', data: { ...data, amount: balance, balance } });
    return corsJsonBody({ detail: `Odoo tidak dapat dihubungi: ${error.message}` }, 502, 'no-store');
  }
}

export {
  MENUS,
  COLLECTIONS,
  COLLECTION_ROLES,
  canUseCollection,
  isDedicatedSyncCollection,
  handleRecords,
  handleDelete,
  menusForRole,
  handleWebsites,
  handleWebsiteItem,
  handleWebPages,
  handleWebPageItem,
  handleBlogPosts,
  handleBlogPostItem,
  handleWebGalleries,
  handleWebGalleryItem,
  handleProjectActivities,
  handleProjectActivityItem,
  handleSarangMemberships,
  handleSarangMembershipItem,
  handleSarangProjectTemplates,
  handleSarangProjectTemplateCreate,
  handleSarangProjectTemplateUpdate,
  handlePustakaBooks,
  handlePustakaBookItem,
  handlePustakaLoans,
  handlePustakaLoanItem,
  handleTheaterQuote,
  handleTheaterQuoteItem,
  handleSarangToken,
  handleSarangProxy,
  sarangApiCall,
  handlePustakaGeneric,
  handlePustakaGenericItem,
  syncWebsiteDomain,
  syncPustakaDomain,
  syncResourceDomain,
};

async function syncMissionDomain(env, settings, report) {
  const watermarkKey = 'sync.mission_watermark';
  let watermark = String(settings[watermarkKey] || SYNC_WATERMARK_START);

  // --- Push outbox for misi ---
  try {
    const pending = await env.DB.prepare("SELECT * FROM outbox WHERE status = 'pending' ORDER BY id LIMIT 40").all();
    for (const row of pending.results || []) {
      if (row.collection !== 'misi') continue;
      try {
        if (row.op === 'delete') {
          if (row.odoo_id) await odooCall(env, settings, 'sarang.mission', 'unlink', [[row.odoo_id]]);
          await env.DB.prepare('DELETE FROM outbox WHERE id = ?').bind(row.id).run();
          await env.DB.prepare('DELETE FROM records WHERE id = ? AND deleted = 1').bind(row.record_id).run();
          report.pushed += 1;
          continue;
        }
        const record = await env.DB.prepare('SELECT * FROM records WHERE id = ? AND deleted = 0').bind(row.record_id).first();
        if (!record) { await env.DB.prepare('DELETE FROM outbox WHERE id = ?').bind(row.id).run(); continue; }
        const data = recordData(record);
        const payload = {
          title: String(data.title || 'Misi').trim(),
          description: data.description ? String(data.description).trim() : false,
        };
        if (data.department_id) payload.department_id = Number(data.department_id);
        if (data.template_id) payload.template_id = Number(data.template_id);
        if (data.due) payload.due = String(data.due);
        let odooId = row.odoo_id || record.odoo_id;
        if (odooId) {
          await odooCall(env, settings, 'sarang.mission', 'write', [[odooId], payload]);
        } else {
          odooId = await odooCall(env, settings, 'sarang.mission', 'create', [payload]);
        }
        await env.DB.prepare("DELETE FROM outbox WHERE record_id = ? AND op = 'upsert' AND id <= ?").bind(record.id, row.id).run();
        const newer = await env.DB.prepare('SELECT COUNT(*) AS total FROM outbox WHERE record_id = ?').bind(record.id).first();
        const remaining = Number(newer?.total || 0);
        await env.DB.prepare('UPDATE records SET odoo_id = ?, dirty = ? WHERE id = ?').bind(odooId, remaining > 0 ? 1 : 0, record.id).run();
        report.pushed += 1;
      } catch (error) {
        const attempts = Number(row.attempts || 0) + 1;
        const message = String(error).split('\n')[0];
        await env.DB.prepare("UPDATE outbox SET attempts = ?, last_error = ?, status = CASE WHEN ? >= 6 THEN 'blocked' ELSE 'pending' END WHERE id = ?").bind(attempts, message, attempts, row.id).run();
        if (/session|access denied/i.test(message)) throw error;
      }
    }
  } catch (error) {
    if (/session|access denied/i.test(String(error))) throw error;
    if (!/not found|404/i.test(String(error || ''))) report.message = report.message || String(error);
  }

  // --- Pull ---
  try {
    const rows = await odooCall(env, settings, 'sarang.mission', 'search_read', [[['write_date', '>', watermark]]], {
      fields: ['id', 'title', 'description', 'department_id', 'template_id', 'assigned_to_id', 'state', 'due', 'version', 'protocol_id', 'write_date'],
      limit: 200,
      order: 'write_date asc',
    });
    for (const r of rows || []) {
      const dept = Array.isArray(r.department_id) ? r.department_id : [r.department_id, ''];
      const tpl = Array.isArray(r.template_id) ? r.template_id : [r.template_id, ''];
      const assignee = Array.isArray(r.assigned_to_id) ? r.assigned_to_id : [r.assigned_to_id, ''];
      await upsertOdooRecord(env, 'misi', r.id, {
        title: r.title,
        description: r.description || '',
        department_id: dept[0] || null,
        department_name: dept[1] || '',
        template_id: tpl[0] || null,
        template_name: tpl[1] || '',
        assigned_to_id: assignee[0] || null,
        assigned_to_name: assignee[1] || '',
        state: r.state || 'proposed',
        due: r.due || '',
        version: r.version || 1,
        protocol_id: r.protocol_id || '',
        updated_at: r.write_date,
      }, r.write_date, watermark);
      if (String(r.write_date || '') > watermark) watermark = String(r.write_date);
    }
    await setSetting(env, watermarkKey, watermark);
    settings[watermarkKey] = watermark;
  } catch (error) {
    if (/session|access denied/i.test(String(error))) throw error;
    if (!/not found|404/i.test(String(error || ''))) report.message = report.message || String(error);
  }
}

async function syncMembershipDomain(env, settings, report) {
  const watermarkKey = 'sync.membership_watermark';
  let watermark = String(settings[watermarkKey] || SYNC_WATERMARK_START);

  // --- Push outbox for sarang_membership ---
  try {
    const pending = await env.DB.prepare("SELECT * FROM outbox WHERE status = 'pending' ORDER BY id LIMIT 40").all();
    for (const row of pending.results || []) {
      if (row.collection !== 'sarang_membership') continue;
      try {
        if (row.op === 'delete') {
          if (row.odoo_id) await odooCall(env, settings, 'sarang.membership', 'unlink', [[row.odoo_id]]);
          await env.DB.prepare('DELETE FROM outbox WHERE id = ?').bind(row.id).run();
          await env.DB.prepare('DELETE FROM records WHERE id = ? AND deleted = 1').bind(row.record_id).run();
          report.pushed += 1;
          continue;
        }
        const record = await env.DB.prepare('SELECT * FROM records WHERE id = ? AND deleted = 0').bind(row.record_id).first();
        if (!record) { await env.DB.prepare('DELETE FROM outbox WHERE id = ?').bind(row.id).run(); continue; }
        const data = recordData(record);
        const payload = {
          kind: data.kind === 'colony' ? 'colony' : 'member',
          status: data.status || 'pending',
          role_code: data.role_code || 'member',
          fee_mode: data.fee_mode === 'paid' ? 'paid' : 'free',
          approval_mode: data.approval_mode || 'steward',
          active: data.active !== false,
        };
        if (data.employee_id) payload.employee_id = Number(data.employee_id);
        if (data.department_id) payload.department_id = Number(data.department_id);
        if (data.fee_amount !== undefined) payload.fee_amount = Number(data.fee_amount || 0);
        if (data.valid_until) payload.valid_until = String(data.valid_until);
        if (data.decision_note) payload.decision_note = String(data.decision_note);
        let odooId = row.odoo_id || record.odoo_id;
        if (odooId) {
          await odooCall(env, settings, 'sarang.membership', 'write', [[odooId], payload]);
        } else {
          odooId = await odooCall(env, settings, 'sarang.membership', 'create', [payload]);
        }
        await env.DB.prepare("DELETE FROM outbox WHERE record_id = ? AND op = 'upsert' AND id <= ?").bind(record.id, row.id).run();
        const newer = await env.DB.prepare('SELECT COUNT(*) AS total FROM outbox WHERE record_id = ?').bind(record.id).first();
        const remaining = Number(newer?.total || 0);
        await env.DB.prepare('UPDATE records SET odoo_id = ?, dirty = ? WHERE id = ?').bind(odooId, remaining > 0 ? 1 : 0, record.id).run();
        report.pushed += 1;
      } catch (error) {
        const attempts = Number(row.attempts || 0) + 1;
        const message = String(error).split('\n')[0];
        await env.DB.prepare("UPDATE outbox SET attempts = ?, last_error = ?, status = CASE WHEN ? >= 6 THEN 'blocked' ELSE 'pending' END WHERE id = ?").bind(attempts, message, attempts, row.id).run();
        if (/session|access denied/i.test(message)) throw error;
      }
    }
  } catch (error) {
    if (/session|access denied/i.test(String(error))) throw error;
    if (!/not found|404/i.test(String(error || ''))) report.message = report.message || String(error);
  }

  // --- Pull ---
  try {
    const rows = await odooCall(env, settings, 'sarang.membership', 'search_read', [[['write_date', '>', watermark]]], {
      fields: ['id', 'employee_id', 'department_id', 'kind', 'status', 'role_code', 'fee_mode', 'fee_amount', 'approval_mode', 'valid_until', 'decision_note', 'active', 'write_date'],
      limit: 200,
      order: 'write_date asc',
    });
    for (const r of rows || []) {
      const emp = Array.isArray(r.employee_id) ? r.employee_id : [r.employee_id, ''];
      const dept = Array.isArray(r.department_id) ? r.department_id : [r.department_id, ''];
      await upsertOdooRecord(env, 'sarang_membership', r.id, {
        employee_id: emp[0] || null,
        employee_name: emp[1] || '',
        department_id: dept[0] || null,
        department_name: dept[1] || '',
        kind: r.kind || 'member',
        status: r.status || 'pending',
        role_code: r.role_code || 'member',
        fee_mode: r.fee_mode || 'free',
        fee_amount: r.fee_amount || 0,
        approval_mode: r.approval_mode || 'steward',
        valid_until: r.valid_until || '',
        decision_note: r.decision_note || '',
        active: !!r.active,
        updated_at: r.write_date,
      }, r.write_date, watermark);
      if (String(r.write_date || '') > watermark) watermark = String(r.write_date);
    }
    await setSetting(env, watermarkKey, watermark);
    settings[watermarkKey] = watermark;
  } catch (error) {
    if (/session|access denied/i.test(String(error))) throw error;
    if (!/not found|404/i.test(String(error || ''))) report.message = report.message || String(error);
  }
}

async function syncProductDomain(env, settings, report) {
  const watermarkKey = 'sync.product_watermark';
  let watermark = String(settings[watermarkKey] || SYNC_WATERMARK_START);

  // --- Push outbox for sarang_products ---
  try {
    const pending = await env.DB.prepare("SELECT * FROM outbox WHERE status = 'pending' ORDER BY id LIMIT 40").all();
    for (const row of pending.results || []) {
      if (row.collection !== 'sarang_products') continue;
      try {
        if (row.op === 'delete') {
          if (row.odoo_id) await odooCall(env, settings, 'product.product', 'unlink', [[row.odoo_id]]);
          await env.DB.prepare('DELETE FROM outbox WHERE id = ?').bind(row.id).run();
          await env.DB.prepare('DELETE FROM records WHERE id = ? AND deleted = 1').bind(row.record_id).run();
          report.pushed += 1;
          continue;
        }
        const record = await env.DB.prepare('SELECT * FROM records WHERE id = ? AND deleted = 0').bind(row.record_id).first();
        if (!record) { await env.DB.prepare('DELETE FROM outbox WHERE id = ?').bind(row.id).run(); continue; }
        const data = recordData(record);
        const payload = {
          name: String(data.name || 'Produk').trim(),
          default_code: data.default_code ? String(data.default_code).trim() : false,
          list_price: Number(data.list_price || 0),
          active: data.active !== false,
        };
        let odooId = row.odoo_id || record.odoo_id;
        if (odooId) {
          await odooCall(env, settings, 'product.product', 'write', [[odooId], payload]);
        } else {
          odooId = await odooCall(env, settings, 'product.product', 'create', [payload]);
        }
        await env.DB.prepare("DELETE FROM outbox WHERE record_id = ? AND op = 'upsert' AND id <= ?").bind(record.id, row.id).run();
        const newer = await env.DB.prepare('SELECT COUNT(*) AS total FROM outbox WHERE record_id = ?').bind(record.id).first();
        const remaining = Number(newer?.total || 0);
        await env.DB.prepare('UPDATE records SET odoo_id = ?, dirty = ? WHERE id = ?').bind(odooId, remaining > 0 ? 1 : 0, record.id).run();
        report.pushed += 1;
      } catch (error) {
        const attempts = Number(row.attempts || 0) + 1;
        const message = String(error).split('\n')[0];
        await env.DB.prepare("UPDATE outbox SET attempts = ?, last_error = ?, status = CASE WHEN ? >= 6 THEN 'blocked' ELSE 'pending' END WHERE id = ?").bind(attempts, message, attempts, row.id).run();
        if (/session|access denied/i.test(message)) throw error;
      }
    }
  } catch (error) {
    if (/session|access denied/i.test(String(error))) throw error;
    if (!/not found|404/i.test(String(error || ''))) report.message = report.message || String(error);
  }

  // --- Pull ---
  try {
    const rows = await odooCall(env, settings, 'product.product', 'search_read', [[['write_date', '>', watermark]]], {
      fields: ['id', 'name', 'default_code', 'list_price', 'active', 'write_date'],
      limit: 200,
      order: 'write_date asc',
    });
    for (const r of rows || []) {
      await upsertOdooRecord(env, 'sarang_products', r.id, {
        name: r.name,
        default_code: r.default_code || '',
        list_price: r.list_price || 0,
        active: !!r.active,
        updated_at: r.write_date,
      }, r.write_date, watermark);
      if (String(r.write_date || '') > watermark) watermark = String(r.write_date);
    }
    await setSetting(env, watermarkKey, watermark);
    settings[watermarkKey] = watermark;
  } catch (error) {
    if (/session|access denied/i.test(String(error))) throw error;
    if (!/not found|404/i.test(String(error || ''))) report.message = report.message || String(error);
  }
}

async function syncTheaterDomain(env, settings, report) {
  const watermarkKey = 'sync.theater_watermark';
  let watermark = String(settings[watermarkKey] || SYNC_WATERMARK_START);

  // --- Push outbox for teater ---
  try {
    const pending = await env.DB.prepare("SELECT * FROM outbox WHERE status = 'pending' ORDER BY id LIMIT 40").all();
    for (const row of pending.results || []) {
      if (row.collection !== 'teater') continue;
      try {
        if (row.op === 'delete') {
          if (row.odoo_id) await odooCall(env, settings, 'sarang.theater', 'unlink', [[row.odoo_id]]);
          await env.DB.prepare('DELETE FROM outbox WHERE id = ?').bind(row.id).run();
          await env.DB.prepare('DELETE FROM records WHERE id = ? AND deleted = 1').bind(row.record_id).run();
          report.pushed += 1;
          continue;
        }
        const record = await env.DB.prepare('SELECT * FROM records WHERE id = ? AND deleted = 0').bind(row.record_id).first();
        if (!record) { await env.DB.prepare('DELETE FROM outbox WHERE id = ?').bind(row.id).run(); continue; }
        const data = recordData(record);
        const payload = {
          name: String(data.name || 'Teater').trim(),
          state: data.state || 'draft',
          channel: data.channel || false,
          tiktok_username: data.tiktok_username || false,
        };
        if (!record.odoo_id) payload.slug = String(data.slug || '').trim();
        let odooId = row.odoo_id || record.odoo_id;
        if (odooId) {
          await odooCall(env, settings, 'sarang.theater', 'write', [[odooId], payload]);
        } else {
          odooId = await odooCall(env, settings, 'sarang.theater', 'create', [payload]);
        }
        await env.DB.prepare("DELETE FROM outbox WHERE record_id = ? AND op = 'upsert' AND id <= ?").bind(record.id, row.id).run();
        const newer = await env.DB.prepare('SELECT COUNT(*) AS total FROM outbox WHERE record_id = ?').bind(record.id).first();
        const remaining = Number(newer?.total || 0);
        await env.DB.prepare('UPDATE records SET odoo_id = ?, dirty = ? WHERE id = ?').bind(odooId, remaining > 0 ? 1 : 0, record.id).run();
        report.pushed += 1;
      } catch (error) {
        const attempts = Number(row.attempts || 0) + 1;
        const message = String(error).split('\n')[0];
        await env.DB.prepare("UPDATE outbox SET attempts = ?, last_error = ?, status = CASE WHEN ? >= 6 THEN 'blocked' ELSE 'pending' END WHERE id = ?").bind(attempts, message, attempts, row.id).run();
        if (/session|access denied/i.test(message)) throw error;
      }
    }
  } catch (error) {
    if (/session|access denied/i.test(String(error))) throw error;
    if (!/not found|404/i.test(String(error || ''))) report.message = report.message || String(error);
  }

  // --- Pull ---
  try {
    const rows = await odooCall(env, settings, 'sarang.theater', 'search_read', [[['write_date', '>', watermark]]], {
      fields: ['id', 'name', 'slug', 'state', 'channel', 'tiktok_username', 'write_date'],
      limit: 200,
      order: 'write_date asc',
    });
    for (const r of rows || []) {
      await upsertOdooRecord(env, 'teater', r.id, {
        name: r.name,
        slug: r.slug,
        state: r.state,
        channel: r.channel || '',
        tiktok_username: r.tiktok_username || '',
        updated_at: r.write_date,
      }, r.write_date, watermark);
      if (String(r.write_date || '') > watermark) watermark = String(r.write_date);
    }
    await setSetting(env, watermarkKey, watermark);
    settings[watermarkKey] = watermark;
  } catch (error) {
    if (/session|access denied/i.test(String(error))) throw error;
    if (!/not found|404/i.test(String(error || ''))) report.message = report.message || String(error);
  }
}

async function syncColonyDomain(env, settings, report) {
  const watermarkKey = 'sync.colony_watermark';
  let watermark = String(settings[watermarkKey] || SYNC_WATERMARK_START);

  // --- Push outbox for koloni ---
  try {
    const pending = await env.DB.prepare("SELECT * FROM outbox WHERE status = 'pending' ORDER BY id LIMIT 40").all();
    for (const row of pending.results || []) {
      if (row.collection !== 'koloni') continue;
      try {
        const record = await env.DB.prepare('SELECT * FROM records WHERE id = ? AND deleted = 0').bind(row.record_id).first();
        if (!record) { await env.DB.prepare('DELETE FROM outbox WHERE id = ?').bind(row.id).run(); continue; }
        const data = recordData(record);
        const odooId = row.odoo_id || record.odoo_id;
        if (!odooId) { await env.DB.prepare('DELETE FROM outbox WHERE id = ?').bind(row.id).run(); continue; }
        const payload = {};
        if (data.name !== undefined) payload.name = String(data.name || '').trim();
        if (data.code !== undefined) payload.sarang_code = String(data.code || '').trim() || false;
        if (data.status !== undefined) payload.sarang_status = String(data.status || '').trim();
        if (data.host !== undefined) payload.sarang_host = String(data.host || '').trim() || false;
        await odooCall(env, settings, 'hr.department', 'write', [[odooId], payload]);
        await env.DB.prepare("DELETE FROM outbox WHERE record_id = ? AND op = 'upsert' AND id <= ?").bind(record.id, row.id).run();
        const newer = await env.DB.prepare('SELECT COUNT(*) AS total FROM outbox WHERE record_id = ?').bind(record.id).first();
        const remaining = Number(newer?.total || 0);
        await env.DB.prepare('UPDATE records SET dirty = ? WHERE id = ?').bind(remaining > 0 ? 1 : 0, record.id).run();
        report.pushed += 1;
      } catch (error) {
        const attempts = Number(row.attempts || 0) + 1;
        const message = String(error).split('\n')[0];
        await env.DB.prepare("UPDATE outbox SET attempts = ?, last_error = ?, status = CASE WHEN ? >= 6 THEN 'blocked' ELSE 'pending' END WHERE id = ?").bind(attempts, message, attempts, row.id).run();
        if (/session|access denied/i.test(message)) throw error;
      }
    }
  } catch (error) {
    if (/session|access denied/i.test(String(error))) throw error;
    if (!/not found|404/i.test(String(error || ''))) report.message = report.message || String(error);
  }

  // --- Pull ---
  try {
    const rows = await odooCall(env, settings, 'hr.department', 'search_read', [[['sarang_code', '!=', false]]], {
      fields: ['id', 'name', 'sarang_code', 'sarang_status', 'sarang_host', 'sarang_protocol_id', 'write_date'],
      limit: 200,
      order: 'write_date asc',
    });
    for (const r of rows || []) {
      await upsertOdooRecord(env, 'koloni', r.id, {
        name: r.name,
        code: r.sarang_code || '',
        status: r.sarang_status || 'draft',
        host: r.sarang_host || '',
        protocol_id: r.sarang_protocol_id || '',
        updated_at: r.write_date,
      }, r.write_date, watermark);
      if (String(r.write_date || '') > watermark) watermark = String(r.write_date);
    }
    await setSetting(env, watermarkKey, watermark);
    settings[watermarkKey] = watermark;
  } catch (error) {
    if (/session|access denied/i.test(String(error))) throw error;
    if (!/not found|404/i.test(String(error || ''))) report.message = report.message || String(error);
  }
}

async function syncDonationDomain(env, settings, report) {
  const watermarkKey = 'sync.donation_watermark';
  let watermark = String(settings[watermarkKey] || SYNC_WATERMARK_START);

  // --- Pull only (donations are created/acted via Odoo endpoints) ---
  try {
    const rows = await odooCall(env, settings, 'sarang.donation', 'search_read', [[['write_date', '>', watermark]]], {
      fields: ['id', 'name', 'state', 'amount_total', 'donor_name', 'project_id', 'write_date'],
      limit: 200,
      order: 'write_date asc',
    });
    for (const r of rows || []) {
      const proj = Array.isArray(r.project_id) ? r.project_id : [r.project_id, ''];
      await upsertOdooRecord(env, 'donasi', r.id, {
        name: r.name,
        state: r.state,
        amount: r.amount_total || 0,
        donor_name: r.donor_name || '',
        project_id: proj[0] || null,
        project_name: proj[1] || '',
        updated_at: r.write_date,
      }, r.write_date, watermark);
      if (String(r.write_date || '') > watermark) watermark = String(r.write_date);
    }
    await setSetting(env, watermarkKey, watermark);
    settings[watermarkKey] = watermark;
  } catch (error) {
    if (/session|access denied/i.test(String(error))) throw error;
    if (!/not found|404/i.test(String(error || ''))) report.message = report.message || String(error);
  }
}

async function syncEventDomain(env, settings, report) {
  const watermarkKey = 'sync.event_watermark';
  let watermark = String(settings[watermarkKey] || SYNC_WATERMARK_START);

  try {
    const rows = await odooCall(env, settings, 'sarang.event', 'search_read', [[['write_date', '>', watermark]]], {
      fields: ['id', 'seq', 'event_type', 'subject', 'data', 'actor_employee_id', 'department_id', 'create_date', 'write_date'],
      limit: 500,
      order: 'write_date asc',
    });
    for (const r of rows || []) {
      const actor = Array.isArray(r.actor_employee_id) ? r.actor_employee_id : [r.actor_employee_id, ''];
      const dept = Array.isArray(r.department_id) ? r.department_id : [r.department_id, ''];
      await upsertOdooRecord(env, 'sarang_event', r.id, {
        seq: r.seq || 0,
        type: r.event_type || '',
        subject: r.subject || '',
        data: r.data || {},
        actor: actor[0] || null,
        department_id: dept[0] || null,
        at: r.create_date ? (String(r.create_date).endsWith('Z') ? r.create_date : r.create_date + 'Z') : null,
        updated_at: r.write_date,
      }, r.write_date, watermark);
      if (String(r.write_date || '') > watermark) watermark = String(r.write_date);
    }
    await setSetting(env, watermarkKey, watermark);
    settings[watermarkKey] = watermark;
  } catch (error) {
    if (/session|access denied/i.test(String(error))) throw error;
    if (!/not found|404/i.test(String(error || ''))) report.message = report.message || String(error);
  }
}

async function handleSarangDonationSummary(request, env, url) {
  const session = await currentSession(request, env);
  if (!session) return problem(401, 'unauthenticated', 'Sesi berakhir. Masuk lagi.');
  if (session.role !== 'ratu' && session.role !== 'admin') return problem(403, 'forbidden', 'Hanya ratu/admin.');
  const settings = await loadSettings(env);
  const loginRes = await odooLogin(env, settings);
  if (!loginRes.ok) return problem(503, 'odoo_unavailable', loginRes.message);

  const myColony = await colonyCodeForSession(env, settings, session);
  if (session.role === 'ratu' && !myColony) return problem(403, 'forbidden', 'Koloni ratu tidak ditemukan.');

  let result;
  try {
    result = await sarangApiCall(env, settings, '/v1/donations?limit=200', 'GET');
  } catch (error) {
    return problem(error.status || 502, 'sarang_api_error', String(error.message || error), error.retryAfter ? { 'retry-after': String(error.retryAfter) } : {});
  }
  const items = Array.isArray(result?.items) ? result.items : [];
  const filtered = (session.role === 'ratu' && myColony)
    ? items.filter((item) => String(item.colony || '').toUpperCase() === myColony)
    : items;

  const totals = new Map();
  let verifiedMoveCount = 0;
  for (const donation of filtered) {
    const state = String(donation.state || '').toLowerCase();
    if (!['verified', 'posted'].includes(state)) continue;
    const allocations = Array.isArray(donation.allocations) ? donation.allocations : [];
    const hasMove = state === 'posted' && Number(donation.account_move_id || 0) > 0;
    if (hasMove) verifiedMoveCount += 1;
    if (allocations.length) {
      for (const allocation of allocations) {
        const pid = allocation.project_id || 'unknown';
        const amount = Number(allocation.amount || 0);
        const pname = allocation.project || '';
        if (!totals.has(pid)) totals.set(pid, { project_id: pid, project_name: pname, total: 0, count: 0, posted_moves: 0 });
        const entry = totals.get(pid);
        entry.total += amount;
        entry.count += 1;
        if (hasMove) entry.posted_moves += 1;
        if (!entry.project_name && pname) entry.project_name = pname;
      }
    } else {
      const pid = 'unknown';
      const amount = Number(donation.amount || 0);
      if (!totals.has(pid)) totals.set(pid, { project_id: pid, project_name: '', total: 0, count: 0, posted_moves: 0 });
      const entry = totals.get(pid);
      entry.total += amount;
      entry.count += 1;
      if (hasMove) entry.posted_moves += 1;
    }
  }
  return jsonBody({ items: [...totals.values()], authoritative: true, verified_move_count: verifiedMoveCount });
}

async function handleSarangDonationReconcile(request, env, url) {
  const session = await currentSession(request, env);
  if (!session) return problem(401, 'unauthenticated', 'Sesi berakhir. Masuk lagi.');
  if (session.role !== 'ratu' && session.role !== 'admin') return problem(403, 'forbidden', 'Hanya ratu/admin.');
  const settings = await loadSettings(env);
  const loginRes = await odooLogin(env, settings);
  if (!loginRes.ok) return problem(503, 'odoo_unavailable', loginRes.message);

  const myColony = await colonyCodeForSession(env, settings, session);
  if (session.role === 'ratu' && !myColony) return problem(403, 'forbidden', 'Koloni ratu tidak ditemukan.');

  let donationResult;
  let projectResult = { items: [] };
  try {
    donationResult = await sarangApiCall(env, settings, '/v1/donations?limit=200', 'GET');
    projectResult = await sarangApiCall(env, settings, '/v1/public/projects', 'GET');
  } catch (error) {
    return problem(error.status || 502, 'sarang_api_error', String(error.message || error), error.retryAfter ? { 'retry-after': String(error.retryAfter) } : {});
  }

  const donations = Array.isArray(donationResult?.items) ? donationResult.items : [];
  const filteredDonations = (session.role === 'ratu' && myColony)
    ? donations.filter((item) => String(item.colony || '').toUpperCase() === myColony)
    : donations;
  const authoritativeRaised = new Map();
  for (const project of (Array.isArray(projectResult?.items) ? projectResult.items : [])) {
    authoritativeRaised.set(String(project.id), Number(project.raised || 0));
  }

  const totals = new Map();
  let verifiedMoveCount = 0;
  for (const donation of filteredDonations) {
    const state = String(donation.state || '').toLowerCase();
    if (!['verified', 'posted'].includes(state)) continue;
    const hasMove = state === 'posted' && Number(donation.account_move_id || 0) > 0;
    if (hasMove) verifiedMoveCount += 1;
    const allocations = Array.isArray(donation.allocations) ? donation.allocations : [];
    if (allocations.length) {
      for (const allocation of allocations) {
        const pid = String(allocation.project_id || '');
        if (!pid) continue;
        const amount = Number(allocation.amount || 0);
        totals.set(pid, (totals.get(pid) || 0) + amount);
      }
    }
  }

  const projects = await env.DB.prepare("SELECT id, data FROM records WHERE collection = 'project_activity' AND deleted = 0").all();
  let updated = 0;
  for (const [pid, total] of totals.entries()) {
    for (const p of projects.results || []) {
      let pdata = {};
      try { pdata = JSON.parse(p.data || '{}'); } catch { pdata = {}; }
      if (String(pdata.odoo_project_id || pdata.id || '') !== pid && String(p.id) !== pid) continue;
      const raised = authoritativeRaised.has(pid) ? authoritativeRaised.get(pid) : total;
      pdata.funding_raised = raised;
      pdata.funding_reconciled_at = new Date().toISOString();
      pdata.funding_reconcile_source = authoritativeRaised.has(pid) ? 'odoo_journal' : 'odoo_donation';
      await env.DB.prepare('UPDATE records SET data = ?, dirty = 1 WHERE id = ?').bind(JSON.stringify(pdata), p.id).run();
      updated += 1;
    }
  }
  return jsonBody({
    ok: true,
    updated,
    authoritative: true,
    verified_move_count: verifiedMoveCount,
    totals: [...totals.entries()].map(([k, v]) => ({ project_id: k, total: v, raised: authoritativeRaised.get(k) ?? v })),
  });
}
