module main

import os

const dtheme_version = '2.0.1'

fn main() {
	opts := parse_global_options(os.args)
	if opts.show_version {
		println('dtheme ${dtheme_version}')
		return
	}

	cmd := if opts.args.len > 0 { opts.args[0] } else { 'info' }
	rest := if opts.args.len > 1 { opts.args[1..] } else { []string{} }

	if opts.show_help {
		if opts.args.len > 0 {
			print_command_help(cmd)
		} else {
			print_help()
		}
		return
	}
	if cmd == 'help' {
		if rest.len > 0 {
			print_command_help(rest[0])
		} else {
			print_help()
		}
		return
	}

	mut cfg := load_config(opts.config_path)
	match cmd {
		'info' { cmd_info(cfg) }
		'status' { println(cfg.read_mode()) }
		'dark', 'light' { cmd_set_mode(cfg, cmd, opts) }
		'toggle' { cmd_set_mode(cfg, if cfg.read_mode() == 'dark' { 'light' } else { 'dark' }, opts) }
		'apply' { cmd_apply(cfg, rest, opts) }
		'preset' { handle_preset(mut cfg, rest, opts.notify) }
		'classify' { handle_classify(cfg, rest) }
		'match-wallpaper' { handle_match_wallpaper(cfg, rest, opts.notify) }
		'strength' { handle_strength(mut cfg, rest, opts.notify) }
		'palette', 'colors' { cmd_palette(cfg) }
		'templates', 'list' { cmd_templates(cfg) }
		'config' { cmd_config(cfg, rest) }
		'setup', 'init' { ensure_default_config(cfg, opts.preset_override, '--force' in rest) }
		'watch' { run_watch_daemon(opts.config_path) }
		else { die('unknown command "${cmd}" (run `dtheme --help`)') }
	}
}
