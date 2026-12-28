class_name CombinedPlayground
extends Control

## M0 Combined 2D + 3D Vertical Layout Technical Validation.
## Proves 2D granular sand (top) + 5-slot station mockup (middle) + 3D orthographic vehicles (bottom)
## coexist smoothly inside one vertical 720x1280 mobile screen without scrolling.

const MAIN_SCENE_PATH: String = "res://scenes/main/main.tscn"
const EXIT_LIMIT: float = 9.0

var sim: SandSimulation = null
var renderer: SandRenderer = null
var specs: Array[VehicleSpec] = []
var vehicle_nodes: Dictionary = {}

var _margin: MarginContainer = null
var _sand_view: TextureRect = null
var _perf_overlay: PerfOverlay = null
var _btn_gate: Button = null
var _status_label: Label = null
var _viewport_container: SubViewportContainer = null
var _subviewport: SubViewport = null
var _camera: Camera3D = null
var _world_root: Node3D = null


func _ready() -> void:
	theme = AppConfig.build_cozy_theme()
	renderer = SandRenderer.new()
	_build_ui()
	AppConfig.apply_safe_area_margins(_margin, 12)
	_build_3d_parking()
	_reset_all()


func _build_ui() -> void:
	var bg: ColorRect = ColorRect.new()
	bg.color = AppConfig.BG_CREAM
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	_margin = MarginContainer.new()
	_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_margin)

	var root_vbox: VBoxContainer = VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 8)
	_margin.add_child(root_vbox)

	# Header bar
	var header: HBoxContainer = HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	root_vbox.add_child(header)

	var btn_back: Button = Button.new()
	btn_back.text = "← Menú"
	btn_back.pressed.connect(func() -> void: get_tree().change_scene_to_file(MAIN_SCENE_PATH))
	header.add_child(btn_back)

	var title: Label = Label.new()
	title.text = "Nivel Demo M0 (2D Arena + 3D Parking)"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 18)
	header.add_child(title)

	var btn_reset: Button = Button.new()
	btn_reset.text = "↺"
	btn_reset.pressed.connect(_reset_all)
	header.add_child(btn_reset)

	# ZONA SUPERIOR: Marco de arena granular 2D
	var sand_panel: PanelContainer = PanelContainer.new()
	sand_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sand_panel.size_flags_stretch_ratio = 1.15
	sand_panel.add_theme_stylebox_override(
		"panel",
		AppConfig.make_panel_style(Color("#FFF8F0"), AppConfig.BORDER_COCOA, 18, 3, 8)
	)
	root_vbox.add_child(sand_panel)

	var aspect: AspectRatioContainer = AspectRatioContainer.new()
	aspect.ratio = 1.0
	aspect.stretch_mode = AspectRatioContainer.STRETCH_FIT
	sand_panel.add_child(aspect)

	_sand_view = TextureRect.new()
	_sand_view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sand_view.stretch_mode = TextureRect.STRETCH_SCALE
	_sand_view.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	aspect.add_child(_sand_view)

	# ZONA INTERMEDIA: Carretera y estación de 5 espacios (maqueta visual M0; lógica en M3)
	var station_panel: PanelContainer = PanelContainer.new()
	station_panel.add_theme_stylebox_override(
		"panel",
		AppConfig.make_panel_style(Color("#EFE5D6"), AppConfig.BORDER_COCOA, 14, 2, 8)
	)
	root_vbox.add_child(station_panel)

	var st_vbox: VBoxContainer = VBoxContainer.new()
	st_vbox.add_theme_constant_override("separation", 6)
	station_panel.add_child(st_vbox)

	var st_top: HBoxContainer = HBoxContainer.new()
	st_top.add_theme_constant_override("separation", 8)
	st_vbox.add_child(st_top)

	var st_title: Label = Label.new()
	st_title.text = "Estación (5 espacios — maqueta M0)"
	st_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	st_title.add_theme_font_size_override("font_size", 14)
	st_title.add_theme_color_override("font_color", AppConfig.TEXT_MUTED)
	st_top.add_child(st_title)

	_btn_gate = Button.new()
	_btn_gate.text = "Abrir Arena"
	_btn_gate.add_theme_font_size_override("font_size", 13)
	_btn_gate.pressed.connect(_on_toggle_gate)
	st_top.add_child(_btn_gate)

	var slots_row: HBoxContainer = HBoxContainer.new()
	slots_row.add_theme_constant_override("separation", 8)
	st_vbox.add_child(slots_row)

	for i: int in range(5):
		var slot: PanelContainer = PanelContainer.new()
		slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slot.custom_minimum_size = Vector2(0, 44)
		slot.add_theme_stylebox_override(
			"panel",
			AppConfig.make_panel_style(Color("#FAF4EC"), AppConfig.BORDER_COCOA, 10, 2, 4)
		)
		var slot_lbl: Label = Label.new()
		slot_lbl.text = "#%d" % (i + 1)
		slot_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		slot_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		slot_lbl.add_theme_font_size_override("font_size", 14)
		slot_lbl.add_theme_color_override("font_color", AppConfig.TEXT_MUTED)
		slot.add_child(slot_lbl)
		slots_row.add_child(slot)

	# ZONA INFERIOR: Estacionamiento 3D ortográfico
	var vp_frame: PanelContainer = PanelContainer.new()
	vp_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vp_frame.size_flags_stretch_ratio = 1.25
	vp_frame.add_theme_stylebox_override(
		"panel",
		AppConfig.make_panel_style(Color("#EFE5D6"), AppConfig.BORDER_COCOA, 18, 3, 6)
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

	_status_label = Label.new()
	_status_label.text = "Toca un vehículo 3D abajo para validar bloqueo o salida libre."
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_label.add_theme_font_size_override("font_size", 14)
	root_vbox.add_child(_status_label)

	_perf_overlay = PerfOverlay.new()
	root_vbox.add_child(_perf_overlay)


func _build_3d_parking() -> void:
	_world_root = Node3D.new()
	_subviewport.add_child(_world_root)

	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.size = 9.8
	_camera.look_at_from_position(Vector3(0.0, 11.0, 8.2), Vector3(0.0, 0.0, 0.2), Vector3.UP)
	_camera.current = true
	_world_root.add_child(_camera)

	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.light_color = Color("#FFF4E2")
	sun.light_energy = 0.52
	sun.rotation_degrees = Vector3(-48.0, 36.0, 0.0)
	sun.shadow_enabled = true
	sun.shadow_opacity = 0.58
	sun.shadow_blur = 1.4
	_world_root.add_child(sun)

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

	var floor_mi: MeshInstance3D = MeshInstance3D.new()
	var floor_mesh: BoxMesh = BoxMesh.new()
	floor_mesh.size = Vector3(18.0, 0.2, 14.0)
	floor_mi.mesh = floor_mesh
	floor_mi.position = Vector3(0.0, -0.1, 0.0)
	var floor_mat: StandardMaterial3D = StandardMaterial3D.new()
	floor_mat.albedo_color = Color("#8D7D6C")
	floor_mat.roughness = 0.96
	floor_mi.material_override = floor_mat
	_world_root.add_child(floor_mi)

	var pad_mi: MeshInstance3D = MeshInstance3D.new()
	var pad_mesh: BoxMesh = BoxMesh.new()
	pad_mesh.size = Vector3(8.6, 0.05, 7.6)
	pad_mi.mesh = pad_mesh
	pad_mi.position = Vector3(0.0, 0.02, 0.2)
	var pad_mat: StandardMaterial3D = StandardMaterial3D.new()
	pad_mat.albedo_color = Color("#A89886")
	pad_mat.roughness = 0.96
	pad_mi.material_override = pad_mat
	_world_root.add_child(pad_mi)


func _reset_all() -> void:
	sim = SandSimulation.new(120, 120, 2026001)
	SandArtworkGenerator.populate_pastel_sundae(sim, 2026001)
	sim.drain_rate_per_tick = 10
	_sand_view.texture = renderer.sync_from_simulation(sim, true)
	_update_gate_button()

	for node: Node in vehicle_nodes.values():
		if is_instance_valid(node):
			node.queue_free()
	vehicle_nodes.clear()

	specs = [
		VehicleSpec.new("bus_sky", VehicleSpec.VehicleType.LONG_BUS, AppConfig.COLOR_SKY, Vector2(-0.2, -1.8), Vector2(1.0, 0.0), "Bus Cielo"),
		VehicleSpec.new("minibus_rose", VehicleSpec.VehicleType.MINIBUS, AppConfig.COLOR_STRAWBERRY, Vector2(-0.2, 0.8), Vector2(0.0, -1.0), "Minibús Rosa"),
		VehicleSpec.new("car_mint", VehicleSpec.VehicleType.SMALL_CAR, AppConfig.COLOR_MINT, Vector2(2.6, 0.9), Vector2(0.0, -1.0), "Auto Menta"),
		VehicleSpec.new("car_peach", VehicleSpec.VehicleType.SMALL_CAR, AppConfig.COLOR_PEACH, Vector2(-2.6, 0.8), Vector2(1.0, 0.0), "Auto Durazno"),
	]
	for sp: VehicleSpec in specs:
		var vnode: StylizedVehicle3D = StylizedVehicle3D.new()
		vnode.setup(sp)
		_world_root.add_child(vnode)
		vehicle_nodes[sp.id] = vnode

	_status_label.text = "2D Arena + 3D Vehículos activos en un solo viewport vertical (720×1280)."
	_perf_overlay.update_metrics(sim)


func _process(delta: float) -> void:
	if sim != null:
		sim.advance(delta, 4)
		_sand_view.texture = renderer.sync_from_simulation(sim, false)
		_perf_overlay.update_metrics(sim)

	for sp: VehicleSpec in specs:
		if sp.exited:
			continue
		var vnode: StylizedVehicle3D = vehicle_nodes.get(sp.id, null)
		if vnode != null and vnode.is_moving():
			sp.position += sp.direction.normalized() * sp.speed * delta
			vnode.sync_transform()
			if sp.position.length() > EXIT_LIMIT:
				sp.exited = true
				vnode.sync_transform()


func _on_toggle_gate() -> void:
	if sim == null:
		return
	sim.set_outlet_open(not sim.outlet_open)
	_update_gate_button()


func _update_gate_button() -> void:
	if sim != null and sim.outlet_open:
		_btn_gate.text = "Cerrar Arena"
		_btn_gate.add_theme_stylebox_override("normal", AppConfig.make_button_style(AppConfig.ACCENT_MINT, AppConfig.BORDER_COCOA, 10))
	else:
		_btn_gate.text = "Abrir Arena"
		_btn_gate.add_theme_stylebox_override("normal", AppConfig.make_button_style(AppConfig.ACCENT_ROSE, AppConfig.BORDER_COCOA, 10))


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

	var csize: Vector2 = _viewport_container.size
	var vsize: Vector2 = Vector2(_subviewport.size)
	if csize.x <= 1.0 or csize.y <= 1.0:
		return
	var vp_pos: Vector2 = Vector2(click_pos.x * (vsize.x / csize.x), click_pos.y * (vsize.y / csize.y))
	var ray_orig: Vector3 = _camera.project_ray_origin(vp_pos)
	var ray_dir: Vector3 = _camera.project_ray_normal(vp_pos)
	if absf(ray_dir.y) < 0.0001:
		return
	var t: float = (0.45 - ray_orig.y) / ray_dir.y
	if t < 0.0:
		return
	var hit: Vector3 = ray_orig + ray_dir * t
	var hit_2d: Vector2 = Vector2(hit.x, hit.z)

	for sp: VehicleSpec in specs:
		if sp.exited:
			continue
		var fwd: Vector2 = sp.direction.normalized()
		var right: Vector2 = Vector2(-fwd.y, fwd.x)
		var rel: Vector2 = hit_2d - sp.position
		if absf(rel.dot(fwd)) <= sp.get_length() * 0.5 + 0.25 and absf(rel.dot(right)) <= sp.get_width() * 0.5 + 0.25:
			var vnode: StylizedVehicle3D = vehicle_nodes.get(sp.id, null)
			if vnode == null or vnode.is_moving():
				return
			var check: Dictionary = VehicleBlocker.check_path(sp, specs, 14.0, 0.08)
			if bool(check["blocked"]):
				vnode.trigger_blocked_feedback()
				_status_label.text = "BLOQUEADO: %s bloqueado por %s." % [sp.display_name, str(check["blocker_id"])]
			else:
				vnode.start_moving()
				_status_label.text = "LIBRE: %s avanzando." % sp.display_name
			return
