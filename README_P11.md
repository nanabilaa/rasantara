# Rasantara — Backend Database P11

## Persyaratan

- PHP 8.3 atau lebih baru
- Composer
- MySQL
- Node.js dan npm (untuk aset frontend proyek)

## Persiapan lokal

1. Salin `.env.example` menjadi `.env`.
2. Buat database MySQL bernama `rasantara` atau sesuaikan `DB_DATABASE`.
3. Pasang dependensi: `composer install`.
4. Buat application key: `php artisan key:generate`.
5. Jalankan migration: `php artisan migrate`.
6. Isi data contoh: `php artisan db:seed`.
7. Jalankan server: `php artisan serve`.

## Data demo hasil seeder

| Email | Password | Username |
|---|---|---|
| `nabila@example.com` | `password` | `nabila_kartika` |
| `jelajah@example.com` | `password` | `pengguna_jelajah` |

Akun tersebut hanya untuk pengembangan lokal. Ganti atau hapus sebelum deployment.

## Reset database lokal

`php artisan migrate:fresh --seed` akan menghapus seluruh tabel lalu membuat ulang skema dan data contoh. Pastikan perintah hanya dijalankan pada database lokal yang aman dihapus.

## Dokumentasi skema

Lihat `documentation/erd/database-implementation.md` untuk tabel, relasi, migration penyelarasan P10, factory, dan seeder.
