# Parity Checklist — Sarang Semut vs Sarang Webapp

Status: **Implemented** = tersedia di Worker/Flutter client. **N/A** = tidak
berlaku/tdak diimplementasikan dengan alasan.

Repository utama platform Sarang Semut: https://github.com/muhjadkaf/SARANG-SEMUT.
Implementasi yang berjalan ada di app [`sarang-webapp/`](sarang-webapp/README.md):
Flutter di `sarang-webapp/lib/`, Worker di `sarang-webapp/worker.js`, teater di
`sarang-webapp/theater/` (aset same-origin di `sarang-webapp/build/web/theater/`),
manifest deploy `sarang-webapp/sites_manifest.json`. Dokumen
[`sarang-semut-module-structure.md`](sarang-semut-module-structure.md) hanyalah
usulan modul Odoo, belum berupa kode.

## 1. Worker `/api/*` (cermin D1 + Odoo)

| Endpoint/Konsep | Status | Catatan |
| --- | --- | --- |
| `GET /healthz` | Implemented | Status Worker, binding D1, origin Odoo default. |
| `POST /api/auth/login` | Implemented | Login online ke Odoo; fallback luring cocokkan kredensial terakhir. Default seed `admin`/`admin`. |
| `POST /api/auth/logout` | Implemented | Menghapus sesi D1. |
| `GET /api/state` | Implemented | User, menu per peran, jumlah per koleksi, settings, status sinkron. |
| `GET /api/records?collection=` | Implemented | Baca cermin D1 per koleksi. |
| `POST /api/records` | Implemented | Simpan/ubah catatan D1 + outbox. |
| `DELETE /api/records/:id` | Implemented | Hapus catatan D1 + outbox. |
| `POST/GET /api/sync` | Implemented | Dorong outbox ke Odoo dan tarik perubahan; mode luring jika Odoo tidak tersedia. |
| `PUT /api/settings` | Implemented | URL/DB/user/password Odoo, auto-sync, tema; hanya admin. |
| Auto-sync 45 detik | Implemented | Timer di `AppState`; best-effort. |
| Mode luring | Implemented | Data tetap di D1 walau Odoo mati. |
| D1 schema/outbox/watermark | Implemented | `ensureSchema`, tabel `records`, `outbox`, `settings`, `sessions`. |
| Role filtering menu | Implemented | `menusForRole`; admin melihat semua menu. |
| 31 menu Namlah | Implemented | Katalog menu di `MENUS` + `COLLECTIONS`. |
| Dedicated screens: Beranda, Peta, Aktivitas, Kasir, Akun | Implemented | `beranda_screen`, `map_screen`, `activities_screen`, `cashier_screen`, `settings_screen`. |
| Generic collection screen | Implemented | `collection_screen.dart` untuk menu lain. |
| KPI wrap + status sinkron | Implemented | `_KpiWrap`, `_SyncBanner`. |

## 2. Gateway `/v1` Sarang Semut (proxy Worker)

| Endpoint | Status | Catatan |
| --- | --- | --- |
| `POST /v1/auth/token` | Implemented (proxy) | Klien Flutter via `SarangClient`. |
| `POST /v1/auth/refresh` | Implemented (proxy) | Refresh token perangkat. |
| `POST /v1/auth/revoke` | Implemented (proxy) | Cabut token. |
| `GET /v1/workers/me` | Implemented (proxy) | Identitas semut. |
| `GET /v1/colony` | Implemented (proxy) | Info koloni. |
| `GET /v1/missions` | Implemented (proxy) | Paginasi cursor, filter state/template. |
| `GET /v1/resources` | Implemented (proxy) | Filter kind, paginasi. |
| `GET /v1/events` | Implemented (proxy) | Polling append-only. |
| `POST /v1/qr/generate` | Implemented (proxy) | Generate QR. |
| `POST /v1/qr/verify` | Implemented (proxy) | Verifikasi QR. |
| `GET /v1/products` | Implemented (proxy) | Katalog produk. |
| `GET /v1/products/{id}` | Implemented (proxy) | Detail produk. |
| `GET /v1/theaters` | Implemented (proxy) | Daftar teater. |
| `GET /v1/theaters/{slug}` | Implemented (proxy) | Detail teater. |
| `GET /v1/theaters/{slug}/scenes` | Implemented (proxy) | Adegan teater. |
| `POST /v1/theaters/{slug}/live` | Implemented (proxy) | Ubah status live teater. |

## 3. Teater 3D / Live / TikTok Simulation

