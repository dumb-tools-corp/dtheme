module main

import json2
import os

struct GlobalOptions {
mut:
	config_path string preset_override string notify bool = true show_help bool show_version bool args []string
}

struct CmdFlags { mut: as_json bool do_apply bool match_wp bool dir string mode string target string }

@[noreturn]
fn die(msg string) { eprintln('dtheme: ${msg}'); exit(1) }

fn split_flag(arg string) (string, string, bool) { if eq := arg.index('=') { return arg[..eq], arg[eq + 1..], true }; return arg, '', false }
fn read_flag_value(args []string, i int, flag string, inline_val string, has_inline bool) (string, int) {
	if has_inline { if inline_val.len == 0 { die('missing value for ${flag}') }; return inline_val, i }
	if i + 1 >= args.len || args[i + 1].starts_with('-') { die('missing value for ${flag}') }
	return args[i + 1], i + 1
}
fn validate_mode(mode string) string {
	clean := mode.trim_space().to_lower()
	if clean !in ['dark', 'light'] { die('invalid mode "${mode}" (expected "dark" or "light")') }
	return clean
}

fn parse_global_options(argv []string) GlobalOptions {
	mut opts := GlobalOptions{}
	for i := 1; i < argv.len; i++ {
		flag, iv, hi := split_flag(argv[i])
		match flag {
			'-h', '--help' { opts.show_help = true }
			'-v', '--version' { opts.show_version = true }
			'--no-notify' { opts.notify = false }
			'-c', '--config' { opts.config_path, i = read_flag_value(argv, i, flag, iv, hi) }
			'-p', '--preset' { opts.preset_override, i = read_flag_value(argv, i, flag, iv, hi) }
			else { opts.args << argv[i] }
		}
	}
	return opts
}

fn parse_cmd_flags(args []string, cmd string, default_dir string, default_mode string, allow_pos bool) CmdFlags {
	mut f := CmdFlags{dir: default_dir, mode: default_mode}
	for i := 0; i < args.len; i++ {
		flag, iv, hi := split_flag(args[i])
		match flag {
			'--json' { if cmd in ['classify', 'match-wallpaper'] { f.as_json = true } else { die('unknown flag "${args[i]}" (run `dtheme ${cmd} -h`)') } }
			'--all' { if cmd == 'classify' { f.target = '' } else { die('unknown flag "${args[i]}" (run `dtheme ${cmd} -h`)') } }
			'--apply' { if cmd == 'match-wallpaper' { f.do_apply = true } else { die('unknown flag "${args[i]}" (run `dtheme ${cmd} -h`)') } }
			'--match-wallpaper' { if cmd == 'preset' { f.match_wp = true } else { die('unknown flag "${args[i]}" (run `dtheme ${cmd} -h`)') } }
			'--dir' {
				if cmd !in ['classify', 'match-wallpaper'] { die('unknown flag "${args[i]}" (run `dtheme ${cmd} -h`)') }
				val, ni := read_flag_value(args, i, flag, iv, hi); f.dir, i = expand_tilde(val), ni
			}
			'--mode' {
				val, ni := read_flag_value(args, i, flag, iv, hi); f.mode, i = validate_mode(val), ni
			}
			else {
				if !allow_pos || args[i].starts_with('-') { die('unknown flag "${args[i]}" (run `dtheme ${cmd} -h`)') }
				f.target = expand_tilde(args[i])
			}
		}
	}
	return f
}

fn print_help() {
	println('dtheme ${dtheme_version} — V-native adaptive theme engine & OKLab wallpaper classifier\n\nUsage:\n  dtheme [options] <command> [args...]\n\nOptions:\n  -c, --config <path>     Custom config.toml path\n  -p, --preset <name>     Temporarily override inspiration preset\n  --no-notify             Render templates without reloading clients\n  -v, --version           Print version\n  -h, --help              Show help (use `dtheme <cmd> -h` for command help)\n\nCommands:\n  info                    Show mode, preset, strengths, wallpaper & paths\n  status                  Print appearance mode (dark | light)\n  dark | light | toggle   Switch appearance mode and regenerate templates\n  apply [IMAGE]           Apply theme from active (or given) wallpaper\n  watch                   Daemon: watch wallpaper, mode, and config changes\n  help [COMMAND]          Show help for dtheme or a specific command\n\nThemes & Wallpaper Classification:\n  preset <subcommand>     Manage presets (list | show | set | export)\n  classify [IMAGE|--all]  Classify wallpaper(s) into theme families\n  match-wallpaper <NAME>  Find closest wallpaper for a theme preset\n\nStrength & Utilities:\n  strength <subcommand>   Tune wallpaper vs preset blend (list | get | set | reset)\n  palette | colors        Print cached semantic palette JSON\n  templates | list        List configured templates\n  config [show|path]      Show config.toml or its resolved path\n  init [--force]          Write default config.toml')
}

fn print_command_help(cmd string) {
	msg := match cmd {
		'preset' { 'Usage:\n  dtheme preset list [--json]\n  dtheme preset show [NAME]\n  dtheme preset set <NAME> [--match-wallpaper] [--mode dark|light]\n  dtheme preset export <NAME> [OUT]' }
		'classify' { 'Usage:\n  dtheme classify [IMAGE] [--mode dark|light] [--json]\n  dtheme classify --all [--dir DIR] [--mode dark|light] [--json]' }
		'match-wallpaper' { 'Usage:\n  dtheme match-wallpaper <PRESET> [--mode dark|light] [--dir DIR] [--apply] [--json]' }
		'strength' { 'Usage:\n  dtheme strength [list]\n  dtheme strength get <KEY>\n  dtheme strength set <KEY> <0.0..1.0>\n  dtheme strength reset' }
		'apply' { 'Usage:\n  dtheme apply [IMAGE] [-p PRESET] [--no-notify]' }
		'config' { 'Usage:\n  dtheme config [show|path]' }
		'init', 'setup' { 'Usage:\n  dtheme init [--force] [-p PRESET]' }
		else { print_help(); return }
	}
	println(msg)
}

