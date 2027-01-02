class_name PilotM10Overlay
extends Control

## Cozy Sand — Temporary Isolated Pilot M10 Selector Overlay (M10.5).
## Offers a friendly, cozy access point to the 12 experimental pilot levels (4 families x A/B/C):
## - Default "Sesión Guiada (12)" uses balanced blind ordering (alternates variants A/B/C across families,
##   never repeats the same artwork consecutively, and hides hypothesis labels).
## - Optional "Explorar Familias" lets evaluators compare A / B / C directly per family.
## - 100% isolated from official campaign saves, XP, achievements, postcards, and cosmetics.
## - Zero developer, solver, or editor controls exposed.

signal pilot_level_selected(level_data: Dictionary)
signal closed

var sfx: SoundFX = null
var _blind_mode: bool = true
var _tab_blind_btn: Button = null
var _tab_family_btn: Button = null
var _progress_lbl: Label = null
var _list_vb: VBoxContainer = null
var _scroll: ScrollContainer = null


func setup(p_sfx: SoundFX) -> void:
	sfx = p_sfx


func _ready() -> void:
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()


func open_pilot(start_blind: bool = true) -> void:
	_blind_mode = start_blind
	visible = true
	_refresh_ui()


func close_pilot() -> void:
	visible = false
	closed.emit()


func _build_ui() -> void:
	var bg: ColorRect = ColorRect.new()
	bg.color = Color("#1B3646", 0.90)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(margin)
	AppConfig.apply_safe_area_margins(margin, 14)

	var card: PanelContainer = PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", AppConfig.make_panel_style(Color("#FFF9ED"), Color("#C67D3B"), 26, 4, 14))
	margin.add_child(card)

	var root_vb: VBoxContainer = VBoxContainer.new()
	root_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_theme_constant_override("separation", 10)
	card.add_child(root_vb)

	# Header Row
	var hdr: HBoxContainer = HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 10)
	root_vb.add_child(hdr)

	var title_vb: VBoxContainer = VBoxContainer.new()
	title_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_vb.add_theme_constant_override("separation", 2)
	hdr.add_child(title_vb)

	var title_lbl: Label = Label.new()
	title_lbl.text = "Piloto M10 • Paseo de las Mareas"
	title_lbl.add_theme_font_size_override("font_size", 24)
	var df: Font = AppConfig.get_display_font()
	if df != null:
		title_lbl.add_theme_font_override("font", df)
	title_lbl.add_theme_color_override("font_color", AppConfig.TEXT_DARK)
	title_vb.add_child(title_lbl)

	_progress_lbl = Label.new()
	_progress_lbl.text = "0 / 12 completados • Progreso aislado de tu campaña"
	_progress_lbl.add_theme_font_size_override("font_size", 14)
	_progress_lbl.add_theme_color_override("font_color", AppConfig.TEXT_MUTED)
	title_vb.add_child(_progress_lbl)

	var close_btn: Button = CozyCraftWidgets.create_round_icon_button("close", Color("#F23B6A"), 52, sfx)
	close_btn.tooltip_text = "Volver"
	close_btn.pressed.connect(func() -> void:
		if sfx != null:
			sfx.play("tap_ok")
		close_pilot()
	)
	hdr.add_child(close_btn)

	# Mode Switch Row: Sesión Guiada (Ciega) vs Explorar Familias (A/B/C)
	var tab_row: HBoxContainer = HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 10)
	root_vb.add_child(tab_row)

	_tab_blind_btn = Button.new()
	_tab_blind_btn.text = "Sesión Guiada (12)"
	_tab_blind_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tab_blind_btn.custom_minimum_size = Vector2(0, 48)
	_tab_blind_btn.add_theme_font_size_override("font_size", 17)
	_tab_blind_btn.pressed.connect(func() -> void:
		if sfx != null:
			sfx.play("tap_ok")
		_blind_mode = true
		_refresh_ui()
	)
	tab_row.add_child(_tab_blind_btn)

	_tab_family_btn = Button.new()
	_tab_family_btn.text = "Familias (A / B / C)"
	_tab_family_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tab_family_btn.custom_minimum_size = Vector2(0, 48)
	_tab_family_btn.add_theme_font_size_override("font_size", 17)
	_tab_family_btn.pressed.connect(func() -> void:
		if sfx != null:
			sfx.play("tap_ok")
		_blind_mode = false
		_refresh_ui()
	)
	tab_row.add_child(_tab_family_btn)

	# Scrollable level list
	_scroll = ScrollContainer.new()
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root_vb.add_child(_scroll)
	CozyTouchScroll.attach(_scroll)

	_list_vb = VBoxContainer.new()
	_list_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_vb.add_theme_constant_override("separation", 10)
	_scroll.add_child(_list_vb)

	# Footer info + safe isolated reset
	var foot_row: HBoxContainer = HBoxContainer.new()
	foot_row.add_theme_constant_override("separation", 10)
	root_vb.add_child(foot_row)

	var note_lbl: Label = Label.new()
	note_lbl.text = "100% offline • Sin cambios en tu campaña oficial ni recompensas."
	note_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	note_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note_lbl.add_theme_font_size_override("font_size", 13)
	note_lbl.add_theme_color_override("font_color", AppConfig.TEXT_MUTED)
	foot_row.add_child(note_lbl)

	var reset_btn: Button = Button.new()
	reset_btn.text = "Reiniciar Piloto"
	reset_btn.custom_minimum_size = Vector2(148, 40)
	reset_btn.add_theme_font_size_override("font_size", 14)
	CozyCraftWidgets.style_candy_button(reset_btn, Color("#E9D7BC"), AppConfig.TEXT_DARK, 12, 3, sfx, false)
	reset_btn.pressed.connect(func() -> void:
		if sfx != null:
			sfx.play("tap_ok")
		PilotM10Catalog.reset_pilot_progress()
		_refresh_ui()
	)
	foot_row.add_child(reset_btn)


