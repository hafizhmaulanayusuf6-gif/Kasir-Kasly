# PAKET HANDOFF LENGKAP — KASIR KASLY (ANDROID APK)
Dibuat untuk dieksekusi oleh Agent Antigravity + FigCraft MCP secara bertahap MVP 1–3.

---

# PRD — Kasir Kasly (Aplikasi Kasir Mobile Android Offline-First)

## 1. Ringkasan Produk
**Kasir Kasly** ("Kelola penjualan dengan mudah") adalah aplikasi kasir (Point of Sale) **native mobile Android yang di-build menjadi file `.apk`** menggunakan **Flutter** dengan arsitektur **MVVM**. Aplikasi dirancang **100% offline-first** agar kasir UMKM dapat mencatat penjualan, memotong stok, dan memantau laporan Laba Rugi (P&L) langsung dari smartphone Android tanpa bergantung pada koneksi internet. Ketika smartphone terhubung ke Wi-Fi atau data seluler, antrean transaksi dan katalog lokal secara otomatis dicadangkan (*cloud backup*) ke backend gratis di **Vercel** dan database **Supabase PostgreSQL**.

> **Batasan Platform Tegas (Non-Negotiable)**
> - Target tunggal aplikasi frontend adalah **Android Native Mobile APK** (`com.kasly.kasir`, `minSdk 26`, mode *portrait*).
> - **DILARANG** membangun atau menargetkan Flutter Web / PWA browser sebagai deliverable utama.
> - Aplikasi harus tetap bisa dibuka dari cold start dan menjalankan transaksi penuh saat perangkat dalam **Mode Pesawat (Offline)**.

---

## 2. Profil Pengguna & Skenario Operasional
- **Pengguna Utama**: Pemilik toko / 1 orang kasir harian (skenario **Single Cashier + Cloud Backup saat Online**).
- **Perangkat Target**: Smartphone Android kelas menengah ke bawah (RAM 3–4 GB, layar 5.8"–6.7", Android 8.0+ / API 26+).
- **Karakteristik Jaringan**: Koneksi toko sering tidak stabil atau sengaja dipakai offline untuk menghemat kuota, sehingga seluruh operasi tulis/baca harian wajib selesai di SQLite internal HP dalam `< 50ms`.

---

## 3. Cakupan Fitur Bertahap (Phased MVP Roadmap)

### Fase 0 — Design System & UI Blueprint (FigCraft MCP)
- Membuat Design System & 4 layar utama + 3 komponen overlay mobile (`390×844px`) di Figma melalui **FigCraft MCP** dengan mengacu ketat pada `DESIGN.md` dan referensi visual **Kasir Kasly**.
- Hasil desain FigCraft menjadi acuan ukuran, warna, spacing, dan struktur widget untuk implementasi MVP 1–3 di Flutter.

### MVP 1 — Inti Kasir Offline & Kelola Produk (Target: `app-debug.apk`)
1. **Layar Kasir Kasly (POS Utama)**
   - Header gradien biru dengan tombol Navigation Drawer, judul, subjudul, dan tombol Keranjang beserta badge jumlah item.
   - Filter kategori horizontal: `Semua`, `Makanan`, `Minuman`, `Snack`.
   - Pencarian instan nama produk secara lokal di SQLite.
   - Grid produk 2 kolom menampilkan ikon kategori, stok tersisa, nama menu, **harga jual**, **harga modal (HPP)**, dan tombol tambah cepat (`+`).
   - Validasi stok: tidak boleh menambahkan item melebihi stok lokal yang tersedia.
2. **Bottom Sheet Keranjang & Checkout Offline**
   - Tambah/kurang kuantitas item, hapus item, input **Nama Pelanggan** (opsional, default `Pelanggan Umum`), input **Diskon (Rp)**, serta perhitungan otomatis **Pajak 10%** (dapat diatur di pengaturan).
   - Pilihan metode pembayaran: `CASH` dan `EWALLET`.
   - Saat tombol **Bayar & Simpan** ditekan:
     - Menghasilkan kode struk unik `#TRX<timestamp>` dan `client_uuid` (UUIDv4).
     - Menyimpan `transactions` + `transaction_items` (menyertakan snapshot `unit_sell_price` & `unit_cost_price`) secara atomik di SQLite.
     - Memotong stok produk terkait secara atomik.
     - Menambahkan entri ke tabel `sync_outbox` dengan status `pending`.
3. **Layar Kelola Produk (Inventaris)**
   - Filter kategori + Kartu Hero Gradien Biru menampilkan: **Total Nilai Barang** (`sum(sell_price * stock)`), **Jenis Produk**, **Total Stok (Pcs)**, dan **Est. Profit** (`sum((sell_price - cost_price) * stock)`).
   - Daftar produk lengkap dengan stok, harga jual, dan harga modal.
   - FAB `+ Tambah Menu` & aksi ketuk kartu untuk Edit/Hapus (soft-delete) menu beserta penyesuaian stok dan harga modal.

### MVP 2 — Laporan Transaksi & Laporan Keuangan P&L Lokal (Target: `app-debug.apk`)
1. **Layar Laporan Transaksi**
   - Filter periode: `Semua`, `Hari Ini`, `Minggu Ini`, `Bulan Ini`.
   - 4 Kartu KPI Pastel: `Total Transaksi`, `Total Penjualan`, `Total Diskon`, `Periode`.
   - Daftar kartu transaksi menampilkan `#TRX...`, stempel waktu, badge `CASH` / `EWALLET`, nama pelanggan, rincian `Subtotal`, `Pajak`, dan `Total`.
   - Ketuk kartu transaksi membuka Bottom Sheet rincian item & status sinkronisasi cloud.
