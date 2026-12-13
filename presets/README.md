# Custom Inspiration Presets

You can create your own inspiration theme presets by placing `<name>.toml` files in `~/.config/theme/presets/`.

## Quick Start

Export any of the 14 built-in presets as a starting point:

```sh
dtheme preset export nord ~/.config/theme/presets/my-nord.toml
```

Edit any hex values under `[dark]` and `[light]`, then activate it (optionally switching to the closest matching wallpaper):

```sh
dtheme preset set my-nord
dtheme preset set my-nord --match-wallpaper
```

## Schema

```toml
# Metadata may live at top-level or under [meta]
name = "my-nord"
description = "Personalised Nord inspiration palette"

[dark]
background = "#2e3440"
foreground = "#eceff4"
surface = "#343b48"
on_surface = "#eceff4"
surface_variant = "#3b4252"
on_surface_variant = "#d8dee9"
outline = "#616e88"
outline_variant = "#434c5e"
primary = "#88c0d0"
secondary = "#81a1c1"
tertiary = "#b48ead"
error = "#bf616a"
warning = "#ebcb8b"
success = "#a3be8c"

[light]
# Same keys for light mode
background = "#eceff4"
foreground = "#2e3440"
surface = "#f5f7fa"
on_surface = "#2e3440"
surface_variant = "#e5e9f0"
on_surface_variant = "#4c566a"
outline = "#7b88a1"
outline_variant = "#d8dee9"
primary = "#5e81ac"
secondary = "#81a1c1"
tertiary = "#b48ead"
error = "#bf616a"
warning = "#d08770"
success = "#7c9a65"
```

Any omitted keys gracefully inherit defaults from `vercel-black`. Contrast-safe `on_*` roles and the 16-color ANSI palette (`color0`–`color15`) are derived automatically.
