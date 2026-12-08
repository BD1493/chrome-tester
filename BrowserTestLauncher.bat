@echo off
title Multi-Browser Environment & Conflict Testing Utility
set "SCRIPT_DIR=%~dp0"
set "PS_SCRIPT=%SCRIPT_DIR%BrowserTestLauncher.ps1"

if not exist "%PS_SCRIPT%" (
    echo [ERROR] Could not find BrowserTestLauncher.ps1 in:
    echo         "%SCRIPT_DIR%"
    echo Make sure both BrowserTestLauncher.bat and BrowserTestLauncher.ps1 are in the same folder.
    pause
    exit /b 1
)

powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "%PS_SCRIPT%"
exit /b 0
