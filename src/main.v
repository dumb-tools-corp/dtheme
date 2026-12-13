module main

import os

const dtheme_version = '2.0.0-v'

fn detect_active_wallpaper(cfg DthemeConfig) string {
	res := os.exec(['awww', 'query'])
	if res.exit_code == 0 {
		for line in res.output.split_into_lines() {
			if idx := line.index('image:') {
				p := line[idx + 6..].trim_space()
				if p.len > 0 && os.is_file(p) {
					return p
				}
			}
		}
	}
	last_wp := os.join_path(cfg.cache_dir, 'last_wallpaper')
	if txt := os.read_file(last_wp) {
		p := txt.trim_space()
		if p.len > 0 && os.is_file(p) {
			return p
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
	res := os.exec(['sh', '-c', cmd, '_', path])
	return res.exit_code == 0
}

fn render_and_apply(cfg DthemeConfig, preset_override string, wp_override string, notify bool, mode_override string) ! {
	mode := if mode_override == 'dark' || mode_override == 'light' {
		mode_override
	} else {
		cfg.read_mode()
	}
	pname := if preset_override.len > 0 { preset_override } else { cfg.inspiration }
	preset := find_preset(cfg.presets_dir, pname) or { builtin_presets()[0] }

	wp_path := if wp_override.len > 0 { expand_tilde(wp_override) } else { detect_active_wallpaper(cfg) }
	mut feat := ?WallpaperFeatures(none)
	if wp_path.len > 0 && os.is_file(wp_path) {
		atomic_write(os.join_path(cfg.cache_dir, 'last_wallpaper'), wp_path + '\n') or {}
		if f := extract_wallpaper_features(wp_path) {
			feat = f
		}
	}

	pal := build_palette(cfg, preset, mode, feat)
	apply_all_templates(cfg, pal, notify)
}

fn print_help() {
	println('dtheme ${dtheme_version} — V-native adaptive theme engine & OKLab wallpaper classifier

Usage:
  dtheme [options] <command> [args...]

Options:
  -c, --config <path>     Custom config.toml path
  -p, --preset <name>     Temporarily override inspiration preset
  --no-notify             Render templates without reloading clients
  -v, --version           Print version
  -h, --help              Show this help

Commands:
  info                    Show mode, preset, strengths, wallpaper & paths
  status                  Print appearance mode (dark | light)
  dark | light | toggle   Switch appearance mode and regenerate templates
  apply [IMAGE]           Apply theme from active (or given) wallpaper
  watch                   Daemon: watch wallpaper, mode, and config changes

Themes & Wallpaper Classification:
  preset list [--json]                        List built-in & custom presets
  preset show [NAME]                          Show dark/light colors of a preset
  preset set <NAME> [--match-wallpaper]       Set preset (optionally switch to closest wallpaper)
  preset export <NAME> [OUT]                  Export preset to TOML
  classify [IMAGE|--all] [--dir D] [--json]   Classify wallpaper(s) into theme families
  match-wallpaper <NAME> [--apply] [--json]   Find closest wallpaper for theme preset

Strength & Utilities:
  strength [list|get <K>|set <K> <V>|reset]   Tune wallpaper vs preset blend (0.0..1.0)
  palette | colors                            Print cached semantic palette JSON
  templates | list                            List configured templates
  config [show|path]                          Show config.toml or path
  init [--force]                              Write default config.toml
  setup                                       Create ~/.config/theme directories
  sync-sddm [IMAGE]                           Sync wallpaper & palette to SDDM')
}

fn main() {
	mut custom_cfg := ''
	mut preset_override := ''
	mut notify := true
	mut args := []string{}

	mut i := 1
	for i < os.args.len {
		a := os.args[i]
		if a == '-h' || a == '--help' {
			print_help()
			return
		} else if a == '-v' || a == '--version' {
			println('dtheme ${dtheme_version}')
			return
		} else if a == '--no-notify' {
			notify = false
		} else if (a == '-c' || a == '--config') && i + 1 < os.args.len {
			custom_cfg = os.args[i + 1]
			i++
		} else if (a == '-p' || a == '--preset') && i + 1 < os.args.len {
			preset_override = os.args[i + 1]
			i++
		} else {
			args << a
		}
		i++
	}

	mut cfg := load_config(custom_cfg)
	cmd := if args.len > 0 { args[0] } else { 'info' }
	rest := if args.len > 1 { args[1..] } else { []string{} }

	match cmd {
		'info' {
			mode := cfg.read_mode()
			wp := detect_active_wallpaper(cfg)
			println('dtheme ${dtheme_version}')
			println('  mode:        ${mode}')
			println('  inspiration: ${cfg.inspiration}')
			println('  strengths:   surfaces=${cfg.effective_strength("surfaces"):.2f} text=${cfg.effective_strength("text"):.2f} accents=${cfg.effective_strength("accents"):.2f} semantic=${cfg.effective_strength("semantic"):.2f} ansi=${cfg.effective_strength("ansi"):.2f}')
			println('  root:        ${cfg.root_dir}')
			println('  config:      ${cfg.config_path}')
			println('  state:       ${cfg.mode_path}')
			println('  cache:       ${cfg.colors_cache}')
			println('  wallpapers:  ${cfg.wallpaper_dir}')
			println('  wallpaper:   ${if wp.len > 0 { wp } else { "(none)" }}')
		}
		'status' {
			println(cfg.read_mode())
		}
		'dark', 'light' {
			cfg.write_mode(cmd) or {
				eprintln('dtheme: ${err}')
				exit(1)
			}
			render_and_apply(cfg, preset_override, '', notify, cmd) or {
				eprintln('dtheme: ${err}')
				exit(1)
			}
		}
		'toggle' {
			next := if cfg.read_mode() == 'dark' { 'light' } else { 'dark' }
			cfg.write_mode(next) or {
				eprintln('dtheme: ${err}')
				exit(1)
			}
			render_and_apply(cfg, preset_override, '', notify, next) or {
				eprintln('dtheme: ${err}')
				exit(1)
			}
		}
		'apply' {
			wp := if rest.len > 0 { rest[0] } else { '' }
			render_and_apply(cfg, preset_override, wp, notify, '') or {
				eprintln('dtheme: ${err}')
				exit(1)
			}
		}
		'preset' {
			handle_preset(mut cfg, rest, notify)
		}
		'classify' {
			handle_classify(cfg, rest)
		}
		'match-wallpaper' {
			handle_match_wallpaper(cfg, rest, notify)
		}
		'strength' {
			handle_strength(mut cfg, rest, notify)
		}
		'palette', 'colors' {
			if txt := os.read_file(cfg.colors_cache) {
				print(txt)
			} else {
				preset := find_preset(cfg.presets_dir, cfg.inspiration) or { builtin_presets()[0] }
				pal := build_palette(cfg, preset, cfg.read_mode(), none)
				print(palette_to_json(pal))
			}
		}
		'templates', 'list' {
			println('Configured templates (${cfg.config_path}):')
			for t in cfg.templates {
				println('  ${t.name:-14} ${t.template:-24} -> ${t.target}')
			}
		}
		'config' {
			sub := if rest.len > 0 { rest[0] } else { 'show' }
			if sub == 'path' {
				println(cfg.config_path)
			} else if txt := os.read_file(cfg.config_path) {
				print(txt)
			} else {
				eprintln('dtheme: config not found at ${cfg.config_path}')
				exit(1)
			}
		}
		'setup', 'init' {
			os.mkdir_all(cfg.presets_dir) or {}
			os.mkdir_all(cfg.templates_dir) or {}
			os.mkdir_all(cfg.state_dir) or {}
			os.mkdir_all(cfg.cache_dir) or {}
			force := '--force' in rest
			if force || !os.exists(cfg.config_path) {
				p := if preset_override.len > 0 { preset_override } else { 'vercel-black' }
				default_cfg := '[theme]\ninspiration = "${p}"\nstrength = 1.00\n\n[strength]\nsurfaces = 1.00\ntext = 1.00\naccents = 0.65\nsemantic = 0.65\nansi = 0.45\n'
				atomic_write(cfg.config_path, default_cfg) or {}
			}
		}
		'sync-sddm' {
			wp := if rest.len > 0 { expand_tilde(rest[0]) } else { detect_active_wallpaper(cfg) }
			if wp.len > 0 && os.is_file(wp) && os.is_dir('/var/lib/sddm-quickshell') {
				os.cp(wp, '/var/lib/sddm-quickshell/wallpaper') or {}
			}
		}
		'watch' {
			run_watch_daemon(custom_cfg)
		}
		else {
			eprintln('dtheme: unknown command "${cmd}" (run dtheme --help)')
			exit(1)
		}
	}
}
