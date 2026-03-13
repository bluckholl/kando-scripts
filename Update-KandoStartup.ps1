# Update-KandoStartup.ps1
# Syncs the Kando "Startup" menu with .lnk, .url, and .exe files from the Windows Startup folder

param(
    [string]$StartupPath = "$env:APPDATA\Microsoft\Windows\Start Menu\Programs\Startup",
    [string]$MenusJsonPath = "$env:APPDATA\kando\menus.json"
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
    param([string]$FileName)
    $name = [System.IO.Path]::GetFileNameWithoutExtension($FileName)
    $name = $name -replace '\s*-\s*Shortcut$', ''
    return $name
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

if (-not (Test-Path $StartupPath)) {
    Write-Error "Startup folder not found at: $StartupPath"
    exit 1
}

$children = [System.Collections.ArrayList]::new()

$items = Get-ChildItem -LiteralPath $StartupPath | Sort-Object Name

foreach ($item in $items) {
    if ($item.Extension -eq '.url') {
        $url = Get-UrlFromFile -FilePath $item.FullName
        if ($url) {
            $name = Get-CleanName -FileName $item.Name
            $iconInfo = Get-TextIcon -Name $name
            [void]$children.Add([ordered]@{
                type      = 'uri'
                name      = $name
                icon      = $iconInfo.icon
                iconTheme = $iconInfo.iconTheme
                data      = [ordered]@{ uri = $url }
            })
        }
    }
    elseif ($item.Extension -eq '.lnk') {
        $target = Get-LnkTarget -FilePath $item.FullName
        if ($target) {
            $name = Get-CleanName -FileName $item.Name
            $iconInfo = Get-TextIcon -Name $name
            [void]$children.Add([ordered]@{
                type      = 'command'
                name      = $name
                icon      = $iconInfo.icon
                iconTheme = $iconInfo.iconTheme
                data      = [ordered]@{ command = "start `"`" `"$target`"" }
            })
        }
    }
    elseif ($item.Extension -eq '.exe') {
        $name = Get-CleanName -FileName $item.Name
        $iconInfo = Get-TextIcon -Name $name
        [void]$children.Add([ordered]@{
            type      = 'command'
            name      = $name
            icon      = $iconInfo.icon
            iconTheme = $iconInfo.iconTheme
            data      = [ordered]@{ command = "start `"`" `"$($item.FullName)`"" }
        })
    }
}

# Read existing menus.json
$json = Get-Content -LiteralPath $MenusJsonPath -Raw -Encoding UTF8
$menus = $json | ConvertFrom-Json

# Find or create the Startup menu
$startupIndex = -1
for ($i = 0; $i -lt $menus.menus.Count; $i++) {
    if ($menus.menus[$i].root.name -eq 'Startup') {
        $startupIndex = $i
        break
    }
}

if ($startupIndex -ge 0) {
    $menus.menus[$startupIndex].root.children = @($children)
} else {
    $newMenu = [ordered]@{
        root = [ordered]@{
            type      = 'submenu'
            name      = 'Startup'
            icon      = 'rocket_launch'
            iconTheme = 'material-symbols-rounded'
            children  = @($children)
        }
        shortcut   = ''
        shortcutID = ''
        centered   = $false
        anchored   = $false
        hoverMode  = $false
        tags       = @()
    }
    $menusList = [System.Collections.ArrayList]@($menus.menus)
    [void]$menusList.Add($newMenu)
    $menus.menus = @($menusList)
}

# Write back with clean formatting
$output = $menus | ConvertTo-Json -Depth 20
$output = Format-Json -Json $output
[System.IO.File]::WriteAllText($MenusJsonPath, $output, [System.Text.UTF8Encoding]::new($false))

Write-Host "Updated Startup menu with $($children.Count) items from '$StartupPath'"
