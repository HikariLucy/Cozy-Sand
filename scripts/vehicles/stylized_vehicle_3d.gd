class_name StylizedVehicle3D
extends Node3D

## Cozy Sand M5 — Collectible Miniature 3D Toy Vehicles (Compact Car, Retro Minibus, Long Tour Bus).
## Strictly preserves exact VehicleSpec logical collision footprints while upgrading craft:
## - Chamfered rounded miniature bodies, fender wheel arches, distinct cabin profiles per class.
## - Cream two-tone beltlines, glossy tinted windows with pillar frames, headlights, taillights, mirrors, roof rails.
## - Soft elliptical contact shadows & cached multi-surface ArrayMeshes for crisp 60 FPS mobile rendering.
## - Single-source-of-truth SandColorPalette materials ensuring unmistakable color match with sand.
## - Smoothly interpolated 3D rising sand cargo mound inside roof tray + celebratory full pop.

var spec: VehicleSpec = null
var _visual_root: Node3D = null
var _arrow_root: Node3D = null
var _sand_cargo_root: Node3D = null
var _sand_mound: MeshInstance3D = null
var _sand_mound_base_y: float = 0.0
var _sand_mound_max_h: float = 0.42
var _sand_mound_scale_xz: Vector2 = Vector2(0.8, 1.2)
var _last_fill_ratio: float = -1.0
var _display_fill_ratio: float = 0.0
var _fill_pulse: float = 0.0

var _bump_time: float = 0.0
var _bump_duration: float = 0.26
var _pop_time: float = 0.0
var _launch_kick_time: float = 0.0
var _dock_settle_time: float = 0.0
var _is_moving: bool = false
var _visual_yaw: float = 0.0
var _yaw_initialized: bool = false
var _prev_speed: float = 0.0
var _body_pitch: float = 0.0
var _body_roll: float = 0.0
var cosmetic_skin_id: String = "veh_classic"


func setup(p_spec: VehicleSpec, p_skin_id: String = "veh_classic") -> void:
	spec = p_spec
	cosmetic_skin_id = p_skin_id if CosmeticCatalog.has_item(p_skin_id) else "veh_classic"
	name = "Vehicle_%s" % spec.id
	_last_fill_ratio = -1.0
	_display_fill_ratio = spec.get_fill_ratio()
	_fill_pulse = 0.0
	_yaw_initialized = false
	_prev_speed = 0.0
	_body_pitch = 0.0
	_body_roll = 0.0
	_launch_kick_time = 0.0
	_dock_settle_time = 0.0
	_rebuild_mesh()
	sync_transform()
	update_fill_visual(spec.get_fill_ratio())


func sync_transform(delta: float = 0.0) -> void:
	if spec == null:
		return
	position = Vector3(spec.position.x, 0.0, spec.position.y)
	var target_yaw: float = atan2(spec.direction.x, spec.direction.y)
	if not _yaw_initialized or delta <= 0.0 or spec.state == VehicleSpec.VehicleState.PARKED:
		_visual_yaw = target_yaw
		_yaw_initialized = true
	else:
		var yaw_diff: float = wrapf(target_yaw - _visual_yaw, -PI, PI)
		_visual_yaw = lerp_angle(_visual_yaw, target_yaw, clampf(delta * 34.0, 0.0, 1.0))
		var target_roll: float = clampf(yaw_diff * 0.22, -0.11, 0.11)
		_body_roll = lerpf(_body_roll, target_roll, clampf(delta * 16.0, 0.0, 1.0))
		var accel: float = (spec.current_speed - _prev_speed) / maxf(0.008, delta)
		_prev_speed = spec.current_speed
		var target_pitch: float = clampf(-accel * 0.0009, -0.075, 0.085)
		_body_pitch = lerpf(_body_pitch, target_pitch, clampf(delta * 16.0, 0.0, 1.0))
		if _visual_root != null:
			_visual_root.rotation = Vector3(_body_pitch, 0.0, _body_roll)

	rotation.y = _visual_yaw
	visible = not spec.exited
	if _arrow_root != null:
		_arrow_root.visible = (spec.state == VehicleSpec.VehicleState.PARKED or spec.state == VehicleSpec.VehicleState.EXITING_LOT)
	var target_fill: float = spec.get_fill_ratio()
	if delta > 0.0:
		if target_fill > _display_fill_ratio + 0.001:
			_fill_pulse = minf(1.0, _fill_pulse + delta * 9.0)
		else:
			_fill_pulse = maxf(0.0, _fill_pulse - delta * 6.0)
		_display_fill_ratio = lerpf(_display_fill_ratio, target_fill, clampf(delta * 10.5, 0.0, 1.0))
	else:
		_display_fill_ratio = target_fill
		_fill_pulse = 0.0
	update_fill_visual(_display_fill_ratio)


