# 🎬 MOVIEVERSE (UAS Edition)

**MOVIEVERSE** adalah aplikasi portal katalog, informasi, dan ulasan film berbasis mobile yang dikembangkan menggunakan **Flutter** dan **Dart**. Aplikasi ini dirancang dengan antarmuka sinematik hitam murni (*cinematic pure black theme*), menyajikan informasi film secara *real-time* dari REST API, fitur pencarian live, pemfilteran dinamis, penilaian ulasan & rating bintang, penyimpanan favorit per akun, serta dukungan multi-bahasa yang dapat berganti secara *real-time*.

---

## ✨ Fitur Utama Aplikasi

- **🚀 Splash Screen & Autentikasi Akun** — Tampilan pembuka dengan logo animasi MOVIEVERSE serta sistem Login & Register berbasis email/username dan kata sandi.
- **🎯 Floating Glassmorphic Nav Bar** — Bilah navigasi kapsul melayang 3-tab (*Home, Favorit, Profil*) dengan pendaran indikator aktif Cyan Neon.
- **🎠 Hero Carousel Banner & Quick Filter** — Banner film unggulan terbaru yang memutar otomatis dan pilihan chip genre cepat.
- **🗂️ Panel Side Drawer Filter** — Pemfilteran mendalam berdasarkan Urutan (*Popular, Top Rated, A–Z*), Genre, Tahun Rilis (`≤ 2016`), dan Negara Asal.
- **🎬 Detail Film & Trailer YouTube** — Menyajikan informasi film rinci (durasi, rilis, negara, bahasa, sertifikasi usia, penghargaan, penulis) dan tombol trailer YouTube.
- **🎭 Foto Asli Cast & Google Search** — Menampilkan foto wajah asli para pemain (*Cast*) dari API Wikipedia dan akses cepat ke pencarian Google Aktor.
- **⭐ Ulasan & Rating Komunitas** — Formulir penilaian rating 1–5 bintang, penulisan ulasan, dan pengelolaan riwayat ulasan pribadi.
- **❤️ Manajemen Film Favorit** — Menyimpan koleksi film favorit per akun dengan pencarian lokal interaktif.
- **👤 Pengaturan Profil & Foto (Kamera, Galeri, Preset)** — Memperbarui nama pengguna, kata sandi, dan foto profil dari Kamera HP, Galeri, atau Preset Avatar.
- **🌐 Multi-Bahasa Real-Time** — Dukungan 4 bahasa utama (**Bahasa Indonesia 🇮🇩, English 🇺🇸, 日本語 🇯🇵, 한국어 🇰🇷**) tanpa perlu memuat ulang aplikasi.
- **🔔 Top Toast & Shimmer Loading** — Notifikasi melayang di atas layar dan indikator kerangka pemuatan (*skeleton loading*).

---

## 📸 Garis Besar Tampilan Aplikasi

---

### 1. Autentikasi & Splash Screen

Menampilkan halaman pembuka (*Splash Screen*) dengan logo animasi MOVIEVERSE serta formulir masuk (*Login*) dan pendaftaran akun baru (*Register*).

<div align="center">

<img width="714" height="1599" alt="WhatsApp Image 2026-12-09 at 19 28 14" src="https://github.com/user-attachments/assets/c7838cd9-a8c5-439e-9119-8cf39b2383b3" />


</div>

---

### 2. Halaman Utama (Home) & Filter Katalog

Menampilkan Hero Carousel Banner film unggulan, chip genre cepat, katalog film, bilah navigasi melayang (*Floating Nav Bar*), dan panel samping *Side Drawer Filter*.

<div align="center">

<img width="714" height="1599" alt="WhatsApp Image 2026-12-12 at 17 44 48 (1)" src="https://github.com/user-attachments/assets/8693145b-a101-469f-8958-8b84174dc1b9" />


</div>

---

### 3. Detail Film, Cast & Ulasan Rating

Menampilkan informasi rinci film, poster overlay, tombol trailer, foto wajah asli para pemain (*Cast*), serta formulir ulasan & rating bintang 1–5.

<div align="center">

<img width="253" height="1600" alt="WhatsApp Image 2026-12-12 at 20 46 30" src="https://github.com/user-attachments/assets/a5d37299-e8e6-4fba-94e1-5409dcf04411" />


</div>

---

### 4. Profil, Favorit & Pengaturan Bahasa

Menampilkan daftar film favorit tersimpan, pengaturan akun, ubah foto profil (Kamera/Galeri/Preset), serta modal pemilih bahasa (*Multi-Language*).

<div align="center">

<img width="714" height="1599" alt="WhatsApp Image 2026-12-12 at 17 44 48" src="https://github.com/user-attachments/assets/2c6de6fe-8979-4414-84d0-5c91c4541ddc" />
<img width="489" height="1599" alt="WhatsApp Image 2026-12-12 at 20 44 22" src="https://github.com/user-attachments/assets/82938883-421f-40f4-ad6e-e9e4229f9db0" />


</div>

---

## 🛠️ Teknologi dan Package

| Teknologi / Package | Kegunaan |
| :--- | :--- |
| **Flutter SDK** | Framework utama pembangun aplikasi mobile multi-platform. |
| **Dart** | Bahasa pemrograman aplikasi. |
| **Cinemeta REST API** | Sumber data katalog, detail, dan rekomendasi film real-time. |
| **Wikipedia API** | Sumber pengambilan foto asli pemain (*Cast*) secara otomatis. |
| **`http`** | Mengirimkan permintaan HTTP/REST API ke server. |
| **`shared_preferences`** | Menyimpan data akun, favorit, ulasan, dan preferensi bahasa secara lokal. |
| **`image_picker`** | Mengambil foto profil dari Kamera atau Galeri HP. |
| **`url_launcher`** | Membuka trailer YouTube dan pencarian Google Aktor di luar aplikasi. |
| **`cupertino_icons`** | Menyediakan ikon estetis antarmuka. |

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
├── Laporan_Praktikum_MOVIEVERSE.docx # Berkas Laporan Praktikum Format Word
└── pubspec.yaml        # Konfigurasi dependensi dan aset proyek
```

---

## 🚀 Cara Menjalankan Aplikasi

### 1. Persiapan Perangkat
Pastikan perangkat pengembangan Anda telah memiliki:
- Flutter SDK & Dart SDK.
- Android Studio atau Visual Studio Code.
- Android Emulator atau perangkat HP Android fisik.
- Git.

### 2. Kloning Repositori
```bash
git clone https://github.com/Karina-Ana/UAS_MOVIEVERSE.git
cd UAS_MOVIEVERSE
```

### 3. Instal Dependensi
```bash
flutter pub get
```

### 4. Jalankan Aplikasi
```bash
flutter run
```

### 5. Build APK Debug (Opsional)
```bash
flutter build apk --debug --android-skip-build-dependency-validation
```
Berkas APK installer tersedia di: `build/app/outputs/flutter-apk/app-debug.apk`

---

## 🎓 Informasi Proyek

- **Nama Aplikasi:** MOVIEVERSE (UAS Edition)
- **Jenis Aplikasi:** Katalog, Informasi, & Ulasan Film Mobile
- **Target Platform:** Android
- **Framework:** Flutter
- **Bahasa Pemrograman:** Dart
- **Repositori GitHub:** [https://github.com/Karina-Ana/UAS_MOVIEVERSE.git](https://github.com/Karina-Ana/UAS_MOVIEVERSE.git)
