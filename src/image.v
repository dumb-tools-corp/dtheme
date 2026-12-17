module main

import json2
import math
import os
import runtime
import stbi

#pkgconfig libwebp
#pkgconfig libturbojpeg
#pkgconfig libpng
#include <webp/decode.h>
#include <turbojpeg.h>
#include <png.h>

@[typedef] struct C.WebPBitstreamFeatures { width int height int }
@[typedef] struct C.WebPRGBABuffer { mut: rgba &u8 stride int size uint }
@[typedef] union C.WebPDecBufU { mut: RGBA C.WebPRGBABuffer }
@[typedef] struct C.WebPDecBuffer { mut: colorspace int width int height int is_external_memory int u C.WebPDecBufU }
@[typedef] struct C.WebPDecoderOptions { mut: bypass_filtering int no_fancy_upsampling int use_scaling int scaled_width int scaled_height int use_threads int }
@[typedef] struct C.WebPDecoderConfig { mut: input C.WebPBitstreamFeatures output C.WebPDecBuffer options C.WebPDecoderOptions }

fn C.WebPInitDecoderConfig(cfg &C.WebPDecoderConfig) int
fn C.WebPGetFeatures(data &u8, size uint, f &C.WebPBitstreamFeatures) int
fn C.WebPDecode(data &u8, size uint, cfg &C.WebPDecoderConfig) int
fn C.tjInitDecompress() voidptr
fn C.tjDestroy(h voidptr) int
fn C.tjDecompressHeader3(h voidptr, buf &u8, sz u64, w &int, ht &int, sub &int, cs &int) int
fn C.tjDecompress2(h voidptr, buf &u8, sz u64, dst &u8, w int, pitch int, ht int, pf int, flags int) int
fn C.fopen(path &char, mode &char) voidptr
fn C.fread(ptr voidptr, sz uint, n uint, fp voidptr) uint
fn C.fclose(f voidptr) int
fn C.png_get_libpng_ver(png voidptr) &char
fn C.png_sig_cmp(sig &u8, start uint, num uint) int
fn C.png_create_read_struct(ver &char, ep voidptr, ef voidptr, wf voidptr) voidptr
fn C.png_create_info_struct(png voidptr) voidptr
fn C.png_destroy_read_struct(png &voidptr, info &voidptr, end voidptr)
fn C.png_set_crc_action(png voidptr, crit int, ancil int)
fn C.png_set_sig_bytes(png voidptr, num int)
fn C.png_init_io(png voidptr, fp voidptr)
fn C.png_read_info(png voidptr, info voidptr)
fn C.png_get_image_width(png voidptr, info voidptr) u32
fn C.png_get_image_height(png voidptr, info voidptr) u32
fn C.png_get_color_type(png voidptr, info voidptr) u8
fn C.png_get_bit_depth(png voidptr, info voidptr) u8
fn C.png_get_interlace_type(png voidptr, info voidptr) u8
fn C.png_set_strip_16(png voidptr)
fn C.png_set_palette_to_rgb(png voidptr)
fn C.png_set_expand_gray_1_2_4_to_8(png voidptr)
fn C.png_set_gray_to_rgb(png voidptr)
fn C.png_set_strip_alpha(png voidptr)
fn C.png_read_update_info(png voidptr, info voidptr)
fn C.png_get_rowbytes(png voidptr, info voidptr) uint
fn C.png_read_row(png voidptr, row &u8, dsp voidptr)

pub struct WallpaperFeatures { pub mut: path string mtime i64 size u64 avg_l f64 avg_chroma f64 bg_hex string accents []string }
pub struct ThemeMatch { pub mut: theme string mode string score f64 distance f64 wallpaper string bg_hex string accent_hex string }
struct WallpaperCache { mut: version int = 1 entries map[string]WallpaperFeatures }
struct AccBucket { mut: count int weight f64 sum_l f64 sum_a f64 sum_b f64 }
struct WpEntry { path string mtime i64 size u64 }
pub struct PresetLab { name string mode string bg Oklab sv Oklab accents [3]Oklab }
struct FeatureAcc { mut: n int sum_l f64 sum_ch f64 lb [10]AccBucket hb [18]AccBucket }

