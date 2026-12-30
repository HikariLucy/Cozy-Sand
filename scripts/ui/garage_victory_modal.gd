class_name GarageVictoryModal
extends Control

## Cozy Sand — Celebratory Victory, Chapter Car Unlock, G100 Finale & 200-Level Grand Modal (M9 Phase L).
## Always lives on dedicated CeremonyLayer (CanvasLayer 40) above board & HUD — zero vehicle bleed-through!

signal next_level_pressed()
signal retry_pressed()
signal map_pressed()

var _backdrop: ColorRect = null
var _card: PanelContainer = null
var _title_lbl: Label = null
var _subtitle_lbl: Label = null
var _medal_lbl: Label = null
var _stats_lbl: Label = null
var _reward_lbl: Label = null
var _car_preview_box: Control = null
var _preview_car_id: String = ""
var _next_btn: Button = null
var _retry_btn: Button = null
var _map_btn: Button = null


class _HeroCarShowcase extends Control:
	var car_id: String = "gcar_classic"
	var _t: float = 0.0

	func _ready() -> void:
		custom_minimum_size = Vector2(220, 86)

	func _process(delta: float) -> void:
		if visible:
			_t += delta
			queue_redraw()

	func _draw() -> void:
		var bg: Rect2 = Rect2(Vector2.ZERO, size)
		draw_rect(bg, Color("#FFF4E0"), true)
		draw_rect(bg, Color("#E52B50", 0.55), false, 2.5)
		var cw: float = minf(138.0, size.x * 0.62)
		var ch: float = minf(56.0, size.y * 0.66)
		var dr: Rect2 = Rect2((size - Vector2(cw, ch)) * 0.5, Vector2(cw, ch))
		GarageBoardView.draw_camila_hero_car(self, dr, car_id, _t, false, false)


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_modal()


func _build_modal() -> void:
	var disp: Font = AppConfig.get_display_font()
	var ui: Font = AppConfig.get_ui_font()

	_backdrop = ColorRect.new()
	_backdrop.color = Color(0.08, 0.05, 0.09, 0.68)
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_backdrop)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	_card = PanelContainer.new()
	_card.custom_minimum_size = Vector2(340, 0)
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color("#FFF9F0")
	sb.border_color = Color("#E09428")
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(26)
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	sb.content_margin_top = 20
	sb.content_margin_bottom = 20
	_card.add_theme_stylebox_override("panel", sb)
	center.add_child(_card)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.custom_minimum_size = Vector2(300, 0)
	vb.add_theme_constant_override("separation", 10)
	_card.add_child(vb)

	_title_lbl = Label.new()
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title_lbl.add_theme_font_override("font", disp)
	_title_lbl.add_theme_font_size_override("font_size", 26)
	_title_lbl.add_theme_color_override("font_color", Color("#C21C40"))
	vb.add_child(_title_lbl)

	_subtitle_lbl = Label.new()
	_subtitle_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_subtitle_lbl.add_theme_font_override("font", ui)
	_subtitle_lbl.add_theme_font_size_override("font_size", 15)
	_subtitle_lbl.add_theme_color_override("font_color", Color("#6B462E"))
	vb.add_child(_subtitle_lbl)

	_medal_lbl = Label.new()
	_medal_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_medal_lbl.add_theme_font_override("font", disp)
	_medal_lbl.add_theme_font_size_override("font_size", 24)
	vb.add_child(_medal_lbl)

	_stats_lbl = Label.new()
	_stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stats_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_stats_lbl.add_theme_font_override("font", ui)
	_stats_lbl.add_theme_font_size_override("font_size", 16)
	_stats_lbl.add_theme_color_override("font_color", Color("#3D2314"))
	vb.add_child(_stats_lbl)

	_car_preview_box = _HeroCarShowcase.new()
	_car_preview_box.visible = false
	vb.add_child(_car_preview_box)

	_reward_lbl = Label.new()
	_reward_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_reward_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_reward_lbl.add_theme_font_override("font", ui)
	_reward_lbl.add_theme_font_size_override("font_size", 15)
	_reward_lbl.add_theme_color_override("font_color", Color("#1F7A4D"))
	vb.add_child(_reward_lbl)

	var btn_vb: VBoxContainer = VBoxContainer.new()
	btn_vb.add_theme_constant_override("separation", 8)
	vb.add_child(btn_vb)

	_next_btn = CozyCraftWidgets.make_candy_button("Siguiente desafío", Color("#28BA68"), 270, 54, 19)
	_next_btn.pressed.connect(func() -> void:
		hide_modal()
		emit_signal("next_level_pressed")
	)
	btn_vb.add_child(_next_btn)

	var sub_row: HBoxContainer = HBoxContainer.new()
	sub_row.add_theme_constant_override("separation", 8)
	btn_vb.add_child(sub_row)

	_retry_btn = CozyCraftWidgets.make_candy_button("Reintentar", Color("#F5A623"), 130, 48, 16)
	_retry_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_retry_btn.pressed.connect(func() -> void:
		hide_modal()
		emit_signal("retry_pressed")
	)
	sub_row.add_child(_retry_btn)

	_map_btn = CozyCraftWidgets.make_candy_button("Garajes", Color("#4D8FE8"), 130, 48, 16)
	_map_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_map_btn.pressed.connect(func() -> void:
		hide_modal()
		emit_signal("map_pressed")
	)
	sub_row.add_child(_map_btn)


