module main

import os
import strings

pub struct VariantPalette {
pub mut:
	background string foreground string surface string on_surface string surface_variant string on_surface_variant string
	outline string outline_variant string primary string secondary string tertiary string error string warning string success string
}

pub struct ThemePreset {
pub mut:
	name string description string builtin bool dark VariantPalette light VariantPalette
}

struct PresetRow { name string desc string dark string light string }

const builtin_preset_rows = [
	PresetRow{'vercel-black', 'Pure pitch-black Vercel Geist surfaces with crisp high-contrast accents', '#050505#ededed#0a0a0a#fafafa#141414#a1a1aa#52525b#262626#0070f3#7928ca#2dd4bf#ff4d4f#f5a623#22c55e', '#fafafa#09090b#ffffff#09090b#f4f4f5#52525b#71717a#e4e4e7#0070f3#7928ca#0d9488#dc2626#d97706#16a34a'},
	PresetRow{'nord', 'Arctic north-bluish Polar Night, Snow Storm, Frost & Aurora palette', '#2e3440#eceff4#343b48#eceff4#3b4252#d8dee9#616e88#434c5e#88c0d0#81a1c1#b48ead#bf616a#ebcb8b#a3be8c', '#eceff4#2e3440#f5f7fa#2e3440#e5e9f0#4c566a#7b88a1#d8dee9#5e81ac#81a1c1#b48ead#bf616a#d08770#7c9a65'},
	PresetRow{'catppuccin', 'Soothing pastel Catppuccin Mocha (dark) and Latte (light)', '#1e1e2e#cdd6f4#181825#cdd6f4#313244#a6adc8#6c7086#45475a#cba6f7#89b4fa#94e2d5#f38ba8#f9e2af#a6e3a1', '#eff1f5#4c4f69#e6e9ef#4c4f69#ccd0da#6c6f85#8c8fa1#bcc0cc#8839ef#1e66f5#179299#d20f39#df8e1d#40a02b'},
	PresetRow{'tokyo-night', 'Deep indigo neon Tokyo Night (dark) and Tokyo Day (light)', '#1a1b26#c0caf5#16161e#c0caf5#24283b#9aa5ce#565f89#2f3549#7aa2f7#bb9af7#7dcfff#f7768e#e0af68#9ece6a', '#e1e2e7#3760bf#eef0f6#1f2335#d5d6db#6172b0#8990b3#c4c8da#2e7de9#9854f1#007197#f52a65#8c6c3e#587539'},
	PresetRow{'gruvbox', 'Warm retro groove Gruvbox Dark & Light', '#282828#ebdbb2#32302f#fbf1c7#3c3836#bdae93#7c6f64#504945#d79921#fe8019#83a598#fb4934#fabd2f#b8bb26', '#fbf1c7#3c3836#f2e5bc#282828#ebdbb2#665c54#928374#d5c4a1#b57614#af3a03#076678#9d0006#b57614#79740e'},
	PresetRow{'rose-pine', 'All natural pine, faux fur and Soho vibes (Main / Dawn)', '#191724#e0def4#1f1d2e#e0def4#26233a#908caa#6e6a86#403d52#ebbcba#c4a7e7#9ccfd8#eb6f92#f6c177#31748f', '#faf4ed#575279#fffaf3#575279#f2e9e1#797593#9893a5#dfdad9#d7827e#907aa9#56949f#b4637a#ea9d34#286983'},
	PresetRow{'dracula', 'Classic high-contrast Dracula dark and Alucard light palette', '#282a36#f8f8f2#21222c#f8f8f2#343746#bd93f9#6272a4#44475a#bd93f9#ff79c6#8be9fd#ff5555#f1fa8c#50fa7b', '#f8f8f2#282a36#ffffff#282a36#ececf4#6272a4#7b84a8#d6d7e6#7c3aed#db2777#0891b2#dc2626#ca8a04#16a34a'},
	PresetRow{'kanagawa', 'Hokusai Great Wave inspired Kanagawa Wave (dark) and Lotus (light)', '#1f1f28#dcd7ba#16161d#dcd7ba#2a2a37#c8c093#727169#363646#7e9cd8#957fb8#7aa89f#c34043#dca561#76946a', '#f2ecbc#545464#f8f3d4#43436c#e7dba0#716e61#8a8980#d5cea3#4d699b#624c83#597b75#c84053#cc6d00#6f894e'},
	PresetRow{'everforest', 'Comfortable forest-green medium contrast Everforest Dark & Light', '#2d353b#d3c6aa#272e33#d3c6aa#343f44#9da9a0#7a8478#475258#a7c080#83c092#d699b6#e67e80#dbbc7f#a7c080', '#fdf6e3#5c6a72#f4f0d9#5c6a72#efebd4#829181#939f91#e0dcc7#8da101#35a77c#df69ba#f85552#dfa000#8da101'},
	PresetRow{'one-dark', 'Atom One Dark & One Light balanced developer palette', '#282c34#abb2bf#21252b#dcdfe4#2c313a#828997#5c6370#3e4451#61afef#c678dd#56b6c2#e06c75#e5c07b#98c379', '#fafafa#383a42#ffffff#383a42#eaeaeb#696c77#a0a1a7#d3d4d8#4078f2#a626a4#0184bc#e45649#c18401#50a14f'},
	PresetRow{'solarized', 'Precision CIELAB Solarized Dark & Light', '#002b36#93a1a1#073642#eee8d5#0b4250#839496#586e75#1b505e#268bd2#2aa198#b58900#dc322f#cb4b16#859900', '#fdf6e3#586e75#eee8d5#073642#e5dec9#657b83#93a1a1#d6cfb9#268bd2#2aa198#b58900#dc322f#cb4b16#859900'},
	PresetRow{'monokai', 'Vibrant classic Monokai Pro charcoal & neon accents', '#272822#f8f8f2#1e1f1c#f8f8f2#383830#cfcfc2#75715e#49483e#f92672#a6e22e#66d9ef#f92672#fd971f#a6e22e', '#fafaf7#272822#ffffff#272822#efefe9#75715e#908d7b#dcdcd2#d81b60#689f38#0097a7#d81b60#e65100#558b2f'},
	PresetRow{'ayu', 'Clean warm-gold Ayu Mirage/Dark & Ayu Light', '#0d1017#bfbdb6#131721#e6e1cf#1b202b#8a9199#565b66#262c3a#ffb454#39bae6#d2a6ff#f07178#ffb454#aad94c', '#fafafa#5c6166#ffffff#2f3439#f0f1f3#8a9199#a0a6ac#dcdfe4#ff9940#399ee6#a37acc#f07171#f2ae49#86b300'},
	PresetRow{'oxocarbon', 'IBM Carbon inspired deep obsidian with magenta & cyan pops', '#161616#f2f4f8#1e1e1e#ffffff#262626#dde1e6#525252#393939#ee5396#33b1ff#be95ff#ff7eb6#f1c21b#42be65', '#ffffff#161616#f4f4f4#161616#e0e0e0#525252#8d8d8d#c6c6c6#ee5396#0f62fe#8a3ffc#da1e28#f1c21b#198038'},
]

