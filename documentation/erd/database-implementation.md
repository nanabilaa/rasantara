
# Rasantara — Implementasi Database (P11)

## 1. Pendahuluan

Dokumen ini menjelaskan implementasi database pada sistem Rasantara sebagai bagian dari pengembangan backend P11. Dokumentasi mencakup keputusan perancangan skema, struktur tabel, hubungan antartabel, relasi Eloquent, mekanisme migrasi, factory, seeder, konfigurasi database, serta integrasi database dengan API.

Implementasi database menggunakan Laravel Migration dan Eloquent ORM dengan MySQL sebagai sistem manajemen basis data utama. Struktur database dikembangkan berdasarkan rancangan sistem P10 dan disesuaikan dengan kebutuhan fitur sosial serta pengelolaan jurnal kuliner pada Rasantara.

## 2. Teknologi dan Konfigurasi Database

Teknologi yang digunakan dalam implementasi database Rasantara meliputi:

| Komponen | Teknologi |
|---|---|
| Framework Backend | Laravel |
| Bahasa Pemrograman | PHP |
| Database Management System | MySQL |
| Object Relational Mapping | Eloquent ORM |
| Database Migration | Laravel Migration |
| Database Authentication | Laravel Sanctum |
| Database Testing | Laravel Feature Testing |
| Database Factory | Laravel Model Factory |

MySQL digunakan untuk menyimpan data pengguna, jurnal kuliner, aktivitas sosial, komentar, dan notifikasi.

Konfigurasi koneksi database diatur melalui file `.env` menggunakan parameter berikut:

- `DB_CONNECTION`: jenis database yang digunakan.
- `DB_HOST`: alamat server database.
- `DB_PORT`: port koneksi database.
- `DB_DATABASE`: nama database.
- `DB_USERNAME`: nama pengguna database.
- `DB_PASSWORD`: kata sandi database.

Nama database pengembangan yang digunakan adalah `rasantara`, sedangkan database pengujian menggunakan `rasantara_test`.

File `.env` tidak disertakan dalam repository karena mengandung konfigurasi lokal dan informasi kredensial yang bersifat sensitif.

## 3. Keputusan Perancangan Skema Database

Perancangan database Rasantara memiliki beberapa keputusan utama sebagai berikut:

1. Setiap pengguna memiliki `username` yang wajib diisi, maksimal 30 karakter, dan bersifat unik.
2. Alamat email pengguna juga bersifat unik.
3. Password pengguna disimpan dalam bentuk hash untuk menjaga keamanan kredensial.
4. Tanggal konsumsi makanan menggunakan kolom `eaten_at` pada tabel `food_logs`.
5. Hubungan antar pengguna menggunakan tabel `follows` dengan kolom `follower_id` dan `followed_id`.
6. Setiap pengguna dapat memberikan like pada jurnal kuliner pengguna lain.
7. Setiap jurnal kuliner dapat memiliki lebih dari satu komentar.
8. Sistem notifikasi menggunakan database notification bawaan Laravel dengan relasi polymorphic.
9. Foto jurnal kuliner disimpan menggunakan Laravel Storage, sedangkan database hanya menyimpan lokasi file melalui kolom `photo_path`.
10. Jurnal kuliner memiliki pengaturan visibilitas `public` dan `private`.

## 4. Struktur Tabel Database

Database Rasantara terdiri atas tabel utama yang mendukung kebutuhan pengelolaan pengguna, jurnal kuliner, interaksi sosial, dan autentikasi.

### 4.1 Tabel Users

Tabel `users` digunakan untuk menyimpan informasi akun pengguna yang terdaftar pada aplikasi Rasantara.

Kolom penting:

| Kolom | Keterangan |
|---|---|
| `id` | Primary key pengguna |
| `name` | Nama pengguna |
| `username` | Identitas pengguna yang bersifat unik |
| `email` | Alamat email pengguna yang bersifat unik |
| `password` | Password yang telah di-hash |

Batasan dan ketentuan:

