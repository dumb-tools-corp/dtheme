module main

import json2
import math
import os
import time

const dtheme_version = '2.0.2'

fn main() {
	opts := parse_global_options(os.args)
	if opts.show_version { println('dtheme ${dtheme_version}'); return }
	cmd := if opts.args.len > 0 { opts.args[0] } else { 'info' }
	rest := if opts.args.len > 1 { opts.args[1..] } else { []string{} }
	if opts.show_help { if opts.args.len > 0 { print_command_help(cmd) } else { print_help() }; return }
	if cmd == 'help' { if rest.len > 0 { print_command_help(rest[0]) } else { print_help() }; return }
	mut cfg := load_config(opts.config_path)
	match cmd {
		'info' { cmd_info(cfg) }
		'status' { println(cfg.read_mode()) }
		'dark', 'light', 'toggle' {
			mode := if cmd == 'toggle' { if cfg.read_mode() == 'dark' { 'light' } else { 'dark' } } else { cmd }
			cfg.write_mode(mode) or { die(err.msg()) }
			render_and_apply(cfg, opts.preset_override, '', opts.notify, mode) or { die(err.msg()) }
		}
		'apply' { render_and_apply(cfg, opts.preset_override, if rest.len > 0 { rest[0] } else { '' }, opts.notify, '') or { die(err.msg()) } }
		'preset' { handle_preset(mut cfg, rest, opts.notify) }
		'classify' { handle_classify(cfg, rest) }
		'match-wallpaper' { handle_match_wallpaper(cfg, rest, opts.notify) }
		'strength' { handle_strength(mut cfg, rest, opts.notify) }
		'palette', 'colors' {
			if cached := os.read_file(cfg.colors_cache) { print(cached); return }
			print(palette_to_json(build_palette(cfg, find_preset(cfg.presets_dir, cfg.inspiration) or { default_preset() }, cfg.read_mode(), none)))
		}
		'templates', 'list' {
			println('Configured templates (${cfg.config_path}):')
			for t in cfg.templates { println('  ${t.name:-14} ${t.template:-24} -> ${t.target}') }
		}
		'config' {
			sub := if rest.len > 0 { rest[0] } else { 'show' }
			match sub {
				'path' { println(cfg.config_path) }
				'show' { print(os.read_file(cfg.config_path) or { die('config not found at ${cfg.config_path}') }) }
				else { die('unknown config subcommand "${sub}" (expected "show" or "path")') }
			}
		}
		'setup', 'init' { ensure_default_config(cfg, opts.preset_override, '--force' in rest) }
		'watch' { run_watch_daemon(opts.config_path) }
		else { die('unknown command "${cmd}" (run `dtheme --help`)') }
	}
}

fn handle_classify(cfg DthemeConfig, rest []string) {
	f := parse_cmd_flags(rest, 'classify', cfg.wallpaper_dir, '', true)
	presets := load_all_presets(cfg.presets_dir)
	dark_labs, light_labs := presets.map(make_preset_lab(it, 'dark')), presets.map(make_preset_lab(it, 'light'))
	if f.target.len > 0 {
		feat := load_or_extract_one(cfg, f.target) or { die(err.msg()) }
		ranked := classify_wallpaper_labs(feat, dark_labs, light_labs, f.mode)
		if f.as_json { println(json2.encode(ranked)); return }
		println('Wallpaper: ${os.file_name(f.target)}  (bg=${feat.bg_hex}, accents=${feat.accents.join(',')})')
		for idx, m in ranked[..math.min(5, ranked.len)] {
			println('  ${idx + 1}. ${m.theme:-14} [${m.mode:-5}]  score=${m.score:5.1f}%  dist=${m.distance:.3f}')
		}
		return
	}
	mut best_list := []ThemeMatch{}
	for feat in load_or_extract_all(cfg, f.dir) {
		ranked := classify_wallpaper_labs(feat, dark_labs, light_labs, f.mode)
		if ranked.len > 0 { best_list << ranked[0] }
	}
	if f.as_json { println(json2.encode(best_list)); return }
	for item in best_list {
		println('${item.theme:-14} [${item.mode:-5}] ${item.score:5.1f}%  bg=${item.bg_hex} acc=${item.accent_hex}  ${os.file_name(item.wallpaper)}')
	}
}

fn handle_match_wallpaper(cfg DthemeConfig, rest []string, notify bool) {
	if rest.len < 1 { print_command_help('match-wallpaper'); exit(1) }
	preset := require_preset(cfg.presets_dir, rest[0])
	f := parse_cmd_flags(rest[1..], 'match-wallpaper', cfg.wallpaper_dir, cfg.read_mode(), false)
	matches := find_best_wallpaper_for_preset(cfg, preset, f.mode, f.dir)
	if matches.len == 0 {
		if f.as_json { println('[]') } else { eprintln('dtheme: no wallpapers found in ${f.dir}') }
		return
	}
	if f.do_apply {
		set_awww_wallpaper(matches[0].wallpaper)
		render_and_apply(cfg, preset.name, matches[0].wallpaper, notify, f.mode) or {}
	}
	if f.as_json { println(json2.encode(matches[..math.min(5, matches.len)])); return }
	println(matches[0].wallpaper)
}

fn run_watch_daemon(custom_cfg string) {
	mut last_wp, mut last_mode, mut last_cfg_mtime := '', '', i64(0)
	for {
		cfg := load_config(custom_cfg)
		wp, mode := detect_active_wallpaper(cfg), cfg.read_mode()
		cfg_mtime := if st := os.stat(cfg.config_path) { st.mtime } else { i64(0) }
		if (wp.len > 0 && wp != last_wp) || (last_mode.len > 0 && mode != last_mode)
			|| (last_cfg_mtime > 0 && cfg_mtime != last_cfg_mtime) {
			render_and_apply(cfg, '', wp, true, mode) or {}
		}
		last_wp, last_mode, last_cfg_mtime = wp, mode, cfg_mtime
		time.sleep(2 * time.second)
	}
}
