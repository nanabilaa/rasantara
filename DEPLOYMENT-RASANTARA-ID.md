# Rasantara — paket persiapan deployment Kelompok 6

## Isi perubahan pada paket ini
- Whitelist pendaftaran empat email anggota Kelompok 6 (`config/rasantara.php`, `RegisterRequest.php`, `.env.example`).
- `FoodLogResource` diperbaiki; file sebelumnya memuat potongan test di dalam class resource sehingga tidak valid secara struktur.
- Respons catatan memuat `likes_count` dan `is_liked`.
- Feed dan Jelajah menghitung jumlah Like tanpa memuat seluruh baris Like ke memori.
- Kartu postingan Flutter memiliki tombol Like/Unlike dan jumlah suka.
- Komentar Flutter membaca field backend `content` (dengan fallback `body`) dan hanya menampilkan menu edit/hapus kepada pemilik komentar.
- URL API Flutter dapat diatur saat build dengan `--dart-define=API_BASE_URL=...`.
- Ditambahkan test whitelist registrasi.

## Email whitelist
Saat ini nilai awal mengikuti whitelist yang disediakan:
- nabila@rasantara.com
- ida@rasantara.com
- tania@rasantara.com
- sunny@rasantara.com

Pastikan alamat tersebut memang dapat diakses oleh anggota. Jika bukan email aktif anggota, ganti nilai `RASANTARA_ALLOWED_EMAILS` pada Environment Variables hosting sebelum registrasi.

## Persiapan hosting Laravel
1. Buat database MySQL baru dan user khusus aplikasi.
2. Deploy folder backend ini ke hosting yang mendukung PHP 8.3+ dan Composer.
3. Atur document root domain/subdomain ke folder `public` Laravel.
4. Atur environment variables minimal:
   - `APP_ENV=production`
   - `APP_DEBUG=false`
   - `APP_URL=https://DOMAIN-BACKEND`
   - `APP_KEY` hasil `php artisan key:generate` (simpan aman)
   - `DB_CONNECTION=mysql`, `DB_HOST`, `DB_PORT`, `DB_DATABASE`, `DB_USERNAME`, `DB_PASSWORD`
   - `FILESYSTEM_DISK=local` untuk filesystem persisten, atau konfigurasi disk object storage yang tersedia
   - `RASANTARA_ALLOWED_EMAILS=nabila@rasantara.com,ida@rasantara.com,tania@rasantara.com,sunny@rasantara.com`
5. Jalankan `composer install --no-dev --optimize-autoloader`.
6. Jalankan `php artisan config:clear`, `php artisan migrate --force`, `php artisan storage:link`, `php artisan config:cache`, dan `php artisan route:cache`.
7. Pastikan folder `storage` dan `bootstrap/cache` writable oleh proses web.
8. Aktifkan HTTPS dan pastikan foto tersimpan di disk persisten. Jangan gunakan filesystem ephemeral untuk foto.
9. Periksa route dengan `php artisan route:list --path=api`.

## Build Flutter untuk server hosting
Dari folder `mobile`:

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release --dart-define=API_BASE_URL=https://DOMAIN-BACKEND/api
```

Jangan build APK produksi sebelum URL backend HTTPS tersedia. Foto menggunakan `photo_url` absolut yang dibentuk backend berdasarkan `APP_URL`, jadi `APP_URL` harus benar.

## Pengujian manual multiakun
1. Registrasikan setiap email whitelist sekali; setiap akun mendapat token sendiri.
2. Login akun A di perangkat/emulator A dan akun B di perangkat/emulator B.
3. A membuat postingan publik.
4. B membuka Jelajah/Feed dan memastikan postingan A terlihat.
5. B Like postingan A; pastikan angka Like bertambah satu.
6. B menambahkan komentar; akun A membuka detail dan melihat komentar tersebut.
7. B Unlike; angka Like harus kembali berkurang.
8. Pastikan B tidak dapat mengedit/menghapus komentar milik A, dan tidak dapat mengedit/menghapus postingan A.
9. Buat postingan privat A; pastikan B tidak dapat melihatnya, Like, atau berkomentar.
10. Logout B dan login akun C; pastikan identitas dan token berganti.

## Pemeriksaan yang belum dapat dilakukan di paket lokal
- `php artisan test` membutuhkan `vendor/` hasil `composer install` dan database test.
- `flutter analyze` / `flutter test` membutuhkan Flutter SDK dan dependensi pub.
- Uji end-to-end memerlukan URL hosting, HTTPS, database produksi/test, dan perangkat/emulator.

Paket ini adalah source code yang sudah dipersiapkan, bukan aplikasi yang sudah di-hosting atau bukti bahwa test telah lulus.
