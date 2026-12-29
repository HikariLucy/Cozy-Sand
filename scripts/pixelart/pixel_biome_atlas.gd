class_name PixelBiomeAtlas
extends RefCounted

## Cozy Sand — Unified 5-Destination Pixel Art Premium Biome Atlas (ZERO PixelLab API Calls).
## Guarantees artistic cohesion between the upper Sand Artwork zone, the lower Playfield,
## and the full-screen Travel Map across all 5 playable destinations:
##   1. "beach"  — Playa de las Cerezas (existing PixelLab Beach Wang tiles + palms/umbrellas/castles/crabs)
##   2. "forest" — Bosque de las Luciérnagas (existing PixelLab Forest Wang tiles + trees/lanterns/mushrooms/rocks)
##   3. "sakura" — Jardín de Sakura (palette-harmonized Wang koi pond & spring lawn + cherry trees/lanterns/koi)
##   4. "candy"  — Pueblo de los Dulces (palette-harmonized pastel plaza & caramel brick + striped awnings/bakery trees)
##   5. "alps"   — Alpes Nevados (palette-harmonized icy creek & snowfield + snow pines/chalet lanterns/boulders)
##
## Provenance: All base tileset & prop silhouettes derive strictly from Cozy Sand's own approved
## offline PixelLab PNGs (beach_ocean_sand, beach_sand_road, forest_moss_path, props/*.png) with
## deterministic pixel-art palette remapping & handcrafted 16-bit upper sky/vista pixel canvases,
## baked ONCE per biome and cached in memory (0.0 ms per-frame rebuild overhead).

static var _vista_cache: Dictionary = {}       # biome_key -> ImageTexture (180x136 crisp pixel art)
static var _prop_variant_cache: Dictionary = {} # key -> ImageTexture
static var _wang_variant_cache: Dictionary = {} # key -> Dictionary {image, rects, tile_w, tile_h}


static func clear_cache() -> void:
	_vista_cache.clear()
	_prop_variant_cache.clear()
	_wang_variant_cache.clear()


static func normalize_biome_key(prop_style: String) -> String:
	match prop_style:
		"forest", "sakura", "candy", "alps":
			return prop_style
		_:
			return "beach"


static func get_biome_frame_palette(biome_key: String) -> Dictionary:
	## Cohesive pixel-art wood/lacquer/pastry/chalet border colors unifying Sand Frame & Playfield Frame.
	match normalize_biome_key(biome_key):
		"forest":
			return {
				"sand_outer": Color("#5C3A20"),
				"sand_border": Color("#24140B"),
				"playfield_outer": Color("#1C3B31"),
				"playfield_border": Color("#38664E"),
				"strip_bg": Color("#243E35", 0.94),
				"strip_border": Color("#4C7E62"),
				"dock_wood": Color("#8F5B32"),
				"dock_post": Color("#6E4424"),
				"dock_post_hi": Color("#9B6A3C"),
				"dock_ramp": Color("#6B5A42"),
				"lot_tint": Color(0.95, 0.90, 0.78, 0.24),
				"lot_border": Color("#463524"),
				"lot_hi": Color("#8D7A58"),
			}
		"sakura":
			return {
				"sand_outer": Color("#9E3D4E"),
				"sand_border": Color("#3E1420"),
				"playfield_outer": Color("#4D7E63"),
				"playfield_border": Color("#E89AB6"),
				"strip_bg": Color("#FFF3F7", 0.95),
				"strip_border": Color("#D97498"),
				"dock_wood": Color("#A84048"),
				"dock_post": Color("#78252E"),
				"dock_post_hi": Color("#D4626A"),
				"dock_ramp": Color("#D2B49A"),
				"lot_tint": Color(1.0, 0.95, 0.96, 0.30),
				"lot_border": Color("#8C4050"),
				"lot_hi": Color("#FFE6EF"),
			}
		"candy":
			return {
				"sand_outer": Color("#C96F4B"),
				"sand_border": Color("#542416"),
				"playfield_outer": Color("#D68C9B"),
				"playfield_border": Color("#FFF1D6"),
				"strip_bg": Color("#FFF7EC", 0.96),
				"strip_border": Color("#E0829A"),
				"dock_wood": Color("#C6834B"),
				"dock_post": Color("#9A5532"),
				"dock_post_hi": Color("#F0B078"),
				"dock_ramp": Color("#F2C6B6"),
				"lot_tint": Color(1.0, 0.97, 0.91, 0.34),
				"lot_border": Color("#B86752"),
				"lot_hi": Color("#FFF4E0"),
			}
		"alps":
			return {
				"sand_outer": Color("#6B4A34"),
				"sand_border": Color("#211610"),
				"playfield_outer": Color("#4C7EA6"),
				"playfield_border": Color("#D8EEFA"),
				"strip_bg": Color("#ECF6FC", 0.95),
				"strip_border": Color("#6DA2C8"),
				"dock_wood": Color("#7A5236"),
				"dock_post": Color("#523420"),
				"dock_post_hi": Color("#A87A54"),
				"dock_ramp": Color("#BBD6E8"),
				"lot_tint": Color(0.95, 0.98, 1.0, 0.32),
				"lot_border": Color("#4C6B84"),
				"lot_hi": Color("#FFFFFF"),
			}
		_:
			return {
				"sand_outer": Color("#B46B30"),
				"sand_border": Color("#24140B"),
				"playfield_outer": Color("#1A8FA8"),
				"playfield_border": Color("#F5D89C"),
				"strip_bg": Color("#FFF7E5", 0.95),
				"strip_border": Color("#C49458"),
				"dock_wood": Color("#B87338"),
				"dock_post": Color("#A66028"),
				"dock_post_hi": Color("#D88E46"),
				"dock_ramp": Color("#C89B62"),
				"lot_tint": Color(1.0, 0.96, 0.84, 0.28),
				"lot_border": Color("#B5773A"),
				"lot_hi": Color("#FFF3D0"),
			}