fn (mut a FeatureAcc) add_row(row &u8, width int, step_x int) {
	for x := 0; x < width; x += step_x {
		idx := x * 3
		lab := unsafe { Rgb{row[idx], row[idx + 1], row[idx + 2]} }.to_oklab()
		ch := lab.chroma()
		a.n++; a.sum_l += lab.l; a.sum_ch += ch
		bi, bw := int(math.clamp(lab.l * 10.0, 0.0, 9.0)), 1.0 / (1.0 + ch * 6.0)
		a.lb[bi].count++; a.lb[bi].weight += bw; a.lb[bi].sum_l += lab.l * bw; a.lb[bi].sum_a += lab.a * bw; a.lb[bi].sum_b += lab.b * bw
		if ch > 0.035 && lab.l > 0.12 && lab.l < 0.94 {
			hi, hw := (int(((lab.hue_rad() + math.pi) / (2.0 * math.pi)) * 18.0) + 18) % 18, math.pow(ch, 1.35)
			a.hb[hi].weight += hw; a.hb[hi].sum_l += lab.l * hw; a.hb[hi].sum_a += lab.a * hw; a.hb[hi].sum_b += lab.b * hw
		}
	}
}

fn (a FeatureAcc) finish(path string, mtime i64, size u64) !WallpaperFeatures {
	if a.n == 0 { return error('no pixels in ${path}') }
	avg_l := a.sum_l / f64(a.n)
	mut dom := 0
	for i in 1 .. 10 { if a.lb[i].count > a.lb[dom].count { dom = i } }
	mut bw_sum, mut bl, mut ba, mut bb := 0.0, 0.0, 0.0, 0.0
	for i in math.max(0, dom - 1) .. math.min(10, dom + 2) { bw_sum += a.lb[i].weight; bl += a.lb[i].sum_l; ba += a.lb[i].sum_a; bb += a.lb[i].sum_b }
	bg := if bw_sum > 0.0 { Oklab{bl / bw_sum, ba / bw_sum, bb / bw_sum} } else { Oklab{avg_l, 0.0, 0.0} }
	hb := a.hb
	mut order := []int{len: 18, init: index}
	order.sort_with_compare(fn [hb] (x &int, y &int) int { return if hb[*x].weight > hb[*y].weight { -1 } else if hb[*x].weight < hb[*y].weight { 1 } else { 0 } })
	mut chosen := []Oklab{cap: 4}
	for idx in order {
		bin := hb[idx]
		if bin.weight <= 0.001 || chosen.len >= 4 { break }
		cand := Oklab{bin.sum_l / bin.weight, bin.sum_a / bin.weight, bin.sum_b / bin.weight}
		if chosen.all(oklab_dist(cand, it) >= 0.085) { chosen << cand }
	}
	return WallpaperFeatures{path, mtime, size, avg_l, a.sum_ch / f64(a.n), bg.to_rgb().to_hex(), if chosen.len == 0 { [bg.to_rgb().to_hex()] } else { chosen.map(it.to_rgb().to_hex()) }}
}

fn features_from_rgb(path string, mtime i64, size u64, data &u8, w int, h int) !WallpaperFeatures {
	if w <= 0 || h <= 0 { return error('no pixels in ${path}') }
	sx, sy := if w > 48 { w / 48 } else { 1 }, if h > 48 { h / 48 } else { 1 }
	mut acc := FeatureAcc{}
	for y := 0; y < h; y += sy { acc.add_row(unsafe { data + y * w * 3 }, w, sx) }
	return acc.finish(path, mtime, size)
}

