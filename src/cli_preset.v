module main

import json2
import os

fn handle_preset(mut cfg DthemeConfig, rest []string, notify bool) {
	sub := if rest.len > 0 { rest[0] } else { 'list' }
	presets := load_all_presets(cfg.presets_dir)
	match sub {
		'list' {
			if '--json' in rest {
				println(json2.encode(presets))
				return
			}
			println('Built-in & custom inspiration presets:')
			for p in presets {
				mark := if p.name == cfg.inspiration { '*' } else { ' ' }
				println('  ${mark} ${p.name:-15} ${p.description}')
			}
		}
		'show' {
			name := if rest.len > 1 { rest[1] } else { cfg.inspiration }
			p := find_preset(cfg.presets_dir, name) or {
				eprintln('dtheme: unknown preset "${name}"')
				exit(1)
			}
			println('Preset:      ${p.name} (${if p.builtin { "built-in" } else { "custom" }})')
			println('Description: ${p.description}')
			println('  [dark]')
			println('    surfaces:  bg=${p.dark.background}  surface=${p.dark.surface}  variant=${p.dark.surface_variant}  fg=${p.dark.foreground}')
			println('    accents:   primary=${p.dark.primary}  secondary=${p.dark.secondary}  tertiary=${p.dark.tertiary}')
			println('    semantic:  error=${p.dark.error}  warning=${p.dark.warning}  success=${p.dark.success}')
			println('  [light]')
			println('    surfaces:  bg=${p.light.background}  surface=${p.light.surface}  variant=${p.light.surface_variant}  fg=${p.light.foreground}')
			println('    accents:   primary=${p.light.primary}  secondary=${p.light.secondary}  tertiary=${p.light.tertiary}')
			println('    semantic:  error=${p.light.error}  warning=${p.light.warning}  success=${p.light.success}')
		}
		'set' {
			if rest.len < 2 {
				eprintln('Usage: dtheme preset set <NAME> [--match-wallpaper] [--mode dark|light]')
				exit(1)
			}
			name := rest[1]
			p := find_preset(cfg.presets_dir, name) or {
				eprintln('dtheme: unknown preset "${name}"')
				exit(1)
			}
			mut match_wp := false
			mut mode_override := ''
			for k := 2; k < rest.len; k++ {
				if rest[k] == '--match-wallpaper' {
					match_wp = true
				} else if rest[k] == '--mode' && k + 1 < rest.len {
					mode_override = rest[k + 1]
					k++
				}
			}
			update_config_key(cfg.config_path, 'theme', 'inspiration', '"${p.name}"') or {
				eprintln('dtheme: failed to update config.toml: ${err}')
				exit(1)
			}
			cfg.inspiration = p.name
			if cfg.effective_strength('accents') < 0.55 {
				update_config_key(cfg.config_path, 'strength', 'accents', '0.75') or {}
				cfg.strengths['accents'] = 0.75
			}
			if mode_override == 'dark' || mode_override == 'light' {
				cfg.write_mode(mode_override) or {}
			}
			mode := cfg.read_mode()
			mut chosen_wp := ''
			if match_wp {
				matches := find_best_wallpaper_for_preset(cfg, p, mode, cfg.wallpaper_dir)
				if matches.len > 0 {
					chosen_wp = matches[0].wallpaper
					set_awww_wallpaper(chosen_wp)
				}
			}
			render_and_apply(cfg, p.name, chosen_wp, notify, mode) or {
				eprintln('dtheme: ${err}')
				exit(1)
			}
		}
		'export' {
			if rest.len < 2 {
				eprintln('Usage: dtheme preset export <NAME> [OUT]')
				exit(1)
			}
			p := find_preset(cfg.presets_dir, rest[1]) or {
				eprintln('dtheme: unknown preset "${rest[1]}"')
				exit(1)
			}
			out_path := if rest.len > 2 { expand_tilde(rest[2]) } else { os.join_path(cfg.presets_dir, '${p.name}.toml') }
			atomic_write(out_path, export_preset_toml(p)) or {
				eprintln('dtheme: ${err}')
				exit(1)
			}
			println('Exported ${p.name} -> ${out_path}')
		}
		else {
			eprintln('dtheme: unknown preset subcommand "${sub}"')
			exit(1)
		}
	}
}

fn handle_strength(mut cfg DthemeConfig, rest []string, notify bool) {
	sub := if rest.len > 0 { rest[0] } else { 'list' }
	match sub {
		'list' {
			for k in ['surfaces', 'text', 'accents', 'semantic', 'ansi'] {
				println('  ${k:-12} ${cfg.effective_strength(k):.2f}')
			}
		}
		'get' {
			if rest.len < 2 {
				exit(1)
			}
			println('${cfg.effective_strength(rest[1]):.2f}')
		}
		'set' {
			if rest.len < 3 {
				eprintln('Usage: dtheme strength set <KEY> <0.0..1.0>')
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
			for k, v in default_strengths() {
				update_config_key(cfg.config_path, 'strength', k, '${v:.2f}') or {}
				cfg.strengths[k] = v
			}
			render_and_apply(cfg, '', '', notify, '') or {}
		}
		else {
			eprintln('dtheme: unknown strength subcommand "${sub}"')
			exit(1)
		}
	}
}
