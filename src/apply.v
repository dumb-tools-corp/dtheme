module main

import os

fn detect_active_wallpaper(cfg DthemeConfig) string {
	res := os.exec(['awww', 'query'])
	if res.exit_code == 0 {
		for line in res.output.split_into_lines() {
			if idx := line.index('image:') {
				path := line[idx + 6..].trim_space()
				if path.len > 0 && os.is_file(path) {
					return path
				}
			}
		}
	}
	last_wp := os.join_path(cfg.cache_dir, 'last_wallpaper')
	if txt := os.read_file(last_wp) {
		path := txt.trim_space()
		if path.len > 0 && os.is_file(path) {
			return path
		}
	}
	return ''
}

fn set_awww_wallpaper(path string) bool {
	if !os.is_file(path) {
		return false
	}
	cmd := 'if ! pgrep -x awww-daemon >/dev/null 2>&1; then (awww-daemon >/dev/null 2>&1 &); sleep 0.25; fi; ' +
		'awww img "$1" --transition-type grow --transition-pos 0.5,0.5 --transition-fps 60 --transition-duration 0.9 >/dev/null 2>&1'
	return os.exec(['sh', '-c', cmd, '_', path]).exit_code == 0
}

fn render_and_apply(cfg DthemeConfig, preset_override string, wp_override string, notify bool, mode_override string) ! {
	mode := if mode_override in ['dark', 'light'] { mode_override } else { cfg.read_mode() }
	preset_name := if preset_override.len > 0 { preset_override } else { cfg.inspiration }
	preset := find_preset(cfg.presets_dir, preset_name) or {
		if preset_override.len > 0 {
			return error('unknown preset "${preset_override}" (run `dtheme preset list`)')
		}
		builtin_presets()[0]
	}

	wp_path := if wp_override.len > 0 {
		expand_tilde(wp_override)
	} else {
		detect_active_wallpaper(cfg)
	}
	mut feat := ?WallpaperFeatures(none)
	if wp_path.len > 0 && os.is_file(wp_path) {
		atomic_write(os.join_path(cfg.cache_dir, 'last_wallpaper'), '${wp_path}\n') or {}
		if extracted := extract_wallpaper_features(wp_path) {
			feat = extracted
		}
	}

	palette := build_palette(cfg, preset, mode, feat)
	apply_all_templates(cfg, palette, notify)
}
