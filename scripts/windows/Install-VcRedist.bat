@echo off
setlocal
rem Runs Install-VcRedist.ps1 elevated.

set "PS1=%~dp0Install-VcRedist.ps1"

rem Values travel via env vars so cmd never has to quote them.
powershell.exe -NoProfile -Command "$q=[char]34; $a='-NoProfile -ExecutionPolicy Bypass -NoExit -File {0}{1}{0}' -f $q,$env:PS1; Start-Process powershell.exe -Verb RunAs -ArgumentList $a"
