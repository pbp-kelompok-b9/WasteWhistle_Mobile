# wastewhistle_mobile

**WasteWhistle Mobile - Powered by Flutter**

## Anggota
- Ahmad Rafa Robyan 2506620721
- Justin Lie 2506591961
- Priskila Abigail Magaini 2506590252
- Syakira Aqilah Amru 2506541622
- Adriel Raynard Davis Sihotang 2506587150

## Deskripsi Aplikasi
Tumpukan sampah yang tidak kunjung hilang? Sudah melaporkannya ke pihak berwajib tetapi seringkali terlupakan? WasteWhistle adalah solusinya.
Aplikasi WasteWhistle adalah aplikasi melacak dan menetapkan keberadaan sampah yang dilaporkan oleh pengguna aplikasi. Pada aplikasi ini, para pengguna dapat melaporkan titik sampah yang belum dibersihkan dan menghasilkan poin yang dapat ditukarkan dengan hadiah. Laporan yang sudah dibuat akan diterima oleh para staf dan akan diatasi segera. 

Melalui aplikasi ini, pengguna dapat melacak kondisi dari laporan yang sudah dibuat. Selain itu, pengguna dapat mencari info mengenai lokasi bank sampah terdekat, serta mendapatkan edukasi tambahan mengenai pemilahan sampah.

## Daftar Modul
1. Dashboard - Menampilkan lokasi laporan dan bank sampah serta memiliki fitur komentar untuk para user (Rafa)
2. Directory - Menampilkan daftar lokasi bank sampah, termasuk lokasi yang dikelola melalui backend atau berasal dari OpenStreetMap (Justin)
3. Reporting - Membuat tiket report dari user agar titik lokasi sampah dapat diatasi oleh staf (Adriel)
4. Education - Membuat halaman edukasi bagi user, serta memperbolehkan staf untuk menambahkan informasi-informasi penting mengenai pengelolaan sampah (Syakira)
5. Rewards - Menghitung jumlah poin yang diperoleh oleh user dan menampilkan data hadiah yang dapat ditukarkan (Priskila)

## Peran Pengguna

- Pengguna Terdaftar: Dapat melaporkan adanya sampah yang terlihat di sekeliling mereka dan memberikan peringatan di aplikasi dengan keberadaan sampah lainnya, serta mengakses informasi mengenai lokasi bank sampah, edukasi, dan hadiah.

- Staf (`is_staff`) dapat mengelola materi edukasi dan hadiah serta memoderasi komentar dan laporan. Pada Directory, aturan lebih spesifik: anggota grup Django `Staff` dapat mengubah lokasi bank sampah, sedangkan penambahan dan penghapusan lokasi hanya untuk superuser.

- Superuser dapat melakukan pengelolaan lintas modul sesuai izin setiap endpoint.

## Link Figma

https://www.figma.com/design/QfKI77MxBIhJvfUgibyrIF/WasteWhistle?node-id=233-546&t=glHIQ5naaoAtMKZi-0

## Integrasi Aplikasi Mobile dan Situs Web

Aplikasi Flutter dan situs WasteWhistle memakai backend Django dan database yang sama. Mobile mengakses Django REST Framework (DRF) melalui HTTP dan menerima data JSON. Karena sumber datanya sama, laporan, komentar, lokasi bank sampah, materi edukasi, poin, dan penukaran hadiah dapat digunakan lintas situs dan aplikasi.

### Konfigurasi dan autentikasi

`API_BASE_URL` adalah origin backend, tanpa akhiran path API. Path endpoint pada tabel di bawah ditambahkan ke origin tersebut. Reporting juga menerima `REPORTING_SERVER` untuk mengatur origin khusus; jika tidak diisi, nilainya mengikuti `API_BASE_URL`. 

Alur autentikasi aplikasi:

