class_name GarageBoardView
extends Control

## Cozy Sand — Tactile Mobile Board Renderer & Continuous Drag Controller for Garage Challenge (M9 C & G).
## Features:
## - Biome-themed parking courtyard across all 10 destinations (reuses PixelBiomeAtlas & PixelArtSprites).
## - Supports BOTH visual styles ("pixel_art_prototype" Premium Pixel Art & "3d_miniature" sculpted toy look).
## - Renders all 11 exclusive Camila protagonist designs ("El Garaje de Camila") with distinct patterns,
##   decals, roof accessories & glow (identifiable even without relying on color alone!).
## - Android-first finger drag: strict single-touch lock (blocks accidental multitouch), axis lock,
##   hard collision clamping, elastic bump compression, valid-path highlight, 115ms damped snap,
##   exit archway pulse when clear, and 3-stage progressive hint visualization.
## - Zero-allocation per-frame drawing (reusable visual state dictionaries, no node churn).

signal move_committed(result: Dictionary)
signal drag_started(vehicle_id: String)
signal drag_bumped(vehicle_id: String)
signal exit_animation_finished()

const SNAP_DURATION_SEC: float = 0.115
const EXIT_DRIVE_DURATION_SEC: float = 0.58

var session: GarageSession = null
var hint_system: GarageHintSystem = null
var sfx: SoundFX = null
var visual_style: String = "pixel_art_prototype"
var equipped_hero_car: String = "gcar_classic"
var input_blocked: bool = false

# Computed board layout metrics (responsive for 360x800, 720x1280, 1080x2400, 1220x2712)
var board_rect: Rect2 = Rect2()
var cell_size: float = 64.0
var _biome_key: String = "beach"
var _theme_data: Dictionary = {}
var _frame_pal: Dictionary = {}

# Per-vehicle smooth visual offsets (vehicle_id -> Vector2 in grid coordinates)
var _vis_pos: Dictionary = {}
var _snap_from: Dictionary = {}
var _snap_to: Dictionary = {}
var _snap_t: Dictionary = {}
var _bounce_t: Dictionary = {}
var _bump_squish: Dictionary = {}  # vehicle_id -> float (0..1)

# Active continuous drag state (strict single-pointer capture)
var _dragging_id: String = ""
var _dragging_idx: int = -1
var _active_touch_idx: int = -1
var _using_mouse_drag: bool = false
var _drag_start_local: Vector2 = Vector2.ZERO
var _drag_origin_pos: Vector2 = Vector2.ZERO
var _drag_bounds: Vector2i = Vector2i.ZERO
var _drag_can_exit: bool = false
var _drag_last_cell_step: int = 0
var _drag_hit_edge_neg: bool = false
var _drag_hit_edge_pos: bool = false

# Ambient & celebration animations (zero node allocations!)
var _anim_time: float = 0.0
var _exit_anim_active: bool = false
var _exit_anim_t: float = 0.0
var _exit_start_col: float = 0.0
var _path_clear_flash: float = 0.0
var _ambient_dots: Array[Dictionary] = []
var _confetti: Array[Dictionary] = []

# Pooled Sprite2D nodes for authentic GPU-recolored PixelLab vehicles (<= 20 nodes, zero churn!)
var _prop_textures: Array[Texture2D] = []
var _sprite_layer: Node2D = null
var _overlay_layer: _GarageTopOverlay = null
var _vehicle_sprites: Dictionary = {}  # vehicle_id -> Sprite2D
var _hero_materials: Dictionary = {}   # car_id -> ShaderMaterial


class _GarageTopOverlay extends Node2D:
	var owner_view: GarageBoardView = null
	func _draw() -> void:
		if owner_view != null:
			owner_view._draw_foreground_overlays(self)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = false
	_sprite_layer = Node2D.new()
	_sprite_layer.name = "VehicleSpriteLayer"
	_sprite_layer.z_index = 1
	add_child(_sprite_layer)
	_overlay_layer = _GarageTopOverlay.new()
	_overlay_layer.name = "VehicleOverlayLayer"
	_overlay_layer.owner_view = self
	_overlay_layer.z_index = 20
	add_child(_overlay_layer)
	_init_ambient_dots()


func setup(p_session: GarageSession, p_hints: GarageHintSystem, p_sfx: SoundFX, p_style: String, p_hero_car: String) -> void:
	session = p_session
	hint_system = p_hints
	sfx = p_sfx
	visual_style = p_style
	equipped_hero_car = p_hero_car if CosmeticCatalog.has_item(p_hero_car) else "gcar_classic"
	_cancel_drag()
	_exit_anim_active = false
	_exit_anim_t = 0.0
	_confetti.clear()
	_path_clear_flash = 0.0

	if session != null and session.level != null:
		_theme_data = DestinationTheme.get_theme(session.level.destination_id)
		_biome_key = PixelBiomeAtlas.normalize_biome_key(str(_theme_data.get("prop_style", "beach")))
		_frame_pal = PixelBiomeAtlas.get_biome_frame_palette(_biome_key)
		_load_biome_props()
		_sync_visuals_instant()
		_rebuild_vehicle_sprites()
	queue_redraw()


func set_visual_style(p_style: String) -> void:
	visual_style = p_style
	_rebuild_vehicle_sprites()
	queue_redraw()


func set_equipped_hero_car(car_id: String) -> void:
	equipped_hero_car = car_id if CosmeticCatalog.has_item(car_id) else "gcar_classic"
	_rebuild_vehicle_sprites()
	queue_redraw()


func _get_hero_shader_material(car_id: String) -> ShaderMaterial:
	if _hero_materials.has(car_id):
		return _hero_materials[car_id] as ShaderMaterial
	var sh: Shader = load(PixelArtSprites.VEHICLE_SHADER_PATH) as Shader
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = sh
	var item: Dictionary = CosmeticCatalog.get_item(car_id)
	var body_c: Color = item.get("body_color", Color("#E52B50")) as Color
	mat.set_shader_parameter("target_color", body_c)
	mat.set_shader_parameter("recolor_strength", 1.0)
	_hero_materials[car_id] = mat
	return mat


func _rebuild_vehicle_sprites() -> void:
	if _sprite_layer == null:
		return
	for ch: Node in _sprite_layer.get_children():
		ch.queue_free()
	_vehicle_sprites.clear()
	if session == null or session.board == null or visual_style != "pixel_art_prototype":
		return
	for v: GarageVehicle in session.board.vehicles:
		var sp: Sprite2D = Sprite2D.new()
		var dir_name: String = "east" if v.is_horizontal else "south"
		var vt: VehicleSpec.VehicleType = VehicleSpec.VehicleType.SMALL_CAR if v.is_hero else v.v_type
		sp.texture = PixelArtSprites.get_vehicle_dir_texture(vt, dir_name)
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sp.material = _get_hero_shader_material(equipped_hero_car) if v.is_hero else PixelArtSprites.get_vehicle_material(v.color_id)
		_sprite_layer.add_child(sp)
		_vehicle_sprites[v.id] = sp


func sync_from_session_animated(moved_vehicle_id: String = "") -> void:
	if session == null or session.board == null:
		return
	for v: GarageVehicle in session.board.vehicles:
		var target: Vector2 = Vector2(float(v.col), float(v.row))
		var cur: Vector2 = _vis_pos.get(v.id, target) as Vector2
		if v.id == moved_vehicle_id or cur.distance_squared_to(target) > 0.0004:
			_snap_from[v.id] = cur
			_snap_to[v.id] = target
			_snap_t[v.id] = 0.0
		else:
			_vis_pos[v.id] = target
	queue_redraw()


func trigger_victory_exit_animation() -> void:
	if session == null or session.board == null:
		return
	var hero: GarageVehicle = session.board.get_hero()
	if hero == null:
		emit_signal("exit_animation_finished")
		return
	_cancel_drag()
	_exit_anim_active = true
	_exit_anim_t = 0.0
	var cur: Vector2 = _vis_pos.get(hero.id, Vector2(float(hero.col), float(hero.row))) as Vector2
	_exit_start_col = cur.x
	_spawn_exit_confetti()
	if sfx != null:
		sfx.play("garage_exit", 0.02)
		sfx.vibrate(40)
	queue_redraw()


