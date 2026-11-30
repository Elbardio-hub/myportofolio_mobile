# myportofolio_mobile

[![CI](https://github.com/Elbardio-hub/myportofolio_mobile/actions/workflows/main.yaml/badge.svg?branch=main)](https://github.com/Elbardio-hub/myportofolio_mobile/actions/workflows/main.yaml)

MyPortfolio Mobile adalah aplikasi portofolio pribadi berbasis Flutter yang terhubung ke backend Django REST Framework (DRF). Aplikasi menampilkan identitas pemilik dan menu untuk melihat serta menambah **Experience** dan **Education**, menambah sertifikasi, serta login/logout dengan autentikasi token.

- **Backend Django (DRF):** <https://github.com/Elbardio-hub/myportofolio>
- **Bagian yang diintegrasikan pada Assignment 9:** Education (`/api/v1/educations/`)

## Fitur

| Fitur | Endpoint | Autentikasi |
| --- | --- | --- |
| Daftar education (pull-to-refresh, loading/error/empty state) | `GET /api/v1/educations/` | Publik |
| Detail education (seluruh field) | data dari daftar | Publik |
| Tambah education | `POST /api/v1/educations/` | `Authorization: Token <key>` (superuser) |
| Edit education *(ekstra)* | `PATCH /api/v1/educations/<id>/` | Token (superuser / grup Editor) |
| Hapus education *(ekstra)* | `DELETE /api/v1/educations/<id>/` | Token (superuser) |
| Login / logout | `POST /api/v1/auth/token/`, `POST /api/v1/auth/logout/` | username + password / Token |

Jika server membalas **401** (misalnya token dihapus lewat Django Admin), aplikasi menghapus sesi, menampilkan SnackBar, lalu meminta login kembali. Setelah login ulang, data formulir yang sudah diisi langsung dikirim ulang.

## Setup

### Prasyarat

- Flutter **3.47.9** (stable, Dart 3.13.7). Versi ini sama dengan yang di-pin di CI.
- Python 3.12+ untuk backend Django.

### 1. Jalankan backend Django

```bash
git clone https://github.com/Elbardio-hub/myportofolio.git
cd myportofolio
python -m venv env
env\Scripts\activate            # macOS/Linux: source env/bin/activate
pip install -r requirements.txt
python manage.py migrate
python manage.py createsuperuser   # hanya superuser yang boleh menambah/menghapus education
python manage.py runserver
```

Endpoint education memakai `TokenAuthentication` (di urutan pertama) dan `SessionAuthentication`, sehingga request dari Flutter cukup membawa header `Authorization: Token <key>`.

### 2. Generate kode JSON (`build_runner`)

Berkas `*.g.dart` tidak di-commit (ada di `.gitignore`), jadi wajib di-generate setelah clone dan setiap kali model di `lib/models/` berubah:

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs
# atau selama development: dart run build_runner watch --delete-conflicting-outputs
```

### 3. Jalankan aplikasi dengan `API_BASE_URL`

Base URL dibaca dari `--dart-define=API_BASE_URL` (lihat [lib/config.dart](lib/config.dart)). Nilai default-nya `http://10.0.2.2:8000`, yaitu alamat komputer host jika dilihat dari Android emulator.

```bash
# Android emulator (memakai default http://10.0.2.2:8000)
flutter run

# Chrome / web
flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:8000

# Perangkat fisik di jaringan yang sama (jalankan Django dengan runserver 0.0.0.0:8000
# dan tambahkan IP tersebut ke ALLOWED_HOSTS)
flutter run --dart-define=API_BASE_URL=http://<IP-komputer>:8000
```

### 4. Verifikasi end-to-end

1. Tanpa login, buka **Lihat Education** (kartu di halaman utama atau menu drawer **Education**). Daftar tampil karena GET bersifat publik.
2. Tekan **Tambah Education** (kartu, drawer, atau tombol **Tambah** di daftar). Aplikasi meminta login dulu; login memakai akun superuser.
3. Isi formulir lalu tekan **Save**. Dialog konfirmasi muncul, lalu daftar education dibuka/disegarkan sehingga entri baru langsung terlihat. Cek juga di `http://localhost:8000/education/` atau `http://localhost:8000/api/v1/educations/`.
4. Uji 401: login di Flutter, hapus token user di Django Admin (**Auth Token › Tokens**), lalu kirim formulir. Aplikasi menghapus sesi dan membuka halaman login lagi.
5. Logout lewat kartu **Logout** atau menu drawer.

### 5. Pemeriksaan kualitas (sama seperti CI)

```bash
dart format --output=none --set-exit-if-changed lib test
flutter analyze lib test
flutter test
flutter build apk --release
```

## CI/CD

Workflow [.github/workflows/main.yaml](.github/workflows/main.yaml) berjalan setiap push ke `main` dan setiap pull request:

1. **`build`**: memanggil reusable workflow `very_good_workflows` (`flutter_package.yml@v2`) dengan Flutter 3.47.9. Job ini menjalankan `flutter pub get`, `build_runner`, pemeriksaan format, `flutter analyze`, dan `very_good test` dengan coverage (berkas `*.g.dart` dikecualikan).
2. **`build_apk`**: berjalan hanya jika `build` lulus. Job ini menyiapkan JDK 17 dan Flutter 3.47.9, menjalankan `build_runner`, membangun `flutter build apk --release`, lalu mengunggah artefak **`app-release-apk`** yang bisa diunduh dari halaman run di tab **Actions**.

## Struktur Kode

```text
lib/
├── config.dart                 # API_BASE_URL dari --dart-define
├── main.dart                   # MultiProvider: ApiClient + AuthState
├── models/                     # Model @JsonSerializable (Experience, Education)
├── services/
│   ├── api_client.dart         # HTTP client DRF + ApiException
│   └── auth_state.dart         # Token sesi (ChangeNotifier)
├── screens/                    # Halaman: menu, login, list/detail/form
└── widgets/                    # ItemCard, LeftDrawer, auth_guard, api_error_handler
test/
├── models/                     # Unit test model
├── services/                   # Unit test ApiClient dengan MockClient
├── screens/                    # Widget test list, detail, form
└── widget_test.dart            # Widget test halaman utama & navigasi
```

### Tugas Individu 7
1. Widget tree adalah strutur pohon yang menggmabarkan bagaimana seluruh widget disusun untuk membuat suatu aplikasi flutter. Setiap widget dapat memiliki anak (child), widget yang berada di dalam widget tersebut (nested) dan induk(parent), widget yang membungkus widget tsb. Contohnya, widget Row dapat memiliki beberapa Column, dan setiap Column dapat berisi Icon dan Text. Jika state suatu widget berubah, widget tersebut dan anak-anak yang terlibat dapat dibangun ulang.

2. Widget yang digunakan dalam aplikasi ini ada beberapa dimulai dari MyApp sebagai widget utama dan MaterialApp untuk mengatur tema serta halaman awal aplikasi. MyHomePage menyusun halaman utama (home), sedangkan Scaffold menyediakan strutur atau kerangka halaman dan AppBar menampilkan judul aplikasi.

Row menyusun widget secara horizontal, sedangkan Column menyusunnya secara vertikal. Padding memberi ruang di sekitar widget, SizedBox memberi jarak antar widget, Center menempatkan widget ditengah, dan Container mengatur ukuran serta ruang di dalamnya.

InfoCard menampilkan identitas menggunakan card, sedangkan Gridview.count menyusun tombol dalam bentuk grid. ItemCard menampilkan tombol dengan Material sebagai tampilannya dan InkWell untuk menangani ketukan. Text menapilkan tulisan, Icon menampilkan ikon, dan SnackBar menampilkan pesan ketika tombol ditekan.

3. MaterialApp adalah widget yang digunakan untuk mengatur konfigurasi utama aplikasi Flutter, seperti tema warna, judul aplikasi, dan halaman utama. Widget ini biasanya digunakan sebagai root widget karena menjadi dasar bagi widget lain dalam aplikasi dan menyediakan pengaturan tampilan yang dapat digunakan oleh widget di bawahnya.

4. StatelessWidget adalah widget yang tidak memiliki state internal yang berubah secara dinamis, sehingga cocok digunakan untuk tampilan yang tetap, seperti informasi profil. Sementara itu, StatefulWidget adalah widget yang memiliki state yang dapat berubah, sehingga cocok digunakan untuk tampilan yang perlu diperbarui akibat interaksi pengguna, seperti penghitung angka.

5. BuildContext adalah objek yang menunjukkan posisi suatu widget dalam widget tree. BuildContext penting karena memungkinkan widget mengakses informasi dari widget lain yang berada di atasnya. Dalam metode build(BuildContext context), objek context dapat digunakan untuk mengambil tema dengan Theme.of(context), mendapatkan ukuran layar dengan MediaQuery.of(context), atau menampilkan SnackBar dengan ScaffoldMessenger.of(context).

6. Hot reload adalah fitur Flutter yang memungkinkan perubahan kode langsung terlihat tanpa menghilangkan state aplikasi. Sementara itu, hot restart menjalankan ulang aplikasi dan menghapus state sebelumnya. Hot restart diperlukan jika perubahan terjadi pada bagian seperti main() atau initState() yang tidak dijalankan ulang oleh hot reload. Adapun full restart diperlukan jika terdapat perubahan pada kode native, seperti Java, Kotlin, Objective-C, atau Swift, karena aplikasi perlu dikompilasi dan dijalankan ulang.

### AI Disclosure
Menggunakan ChatGPT dalam memahami konsep-konsep dan meberikan contoh konkret yang sulit dipahamai hanya dengan membaca penjelasan di tutorial atau di google.

### Tugas Individu 8
1. 
- Navigator.push() menaruh halaman baru di atas tumpukan. halaman lama tetap ada di bawahnya sehingga pegguna bisa kembali ke halaman lama dengan menekan tombol back.
- Navigator.pushReplacement() mengganti halaman paling atas dengan halaman baru. Halaman lama dihapus. jadi tombol back tidak aakan kembali ke halaman lama.
- Navigator.pop() Mendelete halaman paling atas, sehingga pengguna kembali ke halaman dibawahnya.

Kartu aksi Tambah Sertifikasi membuka formulir dengan Navigator.push() di 'project_card.dart', sehingga pengguna bisa kembali ke halaman utama dengan tombol back perangkat atau browser. Opsi home di drawer memakai Navigator.pushReplacement() dengan MaterialpageRoute(builder: (context) => MyHomePage()). Halaman formulir yg sedang terbuka diiganti dengan halaman utama, tanpa menumpuk halaman formulir di bawahnya.

2. Scaffold adalah kerangka halaman: appBar di atas, drawer di samping, dan body di tengah. Karena halama utama, formulir project, dan formulir sertifikasi sama-sama menggunakan Scaffold, susunan semua halaman jadi seragam: judul selalu di appBar, dan menu navigasi selalu di ikon ☰. Drawer nya juga satu widget yg sama (LeftDrawer), jd jika saya menambhakan opsi baru, opsi itu akan lgsgs muncul di semua halaman. contoh warna tema: di main.dart saya mengatur ColorScheme.fromSeed(seedColor: colors.indigo). Warna itu saya ambil dengan Theme.of(context).colorScheme.primary utk AppBar di halamn utama, serta Appbar dan tombol Simpan di halam sertifikasi. Jd warnanya konsisten, dan cukup diubah di satu tempat (main.dart) jika ingin mengubah tema.

3. Formulir disusun sebagai Form -> SingleChildScrollView -> Column sehingga setiap input tampil satu per baris dari atas ke bawah. Susunan satu kolom paling mudah dibaca dan diisi di layar ponsel yang sempit, dan urutannya jelas: nama, penerbit, tanggal, lalu tombol Simpan.
- Widget pengatur jarak: setiap field dibungkus padding (8 piksel), dan SingleChildScrollView juga diberi padding. Hasilnya, field tidak saling menempel, tidak mepet ke tepi layar, dan lebih mudah disentuh.
- formulir punya 6 input dan 1 tombol, yang bisa lebih tinggi dari layar, apalagi saat papan ketik muncul dan menutupi setengah layar. Tanpa SingleChildScrollView, isi yang tidak muat akan terpotong dan tombol Simpan tidak bisa dijangkau. Dengan penggulir, pengguna cukup menggeser layar untuk mencapai semua input dan tombol Simpan.

4. GlobalKey<FormState> adalah pegangan untuk mengakses Form dari luar, misalnya dari tombol Simpan. Lewat _formKey.currentState saya bisa memanggil validate() dan reset().
Validator adalah fungsi pemeriksa di setiap field. Fungsi ini mengembalikan pesan error kalau isisan salah, atau null kalau benar. validate() menjalankan semua validator sekaligus. kalau ada yg gagal, pesan error akan tampil di bawah field terakait dan validate() mengembalikan false, jadi dialog tidak muncul. Dialog ringkasan hanya muncul jika semua field lolos.
Contoh nilai yang ditolak: URL Kredensial `www.google.com` ditolak dengan pesan *"URL tidak valid! Contoh: https://example.com"* karena tidak diawali `http://` atau `https://`. Contoh lain: Nama Sertifikasi yang hanya berisi spasi ditolak karena kosong setelah di-`trim()`.
Memilih jenis input atau papan ketik saja belum cukup karena `keyboardType: TextInputType.url` hanya **mengubah tampilan papan ketik** (menambahkan tombol `/` dan `.com`), tetapi **tidak membatasi** apa yang diketik. Pengguna tetap bisa mengetik `abc`, menempelkan (*paste*) teks sembarang, atau memakai keyboard laptop saat dijalankan di Chrome. Begitu juga dengan date picker: kalender memang mencegah salah ketik tanggal, tetapi tidak tahu bahwa tanggal kedaluwarsa harus **setelah** tanggal terbit. Aturan seperti itu hanya bisa dipastikan oleh `validator`.

### AI Disclosure
Menggunakan gemini untuk memahami tutorial lebih dalam dan agar bisa mengimplementasikannya di Tugas Individu 8 dengan baik dan memeriksa pekerjaan hasil Tugas Individu 8 dan memabantu terkait dengan synatx serta jika ada yg error.

### Tugas Individu 9

1. **`@JsonSerializable(fieldRename: FieldRename.snake)` dan `@JsonKey(includeToJson: false)` vs `Map<String, dynamic>` mentah.**
   Dengan model, kontrak data dengan `EducationSerializer` ditulis **satu kali** di [lib/models/education.dart](lib/models/education.dart). `FieldRename.snake` otomatis memetakan nama Dart `startedYear` ke key DRF `started_year`, sehingga tidak ada string key yang diketik ulang di setiap widget. Kompiler juga memeriksa tipe (`int startedYear`, `int? endedYear`), dan data mentah langsung diubah menjadi objek yang aman dipakai UI. `@JsonKey(includeToJson: false)` dipasang pada field yang ditetapkan server (`id`, `is_ongoing`, `is_starred`, `star_count`, `starred_by_names`): field ini **dibaca** dari respons tetapi **tidak pernah dikirim** di body POST/PATCH. Field opsional diberi default (`description = ''`, `starCount = 0`), jadi respons yang tidak memuat field tersebut tidak membuat aplikasi crash.
   **Bug yang dicegah di model Education:** kalau widget menyusun Map manual dan salah mengetik `'end_year'` alih-alih `'ended_year'`, DRF **diam-diam mengabaikan** key yang tidak dikenal, menyimpan `ended_year = null`, dan membalas `201 Created`. Pendidikan yang sudah selesai jadi tersimpan sebagai "Sedang ditempuh" tanpa ada error sama sekali. Dengan model, key dihasilkan dari nama field oleh generator, dan unit test `toJson sends only writable fields in snake_case` mengunci bentuk body-nya. Bug kedua yang dicegah: Map hasil `jsonDecode` yang dipakai ulang untuk PATCH ikut membawa `id`, `star_count`, dan `is_ongoing`, sehingga client terlihat seolah-olah boleh mengubah nilai yang sebenarnya dihitung server.

2. **`Future` di `initState()` dan `ApiException` vs `null`.**
   `build()` bisa dipanggil berkali-kali: setiap `setState`, keyboard muncul (MediaQuery berubah), tema berubah, parent rebuild, atau hot reload. Jika `getEducations()` dipanggil di `build()`, setiap rebuild membuat `Future` baru, yang berarti **request HTTP baru**. `FutureBuilder` lalu menganggapnya future berbeda dan kembali ke status `waiting`, sehingga spinner berkedip, kuota/baterai terbuang, dan server dibanjiri request (bisa menjadi loop jika hasilnya memicu rebuild). `initState()` hanya berjalan sekali per `State`, jadi request awal terkirim sekali. Refresh dilakukan secara eksplisit lewat `_reload()` yang membuat future baru di dalam `setState` (dipakai oleh `RefreshIndicator` dan tombol **Retry**).
   `ApiClient` melempar `ApiException` karena `null` menghilangkan informasi **mengapa** request gagal dan mencampuradukkan "tidak ada data" dengan "terjadi error". Contohnya, jika `getEducations()` mengembalikan `null`/`[]` saat server 500, layar menampilkan "Belum ada data education", padahal server sedang bermasalah. Dengan exception, `FutureBuilder` masuk ke `snapshot.hasError` (layar error + Retry). Pemanggil juga bisa bercabang berdasarkan `statusCode`: 401 menghapus sesi dan meminta login ulang, 403/400 menampilkan pesan DRF (`userMessage`, misalnya `school: This field may not be blank.`). Tipe kembalian tetap non-nullable (`Future<List<Education>>`), sehingga kode UI tidak dipenuhi pengecekan `null`.

3. **`SessionAuthentication` vs `TokenAuthentication`.**
   `SessionAuthentication` (Tutorial 04/07): setelah login, Django menyimpan sesi di database dan browser memegang cookie `sessionid` yang **dikirim otomatis** di setiap request. Karena cookie terkirim otomatis, situs lain bisa memicu request atas nama user (CSRF), sehingga request yang mengubah data wajib membawa token CSRF (`X-CSRFToken`). Mekanisme ini cocok untuk halaman web Django yang dirender server dan JavaScript `fetch` di template.
   `TokenAuthentication` (Tutorial 10): client menukar username/password ke `POST /api/v1/auth/token/`, menyimpan token di memori (`AuthState`), lalu **secara eksplisit** mengirim `Authorization: Token <key>` di setiap request tulis. Header ini tidak dikirim otomatis oleh browser, sehingga tidak rentan CSRF dan tidak perlu token CSRF. Ini cocok untuk aplikasi mobile yang tidak punya cookie jar maupun alur CSRF ala browser. Token juga bisa dicabut (endpoint logout atau Django Admin), dan setelah itu request membalas 401.
   Kedua mekanisme tetap aktif karena backend melayani **dua jenis client sekaligus**: halaman web Django (template + `fetch` dengan cookie sesi dan CSRF) dan aplikasi Flutter (token). DRF mencoba authenticator sesuai urutan dan memakai yang pertama berhasil. Menghapus Session akan merusak web, sedangkan menghapus Token akan merusak mobile. Pada endpoint education, `TokenAuthentication` sengaja diletakkan **pertama** karena DRF memakai authenticator pertama untuk header `WWW-Authenticate`. Jika `SessionAuthentication` yang pertama, token yang tidak valid akan diubah menjadi **403**, padahal aplikasi butuh **401** untuk tahu sesinya harus dihapus.

4. **Pipeline `.github/workflows/main.yaml` dan `*.g.dart` di `.gitignore`.**
   Job **`build`** memanggil reusable workflow `VeryGoodOpenSource/very_good_workflows/.github/workflows/flutter_package.yml@v2`. Di balik layar, job ini melakukan checkout, menyiapkan Flutter (di-pin ke 3.47.9 dengan cache), `flutter pub get`, lalu menjalankan input `setup` (`dart run build_runner build --delete-conflicting-outputs`) untuk membuat `*.g.dart`. Setelah itu job memeriksa format dengan `dart format --set-exit-if-changed lib test`, menganalisis statis dengan `flutter analyze lib test` (aturan `flutter_lints`; issue level info pun membuat job gagal), dan menjalankan seluruh unit/widget test dengan `very_good test --coverage --optimization --test-randomize-ordering-seed random`. Urutan test diacak supaya ketergantungan antar-test ketahuan, dan coverage dicek terhadap `min_coverage` dengan `*.g.dart` dikecualikan. Job **`build_apk`** memakai `needs: build`, jadi hanya berjalan jika semua pemeriksaan lulus. Job ini menyiapkan JDK 17 dan Flutter yang sama, menjalankan `build_runner`, `flutter build apk --release`, lalu mengunggah APK sebagai artefak **`app-release-apk`** yang bisa diunduh asisten dosen. Versi Flutter di-pin karena run Tutorial 10 gagal di langkah Analyze: CI otomatis memakai stable terbaru (3.50.1, Dart 3.14) yang berbeda dari versi pengembangan.
   `*.g.dart` di-ignore karena berkas itu **turunan deterministik** dari model + versi generator di `pubspec.lock`, bukan kode yang ditulis tangan. Jika di-commit, setiap perubahan model menghasilkan diff berisik dan rawan konflik merge. Selain itu ada risiko berkas basi: field ditambah di model tetapi lupa generate ulang, dan kode lama yang ter-commit tetap terkompilasi. Sumber kebenarannya cukup model dan lockfile; CI selalu membuat ulang `*.g.dart` dari checkout bersih lewat langkah `setup`, sehingga kode hasil generate dijamin sesuai dengan source terbaru, dan ini sekaligus menguji bahwa proses codegen bisa dijalankan dari nol. Karena alasan yang sama, `*.g.dart` dikecualikan dari `analysis_options.yaml` dan dari laporan coverage.

### AI Disclosure
Menggunakan Claude untuk membantu memahami tutorial 10 dan memandu mengerjakan Tugas Individu 9