export default {
  async fetch(request) {
    const url = new URL(request.url);
    if (url.pathname === '/' || url.pathname === '/index.html') {
      const index = await fetch('lokal-scent-theater/dist/index.html');
      const body = await index.text();
      return new Response(body, {
        headers: { 'content-type': 'text/html; charset=utf-8' }
      });
    }
    if (url.pathname.startsWith('/assets/')) {
      const file = url.pathname.substring('/assets/'.length);
      const content = await fetch(`lokal-scent-theater/dist/assets/${file}`);
      const buf = await content.arrayBuffer();
      const ext = file.split('.').pop();
      const mime = { js: 'application/javascript', css: 'text/css', html: 'text/html' }[ext] || 'application/octet-stream';
      return new Response(buf, { headers: { 'content-type': mime } });
    }
    return new Response('Not Found', { status: 404 });
  }
};
