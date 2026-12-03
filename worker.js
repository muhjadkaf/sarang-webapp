/**
 * Sarang Semut Webapp — Worker Freebuff Sites.
 *
 * Tugas:
 *  1. Menyajikan build Flutter web (`build/web`) sebagai aset statis.
 *  2. Menyimpan cermin data aplikasi di D1 (`env.DB`) supaya webapp tetap
 *     hidup dan bisa dipakai saat server Odoo (komputer pemilik) mati.
 *  3. Menyinkronkan cermin itu ke Odoo lewat JSON-RPC `/web/dataset/call_kw`
 *     dari sisi server (tanpa CORS) memakai lampiran `ir.attachment`
 *     (`sarang/<koleksi>/<uuid>.json`), jadi database Odoo yang masih kosong
 *     (modul bawaan saja) tidak butuh addon khusus.
 *  4. Meneruskan `/v1`, `/web`, `/scentmod`, `/scent`, `/alkaff`, `/websocket`,
 *     `/.well-known` ke backend lama bila perlu (cookie Odoo dirapikan).
 *
 * Konfigurasi Odoo disimpan di tabel `settings` dan bisa diubah dari layar
 * Akun aplikasi. URL gagal dihubungi tidak pernah menghapus data lokal.
 */
const DEFAULT_ODOO_URL = 'https://namlah.lokal.or.id';
const SYNC_ATTACHMENT_PREFIX = 'sarang/';
const SYNC_WATERMARK_START = '1970-01-01 00:00:00';
const SESSION_TTL_MS = 1000 * 60 * 60 * 24 * 30;
const MAX_PAYLOAD_BYTES = 48 * 1024;

const PROXY_PATHS = ['/v1', '/api/legacy', '/web', '/scentmod', '/scent', '/alkaff', '/websocket', '/.well-known'];

/** Katalog menu — sama dengan menu Beranda Namlah (label, kategori, peran). */
const MENUS = [
  { key: 'katalog', label: 'Katalog Koloni', subtitle: 'Produk & jasa', category: 'Niaga', icon: 'storefront', roles: [], dedicated: '' },
  { key: 'jastip', label: 'Katalog Jastip', subtitle: 'Produk toko luar via jastip', category: 'Niaga', icon: 'shopping_bag', roles: [], dedicated: '' },
  { key: 'komunitas', label: 'Komunitas', subtitle: 'Kabar, Forum & Chat', category: 'Komunitas', icon: 'groups', roles: [], dedicated: '' },
  { key: 'aktivitas', label: 'Aktivitas', subtitle: 'Kanban tugas & template SOP', category: 'Koloni', icon: 'view_kanban', roles: [], dedicated: 'aktivitas' },
  { key: 'peta', label: 'Peta Koloni', subtitle: 'Lihat wilayah & rute', category: 'Koloni', icon: 'map', roles: [], dedicated: 'peta' },
  { key: 'validasi', label: 'Validasi Produk', subtitle: 'Antrean submission', category: 'Kurasi', icon: 'fact_check', roles: ['ratu', 'admin'], dedicated: '' },
  { key: 'misi', label: 'Misi Namlah', subtitle: 'Penugasan berbasis role', category: 'Koloni', icon: 'flag', roles: [], dedicated: '' },
  { key: 'kurasi', label: 'Kurasi Katalog', subtitle: 'Pindah produk antar katalog', category: 'Kurasi', icon: 'swap_horiz', roles: ['ratu', 'admin'], dedicated: '' },
  { key: 'kasir', label: 'Kasir', subtitle: 'Jualan agen & koloni', category: 'Niaga', icon: 'point_of_sale', roles: [], dedicated: 'kasir' },
  { key: 'paket', label: 'Paket', subtitle: 'Antaran kurir koloni', category: 'Niaga', icon: 'local_shipping', roles: [], dedicated: '' },
  { key: 'survey', label: 'Survey', subtitle: 'Survey produk UMKM', category: 'Komunitas', icon: 'assignment', roles: ['surveyor'], dedicated: '' },
  { key: 'toko', label: 'Toko', subtitle: 'UMKM koloni · daftar & kelola', category: 'Niaga', icon: 'storefront', roles: ['ratu', 'admin'], dedicated: '' },
  { key: 'transportasi', label: 'Transportasi', subtitle: 'Angkot & DAMRI Jember', category: 'Niaga', icon: 'directions_bus', roles: [], dedicated: '' },
  { key: 'ojek', label: 'Ojek', subtitle: 'Ojek koloni di peta', category: 'Niaga', icon: 'two_wheeler', roles: [], dedicated: '' },
  { key: 'peta_trip', label: 'Peta Trip', subtitle: 'Posisi task & driver realtime', category: 'Niaga', icon: 'route', roles: [], dedicated: '' },
  { key: 'ewallet', label: 'E-Wallet', subtitle: 'Saldo & top-up', category: 'Niaga', icon: 'account_balance_wallet', roles: [], dedicated: '' },
  { key: 'barang_bekas', label: 'Barang Bekas', subtitle: 'Jual / gratis barang bekas', category: 'Niaga', icon: 'recycling', roles: [], dedicated: '' },
  { key: 'tiket_kereta', label: 'Tiket Kereta', subtitle: 'Rute & estimasi harga', category: 'Niaga', icon: 'confirmation_number', roles: [], dedicated: '' },
  { key: 'wa_log', label: 'Log WhatsApp', subtitle: 'Riwayat WA', category: 'Kurasi', icon: 'chat', roles: ['ratu', 'admin'], dedicated: '' },
  { key: 'authenticator', label: 'Authenticator', subtitle: 'Kunci 2FA akun Ratu/Admin', category: 'Kurasi', icon: 'enhanced_encryption', roles: ['ratu', 'admin'], dedicated: '' },
  { key: 'jejaring', label: 'Jejaring Koloni', subtitle: 'Aliansi antar koloni', category: 'Koloni', icon: 'hub', roles: ['ratu', 'admin'], dedicated: '' },
  { key: 'koloni', label: 'Koloni', subtitle: 'Kelola semua koloni & anggota', category: 'Koloni', icon: 'hive', roles: ['admin'], dedicated: '' },
  { key: 'pindai_qr', label: 'Pindai QR', subtitle: 'Pindai & cek QR Namlah', category: 'Koloni', icon: 'qr_code_scanner', roles: [], dedicated: '' },
  { key: 'qr', label: 'QR Namlah', subtitle: 'Stiker & export QR', category: 'Koloni', icon: 'qr_code_2', roles: ['admin'], dedicated: '' },
  { key: 'tracing', label: 'Tracing Namlah', subtitle: 'Serial produk & kepemilikan', category: 'Koloni', icon: 'qr_code_scanner', roles: [], dedicated: '' },
  { key: 'membership', label: 'Membership', subtitle: 'Semut terdaftar', category: 'Koloni', icon: 'group_add', roles: [], dedicated: '' },
  { key: 'pustaka', label: 'Pustaka', subtitle: 'Katalog ebook & progres baca', category: 'Komunitas', icon: 'menu_book', roles: [], dedicated: '' },
  { key: 'cctv', label: 'CCTV Kios', subtitle: 'Pantau kamera kios koloni', category: 'Koloni', icon: 'videocam', roles: ['ratu', 'admin'], dedicated: '' },
  { key: 'live_console', label: 'Live Console', subtitle: 'Kontrol theater LOKAL & ALKAFF', category: 'Kurasi', icon: 'movie_filter', roles: [], dedicated: '' },
  { key: 'theater_editor', label: 'Theater Editor', subtitle: 'Editor Scentmod / Theater (admin)', category: 'Kurasi', icon: 'view_in_ar', roles: ['admin'], dedicated: '' },
  { key: 'akun', label: 'Akun Saya', subtitle: 'Profil & pengaturan', category: 'Akun', icon: 'person', roles: [], dedicated: 'akun' },
];

const COLLECTIONS = new Set([...MENUS.map((menu) => menu.key), 'produk']);

/** Data awal realistis untuk seluruh menu. Dipakai saat cermin D1 masih kosong. */
function seedEntry(name, description, status, amount, place, extra = {}) {
  return { name, description, status, amount, place, updated: '2026-12-01T09:00:00+07:00', ...extra };
}

