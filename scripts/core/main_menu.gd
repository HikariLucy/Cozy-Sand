class_name MainMenu
extends Control

## Cozy Sand Summer — Player-Facing Tropical Main Menu (M2).
## Features Camila's beach hero illustration, big Play/Continue CTA, Level Select (5 levels),
## Settings modal (Music/SFX/Vibration + local SaveManager), and a discreet Dev Labs modal
## keeping M0/M1 technical playgrounds accessible without cluttering the game experience.

const GAME_LEVEL_SCENE: String = "res://scenes/gameplay/game_level.tscn"
const GRANULAR_SCENE: String = "res://scenes/playground/granular_playground.tscn"
const VEHICLE_SCENE: String = "res://scenes/playground/vehicle_playground.tscn"
const COMBINED_SCENE: String = "res://scenes/playground/combined_playground.tscn"
const CAMILA_HERO_PATH: String = "res://assets/textures/camila/camila_beach_hero.jpg"

var save_manager: SaveManager = null
var sfx: SoundFX = null

var _margin: MarginContainer = null
var _play_btn: Button = null
var _progress_lbl: Label = null

var _levels_modal: Control = null
var _levels_list_box: VBoxContainer = null
var _settings_modal: Control = null
var _dev_modal: Control = null

var _music_slider: HSlider = null
var _sfx_slider: HSlider = null
var _vib_toggle: CheckButton = null


func _ready() -> void:
	theme = AppConfig.build_cozy_theme()
	save_manager = SaveManager.new()
	save_manager.load_data()

	sfx = SoundFX.new()
	sfx.attach_to(self)
	sfx.apply_settings(save_manager)

	_build_ui()
	AppConfig.apply_safe_area_margins(_margin, 20)
	_refresh_progress_ui()


func open_levels_modal() -> void:
	_rebuild_level_buttons()
	if _levels_modal != null:
		_levels_modal.visible = true


func open_settings_modal() -> void:
	_sync_settings_controls()
	if _settings_modal != null:
		_settings_modal.visible = true


func open_dev_modal() -> void:
	if _dev_modal != null:
		_dev_modal.visible = true


func close_all_modals() -> void:
	if _levels_modal != null:
		_levels_modal.visible = false
	if _settings_modal != null:
		_settings_modal.visible = false
	if _dev_modal != null:
		_dev_modal.visible = false


