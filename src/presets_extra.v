module main

fn builtin_presets_extra() []ThemePreset {
	return [
		ThemePreset{
			name: 'kanagawa'
			description: 'Hokusai Great Wave inspired Kanagawa Wave (dark) and Lotus (light)'
			builtin: true
			dark: VariantPalette{
				background: '#1f1f28', foreground: '#dcd7ba', surface: '#16161d', on_surface: '#dcd7ba'
				surface_variant: '#2a2a37', on_surface_variant: '#c8c093', outline: '#727169', outline_variant: '#363646'
				primary: '#7e9cd8', secondary: '#957fb8', tertiary: '#7aa89f'
				error: '#c34043', warning: '#dca561', success: '#76946a'
			}
			light: VariantPalette{
				background: '#f2ecbc', foreground: '#545464', surface: '#f8f3d4', on_surface: '#43436c'
				surface_variant: '#e7dba0', on_surface_variant: '#716e61', outline: '#8a8980', outline_variant: '#d5cea3'
				primary: '#4d699b', secondary: '#624c83', tertiary: '#597b75'
				error: '#c84053', warning: '#cc6d00', success: '#6f894e'
			}
		},
		ThemePreset{
			name: 'everforest'
			description: 'Comfortable forest-green medium contrast Everforest Dark & Light'
			builtin: true
			dark: VariantPalette{
				background: '#2d353b', foreground: '#d3c6aa', surface: '#272e33', on_surface: '#d3c6aa'
				surface_variant: '#343f44', on_surface_variant: '#9da9a0', outline: '#7a8478', outline_variant: '#475258'
				primary: '#a7c080', secondary: '#83c092', tertiary: '#d699b6'
				error: '#e67e80', warning: '#dbbc7f', success: '#a7c080'
			}
			light: VariantPalette{
				background: '#fdf6e3', foreground: '#5c6a72', surface: '#f4f0d9', on_surface: '#5c6a72'
				surface_variant: '#efebd4', on_surface_variant: '#829181', outline: '#939f91', outline_variant: '#e0dcc7'
				primary: '#8da101', secondary: '#35a77c', tertiary: '#df69ba'
				error: '#f85552', warning: '#dfa000', success: '#8da101'
			}
		},
		ThemePreset{
			name: 'one-dark'
			description: 'Atom One Dark & One Light balanced developer palette'
			builtin: true
			dark: VariantPalette{
				background: '#282c34', foreground: '#abb2bf', surface: '#21252b', on_surface: '#dcdfe4'
				surface_variant: '#2c313a', on_surface_variant: '#828997', outline: '#5c6370', outline_variant: '#3e4451'
				primary: '#61afef', secondary: '#c678dd', tertiary: '#56b6c2'
				error: '#e06c75', warning: '#e5c07b', success: '#98c379'
			}
			light: VariantPalette{
				background: '#fafafa', foreground: '#383a42', surface: '#ffffff', on_surface: '#383a42'
				surface_variant: '#eaeaeb', on_surface_variant: '#696c77', outline: '#a0a1a7', outline_variant: '#d3d4d8'
				primary: '#4078f2', secondary: '#a626a4', tertiary: '#0184bc'
				error: '#e45649', warning: '#c18401', success: '#50a14f'
			}
		},
		ThemePreset{
			name: 'solarized'
			description: 'Precision CIELAB Solarized Dark & Light'
			builtin: true
			dark: VariantPalette{
				background: '#002b36', foreground: '#93a1a1', surface: '#073642', on_surface: '#eee8d5'
				surface_variant: '#0b4250', on_surface_variant: '#839496', outline: '#586e75', outline_variant: '#1b505e'
				primary: '#268bd2', secondary: '#2aa198', tertiary: '#b58900'
				error: '#dc322f', warning: '#cb4b16', success: '#859900'
			}
			light: VariantPalette{
				background: '#fdf6e3', foreground: '#586e75', surface: '#eee8d5', on_surface: '#073642'
				surface_variant: '#e5dec9', on_surface_variant: '#657b83', outline: '#93a1a1', outline_variant: '#d6cfb9'
				primary: '#268bd2', secondary: '#2aa198', tertiary: '#b58900'
				error: '#dc322f', warning: '#cb4b16', success: '#859900'
			}
		},
		ThemePreset{
			name: 'monokai'
			description: 'Vibrant classic Monokai Pro charcoal & neon accents'
			builtin: true
			dark: VariantPalette{
				background: '#272822', foreground: '#f8f8f2', surface: '#1e1f1c', on_surface: '#f8f8f2'
				surface_variant: '#383830', on_surface_variant: '#cfcfc2', outline: '#75715e', outline_variant: '#49483e'
				primary: '#f92672', secondary: '#a6e22e', tertiary: '#66d9ef'
				error: '#f92672', warning: '#fd971f', success: '#a6e22e'
			}
			light: VariantPalette{
				background: '#fafaf7', foreground: '#272822', surface: '#ffffff', on_surface: '#272822'
				surface_variant: '#efefe9', on_surface_variant: '#75715e', outline: '#908d7b', outline_variant: '#dcdcd2'
				primary: '#d81b60', secondary: '#689f38', tertiary: '#0097a7'
				error: '#d81b60', warning: '#e65100', success: '#558b2f'
			}
		},
		ThemePreset{
			name: 'ayu'
			description: 'Clean warm-gold Ayu Mirage/Dark & Ayu Light'
			builtin: true
			dark: VariantPalette{
				background: '#0d1017', foreground: '#bfbdb6', surface: '#131721', on_surface: '#e6e1cf'
				surface_variant: '#1b202b', on_surface_variant: '#8a9199', outline: '#565b66', outline_variant: '#262c3a'
				primary: '#ffb454', secondary: '#39bae6', tertiary: '#d2a6ff'
				error: '#f07178', warning: '#ffb454', success: '#aad94c'
			}
			light: VariantPalette{
				background: '#fafafa', foreground: '#5c6166', surface: '#ffffff', on_surface: '#2f3439'
				surface_variant: '#f0f1f3', on_surface_variant: '#8a9199', outline: '#a0a6ac', outline_variant: '#dcdfe4'
				primary: '#ff9940', secondary: '#399ee6', tertiary: '#a37acc'
				error: '#f07171', warning: '#f2ae49', success: '#86b300'
			}
		},
		ThemePreset{
			name: 'oxocarbon'
			description: 'IBM Carbon inspired deep obsidian with magenta & cyan pops'
			builtin: true
			dark: VariantPalette{
				background: '#161616', foreground: '#f2f4f8', surface: '#1e1e1e', on_surface: '#ffffff'
				surface_variant: '#262626', on_surface_variant: '#dde1e6', outline: '#525252', outline_variant: '#393939'
				primary: '#ee5396', secondary: '#33b1ff', tertiary: '#be95ff'
				error: '#ff7eb6', warning: '#f1c21b', success: '#42be65'
			}
			light: VariantPalette{
				background: '#ffffff', foreground: '#161616', surface: '#f4f4f4', on_surface: '#161616'
				surface_variant: '#e0e0e0', on_surface_variant: '#525252', outline: '#8d8d8d', outline_variant: '#c6c6c6'
				primary: '#ee5396', secondary: '#0f62fe', tertiary: '#8a3ffc'
				error: '#da1e28', warning: '#f1c21b', success: '#198038'
			}
		},
	]
}
