class_name StylizedVehicle3D
extends Node3D

## Original procedural stylized 3D vehicle (Small Car, Minibus, Long Bus) with roof directional arrow.
## Local +Z is vehicle forward; rotated via atan2(dir.x, dir.y) to match VehicleSpec.direction on XZ plane.

var spec: VehicleSpec = null
var _visual_root: Node3D = null
var _bump_time: float = 0.0
var _bump_duration: float = 0.24
var _is_moving: bool = false


func setup(p_spec: VehicleSpec) -> void:
	spec = p_spec
	name = "Vehicle_%s" % spec.id
	_rebuild_mesh()
	sync_transform()


func sync_transform() -> void:
	if spec == null:
		return
	position = Vector3(spec.position.x, 0.0, spec.position.y)
	rotation.y = atan2(spec.direction.x, spec.direction.y)
	visible = not spec.exited


func trigger_blocked_feedback() -> void:
	_bump_time = _bump_duration


func start_moving() -> void:
	_is_moving = true


func is_moving() -> bool:
	return _is_moving


func _process(delta: float) -> void:
	if _bump_time > 0.0 and _visual_root != null:
		_bump_time = maxf(0.0, _bump_time - delta)
		var progress: float = 1.0 - (_bump_time / _bump_duration)
		# Brief forward knock + gentle spring bounce back
		var nudge: float = sin(progress * PI) * 0.22
		var wobble: float = sin(progress * PI * 3.0) * 0.04 * (1.0 - progress)
		_visual_root.position = Vector3(wobble, 0.0, nudge)
		if _bump_time <= 0.0:
			_visual_root.position = Vector3.ZERO