2. **Layar Laporan Keuangan (Profit & Loss / P&L)**
   - Filter periode seragam (`Semua`, `Hari Ini`, `Minggu Ini`, `Bulan Ini`).
   - Kartu P&L dihitung langsung dari snapshot SQLite dengan rumus baku:
     - `Pendapatan Penjualan` = `sum(transactions.total)`
     - `Harga Pokok Penjualan (HPP)` = `sum(transaction_items.qty * transaction_items.unit_cost_price)`
     - `Laba Kotor` = `Pendapatan Penjualan - HPP` (margin: `Laba Kotor / Pendapatan * 100%`)
     - `Diskon + Pajak` = `sum(transactions.discount + transactions.tax)`
     - `LABA BERSIH` = `Laba Kotor - (Diskon + Pajak)` (margin: `Laba Bersih / Pendapatan * 100%`)
   - Grid 2×2 **Metrik Penting**: `Transaksi`, `Item Terjual`, `Rata-rata Transaksi`, `Total Diskon`.

### MVP 3 — Backend Gratis Vercel + Supabase Cloud Backup & Release APK (Target: `app-release.apk`)
1. **Autentikasi Offline-Resilient (Supabase Auth)**
   - Login 1 akun kasir/pemilik melalui Email & Password.
   - Token JWT & refresh token disimpan di `flutter_secure_storage` (Android Keystore).
   - Jika HP offline saat aplikasi dibuka dan sesi lokal masih ada, kasir langsung masuk ke layar POS tanpa diblokir layar login.
2. **Sinkronisasi Outbox Otomatis & Manual ke Vercel**
   - Backend gratis memakai **TypeScript + Next.js App Router API Routes di Vercel** + **Supabase PostgreSQL**.
   - Listener `connectivity_plus` memicu pengiriman *batch* antrean `sync_outbox` (maksimal 25 record per request) saat koneksi internet kembali.
   - Setiap transaksi dikirim bersama `client_uuid` agar endpoint Vercel melakukan *idempotent upsert* (`ON CONFLICT (client_uuid) DO NOTHING`) sehingga retry jaringan tidak pernah menggandakan omzet.
   - Fitur **Restore Backup dari Cloud** saat kasir memasang APK di HP baru dan login ke akun yang sama.
3. **Finalisasi & Build Release APK**
   - Konfigurasi `applicationId "com.kasly.kasir"`, izin `INTERNET` & `ACCESS_NETWORK_STATE`, ikon aplikasi Android, dan release keystore.
   - Menghasilkan file `app-arm64-v8a-release.apk` dan `app-armeabi-v7a-release.apk` via `flutter build apk --release --split-per-abi`.

---

## 4. Ringkasan Pilihan Stack Teknis
- **Frontend Mobile**: Flutter (Android Native APK) · Arsitektur **MVVM** · State Management **Riverpod (Notifier / AsyncNotifier)**
- **Database Lokal HP**: **sqflite (SQLite Native Ringan)** di penyimpanan privat Android
- **Backend Gratis**: **TypeScript + Next.js App Router API Routes di Vercel** (Vercel Hobby Free Tier)
- **Database & Auth Cloud**: **Supabase** (PostgreSQL 500 MB gratis + Auth + Row Level Security)

---

## 5. Kriteria Penerimaan (Acceptance Criteria)
1. Transaksi selesai dalam `< 100ms` saat HP dalam Mode Pesawat dan data tidak hilang setelah restart perangkat.
2. Mengubah harga modal produk di *Kelola Produk* tidak mengubah angka HPP/Laba Bersih transaksi masa lalu.
3. Mengirim ulang batch transaksi yang sama ke endpoint Vercel tidak menciptakan baris duplikat di Supabase.
4. Build `flutter build apk --release --split-per-abi` lulus tanpa error dan dapat diinstal langsung di perangkat Android fisik.


---

# DESIGN.md — Design System & Spesifikasi FigCraft MCP (Kasir Kasly)

> **Instruksi Khusus FigCraft MCP & Agent Antigravity**
> Dokumen ini adalah sumber kebenaran visual untuk membangun **Design System** dan **seluruh layar aplikasi mobile Android native** (`Flutter → .apk`) melalui **FigCraft MCP**.
> - **Frame Target Wajib**: Mobile Portrait `390 × 844 px` (Android/Modern Smartphone Safe Area).
> - **DILARANG** membuat breakpoint desktop, sidebar web, top navbar browser, atau layout multi-kolom lebar.
> - Pertahankan estetika cerah, bersih, ramah kasir UMKM dengan header gradien biru royal dan kartu metrik pastel seperti pada referensi visual **Kasir Kasly**.

---

## 1. Design Tokens

