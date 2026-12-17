# dtheme

V-native adaptive desktop theme engine and OKLab wallpaper classifier.

## Install

Requires `v`, `libwebp`, `libturbojpeg`, `libpng`, and `make`.

```sh
make install
```

## Usage

```sh
dtheme preset list
dtheme preset set gruvbox --match-wallpaper
dtheme classify --all
dtheme match-wallpaper tokyo-night --apply
dtheme strength set accents 0.65
dtheme toggle
dtheme watch
```

Config is auto-initialized at `~/.config/dtheme/config.toml` on first run. Put custom templates in `~/.config/dtheme/templates/` and custom presets in `~/.config/dtheme/presets/`.

Run `dtheme --help` (or `dtheme <command> -h`) for command options. See [docs/GUIDE.md](docs/GUIDE.md) for configuration, templates, and custom presets.
