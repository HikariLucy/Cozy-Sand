class_name StylizedVehicle3D
extends Node3D

## Cozy Sand Summer — Original stylized 3D toy vehicles (Small Car, Minibus, Long Bus).
## Features:
## - Rounded toy silhouettes, front/rear bumpers, cabin windows, headlights, taillights, mirrors, chunky wheels.
## - High-contrast roof directional arrow (hidden cleanly once parked in collection station).
## - Real 3D rising sand cargo mound inside the vehicle's top/rear cargo tray as sand is collected!
## - Local +Z is vehicle forward; rotated via atan2(dir.x, dir.y) to support all 8+ orientations smoothly.

var spec: VehicleSpec = null
var _visual_root: Node3D = null
var _arrow_root: Node3D = null
var _sand_cargo_root: Node3D = null
var _sand_mound: MeshInstance3D = null
var _sand_mound_base_y: float = 0.0
var _sand_mound_max_h: float = 0.36
var _sand_mound_scale_xz: Vector2 = Vector2(0.8, 1.2)
var _last_fill_ratio: float = -1.0
var _display_fill_ratio: float = 0.0
var _fill_pulse: float = 0.0

var _bump_time: float = 0.0
var _bump_duration: float = 0.26
var _pop_time: float = 0.0
var _is_moving: bool = false
var _visual_yaw: float = 0.0
var _yaw_initialized: bool = false
var _prev_speed: float = 0.0
var _body_pitch: float = 0.0
var _body_roll: float = 0.0


func setup(p_spec: VehicleSpec) -> void:
	spec = p_spec
	name = "Vehicle_%s" % spec.id
	_last_fill_ratio = -1.0
	_display_fill_ratio = spec.get_fill_ratio()
	_fill_pulse = 0.0
	_yaw_initialized = false
	_prev_speed = 0.0
	_body_pitch = 0.0
	_body_roll = 0.0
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
		_visual_yaw = lerp_angle(_visual_yaw, target_yaw, clampf(delta * 16.0, 0.0, 1.0))
		# Subtle body lean during cornering (purely visual, never alters physics!)
		var target_roll: float = clampf(yaw_diff * 0.28, -0.10, 0.10)
		_body_roll = lerpf(_body_roll, target_roll, clampf(delta * 10.0, 0.0, 1.0))
		# Gentle suspension pitch during acceleration / traffic braking
		var accel: float = (spec.current_speed - _prev_speed) / maxf(0.008, delta)
		_prev_speed = spec.current_speed
		var target_pitch: float = clampf(-accel * 0.0022, -0.06, 0.07)
		_body_pitch = lerpf(_body_pitch, target_pitch, clampf(delta * 12.0, 0.0, 1.0))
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
	var scale_y: float = lerpf(0.08, 1.05, r) * pulse_bump
	_sand_mound.scale = Vector3(_sand_mound_scale_xz.x * (1.0 + 0.03 * _fill_pulse), scale_y, _sand_mound_scale_xz.y * (1.0 + 0.03 * _fill_pulse))
	_sand_mound.position.y = _sand_mound_base_y + (_sand_mound_max_h * 0.42 * scale_y)


func trigger_blocked_feedback() -> void:
	_bump_time = _bump_duration


func trigger_pop_feedback() -> void:
	_pop_time = 0.22


func start_moving() -> void:
	_is_moving = true


func is_moving() -> bool:
	return _is_moving


func _process(delta: float) -> void:
	if _bump_time > 0.0 and _visual_root != null:
		_bump_time = maxf(0.0, _bump_time - delta)
		var progress: float = 1.0 - (_bump_time / _bump_duration)
		var nudge: float = sin(progress * PI) * 0.24
		var wobble: float = sin(progress * PI * 4.0) * 0.05 * (1.0 - progress)
		_visual_root.position = Vector3(wobble, 0.0, nudge)
		if _bump_time <= 0.0:
			_visual_root.position = Vector3.ZERO

	if _pop_time > 0.0 and _visual_root != null:
		_pop_time = maxf(0.0, _pop_time - delta)
		var p: float = 1.0 - (_pop_time / 0.22)
		var bounce: float = 1.0 + sin(p * PI) * 0.10
		_visual_root.scale = Vector3(bounce, 1.0 / sqrt(bounce), bounce)
		if _pop_time <= 0.0:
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
		_contact_shadow_mat.albedo_color = Color(0.14, 0.09, 0.04, 0.28)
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