fn decode_webp_features(path string, mtime i64, size u64, use_threads bool) !WallpaperFeatures {
	bytes := os.read_bytes(path)!
	mut cfg := C.WebPDecoderConfig{}
	if bytes.len == 0 || C.WebPInitDecoderConfig(&cfg) == 0 || C.WebPGetFeatures(bytes.data, uint(bytes.len), &cfg.input) != 0 { return error('failed to decode webp ${path}') }
	sw, sh := if cfg.input.width >= 384 && cfg.input.height >= 384 { cfg.input.width / 8 } else { cfg.input.width }, if cfg.input.width >= 384 && cfg.input.height >= 384 { cfg.input.height / 8 } else { cfg.input.height }
	mut out := []u8{len: sw * sh * 3}
	cfg.options.bypass_filtering, cfg.options.no_fancy_upsampling, cfg.options.use_scaling = 1, 1, if sw < cfg.input.width { 1 } else { 0 }
	cfg.options.scaled_width, cfg.options.scaled_height, cfg.options.use_threads = sw, sh, if use_threads { 1 } else { 0 }
	cfg.output.colorspace, cfg.output.is_external_memory = 0, 1
	cfg.output.u.RGBA = C.WebPRGBABuffer{rgba: out.data, stride: sw * 3, size: uint(out.len)}
	if C.WebPDecode(bytes.data, uint(bytes.len), &cfg) != 0 { return error('failed to decode webp ${path}') }
	return features_from_rgb(path, mtime, size, out.data, sw, sh)
}

fn decode_jpeg_features(path string, mtime i64, size u64) !WallpaperFeatures {
	bytes := os.read_bytes(path)!
	h := C.tjInitDecompress()
	if bytes.len == 0 || h == unsafe { nil } { return error('failed to decode jpeg ${path}') }
	defer { C.tjDestroy(h) }
	mut w, mut ht, mut sub, mut cs := 0, 0, 0, 0
	if C.tjDecompressHeader3(h, bytes.data, u64(bytes.len), &w, &ht, &sub, &cs) != 0 || w <= 0 || ht <= 0 { return error('failed to decode jpeg ${path}') }
	sw, sh := if w >= 384 && ht >= 384 { (w + 7) / 8 } else { w }, if w >= 384 && ht >= 384 { (ht + 7) / 8 } else { ht }
	mut out := []u8{len: sw * sh * 3}
	if C.tjDecompress2(h, bytes.data, u64(bytes.len), out.data, sw, 0, sh, 0, 2304) != 0 { return error('failed to decode jpeg ${path}') }
	return features_from_rgb(path, mtime, size, out.data, sw, sh)
}

fn decode_png_features(path string, mtime i64, size u64) !WallpaperFeatures {
	fp := C.fopen(path.str, c'rb')
	if fp == unsafe { nil } { return error('open failed') }
	defer { C.fclose(fp) }
	mut sig := [8]u8{}
	if C.fread(&sig[0], 1, 8, fp) != 8 || C.png_sig_cmp(&sig[0], 0, 8) != 0 { return error('not png') }
	mut png := C.png_create_read_struct(C.png_get_libpng_ver(unsafe { nil }), unsafe { nil }, unsafe { nil }, unsafe { nil })
	mut info := if png != unsafe { nil } { C.png_create_info_struct(png) } else { unsafe { nil } }
	if png == unsafe { nil } || info == unsafe { nil } {
		if png != unsafe { nil } { C.png_destroy_read_struct(&png, unsafe { nil }, unsafe { nil }) }
		return error('png init failed')
	}
	defer { C.png_destroy_read_struct(&png, &info, unsafe { nil }) }
	C.png_set_crc_action(png, 4, 4); C.png_init_io(png, fp); C.png_set_sig_bytes(png, 8); C.png_read_info(png, info)
	if C.png_get_interlace_type(png, info) != 0 { return error('interlaced') }
	w, h, ct, bd := int(C.png_get_image_width(png, info)), int(C.png_get_image_height(png, info)), C.png_get_color_type(png, info), C.png_get_bit_depth(png, info)
	if bd == 16 { C.png_set_strip_16(png) }
	if ct == 3 { C.png_set_palette_to_rgb(png) }
	if ct == 0 && bd < 8 { C.png_set_expand_gray_1_2_4_to_8(png) }
	if ct == 0 || ct == 4 { C.png_set_gray_to_rgb(png) }
	if (ct & 4) != 0 { C.png_set_strip_alpha(png) }
	C.png_read_update_info(png, info)
	rb := int(C.png_get_rowbytes(png, info))
	if w <= 0 || h <= 0 || rb < w * 3 { return error('invalid png') }
	mut row, sx, sy, mut acc := []u8{len: rb}, if w > 48 { w / 48 } else { 1 }, if h > 48 { h / 48 } else { 1 }, FeatureAcc{}
	for y in 0 .. h { C.png_read_row(png, row.data, unsafe { nil }); if y % sy == 0 { acc.add_row(row.data, w, sx) } }
	return acc.finish(path, mtime, size)
}