### 1.1 Palet Warna (Color System)
| Token Name | HEX | Penggunaan |
| :--- | :--- | :--- |
| `brand.primary` | `#2563EB` | Awal gradien AppBar, chip kategori/periode aktif, tombol `+`, FAB `+ Tambah Menu`, teks harga jual |
| `brand.primaryLight` | `#3B82F6` | Akhir gradien AppBar, latar kartu Hero `Total Nilai Barang` |
| `brand.primarySoft` | `#DBEAFE` | Wadah ikon kategori Minuman, sorotan tombol ringan |
| `surface.canvas` | `#F8FAFC` | Latar belakang utama semua layar di bawah AppBar |
| `surface.card` | `#FFFFFF` | Permukaan kartu produk, kartu transaksi, search bar, bottom sheet |
| `border.subtle` | `#E2E8F0` | Garis tepi 1px kartu putih, input field, divider |
| `text.primary` | `#0F172A` | Nama produk, nomor `#TRX`, nominal utama |
| `text.secondary` | `#475569` | Label baris Subtotal/Pajak, nama pelanggan |
| `text.muted` | `#64748B` | Label `modal: Rp ...`, stempel waktu, placeholder pencarian |
| `kpi.blueBg` | `#EFF6FF` | Latar kartu KPI `Total Transaksi` (border `#DBEAFE`) |
| `kpi.mintBg` | `#ECFDF5` | Latar kartu KPI `Total Penjualan`, kartu P&L, badge `CASH` |
| `kpi.amberBg` | `#FFFBEB` | Latar kartu KPI `Total Diskon`, `Item Terjual`, ikon Makanan (`#FEF3C7`) |
| `kpi.lavenderBg` | `#F5F3FF` | Latar kartu KPI `Periode`, badge `EWALLET` (`#EDE9FE`) |
| `semantic.success` | `#16A34A` | Nilai `LABA BERSIH`, persentase margin bersih, teks stok, status `Tersinkronisasi` |
| `semantic.danger` | `#DC2626` | Nilai negatif `Harga Pokok Penjualan`, `Diskon + Pajak`, status `Gagal Sync` |
| `semantic.warning` | `#D97706` | Ikon kategori Makanan, status `Offline / Tertunda` |

### 1.2 Tipografi (Typography Scale — Mobile Android)
- **Font Family**: `Plus Jakarta Sans` (Judul & Nominal) + `DM Sans` (Label & Body). Seluruh nominal Rupiah wajib mengaktifkan `FontFeature.tabularFigures()`.
- `appBar.title`: 18sp · Bold (700) · White `#FFFFFF`
- `appBar.subtitle`: 12sp · Regular (400) · White 85% `#FFFFFFD9`
- `hero.value`: 28sp · Bold (700) · White `#FFFFFF` (untuk `Total Nilai Barang`)
- `pnl.netProfit`: 18sp · Bold (700) · `#16A34A`
- `card.title`: 14sp · SemiBold (600) · `#0F172A` (max 2 baris, ellipsis)
- `card.price`: 14sp · Bold (700) · `#2563EB`
- `card.caption`: 11sp · Regular (400) · `#64748B` (untuk `modal: Rp ...`)

### 1.3 Spasi, Radius & Target Sentuh Android
- **Margin Samping Layar**: `16px` kiri & kanan secara konsisten.
- **Grid Gutter**: `12px` antar kartu produk dan kartu KPI.
- **Border Radius**: Kartu `16px`, Input Pencarian `14px`, Chip Kategori/Periode `999px` (kapsul), Wadah Ikon Produk `12px`, Bottom Sheet atas `24px`.
- **Android Touch Target**: Setiap tombol interaktif (ikon menu Drawer, tombol keranjang, tombol `+`, FAB, chip filter) wajib memiliki area sentuh minimal `48 × 48 dp`.

---

## 2. Daftar Komponen Design System (Untuk Dibuat di Halaman Components FigCraft)
1. **`AppBar/KaslyGradient`**: Tinggi 64px di bawah Status Bar Safe Area, gradien vertikal `#2563EB` → `#3B82F6`, ikon hamburger kiri, judul + subjudul, opsional tombol keranjang kanan (kotak rounded 12px putih opacity 20% + badge angka).
2. **`Filter/CategoryChip`**: State `Active` (isi `#2563EB`, teks putih) dan `Inactive` (isi `#FFFFFF`, border `#E2E8F0`, teks `#475569`), dilengkapi ikon 16px (Semua, Makanan, Minuman, Snack).
3. **`Filter/PeriodChip`**: Varian teks-saja untuk `Semua`, `Hari Ini`, `Minggu Ini`, `Bulan Ini`.
4. **`Card/ProductGridItem`**: Kartu putih radius 16px untuk grid 2 kolom POS. Baris atas: wadah ikon kategori 40×40px (kuning lembut utk Makanan, biru lembut utk Minuman) + kapsul stok hijau lembut di kanan atas. Tengah: nama menu SemiBold. Bawah: harga jual biru + `modal: Rp ...` di kiri, tombol bulat biru `+` 36×36px di kanan.
5. **`Card/ProductInventoryRow`**: Kartu putih horizontal untuk layar *Kelola Produk*: ikon kategori kiri, nama menu + chip `Stok: N` hijau lembut di tengah, harga jual biru & `Modal: Rp ...` rata kanan.
6. **`Card/KpiPastel`**: Kartu metrik radius 16px dengan 4 varian warna pastel (Blue, Mint, Amber, Lavender), ikon kecil, label 12px muted, dan nilai 18px Bold.
7. **`Card/TransactionReceipt`**: Kartu putih menampilkan `#TRX...`, timestamp, badge metode bayar (`CASH` / `EWALLET`), baris ikon + nama pelanggan, serta rincian `Subtotal`, `Pajak`, divider, `Total` biru tebal.
8. **`Card/ProfitAndLoss`**: Kartu gradien hijau lembut (`#F0FDF4` → `#ECFDF5`) menampilkan baris Pendapatan, HPP (merah), Laba Kotor + % (biru), Diskon+Pajak (merah), dan LABA BERSIH + % (hijau besar).
9. **`Card/InventoryHero`**: Kartu gradien biru (`#2563EB` → `#3B82F6`) radius 20px berisi `Total Nilai Barang`, ikon grafik kanan atas, serta 3 sub-kartu transparan (`#FFFFFF26`) untuk `Jenis Produk`, `Total Stok`, dan `Est. Profit`.

