class_name PixelPlayfieldView
extends Control

## Cozy Pixel Art Playfield Renderer Prototype (Phase B — Playa de las Cerezas & Bosque de las Luciérnagas).
## Renders the entire parking lot, integrated terrain/road, 5-bay wooden collection station,
## animated environmental scenery, and original pixel-art directional vehicles directly from
## PuzzleSession's authoritative world coordinates — while keeping the high-density granular
## SandSimulation (2x2 / 3x3) 100% independent of sprite pixel scale!

var session: PuzzleSession = null
var theme_data: Dictionary = {}
var _t: float = 0.0
var _world_rect: Rect2 = Rect2(-8.0, -10.0, 16.0, 18.0)
var _scale_px_per_unit: float = 36.0
var _origin_px: Vector2 = Vector2.ZERO
var _vehicle_shake: Dictionary = {}
var _vehicle_kick: Dictionary = {}


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	clip_contents = true


func bind_session(p_session: PuzzleSession, p_theme: Dictionary) -> void:
	session = p_session
	theme_data = p_theme
	_vehicle_shake.clear()
	_vehicle_kick.clear()
	_recompute_projection()
	queue_redraw()


func trigger_blocked_feedback(vehicle_id: String) -> void:
	_vehicle_shake[vehicle_id] = 0.28


func trigger_launch_kick(vehicle_id: String) -> void:
	_vehicle_kick[vehicle_id] = 0.18


func step_visuals(delta: float) -> void:
	if not visible:
		return
	_t += delta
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
	_recompute_projection()
	queue_redraw()


func _recompute_projection() -> void:
	if session == null or size.x < 10.0 or size.y < 10.0:
		return
	var perim: Rect2 = session.get_perimeter_rect()
	var min_x: float = perim.position.x - 1.35
	var max_x: float = perim.position.x + perim.size.x + 1.35
	var min_z: float = PuzzleSession.DEPART_ROAD_Z - 1.25
	var max_z: float = perim.position.y + perim.size.y + 1.25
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
		if absf(rel.dot(right)) <= (dims.x * 0.5 + 0.25) and absf(rel.dot(fwd)) <= (dims.z * 0.5 + 0.25):
			var d: float = hit_2d.distance_squared_to(v.position)
			if d < best_dist:
				best_dist = d
				best = v
	return best


