module main

import os

pub fn load_all_presets(presets_dir string) []ThemePreset {
	mut presets := builtin_presets()
	if !os.is_dir(presets_dir) {
		return presets
	}
	entries := os.ls(presets_dir) or { return presets }
	for name in entries {
		if !name.ends_with('.toml') {
			continue
		}
		custom := load_custom_preset(os.join_path(presets_dir, name)) or { continue }
		mut replaced := false
		for i, existing in presets {
			if existing.name == custom.name {
				presets[i] = custom
				replaced = true
				break
			}
		}
		if !replaced {
			presets << custom
		}
	}
	return presets
}

pub fn find_preset(presets_dir string, name string) ?ThemePreset {
	target := name.trim_space().to_lower()
	for preset in load_all_presets(presets_dir) {
		if preset.name.to_lower() == target {
			return preset
		}
	}
	return none
}

fn load_custom_preset(path string) !ThemePreset {
	content := os.read_file(path)!
	base := os.file_name(path).all_before_last('.toml')
	mut preset := builtin_presets()[0]
	preset.name = base
	preset.description = 'Custom preset (${base})'
	preset.builtin = false

	mut section := ''
	for raw_line in content.split_into_lines() {
		line := strip_toml_comment(raw_line).trim_space()
		if line.len == 0 {
			continue
		}
		if line.starts_with('[') && line.ends_with(']') {
			section = line[1..line.len - 1].trim_space().to_lower()
			continue
		}
		key, raw_val := split_kv(line) or { continue }
		val := unquote(raw_val)
		match section {
			'', 'meta' {
				if key == 'name' && val.len > 0 {
					preset.name = val
				} else if key == 'description' {
					preset.description = val
				}
			}
			'dark' {
				apply_variant_kv(mut preset.dark, key, val)
			}
			'light' {
				apply_variant_kv(mut preset.light, key, val)
			}
			else {}
		}
	}
	return preset
}

fn apply_variant_kv(mut variant VariantPalette, key string, val string) {
	match key {
		'background' { variant.background = val }
		'foreground' { variant.foreground = val }
		'surface' { variant.surface = val }
		'on_surface' { variant.on_surface = val }
		'surface_variant' { variant.surface_variant = val }
		'on_surface_variant' { variant.on_surface_variant = val }
		'outline' { variant.outline = val }
		'outline_variant' { variant.outline_variant = val }
		'primary' { variant.primary = val }
		'secondary' { variant.secondary = val }
		'tertiary' { variant.tertiary = val }
		'error' { variant.error = val }
		'warning' { variant.warning = val }
		'success' { variant.success = val }
		else {}
	}
}

fn format_variant_toml(section string, v VariantPalette) string {
	return '[${section}]
background = "${v.background}"
foreground = "${v.foreground}"
surface = "${v.surface}"
on_surface = "${v.on_surface}"
surface_variant = "${v.surface_variant}"
on_surface_variant = "${v.on_surface_variant}"
outline = "${v.outline}"
outline_variant = "${v.outline_variant}"
primary = "${v.primary}"
secondary = "${v.secondary}"
tertiary = "${v.tertiary}"
error = "${v.error}"
warning = "${v.warning}"
success = "${v.success}"'
}

pub fn export_preset_toml(p ThemePreset) string {
	return '# dtheme preset: ${p.name}
name = "${p.name}"
description = "${p.description}"

${format_variant_toml('dark', p.dark)}

${format_variant_toml('light', p.light)}
'
}
