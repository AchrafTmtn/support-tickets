#!/bin/sh
set -e

cd /var/www/html

# Hosts like Render inject the port to listen on through $PORT.
PORT="${PORT:-8080}"

# Make Apache listen on $PORT (the default image listens on 80).
sed -ri "s/^Listen 80$/Listen ${PORT}/" /etc/apache2/ports.conf
sed -ri "s/<VirtualHost \*:80>/<VirtualHost *:${PORT}>/" /etc/apache2/sites-available/000-default.conf

# Cache Laravel configuration, routes and views for production speed.
php artisan config:cache
php artisan route:cache
php artisan view:cache

# Run migrations (and the idempotent category seeder) on every deploy/start.
# The retry loop tolerates the database still booting (e.g. on Render).
attempt=0
until php artisan migrate --force --no-interaction; do
    attempt=$((attempt + 1))
    if [ "$attempt" -ge 10 ]; then
        echo "Database migration failed after ${attempt} attempts." >&2
        exit 1
    fi
    echo "Database not ready yet, retrying in 3s (attempt ${attempt}/10)..."
    sleep 3
done

php artisan db:seed --force --no-interaction

# Files written by the commands above must be writable by Apache (www-data).
chown -R www-data:www-data storage bootstrap/cache

exec apache2-foreground
