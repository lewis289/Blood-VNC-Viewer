# Build portable Windows x86_64 release of Blood VNC Viewer
# Prerequisites on Windows 10/11 x86-64:
#   - Blood compiler (`blood` on PATH — see https://github.com/anomalyco/blood/releases)
#   - Clang 16+, lld-link, MSVC C++ Build Tools, Windows SDK (for pkg/ui Direct3D 12 host)
param(
    [string]$OutDir = "dist\windows-x86_64"
)

$ErrorActionPreference = "Stop"
if (Get-Variable -Name PSNativeCommandUseErrorActionPreference -ErrorAction SilentlyContinue) {
    $PSNativeCommandUseErrorActionPreference = $true
}

function Invoke-Blood {
    param([string[]]$BloodArgs)
    & blood @BloodArgs
    if ($LASTEXITCODE -ne 0) {
        throw "blood $($BloodArgs -join ' ') failed with exit code $LASTEXITCODE"
    }
}

Write-Host "==> Checking Blood toolchain..."
Invoke-Blood @("--version")

Write-Host "==> Fetching locked Blood packages..."
Invoke-Blood @("pkg", "fetch")

Write-Host "==> Running tests..."
Invoke-Blood @("test")

Write-Host "==> Building release Windows binary (Direct3D 12 native UI)..."
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
New-Item -ItemType Directory -Force -Path (Join-Path $OutDir "blood_vnc_data\snapshots") | Out-Null

$ExePath = Join-Path $OutDir "blood-vnc.exe"
Invoke-Blood @("build", "--release", "-o", $ExePath)

Copy-Item -Force "README.md" (Join-Path $OutDir "README.md")
Copy-Item -Force "assets\app-icon-64.png" (Join-Path $OutDir "app-icon-64.png")

$ZipPath = "dist\blood-vnc-windows-x86_64-portable.zip"
if (Test-Path $ZipPath) { Remove-Item -Force $ZipPath }
Compress-Archive -Path (Join-Path $OutDir "*") -DestinationPath $ZipPath

Write-Host "==> Built portable Windows bundle:"
Write-Host "    Binary: $ExePath"
Write-Host "    Zip:    $ZipPath"