const SEED_RECORDS = {
  produk: [
    seedEntry('Marbella EDP 50 ml', 'Eau de parfum floral woody, batch MB-2411, stok 24 botol.', 'selesai', 185000, 'Gudang Sarang, Jember', { sku: 'MB-50', category: 'Parfum', stock: 24 }),
    seedEntry('Alkhat Baccarat 30 ml', 'Aroma manis amber, best seller kanal live, stok 18 botol.', 'selesai', 145000, 'Gudang Sarang, Jember', { sku: 'AK-30', category: 'Parfum', stock: 18 }),
    seedEntry('Scentmod Oud Expo 60 ml', 'Oud eksklusif untuk segmen premium, stok 9 botol.', 'selesai', 320000, 'Gudang Sarang, Jember', { sku: 'SM-60', category: 'Parfum', stock: 9 }),
    seedEntry('Marbella Body Mist 100 ml', 'Body mist segar untuk harian, stok 36 botol.', 'selesai', 65000, 'Gudang Sarang, Jember', { sku: 'MB-BM100', category: 'Body Care', stock: 36 }),
    seedEntry('Alkhat White Musk 50 ml', 'Musk lembut tahan lama, stok 21 botol.', 'selesai', 175000, 'Gudang Sarang, Jember', { sku: 'AK-WM50', category: 'Parfum', stock: 21 }),
    seedEntry('Scentmod Fresh Citrus 30 ml', 'Citrus ringan untuk siang hari, stok 27 botol.', 'selesai', 95000, 'Gudang Sarang, Jember', { sku: 'SM-FC30', category: 'Parfum', stock: 27 }),
    seedEntry('Parfum Roll On Melati 10 ml', 'Roll on praktis, cocok untuk reseller, stok 48 pcs.', 'selesai', 25000, 'Gudang Sarang, Jember', { sku: 'MB-RO10', category: 'Parfum', stock: 48 }),
    seedEntry('Gift Box Parfum Duo', 'Paket hadiah dua botol 30 ml dengan kartu ucapan.', 'selesai', 225000, 'Gudang Sarang, Jember', { sku: 'GB-DUO', category: 'Paket', stock: 12 }),
  ],
  katalog: [
    seedEntry('Katalog Parfum Signature', '12 SKU parfum lokal unggulan, harga mulai Rp65.000.', 'selesai', 780000, 'Gudang Sarang, Jember', { category: 'Parfum' }),
    seedEntry('Katalog Bahan & Botol', 'Botol kaca, tutup, stiker, dan kemasan untuk produksi koloni.', 'selesai', 1250000, 'Gudang Sarang, Jember', { category: 'Bahan' }),
    seedEntry('Katalog Jastip Jepang', 'Parfum niche Jepang pilihan, pemesanan per batch.', 'proses', 2400000, 'Osaka → Jember', { category: 'Jastip' }),
  ],
  jastip: [
    seedEntry('Jastip Tokyo Desember 2026', 'Pemesanan parfum niche Jepang, tutup 18 Desember 2026.', 'proses', 250000, 'Osaka → Jember', { category: 'Jastip' }),
    seedEntry('Jastip Singapore Akhir Tahun', 'Batch terbatas aroma oud dan amber, estimasi tiba 28 Desember.', 'baru', 180000, 'Singapore → Jember', { category: 'Jastip' }),
    seedEntry('Jastip Bangkok Januari 2027', 'Pre-order body mist dan gift set, DP Rp50.000 per paket.', 'baru', 95000, 'Bangkok → Jember', { category: 'Jastip' }),
  ],
  komunitas: [
    seedEntry('Forum Pecinta Parfum Jember', '1.240 anggota, diskusi aroma dan review produk setiap Jumat.', 'selesai', 0, 'Jember'),
    seedEntry('Kabar Panen Kopi Argopuro', 'Informasi panen dan harga kopi untuk anggota koloni.', 'selesai', 0, 'Argopuro, Jember'),
    seedEntry('Grup Reseller Sarang', 'Koordinasi stok, harga reseller, dan jadwal live.', 'proses', 0, 'WhatsApp Group'),
  ],
  aktivitas: [
    seedEntry('Susun script live parfum 12.12', 'Script pembuka, demo botol, dan penawaran bundling.', 'proses', 0, 'Studio Sarang'),
    seedEntry('Restock botol 30 ml', 'Pesan 500 botol kaca dari supplier Surabaya.', 'draf', 4500000, 'Gudang Sarang'),
    seedEntry('Foto produk Marbella EDP', 'Foto katalog dan konten feed untuk 8 SKU.', 'selesai', 0, 'Studio Sarang'),
    seedEntry('Rekonsiliasi kasir November', 'Cocokkan struk kasir dengan mutasi e-wallet.', 'selesai', 0, 'Kios Tegal Besar'),
    seedEntry('Cek kualitas batch MB-2411', 'Uji aroma, kebocoran, dan masa simpan.', 'proses', 0, 'Lab Sarang'),
  ],
  peta: [
    seedEntry('Gudang Sarang', 'Stok parfum, botol, dan kemasan.', 'selesai', 0, 'Jl. Kalimantan 12, Jember', { lat: -8.1721, lng: 113.7 }),
    seedEntry('Kios Sarang Tegal Besar', 'Toko utama dan titik ambil pesanan.', 'selesai', 0, 'Tegal Besar, Jember', { lat: -8.1845, lng: 113.721 }),
    seedEntry('Rumah Produksi Botol', 'Pencampuran dan pengemasan batch kecil.', 'selesai', 0, 'Kaliwates, Jember', { lat: -8.165, lng: 113.69 }),
    seedEntry('Titik Ojek Koloni', 'Pangkalan ojek untuk antar paket dalam kota.', 'proses', 0, 'Jl. Gajah Mada, Jember', { lat: -8.17, lng: 113.71 }),
  ],
  validasi: [
    seedEntry('Marbella EDP batch MB-2411', 'Menunggu uji aroma dan kebocoran kemasan.', 'proses', 0, 'Lab Sarang'),
    seedEntry('Alkhat Baccarat restock', 'Verifikasi sertifikat bahan dan tanggal produksi.', 'baru', 0, 'Gudang Sarang'),
    seedEntry('Scentmod Oud Expo', 'Lulus validasi, siap masuk katalog premium.', 'selesai', 0, 'Lab Sarang'),
  ],
  misi: [
    seedEntry('Target live 12.12', '30 pesanan dari teater live selama periode campaign.', 'proses', 4500000, 'TikTok LIVE'),
    seedEntry('Jastip Tokyo', 'Kumpulkan 20 pemesan sebelum 18 Desember.', 'proses', 250000, 'Osaka → Jember'),
    seedEntry('Audit stok gudang', 'Hitung fisik 8 SKU parfum dan 3 jenis botol.', 'selesai', 0, 'Gudang Sarang'),
  ],
  kurasi: [
    seedEntry('Pindahkan 8 SKU ke Katalog Signature', 'Kurasi produk terlaris ke katalog utama.', 'selesai', 0, 'Katalog Koloni'),
    seedEntry('Kurasi katalog jastip', 'Pilih 12 SKU Jepang yang paling diminati.', 'proses', 0, 'Katalog Jastip'),
    seedEntry('Arsipkan 3 SKU lama', 'SKU kemasan lama dipindahkan ke arsip.', 'baru', 0, 'Gudang Sarang'),
  ],
  kasir: [
    seedEntry('Struk #SR-1201', 'Marbella EDP x2, Body Mist x1. Pembayaran QRIS.', 'selesai', 435000, 'Kios Tegal Besar', { items: [{ product: 'Marbella EDP 50 ml', quantity: 2, price: 185000 }, { product: 'Marbella Body Mist 100 ml', quantity: 1, price: 65000 }] }),
    seedEntry('Struk #SR-1202', 'Alkhat Baccarat x1, Roll On x3. Pembayaran tunai.', 'selesai', 220000, 'Kios Tegal Besar', { items: [{ product: 'Alkhat Baccarat 30 ml', quantity: 1, price: 145000 }, { product: 'Parfum Roll On Melati 10 ml', quantity: 3, price: 25000 }] }),
    seedEntry('Struk #SR-1203', 'Gift Box Duo x2 untuk hadiah kantor.', 'selesai', 450000, 'Kios Tegal Besar', { items: [{ product: 'Gift Box Parfum Duo', quantity: 2, price: 225000 }] }),
    seedEntry('Struk #SR-1204', 'Scentmod Oud Expo x1, pesanan reseller Malang.', 'proses', 320000, 'Kios Tegal Besar', { items: [{ product: 'Scentmod Oud Expo 60 ml', quantity: 1, price: 320000 }] }),
  ],
  paket: [
    seedEntry('Antaran #PK-881', '3 paket parfum ke Malang, kurir koloni.', 'proses', 38000, 'Jember → Malang'),
    seedEntry('Antaran #PK-882', '5 paket ke Surabaya, sudah diterima.', 'selesai', 62000, 'Jember → Surabaya'),
    seedEntry('Antaran #PK-883', '2 paket jastip ke Bondowoso.', 'baru', 24000, 'Jember → Bondowoso'),
  ],
  survey: [
    seedEntry('Survey aroma Marbella EDP', '87 responden, skor kepuasan 4,6 dari 5.', 'selesai', 0, 'Jember'),
    seedEntry('Survey harga Alkhat Baccarat', 'Bandingkan harga dengan lima toko sejenis.', 'proses', 0, 'Jember'),
    seedEntry('Survey kemasan gift box', 'Kuesioner ke 40 pelanggan repeat order.', 'baru', 0, 'Jember'),
  ],
  toko: [
    seedEntry('Sarang Parfum Jember', 'Toko utama, rating 4,9 dari 312 ulasan.', 'selesai', 0, 'Jl. Kalimantan 12, Jember'),
    seedEntry('Sarang Parfum Tegal Besar', 'Cabang kedua, fokus reseller dan grosir.', 'selesai', 0, 'Tegal Besar, Jember'),
    seedEntry('Sarang Parfum Online', 'Etalase TikTok Shop dan marketplace.', 'proses', 0, 'Online'),
  ],
  transportasi: [
    seedEntry('Angkot Jalur 1 Jember Kota', 'Terminal Tawangalun → Kaliwates, sekitar 15 menit.', 'selesai', 5000, 'Jember'),
    seedEntry('DAMRI Jember–Surabaya', 'Keberangkatan 06.00 dan 14.00 dari Terminal Tawangalun.', 'selesai', 45000, 'Jember → Surabaya'),
    seedEntry('Travel Jember–Malang', 'Shuttle AC, estimasi 4 jam perjalanan.', 'selesai', 85000, 'Jember → Malang'),
  ],
  ojek: [
    seedEntry('Ojek Koloni — Pak Slamet', 'Siap antar 07.00–21.00, area Jember kota.', 'selesai', 12000, 'Jember'),
    seedEntry('Ojek Koloni — Bu Rina', 'Antar cepat area Tegal Besar dan Kaliwates.', 'selesai', 10000, 'Jember'),
    seedEntry('Ojek Kargo — Pickup L300', 'Angkut paket besar, maksimal 800 kg.', 'proses', 65000, 'Jember'),
  ],
  peta_trip: [
    seedEntry('Trip #TR-221', 'Antar 4 paket ke Kaliwates, driver Pak Slamet.', 'proses', 24000, 'Jember'),
    seedEntry('Trip #TR-222', 'Antar 6 paket ke Tegal Besar, selesai.', 'selesai', 36000, 'Jember'),
    seedEntry('Trip #TR-223', 'Rute gudang → kios, menunggu driver.', 'baru', 18000, 'Jember'),
  ],
  ewallet: [
    seedEntry('Top-up saldo koloni', 'Rp2.500.000 dari admin untuk operasional kasir.', 'selesai', 2500000, 'Sarang Pay'),
    seedEntry('Saldo kasir Tegal Besar', 'Saldo berjalan setelah penjualan 1 Desember.', 'selesai', 780000, 'Sarang Pay'),
    seedEntry('Penarikan kurir', 'Penarikan Rp350.000 ke rekening kurir.', 'proses', 350000, 'Sarang Pay'),
  ],
  barang_bekas: [
    seedEntry('Rak kayu 3 tingkat', 'Bekas display parfum, masih kuat, 180 x 90 cm.', 'selesai', 350000, 'Jember'),
    seedEntry('Botol kaca 50 ml (25 pcs)', 'Sisa batch produksi, kondisi baru tanpa tutup.', 'selesai', 125000, 'Gudang Sarang'),
    seedEntry('Meja kasir bekas', 'Meja kayu 120 cm, sedikit lecet di sudut.', 'proses', 450000, 'Kios Tegal Besar'),
  ],
  tiket_kereta: [
    seedEntry('Jember → Surabaya Gubeng', 'GAPEKA 2025, estimasi 3 jam 20 menit.', 'selesai', 90000, 'Stasiun Jember'),
    seedEntry('Jember → Malang', 'Kereta ekonomi, estimasi 2 jam 45 menit.', 'selesai', 65000, 'Stasiun Jember'),
    seedEntry('Jember → Jakarta Gambir', 'Kelas eksekutif malam, estimasi 13 jam.', 'baru', 320000, 'Stasiun Jember'),
  ],
  wa_log: [
    seedEntry('Follow-up reseller Malang', 'Kirim katalog parfum, menunggu konfirmasi order.', 'proses', 0, 'WhatsApp'),
    seedEntry('Konfirmasi pesanan #SR-1202', 'Pembayaran tunai dikonfirmasi, paket disiapkan.', 'selesai', 0, 'WhatsApp'),
    seedEntry('Broadcast stok baru', 'Kirim katalog Oud Expo ke 120 reseller.', 'baru', 0, 'WhatsApp'),
  ],
  authenticator: [
    seedEntry('Akun Admin Sarang', 'TOTP aktif, 8 kode cadangan tersimpan aman.', 'selesai', 0, 'Authenticator'),
    seedEntry('Akun Kasir Tegal Besar', 'TOTP aktif untuk login perangkat kasir.', 'selesai', 0, 'Authenticator'),
    seedEntry('Akun Reseller Malang', 'Menunggu aktivasi 2FA dari admin.', 'proses', 0, 'Authenticator'),
  ],
  jejaring: [
    seedEntry('Aliansi Parfum Jember', '5 toko parfum, bagi hasil 8% per penjualan.', 'selesai', 0, 'Jember'),
    seedEntry('Jejaring Reseller Malang', '12 reseller aktif, target 40 order per bulan.', 'proses', 0, 'Malang'),
    seedEntry('Kemitraan Botol Surabaya', 'Supplier botol kaca, termin pembayaran 14 hari.', 'baru', 0, 'Surabaya'),
  ],
  koloni: [
    seedEntry('Koloni Sarang Jember', '128 semut aktif, 6 ratu, 3 kios.', 'selesai', 0, 'Jember'),
    seedEntry('Koloni Sarang Malang', '34 semut aktif, fokus reseller parfum.', 'proses', 0, 'Malang'),
    seedEntry('Koloni Sarang Surabaya', '21 semut aktif, pengiriman botol dan kemasan.', 'baru', 0, 'Surabaya'),
  ],
  pindai_qr: [
    seedEntry('Pindai stiker Marbella EDP', 'Batch MB-2411, 24 botol terverifikasi.', 'selesai', 0, 'Gudang Sarang'),
    seedEntry('Pindai QR reseller', 'Verifikasi kartu reseller Malang.', 'proses', 0, 'Malang'),
    seedEntry('Pindai QR retur', 'Cek serial botol retur dari Surabaya.', 'baru', 0, 'Gudang Sarang'),
  ],
  qr: [
    seedEntry('Stiker QR Marbella EDP', '24 stiker siap cetak untuk batch MB-2411.', 'selesai', 0, 'Gudang Sarang'),
    seedEntry('QR Gift Box Duo', '12 QR untuk paket hadiah edisi Desember.', 'proses', 0, 'Gudang Sarang'),
    seedEntry('QR Reseller Malang', 'Kartu QR untuk 12 reseller aktif.', 'baru', 0, 'Malang'),
  ],
  tracing: [
    seedEntry('Tracing batch MB-2411', '24 botol: 18 terjual, 6 masih di gudang.', 'selesai', 0, 'Gudang Sarang'),
    seedEntry('Tracing serial SR-1201', 'Dua botol Marbella EDP terhubung ke struk kasir.', 'selesai', 0, 'Kios Tegal Besar'),
    seedEntry('Tracing retur SR-1198', 'Satu botol retur karena kemasan penyok.', 'proses', 0, 'Gudang Sarang'),
  ],
  membership: [
    seedEntry('Aisyah — Reseller', 'Aktif sejak 2024, 42 transaksi, level Emas.', 'selesai', 0, 'Jember'),
    seedEntry('Budi — Kasir', 'Kasir Kios Tegal Besar, shift pagi.', 'selesai', 0, 'Jember'),
    seedEntry('Citra — Semut', 'Anggota baru, minat konten live selling.', 'proses', 0, 'Malang'),
  ],
  pustaka: [
    seedEntry('Buku Panduan Meracik Parfum', 'Edisi 2025, 84 halaman, akses anggota aktif.', 'selesai', 0, 'Pustaka Sarang'),
    seedEntry('SOP Live Selling', 'Panduan host: pembuka, demo, closing, dan follow-up.', 'selesai', 0, 'Pustaka Sarang'),
    seedEntry('Katalog Aroma', 'Daftar 36 aroma dan pasangan produknya.', 'proses', 0, 'Pustaka Sarang'),
  ],
  cctv: [
    seedEntry('Kamera Gudang', 'Online, rekaman 7 hari, sudut rak parfum.', 'selesai', 0, 'Gudang Sarang'),
    seedEntry('Kamera Kios Tegal Besar', 'Online, rekaman 7 hari, area kasir.', 'selesai', 0, 'Kios Tegal Besar'),
    seedEntry('Kamera Studio Live', 'Offline, menunggu penggantian adaptor.', 'proses', 0, 'Studio Sarang'),
  ],
  live_console: [
    seedEntry('Sesi Live 12.12', 'Host Rina, 1.240 penonton, 38 pesanan.', 'selesai', 0, 'TikTok LIVE'),
    seedEntry('Sesi Live Malam', 'Host Dinda, demo Oud Expo dan bundling.', 'proses', 0, 'TikTok LIVE'),
    seedEntry('Sesi Live Jastip', 'Host Rina, pembukaan batch Tokyo.', 'baru', 0, 'TikTok LIVE'),
  ],
  theater_editor: [
    seedEntry('Template Premium Showcase', '8 scene, overlay harga dan stok, durasi 12 detik.', 'selesai', 0, 'Editor Teater'),
    seedEntry('Template Fast Scan', 'Transisi cepat untuk demo banyak botol.', 'selesai', 0, 'Editor Teater'),
    seedEntry('Template Shake Demo', 'Efek getar untuk penawaran kilat.', 'proses', 0, 'Editor Teater'),
  ],
  akun: [
    seedEntry('Admin Sarang', 'Akses penuh, akun Odoo admin, 2FA aktif.', 'selesai', 0, 'Jember'),
    seedEntry('Ratu Jember', 'Mengelola koloni, aktivitas, dan kurasi katalog.', 'selesai', 0, 'Jember'),
    seedEntry('Kasir Tegal Besar', 'Akses kasir dan struk, tanpa pengaturan Odoo.', 'selesai', 0, 'Jember'),
  ],
};