---

## 3. Spesifikasi 4 Layar Utama + 3 Overlay Mobile (Frame `390×844px`)

### Layar 1 — `Screen/01_Kasir_Kasly` (POS Utama)
- **Header**: `AppBar/KaslyGradient` kiri-aligned judul **Kasir Kasly**, subjudul *Kelola penjualan dengan mudah*, tombol keranjang di kanan.
- **Konten**:
  1. Bar `Filter/CategoryChip` horizontal scrollable.
  2. Input pencarian putih `Cari menu...` dengan ikon kaca pembesar.
  3. Grid 2 kolom `Card/ProductGridItem` (6 produk contoh: Pisang Goreng Keju, Kentang Goreng, Air Mineral 600 L, Matcha Latte Ice, Nasi Goreng Spesial, Ayam Geprek Sambal).
  4. Bar ringkasan keranjang mengambang di bawah (muncul saat keranjang `> 0` item) dengan total Rupiah dan tombol `Checkout`.

### Layar 2 — `Screen/02_Laporan_Transaksi`
- **Header**: `AppBar/KaslyGradient` judul tengah `Laporan Transaksi`, subjudul `Lihat semua transaksi penjualan`.
- **Konten**:
  1. Bar `Filter/PeriodChip` (`Semua`, `Hari Ini`, `Minggu Ini`, `Bulan Ini`).
  2. Grid 2×2 `Card/KpiPastel`: `Total Transaksi`, `Total Penjualan`, `Total Diskon`, `Periode`.
  3. Daftar vertikal `Card/TransactionReceipt` dengan indikator kecil status backup cloud (`Tersinkronisasi` / `Menunggu Sync`).

### Layar 3 — `Screen/03_Laporan_Keuangan`
- **Header**: `AppBar/KaslyGradient` judul tengah `Laporan Keuangan`, subjudul `Analisis keuangan bisnis Anda`.
- **Konten**:
  1. Bar `Filter/PeriodChip`.
  2. `Card/ProfitAndLoss` lengkap dengan persentase margin Laba Kotor dan Laba Bersih.
  3. Judul seksi `Metrik Penting` + Grid 2×2 `Card/KpiPastel` (`Transaksi`, `Item Terjual`, `Rata-rata Transaksi`, `Total Diskon`).
  4. Judul seksi `Ringkasan` + rentang tanggal aktif.

### Layar 4 — `Screen/04_Kelola_Produk`
- **Header**: `AppBar/KaslyGradient` judul tengah `Kelola Produk`, subjudul `Manage menu dan stok produk`.
- **Konten**:
  1. Bar `Filter/CategoryChip`.
  2. `Card/InventoryHero` (`Total Nilai Barang`, `Jenis Produk`, `Total Stok`, `Est. Profit`).
  3. Daftar `Card/ProductInventoryRow`.
  4. Floating Action Button `+ Tambah Menu` di kanan bawah (`bottom: 20px, right: 16px`).

### Overlay Pendukung (Wajib Dibuat di FigCraft)
- **`Overlay/Navigation_Drawer`**: Lebar 300px, header gradien biru **Kasir Kasly**, 4 tautan halaman utama, blok status **Backup Cloud** (Online/Offline, jumlah antrean tertunda, tombol `Sinkronisasi Sekarang`), dan tombol Login/Akun Supabase.
- **`Overlay/Checkout_BottomSheet`**: Daftar item keranjang (`-`/`+`), input Nama Pelanggan, input Diskon (Rp), ringkasan Pajak 10%, pilihan `CASH` / `EWALLET`, tombol penuh `Bayar & Simpan`.
- **`Overlay/Product_Form_BottomSheet`**: Form Tambah/Edit Produk (Nama, Kategori, Harga Jual, Harga Modal, Stok) + pratinjau otomatis estimasi profit per unit.


---

# ARCHITECTURE_MVVM.md — Arsitektur Flutter Android APK (MVVM) + Vercel & Supabase

## 1. Prinsip Arsitektur Inti
1. **Android Native APK Only**: Proyek Flutter dikompilasi khusus untuk **Android (`com.kasly.kasir`, `minSdk 26`)** menjadi file `.apk`. Tidak menggunakan penyimpanan browser/IndexedDB.
2. **Strict MVVM Separation**:
   - **View (Flutter Widgets)**: Murni deklaratif, hanya membaca state dari ViewModel dan meneruskan aksi pengguna. Dilarang memanggil SQLite atau HTTP langsung dari Widget.
   - **ViewModel (Riverpod Notifier / AsyncNotifier)**: Mengelola UI state, validasi keranjang/stok, kalkulasi P&L, serta memanggil Repository.
   - **Repository**: Mengorkestrasi *Single Source of Truth* lokal (SQLite) dan sinkronisasi latar belakang ke Vercel API.
   - **Data Sources**: Terpisah bersih antara `LocalDataSource` (sqflite) dan `RemoteSyncDataSource` (Dio HTTP + Supabase JWT).