# ==============================================================================
# 1. Palette-Harmonized Wang Tilesets for Destinations 3-5 (from PixelLab base)
# ==============================================================================

static func get_biome_wang_tilesets(biome_key: String) -> Dictionary:
	## Returns {"outer_ts": Dict, "road_ts": Dict} with full 16-tile Wang rects.
	var bk: String = normalize_biome_key(biome_key)
	if bk == "beach":
		return {
			"outer_ts": PixelArtSprites.get_wang_tileset("beach_ocean_sand"),
			"road_ts": PixelArtSprites.get_wang_tileset("beach_sand_road"),
		}
	if bk == "forest":
		return {
			"outer_ts": PixelArtSprites.get_wang_tileset("forest_moss_path"),
			"road_ts": PixelArtSprites.get_wang_tileset("forest_moss_path"),
		}
	if _wang_variant_cache.has(bk):
		return _wang_variant_cache[bk] as Dictionary

	var base_outer: Dictionary = PixelArtSprites.get_wang_tileset("beach_ocean_sand")
	var base_road: Dictionary = PixelArtSprites.get_wang_tileset("beach_sand_road")
	var out_img: Image = _remap_wang_image(base_outer.get("image", null) as Image, bk, "outer")
	var rd_img: Image = _remap_wang_image(base_road.get("image", null) as Image, bk, "road")

	var res: Dictionary = {
		"outer_ts": {
			"image": out_img,
			"rects": base_outer.get("rects", {}),
			"tile_w": int(base_outer.get("tile_w", 32)),
			"tile_h": int(base_outer.get("tile_h", 32)),
		},
		"road_ts": {
			"image": rd_img,
			"rects": base_road.get("rects", {}),
			"tile_w": int(base_road.get("tile_w", 32)),
			"tile_h": int(base_road.get("tile_h", 32)),
		},
	}
	_wang_variant_cache[bk] = res
	return res


