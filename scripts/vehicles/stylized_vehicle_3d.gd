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
	update_fill_visual(spec.get_fill_ratio())


func update_fill_visual(ratio: float) -> void:
	var r: float = clampf(ratio, 0.0, 1.0)
	if absf(r - _last_fill_ratio) < 0.005:
		return
	_last_fill_ratio = r
	if _sand_cargo_root == null or _sand_mound == null:
		return
	var show_cargo: bool = r > 0.005 or (spec != null and (spec.state == VehicleSpec.VehicleState.IN_STATION or spec.state == VehicleSpec.VehicleState.DEPARTING_STATION))
	_sand_cargo_root.visible = show_cargo
	if not show_cargo:
		return
	var scale_y: float = lerpf(0.08, 1.0, r)
	_sand_mound.scale = Vector3(_sand_mound_scale_xz.x, scale_y, _sand_mound_scale_xz.y)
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


func _rebuild_mesh() -> void:
	if _visual_root != null:
		_visual_root.queue_free()
	_visual_root = Node3D.new()
	add_child(_visual_root)

	var dims: Vector3 = spec.get_dimensions()
	var w: float = dims.x
	var h: float = dims.y
	var l: float = dims.z

	# M3.2 Calibrated Single-Source-of-Truth shared materials (eliminates washout & boosts 3D GPU performance!)
	var body_mat: StandardMaterial3D = SandColorPalette.get_cached_vehicle_material(spec.color_id, "body")
	var roof_mat: StandardMaterial3D = SandColorPalette.get_cached_vehicle_material(spec.color_id, "roof")
	var trim_mat: StandardMaterial3D = SandColorPalette.get_cached_shared_material("trim")
	var bumper_mat: StandardMaterial3D = SandColorPalette.get_cached_shared_material("bumper")
	var glass_mat: StandardMaterial3D = SandColorPalette.get_cached_shared_material("glass")
	var wheel_mat: StandardMaterial3D = SandColorPalette.get_cached_shared_material("wheel")
	var hub_mat: StandardMaterial3D = SandColorPalette.get_cached_shared_material("hub")
	var headlight_mat: StandardMaterial3D = SandColorPalette.get_cached_shared_material("headlight")
	var taillight_mat: StandardMaterial3D = SandColorPalette.get_cached_shared_material("taillight")
	var arrow_mat: StandardMaterial3D = SandColorPalette.get_cached_shared_material("arrow")
	var arrow_outline_mat: StandardMaterial3D = SandColorPalette.get_cached_shared_material("arrow_outline")

	var wheel_r: float = 0.19
	var chassis_h: float = h * 0.48
	var chassis_y: float = wheel_r + chassis_h * 0.5

	# Soft mobile-friendly contact shadow grounding vehicle cleanly on lot & road (no extra shadow draw pass)
	var shadow_mat: StandardMaterial3D = _get_contact_shadow_mat()
	_add_box_to(_visual_root, Vector3(w * 1.12, 0.012, l * 1.06), Vector3(0.0, 0.014, 0.0), shadow_mat, false)

	# Rounded toy lower body (main core casts shadow; decorative bevels & trims skip redundant shadow pass)
	_add_box(Vector3(w, chassis_h, l * 0.94), Vector3(0.0, chassis_y, 0.0), body_mat)
	_add_box_to(_visual_root, Vector3(w * 0.94, chassis_h * 0.86, l), Vector3(0.0, chassis_y, 0.0), body_mat, false)
	# Cheerful white racing / beach trim stripe along sides
	_add_box_to(_visual_root, Vector3(w + 0.02, 0.075, l * 0.88), Vector3(0.0, chassis_y - 0.04, 0.0), trim_mat, false)

	# Chunky rounded front & rear bumpers
	_add_box_to(_visual_root, Vector3(w * 0.96, 0.13, 0.14), Vector3(0.0, wheel_r + 0.08, l * 0.5 + 0.02), bumper_mat, false)
	_add_box_to(_visual_root, Vector3(w * 0.96, 0.13, 0.14), Vector3(0.0, wheel_r + 0.08, -l * 0.5 - 0.02), bumper_mat, false)

	# Upper cabin proportions by class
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
	_add_box(Vector3(cabin_w, cabin_h, cabin_l), Vector3(0.0, cabin_y, cabin_z), roof_mat)
	# Soft rounded roof cap bevel
	_add_box_to(_visual_root, Vector3(cabin_w * 0.90, 0.06, cabin_l * 0.92), Vector3(0.0, cabin_y + cabin_h * 0.5 + 0.02, cabin_z), roof_mat, false)

	# Front & rear windshields
	_add_box_to(
		_visual_root,
		Vector3(cabin_w * 0.84, cabin_h * 0.64, 0.05),
		Vector3(0.0, cabin_y + 0.02, cabin_z + cabin_l * 0.5 + 0.008),
		glass_mat,
		false
	)
	_add_box_to(
		_visual_root,
		Vector3(cabin_w * 0.78, cabin_h * 0.54, 0.05),
		Vector3(0.0, cabin_y + 0.02, cabin_z - cabin_l * 0.5 - 0.008),
		glass_mat,
		false
	)

	# Side mirrors (cute rounded stubs near front cabin)
	var mirror_z: float = cabin_z + cabin_l * 0.40
	_add_box_to(_visual_root, Vector3(0.11, 0.08, 0.08), Vector3(-cabin_w * 0.5 - 0.05, cabin_y - 0.02, mirror_z), body_mat, false)
	_add_box_to(_visual_root, Vector3(0.11, 0.08, 0.08), Vector3(cabin_w * 0.5 + 0.05, cabin_y - 0.02, mirror_z), body_mat, false)

	# Side window bays according to vehicle class
	var window_count: int = 1
	if spec.vehicle_type == VehicleSpec.VehicleType.MINIBUS:
		window_count = 2
	elif spec.vehicle_type == VehicleSpec.VehicleType.LONG_BUS:
		window_count = 3

	var bay_span: float = cabin_l * 0.78
	var win_len: float = (bay_span / float(window_count)) * 0.72
	for i: int in range(window_count):
		var frac: float = (float(i) + 0.5) / float(window_count) - 0.5
		var wz: float = cabin_z + frac * bay_span
		_add_box_to(
			_visual_root,
			Vector3(cabin_w + 0.03, cabin_h * 0.56, win_len),
			Vector3(0.0, cabin_y + 0.03, wz),
			glass_mat,
			false
		)

	# Warm headlights (+Z) & ruby taillights (-Z)
	var hl_z: float = l * 0.5 + 0.012
	_add_box_to(_visual_root, Vector3(0.19, 0.14, 0.06), Vector3(-w * 0.30, chassis_y + 0.03, hl_z), headlight_mat, false)
	_add_box_to(_visual_root, Vector3(0.19, 0.14, 0.06), Vector3(w * 0.30, chassis_y + 0.03, hl_z), headlight_mat, false)
	_add_box_to(_visual_root, Vector3(0.18, 0.12, 0.05), Vector3(-w * 0.30, chassis_y + 0.03, -hl_z), taillight_mat, false)
	_add_box_to(_visual_root, Vector3(0.18, 0.12, 0.05), Vector3(w * 0.30, chassis_y + 0.03, -hl_z), taillight_mat, false)

	# Chunky wheels + cream hubcaps
	var axle_z: float = l * 0.31
	var wheel_x: float = w * 0.49
	for side: float in [-1.0, 1.0]:
		for end: float in [-1.0, 1.0]:
			_add_wheel(Vector3(side * wheel_x, wheel_r, end * axle_z), wheel_r, 0.16, wheel_mat, hub_mat)

	# High-contrast directional arrow on roof pointing toward +Z
	var roof_top_y: float = cabin_y + cabin_h * 0.5 + 0.065
	_arrow_root = Node3D.new()
	_visual_root.add_child(_arrow_root)

	var shaft_len: float = minf(cabin_l * 0.42, 0.90)
	var head_len: float = 0.36
	var arrow_center_z: float = cabin_z

	_add_box_to(_arrow_root, Vector3(0.32, 0.025, shaft_len + 0.09), Vector3(0.0, roof_top_y, arrow_center_z - head_len * 0.35), arrow_outline_mat, false)
	_add_box_to(_arrow_root, Vector3(0.22, 0.040, shaft_len), Vector3(0.0, roof_top_y + 0.012, arrow_center_z - head_len * 0.35), arrow_mat, false)
	_add_arrow_head_to(_arrow_root, Vector3(0.64, head_len + 0.09, 0.026), Vector3(0.0, roof_top_y, arrow_center_z + shaft_len * 0.46), arrow_outline_mat)
	_add_arrow_head_to(_arrow_root, Vector3(0.52, head_len, 0.044), Vector3(0.0, roof_top_y + 0.014, arrow_center_z + shaft_len * 0.46), arrow_mat)

	# Real 3D rising sand cargo mound on roof tray (visible while collecting sand in station!)
	_sand_cargo_root = Node3D.new()
	_sand_cargo_root.visible = false
	_visual_root.add_child(_sand_cargo_root)

	var tray_w: float = cabin_w * 0.80
	var tray_l: float = cabin_l * 0.78
	var tray_mat: StandardMaterial3D = SandColorPalette.get_cached_shared_material("tray")
	_add_box_to(_sand_cargo_root, Vector3(tray_w, 0.05, tray_l), Vector3(0.0, roof_top_y, cabin_z), tray_mat, false)

	_sand_mound_base_y = roof_top_y + 0.02
	_sand_mound_max_h = 0.44
	_sand_mound = MeshInstance3D.new()
	var dome: SphereMesh = SphereMesh.new()
	dome.radius = 0.5
	dome.height = 0.72
	dome.radial_segments = 14
	dome.rings = 8
	_sand_mound.mesh = dome
	var sand_mat: StandardMaterial3D = SandColorPalette.get_cached_vehicle_material(spec.color_id, "cargo")
	_sand_mound.material_override = sand_mat
	_sand_mound.position = Vector3(0.0, _sand_mound_base_y, cabin_z)
	_sand_mound_scale_xz = Vector2(tray_w * 0.94, tray_l * 0.94)
	_sand_mound.scale = Vector3(_sand_mound_scale_xz.x, 0.08, _sand_mound_scale_xz.y)
	_sand_mound.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sand_cargo_root.add_child(_sand_mound)


