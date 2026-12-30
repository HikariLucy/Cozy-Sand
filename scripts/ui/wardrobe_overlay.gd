class_name WardrobeOverlay
extends Control

## Cozy Sand — Full-Screen Interactive Wardrobe & Visual Personalization (M8 Phase G).
## Features:
## - Browse all 55 free cosmetics by category (Frames, Vehicles, Trails, Celebrations, Titles)
## - Interactive live preview diorama showing the frame, moving vehicle with trail, sand pouring,
##   and celebration burst test — NEVER alters real matches or grants XP/achievements!
## - Before vs After comparison badge when previewing a different cosmetic
## - Equip, Unequip / Reset to Default, inspect requirements of locked items, "¡Nuevo!" badges
## - Touch-drag + inertia vertical scroll (CozyTouchScroll) & Android safe-area support

signal closed()
signal cosmetics_changed()

var save_manager: SaveManager = null
var sfx: SoundFX = null

var _margin: MarginContainer = null
var _active_category: String = CosmeticCatalog.CAT_FRAME
var _preview_selection: Dictionary = {}  # cat -> item_id currently previewed
var _tab_buttons: Dictionary = {}
var _items_vb: VBoxContainer = null
var _scroll: ScrollContainer = null
var _touch_scroll: CozyTouchScroll = null
var _preview_canvas: _WardrobeLivePreview = null
var _compare_lbl: Label = null
var _status_lbl: Label = null
var _equip_btn: Button = null
var _reset_btn: Button = null


func setup(p_save: SaveManager, p_sfx: SoundFX) -> void:
	save_manager = p_save
	sfx = p_sfx
	if _margin == null:
		_build_ui()


func open_wardrobe(initial_category: String = CosmeticCatalog.CAT_FRAME) -> void:
	if _margin == null:
		_build_ui()
	_active_category = initial_category if CosmeticCatalog.CATEGORIES.has(initial_category) else CosmeticCatalog.CAT_FRAME
	_sync_preview_from_equipped()
	_refresh_tabs()
	_rebuild_item_list()
	_sync_preview_panel()
	visible = true
	if _touch_scroll != null:
		_touch_scroll.scroll_to_y(0.0, true)
	if is_inside_tree() and DisplayServer.get_name() != "headless":
		modulate.a = 0.0
		var tw: Tween = create_tween()
		tw.tween_property(self, "modulate:a", 1.0, 0.16)
	else:
		modulate.a = 1.0


func close_wardrobe() -> void:
	if visible:
		visible = false
		closed.emit()


func get_active_category() -> String:
	return _active_category


func get_preview_id(cat: String) -> String:
	return str(_preview_selection.get(cat, CosmeticCatalog.get_default_for_category(cat)))


func _sync_preview_from_equipped() -> void:
	_preview_selection.clear()
	for cat: String in CosmeticCatalog.CATEGORIES:
		_preview_selection[cat] = CosmeticInventory.get_equipped_id(save_manager, cat)


