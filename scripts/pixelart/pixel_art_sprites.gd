class_name PixelArtSprites
extends RefCounted

## Original Cozy Pixel Art Sprite Bakery for Cozy Sand (Phase B Prototype).
## Generates crisp, hand-crafted cozy top-down 3/4 pixel art sprites with warm dark cocoa
## outlines, soft highlights, consistent texel scale (12 px per world unit), and exact
## SandColorPalette chromatic fidelity — 100% original procedural RGBA8 pixel art with
## zero external asset dependencies and in-memory texture caching.
##
## Covers:
## - Directional vehicles (SMALL_CAR 16x24, MINIBUS 18x34, LONG_BUS 20x46) with roof arrows,
##   windshields, headlights/taillights, wheels, and live sand-fill visual steps (0..4).
## - Destination scenery for Playa de las Cerezas (palms, umbrellas, sandcastle, shells/starfish)
##   and Bosque de las Luciérnagas (pines, glowing mushrooms, wooden lantern post, mossy rocks).
## - Original pixel-art Camila travel chibi sprite (red hair bun + cherry black dress, 2 walk frames)
##   used on the navigable Visual Travel Map (Phase C).

static var _cache: Dictionary = {}


static func clear_cache() -> void:
	_cache.clear()


static func get_vehicle_sprite(v_type: VehicleSpec.VehicleType, color_id: int, fill_step: int = 0) -> ImageTexture:
	## Returns a crisp North-facing (upward) pixel art vehicle sprite; PixelPlayfieldView rotates
	## smoothly to match all 8 orientations & curved corner arcs at integer-crisp nearest filtering.
	var clamped_fill: int = clampi(fill_step, 0, 4)
	var key: String = "veh_%d_%d_%d" % [int(v_type), color_id, clamped_fill]
	if _cache.has(key):
		return _cache[key] as ImageTexture

	var w: int = 16
	var h: int = 24
	if v_type == VehicleSpec.VehicleType.MINIBUS:
		w = 18
		h = 34
	elif v_type == VehicleSpec.VehicleType.LONG_BUS:
		w = 20
		h = 46

	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))

	var body: Color = SandColorPalette.get_sand_color(color_id)
	var hi: Color = body.lightened(0.28)
	var sh: Color = body.darkened(0.26)
	var deep: Color = body.darkened(0.46)
	var outline: Color = Color("#2D1B14")
	var cream: Color = Color("#FFF6DF")
	var glass: Color = Color("#8AD7F2")
	var glass_hi: Color = Color("#DFF7FF")
	var glass_sh: Color = Color("#468EB0")
	var tire: Color = Color("#2C2428")
	var hub: Color = Color("#DFD3C3")
	var head_l: Color = Color("#FFF3A6")
	var tail_l: Color = Color("#FF4D5E")

	# 1. Tires sticking slightly outside chassis
	var wheel_ys: Array[int] = [5, h - 7]
	if v_type == VehicleSpec.VehicleType.LONG_BUS:
		wheel_ys = [6, int(h * 0.5) - 2, h - 9]
	for wy: int in wheel_ys:
		_fill_rect(img, 0, wy, 2, 4, tire)
		_fill_rect(img, w - 2, wy, 2, 4, tire)
		_px(img, 0, wy + 1, hub)
		_px(img, w - 1, wy + 1, hub)

	# 2. Rounded chassis silhouette with warm dark pixel outline
	_fill_rounded_box(img, 1, 1, w - 2, h - 2, outline)
	_fill_rounded_box(img, 2, 2, w - 4, h - 4, body)

	# 3. 3/4 cozy top-down bevel shading (bright left/top rim, darker bottom/right chassis)
	_fill_rect(img, 3, 2, w - 6, 2, hi)
	_fill_rect(img, 2, 3, 2, h - 7, hi)
	_fill_rect(img, w - 4, 3, 2, h - 6, sh)
	_fill_rect(img, 3, h - 4, w - 6, 2, deep)

	# 4. Cream retro bumpers & side stripe
	_fill_rect(img, 4, 2, w - 8, 1, cream)
	_fill_rect(img, 4, h - 3, w - 8, 1, cream)
	if v_type != VehicleSpec.VehicleType.SMALL_CAR:
		_fill_rect(img, 2, 6, 1, h - 12, cream)
		_fill_rect(img, w - 3, 6, 1, h - 12, cream)

	# 5. Headlights (North/top) & Taillights (South/bottom)
	_fill_rect(img, 3, 2, 2, 1, head_l)
	_fill_rect(img, w - 5, 2, 2, 1, head_l)
	_fill_rect(img, 3, h - 3, 2, 1, tail_l)
	_fill_rect(img, w - 5, h - 3, 2, 1, tail_l)

	# 6. Windshield (near front/top)
	var ws_y: int = 5 if v_type == VehicleSpec.VehicleType.SMALL_CAR else 4
	var ws_h: int = 4 if v_type == VehicleSpec.VehicleType.SMALL_CAR else 5
	_fill_rect(img, 4, ws_y, w - 8, ws_h, glass_sh)
	_fill_rect(img, 4, ws_y, w - 8, ws_h - 1, glass)
	_px(img, 5, ws_y + 1, glass_hi)
	_px(img, 6, ws_y, glass_hi)
	_px(img, 7, ws_y, glass_hi)

	# 7. Roof / Cargo bed area (middle-to-rear)
	var roof_y0: int = ws_y + ws_h + 1
	var roof_y1: int = h - 5
	var roof_h: int = maxi(4, roof_y1 - roof_y0)
	_fill_rect(img, 4, roof_y0, w - 8, roof_h, sh)
	_fill_rect(img, 4, roof_y0, w - 8, maxi(2, roof_h - 1), body.lightened(0.10))

	# Live sand cargo mound inside open roof/bed when collecting!
	if clamped_fill > 0:
		var bed_h: int = maxi(2, int(round(float(roof_h - 1) * (float(clamped_fill) / 4.0))))
		var by0: int = roof_y1 - bed_h
		for y: int in range(by0, roof_y1):
			for x: int in range(5, w - 5):
				var grain_tone: Color = body.lightened(0.32) if ((x + y) & 1) == 0 else body.lightened(0.14)
				_px(img, x, y, grain_tone)
		_fill_rect(img, 5, by0, w - 10, 1, Color("#FFF9E4"))

	# 8. Crisp high-contrast pixel-art directional arrow pointing NORTH on roof
	var cx: int = w >> 1
	var ay: int = roof_y0 + (roof_h >> 1) - 3
	# Dark outline around arrow
	_draw_pixel_arrow(img, cx, ay + 1, outline)
	_draw_pixel_arrow(img, cx - 1, ay, outline)
	_draw_pixel_arrow(img, cx + 1, ay, outline)
	_draw_pixel_arrow(img, cx, ay - 1, outline)
	# Crisp pure white arrow core
	_draw_pixel_arrow(img, cx, ay, Color("#FFFFFF"))

	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


