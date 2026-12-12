# 🎬 MOVIEVERSE (UAS Edition)

**MOVIEVERSE** adalah aplikasi portal katalog, informasi, dan ulasan film berbasis mobile yang dikembangkan menggunakan **Flutter** dan **Dart**. Aplikasi ini dirancang secara modern dengan tema gelap sinematik (*cinematic pure black theme*), menghadirkan informasi film secara *real-time* dari REST API, pencarian live, pemfilteran dinamis, penilaian ulasan & rating komunitas, penyimpanan favorit per akun, serta dukungan multi-bahasa yang dapat berganti secara *real-time*.

---

## ✨ Fitur Utama Aplikasi (Versi UAS)

- **🚀 Splash Screen Animasi** — Tampilan pembuka aplikasi (*loading screen*) dengan logo resmi animasi MOVIEVERSE dan pendaran warna neon sinematik.
- **🔐 Autentikasi Pengguna (Login & Register)** — Sistem masuk dan pendaftaran akun baru berbasis email/username dan kata sandi dengan validasi keamanan.
- **🎯 Floating Glassmorphic Navigation Bar** — Bilah navigasi melayang berbentuk kapsul 3-tab (*Home, Favorit, Profil*) dengan efek *frosted glass* dan pendaran indikator aktif Cyan Neon.
- **🎠 Hero Carousel Banner** — Banner gambar film unggulan terbaru yang memutar otomatis (*auto-sliding banner*).
- **🏷️ Quick Genre Filter Chips** — Baris filter genre cepat mendatar di halaman utama yang dapat diklik langsung.
- **🗂️ Panel Side Drawer Filter** — Pemfilteran mendalam berdasarkan:
  - `Sort By` — *Popular*, *Top Rated*, dan *Title A–Z*.
  - `Genre` — Pilihan genre film lengkap dari API.
  - `Release Year` — Pilihan tahun rilis spesifik dan opsi `≤ 2016`.
  - `Country of Origin` — Negara asal pembuat film.
- **🎬 Detail Film & Trailer YouTube** — Menyajikan informasi film lengkap (durasi, tahun, negara, bahasa, sertifikasi usia, penghargaan, penulis, popularitas) serta tombol pemutar trailer YouTube.
- **🎭 Foto Asli Cast & Integrasi Google Search** — Menampilkan foto wajah asli para pemain (*Cast*) yang diambil secara otomatis dari API Wikipedia. Diklik untuk langsung membuka profil informasi aktor di Google.
- **⭐ Sistem Ulasan & Rating Komunitas** — Pengguna dapat memberikan penilaian rating 1–5 bintang, menuliskan ulasan, serta mengelola dan menghapus riwayat ulasan pribadi.
- **❤️ Manajemen Film Favorit** — Menyimpan film favorit spesifik per akun pengguna dengan fitur pencarian lokal di antara film yang tersimpan.
- **👤 Pengaturan Profil & Foto (Kamera, Galeri, Preset)** — Pengguna dapat memperbarui username, mengubah password, dan memilih foto profil dari **Kamera HP**, **Galeri**, atau **Preset Avatar**.
- **🌐 Pengaturan Multi-Bahasa (Real-Time)** — Dukungan 4 bahasa utama (**Bahasa Indonesia 🇮🇩, English 🇺🇸, 日本語 🇯🇵, 한국어 🇰🇷**) yang dapat berganti secara instan di seluruh layar tanpa menutup aplikasi.
- **🔔 Top Floating Toast Notification** — Notifikasi melayang di bagian atas layar untuk memberikan konfirmasi aksi secara elegan.
- **✨ Shimmer Skeleton Loading** — Indikator pemuatan bentuk rangka saat mengambil data dari API.

---

## 📸 Tangkapan Layar Aplikasi

### 1. Halaman Splash Screen
Menampilkan logo animasi resmi MOVIEVERSE saat aplikasi pertama kali dijalankan.

```text
================================================================================
[TEMPAT TANGKAPAN LAYAR: Splash Screen & Logo MOVIEVERSE]
*Keterangan: Tempatkan gambar screenshot tampilan Splash Screen di sini.*
================================================================================
```

### 2. Halaman Login (Masuk Akun)
Menampilkan formulir masuk akun dengan isian Email/Username dan Password.

```text
================================================================================
[TEMPAT TANGKAPAN LAYAR: Halaman Login / Masuk Akun]
*Keterangan: Tempatkan gambar screenshot tampilan Halaman Login di sini.*
================================================================================
```

### 3. Halaman Registrasi (Daftar Akun Baru)
Menampilkan formulir pendaftaran akun baru dengan validasi isian data pengguna.

```text
================================================================================
[TEMPAT TANGKAPAN LAYAR: Halaman Registrasi Akun Baru]
*Keterangan: Tempatkan gambar screenshot tampilan Halaman Register di sini.*
================================================================================
```

### 4. Halaman Utama (Home) & Floating Nav Bar
Menampilkan Hero Banner Carousel, Quick Genre Chips, katalog film, dan Bilah Navigasi Melayang.

