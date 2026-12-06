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
| `sarang_donation` | GET + POST (manual) + verify/reject/post/reverse + public form | Selesai: donasi manual dapat dibuat dari client via gateway (draft, submit opsional), dengan alokasi proyek dan gate ratu/admin. |
| `sarang_products` | GET list/detail + POST/PUT | Selesai: produk dapat dibuat dan diubah dari client via gateway dengan gate steward/admin. |
| `sarang_pustaka` | Worker `/api/pustaka/*` + Flutter ada | Modul Odoo `sarang_pustaka` tidak terpasang di DB ini; endpoint model akan error. |
| `sarang_semut_*` legacy | Audit selesai | Diputuskan superseded oleh `sarang.*`; tidak diintegrasikan ke sarang_api; modul legacy tetap read-only/retired. |
| D1 mirror | Website, project_activity, pustaka, sarang_resource (pilot pull) | Pilot: resource pull mirror selesai; outbox push dan domain lain menyusul. |
| Offline | Read cache untuk sebagian fitur | Write offline belum didukung untuk domain Sarang. |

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