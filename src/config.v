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

	inspiration string = 'vercel-black'
	global_str  f64    = 1.00
	strengths   map[string]f64
	templates   []TemplateEntry
}

pub fn expand_tilde(p string) string {
	home := os.home_dir()
	if p == '~' {
		return home
	}
	if p.starts_with('~/') {
		return os.join_path(home, p[2..])
	}
	return p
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

pub fn load_config(custom_cfg string) DthemeConfig {
	home := os.home_dir()
	root := os.join_path(home, '.config', 'theme')
	cfg_path := if custom_cfg.len > 0 { expand_tilde(custom_cfg) } else { os.join_path(root, 'config.toml') }
	cache := os.join_path(home, '.cache', 'dtheme')

	mut cfg := DthemeConfig{
		root_dir: root
		config_path: cfg_path
		presets_dir: os.join_path(root, 'presets')
		templates_dir: os.join_path(root, 'templates')
		state_dir: os.join_path(root, 'state')
		mode_path: os.join_path(root, 'state', 'mode')
		cache_dir: cache
		colors_cache: os.join_path(cache, 'colors.json')
		wp_index_cache: os.join_path(cache, 'wallpaper-index.json')
		wallpaper_dir: os.join_path(home, 'Pictures', 'Wallpapers')
		inspiration: 'vercel-black'
		global_str: 1.00
		strengths: default_strengths()
		templates: []
	}

	txt := os.read_file(cfg_path) or { return cfg }
	mut sec := ''
	for raw_line in txt.split_into_lines() {
		line := strip_toml_comment(raw_line).trim_space()
		if line.len == 0 {
			continue
		}
		if line.starts_with('[') && line.ends_with(']') {
			sec = line[1..line.len - 1].trim_space().to_lower()
			continue
		}
		eq := line.index('=') or { continue }
		key := line[..eq].trim_space()
		val := line[eq + 1..].trim_space()

		if sec == 'theme' {
			if key == 'inspiration' {
				cfg.inspiration = unquote(val)
			} else if key == 'strength' {
				cfg.global_str = clamp01(val.f64())
			} else if key == 'wallpaper_dir' {
				cfg.wallpaper_dir = expand_tilde(unquote(val))
			}
		} else if sec == 'strength' {
			cfg.strengths[key] = clamp01(val.f64())
		} else if sec == 'templates' {
			if val.starts_with('{') && val.ends_with('}') {
				inner := val[1..val.len - 1]
				mut tpl := ''
				mut tgt := ''
				for part in inner.split(',') {
					peq := part.index('=') or { continue }
					pk := part[..peq].trim_space()
					pv := unquote(part[peq + 1..].trim_space())
					if pk == 'template' {
						tpl = pv
					} else if pk == 'target' {
						tgt = pv
					}
				}
				if tpl.len > 0 && tgt.len > 0 {
					cfg.templates << TemplateEntry{
						name: key
						template: tpl
						target: tgt
					}
				}
			}
		}
	}
	return cfg
}

fn strip_toml_comment(line string) string {
	mut in_q := false
	for i := 0; i < line.len; i++ {
		ch := line[i]
		if ch == `"` && (i == 0 || line[i - 1] != `\\`) {
			in_q = !in_q
		} else if ch == `#` && !in_q {
			return line[..i]
		}
	}
	return line
}

fn unquote(s string) string {
	t := s.trim_space()
	if t.len >= 2 && ((t.starts_with('"') && t.ends_with('"')) || (t.starts_with("'") && t.ends_with("'"))) {
		return t[1..t.len - 1]
	}
	return t
}

pub fn (cfg DthemeConfig) read_mode() string {
	m := (os.read_file(cfg.mode_path) or { 'dark' }).trim_space().to_lower()
	return if m == 'light' { 'light' } else { 'dark' }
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
	match key {
		'background', 'surface', 'surface_variant', 'outline', 'outline_variant' {
			return 'surfaces'
		}
		'foreground', 'on_surface', 'on_surface_variant' {
			return 'text'
		}
		'primary', 'secondary', 'tertiary', 'cursor' {
			return 'accents'
		}
		'error', 'warning', 'success' {
			return 'semantic'
		}
		else {
			if key.starts_with('color') {
				return 'ansi'
			}
			return 'global'
		}
	}
}

pub fn update_config_key(cfg_path string, section string, key string, value_literal string) ! {
	mut lines := []string{}
	if os.exists(cfg_path) {
		lines = (os.read_file(cfg_path) or { '' }).split_into_lines()
	}
	mut sec_start := -1
	mut sec_end := lines.len
	for i, l in lines {
		t := l.trim_space()
		if t.starts_with('[') && t.ends_with(']') {
			name := t[1..t.len - 1].trim_space().to_lower()
			if sec_start >= 0 {
				sec_end = i
				break
			}
			if name == section.to_lower() {
				sec_start = i
			}
		}
	}
	new_line := '${key} = ${value_literal}'
	if sec_start < 0 {
		if lines.len > 0 && lines.last().trim_space().len > 0 {
			lines << ''
		}
		lines << '[${section}]'
		lines << new_line
	} else {
		mut found := -1
		for i := sec_start + 1; i < sec_end; i++ {
			t := strip_toml_comment(lines[i]).trim_space()
			if t.len == 0 {
				continue
			}
			eq := t.index('=') or { continue }
			if t[..eq].trim_space() == key {
				found = i
				break
			}
		}
		if found >= 0 {
			lines[found] = new_line
		} else {
			mut insert_at := sec_end
			for insert_at > sec_start + 1 && lines[insert_at - 1].trim_space().len == 0 {
				insert_at--
			}
			lines.insert(insert_at, new_line)
		}
	}
	atomic_write(cfg_path, lines.join('\n') + '\n')!
}
