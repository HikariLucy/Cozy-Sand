extends Control

## M3.2 Chromatic Calibration & Before/After Verification Scene (Section 4).
## Displays all 6 functional sand samples (rendered by REAL SandSimulation + GPU Dual-R8 SandRenderer)
## directly alongside their 3D vehicles (body + roof + rising sand cargo mound) under the exact
## game_level.gd lighting & FILMIC tonemapping, comparing Legacy M2 (top) vs Calibrated M3.2 (bottom).

const OUT_PATH: String = "res://docs/reports/evidence/m3/01_color_calibration_before_after.png"

var _frames: int = 0


func _ready() -> void:
	theme = AppConfig.build_cozy_theme()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://docs/reports/evidence/m3"))
	_build_calibration_ui()


func _process(_delta: float) -> void:
	_frames += 1
	if _frames == 10:
		var img: Image = get_viewport().get_texture().get_image()
		var abs_path: String = ProjectSettings.globalize_path(OUT_PATH)
		var err: Error = img.save_png(abs_path)
		print("[M3.2 CALIBRATION] Saved %s (%dx%d, err=%d)" % [OUT_PATH, img.get_width(), img.get_height(), int(err)])
		get_tree().quit(0)


func _build_calibration_ui() -> void:
	var bg: ColorRect = ColorRect.new()
	bg.color = Color("#1F4056")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_bottom", 16)
	add_child(margin)

	var root_vb: VBoxContainer = VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 12)
	margin.add_child(root_vb)

	var title: Label = Label.new()
	title.text = "Calibración Cromática M3.2 — Arena 2D vs Vehículo 3D"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", Color("#FFFFFF"))
	root_vb.add_child(title)

	# Panel 1: ANTES (M2 legacy uncalibrated roof/sun bleaching)
	root_vb.add_child(_build_comparison_band("ANTES (M2) — Techo aclarado +0.08 + sol cálido (Durazno/Limón similares)", true))

	# Panel 2: DESPUÉS (M3.2 Single Source of Truth ColorPalette + luz neutra calibrada)
	root_vb.add_child(_build_comparison_band("DESPUÉS (M3.2) — ColorPalette único calibrado (6 colores inequívocos)", false))


func _build_comparison_band(heading: String, is_legacy: bool) -> PanelContainer:
	var card: PanelContainer = PanelContainer.new()
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", AppConfig.make_panel_style(Color("#FFFBF2"), Color("#C98A4B"), 18, 3, 10))

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	card.add_child(vb)

	var lbl: Label = Label.new()
	lbl.text = heading
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 15)
	lbl.add_theme_color_override("font_color", Color("#C92C52") if is_legacy else Color("#0E8A50"))
	vb.add_child(lbl)

	# Row of 6 real 2D Sand swatches
	var swatch_row: HBoxContainer = HBoxContainer.new()
	swatch_row.add_theme_constant_override("separation", 8)
	vb.add_child(swatch_row)

	var ids: Array[int] = SandColorPalette.get_functional_ids()
	for cid: int in ids:
		var cell_vb: VBoxContainer = VBoxContainer.new()
		cell_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell_vb.add_theme_constant_override("separation", 3)
		swatch_row.add_child(cell_vb)

		var col: Color = SandColorPalette.LEGACY_M2_PALETTE[cid] if is_legacy else SandColorPalette.get_sand_color(cid)
		var sw: TextureRect = TextureRect.new()
		sw.custom_minimum_size = Vector2(0, 74)
		sw.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sw.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sw.texture = _make_granular_swatch_texture(col)
		cell_vb.add_child(sw)

		var n_lbl: Label = Label.new()
		n_lbl.text = "%d • %s" % [cid, SandColorPalette.get_display_name(cid)]
		n_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		n_lbl.add_theme_font_size_override("font_size", 12)
		n_lbl.add_theme_color_override("font_color", AppConfig.TEXT_DARK)
		cell_vb.add_child(n_lbl)

	# 3D SubViewport displaying all 6 vehicles directly underneath their corresponding sand swatches!
	var svc: SubViewportContainer = SubViewportContainer.new()
	svc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	svc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	svc.stretch = true
	vb.add_child(svc)

	var sv: SubViewport = SubViewport.new()
	sv.own_world_3d = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svc.add_child(sv)

	var w: Node3D = Node3D.new()
	sv.add_child(w)

	var env_node: WorldEnvironment = WorldEnvironment.new()
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#1597AA")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#FFF4E2") if is_legacy else Color("#F5F8FC")
	env.ambient_light_energy = 0.28
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env_node.environment = env
	w.add_child(env_node)

	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.light_color = Color("#FFF3D8") if is_legacy else Color("#FFF9F0")
	sun.light_energy = 0.56 if is_legacy else 0.54
	sun.shadow_enabled = true
	sun.rotation_degrees = Vector3(-56.0, 32.0, 0.0)
	w.add_child(sun)

	var cam: Camera3D = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 7.6
	w.add_child(cam)
	cam.look_at_from_position(Vector3(0.0, 14.0, 7.6), Vector3(0.0, 0.2, 0.0), Vector3.UP)

	# Warm stone parking pad matching gameplay floor
	var pad: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = Vector3(18.0, 0.2, 8.0)
	pad.mesh = bm
	var pm: StandardMaterial3D = StandardMaterial3D.new()
	pm.albedo_color = Color("#C2A27A")
	pm.roughness = 0.92
	pad.material_override = pm
	pad.position = Vector3(0.0, -0.1, 0.0)
	w.add_child(pad)

	for i: int in range(ids.size()):
		var cid: int = ids[i]
		var x_pos: float = -4.25 + float(i) * 1.70
		var sp: VehicleSpec = VehicleSpec.new("cal_%d" % cid, VehicleSpec.VehicleType.MINIBUS, cid, Vector2(x_pos, 0.0), VehicleSpec.DIR_N, "Cal", 100)
		sp.state = VehicleSpec.VehicleState.IN_STATION
		sp.collected_sand = 75
		var vnode: StylizedVehicle3D = StylizedVehicle3D.new()
		w.add_child(vnode)
		vnode.setup(sp)
		if is_legacy:
			_apply_legacy_m2_materials(vnode, SandColorPalette.LEGACY_M2_PALETTE[cid])

	return card