```text
================================================================================
[TEMPAT TANGKAPAN LAYAR: Halaman Utama (Home) & Floating Nav Bar]
*Keterangan: Tempatkan gambar screenshot tampilan Halaman Home di sini.*
================================================================================
```

### 5. Panel Side Drawer Filter & Sort
Menampilkan panel samping untuk memfilter film berdasarkan Urutan, Genre, Tahun Rilis, dan Negara.

```text
================================================================================
[TEMPAT TANGKAPAN LAYAR: Panel Filter Side Drawer]
*Keterangan: Tempatkan gambar screenshot tampilan Panel Side Drawer Filter di sini.*
================================================================================
```

### 6. Halaman Detail Film (Poster, Trailer & Informasi)
Menampilkan poster film, tombol trailer YouTube, ringkasan deskripsi, dan tabel informasi film.

```text
================================================================================
[TEMPAT TANGKAPAN LAYAR: Halaman Detail Film (Atas & Informasi)]
*Keterangan: Tempatkan gambar screenshot tampilan Halaman Detail Film di sini.*
================================================================================
```

### 7. Halaman Detail Film (Cast Foto Asli & Form Ulasan)
Menampilkan foto asli pemain film (Cast) dari Wikipedia dan formulir penilaian rating ulasan.

```text
================================================================================
[TEMPAT TANGKAPAN LAYAR: Halaman Detail Film (Cast & Ulasan)]
*Keterangan: Tempatkan gambar screenshot tampilan Seksi Cast & Ulasan di sini.*
================================================================================
```

### 8. Halaman Favorit (Saved Movies)
Menampilkan daftar film favorit yang telah disimpan oleh akun pengguna aktif.

```text
================================================================================
[TEMPAT TANGKAPAN LAYAR: Halaman Favorit / Saved Movies]
*Keterangan: Tempatkan gambar screenshot tampilan Halaman Favorit di sini.*
================================================================================
```

### 9. Halaman Profil & Pengaturan Akun
Menampilkan informasi akun, riwayat ulasan, edit username, ubah password, dan tombol keluar.

```text
================================================================================
[TEMPAT TANGKAPAN LAYAR: Halaman Profil & Pengaturan Akun]
*Keterangan: Tempatkan gambar screenshot tampilan Halaman Profil di sini.*
================================================================================
```

### 10. Modal Pilihan Foto Profil (Kamera, Galeri, Preset)
Menampilkan pilihan sumber foto profil dari Kamera, Galeri HP, atau Preset Avatar Sinematik.

```text
================================================================================
[TEMPAT TANGKAPAN LAYAR: Modal Pilihan Foto Profil]
*Keterangan: Tempatkan gambar screenshot tampilan Modal BottomSheet Foto Profil di sini.*
================================================================================
```

### 11. Modal Pengaturan Bahasa (Multi-Language)
Menampilkan modal pilihan bahasa (*Bahasa Indonesia, English, 日本語, 한국어*).

```text
================================================================================
[TEMPAT TANGKAPAN LAYAR: Modal Pengaturan Bahasa]
*Keterangan: Tempatkan gambar screenshot tampilan Modal Pengaturan Bahasa di sini.*
================================================================================
```

### 12. Pop-Up Notifikasi Melayang Atas (Top Toast Banner)
Menampilkan notifikasi konfirmasi aksi melayang di bagian atas layar (*Top Toast*).

```text
================================================================================
[TEMPAT TANGKAPAN LAYAR: Top Toast Notification Banner]
*Keterangan: Tempatkan gambar screenshot Notifikasi Melayang Atas di sini.*
================================================================================
```

---

## 🛠️ Teknologi dan Package

| Teknologi / Package  | Kegunaan |
| :--- | :--- |
| **Flutter SDK** | Framework utama pembangun aplikasi mobile multi-platform. |
| **Dart** | Bahasa pemrograman aplikasi. |
| **Cinemeta REST API** | Sumber data katalog, detail, dan rekomendasi film real-time. |
| **Wikipedia API** | Sumber pengambilan foto asli pemain (*Cast*) secara otomatis. |
| **`http`** | Mengirimkan permintaan HTTP/REST API ke server. |
| **`shared_preferences`** | Menyimpan data akun, favorit, ulasan, dan preferensi bahasa secara lokal. |
| **`image_picker`** | Mengambil foto profil dari Kamera atau Galeri HP. |
| **`url_launcher`** | Membuka tautan trailer YouTube dan pencarian Google Aktor di browser/aplikasi luar. |
| **`cupertino_icons`** | Menyediakan ikon estetis gaya iOS/Material. |

---

## 📂 Struktur Proyek

Struktur berkas utama aplikasi **MOVIEVERSE**:

```text
UAS/
├── assets/
│   ├── icons/          # Ikon kustom antarmuka (heart, star, search, explore, dll.)
│   └── logo/           # Logo resmi MOVIEVERSE
├── lib/
│   ├── main.dart       # Entry point utama & konfigurasi tema aplikasi
│   ├── model/
│   │   └── movie.dart  # Model data struktur objek film & pemetaan JSON
│   ├── view/
│   │   ├── animated_popup.dart   # Notifikasi pop-up melayang atas (Top Toast Banner)
│   │   ├── app_colors.dart       # Tema warna sinematik hitam murni & neon cyan
│   │   ├── detail.dart           # Halaman detail film, trailer, cast, & ulasan
│   │   ├── favorites.dart        # Halaman daftar film favorit tersimpan
│   │   ├── home.dart             # Halaman utama, hero carousel, & filter side drawer
│   │   ├── login.dart            # Halaman masuk akun pengguna (Sign In)
│   │   ├── main_navigation.dart  # Bilah navigasi kapsul melayang (3-Tab Nav Bar)
│   │   ├── profile.dart          # Halaman profil, ubah foto, password, & bahasa
│   │   ├── register.dart         # Halaman pendaftaran akun baru (Sign Up)
│   │   ├── shimmer_loading.dart  # Komponen indikator shimmer skeleton loading
│   │   └── splash.dart           # Halaman splash screen dengan logo animasi
│   └── viewmodel/
│       ├── favorites_store.dart   # Pengelolaan data favorit lokal per akun
│       ├── fetchmovie.dart        # Layanan request data REST API film
│       ├── language_store.dart     # Pengelolaan terjemahan multi-bahasa real-time
│       ├── movie_review_store.dart # Pengelolaan ulasan & rating bintang lokal
│       └── user_auth_store.dart   # Pengelolaan autentikasi & sesi profil akun
├── test/
│   └── widget_test.dart# Pengujian otomatis widget aplikasi
├── Laporan_Praktikum_MOVIEVERSE.docx # Berkas Laporan Praktikum Format Word
└── pubspec.yaml        # Konfigurasi dependensi dan aset proyek
```

---

## 🚀 Cara Menjalankan Aplikasi

### 1. Persiapan Perangkat
Pastikan perangkat pengembangan Anda telah memiliki:
- Flutter SDK.
- Dart SDK yang sesuai dengan versi Flutter.
- Android Studio atau Visual Studio Code.
- Android Emulator atau perangkat Android fisik untuk menjalankan aplikasi.
- Git.

### 2. Kloning Repositori
Buka terminal, kemudian jalankan perintah berikut:
```bash
git clone https://github.com/Karina-Ana/UAS_MOVIEVERSE.git
```
Masuk ke direktori proyek:
```bash
cd UAS_MOVIEVERSE
```

### 3. Instal Dependensi
Jalankan perintah berikut untuk mengunduh package yang dibutuhkan:
```bash
flutter pub get
```

### 4. Periksa Konfigurasi Flutter
Pastikan instalasi Flutter telah siap:
```bash
flutter doctor
```

### 5. Jalankan Aplikasi
Hubungkan perangkat Android atau nyalakan emulator, lalu jalankan:
```bash
flutter run
```

### 6. Build APK Debug (Opsional)
Untuk membuat berkas APK installer pada perangkat Android, jalankan:
```bash
flutter build apk --debug --android-skip-build-dependency-validation
```
Berkas APK installer tersedia di:
```text
build/app/outputs/flutter-apk/app-debug.apk
```

---

## 📱 Penggunaan Aplikasi

1. **Buka Aplikasi MOVIEVERSE**: Nikmati Splash Screen animasi logo MOVIEVERSE.
2. **Masuk / Daftar Akun**: Masuk dengan akun Anda atau daftar akun baru di halaman Register.
3. **Eksplorasi Katalog**: Jelajahi Hero Carousel Banner film unggulan dan rilis terbaru di halaman Home.
4. **Filter & Pencarian**: Gunakan Quick Genre Chips atau buka Side Drawer Filter untuk menyaring film berdasarkan Genre, Rating, Tahun (`≤ 2016`), atau Negara Asal.
5. **Detail Film & Trailer**: Pilih film untuk melihat informasi detail, dan klik tombol **WATCH TRAILER** untuk membuka video trailer di YouTube.
6. **Cast & Google Search**: Lihat foto wajah asli pemain film dari Wikipedia, lalu klik foto pemain untuk membuka profil lengkap di Google.
7. **Beri Ulasan & Rating**: Isikan nilai rating 1–5 bintang dan tuliskan komentar ulasan Anda.
8. **Simpan Favorit**: Tekan ikon Hati untuk menyimpan film favorit ke daftar Favorit per akun Anda.
9. **Pengaturan Profil & Bahasa**: Buka tab Profil untuk mengganti foto profil (Kamera/Galeri/Preset), mengubah password, atau mengganti Bahasa aplikasi (*Indonesia, English, 日本語, 한국어*).

---

## 🎓 Informasi Proyek

- **Nama Aplikasi:** MOVIEVERSE (UAS Edition)
- **Jenis Aplikasi:** Katalog, Informasi, & Ulasan Film Mobile
- **Target Platform:** Android
- **Framework:** Flutter
- **Bahasa Pemrograman:** Dart
- **Repositori GitHub:** [https://github.com/Karina-Ana/UAS_MOVIEVERSE.git](https://github.com/Karina-Ana/UAS_MOVIEVERSE.git)