func _rebuild_mesh() -> void:
	if _visual_root != null:
		_visual_root.queue_free()
	_visual_root = Node3D.new()
	add_child(_visual_root)

	var dims: Vector3 = spec.get_dimensions()
	var w: float = dims.x
	var h: float = dims.y
	var l: float = dims.z

	var body_color: Color = AppConfig.get_color_by_id(spec.color_id)
	var body_mat: StandardMaterial3D = _make_mat(body_color.darkened(0.24), 0.72, 0.02)
	var roof_mat: StandardMaterial3D = _make_mat(body_color.darkened(0.10), 0.68, 0.0)
	var glass_mat: StandardMaterial3D = _make_mat(Color("#2D4254"), 0.25, 0.12)
	var wheel_mat: StandardMaterial3D = _make_mat(Color("#2E231D"), 0.85, 0.0)
	var hub_mat: StandardMaterial3D = _make_mat(Color("#DDD3C8"), 0.55, 0.0)
	var light_mat: StandardMaterial3D = _make_mat(Color("#FFE082"), 0.30, 0.0)
	light_mat.emission_enabled = true
	light_mat.emission = Color("#FFD15C")
	light_mat.emission_energy_multiplier = 0.25
	var arrow_mat: StandardMaterial3D = _make_mat(Color("#FAF5EE"), 0.55, 0.0)
	var arrow_outline_mat: StandardMaterial3D = _make_mat(Color("#3C2E26"), 0.75, 0.0)

	var wheel_r: float = 0.18
	var chassis_h: float = h * 0.52
	var chassis_y: float = wheel_r + chassis_h * 0.5

	# Lower chassis body
	_add_box(Vector3(w, chassis_h, l), Vector3(0.0, chassis_y, 0.0), body_mat)

	# Upper cabin (proportions vary by vehicle class for clear visual identity)
	var cabin_w: float = w * 0.90
	var cabin_h: float = h * 0.46
	var cabin_l: float = l * 0.58
	var cabin_z: float = -l * 0.06
	if spec.vehicle_type == VehicleSpec.VehicleType.MINIBUS:
		cabin_l = l * 0.80
		cabin_z = -l * 0.02
	elif spec.vehicle_type == VehicleSpec.VehicleType.LONG_BUS:
		cabin_l = l * 0.92
		cabin_z = 0.0
		cabin_w = w * 0.94

	var cabin_y: float = chassis_y + chassis_h * 0.5 + cabin_h * 0.5 - 0.03
	_add_box(Vector3(cabin_w, cabin_h, cabin_l), Vector3(0.0, cabin_y, cabin_z), roof_mat)

	# Front windshield
	_add_box(
		Vector3(cabin_w * 0.84, cabin_h * 0.62, 0.05),
		Vector3(0.0, cabin_y + 0.02, cabin_z + cabin_l * 0.5 + 0.005),
		glass_mat
	)

	# Side window bays according to vehicle class
	var window_count: int = 1
	if spec.vehicle_type == VehicleSpec.VehicleType.MINIBUS:
		window_count = 2
	elif spec.vehicle_type == VehicleSpec.VehicleType.LONG_BUS:
		window_count = 3

	var bay_span: float = cabin_l * 0.78
	var win_len: float = (bay_span / float(window_count)) * 0.74
	for i: int in range(window_count):
		var frac: float = (float(i) + 0.5) / float(window_count) - 0.5
		var wz: float = cabin_z + frac * bay_span
		_add_box(
			Vector3(cabin_w + 0.03, cabin_h * 0.54, win_len),
			Vector3(0.0, cabin_y + 0.03, wz),
			glass_mat
		)

	# Warm headlights on front bumper (+Z)
	var hl_z: float = l * 0.5 + 0.015
	_add_box(Vector3(0.18, 0.13, 0.05), Vector3(-w * 0.30, chassis_y, hl_z), light_mat)
	_add_box(Vector3(0.18, 0.13, 0.05), Vector3(w * 0.30, chassis_y, hl_z), light_mat)

	# Cute wheels + hubcaps
	var axle_z: float = l * 0.31
	var wheel_x: float = w * 0.48
	for side: float in [-1.0, 1.0]:
		for end: float in [-1.0, 1.0]:
			_add_wheel(Vector3(side * wheel_x, wheel_r, end * axle_z), wheel_r, 0.15, wheel_mat, hub_mat)

	# High-contrast directional arrow on roof pointing toward +Z
	var roof_top_y: float = cabin_y + cabin_h * 0.5 + 0.025
	var shaft_len: float = minf(cabin_l * 0.44, 0.95)
	var head_len: float = 0.34
	var arrow_center_z: float = cabin_z

	# Dark cocoa backing pad for contrast on light pastel colors (e.g. Lemon)
	_add_box(
		Vector3(0.32, 0.022, shaft_len + 0.08),
		Vector3(0.0, roof_top_y, arrow_center_z - head_len * 0.35),
		arrow_outline_mat
	)
	_add_box(
		Vector3(0.22, 0.036, shaft_len),
		Vector3(0.0, roof_top_y + 0.01, arrow_center_z - head_len * 0.35),
		arrow_mat
	)

	# Arrowhead prism rotated +90 deg on X so +Y apex points to +Z
	_add_arrow_head(
		Vector3(0.62, head_len + 0.08, 0.024),
		Vector3(0.0, roof_top_y, arrow_center_z + shaft_len * 0.48),
		arrow_outline_mat
	)
	_add_arrow_head(
		Vector3(0.50, head_len, 0.04),
		Vector3(0.0, roof_top_y + 0.012, arrow_center_z + shaft_len * 0.48),
		arrow_mat
	)


func _make_mat(color: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	mat.metallic = metallic
	return mat


func _add_box(size: Vector3, pos: Vector3, mat: StandardMaterial3D) -> void:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_visual_root.add_child(mi)


func _add_arrow_head(size: Vector3, pos: Vector3, mat: StandardMaterial3D) -> void:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var prism: PrismMesh = PrismMesh.new()
	prism.size = size
	mi.mesh = prism
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_visual_root.add_child(mi)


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
	tire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_visual_root.add_child(tire)

	var hub: MeshInstance3D = MeshInstance3D.new()
	var hcyl: CylinderMesh = CylinderMesh.new()
	hcyl.top_radius = radius * 0.52
	hcyl.bottom_radius = radius * 0.52
	hcyl.height = width + 0.02
	hcyl.radial_segments = 12
	hub.mesh = hcyl
	hub.material_override = hub_mat
	hub.position = pos
	hub.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	hub.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_visual_root.add_child(hub)