func _sync_visuals_instant() -> void:
	_vis_pos.clear()
	_snap_from.clear()
	_snap_to.clear()
	_snap_t.clear()
	_bounce_t.clear()
	_bump_squish.clear()
	if session == null or session.board == null:
		return
	for v: GarageVehicle in session.board.vehicles:
		_vis_pos[v.id] = Vector2(float(v.col), float(v.row))


func _load_biome_props() -> void:
	_prop_textures.clear()
	var prop_keys: Array[String] = ["beach_palm", "beach_umbrella", "beach_crab", "beach_sandcastle"]
	match _biome_key:
		"forest":
			prop_keys = ["forest_tree", "forest_lantern", "forest_mushroom", "forest_rock"]
		"sakura":
			prop_keys = ["sakura_tree", "sakura_lantern", "sakura_koi", "sakura_rock"]
		"candy":
			prop_keys = ["candy_awning", "candy_house", "candy_tree", "candy_lantern"]
		"alps":
			prop_keys = ["alps_pine", "alps_snowman", "alps_lantern", "alps_rock"]
		"sunflower":
			prop_keys = ["sunflower_mill", "sunflower_bloom", "sunflower_tree", "sunflower_bloom"]
		"oasis":
			prop_keys = ["oasis_palm", "oasis_tent", "oasis_lantern", "oasis_palm"]
		"lanterns":
			prop_keys = ["lantern_paper", "lantern_stall", "lantern_tree", "lantern_paper"]
		"clouds":
			prop_keys = ["cloud_lighthouse", "cloud_balloon", "cloud_tree", "cloud_balloon"]
		"home":
			prop_keys = ["home_cherry_tree", "home_cottage", "home_flower", "home_lantern"]
	for pk: String in prop_keys:
		var t: Texture2D = PixelBiomeAtlas.get_biome_prop_texture(pk)
		if t != null:
			_prop_textures.append(t)


func _init_ambient_dots() -> void:
	_ambient_dots.clear()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 909101
	for _i: int in range(18):
		_ambient_dots.append({
			"u": rng.randf(),
			"v": rng.randf(),
			"r": rng.randf_range(2.0, 4.8),
			"spd": rng.randf_range(0.03, 0.08),
			"phase": rng.randf_range(0.0, TAU),
		})


func _spawn_exit_confetti() -> void:
	_confetti.clear()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = int(Time.get_ticks_msec()) & 0x7FFFFFFF
	var palette: Array[Color] = [
		Color("#FF4F79"), Color("#38B6FF"), Color("#FFD236"),
		Color("#2DD881"), Color("#A66CFF"), Color("#FF9248"),
	]
	var gate_pt: Vector2 = Vector2(
		board_rect.position.x + board_rect.size.x + cell_size * 0.2,
		board_rect.position.y + (float(session.board.exit_row) + 0.5) * cell_size
	)
	for i: int in range(38):
		var ang: float = rng.randf_range(-PI * 0.85, PI * 0.85)
		var spd: float = rng.randf_range(120.0, 340.0)
		_confetti.append({
			"pos": gate_pt + Vector2(rng.randf_range(-16.0, 16.0), rng.randf_range(-24.0, 24.0)),
			"vel": Vector2(cos(ang) * spd, sin(ang) * spd - 65.0),
			"col": palette[i % palette.size()],
			"sz": rng.randf_range(4.5, 8.5),
			"life": rng.randf_range(0.65, 1.25),
			"age": 0.0,
		})


func _process(delta: float) -> void:
	_anim_time += delta
	var need_redraw: bool = false

	# Smooth damped snap animations (115 ms cubic ease-out)
	var finished_snaps: Array[String] = []
	for vid: String in _snap_t.keys():
		var t: float = float(_snap_t[vid]) + delta / SNAP_DURATION_SEC
		if t >= 1.0:
			_vis_pos[vid] = _snap_to[vid]
			finished_snaps.append(vid)
			_bounce_t[vid] = 0.01
		else:
			_snap_t[vid] = t
			var e: float = 1.0 - pow(1.0 - t, 3.0)
			_vis_pos[vid] = (_snap_from[vid] as Vector2).lerp(_snap_to[vid] as Vector2, e)
		need_redraw = true
	for fvid: String in finished_snaps:
		_snap_t.erase(fvid)
		_snap_from.erase(fvid)
		_snap_to.erase(fvid)

	# Damped arrival micro-bounce
	var done_bounce: Array[String] = []
	for bvid: String in _bounce_t.keys():
		var bt: float = float(_bounce_t[bvid]) + delta * 6.8
		if bt >= 1.0:
			done_bounce.append(bvid)
		else:
			_bounce_t[bvid] = bt
		need_redraw = true
	for db: String in done_bounce:
		_bounce_t.erase(db)

	# Elastic bumper squish decay
	var done_sq: Array[String] = []
	for sqid: String in _bump_squish.keys():
		var sq: float = float(_bump_squish[sqid]) - delta * 6.5
		if sq <= 0.0:
			done_sq.append(sqid)
		else:
			_bump_squish[sqid] = sq
		need_redraw = true
	for dsq: String in done_sq:
		_bump_squish.erase(dsq)

	if _path_clear_flash > 0.0:
		_path_clear_flash = maxf(0.0, _path_clear_flash - delta * 1.4)
		need_redraw = true

	# Celebratory hero drive-out animation through exit gate!
	if _exit_anim_active and session != null and session.board != null:
		_exit_anim_t += delta / EXIT_DRIVE_DURATION_SEC
		var hero: GarageVehicle = session.board.get_hero()
		if hero != null:
			var e2: float = _exit_anim_t * _exit_anim_t * (3.0 - 2.0 * _exit_anim_t)
			var target_exit_col: float = float(session.board.grid_w) + 0.9
			_vis_pos[hero.id] = Vector2(lerpf(_exit_start_col, target_exit_col, clampf(e2, 0.0, 1.0)), float(hero.row))
		need_redraw = true
		if _exit_anim_t >= 1.0:
			_exit_anim_active = false
			emit_signal("exit_animation_finished")

	# Confetti update
	if not _confetti.is_empty():
		var keep: Array[Dictionary] = []
		for cp: Dictionary in _confetti:
			cp["age"] = float(cp["age"]) + delta
			if float(cp["age"]) < float(cp["life"]):
				var vel: Vector2 = cp["vel"] as Vector2
				vel.y += 420.0 * delta
				cp["vel"] = vel
				cp["pos"] = (cp["pos"] as Vector2) + vel * delta
				keep.append(cp)
		_confetti = keep
		need_redraw = true

	# Gentle ambient motion (always animate lightly at 60 FPS for living world feel!)
	if is_visible_in_tree():
		need_redraw = true

	if need_redraw:
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if input_blocked or _exit_anim_active or session == null or session.board == null or session.is_won:
		return

	# Priority 1: Native Android multi-touch safe finger handling (strict single-finger lock!)
	if event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event as InputEventScreenTouch
		if st.pressed:
			if _active_touch_idx == -1 and not _using_mouse_drag:
				if _try_begin_drag(st.position):
					_active_touch_idx = st.index
					accept_event()
		else:
			if st.index == _active_touch_idx:
				_finish_drag()
				accept_event()
		return

	if event is InputEventScreenDrag:
		var sd: InputEventScreenDrag = event as InputEventScreenDrag
		if sd.index == _active_touch_idx and _dragging_id != "":
			_update_drag(sd.position)
			accept_event()
		return

	# Priority 2: Desktop mouse input (strictly ignored if touch pointer is active!)
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and _active_touch_idx == -1:
			if mb.pressed:
				if _try_begin_drag(mb.position):
					_using_mouse_drag = true
					accept_event()
			else:
				if _using_mouse_drag:
					_finish_drag()
					accept_event()
		return

	if event is InputEventMouseMotion:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		if _using_mouse_drag and _dragging_id != "":
			_update_drag(mm.position)
			accept_event()


