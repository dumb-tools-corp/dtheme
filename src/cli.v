module main

struct GlobalOptions {
mut:
	config_path     string
	preset_override string
	notify          bool = true
	show_help       bool
	show_version    bool
	args            []string
}

@[noreturn]
fn die(msg string) {
	eprintln('dtheme: ${msg}')
	exit(1)
}

fn split_flag(arg string) (string, string, bool) {
	if eq := arg.index('=') {
		return arg[..eq], arg[eq + 1..], true
	}
	return arg, '', false
}

fn read_flag_value(args []string, i int, flag string, inline_val string, has_inline bool) (string, int) {
	if has_inline {
		if inline_val.len == 0 {
			die('missing value for ${flag}')
		}
		return inline_val, i
	}
	if i + 1 >= args.len || args[i + 1].starts_with('-') {
		die('missing value for ${flag}')
	}
	return args[i + 1], i + 1
}

fn validate_mode(mode string) string {
	clean := mode.trim_space().to_lower()
	if clean !in ['dark', 'light'] {
		die('invalid mode "${mode}" (expected "dark" or "light")')
	}
	return clean
}

fn parse_global_options(argv []string) GlobalOptions {
	mut opts := GlobalOptions{}
	for i := 1; i < argv.len; i++ {
		flag, inline_val, has_inline := split_flag(argv[i])
		match flag {
			'-h', '--help' {
				opts.show_help = true
			}
			'-v', '--version' {
				opts.show_version = true
			}
			'--no-notify' {
				opts.notify = false
			}
			'-c', '--config' {
				opts.config_path, i = read_flag_value(argv, i, flag, inline_val, has_inline)
			}
			'-p', '--preset' {
				opts.preset_override, i = read_flag_value(argv, i, flag, inline_val, has_inline)
			}
			else {
				opts.args << argv[i]
			}
		}
	}
	return opts
}

fn print_help() {
	println('dtheme ${dtheme_version} — V-native adaptive theme engine & OKLab wallpaper classifier')
	println('')
	println('Usage:')
	println('  dtheme [options] <command> [args...]')
	println('')
	println('Options:')
	println('  -c, --config <path>     Custom config.toml path')
	println('  -p, --preset <name>     Temporarily override inspiration preset')
	println('  --no-notify             Render templates without reloading clients')
	println('  -v, --version           Print version')
	println('  -h, --help              Show help (use `dtheme <cmd> -h` for command help)')
	println('')
	println('Commands:')
	println('  info                    Show mode, preset, strengths, wallpaper & paths')
	println('  status                  Print appearance mode (dark | light)')
	println('  dark | light | toggle   Switch appearance mode and regenerate templates')
	println('  apply [IMAGE]           Apply theme from active (or given) wallpaper')
	println('  watch                   Daemon: watch wallpaper, mode, and config changes')
	println('  help [COMMAND]          Show help for dtheme or a specific command')
	println('')
	println('Themes & Wallpaper Classification:')
	println('  preset <subcommand>     Manage presets (list | show | set | export)')
	println('  classify [IMAGE|--all]  Classify wallpaper(s) into theme families')
	println('  match-wallpaper <NAME>  Find closest wallpaper for a theme preset')
	println('')
	println('Strength & Utilities:')
	println('  strength <subcommand>   Tune wallpaper vs preset blend (list | get | set | reset)')
	println('  palette | colors        Print cached semantic palette JSON')
	println('  templates | list        List configured templates')
	println('  config [show|path]      Show config.toml or its resolved path')
	println('  init [--force]          Write default config.toml')
}

fn print_command_help(cmd string) {
	match cmd {
		'preset' {
			println('Usage:')
			println('  dtheme preset list [--json]')
			println('  dtheme preset show [NAME]')
			println('  dtheme preset set <NAME> [--match-wallpaper] [--mode dark|light]')
			println('  dtheme preset export <NAME> [OUT]')
		}
		'classify' {
			println('Usage:')
			println('  dtheme classify [IMAGE] [--mode dark|light] [--json]')
			println('  dtheme classify --all [--dir DIR] [--mode dark|light] [--json]')
		}
		'match-wallpaper' {
			println('Usage:')
			println('  dtheme match-wallpaper <PRESET> [--mode dark|light] [--dir DIR] [--apply] [--json]')
		}
		'strength' {
			println('Usage:')
			println('  dtheme strength [list]')
			println('  dtheme strength get <KEY>')
			println('  dtheme strength set <KEY> <0.0..1.0>')
			println('  dtheme strength reset')
		}
		'apply' {
			println('Usage:')
			println('  dtheme apply [IMAGE] [-p PRESET] [--no-notify]')
		}
		'config' {
			println('Usage:')
			println('  dtheme config [show|path]')
		}
		'init', 'setup' {
			println('Usage:')
			println('  dtheme init [--force] [-p PRESET]')
		}
		else {
			print_help()
		}
	}
}
