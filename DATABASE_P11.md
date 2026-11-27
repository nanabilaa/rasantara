# Database Rasantara — P11

Keputusan skema: `username` wajib dan unik; tanggal makanan memakai `eaten_at`; relasi follow memakai `follower_id` dan `followed_id`.

Lihat rincian tabel, relasi, migration, factory, seeder, akun demo, dan perintah migrasi pada `documentation/erd/database-implementation.md`.

Jalankan `php artisan migrate` lalu `php artisan db:seed`. Untuk reset database lokal saja, gunakan `php artisan migrate:fresh --seed` (menghapus seluruh tabel).