static func _get_or_build_body_mesh(v_type: VehicleSpec.VehicleType, color_id: int, dims: Vector3) -> ArrayMesh:
	var key: String = "%d_%d" % [int(v_type), color_id]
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

	var wheel_r: float = 0.19
	var chassis_h: float = h * 0.48
	var chassis_y: float = wheel_r + chassis_h * 0.5

	var groups: Dictionary = {}

	# Rounded toy lower body
	_append_box_part(groups, body_mat, Vector3(w, chassis_h, l * 0.94), Vector3(0.0, chassis_y, 0.0))
	_append_box_part(groups, body_mat, Vector3(w * 0.94, chassis_h * 0.86, l), Vector3(0.0, chassis_y, 0.0))
	# Cheerful white beach trim stripe
	_append_box_part(groups, trim_mat, Vector3(w + 0.02, 0.075, l * 0.88), Vector3(0.0, chassis_y - 0.04, 0.0))
	# Chunky rounded front & rear bumpers
	_append_box_part(groups, bumper_mat, Vector3(w * 0.96, 0.13, 0.14), Vector3(0.0, wheel_r + 0.08, l * 0.5 + 0.02))
	_append_box_part(groups, bumper_mat, Vector3(w * 0.96, 0.13, 0.14), Vector3(0.0, wheel_r + 0.08, -l * 0.5 - 0.02))

	# Upper cabin proportions by class
	var cabin_w: float = w * 0.86
	var cabin_h: float = h * 0.44
	var cabin_l: float = l * 0.54
	var cabin_z: float = -l * 0.04
	if v_type == VehicleSpec.VehicleType.MINIBUS:
		cabin_l = l * 0.78
		cabin_z = -l * 0.01
	elif v_type == VehicleSpec.VehicleType.LONG_BUS:
		cabin_l = l * 0.90
		cabin_z = 0.0
		cabin_w = w * 0.90

	var cabin_y: float = chassis_y + chassis_h * 0.5 + cabin_h * 0.5 - 0.03
	_append_box_part(groups, roof_mat, Vector3(cabin_w, cabin_h, cabin_l), Vector3(0.0, cabin_y, cabin_z))
	_append_box_part(groups, roof_mat, Vector3(cabin_w * 0.90, 0.06, cabin_l * 0.92), Vector3(0.0, cabin_y + cabin_h * 0.5 + 0.02, cabin_z))

	# Front & rear windshields
	_append_box_part(groups, glass_mat, Vector3(cabin_w * 0.84, cabin_h * 0.64, 0.05), Vector3(0.0, cabin_y + 0.02, cabin_z + cabin_l * 0.5 + 0.008))
	_append_box_part(groups, glass_mat, Vector3(cabin_w * 0.78, cabin_h * 0.54, 0.05), Vector3(0.0, cabin_y + 0.02, cabin_z - cabin_l * 0.5 - 0.008))

	# Side mirrors
	var mirror_z: float = cabin_z + cabin_l * 0.40
	_append_box_part(groups, body_mat, Vector3(0.11, 0.08, 0.08), Vector3(-cabin_w * 0.5 - 0.05, cabin_y - 0.02, mirror_z))
	_append_box_part(groups, body_mat, Vector3(0.11, 0.08, 0.08), Vector3(cabin_w * 0.5 + 0.05, cabin_y - 0.02, mirror_z))

	# Side window bays
	var window_count: int = 1
	if v_type == VehicleSpec.VehicleType.MINIBUS:
		window_count = 2
	elif v_type == VehicleSpec.VehicleType.LONG_BUS:
		window_count = 3
	var bay_span: float = cabin_l * 0.78
	var win_len: float = (bay_span / float(window_count)) * 0.72
	for i: int in range(window_count):
		var frac: float = (float(i) + 0.5) / float(window_count) - 0.5
		var wz: float = cabin_z + frac * bay_span
		_append_box_part(groups, glass_mat, Vector3(cabin_w + 0.03, cabin_h * 0.56, win_len), Vector3(0.0, cabin_y + 0.03, wz))

	# Headlights (+Z) & taillights (-Z)
	var hl_z: float = l * 0.5 + 0.012
	_append_box_part(groups, headlight_mat, Vector3(0.19, 0.14, 0.06), Vector3(-w * 0.30, chassis_y + 0.03, hl_z))
	_append_box_part(groups, headlight_mat, Vector3(0.19, 0.14, 0.06), Vector3(w * 0.30, chassis_y + 0.03, hl_z))
	_append_box_part(groups, taillight_mat, Vector3(0.18, 0.12, 0.05), Vector3(-w * 0.30, chassis_y + 0.03, -hl_z))
	_append_box_part(groups, taillight_mat, Vector3(0.18, 0.12, 0.05), Vector3(w * 0.30, chassis_y + 0.03, -hl_z))

	# Chunky wheels + cream hubcaps
	var tire_cyl: CylinderMesh = CylinderMesh.new()
	tire_cyl.top_radius = wheel_r
	tire_cyl.bottom_radius = wheel_r
	tire_cyl.height = 0.16
	tire_cyl.radial_segments = 12
	var hub_cyl: CylinderMesh = CylinderMesh.new()
	hub_cyl.top_radius = wheel_r * 0.54
	hub_cyl.bottom_radius = wheel_r * 0.54
	hub_cyl.height = 0.18
	hub_cyl.radial_segments = 10

	var wheel_basis: Basis = Basis.from_euler(Vector3(0.0, 0.0, deg_to_rad(90.0)))
	var axle_z: float = l * 0.31
	var wheel_x: float = w * 0.49
	for side: float in [-1.0, 1.0]:
		for end: float in [-1.0, 1.0]:
			var wp: Vector3 = Vector3(side * wheel_x, wheel_r, end * axle_z)
			_append_part(groups, wheel_mat, tire_cyl, Transform3D(wheel_basis, wp))
			_append_part(groups, hub_mat, hub_cyl, Transform3D(wheel_basis, wp))

	var built: ArrayMesh = _commit_groups_to_array_mesh(groups)
	_body_mesh_cache[key] = built
	return built


