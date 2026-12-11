@echo off
setlocal
rem Runs Disable-DefenderNotifications.ps1 elevated, as the current (non-elevated) user.

set "PS1=%~dp0Disable-DefenderNotifications.ps1"

rem Values travel via env vars so cmd never has to quote them.
powershell.exe -NoProfile -Command "$q=[char]34; $a='-NoProfile -ExecutionPolicy Bypass -NoExit -File {0}{1}{0} -UserName {0}{2}{0}' -f $q,$env:PS1,$env:USERNAME; Start-Process powershell.exe -Verb RunAs -ArgumentList $a"