fn parse_variant(s string) VariantPalette {
	return VariantPalette{s[0..7], s[7..14], s[14..21], s[21..28], s[28..35], s[35..42], s[42..49], s[49..56], s[56..63], s[63..70], s[70..77], s[77..84], s[84..91], s[91..98]}
}

fn row_to_preset(r PresetRow) ThemePreset { return ThemePreset{r.name, r.desc, true, parse_variant(r.dark), parse_variant(r.light)} }
pub fn default_preset() ThemePreset { return row_to_preset(builtin_preset_rows[0]) }

pub fn load_all_presets(presets_dir string) []ThemePreset {
	mut presets := []ThemePreset{cap: builtin_preset_rows.len + 4}
	for r in builtin_preset_rows { presets << row_to_preset(r) }
	for name in (os.ls(presets_dir) or { return presets }) {
		if !name.ends_with('.toml') { continue }
		custom := load_custom_preset(os.join_path(presets_dir, name)) or { continue }
		mut replaced := false
		for i, existing in presets {
			if existing.name == custom.name { presets[i] = custom; replaced = true; break }
		}
		if !replaced { presets << custom }
	}
	return presets
}

pub fn find_preset(presets_dir string, name string) ?ThemePreset {
	target := name.trim_space().to_lower()
	for f in (os.ls(presets_dir) or { []string{} }) {
		if !f.ends_with('.toml') { continue }
		if custom := load_custom_preset(os.join_path(presets_dir, f)) {
			if custom.name.to_lower() == target { return custom }
		}
	}
	for r in builtin_preset_rows {
		if r.name == target { return row_to_preset(r) }
	}
	return none
}

fn load_custom_preset(path string) !ThemePreset {
	content := os.read_file(path)!
	base := os.file_name(path).all_before_last('.toml')
	mut p := default_preset()
	p.name, p.description, p.builtin = base, 'Custom preset (${base})', false
	for kv in parse_toml_kvs(content) {
		val := unquote(kv.val)
		match kv.sec {
			'', 'meta' {
				if kv.key == 'name' && val.len > 0 { p.name = val } else if kv.key == 'description' { p.description = val }
			}
			'dark' { apply_variant_kv(mut p.dark, kv.key, val) }
			'light' { apply_variant_kv(mut p.light, kv.key, val) }
			else {}
		}
	}
	return p
}

fn apply_variant_kv(mut v VariantPalette, key string, val string) {
	$for f in VariantPalette.fields {
		if f.name == key { v.$(f.name) = val; return }
	}
}

fn format_variant_toml(section string, v VariantPalette) string {
	mut sb := strings.new_builder(320)
	sb.write_string('[${section}]')
	$for f in VariantPalette.fields {
		val := v.$(f.name)
		sb.write_string('\n${f.name} = "${val}"')
	}
	return sb.str()
}

pub fn export_preset_toml(p ThemePreset) string {
	return '# dtheme preset: ${p.name}\nname = "${p.name}"\ndescription = "${p.description}"\n\n${format_variant_toml('dark', p.dark)}\n\n${format_variant_toml('light', p.light)}\n'
}