static func _remap_wang_image(src: Image, biome_key: String, role: String) -> Image:
	if src == null or src.is_empty():
		return null
	var dst: Image = src.duplicate() as Image
	if dst.is_compressed():
		dst.decompress()
	if dst.get_format() != Image.FORMAT_RGBA8:
		dst.convert(Image.FORMAT_RGBA8)
	var w: int = dst.get_width()
	var h: int = dst.get_height()
	var raw: PackedByteArray = dst.get_data()
	if raw.size() < w * h * 4:
		return dst
	for y: int in range(h):
		var row_off: int = y * w * 4
		for x: int in range(w):
			var idx: int = row_off + x * 4
			var a_b: int = raw[idx + 3]
			if a_b < 13:
				continue
			var r: float = float(raw[idx]) * (1.0 / 255.0)
			var g: float = float(raw[idx + 1]) * (1.0 / 255.0)
			var b: float = float(raw[idx + 2]) * (1.0 / 255.0)
			var lum: float = r * 0.299 + g * 0.587 + b * 0.114
			var is_water: bool = (role == "outer" and b > r + 0.08 and g > r + 0.05)
			var is_road: bool = (role == "road" and lum < 0.56 and absf(r - b) < 0.18)
			var or_f: float = r
			var og_f: float = g
			var ob_f: float = b
			match biome_key:
				"sakura":
					if is_water:
						var t_w: float = clampf((lum - 0.25) * 1.4, 0.0, 1.0)
						or_f = lerpf(0.18, 0.55, t_w); og_f = lerpf(0.56, 0.84, t_w); ob_f = lerpf(0.58, 0.82, t_w)
					elif is_road:
						var t_r: float = clampf((lum - 0.18) * 1.8, 0.0, 1.0)
						or_f = lerpf(0.36, 0.64, t_r); og_f = lerpf(0.34, 0.60, t_r); ob_f = lerpf(0.39, 0.64, t_r)
					else:
						if (x * 17 + y * 31) % 53 == 0 and lum > 0.72:
							or_f = 1.0; og_f = 0.722; ob_f = 0.824
						else:
							var t_g: float = clampf((lum - 0.52) * 2.1, 0.0, 1.0)
							or_f = lerpf(0.46, 0.76, t_g); og_f = lerpf(0.72, 0.90, t_g); ob_f = lerpf(0.44, 0.62, t_g)
				"candy":
					if is_water:
						var t_w2: float = clampf((lum - 0.25) * 1.4, 0.0, 1.0)
						or_f = lerpf(0.86, 0.99, t_w2); og_f = lerpf(0.46, 0.78, t_w2); ob_f = lerpf(0.60, 0.84, t_w2)
					elif is_road:
						var t_r2: float = clampf((lum - 0.18) * 1.8, 0.0, 1.0)
						or_f = lerpf(0.44, 0.74, t_r2); og_f = lerpf(0.30, 0.56, t_r2); ob_f = lerpf(0.26, 0.48, t_r2)
					else:
						var spr_h: int = (x * 23 + y * 41) % 79
						if spr_h == 0 and lum > 0.74:
							or_f = 1.0; og_f = 0.580; ob_f = 0.714
						elif spr_h == 37 and lum > 0.74:
							or_f = 0.549; og_f = 0.902; ob_f = 0.816
						else:
							var t_g2: float = clampf((lum - 0.55) * 2.2, 0.0, 1.0)
							or_f = lerpf(0.93, 1.0, t_g2); og_f = lerpf(0.82, 0.95, t_g2); ob_f = lerpf(0.68, 0.85, t_g2)
				"alps":
					if is_water:
						var t_w3: float = clampf((lum - 0.25) * 1.4, 0.0, 1.0)
						or_f = lerpf(0.24, 0.72, t_w3); og_f = lerpf(0.52, 0.91, t_w3); ob_f = lerpf(0.78, 1.0, t_w3)
					elif is_road:
						var t_r3: float = clampf((lum - 0.18) * 1.8, 0.0, 1.0)
						or_f = lerpf(0.26, 0.55, t_r3); og_f = lerpf(0.31, 0.62, t_r3); ob_f = lerpf(0.40, 0.72, t_r3)
					else:
						var t_g3: float = clampf((lum - 0.52) * 2.1, 0.0, 1.0)
						or_f = lerpf(0.78, 0.97, t_g3); og_f = lerpf(0.89, 0.99, t_g3); ob_f = lerpf(0.97, 1.0, t_g3)
			raw[idx] = clampi(int(round(or_f * 255.0)), 0, 255)
			raw[idx + 1] = clampi(int(round(og_f * 255.0)), 0, 255)
			raw[idx + 2] = clampi(int(round(ob_f * 255.0)), 0, 255)
	return Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, raw)


# ==============================================================================
# 2. Biome-Harmonized Handcrafted Props (derived from PixelLab base PNGs!)
# ==============================================================================

static func get_biome_prop_texture(prop_id: String) -> Texture2D:
	if _prop_variant_cache.has(prop_id):
		return _prop_variant_cache[prop_id] as Texture2D
	var tex: Texture2D = null
	match prop_id:
		"sakura_tree":
			tex = _build_recolored_prop("forest_tree", "sakura_tree")
		"sakura_lantern":
			tex = _build_recolored_prop("forest_lantern", "sakura_lantern")
		"sakura_rock":
			tex = _build_recolored_prop("forest_rock", "sakura_rock")
		"sakura_koi":
			tex = _build_pixel_koi_sprite()
		"candy_awning":
			tex = _build_recolored_prop("beach_umbrella", "candy_awning")
		"candy_tree":
			tex = _build_recolored_prop("forest_tree", "candy_tree")
		"candy_house":
			tex = _build_recolored_prop("beach_sandcastle", "candy_house")
		"candy_lantern":
			tex = _build_recolored_prop("forest_lantern", "candy_lantern")
		"alps_pine":
			tex = _build_recolored_prop("forest_tree", "alps_pine")
		"alps_lantern":
			tex = _build_recolored_prop("forest_lantern", "alps_lantern")
		"alps_rock":
			tex = _build_recolored_prop("forest_rock", "alps_rock")
		"alps_snowman":
			tex = _build_pixel_snowman_sprite()
		_:
			tex = PixelArtSprites.get_prop_texture(prop_id)
	_prop_variant_cache[prop_id] = tex
	return tex


