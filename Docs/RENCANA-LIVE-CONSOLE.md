# Rencana Pengembangan Live Console — Sarang

Dokumen ini fokus khusus pada **Scent Live Console** dan **Theater Live Selling** (teater 3D,
editor teater, live console). Sumber: `Docs/MENU-MATRIX.md`, `Docs/menus/scent-live-console-api.md`,
`Docs/THEATER_MASTER_PLAN.md`, `Docs/THEATER_FLUTTER_PARITY.md`, dan vertical slice yang sudah dibangun.

## 1. Tujuan live console

1. Membantu host memantau sesi live parfum secara real-time.
2. Menampilkan state yang sama antara **Live Console**, **Theater Stage**, dan **Editor**.
3. Menjadi kanal niaga yang terukur (gift, diamond, product push, session lifecycle).
4. Menjaga simulasi sebagai fallback bila kredensial TikTok belum tersedia.

## 2. Komponen

### 2.1 Theater 3D (`/theater/`)
- Engine 3D same-origin.
- Editor mode (`?controls=1`) untuk mengedit scene/overlay.
- Live mode untuk tampilan penonton.
- Persist via `localStorage` + `syncToServer()`.

### 2.2 Live Console (`/theater/console.html`)
- Memantau sesi, produk, gift, diamond, host status.
- Mengirim command/control state ke theater.
- Menampilkan status koneksi (simulasi/nyata bila adapter tersedia).

### 2.3 Scent Live Console (Flutter)
- Satu UI dengan pilih target **LOKAL** atau **ALKAF**.
- Semua lewat gateway `/scent/console/v1/` pada `namlah.lokal.or.id`.
- Engine 3D bersama (brand dari `?brand=alkaff`/hostname).
- Fitur LOKAL-only ditandai `supported:false` untuk ALKAFF.

### 2.4 Backend (Worker/D1)
- Sesi live persist di D1.
- Endpoint lifecycle: create, current, update, end.
- Product push dengan asosiasi sesi/produk.
- Agregat gift/diamond.
- Control state, commands, gift queue, coin drive, live events.
- Polling 3 detik antara Console dan Theater Stage.

## 3. Kontrak API yang harus dijaga

- `GET /control/state?channel=...`
- `POST /control/state`
- `GET /control/commands?channel=...&since=...`
- `POST /control/commands`
- `GET /api/gift-queue?channel=...`
- `POST /api/gift-queue`
- `GET /api/coin-drive?channel=...`
- `POST /api/coin-drive`
- `GET /api/live-events?channel=...`
- `POST /api/live-events`
- `GET/POST /api/theater/sessions*`
- `POST /api/theater/sessions/:id/products`

Semua shape harus sesuai `Docs/menus/scent-live-console-api.md`.

## 4. Roadmap live console

### LC-1: Persisted session core
- [ ] Pastikan schema D1 stabil.
- [ ] Test create/current/update/end/product-push.
- [ ] Pastikan host status konsisten.
- [ ] Tambah error handling saat session berakhir saat polling.

### LC-2: Editor server-backed
- [ ] `syncToServer()` menyimpan `editorLayout` + `editorOverrides`.
- [ ] Load awal dari server ke editor.
- [ ] Fallback ke `localStorage`.
- [ ] Test cross-device.

### LC-3: Gift & coin drive
- [ ] Gift queue persist dan terurut.
- [ ] Coin drive agregat diamond/coin.
- [ ] Tampilkan queue dan total di console.
- [ ] Test enqueue/dequeue.

### LC-4: Live events
- [ ] Event chat/gift terekam.
- [ ] Event tampil di console timeline.
- [ ] Test ordering dan dedup.

### LC-5: Product push
- [ ] Push produk dari katalog nyata.
- [ ] Validasi produk aktif/stok.
- [ ] Tampilkan produk aktif di theater.
- [ ] Test push invalid.

### LC-6: Analytics
- [ ] Agregasi per sesi (gift, diamond, product push, durasi).
- [ ] Filter per sesi/produk.
- [ ] Tampilan ringkasan di console.

### LC-7: TikTok adapter (jika kredensial tersedia)
- [ ] Interface adapter (connect/disconnect/events).
- [ ] Normalisasi event ke model internal.
- [ ] Status koneksi di console.
- [ ] Fallback simulasi.

### LC-8: Multi-host permission
- [ ] Role host/co-host/viewer.
- [ ] Ownership sesi.
- [ ] Permission push/control/end.
- [ ] Audit event.

## 5. Acceptance criteria (mission-level)

- Sesi live persist di D1 dan tidak hilang saat Worker restart.
- Live Console dan Theater Stage menampilkan data yang sama.
- Editor dapat mengubah tampilan live dan perubahan persist.
- Gift/diamond/product push tercatat dan teragregasi.
- Simulasi tetap berjalan bila TikTok adapter tidak tersedia.
- Semua endpoint shape sesuai dokumentasi.

## 6. Risiko

- Kredensial TikTok tidak tersedia → simulasi fallback.
- State editor hilang → server-backed + localStorage fallback.
- Polling 3 detik bisa tertinggal → tambah error handling dan status stale.
- Claim berlebihan → dokumentasikan status `Statis/simulasi`.