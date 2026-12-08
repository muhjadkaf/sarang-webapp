# Sarang Semut — Web App (Flutter + Freebuff Sites)

Repository utama platform Sarang Semut: https://github.com/muhjadkaf/SARANG-SEMUT.
Web app koloni **Sarang Semut** yang tetap hidup walau server Odoo (komputer
pemilik) mati. Seluruh kode di repo ini baru dan ditulis khusus untuk web.

- Stack: Flutter (Material 3), `http`, `shared_preferences`. Tanpa plugin native
  dan tanpa state-management pihak ketiga.
- Database: **D1** milik situs Freebuff (`DB`), diakses lewat Worker.
- Sinkron: Odoo JSON-RPC (`/web/session/authenticate` + `/web/dataset/call_kw`)
  dari sisi Worker; lampiran `ir.attachment` dipakai sebagai kanal cermin, jadi
  database Odoo yang bersih (modul bawaan saja) tidak perlu addon tambahan.

## Cara kerja cermin

```
Flutter  ──/api/*──►  Worker  ──D1──►  cermin data (tetap hidup)
                         │
                         └──JSON-RPC (hanya saat Odoo hidup)──►  Odoo
```

1. Setiap tulis aplikasi masuk **D1 lebih dulu** dan dicatat di `outbox`.
2. Saat Odoo bisa dihubungi, Worker mengirim antrean (buat/ubah/hapus) dan
   menarik perubahan Odoo (berdasarkan `write_date`).
3. Bila Odoo mati, semua fitur tetap jalan; antrean menunggu.
4. Login: bila Odoo hidup, kredensial Odoo divalidasi langsung; bila mati,
   kredensial terakhir yang berhasil dipakai (mode luring). Admin bawaan
   `admin` / `admin`.

Sinkron berjalan otomatis tiap 45 detik dari aplikasi, sesudah setiap
perubahan, dan saat `/api/state` dimuat (best-effort di Worker).

## Menu (sama dengan Beranda Namlah)

Katalog menu ada di `worker.js` (`MENUS`) dan disaring per peran:

Katalog Koloni, Katalog Jastip, Komunitas, Aktivitas, Peta Koloni, Validasi
Produk, Misi Namlah, Kurasi Katalog, Kasir, Paket, Survey, Toko, Transportasi,
Ojek, Peta Trip, E-Wallet, Barang Bekas, Tiket Kereta, Log WhatsApp,
Authenticator, Jejaring Koloni, Koloni, Pindai QR, QR Namlah, Tracing Namlah,
Membership, Pustaka, CCTV Kios, Live Console, Theater Editor, dan Akun Saya.

Menu dengan layar khusus: **Peta** (titik + kanvas), **Aktivitas** (kanban),
**Kasir** (produk, keranjang, struk), **Survey** (survei produk UMKM untuk
peran surveyor), **Katalog Koloni/Jastip** (kartu produk, kategori, harga),
**QR Namlah** (kode + salin + aktif/nonaktif), **Pindai QR** (periksa kode
terhadap QR & tracing), **Tracing** (serial & pemilik unit), **Live Console**
(antrean perintah teater), **Theater Editor** (rancangan adegan), **Validasi
Produk** (antrean kurasi dengan keputusan proses/selesai/batal), **Misi Namlah**
(penugasan + hadiah), **Komunitas** (feed kabar koloni), dan **Akun**
(pengaturan Odoo). Menu lain memakai layar koleksi generik dengan judul,
catatan, status, jumlah, dan tempat.

### Surveyor

Peran diambil dari grup Odoo pengguna yang namanya **dicocokkan persis** (bukan
potongan nama): `Sarang Semut: Surveyor`, `Sarang Semut: Ratu Koloni`,
`Sarang Semut: Kasir`, `Sarang Semut: Admin`; grup bawaan Odoo `Settings` dan
`Access Rights` tetap memberi admin. Grup lain — termasuk grup buatan sendiri
yang namanya sekadar memuat "admin" — tidak memberi akses admin. Bila grup tidak
terbaca dipakai peran `semut`; peran terakhir yang sah disimpan sehingga login
luring tetap memakai peran yang sama.

Koleksi `survey` boleh dibaca `surveyor`, `ratu`, dan admin, tetapi hanya
`surveyor` (dan admin) yang boleh menulis. Koleksi `validasi` hanya untuk `ratu`
(dan admin).

### Survey → Validasi Produk

