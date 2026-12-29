#requires -Version 5.1
<#
    Support Tickets - one-command local launcher (Windows).

    What it does:
      1. Finds a PHP >= 8.4.1 (needed by Laravel 13)
      2. Installs Composer dependencies if vendor/ is missing
      3. Creates .env / APP_KEY if missing
      4. Starts XAMPP MySQL if it is not already running
      5. Creates the database if it does not exist
      6. Runs migrations + seeders (idempotent, safe to run every time)
      7. Starts the Laravel dev server and opens the browser

    Usage: double-click start.bat (or run: powershell -ExecutionPolicy Bypass -File scripts\start.ps1)
#>

$ErrorActionPreference = 'Stop'

$ProjectRoot = Split-Path -Parent $PSScriptRoot
Set-Location -LiteralPath $ProjectRoot

$RequiredPhpId = 80401          # PHP 8.4.1
$DefaultPort   = 8000

function Write-Step([string]$Message) { Write-Host "`n==> $Message" -ForegroundColor Cyan }
function Write-Ok([string]$Message)   { Write-Host "    [OK] $Message" -ForegroundColor Green }
function Write-Note([string]$Message) { Write-Host "    $Message" -ForegroundColor DarkGray }
function Fail([string]$Message) {
    Write-Host "`n[ERROR] $Message" -ForegroundColor Red
    exit 1
}

function Test-PortOpen {
    param(
        [Parameter(Mandatory = $true)][string]$ComputerName,
        [Parameter(Mandatory = $true)][int]$Port,
        [int]$TimeoutMs = 600
    )
    $client = New-Object System.Net.Sockets.TcpClient
    try {
        $async = $client.BeginConnect($ComputerName, $Port, $null, $null)
        if (-not $async.AsyncWaitHandle.WaitOne($TimeoutMs)) { return $false }
        $client.EndConnect($async)
        return $true
    } catch {
        return $false
    } finally {
        $client.Close()
    }
}

function Get-DotEnv {
    param([Parameter(Mandatory = $true)][string]$Path)

    $values = @{}
    if (-not (Test-Path -LiteralPath $Path)) { return $values }

    foreach ($line in Get-Content -LiteralPath $Path -ErrorAction SilentlyContinue) {
        if ($line -match '^\s*#') { continue }
        if ($line -match '^\s*([A-Za-z_][A-Za-z0-9_]*)\s*=\s*(.*)$') {
            $key = $Matches[1].Trim()
            $val = $Matches[2].Trim()
            if ($val.Length -ge 2 -and (
                    ($val.StartsWith('"') -and $val.EndsWith('"')) -or
                    ($val.StartsWith("'") -and $val.EndsWith("'"))
                )) {
                $val = $val.Substring(1, $val.Length - 2)
            }
            $values[$key] = $val
        }
    }
    return $values
}

function Get-EnvValue {
    param(
        [hashtable]$Map,
        [string]$Key,
        [string]$Default = ''
    )
    if ($Map.ContainsKey($Key) -and -not [string]::IsNullOrWhiteSpace($Map[$Key])) {
        return $Map[$Key]
    }
    return $Default
}

function Get-PhpVersionId {
    param([string]$Exe)
    try {
        $out = & $Exe -r "echo PHP_VERSION_ID;" 2>$null
        if ($LASTEXITCODE -ne 0) { return 0 }
        $text = ($out | Out-String).Trim()
        if ($text -match '^\d+$') { return [int]$text }
    } catch {
        return 0
    }
    return 0
}

function Find-Php {
    $herdLite = Join-Path $env:USERPROFILE '.config\herd-lite\bin\php.exe'
    $candidates = @()
    if ($env:SUPPORT_TICKETS_PHP) { $candidates += $env:SUPPORT_TICKETS_PHP }
    $candidates += (Join-Path $ProjectRoot '.tools\php\php.exe')
    if ($env:LOCALAPPDATA) { $candidates += (Join-Path $env:LOCALAPPDATA 'Programs\php\php.exe') }
    $candidates += $herdLite
    $cmd = Get-Command php -ErrorAction SilentlyContinue
    if ($cmd) { $candidates += $cmd.Source }
    $candidates += 'C:\xampp\php\php.exe'
    $candidates += 'C:\php\php.exe'

    foreach ($candidate in $candidates) {
        if (-not $candidate) { continue }
        if (-not (Test-Path -LiteralPath $candidate)) { continue }
        $versionId = Get-PhpVersionId -Exe $candidate
        if ($versionId -ge $RequiredPhpId) {
            return $candidate
        }
    }
    return $null
}

function Test-AppRunning {
    param([int]$Port)
    try {
        $response = Invoke-WebRequest -Uri "http://127.0.0.1:$Port/login" -UseBasicParsing -TimeoutSec 2 -ErrorAction Stop
        return ($response.StatusCode -eq 200 -and $response.Content -match 'Support Tickets')
    } catch {
        return $false
    }
}

