extends Control

## Automated real-render M2 visual evidence capture tool (Section 21).
## Captures 15 real 720x1280 OpenGL Compatibility screenshots into docs/reports/evidence/m2/.

const OUT_DIR: String = "res://docs/reports/evidence/m2"

var _stage: int = 0
var _wait_frames: int = 0
var _menu: MainMenu = null
var _game: GameLevel = null
var _showcase: Control = null


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	_advance_stage(0)


func _process(_delta: float) -> void:
	if _wait_frames > 0:
		_wait_frames -= 1
		return
	_run_stage()


func _advance_stage(next_stage: int, wait_f: int = 6) -> void:
	_stage = next_stage
	_wait_frames = wait_f


func _clear_current() -> void:
	if _menu != null:
		_menu.queue_free()
		_menu = null
	if _game != null:
		_game.queue_free()
		_game = null
	if _showcase != null:
		_showcase.queue_free()
		_showcase = null


func _save_shot(filename: String) -> void:
	var img: Image = get_viewport().get_texture().get_image()
	var abs_path: String = ProjectSettings.globalize_path(OUT_DIR + "/" + filename)
	var err: Error = img.save_png(abs_path)
	print("[CAPTURE] %s (%dx%d, err=%d)" % [filename, img.get_width(), img.get_height(), int(err)])


