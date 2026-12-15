module main

import os

fn cmd_info(cfg DthemeConfig) {
	wp := detect_active_wallpaper(cfg)
	println('dtheme ${dtheme_version}')
	println('  mode:        ${cfg.read_mode()}')
	println('  inspiration: ${cfg.inspiration}')
	println('  strengths:   surfaces=${cfg.effective_strength('surfaces'):.2f} text=${cfg.effective_strength('text'):.2f} accents=${cfg.effective_strength('accents'):.2f} semantic=${cfg.effective_strength('semantic'):.2f} ansi=${cfg.effective_strength('ansi'):.2f}')
	println('  root:        ${cfg.root_dir}')
	println('  config:      ${cfg.config_path}')
	println('  state:       ${cfg.mode_path}')
	println('  cache:       ${cfg.colors_cache}')
	println('  wallpapers:  ${cfg.wallpaper_dir}')
	println('  wallpaper:   ${if wp.len > 0 { wp } else { '(none)' }}')
}

fn cmd_set_mode(cfg DthemeConfig, mode string, opts GlobalOptions) {
	cfg.write_mode(mode) or { die(err.msg()) }
	render_and_apply(cfg, opts.preset_override, '', opts.notify, mode) or { die(err.msg()) }
}

fn cmd_apply(cfg DthemeConfig, rest []string, opts GlobalOptions) {
	wp := if rest.len > 0 { rest[0] } else { '' }
	render_and_apply(cfg, opts.preset_override, wp, opts.notify, '') or { die(err.msg()) }
}

fn cmd_palette(cfg DthemeConfig) {
	if cached := os.read_file(cfg.colors_cache) {
		print(cached)
		return
	}
	preset := find_preset(cfg.presets_dir, cfg.inspiration) or { builtin_presets()[0] }
	print(palette_to_json(build_palette(cfg, preset, cfg.read_mode(), none)))
}

fn cmd_templates(cfg DthemeConfig) {
	println('Configured templates (${cfg.config_path}):')
	for t in cfg.templates {
		println('  ${t.name:-14} ${t.template:-24} -> ${t.target}')
	}
}

fn cmd_config(cfg DthemeConfig, rest []string) {
	sub := if rest.len > 0 { rest[0] } else { 'show' }
	match sub {
		'path' {
			println(cfg.config_path)
		}
		'show' {
			content := os.read_file(cfg.config_path) or { die('config not found at ${cfg.config_path}') }
			print(content)
		}
		else {
			die('unknown config subcommand "${sub}" (expected "show" or "path")')
		}
	}
}
