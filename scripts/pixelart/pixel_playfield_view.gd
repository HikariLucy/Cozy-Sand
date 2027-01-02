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
var _vehicle_settle: Dictionary = {}
var _vehicle_receive: Dictionary = {}
var _vehicle_full_glint: Dictionary = {}
var _vehicle_blocker_hi: Dictionary = {}
var _hint_vehicle_id: String = ""
var vehicle_skin_id: String = "veh_classic"


func set_vehicle_skin(skin_id: String) -> void:
	vehicle_skin_id = skin_id if CosmeticCatalog.has_item(skin_id) else "veh_classic"
	for vd_v: Variant in _vehicle_visuals.values():
		var vd: Dictionary = vd_v as Dictionary
		var ov: _VehicleDetailOverlay = vd.get("overlay", null) as _VehicleDetailOverlay
		if ov != null:
			ov.set_cosmetic_skin(vehicle_skin_id)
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
	_terrain_sprite.z_index = 0
	_world_layer.add_child(_terrain_sprite)

	_station_sprite = Sprite2D.new()
	_station_sprite.centered = true
	_station_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_station_sprite.z_index = 0
	_world_layer.add_child(_station_sprite)

	_props_root = Node2D.new()
	_props_root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_props_root.y_sort_enabled = true
	_props_root.z_index = 0
	_world_layer.add_child(_props_root)

	_vehicles_root = Node2D.new()
	_vehicles_root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_vehicles_root.y_sort_enabled = true
	_vehicles_root.z_index = 0
	_world_layer.add_child(_vehicles_root)

	_fx_overlay = _PixelAtmosphericFX.new()
	_fx_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fx_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx_overlay.z_index = 0
	add_child(_fx_overlay)


func get_max_internal_z_index() -> int:
	## Structural audit helper: verifies ZERO positive z_index leaks out of PixelPlayfieldView
	## (all internal depth ordering is strictly tree-order + Y-sort, never polluting modal layers!).
	return _scan_max_z(self)


func _scan_max_z(node: Node) -> int:
	var m: int = 0
	if node is CanvasItem:
		m = maxi(m, (node as CanvasItem).z_index)
	for ch: Node in node.get_children():
		m = maxi(m, _scan_max_z(ch))
	return m


func bind_session(p_session: PuzzleSession, p_theme: Dictionary) -> void:
	_ensure_scene_layers()
	session = p_session
	theme_data = p_theme
	PixelBiomeAtlas.evict_unused_biomes(_get_biome_key())
	_vehicle_shake.clear()
	_vehicle_kick.clear()
	_vehicle_settle.clear()
	_vehicle_receive.clear()
	_vehicle_full_glint.clear()
	_vehicle_blocker_hi.clear()
	_hint_vehicle_id = ""
	_recompute_projection()
	_bake_static_world_terrain()
	_rebuild_biome_props()
	_rebuild_vehicle_sprites()
	_layout_static_layers()
	_sync_vehicles(0.0)
	if _fx_overlay != null:
		_fx_overlay.bind(self, session, _get_biome_key())
		_fx_overlay.queue_redraw()


func _get_biome_key() -> String:
	return PixelBiomeAtlas.normalize_biome_key(str(theme_data.get("prop_style", "beach")))


func _is_forest() -> bool:
	return _get_biome_key() == "forest"


func trigger_blocked_feedback(vehicle_id: String) -> void:
	_vehicle_shake[vehicle_id] = 0.28


func trigger_blocker_highlight(vehicle_id: String) -> void:
	## Highlights the actual blocking vehicle with a warm pulsing ring so the player understands why (M10.3).
	if vehicle_id != "":
		_vehicle_blocker_hi[vehicle_id] = 0.55


func set_hint_vehicle(vehicle_id: String) -> void:
	## Optional gentle golden halo highlighting a recommended tactical move (M10.3).
	_hint_vehicle_id = vehicle_id


func trigger_launch_kick(vehicle_id: String) -> void:
	_vehicle_kick[vehicle_id] = 0.24


func trigger_dock_settle(vehicle_id: String) -> void:
	## Gentle cozy suspension settle animation when a vehicle docks in a bay!
	_vehicle_settle[vehicle_id] = 0.24


func trigger_sand_receive(vehicle_id: String) -> void:
	## Subtle cushioned micro-bounce synchronized with incoming sand grains landing in cargo bed!
	_vehicle_receive[vehicle_id] = 0.14


