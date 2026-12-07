# Roadmap V3 — Sarang Semut (Hybrid: Komunitas + Bisnis + Crowdfunding)

Hasil wawancara: visi hybrid, semua pengguna (admin, ratu, kasir, anggota, donatur), donatur Canapena otomatis menjadi anggota koloni (bukan peran terpisah), prioritas semua fitur, offline write transaksi, akuntansi penuh (AR/AP/rekonsiliasi), QR commerce fase awal, produk umum multi-koloni, keamanan sedang, deploy production setelah tes, notifikasi real-time.

## 1. Prinsip arsitektur (tetap)
- Odoo = source of truth.
- Worker Freebuff Sites = gateway, cache/proxy, sync D1, gate peran.
- Flutter = satu UI.
- Canapena website = tampilan publik.
- Donatur = anggota koloni (role member), bukan role terpisah.

## 2. Modul Odoo target
- `sarang_core`: koloni, membership, resource, identitas peran.
- `sarang_project`: template, mission, project template.
- `sarang_budget`: accounting integral (budget, donasi, jurnal, AR/AP, rekonsiliasi).
- `sarang_sales` (baru): penjualan/POS, omset per agen, posting jurnal.
- `sarang_inventory` (baru): stok virtual per koloni, QR produk.
- `sarang_api`: gateway.
- `sarang_canapena`: website publik.

## 3. Alur utama
1. Template → project (analytic account + budget copy).
2. Mission/aktivitas dari baris budget (assignable, kanban).
3. Penjualan kasir → jurnal pendapatan per agen/koloni.
4. Donasi → jurnal pendapatan donasi.
5. Pengeluaran → jurnal biaya per analytic.
6. QR produk → URL pembelian publik/TikTok → order → jurnal.
7. Notifikasi real-time saat threshold omset tercapai.

## 4. Roadmap fase

### Fase 0 — Fondasi (selesai sebagian)
- Core, project, budget, api, D1 mirror, gate peran.

### Fase 1 — Accounting penuh + offline write
- AR/AP, rekonsiliasi bank, jurnal otomatis.
- Outbox + sync dua arah untuk transaksi (bukan hanya baca).
- Record rules per koloni (sedang).

### Fase 2 — Penjualan/POS + omset per agen
- Modul sarang_sales.
- Kasir per koloni, target pendapatan.
- Posting otomatis ke jurnal.
- Notifikasi real-time threshold.

### Fase 3 — QR commerce + inventori
- Modul sarang_inventory.
- QR produk → URL publik.
- Stok virtual per koloni.
- Integrasi pembelian TikTok live.

### Fase 4 — Hardening & production
- Tests, backup, monitoring.
- Deploy production Canapena.

## 5. Gap prioritas
- Modul penjualan/POS & inventori belum ada.
- Offline write belum diimplementasikan.
- AR/AP/rekonsiliasi belum ada.
- QR→purchase end-to-end belum ada.
- Notifikasi real-time belum ada.