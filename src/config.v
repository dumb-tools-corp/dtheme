module main

import os

pub struct TemplateEntry { pub mut: name string template string target string }
struct TomlKv { sec string key string val string }

pub struct DthemeConfig {
pub mut:
	root_dir string config_path string presets_dir string templates_dir string state_dir string mode_path string
	cache_dir string colors_cache string wp_index_cache string wallpaper_dir string
	inspiration string = 'vercel-black'
	global_str  f64    = 1.00
	strengths   map[string]f64
	templates   []TemplateEntry
}

pub fn expand_tilde(path string) string { return if path == '~' { os.home_dir() } else if path.starts_with('~/') { os.join_path(os.home_dir(), path[2..]) } else { path } }
pub fn atomic_write(path string, content string) ! {
	dir := os.dir(path)
	if dir.len > 0 && !os.is_dir(dir) { os.mkdir_all(dir)! }
	tmp := '${path}.tmp.${os.getpid()}'
	os.write_file(tmp, content)!
	os.mv(tmp, path)!
}
pub fn default_strengths() map[string]f64 { return {'surfaces': 1.00, 'text': 1.00, 'accents': 0.55, 'semantic': 0.65, 'ansi': 0.45} }

pub fn ensure_default_config(cfg DthemeConfig, preset string, force bool) {
	for d in [cfg.presets_dir, cfg.templates_dir, cfg.state_dir, cfg.cache_dir] { os.mkdir_all(d) or {} }
	if force || !os.exists(cfg.config_path) {
		name := if preset.len > 0 { preset } else { 'vercel-black' }
		atomic_write(cfg.config_path, '[theme]\ninspiration = "${name}"\nstrength = 1.00\nwallpaper_dir = "~/Pictures/Wallpapers"\n\n[strength]\nsurfaces = 1.00\ntext = 1.00\naccents = 0.65\nsemantic = 0.65\nansi = 0.45\n\n[templates]\n') or {}
	}
}

fn parse_toml_kvs(content string) []TomlKv {
	mut out, mut sec := []TomlKv{cap: 32}, ''
	for raw in content.split_into_lines() {
		line := strip_toml_comment(raw).trim_space()
		if line.len == 0 { continue }
		if line.starts_with('[') && line.ends_with(']') { sec = line[1..line.len - 1].trim_space().to_lower(); continue }
		k, v := split_kv(line) or { continue }
		out << TomlKv{sec, k, v}
	}
	return out
}

pub fn load_config(custom_cfg string) DthemeConfig {
	home := os.home_dir()
	root, cache := os.join_path(home, '.config', 'dtheme'), os.join_path(home, '.cache', 'dtheme')
	cfg_path := if custom_cfg.len > 0 { expand_tilde(custom_cfg) } else { os.join_path(root, 'config.toml') }
	mut cfg := DthemeConfig{
		root_dir: root, config_path: cfg_path, presets_dir: os.join_path(root, 'presets'), templates_dir: os.join_path(root, 'templates')
		state_dir: os.join_path(root, 'state'), mode_path: os.join_path(root, 'state', 'mode'), cache_dir: cache
		colors_cache: os.join_path(cache, 'colors.json'), wp_index_cache: os.join_path(cache, 'wallpaper-index.json')
		wallpaper_dir: os.join_path(home, 'Pictures', 'Wallpapers'), strengths: default_strengths()
	}
	if custom_cfg.len == 0 && !os.exists(cfg_path) { ensure_default_config(cfg, cfg.inspiration, false) }
	for kv in parse_toml_kvs(os.read_file(cfg_path) or { return cfg }) {
		match kv.sec {
			'theme' {
				match kv.key {
					'inspiration' { cfg.inspiration = unquote(kv.val) }
					'strength' { cfg.global_str = clamp01(kv.val.f64()) }
					'wallpaper_dir' { cfg.wallpaper_dir = expand_tilde(unquote(kv.val)) }
					else {}
				}
			}
			'strength' { cfg.strengths[kv.key] = clamp01(kv.val.f64()) }
			'templates' {
				if kv.val.starts_with('{') && kv.val.ends_with('}') {
					mut tpl, mut target := '', ''
					for part in kv.val[1..kv.val.len - 1].split(',') {
						k, v := split_kv(part) or { continue }
						if k == 'template' { tpl = unquote(v) } else if k == 'target' { target = unquote(v) }
					}
					if tpl.len > 0 && target.len > 0 { cfg.templates << TemplateEntry{kv.key, tpl, target} }
				}
			}
			else {}
		}
	}
	return cfg
}

fn split_kv(line string) ?(string, string) { eq := line.index('=') or { return none }; return line[..eq].trim_space(), line[eq + 1..].trim_space() }
fn strip_toml_comment(line string) string {
	mut in_q := false
	for i, ch in line { if ch == `"` && (i == 0 || line[i - 1] != `\\`) { in_q = !in_q } else if ch == `#` && !in_q { return line[..i] } }
	return line
}
fn unquote(s string) string {
	t := s.trim_space()
	return if t.len >= 2 && ((t[0] == `"` && t[t.len - 1] == `"`) || (t[0] == `'` && t[t.len - 1] == `'`)) { t[1..t.len - 1] } else { t }
}
pub fn (cfg DthemeConfig) read_mode() string { return if (os.read_file(cfg.mode_path) or { 'dark' }).trim_space().to_lower() == 'light' { 'light' } else { 'dark' } }
pub fn (cfg DthemeConfig) write_mode(mode string) ! { atomic_write(cfg.mode_path, if mode == 'light' { 'light\n' } else { 'dark\n' })! }

pub fn (cfg DthemeConfig) effective_strength(key string) f64 {
	if key in cfg.strengths { return cfg.strengths[key] }
	group := match key {
		'background', 'surface', 'surface_variant', 'outline', 'outline_variant' { 'surfaces' }
		'foreground', 'on_surface', 'on_surface_variant' { 'text' }
		'primary', 'secondary', 'tertiary', 'cursor' { 'accents' }
		'error', 'warning', 'success' { 'semantic' }
		else { if key.starts_with('color') { 'ansi' } else { 'global' } }
	}
	return cfg.strengths[group] or { cfg.global_str }
}

pub fn update_config_key(cfg_path string, section string, key string, value_literal string) ! {
	mut lines := (os.read_file(cfg_path) or { '' }).split_into_lines()
	target_sec, entry := section.to_lower(), '${key} = ${value_literal}'
	mut sec_start, mut sec_end := -1, lines.len
	for i, raw in lines {
		t := raw.trim_space()
		if t.starts_with('[') && t.ends_with(']') {
			if sec_start >= 0 { sec_end = i; break }
			if t[1..t.len - 1].trim_space().to_lower() == target_sec { sec_start = i }
		}
	}
	if sec_start < 0 {
		if lines.len > 0 && lines.last().trim_space().len > 0 { lines << '' }
		lines << ['[${section}]', entry]
	} else {
		mut replaced := false
		for i in (sec_start + 1) .. sec_end {
			k, _ := split_kv(strip_toml_comment(lines[i]).trim_space()) or { continue }
			if k == key { lines[i] = entry; replaced = true; break }
		}
		if !replaced {
			mut at := sec_end
			for at > sec_start + 1 && lines[at - 1].trim_space().len == 0 { at-- }
			lines.insert(at, entry)
		}
	}
	atomic_write(cfg_path, lines.join('\n') + '\n')!
}
