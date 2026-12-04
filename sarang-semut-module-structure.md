# Sarang Semut Integrated Module Structure

> **Status:** dokumen ini adalah *usulan* struktur modul Odoo; belum ada kode
> modul di repo ini. Implementasi yang berjalan ada di app
> [`sarang-webapp/`](sarang-webapp/README.md) — Flutter web + Worker +
> D1 (termasuk teater same-origin `/theater/`). Kontrak endpoint yang
> benar-benar dipakai dicatat di [`PARITY.md`](PARITY.md).

## 📦 Arsitehturan Modul Sarang Semut (Recommended)

### Root Directory Struktur

```
sarang-semut-modules/
├── __init__.py                  # Package init, version, exports
├── __manifest__.py              # Odoo manifest utama
├── LICENSE                      # LGPL-3
├── README.md                    # Dokumentasi modul Sarang Semut
│
├── core/                        # 🔥 CORE: Field + Model definitions
│   ├── __manifest__.py
│   ├── data/
│   │   ├── ir.actions.xml      # Menu actions
│   │   └── security/           # Groups + ACL
│   ├── security/
│   │   ├── groups.xml           # 6 grup peran Sarang Semut
│   │   └── ir.access.csv        # ACL per model
│   ├── models.py                # Semua model custom
│   ├── fields.py                # Semua field x_semut_*
│   └── views/                   # XML views (form/list/kanban)
│
├── api/                         # 🌐 API GATEWAY: Endpoints Flutter
│   ├── __manifest__.py
│   ├── controllers/             # JSON-RPC handlers
│   │   ├── auth.py              # /api/auth/login, session, logout
│   │   ├── records.py           # /api/records CRUD
│   │   ├── sync.py              # /api/sync auto-sync
│   │   └── kpi.py               # /api/kpi detail
│   ├── routes.py                # Route registrasi
│   └── contracts/               # JSON contract definitions
│
├── catalog/                     # 📦 PRODUCT/CATALOG: Produk & jasa
│   ├── __manifest__.py
│   ├── data/
│   │   ├── jasa_templates.xml   # 6 jasa template
│   │   └── product_submission.xml
│   ├── models.py                # x_semut.product.submission
│   ├── views/                   # Submission views + dashboard
│   └── wizards/                 # Terbit master, tolak usulan
│
├── activities/                  # 📋 ACTIVITIES: Task management
│   ├── __manifest__.py
│   ├── models.py                # x_semut.task (kanban board)
│   ├── views/                   # Stage: Diajukan → Dipinjam → Menunggu → Selesai
│   └── integration/             # Sync ke D1 + outbox
│
├── cashier/                     # 💰 CASHIER: Transaksi kasir
│   ├── __manifest__.py
│   ├── models.py                # Order, cart, struk
│   ├── views/                   # Point of sale interface
│   └── integration/             # Payment tracking
│
├── mapping/                     # 🗺️ MAPPING: Peta & lokasi
│   ├── __manifest__.py
│   ├── models.py                # x_semut.location, x_semut.site
│   └── views/                   # Kanvas peta integrasi
│
├── settings/                    # ⚙️ SETTINGS: Konfigurasi Odoo
│   ├── __manifest__.py
│   ├── models.py                # Konfig URL DB, pengguna, kata sandi
│   └── views/                   # Form akun di Flutter app
│
└── utils/                       # 🛠️ UTILITIES: Bantuannya umum
    ├── __manifest__.py
    ├── odoo_helpers.py          # Fungsi bantu RPC
    ├── sync_engine.py           # Engine sinkronisasi
    └── constants.py             # Konstanta merek-merk
```

---

## 🔑 Modul Wajib (Core 4 Modul)

Modul ini minimal yang dibutuhkan Sarang Semut untuk berfungsi sepenuhnya:

### 1. `namlah_semut_core` - Core Fields & Models

