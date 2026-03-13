# kando-scripts

A collection of PowerShell scripts that extend [**Kando**](https://github.com/kando-menu/kando) — the brilliant open-source pie menu launcher for Windows, macOS, and Linux. Kando lets you launch anything with a flick of the mouse, and these scripts keep your menus automatically in sync with your real workflow.

---

## Features

### Sync a folder to a Kando menu
**`Update-KandoFavorites.ps1`** mirrors a directory tree into a Kando submenu hierarchy. Drop `.url`, `.lnk`, or `.bat` shortcuts into a folder (and subfolders), run the script, and your Kando menu reflects the structure instantly — no manual editing of JSON required.

- Subfolders become nested submenus
- `.url` files become URI items (open in default browser)
- `.lnk` shortcuts become command items (launch the target)
- Any other file type is opened with its default program (`start ""`)
- Configurable ignore list to skip files that shouldn't appear in the menu (default: `.ini`, `.db`, `.log`, `.tmp`, `.bak`, `.cache`)
- Runs without stopping or restarting Kando

### Sync Zen browser bookmarks to a Kando menu
**`Update-KandoBookmarks.ps1`** + **`read-bookmarks.js`** reads the [Zen browser](https://zen-browser.app/) (Firefox-based) bookmarks database directly and maps selected bookmark folders into a Kando menu. Your browser bookmarks become one mouse gesture away.

- Reads the SQLite places database — no browser API required
- Configurable: choose which bookmark folders to include
- Runs without stopping or restarting Kando

### Sync the Windows Startup folder to a Kando menu
**`Update-KandoStartup.ps1`** builds a Kando menu from whatever is in your Windows Startup folder (`%APPDATA%\Microsoft\Windows\Start Menu\Programs\Startup`). See everything that launches at boot, and launch any of them on demand.

### Auto-generated SVG icons
**`IconHelper.ps1`** (dot-sourced by all sync scripts) generates circular SVG icons for every menu item on the fly:

- Each icon is a colored circle with a 1–2 word abbreviation of the item name
- Emoji backgrounds from **`EmojiMap.json`** add visual personality
- Icons are written to `%APPDATA%\kando\icon-themes\auto\` as Kando's custom `auto` icon theme
- No external icon packs required

### EmojiMap.json
A curated, alphabetically sorted mapping of common tool and action names to emojis — used by `IconHelper.ps1` to pick emoji backgrounds for icons. Kept generic and public-safe (no employer names or internal identifiers).

### Apply-KandoIcons.ps1
Scans an existing `menus.json` and backfills missing auto icons on all items — useful after Kando updates or manual menu edits.

### Apply-KandoConfig.ps1
Restores custom Kando config settings (e.g. `centerDeadZone`, `menuTheme`) that can be overwritten by Kando updates.

---

## Custom menu theme: `default-large`

A larger variant of Kando's default theme — bigger circles, more spacing, easier to hit. Lives in `menu-themes/default-large/`. Deploying it requires copying theme files to AppData **and** updating `config.json` to match; the theme files alone aren't sufficient.

See **[menu-themes/default-large/README.md](menu-themes/default-large/README.md)** for the full breakdown: what changed, why `centerDeadZone` must be raised, the selection wedge mask fix, and deployment steps.

---

## Requirements

- [Kando](https://github.com/kando-menu/kando) installed
- PowerShell 7 (`pwsh`)
- Node.js (only for `Update-KandoBookmarks.ps1` — run `npm install` once)
- [Zen browser](https://zen-browser.app/) (only for bookmark sync)

---

## Quick start

```powershell
# Sync your Favorites folder to the Kando "Favorites" menu
pwsh -File Update-KandoFavorites.ps1

# Sync Zen browser bookmarks to the Kando "Bookmarks" menu
pwsh -File Update-KandoBookmarks.ps1

# Sync the Windows Startup folder to the Kando "Startup" menu
pwsh -File Update-KandoStartup.ps1
```

Reload Kando after running any sync script to see the changes.

---

## Credits

Built on top of [Kando](https://github.com/kando-menu/kando) by [Simon Schneegans](https://github.com/Schneegans) and contributors. If you haven't tried Kando yet — do yourself a favor.
