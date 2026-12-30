class_name CampaignFinaleModal
extends Control

## Cozy Sand — Grand Campaign Finale Ceremony (Level 100 Complete — M7 Section 5).
## Celebrates Camila's return to "Hogar, dulce hogar" after completing all 100 levels across 10 destinations:
## - Golden celebration sunbeams & confetti burst behind a warm scrapbook presentation
## - Final souvenir artwork + Postcard #20 preview ("El álbum completo de Camila")
## - Visual recognition grid of all 10 visited destinations & their 10 badges
## - Campaign achievement summary (100/100 levels, 10/10 destinations, 20/20 postcards)
## - Full freedom to open the Complete Travel Album or continue revisiting any level on the Map!

signal open_diary_requested()
signal continue_map_requested()

var sfx: SoundFX = null
var _backdrop: ColorRect = null
var _card: PanelContainer = null
var _body_vb: VBoxContainer = null
var _scroll: ScrollContainer = null
var _touch_scroll: CozyTouchScroll = null
var _souvenir_tex: Texture2D = null


func setup(p_sfx: SoundFX) -> void:
	sfx = p_sfx
	if _backdrop == null:
		_build_ui()


func show_campaign_finale(save_mgr: SaveManager, souvenir_tex: Texture2D = null) -> void:
	if _backdrop == null:
		_build_ui()
	_souvenir_tex = souvenir_tex
	_rebuild_content(save_mgr)
	visible = true
	if _touch_scroll != null:
		_touch_scroll.scroll_to_y(0.0, true)
	if sfx != null:
		sfx.play("victory")
		sfx.play("postcard_reveal")
		sfx.vibrate(60)
	CozyUIAnimator.pop_in_modal(self, _card)


func close_finale() -> void:
	visible = false


func _build_ui() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	z_index = 0

	_backdrop = ColorRect.new()
	_backdrop.color = Color(0.08, 0.05, 0.14, 0.86)
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_backdrop)

	var burst: Control = CozyCraftWidgets.create_victory_burst_layer()
	add_child(burst)

	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(margin)
	AppConfig.apply_safe_area_margins(margin, 16)

	var center: CenterContainer = CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_child(center)

	_card = PanelContainer.new()
	_card.custom_minimum_size = Vector2(650, 0)
	_card.add_theme_stylebox_override("panel", AppConfig.make_panel_style(Color("#FFFBF0"), Color("#E89B3C"), 30, 5, 16))
	center.add_child(_card)

	var outer_vb: VBoxContainer = VBoxContainer.new()
	outer_vb.add_theme_constant_override("separation", 12)
	_card.add_child(outer_vb)

	var df: Font = AppConfig.get_display_font()
	var ribbon: PanelContainer = PanelContainer.new()
	ribbon.add_theme_stylebox_override("panel", AppConfig.make_panel_style(Color("#E85A6B"), Color("#8F1F32"), 20, 3, 12))
	outer_vb.add_child(ribbon)

	var r_vb: VBoxContainer = VBoxContainer.new()
	r_vb.add_theme_constant_override("separation", 2)
	ribbon.add_child(r_vb)

	var title_lbl: Label = Label.new()
	title_lbl.text = "¡Hogar, dulce hogar!"
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_font_size_override("font_size", 32)
	if df != null:
		title_lbl.add_theme_font_override("font", df)
	title_lbl.add_theme_color_override("font_color", Color("#FFFFFF"))
	r_vb.add_child(title_lbl)

	var sub_lbl: Label = Label.new()
	sub_lbl.text = "Camila completó los 100 niveles y regresó con todos sus recuerdos"
	sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub_lbl.add_theme_font_size_override("font_size", 16)
	sub_lbl.add_theme_color_override("font_color", Color("#FFF3D6"))
	r_vb.add_child(sub_lbl)

	_scroll = ScrollContainer.new()
	_scroll.custom_minimum_size = Vector2(0, 620)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer_vb.add_child(_scroll)

	_body_vb = VBoxContainer.new()
	_body_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body_vb.add_theme_constant_override("separation", 12)
	_scroll.add_child(_body_vb)

	_touch_scroll = CozyTouchScroll.attach(_scroll)

	var album_btn: Button = Button.new()
	album_btn.text = "Ver Álbum Completo (20 Postales)"
	album_btn.icon = CozyIcons.get_icon("diary", Color("#FFF9ED"), Color("#5B238A"))
	album_btn.add_theme_constant_override("icon_max_width", 28)
	album_btn.add_theme_constant_override("h_separation", 10)
	album_btn.custom_minimum_size = Vector2(0, 62)
	album_btn.add_theme_font_size_override("font_size", 21)
	CozyCraftWidgets.style_candy_button(album_btn, Color("#984CEB"), Color("#FFFFFF"), 20, 7, sfx, true)
	album_btn.pressed.connect(func() -> void:
		if sfx != null:
			sfx.play("tap_ok")
		close_finale()
		open_diary_requested.emit()
	)
	outer_vb.add_child(album_btn)

	var map_btn: Button = Button.new()
	map_btn.text = "Explorar Mapa y Repetir Niveles"
	map_btn.icon = CozyIcons.get_icon("map", Color("#FFFFFF"), Color("#0B5C38"))
	map_btn.add_theme_constant_override("icon_max_width", 28)
	map_btn.add_theme_constant_override("h_separation", 10)
	map_btn.custom_minimum_size = Vector2(0, 58)
	map_btn.add_theme_font_size_override("font_size", 20)
	CozyCraftWidgets.style_candy_button(map_btn, Color("#1EC47C"), Color("#FFFFFF"), 20, 6, sfx, true)
	map_btn.pressed.connect(func() -> void:
		if sfx != null:
			sfx.play("tap_ok")
		close_finale()
		continue_map_requested.emit()
	)
	outer_vb.add_child(map_btn)


