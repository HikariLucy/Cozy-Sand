extends Control

## Internal Visual Level Editor for Cozy Sand (M4.4).
## Strictly separated from normal player flow (launched only from Ajustes -> Opciones de desarrollo).
## Supports:
## - Create, delete, move, and rotate (8 orientations) vehicles on a live top-down parking yard.
## - Modify vehicle class (Auto / Minibús / Bus), calibrated color (1..6), and capacity (+ auto-calibration).
## - Import original PNG images and quantize them into 6-color granular sand artworks.
## - Live granular artwork preview + per-color grain vs vehicle capacity audit.
## - Visual blocking dependency arrows (VehicleBlocker) & live LevelValidator feedback.
## - One-click PuzzleSolver execution + step-by-step playback on a real PuzzleSession!
## - DifficultyAnalyzer metrics readout + Save / Duplicate / Export JSON (Schema v2).

const MAIN_MENU_SCENE: String = "res://scenes/main/main_menu.tscn"
const CUSTOM_LEVELS_DIR: String = "user://custom_levels"

var current_level: Dictionary = {}
var selected_vehicle_idx: int = -1
var show_dependencies: bool = true
var add_mode: bool = false

# Live preview & playback state
var preview_sim: SandSimulation = null
var preview_renderer: SandRenderer = null
var playback_session: PuzzleSession = null
var playback_moves: Array[String] = []
var playback_step_idx: int = 0
var playback_active: bool = false
var playback_auto: bool = false
var _playback_accum: float = 0.0

var last_validation: Dictionary = {}
var last_solver_result: Dictionary = {}
var last_difficulty: Dictionary = {}

# UI controls
var _level_select: OptionButton = null
var _artwork_select: OptionButton = null
var _status_lbl: Label = null
var _counts_lbl: Label = null
var _selected_lbl: Label = null
var _solver_lbl: Label = null
var _diff_lbl: Label = null
var _sand_preview_rect: TextureRect = null
var _lot_canvas: _EditorLotCanvas = null
var _file_dialog: FileDialog = null
var _export_dialog: FileDialog = null
var _add_mode_btn: Button = null
var _deps_btn: Button = null


func _ready() -> void:
	theme = AppConfig.build_cozy_theme()
	_build_ui()
	load_campaign_level(1)


