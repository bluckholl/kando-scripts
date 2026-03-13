@echo off
pwsh -Command "Get-Process kando -ErrorAction SilentlyContinue | Stop-Process -Force; Start-Sleep -Milliseconds 800"
start "" "%LOCALAPPDATA%\kando\Kando.exe"
