class_name VehiclePlayground
extends Control

## M0.4 — Vehicle 3D Technical Playground.
## Orthographic Camera3D, Small Car / Minibus / Long Bus, directional arrows, soft shadows,
## physical blocking demonstration, and unobstructed rectilinear movement.

const MAIN_SCENE_PATH: String = "res://scenes/main/main.tscn"
const EXIT_LIMIT: float = 9.5

var specs: Array[VehicleSpec] = []
var vehicle_nodes: Dictionary = {}

var _margin: MarginContainer = null
var _status_label: Label = null
var _viewport_container: SubViewportContainer = null
var _subviewport: SubViewport = null
var _camera: Camera3D = null
var _world_root: Node3D = null
var _quick_buttons_box: HBoxContainer = null


func _ready() -> void:
	theme = AppConfig.build_cozy_theme()
	_build_ui()
	AppConfig.apply_safe_area_margins(_margin, 14)
	_build_3d_environment()
	reset_scenario()


func _build_ui() -> void:
	var bg: ColorRect = ColorRect.new()
	bg.color = AppConfig.BG_CREAM
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	_margin = MarginContainer.new()
	_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_margin)

	var root_vbox: VBoxContainer = VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 10)
	_margin.add_child(root_vbox)

	# Header
	var top_bar: HBoxContainer = HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 10)
	root_vbox.add_child(top_bar)

	var btn_back: Button = Button.new()
	btn_back.text = "← Menú"
	btn_back.pressed.connect(_on_back_pressed)
	top_bar.add_child(btn_back)

	var title: Label = Label.new()
	title.text = "M0.4 — Vehicle 3D Playground"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 21)
	top_bar.add_child(title)

	var btn_reset: Button = Button.new()
	btn_reset.text = "Reiniciar"
	btn_reset.pressed.connect(reset_scenario)
	top_bar.add_child(btn_reset)

	# Status feedback card
	var status_panel: PanelContainer = PanelContainer.new()
	root_vbox.add_child(status_panel)

	_status_label = Label.new()
	_status_label.text = "Toca un vehículo 3D o usa los botones inferiores. El Bus bloquea al Minibús; el Auto y el Bus están libres."
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_label.add_theme_font_size_override("font_size", 15)
	status_panel.add_child(_status_label)

	# 3D Orthographic SubViewport frame
	var vp_frame: PanelContainer = PanelContainer.new()
	vp_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vp_frame.add_theme_stylebox_override(
		"panel",
		AppConfig.make_panel_style(Color("#EFE5D6"), AppConfig.BORDER_COCOA, 20, 4, 6)
	)
	root_vbox.add_child(vp_frame)

	_viewport_container = SubViewportContainer.new()
	_viewport_container.stretch = true
	_viewport_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_viewport_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_viewport_container.gui_input.connect(_on_viewport_gui_input)
	vp_frame.add_child(_viewport_container)

	_subviewport = SubViewport.new()
	_subviewport.own_world_3d = true
	_subviewport.msaa_3d = Viewport.MSAA_2X
	_subviewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_viewport_container.add_child(_subviewport)

	# Quick tap buttons for easy testing of each vehicle
	var quick_panel: PanelContainer = PanelContainer.new()
	root_vbox.add_child(quick_panel)

	var q_vbox: VBoxContainer = VBoxContainer.new()
	q_vbox.add_theme_constant_override("separation", 6)
	quick_panel.add_child(q_vbox)

	var q_hint: Label = Label.new()
	q_hint.text = "Probar intento de salida (también puedes tocar directamente el vehículo 3D):"
	q_hint.add_theme_font_size_override("font_size", 14)
	q_hint.add_theme_color_override("font_color", AppConfig.TEXT_MUTED)
	q_vbox.add_child(q_hint)

	_quick_buttons_box = HBoxContainer.new()
	_quick_buttons_box.add_theme_constant_override("separation", 8)
	q_vbox.add_child(_quick_buttons_box)


