class_name GarageHUD
extends Control

## Cozy Sand — Mobile-First Tactile HUD for Garage Challenge (M9 Phase G.3).
## Layout:
## - Top Bar: Back button, Level Name + Destination badge, Settings button
## - Info Strip: Current Moves, Gold Target (Optimal), Personal Best + live medal badge
## - Contextual Hint Banner (Stage 1 vehicle / Stage 2 arrow / Stage 3 explicit Confirm button)
## - Bottom Thumb Action Bar: Undo, Redo, Free Hint, Restart (generous >= 48dp touch areas)

signal back_pressed()
signal settings_pressed()
signal undo_pressed()
signal redo_pressed()
signal hint_pressed()
signal hint_confirm_pressed()
signal restart_pressed()

var _top_margin: MarginContainer = null
var _bottom_margin: MarginContainer = null
var _title_lbl: Label = null
var _dest_lbl: Label = null
var _moves_val: Label = null
var _gold_val: Label = null
var _best_val: Label = null
var _medal_pill: Label = null

var _hint_banner: PanelContainer = null
var _hint_lbl: Label = null
var _hint_confirm_btn: Button = null

var _undo_btn: Button = null
var _redo_btn: Button = null
var _hint_btn: Button = null
var _restart_btn: Button = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_hud()


func apply_safe_areas() -> void:
	if _top_margin != null:
		AppConfig.apply_safe_area_margins(_top_margin, 12)
	if _bottom_margin != null:
		var sa: Rect2i = DisplayServer.get_display_safe_area()
		var ws: Vector2i = DisplayServer.window_get_size()
		var bottom_extra: int = maxi(14, int(round(float(maxi(0, ws.y - sa.end.y)) * 0.45)))
		_bottom_margin.add_theme_constant_override("margin_left", 14)
		_bottom_margin.add_theme_constant_override("margin_right", 14)
		_bottom_margin.add_theme_constant_override("margin_bottom", bottom_extra)
		_bottom_margin.add_theme_constant_override("margin_top", 4)