async function seedTheaterState(env) {
  const now = Date.now();
  const channel = 'live';
  const summary = { session: 0, control: 0, gifts: 0, events: 0, coins: 0 };

  const sessionRow = await env.DB.prepare(
    "SELECT id, state, gift_count, diamond_count FROM theater_sessions WHERE id = 'ts_seed_1212_live' LIMIT 1",
  ).first();
  if (!sessionRow) {
    await env.DB.prepare(
      `INSERT INTO theater_sessions (id,channel,name,brand,state,host_status,current_product_id,current_product_name,current_product_detail,tiktok_username,gift_count,diamond_count,started_at,created_at,updated_at) VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)`,
    ).bind(
      'ts_seed_1212_live', channel, 'Live Parfum 12.12', 'lokal', 'live', 'live', 1,
      'Marbella EDP 50 ml', 'Eau de parfum floral woody, batch MB-2411', '@sarangparfum',
      38, 1240, now - 3600000, now - 3600000, now - 60000,
    ).run();
    summary.session = 1;
  } else if (Number(sessionRow.gift_count || 0) < 38 || Number(sessionRow.diamond_count || 0) < 1240) {
    await env.DB.prepare('UPDATE theater_sessions SET gift_count = MAX(gift_count, 38), diamond_count = MAX(diamond_count, 1240), updated_at = updated_at WHERE id = ?')
      .bind('ts_seed_1212_live').run();
    summary.session = 1;
  }

  const seedControlState = {
    scene: 'bottle',
    profile: 'premium-showcase',
    editorSettings: {
      scene: 'bottle',
      profile: 'premium-showcase',
      wordmark: 'SARANG PARFUM',
      subtitle: 'Live 12.12 · Marbella EDP',
      bannerText: 'Gratis ongkir Jember kota',
      lighting: { ambient: 0.35, directional: 1.2 },
      overlays: { engagement: true, coin: true, live: true, status: false },
      product: {
        name: 'Marbella EDP 50 ml',
        price: 185000,
        cta: 'ORDER',
        notes: 'Batch MB-2411 · stok 24',
        variant: 'EDP',
      },
    },
    editorLayout: [],
    editorOverrides: {},
    updatedAt: now - 60000,
  };
  const controlRow = await env.DB.prepare('SELECT state FROM theater_control_state WHERE channel = ?').bind(channel).first();
  if (!controlRow) {
    await env.DB.prepare('INSERT INTO theater_control_state (channel, state, updated_at) VALUES (?,?,?)')
      .bind(channel, JSON.stringify(seedControlState), now - 60000).run();
    summary.control = 1;
  } else {
    let state = {};
    try { state = JSON.parse(controlRow.state || '{}'); } catch { state = {}; }
    if (!state || typeof state !== 'object') state = {};
    let changed = false;
    for (const [key, value] of Object.entries(seedControlState)) {
      if (key === 'editorSettings' || key === 'updatedAt') continue;
      if (state[key] === undefined) { state[key] = value; changed = true; }
    }
    const settings = state.editorSettings && typeof state.editorSettings === 'object'
      ? { ...state.editorSettings }
      : {};
    for (const [key, value] of Object.entries(seedControlState.editorSettings)) {
      if (settings[key] === undefined) { settings[key] = value; changed = true; }
    }
    state.editorSettings = settings;
    if (changed) {
      state.updatedAt = now;
      await env.DB.prepare('UPDATE theater_control_state SET state = ?, updated_at = ? WHERE channel = ?')
        .bind(JSON.stringify(state), now, channel).run();
      summary.control = 1;
    }
  }

  const gifts = [
    ['rina_parfum', 'Rina Jember', 'Rose Bouquet', 199, 2],
    ['dinda_live', 'Dinda', 'Golden Perfume', 499, 3],
    ['aisyah_reseller', 'Aisyah', 'Crown', 99, 1],
  ];
  for (let index = 0; index < gifts.length; index += 1) {
    const [username, nickname, gift, diamonds, tier] = gifts[index];
    const existing = await env.DB.prepare(
      'SELECT id FROM theater_gift_queue WHERE channel = ? AND username = ? AND gift_name = ? LIMIT 1',
    ).bind(channel, username, gift).first();
    if (!existing) {
      await env.DB.prepare(
        'INSERT INTO theater_gift_queue (channel, username, nickname, avatar, gift_name, diamonds, tier, ts) VALUES (?,?,?,?,?,?,?,?)',
      ).bind(channel, username, nickname, '', gift, diamonds, tier, now - (gifts.length - index) * 45000).run();
      summary.gifts += 1;
    }
  }

  const events = [
    ['join', 'sarah_jember', { viewer: 'sarah_jember' }],
    ['comment', 'Marbella EDP masih ada stok?', { viewer: 'budi_parfum', text: 'Marbella EDP masih ada stok?' }],
    ['gift', 'Rina Jember · Rose Bouquet', { viewer: 'rina_parfum', gift: 'Rose Bouquet', diamonds: 199 }],
    ['share', 'Live dibagikan 12 kali', { shares: 12 }],
    ['comment', 'Oud Expo bisa COD Jember?', { viewer: 'citra_malang', text: 'Oud Expo bisa COD Jember?' }],
  ];
  for (let index = 0; index < events.length; index += 1) {
    const [type, subject, data] = events[index];
    const existing = await env.DB.prepare(
      'SELECT seq FROM theater_live_events WHERE channel = ? AND type = ? AND subject = ? LIMIT 1',
    ).bind(channel, type, subject).first();
    if (!existing) {
      await env.DB.prepare('INSERT INTO theater_live_events (channel, type, subject, data, ts) VALUES (?,?,?,?,?)')
        .bind(channel, type, subject, JSON.stringify(data), now - (events.length - index) * 50000).run();
      summary.events += 1;
    }
  }

  const coinRow = await env.DB.prepare('SELECT coins, new_viewers FROM theater_coin_drive WHERE channel = ?').bind(channel).first();
  if (!coinRow) {
    await env.DB.prepare('INSERT INTO theater_coin_drive (channel, coins, new_viewers, updated_at) VALUES (?,?,?,?)')
      .bind(channel, 1240, 87, now - 60000).run();
    summary.coins = 1;
  } else if (Number(coinRow.coins || 0) < 1240) {
    await env.DB.prepare('UPDATE theater_coin_drive SET coins = ?, new_viewers = MAX(new_viewers, ?), updated_at = ? WHERE channel = ?')
      .bind(1240, 87, now, channel).run();
    summary.coins = 1;
  }

  return summary;
}

async function seedMissingRecords(env, { onlyEmptyDatabase = false } = {}) {
  if (onlyEmptyDatabase) {
    const total = await env.DB.prepare('SELECT COUNT(*) AS total FROM records WHERE deleted = 0').first();
    if (Number(total?.total || 0) > 0) return { added: 0, collections: 0 };
  }
  const now = Date.now();
  let added = 0;
  let collections = 0;
  for (const [collection, items] of Object.entries(SEED_RECORDS)) {
    const count = await env.DB.prepare(
      'SELECT COUNT(*) AS total FROM records WHERE collection = ? AND deleted = 0',
    ).bind(collection).first();
    if (Number(count?.total || 0) > 0) continue;
    collections += 1;
    const statements = items.map((data, index) => {
      added += 1;
      const stamp = now - index * 3600000;
      return env.DB.prepare(
        'INSERT INTO records (id, collection, odoo_id, data, created_at, updated_at, dirty, deleted) VALUES (?, ?, NULL, ?, ?, ?, 0, 0)',
      ).bind(crypto.randomUUID(), collection, JSON.stringify(data), stamp, stamp);
    });
    if (statements.length) await env.DB.batch(statements);
  }
  return { added, collections };
}

function menusForRole(role) {
  return MENUS.filter((menu) => {
    if (role === 'admin') return true;
    if (!menu.roles.length) return true;
    return menu.roles.includes(role);
  });
}

// ---------------------------------------------------------------------------
// Utilitas HTTP
// ---------------------------------------------------------------------------

function jsonBody(data, status = 200) {
  return new Response(JSON.stringify(data), {
    status,
    headers: { 'content-type': 'application/json; charset=utf-8', 'cache-control': 'no-store' },
  });
}
function json(status, data) { return jsonBody(data, status); }
async function readBody(req) { try { return await req.json(); } catch { return {}; } }

function problem(status, code, detail) {
  return new Response(JSON.stringify({ status, code, detail }), {
    status,
    headers: { 'content-type': 'application/problem+json; charset=utf-8', 'cache-control': 'no-store' },
  });
}

function normalizeOrigin(raw) {
  return String(raw || '').trim().replace(/\/+$/, '');
}

function isProxyPath(pathname) {
  return PROXY_PATHS.some((prefix) => pathname === prefix || pathname.startsWith(`${prefix}/`));
}

/** Cookie Odoo sering membawa Domain=lokal.or.id; buang agar berlaku di host situs. */
function rewriteSetCookie(headers) {
  const cookies = typeof headers.getSetCookie === 'function' ? headers.getSetCookie() : [];
  if (!cookies.length) return;
  headers.delete('set-cookie');
  for (const raw of cookies) {
    const kept = raw
      .split(';')
      .map((part) => part.trim())
      .filter((part) => part && !/^domain=/i.test(part));
    headers.append('set-cookie', kept.join('; '));
  }
}

function base64EncodeText(text) {
  const bytes = new TextEncoder().encode(text);
  let binary = '';
  for (let index = 0; index < bytes.length; index += 1) binary += String.fromCharCode(bytes[index]);
  return btoa(binary);
}

function base64DecodeText(data) {
  const binary = atob(String(data || '').replace(/\s+/g, ''));
  const bytes = new Uint8Array(binary.length);
  for (let index = 0; index < binary.length; index += 1) bytes[index] = binary.charCodeAt(index);
  return new TextDecoder().decode(bytes);
}

function attachmentName(collection, recordId) {
  return `${SYNC_ATTACHMENT_PREFIX}${collection}/${recordId}.json`;
}

const ATTACHMENT_NAME = /^sarang\/([a-z0-9_]+)\/([0-9a-f-]{36})\.json$/;

function randomToken() {
  const random = new Uint8Array(24);
  crypto.getRandomValues(random);
  return [...random].map((byte) => byte.toString(16).padStart(2, '0')).join('');
}

async function pbkdf2(password, salt) {
  const encoder = new TextEncoder();
  const material = await crypto.subtle.importKey('raw', encoder.encode(password), 'PBKDF2', false, ['deriveBits']);
  const bits = await crypto.subtle.deriveBits(
    { name: 'PBKDF2', salt: encoder.encode(salt), iterations: 60000, hash: 'SHA-256' },
    material,
    256,
  );
  return [...new Uint8Array(bits)].map((byte) => byte.toString(16).padStart(2, '0')).join('');
}

function sameText(left, right) {
  if (left.length !== right.length) return false;
  let diff = 0;
  for (let index = 0; index < left.length; index += 1) diff |= left.charCodeAt(index) ^ right.charCodeAt(index);
  return diff === 0;
}

// ---------------------------------------------------------------------------
// Skema D1
// ---------------------------------------------------------------------------