func _refresh_ui() -> void:
	if _list_vb == null:
		return
	for ch: Node in _list_vb.get_children():
		ch.queue_free()

	var prog: Dictionary = PilotM10Catalog.load_pilot_progress()
	var completed: Dictionary = prog.get("completed", {})
	var done_count: int = completed.size()
	if _progress_lbl != null:
		_progress_lbl.text = "%d / 12 completados • Progreso aislado de tu campaña" % done_count

	CozyCraftWidgets.style_candy_button(
		_tab_blind_btn,
		Color("#1EC47C") if _blind_mode else Color("#E9D7BC"),
		Color("#FFFFFF") if _blind_mode else AppConfig.TEXT_DARK,
		16, 5 if _blind_mode else 2, sfx, _blind_mode
	)
	CozyCraftWidgets.style_candy_button(
		_tab_family_btn,
		Color("#1EA8D8") if not _blind_mode else Color("#E9D7BC"),
		Color("#FFFFFF") if not _blind_mode else AppConfig.TEXT_DARK,
		16, 5 if not _blind_mode else 2, sfx, not _blind_mode
	)

	if _blind_mode:
		var intro: Label = Label.new()
		intro.text = "Orden equilibrado recomendado para probar con Camila (alterna estilos sin repetir dibujo seguido)."
		intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		intro.add_theme_font_size_override("font_size", 14)
		intro.add_theme_color_override("font_color", AppConfig.TEXT_MUTED)
		_list_vb.add_child(intro)

		for entry: Dictionary in PilotM10Catalog.get_blind_session_entries():
			var lid: String = str(entry["level_id"])
			var is_done: bool = completed.has(lid)
			var b_label: String = str(entry["blind_label"])
			var f_name: String = str(entry["family_name"])

			var btn: Button = Button.new()
			btn.text = "%s%s • %s" % ["✓ " if is_done else "", b_label, f_name]
			btn.custom_minimum_size = Vector2(0, 56)
			btn.add_theme_font_size_override("font_size", 18)
			var bg_c: Color = Color("#1EC47C") if is_done else Color("#1EA8D8")
			CozyCraftWidgets.style_candy_button(btn, bg_c, Color("#FFFFFF"), 18, 5, sfx, true)
			btn.pressed.connect(func() -> void:
				_launch_pilot_entry(lid, true, b_label)
			)
			_list_vb.add_child(btn)
	else:
		for fam: Dictionary in PilotM10Catalog.FAMILIES:
			var f_idx: int = int(fam["index"])
			var f_id: String = str(fam["id"])
			var f_name: String = str(fam["name"])
			var f_prompt: String = str(fam["prompt"])

			var f_card: PanelContainer = PanelContainer.new()
			f_card.add_theme_stylebox_override("panel", AppConfig.make_panel_style(Color("#FFF4DE"), Color("#D29B56"), 18, 2, 12))
			_list_vb.add_child(f_card)

			var fvb: VBoxContainer = VBoxContainer.new()
			fvb.add_theme_constant_override("separation", 6)
			f_card.add_child(fvb)

			var flbl: Label = Label.new()
			flbl.text = "%d. %s" % [f_idx, f_name]
			flbl.add_theme_font_size_override("font_size", 19)
			var df: Font = AppConfig.get_display_font()
			if df != null:
				flbl.add_theme_font_override("font", df)
			flbl.add_theme_color_override("font_color", AppConfig.TEXT_DARK)
			fvb.add_child(flbl)

			var plbl: Label = Label.new()
			plbl.text = f_prompt
			plbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			plbl.add_theme_font_size_override("font_size", 13)
			plbl.add_theme_color_override("font_color", AppConfig.TEXT_MUTED)
			fvb.add_child(plbl)

			var row: HBoxContainer = HBoxContainer.new()
			row.add_theme_constant_override("separation", 8)
			fvb.add_child(row)

			for v_meta: Array in [["a", "A • Fija", Color("#FF844B")], ["b", "B • Dinámica", Color("#1EA8D8")], ["c", "C • Avanzada", Color("#984CEB")]]:
				var v_code: String = str(v_meta[0])
				var v_txt: String = str(v_meta[1])
				var v_col: Color = v_meta[2]
				var lid: String = "pilot_%02d_%s_%s" % [f_idx, f_id, v_code]
				var is_done: bool = completed.has(lid)
				var b: Button = Button.new()
				b.text = ("✓ " if is_done else "") + v_txt
				b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				b.custom_minimum_size = Vector2(0, 48)
				b.add_theme_font_size_override("font_size", 15)
				CozyCraftWidgets.style_candy_button(b, Color("#1EC47C") if is_done else v_col, Color("#FFFFFF"), 14, 4, sfx, true)
				b.pressed.connect(func() -> void:
					_launch_pilot_entry(lid, false, "")
				)
				row.add_child(b)


func _launch_pilot_entry(level_id: String, blind_mode: bool, blind_label: String) -> void:
	if sfx != null:
		sfx.play("tap_ok")
	var data: Dictionary = PilotM10Catalog.load_pilot_level(level_id, blind_mode, blind_label)
	if not data.is_empty():
		visible = false
		pilot_level_selected.emit(data)
