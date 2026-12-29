# Hosting Support Tickets on the internet

There are two ways to put this project online. Both are prepared for you.

| | Option A - Instant demo link | Option B - Real hosting (Render) |
|---|---|---|
| Cost | Free | Free tier |
| Account needed | None | GitHub + Render |
| Always online | No (your PC + 2 windows stay open) | Yes (sleeps after 15 min idle, wakes on visit) |
| URL | Random `https://....serveousercontent.com`, changes every run | Permanent `https://xxxx.onrender.com` |
| Good for | Showing the project in class today | Sharing a real link with the teacher |

---

## Option A - Instant public link (tunnel from your PC)

No account, no deployment. `share.bat` uses a tunnel tool:

- **serveo.net** (default here, verified working on this PC): uses Windows'
  built-in `ssh.exe`, prints `Forwarding HTTP traffic from
  https://....serveousercontent.com` - share that address. Free links show a
  one-click warning page in the browser first; clicking through sets a cookie.
- **Cloudflare Quick Tunnel** (if you drop a `cloudflared.exe` into `.tools/`):
  prints an `https://....trycloudflare.com` address instead.
- **bore** (`http://bore.pub:<port>`) is kept as a last-resort fallback.

1. Double-click **`start.bat`** and wait until the browser opens `http://localhost:8000`.
   Keep that window open.
2. Double-click **`share.bat`** and read the public address it prints.
3. Send that address to anyone. Open it yourself to test it.

**Notes**

- The link only works while **both windows stay open** and your PC is on.
- Press `Ctrl+C` in the share window to take the link offline.
- Every run gives a new random port/address.
- **serveo anonymous tunnels expire after 10 minutes** (verified). Run
  `share.bat` right before your presentation/demo, and simply run it again
  to get a fresh link if it dies.
- On the project PC, `cloudflared.exe` (56 MB) has been downloaded to
  `.tools/` and verified (`cloudflared --version` works), so `share.bat`
  now prefers the **Cloudflare Quick Tunnel** automatically. Quick-tunnel
  links do not have the 10-minute limit; they stay up while the tunnel
  process and your PC are running, and the address changes on each restart.
- It uses the local XAMPP MySQL database and the Laravel development server,
  so use it for demos, not for real/sensitive data.

---

## Option B - Real hosting on Render (Docker + free PostgreSQL)

I added everything Render needs:

- `Dockerfile` - PHP 8.5 + Apache, document root set to `public/` (production-ready)
- `docker/000-default.conf` - Apache virtual host
- `docker/entrypoint.sh` - caches config/routes/views, runs migrations + seeder, starts Apache
- `render.yaml` - Blueprint that creates the web service + a free PostgreSQL database
- `.dockerignore` - keeps `.env`, `vendor`, etc. out of the image

On Render the app automatically uses **PostgreSQL** (free database) instead of
your local MySQL. The migrations are compatible with both.

### Step 1 - Generate a production `APP_KEY`

Open PowerShell in the project folder and run:

```powershell
& "$env:USERPROFILE\.config\herd-lite\bin\php.exe" artisan key:generate --show
```

Copy the output (`base64:...`). You will paste it into Render in Step 3.

### Step 2 - Put the project on GitHub