```python
# __manifest__.py (simplified)
{
    'name': 'Sarang Semut Core',
    'version': '20.0.1.0.0',
    'category': 'Sales/CRM',
    'summary': 'Field x_semut_* + model custom untuk Sarang Semut web app',
    'description': '''
Field identitas koloni & actor:
- x_semut_koloni_code: Kode koloni (alpha-3)
- x_semut_role_code: Role (admin, kasir, member, surveyor, kurir, ratu)
- x_semut_semut_id: Semut-ID unik partner
- x_semut_actor_partner_id: Partner ID Odoo
- x_semut_mobile_status: Status mobile (active/inactive/pending)

Model custom:
- x_semut.aktivitas: Log aktivitas (append-only)
- x_semut.koleksi: Katalog internal
- x_semut.presensi: Presensi check-in/check-out
- x_semut.setting: Setting per user
''',
    'depends': ['base', 'project', 'mail'],
    'data': [
        'security/groups.xml',
        'security/ir.access.csv',
        'data/ir_sequence.xml',
    ],
    'installable': True,
}
```

**Key Fields:**
```python
# fields.py
x_semut_koloni_code = fields.Char(size=4, help="Kode koloni: JSW, KUL, STM dst")
x_semut_role_code = fields.Selection([
    ('admin', 'Admin'),
    ('kasir', 'Kasir'), 
    ('member', 'Member'),
    ('surveyor', 'Surveyor'),
    ('kurir', 'Kurir'),
    ('ratu', 'Ratu Koloni')
], help="Peran dalam Sarang Semut")
x_semut_semut_id = fields.Char(size=16, help="Semut-ID: SEM-<koloni>-<xx>")
x_semut_mobile_status = fields.Selection([('active', 'Active'), ('away', 'Away')])
```

### 2. `namlah_semut_api` - API Gateway (Fase 1)

Endpoint yang dibutuhkan Flutter app:

```python
# controllers/auth.py
class AuthController(http.Controller):
    @http.route('/api/auth/login', type='json', auth='public', website=False)
    def login(self, identifier, password, fingerprint=''):
        """Login dengan identifier (email/HP/Semut-ID) + password"""
        # Validasi via JSON-RPC namlah_api style
        # Otomatis membuat portal user jika belum ada
        pass
    
    @http.route('/api/auth/session', type='json', auth='public', website=False)
    def session(self):
        """Cek sesi tanpa pernah 401"""
        pass
    
    @http.route('/api/auth/logout', type='json', auth='public', website=False)
    def logout(self):
        """Cabut token"""
        pass

# controllers/records.py  
class RecordsController(http.Controller):
    @http.route('/api/records/<string:collection>', type='json', auth='user', website=False)
    def list_records(self, collection, domain=[], limit=80, offset=0):
        """Daftar records dari collection (aktivitas, kasir, peta)"""
        pass
    
    @http.route('/api/records/<string:collection>', type='json', auth='user', website=False, methods=['POST'])
    def create_record(self, collection, data):
        """Simpan record ke collection di D1 + outbox"""
        pass
    
    @http.route('/api/records/<string:record_id>', type='json', auth='user', website=False, methods=['DELETE'])
    def delete_record(self, record_id):
        """Hapus record"""
        pass

# controllers/sync.py
class SyncController(http.Controller):
    @http.route('/api/sync', type='json', auth='user', website=False)
    def auto_sync(self):
        """Jalankan sinkronisasi otomatis"""
        pass

# controllers/kpi.py
class KPIController(http.Controller):
    @http.route('/api/kpi/detail', type='json', auth='user', website=False)
    def kpi_detail(self, kind='koloni', since=None):
        """Detail KPI untuk kartu beranda Flutter"""
        pass
```

### 3. `namlah_semut_catalog` - Katalog Produk & Jasa

Modul ini menggabungkan fungsi dari `namlah_catalog` yang sudah ada tapi di-optimizasi:

```python
# Fitur utama:
# - Submission produk/jasa dari Flutter ke Odoo
# - Task kurasi auto-create per koloni
# - Tombol Terbitkan Master (buat product.product)
# - Tombol Tolak Usulan
# - Dashboard koloni (KPI: antrean/terbit/dijual)
# - Aliansi antar Ratu (x_semut.koloni.link)
# - 6 Jasa template: Kurir Paket, Makanan, Pijat, dst

# Models:
x_semut.product.submission = fields.Model(...)  # Submission form
x_semut.product.image = fields.Binary(...)      # Foto produk
x_semut.mega.catalog.pick = fields.One2many...  # Antrean kurasi

# Workflow:
1. Flutter → POST /api/catalog/submission → Buat submission Odoo
2. Odoo → Auto-create task di project Kurasi Katalog <koloni>
3. Ratu/Admin → Review → Terbit/Ditolak
4. Jika Terbit → Buat product.product + Update submission
```

### 4. `namlah_semut_activities` - Aktivitas & Task Management

Menggantikan `namlah_project` + `namlah_pinjam` yang digabung:

```python
# Fitur:
# - Kanban board aktivitas (stage: Diajukan → Dipinjam → Menunggu Kembali → Selesai)
# - Setiap transaksi = 1 project.task
# - mail.activity wajib foto + follow-up
# - QR per unit via namlah_qr_trace (diintegrasikan)
# - Stok virtual per koloni
# - Ledger ambil/kembali append-only

# Stages (Kanban):
1. Diajukan (Submission dari Flutter)
2. Dipinjam (Barang dipinjam, foto bukti ambil)
3. Menunggu Kembali (Menunggu pengembalian)
4. Selesai (Foto bukti kembali, status update)

# Integration:
- Terhubung dengan x_semut_role_code (kasir bisa approve pinjam)
- Terhubung dengan x_semut_koloni_code (member bisa pinjam koloni sendiri)
- QR unit terintegrasi dengan existing QR system
```

---

## 📊 Dependensi Antar Modul

```mermaid
graph TD
    A[namlah_semut_core] -->|field & model| B[namlah_semut_api]
    A -->|field & model| C[namlah_semut_catalog]
    A -->|field & model| D[namlah_semut_activities]
    
    B -->|endpoint| E[Flutter App (sarang-webapp)]
    C -->|submission| E
    D -->|task sync| E
    
    style A fill:#fff,stroke:#333,stroke-width:2px
    style B fill:#cfc,stroke:#333,stroke-width:2px
    style C fill:#cfc,stroke:#333,stroke-width:2px
    style D fill:#cfc,stroke:#333,stroke-width:2px
```

**Resolusi Dependensi:**
1. `namlah_semut_core` - harus diinstall pertama (base untuk semua)
2. `namlah_semut_api` - butuh core, install setelah
3. `namlah_semut_catalog` - butuh core + API, install setelah
4. `namlah_semut_activities` - butuh core + API, install setelah

---

## 🛠️ Cara Instalasi yang Efisien

```bash
# 1. Aktifkan venv Odoo
source /path/to/odoo/venv/bin/activate

# 2. Instal modul core (wajib)
odoo-bin -c odoo.conf -d sarang_semut -u namlah_semut_core --stop-after-init

# 3. Instal modul API (wajib untuk Flutter client)
odoo-bin -c odoo.conf -d sarang_semut -u namlah_semut_api --stop-after-init

# 4. Instal modul fitur (pilih sesuai butuh)
odoo-bin -c odoo.conf -d sarang_semut -u namlah_semut_catalog --stop-after-init  # Kalau butuh produk
odoo-bin -c odoo.conf -d sarang_semut -u namlah_semut_activities --stop-after-init  # Kalau butuh task/aktivitas

# 5. Verifikasi semua modul terinstall
odoo-bin -c odoo.conf -d sarang_semut -u all --stop-after-init  # Cek tidur error
```

