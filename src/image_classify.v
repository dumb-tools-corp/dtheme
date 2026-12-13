module main

import json2
import math
import os

pub fn load_or_extract_all(cfg DthemeConfig, dir string) []WallpaperFeatures {
	mut cache := WallpaperCache{
		version: 1
		entries: map[string]WallpaperFeatures{}
	}
	if txt := os.read_file(cfg.wp_index_cache) {
		if decoded := json2.decode[WallpaperCache](txt) {
			if decoded.version == 1 {
				cache = decoded
			}
		}
	}

	paths := discover_wallpapers(dir)
	mut out := []WallpaperFeatures{cap: paths.len}
	mut dirty := false

	for p in paths {
		st := os.stat(p) or { continue }
		if p in cache.entries {
			cached := cache.entries[p]
			if cached.mtime == st.mtime && cached.size == st.size && cached.bg_hex.len > 0 {
				out << cached
				continue
			}
		}
		if feat := extract_wallpaper_features(p) {
			cache.entries[p] = feat
			out << feat
			dirty = true
		}
	}

	if dirty {
		encoded := json2.encode(cache, prettify: true)
		atomic_write(cfg.wp_index_cache, encoded) or {}
	}
	return out
}

pub fn score_wallpaper_for_preset(feat WallpaperFeatures, preset ThemePreset, mode string) ThemeMatch {
	vp := if mode == 'light' { preset.light } else { preset.dark }
	p_bg := parse_hex(vp.background).to_oklab()
	p_sv := parse_hex(vp.surface_variant).to_oklab()
	p_acc := [
		parse_hex(vp.primary).to_oklab(),
		parse_hex(vp.secondary).to_oklab(),
		parse_hex(vp.tertiary).to_oklab(),
	]

	wp_bg := parse_hex(feat.bg_hex).to_oklab()
	d_bg1 := oklab_dist(wp_bg, p_bg)
	d_bg2 := oklab_dist(wp_bg, p_sv)
	d_bg := if d_bg1 < d_bg2 { d_bg1 } else { d_bg2 }

	mut mode_pen := 0.0
	if mode == 'dark' && feat.avg_l > 0.62 {
		mode_pen = (feat.avg_l - 0.62) * 0.9
	} else if mode == 'light' && feat.avg_l < 0.42 {
		mode_pen = (0.42 - feat.avg_l) * 0.9
	}

	mut wp_acc := []Oklab{cap: feat.accents.len}
	for hx in feat.accents {
		wp_acc << parse_hex(hx).to_oklab()
	}

	mut acc_sum := 0.0
	for pa in p_acc {
		mut best := 1.0
		for wa in wp_acc {
			d := oklab_dist(pa, wa)
			if d < best {
				best = d
			}
		}
		acc_sum += best
	}
	d_acc := acc_sum / f64(p_acc.len)

	mut style_adj := 0.0
	if preset.name == 'vercel-black' {
		if feat.avg_chroma < 0.035 {
			style_adj = -0.06
		} else {
			style_adj = feat.avg_chroma * 0.55
		}
	} else if preset.name == 'gruvbox' || preset.name == 'ayu' {
		if wp_acc.len > 0 && wp_acc[0].b > 0.04 {
			style_adj = -0.025
		}
	} else if preset.name == 'nord' || preset.name == 'tokyo-night' {
		if wp_acc.len > 0 && wp_acc[0].b < -0.03 {
			style_adj = -0.025
		}
	}

	dist := math.max(0.0, d_bg * 0.48 + d_acc * 0.52 + mode_pen + style_adj)
	score := clamp01(math.exp(-dist * 3.1)) * 100.0

	return ThemeMatch{
		theme: preset.name
		mode: mode
		score: math.round(score * 10.0) / 10.0
		distance: math.round(dist * 1000.0) / 1000.0
		wallpaper: feat.path
		bg_hex: feat.bg_hex
		accent_hex: if feat.accents.len > 0 { feat.accents[0] } else { feat.bg_hex }
	}
}

pub fn classify_wallpaper(feat WallpaperFeatures, presets []ThemePreset, forced_mode string) []ThemeMatch {
	mode := if forced_mode == 'dark' || forced_mode == 'light' {
		forced_mode
	} else if feat.avg_l >= 0.54 {
		'light'
	} else {
		'dark'
	}
	mut matches := []ThemeMatch{cap: presets.len}
	for p in presets {
		matches << score_wallpaper_for_preset(feat, p, mode)
	}
	matches.sort_with_compare(fn (a &ThemeMatch, b &ThemeMatch) int {
		if a.score > b.score {
			return -1
		}
		if a.score < b.score {
			return 1
		}
		return 0
	})
	return matches
}

pub fn find_best_wallpaper_for_preset(cfg DthemeConfig, preset ThemePreset, mode string, dir string) []ThemeMatch {
	feats := load_or_extract_all(cfg, dir)
	mut matches := []ThemeMatch{cap: feats.len}
	for f in feats {
		matches << score_wallpaper_for_preset(f, preset, mode)
	}
	matches.sort_with_compare(fn (a &ThemeMatch, b &ThemeMatch) int {
		if a.score > b.score {
			return -1
		}
		if a.score < b.score {
			return 1
		}
		return 0
	})
	return matches
}
