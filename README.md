# Sarang Semut — Web App (Flutter)

Aplikasi web Flutter untuk gateway **`/v1` Sarang Semut**: masuk dengan token
perangkat, lalu membaca misi, sumber daya, dan event koloni. Seluruh kode di repo
ini baru dan ditulis khusus untuk web; tidak ada kode aplikasi lama yang dibawa.

- Stack: Flutter (Material 3), `http`, `shared_preferences`. Tanpa plugin native,
  tanpa state-management pihak ketiga.
- Target: peramban modern (Chrome/Edge/Firefox/Safari) dan PWA installable.
- Backend: `SARANG-SEMUT` (`addons/sarang_api`).

## Layar

| Layar | Isi |
| --- | --- |
| Masuk | `POST /v1/auth/token` (identifier + password + `device_name`), opsi base URL gateway |
| Misi | `GET /v1/missions` + filter status, paginasi `next_cursor`, detail misi |
| Sumber daya | `GET /v1/resources` + filter `kind`, paginasi |
| Event | `GET /v1/events?after=<seq>` (append-only, payload JSON bisa dibuka) |
| Akun | identitas semut, koloni, peran, masa berlaku token, keluar (`POST /v1/auth/revoke`) |

Sesi disimpan di `localStorage` (`shared_preferences`). Token kedaluwarsa
diperbarui otomatis sekali lewat `POST /v1/auth/refresh`; bila gagal, pengguna
kembali ke layar masuk.

## Struktur

```
lib/
  main.dart
  src/
    api/        sarang_client.dart · models.dart · session_store.dart
    state/      app_state.dart
    screens/    login · home_shell · missions · resources · events · settings
    widgets/    status_views.dart
    app.dart    format.dart    theme.dart
web/            index.html · manifest.json · ikon
worker.js       Worker Freebuff Sites: aset statis + proxy API
sites_manifest.json
```

## Jalankan

```bash
flutter pub get
flutter run -d chrome
```

Bila gateway berada di host lain, isi kolom **Server gateway** di layar masuk
(mis. `https://sarang.example.id`); kosongkan bila memakai origin situs ini.

## Build

```bash
flutter build web --release
```

Hasil ada di `build/web`. Build memakai renderer default Flutter (CanvasKit),
ikon di-tree-shake, dan tanpa aset/font kustom sehingga bundel tetap kecil.

## Deploy ke Freebuff Sites

`worker.js` menyajikan aset Flutter sekaligus meneruskan `/v1`, `/api`, `/web`,
`/scentmod`, `/scent`, `/alkaff`, `/websocket`, dan `/.well-known` ke backend dari
sisi server. Browser tetap same-origin, jadi tidak ada preflight CORS, dan cookie
sesi Odoo (`Set-Cookie`) dirapikan agar berlaku di domain situs.

Ikon PWA (`web/favicon.png`, `web/icons/*.png`) adalah aset biner bawaan Flutter;
berkas di `build/web` sudah memuatnya, sedangkan di repo ini yang disimpan hanya
`index.html` dan `manifest.json`. Bila membangun ulang dari nol, buat ikon dengan
`flutter create --platforms=web .` atau salin dari build terakhir.

1. `flutter build web --release`
2. Hapus artefak yang tidak boleh diunggah: `find build/web -name '*.map' -delete` dan `rm -f build/web/.last_build_id`
3. Deploy memakai `sites_manifest.json` (environment **preview** lebih dulu)
4. Atur origin backend lewat variabel `SARANG_API_ORIGIN` (default `https://namlah.lokal.or.id`)

## Optimasi yang dipakai

- Hanya dua dependency runtime; tidak ada `dio`, cookie manager, WebView, kamera,
  peta, atau plugin native — semuanya tidak relevan untuk tiga layar data.
- `IndexedStack` menjaga state antar tab; `ListView.separated` untuk daftar panjang;
  `const` widget di jalur panas; tidak ada rebuild global selain `AppState`.
- Request API memakai path relatif sehingga tidak ada konfigurasi host di bundel.
- Paginasi memakai `cursor` server, bukan offset, agar tetap benar saat data berubah.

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
`/api/live-events`, `/api/live/status`, `/api/health`) ditangani in-memory oleh
`worker.js`, tanpa backend Node terpisah.

## Peta fitur dan lokasi berkas

| Fitur | Berkas utama | Keterangan |
| --- | --- | --- |
| Masuk & sesi `/v1` | `lib/src/screens/login_screen.dart`, `lib/src/state/app_state.dart`, `lib/src/api/sarang_client.dart` | Token perangkat, refresh, base URL gateway |
| Misi, sumber daya, event | `lib/src/screens/home_shell.dart` + layar terkait | Membaca `/v1/missions`, `/v1/resources`, `/v1/events` |
| Produk → teater | `lib/src/screens/products_screen.dart` | Tombol kirim produk sebagai command `product` ke `/control` |
| Katalog/mock produk | `mock-gateway.js` | Produk demo untuk pengembangan lokal |
| Live console host | `lib/src/screens/live_console_screen.dart` | Monitoring state, antrian gift, coin drive, polling event |
| Simulasi TikTok LIVE (mock) | `worker.js` (`/api/live/simulate`, `/api/live-events`) | Menghasilkan event komentar/gift/join dan mendorong command teater |
| Teater 3D terintegrasi | `lib/src/screens/theater_stage_screen.dart`, `lib/src/screens/theaters_screen.dart` | Iframe same-origin ke `/theater/`, `/theater/?controls=1`, `/theater/console.html` dengan mode Teater/Editor/Console |
| Detail teater & adegan | `lib/src/screens/theater_detail_screen.dart` | Baca detail dan scene dari `/v1/theaters` |
| QR | `lib/src/screens/qr_screen.dart` | Generate/verifikasi QR via `/v1/qr/*` |
| Pengaturan/tema | `lib/src/screens/settings_screen.dart`, `lib/src/app.dart` | Tema terang/gelap dan preferensi |
| Proxy & teater live in-memory | `worker.js` | Menyajikan aset, proxy `/v1`, endpoint live teater, fallback demo |
| Deploy Freebuff Sites | `sites_manifest.json`, `worker.js` | Manifest Worker + aset `build/web` |
| Dev lokal | `dev-server.js`, `mock-gateway.js` | Server pengembangan port 3000 dan gateway mock port 8123 |

### Mode demo pada deploy

Fallback demo (`mock-token`) **tidak aktif secara otomatis**. Aktifkan secara eksplisit
melalui environment variable `DEMO_MODE=true` (alternatif: `SARANG_DEMO_MODE=true`
atau `MOCK_V1_ENABLED=true`). Jika variabel ini tidak diset, Worker meneruskan
error 5xx/502 dari backend `SARANG_API_ORIGIN` tanpa menggantinya dengan data demo.

Saat mode demo aktif dan backend tidak tersedia, `worker.js` mengembalikan sesi
demo (`mock-token`) dan data demo agar aplikasi tetap bisa masuk. Mode ini hanya
fallback; data nyata tetap memerlukan backend Odoo yang sehat.

## Batasan saat ini

- Baca-saja: belum ada pembuatan misi/transisi/konfirmasi dari UI.
- Perlu `addons/sarang_api` terpasang di instance Odoo yang dituju. Tanpa itu
  `/v1/*` mengembalikan 404 dan layar akan menampilkan galat.
- Login memakai password portal (bukan PIN), karena `POST /v1/auth/token`
  mengautentikasi lewat `res.users.authenticate`.