func _build_hud() -> void:
	var disp_font: Font = AppConfig.get_display_font()
	var ui_font: Font = AppConfig.get_ui_font()

	# --- TOP AREA (Top bar + Info strip + Hint banner) ---
	_top_margin = MarginContainer.new()
	_top_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_margin.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_top_margin.add_theme_constant_override("margin_left", 12)
	_top_margin.add_theme_constant_override("margin_right", 12)
	_top_margin.add_theme_constant_override("margin_top", 12)
	add_child(_top_margin)

	var top_vbox: VBoxContainer = VBoxContainer.new()
	top_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_vbox.add_theme_constant_override("separation", 8)
	_top_margin.add_child(top_vbox)

	# Row 1: Back | Title + Destination | Settings
	var row1: HBoxContainer = HBoxContainer.new()
	row1.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row1.add_theme_constant_override("separation", 10)
	top_vbox.add_child(row1)

	var back_btn: Button = CozyCraftWidgets.create_round_icon_button("back", Color("#3AA4E8"), 52)
	back_btn.pressed.connect(func() -> void: emit_signal("back_pressed"))
	row1.add_child(back_btn)

	var title_card: PanelContainer = PanelContainer.new()
	title_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_card.add_theme_stylebox_override("panel", _make_pill_style(Color("#FFF7EB", 0.96), Color("#8B542E")))
	row1.add_child(title_card)

	var tv: VBoxContainer = VBoxContainer.new()
	tv.alignment = BoxContainer.ALIGNMENT_CENTER
	tv.add_theme_constant_override("separation", 0)
	title_card.add_child(tv)

	_title_lbl = Label.new()
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_title_lbl.add_theme_font_override("font", disp_font)
	_title_lbl.add_theme_font_size_override("font_size", 21)
	_title_lbl.add_theme_color_override("font_color", Color("#3D2314"))
	tv.add_child(_title_lbl)

	_dest_lbl = Label.new()
	_dest_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dest_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_dest_lbl.add_theme_font_override("font", ui_font)
	_dest_lbl.add_theme_font_size_override("font_size", 14)
	_dest_lbl.add_theme_color_override("font_color", Color("#7B5034"))
	tv.add_child(_dest_lbl)

	var set_btn: Button = CozyCraftWidgets.create_round_icon_button("settings", Color("#F5A623"), 52)
	set_btn.pressed.connect(func() -> void: emit_signal("settings_pressed"))
	row1.add_child(set_btn)

	# Row 2: Info Strip (Movimientos | Objetivo Oro | Mejor Récord | Medalla)
	var info_panel: PanelContainer = PanelContainer.new()
	info_panel.add_theme_stylebox_override("panel", _make_pill_style(Color("#2B1A12", 0.86), Color("#E6B87A")))
	top_vbox.add_child(info_panel)

	var info_hb: HBoxContainer = HBoxContainer.new()
	info_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	info_hb.add_theme_constant_override("separation", 12)
	info_panel.add_child(info_hb)

	_moves_val = _add_stat_cell(info_hb, "MOVS.", "0", Color("#FFFFFF"), disp_font, ui_font)
	_gold_val = _add_stat_cell(info_hb, "ORO", "2", Color("#FFD54A"), disp_font, ui_font)
	_best_val = _add_stat_cell(info_hb, "RÉCORD", "—", Color("#7EE8C8"), disp_font, ui_font)

	_medal_pill = Label.new()
	_medal_pill.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_medal_pill.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_medal_pill.custom_minimum_size = Vector2(92, 34)
	_medal_pill.add_theme_font_override("font", disp_font)
	_medal_pill.add_theme_font_size_override("font_size", 15)
	_medal_pill.add_theme_color_override("font_color", Color("#FFD54A"))
	info_hb.add_child(_medal_pill)

	# Row 3: Contextual Hint Banner (hidden until hint active)
	_hint_banner = PanelContainer.new()
	_hint_banner.visible = false
	_hint_banner.add_theme_stylebox_override("panel", _make_pill_style(Color("#FFF5D6", 0.97), Color("#E0941A")))
	top_vbox.add_child(_hint_banner)

	var hb_hint: HBoxContainer = HBoxContainer.new()
	hb_hint.add_theme_constant_override("separation", 10)
	_hint_banner.add_child(hb_hint)

	_hint_lbl = Label.new()
	_hint_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hint_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint_lbl.add_theme_font_override("font", ui_font)
	_hint_lbl.add_theme_font_size_override("font_size", 15)
	_hint_lbl.add_theme_color_override("font_color", Color("#4A2B0E"))
	hb_hint.add_child(_hint_lbl)

	_hint_confirm_btn = CozyCraftWidgets.make_candy_button("Mover", Color("#28BA68"), 104, 42, 16)
	_hint_confirm_btn.visible = false
	_hint_confirm_btn.pressed.connect(func() -> void: emit_signal("hint_confirm_pressed"))
	hb_hint.add_child(_hint_confirm_btn)

	# --- BOTTOM THUMB-ZONE ACTION BAR ---
	_bottom_margin = MarginContainer.new()
	_bottom_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bottom_margin.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_bottom_margin.offset_top = -92
	_bottom_margin.add_theme_constant_override("margin_left", 14)
	_bottom_margin.add_theme_constant_override("margin_right", 14)
	_bottom_margin.add_theme_constant_override("margin_bottom", 14)
	add_child(_bottom_margin)

	var bot_hb: HBoxContainer = HBoxContainer.new()
	bot_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	bot_hb.add_theme_constant_override("separation", 10)
	_bottom_margin.add_child(bot_hb)

	_undo_btn = CozyCraftWidgets.make_candy_button("Deshacer", Color("#4D8FE8"), 138, 54, 16)
	_undo_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_undo_btn.pressed.connect(func() -> void: emit_signal("undo_pressed"))
	bot_hb.add_child(_undo_btn)

	_redo_btn = CozyCraftWidgets.make_candy_button("Rehacer", Color("#6B7CE8"), 124, 54, 16)
	_redo_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_redo_btn.pressed.connect(func() -> void: emit_signal("redo_pressed"))
	bot_hb.add_child(_redo_btn)

	_hint_btn = CozyCraftWidgets.make_candy_button("Pista", Color("#F5A623"), 132, 54, 16)
	_hint_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hint_btn.pressed.connect(func() -> void: emit_signal("hint_pressed"))
	bot_hb.add_child(_hint_btn)

	_restart_btn = CozyCraftWidgets.make_candy_button("Reiniciar", Color("#E8604C"), 128, 54, 16)
	_restart_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_restart_btn.pressed.connect(func() -> void: emit_signal("restart_pressed"))
	bot_hb.add_child(_restart_btn)


