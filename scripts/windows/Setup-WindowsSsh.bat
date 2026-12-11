@echo off
setlocal
rem Runs Setup-WindowsSsh.ps1 elevated, as the current (non-elevated) user.
rem Usage: Setup-WindowsSsh.bat [ssh public key]
rem   (defaults to key.pub next to this file; prompts if that is missing)

set "PS1=%~dp0Setup-WindowsSsh.ps1"
set "SSH_KEY=%*"
if not defined SSH_KEY if not exist "%~dp0key.pub" set /p "SSH_KEY=SSH public key: "
if not defined SSH_KEY if not exist "%~dp0key.pub" (
    echo No public key given.
    exit /b 1
)

rem Values travel via env vars so cmd never has to quote them.
powershell.exe -NoProfile -Command "$q=[char]34; $a='-NoProfile -ExecutionPolicy Bypass -NoExit -File {0}{1}{0} -UserName {0}{2}{0}' -f $q,$env:PS1,$env:USERNAME; if ($env:SSH_KEY) { $a += ' -PublicKey {0}{1}{0}' -f $q,$env:SSH_KEY.Trim().Trim($q) }; Start-Process powershell.exe -Verb RunAs -ArgumentList $a"
