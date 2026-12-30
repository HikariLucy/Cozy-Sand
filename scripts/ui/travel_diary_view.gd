class_name TravelDiaryView
extends Control

## Cozy Sand — Full-Screen Illustrated Travel Diary Album (Mobile UX & Living Worlds).
## Replaces the cramped modal diary with a full-screen, touch-scrollable scrapbook album:
## - Large, high-resolution mounted Camila travel postcards (original illustrations preserved intact!)
## - True Android touch-drag + inertia vertical scrolling via CozyTouchScroll
## - Full-size unobstructed postcard viewer with zero timer
## - Clear destination dividers, chapter seals, and sealed mystery envelopes for pending memories
## - Sticky top bar with >= 56px touch-friendly Back button respecting Android safe areas

signal closed()
signal wardrobe_requested()

const CAMILA_AVATAR_PATH: String = "res://assets/textures/camila/camila_victory.jpg"
const TABS: Array[Array] = [
	["profile", "Mi viaje"],
	["postcards", "Postales"],
	["achievements", "Logros"],
	["collections", "Colecciones"],
	["stats", "Estadísticas"],
]

var save_manager: SaveManager = null
var sfx: SoundFX = null

var _margin: MarginContainer = null
var _scroll: ScrollContainer = null
var _touch_scroll: CozyTouchScroll = null
var _content_vb: VBoxContainer = null
var _count_lbl: Label = null
var _active_tab: String = "postcards"
var _tab_buttons: Dictionary = {}
var _zoom_overlay: Control = null
var _zoom_img: TextureRect = null
var _zoom_title: Label = null
var _zoom_caption: Label = null
var _thumb_cache: Dictionary = {}  # image_path -> lightweight 420x315 ImageTexture (saves ~8x VRAM across 20 postcards!)


static func _make_postcard_thumbnail(res_path: String, cache: Dictionary) -> Texture2D:
	if res_path == "":
		return null
	if cache.has(res_path):
		return cache[res_path] as Texture2D
	if not ResourceLoader.exists(res_path):
		return null
	var full_tex: Texture2D = load(res_path) as Texture2D
	if full_tex == null:
		return null
	var img: Image = full_tex.get_image()
	if img != null and not img.is_empty():
		var thumb: Image = img.duplicate() as Image
		if thumb.is_compressed():
			thumb.decompress()
		if thumb.get_width() > 440:
			var aspect: float = float(thumb.get_height()) / float(maxi(1, thumb.get_width()))
			thumb.resize(440, maxi(120, int(round(440.0 * aspect))), Image.INTERPOLATE_BILINEAR)
		var t_tex: ImageTexture = ImageTexture.create_from_image(thumb)
		cache[res_path] = t_tex
		return t_tex
	cache[res_path] = full_tex
	return full_tex


func setup(p_save: SaveManager, p_sfx: SoundFX) -> void:
	save_manager = p_save
	sfx = p_sfx
	if _margin == null:
		_build_ui()


func open_diary(initial_tab: String = "postcards") -> void:
	if _margin == null:
		_build_ui()
	_active_tab = initial_tab
	_refresh_tab_buttons()
	rebuild_album()
	visible = true
	if _touch_scroll != null:
		_touch_scroll.scroll_to_y(0.0, true)
	if is_inside_tree() and DisplayServer.get_name() != "headless":
		modulate.a = 0.0
		var tw: Tween = create_tween()
		tw.tween_property(self, "modulate:a", 1.0, 0.18)
	else:
		modulate.a = 1.0


func set_active_tab(tab_id: String) -> void:
	_active_tab = tab_id
	_refresh_tab_buttons()
	rebuild_album()
	if _touch_scroll != null:
		_touch_scroll.scroll_to_y(0.0, true)


func get_active_tab() -> String:
	return _active_tab


func close_diary() -> void:
	if _zoom_overlay != null and _zoom_overlay.visible:
		_zoom_overlay.visible = false
	if _zoom_img != null:
		_zoom_img.texture = null
	if visible:
		visible = false
		closed.emit()


func get_scroll_container() -> ScrollContainer:
	return _scroll


func get_touch_scroll() -> CozyTouchScroll:
	return _touch_scroll


func get_thumbnail_cache_count() -> int:
	return _thumb_cache.size()


func close_postcard_zoom() -> void:
	if _zoom_overlay != null:
		_zoom_overlay.visible = false
	if _zoom_img != null:
		_zoom_img.texture = null


func open_postcard_zoom(pc: Dictionary) -> void:
	if _zoom_overlay == null:
		return
	_zoom_title.text = "«%s»" % str(pc.get("title", "Recuerdo"))
	_zoom_caption.text = str(pc.get("caption", ""))
	var tex: Texture2D = load(str(pc.get("image_path", ""))) as Texture2D
	_zoom_img.texture = tex
	_zoom_overlay.visible = true
	if save_manager != null:
		ProgressionObserver.record_postcard_zoomed(save_manager)
	if is_inside_tree() and DisplayServer.get_name() != "headless":
		_zoom_overlay.modulate.a = 0.0
		var tw: Tween = create_tween()
		tw.tween_property(_zoom_overlay, "modulate:a", 1.0, 0.20)
	else:
		_zoom_overlay.modulate.a = 1.0


