class_name PixelPlayfieldView
extends Control

## Cozy Sand — Premium Pixel Art Playfield Renderer (GPU-Batched Sprite2D + PixelLab Wang Tilesets).
## Replaces procedural geometric drawing with genuine handcrafted PixelLab PNG assets:
## - Static world terrain baked ONCE per level from true 16-tile Wang autotiles
##   (Playa de las Cerezas: turquoise ocean -> foamy shore -> golden sand -> stone-curbed harbor road;
##    Bosque de las Luciérnagas: nocturnal mossy forest floor -> root-bordered woodland cobblestone).
## - Handcrafted wooden 5-bay coastal pier / forest station dock with live bay-color glow lanterns.
## - Animated PixelLab biome props (palms, umbrellas, sandcastle, red crabs / ancient trees,
##   glowing lanterns, bioluminescent mushrooms, mossy boulders) with gentle wind sway.
## - GPU-batched Sprite2D vehicles using 8 true PixelLab orientations + GPU hue-selective palette
##   shader (exact SandColorPalette fidelity), visible sand cargo fill inside the wooden bed,
##   clean non-obstructive directional arrow badges, launch squash/stretch & braking lean!
## - High-density SandSimulation (2x2 / 3x3) remains 100% independent of sprite pixel scale.

var session: PuzzleSession = null
var theme_data: Dictionary = {}
var _t: float = 0.0
var _world_rect: Rect2 = Rect2(-8.0, -10.0, 16.0, 18.0)
var _scale_px_per_unit: float = 36.0
var _origin_px: Vector2 = Vector2.ZERO
var _last_layout_size: Vector2 = Vector2.ZERO

# Scene layers (zero per-frame terrain rebuild!)
var _world_layer: Node2D = null
var _terrain_sprite: Sprite2D = null
var _station_sprite: Sprite2D = null
var _props_root: Node2D = null
var _vehicles_root: Node2D = null
var _fx_overlay: _PixelAtmosphericFX = null

var _baked_world_rect: Rect2 = Rect2()
var _prop_nodes: Array[Dictionary] = []      # {node: Sprite2D, world_pos: Vector2, world_h: float, phase: float, sway: bool}
var _vehicle_visuals: Dictionary = {}        # vehicle_id -> {root, shadow, sprite, dir_name, last_pos, prev_speed}
var _vehicle_shake: Dictionary = {}
var _vehicle_kick: Dictionary = {}
var _bay_pulse_t: float = 0.0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	clip_contents = true
	_ensure_scene_layers()
	resized.connect(_on_view_resized)


func _ensure_scene_layers() -> void:
	if _world_layer != null:
		return
	_world_layer = Node2D.new()
	_world_layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_world_layer)

	_terrain_sprite = Sprite2D.new()
	_terrain_sprite.centered = false
	_terrain_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_world_layer.add_child(_terrain_sprite)

	_station_sprite = Sprite2D.new()
	_station_sprite.centered = true
	_station_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_station_sprite.z_index = 1
	_world_layer.add_child(_station_sprite)

	_props_root = Node2D.new()
	_props_root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_props_root.z_index = 2
	_world_layer.add_child(_props_root)

	_vehicles_root = Node2D.new()
	_vehicles_root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_vehicles_root.z_index = 4
	_world_layer.add_child(_vehicles_root)

	_fx_overlay = _PixelAtmosphericFX.new()
	_fx_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fx_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx_overlay.z_index = 6
	add_child(_fx_overlay)


func bind_session(p_session: PuzzleSession, p_theme: Dictionary) -> void:
	_ensure_scene_layers()
	session = p_session
	theme_data = p_theme
	_vehicle_shake.clear()
	_vehicle_kick.clear()
	_recompute_projection()
	_bake_static_world_terrain()
	_rebuild_biome_props()
	_rebuild_vehicle_sprites()
	_layout_static_layers()
	_sync_vehicles(0.0)
	if _fx_overlay != null:
		_fx_overlay.bind(self, session, _is_forest())
		_fx_overlay.queue_redraw()


func _is_forest() -> bool:
	return str(theme_data.get("prop_style", "beach")) == "forest"


func trigger_blocked_feedback(vehicle_id: String) -> void:
	_vehicle_shake[vehicle_id] = 0.28


func trigger_launch_kick(vehicle_id: String) -> void:
	_vehicle_kick[vehicle_id] = 0.22


func _on_view_resized() -> void:
	if session == null:
		return
	_recompute_projection()
	_layout_static_layers()
	_sync_vehicles(0.0)


func step_visuals(delta: float) -> void:
	if not visible or session == null:
		return
	_t += delta
	_bay_pulse_t += delta
	if size != _last_layout_size and size.x >= 10.0 and size.y >= 10.0:
		_recompute_projection()
		_layout_static_layers()

	for k: String in _vehicle_shake.keys():
		var rem: float = float(_vehicle_shake[k]) - delta
		if rem <= 0.0:
			_vehicle_shake.erase(k)
		else:
			_vehicle_shake[k] = rem
	for k2: String in _vehicle_kick.keys():
		var rem2: float = float(_vehicle_kick[k2]) - delta
		if rem2 <= 0.0:
			_vehicle_kick.erase(k2)
		else:
			_vehicle_kick[k2] = rem2

	# Subtle gentle breeze sway on trees/palms & lantern glow breath (GPU transform only, zero redraw!)
	for pd: Dictionary in _prop_nodes:
		if bool(pd["sway"]):
			var sp: Sprite2D = pd["node"] as Sprite2D
			if sp != null:
				var ph: float = float(pd["phase"])
				sp.skew = sin(_t * 1.45 + ph) * 0.045

	_sync_vehicles(delta)
	if _fx_overlay != null:
		_fx_overlay.step_fx(delta)