func _add_stat_cell(parent: HBoxContainer, caption: String, initial: String, val_col: Color, disp_font: Font, ui_font: Font) -> Label:
	var vb: VBoxContainer = VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 0)
	parent.add_child(vb)

	var cap: Label = Label.new()
	cap.text = caption
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cap.add_theme_font_override("font", ui_font)
	cap.add_theme_font_size_override("font_size", 12)
	cap.add_theme_color_override("font_color", Color("#E6CDB4"))
	vb.add_child(cap)

	var val: Label = Label.new()
	val.text = initial
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	val.add_theme_font_override("font", disp_font)
	val.add_theme_font_size_override("font_size", 22)
	val.add_theme_color_override("font_color", val_col)
	vb.add_child(val)
	return val


func update_state(session: GarageSession, save: SaveManager, hint_state: Dictionary) -> void:
	if session == null or session.level == null:
		return
	var lvl: GarageLevelData = session.level
	var ch: Dictionary = GarageLevelCatalog.get_chapter(lvl.chapter)
	_title_lbl.text = "%s · %s" % [lvl.id, lvl.name]
	_dest_lbl.text = "Cap. %d · %s (%dx%d)" % [lvl.chapter, str(ch.get("destination_name", "")), lvl.grid_w, lvl.grid_h]

	_moves_val.text = str(session.move_count)
	_gold_val.text = str(lvl.optimal_moves)

	var best: int = save.get_garage_best_moves(lvl.id) if save != null else 0
	_best_val.text = str(best) if best > 0 else "—"

	var cur_m: String = GarageRules.compute_medal(maxi(1, session.move_count), lvl.optimal_moves, lvl.silver_moves)
	if session.move_count == 0:
		cur_m = GarageRules.MEDAL_GOLD
	match cur_m:
		GarageRules.MEDAL_GOLD:
			_medal_pill.text = "★ ORO"
			_medal_pill.add_theme_color_override("font_color", Color("#FFD54A"))
		GarageRules.MEDAL_SILVER:
			_medal_pill.text = "★ PLATA"
			_medal_pill.add_theme_color_override("font_color", Color("#DCE6F2"))
		_:
			_medal_pill.text = "★ BRONCE"
			_medal_pill.add_theme_color_override("font_color", Color("#E8A068"))

	_undo_btn.disabled = not session.can_undo()
	_redo_btn.disabled = not session.can_redo()
	_hint_btn.disabled = session.is_won

	# Update 3-stage progressive hint banner
	var st: int = int(hint_state.get("stage", GarageHintSystem.Stage.IDLE))
	var mv: GarageMove = hint_state.get("move") as GarageMove
	match st:
		GarageHintSystem.Stage.SEARCHING:
			_hint_banner.visible = true
			_hint_lbl.text = "Calculando la mejor jugada desde tu tablero actual..."
			_hint_confirm_btn.visible = false
			_hint_btn.text = "Buscando..."
		GarageHintSystem.Stage.STAGE_1_VEHICLE:
			_hint_banner.visible = true
			_hint_lbl.text = "Pista 1/3: Mueve el vehículo iluminado en dorado. (Toca Pista de nuevo para ver dirección)"
			_hint_confirm_btn.visible = false
			_hint_btn.text = "Dirección"
		GarageHintSystem.Stage.STAGE_2_DIRECTION:
			_hint_banner.visible = true
			var v_obj: GarageVehicle = session.board.get_vehicle(mv.vehicle_id) if (mv != null and session.board != null) else null
			var desc: String = mv.describe_es(v_obj.is_horizontal if v_obj != null else true) if mv != null else ""
			_hint_lbl.text = "Pista 2/3: %s (quedan %d movs.)" % [desc, int(hint_state.get("remaining_moves", 1))]
			_hint_confirm_btn.visible = false
			_hint_btn.text = "Ejecutar"
		GarageHintSystem.Stage.STAGE_3_CONFIRM:
			_hint_banner.visible = true
			var v_obj3: GarageVehicle = session.board.get_vehicle(mv.vehicle_id) if (mv != null and session.board != null) else null
			var desc3: String = mv.describe_es(v_obj3.is_horizontal if v_obj3 != null else true) if mv != null else ""
			_hint_lbl.text = "Pista 3/3: %s — ¿Quieres aplicar este paso?" % desc3
			_hint_confirm_btn.visible = true
			_hint_btn.text = "Pista 3/3"
		GarageHintSystem.Stage.UNAVAILABLE:
			_hint_banner.visible = true
			_hint_lbl.text = "No se encontró ruta dentro del límite. Puedes deshacer o reiniciar sin penalización."
			_hint_confirm_btn.visible = false
			_hint_btn.text = "Pista"
		_:
			_hint_banner.visible = false
			_hint_confirm_btn.visible = false
			_hint_btn.text = "Pista"


func _make_pill_style(bg: Color, border: Color) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(18)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	return sb
