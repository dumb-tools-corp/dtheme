# dtheme

**dtheme (`2.0.0-v`)** is a fast, **V-native** adaptive desktop theming engine and **OKLab perceptual wallpaper classifier**. It builds cohesive desktop color palettes from **14 built-in inspiration presets** (or your own custom presets), blends in a configurable personal touch from your active wallpaper, and automatically classifies or matches wallpapers to the closest theme family.

You control the exact **inspiration strength** (`0.00` = 100% active wallpaper, `1.00` = 100% inspiration preset) globally, by color group (`surfaces`, `text`, `accents`, `semantic`, `ansi`), or per individual color (`background`, `surface`, `primary`, `secondary`, `tertiary`, `error`, `color0`..`color15`).

---

## Features

- **Written in V (`2.0.0-v`)**: Clean, modular codebase across 11 small V modules (`<= 281` lines each) compiling into a single native binary via `v -prod`.
- **14 Built-in Inspiration Presets** (each with curated dark and light variants): `vercel-black` *(default)*, `nord`, `catppuccin`, `tokyo-night`, `gruvbox`, `rose-pine`, `dracula`, `kanagawa`, `everforest`, `one-dark`, `solarized`, `monokai`, `ayu`, and `oxocarbon` — plus custom presets in `~/.config/theme/presets/<name>.toml`.
- **OKLab Wallpaper Extraction & Theme Classification**:
  - Decodes PNG, JPEG, and BMP directly via V's built-in `stbi` (with automatic ImageMagick `magick` fallback for WebP).
  - Extracts dominant background tone, luminance, chroma, and up to 4 perceptually distinct hue-binned accents in **OKLab** color space, cached by `(mtime, size)` in `~/.cache/dtheme/wallpaper-index.json`.
  - Classifies any wallpaper or entire wallpaper folder into theme families (`dtheme classify`) and picks/applies the closest wallpaper for any theme preset (`dtheme match-wallpaper`, `dtheme preset set <NAME> --match-wallpaper`).
- **Per-Color Inspiration Strength (`0.0` – `1.0`)**: Blend smoothly in OKLab space with automatic WCAG contrast enforcement (`>= 3.2:1` against `surface`, automatic dark/light `on_*` text).
- **Desktop-Wide Live Sync**: Atomically renders templates (`{{var | filter}}`) and notifies **Quickshell**, **Hyprland**, **Ghostty**, **Firefox** (`dtheme` WebExtension + `dtheme-host`), **GTK/GSettings**, **Qt 5/6**, **Waybar**, **SwayNC**, **Fuzzel**, **Spotifast**, **Zapfast**, **Vicinae**, **Hyprlock**, and **SDDM**.
- **Background Watcher Daemon**: `dtheme watch` polls active `awww` wallpaper, dark/light mode, and `config.toml` changes every 2 seconds.

---

## Building & Installing

Dependencies:
- **V compiler** (`v`, tested with V 0.4+)
- `make`
- `python3` (packaging `dtheme.xpi` and running `dtheme-host`)
- Optional: `imagemagick` (`magick`) for `.webp` wallpaper decoding, `awww` for Wayland wallpaper detection & switching

```sh
make clean install
```

This builds and installs:
- `~/.local/bin/dtheme` — V-native binary (`v -prod`)
- `~/.local/bin/dtheme-host` — Firefox native messaging host
- `~/.config/theme/templates/*` — application color templates
- `~/.config/theme/firefox/dtheme.xpi` & `chrome/userChrome.css` — Firefox live theme extension
- `~/.mozilla/native-messaging-hosts/dtheme.json` & `~/.config/mozilla/native-messaging-hosts/dtheme.json`
- `~/.config/theme/config.toml` — initialized via `dtheme init` if not already present

To verify compilation and module size limits (`<= 281` lines per `.v` file):

```sh
make check
```

To re-render and reload all templates immediately:

```sh
make reload
# or:
dtheme apply
```

---

## Quick Start

```sh
# 1. Generate a default config file (~/.config/theme/config.toml)
dtheme init -p vercel-black

# 2. Browse and switch inspiration presets
dtheme preset list
dtheme preset show gruvbox
dtheme preset set gruvbox

# 3. Switch preset AND automatically apply its closest matching wallpaper
dtheme preset set gruvbox --match-wallpaper
dtheme preset set nord --match-wallpaper --mode dark

# 4. Classify a single wallpaper or your entire wallpaper library
dtheme classify ~/Pictures/Wallpapers/forest.jpg
dtheme classify --all --dir ~/Pictures/Wallpapers
dtheme classify --all --json

# 5. Find (and optionally apply) the best wallpaper for a theme preset
dtheme match-wallpaper tokyo-night
dtheme match-wallpaper catppuccin --mode dark --apply

# 6. Tune inspiration strength (0.0 = wallpaper, 1.0 = preset)
dtheme strength list
dtheme strength set surfaces 1.00
dtheme strength set accents 0.65
dtheme strength set primary 0.35

# 7. Switch dark / light mode or reapply to a specific image
dtheme toggle
dtheme dark
dtheme light
dtheme apply ~/Pictures/Wallpapers/sample.png
```

