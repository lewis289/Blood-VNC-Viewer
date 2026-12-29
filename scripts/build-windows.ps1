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

# Switch PE Optional Header Subsystem from CUI (3 = Console) to GUI (2 = Windows GUI)
# so launching blood-vnc.exe never opens a Command Prompt / terminal window.
function Set-PeGuiSubsystem {
    param([string]$Path)
    $editbin = Get-Command editbin.exe -ErrorAction SilentlyContinue
    if ($editbin) {
        & $editbin.Source /NOLOGO /SUBSYSTEM:WINDOWS $Path
        if ($LASTEXITCODE -ne 0) {
            throw "editbin /SUBSYSTEM:WINDOWS failed with exit code $LASTEXITCODE"
        }
    } else {
        $bytes = [System.IO.File]::ReadAllBytes($Path)
        $peOffset = [BitConverter]::ToInt32($bytes, 0x3C)
        if ($bytes[$peOffset] -ne 0x50 -or $bytes[$peOffset + 1] -ne 0x45 -or $bytes[$peOffset + 2] -ne 0 -or $bytes[$peOffset + 3] -ne 0) {
            throw "Invalid PE header in $Path"
        }
        $optOffset = $peOffset + 24
        $magic = [BitConverter]::ToUInt16($bytes, $optOffset)
        if ($magic -ne 0x10B -and $magic -ne 0x20B) {
            throw "Unexpected PE Optional Header magic: 0x$($magic.ToString('X'))"
        }
        # Subsystem field is at OptionalHeader + 68 for both PE32 and PE32+
        $subOffset = $optOffset + 68
        $bytes[$subOffset] = 2
        $bytes[$subOffset + 1] = 0
        # Clear optional PE checksum at OptionalHeader + 64 so unsigned binary header stays valid
        $bytes[$optOffset + 64] = 0
        $bytes[$optOffset + 65] = 0
        $bytes[$optOffset + 66] = 0
        $bytes[$optOffset + 67] = 0
        [System.IO.File]::WriteAllBytes($Path, $bytes)
    }

    # Verify Subsystem == 2 (IMAGE_SUBSYSTEM_WINDOWS_GUI)
    $verify = [System.IO.File]::ReadAllBytes($Path)
    $peOff = [BitConverter]::ToInt32($verify, 0x3C)
    $sub = [BitConverter]::ToUInt16($verify, $peOff + 24 + 68)
    if ($sub -ne 2) {
        throw "Expected PE Subsystem 2 (Windows GUI), got $sub"
    }
    Write-Host "    Verified PE Subsystem = $sub (IMAGE_SUBSYSTEM_WINDOWS_GUI, no console window)"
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

Write-Host "==> Switching PE subsystem to Windows GUI (no Command Prompt popup)..."
Set-PeGuiSubsystem -Path $ExePath

Copy-Item -Force "README.md" (Join-Path $OutDir "README.md")
Copy-Item -Force "assets\app-icon-64.png" (Join-Path $OutDir "app-icon-64.png")

$ZipPath = "dist\blood-vnc-windows-x86_64-portable.zip"
if (Test-Path $ZipPath) { Remove-Item -Force $ZipPath }
Compress-Archive -Path (Join-Path $OutDir "*") -DestinationPath $ZipPath

Write-Host "==> Built portable Windows bundle:"
Write-Host "    Binary: $ExePath"
Write-Host "    Zip:    $ZipPath"
