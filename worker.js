/**
 * Sarang Semut Webapp — Worker Freebuff Sites.
 *
 * Tugas:
 *  1. Menyajikan build Flutter web (`build/web`) sebagai aset statis.
 *  2. Meneruskan panggilan API (`/v1`, `/api`, `/web`, `/scentmod`, `/scent`,
 *     `/alkaff`, `/websocket`, `/.well-known`) ke backend Sarang Semut/Odoo dari
 *     sisi server, sehingga browser tetap same-origin dan tidak terkena CORS.
 *
 * Origin backend diatur lewat variabel `SARANG_API_ORIGIN` (Sites → Secrets /
 * environment variable). Tanpa itu dipakai default di bawah.
 */
const DEFAULT_API_ORIGIN = 'https://namlah.lokal.or.id';

const PROXY_PATHS = ['/v1', '/api', '/web', '/scentmod', '/scent', '/alkaff', '/websocket', '/.well-known'];

function isProxyPath(pathname) {
  return PROXY_PATHS.some((prefix) => pathname === prefix || pathname.startsWith(`${prefix}/`));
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

export default {
  async fetch(request, env) {
    const url = new URL(request.url);

    if (url.pathname === '/healthz') {
      return new Response(JSON.stringify({ ok: true, proxy: env.SARANG_API_ORIGIN || DEFAULT_API_ORIGIN }), {
        headers: { 'content-type': 'application/json; charset=utf-8' },
      });
    }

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

    const init = {
      method: request.method,
      headers,
      redirect: 'manual',
    };
    if (request.method !== 'GET' && request.method !== 'HEAD') {
      init.body = request.body;
    }

    let upstream;
    try {
      upstream = await fetch(target, init);
    } catch (error) {
      return new Response(
        JSON.stringify({ ok: false, code: 'upstream_unreachable', detail: `${error}` }),
        { status: 502, headers: { 'content-type': 'application/problem+json' } },
      );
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
  },
};
