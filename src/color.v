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

pub fn clamp01(v f64) f64 {
	if v < 0.0 {
		return 0.0
	}
	if v > 1.0 {
		return 1.0
	}
	return v
}

pub fn parse_hex(raw string) Rgb {
	mut s := raw.trim_space()
	if s.starts_with('#') {
		s = s[1..]
	}
	if s.len == 3 {
		r := hex_byte('${s[0].ascii_str()}${s[0].ascii_str()}')
		g := hex_byte('${s[1].ascii_str()}${s[1].ascii_str()}')
		b := hex_byte('${s[2].ascii_str()}${s[2].ascii_str()}')
		return Rgb{r, g, b}
	}
	if s.len >= 6 {
		return Rgb{
			r: hex_byte(s[0..2])
			g: hex_byte(s[2..4])
			b: hex_byte(s[4..6])
		}
	}
	return Rgb{0, 0, 0}
}

fn hex_nibble(ch u8) u8 {
	if ch >= `0` && ch <= `9` {
		return ch - `0`
	}
	if ch >= `a` && ch <= `f` {
		return 10 + (ch - `a`)
	}
	if ch >= `A` && ch <= `F` {
		return 10 + (ch - `A`)
	}
	return 0
}

fn hex_byte(pair string) u8 {
	if pair.len < 2 {
		return 0
	}
	return (hex_nibble(pair[0]) << 4) | hex_nibble(pair[1])
}

pub fn (c Rgb) to_hex() string {
	return '#${c.r:02x}${c.g:02x}${c.b:02x}'
}

pub fn (c Rgb) to_hex_strip() string {
	return '${c.r:02x}${c.g:02x}${c.b:02x}'
}

fn srgb_to_linear(u u8) f64 {
	v := f64(u) / 255.0
	if v <= 0.04045 {
		return v / 12.92
	}
	return math.pow((v + 0.055) / 1.055, 2.4)
}

fn linear_to_srgb(v f64) u8 {
	c := clamp01(v)
	s := if c <= 0.0031308 { 12.92 * c } else { 1.055 * math.pow(c, 1.0 / 2.4) - 0.055 }
	return u8(math.round(clamp01(s) * 255.0))
}

pub fn (c Rgb) to_oklab() Oklab {
	r := srgb_to_linear(c.r)
	g := srgb_to_linear(c.g)
	b := srgb_to_linear(c.b)

	l := 0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b
	m := 0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b
	s := 0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b

	l_ := math.cbrt(l)
	m_ := math.cbrt(m)
	s_ := math.cbrt(s)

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

pub fn blend_rgb(a Rgb, b Rgb, t f64) Rgb {
	k := clamp01(t)
	return Rgb{
		r: u8(math.round(f64(a.r) * (1.0 - k) + f64(b.r) * k))
		g: u8(math.round(f64(a.g) * (1.0 - k) + f64(b.g) * k))
		b: u8(math.round(f64(a.b) * (1.0 - k) + f64(b.b) * k))
	}
}

pub fn blend_oklab(a Rgb, b Rgb, t f64) Rgb {
	k := clamp01(t)
	if k <= 0.0001 {
		return a
	}
	if k >= 0.9999 {
		return b
	}
	oa := a.to_oklab()
	ob := b.to_oklab()
	return Oklab{
		l: oa.l * (1.0 - k) + ob.l * k
		a: oa.a * (1.0 - k) + ob.a * k
		b: oa.b * (1.0 - k) + ob.b * k
	}.to_rgb()
}

pub fn lighten_rgb(c Rgb, amount f64) Rgb {
	return blend_rgb(c, Rgb{255, 255, 255}, amount)
}

pub fn darken_rgb(c Rgb, amount f64) Rgb {
	return blend_rgb(c, Rgb{0, 0, 0}, amount)
}

pub fn rel_luminance(c Rgb) f64 {
	return 0.2126 * srgb_to_linear(c.r) + 0.7152 * srgb_to_linear(c.g) + 0.0722 * srgb_to_linear(c.b)
}

pub fn contrast_ratio(a Rgb, b Rgb) f64 {
	la := rel_luminance(a)
	lb := rel_luminance(b)
	hi := if la > lb { la } else { lb }
	lo := if la < lb { la } else { lb }
	return (hi + 0.05) / (lo + 0.05)
}

pub fn best_on_color(bg Rgb) Rgb {
	light := Rgb{250, 250, 250}
	dark := Rgb{12, 12, 14}
	return if contrast_ratio(bg, light) >= contrast_ratio(bg, dark) { light } else { dark }
}

pub fn ensure_accent_contrast(accent Rgb, surface Rgb, is_dark bool) Rgb {
	mut cur := accent
	if contrast_ratio(cur, surface) >= 3.2 {
		return cur
	}
	mut o := cur.to_oklab()
	target_l := if is_dark { 0.72 } else { 0.44 }
	for _ in 0 .. 12 {
		if contrast_ratio(cur, surface) >= 3.6 {
			break
		}
		o = Oklab{
			l: o.l * 0.78 + target_l * 0.22
			a: o.a * 0.96
			b: o.b * 0.96
		}
		cur = o.to_rgb()
	}
	return cur
}