func _build_3d_environment() -> void:
	_world_root = Node3D.new()
	_subviewport.add_child(_world_root)

	# Orthographic Camera3D looking down at a cozy 52-degree elevated angle
	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.size = 11.5
	_camera.look_at_from_position(Vector3(0.0, 12.0, 9.5), Vector3(0.0, 0.0, 0.2), Vector3.UP)
	_camera.current = true
	_world_root.add_child(_camera)

	# Soft warm directional light + mobile-friendly shadows
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.light_color = Color("#FFF4E2")
	sun.light_energy = 0.52
	sun.rotation_degrees = Vector3(-48.0, 36.0, 0.0)
	sun.shadow_enabled = true
	sun.shadow_opacity = 0.58
	sun.shadow_blur = 1.4
	_world_root.add_child(sun)

	# Soft pastel ambient fill environment with balanced Compatibility exposure
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#A89885")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#E8D8C8")
	env.ambient_light_energy = 0.24
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var world_env: WorldEnvironment = WorldEnvironment.new()
	world_env.environment = env
	_world_root.add_child(world_env)

	# Parking lot ground slab + cozy lane markings
	var floor_mi: MeshInstance3D = MeshInstance3D.new()
	var floor_mesh: BoxMesh = BoxMesh.new()
	floor_mesh.size = Vector3(18.0, 0.2, 18.0)
	floor_mi.mesh = floor_mesh
	floor_mi.position = Vector3(0.0, -0.1, 0.0)
	var floor_mat: StandardMaterial3D = StandardMaterial3D.new()
	floor_mat.albedo_color = Color("#8D7D6C")
	floor_mat.roughness = 0.96
	floor_mi.material_override = floor_mat
	_world_root.add_child(floor_mi)

	# Inner parking lot pad
	var pad_mi: MeshInstance3D = MeshInstance3D.new()
	var pad_mesh: BoxMesh = BoxMesh.new()
	pad_mesh.size = Vector3(8.6, 0.05, 8.8)
	pad_mi.mesh = pad_mesh
	pad_mi.position = Vector3(0.0, 0.02, 0.2)
	var pad_mat: StandardMaterial3D = StandardMaterial3D.new()
	pad_mat.albedo_color = Color("#A89886")
	pad_mat.roughness = 0.96
	pad_mi.material_override = pad_mat
	_world_root.add_child(pad_mi)

	# Subtle lane divider strips
	var line_mat: StandardMaterial3D = StandardMaterial3D.new()
	line_mat.albedo_color = Color("#E8DFD1")
	line_mat.roughness = 0.92
	for lx: float in [-2.0, 0.8, 3.6]:
		var line_mi: MeshInstance3D = MeshInstance3D.new()
		var line_mesh: BoxMesh = BoxMesh.new()
		line_mesh.size = Vector3(0.10, 0.02, 7.6)
		line_mi.mesh = line_mesh
		line_mi.position = Vector3(lx - 0.6, 0.05, 0.2)
		line_mi.material_override = line_mat
		_world_root.add_child(line_mi)


func reset_scenario() -> void:
	for node: Node in vehicle_nodes.values():
		if is_instance_valid(node):
			node.queue_free()
	vehicle_nodes.clear()
	specs.clear()
	for child: Node in _quick_buttons_box.get_children():
		child.queue_free()

	# Scenario demonstrating:
	# 1) Long Bus (Sky) parked horizontally across the top lane -> FREE pointing +X (Right)
	# 2) Minibus (Strawberry) pointing -Z (Up) directly into the Long Bus -> BLOCKED until Bus leaves!
	# 3) Small Car (Mint) pointing -Z (Up) in clear right lane -> FREE
	# 4) Small Car (Lemon) pointing +X (Right) directly into Minibus -> BLOCKED until Minibus leaves!
	specs = [
		VehicleSpec.new(
			"bus_sky",
			VehicleSpec.VehicleType.LONG_BUS,
			AppConfig.COLOR_SKY,
			Vector2(-0.2, -2.0),
			Vector2(1.0, 0.0),
			"Bus Cielo"
		),
		VehicleSpec.new(
			"minibus_rose",
			VehicleSpec.VehicleType.MINIBUS,
			AppConfig.COLOR_STRAWBERRY,
			Vector2(-0.2, 0.7),
			Vector2(0.0, -1.0),
			"Minibús Rosa"
		),
		VehicleSpec.new(
			"car_mint",
			VehicleSpec.VehicleType.SMALL_CAR,
			AppConfig.COLOR_MINT,
			Vector2(2.6, 1.2),
			Vector2(0.0, -1.0),
			"Auto Menta"
		),
		VehicleSpec.new(
			"car_lemon",
			VehicleSpec.VehicleType.SMALL_CAR,
			AppConfig.COLOR_LEMON,
			Vector2(-2.6, 0.7),
			Vector2(1.0, 0.0),
			"Auto Limón"
		),
	]

	for sp: VehicleSpec in specs:
		var vnode: StylizedVehicle3D = StylizedVehicle3D.new()
		vnode.setup(sp)
		_world_root.add_child(vnode)
		vehicle_nodes[sp.id] = vnode

		var btn: Button = Button.new()
		btn.text = sp.display_name
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.add_theme_font_size_override("font_size", 14)
		btn.add_theme_stylebox_override(
			"normal",
			AppConfig.make_button_style(AppConfig.get_color_by_id(sp.color_id).lightened(0.28), AppConfig.BORDER_COCOA, 12)
		)
		var vid: String = sp.id
		btn.pressed.connect(func() -> void: try_activate_vehicle(vid))
		_quick_buttons_box.add_child(btn)

	_status_label.text = "Escenario listo: Bus Cielo y Auto Menta están LIBRES. Minibús Rosa está BLOQUEADO por Bus Cielo; Auto Limón está BLOQUEADO por Minibús Rosa."