- Username wajib diisi.
- Username memiliki panjang maksimal 30 karakter.
- Username harus unik.
- Email harus unik.
- Password tidak disimpan dalam bentuk teks biasa.

Tabel ini menjadi induk relasi bagi jurnal kuliner, hubungan mengikuti pengguna, like, komentar, dan notifikasi.

### 4.2 Tabel Food Logs

Tabel `food_logs` digunakan untuk menyimpan jurnal kuliner yang dibuat oleh pengguna.

Kolom penting:

| Kolom | Keterangan |
|---|---|
| `id` | Primary key jurnal kuliner |
| `user_id` | Foreign key pemilik jurnal |
| `food_name` | Nama makanan |
| `place_name` | Nama tempat makan |
| `eaten_at` | Tanggal konsumsi makanan |
| `rating` | Penilaian makanan dengan rentang 1–5 |
| `review` | Ulasan atau deskripsi makanan |
| `photo_path` | Lokasi penyimpanan foto |
| `visibility` | Status visibilitas jurnal |
| `created_at` | Waktu pembuatan data |
| `updated_at` | Waktu pembaruan data |

Batasan dan ketentuan:

- `user_id` memiliki foreign key ke `users.id`.
- Rating berada pada rentang 1 sampai 5.
- Visibility menggunakan nilai `public` atau `private`.
- Foto bersifat opsional.
- Foto disimpan menggunakan Laravel Storage.
- Database menyimpan lokasi file melalui `photo_path`.

Pengaturan visibilitas digunakan untuk membedakan jurnal yang dapat diakses pengguna lain dan jurnal yang hanya dapat diakses pemiliknya.

### 4.3 Tabel Follows

Tabel `follows` digunakan untuk mengelola hubungan mengikuti dan diikuti antar pengguna.

Kolom penting:

| Kolom | Keterangan |
|---|---|
| `id` | Primary key hubungan follow |
| `follower_id` | ID pengguna yang mengikuti |
| `followed_id` | ID pengguna yang diikuti |
| `created_at` | Waktu hubungan dibuat |
| `updated_at` | Waktu pembaruan data |

Batasan dan ketentuan:

- `follower_id` memiliki foreign key ke `users.id`.
- `followed_id` memiliki foreign key ke `users.id`.
- Kombinasi `follower_id` dan `followed_id` bersifat unik.
- Pengguna tidak diperbolehkan mengikuti dirinya sendiri melalui validasi pada FollowService.
- Penghapusan pengguna terkait mengikuti aturan cascade pada foreign key.

Tabel ini digunakan untuk mendukung fitur followers dan following.

### 4.4 Tabel Likes

Tabel `likes` digunakan untuk menyimpan aktivitas pengguna ketika menyukai jurnal kuliner.

Kolom:

| Kolom | Keterangan |
|---|---|
| `id` | Primary key like |
| `user_id` | ID pengguna yang memberikan like |
| `food_log_id` | ID jurnal kuliner yang disukai |
| `created_at` | Waktu like dibuat |
| `updated_at` | Waktu pembaruan data |

Batasan dan ketentuan:

- `user_id` memiliki foreign key ke `users.id`.
- `food_log_id` memiliki foreign key ke `food_logs.id`.
- Kombinasi `user_id` dan `food_log_id` bersifat unik.
- Terdapat index pada `food_log_id`.
- Penghapusan pengguna atau jurnal terkait menghapus data like melalui cascade delete.

Unique constraint mencegah satu pengguna memberikan like berulang pada jurnal yang sama.

Fitur like diimplementasikan menggunakan `LikeService` dan `LikeController`.

### 4.5 Tabel Comments

Tabel `comments` digunakan untuk menyimpan komentar pengguna pada jurnal kuliner.

Kolom:

| Kolom | Keterangan |
|---|---|
| `id` | Primary key komentar |
| `user_id` | ID pengguna pembuat komentar |
| `food_log_id` | ID jurnal yang dikomentari |
| `content` | Isi komentar |
| `created_at` | Waktu komentar dibuat |
| `updated_at` | Waktu komentar diperbarui |