1. Pengguna baru mendaftar dengan `POST /education-api/v1/auth/register/`, mengirim `username`, `password1`, dan `password2`. Pendaftaran berhasil dengan status `201`; setelah itu pengguna masuk secara terpisah.
2. Saat login, aplikasi mengirim `username` dan `password` ke `POST /education-api/v1/auth/token/`. Backend mengembalikan token DRF.
3. Aplikasi menyimpan token selama sesi berjalan dan mengirimkannya pada request terproteksi melalui header `Authorization: Token <token>`. Token yang diperoleh dari API Education juga berlaku pada endpoint Comment, Directory, Rewards, dan Reporting karena semua modul memakai autentikasi token DRF yang sama.
4. `GET /education-api/v1/auth/me/` menyediakan username dan `is_staff` untuk menentukan akses fitur staf. Logout dikirim ke `POST /education-api/v1/auth/logout/`; backend menghapus token dan mengembalikan `204`.

Request JSON menggunakan `Content-Type: application/json`. Endpoint yang ditandai publik tetap dapat diakses tanpa token. DRF memvalidasi request, menerapkan izin modul, menyimpan perubahan, lalu mengembalikan data atau pesan error dengan status HTTP yang sesuai.

### Alur data antar modul

1. **Dashboard dan komentar:** Dashboard memuat semua titik laporan dari Reporting dan daftar lokasi bank sampah dari Directory untuk ditampilkan pada peta. Bagian komentar mengambil diskusi dari Comment. Pengguna login dapat menambahkan komentar; pemilik dapat mengedit atau menghapus komentarnya, sedangkan staf dapat menghapus komentar pengguna lain.
2. **Reporting:** Pengguna login membuat laporan dengan judul, deskripsi, latitude, longitude, dan opsional catatan lokasi. Backend mengisi pemilik laporan dari akun token. `GET /api/v1/reports/` menampilkan laporan milik pengguna, sedangkan `/map/` menyediakan semua laporan untuk peta. Laporan baru memberi 10 poin melalui integrasi model Rewards. Pemilik, staf, atau superuser dapat menandai laporan selesai; perubahan yang sama terlihat di situs dan aplikasi.
3. **Directory:** Aplikasi membaca daftar bank sampah dan dapat mencari dengan `?name=` pada nama, alamat, kontak, atau email. Endpoint mendukung pengelolaan data dengan batas izin tertera di tabel; data yang disimpan tersedia untuk tampilan peta dan halaman Directory.
4. **Education:** Aplikasi mengambil panduan sampah, informasi waktu penguraian, dan mitos/fakta dari endpoint publik. Pengguna login dapat memulai kuis harian, mengirim jawaban, dan melihat riwayat. Hanya akun `is_staff` yang dapat menambah, mengubah, atau menghapus materi edukasi.
5. **Rewards:** Katalog dan detail hadiah dapat dibaca publik. `/rewards/me/` menampilkan poin, level, voucher, dan transaksi pengguna; endpoint ini juga mengembalikan ringkasan guest saat belum login. Pengguna login menukar poin melalui `redeem`, yang memperbarui stok dan membuat kode voucher. Akun `is_staff` mengelola hadiah. Poin dari laporan dan penukaran dicatat sebagai transaksi di backend.

## Referensi Endpoint DRF

Semua path berikut relatif terhadap `API_BASE_URL`. `id` laporan, komentar, dan hadiah adalah ID record; ID materi Education dan bank sampah berbentuk UUID.

### Comment — `/comment-api/v1/`

Semua endpoint komentar memerlukan login melalui sesi Django atau token. Daftar mengembalikan seluruh komentar terbaru lebih dulu.

| Endpoint | Metode | Fungsi dan izin |
|---|---|---|
| `/comment-api/v1/comments/` | `GET` | Daftar komentar; pencarian isi dengan `?q=`. |
| `/comment-api/v1/comments/` | `POST` | Membuat komentar sebagai pengguna login. |
| `/comment-api/v1/comments/<id>/` | `GET` | Detail komentar. |
| `/comment-api/v1/comments/<id>/` | `PUT`, `PATCH` | Mengubah komentar sendiri. |
| `/comment-api/v1/comments/<id>/` | `DELETE` | Pemilik dapat menghapus komentar sendiri; staf/superuser dapat menghapus komentar siapa pun. |
| `/comment-api/v1/auth/token/` | `POST` | Mendapatkan token dengan `username` dan `password` (alternatif endpoint login Education). |
| `/comment-api/v1/auth/logout/` | `POST` | Menghapus token yang dikirim; memerlukan login. |

