#Requires -RunAsAdministrator

param(
    [string]$UserName = $env:USERNAME
)

$ErrorActionPreference = "Stop"

# Resolve the target user's SID so per-user settings land in their hive,
# not the elevating admin's.
$Sid = [System.Security.Principal.NTAccount]::new($UserName).Translate(
    [System.Security.Principal.SecurityIdentifier]
).Value

function Set-Dword($Path, $Name, $Value) {
    New-Item $Path -Force | Out-Null
    Set-ItemProperty $Path -Name $Name -Value $Value -Type DWord
}

# Windows Security notifications (machine policy).
$PolicyPath =
    "HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender Security Center\Notifications"
Set-Dword $PolicyPath "DisableNotifications" 1
Set-Dword $PolicyPath "DisableEnhancedNotifications" 1

# Security and Maintenance toasts (per user; the hive is loaded while logged in).
$ToastPath = "Registry::HKEY_USERS\$Sid\Software\Microsoft\Windows\CurrentVersion\Notifications\Settings\Windows.SystemToast.SecurityAndMaintenance"
Set-Dword $ToastPath "Enabled" 0

# Firewall "has blocked some features of this app" prompts, all profiles.
Set-NetFirewallProfile -All -NotifyOnListen False

# Windows Security tray icon at startup.
Remove-ItemProperty "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run" `
    -Name "SecurityHealth" -ErrorAction SilentlyContinue

Write-Host "Defender notifications disabled for $UserName. Sign out or reboot to apply."
