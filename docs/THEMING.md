# dtheme Theming Guide

This guide documents how **dtheme (`2.0.0-v`, written in V)** generates inspiration-driven adaptive color palettes, classifies wallpapers into theme families using **OKLab** perceptual color math, and synchronizes live themes across **Quickshell**, **Hyprland**, **Ghostty**, **Firefox**, **GTK 3/4**, **Qt 5/6**, **Spotifast**, **Zapfast**, **Hyprlock**, and **SDDM**.

For CLI commands, installation, and repository layout, see [README.md](../README.md).

---

## 1. Design System: Inspiration Presets + OKLab Wallpaper Adaptation

The color engine (`src/color.v`, `src/image_extract.v`, `src/image_classify.v`, `src/templates.v`) combines **14 curated built-in theme presets** with **OKLab perceptual wallpaper extraction and blending**.

### 1.1 Built-in Inspiration Presets (14)

Every preset ships with both **dark** and **light** palettes (`background`, `foreground`, `surface`, `on_surface`, `surface_variant`, `on_surface_variant`, `outline`, `outline_variant`, `primary`, `secondary`, `tertiary`, `error`, `warning`, `success`), with `on_*` contrast pairs and ANSI `color0`–`color15` derived automatically:

| Preset | Character |
| --- | --- |
| `vercel-black` *(default)* | Pure pitch-black `#050505` / `#0a0a0a` / `#141414` dark and `#fafafa` / `#ffffff` light surfaces |
| `nord` | Arctic north-bluish Polar Night, Snow Storm, Frost & Aurora |
| `catppuccin` | Soothing pastel Catppuccin Mocha (dark) and Latte (light) |
| `tokyo-night` | Deep indigo neon Tokyo Night (dark) and Tokyo Day (light) |
| `gruvbox` | Warm retro groove Gruvbox Dark & Light |
| `rose-pine` | Natural pine & Soho vibes — Main (dark) and Dawn (light) |
| `dracula` | High-contrast Dracula (dark) and Alucard (light) |
| `kanagawa` | Hokusai Great Wave inspired Wave (dark) and Lotus (light) |
| `everforest` | Comfortable forest-green medium-contrast Dark & Light |
| `one-dark` | Atom One Dark & One Light developer palette |
| `solarized` | Precision CIELAB Solarized Dark & Light |
| `monokai` | Classic Monokai Pro charcoal & neon accents |
| `ayu` | Clean warm-gold Ayu Mirage/Dark & Ayu Light |
| `oxocarbon` | IBM Carbon deep obsidian with magenta & cyan pops |

Custom presets live in `~/.config/theme/presets/<name>.toml` (scaffold one with `dtheme preset export <name>`).

---

### 1.2 Wallpaper Feature Extraction (`src/image_extract.v`)

1. **Fast Native Decoding**: PNG, JPEG, and BMP images load directly via V's built-in `stbi` module and stride-sample up to `~48×48` pixels; `.webp` (or any fallback format) decodes via `magick <path> -thumbnail 64x64! -depth 8 rgb:-`.
2. **OKLab Conversion**: Every sampled sRGB pixel converts through gamma-linear sRGB into **OKLab `(L, a, b)`** (`src/color.v`).
3. **Dominant Background Estimation**: A 10-bucket lightness histogram identifies the dominant lightness band; pixels within `±1` bucket are weighted by `1 / (1 + 6 * chroma)` so muted backdrop regions dominate over bright focal highlights.
4. **Hue-Binned Accent Extraction**: Chromatic pixels (`chroma > 0.035`, `0.12 < L < 0.94`) accumulate into **18 OKLab hue bins** weighted by `chroma^1.35`. Up to 4 distinct accents are selected, enforcing a minimum OKLab Euclidean distance of `0.085` between chosen accents.
5. **Persistent Feature Index**: Batch operations cache extracted `WallpaperFeatures` (`mtime`, `size`, `avg_l`, `avg_chroma`, `bg_hex`, `accents`) in `~/.cache/dtheme/wallpaper-index.json`, skipping unchanged files on subsequent runs.

