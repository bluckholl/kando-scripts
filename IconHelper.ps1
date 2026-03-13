# IconHelper.ps1
# Generates SVG initials icons for Kando menu items on the fly.
# Saves icons to %APPDATA%\kando\icon-themes\auto\ (a custom Kando icon theme).
# Dot-source this file from other scripts: . "$PSScriptRoot\IconHelper.ps1"

$script:IconThemeDir = Join-Path $env:APPDATA 'kando\icon-themes\auto'

# Load emoji map (keys = sanitized icon name, value = emoji character)
$script:EmojiMapPath = Join-Path $PSScriptRoot 'EmojiMap.json'
$script:EmojiMap = if (Test-Path $script:EmojiMapPath) {
    $raw = Get-Content $script:EmojiMapPath -Raw -Encoding UTF8 | ConvertFrom-Json -AsHashTable
    $ci = [hashtable]::new([StringComparer]::OrdinalIgnoreCase)
    foreach ($k in $raw.Keys) { $ci[$k] = $raw[$k] }
    $ci
} else { $null }

# Distinct, readable background colors
$script:IconColors = @(
    '#E53935', '#D81B60', '#8E24AA', '#5E35B1',
    '#3949AB', '#1E88E5', '#039BE5', '#00ACC1',
    '#00897B', '#43A047', '#7CB342', '#F4511E',
    '#FB8C00', '#FFB300', '#546E7A', '#6D4C41'
)

function Get-IconWords {
    # Returns hashtable with First and Second word (Second may be empty)
    param([string]$Name)
    $words = @($Name -split '[\s\-_\.\(\)\[\]]+' | Where-Object { $_ -ne '' })
    $first  = if ($words.Count -ge 1) { $words[0] } else { $Name }
    $second = if ($words.Count -ge 2) { $words[1] } else { '' }
    $first  = [string]$first
    $second = [string]$second
    return @{ First = $first.ToUpper(); Second = $second.ToUpper() }
}

function Get-IconFontSize {
    # Scale font to fit text horizontally in the circle (effective width ~88px).
    # twoLine mode uses a tighter cap since vertical space is shared.
    # Min 12px — below this we use textLength in SVG to compress instead of shrinking further.
    param([int]$Length, [bool]$TwoLine = $false)
    $maxSize = if ($TwoLine) { 36 } else { 48 }
    $fit     = if ($TwoLine) { [Math]::Round(78.0 / $Length) } else { [Math]::Round(90.0 / $Length) }
    return [Math]::Max(12, [Math]::Min($maxSize, $fit))
}

function Get-NameColor {
    param([string]$Name)
    $hash = 0
    foreach ($char in $Name.ToCharArray()) {
        $hash = ($hash * 31 + [int][char]$char) -band 0x7FFFFFFF
    }
    return $script:IconColors[$hash % $script:IconColors.Count]
}

function Get-TextIcon {
    param([string]$Name)

    # Sanitize name into a safe filename
    $safeName = ($Name -replace '[^\w\-]', '_').Trim('_')

    if (-not (Test-Path $script:IconThemeDir)) {
        New-Item -ItemType Directory -Path $script:IconThemeDir -Force | Out-Null
    }

    $words     = Get-IconWords -Name $Name
    $color     = Get-NameColor -Name $Name

    # Emoji background (semi-transparent, behind text)
    $emoji = if ($script:EmojiMap -and $script:EmojiMap.ContainsKey($safeName)) {
        $script:EmojiMap[$safeName]
    } else { '' }
    $emojiLayer = if ($emoji) {
        "  <text x=""50"" y=""54"" text-anchor=""middle"" dominant-baseline=""central"" font-size=""62"" opacity=""0.75"">$emoji</text>"
    } else { '' }

    # textLength forces SVG to compress/stretch glyphs to fit — used when word is long
    function TextLengthAttr([int]$fontSize, [int]$length, [int]$maxWidth) {
        $naturalWidth = $fontSize * $length * 0.62
        if ($naturalWidth -gt $maxWidth) { return " textLength=""$maxWidth"" lengthAdjust=""spacingAndGlyphs""" }
        return ''
    }

    if ($words.Second -ne '') {
        $fontSize1 = Get-IconFontSize -Length $words.First.Length  -TwoLine $true
        $fontSize2 = Get-IconFontSize -Length $words.Second.Length -TwoLine $true
        $fontSize2 = [Math]::Max(12, [Math]::Min([Math]::Round($fontSize1 * 0.85), $fontSize2))
        $tl1 = TextLengthAttr $fontSize1 $words.First.Length  88
        $tl2 = TextLengthAttr $fontSize2 $words.Second.Length 88
        $svg = @"
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100">
  <circle cx="50" cy="50" r="48" fill="$color"/>
$emojiLayer
  <text x="50" y="38" text-anchor="middle" dominant-baseline="central"
        font-family="Arial, sans-serif" font-size="$fontSize1" font-weight="bold" fill="white"$tl1>$($words.First)</text>
  <text x="50" y="64" text-anchor="middle" dominant-baseline="central"
        font-family="Arial, sans-serif" font-size="$fontSize2" font-weight="bold" fill="rgba(255,255,255,0.85)"$tl2>$($words.Second)</text>
</svg>
"@
    } else {
        $singleSize = Get-IconFontSize -Length $words.First.Length -TwoLine $false
        $tl = TextLengthAttr $singleSize $words.First.Length 88
        $svg = @"
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100">
  <circle cx="50" cy="50" r="48" fill="$color"/>
$emojiLayer
  <text x="50" y="50" text-anchor="middle" dominant-baseline="central"
        font-family="Arial, sans-serif" font-size="$singleSize" font-weight="bold" fill="white"$tl>$($words.First)</text>
</svg>
"@
    }

    [System.IO.File]::WriteAllText(
        (Join-Path $script:IconThemeDir "$safeName.svg"),
        $svg,
        [System.Text.UTF8Encoding]::new($false)
    )

    return [ordered]@{
        icon      = "$safeName.svg"
        iconTheme = 'auto'
    }
}
