module main

import json2
import os
import time

fn handle_classify(cfg DthemeConfig, rest []string) {
	mut as_json := false
	mut dir := cfg.wallpaper_dir
	mut mode_override := ''
	mut target_img := ''

	for i := 0; i < rest.len; i++ {
		a := rest[i]
		if a == '--json' {
			as_json = true
		} else if a == '--all' {
			target_img = ''
		} else if a == '--dir' && i + 1 < rest.len {
			dir = expand_tilde(rest[i + 1])
			i++
		} else if a == '--mode' && i + 1 < rest.len {
			mode_override = rest[i + 1]
			i++
		} else if !a.starts_with('-') {
			target_img = expand_tilde(a)
		}
	}

	presets := load_all_presets(cfg.presets_dir)

	if target_img.len > 0 {
		feat := extract_wallpaper_features(target_img) or {
			eprintln('dtheme: ${err}')
			exit(1)
		}
		ranked := classify_wallpaper(feat, presets, mode_override)
		if as_json {
			println(json2.encode(ranked))
			return
		}
		println('Wallpaper: ${os.file_name(target_img)}  (bg=${feat.bg_hex}, accents=${feat.accents.join(",")})')
		top_n := if ranked.len > 5 { 5 } else { ranked.len }
		for j := 0; j < top_n; j++ {
			m := ranked[j]
			println('  ${j + 1}. ${m.theme:-14} [${m.mode:-5}]  score=${m.score:5.1f}%  dist=${m.distance:.3f}')
		}
		return
	}

	feats := load_or_extract_all(cfg, dir)
	mut best_list := []ThemeMatch{cap: feats.len}
	for f in feats {
		ranked := classify_wallpaper(f, presets, mode_override)
		if ranked.len > 0 {
			best_list << ranked[0]
		}
	}
	if as_json {
		println(json2.encode(best_list))
		return
	}
	for m in best_list {
		println('${m.theme:-14} [${m.mode:-5}] ${m.score:5.1f}%  bg=${m.bg_hex} acc=${m.accent_hex}  ${os.file_name(m.wallpaper)}')
	}
}

fn handle_match_wallpaper(cfg DthemeConfig, rest []string, notify bool) {
	if rest.len < 1 {
		eprintln('Usage: dtheme match-wallpaper <PRESET> [--mode dark|light] [--dir DIR] [--apply] [--json]')
		exit(1)
	}
	name := rest[0]
	p := find_preset(cfg.presets_dir, name) or {
		eprintln('dtheme: unknown preset "${name}"')
		exit(1)
	}
	mut as_json := false
	mut do_apply := false
	mut dir := cfg.wallpaper_dir
	mut mode := cfg.read_mode()

	for i := 1; i < rest.len; i++ {
		a := rest[i]
		if a == '--json' {
			as_json = true
		} else if a == '--apply' {
			do_apply = true
		} else if a == '--dir' && i + 1 < rest.len {
			dir = expand_tilde(rest[i + 1])
			i++
		} else if a == '--mode' && i + 1 < rest.len {
			mode = rest[i + 1]
			i++
		}
	}

	matches := find_best_wallpaper_for_preset(cfg, p, mode, dir)
	if matches.len == 0 {
		if as_json {
			println('[]')
		} else {
			eprintln('dtheme: no wallpapers found in ${dir}')
		}
		return
	}
	if do_apply {
		set_awww_wallpaper(matches[0].wallpaper)
		render_and_apply(cfg, p.name, matches[0].wallpaper, notify, mode) or {}
	}
	if as_json {
		top_n := if matches.len > 5 { 5 } else { matches.len }
		println(json2.encode(matches[..top_n]))
		return
	}
	println(matches[0].wallpaper)
}

fn run_watch_daemon(custom_cfg string) {
	mut last_wp := ''
	mut last_mode := ''
	mut last_cfg_mtime := i64(0)
	for {
		cfg := load_config(custom_cfg)
		wp := detect_active_wallpaper(cfg)
		mode := cfg.read_mode()
		cfg_mtime := if st := os.stat(cfg.config_path) { st.mtime } else { i64(0) }
		if (wp.len > 0 && wp != last_wp) || (last_mode.len > 0 && mode != last_mode)
			|| (last_cfg_mtime > 0 && cfg_mtime != last_cfg_mtime) {
			render_and_apply(cfg, '', wp, true, mode) or {}
		}
		last_wp = wp
		last_mode = mode
		last_cfg_mtime = cfg_mtime
		time.sleep(2 * time.second)
	}
}
