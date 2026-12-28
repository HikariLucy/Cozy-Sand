class_name MainMenu
extends Control

## Cozy Sand Summer — Player-Facing Tropical Main Menu (M3).
## Features:
## - Camila beach hero presentation (approved design preserved).
## - Big Play/Continue CTA launching Destination 1 (Playa de las Cerezas, Levels 1-10).
## - Destinations Selector modal (10-destination / 100-level roadmap; Dest 1 playable, Dest 2-10 "Próximamente").
## - 10-Level Grid modal for Playa de las Cerezas with completion checkmarks & postcard milestones.
## - Camila's Memories & Rewards Gallery (Postcards #1 & #2, non-spoiler locked envelopes, badges & stats).
## - Settings modal (Music/SFX/Vibration + hidden Dev Labs access removed from normal player screen).

const GAME_LEVEL_SCENE: String = "res://scenes/gameplay/game_level.tscn"
const GRANULAR_SCENE: String = "res://scenes/playground/granular_playground.tscn"
const VEHICLE_SCENE: String = "res://scenes/playground/vehicle_playground.tscn"
const COMBINED_SCENE: String = "res://scenes/playground/combined_playground.tscn"
const LEVEL_EDITOR_SCENE: String = "res://scenes/tools/level_editor.tscn"
const CAMILA_HERO_PATH: String = "res://assets/textures/camila/camila_beach_hero.jpg"

var save_manager: SaveManager = null
var sfx: SoundFX = null

var _margin: MarginContainer = null
var _play_btn: Button = null
var _progress_lbl: Label = null

var _destinations_modal: Control = null
var _destinations_list: VBoxContainer = null
var _levels_modal: Control = null
var _levels_heading_lbl: Label = null
var _levels_list_box: VBoxContainer = null
var _selected_dest_id: String = "dest_01_cherry_beach"
var _memories_modal: Control = null
var _memories_body: VBoxContainer = null
var _postcard_viewer_modal: Control = null
var _postcard_viewer_img: TextureRect = null
var _postcard_viewer_title: Label = null
var _postcard_viewer_caption: Label = null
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


func open_destinations_modal() -> void:
	close_all_modals()
	_rebuild_destinations_list()
	if _destinations_modal != null:
		_destinations_modal.visible = true


func open_levels_modal() -> void:
	close_all_modals()
	_rebuild_level_buttons()
	if _levels_modal != null:
		_levels_modal.visible = true


func open_memories_modal() -> void:
	close_all_modals()
	_rebuild_memories_gallery()
	if _memories_modal != null:
		_memories_modal.visible = true


func open_postcard_viewer(postcard_id: String) -> void:
	for pc: Dictionary in DestinationCatalog.get_postcards():
		if str(pc["id"]) == postcard_id and bool(pc["implemented"]):
			if _postcard_viewer_title != null:
				_postcard_viewer_title.text = "Postal • %s" % str(pc["title"])
			if _postcard_viewer_caption != null:
				_postcard_viewer_caption.text = str(pc["caption"])
			if _postcard_viewer_img != null:
				var tex: Texture2D = load(str(pc["image_path"])) as Texture2D
				_postcard_viewer_img.texture = tex
			if _postcard_viewer_modal != null:
				_postcard_viewer_modal.visible = true
			return


func open_settings_modal() -> void:
	close_all_modals()
	_sync_settings_controls()
	if _settings_modal != null:
		_settings_modal.visible = true


func open_dev_modal() -> void:
	close_all_modals()
	if _dev_modal != null:
		_dev_modal.visible = true


func close_all_modals() -> void:
	for m: Control in [_destinations_modal, _levels_modal, _memories_modal, _postcard_viewer_modal, _settings_modal, _dev_modal]:
		if m != null:
			m.visible = false


