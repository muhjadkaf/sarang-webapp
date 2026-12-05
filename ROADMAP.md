# Roadmap & Rencana Kerja Sarang Semut + Sarang Webapp

Dokumen kerja ini menyatukan **roadmap Sarang Semut** (modul Odoo) dan **roadmap Sarang Webapp** (Flutter + Worker Freebuff Sites + D1) berdasarkan ketetapan desain sistem yang sudah disepakati pada dokumen **Schema Superapp Sarang** dan rencana fitur terkait. Dokumen ini dipakai sebagai acuan kerja fase berikutnya, bukan sebagai klaim bahwa semua fase sudah selesai.

## 1. Tujuan & cakupan

- Menjadi acuan implementasi fase berikutnya setelah Fase 1 pengelolaan website Odoo (halaman + artikel) pada Sarang Webapp.
- Menjaga semua pengembangan tetap berada di batasan yang disepakati: **modul Odoo (Sarang Semut) + Worker Freebuff Sites + client Flutter**, tanpa server/HTML/JS terpisah.
- Menyelaraskan roadmap dua jalur:
  - **Track A — Sarang Semut (Odoo)**: modul Odoo 20 Community, peran, ACL, sync channel.
  - **Track B — Sarang Webapp**: cermin D1, endpoint Worker domain-specific, layar Flutter, offline-first.
- Menetapkan urutan kerja, dependensi, gate peran, exit criteria, dan risiko.

## 2. Ketetapan desain sistem yang wajib dipatuhi

### 2.1 Prinsip arsitektur

1. **Tidak ada server terpisah.** Semua logika server berjalan di modul Odoo atau Worker Freebuff Sites.
2. **Tidak ada HTML/JS yang keluar dari sistem.** Aset web dilayani sebagai aset statis Worker atau halaman website Odoo.
3. **Odoo adalah sumber kebenaran.** Worker/D1 hanya cermin untuk offline-first.
4. **Client Flutter adalah satu-satunya UI mobile.** Kontrol state tetap lewat API.
5. **Peran berasal dari grup Odoo.** Tidak hardcode role selain mapping grup Odoo → role webapp.
6. **Offline-first wajib** untuk fitur utama.
7. **Gate peran dilakukan di Worker dan Odoo ACL**, bukan hanya UI.

### 2.2 Struktur modul Odoo (target)

| Modul | Status | Fungsi |
|---|---|---|
| `sarang_core` | wajib | field `x_semut_*`, model dasar, grup, ACL |
| `sarang_api` | wajib | controller `/api/*`, auth, sync, proxy |
| `sarang_catalog` | opsional | produk/jasa/katalog |
| `sarang_activities` | opsional | aktivitas/task |
| `sarang_pustaka` | opsional | perpustakaan |
| `sarang_theater` | opsional | state teater server-side |
| `sarang_website` | opsional | helper website khusus domain |
| `sarang_full` | opsional | meta-package semua modul |

Aturan dependensi:

- `sarang_core` → base untuk semua.
- `sarang_api` → butuh core.
- Modul fitur → butuh core + api.
- Tidak ada modul fitur yang depend ke modul fitur lain secara langsung kecuali melalui core/api.

### 2.3 Pemetaan peran

| Grup Odoo | Role webapp | Domain |
|---|---|---|
| `Sarang Semut: Admin` / `Settings` / `Access Rights` | `admin` | global |
| `Sarang Semut: Ratu Koloni` | `ratu` | global |
| `Sarang Semut: Surveyor` | `surveyor` | katalog |
| `Sarang Semut: Kasir` | `kasir` | kasir |
| `Sarang Semut: Member` | `semut` | umum |
| `Sarang Semut: Kurir` | `kurir` | logistik |
| `Sarang Pustaka: Pustakawan` | `pustakawan` | pustaka |
| `Sarang Pustaka: Anggota` | `anggota` | pustaka |
| `Sarang Theater: Operator` | `theater_op` | teater |

