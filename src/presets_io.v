module main

import os

pub fn load_all_presets(presets_dir string) []ThemePreset {
	mut list := builtin_presets()
	if os.is_dir(presets_dir) {
		entries := os.ls(presets_dir) or { []string{} }
		for e in entries {
			if !e.ends_with('.toml') {
				continue
			}
			p := load_custom_preset(os.join_path(presets_dir, e)) or { continue }
			mut replaced := false
			for i, ex in list {
				if ex.name == p.name {
					list[i] = p
					replaced = true
					break
				}
			}
			if !replaced {
				list << p
			}
		}
	}
	return list
}

pub fn find_preset(presets_dir string, name string) ?ThemePreset {
	target := name.trim_space().to_lower()
	for p in load_all_presets(presets_dir) {
		if p.name.to_lower() == target {
			return p
		}
	}
	return none
}

fn load_custom_preset(path string) !ThemePreset {
	txt := os.read_file(path)!
	base := os.file_name(path).all_before_last('.toml')
	mut p := builtin_presets()[0]
	p.name = base
	p.description = 'Custom preset (${base})'
	p.builtin = false
	mut sec := ''
	for raw_line in txt.split_into_lines() {
		line := raw_line.trim_space()
		if line.len == 0 || line.starts_with('#') {
			continue
		}
		if line.starts_with('[') && line.ends_with(']') {
			sec = line[1..line.len - 1].trim_space().to_lower()
			continue
		}
		eq := line.index('=') or { continue }
		k := line[..eq].trim_space()
		mut v := line[eq + 1..].trim_space()
		if v.starts_with('"') && v.ends_with('"') && v.len >= 2 {
			v = v[1..v.len - 1]
		}
		if sec == '' || sec == 'meta' {
			if k == 'name' && v.len > 0 {
				p.name = v
			} else if k == 'description' {
				p.description = v
			}
		} else if sec == 'dark' {
			apply_variant_kv(mut p.dark, k, v)
		} else if sec == 'light' {
			apply_variant_kv(mut p.light, k, v)
		}
	}
	return p
}

fn apply_variant_kv(mut vp VariantPalette, k string, v string) {
	match k {
		'background' { vp.background = v }
		'foreground' { vp.foreground = v }
		'surface' { vp.surface = v }
		'on_surface' { vp.on_surface = v }
		'surface_variant' { vp.surface_variant = v }
		'on_surface_variant' { vp.on_surface_variant = v }
		'outline' { vp.outline = v }
		'outline_variant' { vp.outline_variant = v }
		'primary' { vp.primary = v }
		'secondary' { vp.secondary = v }
		'tertiary' { vp.tertiary = v }
		'error' { vp.error = v }
		'warning' { vp.warning = v }
		'success' { vp.success = v }
		else {}
	}
}

pub fn export_preset_toml(p ThemePreset) string {
	return '# dtheme preset: ${p.name}
name = "${p.name}"
description = "${p.description}"

[dark]
background = "${p.dark.background}"
foreground = "${p.dark.foreground}"
surface = "${p.dark.surface}"
on_surface = "${p.dark.on_surface}"
surface_variant = "${p.dark.surface_variant}"
on_surface_variant = "${p.dark.on_surface_variant}"
outline = "${p.dark.outline}"
outline_variant = "${p.dark.outline_variant}"
primary = "${p.dark.primary}"
secondary = "${p.dark.secondary}"
tertiary = "${p.dark.tertiary}"
error = "${p.dark.error}"
warning = "${p.dark.warning}"
success = "${p.dark.success}"

[light]
background = "${p.light.background}"
foreground = "${p.light.foreground}"
surface = "${p.light.surface}"
on_surface = "${p.light.on_surface}"
surface_variant = "${p.light.surface_variant}"
on_surface_variant = "${p.light.on_surface_variant}"
outline = "${p.light.outline}"
outline_variant = "${p.light.outline_variant}"
primary = "${p.light.primary}"
secondary = "${p.light.secondary}"
tertiary = "${p.light.tertiary}"
error = "${p.light.error}"
warning = "${p.light.warning}"
success = "${p.light.success}"
'
}