func update_fill_visual(ratio: float) -> void:
	var r: float = clampf(ratio, 0.0, 1.0)
	if absf(r - _last_fill_ratio) < 0.002 and _fill_pulse <= 0.01:
		return
	_last_fill_ratio = r
	if _sand_cargo_root == null or _sand_mound == null:
		return
	var show_cargo: bool = r > 0.005 or (spec != null and (spec.state == VehicleSpec.VehicleState.IN_STATION or spec.state == VehicleSpec.VehicleState.DEPARTING_STATION))
	_sand_cargo_root.visible = show_cargo
	if not show_cargo:
		return
	var pulse_bump: float = 1.0 + sin(float(Time.get_ticks_msec()) * 0.022) * 0.055 * _fill_pulse
	var scale_y: float = lerpf(0.08, 1.08, r) * pulse_bump
	_sand_mound.scale = Vector3(_sand_mound_scale_xz.x * (1.0 + 0.03 * _fill_pulse), scale_y, _sand_mound_scale_xz.y * (1.0 + 0.03 * _fill_pulse))
	_sand_mound.position.y = _sand_mound_base_y + (_sand_mound_max_h * 0.42 * scale_y)


func trigger_blocked_feedback() -> void:
	_bump_time = _bump_duration


func trigger_pop_feedback() -> void:
	_pop_time = 0.24


func trigger_launch_kick() -> void:
	_launch_kick_time = 0.18


func trigger_dock_settle() -> void:
	_dock_settle_time = 0.22


func start_moving() -> void:
	_is_moving = true


func is_moving() -> bool:
	return _is_moving


func _process(delta: float) -> void:
	if _bump_time > 0.0 and _visual_root != null:
		_bump_time = maxf(0.0, _bump_time - delta)
		var progress: float = 1.0 - (_bump_time / _bump_duration)
		var nudge: float = sin(progress * PI) * 0.22
		var wobble: float = sin(progress * PI * 4.0) * 0.05 * (1.0 - progress)
		_visual_root.position = Vector3(wobble, 0.0, nudge)
		if _bump_time <= 0.0:
			_visual_root.position = Vector3.ZERO

	if _pop_time > 0.0 and _visual_root != null:
		_pop_time = maxf(0.0, _pop_time - delta)
		var p: float = 1.0 - (_pop_time / 0.24)
		var bounce: float = 1.0 + sin(p * PI) * 0.11
		_visual_root.scale = Vector3(bounce, 1.0 / sqrt(bounce), bounce)
		if _pop_time <= 0.0:
			_visual_root.scale = Vector3.ONE
	elif _launch_kick_time > 0.0 and _visual_root != null:
		_launch_kick_time = maxf(0.0, _launch_kick_time - delta)
		var k: float = 1.0 - (_launch_kick_time / 0.22)
		if k < 0.26:
			# Initial micro-compression anticipation right on tap
			var sq: float = sin((k / 0.26) * PI) * 0.12
			_visual_root.scale = Vector3(1.0 + sq * 0.75, 1.0 - sq * 0.90, 1.0 - sq * 0.65)
		else:
			# Elastic energetic forward dash stretch
			var st_u: float = (k - 0.26) / 0.74
			var stretch: float = sin(st_u * PI) * 0.16
			_visual_root.scale = Vector3(1.0 - stretch * 0.45, 1.0 - stretch * 0.30, 1.0 + stretch)
		if _launch_kick_time <= 0.0:
			_visual_root.scale = Vector3.ONE
	elif _dock_settle_time > 0.0 and _visual_root != null:
		_dock_settle_time = maxf(0.0, _dock_settle_time - delta)
		var d: float = 1.0 - (_dock_settle_time / 0.22)
		var squash: float = sin(d * PI * 2.0) * (1.0 - d) * 0.09
		_visual_root.scale = Vector3(1.0 + squash, 1.0 - squash * 1.15, 1.0 + squash * 0.5)
		if _dock_settle_time <= 0.0:
			_visual_root.scale = Vector3.ONE


