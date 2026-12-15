module main

import json2
import os

fn print_variant(label string, v VariantPalette) {
	println('  [${label}]')
	println('    surfaces:  bg=${v.background}  surface=${v.surface}  variant=${v.surface_variant}  fg=${v.foreground}')
	println('    accents:   primary=${v.primary}  secondary=${v.secondary}  tertiary=${v.tertiary}')
	println('    semantic:  error=${v.error}  warning=${v.warning}  success=${v.success}')
}

fn require_preset(presets_dir string, name string) ThemePreset {
	return find_preset(presets_dir, name) or {
		die('unknown preset "${name}" (run `dtheme preset list`)')
	}
}

fn handle_preset(mut cfg DthemeConfig, rest []string, notify bool) {
	sub := if rest.len > 0 { rest[0] } else { 'list' }
	match sub {
		'list' {
			presets := load_all_presets(cfg.presets_dir)
			if '--json' in rest {
				println(json2.encode(presets))
				return
			}
			println('Built-in & custom inspiration presets:')
			for preset in presets {
				mark := if preset.name == cfg.inspiration { '*' } else { ' ' }
				println('  ${mark} ${preset.name:-15} ${preset.description}')
			}
		}
		'show' {
			name := if rest.len > 1 { rest[1] } else { cfg.inspiration }
			preset := require_preset(cfg.presets_dir, name)
			kind := if preset.builtin { 'built-in' } else { 'custom' }
			println('Preset:      ${preset.name} (${kind})')
			println('Description: ${preset.description}')
			print_variant('dark', preset.dark)
			print_variant('light', preset.light)
		}
		'set' {
			cmd_preset_set(mut cfg, rest[1..], notify)
		}
		'export' {
			if rest.len < 2 {
				print_command_help('preset')
				exit(1)
			}
			preset := require_preset(cfg.presets_dir, rest[1])
			out_path := if rest.len > 2 {
				expand_tilde(rest[2])
			} else {
				os.join_path(cfg.presets_dir, '${preset.name}.toml')
			}
			atomic_write(out_path, export_preset_toml(preset)) or { die(err.msg()) }
			println('Exported ${preset.name} -> ${out_path}')
		}
		else {
			die('unknown preset subcommand "${sub}" (run `dtheme preset -h`)')
		}
	}
}

fn cmd_preset_set(mut cfg DthemeConfig, args []string, notify bool) {
	if args.len < 1 {
		print_command_help('preset')
		exit(1)
	}
	preset := require_preset(cfg.presets_dir, args[0])
	mut match_wp := false
	mut mode_override := ''
	for i := 1; i < args.len; i++ {
		flag, inline_val, has_inline := split_flag(args[i])
		match flag {
			'--match-wallpaper' {
				match_wp = true
			}
			'--mode' {
				val, next_i := read_flag_value(args, i, flag, inline_val, has_inline)
				mode_override = validate_mode(val)
				i = next_i
			}
			else {
				die('unknown flag "${args[i]}" (run `dtheme preset -h`)')
			}
		}
	}

	update_config_key(cfg.config_path, 'theme', 'inspiration', '"${preset.name}"') or {
		die('failed to update config.toml: ${err}')
	}
	cfg.inspiration = preset.name
	if cfg.effective_strength('accents') < 0.55 {
		update_config_key(cfg.config_path, 'strength', 'accents', '0.75') or {}
		cfg.strengths['accents'] = 0.75
	}
	if mode_override.len > 0 {
		cfg.write_mode(mode_override) or {}
	}

	mode := cfg.read_mode()
	mut chosen_wp := ''
	if match_wp {
		matches := find_best_wallpaper_for_preset(cfg, preset, mode, cfg.wallpaper_dir)
		if matches.len > 0 {
			chosen_wp = matches[0].wallpaper
			set_awww_wallpaper(chosen_wp)
		}
	}
	render_and_apply(cfg, preset.name, chosen_wp, notify, mode) or { die(err.msg()) }
}

fn handle_strength(mut cfg DthemeConfig, rest []string, notify bool) {
	sub := if rest.len > 0 { rest[0] } else { 'list' }
	match sub {
		'list' {
			for group in ['surfaces', 'text', 'accents', 'semantic', 'ansi'] {
				println('  ${group:-12} ${cfg.effective_strength(group):.2f}')
			}
		}
		'get' {
			if rest.len < 2 {
				print_command_help('strength')
				exit(1)
			}
			println('${cfg.effective_strength(rest[1]):.2f}')
		}
		'set' {
			if rest.len < 3 {
				print_command_help('strength')
				exit(1)
			}
			key := rest[1]
			val := clamp01(rest[2].f64())
			if key == 'global' {
				update_config_key(cfg.config_path, 'theme', 'strength', '${val:.2f}') or {}
				cfg.global_str = val
			} else {
				update_config_key(cfg.config_path, 'strength', key, '${val:.2f}') or {}
				cfg.strengths[key] = val
			}
			render_and_apply(cfg, '', '', notify, '') or {}
		}
		'reset' {
			for key, val in default_strengths() {
				update_config_key(cfg.config_path, 'strength', key, '${val:.2f}') or {}
				cfg.strengths[key] = val
			}
			render_and_apply(cfg, '', '', notify, '') or {}
		}
		else {
			die('unknown strength subcommand "${sub}" (run `dtheme strength -h`)')
		}
	}
}
