module main

import math
import os
import stbi

#pkgconfig libwebp
#include <webp/decode.h>

fn C.WebPDecodeRGB(data &u8, data_size uint, width &int, height &int) &u8
fn C.WebPFree(ptr voidptr)

const hue_bin_count = 18
const lightness_buckets = 10
const max_accents = 4
const min_accent_distance = 0.085

pub struct WallpaperFeatures {
pub mut:
	path       string
	mtime      i64
	size       u64
	avg_l      f64
	avg_chroma f64
	bg_hex     string
	accents    []string
}

pub struct ThemeMatch {
pub mut:
	theme      string
	mode       string
	score      f64
	distance   f64
	wallpaper  string
	bg_hex     string
	accent_hex string
}

struct WallpaperCache {
mut:
	version int = 1
	entries map[string]WallpaperFeatures
}

struct HueBin {
mut:
	weight f64
	sum_l  f64
	sum_a  f64
	sum_b  f64
}

pub fn is_wallpaper_file(path string) bool {
	ext := os.file_ext(path).to_lower()
	return ext in ['.png', '.jpg', '.jpeg', '.webp', '.bmp']
}

pub fn discover_wallpapers(dir string) []string {
	mut found := []string{}
	root := expand_tilde(dir)
	if !os.is_dir(root) {
		return found
	}
	walk_wallpapers(root, mut found)
	found.sort()
	return found
}

fn walk_wallpapers(dir string, mut out []string) {
	entries := os.ls(dir) or { return }
	for name in entries {
		if name.starts_with('.') {
			continue
		}
		full := os.join_path(dir, name)
		if os.is_dir(full) {
			walk_wallpapers(full, mut out)
		} else if os.is_file(full) && is_wallpaper_file(full) {
			out << full
		}
	}
}

fn stride_sample_rgb(data &u8, width int, height int) []Rgb {
	step_x := if width > 48 { width / 48 } else { 1 }
	step_y := if height > 48 { height / 48 } else { 1 }
	mut pixels := []Rgb{cap: 2500}
	for y := 0; y < height; y += step_y {
		for x := 0; x < width; x += step_x {
			idx := (y * width + x) * 3
			unsafe {
				pixels << Rgb{data[idx], data[idx + 1], data[idx + 2]}
			}
		}
	}
	return pixels
}

fn decode_webp_rgb(path string) ![]Rgb {
	bytes := os.read_bytes(path)!
	if bytes.len == 0 {
		return error('empty webp file ${path}')
	}
	mut width := 0
	mut height := 0
	data := C.WebPDecodeRGB(bytes.data, uint(bytes.len), &width, &height)
	if data == unsafe { nil } || width <= 0 || height <= 0 {
		if data != unsafe { nil } {
			C.WebPFree(data)
		}
		return error('failed to decode webp ${path}')
	}
	defer {
		C.WebPFree(data)
	}
	return stride_sample_rgb(data, width, height)
}

fn sample_pixels_rgb(path string) ![]Rgb {
	if os.file_ext(path).to_lower() == '.webp' {
		return decode_webp_rgb(path)
	}
	if img := stbi.load(path, desired_channels: 3) {
		defer {
			img.free()
		}
		if img.width > 0 && img.height > 0 {
			return stride_sample_rgb(unsafe { img.data }, img.width, img.height)
		}
	}
	return decode_webp_rgb(path) or { return error('failed to decode image ${path}') }
}

fn lightness_bucket(l f64) int {
	return int(math.clamp(l * f64(lightness_buckets), 0.0, f64(lightness_buckets - 1)))
}

fn estimate_background(samples []Oklab, hist []int, avg_l f64) Oklab {
	mut dominant := 0
	for i in 1 .. hist.len {
		if hist[i] > hist[dominant] {
			dominant = i
		}
	}
	mut weight_sum := 0.0
	mut sum_l := 0.0
	mut sum_a := 0.0
	mut sum_b := 0.0
	for sample in samples {
		if math.abs(lightness_bucket(sample.l) - dominant) <= 1 {
			weight := 1.0 / (1.0 + sample.chroma() * 6.0)
			weight_sum += weight
			sum_l += sample.l * weight
			sum_a += sample.a * weight
			sum_b += sample.b * weight
		}
	}
	if weight_sum <= 0.0 {
		return Oklab{avg_l, 0.0, 0.0}
	}
	return Oklab{sum_l / weight_sum, sum_a / weight_sum, sum_b / weight_sum}
}

fn select_accents(bins []HueBin, fallback Oklab) []string {
	mut order := []int{len: bins.len, init: index}
	order.sort_with_compare(fn [bins] (a &int, b &int) int {
		if bins[*a].weight > bins[*b].weight {
			return -1
		}
		return if bins[*a].weight < bins[*b].weight { 1 } else { 0 }
	})

	mut chosen := []Oklab{cap: max_accents}
	for idx in order {
		bin := bins[idx]
		if bin.weight <= 0.001 || chosen.len >= max_accents {
			break
		}
		candidate := Oklab{bin.sum_l / bin.weight, bin.sum_a / bin.weight, bin.sum_b / bin.weight}
		if chosen.all(oklab_dist(candidate, it) >= min_accent_distance) {
			chosen << candidate
		}
	}

	if chosen.len == 0 {
		return [fallback.to_rgb().to_hex()]
	}
	return chosen.map(it.to_rgb().to_hex())
}

pub fn extract_wallpaper_features(path string) !WallpaperFeatures {
	stat := os.stat(path)!
	pixels := sample_pixels_rgb(path)!
	if pixels.len == 0 {
		return error('no pixels in ${path}')
	}

	mut sum_l := 0.0
	mut sum_chroma := 0.0
	mut hist := []int{len: lightness_buckets}
	mut samples := []Oklab{cap: pixels.len}
	mut bins := []HueBin{len: hue_bin_count}

	for px in pixels {
		lab := px.to_oklab()
		chroma := lab.chroma()
		samples << lab
		sum_l += lab.l
		sum_chroma += chroma
		hist[lightness_bucket(lab.l)]++

		if chroma > 0.035 && lab.l > 0.12 && lab.l < 0.94 {
			normalized_hue := (lab.hue_rad() + math.pi) / (2.0 * math.pi)
			bin_idx := (int(normalized_hue * f64(hue_bin_count)) + hue_bin_count) % hue_bin_count
			weight := math.pow(chroma, 1.35)
			bins[bin_idx].weight += weight
			bins[bin_idx].sum_l += lab.l * weight
			bins[bin_idx].sum_a += lab.a * weight
			bins[bin_idx].sum_b += lab.b * weight
		}
	}

	avg_l := sum_l / f64(pixels.len)
	bg := estimate_background(samples, hist, avg_l)
	return WallpaperFeatures{
		path:       path
		mtime:      stat.mtime
		size:       stat.size
		avg_l:      avg_l
		avg_chroma: sum_chroma / f64(pixels.len)
		bg_hex:     bg.to_rgb().to_hex()
		accents:    select_accents(bins, bg)
	}
}
