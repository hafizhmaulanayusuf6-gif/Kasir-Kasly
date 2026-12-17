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