func show_victory(level: GarageLevelData, prog_res: Dictionary, equipped_car: String) -> void:
	var medal: String = str(prog_res.get("earned_medal", GarageRules.MEDAL_BRONZE))
	var moves: int = int(prog_res.get("moves", 1))
	var opt: int = int(prog_res.get("optimal_moves", 1))
	var is_rec: bool = bool(prog_res.get("is_new_record", false))
	var xp_g: int = int(prog_res.get("xp_gained", 0))
	var unlocked_car: String = str(prog_res.get("unlocked_chapter_car", ""))
	var is_g100: bool = bool(prog_res.get("is_g100_finale", false))
	var is_200: bool = bool(prog_res.get("is_grand_200", false))

	if is_200:
		_title_lbl.text = "¡LA GRAN VIAJERA! (200/200)"
		_subtitle_lbl.text = "Completaste los 100 niveles de Aventura de Arena y los 100 de El Garaje de Camila. ¡Título exclusivo «La gran viajera» desbloqueado!"
	elif is_g100:
		_title_lbl.text = "Todos los caminos llevan a casa"
		_subtitle_lbl.text = "¡Camila completó los 10 garajes del viaje! Puedes seguir mejorando medallas y disfrutando tus vehículos libremente."
	elif bool(prog_res.get("chapter_just_completed", false)):
		_title_lbl.text = "¡Capítulo %d Completado!" % int(prog_res.get("chapter_num", 1))
		_subtitle_lbl.text = "¡Nuevo vehículo exclusivo añadido a El Garaje de Camila!"
	else:
		_title_lbl.text = "¡Camino Despejado!"
		_subtitle_lbl.text = "%s · %s" % [level.id, level.name]

	_medal_lbl.text = "★ %s ★" % GarageRules.medal_label_es(medal).to_upper()
	_medal_lbl.add_theme_color_override("font_color", GarageRules.medal_color(medal).darkened(0.18 if medal != GarageRules.MEDAL_GOLD else 0.12))

	var rec_tag: String = "  ·  ¡Nuevo récord!" if is_rec else ""
	_stats_lbl.text = "Movimientos: %d   |   Objetivo Oro: %d%s" % [moves, opt, rec_tag]

	# Show live car showcase when unlocking a chapter car or on G100 finale!
	var show_car_id: String = unlocked_car if unlocked_car != "" else (equipped_car if (is_g100 or is_200) else "")
	if show_car_id != "":
		_car_preview_box.visible = true
		(_car_preview_box as _HeroCarShowcase).car_id = show_car_id
	else:
		_car_preview_box.visible = false

	var rew_parts: Array[String] = []
	if xp_g > 0:
		rew_parts.append("+%d XP" % xp_g)
	if bool(prog_res.get("leveled_up", false)):
		rew_parts.append("¡Subiste al Nivel %d!" % int(prog_res.get("new_level", 1)))
	if unlocked_car != "":
		var ci: Dictionary = CosmeticCatalog.get_item(unlocked_car)
		rew_parts.append("Auto desbloqueado: %s" % str(ci.get("name", unlocked_car)))
	var new_achs: Array = prog_res.get("new_achievements", []) as Array
	if not new_achs.is_empty():
		rew_parts.append("%d logro(s) nuevo(s)" % new_achs.size())
	_reward_lbl.text = "  ·  ".join(rew_parts)
	_reward_lbl.visible = not rew_parts.is_empty()

	_next_btn.visible = level.number < GarageLevelCatalog.LEVEL_COUNT
	visible = true
	CozyUIAnimator.pop_in_modal(_backdrop, _card)


func hide_modal() -> void:
	visible = false