Aturan:

- Mapping dilakukan di `odooRole()` Worker dan `ROLE_GROUPS`.
- Precedence: admin > ratu > domain role > semut.
- Peran baru harus didaftarkan di Worker dan Flutter.

### 2.4 Skema D1 (cermin) & sinkronisasi

- Tabel yang ada: `settings`, `sessions`, `records`, `outbox`, tabel teater.
- Fitur baru memakai tabel `records` dengan `collection = <key fitur>`, atau tabel khusus bila field kaya.
- Setiap write masuk `outbox` agar tetap hidup saat Odoo luring.
- Sync pull berdasarkan `write_date` lampiran `ir.attachment` (`sarang/<collection>/<uuid>.json`).
- Konvensi collection key: `<domain>_<entity>` (mis. `website_page`, `pustaka_book`).

### 2.5 Kontrak API Worker

Pola endpoint domain-specific:

```text
GET    /api/<domain>/<entity>
GET    /api/<domain>/<entity>/:id
POST   /api/<domain>/<entity>
PUT    /api/<domain>/<entity>/:id
DELETE /api/<domain>/<entity>/:id
POST   /api/<domain>/<entity>/:id/<action>
```

Aturan:

- Semua endpoint butuh Bearer token (session).
- Role gate di Worker.
- Response shape konsisten: `{ items, total, ... }`, `{ record }`, atau `{ ok, message }`.
- Error shape: problem+json.
- Payload max 48 KB (`MAX_PAYLOAD_BYTES`).
- Generic `/api/records` tetap ada untuk koleksi sederhana.

### 2.6 Pola offline-first (wajib)

1. Write: simpan ke D1 + outbox (`dirty=1`).
2. Read: baca dari D1.
3. Sync push: Worker dorong outbox ke Odoo saat online.
4. Sync pull: Worker tarik perubahan Odoo (`write_date`) ke D1.
5. UI: tampilkan penanda `dirty` dan status sinkron.
6. Konflik: last-write-wins berbasis `write_date` + dirty flag; fase lanjut deteksi konflik eksplisit.

## 3. Status saat ini

### 3.1 Sudah selesai (Fase 1 Website Odoo management di Sarang Webapp)

- Worker: menu `website`, collection keys, `COLLECTION_ROLES`, handler website/pages/posts, routing `/api/website/*`, sync domain `syncWebsiteDomain`.
- Flutter: `website_screen.dart`, metode `LocalApi` website/pages/posts, wiring menu di `beranda_screen.dart`.
- Pemeriksaan: `node --check worker.js` OK; `flutter analyze` 0 error; `flutter build web --release` berhasil.

### 3.2 Belum selesai / belum diuji

- Sinkronisasi Odoo belum diuji runtime (Odoo tidak tersedia di lingkungan ini).
- Uji peran dan mode luring belum dilakukan manual.
- Belum deploy.
- Modul Odoo `sarang_website` belum dibuat sebagai kode; saat ini Worker memakai sync Odoo via JSON-RPC + lampiran cermin.
- Fase website di dokumen rencana (media, menu navigasi, SEO meta, konflik) belum lengkap.

## 4. Roadmap Sarang Semut (Track A — Odoo)

Track ini mengikuti keputusan accepted dari repo NUAMLAH/manggar dan schema superapp. Fokusnya adalah menjaga Sarang Semut tetap menjadi fondasi, bukan menambah fitur acak.

| Fase | Fokus | Status |
|---|---|---|
| P0 | Lepas ketergantungan vertikal inti → vertikal; bersihkan modul inti | belum mulai |
| P1 | Template gate + proof engine + SLA | belum mulai |
| P2 | Discuss/katalog/dashboard | belum mulai |
| P3 | Profil vertikal | belum mulai |

Prinsip track A:

- Koloni = `hr.department` + kode + membership, bukan satu company per koloni.
- Satu ledger (`res.company` yayasan) untuk pembukuan.
- Template (`sarang.work.template`) adalah pintu utama pergerakan record penting.
- Satu jalur tulis: Service API + hook, bukan `write()` langsung dari konsumen.
- Guard deny-by-default dan AST check sejak hari pertama.
- Odoo tetap sumber kebenaran data; Worker/D1 tetap cermin.

## 5. Roadmap Sarang Webapp (Track B — Flutter + Worker + D1)

Track ini mengikuti schema superapp dan rencana fitur. Fase 1 website sudah diimplementasikan di webapp (MVP artikel/halaman/website + gate peran), tetapi masih perlu verifikasi runtime Odoo dan mode luring.

| Fase | Fokus | Estimasi | Status |
|---|---|---|---|
| 0 | Schema & persetujuan | — | selesai |
| 1 | Website Odoo management (halaman + artikel) MVP | 2–3 minggu | implementasi webapp selesai; verifikasi runtime pending |
| 2 | Pustaka (model + sirkulasi + ebook reader) | 4–6 minggu | belum mulai |
| 3 | Theater refactor (state ke Odoo, hapus Node) | 3–4 minggu | belum mulai |
| 4 | Fitur lain (katalog, aktivitas, dll.) mengikuti pola | ongoing | sebagian sudah ada di menu generik |

Prioritas lanjutan yang disarankan:

1. Selesaikan verifikasi Fase 1 website (Odoo runtime, peran, luring, deploy preview bila diminta).
2. Lanjut Fase 2 Pustaka.
3. Setelah Pustaka stabil, lanjut Fase 3 Theater refactor.

## 6. Rencana kerja gabungan (fase berikutnya)

### 6.1 Fase berikutnya yang disarankan: Fase 2 Pustaka

Tujuan:

- Menyediakan modul Odoo `sarang_pustaka` untuk koleksi buku (fisik + ebook), anggota, sirkulasi, denda, dan multi-cabang.
- Menyediakan website khusus pustaka yang dibuat/dikelola dari Sarang Webapp.
- Menyediakan peta lokasi fisik buku/cabang.
- Mengintegrasikan data pustaka ke menu Pustaka yang sudah ada di Sarang Webapp.

Deliverables:

| Area | Deliverable |
|---|---|
| Odoo | modul `sarang_pustaka` dengan model inti (library, author, publisher, category, book, copy, ebook, member, loan, reservation, fine) + ACL + views |
| Odoo | grup peran: `Pustaka: Admin`, `Pustaka: Pustakawan`, `Pustaka: Anggota`, `Pustaka: Tamu` |
| Worker | endpoint domain `/api/pustaka/*` |
| Worker | collection keys `pustaka_*` di `COLLECTIONS` |
| Worker | role gate `pustakawan`/`anggota` di `ROLE_GROUPS` dan `canUseCollection` |
| Worker | sync channel `sarang/pustaka_*/*.json` |
| Flutter | layar katalog buku, peminjaman saya, pustakawan, peta cabang, e-reader |
| D1 | cermin data pustaka + outbox |
| Website Odoo | beranda pustaka, katalog, halaman buku, peta cabang, akun anggota, dashboard pustakawan |

Exit criteria Fase 2:

- Pustakawan dapat menambah buku (fisik/ebook), eksemplar, cabang, anggota.
- Anggota dapat mencari buku, melihat ketersediaan per cabang + lokasi rak, dan melihat cabang di peta.
- Pinjam/kembali/perpanjang/reservasi berjalan dengan aturan (batas, durasi, denda).
- Ebook bisa dibaca langsung di website melalui e-reader dengan akses terkontrol.
- Website khusus pustaka dapat dibuat/dikelola dari Sarang Webapp.
- Data pustaka tersinkron dua arah dengan Odoo dan bisa dibaca luring.
- Peran non-pustakawan tidak bisa mengubah koleksi/sirkulasi (diverifikasi di Worker/Odoo).

