# dtheme Guide

## Configuration

`dtheme` auto-creates `~/.config/dtheme/config.toml` on first run:

```toml
[theme]
inspiration = "vercel-black"
strength = 1.00
wallpaper_dir = "~/Pictures/Wallpapers"

[strength]
surfaces = 1.00
text = 1.00
accents = 0.65
semantic = 0.65
ansi = 0.45

[templates]
ghostty = { template = "ghostty", target = "~/.config/ghostty/colors" }
```

- `strength` (`0.0`–`1.0`): `0.0` = pure wallpaper color, `1.0` = pure preset color.
- Override individual colors under `[strength]` (e.g., `primary = 0.35`, `background = 1.00`).

## Templates

Place template files in `~/.config/dtheme/templates/` (or use an absolute/`~` path) and register them under `[templates]`.

### Tokens

- Metadata: `inspiration`, `mode`
- Surfaces & text: `background`, `foreground`, `cursor`, `surface`, `on_surface`, `surface_variant`, `on_surface_variant`, `outline`, `outline_variant`
- Accents & semantic: `primary`, `on_primary`, `secondary`, `tertiary`, `error`, `on_error`, `warning`, `on_warning`, `success`, `on_success`
- ANSI: `color0`..`color15`

### Filters

Chain filters with `|`:

| Filter | Example | Output |
| --- | --- | --- |
| `strip` | `{{primary \| strip}}` | `0070f3` |
| `rgb` | `{{primary \| rgb}}` | `0,112,243` |
| `rgba(a)` | `{{surface \| rgba(0.85)}}` | `rgba(10, 10, 10, 0.85)` |
| `lighten(n)` | `{{surface \| lighten(0.1)}}` | `#222222` |
| `darken(n)` | `{{primary \| darken(0.2)}}` | `#005ac2` |
| `blend(k, t)` | `{{surface \| blend(primary, 0.15)}}` | blended hex |

## Custom Presets

Export any built-in preset to `~/.config/dtheme/presets/<name>.toml`, edit its `[dark]`/`[light]` colors, and activate it:

```sh
dtheme preset export nord ~/.config/dtheme/presets/my-nord.toml
dtheme preset set my-nord --match-wallpaper
```

Built-ins: `vercel-black`, `nord`, `catppuccin`, `tokyo-night`, `gruvbox`, `rose-pine`, `dracula`, `kanagawa`, `everforest`, `one-dark`, `solarized`, `monokai`, `ayu`, `oxocarbon`.

## Wallpaper Classification

`dtheme` decodes PNG via `libpng`, JPEG via `libturbojpeg`, WebP via `libwebp`, and BMP via `stbi`, extracts dominant background and hue-binned accents in OKLab in parallel, and caches features in `~/.cache/dtheme/wallpaper-index.json`.

```sh
dtheme classify ~/Pictures/Wallpapers/sample.webp
dtheme classify --all --mode=dark --json
dtheme match-wallpaper gruvbox --mode=dark --apply
```