func trigger_full_glint(vehicle_id: String) -> void:
	## Warm golden sparkle celebration pulse right as a vehicle reaches 100% cargo!
	_vehicle_full_glint[vehicle_id] = 0.34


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
	for k3: String in _vehicle_settle.keys():
		var rem3: float = float(_vehicle_settle[k3]) - delta
		if rem3 <= 0.0:
			_vehicle_settle.erase(k3)
		else:
			_vehicle_settle[k3] = rem3
	for k4: String in _vehicle_receive.keys():
		var rem4: float = float(_vehicle_receive[k4]) - delta
		if rem4 <= 0.0:
			_vehicle_receive.erase(k4)
		else:
			_vehicle_receive[k4] = rem4
	for k5: String in _vehicle_full_glint.keys():
		var rem5: float = float(_vehicle_full_glint[k5]) - delta
		if rem5 <= 0.0:
			_vehicle_full_glint.erase(k5)
		else:
			_vehicle_full_glint[k5] = rem5
	for k6: String in _vehicle_blocker_hi.keys():
		var rem6: float = float(_vehicle_blocker_hi[k6]) - delta
		if rem6 <= 0.0:
			_vehicle_blocker_hi.erase(k6)
		else:
			_vehicle_blocker_hi[k6] = rem6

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

	var bk: String = _get_biome_key()
	var is_f: bool = (bk == "forest")
	var wang_pair: Dictionary = PixelBiomeAtlas.get_biome_wang_tilesets(bk)

	# Precompute (cols+1)x(rows+1) vertex masks ONCE without GDScript lambda closure allocations!
	var vx_n: int = cols + 1
	var vy_n: int = rows + 1
	var step_x: float = _baked_world_rect.size.x / float(cols)
	var step_y: float = _baked_world_rect.size.y / float(rows)
	var bx0: float = _baked_world_rect.position.x
	var by0: float = _baked_world_rect.position.y

	if not is_f:
		var isl_grid: PackedByteArray = PackedByteArray()
		isl_grid.resize(vx_n * vy_n)
		var road_grid: PackedByteArray = PackedByteArray()
		road_grid.resize(vx_n * vy_n)
		var isl_x0: float = island_r.position.x
		var isl_y0: float = island_r.position.y
		var isl_x1: float = isl_x0 + island_r.size.x
		var isl_y1: float = isl_y0 + island_r.size.y
		for gy: int in range(vy_n):
			var wy: float = by0 + float(gy) * step_y
			var wave_y: float = sin(wy * 0.72) * 0.24
			var row_v: int = gy * vx_n
			for gx: int in range(vx_n):
				var wx: float = bx0 + float(gx) * step_x
				var wave: float = wave_y + cos(wx * 0.65) * 0.18
				if wx >= isl_x0 - wave and wx <= isl_x1 + wave and wy >= isl_y0 - wave and wy <= isl_y1 + wave:
					isl_grid[row_v + gx] = 1
				var on_r: int = 0
				for rr: Rect2 in road_rects:
					if wx >= rr.position.x and wx <= rr.position.x + rr.size.x and wy >= rr.position.y and wy <= rr.position.y + rr.size.y:
						on_r = 1
						break
				road_grid[row_v + gx] = on_r

		var ts_outer: Dictionary = wang_pair["outer_ts"]
		var ts_road: Dictionary = wang_pair["road_ts"]
		var outer_sheet: Image = ts_outer.get("image", null)
		var outer_rects: Dictionary = ts_outer.get("rects", {})
		var road_sheet: Image = ts_road.get("image", null)
		var road_tile_rects: Dictionary = ts_road.get("rects", {})

		for ty: int in range(rows):
			var r0: int = ty * vx_n
			var r1: int = r0 + vx_n
			for tx: int in range(cols):
				var mask_isl: int = (isl_grid[r0 + tx] << 3) | (isl_grid[r0 + tx + 1] << 2) | (isl_grid[r1 + tx] << 1) | isl_grid[r1 + tx + 1]
				var mask_road: int = (road_grid[r0 + tx] << 3) | (road_grid[r0 + tx + 1] << 2) | (road_grid[r1 + tx] << 1) | road_grid[r1 + tx + 1]
				var dst_pt: Vector2i = Vector2i(tx * tw, ty * th)
				if mask_road > 0 and mask_isl == 15 and road_sheet != null and road_tile_rects.has(mask_road):
					img.blit_rect(road_sheet, road_tile_rects[mask_road], dst_pt)
				elif outer_sheet != null and outer_rects.has(mask_isl):
					img.blit_rect(outer_sheet, outer_rects[mask_isl], dst_pt)
				else:
					img.fill_rect(Rect2i(dst_pt, Vector2i(tw, th)), theme_data.get("world_bg_color", Color("#24B7D6")))
	else:
		var path_grid: PackedByteArray = PackedByteArray()
		path_grid.resize(vx_n * vy_n)
		var lx0: float = lot_r.position.x
		var ly0: float = lot_r.position.y
		var lx1: float = lx0 + lot_r.size.x
		var ly1: float = ly0 + lot_r.size.y
		for gy: int in range(vy_n):
			var wy: float = by0 + float(gy) * step_y
			var row_v: int = gy * vx_n
			for gx: int in range(vx_n):
				var wx: float = bx0 + float(gx) * step_x
				if wx >= lx0 and wx <= lx1 and wy >= ly0 and wy <= ly1:
					path_grid[row_v + gx] = 1
					continue
				for rr: Rect2 in road_rects:
					if wx >= rr.position.x and wx <= rr.position.x + rr.size.x and wy >= rr.position.y and wy <= rr.position.y + rr.size.y:
						path_grid[row_v + gx] = 1
						break

		var ts_for: Dictionary = wang_pair["outer_ts"]
		var for_sheet: Image = ts_for.get("image", null)
		var for_rects: Dictionary = ts_for.get("rects", {})

		for ty: int in range(rows):
			var r0: int = ty * vx_n
			var r1: int = r0 + vx_n
			for tx: int in range(cols):
				var mask_path: int = (path_grid[r0 + tx] << 3) | (path_grid[r0 + tx + 1] << 2) | (path_grid[r1 + tx] << 1) | path_grid[r1 + tx + 1]
				var dst_pt: Vector2i = Vector2i(tx * tw, ty * th)
				if for_sheet != null and for_rects.has(mask_path):
					img.blit_rect(for_sheet, for_rects[mask_path], dst_pt)
				else:
					img.fill_rect(Rect2i(dst_pt, Vector2i(tw, th)), Color("#153E36"))

	# Bake station architecture strictly matching active strategy (M9 5-bay dock vs M10 Paseo de las Mareas)!
	if session.is_dynamic_station():
		_bake_tide_walk_promenade(img, cols * tw, rows * th, bk)
	else:
		_bake_drive_through_station_dock(img, cols * tw, rows * th, bk)

	# Subtle organic parking-court stone border & crisp road lane guide ticks baked directly into terrain
	_bake_court_guides(img, cols * tw, rows * th, bk, perim)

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


func _bake_drive_through_station_dock(img: Image, img_w: int, img_h: int, biome_key: String) -> void:
	## Builds a realistic 5-bay vertical drive-through timber loading dock strictly aligned with
	## PuzzleSession's South->North vehicle path (ROAD_Z -> STATION_Z -> DEPART_ROAD_Z):
	## - South entrance and North exit of every bay are 100% OPEN drive-through ramps (zero railings!).
	## - 6 narrow wooden divider piers with glowing brass harbor lanterns sit STRICTLY BETWEEN bays.
	var sx: float = float(img_w) / _baked_world_rect.size.x
	var sy: float = float(img_h) / _baked_world_rect.size.y
	var bp: Dictionary = PixelBiomeAtlas.get_biome_frame_palette(biome_key)

	var pier_tex: Texture2D = PixelArtSprites.get_prop_texture("station_pier")
	var pier_img: Image = pier_tex.get_image() if pier_tex != null else null
	if pier_img != null and not pier_img.is_empty():
		if pier_img.is_compressed():
			pier_img.decompress()
		if pier_img.get_format() != Image.FORMAT_RGBA8:
			pier_img.convert(Image.FORMAT_RGBA8)
	else:
		pier_img = null

	# Sample warm vertical honey-timber plank swatch & brass lantern sprite directly from PixelLab PNG
	var plank_rect: Rect2i = Rect2i(20, 22, 16, 18)
	var lantern_rect: Rect2i = Rect2i(5, 7, 16, 17)
	var bay_z0: float = PuzzleSession.STATION_Z - 1.72  # North exit edge (open!)
	var bay_z1: float = PuzzleSession.STATION_Z + 1.72  # South entry edge (open!)
	var py0: int = clampi(int((bay_z0 - _baked_world_rect.position.y) * sy), 2, img_h - 4)
	var py1: int = clampi(int((bay_z1 - _baked_world_rect.position.y) * sy), 2, img_h - 4)

	var dock_wood: Color = bp["dock_wood"]
	var ramp_col: Color = bp["dock_ramp"]
	var curb_dark: Color = Color("#2C1A0E")
	var post_wood: Color = bp["dock_post"]
	var post_hi: Color = bp["dock_post_hi"]
	var arrow_col: Color = Color("#FFF8DC", 0.84)

	# 1. Five OPEN drive-through timber loading lanes (flush ramps at South entry & North exit!)
	for i: int in range(PuzzleSession.STATION_SLOT_COUNT):
		var bx: float = PuzzleSession.STATION_SLOT_XS[i]
		var lx0: int = clampi(int((bx - 0.86 - _baked_world_rect.position.x) * sx), 2, img_w - 4)
		var lx1: int = clampi(int((bx + 0.86 - _baked_world_rect.position.x) * sx), 2, img_w - 4)

		# Tile genuine PixelLab timber planks vertically inside the open bay slip
		for y: int in range(py0, py1):
			for x: int in range(lx0, lx1):
				var c: Color = dock_wood
				if pier_img != null:
					var px_s: int = plank_rect.position.x + ((x - lx0) % plank_rect.size.x)
					var py_s: int = plank_rect.position.y + ((y - py0) % plank_rect.size.y)
					if px_s >= 0 and px_s < pier_img.get_width() and py_s >= 0 and py_s < pier_img.get_height():
						var sc: Color = pier_img.get_pixel(px_s, py_s)
						if sc.a > 0.2:
							if biome_key == "beach":
								c = sc.darkened(0.06)
							elif biome_key == "forest":
								c = sc.darkened(0.24)
							else:
								var lum_s: float = sc.r * 0.299 + sc.g * 0.587 + sc.b * 0.114
								c = dock_wood.darkened(0.22).lerp(dock_wood.lightened(0.18), clampf(lum_s * 1.4, 0.0, 1.0))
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
		if pier_img != null and lantern_rect.end.x <= pier_img.get_width() and lantern_rect.end.y <= pier_img.get_height():
			var lw: int = lantern_rect.size.x
			var lh: int = lantern_rect.size.y
			var ox: int = clampi(dcx - (lw >> 1), 1, img_w - lw - 1)
			var oy: int = clampi(py0 - (lh >> 1) - 1, 1, img_h - lh - 1)
			img.blend_rect(pier_img, lantern_rect, Vector2i(ox, oy))