static var _contact_shadow_mat: StandardMaterial3D = null
static var _body_mesh_cache: Dictionary = {}
static var _arrow_mesh_cache: Dictionary = {}
static var _shadow_mesh_cache: Dictionary = {}
static var _tray_mesh_cache: Dictionary = {}
static var _shared_dome_mesh: SphereMesh = null


static func _get_contact_shadow_mat() -> StandardMaterial3D:
	if _contact_shadow_mat == null:
		_contact_shadow_mat = StandardMaterial3D.new()
		_contact_shadow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_contact_shadow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_contact_shadow_mat.albedo_color = Color(0.11, 0.08, 0.05, 0.26)
	return _contact_shadow_mat


static func _append_part(groups: Dictionary, mat: StandardMaterial3D, mesh: Mesh, xform: Transform3D) -> void:
	if not groups.has(mat):
		groups[mat] = []
	(groups[mat] as Array).append({"mesh": mesh, "xform": xform})


static func _commit_groups_to_array_mesh(groups: Dictionary) -> ArrayMesh:
	var out: ArrayMesh = ArrayMesh.new()
	for mat_key: Variant in groups.keys():
		var mat: StandardMaterial3D = mat_key as StandardMaterial3D
		var parts: Array = groups[mat_key]
		var st: SurfaceTool = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_material(mat)
		for item: Variant in parts:
			var d: Dictionary = item as Dictionary
			st.append_from(d["mesh"] as Mesh, 0, d["xform"] as Transform3D)
		st.commit(out)
	return out


static func _append_box_part(groups: Dictionary, mat: StandardMaterial3D, size: Vector3, pos: Vector3, rot_deg: Vector3 = Vector3.ZERO) -> void:
	var bm: BoxMesh = BoxMesh.new()
	bm.size = size
	var basis: Basis = Basis.IDENTITY if rot_deg == Vector3.ZERO else Basis.from_euler(Vector3(deg_to_rad(rot_deg.x), deg_to_rad(rot_deg.y), deg_to_rad(rot_deg.z)))
	_append_part(groups, mat, bm, Transform3D(basis, pos))


static func _append_cyl_part(groups: Dictionary, mat: StandardMaterial3D, r_top: float, r_bot: float, h: float, segs: int, pos: Vector3, rot_deg: Vector3 = Vector3.ZERO) -> void:
	var cm: CylinderMesh = CylinderMesh.new()
	cm.top_radius = r_top
	cm.bottom_radius = r_bot
	cm.height = h
	cm.radial_segments = segs
	var basis: Basis = Basis.IDENTITY if rot_deg == Vector3.ZERO else Basis.from_euler(Vector3(deg_to_rad(rot_deg.x), deg_to_rad(rot_deg.y), deg_to_rad(rot_deg.z)))
	_append_part(groups, mat, cm, Transform3D(basis, pos))


