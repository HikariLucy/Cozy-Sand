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

const ALL_BIOME_KEYS: Array[String] = [
	"beach", "forest", "sakura", "candy", "alps",
	"sunflower", "oasis", "lanterns", "clouds", "home",
]
const MAX_CACHED_WANG_BIOMES: int = 3
const MAX_CACHED_VISTAS: int = 4

static var _vista_cache: Dictionary = {}       # biome_key -> ImageTexture (180x144 crisp pixel art)
static var _vista_lru: Array[String] = []
static var _prop_variant_cache: Dictionary = {} # key -> ImageTexture
static var _wang_variant_cache: Dictionary = {} # key -> Dictionary {image, rects, tile_w, tile_h}
static var _wang_lru: Array[String] = []


static func clear_cache() -> void:
	_vista_cache.clear()
	_vista_lru.clear()
	_prop_variant_cache.clear()
	_wang_variant_cache.clear()
	_wang_lru.clear()


static func evict_unused_biomes(keep_biome: String) -> void:
	## Keeps RAM/VRAM strictly bounded across 10 destinations by retaining only the active biome
	## and at most (MAX_CACHED_WANG_BIOMES - 1) recently used Wang tilesets / vistas.
	var keep_bk: String = normalize_biome_key(keep_biome)
	while _wang_lru.size() > MAX_CACHED_WANG_BIOMES:
		var evict_k: String = _wang_lru[0]
		if evict_k == keep_bk and _wang_lru.size() > 1:
			evict_k = _wang_lru[1]
			_wang_lru.remove_at(1)
		else:
			_wang_lru.remove_at(0)
		_wang_variant_cache.erase(evict_k)
	while _vista_lru.size() > MAX_CACHED_VISTAS:
		var evict_v: String = _vista_lru[0]
		if evict_v == keep_bk and _vista_lru.size() > 1:
			evict_v = _vista_lru[1]
			_vista_lru.remove_at(1)
		else:
			_vista_lru.remove_at(0)
		_vista_cache.erase(evict_v)


static func get_cache_stats() -> Dictionary:
	return {
		"wang_cached": _wang_variant_cache.size(),
		"vistas_cached": _vista_cache.size(),
		"props_cached": _prop_variant_cache.size(),
	}