func _build_ui() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	z_index = 25

	# Full-screen warm linen-parchment album backdrop
	var bg: ColorRect = ColorRect.new()
	bg.color = Color("#F9EFE0")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	_margin = MarginContainer.new()
	_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_margin)
	AppConfig.apply_safe_area_margins(_margin, 14)

	var root_vb: VBoxContainer = VBoxContainer.new()
	root_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_theme_constant_override("separation", 12)
	_margin.add_child(root_vb)

	# Sticky Top Album Navigation Header (>= 58px touch buttons, high contrast)
	var hdr_panel: PanelContainer = PanelContainer.new()
	hdr_panel.add_theme_stylebox_override(
		"panel",
		AppConfig.make_panel_style(Color("#FFF9ED"), Color("#984CEB"), 22, 3, 10)
	)
	root_vb.add_child(hdr_panel)

	var hdr: HBoxContainer = HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 12)
	hdr_panel.add_child(hdr)

	var back_btn: Button = CozyCraftWidgets.create_round_icon_button("back", Color("#984CEB"), 58, sfx)
	back_btn.tooltip_text = "Volver"
	back_btn.pressed.connect(func() -> void:
		if sfx != null:
			sfx.play("tap_ok")
		close_diary()
	)
	hdr.add_child(back_btn)

	var title_vb: VBoxContainer = VBoxContainer.new()
	title_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_vb.add_theme_constant_override("separation", 2)
	hdr.add_child(title_vb)

	var df: Font = AppConfig.get_display_font()
	var title_lbl: Label = Label.new()
	title_lbl.text = "Diario de Viaje de Camila"
	title_lbl.add_theme_font_size_override("font_size", 24)
	if df != null:
		title_lbl.add_theme_font_override("font", df)
	title_lbl.add_theme_color_override("font_color", Color("#5B238A"))
	title_vb.add_child(title_lbl)

	_count_lbl = Label.new()
	_count_lbl.text = "0 de 4 postales coleccionadas"
	_count_lbl.add_theme_font_size_override("font_size", 16)
	_count_lbl.add_theme_color_override("font_color", AppConfig.TEXT_MUTED)
	title_vb.add_child(_count_lbl)

	var ward_btn: Button = Button.new()
	ward_btn.text = "Vestidor"
	ward_btn.custom_minimum_size = Vector2(118, 52)
	ward_btn.add_theme_font_size_override("font_size", 16)
	CozyCraftWidgets.style_candy_button(ward_btn, Color("#F23B6A"), Color("#FFFFFF"), 16, 4, sfx, true)
	ward_btn.pressed.connect(func() -> void:
		if sfx != null:
			sfx.play("tap_ok")
		wardrobe_requested.emit()
	)
	hdr.add_child(ward_btn)

	# 5 Touch-Friendly Section Tabs (Mi viaje | Postales | Logros | Colecciones | Estadísticas)
	var tab_bar: HBoxContainer = HBoxContainer.new()
	tab_bar.add_theme_constant_override("separation", 5)
	root_vb.add_child(tab_bar)
	_tab_buttons.clear()
	for te: Array in TABS:
		var tid: String = str(te[0])
		var tb: Button = Button.new()
		tb.text = str(te[1])
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.custom_minimum_size = Vector2(0, 48)
		tb.add_theme_font_size_override("font_size", 14)
		var cap_tid: String = tid
		tb.pressed.connect(func() -> void:
			if sfx != null:
				sfx.play("tap_ok")
			set_active_tab(cap_tid)
		)
		tab_bar.add_child(tb)
		_tab_buttons[tid] = tb
	_refresh_tab_buttons()

	# Full-screen vertical touch-scrollable scrapbook body
	_scroll = ScrollContainer.new()
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root_vb.add_child(_scroll)

	_content_vb = VBoxContainer.new()
	_content_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content_vb.add_theme_constant_override("separation", 18)
	_scroll.add_child(_content_vb)

	_touch_scroll = CozyTouchScroll.attach(_scroll)

	# Full-size Postcard Zoom Overlay
	_build_zoom_overlay()


