class_name GarageLevelSelect
extends Control

## Cozy Sand — Full-Screen Touch-Scrollable Garage Challenge Chapter & 100-Level Selector (M9 Phase H.1).
## Presents Camila's journey across all 10 themed garages (G001..G100):
## - Full-bleed responsive screen with smooth inertial CozyTouchScroll (even over interactive level tiles!)
## - Quick "Ir a mi desafío" jump button + live medal tally + equipped Camila car showcase
## - 10 destination-themed chapter plaques showing progress, medals, unlocked car reward, and 10 tactile level tiles.

signal back_pressed()
signal level_selected(level_number: int)
signal wardrobe_pressed()

var save_manager: SaveManager = null

var _top_margin: MarginContainer = null
var _summary_lbl: Label = null
var _scroll: ScrollContainer = null
var _touch_scroll: CozyTouchScroll = null
var _list_vb: VBoxContainer = null
var _chapter_anchors: Dictionary = {}  # chapter_num -> Control


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_shell()


func open_selector(p_save: SaveManager) -> void:
	save_manager = p_save
	visible = true
	_rebuild_chapters()
	if _top_margin != null:
		AppConfig.apply_safe_area_margins(_top_margin, 12)
	call_deferred("scroll_to_current_challenge")


func close_selector() -> void:
	visible = false


func scroll_to_current_challenge() -> void:
	if _scroll == null or save_manager == null:
		return
	var target_lvl: int = save_manager.get_garage_highest_unlocked()
	var ch_num: int = clampi(((target_lvl - 1) / 10) + 1, 1, 10)
	if _chapter_anchors.has(ch_num):
		var anchor: Control = _chapter_anchors[ch_num] as Control
		if anchor != null and is_instance_valid(anchor):
			_scroll.scroll_vertical = maxi(0, int(anchor.position.y) - 12)


func _build_shell() -> void:
	var bg: ColorRect = ColorRect.new()
	bg.color = Color("#1E2836")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var main_vb: VBoxContainer = VBoxContainer.new()
	main_vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	main_vb.add_theme_constant_override("separation", 0)
	add_child(main_vb)

	# Sticky Top Header
	var header_panel: PanelContainer = PanelContainer.new()
	var hsb: StyleBoxFlat = StyleBoxFlat.new()
	hsb.bg_color = Color("#FFF7EB")
	hsb.border_color = Color("#C98A4E")
	hsb.border_width_bottom = 4
	header_panel.add_theme_stylebox_override("panel", hsb)
	main_vb.add_child(header_panel)

	_top_margin = MarginContainer.new()
	_top_margin.add_theme_constant_override("margin_left", 12)
	_top_margin.add_theme_constant_override("margin_right", 12)
	_top_margin.add_theme_constant_override("margin_top", 12)
	_top_margin.add_theme_constant_override("margin_bottom", 10)
	header_panel.add_child(_top_margin)

	var hv: VBoxContainer = VBoxContainer.new()
	hv.add_theme_constant_override("separation", 8)
	_top_margin.add_child(hv)

	var row1: HBoxContainer = HBoxContainer.new()
	row1.add_theme_constant_override("separation", 10)
	hv.add_child(row1)

	var back_btn: Button = CozyCraftWidgets.create_round_icon_button("back", Color("#3AA4E8"), 50)
	back_btn.pressed.connect(func() -> void:
		close_selector()
		emit_signal("back_pressed")
	)
	row1.add_child(back_btn)

	var title_vb: VBoxContainer = VBoxContainer.new()
	title_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_vb.add_theme_constant_override("separation", 0)
	row1.add_child(title_vb)

	var title_l: Label = Label.new()
	title_l.text = "El Garaje de Camila"
	title_l.add_theme_font_override("font", AppConfig.get_display_font())
	title_l.add_theme_font_size_override("font_size", 24)
	title_l.add_theme_color_override("font_color", Color("#C21C40"))
	title_vb.add_child(title_l)

	_summary_lbl = Label.new()
	_summary_lbl.add_theme_font_override("font", AppConfig.get_ui_font())
	_summary_lbl.add_theme_font_size_override("font_size", 14)
	_summary_lbl.add_theme_color_override("font_color", Color("#6B462E"))
	title_vb.add_child(_summary_lbl)

	var jump_btn: Button = CozyCraftWidgets.make_candy_button("Mi desafío", Color("#28BA68"), 116, 46, 15)
	jump_btn.pressed.connect(scroll_to_current_challenge)
	row1.add_child(jump_btn)

	var car_btn: Button = CozyCraftWidgets.make_candy_button("Autos", Color("#E52B50"), 88, 46, 15)
	car_btn.pressed.connect(func() -> void: emit_signal("wardrobe_pressed"))
	row1.add_child(car_btn)

	# Full-screen touch-scrollable chapter road
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	main_vb.add_child(_scroll)
	_touch_scroll = CozyTouchScroll.attach(_scroll)

	var pad_m: MarginContainer = MarginContainer.new()
	pad_m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad_m.add_theme_constant_override("margin_left", 14)
	pad_m.add_theme_constant_override("margin_right", 14)
	pad_m.add_theme_constant_override("margin_top", 14)
	pad_m.add_theme_constant_override("margin_bottom", 28)
	_scroll.add_child(pad_m)

	_list_vb = VBoxContainer.new()
	_list_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_vb.add_theme_constant_override("separation", 16)
	pad_m.add_child(_list_vb)


