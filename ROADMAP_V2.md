# Roadmap V2 — Sarang Semut: Template, Accounting, Colony, Role Identity

Dokumen ini memposisikan **project template**, **akuntansi Sarang Semut (`sarang_budget`)**, **sistem koloni**, dan **identitas peran** sebagai satu konsep terintegrasi yang dapat diimplementasikan dengan **Odoo**, **Flutter Webapp**, dan **Freebuff Sites**.

## 1. Konsep inti

### 1.1 Sumber kebenaran
- **Odoo** = sumber kebenaran data bisnis (koloni, peran, template, proyek, budget, jurnal, donasi).
- **Worker Freebuff Sites** = gateway, cache/proxy, sync D1, gate peran, endpoint domain.
- **Flutter Webapp** = satu UI mobile/web untuk semua mini-app.
- **Canapena Website** = tampilan publik crowdfunding, membaca data dari Worker.

### 1.2 Entitas inti
- **Koloni** = `hr.department` + kode koloni + membership + analytic account koloni.
- **Identitas peran** = grup Odoo (`Sarang Semut: ...`) → role webapp via Worker.
- **Project template** = blueprint proyek (task, milestone, RAB, analytic template).
- **Project instance** = proyek nyata dari template, dengan analytic account sendiri dan budget copy.
- **Accounting** = `sarang_budget`: budget lines, donasi/crowdfunding, jurnal, funding progress.

## 2. Arsitektur modul Odoo

| Modul | Fungsi |
|---|---|
| `sarang_core` | koloni, membership, resource, identitas peran |
| `sarang_project` | template kerja, mission, project template Odoo |
| `sarang_budget` | accounting integral: budget (RAB), donasi/crowdfunding, jurnal, progress |
| `sarang_api` | gateway `/v1/*`, auth token, sync |
| `sarang_canapena` | website publik crowdfunding (tampilan) |
| `sarang_events` | event/audit |
| `sarang_theater` | teater/live |

Dependensi: `sarang_core` → `sarang_project`/`sarang_budget` → `sarang_api` → `sarang_canapena`.

## 3. Alur template → project → accounting

1. Ratu/admin memilih template project di webapp.
2. Worker memanggil Odoo `action_create_from_template`.
3. Odoo membuat project baru dengan analytic account baru.
4. Budget template disalin ke budget baru (`RAB — <nama project>`).
5. Project terdaftar sebagai `project_activity` (belum publish).
6. Mission/aktivitas dapat dibuat dari baris budget (assignable, kanban).
7. Donasi/crowdfunding masuk sebagai jurnal dan mengupdate `funding_raised`.

## 4. Koloni & peran

- Satu user dapat memiliki membership di beberapa koloni.
- Peran ditentukan oleh grup Odoo, bukan `role_code` membership.
- Kasir per koloni memiliki analytic segment/target pendapatan.
- Setiap koloni memiliki budget aggregate dari proyek/aktivitasnya.

## 5. Accounting integral

- Budget lines = rencana pengeluaran/pendapatan.
- Practical amount = realisasi dari analytic lines.
- Donation = jurnal posted pada akun pendapatan donasi dengan analytic distribution.
- Funding progress = computed dari jurnal, bukan input manual.
- Mission state = status pekerjaan baris budget.

## 6. Roadmap implementasi

### Fase A — Fondasi (selesai sebagian)
- Modul sarang_core, sarang_project, sarang_budget, sarang_api.
- Gateway + D1 mirror + offline read.
- Gate peran di Worker.

### Fase B — Template & Accounting (in progress)
- Project template picker di webapp.
- Isolasi RAB per project.
- Budget tab + kanban pada project.
- Donation/crowdfunding accounting terintegrasi.

### Fase C — Colony Finance & Role Revenue (next)
- Analytic segment per koloni/peran kasir.
- Target pendapatan per agen/kasir.
- Posting penjualan (kasir) ke jurnal (modul penjualan/POS baru).
- Notifikasi threshold (mis. 10 juta omset) via kanban/admin.

### Fase D — Product QR & Live Commerce (next)
- QR produk → URL pembelian publik.
- Integrasi pembelian dari TikTok live → order → jurnal.
- Stok virtual per koloni.

### Fase E — Hardening & Deploy
- Tests, record rules per koloni, backup, monitoring.
- Deploy preview → production Canapena.

## 7. Gap yang perlu diisi
- Modul penjualan/POS belum ada.
- Notifikasi threshold belum ada.
- Record rules Odoo per koloni belum lengkap.
- QR→purchase flow belum end-to-end.
- Offline write untuk transaksi belum didukung (read-only offline).