func _build_ui() -> void:
	var bg: ColorRect = ColorRect.new()
	bg.color = Color("#F5E8D0")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	AppConfig.apply_safe_area_margins(margin, 10)
	add_child(margin)

	var root_vb: VBoxContainer = VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 6)
	margin.add_child(root_vb)

	# 1. Top Header & File Operations
	var top_bar: HBoxContainer = HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 6)
	root_vb.add_child(top_bar)

	var back_btn: Button = _make_small_btn("← Menú", AppConfig.WOOD_FRAME, Color.WHITE)
	back_btn.pressed.connect(func() -> void: get_tree().change_scene_to_file(MAIN_MENU_SCENE))
	top_bar.add_child(back_btn)

	var title_lbl: Label = Label.new()
	title_lbl.text = "Editor de Niveles M4"
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.add_theme_font_size_override("font_size", 18)
	title_lbl.add_theme_color_override("font_color", AppConfig.TEXT_DARK)
	top_bar.add_child(title_lbl)

	var dup_btn: Button = _make_small_btn("Duplicar", SandColorPalette.get_sand_color(AppConfig.COLOR_SKY), Color.WHITE)
	dup_btn.pressed.connect(duplicate_current_level)
	top_bar.add_child(dup_btn)

	var save_btn: Button = _make_small_btn("Guardar", SandColorPalette.get_sand_color(AppConfig.COLOR_MINT), Color.WHITE)
	save_btn.pressed.connect(func() -> void:
		var path: String = "%s/%s.json" % [CUSTOM_LEVELS_DIR, str(current_level.get("level_id", "custom"))]
		var ok: bool = save_current_json(path)
		_set_status("Guardado JSON: %s" % path if ok else "Error guardando JSON")
	)
	top_bar.add_child(save_btn)

	var exp_btn: Button = _make_small_btn("Exportar", AppConfig.ACCENT_PEACH, Color.WHITE)
	exp_btn.pressed.connect(func() -> void:
		if _export_dialog != null:
			_export_dialog.current_file = "%s.json" % str(current_level.get("level_id", "custom"))
			_export_dialog.popup_centered(Vector2i(580, 440))
	)
	top_bar.add_child(exp_btn)

	# 2. Campaign Level / Artwork Selector + PNG Import + Assisted Generator
	var row2: HBoxContainer = HBoxContainer.new()
	row2.add_theme_constant_override("separation", 6)
	root_vb.add_child(row2)

	_level_select = OptionButton.new()
	_level_select.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_level_select.clip_text = true
	_level_select.custom_minimum_size = Vector2(120, 36)
	for s: Dictionary in LevelCatalog.get_level_summaries():
		_level_select.add_item("N%02d: %s" % [int(s["index"]), str(s["name"])], int(s["index"]))
	_level_select.item_selected.connect(func(idx: int) -> void:
		load_campaign_level(_level_select.get_item_id(idx))
	)
	row2.add_child(_level_select)

	_artwork_select = OptionButton.new()
	_artwork_select.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_artwork_select.clip_text = true
	_artwork_select.custom_minimum_size = Vector2(120, 36)
	var art_keys: Array[String] = _get_all_artwork_keys()
	for ak: String in art_keys:
		_artwork_select.add_item(ak)
	_artwork_select.item_selected.connect(func(idx: int) -> void:
		var key: String = _artwork_select.get_item_text(idx)
		current_level["artwork_key"] = key
		current_level["artwork_rle"] = ""
		_refresh_artwork_and_validation(true)
	)
	row2.add_child(_artwork_select)

	var png_btn: Button = _make_small_btn("Importar PNG", SandColorPalette.get_sand_color(AppConfig.COLOR_LAVENDER), Color.WHITE)
	png_btn.pressed.connect(func() -> void:
		if _file_dialog != null:
			_file_dialog.popup_centered(Vector2i(580, 440))
	)
	row2.add_child(png_btn)

	var gen_btn: Button = _make_small_btn("Generar", AppConfig.ACCENT_LEMON, AppConfig.TEXT_DARK)
	gen_btn.pressed.connect(_on_generate_candidate)
	row2.add_child(gen_btn)

	# 3. Granular Preview + Per-Color Grain/Capacity Audit Panel
	var preview_card: PanelContainer = PanelContainer.new()
	preview_card.add_theme_stylebox_override("panel", AppConfig.make_panel_style(Color("#FFFDF7"), AppConfig.WOOD_FRAME, 14, 2, 8))
	root_vb.add_child(preview_card)

	var prev_hb: HBoxContainer = HBoxContainer.new()
	prev_hb.add_theme_constant_override("separation", 10)
	preview_card.add_child(prev_hb)

	var frame_box: PanelContainer = PanelContainer.new()
	frame_box.custom_minimum_size = Vector2(164, 164)
	frame_box.add_theme_stylebox_override("panel", AppConfig.make_panel_style(Color("#3C271B"), AppConfig.WOOD_DARK, 10, 2, 4))
	prev_hb.add_child(frame_box)

	_sand_preview_rect = TextureRect.new()
	_sand_preview_rect.custom_minimum_size = Vector2(152, 152)
	_sand_preview_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sand_preview_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_sand_preview_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	frame_box.add_child(_sand_preview_rect)

	var audit_vb: VBoxContainer = VBoxContainer.new()
	audit_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	audit_vb.add_theme_constant_override("separation", 4)
	prev_hb.add_child(audit_vb)

	_status_lbl = Label.new()
	_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_lbl.add_theme_font_size_override("font_size", 13)
	audit_vb.add_child(_status_lbl)

	_counts_lbl = Label.new()
	_counts_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_counts_lbl.add_theme_font_size_override("font_size", 12)
	_counts_lbl.add_theme_color_override("font_color", AppConfig.TEXT_DARK)
	audit_vb.add_child(_counts_lbl)

	var cal_btn: Button = _make_small_btn("Auto-Calibrar Capacidades", SandColorPalette.get_sand_color(AppConfig.COLOR_MINT), Color.WHITE)
	cal_btn.pressed.connect(func() -> void:
		auto_calibrate_capacities()
	)
	audit_vb.add_child(cal_btn)

	# 4. Interactive Top-Down Parking Lot & Dependency Canvas
	var canvas_card: PanelContainer = PanelContainer.new()
	canvas_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	canvas_card.custom_minimum_size = Vector2(0, 440)
	canvas_card.add_theme_stylebox_override("panel", AppConfig.make_panel_style(Color("#E6D5B4"), AppConfig.BORDER_COCOA, 14, 2, 6))
	root_vb.add_child(canvas_card)

	_lot_canvas = _EditorLotCanvas.new()
	_lot_canvas.editor_ref = self
	_lot_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	canvas_card.add_child(_lot_canvas)

	# 5. Vehicle Editing Toolbar (Create / Delete / Move / Rotate / Class / Color / Capacity)
	var tool_card: PanelContainer = PanelContainer.new()
	tool_card.add_theme_stylebox_override("panel", AppConfig.make_panel_style(Color("#FFFDF7"), AppConfig.BORDER_COCOA, 14, 2, 8))
	root_vb.add_child(tool_card)

	var tool_vb: VBoxContainer = VBoxContainer.new()
	tool_vb.add_theme_constant_override("separation", 6)
	tool_card.add_child(tool_vb)

	_selected_lbl = Label.new()
	_selected_lbl.text = "Selecciona un vehículo en el mapa o activa 'Añadir'"
	_selected_lbl.add_theme_font_size_override("font_size", 13)
	tool_vb.add_child(_selected_lbl)

	var edit_row1: HBoxContainer = HBoxContainer.new()
	edit_row1.add_theme_constant_override("separation", 5)
	tool_vb.add_child(edit_row1)

	_add_mode_btn = _make_small_btn("+ Añadir", SandColorPalette.get_sand_color(AppConfig.COLOR_SKY), Color.WHITE)
	_add_mode_btn.pressed.connect(func() -> void:
		add_mode = not add_mode
		_add_mode_btn.text = "✓ Modo Añadir" if add_mode else "+ Añadir"
	)
	edit_row1.add_child(_add_mode_btn)

	var del_btn: Button = _make_small_btn("Eliminar", SandColorPalette.get_sand_color(AppConfig.COLOR_STRAWBERRY), Color.WHITE)
	del_btn.pressed.connect(delete_selected_vehicle)
	edit_row1.add_child(del_btn)

	var rot_btn: Button = _make_small_btn("Rotar 45°", AppConfig.ACCENT_LEMON, AppConfig.TEXT_DARK)
	rot_btn.pressed.connect(rotate_selected_vehicle)
	edit_row1.add_child(rot_btn)

	var cls_btn: Button = _make_small_btn("Clase", SandColorPalette.get_sand_color(AppConfig.COLOR_PEACH), Color.WHITE)
	cls_btn.pressed.connect(cycle_selected_class)
	edit_row1.add_child(cls_btn)

	var col_btn: Button = _make_small_btn("Color", SandColorPalette.get_sand_color(AppConfig.COLOR_LAVENDER), Color.WHITE)
	col_btn.pressed.connect(cycle_selected_color)
	edit_row1.add_child(col_btn)

	_deps_btn = _make_small_btn("Bloqueos: ON", AppConfig.WOOD_FRAME, Color.WHITE)
	_deps_btn.pressed.connect(func() -> void:
		show_dependencies = not show_dependencies
		_deps_btn.text = "Bloqueos: ON" if show_dependencies else "Bloqueos: OFF"
		_lot_canvas.queue_redraw()
	)
	edit_row1.add_child(_deps_btn)

	var edit_row2: HBoxContainer = HBoxContainer.new()
	edit_row2.add_theme_constant_override("separation", 5)
	tool_vb.add_child(edit_row2)

	for mv: Dictionary in [
		{"lbl": "← X", "d": Vector2(-0.25, 0.0)},
		{"lbl": "X →", "d": Vector2(0.25, 0.0)},
		{"lbl": "↑ Z", "d": Vector2(0.0, -0.25)},
		{"lbl": "Z ↓", "d": Vector2(0.0, 0.25)},
	]:
		var b: Button = _make_small_btn(str(mv["lbl"]), Color("#EFE1C8"), AppConfig.TEXT_DARK)
		var dv: Vector2 = mv["d"]
		b.pressed.connect(func() -> void: nudge_selected_vehicle(dv))
		edit_row2.add_child(b)

	var cap_minus: Button = _make_small_btn("Cap -50", Color("#EFE1C8"), AppConfig.TEXT_DARK)
	cap_minus.pressed.connect(func() -> void: adjust_selected_capacity(-50))
	edit_row2.add_child(cap_minus)

	var cap_plus: Button = _make_small_btn("Cap +50", Color("#EFE1C8"), AppConfig.TEXT_DARK)
	cap_plus.pressed.connect(func() -> void: adjust_selected_capacity(50))
	edit_row2.add_child(cap_plus)

	# 6. Solver, Step-by-Step Playback & Difficulty Bar
	var intel_card: PanelContainer = PanelContainer.new()
	intel_card.add_theme_stylebox_override("panel", AppConfig.make_panel_style(Color("#FFF7E6"), AppConfig.OCEAN_TURQUOISE, 14, 2, 8))
	root_vb.add_child(intel_card)

	var intel_vb: VBoxContainer = VBoxContainer.new()
	intel_vb.add_theme_constant_override("separation", 5)
	intel_card.add_child(intel_vb)

	var intel_row: HBoxContainer = HBoxContainer.new()
	intel_row.add_theme_constant_override("separation", 6)
	intel_vb.add_child(intel_row)

	var solve_btn: Button = _make_small_btn("Resolver (Solver)", SandColorPalette.get_sand_color(AppConfig.COLOR_SKY), Color.WHITE)
	solve_btn.pressed.connect(run_solver_now)
	intel_row.add_child(solve_btn)

	var step_btn: Button = _make_small_btn("Paso ►", SandColorPalette.get_sand_color(AppConfig.COLOR_MINT), Color.WHITE)
	step_btn.pressed.connect(step_solution_forward)
	intel_row.add_child(step_btn)

	var auto_btn: Button = _make_small_btn("▶ Auto", AppConfig.ACCENT_PEACH, Color.WHITE)
	auto_btn.pressed.connect(func() -> void:
		if not playback_active:
			start_solution_playback()
		playback_auto = not playback_auto
	)
	intel_row.add_child(auto_btn)

	var rst_pb_btn: Button = _make_small_btn("↺ Reset", AppConfig.WOOD_FRAME, Color.WHITE)
	rst_pb_btn.pressed.connect(stop_solution_playback)
	intel_row.add_child(rst_pb_btn)

	var diff_btn: Button = _make_small_btn("Dificultad", SandColorPalette.get_sand_color(AppConfig.COLOR_LAVENDER), Color.WHITE)
	diff_btn.pressed.connect(run_difficulty_now)
	intel_row.add_child(diff_btn)

	_solver_lbl = Label.new()
	_solver_lbl.text = "Solver: listo para ejecutar"
	_solver_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_solver_lbl.add_theme_font_size_override("font_size", 12)
	intel_vb.add_child(_solver_lbl)

	_diff_lbl = Label.new()
	_diff_lbl.text = "Dificultad: pulsa 'Dificultad' para analizar métricas"
	_diff_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_diff_lbl.add_theme_font_size_override("font_size", 12)
	intel_vb.add_child(_diff_lbl)

	# File dialogs for PNG import & JSON export
	_file_dialog = FileDialog.new()
	_file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_file_dialog.filters = PackedStringArray(["*.png, *.jpg, *.jpeg ; Imágenes"])
	_file_dialog.file_selected.connect(func(p: String) -> void:
		import_png_file(p)
	)
	add_child(_file_dialog)

	_export_dialog = FileDialog.new()
	_export_dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE
	_export_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_export_dialog.filters = PackedStringArray(["*.json ; Cozy Sand Level JSON v2"])
	_export_dialog.file_selected.connect(func(p: String) -> void:
		var ok: bool = save_current_json(p)
		_set_status("Exportado JSON: %s" % p if ok else "Error exportando JSON")
	)
	add_child(_export_dialog)


