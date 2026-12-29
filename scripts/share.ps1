#requires -Version 5.1
<#
    Publishes your locally running Support Tickets app on a temporary public
    HTTPS link (internet). No account needed. Tunnel tools used, in order:
      1. Cloudflare Tunnel (cloudflared.exe) if already installed in .tools\
      2. serveo.net over SSH (built into Windows: ssh.exe) - prints an
         https://....serveousercontent.com address
      3. bore via bore.pub (tiny downloaded client) as a last resort

    Usage:
      1. Run start.bat (keep its window open)
      2. Double-click share.bat (or run this script) in another window
      3. Share the public address printed in the window

    The link works only while both windows stay open. The address changes every run.
    Note: free serveo links show a one-click warning page in a browser before
    opening your site; clicking through sets a cookie and then the site loads.
#>

$ErrorActionPreference = 'Stop'

$ProjectRoot = Split-Path -Parent $PSScriptRoot
Set-Location -LiteralPath $ProjectRoot

function Fail([string]$Message) {
    Write-Host "`n[ERROR] $Message" -ForegroundColor Red
    exit 1
}

$Port = 8000
if ($env:SUPPORT_TICKETS_PORT -and $env:SUPPORT_TICKETS_PORT -match '^\d+$') {
    $Port = [int]$env:SUPPORT_TICKETS_PORT
}

# 1. Make sure the local app is actually running.
try {
    $response = Invoke-WebRequest -Uri "http://127.0.0.1:$Port/login" -UseBasicParsing -TimeoutSec 3 -ErrorAction Stop
    if ($response.StatusCode -ne 200) { throw "Unexpected status $($response.StatusCode)" }
} catch {
    Fail "The app is not running on http://127.0.0.1:$Port. Run start.bat first (keep its window open), then run share.bat again."
}

Write-Host ""
Write-Host "  Creating a public link for http://127.0.0.1:$Port ..." -ForegroundColor Cyan
Write-Host "  Keep this window AND the start.bat window open. Press Ctrl+C here to close the link." -ForegroundColor Yellow
Write-Host ""

# 2a. Preferred: Cloudflare Tunnel, if the binary is already installed.
$cloudflared = Join-Path $ProjectRoot '.tools\cloudflared.exe'
if ((Test-Path -LiteralPath $cloudflared) -and (Get-Item -LiteralPath $cloudflared).Length -gt 10MB) {
    Write-Host "  Using Cloudflare Tunnel. Look for the https://something.trycloudflare.com address below." -ForegroundColor Yellow
    Write-Host ""
    & $cloudflared tunnel --url "http://127.0.0.1:$Port" --no-autoupdate
    exit $LASTEXITCODE
}

# 2b. serveo.net over SSH (Windows ships ssh.exe, no download needed).
$ssh = Get-Command ssh -ErrorAction SilentlyContinue
if ($ssh) {
    Write-Host "  Using serveo.net. Look for:  Forwarding HTTP traffic from https://....serveousercontent.com" -ForegroundColor Yellow
    Write-Host "  Share that https:// address. (First browser visit shows a serveo warning page - click through.)" -ForegroundColor Yellow
    Write-Host "  IMPORTANT: anonymous serveo tunnels expire after 10 minutes. If the link dies, just run share.bat again for a fresh one." -ForegroundColor Yellow
    Write-Host ""
    & $ssh.Source -o StrictHostKeyChecking=no -o UserKnownHostsFile=NUL -o ServerAliveInterval=30 -R "80:127.0.0.1:$Port" serveo.net
    exit $LASTEXITCODE
}

# 2c. Last resort: bore via bore.pub (tiny downloaded client).
Write-Host "  ssh.exe not found - falling back to bore.pub..." -ForegroundColor Yellow
$bore = Join-Path $ProjectRoot '.tools\bore\bore.exe'
if (-not (Test-Path -LiteralPath $bore)) {
    $toolsDir = Join-Path $ProjectRoot '.tools'
    New-Item -ItemType Directory -Path $toolsDir -Force | Out-Null
    $zip = Join-Path $toolsDir 'bore-v0.6.0-x86_64-pc-windows-msvc.zip'
    & curl.exe -L --fail --retry 3 -o $zip 'https://github.com/ekzhang/bore/releases/download/v0.6.0/bore-v0.6.0-x86_64-pc-windows-msvc.zip'
    if ($LASTEXITCODE -ne 0) { Fail "Could not download bore (curl exit $LASTEXITCODE)." }
    Expand-Archive -LiteralPath $zip -DestinationPath (Join-Path $toolsDir 'bore') -Force
    if (-not (Test-Path -LiteralPath $bore)) { Fail 'bore.exe was not found after extraction.' }
}

Write-Host "  Using bore.pub. Look for a line like:  listening at bore.pub:54321" -ForegroundColor Yellow
Write-Host "  Your public link will then be:          http://bore.pub:54321   (use YOUR port number)" -ForegroundColor Yellow
Write-Host ""
& $bore local $Port --to bore.pub
exit $LASTEXITCODE
