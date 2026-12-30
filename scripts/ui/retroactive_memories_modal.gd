class_name RetroactiveMemoriesModal
extends Control

## Cozy Sand — First-Launch M8 Retroactive Rewards Ceremony ("Los recuerdos de tu viaje", Phase H).
## Presented ONCE when a v1/v2 player upgrades to M8 with existing campaign progress.
## Shows preserved progress + strictly provable retroactive XP, achievements & cosmetics.

signal dismissed()
signal open_wardrobe_requested()

const CAMILA_WIN_PATH: String = "res://assets/textures/camila/camila_victory.jpg"

var sfx: SoundFX = null
var _backdrop: ColorRect = null
var _card: PanelContainer = null
var _body_vb: VBoxContainer = null
var _summary_lbl: Label = null
var _rewards_vb: VBoxContainer = null


func setup(p_sfx: SoundFX) -> void:
	sfx = p_sfx
	if _backdrop == null:
		_build_ui()


func _build_ui() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	z_index = 42

	_backdrop = ColorRect.new()
	_backdrop.color = Color(0.08, 0.05, 0.14, 0.78)
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_backdrop)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop.add_child(center)

	_card = PanelContainer.new()
	_card.custom_minimum_size = Vector2(624, 0)
	var c_sb: StyleBoxFlat = AppConfig.make_panel_style(Color("#FFF9ED"), Color("#FFAE2B"), 28, 4, 20)
	c_sb.shadow_color = Color(0.06, 0.03, 0.01, 0.45)
	c_sb.shadow_size = 18
	_card.add_theme_stylebox_override("panel", c_sb)
	center.add_child(_card)

	_body_vb = VBoxContainer.new()
	_body_vb.add_theme_constant_override("separation", 12)
	_card.add_child(_body_vb)

	var df: Font = AppConfig.get_display_font()

	var ribbon: PanelContainer = PanelContainer.new()
	ribbon.add_theme_stylebox_override("panel", AppConfig.make_panel_style(Color("#FF9248"), Color("#A64B14"), 18, 3, 10))
	var r_lbl: Label = Label.new()
	r_lbl.text = "Los recuerdos de tu viaje"
	r_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	r_lbl.add_theme_font_size_override("font_size", 26)
	if df != null:
		r_lbl.add_theme_font_override("font", df)
	r_lbl.add_theme_color_override("font_color", Color("#FFFFFF"))
	r_lbl.add_theme_color_override("font_outline_color", Color("#6B2B08"))
	r_lbl.add_theme_constant_override("outline_size", 4)
	ribbon.add_child(r_lbl)
	_body_vb.add_child(ribbon)

	var top_hb: HBoxContainer = HBoxContainer.new()
	top_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	top_hb.add_theme_constant_override("separation", 14)
	_body_vb.add_child(top_hb)

	var avatar_box: PanelContainer = PanelContainer.new()
	avatar_box.add_theme_stylebox_override("panel", AppConfig.make_panel_style(Color("#FFFFFF"), Color("#E6A960"), 18, 3, 4))
	var av_img: TextureRect = TextureRect.new()
	av_img.custom_minimum_size = Vector2(124, 124)
	av_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	av_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	if ResourceLoader.exists(CAMILA_WIN_PATH):
		av_img.texture = load(CAMILA_WIN_PATH) as Texture2D
	avatar_box.add_child(av_img)
	top_hb.add_child(avatar_box)

	_summary_lbl = Label.new()
	_summary_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_summary_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_summary_lbl.add_theme_font_size_override("font_size", 16)
	_summary_lbl.add_theme_color_override("font_color", AppConfig.TEXT_DARK)
	top_hb.add_child(_summary_lbl)

	var sc: ScrollContainer = ScrollContainer.new()
	sc.custom_minimum_size = Vector2(0, 290)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_body_vb.add_child(sc)

	_rewards_vb = VBoxContainer.new()
	_rewards_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rewards_vb.add_theme_constant_override("separation", 8)
	sc.add_child(_rewards_vb)
	CozyTouchScroll.attach(sc)

	var btn_row: HBoxContainer = HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 10)
	_body_vb.add_child(btn_row)

	var ward_btn: Button = Button.new()
	ward_btn.text = "Ver Vestidor"
	ward_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ward_btn.custom_minimum_size = Vector2(0, 56)
	ward_btn.add_theme_font_size_override("font_size", 18)
	CozyCraftWidgets.style_candy_button(ward_btn, Color("#8E5CE6"), Color("#FFFFFF"), 18, 5, sfx, true)
	ward_btn.pressed.connect(func() -> void:
		if sfx != null:
			sfx.play("tap_ok")
		close_ceremony()
		open_wardrobe_requested.emit()
	)
	btn_row.add_child(ward_btn)

	var ok_btn: Button = Button.new()
	ok_btn.text = "¡Guardar en mi Álbum!"
	ok_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ok_btn.custom_minimum_size = Vector2(0, 56)
	ok_btn.add_theme_font_size_override("font_size", 19)
	CozyCraftWidgets.style_candy_button(ok_btn, Color("#1EC47C"), Color("#FFFFFF"), 18, 6, sfx, true)
	ok_btn.pressed.connect(func() -> void:
		if sfx != null:
			sfx.play("victory")
		close_ceremony()
		dismissed.emit()
	)
	btn_row.add_child(ok_btn)


