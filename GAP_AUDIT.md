# Gap Audit — Sarang Semut Odoo vs Sarang Webapp

Tanggal audit: 2026-12-06.

## Ringkasan

- Odoo `sarang_api` sudah menyediakan endpoint untuk `workers/me`, `colony`, `resources`, `missions`, `events`, `theaters`, `qr`, `products`, `donations`, `project-templates`, dan `memberships` (via model langsung di Worker).
- Worker sudah memiliki gateway `/api/sarang/*` plus handler khusus untuk `project-templates`, `memberships`, dan `donations`.
- Flutter sudah memiliki layar dedicated untuk colony, resources, missions, events, theaters, QR, products, donations, dan membership.
- Gap utama: beberapa endpoint masih read-only, `resources` belum punya CRUD, `events` hanya audit, `colony` read/update, `products` hanya baca, `memberships` dan `pustaka` belum punya mirror D1, dan modul legacy `sarang_semut_*` belum dipetakan ke `sarang_api`.

## Gap per modul / fitur

| Area | Status saat ini | Gap |
|---|---|---|
| `sarang_core` / colony | `GET/PUT /v1/colony` | Selesai: update koloni (nama, kode, status, host, analitik) via gateway dan Flutter. |
| `sarang_core` / resource | `GET /v1/resources`; kini juga `POST/GET/PUT/DELETE` | Gap ditutup pada fase ini. |
| `sarang_core` / membership | Worker direct model, Flutter approval UI | Belum ada mirror D1/outbox; update status hanya proxy langsung. |
| `sarang_project` / missions | GET/POST/PUT/DELETE + transition/confirmation/evidence | Selesai: metadata misi dapat diubah dan misi dapat dibatalkan/arsipkan. |
| `sarang_project` / templates | GET + create | Belum ada update template, RAB, task, milestone via API. |
| `sarang_events` | GET + POST (manual) audit event | Selesai: event manual dapat dibuat dari client via gateway dengan gate steward/admin dan validasi tipe event. |
| `sarang_theater` | GET/POST/PUT/DELETE/live/session/ack/scenes | Selesai: metadata teater dapat diubah dan teater dapat diarsipkan. Sesi lanjut tetap gap. |
| `sarang_donation` | GET + POST (manual) + verify/reject/post/reverse + public form + summary/reconcile | Selesai: donasi manual dapat dibuat dari client via gateway (draft, submit opsional), dengan alokasi proyek dan gate ratu/admin. Summary/reconcile kini memakai data authoritative Odoo (donasi verified/posted + jurnal posted + funding_raised dari analytic account). |
| `sarang_products` | GET list/detail + POST/PUT | Selesai: produk dapat dibuat dan diubah dari client via gateway dengan gate steward/admin. |
| `sarang_pustaka` | Worker `/api/pustaka/*` + Flutter ada | Modul Odoo `sarang_pustaka` tidak terpasang di DB ini; endpoint model akan error. |
| `sarang_semut_*` legacy | Audit selesai | Diputuskan superseded oleh `sarang.*`; tidak diintegrasikan ke sarang_api; modul legacy tetap read-only/retired. |
| D1 mirror | Website, project_activity, pustaka, sarang_resource (pilot pull), sync_conflicts | Pilot: resource pull mirror selesai; outbox push dan domain lain menyusul; conflict snapshot tersimpan di sync_conflicts. |
| Offline | Read cache + transactional write + conflict resolution (A.0) | Write offline didukung generik via records/outbox; konflik optimistik (expected_version vs version) menghasilkan 409; endpoint /api/conflicts (GET/POST) untuk resolusi local/remote; UI Flutter SyncConflictsScreen tersedia. Domain Sarang khusus masih read-only proxy. |

## A.1 — Koloni-scoped security & audit (2026-12-06)

- A.2: endpoint financial-trail per project ditambahkan di Odoo (`/v1/financial-trail/:project_id`) dan diproxy Worker (`/api/sarang/financial-trail/:project_id`); funding progress dari jurnal.
- Odoo: record rules per koloni ditambahkan untuk `sarang.membership`, `sarang.resource`, `sarang.mission`, `sarang.confirmation`, `sarang.donation`, `project.project` (sarang_department_id), `sarang.event`, `sarang.outbox`; admin mendapat rule permisif. Helper `res.users.sarang_department_ids()` ditambahkan.
- Worker: sesi wajib pada `/api/sarang/*` dan `/api/conflicts`; endpoint `/api/audit` (read-only) ditambahkan; tabel D1 `audit_events` (cache) ditambahkan.
- Audit events: append-only `sarang.event` sudah mencakup donasi dan misi; money movement (submit/verify/reject/post/reverse/cancel) dan transisi misi sudah memanggil `_emit`.

## Prioritas

1. Resource CRUD — selesai pada fase ini.
2. Colony management read/update — selesai pada fase ini.
3. Mission metadata update + delete/archive — selesai pada fase ini.
4. Theater management update/delete — selesai pada fase ini.
5. Pustaka module installation/verification.
6. Legacy `sarang_semut_*` audit/retirement decision � selesai: superseded by `sarang.*`, tidak diintegrasikan.
7. D1 mirror + outbox untuk domain Sarang � pilot resource pull selesai; push/outbox dan domain lain menyusul.

## Fase ini

- Menambah endpoint Odoo resource `POST/GET/PUT/DELETE`.
- Memperbarui screen Flutter `SarangResourcesScreen` agar dapat tambah, ubah, hapus sumber daya.
- Menjaga gate peran ratu/admin di Odoo dan Worker (generic proxy meneruskan method/body).
- Memperbarui response GET resource dengan `odoo_id`.
PY
echo done
## D.1 (2026-12-06)
- Odoo endpoint `/v1/analytics` added: cash flow, burn rate, funding progress, mission completion, budget variance per colony + aggregate + reconciliation.
- Worker proxy `/api/sarang/analytics` via generic proxy.
- Flutter `SarangAnalyticsScreen` added and wired to Koloni hub tab "Analitik".

## D.2 (2026-12-06)
- Idempotency-Key wajib pada mutasi /v1 (wrapper sarang_route) + replay/conflict handling.
- Worker auto-generates/forwards Idempotency-Key untuk semua mutasi.
- Flutter LocalApi mengirim Idempotency-Key untuk non-GET.
- Test sarang_d2 (1 test, 0 failed, 0 errors).

## D.3 (2026-12-06)
- Odoo `/v1/diagnostics` (health, reconciliation, duplicates, mission states, observability) + `/v1/diagnostics/repair` (cleanup idempotency/rate-limit).
- Worker proxy via generic `/api/sarang/diagnostics` + `/api/sarang/diagnostics/repair`.
- Flutter LocalApi methods `sarangDiagnostics`/`sarangDiagnosticsRepair`.
- Tests sarang_d3 (2 tests, 0 failed, 0 errors).

## D.4 (2026-12-06)
- Tests: donation posting, budget mission creation, role restriction (sarang_d4: 3 tests, 0 failed, 0 errors).
- Offline sync conflict already covered by Flutter two_device_conflict_test (34 tests pass).
- a11y: existing tooltips/labels retained; no new errors.

## Go-live (2026-12-06)
- Preview deployed: https://sarang-semut-webapp-p35x0b-preview.freebuff.site (healthz ok, login ok, Odoo connected).
- Production deployed: https://sarang-semut-webapp-p35x0b.freebuff.site (published=true, healthz ok, login ok, /api/state ok).
- Custom domain `sarang.lokal.or.id` live via Cloudflare Worker `sarang-webapp-proxy` (proxy ke production Freebuff Sites); DNS TXT verifikasi ditambahkan.
