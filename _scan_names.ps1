$menus = Get-Content "$env:APPDATA\kando\menus.json" | ConvertFrom-Json
function Get-AllNames {
    param($node)
    if ($node.name) { $node.name }
    if ($node.children) { $node.children | ForEach-Object { Get-AllNames $_ } }
}
$allNames = $menus.menus | ForEach-Object { Get-AllNames $_.root } | Sort-Object -Unique
foreach ($n in $allNames) {
    $s = ($n -replace '[^\w\-]', '_').Trim('_')
    Write-Output "${n}`t${s}"
}
