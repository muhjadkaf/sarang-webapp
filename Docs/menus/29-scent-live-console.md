# Record Pengembangan — Scent Live Console

- **Menu key**: `29-scent-live-console`
- **Kategori**: Curation
- **Status doc**: Statis/simulasi
- **Deskripsi singkat**: Teater 3D, editor, live console, LOKAL/ALKAF; lihat RENCANA-LIVE-CONSOLE.md.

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

- LC-2 editor server-backed load ditambahkan di theater/src/theater-editor.js (loadFromServer + fallback localStorage). Theater build lulus. Flutter build web lulus (wasm warning dart:html tetap).
- LiveConsoleScreen: host info, start session, orders monitoring, context safety. Flutter analyze/test/build lulus.
- Metrik live card (gift/diamond/antrian/event/struk) + alert backend offline.
- Host auth gating di LiveConsoleScreen (login required).
- Worker host auth gating untuk /api/theater/sessions* (401 jika token tidak valid).
- Added worker test for host auth session validation (valid/expired/missing).
- Verified production D1 session lifecycle and control-state persistence with signed-in host token.
- Deployed updated worker to production; verified unauthenticated theater session request returns 401.
- Richer event/order payloads (ts, item count) + host alerts.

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