static func _get_or_build_arrow_mesh(v_type: VehicleSpec.VehicleType, dims: Vector3) -> ArrayMesh:
	var key: int = int(v_type)
	if _arrow_mesh_cache.has(key):
		return _arrow_mesh_cache[key] as ArrayMesh

	var h: float = dims.y
	var l: float = dims.z
	var wheel_r: float = 0.19
	var chassis_h: float = h * 0.48
	var chassis_y: float = wheel_r + chassis_h * 0.5
	var cabin_h: float = h * 0.44
	var cabin_l: float = l * 0.54
	var cabin_z: float = -l * 0.04
	if v_type == VehicleSpec.VehicleType.MINIBUS:
		cabin_l = l * 0.78
		cabin_z = -l * 0.01
	elif v_type == VehicleSpec.VehicleType.LONG_BUS:
		cabin_l = l * 0.90
		cabin_z = 0.0
	var cabin_y: float = chassis_y + chassis_h * 0.5 + cabin_h * 0.5 - 0.03
	var roof_top_y: float = cabin_y + cabin_h * 0.5 + 0.065

	var arrow_mat: StandardMaterial3D = SandColorPalette.get_cached_shared_material("arrow")
	var arrow_outline_mat: StandardMaterial3D = SandColorPalette.get_cached_shared_material("arrow_outline")
	var shaft_len: float = minf(cabin_l * 0.42, 0.90)
	var head_len: float = 0.36
	var arrow_center_z: float = cabin_z

	var groups: Dictionary = {}
	_append_box_part(groups, arrow_outline_mat, Vector3(0.32, 0.025, shaft_len + 0.09), Vector3(0.0, roof_top_y, arrow_center_z - head_len * 0.35))
	_append_box_part(groups, arrow_mat, Vector3(0.22, 0.040, shaft_len), Vector3(0.0, roof_top_y + 0.012, arrow_center_z - head_len * 0.35))

	var head_basis: Basis = Basis.from_euler(Vector3(deg_to_rad(90.0), 0.0, 0.0))
	var p_out: PrismMesh = PrismMesh.new()
	p_out.size = Vector3(0.64, head_len + 0.09, 0.026)
	_append_part(groups, arrow_outline_mat, p_out, Transform3D(head_basis, Vector3(0.0, roof_top_y, arrow_center_z + shaft_len * 0.46)))
	var p_in: PrismMesh = PrismMesh.new()
	p_in.size = Vector3(0.52, head_len, 0.044)
	_append_part(groups, arrow_mat, p_in, Transform3D(head_basis, Vector3(0.0, roof_top_y + 0.014, arrow_center_z + shaft_len * 0.46)))

	var built: ArrayMesh = _commit_groups_to_array_mesh(groups)
	_arrow_mesh_cache[key] = built
	return built