---

## Configuration (`~/.config/theme/config.toml`)

See [config.example.toml](config.example.toml) for a complete template:

```toml
[theme]
# Built-ins (14):
#   vercel-black, nord, catppuccin, tokyo-night, gruvbox, rose-pine, dracula,
#   kanagawa, everforest, one-dark, solarized, monokai, ayu, oxocarbon
inspiration = "vercel-black"
strength = 1.00
wallpaper_dir = "~/Pictures/Wallpapers"

[strength]
surfaces = 1.00    # background, surface, surface_variant, outline, outline_variant
text = 1.00        # foreground, on_surface, on_surface_variant
accents = 0.65     # primary, secondary, tertiary
semantic = 0.65    # error, warning, success
ansi = 0.45        # color0..color15

# Optional per-color overrides:
# primary = 0.35
# background = 1.00

[templates]
quickshell = { template = "palette.json.template", target = "~/.config/quickshell/palette.json" }
hypr       = { template = "colors-hyprland.lua",   target = "~/.config/hypr/conf/colors.lua" }
ghostty    = { template = "ghostty",               target = "~/.config/ghostty/colors" }
firefox    = { template = "firefox-theme.json",    target = "~/.config/theme/firefox/theme.json" }
gtk3       = { template = "gtk3.css",              target = "~/.config/gtk-3.0/colors-material.css" }
gtk4       = { template = "gtk4.css",              target = "~/.config/gtk-4.0/colors-material.css" }
qt5ct      = { template = "qtct.conf",             target = "~/.config/qt5ct/colors/MaterialYou.conf" }
qt6ct      = { template = "qtct.conf",             target = "~/.config/qt6ct/colors/MaterialYou.conf" }
spotifast  = { template = "spotifast.json",        target = "~/.config/spotifast/themes/dtheme.json" }
zapfast    = { template = "zapfast.json",          target = "~/.config/zapfast/themes/dtheme.json" }
hyprlock   = { template = "hyprlock.conf",         target = "~/.config/hypr/hyprlock.conf" }
```

### Custom Presets

Export any built-in preset to `~/.config/theme/presets/` and edit its `[dark]` / `[light]` hex values:

```sh
dtheme preset export nord ~/.config/theme/presets/my-nord.toml
dtheme preset set my-nord --match-wallpaper
```

See [presets/README.md](presets/README.md) for the preset TOML schema.

---

## CLI Reference

| Command | Description |
| --- | --- |
| `dtheme` / `dtheme info` | Show version, mode, active preset, effective strengths, wallpaper, and paths. |
| `dtheme status` | Print persisted appearance mode (`dark` or `light`). |
| `dtheme dark` / `dtheme light` / `dtheme toggle` | Switch appearance mode, regenerate templates, and notify clients. |
| `dtheme apply [IMAGE]` | Re-render all templates using the current `awww` wallpaper (or `IMAGE`). |
| `dtheme watch` | Run the background watcher daemon (polls wallpaper, `state/mode`, and `config.toml`). |
| `dtheme preset list [--json]` | List all 14 built-in + custom presets (`*` marks active; `--json` for machine output). |
| `dtheme preset show [NAME]` | Show dark/light surfaces, accents, and semantic colors for a preset. |
| `dtheme preset set <NAME> [--match-wallpaper] [--mode dark\|light]` | Switch active preset in `config.toml`, optionally apply its closest matching wallpaper, and regenerate templates. |
| `dtheme preset export <NAME> [OUT]` | Export a preset to TOML (defaults to `~/.config/theme/presets/<name>.toml`). |
| `dtheme classify [IMAGE\|--all] [--dir D] [--mode dark\|light] [--json]` | Classify one wallpaper (top 5 theme matches) or every wallpaper in a directory into theme families. |
| `dtheme match-wallpaper <NAME> [--mode dark\|light] [--dir D] [--apply] [--json]` | Rank wallpapers for a theme preset and print (or `--apply`) the closest match. |
| `dtheme strength [list]` | Show effective inspiration strengths for all 5 groups. |
| `dtheme strength get <KEY>` | Print effective strength for a group or individual color key. |
| `dtheme strength set <KEY> <0..1>` | Update `global`, a group, or a color key in `config.toml` and apply immediately. |
| `dtheme strength reset` | Reset `[strength]` group values in `config.toml` to defaults and apply. |
| `dtheme palette` (`colors`) | Print cached semantic palette JSON (`~/.cache/dtheme/colors.json`). |
| `dtheme templates` (`list`) | List registered templates and target paths from `config.toml`. |
| `dtheme config [show\|path]` | Print `config.toml` contents or its resolved path. |
| `dtheme init [--force]` / `dtheme setup` | Create `~/.config/theme` directories and default `config.toml`. |
| `dtheme sync-sddm [IMAGE]` | Copy active (or given) wallpaper to `/var/lib/sddm-quickshell/wallpaper`. |
| `dtheme -v` / `dtheme --help` | Print version (`2.0.0-v`) or CLI usage. |