fn extract_features_mt(path string, mtime i64, size u64, allow_webp_threads bool) !WallpaperFeatures {
	ext := os.file_ext(path).to_lower()
	if ext == '.webp' { return decode_webp_features(path, mtime, size, allow_webp_threads) }
	if ext in ['.jpg', '.jpeg'] { if f := decode_jpeg_features(path, mtime, size) { return f } }
	if ext == '.png' { if f := decode_png_features(path, mtime, size) { return f } }
	if img := stbi.load(path, desired_channels: 3) {
		defer { img.free() }
		if img.width > 0 && img.height > 0 { return features_from_rgb(path, mtime, size, unsafe { img.data }, img.width, img.height) }
	}
	return decode_webp_features(path, mtime, size, allow_webp_threads) or { return error('failed to decode image ${path}') }
}

fn walk_wallpapers(dir string, mut out []WpEntry) {
	for name in (os.ls(dir) or { return }) {
		if name.len == 0 || name[0] == `.` { continue }
		full := os.join_path(dir, name)
		st := os.stat(full) or { continue }
		if st.get_filetype() == .directory { walk_wallpapers(full, mut out) }
		else if st.get_filetype() == .regular && os.file_ext(full).to_lower() in ['.png', '.jpg', '.jpeg', '.webp', '.bmp'] { out << WpEntry{full, st.mtime, st.size} }
	}
}
fn load_wallpaper_cache(path string) WallpaperCache {
	if txt := os.read_file(path) { if dec := json2.decode[WallpaperCache](txt) { if dec.version == 1 { return dec } } }
	return WallpaperCache{1, map[string]WallpaperFeatures{}}
}

pub fn load_or_extract_one(cfg DthemeConfig, path string) !WallpaperFeatures {
	st := os.stat(path)!
	mut cache := load_wallpaper_cache(cfg.wp_index_cache)
	if c := cache.entries[path] { if c.mtime == st.mtime && c.size == st.size && c.bg_hex.len > 0 { return c } }
	feat := extract_features_mt(path, st.mtime, st.size, true)!
	cache.entries[path] = feat
	atomic_write(cfg.wp_index_cache, json2.encode(cache)) or {}
	return feat
}

pub fn load_or_extract_all(cfg DthemeConfig, dir string) []WallpaperFeatures {
	mut cache := load_wallpaper_cache(cfg.wp_index_cache)
	root := expand_tilde(dir)
	mut entries := []WpEntry{cap: 64}
	if os.is_dir(root) { walk_wallpapers(root, mut entries); entries.sort(a.path < b.path) }
	mut results, mut missing := []?WallpaperFeatures{len: entries.len}, []int{cap: entries.len}
	for i, e in entries {
		if c := cache.entries[e.path] { if c.mtime == e.mtime && c.size == e.size && c.bg_hex.len > 0 { results[i] = c; continue } }
		missing << i
	}
	if missing.len > 0 {
		missing.sort_with_compare(fn [entries] (a &int, b &int) int { return if entries[*a].size > entries[*b].size { -1 } else if entries[*a].size < entries[*b].size { 1 } else { 0 } })
		nw := math.min(math.max(1, runtime.nr_cpus()), missing.len)
		mut threads := []thread{cap: nw}
		for w in 0 .. nw {
			threads << spawn fn [entries, missing, nw, w] (mut res []?WallpaperFeatures) {
				for k := w; k < missing.len; k += nw {
					e := entries[missing[k]]
					if f := extract_features_mt(e.path, e.mtime, e.size, nw == 1) { res[missing[k]] = f }
				}
			}(mut results)
		}
		threads.wait()
		for idx in missing { if f := results[idx] { cache.entries[f.path] = f } }
		atomic_write(cfg.wp_index_cache, json2.encode(cache)) or {}
	}
	mut features := []WallpaperFeatures{cap: entries.len}
	for r in results { if f := r { features << f } }
	return features
}