static var _contact_shadow_mat: StandardMaterial3D = null


static func _get_contact_shadow_mat() -> StandardMaterial3D:
	if _contact_shadow_mat == null:
		_contact_shadow_mat = StandardMaterial3D.new()
		_contact_shadow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_contact_shadow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_contact_shadow_mat.albedo_color = Color(0.14, 0.09, 0.04, 0.28)
	return _contact_shadow_mat


func _make_mat(color: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	mat.metallic = metallic
	return mat


func _add_box(size: Vector3, pos: Vector3, mat: StandardMaterial3D) -> void:
	_add_box_to(_visual_root, size, pos, mat, true)


func _add_box_to(parent: Node3D, size: Vector3, pos: Vector3, mat: StandardMaterial3D, shadow: bool) -> void:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


func _add_arrow_head_to(parent: Node3D, size: Vector3, pos: Vector3, mat: StandardMaterial3D) -> void:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var prism: PrismMesh = PrismMesh.new()
	prism.size = size
	mi.mesh = prism
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


func _add_wheel(pos: Vector3, radius: float, width: float, tire_mat: StandardMaterial3D, hub_mat: StandardMaterial3D) -> void:
	var tire: MeshInstance3D = MeshInstance3D.new()
	var cyl: CylinderMesh = CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius
	cyl.height = width
	cyl.radial_segments = 14
	tire.mesh = cyl
	tire.material_override = tire_mat
	tire.position = pos
	tire.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	tire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_visual_root.add_child(tire)

	var hub: MeshInstance3D = MeshInstance3D.new()
	var hcyl: CylinderMesh = CylinderMesh.new()
	hcyl.top_radius = radius * 0.54
	hcyl.bottom_radius = radius * 0.54
	hcyl.height = width + 0.02
	hcyl.radial_segments = 12
	hub.mesh = hcyl
	hub.material_override = hub_mat
	hub.position = pos
	hub.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	hub.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_visual_root.add_child(hub)