func _build_zoom_overlay() -> void:
	_zoom_overlay = Control.new()
	_zoom_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_zoom_overlay.visible = false
	_zoom_overlay.z_index = 40
	add_child(_zoom_overlay)

	var zbg: ColorRect = ColorRect.new()
	zbg.color = Color(0.06, 0.08, 0.14, 0.90)
	zbg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_zoom_overlay.add_child(zbg)

	var zm: MarginContainer = MarginContainer.new()
	zm.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_zoom_overlay.add_child(zm)
	AppConfig.apply_safe_area_margins(zm, 18)

	var zvb: VBoxContainer = VBoxContainer.new()
	zvb.alignment = BoxContainer.ALIGNMENT_CENTER
	zvb.add_theme_constant_override("separation", 16)
	zm.add_child(zvb)

	var df: Font = AppConfig.get_display_font()
	_zoom_title = Label.new()
	_zoom_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_zoom_title.add_theme_font_size_override("font_size", 28)
	if df != null:
		_zoom_title.add_theme_font_override("font", df)
	_zoom_title.add_theme_color_override("font_color", Color("#FFF8E8"))
	zvb.add_child(_zoom_title)

	var frame: PanelContainer = PanelContainer.new()
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.add_theme_stylebox_override("panel", AppConfig.make_panel_style(Color("#FFFDF7"), Color("#E8B968"), 22, 5, 12))
	zvb.add_child(frame)

	_zoom_img = TextureRect.new()
	_zoom_img.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_zoom_img.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_zoom_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_zoom_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_zoom_img.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	frame.add_child(_zoom_img)

	_zoom_caption = Label.new()
	_zoom_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_zoom_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_zoom_caption.add_theme_font_size_override("font_size", 19)
	_zoom_caption.add_theme_color_override("font_color", Color("#FFF6E4"))
	zvb.add_child(_zoom_caption)

	var close_z: Button = Button.new()
	close_z.text = "Volver al Álbum"
	close_z.custom_minimum_size = Vector2(0, 64)
	close_z.add_theme_font_size_override("font_size", 22)
	CozyCraftWidgets.style_candy_button(close_z, Color("#1EA8D8"), Color("#FFFFFF"), 22, 6, sfx, true)
	close_z.pressed.connect(func() -> void:
		if sfx != null:
			sfx.play("tap_ok")
		close_postcard_zoom()
	)
	zvb.add_child(close_z)


func _refresh_tab_buttons() -> void:
	for tid: String in _tab_buttons.keys():
		var tb: Button = _tab_buttons[tid] as Button
		if tb != null:
			var sel: bool = (tid == _active_tab)
			CozyCraftWidgets.style_candy_button(tb, Color("#984CEB") if sel else Color("#EADAC1"), Color("#FFFFFF") if sel else AppConfig.TEXT_DARK, 14, 5 if sel else 2, sfx, sel)


func rebuild_album() -> void:
	if _content_vb == null:
		return
	for ch: Node in _content_vb.get_children():
		ch.queue_free()

	var unlocked_pcs: Array[String] = save_manager.unlocked_postcards if save_manager != null else []
	var earned_badges: Array[String] = save_manager.earned_badges if save_manager != null else []
	var total_impl: int = DestinationCatalog.get_implemented_postcard_count()
	var xp_snap: Dictionary = ExperienceManager.get_progress_snapshot(save_manager.player_xp if save_manager != null else 0)
	if _count_lbl != null:
		_count_lbl.text = "Nv. %d • %d/%d postales • %d/%d logros" % [
			int(xp_snap["level"]), unlocked_pcs.size(), total_impl,
			save_manager.unlocked_achievements.size() if save_manager != null else 0,
			AchievementCatalog.get_all().size(),
		]

	match _active_tab:
		"profile":
			_build_profile_section(xp_snap)
		"achievements":
			_build_achievements_section()
		"collections":
			_build_collections_section()
		"stats":
			_build_stats_section(xp_snap)
		_:
			_build_postcards_section(unlocked_pcs, earned_badges)