const SCHEMA = [
  `CREATE TABLE IF NOT EXISTS settings (
     key TEXT PRIMARY KEY,
     value TEXT NOT NULL
   )`,
  `CREATE TABLE IF NOT EXISTS sessions (
     token TEXT PRIMARY KEY,
     login TEXT NOT NULL,
     name TEXT NOT NULL,
     role TEXT NOT NULL,
     expires_at INTEGER NOT NULL,
     created_at INTEGER NOT NULL
   )`,
  `CREATE TABLE IF NOT EXISTS records (
     id TEXT PRIMARY KEY,
     collection TEXT NOT NULL,
     odoo_id INTEGER,
     data TEXT NOT NULL,
     created_at INTEGER NOT NULL,
     updated_at INTEGER NOT NULL,
     dirty INTEGER NOT NULL DEFAULT 1,
     deleted INTEGER NOT NULL DEFAULT 0
   )`,
  `CREATE INDEX IF NOT EXISTS records_collection_idx ON records (collection, deleted, updated_at)`,
  `CREATE TABLE IF NOT EXISTS outbox (
     id INTEGER PRIMARY KEY AUTOINCREMENT,
     record_id TEXT NOT NULL,
     collection TEXT NOT NULL,
     op TEXT NOT NULL,
     odoo_id INTEGER,
     status TEXT NOT NULL DEFAULT 'pending',
     attempts INTEGER NOT NULL DEFAULT 0,
     last_error TEXT,
     created_at INTEGER NOT NULL
   )`,
  `CREATE INDEX IF NOT EXISTS outbox_status_idx ON outbox (status, id)`,
  `CREATE TABLE IF NOT EXISTS theater_sessions (
     id TEXT PRIMARY KEY,
     channel TEXT NOT NULL,
     name TEXT,
     brand TEXT,
     state TEXT NOT NULL DEFAULT 'draft',
     host_status TEXT NOT NULL DEFAULT 'offline',
     current_product_id INTEGER,
     current_product_name TEXT,
     current_product_detail TEXT,
     tiktok_username TEXT,
     gift_count INTEGER NOT NULL DEFAULT 0,
     diamond_count INTEGER NOT NULL DEFAULT 0,
     odoo_id INTEGER,
     started_at INTEGER,
     ended_at INTEGER,
     created_at INTEGER NOT NULL,
     updated_at INTEGER NOT NULL
   )`,
  `CREATE INDEX IF NOT EXISTS theater_sessions_channel_idx ON theater_sessions (channel, state, updated_at)`,
  `CREATE TABLE IF NOT EXISTS theater_product_pushes (
     id INTEGER PRIMARY KEY AUTOINCREMENT,
     session_id TEXT NOT NULL,
     product_id INTEGER,
     product_name TEXT NOT NULL,
     payload TEXT,
     pushed_at INTEGER NOT NULL
   )`,
  `CREATE INDEX IF NOT EXISTS theater_product_pushes_session_idx ON theater_product_pushes (session_id, pushed_at)`,
  `CREATE TABLE IF NOT EXISTS theater_control_state (
     channel TEXT PRIMARY KEY,
     state TEXT NOT NULL,
     updated_at INTEGER NOT NULL
   )`,
  `CREATE TABLE IF NOT EXISTS theater_commands (
     id INTEGER PRIMARY KEY AUTOINCREMENT,
     channel TEXT NOT NULL,
     command TEXT NOT NULL,
     payload TEXT NOT NULL DEFAULT '{}',
     source TEXT NOT NULL DEFAULT 'sarang',
     ts INTEGER NOT NULL
   )`,
  `CREATE INDEX IF NOT EXISTS theater_commands_channel_idx ON theater_commands (channel, id)`,
  `CREATE TABLE IF NOT EXISTS theater_gift_queue (
     id INTEGER PRIMARY KEY AUTOINCREMENT,
     channel TEXT NOT NULL,
     username TEXT NOT NULL,
     nickname TEXT NOT NULL DEFAULT '',
     avatar TEXT NOT NULL DEFAULT '',
     gift_name TEXT NOT NULL,
     diamonds INTEGER NOT NULL DEFAULT 1,
     tier INTEGER NOT NULL DEFAULT 1,
     ts INTEGER NOT NULL
   )`,
  `CREATE INDEX IF NOT EXISTS theater_gift_queue_channel_idx ON theater_gift_queue (channel, id)`,
  `CREATE TABLE IF NOT EXISTS theater_coin_drive (
     channel TEXT PRIMARY KEY,
     coins INTEGER NOT NULL DEFAULT 0,
     new_viewers INTEGER NOT NULL DEFAULT 0,
     updated_at INTEGER NOT NULL
   )`,
  `CREATE TABLE IF NOT EXISTS theater_live_events (
     seq INTEGER PRIMARY KEY AUTOINCREMENT,
     channel TEXT NOT NULL,
     type TEXT NOT NULL,
     subject TEXT NOT NULL DEFAULT '',
     data TEXT NOT NULL DEFAULT '{}',
     ts INTEGER NOT NULL
   )`,
  `CREATE INDEX IF NOT EXISTS theater_live_events_channel_idx ON theater_live_events (channel, seq)`,
];

let schemaPromise = null;

function ensureSchema(env) {
  if (!env.DB) return Promise.reject(new Error('Binding D1 `DB` belum terpasang.'));
  if (!schemaPromise) {
    schemaPromise = (async () => {
      await env.DB.batch(SCHEMA.map((sql) => env.DB.prepare(sql)));
      const defaults = {
        'odoo.url': env.SARANG_ODOO_URL || '',
        'odoo.db': '',
        'odoo.user': 'admin',
        'odoo.password': 'admin',
        'odoo.session': '',
        'odoo.connected': '0',
        'sync.auto': '1',
        'sync.last_at': '0',
        'sync.last_status': 'belum',
        'sync.last_message': 'Belum pernah sinkron.',
        'sync.watermark': SYNC_WATERMARK_START,
        'sync.running': '0',
      };
      await env.DB.batch(
        Object.entries(defaults).map(([key, value]) =>
          env.DB.prepare('INSERT OR IGNORE INTO settings (key, value) VALUES (?, ?)').bind(key, String(value)),
        ),
      );
      const salt = await env.DB.prepare("SELECT value FROM settings WHERE key = 'auth.salt'").first();
      if (!salt) {
        const value = randomToken();
        const hash = await pbkdf2('admin', value);
        await env.DB.batch([
          env.DB.prepare("INSERT OR IGNORE INTO settings (key, value) VALUES ('auth.login', 'admin')"),
          env.DB.prepare("INSERT OR IGNORE INTO settings (key, value) VALUES ('auth.salt', ?)").bind(value),
          env.DB.prepare("INSERT OR IGNORE INTO settings (key, value) VALUES ('auth.hash', ?)").bind(hash),
        ]);
      }
      await seedMissingRecords(env, { onlyEmptyDatabase: true });
      await seedTheaterState(env);
    })().catch((error) => {
      schemaPromise = null;
      throw error;
    });
  }
  return schemaPromise;
}

async function loadSettings(env) {
  const result = await env.DB.prepare('SELECT key, value FROM settings').all();
  const settings = {};
  for (const row of result.results || []) settings[row.key] = row.value;
  return settings;
}

function setSetting(env, key, value) {
  return env.DB.prepare(
    'INSERT INTO settings (key, value) VALUES (?, ?) ON CONFLICT(key) DO UPDATE SET value = excluded.value',
  )
    .bind(key, String(value))
    .run();
}

async function currentSession(request, env) {
  const header = request.headers.get('authorization') || '';
  const match = /^Bearer\s+(.+)$/i.exec(header.trim());
  if (!match) return null;
  const row = await env.DB.prepare('SELECT * FROM sessions WHERE token = ?').bind(match[1].trim()).first();
  if (!row) return null;
  if (Number(row.expires_at) < Date.now()) {
    await env.DB.prepare('DELETE FROM sessions WHERE token = ?').bind(row.token).run();
    return null;
  }
  return row;
}

// ---------------------------------------------------------------------------
// Klien Odoo JSON-RPC (sisi server; tidak ada CORS)
// ---------------------------------------------------------------------------

async function fetchWithTimeout(url, init, timeoutMs = 15000) {
  return fetch(url, { ...init, signal: AbortSignal.timeout(timeoutMs) });
}

async function odooListDatabases(origin) {
  try {
    const response = await fetchWithTimeout(
      `${origin}/web/database/list`,
      {
        method: 'POST',
        headers: { 'content-type': 'application/json', accept: 'application/json' },
        body: JSON.stringify({ jsonrpc: '2.0', method: 'call', params: {} }),
      },
      10000,
    );
    const payload = JSON.parse(await response.text());
    const list = payload?.result;
    if (Array.isArray(list)) return { ok: true, databases: list.map(String) };
    return { ok: false, message: payload?.error?.data?.message || 'Daftar database Odoo tidak tersedia.' };
  } catch (error) {
    return { ok: false, message: String(error) };
  }
}

async function odooLogin(env, settings) {
  const origin = normalizeOrigin(settings['odoo.url']);
  if (!origin) return { ok: false, message: 'URL Odoo belum diisi di layar Akun.' };

  // `Session.authenticate` Odoo mewajibkan nama database. Bila belum diisi,
  // coba temukan otomatis (aman untuk Odoo yang hanya punya satu database).
  let database = settings['odoo.db'] || '';
  if (!database) {
    const discovery = await odooListDatabases(origin);
    if (discovery.ok && discovery.databases.length === 1) {
      database = discovery.databases[0];
      await setSetting(env, 'odoo.db', database);
      settings['odoo.db'] = database;
    } else if (discovery.ok && discovery.databases.length === 0) {
      return { ok: false, message: 'Odoo tidak memiliki database. Buat database baru dulu.' };
    } else if (discovery.ok) {
      return {
        ok: false,
        message: `Odoo memiliki ${discovery.databases.length} database; isi nama database di layar Akun.`,
      };
    }
  }

  const params = {
    login: settings['odoo.user'] || 'admin',
    password: settings['odoo.password'] || '',
  };
  if (database) params.db = database;

  let response;
  try {
    response = await fetchWithTimeout(`${origin}/web/session/authenticate`, {
      method: 'POST',
      headers: { 'content-type': 'application/json', accept: 'application/json' },
      body: JSON.stringify({ jsonrpc: '2.0', method: 'call', params }),
    });
  } catch (error) {
    return { ok: false, message: `Odoo tidak bisa dihubungi: ${error}` };
  }

  const text = await response.text();
  let payload;
  try {
    payload = JSON.parse(text);
  } catch {
    return { ok: false, message: `Odoo menjawab bukan JSON (HTTP ${response.status}).` };
  }
  if (payload.error) {
    const detail = payload.error?.data?.message || payload.error?.message || 'Odoo menolak login.';
    const firstLine = String(detail).split('\n')[0];
    if (!database && /required positional argument: 'db'|database.*not.*(found|exist)/i.test(firstLine)) {
      return {
        ok: false,
        message: 'Nama database Odoo wajib diisi di layar Akun (Odoo 20 menutup daftar database).',
      };
    }
    return { ok: false, message: firstLine };
  }
  const result = payload.result || {};
  if (!result.uid) return { ok: false, message: 'Odoo menerima permintaan tetapi tidak memberi uid.' };

  let sessionId = '';
  const cookies = typeof response.headers.getSetCookie === 'function' ? response.headers.getSetCookie() : [];
  for (const raw of cookies) {
    const match = /(?:^|;\s*)session_id=([^;]+)/.exec(raw);
    if (match) sessionId = match[1];
  }
  if (!sessionId) {
    const match = /session_id=([^;]+)/.exec(response.headers.get('set-cookie') || '');
    if (match) sessionId = match[1];
  }
  if (!sessionId) return { ok: false, message: 'Odoo tidak mengirim cookie sesi.' };

  await setSetting(env, 'odoo.session', sessionId);
  await setSetting(env, 'odoo.connected', '1');
  settings['odoo.session'] = sessionId;

  // Simpan hash kredensial terakhir yang berhasil supaya login webapp tetap
  // bisa dipakai saat Odoo sedang mati (mode luring).
  const login = String(params.login || 'admin');
  const salt = settings['auth.salt'] || randomToken();
  const hash = await pbkdf2(String(params.password || ''), salt);
  await env.DB.batch([
    env.DB.prepare("INSERT OR REPLACE INTO settings (key, value) VALUES ('auth.login', ?)").bind(login),
    env.DB.prepare("INSERT OR REPLACE INTO settings (key, value) VALUES ('auth.salt', ?)").bind(salt),
    env.DB.prepare("INSERT OR REPLACE INTO settings (key, value) VALUES ('auth.hash', ?)").bind(hash),
  ]);

  return { ok: true, uid: result.uid, sessionId, name: String(result.name || result.username || login) };
}

async function odooCall(env, settings, model, method, args = [], kwargs = {}) {
  const origin = normalizeOrigin(settings['odoo.url']);
  if (!origin) throw new Error('URL Odoo belum diisi.');
  const headers = { 'content-type': 'application/json', accept: 'application/json' };
  if (settings['odoo.session']) headers.cookie = `session_id=${settings['odoo.session']}`;

  const response = await fetchWithTimeout(`${origin}/web/dataset/call_kw`, {
    method: 'POST',
    headers,
    body: JSON.stringify({ jsonrpc: '2.0', method: 'call', params: { model, method, args, kwargs } }),
  });

  const text = await response.text();
  let payload;
  try {
    payload = JSON.parse(text);
  } catch {
    throw new Error(`Odoo ${model}.${method}: jawaban bukan JSON (HTTP ${response.status}).`);
  }
  if (payload.error) {
    const message = payload.error?.data?.message || payload.error?.message || `Odoo menolak ${model}.${method}.`;
    const error = new Error(String(message).split('\n')[0]);
    error.sessionInvalid = response.status === 401 || /session|access denied/i.test(String(message));
    throw error;
  }
  return payload.result;
}

async function odooReady(env, settings) {
  if (!settings['odoo.url']) return { ok: false, message: 'URL Odoo belum diisi.' };
  if (!settings['odoo.session']) return odooLogin(env, settings);
  try {
    await odooCall(env, settings, 'ir.attachment', 'search_read', [[['name', '=', '__sarang_ping__']]], {
      fields: ['id'],
      limit: 1,
    });
    return { ok: true };
  } catch (error) {
    if (error.sessionInvalid) {
      await setSetting(env, 'odoo.session', '');
      delete settings['odoo.session'];
      return odooLogin(env, settings);
    }
    return { ok: false, message: String(error) };
  }
}

// ---------------------------------------------------------------------------
// Sinkronisasi cermin lokal <-> Odoo
// ---------------------------------------------------------------------------