Batasan dan ketentuan:

- `user_id` memiliki foreign key ke `users.id`.
- `food_log_id` memiliki foreign key ke `food_logs.id`.
- Kolom `content` menggunakan tipe text.
- Terdapat index gabungan pada `food_log_id` dan `created_at`.
- Penghapusan pengguna atau jurnal terkait menghapus komentar melalui cascade delete.

Fitur komentar mendukung operasi penambahan, pengambilan, pembaruan, dan penghapusan komentar.

Implementasinya menggunakan `CommentService` dan `CommentController`.

### 4.6 Tabel Notifications

Tabel `notifications` digunakan untuk menyimpan pemberitahuan aktivitas sosial pengguna.

Tabel ini menggunakan mekanisme database notification bawaan Laravel.

Kolom:

| Kolom | Keterangan |
|---|---|
| `id` | Primary key menggunakan UUID |
| `type` | Jenis class notifikasi |
| `notifiable_type` | Tipe model pemilik notifikasi |
| `notifiable_id` | ID pemilik notifikasi |
| `data` | Data notifikasi dalam bentuk teks JSON |
| `read_at` | Waktu notifikasi dibaca |
| `created_at` | Waktu notifikasi dibuat |
| `updated_at` | Waktu notifikasi diperbarui |

Batasan dan ketentuan:

- Primary key menggunakan UUID.
- Relasi pemilik notifikasi menggunakan polymorphic relationship.
- `read_at` bernilai null apabila notifikasi belum dibaca.
- Data notifikasi menyimpan informasi aktivitas dan pengguna yang melakukan aktivitas.

Jenis aktivitas notifikasi yang telah diimplementasikan:

1. Follow: pemberitahuan ketika pengguna lain mulai mengikuti akun.
2. Like: pemberitahuan ketika jurnal kuliner disukai pengguna lain.
3. Comment: pemberitahuan ketika jurnal kuliner mendapatkan komentar.

Informasi yang disimpan pada payload notifikasi meliputi:

- `actor_id`
- `actor_name`
- `actor_username`
- `activity`
- `message`
- `target_type`
- `target_id`

Pengelolaan notifikasi dilakukan menggunakan `NotificationService` dan `ActivityNotification`.

NotificationController menyediakan operasi untuk:

- Mengambil daftar notifikasi.
- Menghitung notifikasi yang belum dibaca.
- Menandai satu notifikasi sebagai telah dibaca.
- Menandai seluruh notifikasi sebagai telah dibaca.
- Menghapus notifikasi.

### 4.7 Tabel Personal Access Tokens

Tabel `personal_access_tokens` digunakan untuk menyimpan token autentikasi API melalui Laravel Sanctum.

Tabel ini dikelola oleh migration bawaan Laravel Sanctum.

Token digunakan untuk mengidentifikasi pengguna yang telah berhasil melakukan autentikasi ketika mengakses endpoint yang dilindungi middleware `auth:sanctum`.

## 5. Relasi Antar Tabel

Hubungan antartabel dalam database Rasantara dirancang untuk mendukung pengelolaan jurnal kuliner dan interaksi sosial pengguna.

### 5.1 Relasi Users dan Food Logs

- Satu pengguna dapat memiliki banyak jurnal kuliner.
- Satu jurnal kuliner hanya dimiliki oleh satu pengguna.
- Hubungan menggunakan `food_logs.user_id` sebagai foreign key.

Jenis relasi: One-to-Many.

### 5.2 Relasi Users dan Follows

- Satu pengguna dapat mengikuti banyak pengguna lain.
- Satu pengguna dapat diikuti oleh banyak pengguna.
- Hubungan mengikuti dan diikuti disimpan pada tabel `follows`.

Jenis relasi: Many-to-Many.

### 5.3 Relasi Users dan Likes

