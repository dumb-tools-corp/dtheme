module main

import os
import strings

const palette_json_keys = [
	'inspiration', 'mode', 'background', 'foreground', 'cursor', 'surface', 'on_surface', 'surface_variant', 'on_surface_variant',
	'primary', 'on_primary', 'secondary', 'tertiary', 'outline', 'outline_variant', 'error', 'on_error', 'warning', 'on_warning', 'success', 'on_success',
	'color0', 'color1', 'color2', 'color3', 'color4', 'color5', 'color6', 'color7', 'color8', 'color9', 'color10', 'color11', 'color12', 'color13', 'color14', 'color15',
]

struct WallpaperSeed {
mut:
	background Rgb surface Rgb surface_variant Rgb foreground Rgb on_surface_variant Rgb primary Rgb secondary Rgb tertiary Rgb
}

fn derive_wallpaper_seed(v VariantPalette, wp_feat ?WallpaperFeatures, is_dark bool) WallpaperSeed {
	mut s := WallpaperSeed{parse_hex(v.background), parse_hex(v.surface), parse_hex(v.surface_variant), parse_hex(v.foreground), parse_hex(v.on_surface_variant), parse_hex(v.primary), parse_hex(v.secondary), parse_hex(v.tertiary)}
	feat := wp_feat or { return s }
	ok_bg := parse_hex(feat.bg_hex).to_oklab()
	if is_dark {
		s.background = Oklab{clamp01(ok_bg.l * 0.25 + 0.08), ok_bg.a * 0.35, ok_bg.b * 0.35}.to_rgb()
		s.surface, s.surface_variant = lighten_rgb(s.background, 0.03), lighten_rgb(s.background, 0.08)
		s.foreground, s.on_surface_variant = Rgb{238, 238, 240}, Rgb{164, 164, 174}
	} else {
		s.background = Oklab{clamp01(0.95 + ok_bg.l * 0.03), ok_bg.a * 0.14, ok_bg.b * 0.14}.to_rgb()
		s.surface, s.surface_variant = Rgb{255, 255, 255}, darken_rgb(s.background, 0.05)
		s.foreground, s.on_surface_variant = Rgb{18, 18, 22}, Rgb{86, 86, 98}
	}
	if feat.accents.len > 0 { s.primary = ensure_accent_contrast(parse_hex(feat.accents[0]), s.surface, is_dark) }
	s.secondary = ensure_accent_contrast(if feat.accents.len > 1 { parse_hex(feat.accents[1]) } else { blend_oklab(s.primary, s.secondary, 0.45) }, s.surface, is_dark)
	s.tertiary = ensure_accent_contrast(if feat.accents.len > 2 { parse_hex(feat.accents[2]) } else { blend_oklab(s.primary, s.tertiary, 0.55) }, s.surface, is_dark)
	return s
}

fn shift_ansi(c Rgb, is_dark bool, light_darken f64) string {
	return (if is_dark { lighten_rgb(c, 0.12) } else { darken_rgb(c, light_darken) }).to_hex()
}

