# Record Pengembangan — Kasir

- **Menu key**: `10-kasir`
- **Kategori**: Commerce
- **Status doc**: teruji sebagian
- **Deskripsi singkat**: Route kontak & detail order; smoke parsial (read-only OK, write kontak belum diuji).

## Ruang lingkup (scope)

Fokus pengembangan menu ini mengikuti `Docs/FOKUS-PER-MENU-SARANG.md` dan
`Docs/MENU-MATRIX.md`. Setiap perubahan harus terukur (endpoint, test, smoke, atau build).

## Status implementasi saat ini

- [ ] Implementasi dasar
- [ ] Integrasi API/data nyata
- [ ] Uji fungsional
- [ ] Uji role/permission
- [ ] Dokumentasi status akurat

## Checklist pengembangan

- [ ] Audit kode aktual vs doc.
- [ ] Perbaiki gap yang teridentifikasi.
- [ ] Tambah/verifikasi endpoint terkait.
- [ ] Tambah test (unit/widget/smoke) bila relevan.
- [ ] Verifikasi role & data access.
- [ ] Update status doc (Bergantung data/role / teruji sebagian / Statis/simulasi).

## Catatan progres

- Kasir screen sudah mendukung produk, keranjang, checkout, struk. Build/test lulus; write kontak belum diuji (tetap terbuka).

## Verifikasi

- Command yang dijalankan: node --check worker.js; node --test worker.test.js; flutter analyze; flutter test; flutter build web --release; theater npm run build; dev-server smoke
- Hasil: lulus (4 Flutter analyzer infos non-blocking; healthz db:false di dev tanpa D1 binding)
- Tanggal: 2026-12-03

## Risiko

- Data/role belum tersedia.
- Dokumentasi tertinggal dari kode aktual.
- Klaim berlebihan bila status belum sesuai.

## Referensi

- `Docs/MENU-MATRIX.md`
- `Docs/LAYAR-INDEX.md`
- `Docs/FOKUS-PER-MENU-SARANG.md`