- Satu pengguna dapat memberikan banyak like.
- Satu jurnal kuliner dapat menerima banyak like.
- Setiap pasangan pengguna dan jurnal hanya dapat memiliki satu data like.

Jenis relasi: Many-to-Many melalui tabel `likes`.

### 5.4 Relasi Users dan Comments

- Satu pengguna dapat membuat banyak komentar.
- Satu jurnal kuliner dapat memiliki banyak komentar.
- Setiap komentar terhubung dengan satu pengguna dan satu jurnal.

Jenis relasi: One-to-Many pada masing-masing relasi pengguna dan jurnal terhadap komentar.

### 5.5 Relasi Users dan Notifications

- Satu pengguna dapat memiliki banyak notifikasi.
- Setiap notifikasi terhubung dengan pemilik melalui relasi polymorphic.
- Pemilik notifikasi diidentifikasi menggunakan `notifiable_type` dan `notifiable_id`.

Jenis relasi: Polymorphic One-to-Many.

## 6. Implementasi Relasi Eloquent

Relasi database dikelola menggunakan Eloquent ORM pada model Laravel.

Relasi yang digunakan meliputi:

### Model User

- `foodLogs()` untuk mengambil seluruh jurnal kuliner milik pengguna.
- `following()` untuk mengambil daftar pengguna yang diikuti.
- `followers()` untuk mengambil daftar pengguna yang mengikuti.
- `likes()` untuk mengambil aktivitas like pengguna.
- `comments()` untuk mengambil komentar yang dibuat pengguna.
- `notifications()` untuk mengakses notifikasi melalui trait Notifiable Laravel.

### Model FoodLog

- `user()` untuk mengambil pemilik jurnal.
- `likes()` untuk mengambil seluruh like pada jurnal.
- `comments()` untuk mengambil seluruh komentar pada jurnal.

### Model Follow

- `follower()` untuk mengambil pengguna yang melakukan follow.
- `followed()` untuk mengambil pengguna yang diikuti.

### Model Like

- `user()` untuk mengambil pengguna yang memberikan like.
- `foodLog()` untuk mengambil jurnal yang disukai.

### Model Comment

- `user()` untuk mengambil pengguna yang membuat komentar.
- `foodLog()` untuk mengambil jurnal yang dikomentari.

## 7. Implementasi Database Migration

Laravel Migration digunakan untuk mengelola perubahan struktur database secara terorganisasi.

Migration yang digunakan dalam implementasi Rasantara meliputi:

| Migration | Fungsi |
|---|---|
| `0001_01_01_000000_create_users_table.php` | Membuat tabel pengguna |
| `0001_01_01_000001_create_cache_table.php` | Membuat tabel cache |
| `0001_01_01_000002_create_jobs_table.php` | Membuat tabel jobs |
| `2026_11_12_035228_create_food_logs_table.php` | Membuat tabel jurnal kuliner |
| `2026_11_12_035229_create_follows_table.php` | Membuat tabel hubungan follow |
| `2026_11_12_035734_create_personal_access_tokens_table.php` | Membuat tabel token Sanctum |
| `2026_11_26_000001_align_rasantara_database_with_p10.php` | Menyelaraskan skema database dengan P10 |
| `2026_11_26_104922_create_likes_table.php` | Membuat tabel likes |
| `2026_11_26_110527_create_comments_table.php` | Membuat tabel comments |
| `2026_11_26_113831_create_notifications_table.php` | Membuat tabel notifications |

### 7.1 Migration Penyelarasan P10

Migration `2026_11_26_000001_align_rasantara_database_with_p10.php` digunakan untuk menyesuaikan struktur database dengan rancangan sebelumnya.

Perubahan yang dilakukan meliputi:

1. Menambahkan kolom `username` pada tabel users.
2. Mengisi username untuk data pengguna yang sudah tersedia.
3. Menerapkan ketentuan username wajib dan unik.
4. Mengubah nama kolom `consumed_at` menjadi `eaten_at` apabila kolom lama ditemukan.
5. Mengubah nama kolom `following_id` menjadi `followed_id` beserta penyesuaian index dan constraint yang diperlukan.

