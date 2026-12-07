# POS_ALES Monitor

Aplikasi mobile Flutter (Android, siap iOS) untuk pemantauan sistem Point of Sale **POS_ALES** secara **read-only** melalui server VPS Cloud Mirror (`CLOUD_MIRROR=true`).

## Fitur Utama

* **Autentikasi & Guard Admin:** Login Sanctum Bearer Token (`POST /api/v1/login`), penyimpanan sesi terenkripsi (`flutter_secure_storage`), pemulihan sesi otomatis (`/me`), dan penolakan otomatis untuk akun non-admin (`Kasir` bukan `0`/`N`) beserta pencabutan token.
* **Beranda (Overview):** Status sinkronisasi data toko (`/sync/status`), ringkasan KPI harian (penjualan, laba & margin, transaksi, piutang), ringkasan stok habis/menipis, 5 transaksi terakhir, serta rincian faktur dan laba per item.
* **Transaksi & Audit:** Daftar penjualan, retur/tukar barang, dan jejak audit (`audit-logs`) dengan pencarian debounce, filter tanggal/status/aksi/entitas, paginasi server-side, rincian nota/retur, serta tampilan diff perubahan `before -> after`.
* **Analitik:** Filter periode global (`Hari Ini`, `7 Hari`, `30 Hari`, `Bulan Ini`, `Tahun Ini`, dan rentang kustom) dengan bypass cache (`?refresh=1`), mencakup grafik tren omset vs laba (garis/batang), proporsi tunai vs piutang, metode bayar, peringkat produk & kategori, performa kasir, jam/hari sibuk, serta analitik pelanggan.
* **Stok & Piutang:** Daftar peringatan stok habis/menipis, pencarian katalog barang beserta harga multi-satuan, ringkasan piutang, daftar debitur, riwayat cicilan, dan rincian nota belum lunas per pelanggan.
* **Tampilan & Pengaturan:** Gaya ATLAS (default mode gelap dengan toggle mode terang tersimpan), info profil toko (`/settings/store`), status sinkronisasi, dan konfigurasi alamat server VPS.

## Struktur Proyek

```text
lib/
├── main.dart
├── app.dart
├── core/
│   ├── config/          # Konfigurasi dan normalisasi URL server VPS
│   ├── network/         # Dio ApiClient, ApiException, PaginatedResult
│   ├── storage/         # Penyimpanan aman token, URL server, dan tema
│   ├── theme/           # Token warna ATLAS (dark/light) & provider tema
│   ├── utils/           # Formatter Rupiah/tanggal/multi-satuan & filter periode
│   └── widgets/         # SyncStatusBanner, KpiCard, EmptyErrorView
└── features/
    ├── account/         # Layar akun, profil toko, sync, ubah server, logout
    ├── analytics/       # Dashboard analitik dan grafik fl_chart
    ├── auth/            # Login, guard admin, manajemen sesi
    ├── dashboard/       # Beranda KPI harian & transaksi terakhir
    ├── inventory_receivables/ # Peringatan stok, katalog, piutang & cicilan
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

## Catatan Arsitektur

* Aplikasi hanya melakukan permintaan `GET` selain `POST /api/v1/login` dan `POST /api/v1/logout`, sesuai pembatasan middleware `RejectWritesOnMirror` pada server cloud mirror.
* Izin `INTERNET` dan `android:allowBackup="false"` diterapkan di `android/app/src/main/AndroidManifest.xml` untuk menjaga konsistensi penyimpanan terenkripsi Android Keystore.
