# Rasantara — Implementasi Database (P11)

Dokumen ini mencatat penyelarasan skema database backend terhadap rancangan sistem P10.

## Keputusan skema

- `users.username` wajib diisi, maksimal 30 karakter, dan unik.
- Tanggal konsumsi makanan menggunakan nama kolom `food_logs.eaten_at` sesuai rancangan P10.
- Tabel `follows` menggunakan `follower_id` dan `followed_id`.
- `personal_access_tokens` tetap dikelola oleh migration Laravel Sanctum.
- Foto makanan disimpan pada Laravel Storage; database hanya menyimpan `photo_path`.

## Tabel utama

| Tabel | Kolom penting | Relasi dan batasan |
|---|---|---|
| `users` | `id`, `name`, `username`, `email`, `password` | `username` dan `email` unik; password di-hash |
| `food_logs` | `id`, `user_id`, `food_name`, `place_name`, `eaten_at`, `rating`, `review`, `photo_path`, `visibility` | `user_id` FK ke `users.id`; rating 1,0–5,0; visibility `public`/`private` |
| `follows` | `id`, `follower_id`, `followed_id` | Kedua kolom FK ke `users.id`; pasangan unik |
| `personal_access_tokens` | Kolom bawaan Sanctum | Token API disimpan dalam bentuk hash oleh Sanctum |

## Relasi Eloquent

- `User::foodLogs()` — satu pengguna memiliki banyak catatan makanan.
- `FoodLog::user()` — satu catatan dimiliki satu pengguna.
- `User::following()` — pengguna yang diikuti melalui `follows.follower_id` → `follows.followed_id`.
- `User::followers()` — pengguna yang mengikuti melalui arah relasi sebaliknya.
- Model `Follow` menyediakan relasi `follower()` dan `followed()`.

## Migrasi penyelarasan

Migration `2026_11_26_000001_align_rasantara_database_with_p10.php` dibuat sebagai migration baru, bukan mengubah migration lama. Migration tersebut:

1. Menambahkan `username`, mengisi username untuk data pengguna lama, kemudian menerapkan constraint wajib dan unik.
2. Mengubah nama kolom `consumed_at` menjadi `eaten_at` jika kolom lama ditemukan.
3. Mengubah nama kolom `following_id` menjadi `followed_id` beserta unique index dan index pendukungnya.

## Factory dan seeder

- `UserFactory` menghasilkan username unik dan kredensial pengujian.
- `FoodLogFactory` menghasilkan catatan kuliner publik maupun privat.
- `DatabaseSeeder` menyediakan dua akun demo dan tujuh catatan kuliner contoh, serta satu relasi follow.

Akun demo lokal:

| Email | Password | Username |
|---|---|---|
| `nabila@example.com` | `password` | `nabila_kartika` |
| `jelajah@example.com` | `password` | `pengguna_jelajah` |

Gunakan akun tersebut hanya pada lingkungan pengembangan/pengujian. Jangan gunakan password contoh pada produksi.

## Database yang digunakan: MySQL

Aplikasi Rasantara menggunakan MySQL sebagai database utama, bukan SQLite. Konfigurasi `.env.example` menetapkan `DB_CONNECTION=mysql`, host `127.0.0.1`, port `3306`, dan nama database `rasantara`. File `.env` lokal tidak disertakan dalam ZIP agar kredensial setiap anggota tetap aman.

Buat database pengembangan dan database khusus pengujian di MySQL:

```sql
CREATE DATABASE rasantara CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
CREATE DATABASE rasantara_test CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
```

File `phpunit.xml` juga diarahkan ke MySQL dengan database terpisah `rasantara_test`. Dengan demikian pengujian tidak menggunakan SQLite in-memory. Pastikan kredensial MySQL pada `phpunit.xml` disesuaikan dengan lingkungan lokal, dan jangan arahkan pengujian ke database produksi.

## Menjalankan database

```bash
php artisan migrate
php artisan db:seed
```

Untuk database lokal yang boleh dihapus seluruh datanya:

```bash
php artisan migrate:fresh --seed
```

> Perhatian: `migrate:fresh` menghapus seluruh tabel. Pastikan database yang dipilih bukan database produksi atau database yang berisi data penting.

## Catatan kompatibilitas API

Controller register dan Food Log telah disesuaikan untuk menerima `username` serta `eaten_at`. Prefix endpoint masih mengikuti kondisi source code saat ini (`/api/...`); pemindahan ke `/api/v1/...`, Form Request, API Resource, Service, Policy, dan feature test dikerjakan pada tahap implementasi API berikutnya.