func show_retroactive_summary(summary: Dictionary) -> void:
	if _backdrop == null:
		_build_ui()
	if summary.is_empty():
		return

	var lvls: int = int(summary.get("levels_preserved", 0))
	var dests: int = int(summary.get("destinations_preserved", 0))
	var pcs: int = int(summary.get("postcards_preserved", 0))
	var xp: int = int(summary.get("xp_granted", 0))
	var nlvl: int = int(summary.get("new_level", 1))
	var achs: Array = summary.get("achievement_ids", [])
	var coss: Array = summary.get("cosmetic_ids", [])

	_summary_lbl.text = "¡Bienvenida de vuelta, Camila!\nConservamos tu viaje íntegro (%d niveles, %d destinos y %d postales) y hemos reunido todas las recompensas que ya ganaste:\n\n★ +%d XP → Nivel %d (%s)" % [
		lvls, dests, pcs, xp, nlvl, ExperienceManager.get_rank_label(nlvl)
	]

	for ch: Node in _rewards_vb.get_children():
		ch.queue_free()

	var df: Font = AppConfig.get_display_font()

	if not achs.is_empty():
		var h1: Label = Label.new()
		h1.text = "Logros desbloqueados retroactivamente (%d)" % achs.size()
		h1.add_theme_font_size_override("font_size", 16)
		if df != null:
			h1.add_theme_font_override("font", df)
		h1.add_theme_color_override("font_color", Color("#7C3A1D"))
		_rewards_vb.add_child(h1)
		for aid_v: Variant in achs:
			var a: Dictionary = AchievementCatalog.get_achievement(str(aid_v))
			if a.is_empty():
				continue
			var p: PanelContainer = PanelContainer.new()
			p.add_theme_stylebox_override("panel", AppConfig.make_panel_style(Color("#FFF2D8"), Color("#E0A050"), 14, 2, 8))
			var l: Label = Label.new()
			l.text = "★ %s — %s (+%d XP)" % [str(a["name"]), str(a["description"]), int(a["xp_reward"])]
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.add_theme_font_size_override("font_size", 14)
			l.add_theme_color_override("font_color", AppConfig.TEXT_DARK)
			p.add_child(l)
			_rewards_vb.add_child(p)

	if not coss.is_empty():
		var h2: Label = Label.new()
		h2.text = "Cosméticos gratuitos añadidos a tu Vestidor (%d)" % coss.size()
		h2.add_theme_font_size_override("font_size", 16)
		if df != null:
			h2.add_theme_font_override("font", df)
		h2.add_theme_color_override("font_color", Color("#5B2A86"))
		_rewards_vb.add_child(h2)
		for cid_v: Variant in coss:
			var c: Dictionary = CosmeticCatalog.get_item(str(cid_v))
			if c.is_empty():
				continue
			var pc2: PanelContainer = PanelContainer.new()
			pc2.add_theme_stylebox_override("panel", AppConfig.make_panel_style(Color("#F6EEFF"), Color("#A674E6"), 14, 2, 8))
			var l2: Label = Label.new()
			l2.text = "✦ [%s] %s — %s" % [CosmeticCatalog.get_category_label(str(c["category"])), str(c["name"]), str(c["description"])]
			l2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l2.add_theme_font_size_override("font_size", 14)
			l2.add_theme_color_override("font_color", AppConfig.TEXT_DARK)
			pc2.add_child(l2)
			_rewards_vb.add_child(pc2)

	visible = true
	if sfx != null:
		sfx.play("postcard_reveal")
	CozyUIAnimator.pop_in_modal(self, _card)


func close_ceremony() -> void:
	visible = false