func _recompute_projection() -> void:
	if session == null or size.x < 10.0 or size.y < 10.0:
		return
	_last_layout_size = size
	var perim: Rect2 = session.get_perimeter_rect()
	var min_x: float = perim.position.x - 1.95
	var max_x: float = perim.position.x + perim.size.x + 1.95
	var min_z: float = PuzzleSession.DEPART_ROAD_Z - 1.35
	var max_z: float = perim.position.y + perim.size.y + 1.55
	_world_rect = Rect2(Vector2(min_x, min_z), Vector2(max_x - min_x, max_z - min_z))
	var sx: float = size.x / maxf(1.0, _world_rect.size.x)
	var sy: float = size.y / maxf(1.0, _world_rect.size.y)
	_scale_px_per_unit = minf(sx, sy)
	var draw_w: float = _world_rect.size.x * _scale_px_per_unit
	var draw_h: float = _world_rect.size.y * _scale_px_per_unit
	_origin_px = Vector2((size.x - draw_w) * 0.5, (size.y - draw_h) * 0.5)


func world_to_local(wpos: Vector2) -> Vector2:
	return _origin_px + (wpos - _world_rect.position) * _scale_px_per_unit


func local_to_world(lpos: Vector2) -> Vector2:
	if _scale_px_per_unit <= 0.001:
		return Vector2.ZERO
	return _world_rect.position + (lpos - _origin_px) / _scale_px_per_unit


func world_to_global(wpos: Vector2) -> Vector2:
	return get_global_rect().position + world_to_local(wpos)


func pick_parked_vehicle_at_local(local_pos: Vector2) -> VehicleSpec:
	if session == null:
		return null
	var hit_2d: Vector2 = local_to_world(local_pos)
	var best: VehicleSpec = null
	var best_dist: float = INF
	for v: VehicleSpec in session.vehicles:
		if not v.is_parked():
			continue
		var rel: Vector2 = hit_2d - v.position
		var fwd: Vector2 = v.direction.normalized()
		var right: Vector2 = Vector2(-fwd.y, fwd.x)
		var dims: Vector3 = v.get_dimensions()
		if absf(rel.dot(right)) <= (dims.x * 0.5 + 0.30) and absf(rel.dot(fwd)) <= (dims.z * 0.5 + 0.30):
			var d: float = hit_2d.distance_squared_to(v.position)
			if d < best_dist:
				best_dist = d
				best = v
	return best


# ==============================================================================
# 1. Static Wang-Autotiled World Bakery (runs ONCE per level load -> 1 Sprite2D!)
# ==============================================================================