Global options: `-c, --config <path>`, `-p, --preset <name>`, `--no-notify`.

---

## Firefox `dtheme` WebExtension

`make install` packages `firefox/extension/` into `~/.config/theme/firefox/dtheme.xpi`, installs `~/.local/bin/dtheme-host`, and registers native messaging host manifests in `~/.mozilla/native-messaging-hosts/dtheme.json` and `~/.config/mozilla/native-messaging-hosts/dtheme.json`.

To enable live Firefox theming:
1. Open `about:addons` in Firefox.
2. Click the gear icon → **Install Add-on From File…** → select `~/.config/theme/firefox/dtheme.xpi`.
3. *(Optional)* Import `~/.config/theme/firefox/chrome/userChrome.css` from your profile's `chrome/userChrome.css`.

Whenever `dtheme` renders `~/.config/theme/firefox/theme.json`, `dtheme-host` detects the write via `inotify` and pushes the new palette live to every Firefox window without restarting.

---

## Quickshell Integration

`~/.config/quickshell/Theme.qml` watches `~/.config/quickshell/palette.json` and `~/.config/theme/state/mode`, drives `dtheme` from the Control Center's **Appearance → Theme Presets** sub-page (including the **Match wallpaper** toggle), and exposes:

```sh
quickshell ipc call theme reload
quickshell ipc call theme toggle
quickshell ipc call theme setMode dark
quickshell ipc call theme setPreset gruvbox
quickshell ipc call theme setStrength primary 0.35
quickshell ipc call theme apply /path/to/wallpaper.jpg
quickshell ipc call theme reapply
```

---

## Directory Layout

```text
~/Projects/dtheme/
├── Makefile                    # Builds V binary + dtheme.xpi, installs templates/hooks, runs checks
├── v.mod                       # V module manifest (dtheme 2.0.0-v)
├── README.md                   # Project overview, configuration, and CLI reference
├── config.example.toml         # Example configuration with 14 presets & strength controls
├── src/                        # Modular V sources (every file <= 281 lines)
│   ├── main.v                  # CLI parser, command router, wallpaper detection, apply pipeline
│   ├── cli_preset.v            # `preset` & `strength` CLI subcommands
│   ├── cli_classify.v          # `classify`, `match-wallpaper`, and `watch` daemon
│   ├── color.v                 # sRGB <-> OKLab conversion, blending, WCAG contrast solver
│   ├── config.v                # TOML config parser/updater, strength resolution, atomic I/O
│   ├── image_extract.v         # stbi/magick pixel sampling & OKLab hue-bin feature extraction
│   ├── image_classify.v        # Cached wallpaper index, OKLab scoring, preset <-> wallpaper matching
│   ├── presets.v               # Core 7 built-in presets (vercel-black..dracula)
│   ├── presets_extra.v         # Extended 7 built-in presets (kanagawa..oxocarbon)
│   ├── presets_io.v            # Custom TOML preset loader & `preset export` serializer
│   └── templates.v             # Palette builder, `{{var | filter}}` engine, client reloader
├── bin/
│   └── dtheme-host             # Firefox native messaging host (Python stdlib + inotify)
├── firefox/
│   ├── extension/              # Firefox WebExtension source (manifest.json, background.js)
│   └── chrome/userChrome.css   # Optional adaptive browser chrome stylesheet
├── presets/
│   └── README.md               # Custom preset TOML format guide
├── templates/                  # Application templates (Quickshell, Hyprland, Ghostty, GTK, Qt, etc.)
├── sddm/                       # SDDM quickshell-lock theme & installer
└── docs/
    └── THEMING.md              # Deep-dive guide (OKLab math, classifier scoring, template filters)
```

For color math, wallpaper classification scoring, template tokens/filters, and Quickshell integration details, see [docs/THEMING.md](docs/THEMING.md).