func _build_ui() -> void:
	var backdrop: _MenuBeachBackdrop = _MenuBeachBackdrop.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)

	_margin = MarginContainer.new()
	_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_margin)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 16)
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
	logo_style.content_margin_top = 12
	logo_style.content_margin_bottom = 12
	logo_card.add_theme_stylebox_override("panel", logo_style)
	vbox.add_child(logo_card)

	var logo_vb: VBoxContainer = VBoxContainer.new()
	logo_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	logo_vb.add_theme_constant_override("separation", 4)
	logo_card.add_child(logo_vb)

	var title_lbl: Label = Label.new()
	title_lbl.text = "COZY SAND"
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_font_size_override("font_size", 48)
	title_lbl.add_theme_color_override("font_color", AppConfig.OCEAN_DEEP)
	logo_vb.add_child(title_lbl)

	var sub_lbl: Label = Label.new()
	sub_lbl.text = "Playa de las Cerezas • Rompecabezas 100% Offline"
	sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_lbl.add_theme_font_size_override("font_size", 15)
	sub_lbl.add_theme_color_override("font_color", AppConfig.TEXT_MUTED)
	logo_vb.add_child(sub_lbl)

	var dots: HBoxContainer = HBoxContainer.new()
	dots.alignment = BoxContainer.ALIGNMENT_CENTER
	dots.add_theme_constant_override("separation", 10)
	logo_vb.add_child(dots)
	for cid: int in SandColorPalette.get_functional_ids():
		var pill: Panel = Panel.new()
		pill.custom_minimum_size = Vector2(30, 10)
		pill.add_theme_stylebox_override("panel", AppConfig.make_panel_style(SandColorPalette.get_sand_color(cid), AppConfig.WOOD_FRAME, 5, 1, 0))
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
	hero_img.custom_minimum_size = Vector2(0, 420)
	hero_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hero_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var hero_tex: Texture2D = load(CAMILA_HERO_PATH) as Texture2D
	if hero_tex != null:
		hero_img.texture = hero_tex
	hero_vb.add_child(hero_img)

	_progress_lbl = Label.new()
	_progress_lbl.text = "Playa de las Cerezas • 0 / 10 niveles • 0 / 2 postales"
	_progress_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_progress_lbl.add_theme_font_size_override("font_size", 15)
	_progress_lbl.add_theme_color_override("font_color", AppConfig.TEXT_DARK)
	hero_vb.add_child(_progress_lbl)

	# --- BIG PRIMARY PLAY / CONTINUE CTA ---
	_play_btn = Button.new()
	_play_btn.text = "¡Jugar Nivel 1!"
	_play_btn.custom_minimum_size = Vector2(0, 82)
	_play_btn.add_theme_font_size_override("font_size", 26)
	AppConfig.style_juicy_button(_play_btn, SandColorPalette.get_sand_color(AppConfig.COLOR_STRAWBERRY), Color("#FFFFFF"), 24, 8)
	_play_btn.pressed.connect(_on_play_pressed)
	vbox.add_child(_play_btn)

	# --- CLEAN 3-BUTTON NAVIGATION ROW: DESTINOS | RECUERDOS | AJUSTES ---
	var sec_row: HBoxContainer = HBoxContainer.new()
	sec_row.add_theme_constant_override("separation", 10)
	vbox.add_child(sec_row)

	var dest_btn: Button = Button.new()
	dest_btn.text = "Destinos"
	dest_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dest_btn.custom_minimum_size = Vector2(0, 62)
	dest_btn.add_theme_font_size_override("font_size", 19)
	AppConfig.style_juicy_button(dest_btn, SandColorPalette.get_sand_color(AppConfig.COLOR_SKY), Color("#FFFFFF"), 18, 6)
	dest_btn.pressed.connect(func() -> void:
		sfx.play("tap_ok")
		open_destinations_modal()
	)
	sec_row.add_child(dest_btn)

	var mem_btn: Button = Button.new()
	mem_btn.text = "Recuerdos"
	mem_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mem_btn.custom_minimum_size = Vector2(0, 62)
	mem_btn.add_theme_font_size_override("font_size", 19)
	AppConfig.style_juicy_button(mem_btn, SandColorPalette.get_sand_color(AppConfig.COLOR_LAVENDER), Color("#FFFFFF"), 18, 6)
	mem_btn.pressed.connect(func() -> void:
		sfx.play("tap_ok")
		open_memories_modal()
	)
	sec_row.add_child(mem_btn)

	var settings_btn: Button = Button.new()
	settings_btn.text = "Ajustes"
	settings_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	settings_btn.custom_minimum_size = Vector2(0, 62)
	settings_btn.add_theme_font_size_override("font_size", 19)
	AppConfig.style_juicy_button(settings_btn, AppConfig.ACCENT_LEMON, AppConfig.TEXT_DARK, 18, 6)
	settings_btn.pressed.connect(func() -> void:
		sfx.play("tap_ok")
		open_settings_modal()
	)
	sec_row.add_child(settings_btn)

	# Clean player-facing footer (Dev button removed from normal experience per M3 Section 5!)
	var foot_lbl: Label = Label.new()
	foot_lbl.text = "Sin anuncios • Sin micropagos • Sin vidas limitadas"
	foot_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	foot_lbl.add_theme_font_size_override("font_size", 14)
	foot_lbl.add_theme_color_override("font_color", AppConfig.TEXT_DARK)
	vbox.add_child(foot_lbl)

	# Build Modals
	_build_destinations_modal()
	_build_levels_modal()
	_build_memories_modal()
	_build_postcard_viewer_modal()
	_build_settings_modal()
	_build_dev_modal()


