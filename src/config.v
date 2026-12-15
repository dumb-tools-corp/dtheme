module main

import os

pub struct TemplateEntry {
pub mut:
	name     string
	template string
	target   string
}

pub struct DthemeConfig {
pub mut:
	root_dir       string
	config_path    string
	presets_dir    string
	templates_dir  string
	state_dir      string
	mode_path      string
	cache_dir      string
	colors_cache   string
	wp_index_cache string
	wallpaper_dir  string
	inspiration    string = 'vercel-black'
	global_str     f64    = 1.00
	strengths      map[string]f64
	templates      []TemplateEntry
}

pub fn expand_tilde(path string) string {
	if path == '~' {
		return os.home_dir()
	}
	return if path.starts_with('~/') { os.join_path(os.home_dir(), path[2..]) } else { path }
}

pub fn atomic_write(path string, content string) ! {
	dir := os.dir(path)
	if dir.len > 0 && !os.is_dir(dir) {
		os.mkdir_all(dir)!
	}
	tmp := '${path}.tmp.${os.getpid()}'
	os.write_file(tmp, content)!
	os.mv(tmp, path)!
}

pub fn default_strengths() map[string]f64 {
	return {
		'surfaces': 1.00
		'text':     1.00
		'accents':  0.55
		'semantic': 0.65
		'ansi':     0.45
	}
}

pub fn default_config_toml(preset string) string {
	return '[theme]\ninspiration = "${preset}"\nstrength = 1.00\nwallpaper_dir = "~/Pictures/Wallpapers"\n\n[strength]\nsurfaces = 1.00\ntext = 1.00\naccents = 0.65\nsemantic = 0.65\nansi = 0.45\n\n[templates]\n'
}

pub fn ensure_default_config(cfg DthemeConfig, preset string, force bool) {
	os.mkdir_all(cfg.presets_dir) or {}
	os.mkdir_all(cfg.templates_dir) or {}
	os.mkdir_all(cfg.state_dir) or {}
	os.mkdir_all(cfg.cache_dir) or {}
	if force || !os.exists(cfg.config_path) {
		name := if preset.len > 0 { preset } else { 'vercel-black' }
		atomic_write(cfg.config_path, default_config_toml(name)) or {}
	}
}

pub fn load_config(custom_cfg string) DthemeConfig {
	home := os.home_dir()
	root := os.join_path(home, '.config', 'dtheme')
	cache := os.join_path(home, '.cache', 'dtheme')
	cfg_path := if custom_cfg.len > 0 {
		expand_tilde(custom_cfg)
	} else {
		os.join_path(root, 'config.toml')
	}

	mut cfg := DthemeConfig{
		root_dir:       root
		config_path:    cfg_path
		presets_dir:    os.join_path(root, 'presets')
		templates_dir:  os.join_path(root, 'templates')
		state_dir:      os.join_path(root, 'state')
		mode_path:      os.join_path(root, 'state', 'mode')
		cache_dir:      cache
		colors_cache:   os.join_path(cache, 'colors.json')
		wp_index_cache: os.join_path(cache, 'wallpaper-index.json')
		wallpaper_dir:  os.join_path(home, 'Pictures', 'Wallpapers')
		strengths:      default_strengths()
	}

	if custom_cfg.len == 0 && !os.exists(cfg_path) {
		ensure_default_config(cfg, cfg.inspiration, false)
	}

	content := os.read_file(cfg_path) or { return cfg }
	mut section := ''
	for raw_line in content.split_into_lines() {
		line := strip_toml_comment(raw_line).trim_space()
		if line.len == 0 {
			continue
		}
		if line.starts_with('[') && line.ends_with(']') {
			section = line[1..line.len - 1].trim_space().to_lower()
			continue
		}
		key, val := split_kv(line) or { continue }
		match section {
			'theme' {
				match key {
					'inspiration' { cfg.inspiration = unquote(val) }
					'strength' { cfg.global_str = clamp01(val.f64()) }
					'wallpaper_dir' { cfg.wallpaper_dir = expand_tilde(unquote(val)) }
					else {}
				}
			}
			'strength' {
				cfg.strengths[key] = clamp01(val.f64())
			}
			'templates' {
				if entry := parse_template_entry(key, val) {
					cfg.templates << entry
				}
			}
			else {}
		}
	}
	return cfg
}