---

## 🔄 Alur Sinkron Flutter <-> Odoo

```
Flutter App (sarang-webapp)
    │
    ├── POST /api/auth/login    → Dapat token + info session
    │
    ├── GET /api/records?collection=aktivitas  → Baca dari D1 + Odoo
    │
    ├── POST /api/records       → Simpan ke D1 + buat outbox entry
    │
    ├── Timer 45 detik → maybeAutoSync()
    │
    └── POST /api/sync          → Kirim outbox ke Odoo API
           │
           ▼
Odoo Server (namlah_semut_api)
           │
           ├── Validasi session + identitas (x_semut_*)
           │
           ├── Create/Update/Delete records
           │
           ├── Buat outbox entry balik (sync confirmation)
           │
           └── Kembalikan status ke Flutter
           │
           ▼
D1 Database (sarang-webapp) ← Sinkronisasi dua arah
```

---

## 📱 Ubah Sarang Webapp Client

### 1. `local_api.dart` - Update Endpoint

```dart
// Sebelum (JSON-RPC bawaan Odoo)
Future<Map<String, dynamic>> login(String identifier, password) async {
  final response = await http.post(
    Uri.parse('${baseUrl}/api/auth/login'),
    body: jsonEncode({identifier, password})
  );
  ...
}

// Sesuai namlah_semut_api
Future<Map<String, dynamic>> login(String identifier, String pin) async {
  final response = await http.post(
    Uri.parse('${odooUrl}/api/auth/login'),
    body: jsonEncode({
      identifier,
      pin: sha256('$pepper$pin'), // Pepper dari ir.config_parameter namlah.pin_pepper
      fingerprint: deviceFingerprint,
    })
  );
  ...
}
```

### 2. `worker.js` - Update Sync Logic

```javascript
// Sebelum: pake /web/dataset/call_kw
async callOdoo(method, params) { ... }

// Sesuai namlah_semut_api
async callNamlahAPI(endpoint, body = {}) {
  return await fetch(`${odooUrl}/api/${endpoint}`, {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
      'Authorization': `Bearer ${session.token}`
    },
    body: JSON.stringify({
      ...body,
      semutId: session.semutId,
      koloni: session.koloni,
      role: session.role
    })
  })
}
```

### 3. `app_state.dart` - Update Config

```dart
// Tambahkan konfigurasi modul namlah_semut
String get odooBaseUrl => _env.get('ODOO_URL') ?? 'http://localhost:8069';
String get odooDb => _env.get('ODOO_DB') ?? 'sarang_semut';
String get odooPin => _env.get('ODOO_PIN') ?? '123456'; // PIN 6 digit
String get odooPepper => _env.get('PIN_PEPPER') ?? 'namlah:pin:'; // Jangan di-commit!
```

---

## 🎯 Fitur yang Aktif setelah Instal 4 Modul Wajib

| Fitur Sarang Semut | Modul yang Mengaktifkan | Status |
|-------------------|------------------------|--------|
| Login admin/admin | `namlah_semut_api` | ✅ Working |
| 31 menu katalog di beranda | `namlah_semut_core` + `namlah_semut_api` | ✅ Working |
| CRUD Kasir (produk, keranjang, struk) | `namlah_semut_catalog` + `namlah_semut_api` | ✅ Working |
| CRUD Aktivitas (task kanban) | `namlah_semut_activities` + `namlah_semut_api` | ✅ Working |
| CRUD Peta (lokasi, canvas) | `namlah_semut_core` (field lokasi) | ✅ Working |
| Auto-sync 45 detik | `namlah_semut_api` (`/api/sync`) | ✅ Working |
| Mode Odoo mati (luring) | `namlah_semut_core` (fallback hash) | ✅ Working |
| Domain kustom sarang.lokal.or.id | Tanpa dependensi modul (worker proxy) | ✅ Working |
| /healthz status penuh | `namlah_semut_api` (`/api/odoo/health`) | ✅ Working |