func _rebuild_chapters() -> void:
	for c: Node in _list_vb.get_children():
		c.queue_free()
	_chapter_anchors.clear()

	var comp_total: int = save_manager.get_garage_completed_count() if save_manager != null else 0
	var mc: Dictionary = save_manager.get_garage_medal_counts() if save_manager != null else {"gold": 0, "silver": 0, "bronze": 0}
	_summary_lbl.text = "%d/100 desafíos  ·  Oro %d  ·  Plata %d  ·  Bronce %d" % [
		comp_total, int(mc.get("gold", 0)), int(mc.get("silver", 0)), int(mc.get("bronze", 0))
	]

	var highest: int = save_manager.get_garage_highest_unlocked() if save_manager != null else 1
	var disp: Font = AppConfig.get_display_font()
	var ui: Font = AppConfig.get_ui_font()

	for ch_info: Dictionary in GarageLevelCatalog.get_chapters():
		var ch_num: int = int(ch_info["chapter"])
		var dest_id: String = str(ch_info["destination_id"])
		var th: Dictionary = DestinationTheme.get_theme(dest_id)
		var accent: Color = th.get("hud_accent", Color("#FF9E44")) as Color
		var prog: Dictionary = GarageProgression.get_chapter_progress(save_manager, ch_num)

		var card: PanelContainer = PanelContainer.new()
		card.mouse_filter = Control.MOUSE_FILTER_PASS
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var csb: StyleBoxFlat = StyleBoxFlat.new()
		csb.bg_color = Color("#FFF9F0")
		csb.border_color = accent
		csb.set_border_width_all(3)
		csb.set_corner_radius_all(20)
		csb.content_margin_left = 14
		csb.content_margin_right = 14
		csb.content_margin_top = 12
		csb.content_margin_bottom = 14
		card.add_theme_stylebox_override("panel", csb)
		_list_vb.add_child(card)
		_chapter_anchors[ch_num] = card

		var cv: VBoxContainer = VBoxContainer.new()
		cv.mouse_filter = Control.MOUSE_FILTER_PASS
		cv.add_theme_constant_override("separation", 10)
		card.add_child(cv)

		# Chapter header banner
		var ch_hb: HBoxContainer = HBoxContainer.new()
		ch_hb.mouse_filter = Control.MOUSE_FILTER_PASS
		cv.add_child(ch_hb)

		var ch_tv: VBoxContainer = VBoxContainer.new()
		ch_tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ch_tv.mouse_filter = Control.MOUSE_FILTER_PASS
		ch_hb.add_child(ch_tv)

		var ch_title: Label = Label.new()
		ch_title.text = "Capítulo %d · %s" % [ch_num, str(ch_info["destination_name"])]
		ch_title.add_theme_font_override("font", disp)
		ch_title.add_theme_font_size_override("font_size", 19)
		ch_title.add_theme_color_override("font_color", Color("#3D2314"))
		ch_tv.add_child(ch_title)

		var car_item: Dictionary = CosmeticCatalog.get_item(str(ch_info["reward_vehicle_id"]))
		var car_name: String = str(car_item.get("name", ""))
		var car_unlocked: bool = save_manager != null and save_manager.unlocked_cosmetics.has(str(ch_info["reward_vehicle_id"]))
		var ch_sub: Label = Label.new()
		ch_sub.text = "%s  ·  %d/10  ·  Oro %d  ·  Auto: %s%s" % [
			str(ch_info["garage_title"]), int(prog["completed"]), int(prog["gold"]),
			car_name, " ✓" if car_unlocked else ""
		]
		ch_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ch_sub.add_theme_font_override("font", ui)
		ch_sub.add_theme_font_size_override("font_size", 13)
		ch_sub.add_theme_color_override("font_color", Color("#7A5236"))
		ch_tv.add_child(ch_sub)

		# 5x2 Grid of tactile level tiles (generous >= 56px tall buttons!)
		var grid: GridContainer = GridContainer.new()
		grid.columns = 5
		grid.mouse_filter = Control.MOUSE_FILTER_PASS
		grid.add_theme_constant_override("h_separation", 8)
		grid.add_theme_constant_override("v_separation", 8)
		cv.add_child(grid)

		var l_start: int = int(ch_info["level_start"])
		var l_end: int = int(ch_info["level_end"])
		for num: int in range(l_start, l_end + 1):
			var lid: String = "G%03d" % num
			var unlocked: bool = (num <= highest)
			var done: bool = save_manager != null and save_manager.is_garage_level_completed(lid)
			var medal: String = save_manager.get_garage_medal(lid) if save_manager != null else GarageRules.MEDAL_NONE
			var is_next: bool = (num == highest) and not done

			var tile: Button = Button.new()
			tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			tile.custom_minimum_size = Vector2(56, 62)
			tile.mouse_filter = Control.MOUSE_FILTER_PASS
			tile.disabled = not unlocked
			tile.add_theme_font_override("font", disp)
			tile.add_theme_font_size_override("font_size", 17)

			var star_txt: String = ""
			if medal == GarageRules.MEDAL_GOLD:
				star_txt = "\n★ ORO"
			elif medal == GarageRules.MEDAL_SILVER:
				star_txt = "\n★ PLATA"
			elif medal == GarageRules.MEDAL_BRONZE:
				star_txt = "\n★ BR."
			elif is_next:
				star_txt = "\n▶"
			elif not unlocked:
				star_txt = "\n🔒"
			tile.text = "%d%s" % [num, star_txt]

			var bg_col: Color = Color("#D6CEC4")
			var bd_col: Color = Color("#A89E94")
			var fg_col: Color = Color("#7A7068")
			if done:
				bg_col = GarageRules.medal_color(medal).lightened(0.28)
				bd_col = GarageRules.medal_color(medal).darkened(0.25)
				fg_col = Color("#3D2314")
			elif is_next:
				bg_col = Color("#E52B50")
				bd_col = Color("#8C0E28")
				fg_col = Color("#FFFFFF")
			elif unlocked:
				bg_col = Color("#FFF0DC")
				bd_col = accent
				fg_col = Color("#3D2314")

			var tsb: StyleBoxFlat = StyleBoxFlat.new()
			tsb.bg_color = bg_col
			tsb.border_color = bd_col
			tsb.set_border_width_all(3)
			tsb.set_corner_radius_all(14)
			tile.add_theme_stylebox_override("normal", tsb)
			tile.add_theme_stylebox_override("hover", tsb)
			tile.add_theme_stylebox_override("pressed", tsb)
			tile.add_theme_stylebox_override("disabled", tsb)
			tile.add_theme_color_override("font_color", fg_col)
			tile.add_theme_color_override("font_disabled_color", fg_col)

			var lv_num: int = num
			tile.pressed.connect(func() -> void:
				if _touch_scroll != null and _touch_scroll.is_click_suppressed():
					return
				emit_signal("level_selected", lv_num)
			)
			grid.add_child(tile)
	if _touch_scroll != null:
		_touch_scroll.fix_child_mouse_filters()
