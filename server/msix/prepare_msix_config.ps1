$ErrorActionPreference = "Stop"
$ServerDir = Split-Path -Parent $PSScriptRoot
$ConfigDir = Join-Path $env:LOCALAPPDATA "PVG100Bridge"
New-Item -ItemType Directory -Force -Path $ConfigDir | Out-Null

$EnvSource = Join-Path $ServerDir ".env"
$FirebaseSource = Join-Path $ServerDir "serviceAccountKey.json"
if (-not (Test-Path $EnvSource)) {
    throw "server/.env not found. Run setup_windows.bat and configure .env first."
}
if (-not (Test-Path $FirebaseSource)) {
    throw "server/serviceAccountKey.json not found. Download it from Firebase Console first."
}
Copy-Item -Force $EnvSource (Join-Path $ConfigDir ".env")
Copy-Item -Force $FirebaseSource (Join-Path $ConfigDir "serviceAccountKey.json")
Write-Host "Copied runtime configuration to $ConfigDir"
Write-Warning "This directory contains the Firebase service-account private key. Do not share it or commit it to Git."