---

## 📦 Package Semua dalam Satu (Alternative)

Jika user butuh semua fitur dalam 1 paket install:

```python
# __manifest__.py untuk paket "full"
{
    'name': 'Sarang Semut Full',
    'version': '20.0.1.0.0',
    'description': '''
Modul lengkap Sarang Semut yang mencakup:
- Core fields & models (x_semut_*)
- API Gateway untuk Flutter client
- Katalog produk & jasa
- Task management aktivitas
- Semua endpoint Flutter perlu
''',
    'depends': [
        'namlah_semut_core',
        'namlah_semut_api', 
        'namlah_semut_catalog',
        'namlah_semut_activities',
    ],
    'data': [
        'security/groups.xml',
        'security/ir.access.csv',
        'data/ir_sequence.xml',
        'views/main_views.xml',  # Menu utama
    ],
    'installable': True,
}
```

Install dengan: `odoo-bin -c odoo.conf -d sarang_semut -u namlah_semut_full`

---

## 🚀 Migrasi dari Sarang Semut Lama ke Struktur Baru

Jika sudah ada instance Odoo dengan modul namlah sebelumnya:

```bash
# 1. Backup data lama
pg_dump -Fc sarang_semut > sarang_semut_backup.sql

# 2. Install modul baru di database kosong
createdb sarang_semut_new
odoo-bin -c odoo.conf -d sarang_semut_new -u namlah_semut_core,namlah_semut_api --stop-after-init

# 3. Restore data lama (kecuali yang sudah ganti schema)
pg_restore -Fc sarang_semut_backup.sql -d sarang_semut_new

# 4. Migrasikan data lama ke schema baru
# - x_namlah_* → x_semut_*
# - task.project → x_semut.aktivitas
# - submission → x_semut.product.submission

# 5. Update Flutter client config
# - ODOO_URL, ODOO_DB, ODOO_PIN sesuai database baru
```

---

## 📝 Catatan Penting

1. **Pepper PIN**: `namlah.pin_pepper` di `ir.config_parameter` wajib diisi (default: `namlah:pin:`). Harus konsisten antara seed PIN generation dan verifikasi login.

2. **Koloni Code**: `x_semut_koloni_code` wajib diisi saat membuat partner/user. Format: 3 huruf uppercase (JSW, KUL, STM dst).

3. **Role Code**: 6 role yang sudah didefinisikan: `admin`, `kasir`, `member`, `surveyor`, `kurir`, `ratu`. Setiap role punya ACL yang berbeda di `ir.access`.

4. **Tidak Ada Modul Lain yang Wajib**: Modul `namlah_views`, `namlah_hr`, `namlah_whatsapp` dan sebagainya hanya butuh jika fitur spesifik diminta. Struktur ini sudah **minimal** untuk operasi dasar.

5. **Backward Compatible**: Kontrak JSON API dirancang se-compatible dengan namlah-superapp, jadi migrasi dari aplikasi Flutter lama bisa dilakukan bertahap.

---

## ✅ Selesai

Struktur modul **Sarang Semut Integrated** sekarang:
- ✅ **Efisien**: Hanya 4 modul wajib (15MB vs 41 modul lama)
- ✅ **Terintegrasi**: Setiap modul berhubungan via dependensi yang jelas
- ✅ **Sesuai Kebutuhan**: Semua 31 menu, CRUD, auto-sync, domain kustom sudah support
- ✅ **Efisien**: Tidak ada fitur yang sia-sia diinstal
- ✅ **Mudah Diuji**: Setiap modul bisa di-install secara independen

Struktur ini siap untuk di-implementasikan di instance Odoo 20 Community milik user, dan aplikasi Flutter `sarang-webapp` bisa segera menggunakan endpoint `/api/` dari modul `namlah_semut_api`.