> Git is not installed on this PC yet. Install **Git for Windows**
> (https://git-scm.com/download/win) or **GitHub Desktop**
> (https://desktop.github.com), then create an empty repository on GitHub
> named `support-tickets`.

With Git installed, run these commands in the project folder:

```powershell
git init -b main
git add .
git commit -m "Support Tickets Laravel app"
git remote add origin https://github.com/YOUR-USERNAME/support-tickets.git
git push -u origin main
```

Check that `git status` does **not** list `.env` - it must stay private
(it is already in `.gitignore`, and `vendor/` is ignored too because the
Docker build installs dependencies itself).

With GitHub Desktop instead: **File -> Add local repository** -> select the
project folder -> **Publish repository**.

### Step 3 - Deploy with the Blueprint

1. Go to https://render.com and sign up / log in with GitHub (no card needed
   for the free tier).
2. Click **New -> Blueprint**.
3. Select your `support-tickets` repository and click **Connect**.
4. Render reads `render.yaml` and shows a service `support-tickets` and a
   database `support-tickets-db`. It asks for the value of **`APP_KEY`**:
   paste the `base64:...` key from Step 1.
5. Click **Apply / Deploy**.

The first Docker build takes a few minutes. When the status is **Live**, open
the URL shown at the top of the service page
(like `https://support-tickets-xxxx.onrender.com`).

On every start the container automatically runs
`php artisan migrate --force` and `php artisan db:seed --force`
(categories are seeded, nothing is duplicated).

Optional: after you know your final URL, add an environment variable
`APP_URL=https://your-service.onrender.com` in Render and save.

### Good to know about the Render free tier

- The web service **sleeps after 15 minutes without visitors**. The first
  visit after that takes ~30-60 seconds to wake up.
- Free web service: 512 MB RAM, 750 hours/month per workspace.
- The free PostgreSQL database is **deleted 30 days after creation**
  (with a short grace period). That is fine for a school project; for a
  longer-lived site, create a new free database or upgrade the plan.
- Every `git push` to `main` redeploys automatically (`autoDeploy: true`).
- Logs: Render Dashboard -> your service -> **Logs**.

### Troubleshooting

| Problem | What to do |
|---|---|
| Build fails at `composer install` | Check the build logs; make sure `composer.lock` was pushed. |
| `No application encryption key has been specified` | Set `APP_KEY` in Render -> Environment (see Step 1). |
| Database connection error | The entrypoint retries for ~30s; if it still fails, make sure the `support-tickets-db` database exists and is linked (`DB_URL`). |
| Page loads without CSS | Make sure `public/css/style.css` is in the repo (it is, unless you moved it). |
| Site is slow on first visit | Free instance was asleep; wait ~1 minute and reload. |

---

## Other hosts

The same `Dockerfile` works on any Docker host. If you prefer a platform with
**MySQL in production**, **Railway** (https://railway.com) is the easiest:
deploy the repo, add a MySQL service, and set the environment variables from
the table below (on Railway MySQL exposes `MYSQLHOST`, `MYSQLPORT`,
`MYSQLDATABASE`, `MYSQLUSER`, `MYSQLPASSWORD`, which you map to the `DB_*`
variables). **Laravel Cloud** (https://cloud.laravel.com) also has a 31-day
trial and needs no Docker file at all.

### Production environment variables

| Variable | Value |
|---|---|
| `APP_NAME` | `Support Tickets` |
| `APP_ENV` | `production` |
| `APP_DEBUG` | `false` |
| `APP_KEY` | `base64:...` from `php artisan key:generate --show` |
| `APP_URL` | your public URL (optional but recommended) |
| `APP_LOCALE` | `fr` |
| `LOG_CHANNEL` | `stderr` |
| `LOG_LEVEL` | `warning` |
| `DB_CONNECTION` | `pgsql` (Render) or `mysql` (MySQL host) |
| `DB_URL` | connection string from the database provider (Render sets it via `render.yaml`) |
| `SESSION_DRIVER` | `database` |
| `SESSION_SECURE_COOKIE` | `true` (when served over HTTPS) |
| `CACHE_STORE` | `database` |
| `QUEUE_CONNECTION` | `sync` |
| `TRUSTED_PROXIES` | `*` (so HTTPS links are generated correctly behind the host's proxy) |

The start command for non-Docker hosts is:

```sh
php artisan migrate --force && php artisan db:seed --force && php artisan serve --host=0.0.0.0 --port=$PORT
```

(Use Apache/Nginx with document root `public/` for real traffic; the
`Dockerfile` in this repo already does that.)