static func _get_or_build_body_mesh(v_type: VehicleSpec.VehicleType, color_id: int, dims: Vector3) -> ArrayMesh:
	var key: String = "m5_%d_%d" % [int(v_type), color_id]
	if _body_mesh_cache.has(key):
		return _body_mesh_cache[key] as ArrayMesh

	var w: float = dims.x
	var h: float = dims.y
	var l: float = dims.z

	var body_mat: StandardMaterial3D = SandColorPalette.get_cached_vehicle_material(color_id, "body")
	var roof_mat: StandardMaterial3D = SandColorPalette.get_cached_vehicle_material(color_id, "roof")
	var trim_mat: StandardMaterial3D = SandColorPalette.get_cached_shared_material("trim")
	var bumper_mat: StandardMaterial3D = SandColorPalette.get_cached_shared_material("bumper")
	var glass_mat: StandardMaterial3D = SandColorPalette.get_cached_shared_material("glass")
	var wheel_mat: StandardMaterial3D = SandColorPalette.get_cached_shared_material("wheel")
	var hub_mat: StandardMaterial3D = SandColorPalette.get_cached_shared_material("hub")
	var headlight_mat: StandardMaterial3D = SandColorPalette.get_cached_shared_material("headlight")
	var taillight_mat: StandardMaterial3D = SandColorPalette.get_cached_shared_material("taillight")

	var wheel_r: float = 0.20
	var chassis_h: float = h * 0.46
	var chassis_y: float = wheel_r + chassis_h * 0.5 - 0.02

	var groups: Dictionary = {}

	# 1. Sculpted rounded toy lower chassis (chamfered layered profile for soft miniature silhouette!)
	_append_box_part(groups, body_mat, Vector3(w * 0.98, chassis_h * 0.86, l * 0.92), Vector3(0.0, chassis_y, 0.0))
	_append_box_part(groups, body_mat, Vector3(w * 0.88, chassis_h * 0.98, l * 0.98), Vector3(0.0, chassis_y + 0.01, 0.0))
	# Rounded front & rear nose bolsters
	_append_cyl_part(groups, body_mat, w * 0.14, w * 0.14, chassis_h * 0.82, 10, Vector3(-w * 0.35, chassis_y, l * 0.42))
	_append_cyl_part(groups, body_mat, w * 0.14, w * 0.14, chassis_h * 0.82, 10, Vector3(w * 0.35, chassis_y, l * 0.42))
	_append_cyl_part(groups, body_mat, w * 0.14, w * 0.14, chassis_h * 0.82, 10, Vector3(-w * 0.35, chassis_y, -l * 0.42))
	_append_cyl_part(groups, body_mat, w * 0.14, w * 0.14, chassis_h * 0.82, 10, Vector3(w * 0.35, chassis_y, -l * 0.42))

	# Cozy cream two-tone beltline stripe & lower rocker trim
	_append_box_part(groups, trim_mat, Vector3(w * 1.005, 0.068, l * 0.88), Vector3(0.0, chassis_y + chassis_h * 0.20, 0.0))
	# Sculpted rounded front & rear bumpers with soft chrome-cream finish
	_append_box_part(groups, bumper_mat, Vector3(w * 0.92, 0.125, 0.13), Vector3(0.0, wheel_r + 0.06, l * 0.495))
	_append_box_part(groups, bumper_mat, Vector3(w * 0.92, 0.125, 0.13), Vector3(0.0, wheel_r + 0.06, -l * 0.495))

	# 2. Class-differentiated upper cabin & miniature details
	var cabin_w: float = w * 0.84
	var cabin_h: float = h * 0.45
	var cabin_l: float = l * 0.56
	var cabin_z: float = -l * 0.06
	var window_count: int = 1
	var axle_positions: Array[float] = [-l * 0.31, l * 0.31]

	if v_type == VehicleSpec.VehicleType.SMALL_CAR:
		# Cute rounded compact hatchback with sloped hood scoop & rear badge
		_append_box_part(groups, body_mat, Vector3(w * 0.78, 0.07, l * 0.22), Vector3(0.0, chassis_y + chassis_h * 0.50, l * 0.27), Vector3(8.0, 0.0, 0.0))
		# Cute front smile grille
		_append_box_part(groups, glass_mat, Vector3(w * 0.34, 0.075, 0.05), Vector3(0.0, wheel_r + 0.18, l * 0.50))
	elif v_type == VehicleSpec.VehicleType.MINIBUS:
		# Retro camper minibus with panoramic cabin & front sun visor
		cabin_l = l * 0.80
		cabin_z = -l * 0.01
		cabin_w = w * 0.88
		window_count = 2
		_append_box_part(groups, trim_mat, Vector3(cabin_w * 0.94, 0.05, 0.14), Vector3(0.0, chassis_y + chassis_h * 0.5 + cabin_h - 0.02, cabin_z + cabin_l * 0.52), Vector3(14.0, 0.0, 0.0))
		_append_box_part(groups, trim_mat, Vector3(w * 0.44, 0.08, 0.05), Vector3(0.0, wheel_r + 0.20, l * 0.50))
	elif v_type == VehicleSpec.VehicleType.LONG_BUS:
		# Sleek cozy tour coach with 3 axles, 4 panoramic windows & front destination brow
		cabin_l = l * 0.91
		cabin_z = 0.0
		cabin_w = w * 0.90
		window_count = 4
		axle_positions = [-l * 0.35, -l * 0.08, l * 0.33]
		_append_box_part(groups, trim_mat, Vector3(cabin_w * 0.94, 0.055, 0.16), Vector3(0.0, chassis_y + chassis_h * 0.5 + cabin_h - 0.02, cabin_z + cabin_l * 0.51), Vector3(12.0, 0.0, 0.0))
		_append_box_part(groups, trim_mat, Vector3(w * 0.52, 0.09, 0.05), Vector3(0.0, wheel_r + 0.22, l * 0.50))

	var cabin_y: float = chassis_y + chassis_h * 0.5 + cabin_h * 0.5 - 0.04
	# Main cabin + beveled cream roof crown + subtle roof rack rails framing top
	_append_box_part(groups, roof_mat, Vector3(cabin_w, cabin_h, cabin_l), Vector3(0.0, cabin_y, cabin_z))
	_append_box_part(groups, roof_mat, Vector3(cabin_w * 0.88, 0.075, cabin_l * 0.92), Vector3(0.0, cabin_y + cabin_h * 0.5 + 0.025, cabin_z))
	# Cute cream roof rails on left & right edges (emphasizes toy-miniature craft without cluttering arrow!)
	var rail_y: float = cabin_y + cabin_h * 0.5 + 0.068
	_append_box_part(groups, trim_mat, Vector3(0.045, 0.045, cabin_l * 0.78), Vector3(-cabin_w * 0.42, rail_y, cabin_z))
	_append_box_part(groups, trim_mat, Vector3(0.045, 0.045, cabin_l * 0.78), Vector3(cabin_w * 0.42, rail_y, cabin_z))

	# Front & rear recessed glossy windshields
	_append_box_part(groups, glass_mat, Vector3(cabin_w * 0.82, cabin_h * 0.64, 0.05), Vector3(0.0, cabin_y + 0.02, cabin_z + cabin_l * 0.5 + 0.008))
	_append_box_part(groups, glass_mat, Vector3(cabin_w * 0.76, cabin_h * 0.54, 0.05), Vector3(0.0, cabin_y + 0.02, cabin_z - cabin_l * 0.5 - 0.008))

	# Rounded side mirrors
	var mirror_z: float = cabin_z + cabin_l * 0.42
	_append_box_part(groups, body_mat, Vector3(0.11, 0.08, 0.08), Vector3(-cabin_w * 0.5 - 0.05, cabin_y - 0.04, mirror_z))
	_append_box_part(groups, body_mat, Vector3(0.11, 0.08, 0.08), Vector3(cabin_w * 0.5 + 0.05, cabin_y - 0.04, mirror_z))

	# Panoramic side windows with clean body pillars
	var bay_span: float = cabin_l * 0.82
	var win_len: float = (bay_span / float(window_count)) * 0.74
	for i: int in range(window_count):
		var frac: float = (float(i) + 0.5) / float(window_count) - 0.5
		var wz: float = cabin_z + frac * bay_span
		_append_box_part(groups, glass_mat, Vector3(cabin_w + 0.028, cabin_h * 0.56, win_len), Vector3(0.0, cabin_y + 0.03, wz))

	# Round cozy headlights (+Z) & sculpted ruby taillights (-Z)
	var hl_z: float = l * 0.495
	_append_cyl_part(groups, headlight_mat, 0.105, 0.105, 0.06, 10, Vector3(-w * 0.30, chassis_y + 0.03, hl_z), Vector3(90.0, 0.0, 0.0))
	_append_cyl_part(groups, headlight_mat, 0.105, 0.105, 0.06, 10, Vector3(w * 0.30, chassis_y + 0.03, hl_z), Vector3(90.0, 0.0, 0.0))
	_append_box_part(groups, taillight_mat, Vector3(0.19, 0.11, 0.05), Vector3(-w * 0.30, chassis_y + 0.03, -hl_z))
	_append_box_part(groups, taillight_mat, Vector3(0.19, 0.11, 0.05), Vector3(w * 0.30, chassis_y + 0.03, -hl_z))

	# Chunky rounded toy tires + cream hubcaps + wheel-arch fenders
	var wheel_x: float = w * 0.47
	for side: float in [-1.0, 1.0]:
		for ax_z: float in axle_positions:
			var wp: Vector3 = Vector3(side * wheel_x, wheel_r, ax_z)
			_append_cyl_part(groups, wheel_mat, wheel_r, wheel_r, 0.17, 14, wp, Vector3(0.0, 0.0, 90.0))
			_append_cyl_part(groups, hub_mat, wheel_r * 0.56, wheel_r * 0.56, 0.19, 12, wp, Vector3(0.0, 0.0, 90.0))
			# Subtle body fender arch over wheel
			_append_box_part(groups, body_mat, Vector3(0.10, 0.12, wheel_r * 2.15), Vector3(side * (w * 0.48), wheel_r + 0.16, ax_z))

	var built: ArrayMesh = _commit_groups_to_array_mesh(groups)
	_body_mesh_cache[key] = built
	return built


