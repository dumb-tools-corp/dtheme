module main

import os

pub fn build_palette(cfg DthemeConfig, preset ThemePreset, mode string, wp_feat ?WallpaperFeatures) map[string]string {
	is_dark := mode != 'light'
	vp := if is_dark { preset.dark } else { preset.light }

	mut wp_bg := parse_hex(vp.background)
	mut wp_surf := parse_hex(vp.surface)
	mut wp_sv := parse_hex(vp.surface_variant)
	mut wp_fg := parse_hex(vp.foreground)
	mut wp_on_sv := parse_hex(vp.on_surface_variant)
	mut wp_pri := parse_hex(vp.primary)
	mut wp_sec := parse_hex(vp.secondary)
	mut wp_ter := parse_hex(vp.tertiary)

	if feat := wp_feat {
		raw_bg := parse_hex(feat.bg_hex)
		ok_bg := raw_bg.to_oklab()
		if is_dark {
			wp_bg = Oklab{clamp01(ok_bg.l * 0.25 + 0.08), ok_bg.a * 0.35, ok_bg.b * 0.35}.to_rgb()
			wp_surf = lighten_rgb(wp_bg, 0.03)
			wp_sv = lighten_rgb(wp_bg, 0.08)
			wp_fg = Rgb{238, 238, 240}
			wp_on_sv = Rgb{164, 164, 174}
		} else {
			wp_bg = Oklab{clamp01(0.95 + ok_bg.l * 0.03), ok_bg.a * 0.14, ok_bg.b * 0.14}.to_rgb()
			wp_surf = Rgb{255, 255, 255}
			wp_sv = darken_rgb(wp_bg, 0.05)
			wp_fg = Rgb{18, 18, 22}
			wp_on_sv = Rgb{86, 86, 98}
		}
		if feat.accents.len > 0 {
			wp_pri = ensure_accent_contrast(parse_hex(feat.accents[0]), wp_surf, is_dark)
		}
		if feat.accents.len > 1 {
			wp_sec = ensure_accent_contrast(parse_hex(feat.accents[1]), wp_surf, is_dark)
		} else {
			wp_sec = ensure_accent_contrast(blend_oklab(wp_pri, parse_hex(vp.secondary), 0.45), wp_surf, is_dark)
		}
		if feat.accents.len > 2 {
			wp_ter = ensure_accent_contrast(parse_hex(feat.accents[2]), wp_surf, is_dark)
		} else {
			wp_ter = ensure_accent_contrast(blend_oklab(wp_pri, parse_hex(vp.tertiary), 0.55), wp_surf, is_dark)
		}
	}

	blend_role := fn [cfg] (key string, from_wp Rgb, from_preset string) Rgb {
		t := cfg.effective_strength(key)
		return blend_oklab(from_wp, parse_hex(from_preset), t)
	}

	bg := blend_role('background', wp_bg, vp.background)
	surf := blend_role('surface', wp_surf, vp.surface)
	sv := blend_role('surface_variant', wp_sv, vp.surface_variant)
	fg := blend_role('foreground', wp_fg, vp.foreground)
	on_surf := blend_role('on_surface', wp_fg, vp.on_surface)
	on_sv := blend_role('on_surface_variant', wp_on_sv, vp.on_surface_variant)
	outline := blend_role('outline', blend_rgb(bg, fg, 0.36), vp.outline)
	outline_var := blend_role('outline_variant', blend_rgb(bg, fg, 0.14), vp.outline_variant)

	pri := ensure_accent_contrast(blend_role('primary', wp_pri, vp.primary), surf, is_dark)
	sec := ensure_accent_contrast(blend_role('secondary', wp_sec, vp.secondary), surf, is_dark)
	ter := ensure_accent_contrast(blend_role('tertiary', wp_ter, vp.tertiary), surf, is_dark)
	err := ensure_accent_contrast(blend_role('error', parse_hex(vp.error), vp.error), surf, is_dark)
	warn := ensure_accent_contrast(blend_role('warning', parse_hex(vp.warning), vp.warning), surf, is_dark)
	succ := ensure_accent_contrast(blend_role('success', parse_hex(vp.success), vp.success), surf, is_dark)

	on_pri := best_on_color(pri)
	on_err := best_on_color(err)
	on_warn := best_on_color(warn)
	on_succ := best_on_color(succ)

	c0 := if is_dark { surf } else { sv }
	c7 := on_sv
	c8 := outline
	c15 := on_surf

	mut pal := map[string]string{}
	pal['inspiration'] = preset.name
	pal['mode'] = mode
	pal['background'] = bg.to_hex()
	pal['foreground'] = fg.to_hex()
	pal['cursor'] = pri.to_hex()
	pal['surface'] = surf.to_hex()
	pal['on_surface'] = on_surf.to_hex()
	pal['surface_variant'] = sv.to_hex()
	pal['on_surface_variant'] = on_sv.to_hex()
	pal['primary'] = pri.to_hex()
	pal['on_primary'] = on_pri.to_hex()
	pal['secondary'] = sec.to_hex()
	pal['tertiary'] = ter.to_hex()
	pal['outline'] = outline.to_hex()
	pal['outline_variant'] = outline_var.to_hex()
	pal['error'] = err.to_hex()
	pal['on_error'] = on_err.to_hex()
	pal['warning'] = warn.to_hex()
	pal['on_warning'] = on_warn.to_hex()
	pal['success'] = succ.to_hex()
	pal['on_success'] = on_succ.to_hex()

	pal['color0'] = c0.to_hex()
	pal['color1'] = err.to_hex()
	pal['color2'] = succ.to_hex()
	pal['color3'] = warn.to_hex()
	pal['color4'] = pri.to_hex()
	pal['color5'] = sec.to_hex()
	pal['color6'] = ter.to_hex()
	pal['color7'] = c7.to_hex()
	pal['color8'] = c8.to_hex()
	pal['color9'] = (if is_dark { lighten_rgb(err, 0.12) } else { darken_rgb(err, 0.08) }).to_hex()
	pal['color10'] = (if is_dark { lighten_rgb(succ, 0.12) } else { darken_rgb(succ, 0.08) }).to_hex()
	pal['color11'] = (if is_dark { lighten_rgb(warn, 0.12) } else { darken_rgb(warn, 0.08) }).to_hex()
	pal['color12'] = (if is_dark { lighten_rgb(pri, 0.12) } else { darken_rgb(pri, 0.10) }).to_hex()
	pal['color13'] = (if is_dark { lighten_rgb(sec, 0.12) } else { darken_rgb(sec, 0.10) }).to_hex()
	pal['color14'] = (if is_dark { lighten_rgb(ter, 0.12) } else { darken_rgb(ter, 0.10) }).to_hex()
	pal['color15'] = c15.to_hex()

	return pal
}