func _rebuild_content(save_mgr: SaveManager) -> void:
	if _body_vb == null:
		return
	for ch: Node in _body_vb.get_children():
		ch.queue_free()

	var df: Font = AppConfig.get_display_font()
	var comp_n: int = save_mgr.completed_levels.size() if save_mgr != null else 100
	var pcs_n: int = save_mgr.unlocked_postcards.size() if save_mgr != null else 20
	var bdg_n: int = save_mgr.earned_badges.size() if save_mgr != null else 10

	# 1. Campaign Achievement Summary Strip
	var stat_panel: PanelContainer = PanelContainer.new()
	stat_panel.add_theme_stylebox_override("panel", AppConfig.make_panel_style(Color("#FFF3D4"), Color("#DF9B3B"), 18, 2, 10))
	var stat_lbl: Label = Label.new()
	stat_lbl.text = "%d / %d Niveles  •  %d / 10 Destinos  •  %d / 20 Postales" % [comp_n, LevelCatalog.LEVEL_COUNT, bdg_n, pcs_n]
	stat_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stat_lbl.add_theme_font_size_override("font_size", 18)
	if df != null:
		stat_lbl.add_theme_font_override("font", df)
	stat_lbl.add_theme_color_override("font_color", Color("#6B3A14"))
	stat_panel.add_child(stat_lbl)
	_body_vb.add_child(stat_panel)

	# 2. Final Postcard #20 + Level 100 Sand Souvenir side-by-side
	var media_row: HBoxContainer = HBoxContainer.new()
	media_row.alignment = BoxContainer.ALIGNMENT_CENTER
	media_row.add_theme_constant_override("separation", 12)
	_body_vb.add_child(media_row)

	var pc20_frame: PanelContainer = PanelContainer.new()
	pc20_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pc20_frame.add_theme_stylebox_override("panel", AppConfig.make_panel_style(Color("#FFFFFF"), Color("#E09446"), 16, 3, 8))
	var pc20_vb: VBoxContainer = VBoxContainer.new()
	pc20_vb.add_theme_constant_override("separation", 4)
	pc20_frame.add_child(pc20_vb)
	var pc20_img: TextureRect = TextureRect.new()
	pc20_img.custom_minimum_size = Vector2(0, 196)
	pc20_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pc20_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var pc20_meta: Dictionary = DestinationCatalog.get_postcard_for_level(100)
	var pc20_path: String = str(pc20_meta.get("image_path", ""))
	if pc20_path != "" and ResourceLoader.exists(pc20_path):
		pc20_img.texture = load(pc20_path) as Texture2D
	pc20_vb.add_child(pc20_img)
	var pc20_cap: Label = Label.new()
	pc20_cap.text = "Postal #20 • «El álbum completo de Camila»"
	pc20_cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pc20_cap.add_theme_font_size_override("font_size", 14)
	pc20_cap.add_theme_color_override("font_color", Color("#7C2B40"))
	pc20_vb.add_child(pc20_cap)
	media_row.add_child(pc20_frame)

	if _souvenir_tex != null:
		var souv_frame: PanelContainer = PanelContainer.new()
		souv_frame.add_theme_stylebox_override("panel", AppConfig.make_panel_style(Color("#FFF9ED"), AppConfig.WOOD_FRAME, 16, 3, 8))
		var svb: VBoxContainer = VBoxContainer.new()
		svb.add_theme_constant_override("separation", 4)
		souv_frame.add_child(svb)
		var sr: TextureRect = TextureRect.new()
		sr.custom_minimum_size = Vector2(148, 148)
		sr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		sr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sr.texture = _souvenir_tex
		svb.add_child(sr)
		var sl: Label = Label.new()
		sl.text = "Recuerdo Final"
		sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sl.add_theme_font_size_override("font_size", 13)
		sl.add_theme_color_override("font_color", AppConfig.TEXT_MUTED)
		svb.add_child(sl)
		media_row.add_child(souv_frame)

	# 3. Recognition Grid of All 10 Visited Destinations & Badges!
	var grid_hdr: Label = Label.new()
	grid_hdr.text = "Los 10 Destinos del Viaje de Camila"
	grid_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	grid_hdr.add_theme_font_size_override("font_size", 19)
	if df != null:
		grid_hdr.add_theme_font_override("font", df)
	grid_hdr.add_theme_color_override("font_color", AppConfig.TEXT_DARK)
	_body_vb.add_child(grid_hdr)

	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	_body_vb.add_child(grid)

	var earned: Array[String] = save_mgr.earned_badges if save_mgr != null else []
	for d: Dictionary in DestinationCatalog.get_destinations():
		var has_b: bool = earned.has(str(d["chapter_badge_id"]))
		var acc: Color = d.get("accent_color", Color("#1EA8D8"))
		var chip: PanelContainer = PanelContainer.new()
		chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chip.add_theme_stylebox_override("panel", AppConfig.make_panel_style(acc.lightened(0.84) if has_b else Color("#F3EAD8"), acc if has_b else Color("#C4B094"), 14, 2, 8))
		var chb: HBoxContainer = HBoxContainer.new()
		chb.add_theme_constant_override("separation", 8)
		chip.add_child(chb)
		var star: TextureRect = TextureRect.new()
		star.texture = CozyIcons.get_icon("star_filled" if has_b else "star_empty", Color("#FFD236") if has_b else Color("#C8B498"), Color("#8F5508"))
		star.custom_minimum_size = Vector2(26, 26)
		star.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		chb.add_child(star)
		var cvb: VBoxContainer = VBoxContainer.new()
		cvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var dn: Label = Label.new()
		dn.text = "%d. %s" % [int(d["index"]), str(d["name"])]
		dn.add_theme_font_size_override("font_size", 14)
		if df != null:
			dn.add_theme_font_override("font", df)
		dn.add_theme_color_override("font_color", AppConfig.TEXT_DARK)
		dn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		cvb.add_child(dn)
		var bn: Label = Label.new()
		bn.text = str(d["chapter_badge_name"])
		bn.add_theme_font_size_override("font_size", 12)
		bn.add_theme_color_override("font_color", Color("#14784B") if has_b else AppConfig.TEXT_MUTED)
		bn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		cvb.add_child(bn)
		chb.add_child(cvb)
		grid.add_child(chip)

	var note: Label = Label.new()
	note.text = "Puedes volver a visitar cualquier nivel, postal o destino cuando quieras desde el Mapa del Viaje."
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_font_size_override("font_size", 14)
	note.add_theme_color_override("font_color", AppConfig.TEXT_MUTED)
	_body_vb.add_child(note)

	if _touch_scroll != null:
		_touch_scroll.call_deferred("fix_child_mouse_filters")