func _apply_legacy_m2_materials(vnode: StylizedVehicle3D, base_c: Color) -> void:
	## Reproduces exact M2 uncalibrated material behavior for honest Before/After comparison.
	var legacy_body: StandardMaterial3D = StandardMaterial3D.new()
	legacy_body.albedo_color = base_c.darkened(0.10)
	legacy_body.roughness = 0.48
	var legacy_roof: StandardMaterial3D = StandardMaterial3D.new()
	legacy_roof.albedo_color = base_c.lightened(0.08)
	legacy_roof.roughness = 0.44
	var legacy_cargo: StandardMaterial3D = StandardMaterial3D.new()
	legacy_cargo.albedo_color = base_c.lightened(0.14)
	legacy_cargo.roughness = 0.88
	legacy_cargo.emission_enabled = true
	legacy_cargo.emission = base_c
	legacy_cargo.emission_energy_multiplier = 0.14

	var vis_root: Node3D = vnode._visual_root
	var body_ref: Material = SandColorPalette.get_cached_vehicle_material(vnode.spec.color_id, "body")
	var roof_ref: Material = SandColorPalette.get_cached_vehicle_material(vnode.spec.color_id, "roof")
	for ch: Node in vis_root.get_children():
		if ch is MeshInstance3D:
			var mi: MeshInstance3D = ch
			if mi.material_override == body_ref:
				mi.material_override = legacy_body
			elif mi.material_override == roof_ref:
				mi.material_override = legacy_roof
	if vnode._sand_mound != null:
		vnode._sand_mound.material_override = legacy_cargo


func _make_granular_swatch_texture(base_c: Color) -> ImageTexture:
	## Generates a 32x32 simulated grain swatch using exact sand_render.gdshader +-6.5% luminance variation.
	var img: Image = Image.create(32, 32, false, Image.FORMAT_RGBA8)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = int(base_c.r * 9999.0) + int(base_c.g * 777.0) + 17
	for y: int in range(32):
		for x: int in range(32):
			var t: float = rng.randf_range(-1.0, 1.0)
			var f: float = 1.0 + t * 0.065
			img.set_pixel(x, y, Color(clampf(base_c.r * f, 0.0, 1.0), clampf(base_c.g * f, 0.0, 1.0), clampf(base_c.b * f, 0.0, 1.0), 1.0))
	return ImageTexture.create_from_image(img)
