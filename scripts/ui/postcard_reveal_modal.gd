class_name PostcardRevealModal
extends Control

## Grand Full-Size Postcard Unlock Ceremony (Phase D — Postales y Recompensas).
## - Displays Camila's original illustrated postcard in large, crisp resolution (NEVER auto-pixelated!).
## - Plays a joyful wax-seal/sunburst unlock animation & chime.
## - Shows memory title, destination postmark stamp, and warm narrative caption.
## - Zero timer: player observes the keepsake as long as desired, then confirms manually
##   ("Guardar en el Diario") triggering an animated glide-into-album tuck before continuing!

signal confirmed_saved()

var sfx: SoundFX = null

var _sunburst: Control = null
var _card_wrap: Control = null
var _postmark_lbl: Label = null
var _title_lbl: Label = null
var _photo_rect: TextureRect = null
var _caption_lbl: Label = null
var _save_btn: Button = null
var _diary_target_badge: PanelContainer = null
var _tucking: bool = false
var _last_pc_id: String = ""


func setup(p_sfx: SoundFX) -> void:
	sfx = p_sfx
	if _card_wrap == null:
		_build_ui()


func _build_ui() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	z_index = 40

	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.06, 0.11, 0.18, 0.82)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	_sunburst = CozyCraftWidgets.create_victory_burst_layer()
	add_child(_sunburst)

	# Floating Diary destination target icon in top-right (where postcard flies on confirm!)
	_diary_target_badge = PanelContainer.new()
	_diary_target_badge.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_diary_target_badge.offset_left = -156.0
	_diary_target_badge.offset_right = -16.0
	_diary_target_badge.offset_top = 26.0
	_diary_target_badge.offset_bottom = 78.0
	_diary_target_badge.add_theme_stylebox_override("panel", AppConfig.make_panel_style(Color("#FFF9ED"), Color("#984CEB"), 22, 3, 8))
	var dhb: HBoxContainer = HBoxContainer.new()
	dhb.add_theme_constant_override("separation", 6)
	_diary_target_badge.add_child(dhb)
	var dico: TextureRect = TextureRect.new()
	dico.texture = CozyIcons.get_icon("diary", Color("#FFF9ED"), Color("#6C2598"))
	dico.custom_minimum_size = Vector2(28, 28)
	dico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	dhb.add_child(dico)
	var dlbl: Label = Label.new()
	dlbl.text = "Diario"
	dlbl.add_theme_font_size_override("font_size", 16)
	var df: Font = AppConfig.get_display_font()
	if df != null:
		dlbl.add_theme_font_override("font", df)
	dlbl.add_theme_color_override("font_color", Color("#6C2598"))
	dhb.add_child(dlbl)
	add_child(_diary_target_badge)

	# Centered grand postcard card (attach directly to self so modal shell centers at FULL_RECT!)
	var sh: Dictionary = CozyCraftWidgets.create_modal_shell(
		self, "¡Nueva Postal del Viaje!", Color("#F25C7D"),
		Callable(), sfx, 636.0, false
	)
	var inner_bd: ColorRect = sh["backdrop"]
	inner_bd.color = Color(0, 0, 0, 0)
	inner_bd.visible = true
	_card_wrap = sh["card"]
	move_child(_diary_target_badge, get_child_count() - 1)
	var vb: VBoxContainer = sh["body"]

	# Vintage travel postmark badge (Destination + Milestone Level)
	var stamp_box: PanelContainer = PanelContainer.new()
	stamp_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	stamp_box.add_theme_stylebox_override("panel", AppConfig.make_panel_style(Color("#FFF1D6"), Color("#D68642"), 14, 2, 6))
	_postmark_lbl = Label.new()
	_postmark_lbl.text = "RECUERDO DE VIAJE • NIVEL 5 • PLAYA DE LAS CEREZAS"
	_postmark_lbl.add_theme_font_size_override("font_size", 12)
	_postmark_lbl.add_theme_color_override("font_color", Color("#9E4E1E"))
	stamp_box.add_child(_postmark_lbl)
	vb.add_child(stamp_box)

	# Large crisp illustrated postcard frame (NEVER auto-pixelated!)
	var photo_frame: PanelContainer = PanelContainer.new()
	photo_frame.add_theme_stylebox_override("panel", AppConfig.make_panel_style(Color("#FFFDF9"), Color("#C98245"), 20, 4, 10))
	_photo_rect = TextureRect.new()
	_photo_rect.custom_minimum_size = Vector2(540, 340)
	_photo_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_photo_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_photo_rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	photo_frame.add_child(_photo_rect)
	vb.add_child(photo_frame)

	_title_lbl = Label.new()
	_title_lbl.text = "Nuestro primer atardecer"
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_size_override("font_size", 26)
	if df != null:
		_title_lbl.add_theme_font_override("font", df)
	_title_lbl.add_theme_color_override("font_color", Color("#7C2B40"))
	vb.add_child(_title_lbl)

	_caption_lbl = Label.new()
	_caption_lbl.text = "Descripción narrativa del recuerdo..."
	_caption_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_caption_lbl.add_theme_font_size_override("font_size", 16)
	_caption_lbl.add_theme_color_override("font_color", AppConfig.TEXT_DARK)
	vb.add_child(_caption_lbl)

	# Manual confirmation button (zero timer — Camila observes freely as long as she wants!)
	_save_btn = Button.new()
	_save_btn.text = "Guardar en el Diario"
	_save_btn.icon = CozyIcons.get_icon("diary", Color("#FFF9ED"), Color("#0B5C38"))
	_save_btn.add_theme_constant_override("icon_max_width", 28)
	_save_btn.add_theme_constant_override("h_separation", 10)
	_save_btn.custom_minimum_size = Vector2(0, 62)
	_save_btn.add_theme_font_size_override("font_size", 21)
	CozyCraftWidgets.style_candy_button(_save_btn, Color("#1EC47C"), Color("#FFFFFF"), 20, 7, sfx, true)
	_save_btn.pressed.connect(_on_confirm_save_pressed)
	vb.add_child(_save_btn)


