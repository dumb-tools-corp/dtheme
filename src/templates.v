module main

import os
import strings

const palette_json_keys = [
	'inspiration',
	'mode',
	'background',
	'foreground',
	'cursor',
	'surface',
	'on_surface',
	'surface_variant',
	'on_surface_variant',
	'primary',
	'on_primary',
	'secondary',
	'tertiary',
	'outline',
	'outline_variant',
	'error',
	'on_error',
	'warning',
	'on_warning',
	'success',
	'on_success',
	'color0',
	'color1',
	'color2',
	'color3',
	'color4',
	'color5',
	'color6',
	'color7',
	'color8',
	'color9',
	'color10',
	'color11',
	'color12',
	'color13',
	'color14',
	'color15',
]

struct WallpaperSeed {
mut:
	background         Rgb
	surface            Rgb
	surface_variant    Rgb
	foreground         Rgb
	on_surface_variant Rgb
	primary            Rgb
	secondary          Rgb
	tertiary           Rgb
}

fn derive_wallpaper_seed(variant VariantPalette, wp_feat ?WallpaperFeatures, is_dark bool) WallpaperSeed {
	mut seed := WallpaperSeed{
		background:         parse_hex(variant.background)
		surface:            parse_hex(variant.surface)
		surface_variant:    parse_hex(variant.surface_variant)
		foreground:         parse_hex(variant.foreground)
		on_surface_variant: parse_hex(variant.on_surface_variant)
		primary:            parse_hex(variant.primary)
		secondary:          parse_hex(variant.secondary)
		tertiary:           parse_hex(variant.tertiary)
	}
	feat := wp_feat or { return seed }

	ok_bg := parse_hex(feat.bg_hex).to_oklab()
	if is_dark {
		seed.background = Oklab{clamp01(ok_bg.l * 0.25 + 0.08), ok_bg.a * 0.35, ok_bg.b * 0.35}.to_rgb()
		seed.surface = lighten_rgb(seed.background, 0.03)
		seed.surface_variant = lighten_rgb(seed.background, 0.08)
		seed.foreground = Rgb{238, 238, 240}
		seed.on_surface_variant = Rgb{164, 164, 174}
	} else {
		seed.background = Oklab{clamp01(0.95 + ok_bg.l * 0.03), ok_bg.a * 0.14, ok_bg.b * 0.14}.to_rgb()
		seed.surface = Rgb{255, 255, 255}
		seed.surface_variant = darken_rgb(seed.background, 0.05)
		seed.foreground = Rgb{18, 18, 22}
		seed.on_surface_variant = Rgb{86, 86, 98}
	}

	if feat.accents.len > 0 {
		seed.primary = ensure_accent_contrast(parse_hex(feat.accents[0]), seed.surface, is_dark)
	}
	raw_sec := if feat.accents.len > 1 {
		parse_hex(feat.accents[1])
	} else {
		blend_oklab(seed.primary, parse_hex(variant.secondary), 0.45)
	}
	raw_ter := if feat.accents.len > 2 {
		parse_hex(feat.accents[2])
	} else {
		blend_oklab(seed.primary, parse_hex(variant.tertiary), 0.55)
	}
	seed.secondary = ensure_accent_contrast(raw_sec, seed.surface, is_dark)
	seed.tertiary = ensure_accent_contrast(raw_ter, seed.surface, is_dark)
	return seed
}

fn shift_ansi(color Rgb, is_dark bool, light_darken f64) string {
	shifted := if is_dark { lighten_rgb(color, 0.12) } else { darken_rgb(color, light_darken) }
	return shifted.to_hex()
}

pub fn build_palette(cfg DthemeConfig, preset ThemePreset, mode string, wp_feat ?WallpaperFeatures) map[string]string {
	is_dark := mode != 'light'
	variant := if is_dark { preset.dark } else { preset.light }
	seed := derive_wallpaper_seed(variant, wp_feat, is_dark)

	blend_role := fn [cfg] (key string, from_wp Rgb, from_preset string) Rgb {
		return blend_oklab(from_wp, parse_hex(from_preset), cfg.effective_strength(key))
	}

	bg := blend_role('background', seed.background, variant.background)
	surf := blend_role('surface', seed.surface, variant.surface)
	surf_var := blend_role('surface_variant', seed.surface_variant, variant.surface_variant)
	fg := blend_role('foreground', seed.foreground, variant.foreground)
	on_surf := blend_role('on_surface', seed.foreground, variant.on_surface)
	on_surf_var := blend_role('on_surface_variant', seed.on_surface_variant, variant.on_surface_variant)
	outline := blend_role('outline', blend_rgb(bg, fg, 0.36), variant.outline)
	outline_var := blend_role('outline_variant', blend_rgb(bg, fg, 0.14), variant.outline_variant)

	primary := ensure_accent_contrast(blend_role('primary', seed.primary, variant.primary), surf, is_dark)
	secondary := ensure_accent_contrast(blend_role('secondary', seed.secondary, variant.secondary), surf, is_dark)
	tertiary := ensure_accent_contrast(blend_role('tertiary', seed.tertiary, variant.tertiary), surf, is_dark)
	err_col := ensure_accent_contrast(parse_hex(variant.error), surf, is_dark)
	warn_col := ensure_accent_contrast(parse_hex(variant.warning), surf, is_dark)
	succ_col := ensure_accent_contrast(parse_hex(variant.success), surf, is_dark)

	return {
		'inspiration':        preset.name
		'mode':               mode
		'background':         bg.to_hex()
		'foreground':         fg.to_hex()
		'cursor':             primary.to_hex()
		'surface':            surf.to_hex()
		'on_surface':         on_surf.to_hex()
		'surface_variant':    surf_var.to_hex()
		'on_surface_variant': on_surf_var.to_hex()
		'primary':            primary.to_hex()
		'on_primary':         best_on_color(primary).to_hex()
		'secondary':          secondary.to_hex()
		'tertiary':           tertiary.to_hex()
		'outline':            outline.to_hex()
		'outline_variant':    outline_var.to_hex()
		'error':              err_col.to_hex()
		'on_error':           best_on_color(err_col).to_hex()
		'warning':            warn_col.to_hex()
		'on_warning':         best_on_color(warn_col).to_hex()
		'success':            succ_col.to_hex()
		'on_success':         best_on_color(succ_col).to_hex()
		'color0':             (if is_dark { surf } else { surf_var }).to_hex()
		'color1':             err_col.to_hex()
		'color2':             succ_col.to_hex()
		'color3':             warn_col.to_hex()
		'color4':             primary.to_hex()
		'color5':             secondary.to_hex()
		'color6':             tertiary.to_hex()
		'color7':             on_surf_var.to_hex()
		'color8':             outline.to_hex()
		'color9':             shift_ansi(err_col, is_dark, 0.08)
		'color10':            shift_ansi(succ_col, is_dark, 0.08)
		'color11':            shift_ansi(warn_col, is_dark, 0.08)
		'color12':            shift_ansi(primary, is_dark, 0.10)
		'color13':            shift_ansi(secondary, is_dark, 0.10)
		'color14':            shift_ansi(tertiary, is_dark, 0.10)
		'color15':            on_surf.to_hex()
	}
}