func _make_small_btn(txt: String, bg: Color, fg: Color) -> Button:
	var btn: Button = Button.new()
	btn.text = txt
	btn.custom_minimum_size = Vector2(0, 34)
	btn.add_theme_font_size_override("font_size", 12)
	AppConfig.style_juicy_button(btn, bg, fg, 10, 3)
	for st_name: String in ["normal", "hover", "pressed", "focus"]:
		var sb: StyleBoxFlat = btn.get_theme_stylebox(st_name) as StyleBoxFlat
		if sb != null:
			sb.content_margin_left = 8
			sb.content_margin_right = 8
	return btn


func _get_all_artwork_keys() -> Array[String]:
	var keys: Array[String] = []
	for s: Dictionary in LevelCatalog.get_level_summaries():
		var k: String = str(s["artwork_key"])
		if not keys.has(k):
			keys.append(k)
	for m1: Dictionary in SandArtworkGenerator.get_m1_artwork_catalog():
		var k2: String = str(m1["key"])
		if not keys.has(k2):
			keys.append(k2)
	return keys


func load_campaign_level(level_number: int) -> void:
	stop_solution_playback()
	current_level = LevelCatalog.build_level(level_number)
	selected_vehicle_idx = 0 if not (current_level["vehicles"] as Array).is_empty() else -1
	last_solver_result.clear()
	last_difficulty.clear()
	if _level_select != null:
		for i: int in range(_level_select.item_count):
			if _level_select.get_item_id(i) == level_number:
				_level_select.select(i)
				break
	if _artwork_select != null:
		var ak: String = str(current_level.get("artwork_key", ""))
		for i: int in range(_artwork_select.item_count):
			if _artwork_select.get_item_text(i) == ak:
				_artwork_select.select(i)
				break
	_refresh_artwork_and_validation(false)
	_sync_solver_label_from_level()


