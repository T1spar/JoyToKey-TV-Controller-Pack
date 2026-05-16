@echo off
schtasks /run /tn "JoyToKey TV Controller Auto Switch" >nul 2>nul
if errorlevel 1 powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Minimized -File "%USERPROFILE%\Documents\JoyToKey\StartJoyToKeyAll.ps1"