func _build_ui() -> void:
	var backdrop: _MenuBeachBackdrop = _MenuBeachBackdrop.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)

	_margin = MarginContainer.new()
	_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_margin)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 18)
	_margin.add_child(vbox)

	# --- SCULPTED COZY SAND LOGO HEADER ---
	var logo_card: PanelContainer = PanelContainer.new()
	var logo_style: StyleBoxFlat = StyleBoxFlat.new()
	logo_style.bg_color = Color("#FFF9ED")
	logo_style.border_color = AppConfig.ACCENT_PEACH
	logo_style.set_border_width_all(4)
	logo_style.border_width_bottom = 8
	logo_style.set_corner_radius_all(28)
	logo_style.shadow_color = Color(0.10, 0.28, 0.34, 0.25)
	logo_style.shadow_size = 8
	logo_style.shadow_offset = Vector2(0.0, 4.0)
	logo_style.content_margin_left = 20
	logo_style.content_margin_right = 20
	logo_style.content_margin_top = 14
	logo_style.content_margin_bottom = 14
	logo_card.add_theme_stylebox_override("panel", logo_style)
	vbox.add_child(logo_card)

	var logo_vb: VBoxContainer = VBoxContainer.new()
	logo_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	logo_vb.add_theme_constant_override("separation", 4)
	logo_card.add_child(logo_vb)

	var title_lbl: Label = Label.new()
	title_lbl.text = "COZY SAND"
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_font_size_override("font_size", 50)
	title_lbl.add_theme_color_override("font_color", AppConfig.OCEAN_DEEP)
	logo_vb.add_child(title_lbl)

	var sub_lbl: Label = Label.new()
	sub_lbl.text = "Rompecabezas de Playa y Arena • 100% Offline"
	sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_lbl.add_theme_font_size_override("font_size", 16)
	sub_lbl.add_theme_color_override("font_color", AppConfig.TEXT_MUTED)
	logo_vb.add_child(sub_lbl)

	# Vibrant summer color dots under title
	var dots: HBoxContainer = HBoxContainer.new()
	dots.alignment = BoxContainer.ALIGNMENT_CENTER
	dots.add_theme_constant_override("separation", 10)
	logo_vb.add_child(dots)
	for cid: int in [
		AppConfig.COLOR_STRAWBERRY,
		AppConfig.COLOR_PEACH,
		AppConfig.COLOR_LEMON,
		AppConfig.COLOR_MINT,
		AppConfig.COLOR_SKY,
		AppConfig.COLOR_LAVENDER,
	]:
		var pill: Panel = Panel.new()
		pill.custom_minimum_size = Vector2(30, 10)
		pill.add_theme_stylebox_override("panel", AppConfig.make_panel_style(AppConfig.get_color_by_id(cid), AppConfig.WOOD_FRAME, 5, 1, 0))
		dots.add_child(pill)

	# --- CAMILA HERO TROPICAL ARTWORK CARD ---
	var hero_frame: PanelContainer = PanelContainer.new()
	var hf_style: StyleBoxFlat = StyleBoxFlat.new()
	hf_style.bg_color = Color("#FFFDF8")
	hf_style.border_color = AppConfig.WOOD_FRAME
	hf_style.set_border_width_all(5)
	hf_style.border_width_bottom = 10
	hf_style.set_corner_radius_all(28)
	hf_style.shadow_color = Color(0.14, 0.22, 0.26, 0.28)
	hf_style.shadow_size = 10
	hf_style.shadow_offset = Vector2(0.0, 5.0)
	hf_style.content_margin_left = 10
	hf_style.content_margin_right = 10
	hf_style.content_margin_top = 10
	hf_style.content_margin_bottom = 10
	hero_frame.add_theme_stylebox_override("panel", hf_style)
	vbox.add_child(hero_frame)

	var hero_vb: VBoxContainer = VBoxContainer.new()
	hero_vb.add_theme_constant_override("separation", 8)
	hero_frame.add_child(hero_vb)

	var hero_img: TextureRect = TextureRect.new()
	hero_img.custom_minimum_size = Vector2(0, 440)
	hero_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hero_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var hero_tex: Texture2D = load(CAMILA_HERO_PATH) as Texture2D
	if hero_tex != null:
		hero_img.texture = hero_tex
	hero_vb.add_child(hero_img)

	_progress_lbl = Label.new()
	_progress_lbl.text = "Camila te espera en la playa • 0 / 5 niveles completados"
	_progress_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_progress_lbl.add_theme_font_size_override("font_size", 16)
	_progress_lbl.add_theme_color_override("font_color", AppConfig.TEXT_DARK)
	hero_vb.add_child(_progress_lbl)

	# --- BIG PRIMARY PLAY / CONTINUE CTA ---
	_play_btn = Button.new()
	_play_btn.text = "¡Jugar Nivel 1!"
	_play_btn.custom_minimum_size = Vector2(0, 84)
	_play_btn.add_theme_font_size_override("font_size", 28)
	AppConfig.style_juicy_button(_play_btn, AppConfig.ACCENT_ROSE, Color("#FFFFFF"), 24, 8)
	_play_btn.pressed.connect(_on_play_pressed)
	vbox.add_child(_play_btn)

	# --- SECONDARY ROW: LEVELS + SETTINGS ---
	var sec_row: HBoxContainer = HBoxContainer.new()
	sec_row.add_theme_constant_override("separation", 14)
	vbox.add_child(sec_row)

	var levels_btn: Button = Button.new()
	levels_btn.text = "Niveles"
	levels_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	levels_btn.custom_minimum_size = Vector2(0, 64)
	levels_btn.add_theme_font_size_override("font_size", 22)
	AppConfig.style_juicy_button(levels_btn, AppConfig.OCEAN_TURQUOISE, Color("#FFFFFF"), 20, 6)
	levels_btn.pressed.connect(func() -> void:
		sfx.play("tap_ok")
		open_levels_modal()
	)
	sec_row.add_child(levels_btn)

	var settings_btn: Button = Button.new()
	settings_btn.text = "Ajustes"
	settings_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	settings_btn.custom_minimum_size = Vector2(0, 64)
	settings_btn.add_theme_font_size_override("font_size", 22)
	AppConfig.style_juicy_button(settings_btn, AppConfig.ACCENT_LEMON, AppConfig.TEXT_DARK, 20, 6)
	settings_btn.pressed.connect(func() -> void:
		sfx.play("tap_ok")
		open_settings_modal()
	)
	sec_row.add_child(settings_btn)

	# --- SUBTLE FOOTER WITH DISCREET DEV LABS BUTTON ---
	var foot_row: HBoxContainer = HBoxContainer.new()
	foot_row.add_theme_constant_override("separation", 10)
	vbox.add_child(foot_row)

	var foot_lbl: Label = Label.new()
	foot_lbl.text = "Sin anuncios • Sin micropagos • Sin vidas limitadas"
	foot_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot_lbl.add_theme_font_size_override("font_size", 14)
	foot_lbl.add_theme_color_override("font_color", AppConfig.TEXT_DARK)
	foot_row.add_child(foot_lbl)

	var dev_btn: Button = Button.new()
	dev_btn.text = "Dev"
	dev_btn.custom_minimum_size = Vector2(64, 34)
	dev_btn.add_theme_font_size_override("font_size", 13)
	AppConfig.style_juicy_button(dev_btn, Color("#E9D7B7"), AppConfig.TEXT_MUTED, 10, 2)
	dev_btn.pressed.connect(open_dev_modal)
	foot_row.add_child(dev_btn)

	# Build Modals
	_build_levels_modal()
	_build_settings_modal()
	_build_dev_modal()