---

### 1.3 Wallpaper-to-Theme Classification & Matching (`src/image_classify.v`)

`dtheme classify` and `dtheme match-wallpaper` score any `(wallpaper, preset, mode)` tuple by perceptual distance in OKLab:

1. **Background Distance (`d_bg`, weight `0.48`)**: Minimum OKLab distance from the wallpaper's dominant background (`bg_hex`) to the preset's `background` or `surface_variant`.
2. **Accent Distance (`d_acc`, weight `0.52`)**: Average best-match OKLab distance across the preset's `primary`, `secondary`, and `tertiary` against the wallpaper's extracted accents.
3. **Mode Luminance Penalty (`mode_pen`)**: Penalizes bright wallpapers (`avg_l > 0.62`) in `dark` mode and dark wallpapers (`avg_l < 0.42`) in `light` mode (`0.9 × excess`).
4. **Style Bias (`style_adj`)**:
   - `vercel-black` favors monochrome/low-chroma wallpapers (`avg_chroma < 0.035`) and penalizes heavily saturated scenes.
   - Warm families (`gruvbox`, `ayu`) receive a slight bonus for warm positive OKLab `b` accents; cool families (`nord`, `tokyo-night`) receive a slight bonus for cool negative `b` accents.
5. **Final Score**:
   `dist = max(0, 0.48*d_bg + 0.52*d_acc + mode_pen + style_adj)`
   `score = clamp01(exp(-dist * 3.1)) * 100.0` (0–100%).

When running `dtheme preset set <NAME> --match-wallpaper`, `dtheme` scores every image in `wallpaper_dir` (default `~/Pictures/Wallpapers`), switches `awww` to the highest-scoring wallpaper, and renders all templates in one step.

---

### 1.4 Per-Color Inspiration Strength (`0.00` – `1.00`)

Every role blends perceptually in **OKLab** (`blend_oklab`) between its **wallpaper-derived value (`0.00`)** and the **inspiration preset value (`1.00`)**:

| Group | Keys | Default Strength | Notes |
| --- | --- | --- | --- |
| `surfaces` | `background`, `surface`, `surface_variant`, `outline`, `outline_variant` | `1.00` | Wallpaper backgrounds are tone-mapped into dark (`L*0.25 + 0.08`) or light (`0.95 + L*0.03`) neutral ranges before blending. |
| `text` | `foreground`, `on_surface`, `on_surface_variant` | `1.00` | High-contrast neutral inks. |
| `accents` | `primary`, `secondary`, `tertiary`, `cursor` | `0.55` (`0.65` from `init`) | Post-blend contrast is enforced by `ensure_accent_contrast()` (`>= 3.2:1` against `surface`, iterating up to `3.6:1` in OKLab lightness). Note: `preset set` lifts `accents` to `0.75` if currently `< 0.55` so switching presets stays clearly recognizable. |
| `semantic` | `error`, `warning`, `success` | `0.65` | Contrast-checked against `surface`. |
| `ansi` | `color0`–`color15` | `0.45` | Derived from blended surfaces, accents, and semantic roles (`color9`–`color14` bright variants lightened in dark mode / darkened in light mode). |

Resolution precedence (`src/config.v`):
1. Explicit per-color key in `[strength]` (e.g. `primary = 0.35`)
2. Group default in `[strength]` (`surfaces`, `text`, `accents`, `semantic`, `ansi`)
3. Global fallback `strength` in `[theme]`

Automatic `on_*` tokens (`on_primary`, `on_error`, `on_warning`, `on_success`) are picked by `best_on_color()` comparing WCAG contrast ratio against `#fafafa` vs `#0c0c0e`.

---

## 2. Template Engine Reference (`src/templates.v`)

Templates live in `~/.config/theme/templates/` and are registered under `[templates]` in `~/.config/theme/config.toml`:

```toml
[templates]
my_app = { template = "my-app.conf", target = "~/.config/my-app/colors.conf" }
```