func _refresh_progress_ui() -> void:
	var summaries: Array[Dictionary] = LevelCatalog.get_level_summaries()
	var target_lvl: int = clampi(save_manager.highest_unlocked_level, 1, LevelCatalog.LEVEL_COUNT)
	var meta: Dictionary = summaries[target_lvl - 1]
	var completed_cnt: int = save_manager.completed_levels.size()
	var pc_cnt: int = save_manager.unlocked_postcards.size()

	if _play_btn != null:
		if completed_cnt == 0:
			_play_btn.text = "¡Jugar Nivel 1 — %s!" % str(meta["name"])
		else:
			_play_btn.text = "Continuar • Nivel %d: %s" % [target_lvl, str(meta["name"])]
	if _progress_lbl != null:
		var dest_meta: Dictionary = DestinationCatalog.get_destination_for_level(target_lvl)
		_progress_lbl.text = "%s • %d / %d niveles • %d / 4 postales" % [str(dest_meta["name"]), completed_cnt, LevelCatalog.LEVEL_COUNT, pc_cnt]


func _on_play_pressed() -> void:
	sfx.play("tap_ok")
	var target_lvl: int = clampi(save_manager.highest_unlocked_level, 1, LevelCatalog.LEVEL_COUNT)
	_launch_level(target_lvl)


func _launch_level(level_num: int) -> void:
	GameLevel.selected_level_number = clampi(level_num, 1, LevelCatalog.LEVEL_COUNT)
	get_tree().change_scene_to_file(GAME_LEVEL_SCENE)


func _build_destinations_modal() -> void:
	_destinations_modal = _make_backdrop(Color(0.06, 0.22, 0.28, 0.76))
	var card: PanelContainer = _make_card(_destinations_modal, SandColorPalette.get_sand_color(AppConfig.COLOR_SKY))
	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	card.add_child(vb)

	var heading: Label = Label.new()
	heading.text = "Destinos del Viaje (100 Niveles)"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 24)
	heading.add_theme_color_override("font_color", AppConfig.OCEAN_DEEP)
	vb.add_child(heading)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 520)
	vb.add_child(scroll)

	_destinations_list = VBoxContainer.new()
	_destinations_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_destinations_list.add_theme_constant_override("separation", 8)
	scroll.add_child(_destinations_list)

	var close_btn: Button = Button.new()
	close_btn.text = "Cerrar"
	close_btn.custom_minimum_size = Vector2(0, 50)
	close_btn.add_theme_font_size_override("font_size", 18)
	AppConfig.style_juicy_button(close_btn, AppConfig.ACCENT_PEACH, Color("#FFFFFF"), 16, 4)
	close_btn.pressed.connect(close_all_modals)
	vb.add_child(close_btn)