3. **Offline-First Single-Writer Outbox**: Karena operasional hanya **1 kasir**, seluruh transaksi dan perubahan produk langsung ditulis ke SQLite lokal HP dan masuk ke tabel `sync_outbox`. Saat perangkat online, `SyncService` mengirim *batch* secara idempoten ke Vercel.

---

## 2. Struktur Direktori Target Proyek Flutter (MVVM)

```text
lib/
├── main.dart                         # Bootstrap Android SQLite, SecureStorage & Root MVVM Scope
├── app/
│   ├── theme/
│   │   ├── app_colors.dart           # Seluruh token warna dari DESIGN.md
│   │   ├── app_typography.dart       # Plus Jakarta Sans + DM Sans + tabularFigures
│   │   └── app_theme.dart            # Material 3 ThemeData Android
│   └── router/
│       └── app_router.dart           # Navigasi 4 layar utama via Drawer + BottomSheets
├── core/
│   ├── constants/env_config.dart     # Base URL API Vercel & Supabase Anon Key (--dart-define)
│   ├── network/
│   │   ├── connectivity_monitor.dart # Listener Wi-Fi/Seluler Android (connectivity_plus)
│   │   └── api_client.dart           # Dio client + interceptor JWT dari flutter_secure_storage
│   └── utils/
│       ├── currency_formatter.dart   # Format Rupiah (Rp 12.000)
│       └── uuid_generator.dart       # UUIDv4 untuk client_uuid idempotency key
├── data/
│   ├── local/
│   │   ├── app_database.dart         # sqflite DatabaseHelper
│   │   └── daos/
│   │       ├── product_dao.dart
│   │       ├── transaction_dao.dart  # Query transaksi, P&L aggregate & potong stok atomik
│   │       └── sync_outbox_dao.dart  # Antrean pending/failed & exponential backoff
│   ├── remote/
│   │   ├── auth_remote_source.dart   # Login Supabase Auth + simpan sesi di Keystore Android
│   │   └── sync_remote_source.dart   # POST /api/sync/transactions & /api/sync/products
│   ├── models/
│   │   ├── product_model.dart
│   │   ├── transaction_model.dart
│   │   ├── pnl_summary_model.dart
│   │   └── sync_outbox_model.dart
│   └── repositories/
│       ├── product_repository.dart
│       ├── transaction_repository.dart
│       └── sync_repository.dart
└── features/
    ├── pos/
    │   ├── view/pos_screen.dart
    │   ├── view/widgets/checkout_bottom_sheet.dart
    │   └── viewmodel/pos_view_model.dart
    ├── products/
    │   ├── view/manage_products_screen.dart
    │   ├── view/widgets/product_form_sheet.dart
    │   └── viewmodel/product_view_model.dart
    ├── transactions/
    │   ├── view/transaction_report_screen.dart
    │   └── viewmodel/transaction_report_view_model.dart
    ├── finance/
    │   ├── view/finance_report_screen.dart
    │   └── viewmodel/finance_report_view_model.dart
    └── sync/
        ├── view/kasly_drawer.dart
        └── viewmodel/sync_view_model.dart
```

---

## 3. Skema Database Lokal Android (SQLite) & Cloud (Supabase PostgreSQL)

### 3.1 Entitas Utama
1. **`products`**: `id (TEXT PK)`, `name`, `category (Makanan|Minuman|Snack)`, `sell_price (INTEGER)`, `cost_price (INTEGER)`, `stock (INTEGER)`, `is_deleted (BOOLEAN)`, `updated_at`.
2. **`transactions`**: `client_uuid (TEXT PK / UNIQUE)`, `receipt_code`, `customer_name`, `payment_method (CASH|EWALLET)`, `subtotal`, `discount`, `tax`, `total`, `total_cogs`, `gross_profit`, `net_profit`, `created_at`, `sync_status (pending|synced|failed)`.
3. **`transaction_items`**: `id`, `transaction_uuid (FK)`, `product_id`, `product_name_snapshot`, `qty`, `unit_sell_price`, `unit_cost_price` *(snapshot HPP agar P&L historis tidak berubah saat modal diedit)*.
4. **`sync_outbox` (khusus SQLite lokal)**: `id`, `entity_type (transaction|product)`, `entity_id`, `payload_json`, `status (pending|failed)`, `retry_count`, `next_retry_at`, `last_error`.

---

## 4. Kontrak Backend Gratis di Vercel (TypeScript Next.js API)

### 4.1 Endpoint Utama
- `GET /api/health`: Pengecekan kesehatan layanan (juga membantu mencegah *auto-pause* Supabase jika dipanggil ringan secara berkala).
- `POST /api/sync/transactions`:
  - Header: `Authorization: Bearer <supabase_access_token>`
  - Body: `{ transactions: Array<TransactionWithItemsPayload> }` (validasi ketat dengan **Zod**, maks 25 transaksi per batch).
  - Logika Server: Verifikasi JWT via Supabase Auth → lakukan upsert idempoten berbasis `client_uuid` (`onConflict: 'client_uuid', ignoreDuplicates: true`) → kembalikan `{ syncedUuids: [...], skippedUuids: [...] }`.
