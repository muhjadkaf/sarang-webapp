# Rencana Pengembangan Khusus — Sarang Web App

Dokumen ini adalah rencana eksekusi untuk pengembangan Sarang Web App, berdasarkan
`Docs/MENU-MATRIX.md`, `Docs/LAYAR-INDEX.md`, `Docs/PERENCANAAN-WEBAPP-SARANG.md`,
dan vertical slice theater/live yang sudah dibangun.

## 0. Tujuan utama

1. Menjadikan Sarang sebagai **platform koloni/niaga** yang terintegrasi, bukan kumpulan fitur terpisah.
2. Menjadikan **live selling parfum via teater 3D** sebagai kanal niaga yang nyata, bukan simulasi permanen.
3. Menjaga **kontrol data, role, template/SOP, dan audit** pada setiap mutasi.
4. Menjadikan **D1 + Odoo** sebagai satu sumber kebenaran dengan sinkron yang dapat dipercaya.

## 1. Prinsip eksekusi

- Setiap perubahan harus **terukur** (endpoint, test, smoke, atau build).
- Tidak mengklaim fitur nyata jika masih simulasi.
- Tidak menambah fitur di luar rencana tanpa kebutuhan.
- Setiap fase harus memiliki **acceptance criteria** yang jelas.
- Preview/deploy bukan bukti production-ready tanpa verifikasi auth/data.

## 2. Fase 0 — Baseline & paritas

### Tujuan
Memastikan baseline yang ada stabil sebelum menambah fitur.

### Task
- [ ] Audit `PARITY.md` terhadap kode aktual.
- [ ] Sinkronkan angka route/API dengan root saat ini.
- [ ] Dokumentasikan status endpoint theater/live.
- [ ] Perbaiki 4 info `use_build_context_synchronously` jika diperlukan.
- [ ] Pastikan `flutter analyze`, `flutter test`, `flutter build web --release`, `node --check worker.js`, `node --test worker.test.js` lulus.

### Acceptance criteria
- Semua command baseline lulus.
- `healthz` production mengembalikan `db:true`.
- `PARITY.md` tidak menyebut angka historis sebagai angka root.

## 3. Fase 1 — Theater live core (persisted)

### Tujuan
Memantapkan vertical slice theater live yang sudah ada.

### Task
- [ ] Pastikan schema D1 untuk theater session/control state stabil.
- [ ] Tambah test untuk `create/current/update/end/product-push/control-state`.
- [ ] Pastikan Live Console dan Theater Stage polling 3 detik tetap sinkron.
- [ ] Tambah error handling jika session berakhir saat polling.
- [ ] Tambah status host yang jelas (`offline`, `live`, `paused`, `ended`).

### Acceptance criteria
- Create session → current session → push product → agregat gift/diamond → end session lulus.
- Live Console dan Theater Stage menampilkan session, produk, gift, diamond, dan host status yang sama.
- Tidak ada state in-memory yang hilang saat Worker restart.

## 4. Fase 2 — Editor teater server-backed

### Tujuan
Membuat perubahan editor teater persist lintas device/browser.

### Task
- [ ] Pastikan `syncToServer()` menyimpan `editorLayout` dan `editorOverrides` ke control state.
- [ ] Tambah load awal dari server ke editor.
- [ ] Tambah indikator "loaded from server" / "saved locally" bila perlu.
- [ ] Tambah fallback ke `localStorage` jika server tidak tersedia.
- [ ] Tambah test manual: edit di device A, buka device B, state sama.

### Acceptance criteria
- Perubahan editor di device A muncul di device B setelah reload.
- Jika server gagal, editor tetap berfungsi dari `localStorage`.
- Tidak ada duplikasi objek saat load dari server.

## 5. Fase 3 — Live sales analytics

### Tujuan
Membuat live selling dapat diukur.

### Task
- [ ] Tambah endpoint agregasi sesi live (jumlah gift, diamond, product push, durasi).
- [ ] Tambah tampilan ringkasan di Live Console.
- [ ] Tambah filter per sesi dan per produk.
- [ ] Tambah ekspor data sederhana (JSON/CSV) bila diperlukan.
- [ ] Tambah test untuk agregasi.

### Acceptance criteria
- Host dapat melihat total gift/diamond/product push per sesi.
- Data analytics berasal dari D1, bukan state UI lokal.
- Tidak ada klaim konversi tanpa data yang jelas.

## 6. Fase 4 — Integrasi commerce nyata

### Tujuan
Menghubungkan live selling dengan katalog/toko nyata.

### Task
- [ ] Pastikan product push menggunakan produk dari katalog nyata.
- [ ] Tambah validasi produk aktif/stok sebelum push.
- [ ] Tambah pencatatan produk yang di-push ke sesi.
- [ ] Tambah tautan dari live console ke halaman produk/kasir bila relevan.
- [ ] Pastikan Odoo sync mencatat transaksi terkait live.