fn require_preset(presets_dir string, name string) ThemePreset { return find_preset(presets_dir, name) or { die('unknown preset "${name}" (run `dtheme preset list`)') } }
fn cmd_info(cfg DthemeConfig) {
	wp := detect_active_wallpaper(cfg)
	println('dtheme ${dtheme_version}\n  mode:        ${cfg.read_mode()}\n  inspiration: ${cfg.inspiration}\n  strengths:   surfaces=${cfg.effective_strength('surfaces'):.2f} text=${cfg.effective_strength('text'):.2f} accents=${cfg.effective_strength('accents'):.2f} semantic=${cfg.effective_strength('semantic'):.2f} ansi=${cfg.effective_strength('ansi'):.2f}\n  root:        ${cfg.root_dir}\n  config:      ${cfg.config_path}\n  state:       ${cfg.mode_path}\n  cache:       ${cfg.colors_cache}\n  wallpapers:  ${cfg.wallpaper_dir}\n  wallpaper:   ${if wp.len > 0 { wp } else { '(none)' }}')
}

fn handle_preset(mut cfg DthemeConfig, rest []string, notify bool) {
	sub := if rest.len > 0 { rest[0] } else { 'list' }
	match sub {
		'list' {
			presets := load_all_presets(cfg.presets_dir)
			if '--json' in rest { println(json2.encode(presets)); return }
			println('Built-in & custom inspiration presets:')
			for p in presets { println('  ${if p.name == cfg.inspiration { '*' } else { ' ' }} ${p.name:-15} ${p.description}') }
		}
		'show' {
			p := require_preset(cfg.presets_dir, if rest.len > 1 { rest[1] } else { cfg.inspiration })
			println('Preset:      ${p.name} (${if p.builtin { 'built-in' } else { 'custom' }})\nDescription: ${p.description}')
			for label, v in {'dark': p.dark, 'light': p.light} {
				println('  [${label}]\n    surfaces:  bg=${v.background}  surface=${v.surface}  variant=${v.surface_variant}  fg=${v.foreground}\n    accents:   primary=${v.primary}  secondary=${v.secondary}  tertiary=${v.tertiary}\n    semantic:  error=${v.error}  warning=${v.warning}  success=${v.success}')
			}
		}
		'set' {
			if rest.len < 2 { print_command_help('preset'); exit(1) }
			preset := require_preset(cfg.presets_dir, rest[1])
			f := parse_cmd_flags(rest[2..], 'preset', cfg.wallpaper_dir, '', false)
			update_config_key(cfg.config_path, 'theme', 'inspiration', '"${preset.name}"') or { die('failed to update config.toml: ${err}') }
			cfg.inspiration = preset.name
			if cfg.effective_strength('accents') < 0.55 {
				update_config_key(cfg.config_path, 'strength', 'accents', '0.75') or {}; cfg.strengths['accents'] = 0.75
			}
			if f.mode.len > 0 { cfg.write_mode(f.mode) or {} }
			mode := cfg.read_mode()
			mut chosen_wp := ''
			if f.match_wp {
				matches := find_best_wallpaper_for_preset(cfg, preset, mode, cfg.wallpaper_dir)
				if matches.len > 0 { chosen_wp = matches[0].wallpaper; set_awww_wallpaper(chosen_wp) }
			}
			render_and_apply(cfg, preset.name, chosen_wp, notify, mode) or { die(err.msg()) }
		}
		'export' {
			if rest.len < 2 { print_command_help('preset'); exit(1) }
			p := require_preset(cfg.presets_dir, rest[1])
			out := if rest.len > 2 { expand_tilde(rest[2]) } else { os.join_path(cfg.presets_dir, '${p.name}.toml') }
			atomic_write(out, export_preset_toml(p)) or { die(err.msg()) }
			println('Exported ${p.name} -> ${out}')
		}
		else { die('unknown preset subcommand "${sub}" (run `dtheme preset -h`)') }
	}
}

fn handle_strength(mut cfg DthemeConfig, rest []string, notify bool) {
	sub := if rest.len > 0 { rest[0] } else { 'list' }
	match sub {
		'list' { for g in ['surfaces', 'text', 'accents', 'semantic', 'ansi'] { println('  ${g:-12} ${cfg.effective_strength(g):.2f}') } }
		'get' { if rest.len < 2 { print_command_help('strength'); exit(1) }; println('${cfg.effective_strength(rest[1]):.2f}') }
		'set' {
			if rest.len < 3 { print_command_help('strength'); exit(1) }
			key, val := rest[1], clamp01(rest[2].f64())
			if key == 'global' { update_config_key(cfg.config_path, 'theme', 'strength', '${val:.2f}') or {}; cfg.global_str = val }
			else { update_config_key(cfg.config_path, 'strength', key, '${val:.2f}') or {}; cfg.strengths[key] = val }
			render_and_apply(cfg, '', '', notify, '') or {}
		}
		'reset' {
			for key, val in default_strengths() { update_config_key(cfg.config_path, 'strength', key, '${val:.2f}') or {}; cfg.strengths[key] = val }
			render_and_apply(cfg, '', '', notify, '') or {}
		}
		else { die('unknown strength subcommand "${sub}" (run `dtheme strength -h`)') }
	}
}