pub fn build_palette(cfg DthemeConfig, preset ThemePreset, mode string, wp_feat ?WallpaperFeatures) map[string]string {
	is_dark := mode != 'light'
	v := if is_dark { preset.dark } else { preset.light }
	seed := derive_wallpaper_seed(v, wp_feat, is_dark)
	b := fn [cfg] (k string, from_wp Rgb, p string) Rgb { return blend_oklab(from_wp, parse_hex(p), cfg.effective_strength(k)) }
	bg, surf, surf_var := b('background', seed.background, v.background), b('surface', seed.surface, v.surface), b('surface_variant', seed.surface_variant, v.surface_variant)
	fg, on_surf, on_surf_var := b('foreground', seed.foreground, v.foreground), b('on_surface', seed.foreground, v.on_surface), b('on_surface_variant', seed.on_surface_variant, v.on_surface_variant)
	outline, outline_var := b('outline', blend_rgb(bg, fg, 0.36), v.outline), b('outline_variant', blend_rgb(bg, fg, 0.14), v.outline_variant)
	primary := ensure_accent_contrast(b('primary', seed.primary, v.primary), surf, is_dark)
	secondary := ensure_accent_contrast(b('secondary', seed.secondary, v.secondary), surf, is_dark)
	tertiary := ensure_accent_contrast(b('tertiary', seed.tertiary, v.tertiary), surf, is_dark)
	err_col, warn_col, succ_col := ensure_accent_contrast(parse_hex(v.error), surf, is_dark), ensure_accent_contrast(parse_hex(v.warning), surf, is_dark), ensure_accent_contrast(parse_hex(v.success), surf, is_dark)
	ph, sh, th, eh, wh, suh := primary.to_hex(), secondary.to_hex(), tertiary.to_hex(), err_col.to_hex(), warn_col.to_hex(), succ_col.to_hex()
	on_s_h, on_sv_h, out_h := on_surf.to_hex(), on_surf_var.to_hex(), outline.to_hex()
	return {
		'inspiration': preset.name, 'mode': mode, 'background': bg.to_hex(), 'foreground': fg.to_hex(), 'cursor': ph
		'surface': surf.to_hex(), 'on_surface': on_s_h, 'surface_variant': surf_var.to_hex(), 'on_surface_variant': on_sv_h
		'primary': ph, 'on_primary': best_on_color(primary).to_hex(), 'secondary': sh, 'tertiary': th
		'outline': out_h, 'outline_variant': outline_var.to_hex(), 'error': eh, 'on_error': best_on_color(err_col).to_hex()
		'warning': wh, 'on_warning': best_on_color(warn_col).to_hex(), 'success': suh, 'on_success': best_on_color(succ_col).to_hex()
		'color0': (if is_dark { surf } else { surf_var }).to_hex(), 'color1': eh, 'color2': suh, 'color3': wh
		'color4': ph, 'color5': sh, 'color6': th, 'color7': on_sv_h, 'color8': out_h
		'color9': shift_ansi(err_col, is_dark, 0.08), 'color10': shift_ansi(succ_col, is_dark, 0.08), 'color11': shift_ansi(warn_col, is_dark, 0.08)
		'color12': shift_ansi(primary, is_dark, 0.10), 'color13': shift_ansi(secondary, is_dark, 0.10), 'color14': shift_ansi(tertiary, is_dark, 0.10), 'color15': on_s_h
	}
}

pub fn render_template(src string, pal map[string]string) string {
	mut out, mut i := strings.new_builder(src.len + 64), 0
	for i < src.len {
		start := src.index_after('{{', i) or { out.write_string(src[i..]); break }
		out.write_string(src[i..start])
		end := src.index_after('}}', start + 2) or { out.write_string(src[start..]); break }
		out.write_string(eval_expr(src[start + 2..end].trim_space(), pal))
		i = end + 2
	}
	return out.str()
}

fn eval_expr(expr string, pal map[string]string) string {
	parts := expr.split('|')
	mut res := pal[parts[0].trim_space()] or { '' }
	if parts.len == 1 { return res }
	mut color, is_color := parse_hex(res), res.starts_with('#')
	for raw_f in parts[1..] {
		f := raw_f.trim_space()
		if f == 'strip' { res = if is_color { color.to_hex_strip() } else { res.trim_left('#') } }
		else if !is_color { continue }
		else if f == 'rgb' { res = '${color.r},${color.g},${color.b}' }
		else if f.ends_with(')') {
			if f.starts_with('lighten(') { color = lighten_rgb(color, f[8..f.len - 1].trim_space().f64()); res = color.to_hex() }
			else if f.starts_with('darken(') { color = darken_rgb(color, f[7..f.len - 1].trim_space().f64()); res = color.to_hex() }
			else if f.starts_with('blend(') {
				args := f[6..f.len - 1].split(',')
				other := args[0].trim_space()
				color = blend_rgb(color, parse_hex(pal[other] or { other }), if args.len > 1 { args[1].trim_space().f64() } else { 0.5 })
				res = color.to_hex()
			} else if f.starts_with('rgba(') { res = 'rgba(${color.r}, ${color.g}, ${color.b}, ${f[5..f.len - 1].trim_space()})' }
		}
	}
	return res
}