### 6.2 Checklist pengembangan fitur baru (berlaku untuk setiap fase)

Sebelum menambah fitur, pastikan:

- [ ] Ada model Odoo di modul fitur (atau modul baru).
- [ ] Ada grup Odoo + role mapping di Worker + Flutter.
- [ ] Ada collection key di `COLLECTIONS` + endpoint domain di Worker.
- [ ] Ada layar Flutter (dedicated atau collection generik).
- [ ] Ada sync channel (`sarang/<collection>/<uuid>.json`).
- [ ] Tidak ada server/HTML/JS terpisah.
- [ ] Offline-first berfungsi (write D1 + outbox).
- [ ] Role gate di Worker dan Odoo ACL.
- [ ] Dokumentasi di `PARITY.md` diperbarui.

## 7. Gate peran & keamanan (ringkas)

| Aksi | semut | surveyor | ratu | admin | pustakawan | anggota |
|---|---|---|---|---|---|---|
| Lihat daftar halaman/artikel website | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ |
| Buat/ubah artikel | ❌ | ❌ | ✅ | ✅ | ❌ | ❌ |
| Publikasi/batalkan publikasi | ❌ | ❌ | ✅ | ✅ | ❌ | ❌ |
| Buat/ubah halaman statis | ❌ | ❌ | ✅ | ✅ | ❌ | ❌ |
| Buat website baru | ❌ | ❌ | ❌ | ✅ | ❌ | ❌ |
| Hapus website | ❌ | ❌ | ❌ | ✅ | ❌ | ❌ |
| Kelola koleksi pustaka | ❌ | ❌ | ❌ | ✅ | ✅ | ❌ |
| Pinjam/baca ebook | sesuai anggota | sesuai anggota | sesuai anggota | ✅ | ✅ | ✅ |

Aturan keamanan:

- Gate dilakukan di Worker berdasarkan `session.role`, bukan hanya UI.
- Validasi slug unik per website; tolak path traversal.
- Sanitasi isi HTML sebelum dikirim ke Odoo.
- Jangan simpan kredensial Odoo di klien.
- Ebook hanya bisa diakses oleh anggota yang berhak; stream dengan token singkat.
- Denda & status pinjam tidak bisa dimanipulasi dari klien.

## 8. Risiko & mitigasi

| Risiko | Dampak | Mitigasi |
|---|---|---|
| Modul Website/Pustaka belum terpasang di Odoo | endpoint error | error jelas, bukan crash; cek modul sebelum implementasi |
| Multi-website & domain | domain tidak otomatis aktif | Sarang hanya menyimpan field `domain`; DNS diarahkan admin sistem |
| QWeb arch halaman statis | halaman bisa rusak | bungkus isi dalam template aman + validasi XML |
| Ukuran payload 48 KB | artikel panjang terpotong | pecah artikel atau naikkan batas khusus |
| Konflik edit bersamaan | data tertimpa | last-write-wins + penanda `dirty`; fase lanjut deteksi konflik |
| Odoo luring | sinkron tertunda | D1 + outbox tetap berfungsi; sync saat online |
| Pustaka belum ada modul Odoo | integrasi tidak bisa diuji | buat modul `sarang_pustaka` dahulu, baru integrasi Worker |
| Theater masih Node server | melanggar no-separate-server | refactor bertahap: state → Odoo, quote/QR → Odoo/Worker, hapus Node |

## 9. Keputusan yang perlu disetujui

1. Apakah Fase 1 website dianggap cukup untuk lanjut ke Fase 2 Pustaka, atau perlu diperluas dulu (media, menu navigasi, SEO, konflik)?
2. Apakah Fase 2 Pustaka dimulai dengan fisik saja atau fisik + ebook sekaligus?
3. Apakah refactor Theater dilakukan setelah Pustaka, atau paralel dengan risiko lebih besar?
4. Apakah deploy preview dilakukan sekarang atau setelah verifikasi peran/luring?

