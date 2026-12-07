# POS_ALES Monitor

Aplikasi mobile Flutter (Android, siap iOS) untuk pemantauan sistem Point of Sale **POS_ALES** secara **read-only** melalui server VPS Cloud Mirror (`CLOUD_MIRROR=true`).

## Fitur Utama

* **Autentikasi, Guard Admin & Kunci Biometrik:** Login Sanctum Bearer Token (`POST /api/v1/login`), penyimpanan sesi terenkripsi (`flutter_secure_storage`), pemulihan sesi otomatis (`/me`), penolakan otomatis akun non-admin (`Kasir` bukan `0`/`N`), serta kunci aplikasi berbasis sidik jari/wajah/PIN perangkat (`local_auth`).
* **Beranda (Overview):** Status sinkronisasi data toko (`/sync/status`), ringkasan KPI harian (penjualan, laba & margin, transaksi, piutang), pembagian uang per metode bayar hari ini (`Tunai`, `Transfer`, `QRIS`), pintasan Rekap Harian, ringkasan stok habis/menipis, 5 transaksi terakhir, serta rincian faktur dan laba per item.
* **Rekap Harian & Tutup Kasir:** Pencocokan kas per tanggal (`/reports/daily-recap`), rincian transaksi non-tunai (Transfer & QRIS beserta `NoReferensi`), rekap per kasir, daftar nota diubah/dihapus, serta status catatan tutup kasir dan peringatan perubahan pasca-tutup.
* **Transaksi & Audit:** Daftar penjualan (dengan filter metode bayar `Tunai`/`Transfer`/`QRIS`), retur/tukar barang, dan jejak audit (`audit-logs`) dengan pencarian debounce, filter tanggal/status/aksi/entitas, paginasi server-side, rincian nota/retur, serta tampilan diff perubahan `before -> after`.
* **Analitik:** Filter periode global (`Hari Ini`, `7 Hari`, `30 Hari`, `Bulan Ini`, `Tahun Ini`, dan rentang kustom) dengan bypass cache (`?refresh=1`), mencakup grafik tren omset vs laba (garis/batang), proporsi tunai vs piutang, metode bayar (penjualan + pelunasan), peringkat produk & kategori, performa kasir, jam/hari sibuk, serta analitik pelanggan.
* **Stok, Piutang & Pembelian:** Daftar peringatan stok habis/menipis, katalog barang beserta harga multi-satuan dan riwayat penjualan per barang (`/sales/transactions/search-by-item`), aging piutang (`0–30`, `31–60`, `>60` hari via `/reports/receivables`), riwayat cicilan, rincian nota belum lunas per pelanggan, serta riwayat pembelian dan daftar supplier.
* **Tampilan & Pengaturan:** Gaya ATLAS (default mode gelap dengan toggle mode terang tersimpan), toggle kunci biometrik, info profil toko (`/settings/store`), status sinkronisasi, dan konfigurasi alamat server VPS.

## Struktur Proyek

```text
lib/
├── main.dart
├── app.dart
├── core/
│   ├── config/          # Konfigurasi dan normalisasi URL server VPS
│   ├── network/         # Dio ApiClient, ApiException, PaginatedResult
│   ├── security/        # Layanan, state, dan layar kunci biometrik
│   ├── storage/         # Penyimpanan aman token, URL server, tema, dan kunci
│   ├── theme/           # Token warna ATLAS (dark/light) & provider tema
│   ├── utils/           # Formatter Rupiah/tanggal/multi-satuan & filter periode
│   └── widgets/         # SyncStatusBanner, KpiCard, EmptyErrorView
└── features/
    ├── account/         # Layar akun, profil toko, sync, biometrik, server, logout
    ├── analytics/       # Dashboard analitik dan grafik fl_chart
    ├── auth/            # Login, guard admin, manajemen sesi
    ├── daily_recap/     # Rekap harian, rincian non-tunai, status tutup kasir
    ├── dashboard/       # Beranda KPI harian, metode bayar & transaksi terakhir
    ├── inventory_receivables/ # Stok, aging piutang, pembelian, supplier & lacak barang
    └── transactions/    # Penjualan, retur, audit log & bottom sheet detail
```

## Prasyarat

* Flutter SDK `>= 3.44` (Dart `^3.12.1`)
* Android SDK (untuk build/run Android)
* Backend `server-pos` dengan HTTPS aktif (default: `https://monitor.astpos.online/api/v1`)

## Menjalankan Proyek

```bash
flutter pub get
flutter run
```

Untuk menentukan URL server bawaan saat build/run:

```bash
flutter run --dart-define=API_BASE_URL=https://monitor.astpos.online/api/v1
```

## Pengujian & Build Release

```bash
dart analyze
flutter test
flutter build apk --release
```

Output APK release tersedia di `build/app/outputs/flutter-apk/app-release.apk`.

### Build iOS (`.ipa` Unsigned via GitHub Actions)

Workflow `.github/workflows/build-ios.yml` berjalan di runner `macos-latest` (dipicu manual lewat tab **Actions -> Build iOS (Unsigned IPA) -> Run workflow** atau saat push tag `v*`) dan menghasilkan artifact `POS_ALES_Monitor-unsigned.ipa` yang dapat di-sideload ke iPhone melalui Sideloadly atau AltStore.

## Catatan Arsitektur

* Aplikasi hanya melakukan permintaan `GET` selain `POST /api/v1/login` dan `POST /api/v1/logout`, sesuai pembatasan middleware `RejectWritesOnMirror` pada server cloud mirror.
* Izin `INTERNET` dan `android:allowBackup="false"` diterapkan di `android/app/src/main/AndroidManifest.xml` untuk menjaga konsistensi penyimpanan terenkripsi Android Keystore.