pub fn palette_to_json(pal map[string]string) string {
	mut sb := strings.new_builder(1024)
	sb.write_string('{\n')
	for i, key in palette_json_keys { sb.write_string('  "${key}": "${pal[key] or { '' }}"${if i + 1 < palette_json_keys.len { ',\n' } else { '\n' }}') }
	sb.write_string('}\n')
	return sb.str()
}

pub fn detect_active_wallpaper(cfg DthemeConfig) string {
	res := os.exec(['awww', 'query'])
	if res.exit_code == 0 {
		for line in res.output.split_into_lines() {
			if idx := line.index('image:') { p := line[idx + 6..].trim_space(); if p.len > 0 && os.is_file(p) { return p } }
		}
	}
	if txt := os.read_file(os.join_path(cfg.cache_dir, 'last_wallpaper')) { p := txt.trim_space(); if p.len > 0 && os.is_file(p) { return p } }
	return ''
}

pub fn set_awww_wallpaper(path string) bool {
	if !os.is_file(path) { return false }
	return os.exec(['sh', '-c', 'if ! pgrep -x awww-daemon >/dev/null 2>&1; then (awww-daemon >/dev/null 2>&1 &); sleep 0.25; fi; awww img "$1" --transition-type grow --transition-pos 0.5,0.5 --transition-fps 60 --transition-duration 0.9 >/dev/null 2>&1', '_', path]).exit_code == 0
}

pub fn render_and_apply(cfg DthemeConfig, preset_override string, wp_override string, notify bool, mode_override string) ! {
	mode := if mode_override in ['dark', 'light'] { mode_override } else { cfg.read_mode() }
	preset_name := if preset_override.len > 0 { preset_override } else { cfg.inspiration }
	preset := find_preset(cfg.presets_dir, preset_name) or {
		if preset_override.len > 0 { return error('unknown preset "${preset_override}" (run `dtheme preset list`)') }
		default_preset()
	}
	wp_path := if wp_override.len > 0 { expand_tilde(wp_override) } else { detect_active_wallpaper(cfg) }
	mut feat := ?WallpaperFeatures(none)
	if wp_path.len > 0 && os.is_file(wp_path) {
		atomic_write(os.join_path(cfg.cache_dir, 'last_wallpaper'), '${wp_path}\n') or {}
		if extracted := load_or_extract_one(cfg, wp_path) { feat = extracted }
	}
	pal := build_palette(cfg, preset, mode, feat)
	atomic_write(cfg.colors_cache, palette_to_json(pal)) or {}
	for entry in cfg.templates {
		tpl := if entry.template.starts_with('/') || entry.template.starts_with('~') { expand_tilde(entry.template) } else { os.join_path(cfg.templates_dir, entry.template) }
		src := os.read_file(tpl) or { continue }
		target := expand_tilde(entry.target)
		atomic_write(target, render_template(src, pal)) or { eprintln('dtheme: failed to write ${target}: ${err}') }
	}
	if notify {
		scheme := if (pal['mode'] or { 'dark' }) == 'light' { 'prefer-light' } else { 'prefer-dark' }
		os.exec(['sh', '-c', 'quickshell ipc call theme reload >/dev/null 2>&1 & hyprctl reload >/dev/null 2>&1 & pkill -USR2 ghostty >/dev/null 2>&1 & gsettings set org.gnome.desktop.interface color-scheme "$1" >/dev/null 2>&1 &', '_', scheme])
	}
}