- `POST /api/sync/products`: Batch upsert katalog produk berdasarkan `id` dan `updated_at`.
- `GET /api/backup/snapshot`: Mengambil cadangan penuh produk & transaksi milik `user_id` saat kasir memulihkan data di HP Android baru.

### 4.2 Keamanan & Guardrail Free Tier
- **Supabase RLS**: Setiap tabel cloud memiliki kolom `owner_id UUID` dengan kebijakan `auth.uid() = owner_id`.
- **Anti-Auto-Pause Supabase**: Proyek Supabase gratis berhenti sementara jika tidak ada aktivitas selama 7 hari. Karena kasir online setidaknya beberapa kali per minggu (atau dapat dipasangkan Vercel Cron mingguan ke `/api/health`), database tetap aktif gratis.

---

## 5. Konfigurasi Khusus Build Android APK
- **`android/app/src/main/AndroidManifest.xml`**:
  - Wajib menyertakan `<uses-permission android:name="android.permission.INTERNET" />` dan `<uses-permission android:name="android.permission.ACCESS_NETWORK_STATE" />`.
- **`android/app/build.gradle.kts`**:
  - `applicationId = "com.kasly.kasir"`
  - `minSdk = 26`
  - `targetSdk = 35`
- **Perintah Build APK Siap Pasang di HP**:
  ```bash
  flutter build apk --release --split-per-abi \
    --dart-define=API_BASE_URL=https://kasly-api.vercel.app \
    --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co \
    --dart-define=SUPABASE_ANON_KEY=YOUR_ANON_KEY
  ```
  Hasil utama untuk HP Android modern: `build/app/outputs/flutter-apk/app-arm64-v8a-release.apk`.


---

# RANGKAIAN PROMPT BERTAHAP ANTIGRAVITY (PROMPT 0 – PROMPT 3)

## Prompt 0 · Fase Desain: Generate Design System & Layar Mobile via FigCraft MCP

```text
Kamu bertindak sebagai Principal Mobile Product Designer & Flutter UI Architect.
Kita akan membangun aplikasi kasir mobile Android NATIVE bernama "Kasir Kasly" ("Kelola penjualan dengan mudah") yang nantinya akan di-build ke file .apk (BUKAN web/browser app).

Tugasmu pada TAHAP 0 ini HANYA membuat Design System dan seluruh layar mobile di Figma menggunakan tool FigCraft MCP yang sudah terhubung, dengan mengacu ketat pada file DESIGN.md dan gambar referensi visual Kasir Kasly yang sudah saya lampirkan.

ATURAN WAJIB TAHAP 0:
1. Target viewport MUTLAK adalah Android Mobile Portrait 390×844px (Safe Area Android). DILARANG membuat desain web, desktop sidebar, atau layout multi-kolom lebar.
2. Buat halaman/section "00_Design_System" di FigCraft berisi:
   - Color Styles sesuai DESIGN.md (Primary Gradient #2563EB -> #3B82F6, Canvas #F8FAFC, Card #FFFFFF, 4 pastel KPI tints, Semantic P&L Green #16A34A & Red #DC2626).
   - Typography Styles (Plus Jakarta Sans & DM Sans, tabular figures untuk nominal Rupiah).
   - Reusable Components dengan Auto-Layout: AppBar/KaslyGradient, Filter/CategoryChip (Active & Inactive), Filter/PeriodChip, Card/ProductGridItem (lengkap dengan stok hijau, harga jual biru, dan label "modal: Rp ..."), Card/ProductInventoryRow, Card/KpiPastel (4 varian), Card/TransactionReceipt, Card/ProfitAndLoss, dan Card/InventoryHero.
3. Buat 4 Frame Layar Utama Mobile (390×844px) yang konsisten dengan referensi visual:
   - Screen/01_Kasir_Kasly (POS Utama: AppBar biru + tombol keranjang, chip kategori Semua/Makanan/Minuman/Snack, search bar, grid 2 kolom produk + tombol "+").
   - Screen/02_Laporan_Transaksi (Filter periode, grid 2×2 KPI pastel, kartu struk #TRX dengan badge CASH/EWALLET, nama pelanggan, Subtotal, Pajak, Total).
   - Screen/03_Laporan_Keuangan (Filter periode, kartu P&L bertint hijau berisi Pendapatan, HPP, Laba Kotor + %, Diskon + Pajak, LABA BERSIH + %, serta grid 2×2 Metrik Penting).
   - Screen/04_Kelola_Produk (Filter kategori, Kartu Hero biru "Total Nilai Barang" + 3 sub-kartu transparan Jenis Produk/Total Stok/Est. Profit, list menu, FAB "+ Tambah Menu").
4. Buat 3 Frame Overlay Mobile tambahan:
   - Overlay/Navigation_Drawer (termasuk indikator Status Backup Cloud: Online/Offline & jumlah antrean tertunda).
   - Overlay/Checkout_BottomSheet (keranjang +/- qty, nama pelanggan, diskon, pajak 10%, pilihan CASH/EWALLET, tombol Bayar & Simpan).
   - Overlay/Product_Form_BottomSheet (form tambah/edit menu, kategori, harga jual, harga modal/HPP, stok).

Setelah selesai memanggil FigCraft MCP, tampilkan ringkasan node/frame yang berhasil dibuat dan tunggu konfirmasi saya sebelum lanjut ke Prompt 1 (MVP 1 Flutter). Jangan menulis kode Flutter dulu di tahap ini.
```