## 10. Langkah berikutnya (operasional)

1. Review & setujui dokumen ini sebagai acuan kerja.
2. Selesaikan verifikasi Fase 1 website:
   - uji create/edit/publish/hapus website, halaman, artikel dengan akun admin & ratu;
   - uji peran non-admin/non-ratu ditolak di Worker;
   - uji mode luring (D1 + outbox + penanda `dirty`);
   - uji sinkron saat Odoo hidup kembali.
3. Jika diminta, deploy ke preview dengan `sites_deploy` setelah build web release.
4. Mulai Fase 2 Pustaka mengikuti checklist pengembangan fitur baru.
5. Perbarui `PARITY.md` setelah setiap fase selesai.

## 11. Catatan status kejujuran

Dokumen ini adalah rencana kerja, bukan bukti implementasi. Yang sudah diverifikasi saat ini hanya pemeriksaan teknis Fase 1 website di Sarang Webapp (`node --check`, `flutter analyze`, `flutter build web --release`). Sinkronisasi Odoo, uji peran, mode luring, dan deploy belum diverifikasi. Jangan anggap fase selesai sampai kriteria sukses dan exit criteria terpenuhi.

## 13. Konsolidasi Menu (usulan — 2026-12-05)

Rencana penyatuan menu mini-app yang fungsinya tumpang tindih agar satu entry point per domain. Detail lengkap: artifact "Consolidated Menu Plan — sarang-webapp".

- **Fase 4.5 — Konsolidasi Menu (Menu Consolidation)**, estimasi 5 minggu, status: in progress (M1–M7 selesai; M6 Akun belum).
- Prasyarat: Fase 1 website selesai verifikasi; Fase 2 Pustaka stabil (hub Pustaka bergantung pada layar pustaka).
- Target: 12 menu top-level (Beranda, Niaga, Mobilitas, Aktivitas, Misi, Koloni, Komunitas, Pustaka, QR & Tracing, Teater, Website, Akun Saya) dengan tab per domain.
- Gate: tidak boleh menghapus endpoint/collection lama sampai semua tab terverifikasi; deep-link lama harus redirect.
- Exit criteria: semua fitur lama tetap dapat diakses via tab, `flutter analyze` 0 error, uji peran per tab.
- Catatan: item ini tidak mengubah arsitektur (Odoo source of truth, Worker mirror, offline-first) — hanya penyatuan UI. Tetap patuhi gate peran di Worker.

## 12. Timeline pekerjaan (log)

Catatan pekerjaan yang telah dilakukan, diurutkan kronologis. Diperbarui setiap ada pekerjaan baru.

