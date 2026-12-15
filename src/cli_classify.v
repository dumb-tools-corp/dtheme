module main

import json2
import math
import os
import time

fn handle_classify(cfg DthemeConfig, rest []string) {
	mut as_json := false
	mut dir := cfg.wallpaper_dir
	mut mode_override := ''
	mut target_img := ''

	for i := 0; i < rest.len; i++ {
		flag, inline_val, has_inline := split_flag(rest[i])
		match flag {
			'--json' {
				as_json = true
			}
			'--all' {
				target_img = ''
			}
			'--dir' {
				val, next_i := read_flag_value(rest, i, flag, inline_val, has_inline)
				dir = expand_tilde(val)
				i = next_i
			}
			'--mode' {
				val, next_i := read_flag_value(rest, i, flag, inline_val, has_inline)
				mode_override = validate_mode(val)
				i = next_i
			}
			else {
				if rest[i].starts_with('-') {
					die('unknown flag "${rest[i]}" (run `dtheme classify -h`)')
				}
				target_img = expand_tilde(rest[i])
			}
		}
	}

	presets := load_all_presets(cfg.presets_dir)
	if target_img.len > 0 {
		feat := extract_wallpaper_features(target_img) or { die(err.msg()) }
		ranked := classify_wallpaper(feat, presets, mode_override)
		if as_json {
			println(json2.encode(ranked))
			return
		}
		println('Wallpaper: ${os.file_name(target_img)}  (bg=${feat.bg_hex}, accents=${feat.accents.join(',')})')
		for idx, match_item in ranked[..math.min(5, ranked.len)] {
			println('  ${idx + 1}. ${match_item.theme:-14} [${match_item.mode:-5}]  score=${match_item.score:5.1f}%  dist=${match_item.distance:.3f}')
		}
		return
	}

	feats := load_or_extract_all(cfg, dir)
	mut best_list := []ThemeMatch{cap: feats.len}
	for feat in feats {
		ranked := classify_wallpaper(feat, presets, mode_override)
		if ranked.len > 0 {
			best_list << ranked[0]
		}
	}
	if as_json {
		println(json2.encode(best_list))
		return
	}
	for item in best_list {
		println('${item.theme:-14} [${item.mode:-5}] ${item.score:5.1f}%  bg=${item.bg_hex} acc=${item.accent_hex}  ${os.file_name(item.wallpaper)}')
	}
}

fn handle_match_wallpaper(cfg DthemeConfig, rest []string, notify bool) {
	if rest.len < 1 {
		print_command_help('match-wallpaper')
		exit(1)
	}
	preset := require_preset(cfg.presets_dir, rest[0])
	mut as_json := false
	mut do_apply := false
	mut dir := cfg.wallpaper_dir
	mut mode := cfg.read_mode()

	for i := 1; i < rest.len; i++ {
		flag, inline_val, has_inline := split_flag(rest[i])
		match flag {
			'--json' {
				as_json = true
			}
			'--apply' {
				do_apply = true
			}
			'--dir' {
				val, next_i := read_flag_value(rest, i, flag, inline_val, has_inline)
				dir = expand_tilde(val)
				i = next_i
			}
			'--mode' {
				val, next_i := read_flag_value(rest, i, flag, inline_val, has_inline)
				mode = validate_mode(val)
				i = next_i
			}
			else {
				die('unknown flag "${rest[i]}" (run `dtheme match-wallpaper -h`)')
			}
		}
	}

	matches := find_best_wallpaper_for_preset(cfg, preset, mode, dir)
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
		render_and_apply(cfg, preset.name, matches[0].wallpaper, notify, mode) or {}
	}
	if as_json {
		println(json2.encode(matches[..math.min(5, matches.len)]))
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

		changed := (wp.len > 0 && wp != last_wp)
			|| (last_mode.len > 0 && mode != last_mode)
			|| (last_cfg_mtime > 0 && cfg_mtime != last_cfg_mtime)
		if changed {
			render_and_apply(cfg, '', wp, true, mode) or {}
		}
		last_wp = wp
		last_mode = mode
		last_cfg_mtime = cfg_mtime
		time.sleep(2 * time.second)
	}
}