func _draw() -> void:
	if session == null or size.x < 10.0 or size.y < 10.0:
		return
	var is_forest: bool = str(theme_data.get("prop_style", "beach")) == "forest"
	var anim_f: int = int(floor(_t * 2.2)) & 1

	# 1. Rich pixel-art destination outer world backdrop (animated tropical ocean or twilight moss glade)
	var outer_bg: Color = Color("#18453B") if is_forest else Color("#24B7D6")
	draw_rect(Rect2(Vector2.ZERO, size), outer_bg)

	# Pixel water ripples (Beach) or firefly meadow grass tufts (Forest)
	var tile_px: float = maxf(6.0, floor(_scale_px_per_unit * 0.35))
	if not is_forest:
		var wave_col: Color = Color("#63E3F5")
		var foam_col: Color = Color(1.0, 0.99, 0.94, 0.60)
		var shift: float = floor(sin(_t * 1.8) * 3.0) * 2.0
		for row: int in range(int(size.y / (tile_px * 3.0)) + 1):
			var wy: float = float(row) * tile_px * 3.0 + 4.0
			for col_i: int in range(int(size.x / (tile_px * 5.0)) + 1):
				var wx: float = float(col_i) * tile_px * 5.0 + (shift if (row & 1) == 0 else -shift)
				draw_rect(Rect2(wx, wy, tile_px * 2.2, maxf(2.0, tile_px * 0.35)), wave_col)
				if ((row + col_i) % 3) == 0:
					draw_rect(Rect2(wx + tile_px, wy + 2.0, tile_px * 0.8, 2.0), foam_col)
	else:
		for gy: int in range(int(size.y / (tile_px * 2.5)) + 1):
			for gx: int in range(int(size.x / (tile_px * 3.0)) + 1):
				if ((gx * 7 + gy * 13) % 5) == 0:
					var px: float = float(gx) * tile_px * 3.0
					var py: float = float(gy) * tile_px * 2.5
					draw_rect(Rect2(px, py, tile_px * 0.6, tile_px * 0.4), Color("#25624E"))
					draw_rect(Rect2(px + tile_px * 0.5, py - 2.0, tile_px * 0.4, tile_px * 0.4), Color("#347D5E"))

	# 2. Integrated Cozy Island / Meadow Ground Deck (pixel-stepped warm shoreline / mossy timber border)
	var perim: Rect2 = session.get_perimeter_rect()
	var island_wrect: Rect2 = Rect2(
		Vector2(perim.position.x - 1.15, PuzzleSession.DEPART_ROAD_Z - 1.05),
		Vector2(perim.size.x + 2.30, (perim.position.y + perim.size.y) - (PuzzleSession.DEPART_ROAD_Z - 1.05) + 1.05)
	)
	var island_px: Rect2 = _world_rect_to_px(island_wrect)
	var rim_col: Color = Color("#13332A") if is_forest else Color("#E5F7F2")
	var island_col: Color = Color("#34744F") if is_forest else Color("#F5D88E")
	var island_dither: Color = Color("#2C6645") if is_forest else Color("#EBC775")
	draw_rect(island_px.grow(5.0), rim_col)
	draw_rect(island_px, island_col)
	# Subtle pixel checkerboard / sandy pebble texture
	var step_p: float = maxf(8.0, floor(_scale_px_per_unit * 0.45))
	var ix0: int = int(island_px.position.x)
	var iy0: int = int(island_px.position.y)
	for py_i: int in range(iy0, int(island_px.end.y), int(step_p)):
		for px_i: int in range(ix0, int(island_px.end.x), int(step_p)):
			if (((px_i / int(step_p)) * 17 + (py_i / int(step_p)) * 31) % 7) == 0:
				draw_rect(Rect2(float(px_i), float(py_i), 4.0, 4.0), island_dither)

	# 3. Integrated Roads (Warm sandy boardwalk / forest cobblestone loop + departure boulevard)
	var road_w: float = 1.68
	var road_col: Color = Color("#5A5662") if is_forest else Color("#7B7167")
	var road_edge: Color = Color("#3F3B47") if is_forest else Color("#A98E66")
	var dash_col: Color = Color("#E8DDB5") if is_forest else Color("#FFF4D2")

	var p_left: float = perim.position.x
	var p_right: float = perim.position.x + perim.size.x
	var p_top: float = perim.position.y
	var p_bottom: float = perim.position.y + perim.size.y

	# Perimeter road 4 segments + Departure highway
	var road_segs: Array[Rect2] = [
		Rect2(p_left - road_w * 0.5, p_top - road_w * 0.5, (p_right - p_left) + road_w, road_w),
		Rect2(p_left - road_w * 0.5, p_bottom - road_w * 0.5, (p_right - p_left) + road_w, road_w),
		Rect2(p_left - road_w * 0.5, p_top - road_w * 0.5, road_w, (p_bottom - p_top) + road_w),
		Rect2(p_right - road_w * 0.5, p_top - road_w * 0.5, road_w, (p_bottom - p_top) + road_w),
		Rect2(PuzzleSession.STATION_SLOT_XS[0] - 1.3, PuzzleSession.DEPART_ROAD_Z - road_w * 0.48, (p_right + 2.0) - (PuzzleSession.STATION_SLOT_XS[0] - 1.3), road_w * 0.96),
	]
	for rs: Rect2 in road_segs:
		draw_rect(_world_rect_to_px(rs).grow(3.0), road_edge)
	for rs2: Rect2 in road_segs:
		draw_rect(_world_rect_to_px(rs2), road_col)

	# Pixel lane dashes along arrival & departure roads
	_draw_pixel_dashes_h(p_left + 0.6, p_right - 0.6, p_top, dash_col)
	_draw_pixel_dashes_h(PuzzleSession.STATION_SLOT_XS[0] - 0.5, p_right + 1.0, PuzzleSession.DEPART_ROAD_Z, dash_col)

	# 4. Integrated Parking Lot Court (Wooden plank frame + warm sandy / cobble courtyard)
	var lot_px: Rect2 = _world_rect_to_px(session.lot_bounds)
	var lot_rim: Color = Color("#593A22") if is_forest else Color("#C47B38")
	var lot_bg: Color = Color("#CFC3A2") if is_forest else Color("#F8DEAA")
	draw_rect(lot_px.grow(5.0), Color("#2D1C10"))
	draw_rect(lot_px.grow(3.0), lot_rim)
	draw_rect(lot_px, lot_bg)
	# Subtle pixel lot grid lines for crisp spatial readability
	var inner_line: Color = lot_bg.darkened(0.08)
	for lx: float in [session.lot_bounds.position.x + session.lot_bounds.size.x * 0.25, session.lot_bounds.position.x + session.lot_bounds.size.x * 0.5, session.lot_bounds.position.x + session.lot_bounds.size.x * 0.75]:
		var p1: Vector2 = world_to_local(Vector2(lx, session.lot_bounds.position.y + 0.2))
		var p2: Vector2 = world_to_local(Vector2(lx, session.lot_bounds.end.y - 0.2))
		draw_line(p1, p2, inner_line, 2.0)

	# 5. Cozy 5-Bay Wooden Pixel Station Deck with Glowing Bay Lanterns
	var deck_wrect: Rect2 = Rect2(
		Vector2(PuzzleSession.STATION_SLOT_XS[0] - 1.05, PuzzleSession.STATION_Z - 1.70),
		Vector2((PuzzleSession.STATION_SLOT_XS[PuzzleSession.STATION_SLOT_COUNT - 1] - PuzzleSession.STATION_SLOT_XS[0]) + 2.10, 3.40)
	)
	var deck_px: Rect2 = _world_rect_to_px(deck_wrect)
	draw_rect(deck_px.grow(4.0), Color("#2E190C"))
	draw_rect(deck_px.grow(2.0), Color("#7D4924") if is_forest else Color("#B86D2E"))
	draw_rect(deck_px, Color("#965D32") if is_forest else Color("#D48B45"))

	for i: int in range(PuzzleSession.STATION_SLOT_COUNT):
		var bx: float = PuzzleSession.STATION_SLOT_XS[i]
		var bay_px: Rect2 = _world_rect_to_px(Rect2(bx - 0.72, PuzzleSession.STATION_Z - 1.48, 1.44, 2.96))
		var sl: Dictionary = session.slots[i]
		var occ_id: String = str(sl["occupant_id"]) if str(sl["occupant_id"]) != "" else str(sl["reserved_by"])
		var occ_v: VehicleSpec = session.find_vehicle(occ_id) if occ_id != "" else null
		var col_obj: SandCollector = sl["collector"]
		var bay_rim: Color = Color("#6B3E1C")
		if occ_v != null:
			bay_rim = SandColorPalette.get_ui_accent_color(occ_v.color_id)
		draw_rect(bay_px.grow(2.0), bay_rim)
		draw_rect(bay_px, Color("#FFF3D4"))
		# Top collecting lantern jewel
		var lantern_c: Color = Color("#D6BA8A")
		if occ_v != null:
			lantern_c = SandColorPalette.get_ui_accent_color(occ_v.color_id)
			if col_obj != null and col_obj.state == SandCollector.CollectorState.COLLECTING:
				var glow_r: float = 8.0 + 2.5 * sin(_t * 10.0)
				draw_circle(Vector2(bay_px.get_center().x, bay_px.position.y - 3.0), glow_r, Color(lantern_c.r, lantern_c.g, lantern_c.b, 0.35))
		draw_rect(Rect2(bay_px.get_center().x - 4.0, bay_px.position.y - 6.0, 8.0, 6.0), Color("#2D1A0E"))
		draw_rect(Rect2(bay_px.get_center().x - 3.0, bay_px.position.y - 5.0, 6.0, 4.0), lantern_c)

	# 6. Animated Destination Pixel-Art Scenery Props (strictly outside roads/lot!)
	var left_prop_x: float = p_left - 1.15
	var right_prop_x: float = p_right + 1.15
	var bot_prop_z: float = p_bottom + 0.92
	if not is_forest:
		_draw_prop("palm", Vector2(left_prop_x, PuzzleSession.STATION_Z + 0.2), 1.9, anim_f)
		_draw_prop("palm", Vector2(right_prop_x, PuzzleSession.STATION_Z + 0.2), 1.9, 1 - anim_f)
		_draw_prop("umbrella_coral", Vector2(left_prop_x, 1.2), 1.5, 0)
		_draw_prop("umbrella_sky", Vector2(right_prop_x, 1.2), 1.5, 0)
		_draw_prop("sandcastle", Vector2(left_prop_x + 0.1, p_bottom - 0.5), 1.45, anim_f)
		_draw_prop("palm", Vector2(right_prop_x, p_bottom - 0.3), 1.85, anim_f)
		_draw_prop("shell_cluster", Vector2(p_left + 1.8, bot_prop_z), 1.0, 0)
		_draw_prop("shell_cluster", Vector2(p_right - 1.8, bot_prop_z), 1.0, 0)
	else:
		_draw_prop("pine", Vector2(left_prop_x, PuzzleSession.STATION_Z + 0.2), 1.85, anim_f)
		_draw_prop("pine", Vector2(right_prop_x, PuzzleSession.STATION_Z + 0.2), 1.85, 1 - anim_f)
		_draw_prop("lantern_post", Vector2(left_prop_x, -1.6), 1.45, anim_f)
		_draw_prop("lantern_post", Vector2(right_prop_x, -1.6), 1.45, 1 - anim_f)
		_draw_prop("mushroom_cluster", Vector2(left_prop_x, 1.6), 1.4, anim_f)
		_draw_prop("mushroom_cluster", Vector2(right_prop_x, 1.6), 1.4, 1 - anim_f)
		_draw_prop("pine", Vector2(left_prop_x, p_bottom - 0.3), 1.8, 1 - anim_f)
		_draw_prop("pine", Vector2(right_prop_x, p_bottom - 0.3), 1.8, anim_f)
		_draw_prop("moss_rock", Vector2(p_left + 2.0, bot_prop_z), 1.1, 0)
		_draw_prop("mushroom_cluster", Vector2(p_right - 2.0, bot_prop_z), 1.25, anim_f)

	# 7. Crisp Original Pixel-Art Vehicles (sorted by Z for natural 3/4 depth)
	var draw_list: Array[VehicleSpec] = []
	for v: VehicleSpec in session.vehicles:
		if v.is_active_in_world():
			draw_list.append(v)
	draw_list.sort_custom(func(a: VehicleSpec, b: VehicleSpec) -> bool: return a.position.y < b.position.y)

	for v: VehicleSpec in draw_list:
		var fill_step: int = int(clampi(int(round(v.get_fill_ratio() * 4.0)), 0, 4))
		var tex: ImageTexture = PixelArtSprites.get_vehicle_sprite(v.vehicle_type, v.color_id, fill_step)
		var p_center: Vector2 = world_to_local(v.position)
		if _vehicle_shake.has(v.id):
			var st: float = float(_vehicle_shake[v.id])
			p_center.x += sin(st * 55.0) * 5.0 * (st / 0.28)
		var sc_pulse: float = 1.0
		if _vehicle_kick.has(v.id):
			var kt: float = float(_vehicle_kick[v.id]) / 0.18
			sc_pulse = 1.0 + 0.10 * sin(kt * PI)

		var dims: Vector3 = v.get_dimensions()
		var spr_w: float = dims.x * _scale_px_per_unit * 1.08 * sc_pulse
		var spr_h: float = dims.z * _scale_px_per_unit * 1.08 * sc_pulse
		# Sprite points North (0, -1); compute exact screen angle for v.direction (x, z)
		var dir: Vector2 = v.direction.normalized()
		var rot: float = atan2(dir.x, -dir.y)

		# Ground drop shadow
		draw_set_transform(p_center + Vector2(2.0, 4.0), rot, Vector2.ONE)
		draw_rect(Rect2(-spr_w * 0.46, -spr_h * 0.46, spr_w * 0.92, spr_h * 0.92), Color(0.10, 0.06, 0.02, 0.30))

		# Pixel art vehicle sprite
		draw_set_transform(p_center, rot, Vector2.ONE)
		draw_texture_rect(tex, Rect2(-spr_w * 0.5, -spr_h * 0.5, spr_w, spr_h), false)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# 8. Atmospheric floating pixel particles (twinkling forest fireflies or beach sun glints)
	if is_forest:
		for fi: int in range(10):
			var fx: float = fposmod(float(fi) * 0.17 + 0.06, 0.90) * size.x + sin(_t * 1.3 + float(fi)) * 14.0
			var fy: float = fposmod(float(fi) * 0.23 + 0.08, 0.88) * size.y + cos(_t * 1.6 + float(fi)) * 10.0
			var fa: float = 0.35 + 0.55 * (0.5 + 0.5 * sin(_t * 3.0 + float(fi) * 1.9))
			draw_rect(Rect2(fx - 3.0, fy - 3.0, 8.0, 8.0), Color(1.0, 0.94, 0.45, fa * 0.28))
			draw_rect(Rect2(fx, fy, 3.0, 3.0), Color(1.0, 0.98, 0.65, fa))


func _world_rect_to_px(wr: Rect2) -> Rect2:
	var p0: Vector2 = world_to_local(wr.position)
	return Rect2(p0, wr.size * _scale_px_per_unit)


func _draw_pixel_dashes_h(wx0: float, wx1: float, wz: float, col: Color) -> void:
	var x: float = wx0
	while x < wx1 - 0.5:
		var p: Vector2 = world_to_local(Vector2(x, wz))
		draw_rect(Rect2(p.x, p.y - 2.0, maxf(6.0, 0.55 * _scale_px_per_unit), 4.0), col)
		x += 1.25


func _draw_prop(prop_name: String, world_pos: Vector2, world_size: float, anim_f: int) -> void:
	var tex: ImageTexture = PixelArtSprites.get_prop_sprite(prop_name, anim_f)
	var c: Vector2 = world_to_local(world_pos)
	var sz: float = world_size * _scale_px_per_unit
	draw_texture_rect(tex, Rect2(c.x - sz * 0.5, c.y - sz * 0.5, sz, sz), false)