func _build_ui() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	z_index = 28

	var bg: ColorRect = ColorRect.new()
	bg.color = Color("#FAF0E1")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(bg)

	_margin = MarginContainer.new()
	_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_margin)
	AppConfig.apply_safe_area_margins(_margin, 12)

	var root_vb: VBoxContainer = VBoxContainer.new()
	root_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_theme_constant_override("separation", 10)
	_margin.add_child(root_vb)

	var df: Font = AppConfig.get_display_font()

	# 1. Sticky Top Bar
	var top_bar: PanelContainer = PanelContainer.new()
	top_bar.add_theme_stylebox_override("panel", AppConfig.make_panel_style(Color("#FFF8EB"), Color("#D69754"), 22, 3, 10))
	root_vb.add_child(top_bar)

	var thb: HBoxContainer = HBoxContainer.new()
	thb.add_theme_constant_override("separation", 10)
	top_bar.add_child(thb)

	var back_btn: Button = CozyCraftWidgets.create_round_icon_button("back", Color("#1EA8D8"), 56, sfx)
	back_btn.pressed.connect(func() -> void:
		if sfx != null:
			sfx.play("tap_ok")
		close_wardrobe()
	)
	thb.add_child(back_btn)

	var hdr_vb: VBoxContainer = VBoxContainer.new()
	hdr_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var h_title: Label = Label.new()
	h_title.text = "Vestidor de Camila"
	h_title.add_theme_font_size_override("font_size", 24)
	if df != null:
		h_title.add_theme_font_override("font", df)
	h_title.add_theme_color_override("font_color", AppConfig.TEXT_DARK)
	hdr_vb.add_child(h_title)

	_status_lbl = Label.new()
	_status_lbl.text = "100% gratuito • Todo se desbloquea jugando"
	_status_lbl.add_theme_font_size_override("font_size", 14)
	_status_lbl.add_theme_color_override("font_color", AppConfig.TEXT_MUTED)
	hdr_vb.add_child(_status_lbl)
	thb.add_child(hdr_vb)

	_reset_btn = Button.new()
	_reset_btn.text = "Clásico"
	_reset_btn.custom_minimum_size = Vector2(108, 48)
	_reset_btn.add_theme_font_size_override("font_size", 15)
	CozyCraftWidgets.style_candy_button(_reset_btn, Color("#E9967A"), Color("#FFFFFF"), 15, 4, sfx, true)
	_reset_btn.pressed.connect(_on_reset_defaults_pressed)
	thb.add_child(_reset_btn)

	# 2. Interactive Live Preview Diorama Card
	var prev_card: PanelContainer = PanelContainer.new()
	prev_card.add_theme_stylebox_override("panel", AppConfig.make_panel_style(Color("#FFFDF7"), Color("#C98A4B"), 20, 3, 10))
	root_vb.add_child(prev_card)

	var p_vb: VBoxContainer = VBoxContainer.new()
	p_vb.add_theme_constant_override("separation", 6)
	prev_card.add_child(p_vb)

	_preview_canvas = _WardrobeLivePreview.new()
	_preview_canvas.custom_minimum_size = Vector2(0, 212)
	_preview_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p_vb.add_child(_preview_canvas)

	_compare_lbl = Label.new()
	_compare_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_compare_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_compare_lbl.add_theme_font_size_override("font_size", 14)
	_compare_lbl.add_theme_color_override("font_color", AppConfig.TEXT_DARK)
	p_vb.add_child(_compare_lbl)

	var act_row: HBoxContainer = HBoxContainer.new()
	act_row.add_theme_constant_override("separation", 8)
	p_vb.add_child(act_row)

	var test_cel_btn: Button = Button.new()
	test_cel_btn.text = "Probar Efecto"
	test_cel_btn.custom_minimum_size = Vector2(154, 48)
	test_cel_btn.add_theme_font_size_override("font_size", 15)
	CozyCraftWidgets.style_candy_button(test_cel_btn, Color("#FFAE2B"), Color("#FFFFFF"), 15, 4, sfx, true)
	test_cel_btn.pressed.connect(func() -> void:
		if sfx != null:
			sfx.play("combo_chime")
		if _preview_canvas != null:
			_preview_canvas.trigger_celebration_demo()
	)
	act_row.add_child(test_cel_btn)

	_equip_btn = Button.new()
	_equip_btn.text = "Equipado"
	_equip_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_equip_btn.custom_minimum_size = Vector2(0, 48)
	_equip_btn.add_theme_font_size_override("font_size", 17)
	_equip_btn.pressed.connect(_on_equip_preview_pressed)
	act_row.add_child(_equip_btn)

	# 3. Category Tabs (5 touch-friendly tabs)
	var tabs_row: HBoxContainer = HBoxContainer.new()
	tabs_row.add_theme_constant_override("separation", 5)
	root_vb.add_child(tabs_row)
	_tab_buttons.clear()
	var short_names: Dictionary = {
		CosmeticCatalog.CAT_FRAME: "Marcos",
		CosmeticCatalog.CAT_VEHICLE: "Autos",
		CosmeticCatalog.CAT_GARAGE_CAR: "Garaje",
		CosmeticCatalog.CAT_TRAIL: "Estelas",
		CosmeticCatalog.CAT_CELEBRATION: "Fiesta",
		CosmeticCatalog.CAT_TITLE: "Títulos",
	}
	for cat: String in CosmeticCatalog.CATEGORIES:
		var tb: Button = Button.new()
		tb.text = str(short_names[cat])
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.custom_minimum_size = Vector2(0, 48)
		tb.add_theme_font_size_override("font_size", 15)
		var c_cap: String = cat
		tb.pressed.connect(func() -> void:
			if sfx != null:
				sfx.play("tap_ok")
			_active_category = c_cap
			_refresh_tabs()
			_rebuild_item_list()
			_sync_preview_panel()
			if _touch_scroll != null:
				_touch_scroll.scroll_to_y(0.0, true)
		)
		tabs_row.add_child(tb)
		_tab_buttons[cat] = tb

	# 4. Touch-Scrollable Cosmetic Item List
	_scroll = ScrollContainer.new()
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root_vb.add_child(_scroll)

	_items_vb = VBoxContainer.new()
	_items_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_items_vb.add_theme_constant_override("separation", 10)
	_scroll.add_child(_items_vb)
	_touch_scroll = CozyTouchScroll.attach(_scroll)


