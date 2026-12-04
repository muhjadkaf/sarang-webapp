import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import { pathToFileURL } from 'node:url';

const ROOT = '/workspace/chats/ff8cda8846cf8dc1a137f042/build/web';
const workerMod = await import(pathToFileURL('/workspace/chats/ff8cda8846cf8dc1a137f042/worker.js').href);
const worker = workerMod.default;

function serveAsset(reqUrl) {
  let p = decodeURIComponent(new URL(reqUrl, 'http://localhost').pathname);
  if (p === '/') p = '/index.html';
  const file = path.join(ROOT, p);
  if (!file.startsWith(ROOT)) return null;
  try {
    const stat = fs.statSync(file);
    if (stat.isDirectory()) {
      const idx = path.join(file, 'index.html');
      if (fs.existsSync(idx)) return fs.readFileSync(idx);
    }
    return fs.readFileSync(file);
  } catch { return null; }
}

const mime = (f) => {
  const ext = path.extname(f).toLowerCase();
  return ({'.html':'text/html','.js':'application/javascript','.css':'text/css','.json':'application/json','.png':'image/png','.svg':'image/svg+xml','.glb':'model/gltf-binary','.gltf':'model/gltf+json','.hdr':'application/octet-stream','.woff2':'font/woff2','.ico':'image/x-icon'})[ext] || 'application/octet-stream';
};

const env = {
  SARANG_API_ORIGIN: 'http://127.0.0.1:8123',
  ASSETS: {
    fetch: async (request) => {
      const u = new URL(request.url);
      const data = serveAsset(u.pathname);
      if (data == null) return new Response('Not Found', { status: 404 });
      let mimePath = u.pathname;
      if (mimePath.endsWith('/')) mimePath += 'index.html';
      return new Response(data, { status: 200, headers: { 'content-type': mime(mimePath) } });
    },
  },
};

const PORT = 3000;
const server = http.createServer(async (req, res) => {
  try {
    const url = `http://localhost:${PORT}${req.url}`;
    const headers = new Headers();
    for (const [k,v] of Object.entries(req.headers)) headers.set(k, v);
    const init = { method: req.method, headers };
    if (req.method !== 'GET' && req.method !== 'HEAD') {
      const chunks = [];
      for await (const c of req) chunks.push(c);
      init.body = Buffer.concat(chunks);
      init.duplex = 'half';
    }
    const request = new Request(url, init);
    const response = await worker.fetch(request, env);
    res.statusCode = response.status;
    response.headers.forEach((v,k) => res.setHeader(k, v));
    const buf = Buffer.from(await response.arrayBuffer());
    res.end(buf);
  } catch (e) {
    res.statusCode = 500;
    res.end(String(e));
  }
});

server.listen(PORT, '0.0.0.0', () => console.log('listening', PORT));