pub fn render_template(src string, pal map[string]string) string {
	mut out := strings.new_builder(src.len + 64)
	mut i := 0
	for i < src.len {
		if i + 1 < src.len && src[i] == `{` && src[i + 1] == `{` {
			end := src.index_after('}}', i + 2) or {
				out.write_u8(src[i])
				i++
				continue
			}
			out.write_string(eval_expr(src[i + 2..end].trim_space(), pal))
			i = end + 2
			continue
		}
		out.write_u8(src[i])
		i++
	}
	return out.str()
}

fn eval_expr(expr string, pal map[string]string) string {
	parts := expr.split('|')
	mut result := pal[parts[0].trim_space()] or { '' }
	if parts.len == 1 {
		return result
	}
	mut color := parse_hex(result)
	is_color := result.starts_with('#')

	for raw_filter in parts[1..] {
		f := raw_filter.trim_space()
		if f == 'strip' {
			result = if is_color { color.to_hex_strip() } else { result.trim_left('#') }
		} else if !is_color {
			continue
		} else if f == 'rgb' {
			result = '${color.r},${color.g},${color.b}'
		} else if f.starts_with('lighten(') && f.ends_with(')') {
			color = lighten_rgb(color, f[8..f.len - 1].trim_space().f64())
			result = color.to_hex()
		} else if f.starts_with('darken(') && f.ends_with(')') {
			color = darken_rgb(color, f[7..f.len - 1].trim_space().f64())
			result = color.to_hex()
		} else if f.starts_with('blend(') && f.ends_with(')') {
			args := f[6..f.len - 1].split(',')
			other_key := args[0].trim_space()
			other_hex := pal[other_key] or { other_key }
			amt := if args.len > 1 { args[1].trim_space().f64() } else { 0.5 }
			color = blend_rgb(color, parse_hex(other_hex), amt)
			result = color.to_hex()
		} else if f.starts_with('rgba(') && f.ends_with(')') {
			alpha := f[5..f.len - 1].trim_space()
			result = 'rgba(${color.r}, ${color.g}, ${color.b}, ${alpha})'
		}
	}
	return result
}

pub fn palette_to_json(pal map[string]string) string {
	mut lines := ['{']
	for i, key in palette_json_keys {
		val := pal[key] or { '' }
		comma := if i + 1 < palette_json_keys.len { ',' } else { '' }
		lines << '  "${key}": "${val}"${comma}'
	}
	lines << '}'
	return lines.join('\n') + '\n'
}

pub fn apply_all_templates(cfg DthemeConfig, pal map[string]string, notify bool) {
	atomic_write(cfg.colors_cache, palette_to_json(pal)) or {}
	for entry in cfg.templates {
		tpl_path := if entry.template.starts_with('/') || entry.template.starts_with('~') {
			expand_tilde(entry.template)
		} else {
			os.join_path(cfg.templates_dir, entry.template)
		}
		src := os.read_file(tpl_path) or { continue }
		target := expand_tilde(entry.target)
		atomic_write(target, render_template(src, pal)) or {
			eprintln('dtheme: failed to write ${target}: ${err}')
		}
	}
	if notify {
		notify_clients(pal['mode'] or { 'dark' })
	}
}

pub fn notify_clients(mode string) {
	scheme := if mode == 'light' { 'prefer-light' } else { 'prefer-dark' }
	commands := [
		'quickshell ipc call theme reload >/dev/null 2>&1 &',
		'hyprctl reload >/dev/null 2>&1 &',
		'pkill -USR2 ghostty >/dev/null 2>&1 &',
		'gsettings set org.gnome.desktop.interface color-scheme "$1" >/dev/null 2>&1 &',
	]
	os.exec(['sh', '-c', commands.join(' '), '_', scheme])
}
