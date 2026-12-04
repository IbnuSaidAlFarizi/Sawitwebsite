#!/usr/bin/env bash
# Deploy ke server produksi (Linux, via SSH). Jalankan dari folder aplikasi: bash deploy.sh
set -euo pipefail

php artisan down --retry=15 || true

git pull --ff-only

# Autoloader dioptimalkan penuh, tanpa paket dev.
composer install --no-dev --prefer-dist --no-interaction --optimize-autoloader --classmap-authoritative

# Aset frontend. Kalau hosting tidak punya Node, jalankan `npm ci && npm run build`
# di laptop lalu upload folder public/build.
if command -v npm >/dev/null 2>&1; then
    npm ci --no-audit --no-fund
    npm run build
fi

php artisan migrate --force

# Cache config, route, event, dan view sekaligus.
php artisan optimize

php artisan storage:link || true

php artisan up
echo "Deploy selesai."
