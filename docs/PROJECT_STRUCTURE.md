# 🏗️ Struktur Project Wangku

Project Wangku dikembangkan menggunakan framework **Flutter** dengan pendekatan arsitektur berlapis (*Layered Architecture* / *Clean Architecture*). Struktur ini dirancang untuk memisahkan antara antarmuka pengguna (UI), manajemen status (*State Management*), logika bisnis, dan lapisan akses data. Tujuannya adalah agar kode sumber lebih modular, mudah diuji (*testable*), dan mudah dipelihara (*maintainable*).

---

## 📂 Pohon Direktori (Directory Tree)

Berikut adalah ringkasan dari pohon struktur proyek Wangku:

```text
Wangku/
├── android/            # Kode native Android (Kotlin/Gradle)
├── ios/                # Kode native iOS (Swift/Xcode)
├── linux/              # Kode native Linux
├── macos/              # Kode native macOS
├── web/                # File konfigurasi untuk build Web (HTML/JS)
├── windows/            # Kode native Windows
├── assets/             # Penyimpanan aset statis (gambar, ikon, font)
│   ├── images/
│   │   ├── auth/
│   │   └── logo/
├── docs/               # Dokumentasi proyek (UI prompt, struktur)
├── sql/                # Script SQL untuk database (Supabase/Postgres)
├── test/               # Kode untuk unit testing dan widget testing
└── lib/                # 🎯 KODE UTAMA APLIKASI DART/FLUTTER MENGINAP DI SINI
    ├── main.dart
    ├── config/
    ├── constants/
    ├── models/
    ├── pages/
    ├── providers/
    ├── repositories/
    ├── services/
    ├── theme/
    ├── utils/
    └── widgets/
```

---

## 🎯 Detail Direktori Utama (`lib/`)

Folder `lib/` adalah jantung dari aplikasi. Di sinilah semua logika dan antarmuka aplikasi Flutter ditulis.

### 1. `main.dart`
File *entry point*. Semua berawal dari sini. Bertanggung jawab untuk:
- Inisialisasi *dependencies* awal (seperti *shared preferences*, database lokal, dll).
- Konfigurasi root widget (`runApp`).
- Setup *state management* tingkat atas (misalnya deklarasi scope Provider).

### 2. `config/` (Konfigurasi Aplikasi)
Semua konfigurasi yang sifatnya menyeluruh terhadap lingkungan (*environment*) atau infrastruktur *third-party*.
- **Contoh riil di project**: `router.dart` (pengaturan navigasi aplikasi), `supabase_config.dart` (konfigurasi backend Supabase).

### 3. `constants/` (Nilai Tetap)
Berfungsi agar aplikasi tidak dipenuhi dengan tulisan/ukuran baku (*hardcode*), yang menyulitkan perbaikan di masa depan.
- **Contoh riil di project**: `app_assets.dart` (menyimpan daftar text statis / path aset gambar).

### 4. `models/` (Struktur Data / Entitas)
Berisi kelas Dart (*blueprint*) yang merepresentasikan struktur dari database ataupun *backend* API. Project ini juga diintegrasikan dengan *code generator* seperti `freezed` dan `json_serializable` (dilihat dari adanya file `.g.dart` dan `.freezed.dart`).
- **Contoh riil di project**: `user_model.dart`, `budget_model.dart`, `transaction_model.dart`, `category_model.dart`.
- **Fungsi Utama**: Melakukan *parsing* dan *mapping* (seperti `fromJson` dan `toJson`) untuk mengubah interaksi balasan API (JSON) menjadi objek siap pakai di Dart.

### 5. `pages/` atau `screens/` (Antarmuka Pengguna)
Berisi *file* antarmuka halaman penuh yang sudah dipisah ke dalam folder fiturnya masing-masing.
- **Contoh riil di project**: `auth/login_page.dart`, `dashboard/dashboard_page.dart`, `budget/budget_page.dart`, `transactions/transaction_list_page.dart`, `reports/reports_page.dart`.
- **Aturan**: Halaman hanya boleh berisikan susunan kode Visual (UI Layout) dan sekadar memicu aksi ke bagian `provider` (seperti saat tombol ditekan). Tidak diperkenankan melakukan kueri API/Database langsung dari sini.