func _refresh_tabs() -> void:
	for cat: String in _tab_buttons.keys():
		var b: Button = _tab_buttons[cat] as Button
		if b != null:
			var is_sel: bool = (cat == _active_category)
			var bg: Color = Color("#8E5CE6") if is_sel else Color("#EADAC1")
			var fg: Color = Color("#FFFFFF") if is_sel else AppConfig.TEXT_DARK
			CozyCraftWidgets.style_candy_button(b, bg, fg, 14, 5 if is_sel else 2, sfx, is_sel)


func _rebuild_item_list() -> void:
	if _items_vb == null:
		return
	for ch: Node in _items_vb.get_children():
		ch.queue_free()

	var df: Font = AppConfig.get_display_font()
	var items: Array[Dictionary] = CosmeticCatalog.get_items_by_category(_active_category)
	var eq_id: String = CosmeticInventory.get_equipped_id(save_manager, _active_category)
	var prev_id: String = get_preview_id(_active_category)

	var unlocked_cnt: int = 0
	for it: Dictionary in items:
		if CosmeticInventory.is_unlocked(save_manager, str(it["id"])):
			unlocked_cnt += 1
	if _status_lbl != null:
		_status_lbl.text = "%s: %d/%d desbloqueados • Total: %d/%d" % [
			CosmeticCatalog.get_category_label(_active_category), unlocked_cnt, items.size(),
			CosmeticInventory.count_non_default_unlocked(save_manager) + 5, CosmeticCatalog.get_all_items().size(),
		]

	for it2: Dictionary in items:
		var iid: String = str(it2["id"])
		var is_unl: bool = CosmeticInventory.is_unlocked(save_manager, iid)
		var is_eq: bool = (iid == eq_id)
		var is_prev: bool = (iid == prev_id)
		var is_new: bool = save_manager != null and save_manager.unseen_cosmetics.has(iid)

		var card: PanelContainer = PanelContainer.new()
		var bg_c: Color = Color("#EEFBF2") if is_eq else (Color("#FFF7E4") if is_prev else (Color("#FFFDF9") if is_unl else Color("#EFE4D4")))
		var rim_c: Color = Color("#1EC47C") if is_eq else (Color("#8E5CE6") if is_prev else (Color("#D69E5A") if is_unl else Color("#B8A58C")))
		card.add_theme_stylebox_override("panel", AppConfig.make_panel_style(bg_c, rim_c, 18, 3 if (is_eq or is_prev) else 2, 10))
		card.mouse_filter = Control.MOUSE_FILTER_PASS
		_items_vb.add_child(card)

		var hb: HBoxContainer = HBoxContainer.new()
		hb.add_theme_constant_override("separation", 10)
		card.add_child(hb)

		# Color swatch badge
		var sw: Panel = Panel.new()
		sw.custom_minimum_size = Vector2(46, 46)
		sw.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var sw_c: Color = it2.get("outer_color", it2.get("accent_color", Color("#FFAE2B")))
		sw.add_theme_stylebox_override("panel", AppConfig.make_panel_style(sw_c if is_unl else sw_c.darkened(0.35), rim_c, 14, 3, 0))
		hb.add_child(sw)

		var txt_vb: VBoxContainer = VBoxContainer.new()
		txt_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		txt_vb.add_theme_constant_override("separation", 2)
		hb.add_child(txt_vb)

		var title_txt: String = str(it2["name"])
		if is_eq:
			title_txt += "  [Equipado]"
		elif is_new:
			title_txt += "  [¡Nuevo!]"
		elif not is_unl:
			title_txt += "  [Bloqueado]"
		var nl: Label = Label.new()
		nl.text = title_txt
		nl.add_theme_font_size_override("font_size", 17)
		if df != null:
			nl.add_theme_font_override("font", df)
		nl.add_theme_color_override("font_color", Color("#14784B") if is_eq else (AppConfig.TEXT_DARK if is_unl else AppConfig.TEXT_MUTED))
		txt_vb.add_child(nl)

		var dl: Label = Label.new()
		dl.text = str(it2["description"]) if is_unl else ("Cómo desbloquear: " + str(it2["requirement_text"]))
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dl.add_theme_font_size_override("font_size", 13)
		dl.add_theme_color_override("font_color", AppConfig.TEXT_MUTED if is_unl else Color("#8F4B20"))
		txt_vb.add_child(dl)

		var sel_btn: Button = Button.new()
		sel_btn.text = "Viendo" if is_prev else ("Probar" if not is_unl else "Ver")
		sel_btn.custom_minimum_size = Vector2(94, 48)
		sel_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		sel_btn.add_theme_font_size_override("font_size", 15)
		sel_btn.mouse_filter = Control.MOUSE_FILTER_PASS
		var btn_col: Color = Color("#8E5CE6") if is_prev else (Color("#1EA8D8") if is_unl else Color("#BBA488"))
		CozyCraftWidgets.style_candy_button(sel_btn, btn_col, Color("#FFFFFF"), 14, 4, sfx, true)
		var cap_id: String = iid
		sel_btn.pressed.connect(func() -> void:
			if _touch_scroll != null and _touch_scroll.is_click_suppressed():
				return
			if sfx != null:
				sfx.play("tap_ok")
			_preview_selection[_active_category] = cap_id
			if is_unl:
				CosmeticInventory.mark_seen(save_manager, cap_id)
			_rebuild_item_list()
			_sync_preview_panel()
		)
		hb.add_child(sel_btn)