static func _get_or_build_arrow_mesh(v_type: VehicleSpec.VehicleType, dims: Vector3) -> ArrayMesh:
	var key: int = 100 + int(v_type)
	if _arrow_mesh_cache.has(key):
		return _arrow_mesh_cache[key] as ArrayMesh

	var h: float = dims.y
	var l: float = dims.z
	var wheel_r: float = 0.20
	var chassis_h: float = h * 0.46
	var chassis_y: float = wheel_r + chassis_h * 0.5 - 0.02
	var cabin_h: float = h * 0.45
	var cabin_l: float = l * 0.56
	var cabin_z: float = -l * 0.06
	if v_type == VehicleSpec.VehicleType.MINIBUS:
		cabin_l = l * 0.80
		cabin_z = -l * 0.01
	elif v_type == VehicleSpec.VehicleType.LONG_BUS:
		cabin_l = l * 0.91
		cabin_z = 0.0
	var cabin_y: float = chassis_y + chassis_h * 0.5 + cabin_h * 0.5 - 0.04
	var roof_top_y: float = cabin_y + cabin_h * 0.5 + 0.072

	var arrow_mat: StandardMaterial3D = SandColorPalette.get_cached_shared_material("arrow")
	var arrow_outline_mat: StandardMaterial3D = SandColorPalette.get_cached_shared_material("arrow_outline")
	var shaft_len: float = minf(cabin_l * 0.44, 0.94)
	var head_len: float = 0.38
	var arrow_center_z: float = cabin_z

	var groups: Dictionary = {}
	# Crisp dark embossed bevel base + bright ivory top directional arrow
	_append_box_part(groups, arrow_outline_mat, Vector3(0.34, 0.028, shaft_len + 0.10), Vector3(0.0, roof_top_y, arrow_center_z - head_len * 0.35))
	_append_box_part(groups, arrow_mat, Vector3(0.23, 0.042, shaft_len), Vector3(0.0, roof_top_y + 0.014, arrow_center_z - head_len * 0.35))

	var head_basis: Basis = Basis.from_euler(Vector3(deg_to_rad(90.0), 0.0, 0.0))
	var p_out: PrismMesh = PrismMesh.new()
	p_out.size = Vector3(0.68, head_len + 0.10, 0.028)
	_append_part(groups, arrow_outline_mat, p_out, Transform3D(head_basis, Vector3(0.0, roof_top_y, arrow_center_z + shaft_len * 0.46)))
	var p_in: PrismMesh = PrismMesh.new()
	p_in.size = Vector3(0.54, head_len, 0.046)
	_append_part(groups, arrow_mat, p_in, Transform3D(head_basis, Vector3(0.0, roof_top_y + 0.016, arrow_center_z + shaft_len * 0.46)))

	var built: ArrayMesh = _commit_groups_to_array_mesh(groups)
	_arrow_mesh_cache[key] = built
	return built


