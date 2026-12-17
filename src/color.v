module main

import math

pub struct Rgb { pub: r u8 g u8 b u8 }
pub struct Oklab { pub: l f64 a f64 b f64 }

const srgb_lut = make_srgb_lut()

fn make_srgb_lut() [256]f64 {
	mut lut := [256]f64{}
	for i in 0 .. 256 {
		v := f64(i) / 255.0
		lut[i] = if v <= 0.04045 { v / 12.92 } else { math.pow((v + 0.055) / 1.055, 2.4) }
	}
	return lut
}

pub fn clamp01(v f64) f64 { return math.clamp(v, 0.0, 1.0) }

fn hex_nib(ch u8) u8 {
	return if ch >= `0` && ch <= `9` { ch - `0` } else if ch >= `a` && ch <= `f` { 10 + ch - `a` }
		else if ch >= `A` && ch <= `F` { 10 + ch - `A` } else { 0 }
}

pub fn parse_hex(raw string) Rgb {
	h := raw.trim_space().trim_left('#')
	if h.len == 3 {
		r, g, b := hex_nib(h[0]), hex_nib(h[1]), hex_nib(h[2])
		return Rgb{(r << 4) | r, (g << 4) | g, (b << 4) | b}
	}
	return if h.len >= 6 { Rgb{(hex_nib(h[0]) << 4) | hex_nib(h[1]), (hex_nib(h[2]) << 4) | hex_nib(h[3]), (hex_nib(h[4]) << 4) | hex_nib(h[5])} } else { Rgb{} }
}

pub fn (c Rgb) to_hex() string { return '#${c.r:02x}${c.g:02x}${c.b:02x}' }
pub fn (c Rgb) to_hex_strip() string { return '${c.r:02x}${c.g:02x}${c.b:02x}' }

fn linear_to_srgb(linear f64) u8 {
	c := clamp01(linear)
	s := if c <= 0.0031308 { 12.92 * c } else { 1.055 * math.pow(c, 1.0 / 2.4) - 0.055 }
	return u8(math.round(clamp01(s) * 255.0))
}

pub fn (c Rgb) to_oklab() Oklab {
	r, g, b := srgb_lut[c.r], srgb_lut[c.g], srgb_lut[c.b]
	l_ := math.cbrt(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b)
	m_ := math.cbrt(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b)
	s_ := math.cbrt(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b)
	return Oklab{0.2104542553 * l_ + 0.7936177850 * m_ - 0.0040720468 * s_,
		1.9779984951 * l_ - 2.4285922050 * m_ + 0.4505937099 * s_,
		0.0259040371 * l_ + 0.7827717662 * m_ - 0.8086757660 * s_}
}

pub fn (o Oklab) to_rgb() Rgb {
	l_, m_, s_ := o.l + 0.3963377774 * o.a + 0.2158037573 * o.b, o.l - 0.1055613458 * o.a - 0.0638541728 * o.b, o.l - 0.0894841775 * o.a - 1.2914855480 * o.b
	l, m, s := l_ * l_ * l_, m_ * m_ * m_, s_ * s_ * s_
	return Rgb{linear_to_srgb(4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s),
		linear_to_srgb(-1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s),
		linear_to_srgb(-0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s)}
}

pub fn (o Oklab) chroma() f64 { return math.sqrt(o.a * o.a + o.b * o.b) }
pub fn (o Oklab) hue_rad() f64 { return math.atan2(o.b, o.a) }

pub fn oklab_dist(x Oklab, y Oklab) f64 {
	dl, da, db := x.l - y.l, x.a - y.a, x.b - y.b
	return math.sqrt(dl * dl + da * da + db * db)
}

pub fn blend_rgb(a Rgb, b Rgb, weight f64) Rgb {
	t := clamp01(weight)
	inv := 1.0 - t
	return Rgb{u8(math.round(f64(a.r) * inv + f64(b.r) * t)), u8(math.round(f64(a.g) * inv + f64(b.g) * t)), u8(math.round(f64(a.b) * inv + f64(b.b) * t))}
}

pub fn blend_oklab(from Rgb, to Rgb, weight f64) Rgb {
	t := clamp01(weight)
	if t <= 0.0001 { return from }
	if t >= 0.9999 { return to }
	inv, a, b := 1.0 - t, from.to_oklab(), to.to_oklab()
	return Oklab{a.l * inv + b.l * t, a.a * inv + b.a * t, a.b * inv + b.b * t}.to_rgb()
}

pub fn lighten_rgb(c Rgb, amount f64) Rgb { return blend_rgb(c, Rgb{255, 255, 255}, amount) }
pub fn darken_rgb(c Rgb, amount f64) Rgb { return blend_rgb(c, Rgb{0, 0, 0}, amount) }
pub fn rel_luminance(c Rgb) f64 { return 0.2126 * srgb_lut[c.r] + 0.7152 * srgb_lut[c.g] + 0.0722 * srgb_lut[c.b] }
fn lum_contrast(la f64, lb f64) f64 { return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05) }

pub fn best_on_color(bg Rgb) Rgb {
	lbg, light, dark := rel_luminance(bg), Rgb{250, 250, 250}, Rgb{12, 12, 14}
	return if lum_contrast(lbg, rel_luminance(light)) >= lum_contrast(lbg, rel_luminance(dark)) { light } else { dark }
}

pub fn ensure_accent_contrast(accent Rgb, surface Rgb, is_dark bool) Rgb {
	lsurf := rel_luminance(surface)
	if lum_contrast(rel_luminance(accent), lsurf) >= 3.2 { return accent }
	mut cur, mut lab := accent, accent.to_oklab()
	target_l := if is_dark { 0.72 } else { 0.44 }
	for _ in 0 .. 12 {
		if lum_contrast(rel_luminance(cur), lsurf) >= 3.6 { break }
		lab = Oklab{lab.l * 0.78 + target_l * 0.22, lab.a * 0.96, lab.b * 0.96}
		cur = lab.to_rgb()
	}
	return cur
}