func _rebuild_destinations_list() -> void:
	if _destinations_list == null:
		return
	for ch: Node in _destinations_list.get_children():
		ch.queue_free()

	for d: Dictionary in DestinationCatalog.get_destinations():
		var avail: bool = bool(d["available"])
		var btn: Button = Button.new()
		btn.custom_minimum_size = Vector2(0, 74 if avail else 58)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.add_theme_font_size_override("font_size", 16 if avail else 15)
		var l_start: int = int(d["level_start"])
		var l_end: int = int(d["level_end"])
		if avail:
			var done_in_dest: int = 0
			for lv: int in range(l_start, l_end + 1):
				if save_manager.is_level_completed(lv):
					done_in_dest += 1
			var badge_str: String = "  ★ Completado" if save_manager.has_badge(str(d["chapter_badge_id"])) else ("  (%d/10)" % done_in_dest)
			var dest_id_cap: String = str(d["id"])
			btn.text = "%d. %s%s\nNiveles %d–%d • %s" % [int(d["index"]), str(d["name"]), badge_str, l_start, l_end, str(d["subtitle"])]
			AppConfig.style_juicy_button(btn, d["accent_color"], Color("#FFFFFF"), 16, 5)
			btn.pressed.connect(func() -> void:
				sfx.play("tap_ok")
				_selected_dest_id = dest_id_cap
				open_levels_modal()
			)
		else:
			btn.disabled = true
			btn.text = "%d. %s  •  Próximamente\nNiveles %d–%d • %s" % [int(d["index"]), str(d["name"]), l_start, l_end, str(d["subtitle"])]
			AppConfig.style_juicy_button(btn, Color("#DFD3C0"), AppConfig.TEXT_MUTED, 14, 2)
		_destinations_list.add_child(btn)


func _build_levels_modal() -> void:
	_levels_modal = _make_backdrop(Color(0.06, 0.22, 0.28, 0.76))
	var card: PanelContainer = _make_card(_levels_modal, AppConfig.OCEAN_TURQUOISE)
	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	card.add_child(vb)

	_levels_heading_lbl = Label.new()
	_levels_heading_lbl.text = "Playa de las Cerezas • Niveles 1–10"
	_levels_heading_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_levels_heading_lbl.add_theme_font_size_override("font_size", 24)
	_levels_heading_lbl.add_theme_color_override("font_color", AppConfig.OCEAN_DEEP)
	vb.add_child(_levels_heading_lbl)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 520)
	vb.add_child(scroll)

	_levels_list_box = VBoxContainer.new()
	_levels_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_levels_list_box.add_theme_constant_override("separation", 8)
	scroll.add_child(_levels_list_box)

	var row_act: HBoxContainer = HBoxContainer.new()
	row_act.add_theme_constant_override("separation", 10)
	vb.add_child(row_act)

	var back_btn: Button = Button.new()
	back_btn.text = "Destinos"
	back_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	back_btn.custom_minimum_size = Vector2(0, 50)
	AppConfig.style_juicy_button(back_btn, SandColorPalette.get_sand_color(AppConfig.COLOR_SKY), Color("#FFFFFF"), 14, 4)
	back_btn.pressed.connect(open_destinations_modal)
	row_act.add_child(back_btn)

	var close_btn: Button = Button.new()
	close_btn.text = "Cerrar"
	close_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	close_btn.custom_minimum_size = Vector2(0, 50)
	AppConfig.style_juicy_button(close_btn, AppConfig.ACCENT_PEACH, Color("#FFFFFF"), 14, 4)
	close_btn.pressed.connect(close_all_modals)
	row_act.add_child(close_btn)