static func get_prop_sprite(prop_name: String, anim_frame: int = 0) -> ImageTexture:
	var key: String = "prop_%s_%d" % [prop_name, anim_frame % 2]
	if _cache.has(key):
		return _cache[key] as ImageTexture

	var img: Image = null
	match prop_name:
		"palm":
			img = _make_palm_sprite(anim_frame % 2)
		"umbrella_coral":
			img = _make_umbrella_sprite(Color("#F24A6E"), Color("#FFF6DF"))
		"umbrella_sky":
			img = _make_umbrella_sprite(Color("#24B4E8"), Color("#FFF6DF"))
		"sandcastle":
			img = _make_sandcastle_sprite(anim_frame % 2)
		"shell_cluster":
			img = _make_shell_cluster_sprite()
		"pine":
			img = _make_pine_sprite(anim_frame % 2)
		"mushroom_cluster":
			img = _make_mushroom_cluster_sprite(anim_frame % 2)
		"lantern_post":
			img = _make_lantern_post_sprite(anim_frame % 2)
		"moss_rock":
			img = _make_moss_rock_sprite()
		_:
			img = _make_shell_cluster_sprite()

	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


static func get_camila_chibi_sprite(frame: int = 0) -> ImageTexture:
	## Original 24x32 cozy pixel-art Camila avatar for the navigable Visual Travel Map (Phase C):
	## Copper-red hair bun with loose strands, warm happy smile, black dress with red cherries!
	var f: int = frame % 2
	var key: String = "camila_chibi_%d" % f
	if _cache.has(key):
		return _cache[key] as ImageTexture

	var img: Image = Image.create(24, 32, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var out: Color = Color("#2F1812")
	var hair: Color = Color("#C94E28")
	var hair_hi: Color = Color("#E87642")
	var hair_sh: Color = Color("#8E2F14")
	var skin: Color = Color("#FFDFC4")
	var blush: Color = Color("#F59A9A")
	var dress: Color = Color("#262229")
	var dress_hi: Color = Color("#3E3844")
	var cherry: Color = Color("#F03652")
	var shoe: Color = Color("#8F4E24")
	var bob: int = 1 if f == 1 else 0

	# Soft ground shadow
	_fill_ellipse(img, 12, 29, 7, 2, Color(0.18, 0.10, 0.05, 0.35))

	# High hair bun (top)
	_fill_ellipse(img, 12, 4 + bob, 5, 3, out)
	_fill_ellipse(img, 12, 4 + bob, 4, 2, hair)
	_px(img, 10, 3 + bob, hair_hi)
	_px(img, 11, 3 + bob, hair_hi)

	# Head + voluminous red hair framing face
	_fill_ellipse(img, 12, 11 + bob, 7, 6, out)
	_fill_ellipse(img, 12, 11 + bob, 6, 5, hair)
	_fill_rect(img, 8, 7 + bob, 4, 2, hair_hi)
	# Warm face oval
	_fill_ellipse(img, 12, 12 + bob, 4, 4, skin)
	# Loose red strands along cheeks
	_fill_rect(img, 6, 11 + bob, 2, 5, hair_sh)
	_fill_rect(img, 16, 11 + bob, 2, 5, hair_sh)
	# Eyes, rosy cheeks & warm smile
	_px(img, 10, 12 + bob, out)
	_px(img, 14, 12 + bob, out)
	_px(img, 9, 13 + bob, blush)
	_px(img, 15, 13 + bob, blush)
	_px(img, 11, 14 + bob, Color("#C45B5B"))
	_px(img, 12, 14 + bob, Color("#C45B5B"))
	_px(img, 13, 14 + bob, Color("#C45B5B"))

	# Black cherry-print sundress (flared skirt)
	for dy: int in range(10):
		var half_w: int = 4 + (dy >> 1)
		_fill_rect(img, 12 - half_w - 1, 17 + dy + bob, half_w * 2 + 2, 1, out)
		_fill_rect(img, 12 - half_w, 17 + dy + bob, half_w * 2, 1, dress)
	_fill_rect(img, 10, 18 + bob, 2, 7, dress_hi)
	# Tiny vibrant red cherry dots on dress!
	_px(img, 10, 20 + bob, cherry)
	_px(img, 14, 21 + bob, cherry)
	_px(img, 9, 24 + bob, cherry)
	_px(img, 13, 24 + bob, cherry)
	_px(img, 16, 25 + bob, cherry)

	# Little arms
	_fill_rect(img, 6, 18 + bob, 2, 4, skin)
	_fill_rect(img, 16, 18 + bob, 2, 4, skin)

	# Animated walking sandals
	var l_foot_y: int = 27 if f == 0 else 28
	var r_foot_y: int = 28 if f == 0 else 27
	_fill_rect(img, 8, l_foot_y, 3, 2, shoe)
	_fill_rect(img, 13, r_foot_y, 3, 2, shoe)

	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


# ==============================================================================
# Pixel Art Prop Builders
# ==============================================================================

static func _make_palm_sprite(sway: int) -> Image:
	var img: Image = Image.create(32, 32, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var out: Color = Color("#243A1C")
	var trunk: Color = Color("#A56734")
	var trunk_sh: Color = Color("#74421C")
	var leaf_d: Color = Color("#1F8A4C")
	var leaf_m: Color = Color("#34B866")
	var leaf_hi: Color = Color("#7CE07E")
	var dx: int = 1 if sway == 1 else 0

	# Soft ground shadow
	_fill_ellipse(img, 17, 26, 9, 4, Color(0.16, 0.12, 0.04, 0.28))
	# Curved trunk
	for i: int in range(10):
		var tx: int = 14 + (i >> 2)
		var ty: int = 26 - i
		_fill_rect(img, tx, ty, 3, 2, trunk_sh if (i & 1) == 0 else trunk)
	# Lush pixel palm crown (6 fronds radiating cleanly)
	var cx: int = 16 + dx
	var cy: int = 14
	var fronds: Array[Vector2i] = [
		Vector2i(-10, -4), Vector2i(-11, 3), Vector2i(-4, -9),
		Vector2i(10, -4), Vector2i(11, 3), Vector2i(4, -9),
		Vector2i(0, 9),
	]
	for fr: Vector2i in fronds:
		_draw_thick_pixel_line(img, cx, cy, cx + fr.x, cy + fr.y, 2, out)
	for fr: Vector2i in fronds:
		_draw_thick_pixel_line(img, cx, cy, cx + fr.x, cy + fr.y, 1, leaf_d)
		_draw_thick_pixel_line(img, cx, cy - 1, cx + int(fr.x * 0.75), cy + int(fr.y * 0.75) - 1, 1, leaf_m)
		_px(img, cx + int(fr.x * 0.45), cy + int(fr.y * 0.45) - 1, leaf_hi)
	# Coconuts
	_fill_rect(img, cx - 2, cy + 1, 2, 2, Color("#5E3218"))
	_fill_rect(img, cx + 1, cy + 1, 2, 2, Color("#7A4422"))
	return img


static func _make_umbrella_sprite(c1: Color, c2: Color) -> Image:
	var img: Image = Image.create(24, 24, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var out: Color = Color("#3D241C")
	_fill_ellipse(img, 13, 14, 9, 8, Color(0.16, 0.10, 0.04, 0.25))
	_fill_ellipse(img, 12, 11, 9, 9, out)
	for y: int in range(3, 20):
		for x: int in range(3, 21):
			var dx: float = float(x - 12)
			var dy: float = float(y - 11)
			var r: float = sqrt(dx * dx + dy * dy)
			if r <= 8.0:
				var ang: float = atan2(dy, dx) + PI
				var wedge: int = int(floor(ang / (TAU / 8.0)))
				var col: Color = c1 if (wedge & 1) == 0 else c2
				if r > 6.6:
					col = col.darkened(0.22)
				elif dy < -2.0:
					col = col.lightened(0.14)
				_px(img, x, y, col)
	_fill_rect(img, 11, 10, 2, 2, Color("#FFD24C"))
	return img


static func _make_sandcastle_sprite(frame: int) -> Image:
	var img: Image = Image.create(24, 24, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var out: Color = Color("#7A4D22")
	var sand: Color = Color("#F5CE7A")
	var hi: Color = Color("#FFEAB3")
	var sh: Color = Color("#CF9C4A")
	_fill_ellipse(img, 12, 20, 9, 3, Color(0.20, 0.12, 0.04, 0.26))
	_fill_rect(img, 4, 11, 16, 9, out)
	_fill_rect(img, 5, 12, 14, 7, sand)
	_fill_rect(img, 5, 12, 14, 2, hi)
	_fill_rect(img, 15, 12, 4, 7, sh)
	# Battlements
	for bx: int in [4, 9, 14, 18]:
		_fill_rect(img, bx, 9, 3, 3, out)
		_fill_rect(img, bx + 1, 10, 1, 2, hi)
	# Door arch
	_fill_rect(img, 10, 15, 4, 4, Color("#6A401B"))
	# Little waving flag
	_fill_rect(img, 11, 3, 1, 7, Color("#7A4D22"))
	var fy: int = 3 if frame == 0 else 4
	_fill_rect(img, 12, fy, 4, 2, Color("#F23B6A"))
	return img


static func _make_shell_cluster_sprite() -> Image:
	var img: Image = Image.create(16, 16, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	# Cute coral starfish + pearl shell
	var sf: Color = Color("#FF7458")
	_fill_rect(img, 4, 6, 5, 1, sf)
	_fill_rect(img, 6, 4, 1, 5, sf)
	_px(img, 5, 5, sf.lightened(0.25))
	_px(img, 7, 7, sf.darkened(0.2))
	_fill_ellipse(img, 11, 10, 3, 2, Color("#FFF4DE"))
	_px(img, 10, 9, Color("#F2A2B4"))
	return img


static func _make_pine_sprite(sway: int) -> Image:
	var img: Image = Image.create(28, 32, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var out: Color = Color("#112A1F")
	var dark: Color = Color("#1C5C42")
	var mid: Color = Color("#2C865E")
	var hi: Color = Color("#54BD7E")
	var dx: int = 1 if sway == 1 else 0
	_fill_ellipse(img, 14, 28, 8, 3, Color(0.05, 0.12, 0.08, 0.35))
	_fill_rect(img, 12, 23, 4, 5, Color("#6A3F24"))
	# 3 tiered cozy pixel pine boughs
	for tier: int in range(3):
		var ty: int = 22 - tier * 6
		var rad: int = 10 - tier * 2
		for dy: int in range(7):
			var hw: int = maxi(1, rad - dy)
			_fill_rect(img, 14 + dx - hw - 1, ty - dy, hw * 2 + 2, 1, out)
			_fill_rect(img, 14 + dx - hw, ty - dy, hw * 2, 1, dark if dy < 2 else mid)
			if dy >= 3:
				_fill_rect(img, 14 + dx - hw, ty - dy, maxi(1, hw), 1, hi)
	return img


static func _make_mushroom_cluster_sprite(glow: int) -> Image:
	var img: Image = Image.create(20, 20, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var out: Color = Color("#2C1620")
	var stem: Color = Color("#FFF0CF")
	var cap: Color = Color("#E83B5E") if glow == 0 else Color("#FF4E72")
	var spot: Color = Color("#FFE680")
	_fill_ellipse(img, 10, 17, 7, 2, Color(0.06, 0.12, 0.08, 0.32))
	# Big mushroom
	_fill_rect(img, 7, 11, 4, 6, out)
	_fill_rect(img, 8, 11, 2, 5, stem)
	_fill_ellipse(img, 9, 9, 6, 4, out)
	_fill_ellipse(img, 9, 9, 5, 3, cap)
	_px(img, 7, 8, spot)
	_px(img, 10, 7, spot)
	_px(img, 11, 9, spot)
	# Baby companion mushroom
	_fill_rect(img, 13, 13, 3, 4, out)
	_fill_rect(img, 14, 13, 1, 3, stem)
	_fill_ellipse(img, 14, 12, 3, 2, out)
	_fill_ellipse(img, 14, 12, 2, 1, cap.lightened(0.15))
	_px(img, 14, 11, spot)
	return img


static func _make_lantern_post_sprite(glow: int) -> Image:
	var img: Image = Image.create(20, 24, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var halo_a: float = 0.28 if glow == 0 else 0.42
	_fill_ellipse(img, 11, 9, 8, 8, Color(1.0, 0.90, 0.45, halo_a))
	_fill_rect(img, 8, 8, 2, 14, Color("#5E381E"))
	_fill_rect(img, 8, 6, 6, 2, Color("#5E381E"))
	_fill_rect(img, 10, 8, 4, 5, Color("#3B2010"))
	_fill_rect(img, 11, 9, 2, 3, Color("#FFF499"))
	return img


static func _make_moss_rock_sprite() -> Image:
	var img: Image = Image.create(16, 14, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	_fill_ellipse(img, 8, 9, 6, 4, Color("#354248"))
	_fill_ellipse(img, 8, 8, 5, 3, Color("#73828A"))
	_fill_rect(img, 5, 6, 5, 2, Color("#49AE68"))
	_px(img, 6, 6, Color("#8CE08A"))
	return img


# ==============================================================================
# Pixel Primitives
# ==============================================================================

static func _px(img: Image, x: int, y: int, col: Color) -> void:
	if x >= 0 and x < img.get_width() and y >= 0 and y < img.get_height():
		img.set_pixel(x, y, col)


static func _fill_rect(img: Image, x0: int, y0: int, rw: int, rh: int, col: Color) -> void:
	var w: int = img.get_width()
	var h: int = img.get_height()
	for y: int in range(maxi(0, y0), mini(h, y0 + rh)):
		for x: int in range(maxi(0, x0), mini(w, x0 + rw)):
			img.set_pixel(x, y, col)


static func _fill_rounded_box(img: Image, x0: int, y0: int, rw: int, rh: int, col: Color) -> void:
	_fill_rect(img, x0 + 1, y0, rw - 2, rh, col)
	_fill_rect(img, x0, y0 + 1, rw, rh - 2, col)


static func _fill_ellipse(img: Image, cx: int, cy: int, rx: int, ry: int, col: Color) -> void:
	var w: int = img.get_width()
	var h: int = img.get_height()
	var frx: float = maxf(0.5, float(rx))
	var fry: float = maxf(0.5, float(ry))
	for y: int in range(maxi(0, cy - ry), mini(h, cy + ry + 1)):
		for x: int in range(maxi(0, cx - rx), mini(w, cx + rx + 1)):
			var nx: float = float(x - cx) / frx
			var ny: float = float(y - cy) / fry
			if nx * nx + ny * ny <= 1.0:
				if col.a < 0.99:
					var dst: Color = img.get_pixel(x, y)
					img.set_pixel(x, y, dst.blend(col))
				else:
					img.set_pixel(x, y, col)


static func _draw_pixel_arrow(img: Image, cx: int, top_y: int, col: Color) -> void:
	# Clean symmetrical 5x7 upward arrow
	_px(img, cx, top_y, col)
	_fill_rect(img, cx - 1, top_y + 1, 3, 1, col)
	_fill_rect(img, cx - 2, top_y + 2, 5, 1, col)
	_fill_rect(img, cx - 1, top_y + 3, 3, 4, col)


static func _draw_thick_pixel_line(img: Image, x0: int, y0: int, x1: int, y1: int, radius: int, col: Color) -> void:
	var steps: int = maxi(1, maxi(absi(x1 - x0), absi(y1 - y0)))
	for i: int in range(steps + 1):
		var t: float = float(i) / float(steps)
		var px: int = int(round(lerpf(float(x0), float(x1), t)))
		var py: int = int(round(lerpf(float(y0), float(y1), t)))
		_fill_rect(img, px - radius, py - radius, radius * 2 + 1, radius * 2 + 1, col)
