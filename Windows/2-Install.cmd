@echo off
setlocal
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -ExecutionPolicy RemoteSigned -File "%~dp0BuddyDaily.ps1" -Mode Install
set "rc=%errorlevel%"
if not "%rc%"=="0" echo Please read the error above and see README.txt.
pause
exit /b %rc%
