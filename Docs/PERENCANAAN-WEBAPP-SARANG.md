# Perencanaan Web App Sarang — Arah Desain

Dokumen ini merangkum arah desain web app Sarang, berdasarkan `Docs/MENU-MATRIX.md`,
`Docs/LAYAR-INDEX.md`, dan vertical slice theater/live yang sudah dibangun. Fokusnya
adalah arah produk, arsitektur, peta modul, desain teater/live selling, prinsip
kontrol/kualitas, dan roadmap lanjutan.

## 1. Posisi produk

Sarang bukan sekadar web app CRUD. Produk ini adalah **platform koloni/niaga** yang
menggabungkan lima lapisan:

1. **Data operasional koloni**: aktivitas, peta, QR, tracing, membership, jejaring.
2. **Commerce**: katalog, toko, kasir, paket, transportasi, ojek, e-wallet, barang bekas, jastip.
3. **Komunitas**: discuss, pustaka, akademi, survey, komunitas.
4. **3D theater / live selling**: teater 3D, editor teater, live console, Scent Live Console.
5. **Audit/gate/template control**: template/SOP, guard deny-by-default, proof/stage gate,
   data access grant, audit event.

Arah produk: semua modul bergerak lewat **template/SOP, role, dan audit trail**, bukan fitur
bebas tanpa kontrol. Live selling parfum menjadi salah satu kanal niaga yang terintegrasi
dengan koloni, bukan aplikasi terpisah.

## 2. Arsitektur umum

### 2.1 Frontend
- Flutter Web sebagai klien utama.
- Menu adaptif per role, beranda dengan KPI/notifikasi, dan 30+ layar turunan.
- Teater 3D di-embed same-origin melalui iframe di `TheaterStageScreen`.

### 2.2 Backend & data
- **D1** sebagai cermin lokal/offline-first.
- **Odoo** sebagai sumber kebenaran bisnis.
- **Worker `/api/*`** untuk endpoint cermin, sinkron, dan teater/live.
- **Gateway `/v1`** untuk proxy Sarang Semut.
- Auto-sync berkala, mode luring, outbox/watermark.

### 2.3 Kontrol template/SOP
- Katalog template pusat `x_namlah.work.template` berisi 39 template aktif.
- Semua mutasi API wajib template/SOP aktif.
- Guard `menu_template_guard` menolak `POST/PUT/PATCH/DELETE` dengan `403 TEMPLATE_MISSING`
  bila template belum ada.
- Level 2 (lapangan) mewajibkan tugas aktif bila `x_require_active_task=true`.
- Data access lintas koloni wajib berasal dari tugas aktif atau grant yang masih berlaku.

### 2.4 Gate data access
- Baca/tulis record lintas koloni hanya dari tugas aktif atau grant `x_namlah.data_access`.
- Tombol Batalkan (member, hanya `requested` milik sendiri) dan Cabut (Ratu/admin, `granted`)
  memakai endpoint revoke yang sama dengan alasan wajib.
- Jejak perubahan ditulis ke `x_namlah.event`.

## 3. Peta modul (31 menu)

### 3.1 Home / Notifikasi
1. **Beranda** — KPI, lonceng notifikasi, KPI detail; angka perlu diverifikasi live.

### 3.2 Commerce
2. **Katalog Koloni** — `fetchCatalogPage`, `fetchCategoryTree`; butuh seed produk.
3. **Katalog Jastip** — config toko eksternal + `jastip_compare_screen.dart`.
9. **Kurasi Katalog** — `moveProducts` lintas katalog.
10. **Kasir** — route kontak & detail order; smoke parsial (read-only OK, write kontak belum diuji).
11. **Paket** — `acceptJob`, `completeJob`.
13. **Toko** — `fetchStore`, `updateStore`, `updateStoreLocation`.
14. **Transportasi** — rute dihitung lokal dari data Wikimedia (ODbL-1.0).
15. **Ojek** — GPS browser + `fetchOnlineTransport`.
16. **Peta Trip** — `TaskMapScreen`; smoke parsial.
17. **E-Wallet** — `fetchWallet`, top-up, approve/reject.
18. **Barang Bekas** — `submitUsedGoods` + katalog.
19. **Tiket Kereta** — estimasi GAPEKA 2025; bukan pemesanan tiket.

### 3.3 Colony
5. **Aktivitas** — penugasan Ratu/admin; tab katalog template pusat; review real-time; 8 API task/kanban/e-learning.
6. **Peta Koloni** — `fetchPins`; bergantung data pin.
8. **Misi Namlah** — `MisiScreen` aktif; `/api/missions*`, katalog `/api/activity/templates*`, audit `membership.*`.
22. **Jejaring Koloni** — `proposeLink`, `reviewKoloniLink`.
23. **Koloni** — 8 API kelola koloni & anggota.
24. **QR Namlah** — `QrManagerScreen` + `qr_form_screen.dart`.
25. **Tracing Namlah** — `trace_screen`, `trace_batch`, `trace_sheets`.
26. **Membership** — alias menu lain; membuka `AkunScreen`; aktivasi ada di modul `namlah_membership`.

### 3.4 Curation
7. **Validasi Produk** — antrean submission via `RatuScreen`.
20. **Log WhatsApp** — 5 API aktif; angka 6 adalah catatan historis.
21. **Authenticator** — 6 API TOTP; login belum memakai 2FA.
28. **CCTV Kios** — 10 API IoT; snapshot via `/api/iot/*`.
29. **Scent Live Console** — satu UI, pilih target LOKAL atau ALKAFF; gateway same-origin `/scent/console/v1/`.

