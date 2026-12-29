# Support Tickets

A small Laravel 13 help-desk web app: users create support tickets, agents
answer them. UI in French, built with Blade + Bootstrap 5 (loaded from CDN, no
Node/Vite build needed).

## Features

- Register / login / logout (session auth)
- Dashboard with statistics (agents see everything, users see their own tickets)
- Tickets: list, search, filter by status/priority, create, show, delete
- Agents can update status, priority and assign a ticket to an agent
- Comments on tickets
- Categories seeded on setup (Réseau, Matériel, Logiciel, Compte & accès)
- Authorization policy: owners and agents can view/manage tickets

## Requirements (local, Windows)

- **PHP >= 8.4.1** with `pdo_mysql` (Laravel 13 requirement)
- **MySQL / MariaDB** (XAMPP's MySQL is used automatically)
- Composer dependencies are already installed in `vendor/`

> The PHP that comes with this XAMPP is 8.2, which is too old.
> PHP 8.5 was installed with [php.new](https://php.new) at
> `%USERPROFILE%\.config\herd-lite\bin\php.exe`.

## Start everything with one command

Double-click **`start.bat`** (or run it from a terminal).

It will, in order:

1. Find PHP 8.4+ (php.new / Herd Lite, then PATH)
2. Run `composer install` if `vendor/` is missing
3. Create `.env` and `APP_KEY` if missing
4. Start XAMPP MySQL if it is not running
5. Create the `support_tickets` database if needed
6. Run migrations + seeders (safe on every run)
7. Start the Laravel dev server on http://localhost:8000 and open your browser

Keep the window open while you use the site; press `Ctrl+C` to stop the
server. Port 8000 busy? The script automatically picks the next free port, or
set `SUPPORT_TICKETS_PORT`.

### Manual commands

```powershell
$php = "$env:USERPROFILE\.config\herd-lite\bin\php.exe"
& $php artisan migrate --seed
& $php artisan serve --host=127.0.0.1 --port=8000
```

## Hosting on the internet

- **Quick demo link (free, no account):** run `start.bat`, then `share.bat` -
  creates a temporary public HTTPS link (`https://....serveousercontent.com`
  via serveo SSH tunnel; Cloudflare Quick Tunnel is used instead if
  `cloudflared.exe` is present in `.tools/`).
- **Permanent hosting (Render free tier):** Docker + PostgreSQL files are
  included (`Dockerfile`, `render.yaml`, `docker/`).

Full step-by-step instructions are in **[DEPLOY.md](DEPLOY.md)**.

## Project structure

| Path | What it is |
|---|---|
| `app/Http/Controllers` | `AuthController`, `DashboardController`, `TicketController`, `CommentController` |
| `app/Models` | `User`, `Ticket`, `Comment`, `Category` |
| `app/Policies/TicketPolicy.php` | View/manage rules for tickets |
| `routes/web.php` | All routes |
| `resources/views` | Blade templates (`layouts`, `auth`, `tickets`, `dashboard`) |
| `public/css/style.css` | Custom styles |
| `database/migrations`, `database/seeders` | Schema + categories seeder |
| `scripts/start.ps1`, `scripts/share.ps1` | Launcher and tunnel scripts |

## Making an agent account

Registration always creates a normal `user`. To make someone an agent, update
their `role` to `agent` in the database, e.g. with phpMyAdmin (XAMPP) or:

```powershell
& "$env:USERPROFILE\.config\herd-lite\bin\php.exe" artisan tinker --execute="App\Models\User::where('email','agent@example.com')->update(['role' => 'agent']);"
```