func _refresh_progress_ui() -> void:
	var summaries: Array[Dictionary] = LevelCatalog.get_level_summaries()
	var target_lvl: int = clampi(save_manager.highest_unlocked_level, 1, LevelCatalog.LEVEL_COUNT)
	var meta: Dictionary = summaries[target_lvl - 1]
	var completed_cnt: int = save_manager.completed_levels.size()

	if _play_btn != null:
		if completed_cnt == 0:
			_play_btn.text = "¡Jugar Nivel 1 — %s!" % str(meta["name"])
		else:
			_play_btn.text = "Continuar • Nivel %d: %s" % [target_lvl, str(meta["name"])]
	if _progress_lbl != null:
		_progress_lbl.text = "Camila te espera en la playa • %d / %d niveles completados" % [completed_cnt, LevelCatalog.LEVEL_COUNT]


func _on_play_pressed() -> void:
	sfx.play("tap_ok")
	var target_lvl: int = clampi(save_manager.highest_unlocked_level, 1, LevelCatalog.LEVEL_COUNT)
	_launch_level(target_lvl)


func _launch_level(level_num: int) -> void:
	GameLevel.selected_level_number = clampi(level_num, 1, LevelCatalog.LEVEL_COUNT)
	get_tree().change_scene_to_file(GAME_LEVEL_SCENE)


func _build_levels_modal() -> void:
	_levels_modal = _make_backdrop(Color(0.06, 0.22, 0.28, 0.74))
	var card: PanelContainer = _make_card(_levels_modal, AppConfig.OCEAN_TURQUOISE)
	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	card.add_child(vb)

	var heading: Label = Label.new()
	heading.text = "Seleccionar Nivel"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 28)
	heading.add_theme_color_override("font_color", AppConfig.OCEAN_DEEP)
	vb.add_child(heading)

	_levels_list_box = VBoxContainer.new()
	_levels_list_box.add_theme_constant_override("separation", 10)
	vb.add_child(_levels_list_box)

	var close_btn: Button = Button.new()
	close_btn.text = "Cerrar"
	close_btn.custom_minimum_size = Vector2(0, 52)
	close_btn.add_theme_font_size_override("font_size", 18)
	AppConfig.style_juicy_button(close_btn, AppConfig.ACCENT_PEACH, Color("#FFFFFF"), 16, 4)
	close_btn.pressed.connect(close_all_modals)
	vb.add_child(close_btn)


func _rebuild_level_buttons() -> void:
	if _levels_list_box == null:
		return
	for ch: Node in _levels_list_box.get_children():
		ch.queue_free()

	var summaries: Array[Dictionary] = LevelCatalog.get_level_summaries()
	var accents: Array[Color] = [
		AppConfig.ACCENT_ROSE,
		AppConfig.ACCENT_SKY,
		AppConfig.ACCENT_MINT,
		AppConfig.ACCENT_PEACH,
		AppConfig.ACCENT_LAVENDER,
	]
	for i: int in range(summaries.size()):
		var meta: Dictionary = summaries[i]
		var lvl_idx: int = int(meta["index"])
		var unlocked: bool = save_manager.is_level_unlocked(lvl_idx)
		var done: bool = save_manager.is_level_completed(lvl_idx)

		var btn: Button = Button.new()
		btn.custom_minimum_size = Vector2(0, 68)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.add_theme_font_size_override("font_size", 18)
		var status_tag: String = "  ✓ Completado" if done else ("  ▶ Disponible" if unlocked else "  🔒 Bloqueado")
		btn.text = "Nivel %d — %s%s\n%s" % [lvl_idx, str(meta["name"]), status_tag, str(meta["subtitle"])]
		btn.disabled = not unlocked
		if unlocked:
			AppConfig.style_juicy_button(btn, accents[i % accents.size()], Color("#FFFFFF"), 16, 5)
		else:
			AppConfig.style_juicy_button(btn, Color("#D9CCB8"), AppConfig.TEXT_MUTED, 16, 3)
		btn.pressed.connect(func() -> void:
			sfx.play("tap_ok")
			_launch_level(lvl_idx)
		)
		_levels_list_box.add_child(btn)


