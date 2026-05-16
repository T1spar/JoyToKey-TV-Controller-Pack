@echo off
echo Choose the controller type:
echo.
echo   1. Auto-detect connected controller
echo   2. PS / DualSense / DualShock
echo   3. Xbox / XInput
echo   4. Generic / Wireless Controller using PS layout
echo.
choice /c 1234 /n /m "Select 1, 2, 3, or 4: "
if errorlevel 4 goto generic
if errorlevel 3 goto xbox
if errorlevel 2 goto ps
if errorlevel 1 goto auto

:auto
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\Install.ps1" -Controller auto
goto end

:ps
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\Install.ps1" -Controller ps
goto end

:xbox
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\Install.ps1" -Controller xbox
goto end

:generic
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\Install.ps1" -Controller generic
goto end

:end
