class_name CozyIcons
extends RefCounted

## Original Procedural Anti-Aliased Vector Icon Library for Cozy Sand (64x64 cached ImageTextures).
## Replaces inconsistent OS Unicode emojis with crisp, warm, outlined mobile-game icons
## that render identically across all Android devices and desktop platforms.

const ICON_SIZE: int = 64
static var _cache: Dictionary = {}


static func get_icon(icon_name: String, primary: Color = Color("#FFFFFF"), outline: Color = Color("#3B2314")) -> ImageTexture:
	var key: String = "%s_%s_%s" % [icon_name, primary.to_html(false), outline.to_html(false)]
	if _cache.has(key):
		return _cache[key] as ImageTexture
	var tex: ImageTexture = _rasterize_icon(icon_name, primary, outline)
	_cache[key] = tex
	return tex


static func clear_cache() -> void:
	_cache.clear()


static func _rasterize_icon(icon_name: String, fill_col: Color, out_col: Color) -> ImageTexture:
	var img: Image = Image.create(ICON_SIZE, ICON_SIZE, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var hi_col: Color = fill_col.lightened(0.28)
	var sh_col: Color = fill_col.darkened(0.14)

	for py: int in range(ICON_SIZE):
		var v: float = ((float(py) + 0.5) / float(ICON_SIZE)) * 2.0 - 1.0
		for px: int in range(ICON_SIZE):
			var u: float = ((float(px) + 0.5) / float(ICON_SIZE)) * 2.0 - 1.0
			var p: Vector2 = Vector2(u, v)

			var res: Vector2 = _eval_icon_sdf(icon_name, p)
			var d_fill: float = res.x
			var accent_flag: float = res.y

			var col: Color = Color(0, 0, 0, 0)
			# Soft warm drop shadow slightly below
			var d_shadow: float = _eval_icon_sdf(icon_name, p - Vector2(0.0, 0.08)).x
			var sh_a: float = clampf((0.08 - d_shadow) * 7.0, 0.0, 0.30)
			if sh_a > 0.01:
				col = Color(0.16, 0.08, 0.03, sh_a)

			# Crisp dark cocoa outline (~0.095 thickness in normalized space)
			var out_a: float = clampf((0.095 - d_fill) * 28.0, 0.0, 1.0)
			if out_a > 0.001:
				col = col.blend(Color(out_col.r, out_col.g, out_col.b, out_a))

			# Main plump shaded fill with soft top gloss
			var fill_a: float = clampf((0.0 - d_fill) * 28.0, 0.0, 1.0)
			if fill_a > 0.001:
				var grad_t: float = clampf((v + 0.8) / 1.6, 0.0, 1.0)
				var base_c: Color = fill_col.lerp(sh_col, grad_t * 0.45)
				if v < -0.15 and d_fill < -0.06:
					base_c = base_c.lerp(hi_col, clampf((-0.15 - v) * 0.9, 0.0, 0.42))
				if accent_flag > 0.5:
					base_c = Color("#E83F5B") if icon_name == "cherry" or icon_name == "diary" else Color("#FFD236")
				elif accent_flag < -0.5:
					base_c = Color("#2FA866")
				col = col.blend(Color(base_c.r, base_c.g, base_c.b, fill_a))

			img.set_pixel(px, py, col)

	return ImageTexture.create_from_image(img)


static func _eval_icon_sdf(icon_name: String, p: Vector2) -> Vector2:
	# Returns Vector2(signed_distance, accent_hint) where d < 0 is inside icon
	match icon_name:
		"play":
			# Plump rounded right-pointing play triangle
			var d: float = _sd_triangle(p - Vector2(0.06, 0.0), Vector2(-0.42, -0.52), Vector2(-0.42, 0.52), Vector2(0.56, 0.0)) - 0.12
			return Vector2(d, 0.0)
		"back":
			# Crisp rounded left-pointing back chevron arrow
			var d1: float = _sd_segment(p, Vector2(0.26, -0.46), Vector2(-0.34, 0.0)) - 0.14
			var d2: float = _sd_segment(p, Vector2(-0.34, 0.0), Vector2(0.26, 0.46)) - 0.14
			return Vector2(minf(d1, d2), 0.0)
		"pause":
			var d1: float = _sd_rounded_box(p - Vector2(-0.26, 0.0), Vector2(0.17, 0.50), 0.12)
			var d2: float = _sd_rounded_box(p - Vector2(0.26, 0.0), Vector2(0.17, 0.50), 0.12)
			return Vector2(minf(d1, d2), 0.0)
		"close":
			var r1: Vector2 = _rot(p, PI * 0.25)
			var r2: Vector2 = _rot(p, -PI * 0.25)
			var d1: float = _sd_rounded_box(r1, Vector2(0.56, 0.14), 0.11)
			var d2: float = _sd_rounded_box(r2, Vector2(0.56, 0.14), 0.11)
			return Vector2(minf(d1, d2), 0.0)
		"check":
			var d1: float = _sd_segment(p, Vector2(-0.48, 0.04), Vector2(-0.14, 0.42)) - 0.15
			var d2: float = _sd_segment(p, Vector2(-0.14, 0.42), Vector2(0.52, -0.38)) - 0.15
			return Vector2(minf(d1, d2), 0.0)
		"home":
			# Cozy rounded cottage with roof & chimney
			var roof: float = _sd_triangle(p, Vector2(0.0, -0.66), Vector2(-0.68, -0.02), Vector2(0.68, -0.02)) - 0.06
			var body: float = _sd_rounded_box(p - Vector2(0.0, 0.28), Vector2(0.46, 0.36), 0.10)
			var door: float = _sd_rounded_box(p - Vector2(0.0, 0.42), Vector2(0.15, 0.24), 0.08)
			var house: float = minf(roof, body)
			return Vector2(maxf(house, -door), 0.0)
		"restart":
			# Crisp circular arrow arc + plump triangular arrowhead
			var ang: float = atan2(p.y, p.x)
			var r: float = p.length()
			var ring: float = absf(r - 0.46) - 0.12
			# Cut opening on upper-right quadrant
			var gap: float = _sd_rounded_box(p - Vector2(0.42, -0.32), Vector2(0.24, 0.24), 0.04)
			var arc: float = maxf(ring, -gap)
			var head: float = _sd_triangle(p, Vector2(0.56, -0.02), Vector2(0.12, -0.22), Vector2(0.44, -0.54)) - 0.05
			return Vector2(minf(arc, head), 0.0)
		"settings":
			# Cozy 8-petal flower-gear with round center hub
			var ang: float = atan2(p.y, p.x)
			var r: float = p.length()
			var teeth: float = 0.56 + 0.14 * cos(ang * 8.0)
			var outer: float = r - teeth
			var hole: float = 0.23 - r
			return Vector2(maxf(outer, hole), 0.0)
		"map":
			# Folded travel map + heart/location pin
			var card_l: float = _sd_rounded_box(p - Vector2(-0.34, 0.10), Vector2(0.22, 0.46), 0.08)
			var card_m: float = _sd_rounded_box(p - Vector2(0.0, 0.04), Vector2(0.20, 0.46), 0.08)
			var card_r: float = _sd_rounded_box(p - Vector2(0.34, 0.10), Vector2(0.22, 0.46), 0.08)
			var map_d: float = minf(minf(card_l, card_m), card_r)
			var pin_head: float = (p - Vector2(0.0, -0.22)).length() - 0.22
			var pin_tip: float = _sd_triangle(p, Vector2(-0.18, -0.14), Vector2(0.18, -0.14), Vector2(0.0, 0.18)) - 0.03
			var pin: float = minf(pin_head, pin_tip)
			if pin < map_d:
				return Vector2(pin, 1.0)
			return Vector2(map_d, 0.0)
		"diary":
			# Cozy travel postcard envelope with cherry wax seal
			var env: float = _sd_rounded_box(p - Vector2(0.0, 0.04), Vector2(0.62, 0.44), 0.11)
			var seal: float = (p - Vector2(0.0, 0.08)).length() - 0.18
			if seal < 0.0:
				return Vector2(env, 1.0)
			return Vector2(env, 0.0)
		"star_filled", "star_empty":
			var d: float = _sd_star5(p, 0.64, 0.48) - 0.06
			if icon_name == "star_empty":
				var inner: float = _sd_star5(p, 0.36, 0.48) - 0.03
				return Vector2(maxf(d, -inner), 0.0)
			return Vector2(d, 0.0)
		"lock":
			var body: float = _sd_rounded_box(p - Vector2(0.0, 0.22), Vector2(0.46, 0.38), 0.12)
			var shackle_o: float = (p - Vector2(0.0, -0.20)).length() - 0.34
			var shackle_i: float = 0.17 - (p - Vector2(0.0, -0.20)).length()
			var shackle: float = maxf(maxf(shackle_o, shackle_i), p.y + 0.10)
			return Vector2(minf(body, shackle), 0.0)
		"sand":
			# Cozy sand mound + 3 sparkling falling grains above
			var mound: float = _sd_triangle(p, Vector2(0.0, -0.05), Vector2(-0.62, 0.54), Vector2(0.62, 0.54)) - 0.10
			var g1: float = (p - Vector2(0.0, -0.50)).length() - 0.10
			var g2: float = (p - Vector2(-0.24, -0.30)).length() - 0.08
			var g3: float = (p - Vector2(0.24, -0.32)).length() - 0.08
			return Vector2(minf(minf(mound, g1), minf(g2, g3)), 0.0)
		"cherry":
			# Signature Camila twin cherries + green leaf
			var c1: float = (p - Vector2(-0.28, 0.28)).length() - 0.28
			var c2: float = (p - Vector2(0.26, 0.32)).length() - 0.28
			var cherries: float = minf(c1, c2)
			var s1: float = _sd_segment(p, Vector2(-0.24, 0.06), Vector2(0.02, -0.54)) - 0.055
			var s2: float = _sd_segment(p, Vector2(0.24, 0.10), Vector2(0.02, -0.54)) - 0.055
			var leaf: float = _sd_rounded_box(_rot(p - Vector2(0.26, -0.44), -0.45), Vector2(0.24, 0.11), 0.09)
			var stems: float = minf(minf(s1, s2), leaf)
			if cherries <= stems:
				return Vector2(cherries, 1.0)
			return Vector2(stems, -1.0)
		"sound":
			var spk: float = _sd_rounded_box(p - Vector2(-0.34, 0.0), Vector2(0.16, 0.22), 0.06)
			var cone: float = _sd_triangle(p, Vector2(-0.30, 0.0), Vector2(0.08, -0.42), Vector2(0.08, 0.42)) - 0.04
			var w1: float = maxf(absf((p - Vector2(0.08, 0.0)).length() - 0.32) - 0.06, -p.x + 0.12)
			var w2: float = maxf(absf((p - Vector2(0.08, 0.0)).length() - 0.54) - 0.06, -p.x + 0.16)
			return Vector2(minf(minf(spk, cone), minf(w1, w2)), 0.0)
		"music":
			var n1: float = (p - Vector2(-0.28, 0.36)).length() - 0.19
			var n2: float = (p - Vector2(0.28, 0.24)).length() - 0.19
			var st1: float = _sd_segment(p, Vector2(-0.13, 0.32), Vector2(-0.13, -0.42)) - 0.065
			var st2: float = _sd_segment(p, Vector2(0.43, 0.20), Vector2(0.43, -0.52)) - 0.065
			var bar: float = _sd_segment(p, Vector2(-0.13, -0.42), Vector2(0.43, -0.52)) - 0.09
			return Vector2(minf(minf(n1, n2), minf(minf(st1, st2), bar)), 0.0)
		"haptic":
			var phone: float = _sd_rounded_box(p, Vector2(0.26, 0.48), 0.10)
			var l1: float = _sd_segment(p, Vector2(-0.52, -0.24), Vector2(-0.52, 0.24)) - 0.06
			var r1: float = _sd_segment(p, Vector2(0.52, -0.24), Vector2(0.52, 0.24)) - 0.06
			return Vector2(minf(phone, minf(l1, r1)), 0.0)
		_:
			return Vector2(p.length() - 0.45, 0.0)


static func _rot(p: Vector2, a: float) -> Vector2:
	var c: float = cos(a)
	var s: float = sin(a)
	return Vector2(p.x * c - p.y * s, p.x * s + p.y * c)


static func _sd_rounded_box(p: Vector2, b: Vector2, r: float) -> float:
	var q: Vector2 = p.abs() - b + Vector2(r, r)
	return Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length() + minf(maxf(q.x, q.y), 0.0) - r


static func _sd_segment(p: Vector2, a: Vector2, b: Vector2) -> float:
	var pa: Vector2 = p - a
	var ba: Vector2 = b - a
	var h: float = clampf(pa.dot(ba) / maxf(0.0001, ba.dot(ba)), 0.0, 1.0)
	return (pa - ba * h).length()


static func _sd_triangle(p: Vector2, p0: Vector2, p1: Vector2, p2: Vector2) -> float:
	var e0: Vector2 = p1 - p0
	var e1: Vector2 = p2 - p1
	var e2: Vector2 = p0 - p2
	var v0: Vector2 = p - p0
	var v1: Vector2 = p - p1
	var v2: Vector2 = p - p2
	var pq0: Vector2 = v0 - e0 * clampf(v0.dot(e0) / maxf(0.0001, e0.dot(e0)), 0.0, 1.0)
	var pq1: Vector2 = v1 - e1 * clampf(v1.dot(e1) / maxf(0.0001, e1.dot(e1)), 0.0, 1.0)
	var pq2: Vector2 = v2 - e2 * clampf(v2.dot(e2) / maxf(0.0001, e2.dot(e2)), 0.0, 1.0)
	var s: float = signf(e0.x * e2.y - e0.y * e2.x)
	var d0: Vector2 = Vector2(pq0.dot(pq0), s * (v0.x * e0.y - v0.y * e0.x))
	var d1: Vector2 = Vector2(pq1.dot(pq1), s * (v1.x * e1.y - v1.y * e1.x))
	var d2: Vector2 = Vector2(pq2.dot(pq2), s * (v2.x * e2.y - v2.y * e2.x))
	var dm: Vector2 = Vector2(minf(minf(d0.x, d1.x), d2.x), minf(minf(d0.y, d1.y), d2.y))
	return -sqrt(dm.x) * signf(dm.y)


static func _sd_star5(p: Vector2, r: float, rf: float) -> float:
	var k1: Vector2 = Vector2(0.80901699, -0.58778525)
	var k2: Vector2 = Vector2(-k1.x, k1.y)
	var q: Vector2 = Vector2(absf(p.x), -p.y)
	q -= 2.0 * maxf(k1.dot(q), 0.0) * k1
	q -= 2.0 * maxf(k2.dot(q), 0.0) * k2
	q.x = absf(q.x)
	q.y -= r
	var ba: Vector2 = rf * Vector2(-k1.y, k1.x) - Vector2(0.0, 1.0)
	var h: float = clampf(q.dot(ba) / maxf(0.0001, ba.dot(ba)), 0.0, r)
	return (q - ba * h).length() * signf(q.y * ba.x - q.x * ba.y)