Write-Host ""
Write-Host "  Support Tickets - starting everything..." -ForegroundColor White

# ---------------------------------------------------------------- 1. PHP ----
Write-Step 'Checking PHP 8.4+'
$PhpExe = Find-Php
if (-not $PhpExe) {
    Fail @"
No PHP 8.4+ found. This project's dependencies require PHP >= 8.4.1.
The XAMPP PHP (8.2) is too old for it.

Install PHP 8.5 once (no admin needed) by running this in PowerShell:
  Set-ExecutionPolicy Bypass -Scope Process -Force; iex ((New-Object System.Net.WebClient).DownloadString('https://php.new/install/windows/8.5'))

Then run start.bat again.
"@
}
$phpVersion = (& $PhpExe -r "echo PHP_VERSION;").Trim()
Write-Ok "PHP $phpVersion ($PhpExe)"
$env:Path = "$(Split-Path -Parent $PhpExe);$env:Path"

# -------------------------------------------------- 2. Composer install ----
if (-not (Test-Path -LiteralPath 'vendor\autoload.php')) {
    Write-Step 'Installing PHP dependencies (first run only, may take a minute)'
    $herdComposer = Join-Path $env:USERPROFILE '.config\herd-lite\bin\composer.phar'
    if (Test-Path -LiteralPath $herdComposer) {
        & $PhpExe $herdComposer install --no-interaction --prefer-dist
    } elseif (Get-Command composer -ErrorAction SilentlyContinue) {
        & composer install --no-interaction --prefer-dist
    } else {
        Fail 'Composer not found. Install PHP 8.5 via php.new (see above), which includes Composer.'
    }
    if ($LASTEXITCODE -ne 0) { Fail 'composer install failed.' }
    Write-Ok 'Dependencies installed'
}

# --------------------------------------------------------------- 3. .env ----
Write-Step 'Preparing environment (.env)'
if (-not (Test-Path -LiteralPath '.env')) {
    if (-not (Test-Path -LiteralPath '.env.example')) { Fail '.env.example is missing.' }
    Copy-Item -LiteralPath '.env.example' -Destination '.env'
    Write-Ok 'Created .env from .env.example'
}

$envVars = Get-DotEnv -Path (Join-Path $ProjectRoot '.env')

if ([string]::IsNullOrWhiteSpace((Get-EnvValue -Map $envVars -Key 'APP_KEY'))) {
    & $PhpExe artisan key:generate --force --no-interaction | Out-Null
    if ($LASTEXITCODE -ne 0) { Fail 'Could not generate APP_KEY.' }
    $envVars = Get-DotEnv -Path (Join-Path $ProjectRoot '.env')
    Write-Ok 'Generated APP_KEY'
} else {
    Write-Ok 'APP_KEY is set'
}

foreach ($dir in @(
        'storage\app\private', 'storage\app\public',
        'storage\framework\cache\data', 'storage\framework\sessions', 'storage\framework\views',
        'storage\logs', 'bootstrap\cache'
    )) {
    if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
}

# Remove stale cached config so .env values are always used.
if (Test-Path -LiteralPath 'bootstrap\cache\config.php') {
    & $PhpExe artisan config:clear --no-interaction | Out-Null
}

# ------------------------------------------------------- 4/5. MySQL + DB ----
$dbConnection = Get-EnvValue -Map $envVars -Key 'DB_CONNECTION' -Default 'mysql'

