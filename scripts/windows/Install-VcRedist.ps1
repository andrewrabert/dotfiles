#Requires -RunAsAdministrator
# Installs the latest Visual C++ 2015-2022 x64 runtime from Microsoft.

$ErrorActionPreference = "Stop"
$ProgressPreference = 'SilentlyContinue'  # Invoke-WebRequest is very slow with the progress bar

$Exe = Join-Path $env:TEMP "VC_redist.x64.exe"
Invoke-WebRequest "https://aka.ms/vs/17/release/vc_redist.x64.exe" -OutFile $Exe -UseBasicParsing

$Sig = Get-AuthenticodeSignature $Exe
if ($Sig.Status -ne "Valid" -or $Sig.SignerCertificate.Subject -notmatch "O=Microsoft Corporation") {
    Remove-Item $Exe
    throw "VC_redist signature invalid: $($Sig.Status)"
}

$Proc = Start-Process $Exe -ArgumentList "/install", "/quiet", "/norestart" -Wait -PassThru
Remove-Item $Exe

switch ($Proc.ExitCode) {
    0       { Write-Host "Visual C++ runtime installed." }
    1638    { Write-Host "A newer Visual C++ runtime is already installed." }
    3010    { Write-Host "Visual C++ runtime installed; reboot to finish." }
    default { throw "VC_redist failed with exit code $($Proc.ExitCode)" }
}