func _bake_static_world_terrain() -> void:
	if session == null or _terrain_sprite == null:
		return
	var is_f: bool = _is_forest()
	var perim: Rect2 = session.get_perimeter_rect()
	var pad_x: float = 4.0
	var pad_top: float = 2.6
	var pad_bot: float = 3.0
	_baked_world_rect = Rect2(
		Vector2(perim.position.x - pad_x, PuzzleSession.DEPART_ROAD_Z - pad_top),
		Vector2(perim.size.x + pad_x * 2.0, (perim.position.y + perim.size.y) - (PuzzleSession.DEPART_ROAD_Z - pad_top) + pad_bot)
	)

	# 1 tile = 1.0 world unit = 32x32 crisp PixelLab texels!
	var cols: int = clampi(int(ceil(_baked_world_rect.size.x)), 16, 36)
	var rows: int = clampi(int(ceil(_baked_world_rect.size.y)), 16, 36)
	var tw: int = 32
	var th: int = 32
	var img: Image = Image.create(cols * tw, rows * th, false, Image.FORMAT_RGBA8)

	# Build vertex terrain masks (size (cols+1) x (rows+1)) so Wang corner autotiling is 100% seamless!
	var p_left: float = perim.position.x
	var p_right: float = perim.position.x + perim.size.x
	var p_top: float = perim.position.y
	var p_bot: float = perim.position.y + perim.size.y
	var island_r: Rect2 = Rect2(
		Vector2(p_left - 1.55, PuzzleSession.DEPART_ROAD_Z - 1.05),
		Vector2((p_right - p_left) + 3.10, (p_bot - (PuzzleSession.DEPART_ROAD_Z - 1.05)) + 1.35)
	)

	var road_half: float = 0.88
	var dep_x0: float = PuzzleSession.STATION_SLOT_XS[0] - 1.35
	var dep_x1: float = p_right + 3.2
	var road_rects: Array[Rect2] = [
		Rect2(p_left - road_half, p_top - road_half, (p_right - p_left) + road_half * 2.0, road_half * 2.0),
		Rect2(p_left - road_half, p_bot - road_half, (p_right - p_left) + road_half * 2.0, road_half * 2.0),
		Rect2(p_left - road_half, p_top - road_half, road_half * 2.0, (p_bot - p_top) + road_half * 2.0),
		Rect2(p_right - road_half, p_top - road_half, road_half * 2.0, (p_bot - p_top) + road_half * 2.0),
		Rect2(dep_x0, PuzzleSession.DEPART_ROAD_Z - road_half, dep_x1 - dep_x0, road_half * 2.0),
		# Connect 5-bay station dock vertically into arrival & departure roads
		Rect2(PuzzleSession.STATION_SLOT_XS[0] - 0.9, PuzzleSession.DEPART_ROAD_Z, (PuzzleSession.STATION_SLOT_XS[4] - PuzzleSession.STATION_SLOT_XS[0]) + 1.8, p_top - PuzzleSession.DEPART_ROAD_Z),
	]
	var lot_r: Rect2 = session.lot_bounds.grow(0.15)

	if not is_f:
		# PLAYA DE LAS CEREZAS: Layer 1 Ocean -> Golden Beach Sand (Wang 16-tile)
		var ts_ocean: Dictionary = PixelArtSprites.get_wang_tileset("beach_ocean_sand")
		var ts_road: Dictionary = PixelArtSprites.get_wang_tileset("beach_sand_road")
		var ocean_sheet: Image = ts_ocean.get("image", null)
		var ocean_rects: Dictionary = ts_ocean.get("rects", {})
		var road_sheet: Image = ts_road.get("image", null)
		var road_tile_rects: Dictionary = ts_road.get("rects", {})

		for ty: int in range(rows):
			for tx: int in range(cols):
				var mask_isl: int = _sample_wang_mask(tx, ty, cols, rows, func(wp: Vector2) -> bool:
					# Organic wavy coastal cove edge!
					var wave: float = sin(wp.y * 0.72) * 0.24 + cos(wp.x * 0.65) * 0.18
					return island_r.grow(wave).has_point(wp)
				)
				var mask_road: int = _sample_wang_mask(tx, ty, cols, rows, func(wp: Vector2) -> bool:
					for rr: Rect2 in road_rects:
						if rr.has_point(wp):
							return true
					return false
				)
				var dst_pt: Vector2i = Vector2i(tx * tw, ty * th)
				if mask_road > 0 and mask_isl == 15 and road_sheet != null and road_tile_rects.has(mask_road):
					img.blit_rect(road_sheet, road_tile_rects[mask_road], dst_pt)
				elif ocean_sheet != null and ocean_rects.has(mask_isl):
					img.blit_rect(ocean_sheet, ocean_rects[mask_isl], dst_pt)
				else:
					img.fill_rect(Rect2i(dst_pt, Vector2i(tw, th)), Color("#24B7D6"))
	else:
		# BOSQUE DE LAS LUCIÉRNAGAS: Deep Nocturnal Mossy Forest Floor -> Cobblestone Woodland Path (Wang 16-tile)
		var ts_for: Dictionary = PixelArtSprites.get_wang_tileset("forest_moss_path")
		var for_sheet: Image = ts_for.get("image", null)
		var for_rects: Dictionary = ts_for.get("rects", {})

		for ty: int in range(rows):
			for tx: int in range(cols):
				var mask_path: int = _sample_wang_mask(tx, ty, cols, rows, func(wp: Vector2) -> bool:
					if lot_r.has_point(wp):
						return true
					for rr: Rect2 in road_rects:
						if rr.has_point(wp):
							return true
					return false
				)
				var dst_pt: Vector2i = Vector2i(tx * tw, ty * th)
				if for_sheet != null and for_rects.has(mask_path):
					img.blit_rect(for_sheet, for_rects[mask_path], dst_pt)
				else:
					img.fill_rect(Rect2i(dst_pt, Vector2i(tw, th)), Color("#153E36"))

	# Bake realistic open-ended 5-bay vertical drive-through loading dock (ZERO side railings blocking cars!)
	# Uses genuine PixelLab weathered timber planks & brass lanterns sliced from station_pier_deck.png.
	_bake_drive_through_station_dock(img, cols * tw, rows * th, is_f)

	# Subtle organic parking-court stone border & crisp road lane guide ticks baked directly into terrain
	_bake_court_guides(img, cols * tw, rows * th, is_f, perim)

	_terrain_sprite.texture = ImageTexture.create_from_image(img)

	# Hide old horizontal bridge overlay — the 5 vertical open drive-through bays are baked cleanly above!
	if _station_sprite != null:
		_station_sprite.visible = false


func _sample_wang_mask(tx: int, ty: int, cols: int, rows: int, pred: Callable) -> int:
	var sx: float = _baked_world_rect.size.x / float(cols)
	var sy: float = _baked_world_rect.size.y / float(rows)
	var x0: float = _baked_world_rect.position.x + float(tx) * sx
	var y0: float = _baked_world_rect.position.y + float(ty) * sy
	var nw: int = 1 if bool(pred.call(Vector2(x0, y0))) else 0
	var ne: int = 1 if bool(pred.call(Vector2(x0 + sx, y0))) else 0
	var sw: int = 1 if bool(pred.call(Vector2(x0, y0 + sy))) else 0
	var se: int = 1 if bool(pred.call(Vector2(x0 + sx, y0 + sy))) else 0
	return (nw << 3) | (ne << 2) | (sw << 1) | se