func _cancel_drag() -> void:
	if _dragging_id != "" and session != null and session.board != null:
		var v: GarageVehicle = session.board.get_vehicle(_dragging_id)
		if v != null:
			_snap_from[v.id] = _vis_pos.get(v.id, Vector2(float(v.col), float(v.row)))
			_snap_to[v.id] = Vector2(float(v.col), float(v.row))
			_snap_t[v.id] = 0.0
	_dragging_id = ""
	_dragging_idx = -1
	_active_touch_idx = -1
	_using_mouse_drag = false


func _try_begin_drag(local_pos: Vector2) -> bool:
	_compute_board_layout()
	if not board_rect.grow(cell_size * 0.28).has_point(local_pos):
		return false

	# Hit-test vehicles with slightly generous finger margin (+4 px) for effortless Android touch!
	var hit_idx: int = -1
	for i: int in range(session.board.vehicles.size()):
		var v: GarageVehicle = session.board.vehicles[i]
		var vr: Rect2 = _get_vehicle_draw_rect(v).grow(4.0)
		if vr.has_point(local_pos):
			hit_idx = i
			break

	if hit_idx < 0:
		return false

	var veh: GarageVehicle = session.board.vehicles[hit_idx]
	_dragging_id = veh.id
	_dragging_idx = hit_idx
	_drag_start_local = local_pos
	_drag_origin_pos = Vector2(float(veh.col), float(veh.row))
	_vis_pos[veh.id] = _drag_origin_pos
	_snap_t.erase(veh.id)
	_drag_bounds = session.board.get_slide_bounds(hit_idx)
	_drag_can_exit = veh.is_hero and session.board.is_exit_path_clear()
	_drag_last_cell_step = 0
	_drag_hit_edge_neg = false
	_drag_hit_edge_pos = false

	if sfx != null:
		sfx.play("garage_select", 0.04)
		sfx.vibrate(10)
	emit_signal("drag_started", veh.id)
	queue_redraw()
	return true


func _update_drag(local_pos: Vector2) -> void:
	if _dragging_idx < 0 or session == null or session.board == null:
		return
	var veh: GarageVehicle = session.board.vehicles[_dragging_idx]
	var delta_px: Vector2 = local_pos - _drag_start_local
	var raw_cells: float = (delta_px.x if veh.is_horizontal else delta_px.y) / maxf(16.0, cell_size)

	var min_f: float = float(_drag_bounds.x)
	var max_f: float = float(_drag_bounds.y) + (0.75 if _drag_can_exit else 0.0)

	# Detect gentle obstacle bump compression at boundaries
	if raw_cells < min_f - 0.14:
		if not _drag_hit_edge_neg:
			_drag_hit_edge_neg = true
			_bump_squish[veh.id] = 1.0
			if sfx != null:
				sfx.play_garage_bump()
			emit_signal("drag_bumped", veh.id)
	else:
		_drag_hit_edge_neg = false

	if raw_cells > max_f + 0.14:
		if not _drag_hit_edge_pos:
			_drag_hit_edge_pos = true
			_bump_squish[veh.id] = 1.0
			if sfx != null:
				sfx.play_garage_bump()
			emit_signal("drag_bumped", veh.id)
	else:
		_drag_hit_edge_pos = false

	# Soft tiny resistance past bounds (max 0.06 cell elastic cushion, NEVER overlapping!)
	var clamped: float = clampf(raw_cells, min_f, max_f)
	var step_now: int = int(round(clamped))
	if step_now != _drag_last_cell_step:
		_drag_last_cell_step = step_now
		if sfx != null:
			sfx.play_garage_roll()

	if veh.is_horizontal:
		_vis_pos[veh.id] = Vector2(_drag_origin_pos.x + clamped, _drag_origin_pos.y)
	else:
		_vis_pos[veh.id] = Vector2(_drag_origin_pos.x, _drag_origin_pos.y + clamped)
	queue_redraw()


func _finish_drag() -> void:
	if _dragging_id == "" or _dragging_idx < 0 or session == null or session.board == null:
		_cancel_drag()
		return

	var vid: String = _dragging_id
	var veh: GarageVehicle = session.board.vehicles[_dragging_idx]
	var cur_p: Vector2 = _vis_pos.get(vid, _drag_origin_pos) as Vector2
	var moved_f: float = (cur_p.x - _drag_origin_pos.x) if veh.is_horizontal else (cur_p.y - _drag_origin_pos.y)

	var chosen_delta: int = clampi(int(round(moved_f)), _drag_bounds.x, _drag_bounds.y)
	# If Camila's hero vehicle was dragged past exit gate with clear path, snap to exact exit delta!
	if _drag_can_exit and moved_f >= float(_drag_bounds.y) - 0.35 and _drag_bounds.y > 0:
		chosen_delta = _drag_bounds.y

	_dragging_id = ""
	_dragging_idx = -1
	_active_touch_idx = -1
	_using_mouse_drag = false

	if chosen_delta == 0:
		# Returned to origin or blocked -> 0 moves, snap gently back!
		_snap_from[vid] = cur_p
		_snap_to[vid] = _drag_origin_pos
		_snap_t[vid] = 0.0
		queue_redraw()
		return

	var res: Dictionary = session.apply_move(vid, chosen_delta)
	if bool(res.get("ok", false)):
		var target_v: Vector2 = Vector2(float(veh.col), float(veh.row))
		_snap_from[vid] = cur_p
		_snap_to[vid] = target_v
		_snap_t[vid] = 0.0
		if bool(res.get("path_just_cleared", false)):
			_path_clear_flash = 1.0
			if sfx != null:
				sfx.play("garage_path_clear", 0.03)
				sfx.vibrate(22)
		elif not bool(res.get("won", false)):
			if sfx != null:
				sfx.play("garage_snap", 0.04)
				sfx.vibrate(14)
		emit_signal("move_committed", res)
	else:
		_snap_from[vid] = cur_p
		_snap_to[vid] = _drag_origin_pos
		_snap_t[vid] = 0.0
	queue_redraw()


func _compute_board_layout() -> void:
	if session == null or session.board == null:
		board_rect = Rect2(Vector2.ZERO, size)
		cell_size = 64.0
		return
	var gw: int = session.board.grid_w
	var gh: int = session.board.grid_h
	# Reserve clean right margin for the illuminated Exit Gate archway & frame bevels!
	var pad_left: float = 24.0
	var pad_right: float = 42.0
	var pad_vert: float = 24.0
	var avail_w: float = maxf(120.0, size.x - pad_left - pad_right)
	var avail_h: float = maxf(120.0, size.y - pad_vert * 2.0)
	cell_size = floorf(minf(avail_w / float(gw), avail_h / float(gh)))
	var bw: float = cell_size * float(gw)
	var bh: float = cell_size * float(gh)
	var bx: float = floorf((size.x - bw - 14.0) * 0.5)
	var by: float = floorf((size.y - bh) * 0.5)
	board_rect = Rect2(Vector2(bx, by), Vector2(bw, bh))


func _get_vehicle_draw_rect(v: GarageVehicle) -> Rect2:
	var vp: Vector2 = _vis_pos.get(v.id, Vector2(float(v.col), float(v.row))) as Vector2
	var w_cells: float = float(v.length) if v.is_horizontal else 1.0
	var h_cells: float = 1.0 if v.is_horizontal else float(v.length)
	var pad: float = maxf(3.0, cell_size * 0.065)
	return Rect2(
		board_rect.position.x + vp.x * cell_size + pad,
		board_rect.position.y + vp.y * cell_size + pad,
		w_cells * cell_size - pad * 2.0,
		h_cells * cell_size - pad * 2.0
	)


func _draw() -> void:
	if session == null or session.board == null:
		return
	_compute_board_layout()

	_draw_courtyard_frame()
	_draw_parking_floor_and_grid()
	_draw_exit_gate()
	_draw_active_drag_track()
	_draw_obstacles()
	_draw_vehicles()
	if _overlay_layer != null:
		_overlay_layer.queue_redraw()


