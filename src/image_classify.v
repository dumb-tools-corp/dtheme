module main

import json2
import math
import os

pub fn load_or_extract_all(cfg DthemeConfig, dir string) []WallpaperFeatures {
	mut cache := load_wallpaper_cache(cfg.wp_index_cache)
	paths := discover_wallpapers(dir)
	mut features := []WallpaperFeatures{cap: paths.len}
	mut dirty := false

	for path in paths {
		stat := os.stat(path) or { continue }
		if cached := cache.entries[path] {
			if cached.mtime == stat.mtime && cached.size == stat.size && cached.bg_hex.len > 0 {
				features << cached
				continue
			}
		}
		if feat := extract_wallpaper_features(path) {
			cache.entries[path] = feat
			features << feat
			dirty = true
		}
	}

	if dirty {
		atomic_write(cfg.wp_index_cache, json2.encode(cache, prettify: true)) or {}
	}
	return features
}

fn load_wallpaper_cache(path string) WallpaperCache {
	if txt := os.read_file(path) {
		if decoded := json2.decode[WallpaperCache](txt) {
			if decoded.version == 1 {
				return decoded
			}
		}
	}
	return WallpaperCache{
		version: 1
		entries: map[string]WallpaperFeatures{}
	}
}

fn style_bias(preset_name string, feat WallpaperFeatures, wp_accents []Oklab) f64 {
	match preset_name {
		'vercel-black' {
			return if feat.avg_chroma < 0.035 { -0.06 } else { feat.avg_chroma * 0.55 }
		}
		'gruvbox', 'ayu' {
			return if wp_accents.len > 0 && wp_accents[0].b > 0.04 { -0.025 } else { 0.0 }
		}
		'nord', 'tokyo-night' {
			return if wp_accents.len > 0 && wp_accents[0].b < -0.03 { -0.025 } else { 0.0 }
		}
		else {
			return 0.0
		}
	}
}

pub fn score_wallpaper_for_preset(feat WallpaperFeatures, preset ThemePreset, mode string) ThemeMatch {
	variant := if mode == 'light' { preset.light } else { preset.dark }
	preset_bg := parse_hex(variant.background).to_oklab()
	preset_sv := parse_hex(variant.surface_variant).to_oklab()
	preset_accents := [
		parse_hex(variant.primary).to_oklab(),
		parse_hex(variant.secondary).to_oklab(),
		parse_hex(variant.tertiary).to_oklab(),
	]

	wp_bg := parse_hex(feat.bg_hex).to_oklab()
	bg_dist := math.min(oklab_dist(wp_bg, preset_bg), oklab_dist(wp_bg, preset_sv))

	mut mode_penalty := 0.0
	if mode == 'dark' && feat.avg_l > 0.62 {
		mode_penalty = (feat.avg_l - 0.62) * 0.9
	} else if mode == 'light' && feat.avg_l < 0.42 {
		mode_penalty = (0.42 - feat.avg_l) * 0.9
	}

	wp_accents := feat.accents.map(parse_hex(it).to_oklab())
	mut accent_dist_sum := 0.0
	for target in preset_accents {
		mut best := 1.0
		for candidate in wp_accents {
			best = math.min(best, oklab_dist(target, candidate))
		}
		accent_dist_sum += best
	}
	accent_dist := accent_dist_sum / f64(preset_accents.len)

	bias := style_bias(preset.name, feat, wp_accents)
	dist := math.max(0.0, bg_dist * 0.48 + accent_dist * 0.52 + mode_penalty + bias)
	score := clamp01(math.exp(-dist * 3.1)) * 100.0

	return ThemeMatch{
		theme:      preset.name
		mode:       mode
		score:      math.round(score * 10.0) / 10.0
		distance:   math.round(dist * 1000.0) / 1000.0
		wallpaper:  feat.path
		bg_hex:     feat.bg_hex
		accent_hex: if feat.accents.len > 0 { feat.accents[0] } else { feat.bg_hex }
	}
}

pub fn classify_wallpaper(feat WallpaperFeatures, presets []ThemePreset, forced_mode string) []ThemeMatch {
	mode := if forced_mode in ['dark', 'light'] {
		forced_mode
	} else if feat.avg_l >= 0.54 {
		'light'
	} else {
		'dark'
	}
	mut matches := presets.map(score_wallpaper_for_preset(feat, it, mode))
	matches.sort(a.score > b.score)
	return matches
}

pub fn find_best_wallpaper_for_preset(cfg DthemeConfig, preset ThemePreset, mode string, dir string) []ThemeMatch {
	mut matches := load_or_extract_all(cfg, dir).map(score_wallpaper_for_preset(it, preset, mode))
	matches.sort(a.score > b.score)
	return matches
}