func _sync_preview_panel() -> void:
	if _preview_canvas != null:
		_preview_canvas.set_preview_ids(
			get_preview_id(CosmeticCatalog.CAT_FRAME),
			get_preview_id(CosmeticCatalog.CAT_VEHICLE),
			get_preview_id(CosmeticCatalog.CAT_TRAIL),
			get_preview_id(CosmeticCatalog.CAT_CELEBRATION),
			get_preview_id(CosmeticCatalog.CAT_TITLE),
			get_preview_id(CosmeticCatalog.CAT_GARAGE_CAR),
			_active_category == CosmeticCatalog.CAT_GARAGE_CAR
		)

	var eq_id: String = CosmeticInventory.get_equipped_id(save_manager, _active_category)
	var prev_id: String = get_preview_id(_active_category)
	var eq_item: Dictionary = CosmeticCatalog.get_item(eq_id)
	var prev_item: Dictionary = CosmeticCatalog.get_item(prev_id)
	var is_unl: bool = CosmeticInventory.is_unlocked(save_manager, prev_id)

	if _compare_lbl != null:
		if eq_id == prev_id:
			_compare_lbl.text = "Equipado actualmente: «%s»" % str(eq_item.get("name", ""))
		else:
			_compare_lbl.text = "Antes: «%s»  →  Vista previa: «%s»" % [str(eq_item.get("name", "")), str(prev_item.get("name", ""))]

	if _equip_btn != null:
		if not is_unl:
			_equip_btn.text = "Bloqueado (solo vista previa)"
			_equip_btn.disabled = true
			CozyCraftWidgets.style_candy_button(_equip_btn, Color("#BFA98E"), Color("#FFFFFF"), 15, 3, sfx, false)
		elif eq_id == prev_id:
			_equip_btn.text = "★ Equipado"
			_equip_btn.disabled = true
			CozyCraftWidgets.style_candy_button(_equip_btn, Color("#1EC47C"), Color("#FFFFFF"), 15, 4, sfx, false)
		else:
			_equip_btn.text = "Confirmar y Equipar"
			_equip_btn.disabled = false
			CozyCraftWidgets.style_candy_button(_equip_btn, Color("#1EC47C"), Color("#FFFFFF"), 15, 6, sfx, true)