pub fn make_preset_lab(p ThemePreset, mode string) PresetLab {
	v := if mode == 'light' { p.light } else { p.dark }
	return PresetLab{p.name, mode, parse_hex(v.background).to_oklab(), parse_hex(v.surface_variant).to_oklab(),
		[parse_hex(v.primary).to_oklab(), parse_hex(v.secondary).to_oklab(), parse_hex(v.tertiary).to_oklab()]!}
}

fn score_precomputed(feat WallpaperFeatures, wp_bg Oklab, wp_acc []Oklab, pl PresetLab) ThemeMatch {
	bg_dist := math.min(oklab_dist(wp_bg, pl.bg), oklab_dist(wp_bg, pl.sv))
	mode_pen := if pl.mode == 'dark' && feat.avg_l > 0.62 { (feat.avg_l - 0.62) * 0.9 } else if pl.mode == 'light' && feat.avg_l < 0.42 { (0.42 - feat.avg_l) * 0.9 } else { 0.0 }
	mut acc_sum := 0.0
	for target in pl.accents {
		mut best := 1.0
		for cand in wp_acc { best = math.min(best, oklab_dist(target, cand)) }
		acc_sum += best
	}
	bias := match pl.name {
		'vercel-black' { if feat.avg_chroma < 0.035 { -0.06 } else { feat.avg_chroma * 0.55 } }
		'gruvbox', 'ayu' { if wp_acc.len > 0 && wp_acc[0].b > 0.04 { -0.025 } else { 0.0 } }
		'nord', 'tokyo-night' { if wp_acc.len > 0 && wp_acc[0].b < -0.03 { -0.025 } else { 0.0 } }
		else { 0.0 }
	}
	dist := math.max(0.0, bg_dist * 0.48 + (acc_sum / 3.0) * 0.52 + mode_pen + bias)
	return ThemeMatch{pl.name, pl.mode, math.round(clamp01(math.exp(-dist * 3.1)) * 1000.0) / 10.0, math.round(dist * 1000.0) / 1000.0,
		feat.path, feat.bg_hex, if feat.accents.len > 0 { feat.accents[0] } else { feat.bg_hex }}
}

pub fn classify_wallpaper_labs(feat WallpaperFeatures, dark_labs []PresetLab, light_labs []PresetLab, forced_mode string) []ThemeMatch {
	labs := if forced_mode == 'light' || (forced_mode != 'dark' && feat.avg_l >= 0.54) { light_labs } else { dark_labs }
	wp_bg, wp_acc := parse_hex(feat.bg_hex).to_oklab(), feat.accents.map(parse_hex(it).to_oklab())
	mut matches := labs.map(score_precomputed(feat, wp_bg, wp_acc, it))
	matches.sort(a.score > b.score)
	return matches
}

pub fn find_best_wallpaper_for_preset(cfg DthemeConfig, preset ThemePreset, mode string, dir string) []ThemeMatch {
	pl := make_preset_lab(preset, mode)
	mut matches := load_or_extract_all(cfg, dir).map(score_precomputed(it, parse_hex(it.bg_hex).to_oklab(), it.accents.map(parse_hex(it).to_oklab()), pl))
	matches.sort(a.score > b.score)
	return matches
}