static func _append_box_part(groups: Dictionary, mat: StandardMaterial3D, size: Vector3, pos: Vector3) -> void:
	var bm: BoxMesh = BoxMesh.new()
	bm.size = size
	_append_part(groups, mat, bm, Transform3D(Basis.IDENTITY, pos))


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

	# 1) Soft contact shadow plane (shared cached BoxMesh + unshaded alpha material)
	if not _shadow_mesh_cache.has(type_key):
		var sm: BoxMesh = BoxMesh.new()
		sm.size = Vector3(w * 1.12, 0.012, l * 1.06)
		_shadow_mesh_cache[type_key] = sm
	var shadow_mi: MeshInstance3D = MeshInstance3D.new()
	shadow_mi.mesh = _shadow_mesh_cache[type_key] as BoxMesh
	shadow_mi.material_override = _get_contact_shadow_mat()
	shadow_mi.position = Vector3(0.0, 0.014, 0.0)
	shadow_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_visual_root.add_child(shadow_mi)

	# 2) Single cached multi-surface ArrayMesh for entire static vehicle body (~26 parts -> 1 node!)
	var body_mi: MeshInstance3D = MeshInstance3D.new()
	body_mi.mesh = _get_or_build_body_mesh(spec.vehicle_type, spec.color_id, dims)
	body_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_visual_root.add_child(body_mi)

	# 3) Single cached ArrayMesh for roof directional arrow (hidden cleanly when parked in station)
	_arrow_root = Node3D.new()
	_visual_root.add_child(_arrow_root)
	var arrow_mi: MeshInstance3D = MeshInstance3D.new()
	arrow_mi.mesh = _get_or_build_arrow_mesh(spec.vehicle_type, dims)
	arrow_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_arrow_root.add_child(arrow_mi)

	# 4) Real 3D rising sand cargo mound on roof tray (visible while collecting sand in station!)
	var wheel_r: float = 0.19
	var chassis_h: float = h * 0.48
	var chassis_y: float = wheel_r + chassis_h * 0.5
	var cabin_w: float = w * 0.86
	var cabin_h: float = h * 0.44
	var cabin_l: float = l * 0.54
	var cabin_z: float = -l * 0.04
	if spec.vehicle_type == VehicleSpec.VehicleType.MINIBUS:
		cabin_l = l * 0.78
		cabin_z = -l * 0.01
	elif spec.vehicle_type == VehicleSpec.VehicleType.LONG_BUS:
		cabin_l = l * 0.90
		cabin_z = 0.0
		cabin_w = w * 0.90
	var cabin_y: float = chassis_y + chassis_h * 0.5 + cabin_h * 0.5 - 0.03
	var roof_top_y: float = cabin_y + cabin_h * 0.5 + 0.065

	_sand_cargo_root = Node3D.new()
	_sand_cargo_root.visible = false
	_visual_root.add_child(_sand_cargo_root)

	var tray_w: float = cabin_w * 0.80
	var tray_l: float = cabin_l * 0.78
	if not _tray_mesh_cache.has(type_key):
		var tm: BoxMesh = BoxMesh.new()
		tm.size = Vector3(tray_w, 0.05, tray_l)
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
		_shared_dome_mesh.height = 0.72
		_shared_dome_mesh.radial_segments = 14
		_shared_dome_mesh.rings = 8

	_sand_mound_base_y = roof_top_y + 0.02
	_sand_mound_max_h = 0.44
	_sand_mound = MeshInstance3D.new()
	_sand_mound.mesh = _shared_dome_mesh
	_sand_mound.material_override = SandColorPalette.get_cached_vehicle_material(spec.color_id, "cargo")
	_sand_mound.position = Vector3(0.0, _sand_mound_base_y, cabin_z)
	_sand_mound_scale_xz = Vector2(tray_w * 0.94, tray_l * 0.94)
	_sand_mound.scale = Vector3(_sand_mound_scale_xz.x, 0.08, _sand_mound_scale_xz.y)
	_sand_mound.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sand_cargo_root.add_child(_sand_mound)
