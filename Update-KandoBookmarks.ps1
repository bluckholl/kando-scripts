# Update-KandoBookmarks.ps1
# Reads Zen browser bookmark folders and creates/updates a "Bookmarks" menu in Kando menus.json
# Edit the $BookmarkPaths array below to choose which bookmark folders to include.

param(
    [string]$MenusJsonPath = "$env:APPDATA\kando\menus.json"
)

# --- CONFIGURE BOOKMARK PATHS HERE ---
# Each entry is a path from the bookmark root. Use backslash as separator.
# Root containers: menu, toolbar, unfiled, mobile
# Example: "toolbar\Work\DevOps" creates Work > DevOps > links
$BookmarkPaths = @(
    #'toolbar\Frequent',
    'toolbar\Work\Kando',
    'toolbar\Work\Versions',
    'toolbar\Work\Deployment Pipelines',
    'toolbar\Work\Jenkins',
    'toolbar\Work\Reports',
    'toolbar\Work\GIT',
    'toolbar\Work\ProcessList'
    )

# Folders to skip as menu wrappers — their children are promoted to the parent level
$IgnoreFolders = @('Work')

. "$PSScriptRoot\IconHelper.ps1"

# --- Helper Functions ---

function Convert-BookmarkToKando {
    param($Node)
    if ($Node.type -eq 'submenu') {
        $childList = [System.Collections.ArrayList]::new()
        foreach ($child in $Node.children) {
            [void]$childList.Add((Convert-BookmarkToKando -Node $child))
        }
        $iconInfo = Get-TextIcon -Name $Node.name
        return [ordered]@{
            type      = 'submenu'
            name      = $Node.name
            icon      = $iconInfo.icon
            iconTheme = $iconInfo.iconTheme
            data      = @{}
            children  = @($childList)
        }
    }
    elseif ($Node.type -eq 'uri') {
        $iconInfo = Get-TextIcon -Name $Node.name
        return [ordered]@{
            type      = 'uri'
            name      = $Node.name
            icon      = $iconInfo.icon
            iconTheme = $iconInfo.iconTheme
            data      = [ordered]@{
                uri = $Node.uri
            }
        }
    }
}

function Merge-BookmarkTrees {
    # Merge multiple trees that may share top-level folder names
    # e.g. two paths under Work -> single Work submenu with both children
    param([System.Collections.ArrayList]$Trees)

    $merged = [ordered]@{}
    foreach ($tree in $Trees) {
        if ($tree.type -eq 'submenu') {
            $name = $tree.name
            if ($merged.Contains($name)) {
                # Merge children into existing entry
                foreach ($child in $tree.children) {
                    $existing = [System.Collections.ArrayList]@($merged[$name].children)
                    [void]$existing.Add($child)
                    $merged[$name].children = @($existing)
                }
            } else {
                $merged[$name] = $tree
            }
        } else {
            $merged["__link_$($tree.name)"] = $tree
        }
    }
    $result = [System.Collections.ArrayList]::new()
    foreach ($v in $merged.Values) { [void]$result.Add($v) }
    return ,$result
}

function Format-Json {
    param([string]$Json)
    $indent = 0
    $lines = $Json -split "`n" | ForEach-Object {
        $line = $_.TrimEnd()
        if ($line -match '^\s*[\]\}]') {
            $indent = [Math]::Max(0, $indent - 1)
        }
        $formatted = ('  ' * $indent) + $line.TrimStart()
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

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$nodeHelper = Join-Path $scriptDir 'read-bookmarks.js'

if (-not (Test-Path $nodeHelper)) {
    Write-Error "read-bookmarks.js not found at: $nodeHelper"
    exit 1
}

# Call Node.js helper to extract bookmark subtrees
$nodeArgs = @($nodeHelper) + $BookmarkPaths
$rawJson = & node $nodeArgs 2>&1
$stderr = $rawJson | Where-Object { $_ -is [System.Management.Automation.ErrorRecord] }
$stdout = ($rawJson | Where-Object { $_ -isnot [System.Management.Automation.ErrorRecord] }) -join "`n"

if ($stderr) {
    foreach ($err in $stderr) { Write-Host "  $err" -ForegroundColor Yellow }
}

if (-not $stdout -or $stdout.Trim() -eq '[]') {
    Write-Error "No bookmarks extracted. Check your BookmarkPaths configuration."
    exit 1
}

$bookmarkTrees = $stdout | ConvertFrom-Json

# Convert to kando format and merge trees sharing the same parent folder
$kandoItems = [System.Collections.ArrayList]::new()
foreach ($tree in $bookmarkTrees) {
    $converted = Convert-BookmarkToKando -Node $tree
    # If folder is in $IgnoreFolders, skip it and promote its children directly
    if ($converted.type -eq 'submenu' -and $IgnoreFolders -contains $converted.name) {
        foreach ($child in $converted.children) { [void]$kandoItems.Add($child) }
    } else {
        [void]$kandoItems.Add($converted)
    }
}

$mergedChildren = Merge-BookmarkTrees -Trees $kandoItems

# Read existing menus.json
$json = Get-Content -LiteralPath $MenusJsonPath -Raw -Encoding UTF8
$menus = $json | ConvertFrom-Json

# Find or create the Bookmarks menu
$bkmkIndex = -1
for ($i = 0; $i -lt $menus.menus.Count; $i++) {
    if ($menus.menus[$i].root.name -eq 'Bookmarks') {
        $bkmkIndex = $i
        break
    }
}

if ($bkmkIndex -ge 0) {
    # Update existing Bookmarks menu children
    $menus.menus[$bkmkIndex].root.children = @($mergedChildren)
} else {
    # Create new Bookmarks menu entry
    $newMenu = [ordered]@{
        root = [ordered]@{
            type      = 'submenu'
            name      = 'Bookmarks'
            icon      = 'bookmark'
            iconTheme = 'material-symbols-rounded'
            children  = @($mergedChildren)
        }
        shortcut   = ''
        shortcutID = ''
        centered   = $false
        anchored   = $false
        hoverMode  = $false
        tags       = @()
    }
    # Add as new menu (sibling of Favorites)
    $menusList = [System.Collections.ArrayList]@($menus.menus)
    [void]$menusList.Add($newMenu)
    $menus.menus = @($menusList)
}

# Write back with clean formatting
$output = $menus | ConvertTo-Json -Depth 30
$output = Format-Json -Json $output
[System.IO.File]::WriteAllText($MenusJsonPath, $output, [System.Text.UTF8Encoding]::new($false))

$totalLinks = 0
function Count-Links($items) {
    foreach ($item in $items) {
        if ($item.type -eq 'uri') { $script:totalLinks++ }
        elseif ($item.children) { Count-Links $item.children }
    }
}
Count-Links @($mergedChildren)
Write-Host "Updated Bookmarks menu: $($mergedChildren.Count) top-level items, $totalLinks total links"