| Tanggal | Pekerjaan | Status/Catatan |
|---|---|---|
| 2026-12-05 | Fase 1: website (Odoo source of truth, Worker mirror D1 + sync) | commit `420de71`; lulus `node --check`, `flutter analyze`, `flutter build web --release` |
| 2026-12-05 | Fase 2 awal: Pustaka (katalog buku + peminjaman) | commit `55e7329`; role `pustakawan`/`anggota`, handler `/api/pustaka/*`, layar `PustakaBookScreen` |
| 2026-12-05 | Channel sinkron pustaka (`syncPustakaDomain`) + helper `isDedicatedSyncCollection` + verifikasi peran ad-hoc (0 kegagalan) | working tree (uncommitted) |
| 2026-12-05 | Clone repo SARANG-SEMUT ke folder `SARANG-SEMUT/` untuk pengembangan modul Odoo | done (zip extract, git lokal + remote origin) |
| 2026-12-05 | Sinkronisasi file `ROADMAP.md` repo dengan dokumen roadmap ini | done |
| 2026-12-05 | Fase 4.5: tambah entity Galeri (web_gallery) pada modul Website (Worker endpoint + sync generik + Flutter tab) untuk situs Canapena (artikel + galeri) | working tree (uncommitted) |
| 2026-12-05 | Fase 2 Pustaka: modul Odoo `sarang_pustaka` (11 model + ACL + views) | commit `2b66f91` di repo SARANG-SEMUT |
| 2026-12-05 | Fase 2 Pustaka: endpoint Worker generik `/api/pustaka/*` (library, author, publisher, category, copy, ebook, member, reservation, fine) + menu baru | working tree (uncommitted) |
| 2026-12-05 | Perbarui `PARITY.md` (section 6 Pustaka) + verifikasi `sarang_theater` compile | done |
| 2026-12-05 | Fase 3 Theater: port endpoint `/api/quote` ke Worker (D1 `theater_quote`) | working tree (uncommitted) |
| 2026-12-05 | Fondasi integrasi: proxy Sarang API gateway `/api/sarang/*` + device token | working tree (uncommitted) |
| 2026-12-05 | Fase 3 Theater: live start/stop Worker delegasi ke Odoo `/v1/theaters/{slug}/live` | working tree (uncommitted) |
| 2026-12-05 | Mini-app: layar `SarangApiScreen` (login device token + cek identitas) | working tree (uncommitted) |
| 2026-12-05 | Mini-app: layar `SarangResourcesScreen` (sumber daya koloni via gateway) | working tree (uncommitted) |
| 2026-12-05 | Mini-app: layar `SarangMissionsScreen` (misi koloni via gateway) | working tree (uncommitted) |
| 2026-12-05 | Mini-app: layar `SarangProductsScreen` (katalog produk via gateway) | working tree (uncommitted) |
| 2026-12-05 | Mini-app: layar `SarangEventsScreen` (event audit via gateway) | working tree (uncommitted) |
| 2026-12-05 | Mini-app: layar `SarangQrScreen` (QR generate/verify via gateway) | working tree (uncommitted) |
| 2026-12-05 | Mini-app: layar `SarangColonyScreen` (info koloni via gateway) | working tree (uncommitted) |
| 2026-12-05 | Mini-app: layar `SarangTheatersScreen` (teater via gateway) | working tree (uncommitted) |
| 2026-12-05 | Sinkronisasi tulis: missions (create/transition) + theaters (create/publish scene) via gateway | working tree (uncommitted) |
| 2026-12-05 | Audit sinkronisasi: Idempotency-Key pada mutasi gateway; modul read-only didokumentasikan | working tree (uncommitted) |
| 2026-12-05 | Inventori sinkronisasi final di PARITY.md (section 9) | working tree (uncommitted) |
| 2026-12-05 | Fase B: collection `project_activity` (RAB/budget, funding target/raised, tab Proyek) + link analytic/account_budget | working tree (uncommitted) |
| 2026-12-05 | Odoo: koloni Canapena (partner Yayasan, analytic, department aktif, user Dewi/ratu, employee, 4 template, website canapena.lokal.or.id) | done (shell superuser) |
| 2026-12-05 | Worker: endpoint `/api/sarang/memberships` (list/approve/reject/block) + gate ratu/admin per koloni | working tree (uncommitted) |
| 2026-12-05 | Freebuff register → `sarang.membership` pending; Membership UI permintaan akses + pilih peran; badge pending di Koloni hub/menu | working tree (uncommitted) |


## 14. Fase B/C — Koloni Canapena & Pengelolaan Izin Ratu (2026-12-05)

### Tujuan
- Menyediakan situs publik Koloni Canapena (artikel, galeri, proyek aktivitas dengan RAB/budget, crowdfunding) yang dikelola Ratu Dewi.
- Menyelaraskan menu Koloni dan validasi izin Ratu ketika ada Semut ID baru yang meminta akses peran baru.

### Status
- Odoo data: selesai (koloni aktif, ratu Dewi, template, website).
- App/Worker: selesai (project_activity, sarang memberships, UI approval, badge, gate per koloni).
- Verifikasi: `node --check`, `flutter analyze` 0 error, `compileall addons` OK.