func _bake_drive_through_station_dock(img: Image, img_w: int, img_h: int, is_f: bool) -> void:
	## Builds a realistic 5-bay vertical drive-through timber loading dock strictly aligned with
	## PuzzleSession's South->North vehicle path (ROAD_Z -> STATION_Z -> DEPART_ROAD_Z):
	## - South entrance and North exit of every bay are 100% OPEN drive-through ramps (zero railings!).
	## - 6 narrow wooden divider piers with glowing brass harbor lanterns sit STRICTLY BETWEEN bays.
	var sx: float = float(img_w) / _baked_world_rect.size.x
	var sy: float = float(img_h) / _baked_world_rect.size.y

	var pier_tex: Texture2D = PixelArtSprites.get_prop_texture("station_pier")
	var pier_img: Image = pier_tex.get_image() if pier_tex != null else null
	if pier_img != null and pier_img.get_format() != Image.FORMAT_RGBA8:
		pier_img.convert(Image.FORMAT_RGBA8)

	# Sample warm vertical honey-timber plank swatch & brass lantern sprite directly from PixelLab PNG
	var plank_rect: Rect2i = Rect2i(20, 22, 16, 18)
	var lantern_rect: Rect2i = Rect2i(5, 7, 16, 17)
	var bay_z0: float = PuzzleSession.STATION_Z - 1.72  # North exit edge (open!)
	var bay_z1: float = PuzzleSession.STATION_Z + 1.72  # South entry edge (open!)
	var py0: int = clampi(int((bay_z0 - _baked_world_rect.position.y) * sy), 2, img_h - 4)
	var py1: int = clampi(int((bay_z1 - _baked_world_rect.position.y) * sy), 2, img_h - 4)

	var ramp_col: Color = Color("#6B5A42") if is_f else Color("#C89B62")
	var curb_dark: Color = Color("#2C1A0E")
	var post_wood: Color = Color("#6E4424") if is_f else Color("#A66028")
	var post_hi: Color = Color("#9B6A3C") if is_f else Color("#D88E46")
	var arrow_col: Color = Color("#F5E9C2", 0.78) if is_f else Color("#FFF8DC", 0.84)

	# 1. Five OPEN drive-through timber loading lanes (flush ramps at South entry & North exit!)
	for i: int in range(PuzzleSession.STATION_SLOT_COUNT):
		var bx: float = PuzzleSession.STATION_SLOT_XS[i]
		var lx0: int = clampi(int((bx - 0.86 - _baked_world_rect.position.x) * sx), 2, img_w - 4)
		var lx1: int = clampi(int((bx + 0.86 - _baked_world_rect.position.x) * sx), 2, img_w - 4)

		# Tile genuine PixelLab timber planks vertically inside the open bay slip
		for y: int in range(py0, py1):
			for x: int in range(lx0, lx1):
				var c: Color = Color("#8F5B32") if is_f else Color("#B87338")
				if pier_img != null:
					var px_s: int = plank_rect.position.x + ((x - lx0) % plank_rect.size.x)
					var py_s: int = plank_rect.position.y + ((y - py0) % plank_rect.size.y)
					var sc: Color = pier_img.get_pixel(px_s, py_s)
					if sc.a > 0.2:
						c = sc.darkened(0.24) if is_f else sc.darkened(0.06)
				# Subtle beveled entry/exit threshold strips (flush ramp — NOT a barrier!)
				if y <= py0 + 3 or y >= py1 - 4:
					c = c.lerp(ramp_col, 0.55)
				img.set_pixel(x, y, c)

		# Subtle painted upward driveway chevron (^) just inside South bay entry guiding traffic North
		var cx: int = (lx0 + lx1) >> 1
		var chev_y: int = py1 - 12
		for dy: int in range(6):
			for thick: int in range(2):
				var lx_c: int = cx - dy - thick
				var rx_c: int = cx + dy + thick
				if lx_c >= lx0 + 2 and lx_c < lx1 - 2 and chev_y + dy < py1 - 2:
					img.set_pixel(lx_c, chev_y + dy, img.get_pixel(lx_c, chev_y + dy).blend(arrow_col))
				if rx_c >= lx0 + 2 and rx_c < lx1 - 2 and chev_y + dy < py1 - 2:
					img.set_pixel(rx_c, chev_y + dy, img.get_pixel(rx_c, chev_y + dy).blend(arrow_col))

	# 2. Six narrow vertical wooden divider piers placed STRICTLY BETWEEN lanes (never blocking cars!)
	var div_xs: Array[float] = []
	div_xs.append(PuzzleSession.STATION_SLOT_XS[0] - 1.15)
	for i: int in range(PuzzleSession.STATION_SLOT_COUNT - 1):
		div_xs.append((PuzzleSession.STATION_SLOT_XS[i] + PuzzleSession.STATION_SLOT_XS[i + 1]) * 0.5)
	div_xs.append(PuzzleSession.STATION_SLOT_XS[PuzzleSession.STATION_SLOT_COUNT - 1] + 1.15)

	for dx_w: float in div_xs:
		var dx0: int = clampi(int((dx_w - 0.24 - _baked_world_rect.position.x) * sx), 2, img_w - 4)
		var dx1: int = clampi(int((dx_w + 0.24 - _baked_world_rect.position.x) * sx), 2, img_w - 4)
		var dcx: int = (dx0 + dx1) >> 1
		# Raised timber divider curb running strictly North-South between lanes
		for y: int in range(py0 - 2, py1 + 2):
			for x: int in range(dx0, dx1):
				if x == dx0 or x == dx1 - 1 or y == py0 - 2 or y == py1 + 1:
					img.set_pixel(x, y, curb_dark)
				elif x == dx0 + 1 or x == dx0 + 2:
					img.set_pixel(x, y, post_hi)
				else:
					img.set_pixel(x, y, post_wood)
		# Blit PixelLab glowing brass harbor lantern post cleanly on the North cap of each divider pier!
		if pier_img != null:
			var lw: int = lantern_rect.size.x
			var lh: int = lantern_rect.size.y
			var ox: int = clampi(dcx - (lw >> 1), 1, img_w - lw - 1)
			var oy: int = clampi(py0 - (lh >> 1) - 1, 1, img_h - lh - 1)
			img.blend_rect(pier_img, lantern_rect, Vector2i(ox, oy))