async function syncNow(env) {
  const settings = await loadSettings(env);
  const report = { ok: false, status: 'luring', message: '', pushed: 0, pulled: 0, pending: 0, connected: false, at: new Date().toISOString() };

  const pendingRow = await env.DB.prepare("SELECT COUNT(*) AS total FROM outbox WHERE status = 'pending'").first();
  report.pending = Number(pendingRow?.total || 0);

  if (!settings['odoo.url']) {
    report.status = 'nonaktif';
    report.message = 'URL Odoo belum diisi. Data tetap tersimpan di D1.';
    await saveSyncState(env, report);
    return report;
  }

  const ready = await odooReady(env, settings);
  if (!ready.ok) {
    report.status = 'luring';
    const detail = String(ready.message || '').replace(/\.+$/, '');
    report.message = `Odoo belum bisa dihubungi: ${detail}. Data tetap tersimpan di D1.`;
    await saveSyncState(env, report);
    return report;
  }

  report.connected = true;

  // --- Dorong perubahan lokal (outbox) -----------------------------------
  try {
    const rows = await env.DB.prepare("SELECT * FROM outbox WHERE status = 'pending' ORDER BY id LIMIT 40").all();
    for (const row of rows.results || []) {
      try {
        if (row.op === 'delete') {
          if (row.odoo_id) await odooCall(env, settings, 'ir.attachment', 'unlink', [[row.odoo_id]]);
          await env.DB.prepare('DELETE FROM outbox WHERE id = ?').bind(row.id).run();
          await env.DB.prepare('DELETE FROM records WHERE id = ? AND deleted = 1').bind(row.record_id).run();
          report.pushed += 1;
          continue;
        }

        const record = await env.DB.prepare('SELECT * FROM records WHERE id = ? AND deleted = 0').bind(row.record_id).first();
        if (!record) {
          await env.DB.prepare('DELETE FROM outbox WHERE id = ?').bind(row.id).run();
          continue;
        }

        const name = attachmentName(record.collection, record.id);
        const datas = base64EncodeText(record.data);
        let odooId = row.odoo_id || record.odoo_id;

        if (!odooId) {
          const found = await odooCall(env, settings, 'ir.attachment', 'search_read', [[['name', '=', name]]], {
            fields: ['id'],
            limit: 1,
          });
          if (Array.isArray(found) && found.length) odooId = found[0].id;
        }

        if (odooId) {
          await odooCall(env, settings, 'ir.attachment', 'write', [[odooId], { name, raw: datas }]);
        } else {
          odooId = await odooCall(env, settings, 'ir.attachment', 'create', [
            { name, raw: datas, mimetype: 'application/json' },
          ]);
        }

        await env.DB.prepare("DELETE FROM outbox WHERE record_id = ? AND op = 'upsert' AND id <= ?")
          .bind(record.id, row.id)
          .run();
        const newer = await env.DB.prepare('SELECT COUNT(*) AS total FROM outbox WHERE record_id = ?').bind(record.id).first();
        const remaining = Number(newer?.total || 0);
        await env.DB.prepare('UPDATE records SET odoo_id = ?, dirty = ? WHERE id = ?')
          .bind(odooId, remaining > 0 ? 1 : 0, record.id)
          .run();
        report.pushed += 1;
      } catch (error) {
        const attempts = Number(row.attempts || 0) + 1;
        const message = String(error).split('\n')[0];
        if (/session|access denied/i.test(message)) {
          await setSetting(env, 'odoo.session', '');
          settings['odoo.session'] = '';
          report.message = 'Sesi Odoo berakhir; akan dicoba lagi pada sinkron berikutnya.';
          break;
        }
        await env.DB.prepare(
          "UPDATE outbox SET attempts = ?, last_error = ?, status = CASE WHEN ? >= 6 THEN 'blocked' ELSE 'pending' END WHERE id = ?",
        )
          .bind(attempts, message, attempts, row.id)
          .run();
        report.message = message;
      }
    }
  } catch (error) {
    report.message = String(error);
  }

  // --- Tarik perubahan dari Odoo -----------------------------------------
  try {
    const watermark = String(settings['sync.watermark'] || SYNC_WATERMARK_START);
    const rows = await odooCall(
      env,
      settings,
      'ir.attachment',
      'search_read',
      [[['name', 'like', SYNC_ATTACHMENT_PREFIX], ['write_date', '>', watermark]]],
      { fields: ['id', 'name', 'raw', 'write_date'], limit: 120, order: 'write_date asc' },
    );
    let newest = watermark;
    for (const row of rows || []) {
      const name = String(row.name || '');
      const match = ATTACHMENT_NAME.exec(name);
      if (!match) continue;
      const [, collection, recordId] = match;
      if (String(row.write_date || '') > newest) newest = String(row.write_date);
      if (!COLLECTIONS.has(collection)) continue;

      let data;
      try {
        data = JSON.parse(base64DecodeText(row.raw || row.datas || ''));
        if (!data || typeof data !== 'object' || Array.isArray(data)) continue;
      } catch {
        continue;
      }

      const existing = await env.DB.prepare('SELECT * FROM records WHERE id = ?').bind(recordId).first();
      const serialized = JSON.stringify(data);
      if (!existing) {
        const stamp = Date.now();
        await env.DB.prepare(
          'INSERT INTO records (id, collection, odoo_id, data, created_at, updated_at, dirty, deleted) VALUES (?, ?, ?, ?, ?, ?, 0, 0)',
        )
          .bind(recordId, collection, row.id, serialized, stamp, stamp)
          .run();
        report.pulled += 1;
      } else if (!Number(existing.dirty) && !Number(existing.deleted) && existing.data !== serialized) {
        await env.DB.prepare('UPDATE records SET odoo_id = ?, data = ?, updated_at = ? WHERE id = ?')
          .bind(row.id, serialized, Date.now(), recordId)
          .run();
        report.pulled += 1;
      } else if (!existing.odoo_id) {
        await env.DB.prepare('UPDATE records SET odoo_id = ? WHERE id = ?').bind(row.id, recordId).run();
      }
    }
    await setSetting(env, 'sync.watermark', newest);
  } catch (error) {
    report.message = report.message || String(error);
  }

  const pendingAfter = await env.DB.prepare("SELECT COUNT(*) AS total FROM outbox WHERE status = 'pending'").first();
  report.pending = Number(pendingAfter?.total || 0);
  report.ok = true;
  report.status = 'tersambung';
  report.message =
    report.message ||
    `Tersinkron dengan Odoo — ${report.pushed} dikirim, ${report.pulled} diterima` +
      (report.pending ? `, ${report.pending} menunggu.` : '.');
  await saveSyncState(env, report);
  return report;
}

async function saveSyncState(env, report) {
  await env.DB.batch([
    env.DB.prepare("INSERT OR REPLACE INTO settings (key, value) VALUES ('sync.last_at', ?)").bind(String(Date.now())),
    env.DB.prepare("INSERT OR REPLACE INTO settings (key, value) VALUES ('sync.last_status', ?)").bind(report.status),
    env.DB.prepare("INSERT OR REPLACE INTO settings (key, value) VALUES ('sync.last_message', ?)").bind(report.message),
    env.DB.prepare("INSERT OR REPLACE INTO settings (key, value) VALUES ('odoo.connected', ?)").bind(report.connected ? '1' : '0'),
  ]);
}

async function maybeAutoSync(env) {
  try {
    const settings = await loadSettings(env);
    if (settings['sync.auto'] !== '1') return;
    if (!settings['odoo.url']) return;
    const running = Number(settings['sync.running'] || 0);
    if (Date.now() - running < 20000) return;
    await setSetting(env, 'sync.running', String(Date.now()));
    await syncNow(env);
  } catch {
    /* sinkron otomatis bersifat best-effort; status terakhir tetap tersimpan */
  }
}

// ---------------------------------------------------------------------------
// Bentuk data untuk aplikasi
// ---------------------------------------------------------------------------

function publicSettings(settings) {
  return {
    odoo_url: settings['odoo.url'] || '',
    odoo_db: settings['odoo.db'] || '',
    odoo_user: settings['odoo.user'] || 'admin',
    auto_sync: settings['sync.auto'] === '1',
    has_password: (settings['odoo.password'] || '').length > 0,
    connected: settings['odoo.connected'] === '1',
  };
}

function publicSync(settings) {
  return {
    last_at: Number(settings['sync.last_at'] || 0),
    status: settings['sync.last_status'] || 'belum',
    message: settings['sync.last_message'] || '',
    auto: settings['sync.auto'] === '1',
  };
}

function recordFromRow(row) {
  let data = {};
  try {
    const parsed = JSON.parse(row.data || '{}');
    if (parsed && typeof parsed === 'object' && !Array.isArray(parsed)) data = parsed;
  } catch {
    data = {};
  }
  return {
    id: row.id,
    collection: row.collection,
    odoo_id: row.odoo_id || null,
    data,
    updated_at: Number(row.updated_at || 0),
    dirty: Number(row.dirty) === 1,
  };
}

// ---------------------------------------------------------------------------
// Handler API
// ---------------------------------------------------------------------------

async function handleLogin(request, env) {
  let body;
  try {
    body = await request.json();
  } catch {
    return problem(400, 'invalid_json', 'Isi permintaan bukan JSON.');
  }
  const identifier = String(body?.identifier || '').trim();
  const password = String(body?.password || '');
  if (!identifier || !password) return problem(400, 'missing_credentials', 'Isi nama pengguna dan kata sandi.');

  const settings = await loadSettings(env);
  const odoo = await odooLogin(env, settings);
  if (!odoo.ok) {
    // Mode luring: cocokkan dengan kredensial terakhir yang berhasil.
    const cachedLogin = settings['auth.login'] || 'admin';
    const salt = settings['auth.salt'] || '';
    const expected = settings['auth.hash'] || '';
    const hash = salt ? await pbkdf2(password, salt) : '';
    if (identifier.toLowerCase() !== cachedLogin.toLowerCase() || !expected || !sameText(hash, expected)) {
      return problem(401, 'unauthenticated', `Masuk ditolak (Odoo: ${odoo.message}).`);
    }
  }

  const login = odoo.ok ? String((await env.DB.prepare("SELECT value FROM settings WHERE key = 'auth.login'").first())?.value || identifier) : identifier;
  const role = login.toLowerCase() === 'admin' || identifier.toLowerCase() === 'admin' ? 'admin' : 'semut';
  const name = odoo.name || login;
  const token = randomToken();
  const now = Date.now();
  await env.DB.prepare(
    'INSERT INTO sessions (token, login, name, role, expires_at, created_at) VALUES (?, ?, ?, ?, ?, ?)',
  )
    .bind(token, login, name, role, now + SESSION_TTL_MS, now)
    .run();

  if (odoo.ok) {
    await env.DB.prepare("DELETE FROM sessions WHERE expires_at < ?").bind(now).run();
  }

  return jsonBody({
    token,
    user: { login, name, role },
    odoo: { connected: odoo.ok, message: odoo.ok ? 'Tersambung ke Odoo.' : odoo.message },
  });
}

async function handleState(request, env, ctx) {
  const session = await currentSession(request, env);
  if (!session) return problem(401, 'unauthenticated', 'Sesi berakhir. Masuk lagi.');

  const settings = await loadSettings(env);
  const counts = {};
  const rows = await env.DB.prepare(
    'SELECT collection, COUNT(*) AS total FROM records WHERE deleted = 0 GROUP BY collection',
  ).all();
  for (const row of rows.results || []) counts[row.collection] = Number(row.total || 0);
  const pending = await env.DB.prepare("SELECT COUNT(*) AS total FROM outbox WHERE status = 'pending'").first();

  if (ctx && settings['sync.auto'] === '1') ctx.waitUntil(maybeAutoSync(env));

  return jsonBody({
    user: { login: session.login, name: session.name, role: session.role },
    menus: menusForRole(session.role),
    counts,
    pending: Number(pending?.total || 0),
    settings: publicSettings(settings),
    sync: publicSync(settings),
  });
}

async function handleSeed(request, env) {
  const session = await currentSession(request, env);
  if (!session) return problem(401, 'unauthenticated', 'Sesi berakhir. Masuk lagi.');
  if (session.role !== 'admin') return problem(403, 'forbidden', 'Hanya admin yang boleh mengisi data awal.');
  const result = await seedMissingRecords(env);
  const theater = await seedTheaterState(env);
  return jsonBody({ ok: true, ...result, theater, at: new Date().toISOString() });
}