static func _build_recolored_prop(base_prop: String, variant_kind: String) -> Texture2D:
	var base_tex: Texture2D = PixelArtSprites.get_prop_texture(base_prop)
	if base_tex == null:
		return null
	var src: Image = base_tex.get_image()
	if src == null or src.is_empty():
		return base_tex
	var dst: Image = src.duplicate() as Image
	if dst.is_compressed():
		dst.decompress()
	if dst.get_format() != Image.FORMAT_RGBA8:
		dst.convert(Image.FORMAT_RGBA8)
	var w: int = dst.get_width()
	var h: int = dst.get_height()
	for y: int in range(h):
		for x: int in range(w):
			var c: Color = dst.get_pixel(x, y)
			if c.a < 0.08:
				continue
			var lum: float = c.r * 0.299 + c.g * 0.587 + c.b * 0.114
			# Preserve crisp dark pixel-art outlines
			if lum < 0.14:
				continue
			var out_c: Color = c
			match variant_kind:
				"sakura_tree":
					# Turn teal-green canopy leaves into rich layered cherry-blossom pinks while keeping warm wood trunk!
					if c.g > c.r * 1.05 or c.b > c.r * 1.05:
						var t: float = clampf((lum - 0.16) / 0.62, 0.0, 1.0)
						out_c = Color("#8E2F54").lerp(Color("#FF9EC2"), t * 0.72).lerp(Color("#FFE8F1"), maxf(0.0, (t - 0.55) * 2.0))
				"sakura_lantern":
					# Stone garden lantern (soft warm grey-sand stone with warm glowing paper core)
					if c.r > 0.65 and c.g > 0.48:
						out_c = Color("#FFE89C")
					else:
						out_c = Color("#6C666B").lerp(Color("#C9C0C2"), clampf(lum * 1.4, 0.0, 1.0))
				"sakura_rock":
					if c.g > c.r * 1.08 or c.b > c.r * 1.08:
						out_c = Color("#F595B8").lerp(Color("#FFDCE8"), clampf(lum * 1.3, 0.0, 1.0))
				"candy_awning":
					# Strawberry-mint striped patisserie parasol!
					if c.r > c.b + 0.18:
						out_c = Color("#F25C84").lerp(Color("#FF94B4"), clampf(lum * 1.2, 0.0, 1.0))
					elif lum > 0.65:
						out_c = Color("#FFF9EE")
				"candy_tree":
					# Cotton-candy mint & strawberry-cream decorative plaza tree
					if c.g > c.r * 1.05 or c.b > c.r * 1.05:
						var t2: float = clampf((lum - 0.16) / 0.60, 0.0, 1.0)
						out_c = Color("#2D9B84").lerp(Color("#7CE8C8"), t2)
						if (x + y) % 9 == 0 and t2 > 0.45:
							out_c = Color("#FF8AB0")
				"candy_house":
					# Gingerbread & pink-icing miniature patisserie stall (from sandcastle silhouette)
					if c.r > 0.55 and c.g > 0.42:
						if y < int(h * 0.36):
							out_c = Color("#F56E94").lerp(Color("#FFC8DC"), clampf((lum - 0.45) * 2.0, 0.0, 1.0))
						else:
							out_c = Color("#C97B46").lerp(Color("#F6CE9C"), clampf((lum - 0.35) * 1.8, 0.0, 1.0))
				"candy_lantern":
					if c.r > 0.65 and c.g > 0.48:
						out_c = Color("#FFF0A6")
					else:
						out_c = Color("#9A4A68").lerp(Color("#E892AE"), clampf(lum * 1.4, 0.0, 1.0))
				"alps_pine":
					# Deep evergreen alpine pine crowned with bright sunlit snow on upper leaf clusters!
					if c.g > c.r * 1.05 or c.b > c.r * 1.05:
						var top_snow: bool = (y < int(h * 0.52) and lum > 0.42)
						if top_snow:
							out_c = Color("#CBE6F8").lerp(Color("#FFFFFF"), clampf((lum - 0.40) * 2.2, 0.0, 1.0))
						else:
							out_c = Color("#184546").lerp(Color("#3C7E76"), clampf(lum * 1.5, 0.0, 1.0))
				"alps_lantern":
					if c.r > 0.65 and c.g > 0.48:
						out_c = Color("#FFD46E")
					elif y < int(h * 0.25) and lum > 0.30:
						out_c = Color("#E8F6FF")
				"alps_rock":
					if y < int(h * 0.45) and lum > 0.28:
						out_c = Color("#D6ECFA").lerp(Color("#FFFFFF"), clampf(lum * 1.4, 0.0, 1.0))
					else:
						out_c = Color("#4B6076").lerp(Color("#8CA6BD"), clampf(lum * 1.5, 0.0, 1.0))
			out_c.a = c.a
			dst.set_pixel(x, y, out_c)
	return ImageTexture.create_from_image(dst)


