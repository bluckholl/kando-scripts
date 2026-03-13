# Apply-KandoConfig.ps1
# Reapplies custom Kando settings that may be reset by Kando updates.
# Run this after any Kando update, then restart Kando.

$configPath = "$env:APPDATA\kando\config.json"

if (-not (Test-Path $configPath)) {
    Write-Error "config.json not found at: $configPath"
    exit 1
}

$config = Get-Content $configPath -Raw -Encoding UTF8 | ConvertFrom-Json

$settings = @{
    menuTheme      = 'default-large'
    centerDeadZone = 120
}

foreach ($key in $settings.Keys) {
    $old = $config.$key
    $config.$key = $settings[$key]
    Write-Host "$key`: $old -> $($settings[$key])"
}

[System.IO.File]::WriteAllText($configPath, ($config | ConvertTo-Json -Depth 5), [System.Text.UTF8Encoding]::new($false))
Write-Host "`nDone. Restart Kando to apply."