func _build_profile_section(xp_snap: Dictionary) -> void:
	var df: Font = AppConfig.get_display_font()
	var eq_title: Dictionary = CosmeticInventory.get_equipped_item(save_manager, CosmeticCatalog.CAT_TITLE)

	# Hero Profile Card: Camila's avatar, XP level, progress bar, equipped title!
	var hero: PanelContainer = PanelContainer.new()
	hero.add_theme_stylebox_override("panel", AppConfig.make_panel_style(Color("#FFFDF7"), Color("#FFAE2B"), 24, 3, 16))
	_content_vb.add_child(hero)

	var hvb: VBoxContainer = VBoxContainer.new()
	hvb.add_theme_constant_override("separation", 12)
	hero.add_child(hvb)

	var top_hb: HBoxContainer = HBoxContainer.new()
	top_hb.add_theme_constant_override("separation", 14)
	hvb.add_child(top_hb)

	var av_box: PanelContainer = PanelContainer.new()
	av_box.add_theme_stylebox_override("panel", AppConfig.make_panel_style(Color("#FFFFFF"), Color("#F23B6A"), 20, 3, 4))
	var av_img: TextureRect = TextureRect.new()
	av_img.custom_minimum_size = Vector2(118, 118)
	av_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	av_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	if ResourceLoader.exists(CAMILA_AVATAR_PATH):
		av_img.texture = load(CAMILA_AVATAR_PATH) as Texture2D
	av_box.add_child(av_img)
	top_hb.add_child(av_box)

	var p_info: VBoxContainer = VBoxContainer.new()
	p_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p_info.add_theme_constant_override("separation", 4)
	top_hb.add_child(p_info)

	var name_l: Label = Label.new()
	name_l.text = "Camila • Nivel %d / %d" % [int(xp_snap["level"]), ExperienceManager.MAX_LEVEL]
	name_l.add_theme_font_size_override("font_size", 24)
	if df != null:
		name_l.add_theme_font_override("font", df)
	name_l.add_theme_color_override("font_color", AppConfig.TEXT_DARK)
	p_info.add_child(name_l)

	var title_l: Label = Label.new()
	title_l.text = "«%s»" % str(eq_title.get("name", "Viajera Curiosa"))
	title_l.add_theme_font_size_override("font_size", 18)
	if df != null:
		title_l.add_theme_font_override("font", df)
	title_l.add_theme_color_override("font_color", Color("#984CEB"))
	p_info.add_child(title_l)

	var rank_l: Label = Label.new()
	rank_l.text = "%s • %d XP totales" % [str(xp_snap["rank_label"]), int(xp_snap["total_xp"])]
	rank_l.add_theme_font_size_override("font_size", 14)
	rank_l.add_theme_color_override("font_color", AppConfig.TEXT_MUTED)
	p_info.add_child(rank_l)

	var xp_bar: ProgressBar = CozyCraftWidgets.create_sand_progress_bar(Color("#1EC47C"), 22.0)
	xp_bar.value = float(xp_snap["progress_ratio"]) * 100.0
	hvb.add_child(xp_bar)

	var xp_sub: Label = Label.new()
	if bool(xp_snap["is_max"]):
		xp_sub.text = "¡Nivel máximo alcanzado! Gracias por recorrer todos los horizontes."
	else:
		xp_sub.text = "%d / %d XP para alcanzar el Nivel %d" % [int(xp_snap["xp_in_level"]), int(xp_snap["xp_for_next"]), int(xp_snap["level"]) + 1]
	xp_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	xp_sub.add_theme_font_size_override("font_size", 14)
	xp_sub.add_theme_color_override("font_color", Color("#14784B"))
	hvb.add_child(xp_sub)

	# Cozy Milestone Summary Grid (2 columns)
	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	_content_vb.add_child(grid)

	var lvls_done: int = save_manager.completed_levels.size() if save_manager != null else 0
	var dests_done: int = save_manager.completed_destinations.size() if save_manager != null else 0
	var pcs_done: int = save_manager.unlocked_postcards.size() if save_manager != null else 0
	var achs_done: int = save_manager.unlocked_achievements.size() if save_manager != null else 0
	var cos_done: int = CosmeticInventory.count_non_default_unlocked(save_manager) + 5
	var cols_done: int = CosmeticInventory.get_completed_collections(save_manager).size()

	for metric_card: Array in [
		["Niveles superados", "%d / 100" % lvls_done, Color("#1EC47C")],
		["Destinos completos", "%d / 10" % dests_done, Color("#1EA8D8")],
		["Postales obtenidas", "%d / 20" % pcs_done, Color("#FF844B")],
		["Logros conseguidos", "%d / %d" % [achs_done, AchievementCatalog.get_all().size()], Color("#FFAE2B")],
		["Cosméticos gratuitos", "%d / %d" % [cos_done, CosmeticCatalog.get_all_items().size()], Color("#984CEB")],
		["Colecciones completas", "%d / 5" % cols_done, Color("#F23B6A")],
	]:
		grid.add_child(_make_cozy_metric_card(str(metric_card[0]), str(metric_card[1]), metric_card[2] as Color))

	var open_w_btn: Button = Button.new()
	open_w_btn.text = "Personalizar en el Vestidor de Camila"
	open_w_btn.custom_minimum_size = Vector2(0, 58)
	open_w_btn.add_theme_font_size_override("font_size", 19)
	CozyCraftWidgets.style_candy_button(open_w_btn, Color("#F23B6A"), Color("#FFFFFF"), 18, 6, sfx, true)
	open_w_btn.pressed.connect(func() -> void:
		if sfx != null:
			sfx.play("tap_ok")
		wardrobe_requested.emit()
	)
	_content_vb.add_child(open_w_btn)