func _draw_foreground_overlays(canvas: CanvasItem) -> void:
	if session == null or session.board == null:
		return
	# Draw crisp details ABOVE the authentic PixelLab Sprite2D vehicles (hero emblems, arrows, hints, confetti!)
	if visual_style == "pixel_art_prototype":
		for i: int in range(session.board.vehicles.size()):
			var v: GarageVehicle = session.board.vehicles[i]
			var is_sel: bool = (i == _dragging_idx)
			var dr: Rect2 = _get_animated_vehicle_rect(v, is_sel)
			if v.is_hero:
				_draw_camila_hero_accents(canvas, dr, equipped_hero_car, _anim_time, is_sel)
			else:
				_draw_axis_chevrons_only(canvas, dr, v, is_sel)
	_draw_hint_overlay_on(canvas)
	_draw_ambient_particles_on(canvas)
	_draw_confetti_on(canvas)


func _draw_courtyard_frame() -> void:
	var outer_c: Color = _frame_pal.get("sand_outer", Color("#B5743E")) as Color
	var border_c: Color = _frame_pal.get("sand_border", Color("#5C3116")) as Color
	var accent_c: Color = _theme_data.get("hud_accent", Color("#FF9E44")) as Color

	var frame_pad: float = maxf(14.0, cell_size * 0.24)
	var fr: Rect2 = Rect2(
		board_rect.position - Vector2(frame_pad, frame_pad),
		board_rect.size + Vector2(frame_pad * 2.0, frame_pad * 2.0)
	)
	# Soft courtyard ground shadow
	draw_rect(Rect2(fr.position + Vector2(0.0, 8.0), fr.size), Color(0.05, 0.03, 0.02, 0.26), true)
	# Outer dark outline
	draw_rect(fr.grow(3.0), border_c, true)
	# Main wood/stone courtyard wall
	draw_rect(fr, outer_c, true)
	# Top highlight bevel
	draw_rect(Rect2(fr.position, Vector2(fr.size.x, 5.0)), outer_c.lightened(0.26), true)
	# Bottom bevel shade
	draw_rect(Rect2(Vector2(fr.position.x, fr.end.y - 5.0), Vector2(fr.size.x, 5.0)), outer_c.darkened(0.24), true)
	# Subtle destination trim accent on corners
	var cs: float = 10.0
	for cpt: Vector2 in [
		fr.position + Vector2(4.0, 4.0),
		Vector2(fr.end.x - cs - 4.0, fr.position.y + 4.0),
		Vector2(fr.position.x + 4.0, fr.end.y - cs - 4.0),
		fr.end - Vector2(cs + 4.0, cs + 4.0),
	]:
		draw_rect(Rect2(cpt, Vector2(cs, cs)), accent_c.lightened(0.15), true)

	# Thematic corner props tucked neatly along courtyard edges (never blocking cells!)
	if not _prop_textures.is_empty():
		var prop_sz: float = clampf(cell_size * 0.48, 22.0, 40.0)
		var anchors: Array[Vector2] = [
			Vector2(fr.position.x - prop_sz * 0.22, fr.position.y - prop_sz * 0.25),
			Vector2(fr.end.x - prop_sz * 0.78, fr.position.y - prop_sz * 0.25),
			Vector2(fr.position.x - prop_sz * 0.22, fr.end.y - prop_sz * 0.75),
			Vector2(fr.end.x - prop_sz * 0.78, fr.end.y - prop_sz * 0.75),
		]
		for pi: int in range(mini(anchors.size(), _prop_textures.size())):
			var pt: Texture2D = _prop_textures[pi]
			if pt != null:
				draw_texture_rect(pt, Rect2(anchors[pi], Vector2(prop_sz, prop_sz)), false)


func _draw_parking_floor_and_grid() -> void:
	var lot_c: Color = _theme_data.get("lot_surface", Color("#EAD6B4")) as Color
	var lot_dark: Color = lot_c.darkened(0.065)
	var line_c: Color = lot_c.darkened(0.18)
	line_c.a = 0.55

	# Recessed courtyard base
	draw_rect(board_rect.grow(3.0), Color(0.12, 0.08, 0.05, 0.35), true)
	draw_rect(board_rect, lot_c, true)

	var gw: int = session.board.grid_w
	var gh: int = session.board.grid_h
	var er: int = session.board.exit_row

	# Subtle checkered tile variation & highlighted exit lane runway!
	for r: int in range(gh):
		for c: int in range(gw):
			var cr: Rect2 = Rect2(
				board_rect.position.x + float(c) * cell_size,
				board_rect.position.y + float(r) * cell_size,
				cell_size, cell_size
			)
			if ((r + c) & 1) == 1:
				draw_rect(cr, lot_dark, true)
			if r == er:
				var clear_now: bool = session.board.is_exit_path_clear()
				var lane_tint: Color = Color(0.24, 0.88, 0.56, 0.16 + 0.08 * sin(_anim_time * 4.5)) if clear_now else Color(1.0, 0.82, 0.44, 0.12)
				draw_rect(cr, lane_tint, true)

	# Non-invasive parking bay lines
	for c: int in range(1, gw):
		var x: float = board_rect.position.x + float(c) * cell_size
		draw_line(Vector2(x, board_rect.position.y + 4.0), Vector2(x, board_rect.end.y - 4.0), line_c, 1.5)
	for r: int in range(1, gh):
		var y: float = board_rect.position.y + float(r) * cell_size
		draw_line(Vector2(board_rect.position.x + 4.0, y), Vector2(board_rect.end.x - 4.0, y), line_c, 1.5)

	# Subtle exit-lane directional chevrons painted on asphalt
	var clear_lane: bool = session.board.is_exit_path_clear()
	var chev_c: Color = Color(0.18, 0.82, 0.48, 0.55 + 0.25 * sin(_anim_time * 5.0)) if clear_lane else Color(0.65, 0.48, 0.30, 0.28)
	var mid_y: float = board_rect.position.y + (float(er) + 0.5) * cell_size
	for c: int in range(gw):
		var cx: float = board_rect.position.x + (float(c) + 0.5) * cell_size
		var s: float = cell_size * 0.13
		draw_line(Vector2(cx - s, mid_y - s), Vector2(cx + s * 0.6, mid_y), chev_c, 2.5, true)
		draw_line(Vector2(cx - s, mid_y + s), Vector2(cx + s * 0.6, mid_y), chev_c, 2.5, true)


func _draw_exit_gate() -> void:
	var er: int = session.board.exit_row
	var clear_now: bool = session.board.is_exit_path_clear() or session.is_won
	var gate_y: float = board_rect.position.y + float(er) * cell_size
	var gate_w: float = maxf(24.0, cell_size * 0.44)
	var gate_rect: Rect2 = Rect2(board_rect.end.x - 2.0, gate_y, gate_w, cell_size)

	# Cutout road surface extending through the right wall!
	var road_c: Color = _theme_data.get("road_surface", Color("#6C635C")) as Color
	draw_rect(gate_rect, road_c, true)
	# Warm glowing exit light carpet when path is clear!
	if clear_now:
		var glow_a: float = 0.34 + 0.18 * sin(_anim_time * 6.0) + _path_clear_flash * 0.30
		draw_rect(gate_rect.grow(3.0), Color(0.32, 0.96, 0.58, clampf(glow_a, 0.15, 0.85)), true)

	# Top & bottom gate pillars with beacon lamps
	var lamp_c: Color = Color("#4BFF8C") if clear_now else Color("#FFD24C")
	for py: float in [gate_y - 5.0, gate_y + cell_size - 5.0]:
		draw_rect(Rect2(board_rect.end.x + 1.0, py, 12.0, 10.0), Color("#3A2418"), true)
		draw_circle(Vector2(board_rect.end.x + 7.0, py + 5.0), 3.8, lamp_c)

	# Crisp animated exit arrow pointing right
	var pulse_x: float = sin(_anim_time * 5.2) * (3.5 if clear_now else 1.5)
	var ax: float = board_rect.end.x + gate_w * 0.48 + pulse_x
	var ay: float = gate_y + cell_size * 0.5
	var asz: float = cell_size * 0.18
	var arrow_col: Color = Color("#FFFFFF") if clear_now else Color("#FFF3D4")
	var pts: PackedVector2Array = PackedVector2Array([
		Vector2(ax - asz, ay - asz * 0.85),
		Vector2(ax + asz * 0.95, ay),
		Vector2(ax - asz, ay + asz * 0.85),
	])
	draw_colored_polygon(pts, arrow_col)


