# Fokus Pengembangan per Menu — Sarang Web App

Dokumen ini memberikan fokus pengembangan untuk setiap menu Sarang Web App, berdasarkan
`Docs/MENU-MATRIX.md` dan `Docs/LAYAR-INDEX.md`. Status menggunakan label dari
`menus/_TEMPLATE.md`.

## Ringkasan status (31 menu)

- **Bergantung data/role**: mayoritas menu niaga/koloni.
- **teruji sebagian**: Aktivitas, Komunitas, Kasir, Survey, Peta Trip, Log WhatsApp,
  Authenticator, Koloni, QR Namlah, Tracing Namlah, Akun Saya.
- **Alias menu lain**: Membership.
- **Statis/simulasi**: Transportasi, Tiket Kereta, Scent Live Console.
- **Gap teridentifikasi**: beberapa doc fitur tertinggal dari kode aktual.

## Fokus per menu

### 1. Beranda (Home / Notifikasi)
- **Status**: Bergantung data/role
- **Fokus**: KPI akurat, notifikasi relevan, verifikasi angka live.
- **Next step**: Audit KPI dan notifikasi terhadap data D1/Odoo.

### 2. Katalog Koloni (Commerce)
- **Status**: Bergantung data/role
- **Fokus**: Seed produk, pagination, kategori.
- **Next step**: Uji `fetchCatalogPage` + `fetchCategoryTree` dengan data nyata.

### 3. Katalog Jastip (Commerce)
- **Status**: Bergantung data/role
- **Fokus**: Config toko eksternal, compare screen.
- **Next step**: Uji `jastip_compare_screen.dart` dengan toko aktif.

### 4. Komunitas (Community)
- **Status**: teruji sebagian
- **Fokus**: Native Discuss kanonik, gate membership aktif.
- **Next step**: Smoke runtime membership + scope koloni/aliansi.

### 5. Aktivitas (Colony)
- **Status**: teruji sebagian
- **Fokus**: Penugasan Ratu/admin, tab katalog template pusat, review real-time.
- **Next step**: Uji 8 API task/kanban/e-learning.

### 6. Peta Koloni (Colony)
- **Status**: Bergantung data/role
- **Fokus**: Pin, peta, data lokasi.
- **Next step**: Uji `fetchPins` dengan data pin nyata.

### 7. Validasi Produk (Curation)
- **Status**: Bergantung data/role
- **Fokus**: Antrean submission via `RatuScreen`.
- **Next step**: Uji alur submit → validasi → publish.

### 8. Misi Namlah (Colony)
- **Status**: teruji sebagian
- **Fokus**: `MisiScreen`, `/api/missions*`, katalog template.
- **Next step**: Uji audit `membership.*` dan `planCode` metadata.

### 9. Kurasi Katalog (Commerce)
- **Status**: Bergantung data/role
- **Fokus**: `moveProducts` lintas katalog.
- **Next step**: Uji move produk antar katalog.

### 10. Kasir (Commerce)
- **Status**: teruji sebagian
- **Fokus**: Route kontak & detail order.
- **Next step**: Uji write kontak (belum diuji).

### 11. Paket (Commerce)
- **Status**: Bergantung data/role
- **Fokus**: `acceptJob`, `completeJob`.
- **Next step**: Uji alur job end-to-end.

### 12. Survey (Community)
- **Status**: teruji sebagian
- **Fokus**: `submitProductSurvey`, `submitJastip`, scan barcode.
- **Next step**: Uji `POST products/submissions`.

### 13. Toko (Commerce)
- **Status**: Bergantung data/role
- **Fokus**: `fetchStore`, `updateStore`, `updateStoreLocation`.
- **Next step**: Uji update lokasi toko.

### 14. Transportasi (Commerce)
- **Status**: Statis/simulasi
- **Fokus**: Rute lokal dari Wikimedia.
- **Next step**: Jelaskan batas simulasi; pertimbangkan data nyata bila tersedia.

### 15. Ojek (Commerce)
- **Status**: Bergantung data/role
- **Fokus**: GPS browser + `fetchOnlineTransport`.
- **Next step**: Uji GPS + transport online.