func duplicate_current_level() -> void:
	stop_solution_playback()
	current_level = current_level.duplicate(true)
	current_level["level_id"] = str(current_level.get("level_id", "custom")) + "_copy"
	current_level["display_name"] = str(current_level.get("display_name", "Nivel")) + " (Copia)"
	current_level["level_index"] = 0
	_set_status("Nivel duplicado: %s" % str(current_level["level_id"]))
	_refresh_artwork_and_validation(false)


func save_current_json(path: String) -> bool:
	return LevelSchema.save_level_json(current_level, path)


func import_png_file(path: String) -> bool:
	var img: Image = Image.new()
	var err: Error = img.load(path)
	if err != OK:
		_set_status("Error cargando imagen: %s" % path)
		return false
	return import_image(img, path.get_file().get_basename())


func import_image(img: Image, label_name: String = "png_custom") -> bool:
	var w: int = int(current_level.get("sim_width", 96))
	var h: int = int(current_level.get("sim_height", 96))
	var q: Dictionary = LevelSchema.quantize_image_to_sand(img, w, h, 2)
	if not bool(q.get("ok", false)):
		_set_status("Error cuantizando PNG")
		return false
	current_level["artwork_key"] = "png_" + label_name
	current_level["artwork_rle"] = str(q["rle"])
	_set_status("PNG importado (%d granos cuantizados a 6 colores)" % int(q["total_particles"]))
	_refresh_artwork_and_validation(true)
	return true