func _build_settings_modal() -> void:
	_settings_modal = _make_backdrop(Color(0.06, 0.22, 0.28, 0.74))
	var card: PanelContainer = _make_card(_settings_modal, AppConfig.ACCENT_LEMON)
	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	card.add_child(vb)

	var heading: Label = Label.new()
	heading.text = "Ajustes"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 28)
	vb.add_child(heading)

	var mus_lbl: Label = Label.new()
	mus_lbl.text = "Volumen de Música (pistas originales planificadas para M6)"
	mus_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mus_lbl.add_theme_font_size_override("font_size", 15)
	vb.add_child(mus_lbl)

	_music_slider = HSlider.new()
	_music_slider.min_value = 0.0
	_music_slider.max_value = 1.0
	_music_slider.step = 0.05
	_music_slider.value_changed.connect(func(v: float) -> void:
		save_manager.music_volume = v
		save_manager.save_data()
	)
	vb.add_child(_music_slider)

	var sfx_lbl: Label = Label.new()
	sfx_lbl.text = "Volumen de Efectos (SFX)"
	sfx_lbl.add_theme_font_size_override("font_size", 16)
	vb.add_child(sfx_lbl)

	_sfx_slider = HSlider.new()
	_sfx_slider.min_value = 0.0
	_sfx_slider.max_value = 1.0
	_sfx_slider.step = 0.05
	_sfx_slider.value_changed.connect(func(v: float) -> void:
		save_manager.sfx_volume = v
		sfx.apply_settings(save_manager)
		save_manager.save_data()
		sfx.play("tap_ok")
	)
	vb.add_child(_sfx_slider)

	_vib_toggle = CheckButton.new()
	_vib_toggle.text = "Vibración táctil"
	_vib_toggle.add_theme_font_size_override("font_size", 17)
	_vib_toggle.toggled.connect(func(on: bool) -> void:
		save_manager.vibration_enabled = on
		sfx.apply_settings(save_manager)
		save_manager.save_data()
		if on:
			sfx.vibrate(22)
	)
	vb.add_child(_vib_toggle)

	var reset_btn: Button = Button.new()
	reset_btn.text = "Reiniciar progreso de niveles"
	reset_btn.custom_minimum_size = Vector2(0, 48)
	reset_btn.add_theme_font_size_override("font_size", 16)
	AppConfig.style_juicy_button(reset_btn, Color("#E7C6B6"), AppConfig.TEXT_DARK, 14, 3)
	reset_btn.pressed.connect(func() -> void:
		save_manager.reset_progress()
		_refresh_progress_ui()
		sfx.play("tap_blocked")
	)
	vb.add_child(reset_btn)

	var close_btn: Button = Button.new()
	close_btn.text = "Listo"
	close_btn.custom_minimum_size = Vector2(0, 54)
	close_btn.add_theme_font_size_override("font_size", 20)
	AppConfig.style_juicy_button(close_btn, AppConfig.ACCENT_MINT, Color("#FFFFFF"), 16, 5)
	close_btn.pressed.connect(close_all_modals)
	vb.add_child(close_btn)