func _build_achievements_section() -> void:
	var df: Font = AppConfig.get_display_font()
	var total_all: int = AchievementCatalog.get_all().size()
	var done_all: int = save_manager.unlocked_achievements.size() if save_manager != null else 0

	var hdr_card: PanelContainer = PanelContainer.new()
	hdr_card.add_theme_stylebox_override("panel", AppConfig.make_panel_style(Color("#FFF5DE"), Color("#FFAE2B"), 18, 3, 12))
	var hl: Label = Label.new()
	hl.text = "Logros del Viaje: %d / %d desbloqueados (100%% offline y gratuitos)" % [done_all, total_all]
	hl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hl.add_theme_font_size_override("font_size", 17)
	if df != null:
		hl.add_theme_font_override("font", df)
	hl.add_theme_color_override("font_color", Color("#7A3F12"))
	hdr_card.add_child(hl)
	_content_vb.add_child(hdr_card)

	for cat: String in AchievementCatalog.CATEGORIES:
		var cat_lbl: Label = Label.new()
		cat_lbl.text = AchievementCatalog.get_category_label(cat)
		cat_lbl.add_theme_font_size_override("font_size", 21)
		if df != null:
			cat_lbl.add_theme_font_override("font", df)
		cat_lbl.add_theme_color_override("font_color", Color("#5B238A"))
		_content_vb.add_child(cat_lbl)

		for ach: Dictionary in AchievementCatalog.get_by_category(cat):
			var st: Dictionary = AchievementTracker.get_achievement_state(save_manager, str(ach["id"]))
			var unl: bool = bool(st["unlocked"])
			var secret_locked: bool = bool(st["is_secret"]) and not unl

			var card: PanelContainer = PanelContainer.new()
			var bg: Color = Color("#EEFCF3") if unl else Color("#FFFDF8")
			var rim: Color = Color("#1EC47C") if unl else Color("#D8C3A4")
			card.add_theme_stylebox_override("panel", AppConfig.make_panel_style(bg, rim, 16, 2, 10))
			_content_vb.add_child(card)

			var vb: VBoxContainer = VBoxContainer.new()
			vb.add_theme_constant_override("separation", 4)
			card.add_child(vb)

			var row: HBoxContainer = HBoxContainer.new()
			row.add_theme_constant_override("separation", 8)
			vb.add_child(row)

			var nm: Label = Label.new()
			nm.text = ("★ " + str(st["name"])) if unl else ("✦ Logro Secreto" if secret_locked else str(st["name"]))
			nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			nm.add_theme_font_size_override("font_size", 17)
			if df != null:
				nm.add_theme_font_override("font", df)
			nm.add_theme_color_override("font_color", Color("#14784B") if unl else AppConfig.TEXT_DARK)
			row.add_child(nm)

			var xp_tag: Label = Label.new()
			var cos_id: String = str(st["cosmetic_reward"])
			var rew_txt: String = "+%d XP" % int(st["xp_reward"])
			if cos_id != "":
				var cm: Dictionary = CosmeticCatalog.get_item(cos_id)
				if not cm.is_empty():
					rew_txt += " + %s" % str(cm["name"])
			xp_tag.text = rew_txt
			xp_tag.add_theme_font_size_override("font_size", 13)
			xp_tag.add_theme_color_override("font_color", Color("#8E5CE6"))
			row.add_child(xp_tag)

			var desc: Label = Label.new()
			desc.text = str(st["secret_hint"]) if secret_locked else str(st["description"])
			desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			desc.add_theme_font_size_override("font_size", 14)
			desc.add_theme_color_override("font_color", AppConfig.TEXT_MUTED)
			vb.add_child(desc)

			var bar: ProgressBar = CozyCraftWidgets.create_sand_progress_bar(Color("#1EC47C") if unl else Color("#1EA8D8"), 12.0)
			bar.value = float(st["ratio"]) * 100.0
			vb.add_child(bar)

			var foot: Label = Label.new()
			if unl:
				var ts: int = int(st["unlocked_at_unix"])
				var d_str: String = Time.get_date_string_from_unix_time(ts) if ts > 0 else "Desbloqueado"
				foot.text = "Completado • %s" % d_str
				foot.add_theme_color_override("font_color", Color("#14784B"))
			else:
				foot.text = "Progreso: %d / %d" % [int(st["current"]), int(st["target"])]
				foot.add_theme_color_override("font_color", AppConfig.TEXT_MUTED)
			foot.add_theme_font_size_override("font_size", 12)
			vb.add_child(foot)


func _build_collections_section() -> void:
	var df: Font = AppConfig.get_display_font()
	for col: Dictionary in CosmeticCatalog.get_collections():
		var pr: Dictionary = CosmeticInventory.get_collection_progress(save_manager, str(col["id"]))
		var done: bool = bool(pr.get("completed", false))
		var acc: Color = pr.get("accent", Color("#FFAE2B"))

		var card: PanelContainer = PanelContainer.new()
		card.add_theme_stylebox_override("panel", AppConfig.make_panel_style(Color("#EEFCF3") if done else Color("#FFFDF8"), acc, 20, 3, 14))
		_content_vb.add_child(card)

		var vb: VBoxContainer = VBoxContainer.new()
		vb.add_theme_constant_override("separation", 6)
		card.add_child(vb)

		var tl: Label = Label.new()
		tl.text = ("%s  ★ ¡Completa!" if done else "%s  (%d/%d)") % ([str(pr["name"])] if done else [str(pr["name"]), int(pr["owned"]), int(pr["total"])])
		tl.add_theme_font_size_override("font_size", 20)
		if df != null:
			tl.add_theme_font_override("font", df)
		tl.add_theme_color_override("font_color", AppConfig.TEXT_DARK)
		vb.add_child(tl)

		var sl: Label = Label.new()
		sl.text = str(pr["subtitle"])
		sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sl.add_theme_font_size_override("font_size", 14)
		sl.add_theme_color_override("font_color", AppConfig.TEXT_MUTED)
		vb.add_child(sl)

		var bar: ProgressBar = CozyCraftWidgets.create_sand_progress_bar(acc, 14.0)
		bar.value = (float(int(pr["owned"])) / float(maxi(1, int(pr["total"])))) * 100.0
		vb.add_child(bar)

		var item_names: Array[String] = []
		for iid: Variant in col.get("items", []):
			var m: Dictionary = CosmeticCatalog.get_item(str(iid))
			if not m.is_empty():
				var mark: String = "✓ " if CosmeticInventory.is_unlocked(save_manager, str(iid)) else "○ "
				item_names.append(mark + str(m["name"]))
		var list_l: Label = Label.new()
		list_l.text = "  •  ".join(item_names)
		list_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		list_l.add_theme_font_size_override("font_size", 13)
		list_l.add_theme_color_override("font_color", AppConfig.TEXT_DARK)
		vb.add_child(list_l)

	var wb: Button = Button.new()
	wb.text = "Ir al Vestidor para Equipar"
	wb.custom_minimum_size = Vector2(0, 54)
	wb.add_theme_font_size_override("font_size", 18)
	CozyCraftWidgets.style_candy_button(wb, Color("#8E5CE6"), Color("#FFFFFF"), 18, 5, sfx, true)
	wb.pressed.connect(func() -> void:
		if sfx != null:
			sfx.play("tap_ok")
		wardrobe_requested.emit()
	)
	_content_vb.add_child(wb)