func auto_calibrate_capacities() -> void:
	if preview_sim == null:
		return
	var v_list: Array[Dictionary] = []
	v_list.assign(current_level.get("vehicles", []))
	LevelGenerator.calibrate_exact_capacities(v_list, preview_sim)
	current_level["vehicles"] = v_list
	_refresh_artwork_and_validation(false)


func create_vehicle_at(world_pos: Vector2) -> void:
	var v_list: Array = current_level.get("vehicles", [])
	var next_id: String = "ed_v_%02d" % (v_list.size() + 1)
	v_list.append({
		"id": next_id,
		"type": int(VehicleSpec.VehicleType.SMALL_CAR),
		"color": AppConfig.COLOR_STRAWBERRY,
		"pos": Vector2(snappedf(world_pos.x, 0.25), snappedf(world_pos.y, 0.25)),
		"dir": VehicleSpec.DIR_N,
		"dir_key": "N",
		"capacity": 150,
	})
	selected_vehicle_idx = v_list.size() - 1
	_refresh_artwork_and_validation(false)


func delete_selected_vehicle() -> void:
	var v_list: Array = current_level.get("vehicles", [])
	if selected_vehicle_idx < 0 or selected_vehicle_idx >= v_list.size():
		return
	v_list.remove_at(selected_vehicle_idx)
	selected_vehicle_idx = mini(selected_vehicle_idx, v_list.size() - 1)
	_refresh_artwork_and_validation(false)


func rotate_selected_vehicle() -> void:
	var v: Dictionary = _get_selected_vehicle()
	if v.is_empty():
		return
	var cur_key: String = str(v.get("dir_key", LevelSchema.dir_to_key(LevelSchema._parse_vec2(v.get("dir", VehicleSpec.DIR_N)))))
	var idx: int = LevelSchema.VALID_DIR_KEYS.find(cur_key)
	var next_key: String = LevelSchema.VALID_DIR_KEYS[(idx + 1) % LevelSchema.VALID_DIR_KEYS.size()]
	v["dir_key"] = next_key
	v["dir"] = VehicleSpec.dir_from_key(next_key)
	_refresh_artwork_and_validation(false)


func cycle_selected_class() -> void:
	var v: Dictionary = _get_selected_vehicle()
	if v.is_empty():
		return
	v["type"] = (int(v["type"]) + 1) % 3
	_refresh_artwork_and_validation(false)


func cycle_selected_color() -> void:
	var v: Dictionary = _get_selected_vehicle()
	if v.is_empty():
		return
	v["color"] = (int(v["color"]) % 6) + 1
	_refresh_artwork_and_validation(false)


func nudge_selected_vehicle(delta_pos: Vector2) -> void:
	var v: Dictionary = _get_selected_vehicle()
	if v.is_empty():
		return
	var p: Vector2 = LevelSchema._parse_vec2(v["pos"]) + delta_pos
	p.x = clampf(snappedf(p.x, 0.05), -6.5, 6.5)
	p.y = clampf(snappedf(p.y, 0.05), -2.5, 8.0)
	v["pos"] = p
	_refresh_artwork_and_validation(false)


func adjust_selected_capacity(delta_cap: int) -> void:
	var v: Dictionary = _get_selected_vehicle()
	if v.is_empty():
		return
	v["capacity"] = maxi(10, int(v.get("capacity", 100)) + delta_cap)
	_refresh_artwork_and_validation(false)


func _get_selected_vehicle() -> Dictionary:
	var v_list: Array = current_level.get("vehicles", [])
	if selected_vehicle_idx < 0 or selected_vehicle_idx >= v_list.size():
		return {}
	return v_list[selected_vehicle_idx]


func run_solver_now() -> Dictionary:
	stop_solution_playback()
	last_solver_result = PuzzleSolver.solve_level(current_level, 350, 10000, true)
	var st_name: String = str(last_solver_result["status_name"])
	if int(last_solver_result["status"]) == PuzzleSolver.SolverStatus.SOLVED:
		var sol: Array[String] = []
		for s: Variant in last_solver_result["solution"]:
			sol.append(str(s))
		current_level["solution_sequence"] = sol
		current_level["verified_solutions"] = [sol.duplicate()]
		playback_moves = sol.duplicate()
		var ver: Dictionary = last_solver_result.get("real_verification", {})
		if _solver_lbl != null:
			_solver_lbl.text = "Solver: SOLVED (%d pasos, %d nodos, %.0f ms) | Real: col=%d, stall=%d" % [
				sol.size(),
				int(last_solver_result["nodes_expanded"]),
				float(last_solver_result["elapsed_ms"]),
				int(ver.get("collisions", 0)),
				int(ver.get("technical_stalls", 0)),
			]
	else:
		if _solver_lbl != null:
			_solver_lbl.text = "Solver: %s (%d nodos, %.0f ms) — %s" % [
				st_name,
				int(last_solver_result["nodes_expanded"]),
				float(last_solver_result["elapsed_ms"]),
				str(last_solver_result.get("reason", "")),
			]
	return last_solver_result


