**Nama Project:** INVOKS (Inventaris & Booking Kampus)

| No | Nama Lengkap | NIM | Peran |
|---|---|---|---|
| 1 | `Muhammad Mu'taz Syafiq` | `<NIM 253140700111034>` | `<Backend Developer>` |
| 2 | `Cantika Rizky Rahmayanti Putri` | `<NIM 253140700111031>` | `<Frontend Developer>` |
| 3 | `Bilqis Nailatul Muna` | `<NIM 253140707111109>` | `<Frontend Developer>` |

# INVOKS Mobile (`fe_mobile`)

Aplikasi mobile dan web berbasis Flutter untuk sistem peminjaman ruangan, inventaris barang, serta asisten rekomendasi ruangan **INVOKS AI**.

## Prasyarat

- Flutter SDK & Dart SDK `^3.13.0`
- Backend INVOKS berjalan (default port `5000`)

## Menjalankan Aplikasi

1. Pasang dependency:

   ```bash
   flutter pub get
   ```

2. Jalankan aplikasi sesuai target:

   - **Android Emulator** (default base URL `http://10.0.2.2:5000/api`):
     ```bash
     flutter run
     ```
   - **Flutter Web / Desktop** (default base URL `http://localhost:5000/api`):
     ```bash
     flutter run -d chrome
     ```
   - **Perangkat fisik / custom host**:
     ```bash
     flutter run --dart-define=API_BASE_URL=http://<IP-LAN>:5000/api
     ```

## Pengujian & Analisis

```bash
flutter analyze --no-pub
flutter test --no-pub
flutter build web --no-pub
```

## Struktur Direktori Utama

- `lib/core/` — konfigurasi jaringan (`ApiClient`, `ApiException`), penyimpanan token, konstanta aset/warna, dan tema aplikasi.
- `lib/features/` — modul fitur berbasis `models/`, `repositories/`, `viewmodels/`, dan `views/`:
  - `auth` (login, registrasi, lupa kata sandi)
  - `home` (beranda & item/ruangan favorit)
  - `room` (daftar & pemesanan ruangan)
  - `inventory` (katalog barang, keranjang, & peminjaman barang)
  - `booking_history` (riwayat & pembatalan peminjaman)
  - `invoks_ai` (rekomendasi ruangan berbasis chat/form)
  - `search` (pencarian ruangan & barang)
  - `notification` (notifikasi pengguna)
  - `profile` (profil, edit info akun, & unggah avatar)
  - `sidebar` (navigasi drawer bersama)
- `test/` — unit & widget test beserta data fixture di `test/fixtures/`.