async function handleRecords(request, env, url) {
  const session = await currentSession(request, env);
  if (!session) return problem(401, 'unauthenticated', 'Sesi berakhir. Masuk lagi.');

  if (request.method === 'GET') {
    const collection = String(url.searchParams.get('collection') || '').trim();
    if (collection && !COLLECTIONS.has(collection)) return problem(400, 'unknown_collection', 'Koleksi tidak dikenal.');
    const rows = collection
      ? await env.DB.prepare(
          'SELECT * FROM records WHERE deleted = 0 AND collection = ? ORDER BY updated_at DESC LIMIT 300',
        )
          .bind(collection)
          .all()
      : await env.DB.prepare('SELECT * FROM records WHERE deleted = 0 ORDER BY updated_at DESC LIMIT 300').all();
    return jsonBody({ items: (rows.results || []).map(recordFromRow) });
  }

  if (request.method === 'POST') {
    let body;
    try {
      body = await request.json();
    } catch {
      return problem(400, 'invalid_json', 'Isi permintaan bukan JSON.');
    }
    const collection = String(body?.collection || '').trim();
    if (!COLLECTIONS.has(collection)) return problem(400, 'unknown_collection', 'Koleksi tidak dikenal.');
    const data = body?.data;
    if (!data || typeof data !== 'object' || Array.isArray(data)) {
      return problem(400, 'invalid_data', 'Data harus berupa objek.');
    }
    const serialized = JSON.stringify(data);
    if (new TextEncoder().encode(serialized).length > MAX_PAYLOAD_BYTES) {
      return problem(413, 'payload_too_large', 'Data melebihi 48 KB.');
    }

    const now = Date.now();
    let id = String(body?.id || '').trim();
    const existing = id
      ? await env.DB.prepare('SELECT * FROM records WHERE id = ?').bind(id).first()
      : null;

    if (existing) {
      if (existing.collection !== collection) return problem(409, 'collection_mismatch', 'Koleksi catatan tidak cocok.');
      await env.DB.prepare('UPDATE records SET data = ?, updated_at = ?, dirty = 1, deleted = 0 WHERE id = ?')
        .bind(serialized, now, id)
        .run();
    } else {
      if (!id) id = crypto.randomUUID();
      await env.DB.prepare(
        'INSERT INTO records (id, collection, odoo_id, data, created_at, updated_at, dirty, deleted) VALUES (?, ?, NULL, ?, ?, ?, 1, 0)',
      )
        .bind(id, collection, serialized, now, now)
        .run();
    }

    if (existing) {
      await env.DB.prepare("DELETE FROM outbox WHERE record_id = ? AND op = 'upsert' AND status = 'pending'")
        .bind(id)
        .run();
    }
    await env.DB.prepare(
      "INSERT INTO outbox (record_id, collection, op, odoo_id, status, created_at) VALUES (?, ?, 'upsert', ?, 'pending', ?)",
    )
      .bind(id, collection, existing?.odoo_id || null, now)
      .run();

    const row = await env.DB.prepare('SELECT * FROM records WHERE id = ?').bind(id).first();
    return jsonBody({ record: recordFromRow(row) });
  }

  return problem(405, 'method_not_allowed', 'Metode tidak didukung.');
}

async function handleDelete(request, env, id) {
  const session = await currentSession(request, env);
  if (!session) return problem(401, 'unauthenticated', 'Sesi berakhir. Masuk lagi.');
  const record = await env.DB.prepare('SELECT * FROM records WHERE id = ?').bind(id).first();
  if (!record) return problem(404, 'not_found', 'Catatan tidak ditemukan.');

  await env.DB.prepare("DELETE FROM outbox WHERE record_id = ? AND op = 'upsert'").bind(id).run();
  if (record.odoo_id) {
    await env.DB.prepare('UPDATE records SET deleted = 1, dirty = 1, updated_at = ? WHERE id = ?')
      .bind(Date.now(), id)
      .run();
    await env.DB.prepare(
      "INSERT INTO outbox (record_id, collection, op, odoo_id, status, created_at) VALUES (?, ?, 'delete', ?, 'pending', ?)",
    )
      .bind(id, record.collection, record.odoo_id, Date.now())
      .run();
  } else {
    await env.DB.prepare('DELETE FROM records WHERE id = ?').bind(id).run();
  }
  return jsonBody({ ok: true });
}

async function handleSync(request, env) {
  const session = await currentSession(request, env);
  if (!session) return problem(401, 'unauthenticated', 'Sesi berakhir. Masuk lagi.');
  const report = await syncNow(env);
  return jsonBody({ ...report, sync: publicSync(await loadSettings(env)) });
}

async function handleSettings(request, env) {
  const session = await currentSession(request, env);
  if (!session) return problem(401, 'unauthenticated', 'Sesi berakhir. Masuk lagi.');
  if (session.role !== 'admin') return problem(403, 'forbidden', 'Hanya admin yang boleh mengubah pengaturan.');

  if (request.method === 'GET') {
    return jsonBody({ settings: publicSettings(await loadSettings(env)) });
  }
  if (request.method !== 'PUT' && request.method !== 'POST') {
    return problem(405, 'method_not_allowed', 'Metode tidak didukung.');
  }

  let body;
  try {
    body = await request.json();
  } catch {
    return problem(400, 'invalid_json', 'Isi permintaan bukan JSON.');
  }

  const settings = await loadSettings(env);
  if (body?.odoo_url !== undefined) await setSetting(env, 'odoo.url', String(body.odoo_url).trim());
  if (body?.odoo_db !== undefined) await setSetting(env, 'odoo.db', String(body.odoo_db).trim());
  if (body?.odoo_user !== undefined) await setSetting(env, 'odoo.user', String(body.odoo_user).trim() || 'admin');
  if (body?.odoo_password) await setSetting(env, 'odoo.password', String(body.odoo_password));
  if (body?.auto_sync !== undefined) await setSetting(env, 'sync.auto', body.auto_sync ? '1' : '0');
  await setSetting(env, 'odoo.session', '');
  await setSetting(env, 'odoo.connected', '0');

  const fresh = await loadSettings(env);
  const probe = await odooLogin(env, fresh);
  if (probe.ok) {
    await setSetting(env, 'odoo.connected', '1');
  }
  const report = await syncNow(env);

  return jsonBody({
    ok: probe.ok,
    connected: probe.ok,
    message: probe.ok ? 'Odoo tersambung.' : probe.message,
    settings: publicSettings(await loadSettings(env)),
    sync: publicSync(await loadSettings(env)),
    report,
  });
}

// ---------------------------------------------------------------------------
// Proxy lama (kompatibilitas gateway /v1 dsb.)
// ---------------------------------------------------------------------------

async function proxy(request, env, url) {
  const origin = normalizeOrigin(env.SARANG_API_ORIGIN || env.SARANG_ODOO_URL || DEFAULT_ODOO_URL);
  let target;
  try {
    target = new URL(url.pathname + url.search, `${origin}/`);
  } catch (error) {
    return problem(500, 'bad_origin', `SARANG_API_ORIGIN tidak valid: ${error}`);
  }

  const headers = new Headers(request.headers);
  headers.delete('host');

  const init = { method: request.method, headers, redirect: 'manual' };
  if (request.method !== 'GET' && request.method !== 'HEAD') init.body = request.body;

  let upstream;
  try {
    upstream = await fetch(target, init);
  } catch (error) {
    return problem(502, 'upstream_unreachable', `${error}`);
  }

  const responseHeaders = new Headers(upstream.headers);
  responseHeaders.delete('content-encoding');
  responseHeaders.delete('content-length');
  responseHeaders.delete('transfer-encoding');
  responseHeaders.delete('connection');
  rewriteSetCookie(responseHeaders);

  const location = responseHeaders.get('location');
  if (location) {
    try {
      const resolved = new URL(location, target);
      if (resolved.origin === new URL(origin).origin) {
        responseHeaders.set('location', `${url.origin}${resolved.pathname}${resolved.search}`);
      }
    } catch {
      /* biarkan location apa adanya */
    }
  }

  return new Response(upstream.body, { status: upstream.status, headers: responseHeaders });
}

// ---------------------------------------------------------------------------
// Router
// ---------------------------------------------------------------------------

export default {
  async fetch(request, env, ctx) {
    const url = new URL(request.url);

    let theaterRes = null;
    try { theaterRes = await handleTheater(request, url, env); }
    catch (error) { return problem(500, 'theater_error', String(error && error.stack ? error.stack : error)); }
    if (theaterRes) return theaterRes;

    if (url.pathname === '/healthz') {
      let db = false;
      try {
        await ensureSchema(env);
        db = true;
      } catch {
        db = false;
      }
      return jsonBody({
        ok: true,
        app: 'sarang-webapp',
        db,
        default_odoo: DEFAULT_ODOO_URL,
        at: new Date().toISOString(),
      });
    }

    if (url.pathname.startsWith('/api/')) {
      try {
        await ensureSchema(env);
      } catch (error) {
        return problem(503, 'database_unavailable', `D1 belum siap: ${error}`);
      }

      try {
        if (url.pathname === '/api/auth/login' && request.method === 'POST') return handleLogin(request, env);
        if (url.pathname === '/api/auth/logout' && request.method === 'POST') {
          const token = /^Bearer\s+(.+)$/i.exec((request.headers.get('authorization') || '').trim())?.[1];
          if (token) await env.DB.prepare('DELETE FROM sessions WHERE token = ?').bind(token.trim()).run();
          return jsonBody({ ok: true });
        }
        if (url.pathname === '/api/state' && request.method === 'GET') return handleState(request, env, ctx);
        if (url.pathname === '/api/seed' && request.method === 'POST') return handleSeed(request, env);
        if (url.pathname === '/api/records') return handleRecords(request, env, url);
        if (url.pathname.startsWith('/api/records/') && request.method === 'DELETE') {
          return handleDelete(request, env, decodeURIComponent(url.pathname.slice('/api/records/'.length)));
        }
        if (url.pathname === '/api/sync' && (request.method === 'POST' || request.method === 'GET')) {
          return handleSync(request, env);
        }
        if (url.pathname === '/api/settings') return handleSettings(request, env);
        return problem(404, 'not_found', 'Rute API tidak dikenal.');
      } catch (error) {
        return problem(500, 'internal_error', String(error));
      }
    }

    if (isProxyPath(url.pathname)) return proxy(request, env, url);

    return env.ASSETS.fetch(request);
  },
};
// ---------- D1-backed theater live state (shared across Worker isolates) ----------
async function ensureChannel(env, channel) {
  channel = channel || 'live';
  await ensureSchema(env);
  const row = await env.DB.prepare('SELECT channel FROM theater_control_state WHERE channel = ?').bind(channel).first();
  if (!row) {
    await env.DB.prepare('INSERT INTO theater_control_state (channel, state, updated_at) VALUES (?,?,?)')
      .bind(channel, JSON.stringify({ updatedAt: Date.now() }), Date.now()).run();
  }
  return channel;
}

async function pushControlCommand(env, channel, command, payload, source) {
  await ensureSchema(env);
  channel = channel || 'live';
  await ensureChannel(env, channel);
  const ts = Date.now();
  const res = await env.DB.prepare('INSERT INTO theater_commands (channel, command, payload, source, ts) VALUES (?,?,?,?,?)')
    .bind(channel, command, JSON.stringify(payload || {}), source || 'sarang', ts).run();
  const id = res?.meta?.last_row_id;
  return { id, command, payload: payload || {}, source: source || 'sarang', ts };
}

async function pollControlCommands(env, channel, since) {
  await ensureSchema(env);
  channel = channel || 'live';
  const rows = await env.DB.prepare('SELECT id, command, payload, source, ts FROM theater_commands WHERE channel = ? AND id > ? ORDER BY id ASC')
    .bind(channel, Number(since) || 0).all();
  const commands = (rows?.results || []).map((r) => ({
    id: r.id,
    command: r.command,
    payload: safeJson(r.payload, {}),
    source: r.source,
    ts: r.ts,
  }));
  const cursor = commands.length ? commands[commands.length - 1].id : (Number(since) || 0);
  return { commands, cursor };
}

async function getControlState(env, channel) {
  await ensureSchema(env);
  channel = channel || 'live';
  await ensureChannel(env, channel);
  const row = await env.DB.prepare('SELECT state FROM theater_control_state WHERE channel = ?').bind(channel).first();
  return safeJson(row?.state, { updatedAt: Date.now() });
}

async function setControlState(env, channel, state) {
  await ensureSchema(env);
  channel = channel || 'live';
  await ensureChannel(env, channel);
  const row = await env.DB.prepare('SELECT state FROM theater_control_state WHERE channel = ?').bind(channel).first();
  const previous = safeJson(row?.state, {});
  const merge = (base, patch) => {
    if (!patch || typeof patch !== 'object' || Array.isArray(patch)) return patch;
    const out = base && typeof base === 'object' && !Array.isArray(base) ? { ...base } : {};
    for (const [key, value] of Object.entries(patch)) {
      if (value === undefined) continue;
      if (value && typeof value === 'object' && !Array.isArray(value) && out[key] && typeof out[key] === 'object' && !Array.isArray(out[key])) {
        out[key] = merge(out[key], value);
      } else {
        out[key] = value;
      }
    }
    return out;
  };
  const incoming = state && typeof state === 'object' ? state : {};
  const editorKeys = new Set(['editorLayout', 'editorOverrides', 'editorSettings', 'updatedAt']);
  // The theater editor autosaves a full display snapshot on load. Its stale
  // scene/quote fields must not roll back a live product, host or session.
  const editorSnapshot = (incoming.editorLayout !== undefined || incoming.editorOverrides !== undefined)
    && incoming.liveSessionId === undefined
    && incoming.hostStatus === undefined
    && incoming.currentProduct === undefined;
  const next = { ...previous };
  for (const [key, value] of Object.entries(incoming)) {
    if (key === 'updatedAt' || value === undefined) continue;
    if (editorSnapshot && !editorKeys.has(key)) continue;
    if (key === 'editorSettings') {
      // Panel editors can autosave an empty snapshot before the server state
      // finishes loading. Never let that erase the live product/scene settings.
      if (value && typeof value === 'object' && !Array.isArray(value) && Object.keys(value).length) {
        next.editorSettings = merge(previous.editorSettings, value);
      }
      continue;
    }
    if (key === 'editorLayout' && Array.isArray(value)) {
      next.editorLayout = value;
      continue;
    }
    if (key === 'editorOverrides' && value && typeof value === 'object') {
      next.editorOverrides = value;
      continue;
    }
    next[key] = merge(previous[key], value);
  }
  next.updatedAt = Date.now();
  await env.DB.prepare('UPDATE theater_control_state SET state = ?, updated_at = ? WHERE channel = ?')
    .bind(JSON.stringify(next), next.updatedAt, channel).run();
  return next;
}

