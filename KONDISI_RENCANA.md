# Kondisi Saat Ini vs Rencana Induk — Sarang Semut / Canapena

Draf status · 7 Desember 2026 · berdasarkan `rencana-sarang-semut.md` (v0.2) dan kode di `canapena-webapp/`.

## 1. Inti platform
| Rencana | Kondisi saat ini | Status |
| --- | --- | --- |
| Odoo 20 sebagai satu-satunya sumber kebenaran | Odoo lokal (db `sarang`, port 8069) tetap sumber data; Worker menarik/mendorong via JSON-RPC + cermin D1 | ✅ Terpenuhi |
| Klien: webapp Sarang (flagship), LokalMart, Yayasan Canapena | Canapena dibangun sebagai Flutter web app terpisah menyalin modul Sarang; LokalMart belum dibuat | 🟡 Sebagian |
| Canapena dicatat sebagai koloni (`sarang_code=canapena`, department id 8) | Record koloni Canapena ada di Odoo; site Freebuff terpisah | ✅ Terpenuhi |
| Komunitas memakai Odoo Discuss + LiveKit | Modul komunitas (feed, lokasi, rumah) dibawa; LiveKit disiapkan (token server belum diuji) | 🟡 Sebagian |
| Satu server, belum federasi | Satu instance Odoo + satu site Freebuff per klien | ✅ Terpenuhi |

## 2. Canapena — Program & Aktivitas
| Rencana | Kondisi saat ini | Status |
| --- | --- | --- |
| Program Santunan & Gerakan Maghrib Mengaji, didanai crowdfunding | Layar Program menampilkan `project_activity` (proyek), artikel blog, dan galeri dari Odoo | ✅ Terpenuhi |
| Ratu memilih template project, menerapkan, membagi misi, edit milestone/misi/deskripsi | Koleksi `aktivitas`/`misi` + project_activity ada; editor template belum diverifikasi | 🟡 Sebagian |
| Budget line/plan/pengeluaran/analytic account terbentuk dari template | Belum diverifikasi di Odoo 20 | ❌ Belum |
| Program merah (blocked) sampai semua budget line penuh, lalu hijau | Logika status budget belum diuji | ❌ Belum |
| Tiap hari mengaji = satu misi di kanban; presensi tidak dicatat; dokumentasi guru | Misi/kanban dibawa dari Sarang; dokumentasi publik belum diuji | 🟡 Sebagian |

## 3. Pengurus, anggota, donasi
| Rencana | Kondisi saat ini | Status |
| --- | --- | --- |
| Donasi program: daftar koloni, top up e-wallet, pilih misi | Layar Donasi menampilkan catatan donasi + ringkasan dari Odoo; e-wallet/debit worker siap | ✅ Terpenuhi (UI) |
| Donasi umum: transfer langsung, konfirmasi via komunitas public user | Endpoint public donation + website map ada | ✅ Terpenuhi |
| Saldo tidak bisa ditarik, bisa dipakai di koloni lain | E-wallet per owner_sub di D1; lintas koloni belum diuji | 🟡 Sebagian |
| Profil yayasan + data member komunitas | Layar Profil memuat `sarang_memberships` + `komunitas_lokasi` dari Odoo | ✅ Terpenuhi |

## 4. Website publik
| Rencana | Kondisi saat ini | Status |
| --- | --- | --- |
| Kanban project dan program bisa dilihat semua orang | Endpoint `GET /api/public/websites/:domain/projects` + map tersedia | ✅ Terpenuhi |
| Publik hanya menerima data yang ditentukan; data murid/kontak/rekening/catatan internal disembunyikan | Filtering per koleksi ada; audit privasi belum dilakukan | 🟡 Sebagian |
| Domain publik `canapena.lokal.or.id` | Cloudflare Worker `canapena-proxy` sudah deploy mem-proxy ke situs production Freebuff | ✅ Terpenuhi (proxy) |

## 5. Auth & pengguna
| Rencana | Kondisi saat ini | Status |
| --- | --- | --- |
| Login admin (Odoo) | `POST /api/auth/login` + sesi token; admin bawaan `admin`/`admin` | ✅ Terpenuhi |
| User baru via akun Google | Freebuff Sign-in with Google aktif di production (issuer `freebuff.com/oidc`) | ✅ Terkonfigurasi |
| Registrasi koloni via Freebuff (`/freebuff`) | Layar `FreebuffRegisterScreen` + `/api/freebuff/*` tersedia | ✅ Terpenuhi |
| Uji login end-to-end (Google nyata, GPS, LiveKit) | Belum diuji: token LiveKit tidak tersedia; GPS nyata belum diuji | ❌ Belum |

## 6. Teknis & deploy
| Rencana | Kondisi saat ini | Status |
| --- | --- | --- |
| API Sarang di atas JSON-2 (JSON-RPC usang) | Worker masih memakai `/web/session/authenticate` + `/web/dataset/call_kw` (JSON-RPC) | ❌ Belum |
| Token LiveKit diterbitkan Odoo berdasarkan keanggotaan | Belum diuji (token server tidak tersedia) | ❌ Belum |
| Migrasi hak akses ke `ir.access` + uji isolasi antar koloni | Belum | ❌ Belum |
| Deploy | Worker Cloudflare `canapena` + D1 `canapena` di akun pemilik (7 Des 2026), aset dari `build/web` | ✅ Terpenuhi |
| Domain kustom | `canapena.lokal.or.id` = Workers Custom Domain langsung ke Worker `canapena` (proxy Freebuff dilepas) | ✅ Terpenuhi |
| Auth Freebuff | `@freebuff/auth` dilepas; login internal `/api/auth/login`; registrasi Freebuff dibalas 410 | ✅ Terpenuhi |
| Migrasi data D1 lama | Menunggu kuota tulis akun Freebuff reset; skrip `scripts/migrate-d1-canapena.mjs` siap | ❌ Belum |

## 7. Kendala aktif
- Situs Freebuff lama ditangguhkan karena kuota tulis harian D1 habis (`dailyD1Writes` 20204/20000); reset `2026-12-08 00:00 UTC`. Data cermin belum bisa diekspor sampai saat itu; situs produksi sekarang ada di Cloudflare.
- Sinkron Odoo masih luring: `namlah.lokal.or.id` membalas HTTP 530.
- Tidak ada sesi Freebuff Google nyata untuk uji registrasi auto-provision.
- Token server LiveKit tidak tersedia; GPS nyata belum diuji di perangkat.
- LokalMart belum dibangun.
- Pembayaran/e-wallet lintas koloni dan modul pembayaran belum diuji penuh.

## 8. File kunci Canapena
- `canapena-webapp/lib/src/screens/home_shell.dart` — tab Beranda, Program, Sedekah, Peta, Profil.
- `canapena-webapp/lib/src/screens/canapena_programs_screen.dart` — program live (artikel/galeri/proyek).
- `canapena-webapp/lib/src/screens/canapena_donation_screen.dart` — donasi + catatan live.
- `canapena-webapp/lib/src/screens/canapena_profile_screen.dart` — profil + member komunitas live.
- `canapena-webapp/worker.js` / `worker.bundled.js` — Worker Sites (D1 + sync Odoo + auth).
- `canapena-webapp/cloudflare/canapena-proxy.js` — proxy domain kustom.
- `canapena-webapp/sites_manifest.json` — manifest deploy (entrypoint bundled, assets `build/web`, spa true).

---
Catatan: dokumen ini adalah ringkasan kondisi, bukan pengganti rencana induk. Perubahan status harus diperbarui di sini setelah verifikasi nyata.