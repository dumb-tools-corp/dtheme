module main

import math

pub struct Rgb {
pub:
	r u8
	g u8
	b u8
}

pub struct Oklab {
pub:
	l f64
	a f64
	b f64
}

pub fn clamp01(value f64) f64 {
	return math.clamp(value, 0.0, 1.0)
}

pub fn parse_hex(raw string) Rgb {
	hex := raw.trim_space().trim_left('#')
	if hex.len == 3 {
		r := hex_nibble(hex[0])
		g := hex_nibble(hex[1])
		b := hex_nibble(hex[2])
		return Rgb{(r << 4) | r, (g << 4) | g, (b << 4) | b}
	}
	if hex.len >= 6 {
		return Rgb{
			r: hex_byte(hex[0], hex[1])
			g: hex_byte(hex[2], hex[3])
			b: hex_byte(hex[4], hex[5])
		}
	}
	return Rgb{}
}

fn hex_nibble(ch u8) u8 {
	return match ch {
		`0`...`9` { ch - `0` }
		`a`...`f` { 10 + (ch - `a`) }
		`A`...`F` { 10 + (ch - `A`) }
		else { 0 }
	}
}

fn hex_byte(hi u8, lo u8) u8 {
	return (hex_nibble(hi) << 4) | hex_nibble(lo)
}

pub fn (c Rgb) to_hex() string {
	return '#${c.r:02x}${c.g:02x}${c.b:02x}'
}

pub fn (c Rgb) to_hex_strip() string {
	return '${c.r:02x}${c.g:02x}${c.b:02x}'
}

fn srgb_to_linear(channel u8) f64 {
	v := f64(channel) / 255.0
	return if v <= 0.04045 { v / 12.92 } else { math.pow((v + 0.055) / 1.055, 2.4) }
}

fn linear_to_srgb(linear f64) u8 {
	c := clamp01(linear)
	s := if c <= 0.0031308 { 12.92 * c } else { 1.055 * math.pow(c, 1.0 / 2.4) - 0.055 }
	return u8(math.round(clamp01(s) * 255.0))
}

pub fn (c Rgb) to_oklab() Oklab {
	r := srgb_to_linear(c.r)
	g := srgb_to_linear(c.g)
	b := srgb_to_linear(c.b)

	l_ := math.cbrt(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b)
	m_ := math.cbrt(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b)
	s_ := math.cbrt(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b)

	return Oklab{
		l: 0.2104542553 * l_ + 0.7936177850 * m_ - 0.0040720468 * s_
		a: 1.9779984951 * l_ - 2.4285922050 * m_ + 0.4505937099 * s_
		b: 0.0259040371 * l_ + 0.7827717662 * m_ - 0.8086757660 * s_
	}
}

pub fn (o Oklab) to_rgb() Rgb {
	l_ := o.l + 0.3963377774 * o.a + 0.2158037573 * o.b
	m_ := o.l - 0.1055613458 * o.a - 0.0638541728 * o.b
	s_ := o.l - 0.0894841775 * o.a - 1.2914855480 * o.b

	l := l_ * l_ * l_
	m := m_ * m_ * m_
	s := s_ * s_ * s_

	r := 4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s
	g := -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s
	b := -0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s
	return Rgb{linear_to_srgb(r), linear_to_srgb(g), linear_to_srgb(b)}
}

pub fn (o Oklab) chroma() f64 {
	return math.sqrt(o.a * o.a + o.b * o.b)
}

pub fn (o Oklab) hue_rad() f64 {
	return math.atan2(o.b, o.a)
}

pub fn oklab_dist(x Oklab, y Oklab) f64 {
	dl := x.l - y.l
	da := x.a - y.a
	db := x.b - y.b
	return math.sqrt(dl * dl + da * da + db * db)
}

pub fn blend_rgb(from Rgb, to Rgb, weight f64) Rgb {
	t := clamp01(weight)
	inv := 1.0 - t
	return Rgb{
		r: u8(math.round(f64(from.r) * inv + f64(to.r) * t))
		g: u8(math.round(f64(from.g) * inv + f64(to.g) * t))
		b: u8(math.round(f64(from.b) * inv + f64(to.b) * t))
	}
}

pub fn blend_oklab(from Rgb, to Rgb, weight f64) Rgb {
	t := clamp01(weight)
	if t <= 0.0001 {
		return from
	}
	if t >= 0.9999 {
		return to
	}
	inv := 1.0 - t
	a := from.to_oklab()
	b := to.to_oklab()
	return Oklab{
		l: a.l * inv + b.l * t
		a: a.a * inv + b.a * t
		b: a.b * inv + b.b * t
	}.to_rgb()
}

pub fn lighten_rgb(c Rgb, amount f64) Rgb {
	return blend_rgb(c, Rgb{255, 255, 255}, amount)
}

pub fn darken_rgb(c Rgb, amount f64) Rgb {
	return blend_rgb(c, Rgb{0, 0, 0}, amount)
}

pub fn rel_luminance(c Rgb) f64 {
	return 0.2126 * srgb_to_linear(c.r) + 0.7152 * srgb_to_linear(c.g) +
		0.0722 * srgb_to_linear(c.b)
}

pub fn contrast_ratio(a Rgb, b Rgb) f64 {
	la := rel_luminance(a)
	lb := rel_luminance(b)
	return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05)
}

pub fn best_on_color(bg Rgb) Rgb {
	light := Rgb{250, 250, 250}
	dark := Rgb{12, 12, 14}
	return if contrast_ratio(bg, light) >= contrast_ratio(bg, dark) { light } else { dark }
}

pub fn ensure_accent_contrast(accent Rgb, surface Rgb, is_dark bool) Rgb {
	if contrast_ratio(accent, surface) >= 3.2 {
		return accent
	}
	mut current := accent
	mut lab := current.to_oklab()
	target_l := if is_dark { 0.72 } else { 0.44 }
	for _ in 0 .. 12 {
		if contrast_ratio(current, surface) >= 3.6 {
			break
		}
		lab = Oklab{
			l: lab.l * 0.78 + target_l * 0.22
			a: lab.a * 0.96
			b: lab.b * 0.96
		}
		current = lab.to_rgb()
	}
	return current
}