pub fn render_template(src string, pal map[string]string) string {
	mut out := []u8{cap: src.len + 64}
	mut i := 0
	for i < src.len {
		if i + 1 < src.len && src[i] == `{` && src[i + 1] == `{` {
			end := src.index_after('}}', i + 2) or {
				out << src[i]
				i++
				continue
			}
			expr := src[i + 2..end].trim_space()
			resolved := eval_expr(expr, pal)
			for b in resolved.bytes() {
				out << b
			}
			i = end + 2
			continue
		}
		out << src[i]
		i++
	}
	return out.bytestr()
}

fn eval_expr(expr string, pal map[string]string) string {
	parts := expr.split('|')
	base_key := parts[0].trim_space()
	mut val := if base_key in pal { pal[base_key] } else { '' }
	if parts.len == 1 {
		return val
	}
	mut cur_rgb := parse_hex(val)
	mut is_color := val.starts_with('#')
	mut result := val

	for idx := 1; idx < parts.len; idx++ {
		f := parts[idx].trim_space()
		if f == 'strip' {
			result = if is_color { cur_rgb.to_hex_strip() } else { result.trim_left('#') }
		} else if f == 'rgb' && is_color {
			result = '${cur_rgb.r},${cur_rgb.g},${cur_rgb.b}'
		} else if f.starts_with('lighten(') && f.ends_with(')') && is_color {
			amt := f[8..f.len - 1].trim_space().f64()
			cur_rgb = lighten_rgb(cur_rgb, amt)
			result = cur_rgb.to_hex()
		} else if f.starts_with('darken(') && f.ends_with(')') && is_color {
			amt := f[7..f.len - 1].trim_space().f64()
			cur_rgb = darken_rgb(cur_rgb, amt)
			result = cur_rgb.to_hex()
		} else if f.starts_with('blend(') && f.ends_with(')') && is_color {
			args := f[6..f.len - 1].split(',')
			other_key := args[0].trim_space()
			other_hex := if other_key in pal { pal[other_key] } else { other_key }
			amt := if args.len > 1 { args[1].trim_space().f64() } else { 0.5 }
			cur_rgb = blend_rgb(cur_rgb, parse_hex(other_hex), amt)
			result = cur_rgb.to_hex()
		} else if f.starts_with('rgba(') && f.ends_with(')') && is_color {
			alpha := f[5..f.len - 1].trim_space()
			result = 'rgba(${cur_rgb.r}, ${cur_rgb.g}, ${cur_rgb.b}, ${alpha})'
		}
	}
	return result
}

pub fn palette_to_json(pal map[string]string) string {
	keys := [
		'inspiration', 'mode',
		'background', 'foreground', 'cursor',
		'surface', 'on_surface', 'surface_variant', 'on_surface_variant',
		'primary', 'on_primary', 'secondary', 'tertiary',
		'outline', 'outline_variant',
		'error', 'on_error', 'warning', 'on_warning', 'success', 'on_success',
		'color0', 'color1', 'color2', 'color3', 'color4', 'color5', 'color6', 'color7',
		'color8', 'color9', 'color10', 'color11', 'color12', 'color13', 'color14', 'color15',
	]
	mut lines := ['{']
	for i, k in keys {
		v := pal[k] or { '' }
		comma := if i + 1 < keys.len { ',' } else { '' }
		lines << '  "${k}": "${v}"${comma}'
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
		rendered := render_template(src, pal)
		tgt_path := expand_tilde(entry.target)
		atomic_write(tgt_path, rendered) or {
			eprintln('dtheme: failed to write ${tgt_path}: ${err}')
		}
	}

	if notify {
		notify_clients(pal['mode'] or { 'dark' })
	}
}

pub fn notify_clients(mode string) {
	scheme := if mode == 'light' { 'prefer-light' } else { 'prefer-dark' }
	os.exec(['sh', '-c', 'quickshell ipc call theme reload >/dev/null 2>&1 & hyprctl reload >/dev/null 2>&1 & pkill -USR2 ghostty >/dev/null 2>&1 & gsettings set org.gnome.desktop.interface color-scheme "$1" >/dev/null 2>&1 &', '_', scheme])
}