func _bake_tide_walk_promenade(img: Image, img_w: int, img_h: int, biome_key: String) -> void:
	## M10.1/M10.3: Bakes the original "Paseo de las Mareas" continuous boardwalk racetrack loop:
	## - North Eastbound sand-collection promenade along TIDE_COLLECT_Z (-10.35) with timber planks & -> chevrons.
	## - Rounded East & West U-turn boardwalk arcs connecting cleanly to South Westbound return lane (-7.35).
	## - Cozy central coastal garden / water planter between the two lanes so circulation direction is unmistakable!
	## - Open West arrival merge deck & North-East departure ramp to DEPART_ROAD_Z.
	var sx: float = float(img_w) / _baked_world_rect.size.x
	var sy: float = float(img_h) / _baked_world_rect.size.y
	var bp: Dictionary = PixelBiomeAtlas.get_biome_frame_palette(biome_key)

	var pier_tex: Texture2D = PixelArtSprites.get_prop_texture("station_pier")
	var pier_img: Image = pier_tex.get_image() if pier_tex != null else null
	if pier_img != null and not pier_img.is_empty():
		if pier_img.is_compressed():
			pier_img.decompress()
		if pier_img.get_format() != Image.FORMAT_RGBA8:
			pier_img.convert(Image.FORMAT_RGBA8)
	else:
		pier_img = null

	var plank_rect: Rect2i = Rect2i(20, 22, 16, 18)
	var lantern_rect: Rect2i = Rect2i(5, 7, 16, 17)
	var dock_wood: Color = bp["dock_wood"]
	var ramp_col: Color = bp["dock_ramp"]
	var curb_dark: Color = Color("#2C1A0E")
	var post_wood: Color = bp["dock_post"]
	var post_hi: Color = bp["dock_post_hi"]
	var center_col: Color = Color("#24B7D6").lerp(bp["lot_tint"], 0.35) if biome_key != "forest" else Color("#1D5C48")
	var center_hi: Color = center_col.lightened(0.22)
	var arrow_col: Color = Color("#FFF8DC", 0.84)

	var lx: float = PuzzleSession.TIDE_LEFT_X
	var rx: float = PuzzleSession.TIDE_RIGHT_X
	var mid_z: float = PuzzleSession.TIDE_CENTER_Z
	var arc_r: float = PuzzleSession.TIDE_ARC_RADIUS
	var lane_half: float = 0.86
	var outer_r: float = arc_r + lane_half
	var inner_r: float = maxf(0.45, arc_r - lane_half)

	var min_wx: float = lx - outer_r - 0.35
	var max_wx: float = rx + outer_r + 0.35
	var min_wz: float = mid_z - outer_r - 0.35
	var max_wz: float = mid_z + outer_r + 0.35

	var px0: int = clampi(int((min_wx - _baked_world_rect.position.x) * sx), 2, img_w - 3)
	var px1: int = clampi(int((max_wx - _baked_world_rect.position.x) * sx), 2, img_w - 3)
	var py0: int = clampi(int((min_wz - _baked_world_rect.position.y) * sy), 2, img_h - 3)
	var py1: int = clampi(int((max_wz - _baked_world_rect.position.y) * sy), 2, img_h - 3)

	var bx0: float = _baked_world_rect.position.x
	var by0: float = _baked_world_rect.position.y
	var inv_sx: float = 1.0 / maxf(0.001, sx)
	var inv_sy: float = 1.0 / maxf(0.001, sy)

	for y: int in range(py0, py1):
		var wz: float = by0 + (float(y) + 0.5) * inv_sy
		var dz: float = wz - mid_z
		for x: int in range(px0, px1):
			var wx: float = bx0 + (float(x) + 0.5) * inv_sx
			# Stadium signed distance to loop centerline
			var cx: float = clampf(wx, lx, rx)
			var dx: float = wx - cx
			var dist_spine: float = sqrt(dx * dx + dz * dz)
			if dist_spine > outer_r + 0.14:
				continue
			if dist_spine < inner_r - 0.14:
				# Cozy inner tidal basin / floral planter island between collect & return lanes
				var wave_d: float = sin(wx * 2.4 + wz * 1.8)
				var ic: Color = center_hi if wave_d > 0.35 else center_col
				img.set_pixel(x, y, ic)
			elif dist_spine < inner_r or dist_spine > outer_r:
				# Crisp sculpted timber handrail border (kept open at West arrival & North-East departure!)
				var is_west_entry: bool = (wx < lx - 0.2 and absf(wz - PuzzleSession.TIDE_COLLECT_Z) < 1.05)
				var is_north_exit: bool = (wz < PuzzleSession.TIDE_COLLECT_Z - 0.35 and wx > rx - 1.4 and wx < rx + 1.5)
				if is_west_entry or is_north_exit:
					img.set_pixel(x, y, ramp_col)
				elif dist_spine > outer_r + 0.06 or dist_spine < inner_r - 0.06:
					img.set_pixel(x, y, curb_dark)
				else:
					img.set_pixel(x, y, post_hi if wz < mid_z else post_wood)
			else:
				# Warm timber boardwalk deck tiled with PixelLab wood grain
				var c: Color = dock_wood
				if pier_img != null:
					var px_s: int = plank_rect.position.x + ((x - px0) % plank_rect.size.x)
					var py_s: int = plank_rect.position.y + ((y - py0) % plank_rect.size.y)
					if px_s >= 0 and px_s < pier_img.get_width() and py_s >= 0 and py_s < pier_img.get_height():
						var sc: Color = pier_img.get_pixel(px_s, py_s)
						if sc.a > 0.2:
							if biome_key == "beach":
								c = sc.darkened(0.04)
							elif biome_key == "forest":
								c = sc.darkened(0.22)
							else:
								var lum_s: float = sc.r * 0.299 + sc.g * 0.587 + sc.b * 0.114
								c = dock_wood.darkened(0.20).lerp(dock_wood.lightened(0.18), clampf(lum_s * 1.4, 0.0, 1.0))
				# Highlight North sand-collection promenade slightly brighter than return lane!
				if wz < mid_z:
					c = c.lerp(ramp_col, 0.22)
				else:
					c = c.darkened(0.10)
				img.set_pixel(x, y, c)

	# Painted directional chevrons: Eastbound (->) along North collect lane, Westbound (<-) along South return lane
	for cx_w: float in [-3.6, -1.2, 1.2, 3.6]:
		var px_c: int = clampi(int((cx_w - bx0) * sx), 8, img_w - 9)
		var py_top: int = clampi(int((PuzzleSession.TIDE_COLLECT_Z - by0) * sy), 8, img_h - 9)
		var py_bot: int = clampi(int((PuzzleSession.TIDE_RETURN_Z - by0) * sy), 8, img_h - 9)
		for dd: int in range(5):
			for thick: int in range(2):
				# East chevron (>) on North collect lane
				var ex: int = px_c + 4 - dd - thick
				var ey1: int = py_top - dd
				var ey2: int = py_top + dd
				if ex >= 2 and ex < img_w - 2:
					if ey1 >= 2 and ey1 < img_h - 2:
						img.set_pixel(ex, ey1, img.get_pixel(ex, ey1).blend(arrow_col))
					if ey2 >= 2 and ey2 < img_h - 2:
						img.set_pixel(ex, ey2, img.get_pixel(ex, ey2).blend(arrow_col))
				# West chevron (<) on South return lane
				var wx_c: int = px_c - 4 + dd + thick
				var wy1: int = py_bot - dd
				var wy2: int = py_bot + dd
				if wx_c >= 2 and wx_c < img_w - 2:
					if wy1 >= 2 and wy1 < img_h - 2:
						img.set_pixel(wx_c, wy1, img.get_pixel(wx_c, wy1).blend(arrow_col))
					if wy2 >= 2 and wy2 < img_h - 2:
						img.set_pixel(wx_c, wy2, img.get_pixel(wx_c, wy2).blend(arrow_col))

	# Five decorative harbor lantern posts along the central tidal island marking the 5 slot capacity!
	if pier_img != null and lantern_rect.end.x <= pier_img.get_width() and lantern_rect.end.y <= pier_img.get_height():
		var lw: int = lantern_rect.size.x
		var lh: int = lantern_rect.size.y
		var ly: int = clampi(int((mid_z - by0) * sy) - (lh >> 1), 1, img_h - lh - 1)
		for i: int in range(PuzzleSession.STATION_SLOT_COUNT):
			var lx_p: int = clampi(int((PuzzleSession.STATION_SLOT_XS[i] - bx0) * sx) - (lw >> 1), 1, img_w - lw - 1)
			img.blend_rect(pier_img, lantern_rect, Vector2i(lx_p, ly))