func _run_stage() -> void:
	match _stage:
		0:
			# 01: Main Menu + Camila Tropical Hero
			_clear_current()
			var p: PackedScene = load("res://scenes/main/main.tscn") as PackedScene
			_menu = p.instantiate() as MainMenu
			add_child(_menu)
			_advance_stage(1, 8)
		1:
			_save_shot("01_main_menu_camila.png")
			# Unlock levels temporarily in UI preview so Level Select looks rich
			_menu.save_manager.highest_unlocked_level = 3
			_menu.save_manager.completed_levels = [1, 2]
			_menu.open_levels_modal()
			_advance_stage(2, 6)
		2:
			_save_shot("02_level_select.png")
			_menu.close_all_modals()
			_menu.open_settings_modal()
			_advance_stage(3, 6)
		3:
			_save_shot("03_settings_modal.png")
			# Restore default clean save state
			_menu.save_manager.reset_progress()
			# 04: Close-up 3D Vehicle Types Showcase (Small Car, Minibus, Long Bus + Rising Sand Mound)
			_clear_current()
			_showcase = _build_vehicle_showcase()
			add_child(_showcase)
			_advance_stage(4, 10)
		4:
			_save_shot("04_vehicle_types_3d.png")
			# Instantiate real playable GameLevel for Levels 1..5
			_clear_current()
			var gp: PackedScene = load("res://scenes/gameplay/game_level.tscn") as PackedScene
			_game = gp.instantiate() as GameLevel
			add_child(_game)
			_game.load_level(1)
			_advance_stage(5, 10)
		5:
			_save_shot("05_level_1_fresa.png")
			_game.load_level(2)
			_advance_stage(6, 10)
		6:
			_save_shot("06_level_2_helado.png")
			_game.load_level(3)
			_advance_stage(7, 10)
		7:
			_save_shot("07_level_3_gatito.png")
			_game.load_level(4)
			_advance_stage(8, 10)
		8:
			_save_shot("08_level_4_castillo.png")
			_game.load_level(5)
			_advance_stage(9, 10)
		9:
			_save_shot("09_level_5_cerezas.png")
			# 10: Blocked parking attempt on Level 1 (tap v4_str_mini which is blocked by v1_lem_bus)
			_game.load_level(1)
			_advance_stage(10, 8)
		10:
			var s: PuzzleSession = _game.get_session()
			s.tap_vehicle("v4_str_mini")
			var vn: StylizedVehicle3D = _game._vehicle_nodes.get("v4_str_mini", null)
			if vn != null:
				vn.trigger_blocked_feedback()
			var bn: StylizedVehicle3D = _game._vehicle_nodes.get("v1_lem_bus", null)
			if bn != null:
				bn.trigger_pop_feedback()
			_advance_stage(11, 3)
		11:
			_save_shot("10_blocked_parking.png")
			# 11: Vehicle visibly exiting onto boardwalk road!
			var s: PuzzleSession = _game.get_session()
			s.tap_vehicle("v1_lem_bus")
			for _i: int in range(16):
				s.step_fixed(1.0 / 30.0)
			_game._sync_3d_vehicles()
			_advance_stage(12, 3)
		12:
			_save_shot("11_vehicle_exiting_road.png")
			# 12: Station partially occupied + active selective collection streams + rising sand mounds!
			var s: PuzzleSession = _game.get_session()
			s.tap_vehicle("v2_pch_mini")
			s.tap_vehicle("v10_sky_bus")
			for _i: int in range(72):
				s.step_fixed(1.0 / 30.0)
				_game._spawn_sand_streams()
				_game._stream_overlay.step_particles(1.0 / 60.0)
			_game._sync_3d_vehicles()
			_game.renderer.apply_to_texture_rect(_game._sand_rect, s.sim, true)
			_game._update_hud_and_bays()
			_advance_stage(13, 3)
		13:
			_save_shot("12_station_collecting_streams.png")
			# 13 & 14: Saturated station -> genuine Defeat with Camila!
			_game.load_level(1)
			var d_data: Dictionary = LevelCatalog.build_level(1)
			var trap: Array = d_data["defeat_sequence"]
			var ds: PuzzleSession = _game.get_session()
			var tidx: int = 0
			for _t: int in range(100):
				if tidx < trap.size():
					var r: Dictionary = ds.tap_vehicle(str(trap[tidx]))
					if bool(r["ok"]):
						tidx += 1
				ds.step_fixed(1.0 / 30.0)
				if ds.get_occupied_slot_count() == 5 and ds.state == PuzzleSession.SessionState.PLAYING:
					break
			_game._sync_3d_vehicles()
			_game.renderer.apply_to_texture_rect(_game._sand_rect, ds.sim, true)
			_game._update_hud_and_bays()
			_advance_stage(14, 3)
		14:
			_save_shot("13_station_saturated.png")
			var ds: PuzzleSession = _game.get_session()
			for _t: int in range(120):
				ds.step_fixed(1.0 / 30.0)
				if ds.state == PuzzleSession.SessionState.DEFEAT:
					break
			_game._process_session_events()
			_advance_stage(15, 5)
		15:
			_save_shot("14_defeat_camila.png")
			# 15: Full real Victory on Level 1 with Camila + completed artwork souvenir!
			_game.load_level(1)
			var v_data: Dictionary = LevelCatalog.build_level(1)
			var sol: Array = v_data["solution_sequence"]
			var vs: PuzzleSession = _game.get_session()
			var vidx: int = 0
			for _t: int in range(1500):
				if vidx < sol.size():
					var r: Dictionary = vs.tap_vehicle(str(sol[vidx]))
					if bool(r["ok"]):
						vidx += 1
				vs.step_fixed(1.0 / 30.0)
				if vs.state == PuzzleSession.SessionState.VICTORY:
					break
			_game._sync_3d_vehicles()
			_game.renderer.apply_to_texture_rect(_game._sand_rect, vs.sim, true)
			_game._process_session_events()
			_game.save_manager.reset_progress()
			_advance_stage(16, 6)
		16:
			_save_shot("15_victory_camila.png")
			print("=== M2 Visual Evidence Capture Complete (15/15 PNGs) ===")
			get_tree().quit(0)