func _rebuild_level_buttons() -> void:
	if _levels_list_box == null:
		return
	for ch: Node in _levels_list_box.get_children():
		ch.queue_free()

	var dest_info: Dictionary = DestinationCatalog.get_destinations()[0]
	for d: Dictionary in DestinationCatalog.get_destinations():
		if str(d["id"]) == _selected_dest_id:
			dest_info = d
			break
	if _levels_heading_lbl != null:
		_levels_heading_lbl.text = "%s • Niveles %d–%d" % [str(dest_info["name"]), int(dest_info["level_start"]), int(dest_info["level_end"])]

	var summaries: Array[Dictionary] = LevelCatalog.get_level_summaries()
	var ids: Array[int] = SandColorPalette.get_functional_ids()
	for i: int in range(summaries.size()):
		var meta: Dictionary = summaries[i]
		if str(meta.get("destination_id", "dest_01_cherry_beach")) != _selected_dest_id:
			continue
		var lvl_idx: int = int(meta["index"])
		var unlocked: bool = save_manager.is_level_unlocked(lvl_idx)
		var done: bool = save_manager.is_level_completed(lvl_idx)
		var pc_mark: String = "  ✉" if (lvl_idx % 5 == 0) else ""

		var btn: Button = Button.new()
		btn.custom_minimum_size = Vector2(0, 62)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.add_theme_font_size_override("font_size", 16)
		var status_tag: String = "  ✓ Completado" if done else ("  ▶ Disponible" if unlocked else "  🔒 Bloqueado")
		btn.text = "Nivel %d — %s%s%s\n%s" % [lvl_idx, str(meta["name"]), pc_mark, status_tag, str(meta["subtitle"])]
		btn.disabled = not unlocked
		if unlocked:
			var col: Color = SandColorPalette.get_sand_color(ids[i % ids.size()])
			var tcol: Color = AppConfig.TEXT_DARK if ids[i % ids.size()] == AppConfig.COLOR_LEMON else Color("#FFFFFF")
			AppConfig.style_juicy_button(btn, col, tcol, 14, 4)
		else:
			AppConfig.style_juicy_button(btn, Color("#D9CCB8"), AppConfig.TEXT_MUTED, 14, 2)
		btn.pressed.connect(func() -> void:
			sfx.play("tap_ok")
			_launch_level(lvl_idx)
		)
		_levels_list_box.add_child(btn)


func _build_memories_modal() -> void:
	_memories_modal = _make_backdrop(Color(0.06, 0.18, 0.26, 0.78))
	var card: PanelContainer = _make_card(_memories_modal, SandColorPalette.get_sand_color(AppConfig.COLOR_LAVENDER))
	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	card.add_child(vb)

	var heading: Label = Label.new()
	heading.text = "Diario de Recuerdos de Camila"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 24)
	heading.add_theme_color_override("font_color", AppConfig.TEXT_DARK)
	vb.add_child(heading)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 540)
	vb.add_child(scroll)

	_memories_body = VBoxContainer.new()
	_memories_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_memories_body.add_theme_constant_override("separation", 12)
	scroll.add_child(_memories_body)

	var close_btn: Button = Button.new()
	close_btn.text = "Cerrar Diario"
	close_btn.custom_minimum_size = Vector2(0, 50)
	close_btn.add_theme_font_size_override("font_size", 18)
	AppConfig.style_juicy_button(close_btn, SandColorPalette.get_sand_color(AppConfig.COLOR_LAVENDER), Color("#FFFFFF"), 16, 4)
	close_btn.pressed.connect(close_all_modals)
	vb.add_child(close_btn)


