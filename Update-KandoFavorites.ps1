# Update-KandoFavorites.ps1
# Syncs the Kando "Favorites" menu with files and folders from C:\!Favorites.
# Handles .url, .lnk, .bat/.cmd explicitly; all other file types are opened
# with their default program via `start`. Use $IgnoreExtensions to skip files
# that should not appear in the menu at all.

param(
    [string]$FavoritesPath = 'C:\!Favorites',
    [string]$MenusJsonPath = "$env:APPDATA\kando\menus.json",
    [string[]]$IgnoreExtensions = @('.ini', '.db', '.log', '.tmp', '.bak', '.lnk~', '.cache')
)

$script:WshShell = New-Object -ComObject WScript.Shell

. "$PSScriptRoot\IconHelper.ps1"

function Get-UrlFromFile {
    param([string]$FilePath)
    $content = Get-Content -LiteralPath $FilePath -ErrorAction SilentlyContinue
    foreach ($line in $content) {
        if ($line -match '^URL=(.+)$') {
            return $Matches[1].Trim()
        }
    }
    return $null
}

function Get-LnkTarget {
    param([string]$FilePath)
    $shortcut = $script:WshShell.CreateShortcut($FilePath)
    $target = $shortcut.TargetPath
    $args = $shortcut.Arguments
    if ($args) {
        return "$target $args"
    }
    return $target
}

function Get-CleanName {
    # Strip common suffixes like " - Shortcut" from the filename
    param([string]$FileName)
    $name = [System.IO.Path]::GetFileNameWithoutExtension($FileName)
    $name = $name -replace '\s*-\s*Shortcut$', ''
    return $name
}

function Build-MenuChildren {
    param([string]$FolderPath)

    $children = [System.Collections.ArrayList]::new()

    # Get all items sorted: folders first, then files, both alphabetically
    $items = Get-ChildItem -LiteralPath $FolderPath | Sort-Object @{Expression={-not $_.PSIsContainer}}, Name

    foreach ($item in $items) {
        if ($item.PSIsContainer) {
            # Folder -> submenu (recurse, only include if it has relevant content)
            $subChildren = Build-MenuChildren -FolderPath $item.FullName
            if ($subChildren.Count -gt 0) {
                $iconInfo = Get-TextIcon -Name $item.Name
                $submenu = [ordered]@{
                    type      = 'submenu'
                    name      = $item.Name
                    icon      = $iconInfo.icon
                    iconTheme = $iconInfo.iconTheme
                    data      = @{}
                    children  = @($subChildren)
                }
                [void]$children.Add($submenu)
            }
        }
        elseif ($item.Extension -eq '.url') {
            $url = Get-UrlFromFile -FilePath $item.FullName
            if ($url) {
                $name = Get-CleanName -FileName $item.Name
                $iconInfo = Get-TextIcon -Name $name
                $entry = [ordered]@{
                    type      = 'uri'
                    name      = $name
                    icon      = $iconInfo.icon
                    iconTheme = $iconInfo.iconTheme
                    data      = [ordered]@{
                        uri = $url
                    }
                }
                [void]$children.Add($entry)
            }
        }
        elseif ($item.Extension -eq '.lnk') {
            $target = Get-LnkTarget -FilePath $item.FullName
            if ($target) {
                $name = Get-CleanName -FileName $item.Name
                $iconInfo = Get-TextIcon -Name $name
                $entry = [ordered]@{
                    type      = 'command'
                    name      = $name
                    icon      = $iconInfo.icon
                    iconTheme = $iconInfo.iconTheme
                    data      = [ordered]@{
                        command = "start """" ""$target"""
                    }
                }
                [void]$children.Add($entry)
            }
        }
        elseif ($item.Extension -eq '.bat' -or $item.Extension -eq '.cmd') {
            $name = Get-CleanName -FileName $item.Name
            $iconInfo = Get-TextIcon -Name $name
            $entry = [ordered]@{
                type      = 'command'
                name      = $name
                icon      = $iconInfo.icon
                iconTheme = $iconInfo.iconTheme
                data      = [ordered]@{
                    command = "start """" ""$($item.FullName)"""
                }
            }
            [void]$children.Add($entry)
        }
        elseif ($IgnoreExtensions -notcontains $item.Extension.ToLower()) {
            # Any other file type — open with default program
            $name = Get-CleanName -FileName $item.Name
            $iconInfo = Get-TextIcon -Name $name
            $entry = [ordered]@{
                type      = 'command'
                name      = $name
                icon      = $iconInfo.icon
                iconTheme = $iconInfo.iconTheme
                data      = [ordered]@{
                    command = "start """" ""$($item.FullName)"""
                }
            }
            [void]$children.Add($entry)
        }
    }

    return ,$children
}

function Format-Json {
    # Re-indent ConvertTo-Json output to use 2-space indentation
    param([string]$Json)
    $indent = 0
    $lines = $Json -split "`n" | ForEach-Object {
        $line = $_.TrimEnd()
        # Decrease indent for lines starting with ] or }
        if ($line -match '^\s*[\]\}]') {
            $indent = [Math]::Max(0, $indent - 1)
        }
        $formatted = ('  ' * $indent) + $line.TrimStart()
        # Increase indent for lines ending with [ or {
        if ($line -match '[\[\{]\s*$') {
            $indent++
        }
        $formatted
    }
    return ($lines -join "`n")
}

# --- Main ---

if (-not (Test-Path $MenusJsonPath)) {
    Write-Error "menus.json not found at: $MenusJsonPath"
    exit 1
}

if (-not (Test-Path $FavoritesPath)) {
    Write-Error "Favorites folder not found at: $FavoritesPath"
    exit 1
}

# Read existing menus.json
$json = Get-Content -LiteralPath $MenusJsonPath -Raw -Encoding UTF8
$menus = $json | ConvertFrom-Json

# Find the Favorites menu (the menu whose root.name is "Favorites")
$favIndex = -1
for ($i = 0; $i -lt $menus.menus.Count; $i++) {
    if ($menus.menus[$i].root.name -eq 'Favorites') {
        $favIndex = $i
        break
    }
}

if ($favIndex -eq -1) {
    Write-Error "No menu with root.name 'Favorites' found in menus.json"
    exit 1
}

# Build new children from the filesystem
$newChildren = Build-MenuChildren -FolderPath $FavoritesPath

# Replace the children in the Favorites menu root
$menus.menus[$favIndex].root.children = @($newChildren)

# Write back with clean formatting
$output = $menus | ConvertTo-Json -Depth 20
$output = Format-Json -Json $output
[System.IO.File]::WriteAllText($MenusJsonPath, $output, [System.Text.UTF8Encoding]::new($false))

Write-Host "Updated Favorites menu with $($newChildren.Count) top-level items from '$FavoritesPath'"
