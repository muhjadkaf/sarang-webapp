const http = require('http');
const url = require('url');

const THEATERS = [
  { name: 'Teater Parfum', slug: 'teater-parfum', actions: ['start', 'stop', 'ack'] },
];
const PRODUCTS = [
  { id: 1, name: 'Parfum Kopi Dingin', code: 'PK-01', price: 150000, currency: 'IDR', category: 'Kopi', description: 'Aroma kopi dingin dengan nuansa karamel.', active: true },
  { id: 2, name: 'Marbella Rose', code: 'MR-02', price: 220000, currency: 'IDR', category: 'Floral', description: 'Rose elegan untuk malam hari.', active: true },
];
let scenes = [{ id: 'scene-1', name: 'Adegan 1' }];

function json(res, status, body) {
  res.writeHead(status, { 'Content-Type': 'application/json' });
  res.end(JSON.stringify(body));
}

function auth(req) {
  const h = req.headers.authorization || '';
  return h.startsWith('Bearer ');
}

const server = http.createServer((req, res) => {
  const parsed = url.parse(req.url, true);
  const path = parsed.pathname;
  let body = '';
  req.on('data', (c) => (body += c));
  req.on('end', () => {
    if (path === '/v1/auth/token' && req.method === 'POST') {
      return json(res, 200, {
        token: 'mock-token',
        refresh_token: 'mock-refresh',
        expires_at: new Date(Date.now() + 3600000).toISOString(),
        worker: { id: 'w1', name: 'Tester', code: 'T1' },
        colony: { id: 'c1', code: 'COL', name: 'Koloni', status: 'active', timezone: 'Asia/Jakarta' },
        roles: ['member', 'steward', 'admin'],
      });
    }
    if (!auth(req)) return json(res, 401, { code: 'unauthenticated', detail: 'no token' });

    if (path === '/v1/theaters' && req.method === 'GET') {
      return json(res, 200, THEATERS);
    }
    if (path === '/v1/products' && req.method === 'GET') {
      return json(res, 200, PRODUCTS);
    }
    const mDetail = path.match(/^\/v1\/theaters\/([^/]+)$/);
    if (mDetail && req.method === 'GET') {
      const t = THEATERS.find((x) => x.slug === mDetail[1]);
      if (!t) return json(res, 404, { code: 'not_found', detail: 'not found' });
      return json(res, 200, t);
    }
    const mLive = path.match(/^\/v1\/theaters\/([^/]+)\/live$/);
    if (mLive && req.method === 'POST') {
      const p = JSON.parse(body || '{}');
      const t = THEATERS.find((x) => x.slug === mLive[1]);
      if (!t) return json(res, 404, { code: 'not_found', detail: 'not found' });
      return json(res, 200, { ...t, lastAction: p.action });
    }
    const mScenes = path.match(/^\/v1\/theaters\/([^/]+)\/scenes$/);
    if (mScenes && req.method === 'GET') {
      return json(res, 200, scenes);
    }
    return json(res, 404, { code: 'not_found', detail: 'route' });
  });
});

server.listen(8123, () => console.log('mock gateway listening 8123'));