func _rebuild_memories_gallery() -> void:
	if _memories_body == null:
		return
	for ch: Node in _memories_body.get_children():
		ch.queue_free()

	# 1. Player Stats & Chapter Badge Summary Card
	var stats_card: PanelContainer = PanelContainer.new()
	stats_card.add_theme_stylebox_override("panel", AppConfig.make_panel_style(Color("#FFF6E3"), AppConfig.WOOD_FRAME, 16, 2, 12))
	_memories_body.add_child(stats_card)
	var svb: VBoxContainer = VBoxContainer.new()
	svb.add_theme_constant_override("separation", 4)
	stats_card.add_child(svb)

	var st_lbl: Label = Label.new()
	st_lbl.text = "Progreso: %d/%d niveles  •  Victorias: %d  •  Derrotas: %d\nPostales: %d/4 (de 20 en campaña)  •  Recompensas únicas: %d" % [
		save_manager.completed_levels.size(),
		LevelCatalog.LEVEL_COUNT,
		save_manager.total_victories,
		save_manager.total_defeats,
		save_manager.unlocked_postcards.size(),
		save_manager.claimed_rewards.size(),
	]
	st_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	st_lbl.add_theme_font_size_override("font_size", 14)
	st_lbl.add_theme_color_override("font_color", AppConfig.TEXT_DARK)
	svb.add_child(st_lbl)

	var has_ch1: bool = save_manager.has_badge("badge_dest_01")
	var has_ch2: bool = save_manager.has_badge("badge_dest_02")
	var badge_lbl: Label = Label.new()
	badge_lbl.text = "%s\n%s" % [
		"★ Recuerdo de Playa de las Cerezas (Niveles 1–10)" if has_ch1 else "☆ Distintivo 1 pendiente: Playa de las Cerezas (1–10)",
		"★ Farol del Bosque de las Luciérnagas (Niveles 11–20)" if has_ch2 else "☆ Distintivo 2 pendiente: Bosque de las Luciérnagas (11–20)",
	]
	badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge_lbl.add_theme_font_size_override("font_size", 13)
	badge_lbl.add_theme_color_override("font_color", Color("#0E8A50") if (has_ch1 or has_ch2) else AppConfig.TEXT_MUTED)
	svb.add_child(badge_lbl)

	# 2. First Two Live Postcards (Levels 5 & 10)
	for pc: Dictionary in DestinationCatalog.get_postcards():
		if not bool(pc["implemented"]):
			continue
		var pc_id: String = str(pc["id"])
		var unlocked: bool = save_manager.is_postcard_unlocked(pc_id)

		var pc_card: PanelContainer = PanelContainer.new()
		pc_card.add_theme_stylebox_override(
			"panel",
			AppConfig.make_panel_style(Color("#FFFDF8") if unlocked else Color("#F3EAD9"), AppConfig.ACCENT_PEACH if unlocked else AppConfig.BORDER_COCOA, 18, 3, 10)
		)
		_memories_body.add_child(pc_card)

		var pvb: VBoxContainer = VBoxContainer.new()
		pvb.add_theme_constant_override("separation", 6)
		pc_card.add_child(pvb)

		var p_title: Label = Label.new()
		p_title.text = "Postal Nivel %d — %s" % [int(pc["unlock_level"]), str(pc["title"]) if unlocked else "Recuerdo por descubrir"]
		p_title.add_theme_font_size_override("font_size", 17)
		p_title.add_theme_color_override("font_color", AppConfig.OCEAN_DEEP if unlocked else AppConfig.TEXT_MUTED)
		pvb.add_child(p_title)

		if unlocked:
			var tr: TextureRect = TextureRect.new()
			tr.custom_minimum_size = Vector2(0, 210)
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			var tex: Texture2D = load(str(pc["image_path"])) as Texture2D
			if tex != null:
				tr.texture = tex
			pvb.add_child(tr)

			var cap: Label = Label.new()
			cap.text = str(pc["caption"])
			cap.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			cap.add_theme_font_size_override("font_size", 14)
			cap.add_theme_color_override("font_color", AppConfig.TEXT_DARK)
			pvb.add_child(cap)

			var view_btn: Button = Button.new()
			view_btn.text = "Ampliar Postal"
			view_btn.custom_minimum_size = Vector2(0, 42)
			AppConfig.style_juicy_button(view_btn, SandColorPalette.get_sand_color(AppConfig.COLOR_SKY), Color("#FFFFFF"), 12, 3)
			view_btn.pressed.connect(func() -> void: open_postcard_viewer(pc_id))
			pvb.add_child(view_btn)
		else:
			# Non-spoiler sealed envelope placeholder
			var lock_panel: PanelContainer = PanelContainer.new()
			lock_panel.custom_minimum_size = Vector2(0, 110)
			lock_panel.add_theme_stylebox_override("panel", AppConfig.make_panel_style(Color("#E6D7BC"), AppConfig.BORDER_COCOA, 14, 2, 16))
			var lock_lbl: Label = Label.new()
			var pc_dest: Dictionary = DestinationCatalog.get_destination_for_level(int(pc["unlock_level"]))
			lock_lbl.text = "✉ Postal sellada\nCompleta el Nivel %d en %s para revelar este recuerdo de Camila." % [int(pc["unlock_level"]), str(pc_dest["name"])]
			lock_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			lock_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			lock_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			lock_lbl.add_theme_font_size_override("font_size", 14)
			lock_lbl.add_theme_color_override("font_color", AppConfig.TEXT_MUTED)
			lock_panel.add_child(lock_lbl)
			pvb.add_child(lock_panel)

	var note: Label = Label.new()
	note.text = "16 postales adicionales llegarán con los próximos 8 destinos (Niveles 21–100).\nTodas las recompensas se obtienen jugando."
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_font_size_override("font_size", 13)
	note.add_theme_color_override("font_color", AppConfig.TEXT_MUTED)
	_memories_body.add_child(note)