func _bake_court_guides(img: Image, img_w: int, img_h: int, is_f: bool, perim: Rect2) -> void:
	var sx: float = float(img_w) / _baked_world_rect.size.x
	var sy: float = float(img_h) / _baked_world_rect.size.y
	# Subtle warm sunlit sandy/stone courtyard tint inside parking lot so colorful vehicles POP!
	var lr: Rect2 = session.lot_bounds
	var x0: int = clampi(int((lr.position.x - _baked_world_rect.position.x) * sx), 2, img_w - 3)
	var y0: int = clampi(int((lr.position.y - _baked_world_rect.position.y) * sy), 2, img_h - 3)
	var x1: int = clampi(int((lr.end.x - _baked_world_rect.position.x) * sx), 2, img_w - 3)
	var y1: int = clampi(int((lr.end.y - _baked_world_rect.position.y) * sy), 2, img_h - 3)

	var tint: Color = Color(0.95, 0.90, 0.78, 0.24) if is_f else Color(1.0, 0.96, 0.84, 0.28)
	var border_c: Color = Color("#463524") if is_f else Color("#B5773A")
	var inner_hi: Color = Color("#8D7A58") if is_f else Color("#FFF3D0")

	for y: int in range(y0, y1):
		for x: int in range(x0, x1):
			if x <= x0 + 2 or x >= x1 - 3 or y <= y0 + 2 or y >= y1 - 3:
				img.set_pixel(x, y, border_c)
			elif x == x0 + 3 or x == x1 - 4 or y == y0 + 3 or y == y1 - 4:
				img.set_pixel(x, y, inner_hi)
			else:
				var base: Color = img.get_pixel(x, y)
				img.set_pixel(x, y, base.blend(tint))

	# Subtle dashed center markings along arrival & departure roads
	var dash_c: Color = Color("#EADFA8", 0.70) if is_f else Color("#FFF6D8", 0.78)
	for road_z: float in [perim.position.y, PuzzleSession.DEPART_ROAD_Z]:
		var ry: int = clampi(int((road_z - _baked_world_rect.position.y) * sy), 1, img_h - 3)
		var wx: float = perim.position.x + 0.5
		while wx < perim.end.x - 0.4:
			var rx0: int = clampi(int((wx - _baked_world_rect.position.x) * sx), 1, img_w - 4)
			var rx1: int = clampi(rx0 + int(0.45 * sx), rx0 + 2, img_w - 2)
			for dy: int in range(-1, 2):
				for dx: int in range(rx0, rx1):
					var bc: Color = img.get_pixel(dx, ry + dy)
					img.set_pixel(dx, ry + dy, bc.blend(dash_c))
			wx += 1.35


# ==============================================================================
# 2. Handcrafted Biome Props & GPU-Batched 8-Dir Vehicle Sprite2Ds
# ==============================================================================