if ($dbConnection -in @('mysql', 'mariadb')) {
    $dbHost = Get-EnvValue -Map $envVars -Key 'DB_HOST' -Default '127.0.0.1'
    $dbPort = [int](Get-EnvValue -Map $envVars -Key 'DB_PORT' -Default '3306')
    $dbName = Get-EnvValue -Map $envVars -Key 'DB_DATABASE' -Default 'support_tickets'
    $dbUser = Get-EnvValue -Map $envVars -Key 'DB_USERNAME' -Default 'root'
    $dbPass = Get-EnvValue -Map $envVars -Key 'DB_PASSWORD' -Default ''

    Write-Step 'Checking MySQL'
    $xamppDir = Get-EnvValue -Map @{ 'v' = $env:XAMPP_HOME } -Key 'v' -Default ''
    if (-not $xamppDir -or -not (Test-Path -LiteralPath $xamppDir)) { $xamppDir = 'C:\xampp' }

    if (-not (Test-PortOpen -ComputerName $dbHost -Port $dbPort)) {
        $mysqld = Join-Path $xamppDir 'mysql\bin\mysqld.exe'
        $myIni  = Join-Path $xamppDir 'mysql\bin\my.ini'

        $isLocal = $dbHost -in @('127.0.0.1', 'localhost', '::1')
        if ($isLocal -and (Test-Path -LiteralPath $mysqld) -and (Test-Path -LiteralPath $myIni)) {
            Write-Note 'MySQL is not running, starting XAMPP MySQL...'
            Start-Process -FilePath $mysqld -ArgumentList "--defaults-file=`"$myIni`" --standalone" -WindowStyle Hidden

            $deadline = (Get-Date).AddSeconds(30)
            while ((Get-Date) -lt $deadline) {
                if (Test-PortOpen -ComputerName $dbHost -Port $dbPort -TimeoutMs 500) { break }
                Start-Sleep -Milliseconds 500
            }
        }
    }

    if (-not (Test-PortOpen -ComputerName $dbHost -Port $dbPort)) {
        $errorLog = Join-Path $xamppDir 'mysql\data\mysql_error.log'
        if (Test-Path -LiteralPath $errorLog) {
            Write-Host '    --- last lines of MySQL error log ---' -ForegroundColor DarkYellow
            Get-Content -LiteralPath $errorLog -Tail 8 | ForEach-Object { Write-Host "    $_" -ForegroundColor DarkYellow }
        }
        Fail "MySQL is not reachable on ${dbHost}:${dbPort}. Start MySQL from the XAMPP Control Panel (or check XAMPP_HOME) and try again."
    }
    Write-Ok "MySQL is running on ${dbHost}:${dbPort}"

    # Create the database if it does not exist yet.
    $mysqlExe = Join-Path $xamppDir 'mysql\bin\mysql.exe'
    if (-not (Test-Path -LiteralPath $mysqlExe)) {
        $mysqlCmd = Get-Command mysql -ErrorAction SilentlyContinue
        if ($mysqlCmd) { $mysqlExe = $mysqlCmd.Source } else { $mysqlExe = $null }
    }

    if ($mysqlExe) {
        $sql = "CREATE DATABASE IF NOT EXISTS ``$dbName`` CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;"
        $mysqlArgs = @('-h', $dbHost, '-P', "$dbPort", '-u', $dbUser, '--connect-timeout=5')
        if ($dbPass -ne '') { $mysqlArgs += "-p$dbPass" }
        $mysqlArgs += @('-e', $sql)

        $createOutput = & $mysqlExe @mysqlArgs 2>&1
        if ($LASTEXITCODE -ne 0) {
            Fail "Could not create/check the database '$dbName'. MySQL said: $createOutput"
        }
        Write-Ok "Database '$dbName' is ready"
    } else {
        Write-Note 'mysql.exe not found - assuming the database already exists.'
    }
} else {
    Write-Note "DB_CONNECTION is '$dbConnection' - skipping XAMPP MySQL startup."
    if ($dbConnection -eq 'sqlite' -and -not (Test-Path -LiteralPath 'database\database.sqlite')) {
        New-Item -ItemType File -Path 'database\database.sqlite' -Force | Out-Null
    }
}

# ------------------------------------------ 6. Migrations + seeders --------
Write-Step 'Preparing database tables (migrate + seed)'
& $PhpExe artisan migrate --force --no-interaction
if ($LASTEXITCODE -ne 0) { Fail 'Database migration failed (see the error above).' }
& $PhpExe artisan db:seed --force --no-interaction
if ($LASTEXITCODE -ne 0) { Fail 'Database seeding failed (see the error above).' }
Write-Ok 'Database is up to date'

# ------------------------------------------------------ 7. Dev server ------
Write-Step 'Starting the web server'

$Port = $DefaultPort
if ($env:SUPPORT_TICKETS_PORT -and $env:SUPPORT_TICKETS_PORT -match '^\d+$') {
    $Port = [int]$env:SUPPORT_TICKETS_PORT
}

if (Test-AppRunning -Port $Port) {
    $Url = "http://localhost:$Port"
    Write-Ok "The app is already running at $Url - opening it in your browser."
    Start-Process $Url
    exit 0
}

while ((Test-PortOpen -ComputerName '127.0.0.1' -Port $Port) -and $Port -lt ($DefaultPort + 20)) {
    $Port++
}

$Url = "http://localhost:$Port"

# Open the browser once the server answers (separate hidden helper process).
$browserHelper = Join-Path $PSScriptRoot 'open-browser.ps1'
Start-Process -FilePath 'powershell.exe' -WindowStyle Hidden -ArgumentList @(
    '-NoProfile', '-ExecutionPolicy', 'Bypass',
    '-File', "`"$browserHelper`"", '-Url', "`"$Url`""
) | Out-Null

Write-Host ""
Write-Host "  ============================================================" -ForegroundColor Green
Write-Host "   Support Tickets is running at:  $Url" -ForegroundColor Green
Write-Host "   Keep this window open. Press Ctrl+C to stop the server." -ForegroundColor Yellow
Write-Host "  ============================================================" -ForegroundColor Green
Write-Host ""

& $PhpExe artisan serve --host=127.0.0.1 --port=$Port
exit $LASTEXITCODE