### Reporting — `/api/v1/`

Seluruh endpoint laporan memerlukan login. Daftar laporan dibatasi pada pemilik; endpoint peta menampilkan semua laporan.

| Endpoint | Metode | Fungsi dan izin |
|---|---|---|
| `/api/v1/reports/` | `GET` | Daftar laporan milik pengguna login. |
| `/api/v1/reports/` | `POST` | Membuat laporan; backend menetapkan pemilik dari token. |
| `/api/v1/reports/map/` | `GET` | Daftar semua laporan untuk peta bersama. |
| `/api/v1/reports/<id>/` | `GET` | Detail laporan sendiri. |
| `/api/v1/reports/<id>/` | `PUT`, `PATCH` | Mengubah laporan sendiri. |
| `/api/v1/reports/<id>/` | `DELETE` | Pemilik dapat menghapus laporan sendiri; staf/superuser juga dapat menghapus laporan lain. |
| `/api/v1/reports/<id>/resolve/` | `POST` | Menandai laporan selesai; dapat dilakukan pemilik, staf, atau superuser. |

Payload pembuatan laporan berisi `title`, `description`, `latitude`, `longitude`, dan opsional `location_note` serta UUID `submission_id`. Pengulangan `submission_id` dengan data yang sama mengembalikan laporan yang sama (`200`); jika isinya berbeda, backend mengembalikan `409`. Pembuatan pertama mengembalikan `201`. Field `is_resolved` bersifat read-only; gunakan aksi `resolve` untuk menandai laporan selesai.

### Directory — `/directory-api/v1/`

Pembacaan daftar dan detail publik. Pencarian `?name=` mencocokkan nama, alamat, nomor kontak, atau email.

| Endpoint | Metode | Fungsi dan izin |
|---|---|---|
| `/directory-api/v1/wastebanks/` | `GET`, `HEAD` | Daftar bank sampah. |
| `/directory-api/v1/wastebanks/` | `POST` | Menambah bank sampah; hanya superuser. |
| `/directory-api/v1/wastebanks/<uuid>/` | `GET`, `HEAD` | Detail bank sampah. |
| `/directory-api/v1/wastebanks/<uuid>/` | `PUT`, `PATCH` | Mengubah data; superuser atau anggota grup Django `Staff`. |
| `/directory-api/v1/wastebanks/<uuid>/` | `DELETE` | Menghapus data; hanya superuser. |
| `/directory-api/v1/auth/token/` | `POST` | Mendapatkan token DRF dengan `username` dan `password`. |
| `/directory-api/v1/auth/logout/` | `POST` | Menghapus token yang dikirim; memerlukan login. |

### Education — `/education-api/v1/`

Materi dapat dibaca tanpa login. Operasi tulis materi memerlukan `is_staff`. Seluruh fitur kuis dan endpoint `/auth/me/` memerlukan login.