func _rebuild_biome_props() -> void:
	for ch: Node in _props_root.get_children():
		ch.queue_free()
	_prop_nodes.clear()
	if session == null:
		return

	var perim: Rect2 = session.get_perimeter_rect()
	var pl: float = perim.position.x
	var pr: float = perim.position.x + perim.size.x
	var pb: float = perim.position.y + perim.size.y
	var is_f: bool = _is_forest()

	var specs: Array[Array] = []
	if not is_f:
		# Playa de las Cerezas — lush palms, striped umbrellas, ornate sandcastle, little red crabs!
		specs = [
			["beach_palm", Vector2(pl - 1.55, PuzzleSession.STATION_Z - 0.35), 2.75, true],
			["beach_palm", Vector2(pr + 1.55, PuzzleSession.STATION_Z - 0.35), 2.75, true],
			["beach_umbrella", Vector2(pl - 1.50, 0.45), 1.75, false],
			["beach_umbrella", Vector2(pr + 1.50, 0.85), 1.75, false],
			["beach_sandcastle", Vector2(pl - 1.48, pb - 0.35), 1.85, false],
			["beach_palm", Vector2(pr + 1.55, pb - 0.25), 2.65, true],
			["beach_crab", Vector2(pl + 1.35, pb + 1.25), 1.10, false],
			["beach_sandcastle", Vector2((pl + pr) * 0.5, pb + 1.28), 1.45, false],
			["beach_crab", Vector2(pr - 1.45, pb + 1.25), 1.10, false],
		]
	else:
		# Bosque de las Luciérnagas — majestic ancient twilight trees, warm lanterns, glowing mushrooms & mossy rocks!
		specs = [
			["forest_tree", Vector2(pl - 1.55, PuzzleSession.STATION_Z - 0.35), 2.95, true],
			["forest_tree", Vector2(pr + 1.55, PuzzleSession.STATION_Z - 0.35), 2.95, true],
			["forest_lantern", Vector2(pl - 1.48, -1.65), 1.85, false],
			["forest_lantern", Vector2(pr + 1.48, -1.65), 1.85, false],
			["forest_mushroom", Vector2(pl - 1.48, 1.35), 1.55, false],
			["forest_mushroom", Vector2(pr + 1.48, 1.35), 1.55, false],
			["forest_tree", Vector2(pl - 1.55, pb - 0.15), 2.80, true],
			["forest_tree", Vector2(pr + 1.55, pb - 0.15), 2.80, true],
			["forest_rock", Vector2(pl + 1.65, pb + 1.25), 1.30, false],
			["forest_mushroom", Vector2((pl + pr) * 0.5, pb + 1.26), 1.45, false],
			["forest_lantern", Vector2(pr - 1.55, pb + 1.20), 1.65, false],
		]

	for i: int in range(specs.size()):
		var entry: Array = specs[i]
		var tex: Texture2D = PixelArtSprites.get_prop_texture(str(entry[0]))
		if tex == null:
			continue
		var sp: Sprite2D = Sprite2D.new()
		sp.texture = tex
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sp.centered = true
		_props_root.add_child(sp)
		_prop_nodes.append({
			"node": sp,
			"world_pos": entry[1] as Vector2,
			"world_h": float(entry[2]),
			"sway": bool(entry[3]),
			"phase": float(i) * 1.13,
		})


func _rebuild_vehicle_sprites() -> void:
	for ch: Node in _vehicles_root.get_children():
		ch.queue_free()
	_vehicle_visuals.clear()
	if session == null:
		return

	for v: VehicleSpec in session.vehicles:
		var root: Node2D = Node2D.new()
		root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_vehicles_root.add_child(root)

		var sp: Sprite2D = Sprite2D.new()
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sp.centered = true
		var dir_name: String = PixelArtSprites.direction_vector_to_name(v.direction)
		sp.texture = PixelArtSprites.get_vehicle_dir_texture(v.vehicle_type, dir_name)
		sp.material = PixelArtSprites.get_vehicle_material(v.color_id)
		root.add_child(sp)

		var overlay: _VehicleDetailOverlay = _VehicleDetailOverlay.new()
		overlay.z_index = 1
		root.add_child(overlay)

		_vehicle_visuals[v.id] = {
			"root": root,
			"sprite": sp,
			"overlay": overlay,
			"dir_name": dir_name,
			"prev_speed": 0.0,
		}


func _layout_static_layers() -> void:
	if session == null:
		return
	if _terrain_sprite != null and _terrain_sprite.texture != null:
		var p0: Vector2 = world_to_local(_baked_world_rect.position)
		var p1: Vector2 = world_to_local(_baked_world_rect.end)
		var tsz: Vector2 = _terrain_sprite.texture.get_size()
		_terrain_sprite.position = p0
		_terrain_sprite.scale = Vector2((p1.x - p0.x) / maxf(1.0, tsz.x), (p1.y - p0.y) / maxf(1.0, tsz.y))

	if _station_sprite != null and _station_sprite.texture != null:
		var deck_w: float = (PuzzleSession.STATION_SLOT_XS[PuzzleSession.STATION_SLOT_COUNT - 1] - PuzzleSession.STATION_SLOT_XS[0]) + 2.55
		var deck_h: float = 3.70
		var center_px: Vector2 = world_to_local(Vector2(0.0, PuzzleSession.STATION_Z))
		var tsz_s: Vector2 = _station_sprite.texture.get_size()
		_station_sprite.position = center_px
		_station_sprite.scale = Vector2((deck_w * _scale_px_per_unit) / maxf(1.0, tsz_s.x), (deck_h * _scale_px_per_unit) / maxf(1.0, tsz_s.y))

	for pd: Dictionary in _prop_nodes:
		var sp: Sprite2D = pd["node"] as Sprite2D
		if sp == null or sp.texture == null:
			continue
		var wp: Vector2 = pd["world_pos"]
		var wh: float = float(pd["world_h"])
		var tsz_p: Vector2 = sp.texture.get_size()
		var sc: float = (wh * _scale_px_per_unit) / maxf(1.0, tsz_p.y)
		sp.position = world_to_local(wp)
		sp.scale = Vector2(sc, sc)
		sp.z_index = 20 + int((wp.y + 15.0) * 5.0)