func _build_postcard_viewer_modal() -> void:
	_postcard_viewer_modal = _make_backdrop(Color(0.04, 0.10, 0.16, 0.86))
	var card: PanelContainer = _make_card(_postcard_viewer_modal, AppConfig.ACCENT_LEMON)
	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	card.add_child(vb)

	_postcard_viewer_title = Label.new()
	_postcard_viewer_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_postcard_viewer_title.add_theme_font_size_override("font_size", 24)
	_postcard_viewer_title.add_theme_color_override("font_color", AppConfig.OCEAN_DEEP)
	vb.add_child(_postcard_viewer_title)

	_postcard_viewer_img = TextureRect.new()
	_postcard_viewer_img.custom_minimum_size = Vector2(0, 410)
	_postcard_viewer_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_postcard_viewer_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	vb.add_child(_postcard_viewer_img)

	_postcard_viewer_caption = Label.new()
	_postcard_viewer_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_postcard_viewer_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_postcard_viewer_caption.add_theme_font_size_override("font_size", 16)
	_postcard_viewer_caption.add_theme_color_override("font_color", AppConfig.TEXT_DARK)
	vb.add_child(_postcard_viewer_caption)

	var close_btn: Button = Button.new()
	close_btn.text = "Volver al Diario"
	close_btn.custom_minimum_size = Vector2(0, 50)
	AppConfig.style_juicy_button(close_btn, SandColorPalette.get_sand_color(AppConfig.COLOR_MINT), Color("#FFFFFF"), 14, 4)
	close_btn.pressed.connect(func() -> void: _postcard_viewer_modal.visible = false)
	vb.add_child(close_btn)