func _on_equip_preview_pressed() -> void:
	var prev_id: String = get_preview_id(_active_category)
	if not CosmeticInventory.is_unlocked(save_manager, prev_id):
		return
	var res: Dictionary = ProgressionObserver.record_cosmetic_equipped(save_manager, prev_id)
	if bool((res["equip"] as Dictionary).get("ok", false)):
		if _active_category == CosmeticCatalog.CAT_GARAGE_CAR and save_manager != null:
			save_manager.get_garage_data()["equipped_hero_car"] = prev_id
			save_manager.save_data()
		if sfx != null:
			sfx.play("vehicle_full")
		_rebuild_item_list()
		_sync_preview_panel()
		cosmetics_changed.emit()


func _on_reset_defaults_pressed() -> void:
	CosmeticInventory.reset_all_to_defaults(save_manager, true)
	_sync_preview_from_equipped()
	if sfx != null:
		sfx.play("tap_ok")
	_rebuild_item_list()
	_sync_preview_panel()
	cosmetics_changed.emit()


func _process(delta: float) -> void:
	if visible and _preview_canvas != null:
		_preview_canvas.step_preview(delta)


class _WardrobeLivePreview:
	extends Control

	var _frame_id: String = "frame_classic_wood"
	var _veh_id: String = "veh_classic"
	var _trail_id: String = "trail_classic_dust"
	var _cel_id: String = "cel_classic_confetti"
	var _title_id: String = "title_traveler_new"
	var _gcar_id: String = "gcar_classic"
	var _garage_focus: bool = false
	var _t: float = 0.0
	var _cel_t: float = 0.0

	func set_preview_ids(f_id: String, v_id: String, tr_id: String, c_id: String, ti_id: String, g_id: String = "gcar_classic", g_focus: bool = false) -> void:
		_frame_id = f_id
		_veh_id = v_id
		_trail_id = tr_id
		_cel_id = c_id
		_title_id = ti_id
		_gcar_id = g_id
		_garage_focus = g_focus
		queue_redraw()

	func trigger_celebration_demo() -> void:
		_cel_t = 1.35
		queue_redraw()

	func step_preview(delta: float) -> void:
		_t += delta
		if _cel_t > 0.0:
			_cel_t = maxf(0.0, _cel_t - delta)
		queue_redraw()

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		if w < 20.0 or h < 20.0:
			return

		# Cozy sunny miniature preview stage backdrop
		draw_rect(Rect2(0, 0, w, h), Color("#DFF4FF"))
		draw_rect(Rect2(0, h * 0.56, w, h * 0.44), Color("#F3DFAF"))
		draw_rect(Rect2(0, h * 0.66, w, 46.0), Color("#7A6A58"))
		for dx: int in range(0, int(w), 36):
			draw_rect(Rect2(float(dx) + 8.0, h * 0.66 + 21.0, 18.0, 4.0), Color("#FFF4D2", 0.72))

		# 1. Miniature Sand Frame Preview (left-center)
		var f_meta: Dictionary = CosmeticCatalog.get_item(_frame_id)
		var f_out: Color = f_meta.get("outer_color", Color("#B5743E"))
		var f_brd: Color = f_meta.get("border_color", Color("#5C3116"))
		var f_acc: Color = f_meta.get("accent_color", Color("#FFD54A"))
		var fr: Rect2 = Rect2(22.0, 14.0, 112.0, 112.0)
		draw_rect(fr.grow(4.0), f_brd)
		draw_rect(fr, f_out)
		var inner_fr: Rect2 = fr.grow(-10.0)
		draw_rect(inner_fr, Color("#FFF7E4"))
		# Stylized cherry-sand mini art inside preview frame
		draw_rect(Rect2(inner_fr.position.x, inner_fr.position.y + 56.0, inner_fr.size.x, 36.0), SandColorPalette.get_sand_color(AppConfig.COLOR_MINT))
		draw_rect(Rect2(inner_fr.position.x, inner_fr.position.y, inner_fr.size.x, 56.0), SandColorPalette.get_sand_color(AppConfig.COLOR_SKY))
		draw_circle(inner_fr.get_center() + Vector2(0.0, -4.0), 22.0, SandColorPalette.get_sand_color(AppConfig.COLOR_STRAWBERRY))
		draw_circle(inner_fr.get_center() + Vector2(-12.0, 12.0), 14.0, SandColorPalette.get_sand_color(AppConfig.COLOR_LEMON))
		for cp: Vector2 in [fr.position + Vector2(6, 6), Vector2(fr.end.x - 6, fr.position.y + 6), Vector2(fr.position.x + 6, fr.end.y - 6), fr.end - Vector2(6, 6)]:
			draw_circle(cp, 5.5, f_acc)

		# 2. Moving Preview Vehicle + Cosmetic Trail + Pouring Sand Stream (OR Garage Hero Car Showcase!)
		if _garage_focus:
			var g_meta: Dictionary = CosmeticCatalog.get_item(_gcar_id)
			var f_g: Font = AppConfig.get_display_font()
			if f_g == null:
				f_g = ThemeDB.fallback_font
			var g_pill: Rect2 = Rect2(150.0, 18.0, w - 170.0, 44.0)
			draw_rect(g_pill, Color("#FFF0F4"))
			draw_rect(g_pill, Color("#E52B50"), false, 2.5)
			draw_string(f_g, Vector2(g_pill.position.x + 12.0, g_pill.position.y + 29.0), "Auto: %s" % str(g_meta.get("name", "Cerecita Clásica")), HORIZONTAL_ALIGNMENT_CENTER, g_pill.size.x - 24.0, 17, Color("#A81838"))
			var gx: float = lerpf(165.0, w - 155.0, 0.5 + 0.42 * sin(_t * 1.4))
			var g_rect: Rect2 = Rect2(gx, h * 0.66 - 4.0, 128.0, 54.0)
			GarageBoardView.draw_camila_hero_car(self, g_rect, _gcar_id, _t, false, false)
			return

		var cycle: float = fposmod(_t * 0.42, 1.0)
		var vx: float = lerpf(150.0, w - 76.0, minf(1.0, cycle * 1.55))
		var vy: float = h * 0.66 + 22.0
		var is_pouring: bool = (cycle >= 0.62)

		# Trail particles behind moving vehicle
		var tr_meta: Dictionary = CosmeticCatalog.get_item(_trail_id)
		var tr_cols: Array = tr_meta.get("colors", [Color("#FFF4DC")])
		if not is_pouring and not tr_cols.is_empty():
			for ti: int in range(6):
				var tx: float = vx - 28.0 - float(ti) * 14.0
				var ty: float = vy + sin(_t * 8.0 + float(ti)) * 6.0
				var tc: Color = tr_cols[ti % tr_cols.size()]
				tc.a = 0.85 - float(ti) * 0.12
				draw_circle(Vector2(tx, ty), 5.5 - float(ti) * 0.5, tc)

		# Sand stream pouring from frame into vehicle when docked!
		if is_pouring:
			var sc_col: Color = SandColorPalette.get_sand_color(AppConfig.COLOR_STRAWBERRY)
			var src_p: Vector2 = Vector2(fr.get_center().x, fr.end.y)
			var dst_p: Vector2 = Vector2(vx, vy - 10.0)
			for si: int in range(8):
				var su: float = fposmod(_t * 2.4 + float(si) * 0.125, 1.0)
				var sp_p: Vector2 = src_p.lerp(dst_p, su) + Vector2(0.0, -sin(su * PI) * 24.0)
				draw_rect(Rect2(sp_p.x - 3.5, sp_p.y - 3.5, 7.0, 7.0), sc_col)

		# Vehicle sprite (real Pixel Art Premium East sprite!) + cosmetic overlay
		var vtex: Texture2D = PixelArtSprites.get_vehicle_dir_texture(VehicleSpec.VehicleType.MINIBUS, "east")
		if vtex != null:
			var vsz: Vector2 = Vector2(72.0, 72.0)
			draw_texture_rect(vtex, Rect2(Vector2(vx, vy) - vsz * 0.5, vsz), false)
		var v_meta: Dictionary = CosmeticCatalog.get_item(_veh_id)
		var v_ac: Color = v_meta.get("accent_color", Color.WHITE)
		var v_sc: Color = v_meta.get("secondary_color", Color("#FFD54A"))
		if _veh_id != "veh_classic":
			draw_circle(Vector2(vx - 16.0, vy - 10.0), 5.5, v_ac)
			draw_circle(Vector2(vx - 8.0, vy - 10.0), 4.5, v_sc)
		if is_pouring:
			var fill_r: float = clampf((cycle - 0.62) / 0.35, 0.0, 1.0)
			draw_circle(Vector2(vx - 4.0, vy - 4.0), 6.0 + 7.0 * fill_r, SandColorPalette.get_sand_color(AppConfig.COLOR_STRAWBERRY))

		# 3. Title Banner Preview (top-right)
		var ti_meta: Dictionary = CosmeticCatalog.get_item(_title_id)
		var t_str: String = "«%s»" % str(ti_meta.get("name", "Viajera Curiosa"))
		var f: Font = AppConfig.get_display_font()
		if f == null:
			f = ThemeDB.fallback_font
		var pill_r: Rect2 = Rect2(150.0, 18.0, w - 170.0, 44.0)
		draw_rect(pill_r, Color("#FFF6E0"))
		draw_rect(pill_r, Color("#D69754"), false, 2.5)
		draw_string(f, Vector2(pill_r.position.x + 12.0, pill_r.position.y + 29.0), t_str, HORIZONTAL_ALIGNMENT_CENTER, pill_r.size.x - 24.0, 17, Color("#7A3918"))

		# 4. Celebration Burst Demo!
		if _cel_t > 0.0:
			var c_meta: Dictionary = CosmeticCatalog.get_item(_cel_id)
			var c_cols: Array = c_meta.get("colors", [Color("#FF4F79"), Color("#FFD236"), Color("#38B6FF")])
			var u_c: float = 1.0 - (_cel_t / 1.35)
			var cc: Vector2 = Vector2(w * 0.62, h * 0.45)
			for ci: int in range(28):
				var ang: float = float(ci) * (TAU / 28.0) + 0.3
				var dist: float = (30.0 + float(ci % 5) * 18.0) * u_c * 2.2
				var cp2: Vector2 = cc + Vector2(cos(ang) * dist, sin(ang) * dist + u_c * u_c * 45.0)
				var col_p: Color = c_cols[ci % c_cols.size()]
				col_p.a = 1.0 - u_c
				draw_rect(Rect2(cp2.x - 4.0, cp2.y - 4.0, 8.0, 8.0), col_p)