### Rencana lanjutan (belum diimplementasi)
- Fase C: jurnal donasi/pengeluaran aktual + progress crowdfunding otomatis dari Odoo.
- Sinkronisasi `sarang.membership` ke D1 mirror (saat ini proxy Odoo langsung).
- Halaman publik Canapena di Cloudflare (`canapena.lokal.or.id`) sesuai domain terpisah.

## 15. Fase C & Hardening — Keputusan (2026-12-05)

### Keputusan dari wawancara
- Prioritas 2-4 minggu: **Crowdfunding & akuntansi** (donasi, jurnal, RAB aktual).
- Akses user baru: akses dasar langsung + kenaikan peran butuh approval Ratu (direkomendasikan).
- Pembayaran crowdfunding: **belum diputuskan** (sementara manual transfer + verifikasi admin).
- Hosting Odoo: **satu instance multi-koloni**.
- Pengujian sebelum deploy: **unit + integration minimal**.
- Pilot awal: **hanya Ratu Dewi (Canapena)**.

### Kritik & risiko utama
1. **Akuntansi donasi** belum ada model pembayaran/rekonsiliasi; progress crowdfunding masih manual.
2. **ACL Odoo** (record rules) belum membatasi ratu hanya koloninya; saat ini app gate, tapi Odoo UI bisa bocor.
3. **Offline-first/conflict resolution** project_activity & membership belum didefinisikan (mirror vs source).
4. **Tidak ada tes otomatis** (Worker/Flutter) dan tidak ada backup/monitoring.
5. **Domain publik** `canapena.lokal.or.id` belum dideploy/ diverifikasi (proyek Cloudflare terpisah).
6. **Audit trail** approval ada di Odoo event tapi belum ditampilkan di app.

### Rencana Fase C (solid)
1. **Model donasi**: produk donasi + jurnal + analytic per proyek; pencatatan donasi manual (transfer) dengan verifikasi admin; progress `funding_raised` dihitung dari jurnal.
2. **Worker**: endpoint ringkasan donasi per proyek (proxy Odoo `account.move`/payment) dengan gate koloni; cache singkat untuk read.
3. **Flutter**: tab Proyek menampilkan progress real; form pencatatan donasi (admin/ratu); riwayat donasi.
4. **Keamanan**: record rules Odoo per koloni; rate limit endpoint sensitif; simpan token aman; backup D1 & Odoo DB.
5. **Testing**: unit test handler Worker (node) + widget test Flutter minimal; smoke test alur approval & donasi.
6. **Deploy**: preview Cloudflare dulu, verifikasi auth/data, lalu production setelah pilot Canapena stabil.

### Exit criteria Fase C
- Donasi manual dapat dicatat dan tercermin di progress proyek.
- Jurnal Odoo terkait donasi/pengeluaran per proyek dapat diaudit.
- Ratu Dewi dapat mengelola proyek & menyetujui akses peran dari koloninya.
- `node --check`, `flutter analyze` 0 error, tes minimal lulus.

## 16. Stress Test & Roadmap Solid (2026-12-05)

Hasil wawancara dan kritik lengkap ada di artifact “Roadmap Sarang Webapp & Modul Sarang Semut (Odoo 20)”.

Keputusan kunci:
- Odoo = sumber kebenaran data bisnis; Worker/D1 hanya cache/proxy.
- Offline hanya baca (tanpa tulis transaksi offline).
- Donasi manual: transfer + bukti upload + verifikasi admin.
- Ratu penuh di koloninya; multi-ratu per koloni + fallback admin.
- Satu Semut ID lintas koloni (employee per koloni, user_id sama).
- Modul Odoo diposisikan sebagai produk umum.
- Go-live Canapena setelah hardening & tes (1–2 bulan).
- Risiko utama: adopsi Ratu.