## Prompt 1 · MVP 1: Fondasi Flutter Android MVVM, SQLite Native, POS & Kelola Produk

```text
Sekarang kita masuk ke TAHAP MVP 1 berdasarkan PRD.md, DESIGN.md, ARCHITECTURE_MVVM.md, dan hasil desain FigCraft MCP yang sudah kita setujui.

KONTEKS & BATASAN MUTLAK:
- Platform target HANYA **Android Native Mobile APK** (applicationId: "com.kasly.kasir", minSdk: 26). DILARANG mengonfigurasi target Flutter Web atau memakai penyimpanan browser.
- Gunakan arsitektur **MVVM ketat**: View (Widget) -> ViewModel (flutter_riverpod) -> Repository -> Local SQLite Native (sqflite + path_provider). Dilarang memanggil database langsung di dalam Widget.
- Seluruh UI pada MVP 1 harus mereplikasi token warna, tipografi, radius, dan tata letak hasil FigCraft MCP secara presisi.

RUANG LINGKUP KERJA MVP 1 (KERJAKAN HANYA INI DULU):
1. Inisialisasi / rapikan struktur proyek Flutter sesuai ARCHITECTURE_MVVM.md (app/theme, core, data/local, data/models, data/repositories, features/pos, features/products).
2. Konfigurasikan `android/app/build.gradle.kts` (applicationId "com.kasly.kasir", minSdk 26) dan `AndroidManifest.xml` (izin INTERNET & ACCESS_NETWORK_STATE).
3. Implementasikan Database SQLite Lokal (sqflite + path_provider) di penyimpanan privat Android dengan 4 tabel:
   - `products` (id, name, category, sell_price, cost_price, stock, is_deleted, updated_at)
   - `transactions` (client_uuid PK, receipt_code, customer_name, payment_method, subtotal, discount, tax, total, total_cogs, gross_profit, net_profit, created_at, sync_status)
   - `transaction_items` (id, transaction_uuid, product_id, product_name_snapshot, qty, unit_sell_price, unit_cost_price)
   - `sync_outbox` (id, entity_type, entity_id, payload_json, status, retry_count, created_at)
   Tambahkan seed otomatis 6 menu awal sesuai referensi (Pisang Goreng Keju, Kentang Goreng, Air Mineral 600 L, Matcha Latte Ice, Nasi Goreng Spesial, Ayam Geprek Sambal) saat DB pertama kali dibuat.
4. Bangun **Layar Kasir Kasly (PosScreen + PosViewModel)** lengkap dengan:
   - Filter kategori, pencarian lokal real-time, grid 2 kolom produk, validasi stok, floating bar keranjang, dan CheckoutBottomSheet (nama pelanggan, diskon, pajak default 10%, CASH/EWALLET).
   - Saat checkout: simpan transaksi + item (beserta snapshot harga modal/HPP) + potong stok + tulis record ke `sync_outbox` dalam 1 transaksi SQLite atomik.
5. Bangun **Layar Kelola Produk (ManageProductsScreen + ProductViewModel)** lengkap dengan:
   - Hero Card "Total Nilai Barang", Jenis Produk, Total Stok, Est. Profit yang dihitung live dari SQLite.
   - Daftar produk, FAB "+ Tambah Menu", serta ProductFormBottomSheet untuk tambah/edit/hapus produk (dan otomatis menambah antrean `sync_outbox`).
6. Bangun Navigation Drawer dasar untuk berpindah layar (placeholder rapi untuk Laporan Transaksi & Keuangan yang akan dikerjakan di MVP 2).

VERIFIKASI AKHIR MVP 1:
- Jalankan `flutter analyze` hingga 0 error.
- Buat unit test untuk PosViewModel (validasi stok, kalkulasi pajak 10% & HPP) dan pastikan semua test lulus.
- Jalankan `flutter build apk --debug` untuk memastikan kompilasi Android APK berhasil.
Setelah selesai, laporkan hasilnya dan berhenti menunggu instruksi MVP 2.
```

## Prompt 2 · MVP 2: Laporan Transaksi & Laporan Keuangan (P&L) Real-Time dari SQLite