static func normalize_biome_key(prop_style: String) -> String:
	match prop_style:
		"forest", "sakura", "candy", "alps", "sunflower", "oasis", "lanterns", "clouds", "home":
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
		"sunflower":
			return {
				"sand_outer": Color("#A86624"),
				"sand_border": Color("#381D0A"),
				"playfield_outer": Color("#6DA236"),
				"playfield_border": Color("#FFE680"),
				"strip_bg": Color("#FFF9E2", 0.96),
				"strip_border": Color("#D99A22"),
				"dock_wood": Color("#B4722C"),
				"dock_post": Color("#7D4A18"),
				"dock_post_hi": Color("#E09B4A"),
				"dock_ramp": Color("#DFC478"),
				"lot_tint": Color(1.0, 0.97, 0.82, 0.30),
				"lot_border": Color("#8B5C1E"),
				"lot_hi": Color("#FFF5C2"),
			}
		"oasis":
			return {
				"sand_outer": Color("#B86E2E"),
				"sand_border": Color("#3C1E0B"),
				"playfield_outer": Color("#1E96A8"),
				"playfield_border": Color("#FFD996"),
				"strip_bg": Color("#FFF4E0", 0.96),
				"strip_border": Color("#D98232"),
				"dock_wood": Color("#9E5E2E"),
				"dock_post": Color("#6E3D1A"),
				"dock_post_hi": Color("#D68A4C"),
				"dock_ramp": Color("#E2BC7A"),
				"lot_tint": Color(1.0, 0.94, 0.80, 0.30),
				"lot_border": Color("#9E5A24"),
				"lot_hi": Color("#FFF0CC"),
			}
		"lanterns":
			return {
				"sand_outer": Color("#6D3248"),
				"sand_border": Color("#1E0D1E"),
				"playfield_outer": Color("#2E2356"),
				"playfield_border": Color("#FFC76B"),
				"strip_bg": Color("#2E244D", 0.95),
				"strip_border": Color("#E8A44A"),
				"dock_wood": Color("#844136"),
				"dock_post": Color("#542420"),
				"dock_post_hi": Color("#C66D52"),
				"dock_ramp": Color("#6E5468"),
				"lot_tint": Color(0.96, 0.88, 0.76, 0.24),
				"lot_border": Color("#5A3B54"),
				"lot_hi": Color("#FFD98A"),
			}
		"clouds":
			return {
				"sand_outer": Color("#5C8AC4"),
				"sand_border": Color("#1E385A"),
				"playfield_outer": Color("#5EC6F2"),
				"playfield_border": Color("#FFFFFF"),
				"strip_bg": Color("#F0F9FF", 0.96),
				"strip_border": Color("#56B2E6"),
				"dock_wood": Color("#C6905A"),
				"dock_post": Color("#8F5E34"),
				"dock_post_hi": Color("#F2C28B"),
				"dock_ramp": Color("#DDEFFA"),
				"lot_tint": Color(0.96, 0.99, 1.0, 0.34),
				"lot_border": Color("#568CB8"),
				"lot_hi": Color("#FFFFFF"),
			}
		"home":
			return {
				"sand_outer": Color("#A8464E"),
				"sand_border": Color("#38151A"),
				"playfield_outer": Color("#5E9A54"),
				"playfield_border": Color("#FFD9B8"),
				"strip_bg": Color("#FFF5EC", 0.96),
				"strip_border": Color("#DF6270"),
				"dock_wood": Color("#A66038"),
				"dock_post": Color("#753D20"),
				"dock_post_hi": Color("#DA8B5C"),
				"dock_ramp": Color("#DFB994"),
				"lot_tint": Color(1.0, 0.96, 0.90, 0.30),
				"lot_border": Color("#8E4A3B"),
				"lot_hi": Color("#FFF4E6"),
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

static func get_biome_outer_tileset(biome_key: String) -> Dictionary:
	## Fast path for TravelMapOverlay: returns ONLY outer_ts without remapping road_ts!
	var bk: String = normalize_biome_key(biome_key)
	if bk == "beach":
		return PixelArtSprites.get_wang_tileset("beach_ocean_sand")
	if bk == "forest":
		return PixelArtSprites.get_wang_tileset("forest_moss_path")
	if _wang_variant_cache.has(bk):
		var cached: Dictionary = _wang_variant_cache[bk] as Dictionary
		if cached.has("outer_ts"):
			return cached["outer_ts"] as Dictionary
	var base_outer: Dictionary = PixelArtSprites.get_wang_tileset("beach_ocean_sand")
	var out_img: Image = _remap_wang_image(base_outer.get("image", null) as Image, bk, "outer")
	return {
		"image": out_img,
		"rects": base_outer.get("rects", {}),
		"tile_w": int(base_outer.get("tile_w", 32)),
		"tile_h": int(base_outer.get("tile_h", 32)),
	}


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
		_wang_lru.erase(bk)
		_wang_lru.append(bk)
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
	_wang_lru.erase(bk)
	_wang_lru.append(bk)
	evict_unused_biomes(bk)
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
						# Jade koi pond with subtle lilypad tufts & sun ripples
						var t_w: float = clampf((lum - 0.25) * 1.4, 0.0, 1.0)
						var lp: int = ((x + 3) % 16) * ((x + 3) % 16) + ((y + 5) % 16) * ((y + 5) % 16)
						if lp < 7 and ((x / 16 + y / 16) % 3 == 0):
							or_f = 0.28; og_f = 0.66; ob_f = 0.42
						else:
							or_f = lerpf(0.18, 0.55, t_w); og_f = lerpf(0.56, 0.84, t_w); ob_f = lerpf(0.58, 0.82, t_w)
					elif is_road:
						# Japanese stepping flagstones with crisp mortar seams
						var t_r: float = clampf((lum - 0.18) * 1.8, 0.0, 1.0)
						var seam_s: float = 0.84 if ((y % 8 == 0) or ((x + (y / 8) * 5) % 10 == 0)) else 1.0
						or_f = lerpf(0.36, 0.64, t_r) * seam_s; og_f = lerpf(0.34, 0.60, t_r) * seam_s; ob_f = lerpf(0.39, 0.64, t_r) * seam_s
					else:
						if (x * 17 + y * 31) % 41 == 0 and lum > 0.68:
							or_f = 1.0; og_f = 0.722; ob_f = 0.824
						else:
							var t_g: float = clampf((lum - 0.52) * 2.1, 0.0, 1.0)
							or_f = lerpf(0.46, 0.76, t_g); og_f = lerpf(0.72, 0.90, t_g); ob_f = lerpf(0.44, 0.62, t_g)
				"candy":
					if is_water:
						# Strawberry-milk frosting canal with white sugar glints
						var t_w2: float = clampf((lum - 0.25) * 1.4, 0.0, 1.0)
						if (x * 11 + y * 29) % 47 == 0:
							or_f = 1.0; og_f = 0.96; ob_f = 0.94
						else:
							or_f = lerpf(0.86, 0.99, t_w2); og_f = lerpf(0.46, 0.78, t_w2); ob_f = lerpf(0.60, 0.84, t_w2)
					elif is_road:
						# Wafer-cocoa patisserie cobble brick
						var t_r2: float = clampf((lum - 0.18) * 1.8, 0.0, 1.0)
						var waf: float = 0.88 if ((x % 6 == 0) or (y % 6 == 0)) else 1.04
						or_f = minf(1.0, lerpf(0.44, 0.74, t_r2) * waf); og_f = minf(1.0, lerpf(0.30, 0.56, t_r2) * waf); ob_f = minf(1.0, lerpf(0.26, 0.48, t_r2) * waf)
					else:
						# Soft patisserie checkerboard vanilla-cream courtyard tiles + colorful sprinkles!
						var chk: bool = (((x >> 3) + (y >> 3)) & 1) == 0
						var spr_h: int = (x * 23 + y * 41) % 71
						if spr_h == 0 and lum > 0.70:
							or_f = 1.0; og_f = 0.54; ob_f = 0.70
						elif spr_h == 37 and lum > 0.70:
							or_f = 0.48; og_f = 0.90; ob_f = 0.80
						else:
							var t_g2: float = clampf((lum - 0.55) * 2.2, 0.0, 1.0)
							var tint_c: float = 1.0 if chk else 0.95
							or_f = lerpf(0.93, 1.0, t_g2) * tint_c; og_f = lerpf(0.82, 0.95, t_g2) * tint_c; ob_f = lerpf(0.68, 0.85, t_g2) * tint_c
				"alps":
					if is_water:
						# Glacial creek with diagonal frost-ice facets
						var t_w3: float = clampf((lum - 0.25) * 1.4, 0.0, 1.0)
						var ice_gl: float = 1.12 if ((x + y) % 11 == 0) else 1.0
						or_f = minf(1.0, lerpf(0.24, 0.72, t_w3) * ice_gl); og_f = minf(1.0, lerpf(0.52, 0.91, t_w3) * ice_gl); ob_f = minf(1.0, lerpf(0.78, 1.0, t_w3) * ice_gl)
					elif is_road:
						# Frosted alpine slate pavers
						var t_r3: float = clampf((lum - 0.18) * 1.8, 0.0, 1.0)
						var fr: float = 1.12 if ((x * 7 + y * 13) % 19 == 0) else 1.0
						or_f = minf(1.0, lerpf(0.26, 0.55, t_r3) * fr); og_f = minf(1.0, lerpf(0.31, 0.62, t_r3) * fr); ob_f = minf(1.0, lerpf(0.40, 0.72, t_r3) * fr)
					else:
						# Wind-swept snow drifts with cool blue shadow troughs
						var t_g3: float = clampf((lum - 0.52) * 2.1, 0.0, 1.0)
						var drift: float = 0.94 if (((x + y * 2) % 16) < 3) else 1.0
						or_f = lerpf(0.78, 0.97, t_g3) * drift; og_f = lerpf(0.89, 0.99, t_g3) * drift; ob_f = lerpf(0.97, 1.0, t_g3)
				"sunflower":
					if is_water:
						# Furrowed emerald-gold clover & wild sunflower field rows!
						var t_ws: float = clampf((lum - 0.25) * 1.4, 0.0, 1.0)
						var furrow: float = 0.88 if (y % 6 < 2) else 1.04
						if (x * 19 + y * 37) % 43 == 0:
							or_f = 1.0; og_f = 0.84; ob_f = 0.16
						elif (x * 19 + y * 37) % 43 == 1:
							or_f = 0.44; og_f = 0.24; ob_f = 0.08
						else:
							or_f = minf(1.0, lerpf(0.30, 0.56, t_ws) * furrow); og_f = minf(1.0, lerpf(0.58, 0.80, t_ws) * furrow); ob_f = minf(1.0, lerpf(0.18, 0.34, t_ws) * furrow)
					elif is_road:
						# Sun-baked rustic countryside gravel lane with warm pebble flecks
						var t_rs: float = clampf((lum - 0.18) * 1.8, 0.0, 1.0)
						var peb: float = 1.10 if ((x * 13 + y * 23) % 17 == 0) else 0.96
						or_f = minf(1.0, lerpf(0.58, 0.82, t_rs) * peb); og_f = minf(1.0, lerpf(0.42, 0.66, t_rs) * peb); ob_f = minf(1.0, lerpf(0.22, 0.40, t_rs) * peb)
					else:
						# Sun-dappled golden hay-meadow courtyard with subtle grass blades
						var t_gs: float = clampf((lum - 0.52) * 2.1, 0.0, 1.0)
						var blade: float = 0.92 if ((x * 7 + y * 11) % 23 == 0) else 1.0
						or_f = lerpf(0.74, 0.94, t_gs) * blade; og_f = lerpf(0.83, 0.95, t_gs); ob_f = lerpf(0.38, 0.56, t_gs) * blade
				"oasis":
					if is_water:
						# Shimmering jewel-turquoise desert lagoon with horizontal ripple crests
						var t_wo: float = clampf((lum - 0.25) * 1.4, 0.0, 1.0)
						var rip: bool = (y % 7 == 0) and (((x + y * 3) % 13) < 4)
						if rip:
							or_f = 0.64; og_f = 0.96; ob_f = 0.98
						else:
							or_f = lerpf(0.08, 0.36, t_wo); og_f = lerpf(0.56, 0.86, t_wo); ob_f = lerpf(0.66, 0.90, t_wo)
					elif is_road:
						# Carved desert sandstone mosaic flagstones with warm amber joints
						var t_ro: float = clampf((lum - 0.18) * 1.8, 0.0, 1.0)
						var joint: float = 0.82 if ((x % 8 == 0) or (y % 8 == 0)) else 1.04
						or_f = minf(1.0, lerpf(0.58, 0.82, t_ro) * joint); og_f = minf(1.0, lerpf(0.40, 0.62, t_ro) * joint); ob_f = minf(1.0, lerpf(0.24, 0.42, t_ro) * joint)
					else:
						# Wind-rippled apricot-gold desert dune ridges!
						var t_go: float = clampf((lum - 0.52) * 2.1, 0.0, 1.0)
						var dune_wave: float = 0.94 if (((y + (x >> 2)) % 8) < 2) else 1.02
						or_f = minf(1.0, lerpf(0.89, 0.99, t_go) * dune_wave); og_f = minf(1.0, lerpf(0.68, 0.86, t_go) * dune_wave); ob_f = minf(1.0, lerpf(0.38, 0.58, t_go) * dune_wave)
				"lanterns":
					if is_water:
						# Deep twilight indigo canal with gentle ripples & sparse warm golden lantern sparkles
						var t_wl: float = clampf((lum - 0.25) * 1.4, 0.0, 1.0)
						var star_glint: bool = ((x * 19 + y * 37) % 197 == 0)
						if star_glint:
							or_f = 0.96; og_f = 0.78; ob_f = 0.42
						else:
							var rip_l: float = 0.90 if (((y + (x >> 2)) % 8) == 0) else 1.04
							or_f = minf(1.0, lerpf(0.11, 0.23, t_wl) * rip_l); og_f = minf(1.0, lerpf(0.11, 0.22, t_wl) * rip_l); ob_f = minf(1.0, lerpf(0.28, 0.48, t_wl) * rip_l)
					elif is_road:
						# Rain-kissed staggered plum-slate tram cobblestones with subtle lantern specular
						var t_rl: float = clampf((lum - 0.18) * 1.8, 0.0, 1.0)
						var cob: float = 0.80 if ((y % 6 == 0) or ((x + (y / 6) * 4) % 8 == 0)) else 1.05
						or_f = minf(1.0, lerpf(0.24, 0.48, t_rl) * cob); og_f = minf(1.0, lerpf(0.21, 0.42, t_rl) * cob); ob_f = minf(1.0, lerpf(0.34, 0.58, t_rl) * cob)
					else:
						# Warm lantern-lit twilight hillside stone courtyard with subtle flagstone grid
						var t_gl: float = clampf((lum - 0.52) * 2.1, 0.0, 1.0)
						var fg: float = 0.92 if ((x % 10 == 0) or (y % 10 == 0)) else 1.0
						or_f = lerpf(0.42, 0.64, t_gl) * fg; og_f = lerpf(0.33, 0.53, t_gl) * fg; ob_f = lerpf(0.50, 0.68, t_gl) * fg
				"clouds":
					if is_water:
						# Luminous azure sky-sea with drifting pearl wisp streaks
						var t_wc: float = clampf((lum - 0.25) * 1.4, 0.0, 1.0)
						var wisp: bool = ((y % 12) == 3) and (((x + y * 2) % 18) < 6)
						if wisp:
							or_f = 0.88; og_f = 0.97; ob_f = 1.0
						else:
							or_f = lerpf(0.32, 0.76, t_wc); og_f = lerpf(0.70, 0.93, t_wc); ob_f = lerpf(0.95, 1.0, t_wc)
					elif is_road:
						# Ivory-silver sky-harbor boardwalk planks with tiny gold star rivets
						var t_rc: float = clampf((lum - 0.18) * 1.8, 0.0, 1.0)
						if (x % 16 == 8) and (y % 16 == 8):
							or_f = 1.0; og_f = 0.86; ob_f = 0.44
						else:
							var plk: float = 0.90 if (y % 5 == 0) else 1.02
							or_f = minf(1.0, lerpf(0.56, 0.82, t_rc) * plk); og_f = minf(1.0, lerpf(0.60, 0.86, t_rc) * plk); ob_f = minf(1.0, lerpf(0.68, 0.92, t_rc) * plk)
					else:
						# Fluffy sunlit cloud-deck pearl terrace with gentle scalloped lavender-blue hollows
						var t_gc: float = clampf((lum - 0.52) * 2.1, 0.0, 1.0)
						var puff: bool = (((x % 12) - 6) * ((x % 12) - 6) + ((y % 12) - 6) * ((y % 12) - 6)) > 26
						if puff:
							or_f = lerpf(0.80, 0.94, t_gc); og_f = lerpf(0.89, 0.97, t_gc); ob_f = lerpf(0.96, 1.0, t_gc)
						else:
							or_f = lerpf(0.90, 1.0, t_gc); og_f = lerpf(0.96, 1.0, t_gc); ob_f = 1.0
				"home":
					if is_water:
						# Cozy cottage hedge & blooming cherry/daisy garden border
						var t_wh: float = clampf((lum - 0.25) * 1.4, 0.0, 1.0)
						var fl: int = (x * 17 + y * 23) % 47
						if fl == 0:
							or_f = 0.96; og_f = 0.30; ob_f = 0.44
						elif fl == 21:
							or_f = 1.0; og_f = 0.90; ob_f = 0.48
						else:
							var leaf: float = 0.90 if (((x + y) % 5) == 0) else 1.02
							or_f = minf(1.0, lerpf(0.24, 0.46, t_wh) * leaf); og_f = minf(1.0, lerpf(0.54, 0.76, t_wh) * leaf); ob_f = minf(1.0, lerpf(0.28, 0.46, t_wh) * leaf)
					elif is_road:
						# Warm herringbone terracotta garden brick driveway!
						var t_rh: float = clampf((lum - 0.18) * 1.8, 0.0, 1.0)
						var brk: float = 0.84 if ((y % 6 == 0) or ((x + (y / 6) * 4) % 8 == 0)) else 1.04
						or_f = minf(1.0, lerpf(0.58, 0.82, t_rh) * brk); og_f = minf(1.0, lerpf(0.36, 0.58, t_rh) * brk); ob_f = minf(1.0, lerpf(0.28, 0.48, t_rh) * brk)
					else:
						# Warm welcoming limestone & sunlit garden patio with subtle petal flecks
						var t_gh: float = clampf((lum - 0.52) * 2.1, 0.0, 1.0)
						if (x * 29 + y * 13) % 67 == 0:
							or_f = 1.0; og_f = 0.68; ob_f = 0.76
						else:
							var pat: float = 0.95 if ((x % 12 == 0) or (y % 12 == 0)) else 1.0
							or_f = lerpf(0.84, 0.97, t_gh) * pat; og_f = lerpf(0.88, 0.96, t_gh) * pat; ob_f = lerpf(0.68, 0.82, t_gh) * pat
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
		"sunflower_tree":
			tex = _build_recolored_prop("forest_tree", "sunflower_tree")
		"sunflower_mill":
			tex = _build_recolored_prop("beach_sandcastle", "sunflower_mill")
		"sunflower_bloom":
			tex = _build_pixel_sunflower_sprite()
		"oasis_palm":
			tex = _build_recolored_prop("beach_palm", "oasis_palm")
		"oasis_tent":
			tex = _build_recolored_prop("beach_umbrella", "oasis_tent")
		"oasis_lantern":
			tex = _build_recolored_prop("forest_lantern", "oasis_lantern")
		"lantern_tree":
			tex = _build_recolored_prop("forest_tree", "lantern_tree")
		"lantern_paper":
			tex = _build_pixel_paper_lantern_sprite()
		"lantern_stall":
			tex = _build_recolored_prop("beach_sandcastle", "lantern_stall")
		"cloud_tree":
			tex = _build_recolored_prop("forest_tree", "cloud_tree")
		"cloud_lighthouse":
			tex = _build_pixel_lighthouse_sprite()
		"cloud_balloon":
			tex = _build_recolored_prop("beach_umbrella", "cloud_balloon")
		"home_cherry_tree":
			tex = _build_recolored_prop("forest_tree", "home_cherry_tree")
		"home_cottage":
			tex = _build_recolored_prop("beach_sandcastle", "home_cottage")
		"home_lantern":
			tex = _build_recolored_prop("forest_lantern", "home_lantern")
		"home_flower":
			tex = _build_pixel_cherry_bush_sprite()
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
				"sunflower_tree":
					if c.g > c.r * 1.05 or c.b > c.r * 1.05:
						var ts1: float = clampf((lum - 0.16) / 0.62, 0.0, 1.0)
						out_c = Color("#46882C").lerp(Color("#A8DA48"), ts1)
						if (x * 7 + y * 13) % 19 == 0 and ts1 > 0.40:
							out_c = Color("#FFD426")
				"sunflower_mill":
					if c.r > 0.50:
						out_c = Color("#B86B32").lerp(Color("#FFF0C8"), clampf((lum - 0.35) * 1.8, 0.0, 1.0))
				"oasis_palm":
					if c.g > c.r * 1.05:
						out_c = Color("#1C8C54").lerp(Color("#5ED87A"), clampf(lum * 1.4, 0.0, 1.0))
					elif c.r > 0.45:
						out_c = Color("#9B5A24").lerp(Color("#DF964C"), clampf(lum * 1.4, 0.0, 1.0))
				"oasis_tent":
					if c.r > c.b + 0.18:
						out_c = Color("#E06D24").lerp(Color("#FFAA44"), clampf(lum * 1.2, 0.0, 1.0))
					elif lum > 0.65:
						out_c = Color("#FFF3D4")
				"oasis_lantern":
					if c.r > 0.65 and c.g > 0.48:
						out_c = Color("#FFE87C")
					else:
						out_c = Color("#8C5220").lerp(Color("#DF9A4A"), clampf(lum * 1.4, 0.0, 1.0))
				"lantern_tree":
					if c.g > c.r * 1.05 or c.b > c.r * 1.05:
						var tl1: float = clampf((lum - 0.16) / 0.60, 0.0, 1.0)
						out_c = Color("#2C2458").lerp(Color("#6C5AA0"), tl1)
						if (x * 11 + y * 7) % 23 == 0 and tl1 > 0.38:
							out_c = Color("#FFC854")
				"lantern_stall":
					if y < int(h * 0.40):
						out_c = Color("#A82E4C").lerp(Color("#F26C7E"), clampf(lum * 1.4, 0.0, 1.0))
					else:
						out_c = Color("#4C3258").lerp(Color("#FFCE6B"), clampf((lum - 0.45) * 2.0, 0.0, 1.0))
				"cloud_tree":
					if c.g > c.r * 1.05 or c.b > c.r * 1.05:
						var tc1: float = clampf((lum - 0.16) / 0.60, 0.0, 1.0)
						out_c = Color("#3CB29C").lerp(Color("#A8F4E2"), tc1)
				"cloud_balloon":
					if c.r > c.b + 0.18:
						out_c = Color("#F25C8E").lerp(Color("#FFAAC6"), clampf(lum * 1.2, 0.0, 1.0))
					elif lum > 0.60:
						out_c = Color("#FFE87A")
				"home_cherry_tree":
					if c.g > c.r * 1.05 or c.b > c.r * 1.05:
						var th1: float = clampf((lum - 0.16) / 0.60, 0.0, 1.0)
						out_c = Color("#2E7D4A").lerp(Color("#76CC74"), th1)
						if (x * 13 + y * 17) % 17 == 0 and th1 > 0.35:
							out_c = Color("#E8324C")
				"home_cottage":
					if y < int(h * 0.42):
						out_c = Color("#C44252").lerp(Color("#F07884"), clampf(lum * 1.4, 0.0, 1.0))
					else:
						out_c = Color("#DFB484").lerp(Color("#FFF5DE"), clampf(lum * 1.5, 0.0, 1.0))
				"home_lantern":
					if c.r > 0.65 and c.g > 0.48:
						out_c = Color("#FFE484")
					else:
						out_c = Color("#7A3E36").lerp(Color("#C97864"), clampf(lum * 1.4, 0.0, 1.0))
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


static func _build_pixel_sunflower_sprite() -> Texture2D:
	## 26x32 handcrafted pixel-art blooming sunflower for Valle de los Girasoles.
	var img: Image = Image.create(26, 32, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	img.fill_rect(Rect2i(11, 16, 4, 15), Color("#2D7A38"))
	img.fill_rect(Rect2i(12, 16, 2, 14), Color("#5AC254"))
	_draw_pixel_disc(img, 8, 24, 3, Color("#4AA844"))
	_draw_pixel_disc(img, 18, 22, 3, Color("#4AA844"))
	_draw_pixel_disc(img, 13, 11, 9, Color("#5A3210"))
	for k: int in range(8):
		var ang: float = float(k) * (TAU / 8.0)
		_draw_pixel_disc(img, 13 + int(round(cos(ang) * 6.5)), 11 + int(round(sin(ang) * 6.5)), 3, Color("#FFD228"))
	_draw_pixel_disc(img, 13, 11, 5, Color("#6E3C16"))
	_draw_pixel_disc(img, 12, 10, 3, Color("#A45E24"))
	return ImageTexture.create_from_image(img)


static func _build_pixel_paper_lantern_sprite() -> Texture2D:
	## 24x32 handcrafted pixel-art glowing festival paper lantern for Ciudad de los Faroles.
	var img: Image = Image.create(24, 32, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	img.fill_rect(Rect2i(11, 1, 2, 5), Color("#FFD266"))
	img.fill_rect(Rect2i(7, 5, 10, 3), Color("#4A2028"))
	_draw_pixel_disc(img, 12, 15, 8, Color("#521828"))
	_draw_pixel_disc(img, 12, 15, 7, Color("#EE4B5E"))
	_draw_pixel_disc(img, 12, 15, 4, Color("#FFD966"))
	img.fill_rect(Rect2i(7, 22, 10, 3), Color("#4A2028"))
	img.fill_rect(Rect2i(10, 25, 4, 6), Color("#FFAE36"))
	return ImageTexture.create_from_image(img)


static func _build_pixel_lighthouse_sprite() -> Texture2D:
	## 26x36 handcrafted pixel-art pastel sky lighthouse for Islas de las Nubes.
	var img: Image = Image.create(26, 36, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	_draw_pixel_disc(img, 13, 30, 8, Color("#4BB878"))
	img.fill_rect(Rect2i(8, 12, 10, 18), Color("#FFFFFF"))
	img.fill_rect(Rect2i(8, 16, 10, 4), Color("#4AAAE8"))
	img.fill_rect(Rect2i(8, 24, 10, 4), Color("#4AAAE8"))
	img.fill_rect(Rect2i(9, 7, 8, 5), Color("#FFE26E"))
	_draw_pixel_disc(img, 13, 6, 5, Color("#E84A6A"))
	return ImageTexture.create_from_image(img)


static func _build_pixel_cherry_bush_sprite() -> Texture2D:
	## 28x24 handcrafted pixel-art blooming cherry shrub for Hogar, dulce hogar.
	var img: Image = Image.create(28, 24, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	_draw_pixel_disc(img, 9, 14, 7, Color("#245E38"))
	_draw_pixel_disc(img, 19, 14, 7, Color("#245E38"))
	_draw_pixel_disc(img, 14, 10, 7, Color("#3C9A52"))
	_draw_pixel_disc(img, 10, 13, 5, Color("#5AC266"))
	_draw_pixel_disc(img, 18, 13, 5, Color("#5AC266"))
	for pt: Vector2i in [Vector2i(9, 11), Vector2i(14, 8), Vector2i(19, 12), Vector2i(13, 15)]:
		_draw_pixel_disc(img, pt.x, pt.y, 2, Color("#EC3452"))
		img.set_pixel(pt.x - 1, pt.y - 1, Color("#FFB8C6"))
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
		_vista_lru.erase(bk)
		_vista_lru.append(bk)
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
		"sunflower":
			_paint_sunflower_vista(img, w, h)
		"oasis":
			_paint_oasis_vista(img, w, h)
		"lanterns":
			_paint_lanterns_vista(img, w, h)
		"clouds":
			_paint_clouds_vista(img, w, h)
		"home":
			_paint_home_vista(img, w, h)

	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_vista_cache[bk] = tex
	_vista_lru.erase(bk)
	_vista_lru.append(bk)
	evict_unused_biomes(bk)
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


static func _paint_sunflower_vista(img: Image, w: int, h: int) -> void:
	# Radiant golden-blue summer sky -> layered distant lavender hills -> handcrafted wooden windmill -> blooming sunflower rows!
	_paint_dither_band_sky(img, w, 0, 72, [Color("#2CA8EA"), Color("#68CCF6"), Color("#D2F4FA"), Color("#FFF4C2")])
	_draw_pixel_disc(img, 156, 20, 12, Color("#FFF49C"))
	_draw_pixel_disc(img, 156, 20, 8, Color("#FFD634"))
	for cl: Array in [[22, 16, 8], [32, 14, 10], [42, 17, 7], [116, 22, 7], [126, 20, 9]]:
		_draw_pixel_disc(img, int(cl[0]), int(cl[1]), int(cl[2]), Color("#FFFFFF"))
		_draw_pixel_disc(img, int(cl[0]), int(cl[1]) + 3, int(cl[2]) - 2, Color("#DCF2FC"))
	# Distant sunlit hills + foreground terraced sunflower ridge
	for x: int in range(w):
		var far_h: int = int(26.0 + sin(float(x) * 0.035 + 0.8) * 8.0)
		for dy0: int in range(far_h):
			img.set_pixel(x, 86 - dy0, Color("#76B864") if dy0 < far_h - 2 else Color("#A2D87C"))
		var near_h: int = int(17.0 + sin(float(x) * 0.055) * 7.0 + cos(float(x) * 0.11) * 3.0)
		for dy: int in range(near_h):
			img.set_pixel(x, 96 - dy, Color("#4E9230") if dy < near_h - 3 else Color("#7EC246"))
	# Handcrafted wooden countryside windmill with dark outline, arched door, shingled roof & lattice sails!
	img.fill_rect(Rect2i(13, 55, 16, 36), Color("#462410"))
	img.fill_rect(Rect2i(14, 56, 14, 34), Color("#C47A3C"))
	img.fill_rect(Rect2i(14, 56, 4, 34), Color("#DC9854"))
	img.fill_rect(Rect2i(24, 56, 4, 34), Color("#9E5B28"))
	img.fill_rect(Rect2i(18, 76, 6, 14), Color("#5E3218"))
	img.fill_rect(Rect2i(19, 64, 4, 5), Color("#FFE484"))
	for ry: int in range(8):
		img.fill_rect(Rect2i(11 + ry, 55 - ry, 20 - ry * 2, 1), Color("#D8483E") if (ry % 2 == 0) else Color("#B8362E"))
	# Lattice wooden windmill sails with crisp beams
	for d: int in range(-15, 16):
		var sx1: int = clampi(21 + d, 0, w - 1)
		var sy1: int = clampi(58 + d, 0, h - 1)
		var sy2: int = clampi(58 - d, 0, h - 1)
		img.fill_rect(Rect2i(sx1, sy1, 2, 2), Color("#4A2A14"))
		img.fill_rect(Rect2i(sx1, sy2, 2, 2), Color("#4A2A14"))
		if abs(d) >= 4:
			img.fill_rect(Rect2i(clampi(sx1 + 2, 0, w - 1), sy1, 3, 1), Color("#FFF6D4"))
			img.fill_rect(Rect2i(clampi(sx1 + 2, 0, w - 1), sy2, 3, 1), Color("#FFF6D4"))
	_draw_pixel_disc(img, 21, 58, 3, Color("#6E3A18"))
	# Rustic barn & wooden fence posts on right shoulder
	img.fill_rect(Rect2i(148, 68, 24, 22), Color("#5A2218"))
	img.fill_rect(Rect2i(149, 69, 22, 20), Color("#D64A3E"))
	for ry2: int in range(9):
		img.fill_rect(Rect2i(146 + ry2, 68 - ry2, 28 - ry2 * 2, 1), Color("#7D3426"))
	img.fill_rect(Rect2i(156, 77, 8, 12), Color("#FFF2D4"))
	img.fill_rect(Rect2i(157, 78, 6, 10), Color("#9E382C"))
	# Sunlit blooming meadow & golden sunflower rows framing both shoulders
	_paint_dither_band_sky(img, w, 96, h, [Color("#5C9E32"), Color("#78B840"), Color("#8EC84A")])
	for fx: int in range(4, 42, 8):
		img.fill_rect(Rect2i(fx, 98, 2, 8), Color("#6E4220"))
	img.fill_rect(Rect2i(0, 100, 44, 2), Color("#9E6434"))
	for sx: int in range(7, w - 7, 13):
		if sx > 44 and sx < 136:
			continue
		var sy_f: int = 112 + (sx % 7)
		img.fill_rect(Rect2i(sx, sy_f + 3, 2, 9), Color("#387822"))
		_draw_pixel_disc(img, sx, sy_f, 5, Color("#5A3010"))
		_draw_pixel_disc(img, sx, sy_f, 4, Color("#FFD628"))
		_draw_pixel_disc(img, sx, sy_f, 2, Color("#6C3612"))


static func _paint_oasis_vista(img: Image, w: int, h: int) -> void:
	# Warm desert amber-azure horizon -> sculpted sunlit dunes -> sandstone temple arch & palms -> sparkling oasis lagoon!
	_paint_dither_band_sky(img, w, 0, 72, [Color("#2498D8"), Color("#5CC4EE"), Color("#FFDC9E"), Color("#FFF0C4")])
	_draw_pixel_disc(img, 154, 22, 13, Color("#FFF4A8"))
	_draw_pixel_disc(img, 154, 22, 9, Color("#FFB83C"))
	# Distant desert pyramid silhouette on right horizon
	for py: int in range(28):
		var half_p: int = py
		img.fill_rect(Rect2i(clampi(154 - half_p, 0, w - 1), 62 + py, mini(half_p, w - clampi(154 - half_p, 0, w - 1)), 1), Color("#F0B462"))
		img.fill_rect(Rect2i(154, 62 + py, mini(half_p, w - 154), 1), Color("#C47A38"))
	# Sweeping multi-layer sunlit & shadowed desert dunes
	for x: int in range(w):
		var d1: int = int(20.0 + sin(float(x) * 0.045) * 10.0)
		var d2: int = int(13.0 + cos(float(x) * 0.068 + 1.1) * 7.0)
		for dy: int in range(d1):
			img.set_pixel(x, 96 - dy, Color("#D88C40") if dy < d1 - 3 else Color("#F6C070"))
		for dy2: int in range(d2):
			img.set_pixel(x, 106 - dy2, Color("#EA9F4E") if dy2 < d2 - 2 else Color("#FFD886"))
	# Striped silk nomad bazaar pavilion with gold finials on left shoulder
	img.fill_rect(Rect2i(8, 79, 26, 20), Color("#5E2414"))
	img.fill_rect(Rect2i(9, 80, 24, 18), Color("#F4D4A0"))
	img.fill_rect(Rect2i(16, 86, 10, 12), Color("#3E1A18"))
	for ry: int in range(11):
		var row_c: Color = Color("#FFF0A6") if (ry % 2 == 0) else Color("#E65A34")
		img.fill_rect(Rect2i(8 + ry, 79 - ry, 26 - ry * 2, 1), row_c)
	img.fill_rect(Rect2i(20, 65, 2, 4), Color("#FFD84A"))
	# Shimmering oasis turquoise lagoon with crisp pixel wave glints & warm golden shore
	_paint_dither_band_sky(img, w, 106, 124, [Color("#12849C"), Color("#28B0C2"), Color("#78E6EE")])
	for wy: int in range(109, 122, 4):
		for wx: int in range((wy * 5) % 14, w - 10, 20):
			img.fill_rect(Rect2i(wx, wy, 7, 1), Color("#E6FEFF"))
	_paint_dither_band_sky(img, w, 124, h, [Color("#E2A854"), Color("#F2C272")])


static func _paint_lanterns_vista(img: Image, w: int, h: int) -> void:
	# Velvety starry twilight indigo -> layered pagoda rooftops -> glowing paper lantern garlands -> canal reflections!
	_paint_dither_band_sky(img, w, 0, 84, [Color("#120D2E"), Color("#1E1648"), Color("#342566"), Color("#523980")])
	for s: int in range(30):
		var sx: int = (s * 37 + 7) % (w - 4) + 2
		var sy: int = (s * 17 + 5) % 46 + 2
		img.set_pixel(sx, sy, Color("#FFF4B8") if (s % 2 == 0) else Color("#B8D4FF"))
	# Glowing full harvest moon with soft halo
	_draw_pixel_disc(img, 156, 20, 13, Color(1.0, 0.90, 0.62, 0.28))
	_draw_pixel_disc(img, 156, 20, 9, Color("#FFF2B0"))
	# Handcrafted multi-story timber lantern townhouses with curved tile eaves on both shoulders
	for bld: Array in [[2, 58, 30, 46], [22, 72, 22, 34], [148, 54, 30, 50], [134, 70, 22, 36]]:
		var bx: int = int(bld[0]); var by: int = int(bld[1]); var bw: int = int(bld[2]); var bh: int = int(bld[3])
		img.fill_rect(Rect2i(bx, by, bw, bh), Color("#1A1230"))
		img.fill_rect(Rect2i(bx + 1, by + 1, bw - 2, bh - 2), Color("#2E214E"))
		# Curved crimson-lacquer tiled roof overhang
		img.fill_rect(Rect2i(maxi(0, bx - 3), by - 3, mini(w - maxi(0, bx - 3), bw + 6), 4), Color("#8C2C46"))
		img.fill_rect(Rect2i(maxi(0, bx - 1), by - 5, mini(w - maxi(0, bx - 1), bw + 2), 2), Color("#B83E58"))
		# Warm glowing shoji lattice windows
		img.fill_rect(Rect2i(bx + 5, by + 8, 7, 8), Color("#FFD86C"))
		img.fill_rect(Rect2i(bx + 8, by + 8, 1, 8), Color("#6A3A24"))
		img.fill_rect(Rect2i(bx + 5, by + 12, 7, 1), Color("#6A3A24"))
		if bw >= 26:
			img.fill_rect(Rect2i(bx + 16, by + 8, 7, 8), Color("#FFD86C"))
			img.fill_rect(Rect2i(bx + 19, by + 8, 1, 8), Color("#6A3A24"))
	# Draped festive paper lantern garlands with warm halos & tassels
	for lx: int in [10, 24, 38, 142, 156, 170]:
		var ly: int = 48 + int(sin(float(lx) * 0.08) * 6.0)
		_draw_pixel_disc(img, lx, ly, 6, Color(1.0, 0.72, 0.28, 0.34))
		img.fill_rect(Rect2i(lx - 2, ly - 3, 5, 6), Color("#FF565E") if (lx % 2 == 0) else Color("#FFC84A"))
		img.fill_rect(Rect2i(lx - 1, ly - 2, 3, 4), Color("#FFF4B8"))
		img.fill_rect(Rect2i(lx, ly + 3, 1, 3), Color("#FFD866"))
	_paint_dither_band_sky(img, w, 102, h, [Color("#241B46"), Color("#34275A"), Color("#48386C")])
	for rx: int in [10, 24, 156, 170]:
		for ry_r: int in range(110, h - 4, 5):
			img.fill_rect(Rect2i(rx - 2, ry_r, 5, 2), Color(1.0, 0.76, 0.32, 0.45))


static func _paint_clouds_vista(img: Image, w: int, h: int) -> void:
	# Radiant heavenly sky -> crisp pastel rainbow -> floating islands with tiny waterfalls & hot-air balloons -> billowy cloud sea!
	_paint_dither_band_sky(img, w, 0, 92, [Color("#249EE6"), Color("#5EC6F6"), Color("#A8E6FC"), Color("#E8F8FF")])
	# Crisp pastel 4-band rainbow arc on upper right
	for y: int in range(8, 86):
		for x: int in range(106, w):
			var dr: float = Vector2(float(x - 168), float(y - 86)).length()
			if dr >= 45.0 and dr < 48.0:
				img.set_pixel(x, y, Color("#FFA2C2"))
			elif dr >= 42.0 and dr < 45.0:
				img.set_pixel(x, y, Color("#FFE278"))
			elif dr >= 39.0 and dr < 42.0:
				img.set_pixel(x, y, Color("#8EEEC0"))
			elif dr >= 36.0 and dr < 39.0:
				img.set_pixel(x, y, Color("#98D8FF"))
	# Charming striped pastel hot-air balloon drifting on upper left!
	_draw_pixel_disc(img, 24, 24, 10, Color("#5A3044"))
	_draw_pixel_disc(img, 24, 24, 9, Color("#FF7CA4"))
	img.fill_rect(Rect2i(21, 16, 6, 16), Color("#FFF3B8"))
	img.fill_rect(Rect2i(23, 15, 2, 18), Color("#6ED4F8"))
	img.fill_rect(Rect2i(21, 36, 6, 4), Color("#9E6434"))
	img.set_pixel(22, 34, Color("#6E4624")); img.set_pixel(25, 34, Color("#6E4624"))
	# Floating grassy sky islands with rocky undersides & tumbling cloud-waterfalls!
	for isl: Array in [[24, 68, 12], [156, 66, 11]]:
		var ix: int = int(isl[0]); var iy: int = int(isl[1]); var ir: int = int(isl[2])
		for dy: int in range(10):
			var hw: int = maxi(2, ir - dy)
			img.fill_rect(Rect2i(ix - hw, iy + 2 + dy, hw * 2, 1), Color("#B87E4E") if dy < 5 else Color("#8A5A34"))
		_draw_pixel_disc(img, ix, iy, ir, Color("#4AB272"))
		_draw_pixel_disc(img, ix, iy - 2, ir - 3, Color("#7AE096"))
		# Shimmering sky waterfall spilling into the clouds
		img.fill_rect(Rect2i(ix + 2, iy + 4, 3, 24), Color("#9EE8FF"))
		img.fill_rect(Rect2i(ix + 3, iy + 4, 1, 24), Color("#FFFFFF"))
	# Layered billowy white & pearl cloud deck joining the floating harbor below!
	_paint_dither_band_sky(img, w, 92, h, [Color("#86D4F8"), Color("#D2F0FC"), Color("#FFFFFF")])
	for cx: int in range(8, w, 20):
		_draw_pixel_disc(img, cx, 102 + (cx % 7), 14, Color("#FFFFFF"))
		_draw_pixel_disc(img, cx, 114 + (cx % 5), 12, Color("#DDF2FC"))


static func _paint_home_vista(img: Image, w: int, h: int) -> void:
	# Heartwarming golden homecoming afternoon -> Camila's detailed stone-and-timber cherry cottage -> blossoming cherry tree & picket garden!
	_paint_dither_band_sky(img, w, 0, 76, [Color("#4AB2EA"), Color("#9AD8F6"), Color("#FFDAB8"), Color("#FFF0D2")])
	_draw_pixel_disc(img, 152, 22, 12, Color("#FFF4AA"))
	_draw_pixel_disc(img, 152, 22, 8, Color("#FFD654"))
	for cl: Array in [[24, 16, 7], [34, 15, 9], [118, 20, 7]]:
		_draw_pixel_disc(img, int(cl[0]), int(cl[1]), int(cl[2]), Color("#FFFFFF"))
	# Soft warm hillside meadows
	for x: int in range(w):
		var hh: int = int(18.0 + sin(float(x) * 0.05) * 6.0)
		for dy: int in range(hh):
			img.set_pixel(x, 96 - dy, Color("#4E924A") if dy < hh - 3 else Color("#7EC46C"))
	# Camila's welcoming storybook cottage (outlined walls, stone chimney with gentle smoke, cherry-red shingle roof, glowing windows & arched door!)
	img.fill_rect(Rect2i(30, 50, 5, 16), Color("#8E7A6A"))
	_draw_pixel_disc(img, 33, 45, 3, Color(1.0, 1.0, 1.0, 0.72))
	_draw_pixel_disc(img, 36, 40, 4, Color(1.0, 1.0, 1.0, 0.50))
	img.fill_rect(Rect2i(7, 65, 30, 28), Color("#4A2616"))
	img.fill_rect(Rect2i(8, 66, 28, 26), Color("#FFF3DE"))
	img.fill_rect(Rect2i(8, 86, 28, 6), Color("#D2B89A"))
	for ry: int in range(13):
		img.fill_rect(Rect2i(5 + ry, 65 - ry, 34 - ry * 2, 1), Color("#D84454") if (ry % 2 == 0) else Color("#B83244"))
	img.fill_rect(Rect2i(19, 76, 6, 16), Color("#7D4420"))
	img.fill_rect(Rect2i(11, 72, 6, 7), Color("#FFE074"))
	img.fill_rect(Rect2i(27, 72, 6, 7), Color("#FFE074"))
	# Handcrafted lush cherry tree with shaded foliage layers & bright cherries on right shoulder!
	img.fill_rect(Rect2i(156, 70, 6, 24), Color("#4A2614"))
	img.fill_rect(Rect2i(157, 71, 4, 22), Color("#7D4826"))
	_draw_pixel_disc(img, 159, 64, 15, Color("#245C34"))
	_draw_pixel_disc(img, 159, 63, 13, Color("#3E9A54"))
	_draw_pixel_disc(img, 155, 58, 8, Color("#68C272"))
	for ch: Array in [[152, 62], [164, 60], [159, 68], [154, 70], [166, 67], [158, 56]]:
		_draw_pixel_disc(img, int(ch[0]), int(ch[1]), 2, Color("#EC2E4E"))
		img.set_pixel(int(ch[0]) - 1, int(ch[1]) - 1, Color("#FF9EB0"))
	# White garden picket fence & flowerbed lawn joining the terracotta driveway below!
	_paint_dither_band_sky(img, w, 96, h, [Color("#54984E"), Color("#72B664"), Color("#8EC878")])
	for px: int in range(3, w - 3, 7):
		if px > 42 and px < 138:
			continue
		img.fill_rect(Rect2i(px, 95, 3, 9), Color("#FFF8EC"))
	img.fill_rect(Rect2i(0, 99, 43, 2), Color("#F0DEC4"))
	img.fill_rect(Rect2i(137, 99, 43, 2), Color("#F0DEC4"))
	for fx: int in range(8, w - 8, 14):
		if fx > 44 and fx < 136:
			continue
		img.fill_rect(Rect2i(fx, 114 + (fx % 9), 3, 3), Color("#FF6482") if (fx % 28 == 0) else Color("#FFE67A"))