Saat survei disimpan dengan status `terkirim`, Worker membuat (atau memperbarui)
satu catatan di koleksi `validasi` — antrean menu **Validasi Produk** — dengan
`survey_id` sebagai penghubung, judul = nama produk, catatan = `UMKM: … · …`,
jumlah = harga, tempat = alamat, dan status `baru`. Kurator (ratu/admin) membuka
menu Validasi Produk dan mengubah statusnya:

| Status `validasi` | Status survei |
| --- | --- |
| `baru` / `proses` | `terkirim` (menunggu) |
| `selesai` | `valid` |
| `batal` | `ditolak` |

Survei yang kembali ke `draf` (atau dihapus) ikut menghapus catatan antreannya.
Antrean dan survei sama-sama tersinkron ke Odoo lewat lampiran cermin.

## Struktur

```
lib/
  main.dart
  src/
    api/        local_api.dart · models.dart · session_store.dart
    state/      app_state.dart
    screens/    login · home_shell · beranda · map · activities · cashier ·
                collection · settings
    widgets/    menu_icon.dart · status_views.dart
    app.dart    format.dart    theme.dart
web/            index.html · manifest.json · ikon · theater/ (hasil build teater)
theater/        sumber Vite + Three.js + server Node (alat lokal venue)
worker.js       Worker Sites: aset Flutter + /api/* (D1) + sinkron Odoo + proxy
sites_manifest.json
```

## Endpoint Worker

| Rute | Isi |
| --- | --- |
| `POST /api/auth/login` | `{identifier, password}` → token sesi + info Odoo |
| `POST /api/auth/logout` | cabut token |
| `GET /api/state` | pengguna, menu per peran, jumlah per koleksi, pengaturan, status sinkron |
| `GET /api/records?collection=` | daftar catatan cermin |
| `POST /api/records` | simpan catatan (`id` untuk ubah) |
| `DELETE /api/records/:id` | hapus catatan |
| `POST /api/sync` | jalankan sinkron sekarang |
| `PUT /api/settings` | URL/database/pengguna/kata sandi Odoo, sinkron otomatis |
| `GET /healthz` | status Worker + binding D1 |

Proxy lama (`/v1`, `/web`, `/scentmod`, `/scent`, `/alkaff`, `/websocket`,
`/.well-known`) tetap diteruskan ke `SARANG_API_ORIGIN`/`SARANG_ODOO_URL` dari
sisi server untuk kompatibilitas.

### Teater LIVE (same-origin)

Halaman `/theater/` (panggung 3D) dan `/theater/console` ikut disajikan dari
`build/web`. State teater disimpan di D1 (`env.DB`), jadi konsol dan panggung
tetap sinkron antar-request tanpa backend Node:

| Rute | Isi |
| --- | --- |
| `GET /api/health` | status layanan teater |
| `GET/POST /control` | polling / dorong perintah panggung |
| `GET/POST /control/state` | state panggung (tema, adegan, CTA, dsb.) |
| `GET/POST /api/gift-queue` | antrean gift |
| `POST /api/gift-queue/serve` | tandai gift sudah dilayani |
| `GET /api/coin-drive/state` | koin terkumpul |
| `GET /api/live-events` | feed event LIVE |
| `POST /api/live/simulate` | simulasi komentar/gift/join |
| `GET /api/live/status` | status connector (nonaktif di Worker) |
| `GET /api/capabilities` | kapabilitas teater |

Tabel teater di D1 dibersihkan otomatis agar tidak tumbuh terus: perintah
panggung (`theater_commands`) > 30 menit, gift yang sudah dilayani
(`theater_gift_queue`, `served = 1`) > 6 jam, dan event LIVE
(`theater_live_events`) > 24 jam dihapus, paling banyak sekali per 5 menit per
isolate Worker. Pembersihan tidak pernah menggagalkan request teater.

Connector TikTok nyata, quotation/QR, prompt coin drive, dan start/stop LIVE
tetap hanya ada di `theater/server` (Node) yang dijalankan di venue. Worker
tidak menjalankan connector dan membalas **404** (`theater_server_only`) untuk
`/api/quote` (termasuk `/api/quote/<id>`), `/api/namlah-qr`,
`/api/coin-drive/prompt`, `/api/live/start`, dan `/api/live/stop`.

Aset teater di `web/theater` dan `build/web/theater` dipulihkan dari build
terakhir (tidak dibangun ulang); `theater/node_modules` tidak ikut repo —
jalankan `npm install` di `theater/` hanya bila mau build lokal.