func _draw_active_drag_track() -> void:
	if _dragging_idx < 0 or session == null or session.board == null:
		return
	var v: GarageVehicle = session.board.vehicles[_dragging_idx]
	var min_pos: int = v.get_axis_pos() + _drag_bounds.x
	var max_pos: int = v.get_axis_pos() + _drag_bounds.y
	var track_rect: Rect2
	if v.is_horizontal:
		track_rect = Rect2(
			board_rect.position.x + float(min_pos) * cell_size + 4.0,
			board_rect.position.y + float(v.row) * cell_size + 4.0,
			float(max_pos - min_pos + v.length) * cell_size - 8.0,
			cell_size - 8.0
		)
	else:
		track_rect = Rect2(
			board_rect.position.x + float(v.col) * cell_size + 4.0,
			board_rect.position.y + float(min_pos) * cell_size + 4.0,
			cell_size - 8.0,
			float(max_pos - min_pos + v.length) * cell_size - 8.0
		)
	var hl: Color = Color(1.0, 0.94, 0.62, 0.28) if v.is_hero else Color(0.55, 0.88, 1.0, 0.24)
	draw_rect(track_rect, hl, true)
	draw_rect(track_rect, Color(hl.r, hl.g, hl.b, 0.68), false, 2.0)


func _draw_obstacles() -> void:
	for o: Vector2i in session.board.obstacles:
		var r: Rect2 = Rect2(
			board_rect.position.x + float(o.x) * cell_size + 5.0,
			board_rect.position.y + float(o.y) * cell_size + 5.0,
			cell_size - 10.0, cell_size - 10.0
		)
		# Contact shadow
		draw_rect(Rect2(r.position + Vector2(2.0, 5.0), r.size), Color(0.08, 0.05, 0.03, 0.32), true)
		# Biome-styled stone/wood/candy fixed bollard
		var base_c: Color = _frame_pal.get("dock_post", Color("#6B5B53")) as Color
		var top_c: Color = _frame_pal.get("dock_post_hi", Color("#9E8B7E")) as Color
		draw_rect(r, base_c.darkened(0.28), true)
		draw_rect(r.grow(-2.5), base_c, true)
		draw_rect(Rect2(r.position + Vector2(4.0, 4.0), r.size - Vector2(8.0, 10.0)), top_c, true)
		# Crisp cross-bollard emblem so fixed obstacles are 100% unmistakable from vehicles
		var c: Vector2 = r.get_center()
		var d: float = r.size.x * 0.18
		draw_circle(c, d * 1.15, Color(0.20, 0.14, 0.10, 0.45))
		draw_line(c - Vector2(d, d), c + Vector2(d, d), Color("#FFF3DC"), 2.4, true)
		draw_line(c + Vector2(d, -d), c + Vector2(-d, d), Color("#FFF3DC"), 2.4, true)


func _draw_vehicles() -> void:
	# Draw non-dragged vehicles first, then the actively dragged vehicle lifted cleanly on top!
	for i: int in range(session.board.vehicles.size()):
		if i == _dragging_idx:
			continue
		_draw_single_vehicle(session.board.vehicles[i], false)
	if _dragging_idx >= 0 and _dragging_idx < session.board.vehicles.size():
		_draw_single_vehicle(session.board.vehicles[_dragging_idx], true)


func _get_animated_vehicle_rect(v: GarageVehicle, is_selected: bool) -> Rect2:
	var r: Rect2 = _get_vehicle_draw_rect(v)
	var lift_y: float = -5.5 if is_selected else 0.0
	var scale_v: Vector2 = Vector2.ONE
	if is_selected:
		scale_v = Vector2(1.045, 1.045)
	if _bounce_t.has(v.id):
		var bt: float = float(_bounce_t[v.id])
		var bump: float = sin(bt * PI) * 0.055 * (1.0 - bt)
		scale_v += Vector2(bump, -bump) if v.is_horizontal else Vector2(-bump, bump)
	if _bump_squish.has(v.id):
		var sq: float = float(_bump_squish[v.id]) * 0.07
		scale_v += Vector2(-sq, sq) if v.is_horizontal else Vector2(sq, -sq)
	var ctr: Vector2 = r.get_center() + Vector2(0.0, lift_y)
	var draw_sz: Vector2 = Vector2(r.size.x * scale_v.x, r.size.y * scale_v.y)
	return Rect2(ctr - draw_sz * 0.5, draw_sz)


func _draw_single_vehicle(v: GarageVehicle, is_selected: bool) -> void:
	var dr: Rect2 = _get_animated_vehicle_rect(v, is_selected)

	# Soft rounded contact shadow on courtyard floor
	var sh_off: Vector2 = Vector2(2.0, 9.0) if is_selected else Vector2(2.0, 4.5)
	var sh_r: Rect2 = Rect2(dr.position + sh_off + Vector2(4.0, 4.0), dr.size - Vector2(8.0, 8.0))
	draw_rect(sh_r, Color(0.07, 0.04, 0.03, 0.28 if is_selected else 0.20), true)

	if visual_style == "pixel_art_prototype":
		# Position the authentic GPU hue-swapped PixelLab Sprite2D cleanly inside `dr` (ZERO ugly box behind it!)
		if v.is_hero:
			var item: Dictionary = CosmeticCatalog.get_item(equipped_hero_car)
			var glow_c: Color = item.get("glow_color", Color("#FF6B8B")) as Color
			var aura_a: float = 0.24 + 0.14 * sin(_anim_time * 3.8)
			draw_rect(dr.grow(2.0), Color(glow_c.r, glow_c.g, glow_c.b, aura_a), true)
		var sp: Sprite2D = _vehicle_sprites.get(v.id) as Sprite2D
		if sp != null and sp.texture != null:
			sp.visible = true
			sp.position = dr.get_center()
			sp.z_index = 10 if is_selected else (5 if v.is_hero else 2)
			var tsz: Vector2 = sp.texture.get_size()
			# Fit cleanly to cell length without squashing pixel proportions
			var target_w: float = dr.size.x * (1.28 if v.is_horizontal else 1.44)
			var target_h: float = dr.size.y * (1.44 if v.is_horizontal else 1.24)
			var sx: float = target_w / maxf(1.0, tsz.x)
			var sy: float = target_h / maxf(1.0, tsz.y)
			sp.scale = Vector2(sx, sy)
		return

	# Miniatura 3D visual style: hide 2D sprites & draw sculpted rounded glossy miniature toy vehicles!
	if _vehicle_sprites.has(v.id):
		var sp_hide: Sprite2D = _vehicle_sprites[v.id] as Sprite2D
		if sp_hide != null:
			sp_hide.visible = false

	if v.is_hero:
		draw_camila_hero_car(self, dr, equipped_hero_car, _anim_time, true, is_selected)
		return
	var body_col: Color = SandColorPalette.get_sand_color(v.color_id)
	_draw_miniature_vehicle(dr, v, body_col, is_selected)