func run_difficulty_now() -> Dictionary:
	last_difficulty = DifficultyAnalyzer.analyze_level(current_level, 10, last_solver_result)
	current_level["difficulty_tier"] = str(last_difficulty["tier"])
	current_level["difficulty_metrics"] = last_difficulty
	if _diff_lbl != null:
		_diff_lbl.text = "Dificultad: %s (%.1f/100) | Dep max: %d | Bahías pico: %d/5 | Azar: %.0f%% vs Solver: %.0f%%" % [
			str(last_difficulty["tier"]),
			float(last_difficulty["score"]),
			int(last_difficulty["max_dependency_depth"]),
			int(last_difficulty["peak_station_pressure"]),
			float(last_difficulty["random_win_rate"]) * 100.0,
			float(last_difficulty["heuristic_win_rate"]) * 100.0,
		]
	return last_difficulty


func _on_generate_candidate() -> void:
	var res: Dictionary = LevelGenerator.generate_verified_level({
		"level_id": "gen_%s_%d" % [str(current_level.get("artwork_key", "cupcake")), Time.get_ticks_msec() % 10000],
		"display_name": "Candidato Generado",
		"artwork_key": str(current_level.get("artwork_key", SandArtworkGenerator.ARTWORK_CUPCAKE)),
		"artwork_rle": str(current_level.get("artwork_rle", "")),
		"rng_seed": int(current_level.get("rng_seed", 2026500)) + 17,
		"target_vehicles": 14,
		"allow_diagonals": true,
		"max_attempts": 5,
		"random_trials": 6,
	})
	if bool(res.get("ok", false)):
		current_level = res["level_data"]
		last_solver_result = res["solver"]
		last_difficulty = res["difficulty"]
		selected_vehicle_idx = 0
		_refresh_artwork_and_validation(false)
		_sync_solver_label_from_level()
		_set_status("Candidato verificado generado en %d intento(s)" % int(res["attempts_used"]))
	else:
		_set_status("Generador no halló candidato: %s" % str(res.get("reason", "")))


func start_solution_playback() -> void:
	playback_moves.clear()
	var seq: Variant = current_level.get("solution_sequence", [])
	if seq is Array:
		for s: Variant in seq:
			playback_moves.append(str(s))
	if playback_moves.is_empty():
		run_solver_now()
	if playback_moves.is_empty():
		return
	playback_session = PuzzleSession.new()
	playback_session.setup_level(current_level)
	playback_step_idx = 0
	playback_active = true
	playback_auto = false
	_sync_preview_from_sim(playback_session.sim)
	if _lot_canvas != null:
		_lot_canvas.queue_redraw()


func step_solution_forward() -> bool:
	if not playback_active or playback_session == null:
		start_solution_playback()
	if playback_session == null or playback_step_idx >= playback_moves.size():
		return false

	var vid: String = playback_moves[playback_step_idx]
	var tapped: bool = false
	for _t: int in range(600):
		if playback_session.state != PuzzleSession.SessionState.PLAYING:
			break
		if not tapped:
			var r: Dictionary = playback_session.tap_vehicle(vid)
			if bool(r["ok"]):
				tapped = true
				playback_step_idx += 1
		playback_session.step_fixed(1.0 / 30.0)
		if tapped and not playback_session._has_vehicle_in_transit() and playback_session.sim.active_particles == 0 and playback_session.sim.active_chunks == 0:
			break

	_sync_preview_from_sim(playback_session.sim)
	if _solver_lbl != null:
		_solver_lbl.text = "Reproducción paso %d/%d (%s) | Granos: %d | Estado: %s" % [
			playback_step_idx,
			playback_moves.size(),
			vid,
			playback_session.sim.total_particles,
			"VICTORIA" if playback_session.state == PuzzleSession.SessionState.VICTORY else ("DERROTA" if playback_session.state == PuzzleSession.SessionState.DEFEAT else "EN CURSO"),
		]
	if _lot_canvas != null:
		_lot_canvas.queue_redraw()
	return tapped


func stop_solution_playback() -> void:
	playback_active = false
	playback_auto = false
	playback_session = null
	playback_step_idx = 0
	if preview_sim != null:
		_sync_preview_from_sim(preview_sim)
	if _lot_canvas != null:
		_lot_canvas.queue_redraw()


func _process(delta: float) -> void:
	if playback_active and playback_auto and playback_session != null:
		_playback_accum += delta
		if _playback_accum >= 0.45:
			_playback_accum = 0.0
			if not step_solution_forward():
				playback_auto = false