func _build_stats_section(xp_snap: Dictionary) -> void:
	var note: PanelContainer = PanelContainer.new()
	note.add_theme_stylebox_override("panel", AppConfig.make_panel_style(Color("#FFF5DE"), Color("#D69754"), 16, 2, 12))
	var nl: Label = Label.new()
	nl.text = "Recuerdos de tu ritmo de juego — sin cronómetros ni presiones, solo momentos cozy."
	nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nl.add_theme_font_size_override("font_size", 14)
	nl.add_theme_color_override("font_color", Color("#7C441A"))
	note.add_child(nl)
	_content_vb.add_child(note)

	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	_content_vb.add_child(grid)

	var s: SaveManager = save_manager
	var g_comp: int = s.get_garage_completed_count() if s != null else 0
	var g_med: Dictionary = s.get_garage_medal_counts() if s != null else {"gold": 0, "silver": 0, "bronze": 0}
	var g_st: Dictionary = s.get_garage_stats() if s != null else {}
	var g_ch: int = s.get_garage_completed_chapters().size() if s != null else 0
	var g_cars: int = 0
	if s != null:
		for cid: String in s.unlocked_cosmetics:
			if cid.begins_with("gcar_ch"):
				g_cars += 1
	var total_200: int = (s.completed_levels.size() if s != null else 0) + g_comp

	var entries: Array[Array] = [
		["Progreso Global", "%d / 200 niveles" % total_200, Color("#E52B50")],
		["Nivel de experiencia", "Nv. %d (%d XP)" % [int(xp_snap["level"]), int(xp_snap["total_xp"])], Color("#8E5CE6")],
		["Arena · Niveles", "%d / 100" % (s.completed_levels.size() if s != null else 0), Color("#1EA8D8")],
		["Arena · Destinos", "%d / 10" % (s.completed_destinations.size() if s != null else 0), Color("#F23B6A")],
		["Arena · Vehículos", str(s.vehicles_filled_total if s != null else 0), Color("#FFAE2B")],
		["Arena · Granos lógicos", str(s.logical_sand_collected_total if s != null else 0), Color("#E68B2E")],
		["Arena · Racha serena", "%d seguidas" % (s.best_win_streak if s != null else 0), Color("#2DB86A")],
		["Arena · Sin bloqueos", str(s.clean_clears_total if s != null else 0), Color("#38A4E0")],
		["Garaje · Desafíos", "%d / 100" % g_comp, Color("#E52B50")],
		["Garaje · Capítulos", "%d / 10" % g_ch, Color("#D96B27")],
		["Garaje · Medallas Oro", str(int(g_med.get("gold", 0))), Color("#E6A817")],
		["Garaje · Plata / Bronce", "%d / %d" % [int(g_med.get("silver", 0)), int(g_med.get("bronze", 0))], Color("#6E88A8")],
		["Garaje · Movimientos", str(int(g_st.get("total_moves", 0))), Color("#5B7CE6")],
		["Garaje · Récords batidos", str(int(g_st.get("records_beaten", 0))), Color("#1EC47C")],
		["Garaje · Sin pistas", str(int(g_st.get("no_hint_clears", 0))), Color("#2DB86A")],
		["Garaje · Pistas usadas", str(int(g_st.get("total_hints_used", 0))), Color("#A67C52")],
		["Autos de Camila", "%d / 10 especiales" % g_cars, Color("#C21C40")],
		["Victorias totales", str((s.total_victories if s != null else 0) + g_comp), Color("#1EC47C")],
	]
	for e: Array in entries:
		grid.add_child(_make_cozy_metric_card(str(e[0]), str(e[1]), e[2] as Color))