func _build_dev_modal() -> void:
	_dev_modal = _make_backdrop(Color(0.08, 0.12, 0.16, 0.78))
	var card: PanelContainer = _make_card(_dev_modal, AppConfig.BORDER_COCOA)
	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	card.add_child(vb)

	var heading: Label = Label.new()
	heading.text = "Laboratorios Técnicos (M0 / M1)"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 24)
	vb.add_child(heading)

	var sub: Label = Label.new()
	sub.text = "Herramientas de diagnóstico mantenidas aparte del juego principal."
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.add_theme_font_size_override("font_size", 14)
	sub.add_theme_color_override("font_color", AppConfig.TEXT_MUTED)
	vb.add_child(sub)

	_add_dev_btn(vb, "M1 — Granular Physics & Collection Lab", GRANULAR_SCENE, AppConfig.ACCENT_ROSE)
	_add_dev_btn(vb, "M0.4 — Vehicle 3D Playground", VEHICLE_SCENE, AppConfig.ACCENT_SKY)
	_add_dev_btn(vb, "M0 — Vista Combinada 2D + 3D", COMBINED_SCENE, AppConfig.ACCENT_MINT)

	var unlock_btn: Button = Button.new()
	unlock_btn.text = "Dev: Desbloquear los 5 niveles"
	unlock_btn.custom_minimum_size = Vector2(0, 48)
	AppConfig.style_juicy_button(unlock_btn, AppConfig.ACCENT_LEMON, AppConfig.TEXT_DARK, 14, 3)
	unlock_btn.pressed.connect(func() -> void:
		save_manager.highest_unlocked_level = LevelCatalog.LEVEL_COUNT
		save_manager.save_data()
		_refresh_progress_ui()
		close_all_modals()
	)
	vb.add_child(unlock_btn)

	var close_btn: Button = Button.new()
	close_btn.text = "Cerrar"
	close_btn.custom_minimum_size = Vector2(0, 48)
	AppConfig.style_juicy_button(close_btn, AppConfig.WOOD_FRAME, Color("#FFFFFF"), 14, 3)
	close_btn.pressed.connect(close_all_modals)
	vb.add_child(close_btn)


func _add_dev_btn(parent: VBoxContainer, label: String, scene_path: String, col: Color) -> void:
	var btn: Button = Button.new()
	btn.text = label
	btn.custom_minimum_size = Vector2(0, 52)
	AppConfig.style_juicy_button(btn, col, Color("#FFFFFF"), 14, 4)
	btn.pressed.connect(func() -> void: get_tree().change_scene_to_file(scene_path))
	parent.add_child(btn)


func _sync_settings_controls() -> void:
	if _music_slider != null:
		_music_slider.set_value_no_signal(save_manager.music_volume)
	if _sfx_slider != null:
		_sfx_slider.set_value_no_signal(save_manager.sfx_volume)
	if _vib_toggle != null:
		_vib_toggle.set_pressed_no_signal(save_manager.vibration_enabled)


func _make_backdrop(col: Color) -> ColorRect:
	var bg: ColorRect = ColorRect.new()
	bg.color = col
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.visible = false
	add_child(bg)
	return bg


func _make_card(parent: Control, border_col: Color) -> PanelContainer:
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	parent.add_child(center)

	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(610, 0)
	card.add_theme_stylebox_override(
		"panel",
		AppConfig.make_panel_style(AppConfig.SURFACE_CARD, border_col, 26, 4, 22)
	)
	center.add_child(card)
	return card


class _MenuBeachBackdrop:
	extends Control

	func _draw() -> void:
		var r: Rect2 = Rect2(Vector2.ZERO, size)
		var strips: int = 28
		var c_sky: Color = Color("#4ACCF5")
		var c_aqua: Color = Color("#20B8C9")
		var c_foam: Color = Color("#D9F9FA")
		var c_sand: Color = Color("#F7D488")
		var c_gold: Color = Color("#EDBE64")
		for i: int in range(strips):
			var t0: float = float(i) / float(strips)
			var y0: float = t0 * r.size.y
			var h: float = (r.size.y / float(strips)) + 1.5
			var col: Color
			if t0 < 0.42:
				col = c_sky.lerp(c_aqua, t0 / 0.42)
			elif t0 < 0.50:
				col = c_aqua.lerp(c_foam, (t0 - 0.42) / 0.08)
			elif t0 < 0.58:
				col = c_foam.lerp(c_sand, (t0 - 0.50) / 0.08)
			else:
				col = c_sand.lerp(c_gold, (t0 - 0.58) / 0.42)
			draw_rect(Rect2(0.0, y0, r.size.x, h), col)

		# Warm tropical sun glow in upper right
		draw_circle(Vector2(r.size.x * 0.86, 86.0), 74.0, Color(1.0, 0.96, 0.72, 0.34))
		draw_circle(Vector2(r.size.x * 0.86, 86.0), 46.0, Color(1.0, 0.95, 0.65, 0.52))

		# Soft stylized clouds
		var cloud: Color = Color(1.0, 1.0, 1.0, 0.40)
		draw_circle(Vector2(110.0, 92.0), 44.0, cloud)
		draw_circle(Vector2(165.0, 84.0), 54.0, cloud)
		draw_circle(Vector2(215.0, 96.0), 36.0, cloud)
