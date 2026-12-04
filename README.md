# Aplikasi Sistem Sawit

Sistem penggajian, pendapatan, dan pembelian kebun sawit (area Plasma & Sei Asam). Satu pengguna: admin.

- **Stack:** Laravel 13, Livewire 4 (Blade, single-file component), Tailwind CSS 4, Vite.
- **Runtime:** PHP 8.5.
- **Database:** SQLite dengan mode WAL. Bisa diganti MySQL lewat `.env`.
- **Desain:** Octo Code versi terang. Font Inter, dan JetBrains Mono untuk angka. Lihat `../desain/prompt-google-stitch.md`.
- **Kebutuhan fungsional:** lihat `../rancangan/rancangan-fungsional.md`.

## Menjalankan di lokal (Laragon, PHP 8.5)

```bash
composer install
cp .env.example .env        # sekali saja
php artisan key:generate    # sekali saja
php artisan migrate --seed  # admin + data master dari catatan klien (+ data contoh Jun-Nov 2026 di lokal)
npm install
composer run dev            # server + Vite + log, buka http://localhost:8000
```

Masuk dengan `admin@kebunsawit.id` dan kata sandi dari `ADMIN_PASSWORD` di `.env`. Bila tidak diisi, kata sandi lokal `kebunsawit`; di produksi dibuat acak dan dicetak saat seeding. Ganti kata sandi di menu **Pengaturan**.

Panduan kode untuk tim: [docs/KONVENSI.md](docs/KONVENSI.md). Prototipe tampilan: [design-html/](design-html/).

Membuat halaman Livewire baru:

```bash
php artisan make:livewire pages::karyawan.index   # -> resources/views/pages/karyawan/index.blade.php
```

Lalu daftarkan routenya di `routes/web.php`: `Route::livewire('/karyawan', 'pages::karyawan.index');`

## Yang sudah diatur

### Kecepatan

- **SQLite memakai mode WAL,** dengan `busy_timeout` 5000 ms dan `synchronous` normal. Baca dan tulis tidak saling menunggu (lihat `config/database.php`).
- **Lazy loading dilarang di lokal** (`Model::shouldBeStrict`), jadi query N+1 langsung ketahuan saat pengembangan.
- **Font disajikan dari server sendiri,** sudah di-preload, dengan subset latin dan `font-display: swap`. Tidak ada request ke CDN luar.
- **Vite memakai aggressive prefetching,** dan Livewire bisa pindah halaman tanpa reload (`wire:navigate`). Warna progress bar navigasi #0969DA.
- **Saat deploy (`deploy.sh`):**
  - autoloader dioptimalkan dengan `--classmap-authoritative` tanpa paket dev;
  - `php artisan optimize` men-cache config, route, event, dan view.

### Keamanan

- **Header keamanan** untuk semua halaman (`app/Http/Middleware/SecurityHeaders.php`): `nosniff`, `X-Frame-Options`, `Referrer-Policy`, `Permissions-Policy`, CSP minimal, HSTS di produksi, dan header `X-Powered-By` dihapus.
- **Cookie sesi:** sesi dienkripsi, cookie `http_only`, `same_site=lax`, dan `secure` di produksi.
- **HTTPS dipaksa di produksi** (`URL::forceHttps`).
- **Perintah penghapus data diblokir di produksi** (`DB::prohibitDestructiveCommands`), misalnya `migrate:fresh` dan `db:wipe`.
- **Aturan kata sandi produksi:** minimal 10 karakter, huruf + angka, dan dicek ke daftar kata sandi bocor.
- **Halaman tidak diindeks mesin pencari** (`noindex`).
- **Zona waktu `Asia/Jakarta`, locale `id`.**

### Belum dipasang (dibuat saat fitur dikerjakan)

- Login admin dengan rate limit percobaan login.
- CSP ketat. Butuh `csp_safe` Livewire, dan ada batasan penulisan ekspresi Alpine.

## Pengaturan PHP di server produksi (php.ini)

Minta ke hosting atau atur di panel PHP:

```ini
expose_php = Off
memory_limit = 256M

opcache.enable = 1
opcache.memory_consumption = 256
opcache.interned_strings_buffer = 16
opcache.max_accelerated_files = 20000
opcache.validate_timestamps = 0     ; isi 1 + revalidate_freq=60 kalau tidak bisa restart PHP-FPM setelah deploy
opcache.jit = tracing
opcache.jit_buffer_size = 64M

realpath_cache_size = 4096K
realpath_cache_ttl = 600
```

Kalau `opcache.validate_timestamps = 0`, restart PHP-FPM setiap selesai deploy.

## Deploy ke produksi

1. Salin `.env.production.example` menjadi `.env` di server, lalu isi `APP_KEY` (`php artisan key:generate`) dan `APP_URL`.
2. Arahkan document root domain ke folder `public/`.
3. Jalankan `bash deploy.sh`.
4. Pasang backup harian untuk `database/database.sqlite`, file `-wal`, dan `storage/app`.

Di lokal, jangan biarkan cache produksi aktif. Kalau sempat menjalankan `php artisan optimize`, bersihkan dengan `composer run optimize-clear`.