func _build_settings_modal() -> void:
	_settings_modal = _make_backdrop(Color(0.06, 0.22, 0.28, 0.74))
	var card: PanelContainer = _make_card(_settings_modal, AppConfig.ACCENT_LEMON)
	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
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
	reset_btn.custom_minimum_size = Vector2(0, 46)
	reset_btn.add_theme_font_size_override("font_size", 15)
	AppConfig.style_juicy_button(reset_btn, Color("#E7C6B6"), AppConfig.TEXT_DARK, 14, 3)
	reset_btn.pressed.connect(func() -> void:
		save_manager.reset_progress()
		_refresh_progress_ui()
		sfx.play("tap_blocked")
	)
	vb.add_child(reset_btn)

	# Discreet developer tools option tucked inside Settings (removed from main player screen!)
	var dev_opt_btn: Button = Button.new()
	dev_opt_btn.text = "Opciones de desarrollo (Editor M4 y Laboratorios)"
	dev_opt_btn.custom_minimum_size = Vector2(0, 42)
	dev_opt_btn.add_theme_font_size_override("font_size", 14)
	AppConfig.style_juicy_button(dev_opt_btn, Color("#E9DFCE"), AppConfig.TEXT_MUTED, 12, 2)
	dev_opt_btn.pressed.connect(open_dev_modal)
	vb.add_child(dev_opt_btn)

	var close_btn: Button = Button.new()
	close_btn.text = "Listo"
	close_btn.custom_minimum_size = Vector2(0, 52)
	close_btn.add_theme_font_size_override("font_size", 20)
	AppConfig.style_juicy_button(close_btn, SandColorPalette.get_sand_color(AppConfig.COLOR_MINT), Color("#FFFFFF"), 16, 5)
	close_btn.pressed.connect(close_all_modals)
	vb.add_child(close_btn)


func _build_dev_modal() -> void:
	_dev_modal = _make_backdrop(Color(0.08, 0.12, 0.16, 0.78))
	var card: PanelContainer = _make_card(_dev_modal, AppConfig.BORDER_COCOA)
	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	card.add_child(vb)

	var heading: Label = Label.new()
	heading.text = "Herramientas de Desarrollo (M0–M4)"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 22)
	vb.add_child(heading)

	_add_dev_btn(vb, "M4 — Editor Visual de Niveles & Solver", LEVEL_EDITOR_SCENE, AppConfig.ACCENT_LAVENDER)
	_add_dev_btn(vb, "M1 — Granular Physics & Collection Lab", GRANULAR_SCENE, AppConfig.ACCENT_ROSE)
	_add_dev_btn(vb, "M0.4 — Vehicle 3D Playground", VEHICLE_SCENE, AppConfig.ACCENT_SKY)
	_add_dev_btn(vb, "M0 — Vista Combinada 2D + 3D", COMBINED_SCENE, AppConfig.ACCENT_MINT)

	var unlock_btn: Button = Button.new()
	unlock_btn.text = "Dev: Desbloquear los 20 niveles (Playa + Bosque)"
	unlock_btn.custom_minimum_size = Vector2(0, 46)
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
	close_btn.custom_minimum_size = Vector2(0, 46)
	AppConfig.style_juicy_button(close_btn, AppConfig.WOOD_FRAME, Color("#FFFFFF"), 14, 3)
	close_btn.pressed.connect(close_all_modals)
	vb.add_child(close_btn)


func _add_dev_btn(parent: VBoxContainer, label: String, scene_path: String, col: Color) -> void:
	var btn: Button = Button.new()
	btn.text = label
	btn.custom_minimum_size = Vector2(0, 48)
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
	card.custom_minimum_size = Vector2(616, 0)
	card.add_theme_stylebox_override(
		"panel",
		AppConfig.make_panel_style(AppConfig.SURFACE_CARD, border_col, 26, 4, 20)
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

		draw_circle(Vector2(r.size.x * 0.86, 86.0), 74.0, Color(1.0, 0.96, 0.72, 0.34))
		draw_circle(Vector2(r.size.x * 0.86, 86.0), 46.0, Color(1.0, 0.95, 0.65, 0.52))

		var cloud: Color = Color(1.0, 1.0, 1.0, 0.40)
		draw_circle(Vector2(110.0, 92.0), 44.0, cloud)
		draw_circle(Vector2(165.0, 84.0), 54.0, cloud)
		draw_circle(Vector2(215.0, 96.0), 36.0, cloud)