### 3.5 Community
4. **Komunitas** — gate membership aktif + scope koloni/aliansi; native Discuss kanonik.
12. **Survey** — `submitProductSurvey`, `submitJastip`, scan barcode.
27. **Pustaka** — 12 API; buku perlu entitlement/akses.

### 3.6 Account
30. **Akun Saya** — ~13 submenu termasuk Kurasi Mega bersyarat.
31. **Kurasi Mega** — `fetchMegaCandidates`, `toggleMegaPick`.

### 3.7 Layar turunan
`LAYAR-INDEX.md` mencatat 30 layar yang tidak memiliki doc menu sendiri (cart, checkout, login,
onboarding, profile, kasir, discuss, trip, QR, trace, dll.). Semuanya dibahas di doc menu induknya.

## 4. Desain theater / live selling

### 4.1 Komponen utama
- **Teater 3D same-origin** (`/theater/`) di-embed dalam Flutter via iframe.
- **Editor mode** (`/theater/?controls=1`) untuk mengedit scene/overlay.
- **Live console** (`/theater/console.html`) untuk host memantau live.
- **Scent Live Console** sebagai satu UI dengan pilih target LOKAL atau ALKAFF.
- Engine 3D bersama (satu build, brand dari `?brand=alkaff`/hostname), bukan iframe terpisah per target.

### 4.2 Gateway & capabilities
- Flutter tidak memanggil host publik secara langsung.
- Semua lewat gateway `/scent/console/v1/` pada host `namlah.lokal.or.id`.
- Capabilities: batch/preset, gift queue, coin drive, live events, product push, session lifecycle.
- Fitur LOKAL-only ditandai `supported:false` untuk target ALKAFF.
- Tanpa API TikTok/auto-DM; mode simulasi digunakan bila kredensial tidak tersedia.

### 4.3 Vertical slice yang sudah dibangun
- Sesi live persist di D1.
- Endpoint lifecycle: create, current, update, end.
- Push produk dengan asosiasi sesi/produk.
- Agregat gift/diamond.
- Live Console dan Theater Stage polling tiap 3 detik.
- Cross-isolate state via D1 (control state, commands, gift queue, coin drive, live events).
- Kontrol state sinkron dengan session: `liveSessionId`, `currentProduct`, `hostStatus`.

### 4.4 Editor preview persistence
- Editor persist via `localStorage` (`STORAGE_KEY`, `OVERRIDES_KEY`) dan `syncToServer()`.
- Reload iframe memulihkan state dari storage/server.
- Gap yang masih mungkin: perubahan editor belum dipersist server-side lintas device/browser.

## 5. Prinsip kontrol & kualitas

### 5.1 Deny-by-default
- Route write ditolak bila template belum ada.
- Akses record lintas koloni wajib tugas aktif atau grant.

### 5.2 Proof / stage gate
- Stage `fold=True` ditolak `409 PROOF_REQUIRED` selama proof `required`/`pending`.
- Hanya Service API `namlah_project` yang boleh menutup stage, dengan alasan tertulis bila `force=True`.

### 5.3 Audit
- Event `membership.*` untuk keanggotaan.
- Event `data_access.*` untuk grant, penolakan, pencabutan, pembatalan.
- Template audit via `GET /api/activity/templates/<id>/audit`.

### 5.4 Dokumentasi uji
- Smoke read-only 2026-11-27: 46/46 OK (admin saja).
- Smoke write 2026-11-27: 16/16 OK (4 akun uji per role).
- Cakupan masih terbatas; bukan klaim alur lengkap lolos.
- Login dari origin jahat ditolak `403`.

## 6. Roadmap lanjutan

1. **Real TikTok ingestion** di belakang adapter interface (saat ini simulasi).
2. **Editor state server-backed** agar perubahan tidak hilang antar device/browser.
3. **Odoo sync reconciliation** (retry/backoff/conflict detection, status sync visible).
4. **Live sales analytics** (session, product push, gift/diamond, conversion).
5. **Automated E2E smoke** untuk theater live session.
6. **Multi-host/co-host permissions** untuk live.
7. **Custom domain + auth callback production** (`sarang.lokal.or.id`).
8. **Flutter analyze cleanup** (`use_build_context_synchronously`, `dart:html`/wasm).

## 7. Prinsip desain yang harus dipertahankan

1. Satu sumber kebenaran: D1 mirror + Odoo.
2. Semua mutasi lewat template/SOP.
3. Role & data access terkontrol.
4. Teater 3D tetap ada dan editor tetap mampu mengedit tampilan live.
5. Live console membantu host memantau sesi, produk, gift, diamond, dan status host.
6. Tidak mengklaim connector TikTok nyata sebelum kredensial tersedia.
7. Preview/deploy tidak dianggap production-ready tanpa verifikasi auth/data.

## 8. Referensi

- `Docs/MENU-MATRIX.md` — matriks 31 menu, status, gap, template/SOP.
- `Docs/LAYAR-INDEX.md` — indeks 30 layar turunan.
- `Docs/menus/scent-live-console-api.md` — kontrak API konsol universal.
- `Docs/PARITY.md` — checklist paritas Sarang Semut vs Sarang Webapp.
- `Docs/THEATER_MASTER_PLAN.md` — rencana teater.
- `Docs/THEATER_FLUTTER_PARITY.md` — paritas teater Flutter.