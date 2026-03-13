# Kando Project

## What is Kando
Kando is a pie/radial menu launcher for Windows. All configuration lives in a single JSON file.

## Key File Location
```
%APPDATA%\kando\menus.json
```
Always read this file at the start of a session before making any changes.

## Current Menu Structure (as of 2026-03-05)
- **Version**: 2.2.0
- **4 menus total**:
  1. **Example Menu** — shortcut: `Ctrl+Alt+Space` — 8 top-level items (Apps, Web Links, Clipboard, Audio, Windows, Bookmarks, workspace hotkeys)
  2. **Favorites** — no global shortcut — items synced from `C:\!Favorites\`
  3. **Bookmarks** — shortcut: `Ctrl+Shift+Alt+F11` — 2 submenus (Frequent, Work)
  4. **Main Menu** — shortcut: `Shift+Ctrl+Alt+F12` — 6 items including redirects to Bookmarks and Favorites

## JSON Schema — Key Item Types
```json
{ "type": "submenu",  "name": "...", "icon": "...", "iconTheme": "material-symbols-rounded", "children": [] }
{ "type": "command",  "name": "...", "icon": "...", "iconTheme": "...", "data": { "command": "..." } }
{ "type": "uri",      "name": "...", "icon": "...", "iconTheme": "...", "data": { "uri": "..." } }
{ "type": "hotkey",   "name": "...", "icon": "...", "iconTheme": "...", "data": { "hotkey": "..." } }
{ "type": "macro",    "name": "...", "icon": "...", "iconTheme": "...", "data": { "macro": [...] } }
{ "type": "redirect", "name": "...", "icon": "...", "iconTheme": "...", "data": { "menu": "Menu Name" } }
{ "type": "settings", "name": "...", "icon": "...", "iconTheme": "..." }
```

## Icons
- Icon names come from **Material Symbols Rounded** font (Google).
- `"iconTheme"` is almost always `"material-symbols-rounded"`.
- Browse icons at: https://fonts.google.com/icons

## Windows Command Patterns
```
start "" "https://example.com"       ← open URL in default browser
start "" "C:\path\to\app.exe"        ← launch application
start "" explorer "C:\some\folder"   ← open folder in Explorer
```
**Important:** Kando cannot launch `.bat` files directly ("this app can't run on your PC" policy block).
For commands that would normally use a bat, inline the logic using `powershell` or `pwsh`:
```
powershell -WindowStyle Hidden -Command "..."
```

## Meta Rules
- After every session with new findings (new settings, fixes, gotchas, architecture changes), update CLAUDE.md and `memory/MEMORY.md` before closing.
- If a fix required trial and error, document WHY it works, not just what was done.

## Working Rules
1. Always read `menus.json` before editing — never assume current state.
2. After editing, validate JSON structure (no trailing commas, balanced brackets).
3. Keep backups before large restructuring: copy to `C:\OneDrive - Personal\AI_Projects\Kando\backups\`.
4. Kando must be restarted or reloaded after saving `menus.json` for changes to take effect.
5. Menu item order in JSON = order around the pie (clockwise from top).

## Script Architecture

Bat files in this repo are **copied** to `C:\!Favorites\Kando Update\` — plain copies, no hard links.
**After editing any bat file, copy it to Favorites:**
```powershell
Copy-Item "C:\OneDrive - Personal\AI_Projects\Kando\<file>.bat" "C:\!Favorites\Kando Update\<file>.bat" -Force
```

| Script | What it does | Stops/restarts Kando? |
|--------|-------------|----------------------|
| `Update-KandoFavorites.bat/.ps1` | Syncs `C:\!Favorites\` → Kando Favorites menu | No |
| `Update-KandoBookmarks.bat/.ps1` | Syncs Zen browser bookmarks → Kando Bookmarks menu | No |
| `Update-KandoStartup.bat/.ps1` | Syncs Windows Startup folder → Kando Startup menu | No |
| `Restart-Kando.bat` | Kills and restarts Kando.exe | **Yes (only this one)** |

All bat files use `pwsh` (PowerShell 7), not `powershell` (PS5.1).

## Auto Icon Theme
- `IconHelper.ps1` generates SVG circle icons — dot-sourced by all PS1 sync scripts
- SVG files written to `%APPDATA%\kando\icon-themes\auto\`
- In `menus.json`, icon field **must include `.svg`** (e.g. `"icon": "MyApp.svg"`) and `"iconTheme": "auto"`
- Emoji backgrounds from `EmojiMap.json` — keys are sanitized item names (`($name -replace '[^\w\-]','_').Trim('_')`)
- **If an icon is missing its emoji:** the EmojiMap already has the entry but the SVG on disk is stale — just re-run the relevant update script to regenerate it
- **If a new menu item has no emoji at all:** add its sanitized key to `EmojiMap.json`, then re-run the update script
- **EmojiMap.json is public** — only add generic, non-identifying keys (tool names, common actions). Never add employer names, internal product names, internal server names, or project-specific identifiers. **When in doubt whether a name is work-specific, ask before adding it.**

## Custom Menu Theme
- `default-large` theme lives in `menu-themes\default-large\` (repo) and `%APPDATA%\kando\menu-themes\default-large\`
- Larger circles: `--child-size: 120px`, `--center-size: 160px`, `--child-distance: 200px`
- **After editing any theme file, copy it to AppData — editing the repo file alone has no effect:**
```powershell
Copy-Item "C:\OneDrive - Personal\AI_Projects\Kando\menu-themes\default-large\theme.css" "$env:APPDATA\kando\menu-themes\default-large\theme.css" -Force
Copy-Item "C:\OneDrive - Personal\AI_Projects\Kando\menu-themes\default-large\theme.json5" "$env:APPDATA\kando\menu-themes\default-large\theme.json5" -Force
```
- Then restart Kando to apply the changes.

## Kando Config Settings (`%APPDATA%\kando\config.json`)
Key settings customized beyond defaults — **can be reset by Kando updates**, run `Apply-KandoConfig.ps1` to restore:

| Setting | Our Value | Default | Why |
|---------|-----------|---------|-----|
| `centerDeadZone` | `120` | `50` | Center circle is 160px (80px radius) — default 50px activates children inside the circle |
| `menuTheme` | `"default-large"` | `"default"` | Custom larger theme |

Run **`Apply-KandoConfig.ps1`** after any Kando update to restore these settings.

## Environment Notes
- `cmd.exe` works in terminal sessions but `.bat` files **cannot be launched from within Kando** ("this app can't run on your PC") — use inline `powershell`/`pwsh` commands in menu items instead
- `taskkill.exe` is blocked by policy — use `Get-Process kando | Stop-Process -Force` via PowerShell
- Symlinks require admin rights — hard links work but were abandoned (fragile); use plain file copies instead
- `node_modules` must be present for `read-bookmarks.js` — run `npm install` if missing