func _draw_axis_chevrons_only(canvas: CanvasItem, dr: Rect2, v: GarageVehicle, is_selected: bool) -> void:
	var c: Vector2 = dr.get_center()
	var ind_c: Color = Color(1.0, 1.0, 1.0, 0.92 if is_selected else 0.50)
	var s: float = minf(6.0, cell_size * 0.10)
	if v.is_horizontal:
		canvas.draw_line(c + Vector2(-s * 1.4, 0.0), c + Vector2(-s * 0.5, -s * 0.7), ind_c, 2.2, true)
		canvas.draw_line(c + Vector2(-s * 1.4, 0.0), c + Vector2(-s * 0.5, s * 0.7), ind_c, 2.2, true)
		canvas.draw_line(c + Vector2(s * 1.4, 0.0), c + Vector2(s * 0.5, -s * 0.7), ind_c, 2.2, true)
		canvas.draw_line(c + Vector2(s * 1.4, 0.0), c + Vector2(s * 0.5, s * 0.7), ind_c, 2.2, true)
	else:
		canvas.draw_line(c + Vector2(0.0, -s * 1.4), c + Vector2(-s * 0.7, -s * 0.5), ind_c, 2.2, true)
		canvas.draw_line(c + Vector2(0.0, -s * 1.4), c + Vector2(s * 0.7, -s * 0.5), ind_c, 2.2, true)
		canvas.draw_line(c + Vector2(0.0, s * 1.4), c + Vector2(-s * 0.7, s * 0.5), ind_c, 2.2, true)
		canvas.draw_line(c + Vector2(0.0, s * 1.4), c + Vector2(s * 0.7, s * 0.5), ind_c, 2.2, true)
	if is_selected:
		canvas.draw_rect(dr.grow(2.0), Color("#FFFFFF", 0.90), false, 2.6)


static func _draw_camila_hero_accents(canvas: CanvasItem, dr: Rect2, car_id: String, anim_t: float, is_selected: bool) -> void:
	## Draws Camila's signature emblem, destination roof accessory & forward exit badge cleanly ON TOP
	## of the real PixelLab car sprite (unmistakable even without relying on color alone!).
	var item: Dictionary = CosmeticCatalog.get_item(car_id)
	if item.is_empty():
		item = CosmeticCatalog.get_item("gcar_classic")
	var stripe_c: Color = item.get("stripe_color", Color("#FFF4E6")) as Color
	var acc_c: Color = item.get("accent_color", Color("#2E8B57")) as Color
	var accessory: String = str(item.get("roof_accessory", "convertible_bow"))
	var mid_y: float = dr.get_center().y
	var emblem_c: Vector2 = Vector2(dr.position.x + dr.size.x * 0.42, mid_y - 3.0)

	# Cozy cream-bordered medallion badge on roof + destination accessory
	canvas.draw_circle(emblem_c, 10.5, Color("#FFF7EA", 0.92))
	canvas.draw_arc(emblem_c, 10.5, 0.0, TAU, 20, Color("#C21C40"), 1.8, true)

	match accessory:
		"mini_surfboard":
			canvas.draw_rect(Rect2(emblem_c - Vector2(11.0, 3.5), Vector2(22.0, 7.0)), stripe_c, true)
			canvas.draw_line(emblem_c - Vector2(9.0, 0.0), emblem_c + Vector2(9.0, 0.0), acc_c, 2.0, true)
		"glow_lantern":
			var ga: float = 0.45 + 0.25 * sin(anim_t * 5.0)
			canvas.draw_circle(emblem_c, 8.0, Color(stripe_c.r, stripe_c.g, stripe_c.b, ga))
			canvas.draw_rect(Rect2(emblem_c - Vector2(3.5, 4.5), Vector2(7.0, 9.0)), stripe_c, true)
		"alpine_skis":
			canvas.draw_line(emblem_c - Vector2(10.0, 2.5), emblem_c + Vector2(10.0, 2.5), Color("#38A4E0"), 2.4, true)
			canvas.draw_line(emblem_c - Vector2(10.0, -2.5), emblem_c + Vector2(10.0, -2.5), Color("#78D2FA"), 2.4, true)
		"memory_luggage":
			canvas.draw_rect(Rect2(emblem_c - Vector2(7.5, 5.0), Vector2(15.0, 10.0)), Color("#8F5528"), true)
			canvas.draw_rect(Rect2(emblem_c - Vector2(7.5, 5.0), Vector2(15.0, 10.0)), Color("#FFD54A"), false, 1.8)
		_:
			# Signature Twin Cherries emblem
			canvas.draw_circle(emblem_c + Vector2(-3.5, 2.5), 3.6, Color("#D6183A"))
			canvas.draw_circle(emblem_c + Vector2(3.5, 2.5), 3.6, Color("#FF2D55"))
			canvas.draw_line(emblem_c + Vector2(-2.5, -0.5), emblem_c + Vector2(0.0, -5.5), Color("#2EB85C"), 1.8, true)
			canvas.draw_line(emblem_c + Vector2(2.5, -0.5), emblem_c + Vector2(0.0, -5.5), Color("#2EB85C"), 1.8, true)

	# Bright golden forward chevron badge on front hood (colorblind-safe hero cue!)
	var hx: float = dr.end.x - 16.0
	var tri: PackedVector2Array = PackedVector2Array([
		Vector2(hx - 4.0, mid_y - 5.5), Vector2(hx + 5.0, mid_y), Vector2(hx - 4.0, mid_y + 5.5)
	])
	canvas.draw_colored_polygon(tri, Color("#FFE76A"))
	if is_selected:
		canvas.draw_rect(dr.grow(2.5), Color("#FFFFFF"), false, 2.8)


func _draw_miniature_vehicle(dr: Rect2, v: GarageVehicle, body_col: Color, is_selected: bool) -> void:
	## Sculpted glossy 3D-miniature toy vehicle look (rounded multi-layer bevel + glass roof + specular shine)
	var dark: Color = body_col.darkened(0.34)
	var mid: Color = body_col
	var hi: Color = body_col.lightened(0.30)

	# Rounded body silhouette via layered bevel rectangles
	draw_rect(dr.grow(-1.0), dark, true)
	draw_rect(Rect2(dr.position + Vector2(2.0, 1.5), dr.size - Vector2(4.0, 5.0)), mid, true)
	# Glossy 3D roof dome
	var roof_pad_x: float = dr.size.x * (0.20 if v.is_horizontal else 0.14)
	var roof_pad_y: float = dr.size.y * (0.14 if v.is_horizontal else 0.20)
	var roof: Rect2 = Rect2(dr.position + Vector2(roof_pad_x, roof_pad_y), dr.size - Vector2(roof_pad_x * 2.0, roof_pad_y * 2.0))
	draw_rect(roof, hi, true)
	draw_rect(Rect2(roof.position + Vector2(3.0, 2.0), Vector2(roof.size.x - 6.0, 4.0)), Color(1.0, 1.0, 1.0, 0.42), true)

	_draw_vehicle_functional_details(dr, v, dark, is_selected)


func _draw_vehicle_functional_details(dr: Rect2, v: GarageVehicle, dark: Color, is_selected: bool) -> void:
	# Wheels tucked along longitudinal sides
	var w_col: Color = Color("#242024")
	if v.is_horizontal:
		for wx_u: float in [0.18, 0.72]:
			var wx: float = dr.position.x + dr.size.x * wx_u
			draw_rect(Rect2(wx, dr.position.y - 2.0, 10.0, 4.0), w_col, true)
			draw_rect(Rect2(wx, dr.end.y - 2.0, 10.0, 4.0), w_col, true)
		# Front & rear windshields
		draw_rect(Rect2(dr.end.x - 14.0, dr.position.y + 7.0, 7.0, dr.size.y - 14.0), Color("#D4F2FF", 0.86), true)
		draw_rect(Rect2(dr.position.x + 7.0, dr.position.y + 8.0, 6.0, dr.size.y - 16.0), Color("#B8DCEF", 0.72), true)
	else:
		for wy_u: float in [0.18, 0.72]:
			var wy: float = dr.position.y + dr.size.y * wy_u
			draw_rect(Rect2(dr.position.x - 2.0, wy, 4.0, 10.0), w_col, true)
			draw_rect(Rect2(dr.end.x - 2.0, wy, 4.0, 10.0), w_col, true)
		draw_rect(Rect2(dr.position.x + 7.0, dr.end.y - 14.0, dr.size.x - 14.0, 7.0), Color("#D4F2FF", 0.86), true)
		draw_rect(Rect2(dr.position.x + 8.0, dr.position.y + 7.0, dr.size.x - 16.0, 6.0), Color("#B8DCEF", 0.72), true)

	# Subtle bidirectional axis indicator (tiny sleek opposing chevrons in center)
	var c: Vector2 = dr.get_center()
	var ind_c: Color = Color(1.0, 1.0, 1.0, 0.88 if is_selected else 0.56)
	var s: float = minf(6.5, cell_size * 0.11)
	if v.is_horizontal:
		draw_line(c + Vector2(-s * 1.4, 0.0), c + Vector2(-s * 0.5, -s * 0.7), ind_c, 2.0, true)
		draw_line(c + Vector2(-s * 1.4, 0.0), c + Vector2(-s * 0.5, s * 0.7), ind_c, 2.0, true)
		draw_line(c + Vector2(s * 1.4, 0.0), c + Vector2(s * 0.5, -s * 0.7), ind_c, 2.0, true)
		draw_line(c + Vector2(s * 1.4, 0.0), c + Vector2(s * 0.5, s * 0.7), ind_c, 2.0, true)
	else:
		draw_line(c + Vector2(0.0, -s * 1.4), c + Vector2(-s * 0.7, -s * 0.5), ind_c, 2.0, true)
		draw_line(c + Vector2(0.0, -s * 1.4), c + Vector2(s * 0.7, -s * 0.5), ind_c, 2.0, true)
		draw_line(c + Vector2(0.0, s * 1.4), c + Vector2(-s * 0.7, s * 0.5), ind_c, 2.0, true)
		draw_line(c + Vector2(0.0, s * 1.4), c + Vector2(s * 0.7, s * 0.5), ind_c, 2.0, true)

	if is_selected:
		draw_rect(dr.grow(2.0), Color("#FFFFFF"), false, 2.6)
	else:
		draw_rect(dr, dark, false, 1.5)


