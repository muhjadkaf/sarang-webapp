# Sarang Semut — Web App (Flutter + Freebuff Sites)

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
**Kasir** (produk, keranjang, struk), dan **Akun** (pengaturan Odoo). Menu lain
memakai layar koleksi generik dengan judul, catatan, status, jumlah, dan tempat.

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
web/            index.html · manifest.json · ikon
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

Deploy memakai `sites_manifest.json` (environment **preview**). Binding D1 `DB`
dipasang lewat Sites → Storage; pengaturan Odoo diisi dari layar **Akun**.
Variabel opsional `SARANG_ODOO_URL` dipakai sebagai URL awal bila diisi di
Sites → Secrets.

## Produksi & domain kustom

- **Produksi**: https://sarang-semut-webapp-p35x0b.freebuff.site (published,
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

## Teater 3D (editor + live console)

Sumber teater ada di folder `theater/` (Vite + Three.js). Hasil build disalin ke
`web/theater` dan `build/web/theater` agar ikut build Flutter web dan dilayani
same-origin oleh Worker.

Rebuild teater:

```bash
cd theater
npm install
npm run build
rm -rf ../web/theater ../build/web/theater
cp -r dist ../web/theater
cp -r dist ../build/web/theater
```

Endpoint teater live (`/control/*`, `/api/gift-queue`, `/api/coin-drive`,
`/api/live-events`, `/api/live/status`, `/api/health`, `/api/capabilities`)
ditangani in-memory oleh `worker.js`, tanpa backend Node terpisah. Simulasi
TikTok LIVE tersedia di `/api/live/simulate`.

### Mode demo pada deploy

Fallback demo (`mock-token`) **tidak aktif secara otomatis**. Aktifkan secara
eksplisit melalui environment variable `DEMO_MODE=true` (alternatif:
`SARANG_DEMO_MODE=true` atau `MOCK_V1_ENABLED=true`). Jika variabel ini tidak
diset, Worker meneruskan error dari backend tanpa menggantinya dengan data demo.
