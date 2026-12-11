# vgpu3d one-shot setup for a fresh Windows 11 guest. Run via vgpu3d-fix-install.bat (as admin).
# Downloads the latest vgpu3d-m1.zip from github.com/fastchain/vgpu3d.
# Needs the Visual C++ runtime: run Install-VcRedist.bat first.
$ErrorActionPreference = 'Stop'
$src   = $PSScriptRoot
$work  = 'C:\ProgramData\vgpu3d-setup'
$pkg   = Join-Path $work 'vgpu3d'
$self  = Join-Path $work 'vgpu3d-fix-install.ps1'
function Step($m) { Write-Host ''; Write-Host "==> $m" -ForegroundColor Cyan }
function Done($code) { Write-Host ''; Read-Host 'Press Enter to close'; exit $code }

# 1. copy this script local (RunOnce needs it after reboot) and download the package
Step "Preparing $work"
New-Item -ItemType Directory -Force $work | Out-Null
if ($src -ne $work) { Copy-Item $PSCommandPath $self -Force }
$ProgressPreference = 'SilentlyContinue'  # Invoke-WebRequest is very slow with the progress bar

Step 'Downloading latest vgpu3d-m1.zip'
$zip = Join-Path $work 'vgpu3d-m1.zip'
$rel = Invoke-RestMethod 'https://api.github.com/repos/fastchain/vgpu3d/releases/latest'
$asset = $rel.assets | Where-Object name -eq 'vgpu3d-m1.zip'
if (-not $asset) { Write-Host "No vgpu3d-m1.zip in release $($rel.tag_name)" -ForegroundColor Red; Done 1 }
$want = ($asset.digest -replace '^sha256:', '').ToUpper()
Write-Host "  release $($rel.tag_name)"
if ((Test-Path $zip) -and (Get-FileHash $zip -Algorithm SHA256).Hash -eq $want) {
  Write-Host '  already downloaded'
} else {
  Invoke-WebRequest $asset.browser_download_url -OutFile $zip -UseBasicParsing
  $got = (Get-FileHash $zip -Algorithm SHA256).Hash
  if ($want -and $got -ne $want) { Write-Host "  SHA-256 mismatch: got $got, want $want" -ForegroundColor Red; Done 1 }
}

# 2. Fast Startup / hibernation off (required by vgpu3d)
Step 'Disabling hibernation / Fast Startup'
powercfg /hibernate off

# 3. unpack driver package
Step 'Unpacking vgpu3d-m1.zip'
if (Test-Path $pkg) { Remove-Item $pkg -Recurse -Force }
Expand-Archive $zip $work -Force
$inst = Join-Path $pkg 'install.ps1'

# 4. patch install.ps1: Import-Certificate into LocalMachine\Root fails with Access denied; use certutil
Step 'Patching install.ps1 certificate import'
$s = Get-Content -Raw $inst
$s = $s.Replace('Import-Certificate -FilePath $cer -CertStoreLocation Cert:\LocalMachine\Root | Out-Null',
                'certutil -f -addstore Root $cer | Out-Host; if ($LASTEXITCODE) { Fail "certutil Root failed: $LASTEXITCODE" }')
$s = $s.Replace('Import-Certificate -FilePath $cer -CertStoreLocation Cert:\LocalMachine\TrustedPublisher | Out-Null',
                'certutil -f -addstore TrustedPublisher $cer | Out-Host; if ($LASTEXITCODE) { Fail "certutil TrustedPublisher failed: $LASTEXITCODE" }')
if (-not $s.Contains('certutil -f -addstore Root')) { Write-Host '  pattern not found; running unpatched' -ForegroundColor Yellow }
Set-Content -Path $inst -Value $s -NoNewline -Encoding UTF8

# 5. install driver (enables test signing first if needed)
Step 'Running install.ps1'
Set-Location $pkg
& powershell -NoProfile -ExecutionPolicy Bypass -File $inst -PackageDir $pkg
$code = $LASTEXITCODE
Write-Host "install.ps1 exit code: $code"

if ($code -eq 3) {
  Set-ItemProperty 'HKLM:\Software\Microsoft\Windows\CurrentVersion\RunOnce' 'vgpu3d-setup' `
    "powershell.exe -NoProfile -ExecutionPolicy Bypass -File `"$self`""
  Write-Host ''
  Write-Host 'Test signing enabled. Setup continues automatically after reboot (at next logon).' -ForegroundColor Yellow
  Read-Host 'Press Enter to reboot now'
  Restart-Computer -Force
  exit 3
}
if ($code -eq 0) {
  Remove-ItemProperty 'HKLM:\Software\Microsoft\Windows\CurrentVersion\RunOnce' 'vgpu3d-setup' -ErrorAction SilentlyContinue
  Write-Host 'vgpu3d installed. Check Device Manager -> Display adapters.' -ForegroundColor Green
} else {
  Write-Host 'install.ps1 failed; see the output above.' -ForegroundColor Red
}
Done $code
