@echo off
setlocal EnableExtensions DisableDelayedExpansion
set "NoDefaultCurrentDirectoryInExePath=1"
set "E10_SETUP_FILE=%~dp0setup-e10.ps1"
set "mode=Check"
if not "%~2"=="" goto usage
if "%~1"=="" goto probe
if /i "%~1"=="Check" goto probe
if /i "%~1"=="Install" (set "mode=Install"& goto probe)
if /i "%~1"=="Upgrade" (set "mode=Upgrade"& goto probe)
:usage
echo Usage: setup-e10.cmd [Check^|Install^|Upgrade]
exit /b 2
:probe
set "PSModulePath="
set "shell=%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe"
if exist "%ProgramFiles%\PowerShell\7\pwsh.exe" set "shell=%ProgramFiles%\PowerShell\7\pwsh.exe"
if not exist "%ProgramFiles%\PowerShell\7\pwsh.exe" for %%P in (pwsh.exe) do if not "%%~$PATH:P"=="" set "shell=%%~$PATH:P"
if not exist "%shell%" (
  echo [BLOCKED] PowerShell missing. See https://learn.microsoft.com/powershell/scripting/install/installing-powershell-on-windows
  exit /b 2
)
"%shell%" -NoLogo -NoProfile -NonInteractive -Command "$ErrorActionPreference='Stop'; $p=Get-ExecutionPolicy; Write-Output ('PowerShell '+$PSVersionTable.PSVersion+' / policy '+$p); if (!(Get-Command node.exe -ErrorAction SilentlyContinue) -or !(Get-Command npm.cmd -ErrorAction SilentlyContinue)) {Write-Output '[NEED] Install Node.js LTS with npm from https://nodejs.org/ then reopen your terminal.'}; if ($PSVersionTable.PSVersion -lt [version]'5.1' -or $p -in 'Restricted','AllSigned') {Get-ExecutionPolicy -List | Format-Table | Out-String | Write-Output;exit 2}; if ($p -eq 'RemoteSigned' -and (Get-Content -LiteralPath $env:E10_SETUP_FILE -Stream Zone.Identifier -ErrorAction SilentlyContinue) -match '^ZoneId=[34]') {Write-Output '[BLOCKED] Download marked as Internet zone.';exit 2}"
if errorlevel 1 (
  echo [BLOCKED] Setup not started. Check your approved PowerShell installation or ask IT. See docs/e10-setup.md.
  exit /b 2
)
"%shell%" -NoLogo -NoProfile -NonInteractive -File "%E10_SETUP_FILE%" -Mode %mode%
exit /b %errorlevel%
