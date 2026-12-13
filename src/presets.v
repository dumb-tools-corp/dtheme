module main

pub struct VariantPalette {
pub mut:
	background         string
	foreground         string
	surface            string
	on_surface         string
	surface_variant    string
	on_surface_variant string
	outline            string
	outline_variant    string
	primary            string
	secondary          string
	tertiary           string
	error              string
	warning            string
	success            string
}

pub struct ThemePreset {
pub mut:
	name        string
	description string
	builtin     bool
	dark        VariantPalette
	light       VariantPalette
}

pub fn builtin_presets() []ThemePreset {
	mut list := builtin_presets_core()
	list << builtin_presets_extra()
	return list
}

fn builtin_presets_core() []ThemePreset {
	return [
		ThemePreset{
			name: 'vercel-black'
			description: 'Pure pitch-black Vercel Geist surfaces with crisp high-contrast accents'
			builtin: true
			dark: VariantPalette{
				background: '#050505', foreground: '#ededed', surface: '#0a0a0a', on_surface: '#fafafa'
				surface_variant: '#141414', on_surface_variant: '#a1a1aa', outline: '#52525b', outline_variant: '#262626'
				primary: '#0070f3', secondary: '#7928ca', tertiary: '#2dd4bf'
				error: '#ff4d4f', warning: '#f5a623', success: '#22c55e'
			}
			light: VariantPalette{
				background: '#fafafa', foreground: '#09090b', surface: '#ffffff', on_surface: '#09090b'
				surface_variant: '#f4f4f5', on_surface_variant: '#52525b', outline: '#71717a', outline_variant: '#e4e4e7'
				primary: '#0070f3', secondary: '#7928ca', tertiary: '#0d9488'
				error: '#dc2626', warning: '#d97706', success: '#16a34a'
			}
		},
		ThemePreset{
			name: 'nord'
			description: 'Arctic north-bluish Polar Night, Snow Storm, Frost & Aurora palette'
			builtin: true
			dark: VariantPalette{
				background: '#2e3440', foreground: '#eceff4', surface: '#343b48', on_surface: '#eceff4'
				surface_variant: '#3b4252', on_surface_variant: '#d8dee9', outline: '#616e88', outline_variant: '#434c5e'
				primary: '#88c0d0', secondary: '#81a1c1', tertiary: '#b48ead'
				error: '#bf616a', warning: '#ebcb8b', success: '#a3be8c'
			}
			light: VariantPalette{
				background: '#eceff4', foreground: '#2e3440', surface: '#f5f7fa', on_surface: '#2e3440'
				surface_variant: '#e5e9f0', on_surface_variant: '#4c566a', outline: '#7b88a1', outline_variant: '#d8dee9'
				primary: '#5e81ac', secondary: '#81a1c1', tertiary: '#b48ead'
				error: '#bf616a', warning: '#d08770', success: '#7c9a65'
			}
		},
		ThemePreset{
			name: 'catppuccin'
			description: 'Soothing pastel Catppuccin Mocha (dark) and Latte (light)'
			builtin: true
			dark: VariantPalette{
				background: '#1e1e2e', foreground: '#cdd6f4', surface: '#181825', on_surface: '#cdd6f4'
				surface_variant: '#313244', on_surface_variant: '#a6adc8', outline: '#6c7086', outline_variant: '#45475a'
				primary: '#cba6f7', secondary: '#89b4fa', tertiary: '#94e2d5'
				error: '#f38ba8', warning: '#f9e2af', success: '#a6e3a1'
			}
			light: VariantPalette{
				background: '#eff1f5', foreground: '#4c4f69', surface: '#e6e9ef', on_surface: '#4c4f69'
				surface_variant: '#ccd0da', on_surface_variant: '#6c6f85', outline: '#8c8fa1', outline_variant: '#bcc0cc'
				primary: '#8839ef', secondary: '#1e66f5', tertiary: '#179299'
				error: '#d20f39', warning: '#df8e1d', success: '#40a02b'
			}
		},
		ThemePreset{
			name: 'tokyo-night'
			description: 'Deep indigo neon Tokyo Night (dark) and Tokyo Day (light)'
			builtin: true
			dark: VariantPalette{
				background: '#1a1b26', foreground: '#c0caf5', surface: '#16161e', on_surface: '#c0caf5'
				surface_variant: '#24283b', on_surface_variant: '#9aa5ce', outline: '#565f89', outline_variant: '#2f3549'
				primary: '#7aa2f7', secondary: '#bb9af7', tertiary: '#7dcfff'
				error: '#f7768e', warning: '#e0af68', success: '#9ece6a'
			}
			light: VariantPalette{
				background: '#e1e2e7', foreground: '#3760bf', surface: '#eef0f6', on_surface: '#1f2335'
				surface_variant: '#d5d6db', on_surface_variant: '#6172b0', outline: '#8990b3', outline_variant: '#c4c8da'
				primary: '#2e7de9', secondary: '#9854f1', tertiary: '#007197'
				error: '#f52a65', warning: '#8c6c3e', success: '#587539'
			}
		},
		ThemePreset{
			name: 'gruvbox'
			description: 'Warm retro groove Gruvbox Dark & Light'
			builtin: true
			dark: VariantPalette{
				background: '#282828', foreground: '#ebdbb2', surface: '#32302f', on_surface: '#fbf1c7'
				surface_variant: '#3c3836', on_surface_variant: '#bdae93', outline: '#7c6f64', outline_variant: '#504945'
				primary: '#d79921', secondary: '#fe8019', tertiary: '#83a598'
				error: '#fb4934', warning: '#fabd2f', success: '#b8bb26'
			}
			light: VariantPalette{
				background: '#fbf1c7', foreground: '#3c3836', surface: '#f2e5bc', on_surface: '#282828'
				surface_variant: '#ebdbb2', on_surface_variant: '#665c54', outline: '#928374', outline_variant: '#d5c4a1'
				primary: '#b57614', secondary: '#af3a03', tertiary: '#076678'
				error: '#9d0006', warning: '#b57614', success: '#79740e'
			}
		},
		ThemePreset{
			name: 'rose-pine'
			description: 'All natural pine, faux fur and Soho vibes (Main / Dawn)'
			builtin: true
			dark: VariantPalette{
				background: '#191724', foreground: '#e0def4', surface: '#1f1d2e', on_surface: '#e0def4'
				surface_variant: '#26233a', on_surface_variant: '#908caa', outline: '#6e6a86', outline_variant: '#403d52'
				primary: '#ebbcba', secondary: '#c4a7e7', tertiary: '#9ccfd8'
				error: '#eb6f92', warning: '#f6c177', success: '#31748f'
			}
			light: VariantPalette{
				background: '#faf4ed', foreground: '#575279', surface: '#fffaf3', on_surface: '#575279'
				surface_variant: '#f2e9e1', on_surface_variant: '#797593', outline: '#9893a5', outline_variant: '#dfdad9'
				primary: '#d7827e', secondary: '#907aa9', tertiary: '#56949f'
				error: '#b4637a', warning: '#ea9d34', success: '#286983'
			}
		},
		ThemePreset{
			name: 'dracula'
			description: 'Classic high-contrast Dracula dark and Alucard light palette'
			builtin: true
			dark: VariantPalette{
				background: '#282a36', foreground: '#f8f8f2', surface: '#21222c', on_surface: '#f8f8f2'
				surface_variant: '#343746', on_surface_variant: '#bd93f9', outline: '#6272a4', outline_variant: '#44475a'
				primary: '#bd93f9', secondary: '#ff79c6', tertiary: '#8be9fd'
				error: '#ff5555', warning: '#f1fa8c', success: '#50fa7b'
			}
			light: VariantPalette{
				background: '#f8f8f2', foreground: '#282a36', surface: '#ffffff', on_surface: '#282a36'
				surface_variant: '#ececf4', on_surface_variant: '#6272a4', outline: '#7b84a8', outline_variant: '#d6d7e6'
				primary: '#7c3aed', secondary: '#db2777', tertiary: '#0891b2'
				error: '#dc2626', warning: '#ca8a04', success: '#16a34a'
			}
		},
	]
}