func try_activate_vehicle(vehicle_id: String) -> Dictionary:
	var target: VehicleSpec = _find_spec(vehicle_id)
	if target == null or target.exited:
		return {"ok": false, "reason": "exited"}
	var vnode: StylizedVehicle3D = vehicle_nodes.get(vehicle_id, null)
	if vnode == null or vnode.is_moving():
		return {"ok": false, "reason": "moving"}

	var check: Dictionary = VehicleBlocker.check_path(target, specs, 14.0, 0.08)
	if bool(check["blocked"]):
		vnode.trigger_blocked_feedback()
		var blocker_spec: VehicleSpec = _find_spec(str(check["blocker_id"]))
		var blocker_label: String = blocker_spec.display_name if blocker_spec != null else str(check["blocker_id"])
		_status_label.text = "BLOQUEADO: %s no puede avanzar (bloqueado por %s)." % [target.display_name, blocker_label]
		return {"ok": false, "blocked": true, "blocker_id": str(check["blocker_id"])}

	vnode.start_moving()
	_status_label.text = "LIBRE: %s avanza en línea recta según su flecha." % target.display_name
	return {"ok": true, "blocked": false}


func _process(delta: float) -> void:
	for sp: VehicleSpec in specs:
		if sp.exited:
			continue
		var vnode: StylizedVehicle3D = vehicle_nodes.get(sp.id, null)
		if vnode == null or not vnode.is_moving():
			continue
		sp.position += sp.direction.normalized() * sp.speed * delta
		vnode.sync_transform()
		if sp.position.length() > EXIT_LIMIT:
			sp.exited = true
			vnode.sync_transform()
			_status_label.text = "%s salió del estacionamiento. Ahora revisa qué vehículos quedaron libres." % sp.display_name


func _on_viewport_gui_input(event: InputEvent) -> void:
	var click_pos: Vector2 = Vector2.ZERO
	var triggered: bool = false
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			click_pos = mb.position
			triggered = true
	elif event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event
		if st.pressed:
			click_pos = st.position
			triggered = true

	if not triggered or _camera == null:
		return

	var container_size: Vector2 = _viewport_container.size
	var vp_size: Vector2 = Vector2(_subviewport.size)
	if container_size.x <= 1.0 or container_size.y <= 1.0:
		return
	var vp_pos: Vector2 = Vector2(
		click_pos.x * (vp_size.x / container_size.x),
		click_pos.y * (vp_size.y / container_size.y)
	)
	var ray_orig: Vector3 = _camera.project_ray_origin(vp_pos)
	var ray_dir: Vector3 = _camera.project_ray_normal(vp_pos)
	if absf(ray_dir.y) < 0.0001:
		return
	var t: float = (0.45 - ray_orig.y) / ray_dir.y
	if t < 0.0:
		return
	var hit: Vector3 = ray_orig + ray_dir * t
	var hit_2d: Vector2 = Vector2(hit.x, hit.z)

	var picked_id: String = _pick_vehicle_at(hit_2d)
	if picked_id != "":
		try_activate_vehicle(picked_id)


func _pick_vehicle_at(world_xz: Vector2) -> String:
	var best_id: String = ""
	var best_dist: float = INF
	for sp: VehicleSpec in specs:
		if sp.exited:
			continue
		var fwd: Vector2 = sp.direction.normalized()
		var right: Vector2 = Vector2(-fwd.y, fwd.x)
		var rel: Vector2 = world_xz - sp.position
		var pf: float = absf(rel.dot(fwd))
		var pr: float = absf(rel.dot(right))
		var pad: float = 0.25
		if pf <= sp.get_length() * 0.5 + pad and pr <= sp.get_width() * 0.5 + pad:
			var d: float = rel.length()
			if d < best_dist:
				best_dist = d
				best_id = sp.id
	return best_id


func _find_spec(vehicle_id: String) -> VehicleSpec:
	for sp: VehicleSpec in specs:
		if sp.id == vehicle_id:
			return sp
	return null


func _on_back_pressed() -> void:
	get_tree().change_scene_to_file(MAIN_SCENE_PATH)