func _bake_court_guides(img: Image, img_w: int, img_h: int, biome_key: String, perim: Rect2) -> void:
	var sx: float = float(img_w) / _baked_world_rect.size.x
	var sy: float = float(img_h) / _baked_world_rect.size.y
	var bp: Dictionary = PixelBiomeAtlas.get_biome_frame_palette(biome_key)
	var lr: Rect2 = session.lot_bounds
	var x0: int = clampi(int((lr.position.x - _baked_world_rect.position.x) * sx), 2, img_w - 3)
	var y0: int = clampi(int((lr.position.y - _baked_world_rect.position.y) * sy), 2, img_h - 3)
	var x1: int = clampi(int((lr.end.x - _baked_world_rect.position.x) * sx), 2, img_w - 3)
	var y1: int = clampi(int((lr.end.y - _baked_world_rect.position.y) * sy), 2, img_h - 3)

	var tint: Color = bp["lot_tint"]
	var border_c: Color = bp["lot_border"]
	var inner_hi: Color = bp["lot_hi"]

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
	var dash_c: Color = Color("#FFF6D8", 0.78) if biome_key != "forest" else Color("#EADFA8", 0.70)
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
	var bk: String = _get_biome_key()
	var specs: Array[Array] = []
	match bk:
		"forest":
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
		"sakura":
			specs = [
				["sakura_tree", Vector2(pl - 1.55, PuzzleSession.STATION_Z - 0.35), 2.95, true],
				["sakura_tree", Vector2(pr + 1.55, PuzzleSession.STATION_Z - 0.35), 2.95, true],
				["sakura_lantern", Vector2(pl - 1.48, -1.55), 1.85, false],
				["sakura_lantern", Vector2(pr + 1.48, -1.55), 1.85, false],
				["sakura_koi", Vector2(pl - 2.35, 1.15), 1.35, true],
				["sakura_koi", Vector2(pr + 2.35, 1.55), 1.35, true],
				["sakura_tree", Vector2(pl - 1.55, pb - 0.15), 2.85, true],
				["sakura_tree", Vector2(pr + 1.55, pb - 0.15), 2.85, true],
				["sakura_rock", Vector2(pl + 1.55, pb + 1.25), 1.35, false],
				["sakura_lantern", Vector2((pl + pr) * 0.5, pb + 1.22), 1.60, false],
				["sakura_rock", Vector2(pr - 1.55, pb + 1.25), 1.35, false],
			]
		"candy":
			specs = [
				["candy_tree", Vector2(pl - 1.55, PuzzleSession.STATION_Z - 0.35), 2.85, true],
				["candy_tree", Vector2(pr + 1.55, PuzzleSession.STATION_Z - 0.35), 2.85, true],
				["candy_awning", Vector2(pl - 1.50, 0.35), 1.85, false],
				["candy_awning", Vector2(pr + 1.50, 0.75), 1.85, false],
				["candy_house", Vector2(pl - 1.48, pb - 0.25), 1.90, false],
				["candy_tree", Vector2(pr + 1.55, pb - 0.20), 2.75, true],
				["candy_lantern", Vector2(pl + 1.55, pb + 1.20), 1.65, false],
				["candy_house", Vector2((pl + pr) * 0.5, pb + 1.26), 1.50, false],
				["candy_lantern", Vector2(pr - 1.55, pb + 1.20), 1.65, false],
			]
		"alps":
			specs = [
				["alps_pine", Vector2(pl - 1.55, PuzzleSession.STATION_Z - 0.35), 2.95, true],
				["alps_pine", Vector2(pr + 1.55, PuzzleSession.STATION_Z - 0.35), 2.95, true],
				["alps_lantern", Vector2(pl - 1.48, -1.55), 1.85, false],
				["alps_lantern", Vector2(pr + 1.48, -1.55), 1.85, false],
				["alps_snowman", Vector2(pl - 1.48, 1.40), 1.65, false],
				["alps_rock", Vector2(pr + 1.48, 1.40), 1.50, false],
				["alps_pine", Vector2(pl - 1.55, pb - 0.15), 2.85, true],
				["alps_pine", Vector2(pr + 1.55, pb - 0.15), 2.85, true],
				["alps_rock", Vector2(pl + 1.55, pb + 1.25), 1.35, false],
				["alps_snowman", Vector2((pl + pr) * 0.5, pb + 1.24), 1.55, false],
				["alps_lantern", Vector2(pr - 1.55, pb + 1.20), 1.65, false],
			]
		"sunflower":
			specs = [
				["sunflower_tree", Vector2(pl - 1.55, PuzzleSession.STATION_Z - 0.35), 2.85, true],
				["sunflower_mill", Vector2(pr + 1.55, PuzzleSession.STATION_Z - 0.25), 2.15, false],
				["sunflower_bloom", Vector2(pl - 1.48, -1.45), 1.75, true],
				["sunflower_bloom", Vector2(pr + 1.48, -1.45), 1.75, true],
				["sunflower_bloom", Vector2(pl - 1.48, 1.45), 1.65, true],
				["sunflower_tree", Vector2(pr + 1.55, 1.45), 2.65, true],
				["sunflower_mill", Vector2(pl - 1.50, pb - 0.20), 2.05, false],
				["sunflower_tree", Vector2(pr + 1.55, pb - 0.15), 2.75, true],
				["sunflower_bloom", Vector2(pl + 1.55, pb + 1.25), 1.45, true],
				["sunflower_bloom", Vector2((pl + pr) * 0.5, pb + 1.24), 1.55, true],
				["sunflower_bloom", Vector2(pr - 1.55, pb + 1.25), 1.45, true],
			]
		"oasis":
			specs = [
				["oasis_palm", Vector2(pl - 1.55, PuzzleSession.STATION_Z - 0.35), 2.85, true],
				["oasis_palm", Vector2(pr + 1.55, PuzzleSession.STATION_Z - 0.35), 2.85, true],
				["oasis_tent", Vector2(pl - 1.48, 0.35), 1.85, false],
				["oasis_tent", Vector2(pr + 1.48, 0.65), 1.85, false],
				["oasis_lantern", Vector2(pl - 1.48, -1.55), 1.75, false],
				["oasis_lantern", Vector2(pr + 1.48, -1.55), 1.75, false],
				["oasis_palm", Vector2(pl - 1.55, pb - 0.20), 2.75, true],
				["oasis_palm", Vector2(pr + 1.55, pb - 0.20), 2.75, true],
				["oasis_lantern", Vector2(pl + 1.55, pb + 1.22), 1.55, false],
				["oasis_tent", Vector2((pl + pr) * 0.5, pb + 1.28), 1.50, false],
				["oasis_lantern", Vector2(pr - 1.55, pb + 1.22), 1.55, false],
			]
		"lanterns":
			specs = [
				["lantern_tree", Vector2(pl - 1.55, PuzzleSession.STATION_Z - 0.35), 2.90, true],
				["lantern_tree", Vector2(pr + 1.55, PuzzleSession.STATION_Z - 0.35), 2.90, true],
				["lantern_paper", Vector2(pl - 1.48, -1.55), 1.85, true],
				["lantern_paper", Vector2(pr + 1.48, -1.55), 1.85, true],
				["lantern_stall", Vector2(pl - 1.48, 1.25), 1.85, false],
				["lantern_stall", Vector2(pr + 1.48, 1.25), 1.85, false],
				["lantern_tree", Vector2(pl - 1.55, pb - 0.15), 2.80, true],
				["lantern_tree", Vector2(pr + 1.55, pb - 0.15), 2.80, true],
				["lantern_paper", Vector2(pl + 1.55, pb + 1.22), 1.65, true],
				["lantern_stall", Vector2((pl + pr) * 0.5, pb + 1.26), 1.55, false],
				["lantern_paper", Vector2(pr - 1.55, pb + 1.22), 1.65, true],
			]
		"clouds":
			specs = [
				["cloud_tree", Vector2(pl - 1.55, PuzzleSession.STATION_Z - 0.35), 2.85, true],
				["cloud_lighthouse", Vector2(pr + 1.55, PuzzleSession.STATION_Z - 0.25), 2.35, false],
				["cloud_balloon", Vector2(pl - 1.50, 0.25), 1.85, true],
				["cloud_balloon", Vector2(pr + 1.50, 0.75), 1.85, true],
				["cloud_lighthouse", Vector2(pl - 1.50, pb - 0.20), 2.20, false],
				["cloud_tree", Vector2(pr + 1.55, pb - 0.20), 2.80, true],
				["cloud_balloon", Vector2(pl + 1.55, pb + 1.24), 1.55, true],
				["cloud_lighthouse", Vector2((pl + pr) * 0.5, pb + 1.26), 1.85, false],
				["cloud_balloon", Vector2(pr - 1.55, pb + 1.24), 1.55, true],
			]
		"home":
			specs = [
				["home_cherry_tree", Vector2(pl - 1.55, PuzzleSession.STATION_Z - 0.35), 2.95, true],
				["home_cherry_tree", Vector2(pr + 1.55, PuzzleSession.STATION_Z - 0.35), 2.95, true],
				["home_lantern", Vector2(pl - 1.48, -1.55), 1.80, false],
				["home_lantern", Vector2(pr + 1.48, -1.55), 1.80, false],
				["home_cottage", Vector2(pl - 1.48, 1.20), 1.95, false],
				["home_flower", Vector2(pr + 1.48, 1.35), 1.50, false],
				["home_cherry_tree", Vector2(pl - 1.55, pb - 0.15), 2.85, true],
				["home_cottage", Vector2(pr + 1.55, pb - 0.20), 1.95, false],
				["home_flower", Vector2(pl + 1.55, pb + 1.24), 1.45, false],
				["home_lantern", Vector2((pl + pr) * 0.5, pb + 1.22), 1.60, false],
				["home_flower", Vector2(pr - 1.55, pb + 1.24), 1.45, false],
			]
		_:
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

	for i: int in range(specs.size()):
		var entry: Array = specs[i]
		var tex: Texture2D = PixelBiomeAtlas.get_biome_prop_texture(str(entry[0]))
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
		overlay.z_index = 0
		overlay.set_cosmetic_skin(vehicle_skin_id)
		root.add_child(overlay)

		_vehicle_visuals[v.id] = {
			"root": root,
			"sprite": sp,
			"overlay": overlay,
			"dir_name": dir_name,
			"prev_dir": v.direction.normalized(),
			"tilt": 0.0,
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
		sp.z_index = 0


func _sync_vehicles(delta: float) -> void:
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
		var cur_dir: Vector2 = v.direction.normalized()
		var dir_name: String = PixelArtSprites.direction_vector_to_name(cur_dir)
		if dir_name != str(vd["dir_name"]):
			vd["dir_name"] = dir_name
			sp.texture = PixelArtSprites.get_vehicle_dir_texture(v.vehicle_type, dir_name)

		# Subtle responsive curve tilt when turning on perimeter or Paseo de las Mareas arcs (M10.3)
		var prev_dir: Vector2 = vd.get("prev_dir", cur_dir)
		var cross_turn: float = prev_dir.x * cur_dir.y - prev_dir.y * cur_dir.x
		var cur_tilt: float = float(vd.get("tilt", 0.0))
		var target_tilt: float = clampf(cross_turn * 1.15, -0.11, 0.11) if not v.is_parked() else 0.0
		cur_tilt = lerpf(cur_tilt, target_tilt, clampf(delta * 14.0, 0.15, 1.0))
		vd["tilt"] = cur_tilt
		vd["prev_dir"] = cur_dir
		sp.skew = cur_tilt

		var p_center: Vector2 = world_to_local(v.position)
		if _vehicle_shake.has(v.id):
			var st: float = float(_vehicle_shake[v.id])
			p_center.x += sin(st * 55.0) * 5.0 * (st / 0.28)

		# M10.3 2-phase anticipation squash -> elastic stretch / soft landing bounce / rhythmic bob
		var sx_anim: float = 1.0
		var sy_anim: float = 1.0
		if _vehicle_kick.has(v.id):
			var u_k: float = 1.0 - clampf(float(_vehicle_kick[v.id]) / 0.24, 0.0, 1.0)
			if u_k < 0.26:
				# Crisp initial compression before sprint
				var sq: float = sin((u_k / 0.26) * PI)
				sx_anim = 1.0 + 0.11 * sq
				sy_anim = 1.0 - 0.10 * sq
				p_center.y += 1.6 * sq
			else:
				# Elastic sprint stretch settling back to 1.0
				var el: float = sin(((u_k - 0.26) / 0.74) * PI)
				sx_anim = 1.0 - 0.09 * el
				sy_anim = 1.0 + 0.13 * el
		elif _vehicle_settle.has(v.id):
			var st_u: float = float(_vehicle_settle[v.id]) / 0.24
			var settle_p: float = sin(st_u * PI * 1.5) * st_u
			sx_anim = 1.0 + 0.10 * settle_p
			sy_anim = 1.0 - 0.09 * settle_p
			p_center.y += 2.4 * settle_p
		elif _vehicle_receive.has(v.id):
			var rx_u: float = float(_vehicle_receive[v.id]) / 0.14
			var rx_p: float = sin(rx_u * PI)
			sx_anim = 1.0 + 0.045 * rx_p
			sy_anim = 1.0 - 0.040 * rx_p
			p_center.y += 1.2 * rx_p
		elif v.state == VehicleSpec.VehicleState.TRAVELING_TO_SLOT or v.state == VehicleSpec.VehicleState.EXITING_LOT or v.state == VehicleSpec.VehicleState.DEPARTING_STATION or v.is_looping_station():
			var bob_amp: float = 1.0 if v.is_looping_station() else 1.4
			var bob: float = sin(_t * 24.0 + float(v.tap_order)) * bob_amp
			p_center.y += bob
			if v.current_speed > 26.0:
				sx_anim = 1.04
				sy_anim = 0.96

		root.position = p_center
		root.z_index = 0

		# Scale crisp PixelLab sprite consistently to match exact logical vehicle dimensions!
		if sp.texture != null:
			var dims: Vector3 = v.get_dimensions()
			var max_world_span: float = maxf(dims.x, dims.z)
			var target_px: float = max_world_span * _scale_px_per_unit * 1.18
			var tex_sz: Vector2 = sp.texture.get_size()
			var base_sc: float = target_px / maxf(1.0, maxf(tex_sz.x, tex_sz.y))
			sp.scale = Vector2(base_sc * sx_anim, base_sc * sy_anim)

		var blk_pulse: float = clampf(float(_vehicle_shake.get(v.id, 0.0)) / 0.28, 0.0, 1.0)
		var glint_pulse: float = clampf(float(_vehicle_full_glint.get(v.id, 0.0)) / 0.34, 0.0, 1.0)
		var blocker_hi: float = clampf(float(_vehicle_blocker_hi.get(v.id, 0.0)) / 0.55, 0.0, 1.0)
		var hint_pulse: float = (0.55 + 0.45 * sin(_t * 6.5)) if (_hint_vehicle_id == v.id and v.is_parked()) else 0.0
		ov.update_state(
			cur_dir,
			v.is_parked(),
			v.get_fill_ratio(),
			SandColorPalette.get_sand_color(v.color_id),
			_scale_px_per_unit,
			v.get_dimensions(),
			blk_pulse,
			glint_pulse,
			blocker_hi,
			hint_pulse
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
	var _blk_pulse: float = 0.0
	var _glint_pulse: float = 0.0
	var _blocker_hi: float = 0.0
	var _hint_pulse: float = 0.0
	var _skin_id: String = "veh_classic"

	func set_cosmetic_skin(skin_id: String) -> void:
		if _skin_id != skin_id:
			_skin_id = skin_id
			queue_redraw()

	func update_state(
		dir: Vector2,
		show_arrow: bool,
		fill_ratio: float,
		sand_col: Color,
		scale_px: float,
		dims: Vector3,
		blk_pulse: float = 0.0,
		glint_pulse: float = 0.0,
		blocker_hi: float = 0.0,
		hint_pulse: float = 0.0
	) -> void:
		if (
			_dir.distance_squared_to(dir) > 0.002
			or _show_arrow != show_arrow
			or absf(_fill_ratio - fill_ratio) > 0.02
			or absf(_scale_px - scale_px) > 0.5
			or absf(_blk_pulse - blk_pulse) > 0.04
			or absf(_glint_pulse - glint_pulse) > 0.04
			or absf(_blocker_hi - blocker_hi) > 0.04
			or absf(_hint_pulse - hint_pulse) > 0.05
		):
			_dir = dir
			_show_arrow = show_arrow
			_fill_ratio = fill_ratio
			_sand_col = sand_col
			_scale_px = scale_px
			_dims = dims
			_blk_pulse = blk_pulse
			_glint_pulse = glint_pulse
			_blocker_hi = blocker_hi
			_hint_pulse = hint_pulse
			queue_redraw()

	func _draw() -> void:
		# 0a. Optional M10.3 golden hint halo or warm amber blocker ring (non-obstructive)
		if _hint_pulse > 0.04:
			var hr: float = clampf(maxf(_dims.x, _dims.z) * _scale_px * 0.54, 18.0, 44.0)
			draw_arc(Vector2.ZERO, hr + 2.0 * _hint_pulse, 0.0, TAU, 24, Color("#FFD84A", 0.45 + 0.45 * _hint_pulse), 3.6)
			draw_arc(Vector2.ZERO, hr + 6.0 * _hint_pulse, 0.0, TAU, 24, Color("#FFF7C0", 0.35 * _hint_pulse), 2.0)
		if _blocker_hi > 0.04:
			var br_hi: float = clampf(maxf(_dims.x, _dims.z) * _scale_px * 0.52, 16.0, 42.0)
			draw_arc(Vector2.ZERO, br_hi + (1.0 - _blocker_hi) * 6.0, 0.0, TAU, 22, Color("#FF9D2E", _blocker_hi * 0.92), 3.4)

		# 0b. Subtle, readable M8 cosmetic roof/hood accents (100% preserves functional color, arrow & cargo!)
		if _skin_id != "veh_classic" and _skin_id != "":
			_draw_cosmetic_accent()

		# 1. Live rising granular sand mound inside the vehicle's open wooden cargo bed!
		if _fill_ratio > 0.02:
			var back_off: Vector2 = -_dir * (_dims.z * _scale_px * 0.14)
			var mr: float = clampf(_dims.x * _scale_px * (0.24 + 0.18 * _fill_ratio), 5.0, 22.0)
			draw_circle(back_off + Vector2(0.0, 1.5), mr + 1.5, Color("#2E1A0E", 0.72))
			draw_circle(back_off, mr, _sand_col)
			draw_circle(back_off - Vector2(mr * 0.25, mr * 0.28), mr * 0.48, _sand_col.lightened(0.32))
			draw_rect(Rect2(back_off.x - 2.0, back_off.y - mr * 0.45, 3.0, 3.0), Color("#FFFDF0", 0.85))
			if _glint_pulse > 0.04:
				var gr: float = mr + 5.0 + (1.0 - _glint_pulse) * 9.0
				draw_arc(back_off, gr, 0.0, TAU, 18, Color("#FFE26A", _glint_pulse * 0.85), 2.5)
				draw_rect(Rect2(back_off.x - 1.5, back_off.y - mr - 6.0, 3.0, 8.0), Color("#FFF9D4", _glint_pulse))
				draw_rect(Rect2(back_off.x - 4.0, back_off.y - mr - 3.5, 8.0, 3.0), Color("#FFF9D4", _glint_pulse))

		# 2. Compact, super-legible directional arrow badge cleanly positioned near front hood
		if _show_arrow:
			var fwd: Vector2 = _dir
			var right: Vector2 = Vector2(-fwd.y, fwd.x)
			var badge_c: Vector2 = fwd * (_dims.z * _scale_px * 0.24)
			var r_bg: float = clampf(_scale_px * 0.29, 9.5, 13.0)
			if _blk_pulse > 0.04:
				draw_arc(badge_c, r_bg + 3.0 + (1.0 - _blk_pulse) * 7.0, 0.0, TAU, 16, Color("#F2415E", _blk_pulse * 0.90), 2.8)
			draw_circle(badge_c + Vector2(0.0, 1.5), r_bg + 1.5, Color(0.10, 0.05, 0.02, 0.62))
			draw_circle(badge_c, r_bg, Color("#B8253E", 0.94) if _blk_pulse > 0.15 else Color("#24140D", 0.90))
			draw_arc(badge_c, r_bg, 0.0, TAU, 16, Color("#FFF7E4", 0.72), 1.5)
			var tip: Vector2 = badge_c + fwd * (r_bg * 0.72)
			var bl: Vector2 = badge_c - fwd * (r_bg * 0.44) - right * (r_bg * 0.58)
			var br: Vector2 = badge_c - fwd * (r_bg * 0.44) + right * (r_bg * 0.58)
			draw_colored_polygon(PackedVector2Array([tip, bl, br]), Color("#FFFFFF"))

	func _draw_cosmetic_accent() -> void:
		var meta: Dictionary = CosmeticCatalog.get_item(_skin_id)
		if meta.is_empty():
			return
		var pat: String = str(meta.get("pattern", "classic"))
		var ac: Color = meta.get("accent_color", Color.WHITE)
		var sc: Color = meta.get("secondary_color", Color("#FFD54A"))
		var fwd: Vector2 = _dir
		var right: Vector2 = Vector2(-fwd.y, fwd.x)
		var hw: float = clampf(_dims.x * _scale_px * 0.34, 7.0, 18.0)
		var hl: float = clampf(_dims.z * _scale_px * 0.28, 8.0, 26.0)
		var rear_c: Vector2 = -fwd * (hl * 0.72)
		match pat:
			"cherry_blossom":
				for sgn: float in [-1.0, 1.0]:
					var p: Vector2 = rear_c + right * (sgn * hw * 0.78)
					draw_circle(p, 3.6, ac)
					draw_rect(Rect2(p.x - 1.5, p.y - 1.5, 3.0, 3.0), sc)
			"tropical":
				# Mini turquoise surfboard stripe along left edge
				var p1: Vector2 = -fwd * (hl * 0.85) - right * (hw * 0.72)
				var p2: Vector2 = fwd * (hl * 0.20) - right * (hw * 0.72)
				draw_line(p1, p2, sc, 4.0)
				draw_line(p1, p2, ac, 1.6)
			"vintage":
				# Classic twin racing trim lines on rear fenders
				for sgn: float in [-1.0, 1.0]:
					var p1: Vector2 = -fwd * (hl * 0.90) + right * (sgn * hw * 0.52)
					var p2: Vector2 = -fwd * (hl * 0.35) + right * (sgn * hw * 0.52)
					draw_line(p1, p2, ac, 2.2)
			"picnic":
				# Subtle pastel gingham dots along rear bumper rail
				for k: int in range(-2, 3):
					var p: Vector2 = rear_c + right * (float(k) * hw * 0.34)
					draw_rect(Rect2(p.x - 2.0, p.y - 2.0, 4.0, 4.0), ac if (k % 2 == 0) else sc)
			"winter":
				# Crisp frosty trim corner crystals
				for sgn: float in [-1.0, 1.0]:
					var p: Vector2 = rear_c + right * (sgn * hw * 0.78)
					draw_line(p - Vector2(3.5, 0.0), p + Vector2(3.5, 0.0), ac, 1.6)
					draw_line(p - Vector2(0.0, 3.5), p + Vector2(0.0, 3.5), sc, 1.6)
			"starlight":
				for sgn: float in [-1.0, 1.0]:
					var p: Vector2 = rear_c + right * (sgn * hw * 0.76)
					draw_rect(Rect2(p.x - 1.5, p.y - 4.0, 3.0, 8.0), ac)
					draw_rect(Rect2(p.x - 4.0, p.y - 1.5, 8.0, 3.0), sc)
			"golden":
				# Gala golden side rails framing body
				for sgn: float in [-1.0, 1.0]:
					var p1: Vector2 = -fwd * (hl * 0.88) + right * (sgn * hw * 0.82)
					var p2: Vector2 = fwd * (hl * 0.35) + right * (sgn * hw * 0.82)
					draw_line(p1, p2, ac, 2.6)
					draw_circle(p1, 2.5, sc)
			"bakery":
				# Whipped cream dots + pastel sprinkles on rear rim
				for k: int in range(-2, 3):
					var p: Vector2 = rear_c + right * (float(k) * hw * 0.35)
					draw_circle(p, 2.8, ac)
					draw_rect(Rect2(p.x - 1.0, p.y - 1.0, 2.0, 2.0), sc if (k % 2 == 0) else Color("#72D8FF"))
			"garden":
				for sgn: float in [-1.0, 1.0]:
					var p: Vector2 = rear_c + right * (sgn * hw * 0.78)
					draw_circle(p, 3.5, ac)
					draw_circle(p + Vector2(0.0, -2.0), 2.0, sc)
			"traveler":
				# Cute mini leather travel suitcase strapped to rear rack!
				var bag_c: Vector2 = rear_c - fwd * 2.0
				draw_rect(Rect2(bag_c.x - 6.0, bag_c.y - 4.5, 12.0, 9.0), Color("#3E200E"))
				draw_rect(Rect2(bag_c.x - 5.0, bag_c.y - 3.5, 10.0, 7.0), ac)
				draw_rect(Rect2(bag_c.x - 2.0, bag_c.y - 3.5, 4.0, 7.0), sc)
			"camila_edition":
				# Signature Camila cherry motif + subtle golden-ebony rim!
				for sgn: float in [-1.0, 1.0]:
					var p1: Vector2 = -fwd * (hl * 0.85) + right * (sgn * hw * 0.82)
					var p2: Vector2 = fwd * (hl * 0.30) + right * (sgn * hw * 0.82)
					draw_line(p1, p2, Color("#FFD54A", 0.85), 2.2)
				var ch_c: Vector2 = rear_c
				draw_line(ch_c + Vector2(-3.0, 0.0), ch_c + Vector2(0.0, -6.0), Color("#3CC46E"), 1.6)
				draw_line(ch_c + Vector2(3.0, 0.0), ch_c + Vector2(0.0, -6.0), Color("#3CC46E"), 1.6)
				draw_circle(ch_c + Vector2(-3.0, 1.0), 3.3, ac)
				draw_circle(ch_c + Vector2(3.0, 1.0), 3.3, ac)
				draw_rect(Rect2(ch_c.x - 4.2, ch_c.y - 0.5, 2.0, 2.0), Color("#FFD2DC"))
				draw_rect(Rect2(ch_c.x + 1.8, ch_c.y - 0.5, 2.0, 2.0), Color("#FFD2DC"))


class _PixelAtmosphericFX:
	extends Control

	var _host: PixelPlayfieldView = null
	var _session: PuzzleSession = null
	var _biome_key: String = "beach"
	var _t: float = 0.0

	func bind(host: PixelPlayfieldView, sess: PuzzleSession, biome_key: String) -> void:
		_host = host
		_session = sess
		_biome_key = biome_key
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
		# 1. Station status lanterns & M10.2 live localized extraction glow zones!
		if _session.is_dynamic_station():
			var inner_lo: float = float(_session.sim.border_thickness)
			var inner_span: float = maxf(1.0, float(_session.sim.width - _session.sim.border_thickness * 2))
			for i: int in range(PuzzleSession.STATION_SLOT_COUNT):
				var sl: Dictionary = _session.slots[i]
				var occ_id: String = str(sl["occupant_id"]) if str(sl["occupant_id"]) != "" else str(sl["reserved_by"])
				var occ_v: VehicleSpec = _session.find_vehicle(occ_id) if occ_id != "" else null
				var col_obj: SandCollector = sl["collector"]
				# Central tidal island status lamp for each of the 5 slots
				var lamp_px: Vector2 = _host.world_to_local(Vector2(PuzzleSession.STATION_SLOT_XS[i], PuzzleSession.TIDE_CENTER_Z))
				if occ_v != null:
					var ac: Color = SandColorPalette.get_ui_accent_color(occ_v.color_id)
					var is_col: bool = (col_obj != null and col_obj.state == SandCollector.CollectorState.COLLECTING)
					var glow_r: float = 9.0 + (3.5 * sin(_t * 9.0) if is_col else 0.0)
					draw_circle(lamp_px, glow_r, Color(ac.r, ac.g, ac.b, 0.34))
					draw_rect(Rect2(lamp_px.x - 3.5, lamp_px.y - 3.5, 7.0, 7.0), Color("#2A1810"))
					draw_rect(Rect2(lamp_px.x - 2.5, lamp_px.y - 2.5, 5.0, 5.0), ac)
					# Live localized extraction glow ribbon on the North promenade directly above active collector!
					if col_obj != null and occ_v.loop_on_collect_pass and col_obj.region_x_end >= col_obj.region_x_start:
						var u0: float = clampf((float(col_obj.region_x_start) - inner_lo) / inner_span, 0.0, 1.0)
						var u1: float = clampf((float(col_obj.region_x_end + 1) - inner_lo) / inner_span, 0.0, 1.0)
						var wx0: float = lerpf(PuzzleSession.TIDE_LEFT_X, PuzzleSession.TIDE_RIGHT_X, u0)
						var wx1: float = lerpf(PuzzleSession.TIDE_LEFT_X, PuzzleSession.TIDE_RIGHT_X, u1)
						var gp0: Vector2 = _host.world_to_local(Vector2(wx0, PuzzleSession.TIDE_COLLECT_Z - 0.88))
						var gp1: Vector2 = _host.world_to_local(Vector2(wx1, PuzzleSession.TIDE_COLLECT_Z - 0.88))
						var alpha_b: float = (0.72 + 0.22 * sin(_t * 11.0)) if is_col else 0.36
						draw_line(gp0, gp1, Color(ac.r, ac.g, ac.b, alpha_b), 5.0 if is_col else 3.0)
						if is_col:
							draw_line(gp0 + Vector2(0.0, -2.0), gp1 + Vector2(0.0, -2.0), Color(1.0, 0.98, 0.84, 0.70), 2.0)
		else:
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

		# 2. Biome atmospheric life tailored to all 5 playable destinations!
		match _biome_key:
			"forest":
				for fi: int in range(14):
					var fx: float = fposmod(float(fi) * 0.17 + 0.05, 0.90) * size.x + sin(_t * 1.2 + float(fi)) * 16.0
					var fy: float = fposmod(float(fi) * 0.23 + 0.06, 0.88) * size.y + cos(_t * 1.5 + float(fi)) * 12.0
					var fa: float = 0.28 + 0.62 * (0.5 + 0.5 * sin(_t * 2.8 + float(fi) * 1.7))
					draw_circle(Vector2(fx, fy), 9.0, Color(1.0, 0.90, 0.35, fa * 0.22))
					draw_rect(Rect2(fx - 1.5, fy - 1.5, 3.0, 3.0), Color(1.0, 0.98, 0.72, fa))
			"sakura":
				for pi: int in range(16):
					var px: float = fposmod(float(pi) * 0.13 + _t * 0.025 + sin(_t * 1.1 + float(pi)) * 0.03, 1.0) * size.x
					var py: float = fposmod(float(pi) * 0.19 + _t * 0.055, 1.0) * size.y
					var pcol: Color = Color("#FFB8D4", 0.85) if pi % 2 == 0 else Color("#FFE4EE", 0.82)
					draw_rect(Rect2(px, py, 5.0, 3.0), pcol)
					draw_rect(Rect2(px + 2.0, py + 2.0, 3.0, 2.0), Color("#F278A4", 0.65))
			"candy":
				for ci: int in range(14):
					var cx: float = (0.04 + 0.07 * float(ci % 2)) * size.x if ci < 7 else (0.88 + 0.07 * float(ci % 2)) * size.x
					var cy: float = fposmod(float(ci) * 0.14 - _t * 0.02, 0.92) * size.y + 18.0
					var ca: float = 0.35 + 0.55 * (0.5 + 0.5 * sin(_t * 3.1 + float(ci) * 1.4))
					var sc: Color = Color("#FFF4B0", ca) if ci % 2 == 0 else Color("#FFB2D0", ca)
					draw_rect(Rect2(cx - 2.0, cy - 2.0, 4.0, 4.0), sc)
			"alps":
				for si: int in range(22):
					var sx: float = fposmod(float(si) * 0.11 + sin(_t * 0.9 + float(si)) * 0.025, 1.0) * size.x
					var sy: float = fposmod(float(si) * 0.17 + _t * (0.05 + float(si % 3) * 0.015), 1.0) * size.y
					var sz: float = 4.0 if si % 3 == 0 else 3.0
					draw_rect(Rect2(sx, sy, sz, sz), Color(1.0, 1.0, 1.0, 0.80))
			"sunflower":
				for gi: int in range(16):
					var gx: float = fposmod(float(gi) * 0.13 + _t * 0.018 + sin(_t * 1.1 + float(gi)) * 0.02, 1.0) * size.x
					var gy: float = fposmod(float(gi) * 0.19 - _t * 0.012, 1.0) * size.y
					var ga: float = 0.42 + 0.48 * (0.5 + 0.5 * sin(_t * 2.6 + float(gi)))
					draw_rect(Rect2(gx, gy, 4.0, 4.0), Color("#FFE24A", ga))
			"oasis":
				for oi: int in range(14):
					var ox: float = fposmod(float(oi) * 0.15 + _t * 0.035, 1.0) * size.x
					var oy: float = fposmod(float(oi) * 0.17 + sin(_t * 1.4 + float(oi)) * 0.015, 1.0) * size.y
					var oa: float = 0.35 + 0.45 * (0.5 + 0.5 * sin(_t * 2.8 + float(oi)))
					draw_rect(Rect2(ox, oy, 6.0, 2.0), Color("#FFF0A6", oa))
			"lanterns":
				for li: int in range(14):
					var lx: float = (0.04 + 0.07 * float(li % 2)) * size.x if li < 7 else (0.87 + 0.07 * float(li % 2)) * size.x
					var ly: float = fposmod(float(li) * 0.15 - _t * 0.032, 0.94) * size.y + 12.0
					var la: float = 0.45 + 0.45 * (0.5 + 0.5 * sin(_t * 2.5 + float(li)))
					draw_circle(Vector2(lx + 2.0, ly + 3.0), 8.0, Color(1.0, 0.72, 0.25, la * 0.28))
					draw_rect(Rect2(lx, ly, 5.0, 6.0), Color("#FFD266", la))
			"clouds":
				for wi2: int in range(12):
					var cx2: float = fposmod(float(wi2) * 0.17 + _t * 0.022, 1.0) * size.x
					var cy2: float = (0.06 + float(wi2 % 6) * 0.16) * size.y
					draw_rect(Rect2(cx2, cy2, 16.0, 4.0), Color(1.0, 1.0, 1.0, 0.58))
					draw_rect(Rect2(cx2 + 4.0, cy2 - 3.0, 8.0, 3.0), Color(1.0, 1.0, 1.0, 0.48))
			"home":
				for hi: int in range(14):
					var hx: float = (0.04 + 0.07 * float(hi % 2)) * size.x if hi < 7 else (0.87 + 0.07 * float(hi % 2)) * size.x
					var hy: float = fposmod(float(hi) * 0.15 - _t * 0.018, 0.92) * size.y + 18.0
					var ha: float = 0.40 + 0.52 * (0.5 + 0.5 * sin(_t * 2.7 + float(hi)))
					var hcol: Color = Color("#FF748C", ha) if hi % 2 == 0 else Color("#FFE684", ha)
					draw_rect(Rect2(hx, hy, 5.0, 5.0), hcol)
			_:
				var shift: float = sin(_t * 1.9) * 5.0
				for wi: int in range(7):
					var wy: float = (0.08 + float(wi) * 0.13) * size.y
					var a: float = 0.35 + 0.35 * (0.5 + 0.5 * sin(_t * 2.4 + float(wi) * 1.3))
					draw_rect(Rect2(10.0 + shift, wy, 14.0, 3.0), Color(0.95, 1.0, 1.0, a))
					draw_rect(Rect2(size.x - 24.0 - shift, wy + 18.0, 14.0, 3.0), Color(0.95, 1.0, 1.0, a))