func _refresh_artwork_and_validation(recalibrate: bool) -> void:
	var w: int = int(current_level.get("sim_width", 96))
	var h: int = int(current_level.get("sim_height", 96))
	var seed_v: int = int(current_level.get("rng_seed", 2026001))
	preview_sim = SandSimulation.new(w, h, seed_v)
	LevelSchema.populate_sim_from_level_data(preview_sim, current_level)
	if recalibrate:
		var v_list: Array[Dictionary] = []
		v_list.assign(current_level.get("vehicles", []))
		LevelGenerator.calibrate_exact_capacities(v_list, preview_sim)
		current_level["vehicles"] = v_list

	_sync_preview_from_sim(preview_sim)
	last_validation = LevelValidator.validate_level(current_level)
	_update_audit_labels()
	if _lot_canvas != null:
		_lot_canvas.queue_redraw()


func _sync_preview_from_sim(sim: SandSimulation) -> void:
	if preview_renderer == null:
		preview_renderer = SandRenderer.new(SandRenderer.RenderMode.GPU_DUAL_R8)
		preview_renderer.show_outlet_gate = false
	if _sand_preview_rect != null:
		preview_renderer.apply_to_texture_rect(_sand_preview_rect, sim, true)


func _update_audit_labels() -> void:
	var valid: bool = bool(last_validation.get("valid", false))
	var errs: Array = last_validation.get("errors", [])
	if _status_lbl != null:
		if valid:
			_status_lbl.text = "✓ VÁLIDO — %s (%d vehículos)" % [str(current_level.get("display_name", "")), (current_level.get("vehicles", []) as Array).size()]
			_status_lbl.add_theme_color_override("font_color", Color("#0E8A50"))
		else:
			_status_lbl.text = "✗ ERRORES (%d): %s" % [errs.size(), ", ".join(errs.slice(0, 3))]
			_status_lbl.add_theme_color_override("font_color", Color("#C92A42"))

	var stats: Dictionary = last_validation.get("stats", {})
	var g_map: Dictionary = stats.get("grains_by_color", {})
	var c_map: Dictionary = stats.get("capacity_by_color", {})
	var lines: PackedStringArray = PackedStringArray()
	for cid: int in LevelSchema.VALID_COLOR_IDS:
		var g: int = int(g_map.get(cid, 0))
		var c: int = int(c_map.get(cid, 0))
		if g > 0 or c > 0:
			var mark: String = "✓" if g == c else "≠"
			lines.append("%s: %d/%d %s" % [SandColorPalette.get_display_name(cid), c, g, mark])
	if _counts_lbl != null:
		_counts_lbl.text = " | ".join(lines)

	var sel: Dictionary = _get_selected_vehicle()
	if _selected_lbl != null:
		if sel.is_empty():
			_selected_lbl.text = "Sin selección — toca un vehículo para editar o activa '+ Añadir'"
		else:
			var sp: VehicleSpec = VehicleSpec.new(str(sel["id"]), int(sel["type"]) as VehicleSpec.VehicleType, int(sel["color"]))
			var p: Vector2 = LevelSchema._parse_vec2(sel["pos"])
			_selected_lbl.text = "Sel: %s | %s %s | Dir: %s | Pos: (%.2f, %.2f) | Cap: %d" % [
				str(sel["id"]),
				sp.get_type_label(),
				SandColorPalette.get_display_name(int(sel["color"])),
				str(sel.get("dir_key", "N")),
				p.x, p.y,
				int(sel.get("capacity", 0)),
			]


func _sync_solver_label_from_level() -> void:
	var seq: Variant = current_level.get("solution_sequence", [])
	if _solver_lbl != null:
		if seq is Array and not (seq as Array).is_empty():
			_solver_lbl.text = "Solución registrada: %d pasos (pulsa 'Paso ►' o 'Resolver')" % (seq as Array).size()
		else:
			_solver_lbl.text = "Sin solución aún — pulsa 'Resolver (Solver)'"


func _set_status(msg: String) -> void:
	if _status_lbl != null:
		_status_lbl.text = msg


