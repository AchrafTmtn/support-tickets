param(
    [Parameter(Mandatory = $true)][string]$Url
)

# Wait until the dev server answers, then open the default browser.
for ($i = 0; $i -lt 60; $i++) {
    try {
        $response = Invoke-WebRequest -Uri "$Url/login" -UseBasicParsing -TimeoutSec 2 -ErrorAction Stop
        if ($response.StatusCode -ge 200) { break }
    } catch {
        Start-Sleep -Milliseconds 500
    }
}

Start-Process $Url
