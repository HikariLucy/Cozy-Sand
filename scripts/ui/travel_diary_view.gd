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

var save_manager: SaveManager = null
var sfx: SoundFX = null

var _margin: MarginContainer = null
var _scroll: ScrollContainer = null
var _touch_scroll: CozyTouchScroll = null
var _content_vb: VBoxContainer = null
var _count_lbl: Label = null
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


func open_diary() -> void:
	if _margin == null:
		_build_ui()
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


func rebuild_album() -> void:
	if _content_vb == null:
		return
	for ch: Node in _content_vb.get_children():
		ch.queue_free()

	var df: Font = AppConfig.get_display_font()
	var unlocked_pcs: Array[String] = save_manager.unlocked_postcards if save_manager != null else []
	var earned_badges: Array[String] = save_manager.earned_badges if save_manager != null else []
	var total_impl: int = DestinationCatalog.get_implemented_postcard_count()
	if _count_lbl != null:
		_count_lbl.text = "%d de %d postales coleccionadas • %d sellos de destino" % [
			unlocked_pcs.size(), total_impl, earned_badges.size()
		]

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