class _EditorLotCanvas:
	extends Control

	var editor_ref: Control = null
	var _dragging: bool = false

	func _world_to_canvas(wp: Vector2) -> Vector2:
		# Maps world X in [-9.0, 9.0] and world Z in [-11.5, 9.5] cleanly onto canvas rect
		var nx: float = (wp.x + 9.0) / 18.0
		var nz: float = (wp.y + 11.5) / 21.0
		return Vector2(nx * size.x, nz * size.y)

	func _canvas_to_world(cp: Vector2) -> Vector2:
		var wx: float = (cp.x / maxf(1.0, size.x)) * 18.0 - 9.0
		var wz: float = (cp.y / maxf(1.0, size.y)) * 21.0 - 11.5
		return Vector2(wx, wz)

	func _gui_input(event: InputEvent) -> void:
		if editor_ref == null:
			return
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				var wp: Vector2 = _canvas_to_world(event.position)
				if editor_ref.add_mode:
					editor_ref.create_vehicle_at(wp)
					editor_ref.add_mode = false
					if editor_ref._add_mode_btn != null:
						editor_ref._add_mode_btn.text = "+ Añadir"
					return
				var hit: int = _pick_vehicle_index(wp)
				editor_ref.selected_vehicle_idx = hit
				_dragging = (hit >= 0)
				editor_ref._update_audit_labels()
				queue_redraw()
			else:
				_dragging = false
		elif event is InputEventMouseMotion and _dragging and editor_ref.selected_vehicle_idx >= 0:
			var wp2: Vector2 = _canvas_to_world(event.position)
			var v: Dictionary = editor_ref._get_selected_vehicle()
			if not v.is_empty():
				v["pos"] = Vector2(clampf(snappedf(wp2.x, 0.1), -6.5, 6.5), clampf(snappedf(wp2.y, 0.1), -2.5, 8.0))
				editor_ref._refresh_artwork_and_validation(false)

	func _pick_vehicle_index(wp: Vector2) -> int:
		var v_list: Array = editor_ref.current_level.get("vehicles", [])
		var best_i: int = -1
		var best_d: float = 1.6
		for i: int in range(v_list.size()):
			var d: float = LevelSchema._parse_vec2(v_list[i]["pos"]).distance_to(wp)
			if d < best_d:
				best_d = d
				best_i = i
		return best_i

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("#DFC99E"))
		if editor_ref == null:
			return

		# Draw 5 station bays & arrival road band
		var road_tl: Vector2 = _world_to_canvas(Vector2(-7.8, PuzzleSession.ROAD_Z - 0.7))
		var road_br: Vector2 = _world_to_canvas(Vector2(7.8, PuzzleSession.ROAD_Z + 0.7))
		draw_rect(Rect2(road_tl, road_br - road_tl), Color("#B8A58B"))

		for s_i: int in range(PuzzleSession.STATION_SLOT_COUNT):
			var bp: Vector2 = _world_to_canvas(Vector2(PuzzleSession.STATION_SLOT_XS[s_i], PuzzleSession.STATION_Z))
			var bsz: Vector2 = Vector2(size.x * 0.095, size.y * 0.11)
			draw_rect(Rect2(bp - bsz * 0.5, bsz), Color("#FFF7E5"), true)
			draw_rect(Rect2(bp - bsz * 0.5, bsz), AppConfig.OCEAN_TURQUOISE, false, 2.0)

		# Collect live VehicleSpecs (from playback session if active, else current_level)
		var specs: Array[VehicleSpec] = []
		if editor_ref.playback_active and editor_ref.playback_session != null:
			specs = editor_ref.playback_session.vehicles
		else:
			for vd: Dictionary in editor_ref.current_level.get("vehicles", []):
				specs.append(VehicleSpec.new(
					str(vd["id"]),
					int(vd["type"]) as VehicleSpec.VehicleType,
					int(vd["color"]),
					LevelSchema._parse_vec2(vd["pos"]),
					LevelSchema._parse_vec2(vd.get("dir", VehicleSpec.dir_from_key(str(vd.get("dir_key", "N"))))),
					"",
					int(vd.get("capacity", 0))
				))

		var by_id: Dictionary = {}
		for sp: VehicleSpec in specs:
			by_id[sp.id] = sp

		# Draw each oriented vehicle body + direction arrow
		for i: int in range(specs.size()):
			var sp: VehicleSpec = specs[i]
			if not sp.is_active_in_world():
				continue
			var corners: Array[Vector2] = sp.get_corners_2d(0.0)
			var poly: PackedVector2Array = PackedVector2Array()
			for c: Vector2 in corners:
				poly.append(_world_to_canvas(c))
			var fill_col: Color = SandColorPalette.get_sand_color(sp.color_id)
			draw_colored_polygon(poly, fill_col)
			poly.append(poly[0])
			var is_sel: bool = (not editor_ref.playback_active and i == editor_ref.selected_vehicle_idx)
			draw_polyline(poly, Color("#111111") if not is_sel else Color("#FFFFFF"), 3.5 if is_sel else 1.8)

			# Direction arrow on roof
			var p0: Vector2 = _world_to_canvas(sp.position - sp.direction * (sp.get_length() * 0.25))
			var p1: Vector2 = _world_to_canvas(sp.position + sp.direction * (sp.get_length() * 0.34))
			draw_line(p0, p1, Color.WHITE, 2.6)
			draw_circle(p1, 3.5, Color.WHITE)

		# Draw blocking dependency arrows (blocked -> direct blocker)
		if editor_ref.show_dependencies:
			for sp: VehicleSpec in specs:
				if not sp.is_parked():
					continue
				var chk: Dictionary = VehicleBlocker.check_path(sp, specs, 18.0, 0.0)
				if bool(chk["blocked"]):
					var bid: String = str(chk["blocker_id"])
					if by_id.has(bid):
						var blocker: VehicleSpec = by_id[bid]
						var a: Vector2 = _world_to_canvas(sp.position)
						var b: Vector2 = _world_to_canvas(blocker.position)
						draw_dashed_line(a, b, Color(0.85, 0.14, 0.24, 0.80), 2.0, 6.0)
						draw_circle(b.lerp(a, 0.22), 3.2, Color(0.85, 0.14, 0.24, 0.90))