### Editor teater

- Panel editor ada di kanan atas (desktop) atau lembar bawah (ponsel) dan
  bisa dilipat; tombolnya minimal 40px agar nyaman disentuh.
- Yang bisa dipilih: objek panggung (botol, rak, meja, papan, monitor) dan
  primitif tambahan. Lantai, dinding, garis dinding, bayangan kontak,
  partikel, lampu, dan kamera bukan target edit.
- Objek yang tampil sebagai satu grup (mis. isi rak) bergerak bersama; ubah
  posisi/rotasi/skala grupnya, bukan botol satuan di dalamnya.
- Pindah/putar/skala memakai seret di panggung; perubahan tersimpan
  otomatis di browser ini (tidak membawa data ke perangkat lain).

## Jalankan

```bash
flutter pub get
flutter run -d chrome
```

## Build & deploy

```bash
flutter build web --release
find build/web -name '*.map' -delete
find build/web -name '*.symbols' -delete
rm -f build/web/.last_build_id
```

Deploy memakai `wrangler.jsonc` ke akun Cloudflare pemilik (Worker `canapena`,
D1 `canapena`, aset dari `build/web`):

```bash
cd canapena-webapp
npm ci
npm run deploy            # build:worker + wrangler deploy
```

Secret yang dibutuhkan (set sekali, jangan di repo): `CANAPENA_SERVICE_TOKEN`,
`ODOO_URL`, `ODOO_DB`, `ODOO_USER`, `ODOO_PASSWORD`.

```bash
printf '%s' "$VALUE" | npx wrangler secret put ODOO_URL
```

Login memakai akun internal (`POST /api/auth/login`, tabel `sessions`). Rute
Sign in with Freebuff (`/auth/freebuff/*`, `/api/freebuff/session|register`)
sudah dihapus dan membalas **410**; `sites_manifest.json` serta
`cloudflare/canapena-proxy.js` hanya disimpan sebagai jalur rollback ke situs
Freebuff lama.

Pengaturan Odoo bisa diisi dari dua tempat (Sites → Settings → Secrets lebih
dulu bila diisi):

| Variabel environment | Isi |
| --- | --- |
| `ODOO_URL` | URL Odoo, mis. `https://namlah.lokal.or.id` |
| `ODOO_DB` | Nama database Odoo (wajib untuk `Session.authenticate`) |
| `ODOO_USER` | Login akun Odoo yang dipakai Worker |
| `ODOO_PASSWORD` | Kata sandi akun Odoo itu |

Variabel yang **diisi** mengalahkan nilai di D1; yang kosong tetap memakai
nilai dari layar **Akun** aplikasi (atau nilai bawaannya). `SARANG_ODOO_URL`
tetap dikenali sebagai alias `ODOO_URL`. Jangan menaruh kata sandi di repo;
isi lewat Sites → Secrets atau layar Akun.

## Produksi & domain kustom

- **Produksi**: https://sarangku-webapp-860v6t.freebuff.site (published,
  D1 production terpasang).
- **Domain kustom**: https://sarang.lokal.or.id — Workers Custom Domain di akun
  Cloudflare pemilik (`sarang-webapp-proxy`) yang mem-proxy ke situs produksi.
  Skripnya ada di `cloudflare/sarang-proxy.js`. Worker ini bukan bagian dari
  deploy Sites; bila dihapus, domain kustom ikut mati.

## Odoo 20 Community

Jalur yang dipakai (`/web/session/authenticate` + `/web/dataset/call_kw`) masih
tersedia di Odoo 20 Community — API itu deprecated dan dijadwalkan hilang di
Odoo 22, tetapi belum dihapus. Tidak perlu addon. Odoo 20 menutup `/web/database/list`
secara default, jadi **isi nama database** di layar Akun; `db` wajib untuk
`Session.authenticate`. Sinkron memakai lampiran `ir.attachment` sehingga data
Odoo 20 tetap berupa catatan JSON yang bisa dipindahkan ke modul lain nanti.

## Batasan

- Pengaturan Odoo (termasuk kata sandi) tersimpan di D1 situs ini; gunakan
  hanya untuk admin internal dan jaga akses ke situs.
- Hapus dari Odoo ditarik lewat `write_date` lampiran; penghapusan lampiran di
  luar aplikasi tidak menghapus cermin lokal.
- Odoo harus bisa dijangkau publik (terowongan) karena Worker memanggilnya dari
  internet, bukan dari komputer pemilik.