Migration baru digunakan agar perubahan struktur database tetap tercatat dan tidak mengubah migration historis secara langsung.

## 8. Implementasi Factory dan Seeder

### 8.1 UserFactory

`UserFactory` digunakan untuk menghasilkan data pengguna secara otomatis dalam pengujian dan pengembangan.

Factory menghasilkan data pengguna beserta username dan kredensial yang diperlukan.

### 8.2 FoodLogFactory

`FoodLogFactory` digunakan untuk menghasilkan data jurnal kuliner secara otomatis.

Factory mendukung pembuatan jurnal dengan visibilitas:

- Public.
- Private.

### 8.3 CommentFactory

`CommentFactory` digunakan untuk menghasilkan data komentar untuk kebutuhan pengujian.

### 8.4 DatabaseSeeder

`DatabaseSeeder` menyediakan data awal untuk pengembangan lokal.

Akun demo yang dibuat:

| Email | Password | Username |
|---|---|---|
| `nabila@example.com` | `password` | `nabila_kartika` |
| `jelajah@example.com` | `password` | `pengguna_jelajah` |

Data jurnal yang dibuat:

| Pemilik | Jumlah | Visibilitas |
|---|---:|---|
| Nabila | 3 | Public |
| Nabila | 2 | Private |
| Pengguna Jelajah | 2 | Public |
| **Total** | **7** | |

Seeder juga membuat satu hubungan follow dari Nabila kepada pengguna Jelajah.

Akun demo hanya digunakan untuk pengembangan dan pengujian lokal. Password contoh tidak boleh digunakan pada lingkungan produksi.

## 9. Pengelolaan Penyimpanan Foto

Foto jurnal kuliner tidak disimpan langsung dalam database.

Sistem menggunakan Laravel Filesystem untuk menyimpan file foto pada private local storage.

Lokasi penyimpanan:

`storage/app/private/food-logs/`

Database menyimpan lokasi file melalui kolom `food_logs.photo_path`.

Pengelolaan foto dilakukan melalui `FoodLogService`, dengan mekanisme:

1. Foto diunggah dan disimpan pada disk `local`.
2. Lokasi penyimpanan foto dicatat dalam database.
3. Foto hanya dapat diakses melalui endpoint API yang menerapkan otorisasi FoodLogPolicy.
4. Pemilik jurnal dapat mengakses foto jurnal privat miliknya.
5. Pengguna lain hanya dapat mengakses foto jurnal publik.
6. Foto lama dihapus ketika pengguna mengganti foto jurnal.
7. Foto dihapus ketika jurnal kuliner dihapus.
8. File sementara dibersihkan apabila proses penyimpanan database mengalami kegagalan.

Pengaturan ini digunakan untuk mencegah akses langsung terhadap foto jurnal privat tanpa melalui mekanisme otorisasi aplikasi.

## 10. Integrasi Database dengan Backend API

Database Rasantara diintegrasikan dengan backend API menggunakan Laravel Controller, Form Request, API Resource, Service, dan Policy.

Struktur implementasi meliputi:

| Komponen | Fungsi |
|---|---|
| Controller | Menangani permintaan API |
| Form Request | Melakukan validasi input |
| API Resource | Mengatur format respons JSON |
| Service | Menangani logika bisnis |
| Policy | Mengatur hak akses terhadap data |
| Model | Mengelola representasi dan relasi database |
| Migration | Mengelola struktur database |
| Factory | Menghasilkan data pengujian |
| Seeder | Menyediakan data awal |

Endpoint API menggunakan prefix `/api/`.

Endpoint yang memerlukan autentikasi dilindungi menggunakan middleware `auth:sanctum`.

## 11. Database Testing

Pengujian database dilakukan menggunakan Laravel Feature Testing dan Pest/PHPUnit.

Pengujian mencakup:

1. Pembuatan akun pengguna.
2. Autentikasi pengguna.
3. Pembuatan dan pengelolaan jurnal kuliner.
4. Validasi input jurnal.
5. Pengaturan visibilitas jurnal.
6. Upload dan akses foto jurnal.
7. Pengelolaan hubungan follow.
8. Pengelolaan like.
9. Pengelolaan komentar.
10. Pengelolaan notifikasi.
11. Pembatasan akses pengguna yang tidak memiliki hak.

Pengujian dilakukan menggunakan database pengujian terpisah agar tidak mengubah data pengembangan maupun produksi.

Hasil pengujian terakhir yang tercatat pada tahap implementasi P11 menunjukkan:

- Total pengujian: 74 tests.
- Status: Passed.
- Kegagalan pada pengujian terakhir: 0.

Hasil tersebut merupakan hasil pengujian pada saat dokumentasi diperbarui dan bukan jaminan hasil pengujian pada perubahan kode berikutnya.

## 12. Konfigurasi Database Pengembangan dan Pengujian

Database pengembangan dan database pengujian menggunakan MySQL dengan nama database terpisah.

Database pengembangan:

`rasantara`

Database pengujian:

`rasantara_test`

Database dapat dibuat menggunakan perintah SQL berikut:

```sql
CREATE DATABASE rasantara
CHARACTER SET utf8mb4
COLLATE utf8mb4_unicode_ci;

CREATE DATABASE rasantara_test
CHARACTER SET utf8mb4
COLLATE utf8mb4_unicode_ci;
```

Konfigurasi pengujian juga ditentukan melalui `phpunit.xml`.

Pastikan kredensial dan nama database pada konfigurasi pengujian sesuai dengan lingkungan lokal.

Jangan mengarahkan pengujian ke database produksi.

## 13. Menjalankan Migration dan Seeder

Untuk membuat struktur database:

```bash
php artisan migrate
```

Untuk memasukkan data awal:

```bash
php artisan db:seed
```

Untuk menjalankan migration sekaligus seeder:

```bash
php artisan migrate --seed
```

Untuk mengulang seluruh struktur database dan memasukkan data awal:

```bash
php artisan migrate:fresh --seed
```

Perintah `migrate:fresh` akan menghapus seluruh tabel dalam database yang digunakan. Oleh karena itu, perintah tersebut hanya boleh dijalankan pada database pengembangan atau pengujian yang memang boleh dihapus.

# Rasantara — Backend API P11

Rasantara merupakan aplikasi jurnal kuliner yang memungkinkan pengguna mencatat pengalaman kuliner, memberikan ulasan, serta berinteraksi dengan pengguna lain melalui fitur sosial.

## Teknologi

- PHP 8.3 atau lebih baru
- Laravel
- MySQL
- Laravel Sanctum
- React
- TypeScript
- Inertia.js
- Vite
- Composer
- Node.js dan npm

## Persyaratan

Pastikan perangkat telah memiliki PHP, Composer, MySQL, Node.js, dan npm.

## Instalasi

1. Clone repository.
2. Masuk ke direktori proyek.
3. Pasang dependensi PHP:

   `composer install`

4. Salin konfigurasi:

   `cp .env.example .env`

5. Buat application key:

   `php artisan key:generate`

6. Buat database MySQL bernama `rasantara`.
7. Sesuaikan konfigurasi database pada `.env`.
8. Jalankan migration:

   `php artisan migrate`

9. Masukkan data awal:

   `php artisan db:seed`

10. Buat symbolic link storage jika diperlukan untuk aset publik:

    `php artisan storage:link`

11. Jalankan server Laravel:

    `php artisan serve`

## Menjalankan Frontend

Pasang dependensi Node.js:

`npm install`

Jalankan development server:

`npm run dev`

Perintah tersebut digunakan untuk menjalankan Vite selama pengembangan frontend.

## Akun Demo

| Email | Password | Username |
|---|---|---|
| `nabila@example.com` | `password` | `nabila_kartika` |
| `jelajah@example.com` | `password` | `pengguna_jelajah` |

