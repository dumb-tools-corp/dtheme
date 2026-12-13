module main

import math
import os
import stbi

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

pub fn is_wallpaper_file(path string) bool {
	low := path.to_lower()
	return low.ends_with('.png') || low.ends_with('.jpg') || low.ends_with('.jpeg')
		|| low.ends_with('.webp') || low.ends_with('.bmp')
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

pub fn discover_wallpapers(dir string) []string {
	mut out := []string{}
	root := expand_tilde(dir)
	if !os.is_dir(root) {
		return out
	}
	walk_wallpapers(root, mut out)
	out.sort()
	return out
}

fn sample_pixels_rgb(path string) ![]Rgb {
	low := path.to_lower()
	if !low.ends_with('.webp') {
		if img := stbi.load(path, desired_channels: 3) {
			defer {
				img.free()
			}
			w := img.width
			h := img.height
			if w > 0 && h > 0 {
				step_x := if w > 48 { w / 48 } else { 1 }
				step_y := if h > 48 { h / 48 } else { 1 }
				mut pixels := []Rgb{cap: 2500}
				data := unsafe { img.data }
				for y := 0; y < h; y += step_y {
					for x := 0; x < w; x += step_x {
						idx := (y * w + x) * 3
						unsafe {
							pixels << Rgb{
								r: data[idx]
								g: data[idx + 1]
								b: data[idx + 2]
							}
						}
					}
				}
				return pixels
			}
		}
	}

	res := os.exec(['magick', path, '-thumbnail', '64x64!', '-depth', '8', 'rgb:-'])
	if res.exit_code != 0 {
		return error('failed to decode image ${path}')
	}
	raw := res.output.bytes()
	if raw.len < 3 {
		return error('empty rgb stream for ${path}')
	}
	n := raw.len / 3
	mut pixels := []Rgb{cap: n}
	for i := 0; i < n; i++ {
		pixels << Rgb{
			r: raw[i * 3]
			g: raw[i * 3 + 1]
			b: raw[i * 3 + 2]
		}
	}
	return pixels
}

struct HueBin {
mut:
	weight f64
	sum_l  f64
	sum_a  f64
	sum_b  f64
}

pub fn extract_wallpaper_features(path string) !WallpaperFeatures {
	st := os.stat(path)!
	pixels := sample_pixels_rgb(path)!
	if pixels.len == 0 {
		return error('no pixels in ${path}')
	}

	mut sum_l := 0.0
	mut sum_c := 0.0
	mut l_hist := []int{len: 10, init: 0}
	mut ok_pixels := []Oklab{cap: pixels.len}
	mut bins := []HueBin{len: 18}

	for px in pixels {
		o := px.to_oklab()
		ok_pixels << o
		c := o.chroma()
		sum_l += o.l
		sum_c += c

		mut lb := int(o.l * 10.0)
		if lb < 0 {
			lb = 0
		}
		if lb > 9 {
			lb = 9
		}
		l_hist[lb]++

		if c > 0.035 && o.l > 0.12 && o.l < 0.94 {
			mut angle := o.hue_rad() + math.pi
			mut bi := int(angle / (2.0 * math.pi) * 18.0) % 18
			if bi < 0 {
				bi += 18
			}
			w := math.pow(c, 1.35)
			bins[bi].weight += w
			bins[bi].sum_l += o.l * w
			bins[bi].sum_a += o.a * w
			bins[bi].sum_b += o.b * w
		}
	}

	avg_l := sum_l / f64(pixels.len)
	avg_c := sum_c / f64(pixels.len)

	mut best_lb := 0
	for i := 1; i < 10; i++ {
		if l_hist[i] > l_hist[best_lb] {
			best_lb = i
		}
	}
	mut bg_w := 0.0
	mut bg_l := 0.0
	mut bg_a := 0.0
	mut bg_b := 0.0
	for o in ok_pixels {
		mut lb := int(o.l * 10.0)
		if lb < 0 {
			lb = 0
		}
		if lb > 9 {
			lb = 9
		}
		if math.abs(lb - best_lb) <= 1 {
			w := 1.0 / (1.0 + o.chroma() * 6.0)
			bg_w += w
			bg_l += o.l * w
			bg_a += o.a * w
			bg_b += o.b * w
		}
	}
	bg_ok := if bg_w > 0.0 {
		Oklab{bg_l / bg_w, bg_a / bg_w, bg_b / bg_w}
	} else {
		Oklab{avg_l, 0.0, 0.0}
	}

	mut bin_indices := []int{len: 18, init: index}
	bin_indices.sort_with_compare(fn [bins] (a &int, b &int) int {
		wa := bins[*a].weight
		wb := bins[*b].weight
		if wa > wb {
			return -1
		}
		if wa < wb {
			return 1
		}
		return 0
	})

	mut chosen := []Oklab{}
	for bi in bin_indices {
		if bins[bi].weight <= 0.001 || chosen.len >= 4 {
			break
		}
		cand := Oklab{
			l: bins[bi].sum_l / bins[bi].weight
			a: bins[bi].sum_a / bins[bi].weight
			b: bins[bi].sum_b / bins[bi].weight
		}
		mut too_close := false
		for prev in chosen {
			if oklab_dist(cand, prev) < 0.085 {
				too_close = true
				break
			}
		}
		if !too_close {
			chosen << cand
		}
	}

	mut accent_hexes := []string{}
	for c in chosen {
		accent_hexes << c.to_rgb().to_hex()
	}
	if accent_hexes.len == 0 {
		accent_hexes << bg_ok.to_rgb().to_hex()
	}

	return WallpaperFeatures{
		path: path
		mtime: st.mtime
		size: st.size
		avg_l: avg_l
		avg_chroma: avg_c
		bg_hex: bg_ok.to_rgb().to_hex()
		accents: accent_hexes
	}
}
