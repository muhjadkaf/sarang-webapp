# ADR 0001 — Matriks Otoritas Data Sarang

- **Status:** Diterima (draf Fase 0)
- **Tanggal:** 2026-12-05
- **Konteks:** `sarang-webapp` (Flutter + Worker/D1) dan modul Odoo 20 `sarang_*`.

## Konteks

Platform saat ini memiliki dua jalur tulis: Odoo (via JSON-RPC/gateway) dan D1
(via `/api/records` + outbox). Beberapa domain (website, `project_activity`)
hanya hidup di D1. Ini menyebabkan dual-write, data ganda, dan laporan yang
tidak konsisten. Keputusan wawancara: **Odoo adalah sumber kebenaran data
bisnis**, Worker/D1 hanya cache/proxy, dan offline hanya untuk baca.

## Keputusan

| Domain | Otoritatif | Cache/Client | Tulis | Catatan |
|---|---|---|---|---|
| Keuangan (jurnal, donasi, budget) | Odoo | D1 ringkasan baca | Worker → Odoo | Tidak ada tulis offline |
| Keanggotaan & peran | Odoo (`sarang.membership`) | D1 sesi/role | Worker → Odoo | Approval ratu/admin |
| Program/RAB | Odoo | D1 cache baca | Worker → Odoo | Target Fase C |
| Website (halaman, artikel, galeri) | D1 | — | Worker D1 → `ir.attachment` | Pengecualian konten |
| Proyek aktivitas publik | D1 (sementara) | — | Worker D1 | Target: pindah ke Odoo |
| Pustaka | D1 + sinkron | — | Worker D1 → Odoo | Dipertahankan |
| Teater | D1/Node | — | Worker/Node | Tidak kritikal |

Aturan:
1. Untuk domain Odoo-otoritatif, Worker **tidak boleh** menulis D1 lebih dulu.
   Baca boleh di-cache dengan TTL; tulis harus ke Odoo dan baru memperbarui cache.
2. `outbox` hanya dipakai untuk domain D1-otoritatif (website, pustaka, teater).
3. Offline hanya baca: tidak ada antrean tulis transaksi saat Odoo mati.
4. Setiap koleksi baru wajib mencantumkan domain otoritasnya di tabel ini.

## Konsekuensi

- Menghapus/ menonaktifkan tulis offline untuk keuangan & keanggotaan.
- `project_activity` dipindahkan bertahap ke Odoo; sampai saat itu ditandai
  sebagai pengecualian D1.
- Cache baca perlu strategi invalidasi (TTL + refresh manual).
- Menambah beban Odoo; perlu index dan pagination.

## Temuan review kode (2026-12-05)

1. `handleFreebuffRegister` sudah membuat `sarang.membership` pending, tetapi
   employee langsung `sarang_role_code='member'`. Sesuai keputusan: akses dasar
   langsung, kenaikan peran lewat approval.
2. `handleSarangMembershipItem` menulis `role_code` sebelum `action_approve`;
   ini benar karena `action_approve` memakai `rec.role_code` untuk mengubah
   peran employee.
3. `handleSarangMemberships` membatasi ratu/admin berdasarkan
   `hr.employee.user_id.login`. Untuk user Freebuff, login adalah email —
   pastikan email unik dan tidak berubah.
4. `colonyCodeForSession` mengembalikan `null` jika employee tidak ditemukan;
   ratu tanpa koloni ditolak 403, admin tanpa koloni melihat semua. Perlu
   keputusan apakah admin platform boleh melihat semua (saat ini ya).
5. `project_activity` menyimpan `analytic_account` dan `budget_reference`
   sebagai teks bebas, belum tervalidasi ke Odoo. Risiko salah input.
6. `website` create/update masih admin-only; ratu hanya mengelola konten
   (halaman/artikel/galeri/proyek). Ini sesuai keputusan “Ratu penuh di
   koloninya” untuk program, bukan pembuatan website.
7. Settings menyimpan `odoo.session` dan kredensial hash di D1; perlu
   pembatasan akses dan rotasi.
8. Belum ada rate limit pada endpoint auth/approval dan belum ada tes otomatis.

## Tindak lanjut Fase 0

- [x] Tulis ADR ini.
- [ ] Tambah record rules Odoo per koloni (Fase 1).
- [ ] Nonaktifkan tulis offline keuangan/keanggotaan (Fase 1).
- [ ] Pindahkan `project_activity` ke Odoo atau validasi analytic (Fase 2).
- [ ] Tambah tes minimal endpoint kritis (Fase 1).