| Endpoint | Metode | Fungsi dan izin |
|---|---|---|
| `/education-api/v1/auth/register/` | `POST` | Mendaftar dengan `username`, `password1`, dan `password2`. |
| `/education-api/v1/auth/token/` | `POST` | Login; menerima `username` dan `password`, mengembalikan token. |
| `/education-api/v1/auth/me/` | `GET` | Username dan flag `is_staff` pengguna login. |
| `/education-api/v1/auth/logout/` | `POST` | Menghapus token login; respons `204`. |
| `/education-api/v1/waste-guides/` | `GET`, `HEAD` | Daftar panduan; pencarian nama opsional dengan `?q=`. Hasil berupa `{ "results": [...] }`. |
| `/education-api/v1/waste-guides/` | `POST` | Menambah panduan; `is_staff`. |
| `/education-api/v1/waste-guides/<uuid>/` | `GET`, `HEAD` | Detail panduan. |
| `/education-api/v1/waste-guides/<uuid>/` | `PUT`, `PATCH`, `DELETE` | Mengubah atau menghapus panduan; `is_staff`. |
| `/education-api/v1/decomposition-infos/` | `GET`, `HEAD` | Daftar waktu penguraian dalam `results`. |
| `/education-api/v1/decomposition-infos/` | `POST` | Menambah informasi; `is_staff`. |
| `/education-api/v1/decomposition-infos/<uuid>/` | `GET`, `HEAD` | Detail waktu penguraian. |
| `/education-api/v1/decomposition-infos/<uuid>/` | `PUT`, `PATCH`, `DELETE` | Mengubah atau menghapus informasi; `is_staff`. |
| `/education-api/v1/myths-facts/` | `GET`, `HEAD` | Daftar mitos/fakta dalam `results`. |
| `/education-api/v1/myths-facts/` | `POST` | Menambah mitos/fakta; `is_staff`. |
| `/education-api/v1/myths-facts/<uuid>/` | `GET`, `HEAD` | Detail mitos/fakta. |
| `/education-api/v1/myths-facts/<uuid>/` | `PUT`, `PATCH`, `DELETE` | Mengubah atau menghapus data; `is_staff`. |
| `/education-api/v1/quiz/today/` | `GET` | Status kuis hari ini (`not_started`, `in_progress`, atau `completed`). |
| `/education-api/v1/quiz/start/` | `POST` | Memulai/melanjutkan kuis; dapat mengembalikan `503` jika soal belum tersedia. |
| `/education-api/v1/quiz/answer/` | `POST` | Mengirim `question_id` dan `answer` untuk satu soal. |
| `/education-api/v1/quiz/attempts/` | `GET` | Riwayat kuis pengguna dalam `results`. |
| `/education-api/v1/quiz/attempts/` | `POST` | Mengirim hasil setelah semua soal dijawab. |

### Rewards — `/reward-api/v1/`

Katalog publik. Pengelolaan hadiah memerlukan `is_staff`; penukaran memerlukan login.

| Endpoint | Metode | Fungsi dan izin |
|---|---|---|
| `/reward-api/v1/rewards/` | `GET` | Daftar hadiah; filter `kategori`, `maks_poin`, `tersedia=1`. |
| `/reward-api/v1/rewards/` | `POST` | Menambah hadiah; `is_staff`. |
| `/reward-api/v1/rewards/<id>/` | `GET` | Detail hadiah. |
| `/reward-api/v1/rewards/<id>/` | `PUT`, `PATCH`, `DELETE` | Mengubah atau menghapus hadiah; `is_staff`. Penghapusan hadiah yang pernah ditukar menghasilkan `409`. |
| `/reward-api/v1/rewards/<id>/redeem/` | `POST` | Menukar poin dan membuat kode voucher; pengguna login. |
| `/reward-api/v1/rewards/me/` | `GET` | Ringkasan poin, level, voucher, dan transaksi. Tanpa login mengembalikan ringkasan guest. |
| `/reward-api/v1/image-proxy/?url=<encoded-url>` | `GET` | Proxy gambar hadiah dari URL publik. |

### Menjalankan backend lokal

Jalankan Django dari folder backend dengan `python manage.py runserver`. Jalankan Flutter dari folder `WasteWhistle_Mobile` dengan `flutter pub get` lalu `flutter run --dart-define=API_BASE_URL=http://127.0.0.1:8000`. Ganti alamat base URL sesuai perangkat: emulator Android biasanya menggunakan `10.0.2.2`, sedangkan perangkat fisik menggunakan alamat IP laptop pada jaringan yang sama. Untuk deployment, gunakan origin HTTPS PWS.

## Tautan proyek

- [Desain Figma WasteWhistle](https://www.figma.com/design/QfKI77MxBIhJvfUgibyrIF/WasteWhistle?node-id=233-546&p=f)
- [Situs WasteWhistle di PWS](https://ahmad-rafa-wastewhistle9b.pws.cs.ui.ac.id/)
- [Repositori Django](https://github.com/pbp-kelompok-b9/WasteWhistle)
- [APK](https://github.com/pbp-kelompok-b9/WasteWhistle_Mobile/releases/tag/v1.0.0)
- Peta pratinjau Jakarta menggunakan [© OpenStreetMap contributors](https://www.openstreetmap.org/copyright).