Akun demo hanya digunakan untuk pengembangan lokal. Jangan menggunakan kredensial tersebut pada produksi.

## Fitur Backend

1. Authentication
2. Food Journal
3. Follow System
4. Social Feed dan Explore
5. Like System
6. Comment System
7. Search System
8. Notification System

## Pengujian

Jalankan seluruh pengujian menggunakan:

`php artisan test`

Hasil pengujian terakhir pada tahap P11: 74 tests passed.

## Dokumentasi Database

Dokumentasi implementasi database tersedia di:

- `DATABASE_P11.md`
- `documentation/erd/database-implementation.md`

## Reset Database

Untuk mengulang migration dan seeder pada database lokal:

`php artisan migrate:fresh --seed`

Perintah tersebut menghapus seluruh tabel pada database yang digunakan. Jangan menjalankannya pada database produksi atau database yang berisi data penting.


# Database Rasantara — P11

## Teknologi

- Database Management System: MySQL
- ORM: Laravel Eloquent
- Migration: Laravel Migration
- Authentication: Laravel Sanctum

## Keputusan Skema

1. Username wajib diisi dan unik.
2. Tanggal konsumsi makanan menggunakan `eaten_at`.
3. Relasi follow menggunakan `follower_id` dan `followed_id`.
4. Foto kuliner disimpan melalui Laravel Storage.
5. Like menggunakan unique constraint pada pasangan pengguna dan jurnal.
6. Komentar terhubung dengan pengguna dan jurnal kuliner.
7. Notifikasi menggunakan UUID dan relasi polymorphic.

## Tabel Database

1. `users`
2. `food_logs`
3. `follows`
4. `likes`
5. `comments`
6. `notifications`
7. `personal_access_tokens`

Tabel infrastruktur Laravel seperti cache dan jobs dikelola melalui migration masing-masing.

## Relasi Utama

- Users memiliki banyak Food Logs.
- Users memiliki relasi Many-to-Many dengan Users melalui Follows.
- Users memiliki relasi Many-to-Many dengan Food Logs melalui Likes.
- Users memiliki banyak Comments.
- Food Logs memiliki banyak Comments.
- Food Logs memiliki banyak Likes.
- Users memiliki banyak Notifications melalui relasi polymorphic.

## Migration dan Seeder

Jalankan migration:

`php artisan migrate`

Masukkan data contoh:

`php artisan db:seed`

Reset database pengembangan:

`php artisan migrate:fresh --seed`

Perintah reset menghapus seluruh tabel dan data pada database yang digunakan. Gunakan hanya pada database lokal yang aman dihapus.

## Akun Demo

| Email | Password | Username |
|---|---|---|
| `nabila@example.com` | `password` | `nabila_kartika` |
| `jelajah@example.com` | `password` | `pengguna_jelajah` |

## Dokumentasi Lengkap

Lihat:

`documentation/erd/database-implementation.md`

Dokumen tersebut menjelaskan struktur tabel, foreign key, relasi, migration, factory, seeder, dan konfigurasi database.


## 14. Kesimpulan

Implementasi database Rasantara P11 telah mencakup kebutuhan penyimpanan data pengguna, jurnal kuliner, hubungan sosial, aktivitas like, komentar, dan notifikasi.

Penggunaan Laravel Migration dan Eloquent ORM membantu pengelolaan struktur serta hubungan antartabel secara terorganisasi. Sementara itu, penggunaan foreign key, unique constraint, index, dan mekanisme otorisasi mendukung konsistensi data serta pembatasan akses.

Integrasi database dengan Laravel Sanctum, Service, Policy, Form Request, dan API Resource menjadi dasar implementasi backend yang mendukung kebutuhan aplikasi Rasantara.

Dengan struktur tersebut, database Rasantara telah memiliki fondasi untuk mendukung integrasi API dan pengembangan antarmuka aplikasi pada tahap berikutnya.