### Acceptance criteria
- Produk yang di-push berasal dari katalog D1/Odoo.
- Push produk yang tidak valid ditolak dengan pesan jelas.
- Jejak produk live tersimpan untuk audit.

## 7. Fase 5 — TikTok adapter nyata (jika kredensial tersedia)

### Tujuan
Mengganti simulasi dengan ingestion nyata di belakang adapter.

### Task
- [ ] Definisikan interface adapter TikTok (connect, disconnect, events).
- [ ] Simpan kredensial hanya di environment/secret, bukan chat/kode.
- [ ] Implementasi normalisasi event chat/gift ke model internal.
- [ ] Tambah fallback simulasi jika adapter gagal.
- [ ] Tambah status koneksi TikTok di Live Console.
- [ ] Tambah test adapter dengan mock event.

### Acceptance criteria
- Adapter nyata dapat diaktifkan tanpa mengubah UI.
- Jika kredensial tidak ada, simulasi tetap berjalan.
- Event TikTok yang masuk terekam di D1/live events.

## 8. Fase 6 — Odoo sync reconciliation

### Tujuan
Membuat sinkron D1 ↔ Odoo dapat dipercaya.

### Task
- [ ] Tambah retry/backoff untuk outbox.
- [ ] Tambah status sync per record (`pending`, `blocked`, `failed`).
- [ ] Tambah deteksi konflik (write_date / version).
- [ ] Tambah endpoint/status sync yang dapat dibaca UI.
- [ ] Tambah test untuk retry dan conflict.

### Acceptance criteria
- Outbox yang gagal tidak hilang tanpa jejak.
- Konflik ditandai, bukan ditimpa diam-diam.
- UI dapat menampilkan status sync terakhir.

## 9. Fase 7 — Multi-host & permission

### Tujuan
Mendukung host/co-host dengan kontrol yang aman.

### Task
- [ ] Definisikan role host/co-host/viewer.
- [ ] Tambah ownership sesi live.
- [ ] Tambah permission untuk push produk, kontrol scene, dan end session.
- [ ] Tambah audit event untuk aksi host.
- [ ] Tambah test permission.

### Acceptance criteria
- Co-host hanya dapat melakukan aksi yang diizinkan.
- Aksi tidak sah ditolak `403`.
- Audit trail mencatat siapa melakukan apa.

## 10. Fase 8 — Production readiness

### Tujuan
Membuat app siap dipakai publik.

### Task
- [ ] Konfigurasi custom domain `sarang.lokal.or.id`.
- [ ] Verifikasi callback auth pada origin production.
- [ ] Uji sign-in/sign-out penuh pada origin production.
- [ ] Uji dua akun dan isolasi data.
- [ ] Uji foreign-origin mutation → `403`.
- [ ] Bersihkan Flutter analyze infos yang tersisa.

### Acceptance criteria
- Login/callback/session/sign-out lolos di origin production.
- Data antar akun terisolasi.
- Tidak ada klaim production-ready tanpa verifikasi.

## 11. Fase 9 — Automated verification

### Tujuan
Mengurangi verifikasi manual.

### Task
- [ ] Tambah script smoke theater live (`create/current/update/end/product-push`).
- [ ] Tambah test Worker untuk control state dan gift queue.
- [ ] Tambah test Flutter parsing untuk endpoint baru.
- [ ] Tambah CI lokal minimal (command list).
- [ ] Dokumentasikan cara menjalankan semua check.

### Acceptance criteria
- Smoke theater live dapat dijalankan ulang dengan satu command.
- Gagal pada salah satu step terlihat jelas.
- Dokumentasi check up-to-date.

## 12. Prioritas (ranked by value)

1. Persisted theater live core (Fase 1)
2. Editor server-backed (Fase 2)
3. Live sales analytics (Fase 3)
4. Integrasi commerce nyata (Fase 4)
5. TikTok adapter nyata (Fase 5)
6. Odoo sync reconciliation (Fase 6)
7. Multi-host permission (Fase 7)
8. Production readiness (Fase 8)
9. Automated verification (Fase 9)

## 13. Risiko & mitigasi

- **Kredensial TikTok tidak tersedia** → gunakan adapter interface + simulasi fallback.
- **Odoo tidak tersedia** → mode luring + outbox + status sync.
- **State editor hilang** → server-backed persistence + localStorage fallback.
- **Data lintas koloni bocor** → deny-by-default + grant + audit.
- **Klaim berlebihan** → dokumentasikan status `Statis/simulasi` secara jujur.

## 14. Definisi selesai (mission-level)

Mission dianggap selesai bila:
- Teater 3D live dapat dijalankan dengan sesi persist.
- Editor dapat mengubah tampilan live dan perubahan persist.
- Live Console membantu host memantau sesi, produk, gift, diamond.
- Commerce terhubung ke katalog nyata.
- TikTok nyata aktif jika kredensial tersedia, atau simulasi dijelaskan jujur.
- Semua check baseline lulus.
- Dokumentasi status akurat.