```text
MVP 1 sudah diverifikasi. Sekarang lanjutkan ke TAHAP MVP 2: membangun **Laporan Transaksi** dan **Laporan Keuangan (P&L)** 100% dari database SQLite lokal Android sesuai PRD.md, DESIGN.md, dan hasil FigCraft MCP.

ATURAN WAJIB MVP 2:
- Pertahankan arsitektur MVVM ketat: semua query agregasi berada di `TransactionDao` -> `TransactionRepository` -> `TransactionReportViewModel` & `FinanceReportViewModel`.
- Semua perhitungan finansial wajib memakai `unit_cost_price` snapshot di `transaction_items` agar laporan historis tidak berubah bila harga modal menu diedit di masa depan.

RUANG LINGKUP KERJA MVP 2:
1. Implementasikan filter periode di Repository/DAO: `Semua`, `Hari Ini`, `Minggu Ini`, `Bulan Ini` berdasarkan timezone lokal HP Android.
2. Bangun **Layar Laporan Transaksi (TransactionReportScreen + TransactionReportViewModel)**:
   - Bar filter periode.
   - Grid 2×2 Kartu KPI Pastel: Total Transaksi, Total Penjualan, Total Diskon, Periode.
   - Daftar kartu struk transaksi (#TRX, tanggal & jam, badge CASH hijau / EWALLET ungu, nama pelanggan, Subtotal, Pajak, Total biru tebal, plus status kecil Pending/Synced).
   - Ketuk kartu transaksi membuka Bottom Sheet detail item yang dibeli.
   - Tangani empty state rapi bila belum ada transaksi di periode terpilih.
3. Bangun **Layar Laporan Keuangan P&L (FinanceReportScreen + FinanceReportViewModel)**:
   - Bar filter periode.
   - Kartu Laporan Keuangan (P&L) bertint hijau lembut sesuai DESIGN.md dengan rumus eksak:
     • Pendapatan Penjualan = sum(total)
     • Harga Pokok Penjualan (HPP) = -sum(total_cogs) [merah]
     • Laba Kotor = Pendapatan - HPP (beserta % margin) [biru]
     • Diskon + Pajak = -sum(discount + tax) [merah]
     • LABA BERSIH = Laba Kotor - (Diskon + Pajak) (beserta % margin) [hijau tebal]
   - Grid 2×2 Metrik Penting: Transaksi, Item Terjual, Rata-rata Transaksi, Total Diskon.
   - Bagian Ringkasan periode aktif di bawah.
4. Hubungkan kedua layar ke Navigation Drawer tanpa merusak fungsionalitas MVP 1.

VERIFIKASI AKHIR MVP 2:
- Tulis unit test perhitungan P&L (termasuk skenario diskon > 0, pajak 10%, dan perubahan harga modal produk setelah transaksi terjadi).
- Jalankan `flutter test`, `flutter analyze`, dan `flutter build apk --debug`.
Laporkan ringkasan verifikasi sebelum kita lanjut ke MVP 3.
```

## Prompt 3 · MVP 3 & Release APK: Backend Vercel Gratis + Supabase Auth/DB, Outbox Sync & Build Release APK

```text
MVP 1 & MVP 2 sudah stabil secara offline di Android. Sekarang kerjakan TAHAP MVP 3: membangun backend gratis di **Vercel (TypeScript Next.js App Router API di Vercel)** + **Supabase (PostgreSQL & Auth)**, menghubungkan **Outbox Sync Worker** di Flutter Android, dan menyiapkan **Release APK** siap pasang di HP.

RUANG LINGKUP KERJA MVP 3:
1. **Skema SQL Supabase** (buat folder `backend/supabase/schema.sql`):
   - Tabel `products`, `transactions` (dengan `client_uuid UUID UNIQUE NOT NULL`), dan `transaction_items` (dengan `unit_cost_price`).
   - Kolom `owner_id UUID REFERENCES auth.users(id)` + Row Level Security (RLS) ketat agar 1 kasir hanya bisa mengakses datanya sendiri.
2. **Backend API Gratis untuk Vercel** (buat folder `backend/` menggunakan **TypeScript Next.js App Router API di Vercel** + validasi **Zod**):
   - `GET /api/health`
   - `POST /api/sync/transactions`: verifikasi Bearer JWT Supabase Auth, terima batch maks 25 transaksi, lakukan idempotent upsert (`ON CONFLICT (client_uuid) DO NOTHING`), kembalikan `syncedUuids` & `skippedUuids`.
   - `POST /api/sync/products`: batch upsert katalog produk milik `owner_id`.
   - `GET /api/backup/snapshot`: unduh cadangan produk & transaksi untuk restore di HP baru.
   - Sertakan `vercel.json` dan `.env.example` siap deploy ke Vercel Hobby Free Tier.
3. **Integrasi Sync Offline-First di Flutter Android (MVVM)**:
   - Gunakan `flutter_secure_storage` (Android Keystore) untuk menyimpan token Supabase Auth sehingga aplikasi tetap terbuka normal saat HP offline (tidak dipaksa login ulang saat sinyal mati).
   - Gunakan `connectivity_plus` + `Dio` di `SyncRepository` & `SyncViewModel`: otomatis mengirim antrean `sync_outbox` saat Wi-Fi/seluler aktif, dilengkapi exponential backoff saat gagal/timeout, dan tombol manual "Backup Sekarang" di Navigation Drawer.
   - Tambahkan fitur "Pulihkan Data dari Cloud" di Drawer untuk skenario ganti HP.
4. **Konfigurasi Release Build Android APK**:
   - Lengkapi setup signing keystore placeholder (`android/key.properties.example`) + konfigurasi `build.gradle.kts` agar mendukung `--dart-define=API_BASE_URL=...`.
   - Uji kompilasi `flutter build apk --release --split-per-abi`.

VERIFIKASI AKHIR MVP 3:
- Pastikan backend lulus `npm run typecheck` / build TypeScript tanpa error.
- Pastikan Flutter lulus `flutter analyze`, `flutter test`, dan menghasilkan file `app-arm64-v8a-release.apk` serta `app-armeabi-v7a-release.apk`.
- Berikan langkah singkat deploy backend ke Vercel CLI dan lokasi file `.apk` hasil build.
```