Urutan eksekusi: Fase 0 fondasi → Fase 1 hardening → Fase 2 keuangan/crowdfunding → Fase 3 deploy publik → Fase 4 adopsi → Fase 5 productization.

## 17. Fase 0 — Fondasi (2026-12-05)

- ADR matriks otoritas data: `docs/adr/0001-data-authority-matrix.md`.
- Review kode awal: temuan dual-write, validasi analytic, rate limit, tes.
- CI minimal: `.github/workflows/ci.yml` (node --check + build, flutter analyze, compileall).
- Skrip lokal: `scripts/ci/check.sh`.
- Verifikasi lokal: `bash scripts/ci/check.sh` → lulus (0 error).

## 18. Template Project Odoo untuk Canapena (2026-12-05)

- 4 template project (`project.project` is_template=True): Santunan Anak Yatim, Pembangunan TPQ, Crowdfunding Ramadhan, Laporan & Audit Tahunan.
- Setiap template memiliki task, milestone, analytic account, dan RAB (`budget.budget` + `budget.lines`).
- Jalur resmi Odoo: `project.project.action_create_from_template(values)` — terverifikasi menyalin task & milestone ke project baru (uji lalu hapus).
- Worker: `GET /api/sarang/project-templates` dan `POST /api/sarang/project-templates/:id/create` (gate ratu/admin, validasi koloni ratu).
- Catatan: analytic account/RAB masih per template (dipakai bersama project turunan); isolasi per project/koloni menyusul di Fase C.

## 19. Isolasi RAB per Project (2026-12-05)

- `POST /api/sarang/project-templates/:id/create` kini membuat analytic account baru per project dan menyalin seluruh budget line template ke akun tersebut.
- Project baru diarahkan ke analytic account-nya sendiri; RAB baru dibuat dengan nama `RAB — <nama project>`.
- Uji dua project dari template Santunan: analytic account 11 vs 12, budget 5 vs 6, total RAB masing-masing Rp 18.000.000, budget line terpisah per akun. Project/akun/budget uji dihapus.

## 20. Picker Template di Menu Aktivitas (2026-12-05)

- `ActivitiesScreen`: tombol **Template** untuk ratu/admin; dialog daftar template dengan milestone, task (jam), dan total RAB; tombol **Buat project** (nama bisa diubah) memanggil `POST /api/sarang/project-templates/:id/create`.
- Worker `GET /api/sarang/project-templates` kini mengembalikan detail `tasks` dan `milestones`, bukan hanya jumlah.
- Verifikasi: `node --check`, bundle Worker, `flutter analyze` 0 error.

## 21. Perbaikan Approval Peran Membership (2026-12-05)

- `sarang.membership.role_code` Odoo hanya menerima `member/steward/admin`; opsi `kasir/surveyor/kurir` kini divalidasi dan dipetakan ke `member` untuk membership.
- Peran aplikasi tetap diberikan lewat grup Odoo (`Sarang Semut: Kasir/Surveyor/Kurir/Ratu Koloni/Admin`) pada user terkait, bukan lewat `role_code`.
- Uji: user uji dengan grup Member di-approve sebagai kasir → grup berubah ke `Sarang Semut: Kasir` (52), membership aktif `member`, employee `member`. Data uji dihapus.

## 22. Website Canapena & Crowdfunding (2026-12-05)

- Website D1 kini menyimpan `colony_code` dan `public_url`; sinkron Odoo melengkapi otomatis dari domain.
- `GET /api/website/websites` melakukan sinkron ringan dari Odoo dan memfilter ratu hanya ke website koloninya.
- Ratu pemilik koloni dapat mengubah website; admin tetap bisa semua.
- Proyek dari template yang dibuat lewat Aktivitas otomatis didaftarkan sebagai `project_activity` website (template, odoo_project_id, RAB, target/raised, belum publish).
- Endpoint publik: `GET /api/public/websites/:domain/projects` mengembalikan proyek published + RAB + progress crowdfunding untuk situs canapena.lokal.or.id.