func _sync_vehicles(_delta: float) -> void:
	if session == null:
		return
	for v: VehicleSpec in session.vehicles:
		if not _vehicle_visuals.has(v.id):
			continue
		var vd: Dictionary = _vehicle_visuals[v.id]
		var root: Node2D = vd["root"] as Node2D
		var sp: Sprite2D = vd["sprite"] as Sprite2D
		var ov: _VehicleDetailOverlay = vd["overlay"] as _VehicleDetailOverlay
		var active_vis: bool = v.is_active_in_world()
		root.visible = active_vis
		if not active_vis:
			continue

		# Crisp 8-direction true PixelLab sprite selection (zero blurry sprite rotation!)
		var dir_name: String = PixelArtSprites.direction_vector_to_name(v.direction)
		if dir_name != str(vd["dir_name"]):
			vd["dir_name"] = dir_name
			sp.texture = PixelArtSprites.get_vehicle_dir_texture(v.vehicle_type, dir_name)

		var p_center: Vector2 = world_to_local(v.position)
		if _vehicle_shake.has(v.id):
			var st: float = float(_vehicle_shake[v.id])
			p_center.x += sin(st * 55.0) * 5.0 * (st / 0.28)

		# Energetic acceleration stretch / arrival braking bounce / subtle engine bob
		var sx_anim: float = 1.0
		var sy_anim: float = 1.0
		if _vehicle_kick.has(v.id):
			var kt: float = float(_vehicle_kick[v.id]) / 0.22
			var kick_p: float = sin(kt * PI)
			sx_anim = 1.0 - 0.08 * kick_p
			sy_anim = 1.0 + 0.12 * kick_p
		elif v.state == VehicleSpec.VehicleState.TRAVELING_TO_SLOT or v.state == VehicleSpec.VehicleState.EXITING_LOT or v.state == VehicleSpec.VehicleState.DEPARTING_STATION:
			var bob: float = sin(_t * 28.0 + float(v.tap_order)) * 1.6
			p_center.y += bob
			if v.current_speed > 28.0:
				sx_anim = 1.04
				sy_anim = 0.96

		root.position = p_center
		root.z_index = 10 + int((v.position.y + 15.0) * 10.0)

		# Scale crisp PixelLab sprite consistently to match exact logical vehicle dimensions!
		if sp.texture != null:
			var dims: Vector3 = v.get_dimensions()
			var max_world_span: float = maxf(dims.x, dims.z)
			var target_px: float = max_world_span * _scale_px_per_unit * 1.18
			var tex_sz: Vector2 = sp.texture.get_size()
			var base_sc: float = target_px / maxf(1.0, maxf(tex_sz.x, tex_sz.y))
			sp.scale = Vector2(base_sc * sx_anim, base_sc * sy_anim)

		ov.update_state(
			v.direction.normalized(),
			v.is_parked(),
			v.get_fill_ratio(),
			SandColorPalette.get_sand_color(v.color_id),
			_scale_px_per_unit,
			v.get_dimensions()
		)


# ==============================================================================
# Sub-overlays: Crisp Non-Obstructive Vehicle Arrow & Sand Cargo + Atmospheric FX
# ==============================================================================

class _VehicleDetailOverlay:
	extends Node2D

	var _dir: Vector2 = Vector2(0.0, -1.0)
	var _show_arrow: bool = true
	var _fill_ratio: float = 0.0
	var _sand_col: Color = Color.WHITE
	var _scale_px: float = 36.0
	var _dims: Vector3 = Vector3(1.1, 0.8, 1.8)

	func update_state(dir: Vector2, show_arrow: bool, fill_ratio: float, sand_col: Color, scale_px: float, dims: Vector3) -> void:
		if _dir.distance_squared_to(dir) > 0.002 or _show_arrow != show_arrow or absf(_fill_ratio - fill_ratio) > 0.02 or absf(_scale_px - scale_px) > 0.5:
			_dir = dir
			_show_arrow = show_arrow
			_fill_ratio = fill_ratio
			_sand_col = sand_col
			_scale_px = scale_px
			_dims = dims
			queue_redraw()

	func _draw() -> void:
		# 1. Live rising granular sand mound inside the vehicle's open wooden cargo bed!
		if _fill_ratio > 0.02:
			var back_off: Vector2 = -_dir * (_dims.z * _scale_px * 0.14)
			var mr: float = clampf(_dims.x * _scale_px * (0.24 + 0.18 * _fill_ratio), 5.0, 22.0)
			draw_circle(back_off + Vector2(0.0, 1.5), mr + 1.5, Color("#2E1A0E", 0.72))
			draw_circle(back_off, mr, _sand_col)
			draw_circle(back_off - Vector2(mr * 0.25, mr * 0.28), mr * 0.48, _sand_col.lightened(0.32))
			# Tiny sparkle grain highlights on full cargo
			draw_rect(Rect2(back_off.x - 2.0, back_off.y - mr * 0.45, 3.0, 3.0), Color("#FFFDF0", 0.85))

		# 2. Compact, super-legible directional arrow badge cleanly positioned near front hood
		# (does NOT obscure the handcrafted vehicle roof or wooden cargo bed!)
		if _show_arrow:
			var fwd: Vector2 = _dir
			var right: Vector2 = Vector2(-fwd.y, fwd.x)
			var badge_c: Vector2 = fwd * (_dims.z * _scale_px * 0.24)
			var r_bg: float = clampf(_scale_px * 0.29, 9.5, 13.0)
			draw_circle(badge_c + Vector2(0.0, 1.5), r_bg + 1.5, Color(0.10, 0.05, 0.02, 0.62))
			draw_circle(badge_c, r_bg, Color("#24140D", 0.90))
			draw_arc(badge_c, r_bg, 0.0, TAU, 16, Color("#FFF7E4", 0.72), 1.5)
			var tip: Vector2 = badge_c + fwd * (r_bg * 0.72)
			var bl: Vector2 = badge_c - fwd * (r_bg * 0.44) - right * (r_bg * 0.58)
			var br: Vector2 = badge_c - fwd * (r_bg * 0.44) + right * (r_bg * 0.58)
			draw_colored_polygon(PackedVector2Array([tip, bl, br]), Color("#FFFFFF"))