func _make_cozy_metric_card(label_txt: String, value_txt: String, accent: Color) -> PanelContainer:
	var df: Font = AppConfig.get_display_font()
	var card: PanelContainer = PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", AppConfig.make_panel_style(Color("#FFFDF8"), accent, 18, 2, 12))
	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 3)
	card.add_child(vb)
	var vl: Label = Label.new()
	vl.text = value_txt
	vl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vl.add_theme_font_size_override("font_size", 22)
	if df != null:
		vl.add_theme_font_override("font", df)
	vl.add_theme_color_override("font_color", accent.darkened(0.22))
	vb.add_child(vl)
	var ll: Label = Label.new()
	ll.text = label_txt
	ll.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ll.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ll.add_theme_font_size_override("font_size", 13)
	ll.add_theme_color_override("font_color", AppConfig.TEXT_MUTED)
	vb.add_child(ll)
	return card


func _build_postcards_section(unlocked_pcs: Array[String], earned_badges: Array[String]) -> void:
	var df: Font = AppConfig.get_display_font()
	var total_impl: int = DestinationCatalog.get_implemented_postcard_count()

	# Group postcards cleanly by Destination chapter!
	var dests: Array[Dictionary] = DestinationCatalog.get_destinations()
	var all_pcs: Array[Dictionary] = DestinationCatalog.get_postcards()

	for dest: Dictionary in dests:
		if not bool(dest["available"]):
			continue
		var did: String = str(dest["id"])
		var th: Dictionary = DestinationTheme.get_theme(did)
		var accent: Color = th.get("badge_color", Color("#1EA8D8"))
		var has_badge: bool = earned_badges.has(str(dest["chapter_badge_id"]))

		# Visual Destination Chapter Divider Banner
		var sep_card: PanelContainer = PanelContainer.new()
		sep_card.add_theme_stylebox_override("panel", AppConfig.make_panel_style(accent.lightened(0.84), accent, 20, 3, 14))
		var shb: HBoxContainer = HBoxContainer.new()
		shb.add_theme_constant_override("separation", 12)
		sep_card.add_child(shb)

		var badge_ico: TextureRect = TextureRect.new()
		badge_ico.texture = CozyIcons.get_icon("star_filled" if has_badge else "star_empty", Color("#FFD236") if has_badge else Color("#C8B498"), Color("#8F5508"))
		badge_ico.custom_minimum_size = Vector2(40, 40)
		badge_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		shb.add_child(badge_ico)

		var svb: VBoxContainer = VBoxContainer.new()
		svb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var dt_lbl: Label = Label.new()
		dt_lbl.text = "%d. %s" % [int(dest["index"]), str(dest["name"])]
		dt_lbl.add_theme_font_size_override("font_size", 22)
		if df != null:
			dt_lbl.add_theme_font_override("font", df)
		dt_lbl.add_theme_color_override("font_color", AppConfig.TEXT_DARK)
		svb.add_child(dt_lbl)

		var db_lbl: Label = Label.new()
		db_lbl.text = "Distintivo ganado: %s" % str(dest["chapter_badge_name"]) if has_badge else "Distintivo: %s (completa niveles %d–%d)" % [str(dest["chapter_badge_name"]), int(dest["level_start"]), int(dest["level_end"])]
		db_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		db_lbl.add_theme_font_size_override("font_size", 15)
		db_lbl.add_theme_color_override("font_color", Color("#14784B") if has_badge else AppConfig.TEXT_MUTED)
		svb.add_child(db_lbl)
		shb.add_child(svb)
		_content_vb.add_child(sep_card)

		# Postcards belonging to this destination
		for pc: Dictionary in all_pcs:
			if not bool(pc["implemented"]) or str(pc.get("destination_id", "")) != did:
				continue
			var pc_id: String = str(pc["id"])
			var is_unlocked: bool = unlocked_pcs.has(pc_id)

			var pcard: PanelContainer = PanelContainer.new()
			pcard.add_theme_stylebox_override(
				"panel",
				AppConfig.make_panel_style(Color("#FFFDF7") if is_unlocked else Color("#F3E7D2"), accent if is_unlocked else Color("#B8A48A"), 24, 3, 16)
			)
			var pvb: VBoxContainer = VBoxContainer.new()
			pvb.add_theme_constant_override("separation", 10)
			pcard.add_child(pvb)

			var stamp_row: HBoxContainer = HBoxContainer.new()
			stamp_row.add_theme_constant_override("separation", 8)
			pvb.add_child(stamp_row)

			var stamp: PanelContainer = PanelContainer.new()
			stamp.add_theme_stylebox_override("panel", AppConfig.make_panel_style(Color("#FFE8C8") if is_unlocked else Color("#E5D5BC"), accent.darkened(0.15) if is_unlocked else Color("#A59277"), 12, 2, 6))
			var st_l: Label = Label.new()
			st_l.text = "POSTAL • NIVEL %d" % int(pc["unlock_level"])
			st_l.add_theme_font_size_override("font_size", 14)
			if df != null:
				st_l.add_theme_font_override("font", df)
			st_l.add_theme_color_override("font_color", Color("#7C3A1D") if is_unlocked else AppConfig.TEXT_MUTED)
			stamp.add_child(st_l)
			stamp_row.add_child(stamp)

			if is_unlocked:
				var tl: Label = Label.new()
				tl.text = "«%s»" % str(pc["title"])
				tl.add_theme_font_size_override("font_size", 24)
				if df != null:
					tl.add_theme_font_override("font", df)
				tl.add_theme_color_override("font_color", Color("#7C2B40"))
				pvb.add_child(tl)

				# Large Polaroid Scrapbook Mat (original untouched high-res artwork!)
				var mat: PanelContainer = PanelContainer.new()
				mat.add_theme_stylebox_override("panel", AppConfig.make_panel_style(Color("#FFFFFF"), Color("#E6C89E"), 16, 3, 10))
				var img_r: TextureRect = TextureRect.new()
				img_r.custom_minimum_size = Vector2(0, 320)
				img_r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				img_r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
				img_r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
				img_r.texture = _make_postcard_thumbnail(str(pc["image_path"]), _thumb_cache)
				mat.add_child(img_r)
				pvb.add_child(mat)

				var cap: Label = Label.new()
				cap.text = str(pc["caption"])
				cap.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				cap.add_theme_font_size_override("font_size", 17)
				cap.add_theme_color_override("font_color", AppConfig.TEXT_DARK)
				pvb.add_child(cap)

				var view_btn: Button = Button.new()
				view_btn.text = "Ver Postal Completa"
				view_btn.icon = CozyIcons.get_icon("diary", Color("#FFF9ED"), Color("#0B5070"))
				view_btn.add_theme_constant_override("icon_max_width", 28)
				view_btn.custom_minimum_size = Vector2(0, 58)
				view_btn.add_theme_font_size_override("font_size", 20)
				CozyCraftWidgets.style_candy_button(view_btn, Color("#1EA8D8"), Color("#FFFFFF"), 18, 5, sfx, true)
				var pc_copy: Dictionary = pc.duplicate()
				view_btn.pressed.connect(func() -> void:
					if _touch_scroll != null and _touch_scroll.is_click_suppressed():
						return
					if sfx != null:
						sfx.play("tap_ok")
					open_postcard_zoom(pc_copy)
				)
				pvb.add_child(view_btn)
			else:
				var env_hb: HBoxContainer = HBoxContainer.new()
				env_hb.add_theme_constant_override("separation", 14)
				pvb.add_child(env_hb)

				var lock_ico: TextureRect = TextureRect.new()
				lock_ico.texture = CozyIcons.get_icon("lock", Color("#FFF8E8"), Color("#8F451A"))
				lock_ico.custom_minimum_size = Vector2(54, 54)
				lock_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				env_hb.add_child(lock_ico)

				var evb: VBoxContainer = VBoxContainer.new()
				evb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				evb.add_theme_constant_override("separation", 4)
				var et: Label = Label.new()
				et.text = "Sobre Sellado — Recuerdo por Descubrir"
				et.add_theme_font_size_override("font_size", 20)
				if df != null:
					et.add_theme_font_override("font", df)
				et.add_theme_color_override("font_color", AppConfig.TEXT_DARK)
				evb.add_child(et)

				var eh: Label = Label.new()
				eh.text = "Completa el Nivel %d en %s para abrir esta postal especial y guardarla en tu álbum." % [int(pc["unlock_level"]), str(dest["name"])]
				eh.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				eh.add_theme_font_size_override("font_size", 16)
				eh.add_theme_color_override("font_color", AppConfig.TEXT_MUTED)
				evb.add_child(eh)
				env_hb.add_child(evb)

			_content_vb.add_child(pcard)

	# Complete Campaign Album Footer Card (10 Destinations • 20 Postcards)
	var all_done: bool = unlocked_pcs.size() >= total_impl and total_impl >= 20
	var fut_card: PanelContainer = PanelContainer.new()
	fut_card.add_theme_stylebox_override(
		"panel",
		AppConfig.make_panel_style(Color("#FFF3D0") if all_done else Color("#EFE2CE"), Color("#E69C32") if all_done else Color("#B69C7B"), 20, 2, 16)
	)
	var fut_lbl: Label = Label.new()
	if all_done:
		fut_lbl.text = "¡Álbum Completo de Camila!\nHas reunido las %d postales y los 10 distintivos de toda la campaña." % total_impl
		fut_lbl.add_theme_color_override("font_color", Color("#7C3A14"))
	else:
		fut_lbl.text = "Álbum de los 10 Destinos de Camila (%d/%d postales)\nCada 5 niveles desbloqueas un recuerdo ilustrado nuevo hasta llegar a Hogar, dulce hogar." % [unlocked_pcs.size(), total_impl]
		fut_lbl.add_theme_color_override("font_color", AppConfig.TEXT_MUTED)
	fut_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fut_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fut_lbl.add_theme_font_size_override("font_size", 16)
	fut_card.add_child(fut_lbl)
	_content_vb.add_child(fut_card)

	# Bottom breathing pad so the last card scrolls cleanly above Android navigation bar
	var pad: Control = Control.new()
	pad.custom_minimum_size = Vector2(0, 48)
	_content_vb.add_child(pad)

	if _touch_scroll != null:
		_touch_scroll.call_deferred("fix_child_mouse_filters")
