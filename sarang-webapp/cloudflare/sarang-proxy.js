/**
 * Proxy Cloudflare untuk domain kustom Sarang Semut.
 *
 * `sarang.lokal.or.id` adalah Workers Custom Domain di akun Cloudflare pemilik
 * yang meneruskan permintaan ke situs produksi Freebuff Sites. Worker ini tidak
 * menyimpan data dan tidak mengubah isi; semua API (`/api/*`) tetap dilayani
 * situs Freebuff beserta D1 production-nya.
 *
 * Dibuat lewat API Cloudflare:
 *   PUT /accounts/<account>/workers/scripts/sarang-webapp-proxy
 *   PUT /accounts/<account>/workers/domains
 *     { zone_id, hostname: "sarang.lokal.or.id",
 *       service: "sarang-webapp-proxy", environment: "production" }
 *
 * Ganti ORIGIN bila subdomain produksi situs berubah.
 */
const ORIGIN = 'https://sarang-semut-webapp-p35x0b.freebuff.site';
const ORIGIN_HOST = new URL(ORIGIN).host;

export default {
  async fetch(request) {
    const url = new URL(request.url);
    const target = new URL(url.pathname + url.search, ORIGIN);

    const headers = new Headers(request.headers);
    for (const name of [
      'host',
      'cf-connecting-ip',
      'cf-ipcountry',
      'cf-ray',
      'cf-visitor',
      'x-forwarded-proto',
      'x-real-ip',
    ]) {
      headers.delete(name);
    }

    const init = { method: request.method, headers, redirect: 'manual' };
    if (request.method !== 'GET' && request.method !== 'HEAD') init.body = request.body;

    let upstream;
    try {
      upstream = await fetch(target, init);
    } catch (error) {
      return new Response(JSON.stringify({ ok: false, error: `Origin tidak terjangkau: ${error}` }), {
        status: 502,
        headers: { 'content-type': 'application/json; charset=utf-8' },
      });
    }

    const out = new Headers(upstream.headers);
    const location = out.get('location');
    if (location) {
      try {
        const resolved = new URL(location, target);
        if (resolved.host === ORIGIN_HOST) {
          out.set('location', `${url.origin}${resolved.pathname}${resolved.search}`);
        }
      } catch {
        /* biarkan location apa adanya */
      }
    }

    out.set('x-sarang-proxy', 'freebuff-sites');
    return new Response(upstream.body, { status: upstream.status, headers: out });
  },
};
