# Kando Update Scripts

Two PowerShell scripts keep Kando menus in sync with external sources. Both live in:
```
C:\OneDrive - Personal\AI_Projects\Kando\
```

They are triggered by .bat launchers in:
```
C:\!Favorites\Kando Update\
```

---

## Update-KandoFavorites.ps1

**Purpose:** Syncs the **Favorites** menu in `menus.json` from files and folders in `C:\!Favorites`.

**Launcher:** `Update-KandoFavorites.bat` (uses `powershell`)

### How it works

- Recursively scans `C:\!Favorites` (configurable via `-FavoritesPath`).
- Folders become **submenus** (only if they contain relevant content).
- Files are converted based on extension:
  | Extension | Kando type | Notes |
  |-----------|-----------|-------|
  | `.url`    | `uri`     | Reads `URL=` line from file |
  | `.lnk`   | `command` | Resolves shortcut target + arguments via WScript.Shell |
  | `.bat` / `.cmd` | `command` | Runs the script via `start "" "path"` |
- Sorts items: **folders first**, then files, both alphabetically.
- Strips ` - Shortcut` suffix from display names.
- Finds the menu whose `root.name` is `"Favorites"` and replaces its children entirely.

### Parameters

| Parameter | Default |
|-----------|---------|
| `-FavoritesPath` | `C:\!Favorites` |
| `-MenusJsonPath` | `%APPDATA%\kando\menus.json` |

### Usage

```bat
powershell -File "C:\OneDrive - Personal\AI_Projects\Kando\Update-KandoFavorites.ps1"
# or with overrides:
powershell -File "..." -FavoritesPath "D:\MyFav" -MenusJsonPath "C:\custom\menus.json"
```

---

## Update-KandoBookmarks.ps1

**Purpose:** Syncs the **Bookmarks** menu in `menus.json` from selected Zen browser bookmark folders.

**Launcher:** `Update-KandoBookmarks.bat` (uses `pwsh` — PowerShell 7+)

### How it works

- Calls a Node.js helper script (`read-bookmarks.js`, same folder) to extract bookmark subtrees from Zen's SQLite/JSON profile.
- The folders to include are configured via `$BookmarkPaths` at the top of the script (path from bookmark root using `\` as separator).
- Converts bookmark folders → `submenu` items, bookmark links → `uri` items.
- **Merges** trees that share the same top-level folder name (e.g. multiple `Work\*` paths become one `Work` submenu).
- Finds the menu whose `root.name` is `"Bookmarks"` and replaces its children. If no Bookmarks menu exists yet, creates one with shortcut fields left empty.

### Configuring which folders to include

Edit `$BookmarkPaths` near the top of `Update-KandoBookmarks.ps1`:

```powershell
$BookmarkPaths = @(
    'toolbar\Frequent',
    'toolbar\Work\Versions',
    'toolbar\Work\Deployment Pipelines',
    ...
)
```

Root containers: `menu`, `toolbar`, `unfiled`, `mobile`.

### Parameters

| Parameter | Default |
|-----------|---------|
| `-MenusJsonPath` | `%APPDATA%\kando\menus.json` |

### Dependencies

- **Node.js** must be on PATH.
- **`read-bookmarks.js`** must be in the same directory as the .ps1 file.

### Usage

```bat
pwsh -File "C:\OneDrive - Personal\AI_Projects\Kando\Update-KandoBookmarks.ps1"
```

---

## After running either script

Kando must be restarted or reloaded for changes to take effect (right-click tray icon → Reload).
