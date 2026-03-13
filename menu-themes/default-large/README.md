# Custom menu theme: `default-large`

Kando ships with a `default` theme where menu nodes are relatively small. This theme makes the pie menu noticeably bigger and easier to hit — especially useful with custom SVG icons that need room to be legible.

## What changed vs the built-in default

| Property | Default | Default Large | Effect |
|---|---|---|---|
| `--child-size` | 70 px | **120 px** | Child node circles are larger |
| `--center-size` | 100 px | **160 px** | Center circle is larger |
| `--child-distance` | 150 px | **200 px** | Nodes spread out further so the bigger circles don't overlap |
| `maxMenuRadius` (theme.json5) | ~200 | **290** | Tells Kando the menu needs more screen space before it repositions |

`theme.css` and `theme.json5` are both required. `theme.json5` declares metadata and color variables; `theme.css` handles all sizing, positioning, hover animations, connectors, and selection wedges.

## Why copying the theme files alone isn't enough

The theme controls visuals, but Kando's **`config.json`** (`%APPDATA%\kando\config.json`) has a separate `centerDeadZone` setting that controls interaction — and it must be updated to match the new size.

`centerDeadZone` is the radius (in pixels) around the menu center within which mouse movement is ignored. The default is **50 px**, sized for the default 100 px center circle (50 px radius). With `--center-size: 160px` the center circle has an **80 px radius** — the default 50 px dead zone falls well inside the circle, so hovering anywhere in the outer half of the center circle immediately activates a child item. This makes the menu feel broken.

Setting `centerDeadZone` to **120** gives a comfortable margin beyond the 80 px visual edge and restores expected behaviour.

**`Apply-KandoConfig.ps1`** writes both required config changes (`menuTheme` and `centerDeadZone`) and is safe to re-run after any Kando update that resets them.

### Fix within theme.css: selection wedge mask

Scaling up the center circle also exposed a visual issue in `theme.css`. The selection wedge highlight (the coloured segment that appears between child nodes on hover) used a solid-disc mask sized to the old center circle:

```css
/* original — solid disc from center to 160px */
mask: radial-gradient(circle at ..., black 160px, transparent 50%);
```

This caused the highlight to bleed over the larger center circle on hover. The fix is a **donut/ring** mask — transparent inside the center radius, opaque in the band between center and outer edge:

```css
/* fixed — ring: transparent core (80px) → opaque band → transparent edge */
mask: radial-gradient(circle at ..., transparent 80px, black 85px, transparent 50%);
```

The 80 px inner cutout matches the center circle radius.

## Deploying the theme

The theme files must be copied into Kando's AppData folder — editing the repo files alone has no effect:

```powershell
$dest = "$env:APPDATA\kando\menu-themes\default-large"
New-Item -ItemType Directory -Force -Path $dest | Out-Null
Copy-Item "menu-themes\default-large\theme.css"   $dest -Force
Copy-Item "menu-themes\default-large\theme.json5" $dest -Force
```

Then restart Kando and select **Default Large** in Kando's settings (or run `Apply-KandoConfig.ps1` — see below).

## Config changes required

Two settings in `%APPDATA%\kando\config.json` must be adjusted to match the larger theme. **Kando updates can reset these**, so `Apply-KandoConfig.ps1` re-applies them automatically:

| Setting | Our value | Kando default | Why |
|---|---|---|---|
| `menuTheme` | `"default-large"` | `"default"` | Activates the custom theme |
| `centerDeadZone` | `120` | `50` | The center circle is 160 px (80 px radius). The default 50 px dead zone activates child items while the cursor is still over the center circle — 120 px matches the visual boundary with a comfortable margin |

```powershell
# Restore both settings and print a diff of what changed
pwsh -File Apply-KandoConfig.ps1
```

Restart Kando after running this script.