Paths starting with `~/` expand to `$HOME/`. Every rendered file is written atomically via `<target>.tmp.<pid>` + rename.

### 2.1 Available Variables (`{{name}}`)

| Group | Variables |
| --- | --- |
| **Metadata** | `inspiration`, `mode` (`"dark"` or `"light"`) |
| **Surfaces & Text** | `background`, `foreground`, `cursor`, `surface`, `on_surface`, `surface_variant`, `on_surface_variant`, `outline`, `outline_variant` |
| **Accents** | `primary`, `on_primary`, `secondary`, `tertiary` |
| **Semantic** | `error`, `on_error`, `warning`, `on_warning`, `success`, `on_success` |
| **ANSI (16)** | `color0` – `color15` |

### 2.2 Template Filters (`{{var | filter}}`)

Filters chain left-to-right with `|`:

| Filter | Example | Output |
| --- | --- | --- |
| `strip` | `{{primary \| strip}}` | Strips leading `#` (`0070f3`) — ideal for Hyprland `0xff...` or Fuzzel `...ff` |
| `rgb` | `{{primary \| rgb}}` | Decimal RGB triplet (`0,112,243`) |
| `rgba(a)` | `{{surface \| rgba(0.85)}}` | CSS `rgba(10, 10, 10, 0.85)` |
| `lighten(t)` | `{{background \| lighten(0.05)}}` | Mixes `t` (`0.0..1.0`) toward `#ffffff` |
| `darken(t)` | `{{primary \| darken(0.20)}}` | Mixes `t` (`0.0..1.0`) toward `#000000` |
| `blend(other, t)` | `{{surface \| blend(primary, 0.12)}}` | Mixes `t` (`0.0..1.0`, default `0.5`) toward another variable or `#hex` |

---

## 3. Registered Applications & Live Reload

Run `dtheme templates` to inspect active entries. After rendering all templates and updating `~/.cache/dtheme/colors.json`, `notify_clients()` dispatches live reloads:

- **Quickshell**: `quickshell ipc call theme reload` + `FileView` watching `~/.config/quickshell/palette.json`
- **Hyprland**: `hyprctl reload` (reloads `~/.config/hypr/conf/colors.lua`)
- **Ghostty**: `pkill -USR2 ghostty` (live terminal color reload)
- **Firefox**: `dtheme-host` watches `~/.config/theme/firefox/theme.json` via `inotify` and pushes to the `dtheme` WebExtension
- **GTK / Desktop Portal**: `gsettings set org.gnome.desktop.interface color-scheme prefer-dark|prefer-light`
- **SDDM**: `dtheme sync-sddm [IMAGE]` copies the active wallpaper into `/var/lib/sddm-quickshell/wallpaper`

---

## 4. How to Add a New Themed App

1. Create `~/.config/theme/templates/my-app.conf`:
   ```ini
   [colors]
   background = {{background}}
   surface = {{surface}}
   foreground = {{foreground}}
   accent = {{primary}}
   accent_raw = {{primary | strip}}
   tint = {{surface | blend(primary, 0.12)}}
   border = {{outline_variant}}
   ```
2. Register it in `~/.config/theme/config.toml` under `[templates]`:
   ```toml
   my_app = { template = "my-app.conf", target = "~/.config/my-app/theme.conf" }
   ```
3. Render and test:
   ```sh
   dtheme apply
   dtheme templates
   ```
4. *(Optional)* If your app needs an explicit reload signal, add it to `notify_clients()` in `src/templates.v` and run `make install`.

---

## 5. Quickshell Integration (`Theme.qml`)

`~/.config/quickshell/Theme.qml` watches `~/.config/quickshell/palette.json` and `~/.config/theme/state/mode`, derives Material 3 Expressive surface/container ladders (including `surfaceContainerLowest`..`Highest`, `primaryContainer`, `on_primary_container`, `secondaryContainer`, `tertiaryContainer`, `errorContainer`), and integrates with `dtheme` for preset switching, wallpaper matching (`--match-wallpaper`), strength tuning, and dark/light/auto switching.