func _build_vehicle_showcase() -> Control:
	var root: Control = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var bg: ColorRect = ColorRect.new()
	bg.color = Color("#5CD5F7")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)

	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_top", 28)
	margin.add_theme_constant_override("margin_bottom", 24)
	root.add_child(margin)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	margin.add_child(vb)

	var header: PanelContainer = PanelContainer.new()
	header.add_theme_stylebox_override("panel", AppConfig.make_panel_style(AppConfig.SURFACE_CARD, AppConfig.WOOD_FRAME, 22, 3, 14))
	vb.add_child(header)
	var h_lbl: Label = Label.new()
	h_lbl.text = "Vehículos 3D de Juguete — Cozy Sand Summer\nAuto Pequeño • Minibús • Bus Largo (con carga de arena 3D)"
	h_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h_lbl.add_theme_font_size_override("font_size", 20)
	h_lbl.add_theme_color_override("font_color", AppConfig.TEXT_DARK)
	header.add_child(h_lbl)

	var vp_frame: PanelContainer = PanelContainer.new()
	vp_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vp_frame.add_theme_stylebox_override("panel", AppConfig.make_panel_style(AppConfig.OCEAN_TURQUOISE, Color("#FFFFFF"), 24, 4, 6))
	vb.add_child(vp_frame)

	var svc: SubViewportContainer = SubViewportContainer.new()
	svc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	svc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	svc.stretch = true
	vp_frame.add_child(svc)

	var sv: SubViewport = SubViewport.new()
	sv.own_world_3d = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	sv.msaa_3d = Viewport.MSAA_2X
	svc.add_child(sv)

	var w: Node3D = Node3D.new()
	sv.add_child(w)

	var env_node: WorldEnvironment = WorldEnvironment.new()
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#24B9CB")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#FFF4E2")
	env.ambient_light_energy = 0.30
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env_node.environment = env
	w.add_child(env_node)

	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.light_color = Color("#FFF3D8")
	sun.light_energy = 0.58
	sun.shadow_enabled = true
	sun.rotation_degrees = Vector3(-48.0, 38.0, 0.0)
	w.add_child(sun)

	var cam: Camera3D = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 9.0
	w.add_child(cam)
	cam.look_at_from_position(Vector3(6.4, 6.8, 7.2), Vector3(-0.35, 0.35, 0.25), Vector3.UP)

	var floor_mi: MeshInstance3D = MeshInstance3D.new()
	var fbox: BoxMesh = BoxMesh.new()
	fbox.size = Vector3(16.0, 0.2, 16.0)
	floor_mi.mesh = fbox
	var fmat: StandardMaterial3D = StandardMaterial3D.new()
	fmat.albedo_color = Color("#CCA360")
	fmat.roughness = 0.92
	floor_mi.material_override = fmat
	floor_mi.position = Vector3(0.0, -0.1, 0.0)
	w.add_child(floor_mi)

	# 1. Small Car (Strawberry) facing SE
	var s1: VehicleSpec = VehicleSpec.new("show_car", VehicleSpec.VehicleType.SMALL_CAR, AppConfig.COLOR_STRAWBERRY, Vector2(-1.6, -2.0), VehicleSpec.DIR_E)
	var v1: StylizedVehicle3D = StylizedVehicle3D.new()
	w.add_child(v1)
	v1.setup(s1)

	# 2. Minibus (Sky) facing E
	var s2: VehicleSpec = VehicleSpec.new("show_mini", VehicleSpec.VehicleType.MINIBUS, AppConfig.COLOR_SKY, Vector2(0.0, 0.2), VehicleSpec.DIR_E)
	var v2: StylizedVehicle3D = StylizedVehicle3D.new()
	w.add_child(v2)
	v2.setup(s2)

	# 3. Long Bus (Lemon) in station collecting 78% sand cargo!
	var s3: VehicleSpec = VehicleSpec.new("show_bus", VehicleSpec.VehicleType.LONG_BUS, AppConfig.COLOR_LEMON, Vector2(0.2, 2.4), VehicleSpec.DIR_E, "Bus", 1000)
	s3.state = VehicleSpec.VehicleState.IN_STATION
	s3.collected_sand = 780
	var v3: StylizedVehicle3D = StylizedVehicle3D.new()
	w.add_child(v3)
	v3.setup(s3)

	return root
