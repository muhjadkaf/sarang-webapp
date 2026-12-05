# Sarang Semut — Web App

Repository utama platform Sarang Semut: https://github.com/muhjadkaf/SARANG-SEMUT.
Repo ini berisi client web app: **[`sarang-webapp/`](sarang-webapp/README.md)**
(Flutter web + Worker Freebuff Sites + D1). Semua kode, aset, teater, dan
manifest deploy ada di dalam folder itu. Dokumen ini hanya penunjuk.

- **App, cara jalan, build & deploy**: [`sarang-webapp/README.md`](sarang-webapp/README.md)
- **Checklist parity fitur**: [`PARITY.md`](PARITY.md)
- **Rancangan modul Odoo** (usulan, belum berupa kode modul):
  [`sarang-semut-module-structure.md`](sarang-semut-module-structure.md)

## Lokasi penting

| Hal | Lokasi |
| --- | --- |
| App Flutter (sumber) | `sarang-webapp/lib/` |
| Aset Flutter (sumber) | `sarang-webapp/web/` |
| Worker + `/api/*` + `/v1/*` (proxy) | `sarang-webapp/worker.js` |
| Teater (Vite + Three.js + server Node lokal) | `sarang-webapp/theater/` |
| Aset teater same-origin | `sarang-webapp/build/web/theater/` |
| Manifest deploy (satu-satunya) | `sarang-webapp/sites_manifest.json` |

## Lingkungan

- **Produksi**: https://sarangku-webapp-860v6t.freebuff.site (published,
  binding D1 `DB` production terpasang).
- **Teater same-origin**: `/theater/` (panggung 3D) dan `/theater/console`
  (konsol LIVE). Aset teater di `sarang-webapp/build/web/theater/` dipulihkan
  dari build terakhir (tidak dibangun ulang). Connector TikTok nyata,
  `/api/quote`, `/api/namlah-qr`, `/api/coin-drive/prompt`, dan
  `/api/live/start|stop` hanya ada di `sarang-webapp/theater/server` (Node)
  di venue; Worker membalas 404 untuk rute itu.
- **Domain kustom**: https://sarang.lokal.or.id (proyek Cloudflare terpisah;
  skripnya tidak ada di repo ini).

Build dan deploy selalu dari folder `sarang-webapp/` dengan manifest
`sarang-webapp/sites_manifest.json` dan environment **production**; lihat
bagian "Build & deploy" di README app. Kerangka Flutter lama yang dulu ada di
root repo (beserta `worker.js` dan manifest root) sudah dihapus.
