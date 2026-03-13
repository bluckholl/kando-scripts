@echo off
pwsh -File "C:\OneDrive - Personal\AI_Projects\Kando\Update-KandoFavorites.ps1"
if %errorlevel% neq 0 (
    echo Script failed - skipping backup and commit.
    pause
    exit /b %errorlevel%
)

copy /Y "%APPDATA%\kando\menus.json" "C:\OneDrive - Personal\AI_Projects\Kando\menus.json"

cd /d "C:\OneDrive - Personal\AI_Projects\Kando"
git add menus.json
git diff --cached --quiet && echo No changes to commit. || git commit -m "Sync: Update Favorites menu from C:\!Favorites"

pause