### 6. `widgets/` (Komponen UI Reusable)
Potongan tampilan (UI) lepas yang sering dipakai kembali dan bisa dibagikan (*shareable*).
- **Contoh riil di project**: `app_button.dart`, `app_text_field.dart`, `transaction_list_item.dart`, `add_transaction_sheet.dart`, `auth_illustration.dart`.
- **Fungsi Utama**: Mendukung praktik *DRY (Don't Repeat Yourself)* untuk meringkas jumlah kode di halaman (*pages*).

### 7. `theme/` (Sistem Tema UI)
Tempat di mana identitas corak aplikasi (*branding*) dideklarasikan.
- **Contoh riil di project**: `app_theme.dart` (Tema bawaan/Custom), `app_colors.dart` (Kode HEX Warna Wangku), `lucide_icons.dart`.
- **Fungsi Utama**: Menyusun `ThemeData` untuk warna, tipografi (style font), ikon kustom, dan dekorasi UI secara menyeluruh agar seragam.

### 8. `providers/` (State Management)
Pusat persinyalan, otak logika alur kerja antara UI (*pages*) dan database (*repositories*).
- **Contoh riil di project**: `auth_provider.dart`, `dashboard_provider.dart`, `transaction_provider.dart`, `budget_provider.dart`, `report_provider.dart`.
- **Fungsi Utama**: Mengelola status sementara (Contoh: *Loading, Success, Error*). Bertugas merespons *event* dari pengguna dan memanggil UI untuk menggambar ulang (*rebuild*) sesaat setelah status data terbaru didapat.

### 9. `repositories/` (Lapisan Akses Data)
Khusus berfokus sebagai *jembatan komunikasi* ke lingkungan luar (API eksternal atau Supabase).
- **Contoh riil di project**: `transaction_repository.dart`, `budget_repository.dart`, `app_notification_repository.dart`.
- **Fungsi Utama**: Memuat proses kueri *Select*, *Insert*, *Update*, atau *Delete* via SDK Supabase. Outputnya akan diproses menjadi Model, dan diteruskan ke *Provider*.

### 10. `services/` (Layanan Bantuan Logika Spesifik Lokal)
Digunakan untuk fungsi operasional sistem di latar belakang atau service spesifik.
- **Contoh riil di project**: `budget_service.dart`, `budget_background_worker.dart`.
- **Fungsi Utama**: Mengeksekusi tugas khusus secara independen, contohnya sistem pengecekan/worker di latar belakang (Background Worker).

### 11. `utils/` (Fungsi Bantuan / Helpers)
Kelas atau himpunan fungsi utilitas universal.
- **Tujuan Khusus**: Ruang ini disiapkan untuk hal seperti `date_formatter.dart` (format hari/bulan) atau `currency_formatter.dart` (Format Rp), dll (saat ini mungkin belum semuanya dipecah ke sini).

---

## 🔄 Alur Komunikasi Data (Data Flow Architecture)

Untuk menjaga kode tetap bersih dan tidak tercampur aduk (*Spaghetti Code*), komunikasi lapisan diatur secara satu arah:

1. 💻 **UI (`pages/`)**: Pengguna menekan tombol "Login". `Page` akan membunyikan instruksi lewat `Provider`.
2. ⚙️ **State (`providers/`)**: `Provider` diinstruksikan bereaksi, seketika status layar menjadi *Loading*. Kemudian ia mengorder proses otentikasi kepada `Repository`.
3. 🌐 **Data (`repositories/`)**: `Repository` meneruskan instruksi berinteraksi langsung melalui fungsi SDK (contoh: Internet Database HTTP SDK). Mendapat respon kembali, mem-parsing formatnya menggunakan template dari lapisan **`models/`**.
4. ⚙️ **State (`providers/`)**: Mendapat *Model* kembali, `Provider` memutar arah berstatus *Sukses* lalu menyimpan cache profil lokal.
5. 💻 **UI (`pages/`)**: Menonton pembaruan yang terjadi dari Provider, otomatis merombak layar `Page` dari simbol putar *loading* menjadi halaman baru.


*Dokumentasi ini terus ber-evolusi dari waktu ke waktu jika ada arsitektur tambahan yang diselipkan.*
