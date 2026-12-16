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
