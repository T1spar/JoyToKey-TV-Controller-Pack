@echo off
powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "Start-Process powershell.exe -Verb RunAs -ArgumentList '-NoProfile -ExecutionPolicy Bypass -Command ""Unregister-ScheduledTask -TaskName ''JoyToKey TV Controller Auto Switch'' -Confirm:$false""'"
