$mapPath = "C:\OneDrive - Personal\AI_Projects\Kando\EmojiMap.json"
$map = Get-Content $mapPath | ConvertFrom-Json

# New entries to add (generic/public names only — no employer/internal product names)
$newEntries = [ordered]@{
    "git_DB_-_Repos"                                  = "🗄️"
    "git_Deployment"                                  = "🚀"
    "git_IT_DR_DB_Scripts"                            = "🗄️"
    "git_Jenkins__pipelines"                          = "⚙️"
    "git_RedGate_Compares_Repos"                      = "🔍"
    "Kando_-_Do_things_with_utmost_efficiency"        = "🥧"
    "kando-menu_kando_____Do_things_with_utmost_efficiency" = "🥧"
    "Kando_GIT"                                       = "🌿"
    "ProcessList"                                     = "📋"
    "ProcessList_grouping_analysis"                   = "📊"
    "Releases___kando-menu_kando"                     = "🏷️"
    "Report_Diff"                                     = "📊"
    "Reports_production"                              = "📊"
    "Results"                                         = "📊"
    "ssms_gdpr"                                       = "🔒"
    "Summary_-_Overview"                              = "📊"
    "Version_sprint_release_deployment_calendar"      = "📅"
    "Versions"                                        = "🏷️"
}

# Convert existing map to hashtable
$merged = [ordered]@{}
$map.PSObject.Properties | ForEach-Object { $merged[$_.Name] = $_.Value }

# Add only missing keys
$added = @()
foreach ($key in $newEntries.Keys) {
    if (-not $merged.Contains($key)) {
        $merged[$key] = $newEntries[$key]
        $added += $key
    }
}

Write-Host "Added $($added.Count) new entries:"
$added | ForEach-Object { Write-Host "  + $_  ->  $($newEntries[$_])" }

# Sort alphabetically (case-insensitive)
$sorted = [ordered]@{}
$merged.Keys | Sort-Object { $_.ToLower() } | ForEach-Object { $sorted[$_] = $merged[$_] }

# Render with aligned colons
$maxLen = ($sorted.Keys | Measure-Object -Maximum -Property Length).Maximum
$lines = @("{")
$keys = @($sorted.Keys)
for ($i = 0; $i -lt $keys.Count; $i++) {
    $k = $keys[$i]
    $v = $sorted[$k]
    $quoted = "`"$k`""
    $pad = " " * ($maxLen - $k.Length + 2)
    $comma = if ($i -lt $keys.Count - 1) { "," } else { "" }
    $lines += "  " + $quoted + $pad + ": `"" + $v + "`"" + $comma
}
$lines += "}"
$lines += ""

[System.IO.File]::WriteAllText($mapPath, ($lines -join "`n"), [System.Text.Encoding]::UTF8)
Write-Host "EmojiMap.json updated and sorted."