static func draw_camila_hero_car(
	canvas: CanvasItem,
	dr: Rect2,
	car_id: String,
	anim_t: float,
	is_3d_look: bool = false,
	is_selected: bool = false
) -> void:
	## Reusable high-craft renderer for Camila's signature protagonist car across ALL 11 designs
	## of "El Garaje de Camila" (used in GarageBoardView, WardrobeOverlay, and Victory/Chapter modals!).
	## Always unmistakable even without relying on color alone (emblem, twin stripes, headlights, crown/accessory).
	var item: Dictionary = CosmeticCatalog.get_item(car_id)
	if item.is_empty():
		item = CosmeticCatalog.get_item("gcar_classic")

	var body_c: Color = item.get("body_color", Color("#E52B50")) as Color
	var stripe_c: Color = item.get("stripe_color", Color("#FFF4E6")) as Color
	var acc_c: Color = item.get("accent_color", Color("#2E8B57")) as Color
	var glow_c: Color = item.get("glow_color", Color("#FF6B8B")) as Color
	var pattern: String = str(item.get("pattern", "cherry_stripes"))
	var accessory: String = str(item.get("roof_accessory", "convertible_bow"))

	# Subtle pulsing warm aura around Camila's car
	var aura_a: float = 0.22 + 0.12 * sin(anim_t * 3.8)
	canvas.draw_rect(dr.grow(3.5), Color(glow_c.r, glow_c.g, glow_c.b, aura_a), true)

	# Wheels
	var w_col: Color = Color("#241920")
	for wx_u: float in [0.16, 0.72]:
		var wx: float = dr.position.x + dr.size.x * wx_u
		canvas.draw_rect(Rect2(wx, dr.position.y - 2.5, 11.0, 4.5), w_col, true)
		canvas.draw_rect(Rect2(wx, dr.end.y - 2.0, 11.0, 4.5), w_col, true)

	# Chassis body with crisp bevel
	var dark: Color = body_c.darkened(0.40)
	canvas.draw_rect(dr, dark, true)
	canvas.draw_rect(dr.grow(-2.5), body_c, true)
	canvas.draw_rect(Rect2(dr.position + Vector2(3.0, 3.0), Vector2(dr.size.x - 6.0, 5.5)), body_c.lightened(0.28), true)
	if is_3d_look:
		canvas.draw_rect(Rect2(dr.position + Vector2(5.0, 5.0), Vector2(dr.size.x - 10.0, 3.0)), Color(1.0, 1.0, 1.0, 0.35), true)

	# Unique per-design livery pattern (NOT plain recolors!)
	var mid_y: float = dr.get_center().y
	match pattern:
		"cherry_stripes", "royal_cherries":
			canvas.draw_rect(Rect2(dr.position.x + 4.0, mid_y - 5.0, dr.size.x - 8.0, 3.0), stripe_c, true)
			canvas.draw_rect(Rect2(dr.position.x + 4.0, mid_y + 2.0, dr.size.x - 8.0, 3.0), stripe_c, true)
		"wave_stripes":
			for k: int in range(5):
				var sx: float = dr.position.x + 8.0 + float(k) * (dr.size.x - 20.0) * 0.22
				canvas.draw_circle(Vector2(sx, mid_y + sin(float(k) * 1.4) * 5.0), 4.0, stripe_c)
		"firefly_trails":
			for k: int in range(4):
				var fx: float = dr.position.x + 12.0 + float(k) * (dr.size.x * 0.19)
				var fy: float = mid_y + sin(anim_t * 4.0 + float(k) * 1.5) * 6.0
				canvas.draw_circle(Vector2(fx, fy), 3.6, stripe_c)
		"sakura_petals":
			for pt: Vector2 in [Vector2(0.22, 0.30), Vector2(0.35, 0.68), Vector2(0.58, 0.28), Vector2(0.66, 0.72)]:
				canvas.draw_circle(dr.position + Vector2(dr.size.x * pt.x, dr.size.y * pt.y), 4.2, stripe_c)
		"candy_swirl":
			canvas.draw_rect(Rect2(dr.position.x + 4.0, dr.position.y + 4.0, dr.size.x - 8.0, dr.size.y * 0.28), stripe_c, true)
			for sp_i: int in range(5):
				var spx: float = dr.position.x + 10.0 + float(sp_i) * (dr.size.x - 22.0) * 0.24
				canvas.draw_rect(Rect2(spx, dr.position.y + 7.0, 5.0, 2.5), acc_c if (sp_i % 2 == 0) else Color("#FFD236"), true)
		"frost_chevron":
			var cx0: float = dr.position.x + dr.size.x * 0.25
			canvas.draw_line(Vector2(cx0, dr.position.y + 6.0), Vector2(cx0 + 12.0, mid_y), stripe_c, 3.0, true)
			canvas.draw_line(Vector2(cx0, dr.end.y - 6.0), Vector2(cx0 + 12.0, mid_y), stripe_c, 3.0, true)
		"sunflower_bands":
			canvas.draw_rect(Rect2(dr.position.x + 4.0, mid_y - 4.0, dr.size.x - 8.0, 8.0), stripe_c, true)
			canvas.draw_rect(Rect2(dr.position.x + 4.0, mid_y - 1.5, dr.size.x - 8.0, 3.0), acc_c, true)
		"oasis_mosaic":
			for k: int in range(4):
				var mx: float = dr.position.x + 12.0 + float(k) * 14.0
				var dm: PackedVector2Array = PackedVector2Array([
					Vector2(mx, mid_y - 5.0), Vector2(mx + 5.0, mid_y), Vector2(mx, mid_y + 5.0), Vector2(mx - 5.0, mid_y)
				])
				canvas.draw_colored_polygon(dm, stripe_c if (k % 2 == 0) else acc_c)
		"lantern_filigree":
			canvas.draw_rect(dr.grow(-5.0), stripe_c, false, 2.0)
		"cloud_wings":
			canvas.draw_circle(Vector2(dr.position.x + dr.size.x * 0.35, dr.position.y + 3.0), 6.0, stripe_c)
			canvas.draw_circle(Vector2(dr.position.x + dr.size.x * 0.35, dr.end.y - 3.0), 6.0, stripe_c)
			canvas.draw_rect(Rect2(dr.position.x + 6.0, mid_y - 3.0, dr.size.x - 16.0, 6.0), stripe_c, true)

	# Windshield + bright forward headlights pointing right toward exit!
	canvas.draw_rect(Rect2(dr.end.x - 16.0, dr.position.y + 6.0, 8.0, dr.size.y - 12.0), Color("#E0F8FF", 0.92), true)
	canvas.draw_circle(Vector2(dr.end.x - 3.0, dr.position.y + 8.0), 3.2, Color("#FFF7B2"))
	canvas.draw_circle(Vector2(dr.end.x - 3.0, dr.end.y - 8.0), 3.2, Color("#FFF7B2"))

	# Signature Roof Accessory + Non-Color-Dependent Camila Emblem (Cherries / Crown / Surfboard / etc.)
	var emblem_c: Vector2 = Vector2(dr.position.x + dr.size.x * 0.44, mid_y)
	match accessory:
		"mini_surfboard":
			canvas.draw_rect(Rect2(emblem_c - Vector2(14.0, 4.5), Vector2(28.0, 9.0)), stripe_c, true)
			canvas.draw_line(emblem_c - Vector2(12.0, 0.0), emblem_c + Vector2(12.0, 0.0), acc_c, 2.2, true)
		"glow_lantern":
			canvas.draw_circle(emblem_c, 7.0, Color(stripe_c.r, stripe_c.g, stripe_c.b, 0.42))
			canvas.draw_rect(Rect2(emblem_c - Vector2(4.0, 5.0), Vector2(8.0, 10.0)), stripe_c, true)
		"alpine_skis":
			canvas.draw_line(emblem_c - Vector2(14.0, 3.0), emblem_c + Vector2(14.0, 3.0), stripe_c, 2.8, true)
			canvas.draw_line(emblem_c - Vector2(14.0, -3.0), emblem_c + Vector2(14.0, -3.0), acc_c, 2.8, true)
		"memory_luggage":
			canvas.draw_rect(Rect2(emblem_c - Vector2(10.0, 6.0), Vector2(20.0, 12.0)), Color("#8F5528"), true)
			canvas.draw_rect(Rect2(emblem_c - Vector2(10.0, 6.0), Vector2(20.0, 12.0)), stripe_c, false, 1.8)
		_:
			# Signature Twin Cherries emblem (unmistakable Camila identity!)
			canvas.draw_circle(emblem_c + Vector2(-4.0, 3.0), 4.2, Color("#D6183A"))
			canvas.draw_circle(emblem_c + Vector2(4.0, 3.0), 4.2, Color("#FF2D55"))
			canvas.draw_circle(emblem_c + Vector2(-5.0, 1.5), 1.4, Color("#FFFFFF", 0.85))
			canvas.draw_circle(emblem_c + Vector2(3.0, 1.5), 1.4, Color("#FFFFFF", 0.85))
			canvas.draw_line(emblem_c + Vector2(-3.0, -0.5), emblem_c + Vector2(0.0, -6.5), Color("#2EB85C"), 2.0, true)
			canvas.draw_line(emblem_c + Vector2(3.0, -0.5), emblem_c + Vector2(0.0, -6.5), Color("#2EB85C"), 2.0, true)

	# Forward star chevron badge on hood (colorblind-friendly hero identifier!)
	var hood_x: float = dr.end.x - 24.0
	var tri: PackedVector2Array = PackedVector2Array([
		Vector2(hood_x - 3.0, mid_y - 5.0),
		Vector2(hood_x + 4.5, mid_y),
		Vector2(hood_x - 3.0, mid_y + 5.0),
	])
	canvas.draw_colored_polygon(tri, Color("#FFF7D6"))

	# Crisp outer rim
	canvas.draw_rect(dr.grow(1.5 if is_selected else 0.0), Color("#FFFFFF") if is_selected else Color("#FFE7A0", 0.85), false, 2.6 if is_selected else 1.8)


