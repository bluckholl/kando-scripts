# Apply-KandoIcons.ps1
# Ensures every menu item has an auto-theme SVG icon with an emoji background.
#
# Rules:
#   - iconTheme == "emoji"  → skip (root menu custom emoji icons, keep as-is)
#   - iconTheme == "auto"   → regenerate SVG (may be stale if emoji was added later)
#   - everything else       → replace with auto icon (material-symbols, missing, empty)

param(
    [string]$MenusJsonPath = "$env:APPDATA\kando\menus.json"
)

. "$PSScriptRoot\IconHelper.ps1"

function Apply-Icons {
    param($Node)

    $theme = $Node.iconTheme

    if ($theme -eq 'emoji') {
        # Root menu items with deliberate custom emoji — leave untouched
    }
    elseif ($theme -eq 'auto') {
        # Already auto but SVG may be stale — regenerate to pick up emoji background
        $iconInfo = Get-TextIcon -Name $Node.name
        $Node | Add-Member -Force -NotePropertyName 'icon'      -NotePropertyValue $iconInfo.icon
        $Node | Add-Member -Force -NotePropertyName 'iconTheme' -NotePropertyValue $iconInfo.iconTheme
        Write-Host "  [refreshed] $($Node.name)"
    }
    else {
        # material-symbols-rounded, missing, empty — replace with auto icon
        $iconInfo = Get-TextIcon -Name $Node.name
        $Node | Add-Member -Force -NotePropertyName 'icon'      -NotePropertyValue $iconInfo.icon
        $Node | Add-Member -Force -NotePropertyName 'iconTheme' -NotePropertyValue $iconInfo.iconTheme
        $label = if ($theme) { $theme } else { '(none)' }
        Write-Host "  [replaced $label] $($Node.name)"
    }

    if ($Node.children) {
        foreach ($child in $Node.children) {
            Apply-Icons -Node $child
        }
    }
}

function Format-Json {
    param([string]$Json)
    $indent = 0
    $lines = $Json -split "`n" | ForEach-Object {
        $line = $_.TrimEnd()
        if ($line -match '^\s*[\]\}]') { $indent = [Math]::Max(0, $indent - 1) }
        $formatted = ('  ' * $indent) + $line.TrimStart()
        if ($line -match '[\[\{]\s*$') { $indent++ }
        $formatted
    }
    return ($lines -join "`n")
}

# --- Main ---

if (-not (Test-Path $MenusJsonPath)) {
    Write-Error "menus.json not found at: $MenusJsonPath"
    exit 1
}

$json  = Get-Content -LiteralPath $MenusJsonPath -Raw -Encoding UTF8
$menus = $json | ConvertFrom-Json

foreach ($menu in $menus.menus) {
    Write-Host "Menu: $($menu.root.name)"
    Apply-Icons -Node $menu.root
}

$output = $menus | ConvertTo-Json -Depth 20
$output = Format-Json -Json $output
[System.IO.File]::WriteAllText($MenusJsonPath, $output, [System.Text.UTF8Encoding]::new($false))

Write-Host ""
Write-Host "Done. Reload Kando to see the changes."