| Endpoint/Konsep | Status | Catatan |
| --- | --- | --- |
| Teater 3D same-origin (`/theater/`) | Implemented | Iframe di `TheaterStageScreen`. |
| Editor mode (`/theater/?controls=1`) | Implemented | Mode Editor. |
| Live console (`/theater/console.html`) | Implemented | Mode Console. |
| `GET /api/health` (teater) | Implemented | Health teater. |
| `POST /control` | Implemented | Push command ke channel live. |
| `GET /control` | Implemented | Poll command. |
| `POST /control/state` | Implemented | Ubah state teater. |
| `GET /control/state` | Implemented | Baca state teater. |
| `GET /api/gift-queue` | Implemented | Daftar antrian gift. |
| `POST /api/gift-queue` | Implemented | Enqueue gift + coin drive. |
| `POST /api/gift-queue/serve` | Implemented | Serve gift. |
| `GET /api/coin-drive/state` | Implemented | State coin drive. |
| `GET /api/live-events` | Implemented | Feed event live. |
| `POST /api/live/simulate` | Implemented | Simulasi TikTok LIVE (komentar/gift/join). |
| `GET /api/live/status` | Implemented | Status connector TikTok (simulasi, tidak aktif). |
| `GET /api/quote`, `GET /api/quote/<id>` | N/A (Worker 404) | Hanya `theater/server` (Node) di venue; Worker balas `theater_server_only`. |
| `POST /api/namlah-qr` | N/A (Worker 404) | Pembuatan QR hanya di `theater/server`. |
| `POST /api/coin-drive/prompt` | N/A (Worker 404) | Prompt coin drive hanya di `theater/server`. |
| `POST /api/live/start`, `POST /api/live/stop` | N/A (Worker 404) | Start/stop connector hanya di `theater/server`; Worker hanya `simulate` + `status`. |
| `GET /api/capabilities` | Implemented | Kapabilitas teater. |
| Retensi D1 teater | Implemented | `theater_commands` > 30 menit, gift terlayani > 6 jam, `theater_live_events` > 24 jam dihapus; pembersihan maksimal sekali per 5 menit per isolate. |
| Product-to-theater trigger | Implemented | `ProductsScreen` kirim command `product`. |
| QR screen | Implemented | Generate/verifikasi QR `/v1/qr/*`. |
| Editor teater penuh (WebGL) | Implemented (eksternal) | Editor ada di app Vite `theater/`; Flutter menanamkannya via iframe. |
| Connector TikTok LIVE nyata | N/A | Tidak tersedia kredensial/connector; mode simulasi digunakan. |

## 4. Konsep desain UI

| Konsep | Status | Catatan |
| --- | --- | --- |
| Material 3 + tema terang/gelap | Implemented | `theme.dart`, `AppTheme`. |
| Responsive shell (rail/navbar) | Implemented | `HomeShell`. |
| Beranda menu katalog + pencarian/kategori | Implemented | `BerandaScreen`. |
| IndexedStack state retention | Implemented | `HomeShell`. |
| Status views (loading/error/empty) | Implemented | `status_views.dart`. |
| Menu icon mapping | Implemented | `menu_icon.dart`. |
| PWA manifest + ikon | Implemented | `web/manifest.json`, `web/icons`. |

## 5. Deploy/operasional

| Item | Status | Catatan |
| --- | --- | --- |
| Freebuff Sites preview & production | Implemented | Produksi https://sarangku-webapp-860v6t.freebuff.site (published); healthz `db:true`. |
| Custom domain `sarang.lokal.or.id` | N/A (manual) | Harus dikonfigurasi di panel Freebuff Sites/Cloudflare. |
| Demo mode mock-token | Implemented (gated) | Aktif hanya jika `DEMO_MODE=true` atau alternatifnya. |

## Smoke test ringkas

- `GET /healthz` → `db:true`.
- `POST /api/auth/login` (`admin`/`admin`) → token + user admin.
- `GET /api/state` → 31 menu, pending 0.
- `GET /api/records?collection=peta|aktivitas|kasir` → `{items:[]}`.
- `POST /api/sync` → shape `ok/status/message/pushed/pulled/pending/connected/at`.
- `/api/health`, `/api/live/status`, `/control/state`, `/api/live/simulate` → shape sesuai.

## Gap yang masih terbuka

- Backend Odoo nyata belum terhubung (nama database Odoo wajib diisi di layar Akun).
- Connector TikTok LIVE nyata belum aktif (simulasi digunakan).
- Custom domain belum dikonfigurasi manual.