func _rebuild_mesh() -> void:
	if _visual_root != null:
		_visual_root.queue_free()
	_visual_root = Node3D.new()
	add_child(_visual_root)

	var dims: Vector3 = spec.get_dimensions()
	var w: float = dims.x
	var h: float = dims.y
	var l: float = dims.z
	var type_key: int = int(spec.vehicle_type)

	# 1) Soft rounded elliptical contact shadow beneath miniature chassis
	if not _shadow_mesh_cache.has(type_key):
		var sm: CylinderMesh = CylinderMesh.new()
		sm.top_radius = 0.56
		sm.bottom_radius = 0.56
		sm.height = 0.010
		sm.radial_segments = 16
		_shadow_mesh_cache[type_key] = sm
	var shadow_mi: MeshInstance3D = MeshInstance3D.new()
	shadow_mi.mesh = _shadow_mesh_cache[type_key] as CylinderMesh
	shadow_mi.material_override = _get_contact_shadow_mat()
	shadow_mi.position = Vector3(0.0, 0.014, 0.0)
	shadow_mi.scale = Vector3(w * 1.06, 1.0, l * 0.98)
	shadow_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_visual_root.add_child(shadow_mi)

	# 2) Single cached multi-surface ArrayMesh for entire miniature vehicle body
	var body_mi: MeshInstance3D = MeshInstance3D.new()
	body_mi.mesh = _get_or_build_body_mesh(spec.vehicle_type, spec.color_id, dims)
	body_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_visual_root.add_child(body_mi)
	_attach_cosmetic_3d_accent(dims)

	# 3) Cached roof directional arrow (hidden cleanly when parked in collection station)
	_arrow_root = Node3D.new()
	_visual_root.add_child(_arrow_root)
	var arrow_mi: MeshInstance3D = MeshInstance3D.new()
	arrow_mi.mesh = _get_or_build_arrow_mesh(spec.vehicle_type, dims)
	arrow_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_arrow_root.add_child(arrow_mi)

	# 4) Integrated 3D sand cargo tray & rising textured dome on roof
	var wheel_r: float = 0.20
	var chassis_h: float = h * 0.46
	var chassis_y: float = wheel_r + chassis_h * 0.5 - 0.02
	var cabin_w: float = w * 0.84
	var cabin_h: float = h * 0.45
	var cabin_l: float = l * 0.56
	var cabin_z: float = -l * 0.06
	if spec.vehicle_type == VehicleSpec.VehicleType.MINIBUS:
		cabin_l = l * 0.80
		cabin_z = -l * 0.01
		cabin_w = w * 0.88
	elif spec.vehicle_type == VehicleSpec.VehicleType.LONG_BUS:
		cabin_l = l * 0.91
		cabin_z = 0.0
		cabin_w = w * 0.90
	var cabin_y: float = chassis_y + chassis_h * 0.5 + cabin_h * 0.5 - 0.04
	var roof_top_y: float = cabin_y + cabin_h * 0.5 + 0.072

	_sand_cargo_root = Node3D.new()
	_sand_cargo_root.visible = false
	_visual_root.add_child(_sand_cargo_root)

	var tray_w: float = cabin_w * 0.78
	var tray_l: float = cabin_l * 0.76
	if not _tray_mesh_cache.has(type_key):
		var tm: BoxMesh = BoxMesh.new()
		tm.size = Vector3(tray_w, 0.055, tray_l)
		_tray_mesh_cache[type_key] = tm
	var tray_mi: MeshInstance3D = MeshInstance3D.new()
	tray_mi.mesh = _tray_mesh_cache[type_key] as BoxMesh
	tray_mi.material_override = SandColorPalette.get_cached_shared_material("tray")
	tray_mi.position = Vector3(0.0, roof_top_y, cabin_z)
	tray_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sand_cargo_root.add_child(tray_mi)

	if _shared_dome_mesh == null:
		_shared_dome_mesh = SphereMesh.new()
		_shared_dome_mesh.radius = 0.5
		_shared_dome_mesh.height = 0.76
		_shared_dome_mesh.radial_segments = 16
		_shared_dome_mesh.rings = 10

	_sand_mound_base_y = roof_top_y + 0.022
	_sand_mound_max_h = 0.46
	_sand_mound = MeshInstance3D.new()
	_sand_mound.mesh = _shared_dome_mesh
	_sand_mound.material_override = SandColorPalette.get_cached_vehicle_material(spec.color_id, "cargo")
	_sand_mound.position = Vector3(0.0, _sand_mound_base_y, cabin_z)
	_sand_mound_scale_xz = Vector2(tray_w * 0.94, tray_l * 0.94)
	_sand_mound.scale = Vector3(_sand_mound_scale_xz.x, 0.08, _sand_mound_scale_xz.y)
	_sand_mound.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sand_cargo_root.add_child(_sand_mound)