async function getGiftQueue(env, channel) {
  await ensureSchema(env);
  channel = channel || 'live';
  const rows = await env.DB.prepare('SELECT id, username, nickname, avatar, gift_name, diamonds, tier, ts FROM theater_gift_queue WHERE channel = ? ORDER BY id ASC')
    .bind(channel).all();
  return (rows?.results || []).map((r) => ({
    id: r.id, username: r.username, nickname: r.nickname, avatar: r.avatar,
    giftName: r.gift_name, diamonds: r.diamonds, tier: r.tier, served: false, ts: r.ts,
  }));
}

async function enqueueGift(env, channel, item) {
  await ensureSchema(env);
  channel = channel || 'live';
  const ts = Date.now();
  const res = await env.DB.prepare('INSERT INTO theater_gift_queue (channel, username, nickname, avatar, gift_name, diamonds, tier, ts) VALUES (?,?,?,?,?,?,?,?)')
    .bind(channel, item.username, item.nickname || '', item.avatar || '', item.giftName, item.diamonds || 1, item.tier || 1, ts).run();
  const id = res?.meta?.last_row_id;
  return { id, username: item.username, nickname: item.nickname || '', avatar: item.avatar || '', giftName: item.giftName, diamonds: item.diamonds || 1, tier: item.tier || 1, served: false, ts };
}

async function serveGift(env, channel, id) {
  await ensureSchema(env);
  channel = channel || 'live';
  const row = await env.DB.prepare('SELECT id, username, nickname, avatar, gift_name, diamonds, tier, ts FROM theater_gift_queue WHERE channel = ? AND id = ?')
    .bind(channel, Number(id)).first();
  if (!row) return null;
  await env.DB.prepare('DELETE FROM theater_gift_queue WHERE channel = ? AND id = ?').bind(channel, Number(id)).run();
  return { id: row.id, username: row.username, nickname: row.nickname, avatar: row.avatar, giftName: row.gift_name, diamonds: row.diamonds, tier: row.tier, served: true, ts: row.ts };
}

async function getCoinDrive(env, channel) {
  await ensureSchema(env);
  channel = channel || 'live';
  const row = await env.DB.prepare('SELECT coins, new_viewers, updated_at FROM theater_coin_drive WHERE channel = ?').bind(channel).first();
  if (!row) return { coins: 0, newViewers: 0, updatedAt: Date.now() };
  return { coins: row.coins, newViewers: row.new_viewers, updatedAt: row.updated_at };
}

async function addCoin(env, channel, amount) {
  await ensureSchema(env);
  channel = channel || 'live';
  const now = Date.now();
  const existing = await env.DB.prepare('SELECT coins, new_viewers FROM theater_coin_drive WHERE channel = ?').bind(channel).first();
  if (existing) {
    await env.DB.prepare('UPDATE theater_coin_drive SET coins = coins + ?, updated_at = ? WHERE channel = ?').bind(amount, now, channel).run();
  } else {
    await env.DB.prepare('INSERT INTO theater_coin_drive (channel, coins, new_viewers, updated_at) VALUES (?,?,?,?)').bind(channel, amount, 0, now).run();
  }
  return getCoinDrive(env, channel);
}

async function getLiveFeed(env, channel, since) {
  await ensureSchema(env);
  channel = channel || 'live';
  const rows = await env.DB.prepare('SELECT seq, type, subject, data, ts FROM theater_live_events WHERE channel = ? AND seq > ? ORDER BY seq ASC')
    .bind(channel, Number(since) || 0).all();
  const items = (rows?.results || []).map((r) => ({ seq: r.seq, type: r.type, subject: r.subject, data: safeJson(r.data, {}), ts: r.ts }));
  const cursor = items.length ? items[items.length - 1].seq : (Number(since) || 0);
  return { items, cursor };
}

async function pushLiveEvent(env, channel, event) {
  await ensureSchema(env);
  channel = channel || 'live';
  const ts = Date.now();
  const res = await env.DB.prepare('INSERT INTO theater_live_events (channel, type, subject, data, ts) VALUES (?,?,?,?,?)')
    .bind(channel, event.type, event.subject || '', JSON.stringify(event.data || {}), ts).run();
  const seq = res?.meta?.last_row_id;
  return { ...event, seq, ts };
}

function safeJson(value, fallback) {
  try { return value ? JSON.parse(value) : fallback; } catch { return fallback; }
}

// ---------------------------------------------------------------------------
// Persisted theater live sessions (D1 + best-effort Odoo)
// ---------------------------------------------------------------------------

function theaterSessionRow(row) {
  if (!row) return null;
  return {
    id: row.id,
    channel: row.channel,
    name: row.name,
    brand: row.brand,
    state: row.state,
    hostStatus: row.host_status,
    currentProduct: row.current_product_id
      ? { id: row.current_product_id, name: row.current_product_name, detail: row.current_product_detail }
      : null,
    tiktokUsername: row.tiktok_username,
    giftCount: Number(row.gift_count || 0),
    diamondCount: Number(row.diamond_count || 0),
    odooId: row.odoo_id || null,
    startedAt: row.started_at || null,
    endedAt: row.ended_at || null,
    createdAt: row.created_at,
    updatedAt: row.updated_at,
  };
}

async function loadOdooSettings(env) {
  await ensureSchema(env);
  const keys = ['odoo.url', 'odoo.db', 'odoo.user', 'odoo.password', 'odoo.session'];
  const out = {};
  for (const key of keys) {
    const row = await env.DB.prepare('SELECT value FROM settings WHERE key = ?').bind(key).first();
    out[key] = row?.value || '';
  }
  if (!out['odoo.url']) out['odoo.url'] = env.SARANG_ODOO_URL || '';
  if (!out['odoo.user']) out['odoo.user'] = 'admin';
  if (!out['odoo.password']) out['odoo.password'] = 'admin';
  return out;
}

async function syncTheaterSessionToOdoo(env, session) {
  try {
    const settings = await loadOdooSettings(env);
    if (!settings['odoo.url'] || !settings['odoo.db']) return null;
    const state = session.state === 'live' ? 'live' : session.state === 'ended' ? 'ended' : 'draft';
    const payload = {
      name: session.name || session.channel || 'Live session',
      brand: session.brand || 'lokal',
      channel: session.channel,
      state,
      tiktok_username: session.tiktokUsername || '',
      live_since: session.startedAt ? new Date(session.startedAt).toISOString().slice(0, 19).replace('T', ' ') : false,
      scene_name: session.currentProduct?.name || '',
      version: 1,
    };
    if (session.odooId) {
      await odooCall(env, settings, 'sarang.theater', 'write', [[session.odooId], payload]);
      return session.odooId;
    }
    const id = await odooCall(env, settings, 'sarang.theater', 'create', [payload]);
    return Number(id) || session.odooId;
  } catch {
    return null;
  }
}

async function createTheaterSession(env, input) {
  await ensureSchema(env);
  const id = `ts_${Date.now()}_${Math.random().toString(36).slice(2, 8)}`;
  const now = Date.now();
  const channel = input.channel || 'live';
  const session = {
    id,
    channel,
    name: input.name || `Live ${new Date(now).toISOString()}`,
    brand: input.brand || 'lokal',
    state: input.state || 'draft',
    hostStatus: input.hostStatus || 'offline',
    currentProduct: null,
    tiktokUsername: input.tiktokUsername || '',
    giftCount: 0,
    diamondCount: 0,
    odooId: null,
    startedAt: input.state === 'live' ? now : null,
    endedAt: null,
    createdAt: now,
    updatedAt: now,
  };
  await env.DB.prepare(
    `INSERT INTO theater_sessions (id,channel,name,brand,state,host_status,tiktok_username,gift_count,diamond_count,started_at,created_at,updated_at) VALUES (?,?,?,?,?,?,?,?,?,?,?,?)`,
  )
    .bind(session.id, session.channel, session.name, session.brand, session.state, session.hostStatus, session.tiktokUsername, 0, 0, session.startedAt, session.createdAt, session.updatedAt)
    .run();
  const odooId = await syncTheaterSessionToOdoo(env, session);
  if (odooId) {
    session.odooId = odooId;
    await env.DB.prepare('UPDATE theater_sessions SET odoo_id = ? WHERE id = ?').bind(odooId, id).run();
  }
  return session;
}

async function getTheaterSession(env, id) {
  await ensureSchema(env);
  const row = await env.DB.prepare('SELECT * FROM theater_sessions WHERE id = ?').bind(id).first();
  return theaterSessionRow(row);
}

async function getCurrentTheaterSession(env, channel = 'live') {
  await ensureSchema(env);
  let row = await env.DB.prepare(`SELECT * FROM theater_sessions WHERE channel = ? ORDER BY updated_at DESC LIMIT 1`).bind(channel).first();
  return theaterSessionRow(row);
}

async function updateTheaterSession(env, id, patch) {
  await ensureSchema(env);
  const existing = await getTheaterSession(env, id);
  if (!existing) return null;
  const now = Date.now();
  const next = { ...existing, ...patch, updatedAt: now };
  if (patch.currentProduct !== undefined) next.currentProduct = patch.currentProduct;
  if (patch.state === 'live' && !existing.startedAt && !next.startedAt) next.startedAt = now;
  if (patch.state === 'ended') next.endedAt = now;
  await env.DB.prepare(
    `UPDATE theater_sessions SET channel=?,name=?,brand=?,state=?,host_status=?,current_product_id=?,current_product_name=?,current_product_detail=?,tiktok_username=?,gift_count=?,diamond_count=?,started_at=?,ended_at=?,updated_at=? WHERE id=?`,
  )
    .bind(
      next.channel, next.name, next.brand, next.state, next.hostStatus,
      next.currentProduct?.id ?? null, next.currentProduct?.name ?? null, next.currentProduct?.detail ?? null,
      next.tiktokUsername, next.giftCount, next.diamondCount, next.startedAt, next.endedAt, next.updatedAt, id,
    )
    .run();
  const odooId = await syncTheaterSessionToOdoo(env, next);
  if (odooId && !next.odooId) {
    next.odooId = odooId;
    await env.DB.prepare('UPDATE theater_sessions SET odoo_id = ? WHERE id = ?').bind(odooId, id).run();
  }
  return next;
}

async function endTheaterSession(env, id) {
  return updateTheaterSession(env, id, { state: 'ended', hostStatus: 'offline' });
}

async function pushTheaterProduct(env, sessionId, product) {
  await ensureSchema(env);
  const session = await getTheaterSession(env, sessionId);
  if (!session) return null;
  const now = Date.now();
  await env.DB.prepare(`INSERT INTO theater_product_pushes (session_id,product_id,product_name,payload,pushed_at) VALUES (?,?,?,?,?)`)
    .bind(sessionId, product.id ?? null, product.name, JSON.stringify(product), now)
    .run();
  const updated = await updateTheaterSession(env, sessionId, {
    currentProduct: { id: product.id ?? null, name: product.name, detail: product.detail || product.description || '' },
    state: session.state === 'draft' ? 'live' : session.state,
  });
  if (updated) {
    const state = await getControlState(env, updated.channel);
    const settings = state?.editorSettings && typeof state.editorSettings === 'object'
      ? { ...state.editorSettings }
      : {};
    settings.product = {
      name: product.name,
      price: product.price ?? null,
      cta: product.cta || settings.product?.cta || 'QUOTE',
      notes: product.detail || product.description || '',
      variant: product.variant || settings.product?.variant || 'EDP',
      image: product.image || product.imageUrl || '',
      visible: true,
    };
    settings.scene = 'result';
    await setControlState(env, updated.channel, {
      ...state,
      scene: 'result',
      status: 'product',
      quoteName: product.name,
      quotePrice: product.price ?? null,
      quoteDetail: product.detail || product.description || '',
      currentProduct: updated.currentProduct,
      liveSessionId: updated.id,
      hostStatus: updated.hostStatus,
      editorSettings: settings,
    });
  }
  return { session: updated, product };
}

async function updateSessionAggregates(env, channel, giftDelta, diamondCount) {
  try {
    const session = await getCurrentTheaterSession(env, channel);
    if (!session) return;
    await updateTheaterSession(env, session.id, {
      giftCount: Number(session.giftCount || 0) + Number(giftDelta || 0),
      diamondCount,
    });
  } catch {
    /* best-effort */
  }
}

async function addNewViewers(env, channel, amount = 1) {
  await ensureSchema(env);
  channel = channel || 'live';
  const now = Date.now();
  const existing = await env.DB.prepare('SELECT channel FROM theater_coin_drive WHERE channel = ?').bind(channel).first();
  if (existing) {
    await env.DB.prepare('UPDATE theater_coin_drive SET new_viewers = new_viewers + ?, updated_at = ? WHERE channel = ?')
      .bind(Number(amount) || 1, now, channel).run();
  } else {
    await env.DB.prepare('INSERT INTO theater_coin_drive (channel, coins, new_viewers, updated_at) VALUES (?,?,?,?)')
      .bind(channel, 0, Number(amount) || 1, now).run();
  }
  return getCoinDrive(env, channel);
}

