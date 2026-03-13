# Update-MainMenuIcons.ps1
# One-time script: generates auto SVG icons for Main Menu items and updates menus.json.

. "$PSScriptRoot\IconHelper.ps1"

$menusPath = "$env:APPDATA\kando\menus.json"
$json = Get-Content $menusPath -Raw -Encoding UTF8 | ConvertFrom-Json

$mainMenu = $json.menus | Where-Object { $_.root.name -eq 'Main Menu' }
if (-not $mainMenu) { Write-Error "Main Menu not found"; exit 1 }

# Items to convert to auto icons: name -> sanitized key used by Get-TextIcon
# "Submenu" is a placeholder name — skip it, keep kando default
$items = @(
    'Bookmarks',
    'Toogle PhraseExpander',
    '  Restart Glaze',
    'Open Settings',
    'Favorites'
)

foreach ($item in $mainMenu.root.children) {
    $trimmed = $item.name.Trim()
    if ($trimmed -eq 'Submenu') { continue }  # skip placeholder

    # Generate SVG and get icon reference
    $iconRef = Get-TextIcon -Name $trimmed
    $item.icon      = $iconRef.icon
    $item.iconTheme = $iconRef.iconTheme
    Write-Host "Updated: '$($item.name)' -> $($iconRef.icon)"

    # Also update children of Submenu if any
    if ($item.PSObject.Properties['children']) {
        foreach ($child in $item.children) {
            $childRef = Get-TextIcon -Name $child.name.Trim()
            $child.icon      = $childRef.icon
            $child.iconTheme = $childRef.iconTheme
            Write-Host "  Updated child: '$($child.name)' -> $($childRef.icon)"
        }
    }
}

# Also update Submenu's children (Startup folder item)
$submenu = $mainMenu.root.children | Where-Object { $_.name.Trim() -eq 'Submenu' }
if ($submenu -and $submenu.children) {
    foreach ($child in $submenu.children) {
        $childRef = Get-TextIcon -Name $child.name.Trim()
        $child.icon      = $childRef.icon
        $child.iconTheme = $childRef.iconTheme
        Write-Host "Updated Submenu child: '$($child.name)' -> $($childRef.icon)"
    }
}

# Write back — preserve UTF8 without BOM
$updated = $json | ConvertTo-Json -Depth 20
[System.IO.File]::WriteAllText($menusPath, $updated, [System.Text.UTF8Encoding]::new($false))
Write-Host "`nDone. Restart Kando to see updated icons."