### 16. Peta Trip (Commerce)
- **Status**: teruji sebagian
- **Fokus**: `TaskMapScreen`.
- **Next step**: Uji `transport/map` & aksi trip.

### 17. E-Wallet (Commerce)
- **Status**: Bergantung data/role
- **Fokus**: `fetchWallet`, top-up, approve/reject.
- **Next step**: Uji top-up + approval.

### 18. Barang Bekas (Commerce)
- **Status**: Bergantung data/role
- **Fokus**: `submitUsedGoods` + katalog.
- **Next step**: Uji submit + katalog.

### 19. Tiket Kereta (Commerce)
- **Status**: Statis/simulasi
- **Fokus**: Estimasi GAPEKA 2025.
- **Next step**: Jelaskan bukan pemesanan tiket.

### 20. Log WhatsApp (Curation)
- **Status**: teruji sebagian
- **Fokus**: 5 API aktif.
- **Next step**: Uji retry/PATCH/DELETE/send.

### 21. Authenticator (Curation)
- **Status**: teruji sebagian
- **Fokus**: 6 API TOTP.
- **Next step**: Implementasi 2FA di login.

### 22. Jejaring Koloni (Colony)
- **Status**: Bergantung data/role
- **Fokus**: `proposeLink`, `reviewKoloniLink`.
- **Next step**: Uji propose + review.

### 23. Koloni (Colony)
- **Status**: teruji sebagian
- **Fokus**: 8 API kelola koloni & anggota.
- **Next step**: Uji 5 route koloni.

### 24. QR Namlah (Colony)
- **Status**: teruji sebagian
- **Fokus**: `QrManagerScreen` + `qr_form_screen.dart`.
- **Next step**: Uji `qr`, `qr/categories`, `identity/card`.

### 25. Tracing Namlah (Colony)
- **Status**: teruji sebagian
- **Fokus**: `trace_screen`, `trace_batch`, `trace_sheets`.
- **Next step**: Uji 4 route trace.

### 26. Membership (Colony)
- **Status**: Alias menu lain
- **Fokus**: Membuka `AkunScreen`; aktivasi di modul `namlah_membership`.
- **Next step**: Dokumentasikan alias dengan jelas.

### 27. Pustaka (Community)
- **Status**: Bergantung data/role
- **Fokus**: 12 API; entitlement/akses buku.
- **Next step**: Uji entitlement.

### 28. CCTV Kios (Curation)
- **Status**: Bergantung data/role
- **Fokus**: 10 API IoT; snapshot.
- **Next step**: Uji `/api/iot/*`.

### 29. Scent Live Console (Curation)
- **Status**: Statis/simulasi
- **Fokus**: Teater 3D, editor, live console, LOKAL/ALKAF.
- **Next step**: Ikuti `Docs/RENCANA-LIVE-CONSOLE.md`.

### 30. Akun Saya (Account)
- **Status**: teruji sebagian
- **Fokus**: ~13 submenu, Kurasi Mega bersyarat.
- **Next step**: Uji `auth/session`, `auth/identity`, `roles`.

### 31. Kurasi Mega (Account submenu)
- **Status**: Bergantung data/role
- **Fokus**: `fetchMegaCandidates`, `toggleMegaPick`.
- **Next step**: Uji gate koloni `MEGA_CODE` + ratu/admin.

## Layar turunan (30 screen)
Fokus: dokumentasikan setiap layar turunan di doc menu induknya, bukan membuat doc terpisah. Lihat `Docs/LAYAR-INDEX.md`.

## Prioritas fokus (ranked by value)

1. Scent Live Console (live selling kanal utama)
2. Kasir (transaksi nyata)
3. Aktivitas (operasional koloni)
4. Komunitas (engagement)
5. Koloni (administrasi)
6. Akun Saya (akses & role)
7. Katalog Koloni (niaga)
8. Authenticator (keamanan)
9. Log WhatsApp (audit)
10. Sisanya (bergantung data/role)