static var _cosmetic_mat_cache: Dictionary = {}


static func _get_cosmetic_mat(col: Color) -> StandardMaterial3D:
	var k: String = col.to_html(false)
	if _cosmetic_mat_cache.has(k):
		return _cosmetic_mat_cache[k] as StandardMaterial3D
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.38
	_cosmetic_mat_cache[k] = m
	return m


func _attach_cosmetic_3d_accent(dims: Vector3) -> void:
	## Lightweight 3D miniature equivalent for M8 vehicle cosmetics (ZERO OBB or functional-color changes!).
	if cosmetic_skin_id == "" or cosmetic_skin_id == "veh_classic":
		return
	var meta: Dictionary = CosmeticCatalog.get_item(cosmetic_skin_id)
	if meta.is_empty():
		return
	var ac: Color = meta.get("accent_color", Color.WHITE)
	var sc: Color = meta.get("secondary_color", Color("#FFD54A"))
	var pat: String = str(meta.get("pattern", "classic"))
	var w: float = dims.x
	var h: float = dims.y
	var l: float = dims.z
	var roof_y: float = 0.20 + h * 0.46 + h * 0.45 + 0.02
	var mat_a: StandardMaterial3D = _get_cosmetic_mat(ac)
	var mat_b: StandardMaterial3D = _get_cosmetic_mat(sc)

	if pat == "traveler":
		# Cute miniature leather suitcase strapped on rear bumper rack
		var bm: BoxMesh = BoxMesh.new()
		bm.size = Vector3(w * 0.48, 0.20, 0.28)
		var mi: MeshInstance3D = MeshInstance3D.new()
		mi.mesh = bm
		mi.material_override = mat_a
		mi.position = Vector3(0.0, roof_y + 0.06, -l * 0.36)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_visual_root.add_child(mi)
	elif pat == "camila_edition":
		# Pair of ruby cherries on rear roof edge + subtle golden rails
		var sp: SphereMesh = SphereMesh.new()
		sp.radius = 0.11
		sp.height = 0.22
		for sx: float in [-0.12, 0.12]:
			var ci: MeshInstance3D = MeshInstance3D.new()
			ci.mesh = sp
			ci.material_override = mat_a
			ci.position = Vector3(sx, roof_y + 0.08, -l * 0.35)
			ci.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_visual_root.add_child(ci)
		var rm: BoxMesh = BoxMesh.new()
		rm.size = Vector3(0.055, 0.055, l * 0.65)
		for rx: float in [-w * 0.40, w * 0.40]:
			var ri: MeshInstance3D = MeshInstance3D.new()
			ri.mesh = rm
			ri.material_override = _get_cosmetic_mat(Color("#FFD54A"))
			ri.position = Vector3(rx, roof_y + 0.04, 0.0)
			ri.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_visual_root.add_child(ri)
	else:
		# Clean side accent roof rails + rear emblem gem in the cosmetic's palette!
		var rm2: BoxMesh = BoxMesh.new()
		rm2.size = Vector3(0.06, 0.055, l * 0.62)
		for rx2: float in [-w * 0.40, w * 0.40]:
			var ri2: MeshInstance3D = MeshInstance3D.new()
			ri2.mesh = rm2
			ri2.material_override = mat_a
			ri2.position = Vector3(rx2, roof_y + 0.04, -l * 0.04)
			ri2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_visual_root.add_child(ri2)
		var gem: BoxMesh = BoxMesh.new()
		gem.size = Vector3(w * 0.42, 0.06, 0.16)
		var gi: MeshInstance3D = MeshInstance3D.new()
		gi.mesh = gem
		gi.material_override = mat_b
		gi.position = Vector3(0.0, roof_y + 0.05, -l * 0.36)
		gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_visual_root.add_child(gi)