class _PixelAtmosphericFX:
	extends Control

	var _host: PixelPlayfieldView = null
	var _session: PuzzleSession = null
	var _is_forest: bool = false
	var _t: float = 0.0

	func bind(host: PixelPlayfieldView, sess: PuzzleSession, is_forest: bool) -> void:
		_host = host
		_session = sess
		_is_forest = is_forest
		queue_redraw()

	func step_fx(delta: float) -> void:
		var prev: float = _t
		_t += delta
		# Update lightweight ambient shimmer & bay lamps at 18 Hz (zero wasted 60 Hz redraws!)
		if int(_t * 18.0) != int(prev * 18.0):
			queue_redraw()

	func _draw() -> void:
		if _host == null or _session == null or size.x < 10.0 or size.y < 10.0:
			return
		# 1. Live 5-bay station dock status lanterns (color-coded & pulsing softly when collecting!)
		for i: int in range(PuzzleSession.STATION_SLOT_COUNT):
			var bx: float = PuzzleSession.STATION_SLOT_XS[i]
			var lamp_px: Vector2 = _host.world_to_local(Vector2(bx, PuzzleSession.STATION_Z - 1.55))
			var sl: Dictionary = _session.slots[i]
			var occ_id: String = str(sl["occupant_id"]) if str(sl["occupant_id"]) != "" else str(sl["reserved_by"])
			var occ_v: VehicleSpec = _session.find_vehicle(occ_id) if occ_id != "" else null
			var col_obj: SandCollector = sl["collector"]
			if occ_v != null:
				var ac: Color = SandColorPalette.get_ui_accent_color(occ_v.color_id)
				var glow_r: float = 11.0 + (4.0 * sin(_t * 9.0) if (col_obj != null and col_obj.state == SandCollector.CollectorState.COLLECTING) else 0.0)
				draw_circle(lamp_px, glow_r, Color(ac.r, ac.g, ac.b, 0.34))
				draw_rect(Rect2(lamp_px.x - 4.0, lamp_px.y - 4.0, 8.0, 8.0), Color("#2A1810"))
				draw_rect(Rect2(lamp_px.x - 3.0, lamp_px.y - 3.0, 6.0, 6.0), ac)

		# 2. Biome atmospheric life: sparkling ocean wave foam glints OR magical golden twilight fireflies!
		if _is_forest:
			for fi: int in range(14):
				var fx: float = fposmod(float(fi) * 0.17 + 0.05, 0.90) * size.x + sin(_t * 1.2 + float(fi)) * 16.0
				var fy: float = fposmod(float(fi) * 0.23 + 0.06, 0.88) * size.y + cos(_t * 1.5 + float(fi)) * 12.0
				var fa: float = 0.28 + 0.62 * (0.5 + 0.5 * sin(_t * 2.8 + float(fi) * 1.7))
				draw_circle(Vector2(fx, fy), 9.0, Color(1.0, 0.90, 0.35, fa * 0.22))
				draw_rect(Rect2(fx - 1.5, fy - 1.5, 3.0, 3.0), Color(1.0, 0.98, 0.72, fa))
		else:
			# Animated sunlit ocean foam glints along left & right outer water margins
			var shift: float = sin(_t * 1.9) * 5.0
			for wi: int in range(7):
				var wy: float = (0.08 + float(wi) * 0.13) * size.y
				var a: float = 0.35 + 0.35 * (0.5 + 0.5 * sin(_t * 2.4 + float(wi) * 1.3))
				draw_rect(Rect2(10.0 + shift, wy, 14.0, 3.0), Color(0.95, 1.0, 1.0, a))
				draw_rect(Rect2(size.x - 24.0 - shift, wy + 18.0, 14.0, 3.0), Color(0.95, 1.0, 1.0, a))