async function handleTheater(req, url, env) {
  const path = url.pathname;
  const method = req.method;

  // Host auth gating for persisted live-session control.
  if (path.startsWith('/api/theater/')) {
    const session = await currentSession(req, env);
    if (!session) return problem(401, 'unauthenticated', 'Login host diperlukan.');
  }

  // Product catalog used by the Flutter Live Console. The site has no Odoo
  // upstream, so serve the local D1 catalog instead of proxying to a 404.
  if (path === '/v1/products' && method === 'GET') {
    await ensureSchema(env);
    const limit = Math.max(1, Math.min(200, Number(url.searchParams.get('limit') || 50)));
    const query = (url.searchParams.get('q') || '').trim().toLowerCase();
    const category = (url.searchParams.get('category') || '').trim().toLowerCase();
    const rows = await env.DB.prepare("SELECT id, data FROM records WHERE collection = 'produk' AND deleted = 0 ORDER BY updated_at DESC LIMIT 300").all();
    const items = (rows?.results || []).map((row, index) => {
      let data = {};
      try { data = JSON.parse(row.data || '{}'); } catch { data = {}; }
      return {
        id: index + 1,
        name: data.name || 'Produk',
        code: data.sku || null,
        price: Number(data.amount || 0),
        currency: 'Rp',
        category: data.category || null,
        description: data.description || null,
        cta: 'ORDER',
        active: true,
      };
    }).filter((item) => (!query || item.name.toLowerCase().includes(query))
      && (!category || String(item.category || '').toLowerCase() === category))
      .slice(0, limit);
    return json(200, { items, nextCursor: null });
  }

  // health
  if (path === '/api/health' && method === 'GET') {
    return json(200, { ok: true, service: 'sarang-theater', brand: 'lokal', products: 0, themes: 0, uptimeMs: 0, live: { enabled: false, connected: false } });
  }

  // control POST (push command)
  if (path === '/control' && method === 'POST') {
    const body = await readBody(req);
    const chName = body.channel ?? 'live';
    const cmd = await pushControlCommand(env, chName, body.command ?? 'chat', body.payload ?? {}, body.source ?? 'sarang');
    return json(200, { ok: true, command: cmd });
  }
  // control GET (poll)
  if (path === '/control' && method === 'GET') {
    const chName = url.searchParams.get('channel') ?? 'live';
    const since = Number(url.searchParams.get('since') ?? 0);
    const { commands, cursor } = await pollControlCommands(env, chName, since);
    return json(200, { commands, cursor });
  }
  // control/state POST
  if (path === '/control/state' && method === 'POST') {
    const body = await readBody(req);
    const chName = body.channel ?? 'live';
    await setControlState(env, chName, body.state ?? body);
    return json(200, { ok: true });
  }
  // control/state GET
  if (path === '/control/state' && method === 'GET') {
    const chName = url.searchParams.get('channel') ?? 'live';
    const state = await getControlState(env, chName);
    return json(200, state);
  }
  // compat /api/control/state
  if (path === '/api/control/state' && method === 'POST') {
    const body = await readBody(req);
    const chName = body.channel ?? 'live';
    await setControlState(env, chName, body.state ?? body);
    return json(200, { ok: true });
  }
  if (path === '/api/control/state' && method === 'GET') {
    const chName = url.searchParams.get('channel') ?? 'live';
    const state = await getControlState(env, chName);
    return json(200, state);
  }

  // gift-queue GET
  if (path === '/api/gift-queue' && method === 'GET') {
    const name = url.searchParams.get('channel') ?? 'live';
    const items = await getGiftQueue(env, name);
    return json(200, { ok: true, channel: name, items, queue: items });
  }
  // gift-queue POST (enqueue)
  if (path === '/api/gift-queue' && method === 'POST') {
    const body = await readBody(req);
    const name = body.channel ?? 'live';
    const item = await enqueueGift(env, name, {
      username: body.username ?? 'viewer_demo',
      nickname: body.nickname ?? '',
      avatar: body.avatar ?? '',
      giftName: body.giftName ?? 'Simulasi',
      diamonds: body.diamonds ?? 1,
      tier: body.tier ?? 1,
    });
    const chName = name;
    await pushControlCommand(env, chName, 'gift', { tier: item.tier, username: item.username, nickname: item.nickname, avatar: item.avatar, giftName: item.giftName, diamonds: item.diamonds, queueId: item.id }, 'sarang');
    const cd = await addCoin(env, name, item.diamonds || 1);
    await updateSessionAggregates(env, name, 1, cd.coins);
    return json(200, { ok: true, item });
  }
  // gift-queue/serve POST
  if (path === '/api/gift-queue/serve' && method === 'POST') {
    const body = await readBody(req);
    const name = body.channel ?? 'live';
    const served = await serveGift(env, name, body.id);
    if (!served) return json(404, { error: 'Antrian tidak ditemukan' });
    await pushControlCommand(env, name, 'serveGift', { id: served.id, tier: served.tier, username: served.username }, 'sarang');
    const cd = await getCoinDrive(env, name);
    await updateSessionAggregates(env, name, 0, cd.coins);
    return json(200, { ok: true, served });
  }
  // coin-drive state GET
  if (path === '/api/coin-drive/state' && method === 'GET') {
    const name = url.searchParams.get('channel') ?? 'live';
    const cd = await getCoinDrive(env, name);
    const queue = await getGiftQueue(env, name);
    const byUser = new Map();
    for (const item of queue) {
      const key = String(item.username || 'viewer').replace(/^@/, '');
      byUser.set(key, (byUser.get(key) || 0) + Number(item.diamonds || 0));
    }
    const leaderboard = [...byUser.entries()]
      .sort((a, b) => b[1] - a[1])
      .slice(0, 5)
      .map(([username, coins], index) => ({ rank: index + 1, username, coins }));
    const goal = 50;
    const progress = Number(cd.coins || 0);
    const percent = Math.min(100, Math.round((progress / goal) * 100));
    return json(200, { ok: true, ...cd, goal, progress, percent, remaining: Math.max(0, goal - progress), leaderboard });
  }

  // live-events (console polling)
  if (path === '/api/live-events' && method === 'GET') {
    const name = url.searchParams.get('channel') ?? 'live';
    const since = Number(url.searchParams.get('since') ?? 0);
    const { items, cursor } = await getLiveFeed(env, name, since);
    return json(200, { ok: true, channel: name, items, events: items, cursor });
  }
  // mock TikTok live simulation
  if (path === '/api/live/simulate' && method === 'POST') {
    const body = await readBody(req);
    const name = body.channel ?? 'live';
    const count = Math.max(1, Math.min(10, Number(body.count ?? 5)));
    const users = ['viewer_demo', 'sari_live', 'budi_99', 'nina_parfum', 'raka_kopi'];
    const comments = ['kopi dingin', 'marbella', '2', 'QUOTE COFFEE', '1', 'parfum rose', 'EDP', 'QUOTE MARBELLA'];
    const generated = [];
    let simulatedGifts = 0;
    let simulatedViewers = 0;
    for (let i = 0; i < count; i++) {
      const roll = Math.random();
      let event;
      if (roll < 0.55) {
        const username = users[Math.floor(Math.random() * users.length)];
        const comment = comments[Math.floor(Math.random() * comments.length)];
        event = await pushLiveEvent(env, name, { type: 'comment', subject: username, data: { comment, avatar: '' } });
        await pushControlCommand(env, name, 'chat', { username, comment, avatar: '' }, 'tiktok-mock');
      } else if (roll < 0.8) {
        const username = users[Math.floor(Math.random() * users.length)];
        const giftName = ['Rose', 'Coffee', 'Diamond'][Math.floor(Math.random() * 3)];
        const diamonds = [1, 5, 10][Math.floor(Math.random() * 3)];
        const item = await enqueueGift(env, name, { username, nickname: username, avatar: '', giftName, diamonds, tier: diamonds >= 10 ? 3 : diamonds >= 5 ? 2 : 1 });
        event = await pushLiveEvent(env, name, { type: 'gift', subject: username, data: { giftName, diamonds, tier: item.tier } });
        await pushControlCommand(env, name, 'gift', { tier: item.tier, username, nickname: username, avatar: '', giftName, diamonds, queueId: item.id }, 'tiktok-mock');
        await addCoin(env, name, diamonds);
        simulatedGifts += 1;
      } else {
        const username = users[Math.floor(Math.random() * users.length)];
        event = await pushLiveEvent(env, name, { type: 'join', subject: username, data: { message: 'bergabung ke LIVE' } });
        await pushControlCommand(env, name, 'chat', { username, comment: 'halo semua', avatar: '' }, 'tiktok-mock');
        simulatedViewers += 1;
      }
      generated.push(event);
    }
    if (simulatedViewers) await addNewViewers(env, name, simulatedViewers);
    const cd = await getCoinDrive(env, name);
    await updateSessionAggregates(env, name, simulatedGifts, cd.coins);
    return json(200, { ok: true, channel: name, count: generated.length, items: generated });
  }
  // live status
  if (path === '/api/live/status' && method === 'GET') {
    return json(200, { ok: true, supported: false, live: { enabled: false, connected: false, reason: 'Connector TikTok tidak aktif di Worker; mode simulasi konsol.' } });
  }
  // capabilities
  if (path === '/api/capabilities' && method === 'GET') {
    return json(200, { ok: true, theater: true });
  }

  // -----------------------------------------------------------------------
  // Persisted theater live sessions
  // -----------------------------------------------------------------------
  if (!env?.DB) {
    if (path.startsWith('/api/theater/sessions')) {
      return json(503, { error: 'Binding D1 `DB` belum terpasang.' });
    }
  }

  if (path === '/api/theater/sessions' && method === 'POST') {
    const body = await readBody(req);
    const session = await createTheaterSession(env, body || {});
    const chName = session.channel;
    const state = await getControlState(env, chName);
    await setControlState(env, chName, { ...state, liveSessionId: session.id, currentProduct: session.currentProduct, hostStatus: session.hostStatus });
    return json(201, { ok: true, session });
  }

  if (path === '/api/theater/sessions/current' && method === 'GET') {
    const channel = url.searchParams.get('channel') || 'live';
    const session = await getCurrentTheaterSession(env, channel);
    return json(200, { ok: true, session });
  }

  const sessionMatch = path.match(/^\/api\/theater\/sessions\/([^/]+)$/);
  if (sessionMatch && method === 'GET') {
    const session = await getTheaterSession(env, decodeURIComponent(sessionMatch[1]));
    if (!session) return json(404, { error: 'Sesi tidak ditemukan' });
    return json(200, { ok: true, session });
  }
  if (sessionMatch && (method === 'PATCH' || method === 'PUT')) {
    const id = decodeURIComponent(sessionMatch[1]);
    const body = await readBody(req);
    const session = await updateTheaterSession(env, id, body || {});
    if (!session) return json(404, { error: 'Sesi tidak ditemukan' });
    const chName = session.channel;
    const state = await getControlState(env, chName);
    await setControlState(env, chName, { ...state, liveSessionId: session.id, currentProduct: session.currentProduct, hostStatus: session.hostStatus });
    return json(200, { ok: true, session });
  }

  const endMatch = path.match(/^\/api\/theater\/sessions\/([^/]+)\/end$/);
  if (endMatch && method === 'POST') {
    const id = decodeURIComponent(endMatch[1]);
    const session = await endTheaterSession(env, id);
    if (!session) return json(404, { error: 'Sesi tidak ditemukan' });
    const chName = session.channel;
    const state = await getControlState(env, chName);
    await setControlState(env, chName, { ...state, liveSessionId: session.id, currentProduct: session.currentProduct, hostStatus: 'offline' });
    await pushControlCommand(env, chName, 'reset', { reason: 'session-ended' }, 'sarang');
    return json(200, { ok: true, session });
  }

  const productMatch = path.match(/^\/api\/theater\/sessions\/([^/]+)\/products$/);
  if (productMatch && method === 'POST') {
    const id = decodeURIComponent(productMatch[1]);
    const body = await readBody(req);
    const product = body?.product || body || {};
    const result = await pushTheaterProduct(env, id, {
      id: product.id ?? product.product_id,
      name: product.name || product.product_name || 'Produk',
      price: product.price,
      detail: product.detail || product.description,
      description: product.description,
      category: product.category || product.family,
      cta: product.cta,
      variant: product.variant,
      image: product.image || product.imageUrl || product.modelUrl,
    });
    if (!result) return json(404, { error: 'Sesi tidak ditemukan' });
    const session = result.session;
    const chName = session.channel;
    await pushControlCommand(env, chName, 'product', { name: result.product.name, price: result.product.price, detail: result.product.detail || result.product.description, family: result.product.category, cta: 'QUOTE', sessionId: session.id }, 'sarang');
    const state = await getControlState(env, chName);
    await setControlState(env, chName, { ...state, liveSessionId: session.id, currentProduct: session.currentProduct, hostStatus: session.hostStatus });
    return json(200, { ok: true, session, product: result.product });
  }

  return null;
}

export { createTheaterSession, getTheaterSession, getCurrentTheaterSession, updateTheaterSession, endTheaterSession, pushTheaterProduct, getControlState, setControlState, pushControlCommand, pollControlCommands, currentSession };
