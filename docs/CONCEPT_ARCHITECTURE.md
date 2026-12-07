# Konsep & Arsitektur Sarang Semut (Edukasi)

## 1. Gambaran umum
Sarang Semut adalah platform organisasi koloni yang menyatukan:
- **Odoo** sebagai sumber kebenaran (koloni, peran, template, akuntansi).
- **Flutter Webapp** sebagai antarmuka tunggal untuk semua pengguna.
- **Freebuff Sites (Worker)** sebagai gateway, cache, sync, dan gate peran.
- **Canapena Website** sebagai tampilan publik crowdfunding.

## 2. Konsep koloni
- Koloni = `hr.department` + kode + membership + analytic account.
- Satu user dapat menjadi anggota beberapa koloni.
- Ratu mengelola koloninya; admin global.

## 3. Identitas peran
- Peran berasal dari grup Odoo, bukan hardcode.
- Worker memetakan grup → role webapp.
- Precedence: admin > ratu > domain role > member.

## 4. Template & project
- Template project = blueprint (task, milestone, RAB, analytic).
- Create project → analytic account baru + budget copy.
- Mission/aktivitas dapat dibuat dari baris budget.

## 5. Akuntansi
- Budget lines = rencana.
- Practical amount = realisasi dari analytic.
- Donasi = jurnal posted.
- Funding progress = computed dari jurnal.
- AR/AP/rekonsiliasi (roadmap).

## 6. Offline-first
- Read dari D1.
- Write → D1 + outbox.
- Sync push/pull saat online.
- Penanda dirty.

## 7. Potensi pengembangan
- Penjualan/POS + omset per agen.
- QR commerce.
- Stok virtual per koloni.
- Notifikasi real-time.
- Full accounting.

## 8. Untuk developer baru
- Pelajari modul Odoo: core → project → budget → api.
- Pelajari Worker routing dan sync.
- Pelajari Flutter screens dan LocalApi.
- Ikuti checklist fitur baru di ROADMAP.