func _draw_hint_overlay_on(canvas: CanvasItem) -> void:
	if hint_system == null or session == null or session.board == null:
		return
	var hs: Dictionary = hint_system.get_hint_view_state()
	var st: int = int(hs.get("stage", 0))
	var mv: GarageMove = hs.get("move") as GarageMove
	if mv == null or st < GarageHintSystem.Stage.STAGE_1_VEHICLE:
		return
	var v: GarageVehicle = session.board.get_vehicle(mv.vehicle_id)
	if v == null:
		return

	var vr: Rect2 = _get_vehicle_draw_rect(v)
	var pulse: float = 0.5 + 0.5 * sin(_anim_time * 6.5)
	var gold: Color = Color(1.0, 0.86, 0.25, 0.72 + 0.26 * pulse)

	canvas.draw_rect(vr.grow(3.5 + pulse * 2.5), gold, false, 3.8)

	if st >= GarageHintSystem.Stage.STAGE_2_DIRECTION:
		var w_cells: float = float(v.length) if v.is_horizontal else 1.0
		var h_cells: float = 1.0 if v.is_horizontal else float(v.length)
		var pad: float = maxf(3.0, cell_size * 0.065)
		var ghost_r: Rect2 = Rect2(
			board_rect.position.x + float(mv.to_pos.x) * cell_size + pad,
			board_rect.position.y + float(mv.to_pos.y) * cell_size + pad,
			w_cells * cell_size - pad * 2.0,
			h_cells * cell_size - pad * 2.0
		)
		canvas.draw_rect(ghost_r, Color(1.0, 0.90, 0.35, 0.22 + 0.12 * pulse), true)
		canvas.draw_rect(ghost_r, Color(1.0, 0.88, 0.28, 0.92), false, 2.8)

		var p0: Vector2 = vr.get_center()
		var p1: Vector2 = ghost_r.get_center()
		canvas.draw_line(p0, p1, Color("#FFF7C2"), 5.5, true)
		canvas.draw_line(p0, p1, Color("#FFB820"), 3.2, true)
		var dir_v: Vector2 = (p1 - p0).normalized()
		if dir_v.length_squared() > 0.1:
			var perp: Vector2 = Vector2(-dir_v.y, dir_v.x)
			var tip: Vector2 = p1 + dir_v * 4.0
			var head: PackedVector2Array = PackedVector2Array([
				tip,
				tip - dir_v * 14.0 + perp * 9.0,
				tip - dir_v * 14.0 - perp * 9.0,
			])
			canvas.draw_colored_polygon(head, Color("#FFF7C2"))


func _draw_ambient_particles_on(canvas: CanvasItem) -> void:
	var dot_c: Color = Color(1.0, 0.95, 0.72, 0.36)
	match _biome_key:
		"forest", "lanterns":
			dot_c = Color(1.0, 0.92, 0.42, 0.50)
		"sakura", "candy":
			dot_c = Color(1.0, 0.78, 0.88, 0.48)
		"alps", "clouds":
			dot_c = Color(1.0, 1.0, 1.0, 0.52)
		"beach", "oasis":
			dot_c = Color(1.0, 0.96, 0.76, 0.34)
	for d: Dictionary in _ambient_dots:
		var u: float = fmod(float(d["u"]) + _anim_time * float(d["spd"]) * 0.22, 1.0)
		var v: float = fmod(float(d["v"]) + sin(_anim_time * 1.1 + float(d["phase"])) * 0.025 + 1.0, 1.0)
		var pos: Vector2 = Vector2(u * size.x, v * size.y)
		if board_rect.grow(-8.0).has_point(pos):
			continue
		var a: float = dot_c.a * (0.55 + 0.45 * sin(_anim_time * 2.5 + float(d["phase"])))
		canvas.draw_circle(pos, float(d["r"]), Color(dot_c.r, dot_c.g, dot_c.b, a))


func _draw_confetti_on(canvas: CanvasItem) -> void:
	for cp: Dictionary in _confetti:
		var a: float = clampf(1.0 - (float(cp["age"]) / maxf(0.01, float(cp["life"]))), 0.0, 1.0)
		var col: Color = cp["col"] as Color
		col.a = a
		var sz: float = float(cp["sz"])
		var p: Vector2 = cp["pos"] as Vector2
		canvas.draw_rect(Rect2(p - Vector2(sz * 0.5, sz * 0.5), Vector2(sz, sz * 0.72)), col, true)