static func _build_pixel_koi_sprite() -> Texture2D:
	## 24x24 handcrafted pixel-art orange-and-white koi fish with ripple shadow for Sakura pond!
	var img: Image = Image.create(24, 24, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var outline: Color = Color("#2C1814")
	var white: Color = Color("#FFF9F2")
	var orange: Color = Color("#F55D2C")
	var fin: Color = Color("#FFB894")
	# Curved graceful koi body
	var body_pts: Array[Vector2i] = [
		Vector2i(12, 5), Vector2i(13, 6), Vector2i(13, 7), Vector2i(12, 8), Vector2i(11, 9),
		Vector2i(11, 10), Vector2i(10, 11), Vector2i(10, 12), Vector2i(11, 13), Vector2i(12, 14),
		Vector2i(12, 15), Vector2i(11, 16), Vector2i(10, 17),
	]
	for p: Vector2i in body_pts:
		for dy: int in range(-2, 3):
			for dx: int in range(-2, 3):
				if dx * dx + dy * dy <= 5:
					var px: int = clampi(p.x + dx, 1, 22)
					var py: int = clampi(p.y + dy, 1, 22)
					img.set_pixel(px, py, outline)
	for i: int in range(body_pts.size()):
		var p: Vector2i = body_pts[i]
		var r2: int = 2 if (i >= 2 and i <= 8) else 1
		var col: Color = orange if (i in [1, 2, 3, 7, 8, 11]) else white
		for dy: int in range(-r2, r2 + 1):
			for dx: int in range(-r2, r2 + 1):
				if dx * dx + dy * dy <= r2 * r2:
					img.set_pixel(p.x + dx, p.y + dy, col)
	# Side pectoral fins & tail flare
	for fx: int in [8, 9, 15, 16]:
		img.set_pixel(fx, 9, fin)
		img.set_pixel(fx, 10, fin)
	img.set_pixel(9, 18, fin)
	img.set_pixel(11, 18, fin)
	img.set_pixel(10, 19, white)
	return ImageTexture.create_from_image(img)


static func _build_pixel_snowman_sprite() -> Texture2D:
	## 28x32 handcrafted pixel-art cozy snowman with cherry-red scarf & carrot nose for Snowy Alps!
	var img: Image = Image.create(28, 32, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var out_c: Color = Color("#243242")
	var snow_hi: Color = Color("#FFFFFF")
	var snow_sh: Color = Color("#C4E0F4")
	var scarf: Color = Color("#E83B5E")
	var carrot: Color = Color("#FF8426")
	var hat_c: Color = Color("#34445A")
	_draw_pixel_disc(img, 14, 23, 7, out_c)
	_draw_pixel_disc(img, 14, 23, 6, snow_sh)
	_draw_pixel_disc(img, 13, 22, 5, snow_hi)
	_draw_pixel_disc(img, 14, 13, 5, out_c)
	_draw_pixel_disc(img, 14, 13, 4, snow_sh)
	_draw_pixel_disc(img, 13, 12, 3, snow_hi)
	# Cozy cherry scarf & tail
	img.fill_rect(Rect2i(9, 16, 10, 3), scarf)
	img.fill_rect(Rect2i(16, 18, 3, 5), scarf)
	# Eyes, buttons & carrot nose
	img.set_pixel(12, 12, out_c)
	img.set_pixel(16, 12, out_c)
	img.fill_rect(Rect2i(14, 13, 3, 2), carrot)
	img.set_pixel(14, 21, out_c)
	img.set_pixel(14, 24, out_c)
	# Little cozy winter top hat
	img.fill_rect(Rect2i(9, 8, 10, 2), hat_c)
	img.fill_rect(Rect2i(11, 4, 6, 5), hat_c)
	img.fill_rect(Rect2i(11, 7, 6, 1), scarf)
	return ImageTexture.create_from_image(img)


static func _draw_pixel_disc(img: Image, cx: int, cy: int, r: int, col: Color) -> void:
	for dy: int in range(-r, r + 1):
		for dx: int in range(-r, r + 1):
			if dx * dx + dy * dy <= r * r:
				var px: int = cx + dx
				var py: int = cy + dy
				if px >= 0 and px < img.get_width() and py >= 0 and py < img.get_height():
					img.set_pixel(px, py, col)


# ==============================================================================
# 3. Unified Pixel Art Upper Scenic Vista (180x136 crisp 16-bit sky & horizon!)
# ==============================================================================

static func get_upper_pixel_vista(biome_key: String) -> ImageTexture:
	## Handcrafted 16-bit pixel-art upper backdrop unifying the top half of Gameplay
	## (behind HUD & Sand Frame) seamlessly with the lower PixelLab Playfield!
	var bk: String = normalize_biome_key(biome_key)
	if _vista_cache.has(bk):
		return _vista_cache[bk] as ImageTexture

	var w: int = 180
	var h: int = 144
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)

	match bk:
		"beach":
			_paint_beach_vista(img, w, h)
		"forest":
			_paint_forest_vista(img, w, h)
		"sakura":
			_paint_sakura_vista(img, w, h)
		"candy":
			_paint_candy_vista(img, w, h)
		"alps":
			_paint_alps_vista(img, w, h)

	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_vista_cache[bk] = tex
	return tex


static func _paint_dither_band_sky(img: Image, w: int, y0: int, y1: int, colors: Array[Color]) -> void:
	var n: int = colors.size()
	var span: float = float(maxi(1, y1 - y0))
	for y: int in range(y0, y1):
		var u: float = clampf(float(y - y0) / span, 0.0, 0.999) * float(n - 1)
		var idx: int = mini(int(floor(u)), n - 2)
		var frac: float = u - float(idx)
		var ca: Color = colors[idx]
		var cb: Color = colors[idx + 1]
		for x: int in range(w):
			# Classic crisp 16-bit Bayer 2x2 pixel-art dithering between palette bands!
			var bayer: float = float(((x & 1) * 2 + (y & 1) * 3) % 4) / 4.0
			img.set_pixel(x, y, cb if frac > bayer + 0.15 else ca)


static func _paint_beach_vista(img: Image, w: int, h: int) -> void:
	# Sunlit tropical 16-bit sky -> turquoise sea -> foamy shoreline -> sandy wooden boardwalk!
	_paint_dither_band_sky(img, w, 0, 74, [Color("#2CAEE6"), Color("#56CCF2"), Color("#9EE8FA"), Color("#D8F8F6")])
	# Pixel golden sun in upper right corner
	_draw_pixel_disc(img, 156, 22, 11, Color("#FFF3A6"))
	_draw_pixel_disc(img, 156, 22, 8, Color("#FFE25C"))
	# Fluffy pixel-art clouds
	for cl: Array in [[22, 18, 8], [31, 16, 10], [40, 19, 7], [118, 26, 7], [126, 24, 9], [134, 27, 6]]:
		_draw_pixel_disc(img, int(cl[0]), int(cl[1]), int(cl[2]), Color("#FFFFFF"))
		_draw_pixel_disc(img, int(cl[0]), int(cl[1]) + 3, int(cl[2]) - 2, Color("#DDF4FA"))
	# Distant turquoise tropical island hills on horizon
	for x: int in range(w):
		var hill_l: int = int(maxf(0.0, 12.0 - absf(float(x) - 24.0) * 0.45))
		var hill_r: int = int(maxf(0.0, 10.0 - absf(float(x) - 156.0) * 0.38))
		var hh: int = maxi(hill_l, hill_r)
		for dy: int in range(hh):
			img.set_pixel(x, 73 - dy, Color("#349A78") if dy < hh - 2 else Color("#5BC08E"))
	# Ocean bands with crisp pixel wave glints
	_paint_dither_band_sky(img, w, 74, 114, [Color("#148BA8"), Color("#1CA8C4"), Color("#2EC4D8"), Color("#7EEAF2")])
	for wy: int in range(78, 112, 6):
		for wx: int in range((wy * 7) % 16, w - 8, 22):
			img.fill_rect(Rect2i(wx, wy, 7, 1), Color("#E6FDFF"))
	# Foamy surf + warm PixelLab golden sand base seamlessly joining the lower playfield!
	for x: int in range(w):
		var surf_y: int = 113 + int(sin(float(x) * 0.14) * 2.0)
		img.fill_rect(Rect2i(x, surf_y, 1, 3), Color("#FFFBF0"))
		img.fill_rect(Rect2i(x, surf_y + 3, 1, h - (surf_y + 3)), Color("#F4D484"))
	# Subtle dithered sand grain speckles along bottom transition
	for y: int in range(118, h):
		for x: int in range(w):
			if (x * 19 + y * 37) % 17 == 0:
				img.set_pixel(x, y, Color("#DFB460"))
			elif (x * 13 + y * 29) % 23 == 0:
				img.set_pixel(x, y, Color("#FFF0BC"))
	# Cozy timber beachside railing posts along left & right edges framing the sand picture
	for rx: int in [8, 22, 156, 170]:
		img.fill_rect(Rect2i(rx, 102, 4, 24), Color("#7D471F"))
		img.fill_rect(Rect2i(rx + 1, 103, 2, 22), Color("#B87338"))
	img.fill_rect(Rect2i(0, 107, 32, 3), Color("#A66028"))
	img.fill_rect(Rect2i(148, 107, 32, 3), Color("#A66028"))


static func _paint_forest_vista(img: Image, w: int, h: int) -> void:
	# Deep starry indigo twilight sky -> layered pine silhouettes -> mossy twilight forest clearing!
	_paint_dither_band_sky(img, w, 0, 88, [Color("#0E1F38"), Color("#16314E"), Color("#1F485E"), Color("#29635E")])
	# Pixel twinkling stars
	for s: int in range(28):
		var sx: int = (s * 37 + 11) % (w - 6) + 3
		var sy: int = (s * 19 + 5) % 58 + 3
		img.set_pixel(sx, sy, Color("#FFF8C8") if s % 3 == 0 else Color("#A6D8EC"))
	# Glowing pixel crescent moon in top-right
	_draw_pixel_disc(img, 156, 20, 10, Color("#FFF6B8"))
	_draw_pixel_disc(img, 160, 18, 8, Color("#16314E"))
	# Layered twilight pine tree silhouettes across horizon
	for tx: int in range(4, w, 12):
		var th: int = 24 + ((tx * 7) % 18)
		for dy: int in range(th):
			var half: int = maxi(1, int(float(dy) * 0.32))
			var py: int = 92 - th + dy
			img.fill_rect(Rect2i(clampi(tx - half, 0, w - 1), py, mini(half * 2 + 1, w - clampi(tx - half, 0, w - 1)), 1), Color("#153A32") if dy % 4 != 0 else Color("#1D4E40"))
	# Rich mossy woodland ground matching forest_moss_path below
	_paint_dither_band_sky(img, w, 92, h, [Color("#184237"), Color("#1E5040"), Color("#225A46")])
	for y: int in range(96, h):
		for x: int in range(w):
			if (x * 23 + y * 17) % 29 == 0:
				img.set_pixel(x, y, Color("#3A7C58"))
			elif (x * 11 + y * 41) % 53 == 0:
				img.set_pixel(x, y, Color("#FFE272"))
	# Warm glowing forest lantern posts on left & right shoulders
	for lx: int in [14, 164]:
		img.fill_rect(Rect2i(lx, 96, 3, 28), Color("#4A2C16"))
		_draw_pixel_disc(img, lx + 1, 96, 6, Color(1.0, 0.85, 0.38, 0.40))
		img.fill_rect(Rect2i(lx - 1, 93, 5, 5), Color("#FFE484"))


static func _paint_sakura_vista(img: Image, w: int, h: int) -> void:
	# Soft pastel peach-to-blossom spring sky -> distant misty Kyoto pagoda & hills -> sakura canopy -> spring garden!
	_paint_dither_band_sky(img, w, 0, 82, [Color("#F6B2CA"), Color("#FFD2E0"), Color("#FFEAF0"), Color("#FFF7E8")])
	# Distant misty spring hills
	for x: int in range(w):
		var hill: int = int(14.0 + sin(float(x) * 0.05) * 7.0 + cos(float(x) * 0.11) * 4.0)
		for dy: int in range(hill):
			img.set_pixel(x, 82 - dy, Color("#A884A4") if dy < hill - 3 else Color("#C8A2BE"))
	# Charming silhouette of a Japanese pagoda roof on right shoulder & vermilion torii on left!
	img.fill_rect(Rect2i(14, 58, 3, 24), Color("#B8323E"))
	img.fill_rect(Rect2i(28, 58, 3, 24), Color("#B8323E"))
	img.fill_rect(Rect2i(10, 56, 25, 3), Color("#D83E4C"))
	img.fill_rect(Rect2i(12, 62, 21, 2), Color("#B8323E"))
	# Curved pagoda tiers on right
	img.fill_rect(Rect2i(150, 62, 16, 20), Color("#7D4454"))
	img.fill_rect(Rect2i(144, 60, 28, 3), Color("#5A2C3B"))
	img.fill_rect(Rect2i(147, 52, 22, 3), Color("#5A2C3B"))
	img.fill_rect(Rect2i(152, 46, 12, 6), Color("#7D4454"))
	# Tranquil jade koi pond strip + mossy spring garden base
	_paint_dither_band_sky(img, w, 82, 108, [Color("#429898"), Color("#68BAB8"), Color("#94D8D2")])
	_paint_dither_band_sky(img, w, 108, h, [Color("#68A662"), Color("#84C276"), Color("#96CF82")])
	# Blossoming pink sakura boughs framing top corners
	for bc: Array in [[8, 22, 14], [22, 14, 12], [172, 22, 14], [158, 14, 12]]:
		_draw_pixel_disc(img, int(bc[0]), int(bc[1]), int(bc[2]), Color("#F284AA"))
		_draw_pixel_disc(img, int(bc[0]), int(bc[1]) - 2, int(bc[2]) - 4, Color("#FFD2E2"))
	# Floating pink petals across water & lawn
	for pi: int in range(32):
		var px: int = (pi * 29 + 7) % (w - 4) + 2
		var py: int = 84 + (pi * 19) % (h - 88)
		img.fill_rect(Rect2i(px, py, 2, 1), Color("#FFC2D8"))


static func _paint_candy_vista(img: Image, w: int, h: int) -> void:
	# Sunny buttercream-sky morning -> charming pastel patisserie rooftops & striped awnings -> warm cobblestone plaza!
	_paint_dither_band_sky(img, w, 0, 74, [Color("#68C8F4"), Color("#A6E2FA"), Color("#FFECC8"), Color("#FFF7E4")])
	# Fluffy marshmallow pixel clouds
	for cl: Array in [[24, 20, 8], [34, 18, 9], [146, 20, 9], [156, 22, 7]]:
		_draw_pixel_disc(img, int(cl[0]), int(cl[1]), int(cl[2]), Color("#FFFFFF"))
	# Cozy pastel bakery cottages on left & right shoulders (never distracting behind center sand frame!)
	for house: Array in [[4, 52, 34, 48, Color("#FFE4EC"), Color("#F26C94")], [142, 50, 34, 50, Color("#E4F8F0"), Color("#48B89A")]]:
		var hx: int = int(house[0])
		var hy: int = int(house[1])
		var hw: int = int(house[2])
		var hh: int = int(house[3])
		var wall_c: Color = house[4]
		var roof_c: Color = house[5]
		img.fill_rect(Rect2i(hx, hy + 12, hw, hh - 12), wall_c)
		# Pitched frosting gable roof
		for ry: int in range(14):
			var inset: int = maxi(0, 12 - ry)
			img.fill_rect(Rect2i(hx + inset, hy + ry, hw - inset * 2, 1), roof_c)
		# Striped pastry café awning!
		for ax: int in range(0, hw, 4):
			var sc: Color = Color("#FFFFFF") if ((ax / 4) % 2 == 0) else roof_c
			img.fill_rect(Rect2i(hx + ax, hy + 26, 4, 6), sc)
		# Warm glowing bakery window
		img.fill_rect(Rect2i(hx + 10, hy + 34, 14, 10), Color("#FFE288"))
	# Pastel strawberry-cream plaza trim & warm vanilla cobblestone ground
	_paint_dither_band_sky(img, w, 98, 114, [Color("#EE8EA8"), Color("#F6B6C6")])
	_paint_dither_band_sky(img, w, 114, h, [Color("#F4DFC0"), Color("#FAEBD2")])
	for y: int in range(116, h, 6):
		for x: int in range((y % 12), w - 6, 12):
			img.fill_rect(Rect2i(x, y, 8, 1), Color("#DFC298"))


static func _paint_alps_vista(img: Image, w: int, h: int) -> void:
	# Crisp alpine twilight sky with soft emerald-cyan Aurora ribbons -> jagged snow peaks -> cozy glowing chalet & pines -> snowfield!
	_paint_dither_band_sky(img, w, 0, 78, [Color("#102442"), Color("#1B3C64"), Color("#2C5D88"), Color("#68A2C8")])
	# Gentle pixel Aurora Borealis ribbons dancing across upper sky!
	for x: int in range(w):
		var ay1: int = int(20.0 + sin(float(x) * 0.06) * 7.0)
		var ay2: int = int(32.0 + cos(float(x) * 0.05) * 6.0)
		for dy: int in range(7):
			img.set_pixel(x, ay1 + dy, Color("#48E4B6") if dy < 3 else Color("#289A98"))
		for dy2: int in range(5):
			img.set_pixel(x, ay2 + dy2, Color("#88D4FF") if dy2 < 2 else Color("#4C8EC8"))
	# Crisp pixel stars
	for s: int in range(22):
		img.set_pixel((s * 41 + 9) % (w - 4) + 2, (s * 13 + 3) % 34 + 2, Color("#FFFFFF"))
	# Snow-capped jagged Alpine peaks
	for x: int in range(w):
		var p1: float = maxf(0.0, 38.0 - absf(float(x) - 28.0) * 1.15)
		var p2: float = maxf(0.0, 44.0 - absf(float(x) - 150.0) * 1.05)
		var p3: float = maxf(0.0, 28.0 - absf(float(x) - 92.0) * 0.85)
		var mh: int = int(maxf(p1, maxf(p2, p3)))
		for dy: int in range(mh):
			var py: int = 92 - mh + dy
			var snow_cap: bool = dy < int(float(mh) * 0.42)
			img.set_pixel(x, py, Color("#F4FBFF") if snow_cap else Color("#4E7294"))
	# Cozy wooden alpine chalet silhouette with warm golden lit windows on left shoulder
	img.fill_rect(Rect2i(10, 74, 24, 18), Color("#5E3A24"))
	for ry: int in range(10):
		img.fill_rect(Rect2i(8 + ry, 74 - ry, 28 - ry * 2, 1), Color("#EFF8FF"))
	img.fill_rect(Rect2i(16, 80, 5, 5), Color("#FFD86E"))
	img.fill_rect(Rect2i(24, 80, 5, 5), Color("#FFD86E"))
	# Snow-dusted pine silhouettes along base of mountains
	for px: int in range(4, w, 14):
		if px > 42 and px < 138:
			continue
		for dy: int in range(16):
			var half: int = maxi(1, dy / 3)
			img.fill_rect(Rect2i(clampi(px - half, 0, w - 1), 86 + dy, half * 2 + 1, 1), Color("#E6F6FF") if dy < 5 else Color("#245856"))
	# Frozen creek glint + freshly fallen sparkling snowfield seamlessly joining lower playfield!
	_paint_dither_band_sky(img, w, 96, 112, [Color("#5CA0D0"), Color("#9AD0F0")])
	_paint_dither_band_sky(img, w, 112, h, [Color("#D6ECFA"), Color("#EEF8FF"), Color("#F7FCFF")])
	for y: int in range(114, h):
		for x: int in range(w):
			if (x * 29 + y * 19) % 31 == 0:
				img.set_pixel(x, y, Color("#FFFFFF"))
			elif (x * 17 + y * 37) % 27 == 0:
				img.set_pixel(x, y, Color("#B4D6EE"))
