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
