Scan all item names across all menus in `%APPDATA%\kando\menus.json` (recursively through all submenus and children), collect every unique item name, sanitize each one the same way IconHelper.ps1 does (`($Name -replace '[^\w\-]', '_').Trim('_')`), then update `C:\OneDrive - Personal\AI_Projects\Kando\EmojiMap.json` by adding any sanitized names that are not already present as keys, with an appropriate emoji for each based on the item's meaning. Do not remove or change existing entries. Keep the file sorted alphabetically.

Then run `Apply-KandoIcons.ps1` to fill in missing icons in menus.json:
```
pwsh -File "C:\OneDrive - Personal\AI_Projects\Kando\Apply-KandoIcons.ps1"
```

Copy the updated menus.json back to the repo:
```
Copy-Item "$env:APPDATA\kando\menus.json" "C:\OneDrive - Personal\AI_Projects\Kando\menus.json" -Force
```

Commit everything to git with a descriptive message.