fn parse_template_entry(name string, raw string) ?TemplateEntry {
	if !raw.starts_with('{') || !raw.ends_with('}') {
		return none
	}
	mut tpl := ''
	mut target := ''
	for part in raw[1..raw.len - 1].split(',') {
		k, v := split_kv(part) or { continue }
		match k {
			'template' { tpl = unquote(v) }
			'target' { target = unquote(v) }
			else {}
		}
	}
	if tpl.len == 0 || target.len == 0 {
		return none
	}
	return TemplateEntry{
		name:     name
		template: tpl
		target:   target
	}
}

fn split_kv(line string) ?(string, string) {
	eq := line.index('=') or { return none }
	return line[..eq].trim_space(), line[eq + 1..].trim_space()
}

fn strip_toml_comment(line string) string {
	mut in_quotes := false
	for i, ch in line {
		if ch == `"` && (i == 0 || line[i - 1] != `\\`) {
			in_quotes = !in_quotes
		} else if ch == `#` && !in_quotes {
			return line[..i]
		}
	}
	return line
}

fn unquote(s string) string {
	trimmed := s.trim_space()
	if trimmed.len >= 2
		&& ((trimmed.starts_with('"') && trimmed.ends_with('"')) || (trimmed.starts_with("'") && trimmed.ends_with("'"))) {
		return trimmed[1..trimmed.len - 1]
	}
	return trimmed
}

pub fn (cfg DthemeConfig) read_mode() string {
	mode := (os.read_file(cfg.mode_path) or { 'dark' }).trim_space().to_lower()
	return if mode == 'light' { 'light' } else { 'dark' }
}

pub fn (cfg DthemeConfig) write_mode(mode string) ! {
	clean := if mode == 'light' { 'light' } else { 'dark' }
	atomic_write(cfg.mode_path, '${clean}\n')!
}

pub fn (cfg DthemeConfig) effective_strength(key string) f64 {
	if key in cfg.strengths {
		return cfg.strengths[key]
	}
	group := strength_group_for(key)
	if group in cfg.strengths {
		return cfg.strengths[group]
	}
	return cfg.global_str
}

pub fn strength_group_for(key string) string {
	return match key {
		'background', 'surface', 'surface_variant', 'outline', 'outline_variant' { 'surfaces' }
		'foreground', 'on_surface', 'on_surface_variant' { 'text' }
		'primary', 'secondary', 'tertiary', 'cursor' { 'accents' }
		'error', 'warning', 'success' { 'semantic' }
		else { if key.starts_with('color') { 'ansi' } else { 'global' } }
	}
}

pub fn update_config_key(cfg_path string, section string, key string, value_literal string) ! {
	mut lines := if os.exists(cfg_path) {
		(os.read_file(cfg_path) or { '' }).split_into_lines()
	} else {
		[]string{}
	}

	target_sec := section.to_lower()
	mut sec_start := -1
	mut sec_end := lines.len
	for i, raw in lines {
		trimmed := raw.trim_space()
		if trimmed.starts_with('[') && trimmed.ends_with(']') {
			name := trimmed[1..trimmed.len - 1].trim_space().to_lower()
			if sec_start >= 0 {
				sec_end = i
				break
			}
			if name == target_sec {
				sec_start = i
			}
		}
	}

	entry := '${key} = ${value_literal}'
	if sec_start < 0 {
		if lines.len > 0 && lines.last().trim_space().len > 0 {
			lines << ''
		}
		lines << '[${section}]'
		lines << entry
		atomic_write(cfg_path, lines.join('\n') + '\n')!
		return
	}

	for i in (sec_start + 1) .. sec_end {
		cleaned := strip_toml_comment(lines[i]).trim_space()
		k, _ := split_kv(cleaned) or { continue }
		if k == key {
			lines[i] = entry
			atomic_write(cfg_path, lines.join('\n') + '\n')!
			return
		}
	}

	mut insert_at := sec_end
	for insert_at > sec_start + 1 && lines[insert_at - 1].trim_space().len == 0 {
		insert_at--
	}
	lines.insert(insert_at, entry)
	atomic_write(cfg_path, lines.join('\n') + '\n')!
}