func show_postcard_reveal(pc_meta: Dictionary) -> void:
	if _card_wrap == null:
		_build_ui()
	_tucking = false
	_last_pc_id = str(pc_meta.get("id", ""))
	var unlock_lvl: int = int(pc_meta.get("unlock_level", 5))
	var dest: Dictionary = DestinationCatalog.get_destination_by_id(str(pc_meta.get("destination_id", "dest_01_cherry_beach")))
	_postmark_lbl.text = "POSTAL DEL VIAJE • NIVEL %d • %s" % [unlock_lvl, str(dest.get("name", "")).to_upper()]
	_title_lbl.text = str(pc_meta.get("title", "Recuerdo de Camila"))
	_caption_lbl.text = str(pc_meta.get("caption", ""))
	var img_path: String = str(pc_meta.get("image_path", ""))
	if img_path != "" and ResourceLoader.exists(img_path):
		_photo_rect.texture = load(img_path) as Texture2D

	_card_wrap.modulate.a = 1.0
	_card_wrap.position = Vector2.ZERO
	_card_wrap.scale = Vector2.ONE
	visible = true
	if sfx != null:
		sfx.play("postcard_reveal")
	CozyUIAnimator.pop_in_modal(self, _card_wrap)


func _on_confirm_save_pressed() -> void:
	if _tucking:
		return
	_tucking = true
	if sfx != null:
		sfx.play("tap_ok")
	if DisplayServer.get_name() == "headless" or not is_inside_tree():
		visible = false
		_tucking = false
		confirmed_saved.emit()
		return

	# Animated glide & tuck toward top-right Diary album badge!
	_card_wrap.pivot_offset = _card_wrap.size * 0.5
	var target_delta: Vector2 = Vector2(220.0, -340.0)
	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.tween_property(_card_wrap, "scale", Vector2(0.18, 0.18), 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_property(_card_wrap, "position", _card_wrap.position + target_delta, 0.34).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.tween_property(_card_wrap, "modulate:a", 0.0, 0.32)
	tw.chain().tween_callback(func() -> void:
		if _diary_target_badge != null:
			CozyUIAnimator.bounce_pop(_diary_target_badge, 1.24, 0.0)
		visible = false
		_tucking = false
		confirmed_saved.emit()
	)
