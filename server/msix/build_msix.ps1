param(
    [switch]$Install
)
$ErrorActionPreference = "Stop"
$ServerDir = Split-Path -Parent $PSScriptRoot
$MsixDir = $PSScriptRoot
$Staging = Join-Path $MsixDir "staging"
$DistExe = Join-Path $ServerDir "dist\PVG100Bridge.exe"
$HelperProject = Join-Path $MsixDir "PermissionHelper\PermissionHelper.csproj"
$HelperPublish = Join-Path $MsixDir "PermissionHelper\publish"
$PackagePath = Join-Path $MsixDir "PVG100Bridge.msix"

$Python = Join-Path $ServerDir ".venv\Scripts\python.exe"
if (-not (Test-Path $Python)) {
    throw "Python venv missing. Run server/setup_windows.bat first."
}

& $Python -m pip install pyinstaller
if ($LASTEXITCODE -ne 0) { throw "Could not install PyInstaller." }

Push-Location $ServerDir
try {
    & $Python -m PyInstaller --noconfirm --clean --onefile --name PVG100Bridge `
        --collect-all winrt `
        --collect-submodules winrt.windows.ui.notifications `
        --collect-submodules winrt.windows.ui.notifications.management `
        --hidden-import winrt.windows.foundation `
        run_bridge.py
    if ($LASTEXITCODE -ne 0) { throw "PyInstaller build failed. Check WinRT hidden imports." }
}
finally {
    Pop-Location
}

if (-not (Test-Path $DistExe)) { throw "PyInstaller output not found: $DistExe" }
if (-not (Get-Command dotnet -ErrorAction SilentlyContinue)) { throw ".NET 8 SDK is required to build the UI-thread permission helper." }
& dotnet publish $HelperProject -c Release -r win-x64 --self-contained true -p:PublishSingleFile=true -o $HelperPublish
if ($LASTEXITCODE -ne 0) { throw "Permission helper build failed." }
if (Test-Path $Staging) { Remove-Item -Recurse -Force $Staging }
New-Item -ItemType Directory -Force -Path $Staging | Out-Null
New-Item -ItemType Directory -Force -Path (Join-Path $Staging "Assets") | Out-Null
New-Item -ItemType Directory -Force -Path (Join-Path $Staging "PermissionHelper") | Out-Null
Copy-Item $DistExe (Join-Path $Staging "PVG100Bridge.exe")
Copy-Item (Join-Path $HelperPublish "*") (Join-Path $Staging "PermissionHelper") -Recurse -Force
Copy-Item (Join-Path $MsixDir "Package.appxmanifest") $Staging
Copy-Item (Join-Path $MsixDir "Assets\*") (Join-Path $Staging "Assets") -Force

$KitBin = Join-Path ${env:ProgramFiles(x86)} "Windows Kits\10\bin"
$MakeAppx = Get-ChildItem -Path $KitBin -Filter MakeAppx.exe -Recurse -ErrorAction SilentlyContinue |
    Where-Object { $_.FullName -match "\\x64\\MakeAppx\.exe$" } |
    Sort-Object FullName -Descending | Select-Object -First 1
$SignTool = Get-ChildItem -Path $KitBin -Filter signtool.exe -Recurse -ErrorAction SilentlyContinue |
    Where-Object { $_.FullName -match "\\x64\\signtool\.exe$" } |
    Sort-Object FullName -Descending | Select-Object -First 1
if (-not $MakeAppx -or -not $SignTool) {
    throw "Windows SDK MakeAppx.exe and signtool.exe were not found. Install the Windows 10/11 SDK."
}

if (Test-Path $PackagePath) { Remove-Item -Force $PackagePath }
& $MakeAppx.FullName pack /d $Staging /p $PackagePath /o
if ($LASTEXITCODE -ne 0) { throw "MakeAppx failed." }

$ExistingCert = Get-ChildItem Cert:\CurrentUser\My | Where-Object { $_.Subject -eq "CN=PVG100Bridge" -and $_.HasPrivateKey } | Select-Object -First 1
if (-not $ExistingCert) {
    $ExistingCert = New-SelfSignedCertificate -Type Custom -Subject "CN=PVG100Bridge" `
        -KeyUsage DigitalSignature -CertStoreLocation "Cert:\CurrentUser\My" `
        -TextExtension @("2.5.29.37={text}1.3.6.1.5.5.7.3.3", "2.5.29.19={text}CA=false")
}
$CertFile = Join-Path $MsixDir "PVG100Bridge.cer"
Export-Certificate -Cert $ExistingCert -FilePath $CertFile -Force | Out-Null
Import-Certificate -FilePath $CertFile -CertStoreLocation "Cert:\CurrentUser\TrustedPeople" | Out-Null
& $SignTool.FullName sign /fd SHA256 /sha1 $ExistingCert.Thumbprint $PackagePath
if ($LASTEXITCODE -ne 0) { throw "MSIX signing failed." }

Write-Host "Created signed package: $PackagePath"
Write-Host "Publisher certificate: $($ExistingCert.Subject) / $($ExistingCert.Thumbprint)"

if ($Install) {
    Add-AppxPackage -Path $PackagePath
    Write-Host "Installed PVG100 Bridge MSIX. Enable its notification access in Windows Settings."
}
