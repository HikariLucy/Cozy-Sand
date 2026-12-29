class_name MainMenu
extends Control

## Cozy Sand M5 — Camila's Travel Journal Main Menu (Player-Facing Production UI).
## Features:
## - Dynamic destination-themed animated backdrop (Playa de las Cerezas / Bosque de las Luciérnagas).
## - Artisanal rounded Fredoka typography & scrapbook Polaroid Camila hero card with travel stamp.
## - 10-Destination Travel Map modal (Dest 1 & 2 playable; Dest 3-10 honestly "Próximamente").
## - Clean 2-column cozy Level Grid per destination with postcard milestone badges.
## - Camila's Visual Travel Diary (4 live illustrated postcards + 2 chapter badges + future collection slots).
## - Clean player-only Settings modal (strictly ZERO developer/editor buttons or options!).
## - 100% offline, zero ads, zero IAP, zero limited lives, safe-area & 20:9 Android ready.

const GAME_LEVEL_SCENE: String = "res://scenes/gameplay/game_level.tscn"
const CAMILA_HERO_BEACH: String = "res://assets/textures/camila/camila_beach_hero.jpg"
const CAMILA_HERO_FOREST: String = "res://assets/textures/camila/postcard_03_fireflies_trail.jpg"

var save_manager: SaveManager = null
var sfx: SoundFX = null

var _backdrop: _TravelJournalBackdrop = null
var _margin: MarginContainer = null
var _play_btn: Button = null
var _progress_lbl: Label = null
var _progress_bar: ProgressBar = null
var _dest_stamp_lbl: Label = null
var _dest_stamp_panel: PanelContainer = null
var _hero_img: TextureRect = null

var _destinations_modal: Control = null
var _destinations_list: VBoxContainer = null
var _levels_modal: Control = null
var _levels_heading_lbl: Label = null
var _levels_grid: GridContainer = null
var _selected_dest_id: String = "dest_01_cherry_beach"
var _memories_modal: Control = null
var _memories_body: VBoxContainer = null
var _postcard_viewer_modal: Control = null
var _postcard_viewer_img: TextureRect = null
var _postcard_viewer_title: Label = null
var _postcard_viewer_caption: Label = null
var _settings_modal: Control = null

var _music_slider: HSlider = null
var _sfx_slider: HSlider = null
var _vib_toggle: CheckButton = null
var _density_buttons: Dictionary = {}
var _density_info_lbl: Label = null


func _ready() -> void:
	theme = AppConfig.build_cozy_theme()
	save_manager = SaveManager.new()
	save_manager.load_data()

	sfx = SoundFX.new()
	sfx.attach_to(self)
	sfx.apply_settings(save_manager)

	_build_ui()
	AppConfig.apply_safe_area_margins(_margin, 16)
	_refresh_progress_ui()


func _process(delta: float) -> void:
	if _backdrop != null:
		_backdrop.step_ambient(delta)


func open_destinations_modal() -> void:
	close_all_modals()
	_rebuild_destinations_list()
	if _destinations_modal != null:
		_destinations_modal.visible = true


func open_levels_modal(dest_id: String = "") -> void:
	if dest_id != "":
		_selected_dest_id = dest_id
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


func close_all_modals() -> void:
	for m: Control in [_destinations_modal, _levels_modal, _memories_modal, _postcard_viewer_modal, _settings_modal]:
		if m != null:
			m.visible = false


func _build_ui() -> void:
	var display_font: Font = AppConfig.get_display_font()

	_backdrop = _TravelJournalBackdrop.new()
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_backdrop)

	_margin = MarginContainer.new()
	_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_margin)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 14)
	_margin.add_child(vbox)

	# --- 1. ARTISANAL TRAVEL-JOURNAL LOGO BADGE ---
	var logo_card: PanelContainer = PanelContainer.new()
	var logo_style: StyleBoxFlat = StyleBoxFlat.new()
	logo_style.bg_color = Color("#FFF9EE")
	logo_style.border_color = Color("#E89B54")
	logo_style.set_border_width_all(4)
	logo_style.border_width_bottom = 9
	logo_style.set_corner_radius_all(30)
	logo_style.shadow_color = Color(0.10, 0.22, 0.28, 0.28)
	logo_style.shadow_size = 10
	logo_style.shadow_offset = Vector2(0.0, 5.0)
	logo_style.content_margin_left = 20
	logo_style.content_margin_right = 20
	logo_style.content_margin_top = 12
	logo_style.content_margin_bottom = 12
	logo_card.add_theme_stylebox_override("panel", logo_style)
	vbox.add_child(logo_card)

	var logo_vb: VBoxContainer = VBoxContainer.new()
	logo_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	logo_vb.add_theme_constant_override("separation", 5)
	logo_card.add_child(logo_vb)

	var title_lbl: Label = Label.new()
	title_lbl.text = "COZY SAND"
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_font_size_override("font_size", 50)
	if display_font != null:
		title_lbl.add_theme_font_override("font", display_font)
	title_lbl.add_theme_color_override("font_color", Color("#157996"))
	title_lbl.add_theme_color_override("font_shadow_color", Color(0.95, 0.78, 0.45, 0.55))
	title_lbl.add_theme_constant_override("shadow_offset_y", 3)
	logo_vb.add_child(title_lbl)

	var sub_lbl: Label = Label.new()
	sub_lbl.text = "El Viaje de Camila • Rompecabezas de Arena"
	sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_lbl.add_theme_font_size_override("font_size", 16)
	sub_lbl.add_theme_color_override("font_color", AppConfig.TEXT_MUTED)
	logo_vb.add_child(sub_lbl)

	var dots: HBoxContainer = HBoxContainer.new()
	dots.alignment = BoxContainer.ALIGNMENT_CENTER
	dots.add_theme_constant_override("separation", 10)
	logo_vb.add_child(dots)
	for cid: int in SandColorPalette.get_functional_ids():
		var pill: Panel = Panel.new()
		pill.custom_minimum_size = Vector2(32, 10)
		pill.add_theme_stylebox_override("panel", AppConfig.make_panel_style(SandColorPalette.get_sand_color(cid), AppConfig.WOOD_FRAME, 5, 1, 0))
		dots.add_child(pill)

	# --- 2. SCRAPBOOK POLAROID CAMILA HERO CARD WITH TRAVEL STAMP ---
	var hero_frame: PanelContainer = PanelContainer.new()
	var hf_style: StyleBoxFlat = StyleBoxFlat.new()
	hf_style.bg_color = Color("#FFFDF8")
	hf_style.border_color = Color("#C98E52")
	hf_style.set_border_width_all(5)
	hf_style.border_width_bottom = 11
	hf_style.set_corner_radius_all(28)
	hf_style.shadow_color = Color(0.10, 0.18, 0.22, 0.30)
	hf_style.shadow_size = 12
	hf_style.shadow_offset = Vector2(0.0, 6.0)
	hf_style.content_margin_left = 12
	hf_style.content_margin_right = 12
	hf_style.content_margin_top = 12
	hf_style.content_margin_bottom = 12
	hero_frame.add_theme_stylebox_override("panel", hf_style)
	vbox.add_child(hero_frame)

	var hero_vb: VBoxContainer = VBoxContainer.new()
	hero_vb.add_theme_constant_override("separation", 8)
	hero_frame.add_child(hero_vb)

	# Stamp row above portrait
	var stamp_row: HBoxContainer = HBoxContainer.new()
	stamp_row.alignment = BoxContainer.ALIGNMENT_CENTER
	hero_vb.add_child(stamp_row)

	_dest_stamp_panel = PanelContainer.new()
	_dest_stamp_panel.add_theme_stylebox_override("panel", AppConfig.make_panel_style(Color("#1EA7D9"), Color("#117299"), 12, 2, 5))
	stamp_row.add_child(_dest_stamp_panel)

	_dest_stamp_lbl = Label.new()
	_dest_stamp_lbl.text = "PLAYA • CAPÍTULO 1"
	_dest_stamp_lbl.add_theme_font_size_override("font_size", 13)
	if display_font != null:
		_dest_stamp_lbl.add_theme_font_override("font", display_font)
	_dest_stamp_lbl.add_theme_color_override("font_color", Color.WHITE)
	_dest_stamp_panel.add_child(_dest_stamp_lbl)

	# Rounded clip frame for Camila portrait
	var img_clip: PanelContainer = PanelContainer.new()
	img_clip.clip_contents = true
	img_clip.add_theme_stylebox_override("panel", AppConfig.make_panel_style(Color("#FFF5E0"), Color("#E6C594"), 20, 2, 0))
	hero_vb.add_child(img_clip)

	_hero_img = TextureRect.new()
	_hero_img.custom_minimum_size = Vector2(0, 400)
	_hero_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hero_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var hero_tex: Texture2D = load(CAMILA_HERO_BEACH) as Texture2D
	if hero_tex != null:
		_hero_img.texture = hero_tex
	img_clip.add_child(_hero_img)

	# Sleek travel progress bar + caption
	_progress_bar = ProgressBar.new()
	_progress_bar.min_value = 0.0
	_progress_bar.max_value = float(LevelCatalog.LEVEL_COUNT)
	_progress_bar.value = 0.0
	_progress_bar.show_percentage = false
	_progress_bar.custom_minimum_size = Vector2(0, 12)
	var pb_bg: StyleBoxFlat = StyleBoxFlat.new()
	pb_bg.bg_color = Color("#EFE0C4")
	pb_bg.set_corner_radius_all(6)
	var pb_fill: StyleBoxFlat = StyleBoxFlat.new()
	pb_fill.bg_color = SandColorPalette.get_sand_color(AppConfig.COLOR_MINT)
	pb_fill.set_corner_radius_all(6)
	_progress_bar.add_theme_stylebox_override("background", pb_bg)
	_progress_bar.add_theme_stylebox_override("fill", pb_fill)
	hero_vb.add_child(_progress_bar)

	_progress_lbl = Label.new()
	_progress_lbl.text = "Playa de las Cerezas • 0 / 20 niveles • 0 / 4 postales"
	_progress_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_progress_lbl.add_theme_font_size_override("font_size", 15)
	_progress_lbl.add_theme_color_override("font_color", AppConfig.TEXT_DARK)
	hero_vb.add_child(_progress_lbl)

	# --- 3. BIG TACTILE PRIMARY PLAY / CONTINUE CTA ---
	_play_btn = Button.new()
	_play_btn.text = "¡Comenzar el Viaje!"
	_play_btn.custom_minimum_size = Vector2(0, 82)
	_play_btn.add_theme_font_size_override("font_size", 25)
	if display_font != null:
		_play_btn.add_theme_font_override("font", display_font)
	AppConfig.style_juicy_button(_play_btn, SandColorPalette.get_sand_color(AppConfig.COLOR_STRAWBERRY), Color("#FFFFFF"), 24, 8)
	_play_btn.pressed.connect(_on_play_pressed)
	vbox.add_child(_play_btn)

	# --- 4. CLEAN 3-BUTTON TRAVEL BAR: DESTINOS | DIARIO | AJUSTES ---
	var sec_row: HBoxContainer = HBoxContainer.new()
	sec_row.add_theme_constant_override("separation", 10)
	vbox.add_child(sec_row)

	var dest_btn: Button = Button.new()
	dest_btn.text = "🗺 Destinos"
	dest_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dest_btn.custom_minimum_size = Vector2(0, 64)
	dest_btn.add_theme_font_size_override("font_size", 18)
	if display_font != null:
		dest_btn.add_theme_font_override("font", display_font)
	AppConfig.style_juicy_button(dest_btn, SandColorPalette.get_sand_color(AppConfig.COLOR_SKY), Color("#FFFFFF"), 18, 6)
	dest_btn.pressed.connect(func() -> void:
		sfx.play("tap_ok")
		open_destinations_modal()
	)
	sec_row.add_child(dest_btn)

	var mem_btn: Button = Button.new()
	mem_btn.text = "✉ Diario"
	mem_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mem_btn.custom_minimum_size = Vector2(0, 64)
	mem_btn.add_theme_font_size_override("font_size", 18)
	if display_font != null:
		mem_btn.add_theme_font_override("font", display_font)
	AppConfig.style_juicy_button(mem_btn, SandColorPalette.get_sand_color(AppConfig.COLOR_LAVENDER), Color("#FFFFFF"), 18, 6)
	mem_btn.pressed.connect(func() -> void:
		sfx.play("tap_ok")
		open_memories_modal()
	)
	sec_row.add_child(mem_btn)

	var settings_btn: Button = Button.new()
	settings_btn.text = "⚙ Ajustes"
	settings_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	settings_btn.custom_minimum_size = Vector2(0, 64)
	settings_btn.add_theme_font_size_override("font_size", 18)
	if display_font != null:
		settings_btn.add_theme_font_override("font", display_font)
	AppConfig.style_juicy_button(settings_btn, AppConfig.ACCENT_LEMON, AppConfig.TEXT_DARK, 18, 6)
	settings_btn.pressed.connect(func() -> void:
		sfx.play("tap_ok")
		open_settings_modal()
	)
	sec_row.add_child(settings_btn)

	# Warm player-facing footer (100% offline promise, zero dev tools!)
	var foot_pill: PanelContainer = PanelContainer.new()
	foot_pill.add_theme_stylebox_override("panel", AppConfig.make_panel_style(Color(1.0, 0.98, 0.92, 0.78), Color(0.80, 0.65, 0.44, 0.55), 14, 1, 6))
	vbox.add_child(foot_pill)

	var foot_lbl: Label = Label.new()
	foot_lbl.text = "100% Offline • Sin anuncios • Sin micropagos • Hecho para Camila"
	foot_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	foot_lbl.add_theme_font_size_override("font_size", 13)
	foot_lbl.add_theme_color_override("font_color", AppConfig.TEXT_DARK)
	foot_pill.add_child(foot_lbl)

	# Build Player-Only Modals (zero dev modal!)
	_build_destinations_modal()
	_build_levels_modal()
	_build_memories_modal()
	_build_postcard_viewer_modal()
	_build_settings_modal()


func _refresh_progress_ui() -> void:
	var summaries: Array[Dictionary] = LevelCatalog.get_level_summaries()
	var target_lvl: int = clampi(save_manager.highest_unlocked_level, 1, LevelCatalog.LEVEL_COUNT)
	var meta: Dictionary = summaries[target_lvl - 1]
	var completed_cnt: int = save_manager.completed_levels.size()
	var pc_cnt: int = save_manager.unlocked_postcards.size()
	var dest_meta: Dictionary = DestinationCatalog.get_destination_for_level(target_lvl)
	var dest_id: String = str(dest_meta["id"])
	var th: Dictionary = DestinationTheme.get_theme(dest_id)

	if _backdrop != null:
		_backdrop.apply_theme(th)

	if _dest_stamp_lbl != null:
		_dest_stamp_lbl.text = str(th["stamp_label"])
	if _dest_stamp_panel != null:
		var badge_col: Color = th["badge_color"]
		_dest_stamp_panel.add_theme_stylebox_override("panel", AppConfig.make_panel_style(badge_col, badge_col.darkened(0.28), 12, 2, 5))

	if _hero_img != null:
		var hero_path: String = CAMILA_HERO_FOREST if dest_id == "dest_02_firefly_forest" else CAMILA_HERO_BEACH
		var tex: Texture2D = load(hero_path) as Texture2D
		if tex != null:
			_hero_img.texture = tex

	if _play_btn != null:
		if completed_cnt == 0:
			_play_btn.text = "¡Jugar Nivel 1 — %s!" % str(meta["name"])
		else:
			_play_btn.text = "Continuar • Nivel %d: %s" % [target_lvl, str(meta["name"])]
	if _progress_bar != null:
		_progress_bar.max_value = float(LevelCatalog.LEVEL_COUNT)
		_progress_bar.value = float(completed_cnt)
	if _progress_lbl != null:
		_progress_lbl.text = "%s • %d / %d niveles • %d / 4 postales" % [str(dest_meta["name"]), completed_cnt, LevelCatalog.LEVEL_COUNT, pc_cnt]


func _on_play_pressed() -> void:
	sfx.play("tap_ok")
	var target_lvl: int = clampi(save_manager.highest_unlocked_level, 1, LevelCatalog.LEVEL_COUNT)
	_launch_level(target_lvl)


func _launch_level(level_num: int) -> void:
	GameLevel.selected_level_number = clampi(level_num, 1, LevelCatalog.LEVEL_COUNT)
	AppConfig.transition_to_scene(self, GAME_LEVEL_SCENE)


func _build_destinations_modal() -> void:
	var display_font: Font = AppConfig.get_display_font()
	_destinations_modal = _make_backdrop(Color(0.05, 0.16, 0.22, 0.78))
	var card: PanelContainer = _make_card(_destinations_modal, SandColorPalette.get_sand_color(AppConfig.COLOR_SKY))
	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	card.add_child(vb)

	var heading: Label = Label.new()
	heading.text = "Mapa de Destinos (100 Niveles)"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 24)
	if display_font != null:
		heading.add_theme_font_override("font", display_font)
	heading.add_theme_color_override("font_color", AppConfig.OCEAN_DEEP)
	vb.add_child(heading)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 540)
	vb.add_child(scroll)

	_destinations_list = VBoxContainer.new()
	_destinations_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_destinations_list.add_theme_constant_override("separation", 9)
	scroll.add_child(_destinations_list)

	var close_btn: Button = Button.new()
	close_btn.text = "Cerrar Mapa"
	close_btn.custom_minimum_size = Vector2(0, 52)
	close_btn.add_theme_font_size_override("font_size", 18)
	if display_font != null:
		close_btn.add_theme_font_override("font", display_font)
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
		var dest_id_cap: String = str(d["id"])
		var th: Dictionary = DestinationTheme.get_theme(dest_id_cap)
		var btn: Button = Button.new()
		btn.custom_minimum_size = Vector2(0, 78 if avail else 60)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.add_theme_font_size_override("font_size", 16 if avail else 14)
		var l_start: int = int(d["level_start"])
		var l_end: int = int(d["level_end"])
		if avail:
			var done_in_dest: int = 0
			for lv: int in range(l_start, l_end + 1):
				if save_manager.is_level_completed(lv):
					done_in_dest += 1
			var badge_str: String = "  ★ Completado" if save_manager.has_badge(str(d["chapter_badge_id"])) else ("  (%d/10)" % done_in_dest)
			btn.text = "%d. %s%s\nNiveles %d–%d • %s" % [int(d["index"]), str(d["name"]), badge_str, l_start, l_end, str(d["subtitle"])]
			AppConfig.style_juicy_button(btn, th["badge_color"], Color("#FFFFFF"), 16, 5)
			btn.pressed.connect(func() -> void:
				sfx.play("tap_ok")
				open_levels_modal(dest_id_cap)
			)
		else:
			btn.disabled = true
			btn.text = "%d. %s  •  Próximamente\nNiveles %d–%d • %s" % [int(d["index"]), str(d["name"]), l_start, l_end, str(d["subtitle"])]
			AppConfig.style_juicy_button(btn, Color("#E3D8C6"), AppConfig.TEXT_MUTED, 14, 2)
		_destinations_list.add_child(btn)


func _build_levels_modal() -> void:
	var display_font: Font = AppConfig.get_display_font()
	_levels_modal = _make_backdrop(Color(0.05, 0.16, 0.22, 0.78))
	var card: PanelContainer = _make_card(_levels_modal, AppConfig.OCEAN_TURQUOISE)
	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	card.add_child(vb)

	_levels_heading_lbl = Label.new()
	_levels_heading_lbl.text = "Playa de las Cerezas • Niveles 1–10"
	_levels_heading_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_levels_heading_lbl.add_theme_font_size_override("font_size", 22)
	if display_font != null:
		_levels_heading_lbl.add_theme_font_override("font", display_font)
	_levels_heading_lbl.add_theme_color_override("font_color", AppConfig.OCEAN_DEEP)
	vb.add_child(_levels_heading_lbl)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 520)
	vb.add_child(scroll)

	_levels_grid = GridContainer.new()
	_levels_grid.columns = 2
	_levels_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_levels_grid.add_theme_constant_override("h_separation", 10)
	_levels_grid.add_theme_constant_override("v_separation", 10)
	scroll.add_child(_levels_grid)

	var row_act: HBoxContainer = HBoxContainer.new()
	row_act.add_theme_constant_override("separation", 10)
	vb.add_child(row_act)

	var back_btn: Button = Button.new()
	back_btn.text = "← Destinos"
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
	if _levels_grid == null:
		return
	for ch: Node in _levels_grid.get_children():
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
		var pc_mark: String = " ✉" if (lvl_idx % 5 == 0) else ""
		var status_icon: String = "✓" if done else ("▶" if unlocked else "🔒")

		var btn: Button = Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 88)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.add_theme_font_size_override("font_size", 15)
		btn.text = "%s Nivel %d%s\n%s" % [status_icon, lvl_idx, pc_mark, str(meta["name"])]
		btn.disabled = not unlocked
		if unlocked:
			var col: Color = SandColorPalette.get_sand_color(ids[i % ids.size()])
			var tcol: Color = AppConfig.TEXT_DARK if ids[i % ids.size()] == AppConfig.COLOR_LEMON else Color("#FFFFFF")
			AppConfig.style_juicy_button(btn, col, tcol, 16, 5)
		else:
			AppConfig.style_juicy_button(btn, Color("#DED2BF"), AppConfig.TEXT_MUTED, 16, 2)
		btn.pressed.connect(func() -> void:
			sfx.play("tap_ok")
			_launch_level(lvl_idx)
		)
		_levels_grid.add_child(btn)


func _build_memories_modal() -> void:
	var display_font: Font = AppConfig.get_display_font()
	_memories_modal = _make_backdrop(Color(0.06, 0.16, 0.24, 0.80))
	var card: PanelContainer = _make_card(_memories_modal, SandColorPalette.get_sand_color(AppConfig.COLOR_LAVENDER))
	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	card.add_child(vb)

	var heading: Label = Label.new()
	heading.text = "Diario de Viaje de Camila"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 24)
	if display_font != null:
		heading.add_theme_font_override("font", display_font)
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
	if display_font != null:
		close_btn.add_theme_font_override("font", display_font)
	AppConfig.style_juicy_button(close_btn, SandColorPalette.get_sand_color(AppConfig.COLOR_LAVENDER), Color("#FFFFFF"), 16, 4)
	close_btn.pressed.connect(close_all_modals)
	vb.add_child(close_btn)


func _rebuild_memories_gallery() -> void:
	if _memories_body == null:
		return
	for ch: Node in _memories_body.get_children():
		ch.queue_free()

	# 1. Travel Passport Stats & Chapter Badges Card
	var stats_card: PanelContainer = PanelContainer.new()
	stats_card.add_theme_stylebox_override("panel", AppConfig.make_panel_style(Color("#FFF6E3"), AppConfig.WOOD_FRAME, 18, 2, 12))
	_memories_body.add_child(stats_card)
	var svb: VBoxContainer = VBoxContainer.new()
	svb.add_theme_constant_override("separation", 5)
	stats_card.add_child(svb)

	var st_lbl: Label = Label.new()
	st_lbl.text = "Progreso: %d/%d niveles  •  Victorias: %d  •  Derrotas: %d\nPostales: %d/4 (de 20 en campaña)  •  Recuerdos únicos: %d" % [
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
		"★ Recuerdo de Playa de las Cerezas (Niveles 1–10)" if has_ch1 else "☆ Sello 1 pendiente: Playa de las Cerezas (1–10)",
		"★ Farol del Bosque de las Luciérnagas (Niveles 11–20)" if has_ch2 else "☆ Sello 2 pendiente: Bosque de las Luciérnagas (11–20)",
	]
	badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge_lbl.add_theme_font_size_override("font_size", 13)
	badge_lbl.add_theme_color_override("font_color", Color("#0E8A50") if (has_ch1 or has_ch2) else AppConfig.TEXT_MUTED)
	svb.add_child(badge_lbl)

	# 2. All Implemented Postcards (Levels 5, 10, 15, 20)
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
			view_btn.custom_minimum_size = Vector2(0, 44)
			AppConfig.style_juicy_button(view_btn, SandColorPalette.get_sand_color(AppConfig.COLOR_SKY), Color("#FFFFFF"), 12, 3)
			view_btn.pressed.connect(func() -> void: open_postcard_viewer(pc_id))
			pvb.add_child(view_btn)
		else:
			var lock_panel: PanelContainer = PanelContainer.new()
			lock_panel.custom_minimum_size = Vector2(0, 108)
			lock_panel.add_theme_stylebox_override("panel", AppConfig.make_panel_style(Color("#E6D7BC"), AppConfig.BORDER_COCOA, 14, 2, 14))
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
	note.text = "16 postales y 8 destinos más continuarán la historia de Camila en futuras actualizaciones.\nTodos los recuerdos y sellos se desbloquean jugando."
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_font_size_override("font_size", 13)
	note.add_theme_color_override("font_color", AppConfig.TEXT_MUTED)
	_memories_body.add_child(note)


func _build_postcard_viewer_modal() -> void:
	var display_font: Font = AppConfig.get_display_font()
	_postcard_viewer_modal = _make_backdrop(Color(0.04, 0.10, 0.16, 0.86))
	var card: PanelContainer = _make_card(_postcard_viewer_modal, AppConfig.ACCENT_LEMON)
	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	card.add_child(vb)

	_postcard_viewer_title = Label.new()
	_postcard_viewer_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_postcard_viewer_title.add_theme_font_size_override("font_size", 24)
	if display_font != null:
		_postcard_viewer_title.add_theme_font_override("font", display_font)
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
	## Strictly player-facing Settings modal (ZERO developer tools, ZERO editor buttons per M5 Section 3!).
	var display_font: Font = AppConfig.get_display_font()
	_settings_modal = _make_backdrop(Color(0.06, 0.20, 0.26, 0.76))
	var card: PanelContainer = _make_card(_settings_modal, AppConfig.ACCENT_LEMON)
	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	card.add_child(vb)

	var heading: Label = Label.new()
	heading.text = "Ajustes"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 28)
	if display_font != null:
		heading.add_theme_font_override("font", display_font)
	heading.add_theme_color_override("font_color", AppConfig.TEXT_DARK)
	vb.add_child(heading)

	var mus_lbl: Label = Label.new()
	mus_lbl.text = "Volumen de Música (pistas relajantes originales en M6)"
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

	var dens_lbl: Label = Label.new()
	dens_lbl.text = "Densidad de Arena"
	dens_lbl.add_theme_font_size_override("font_size", 16)
	dens_lbl.add_theme_color_override("font_color", AppConfig.TEXT_DARK)
	vb.add_child(dens_lbl)

	var dens_row: HBoxContainer = HBoxContainer.new()
	dens_row.add_theme_constant_override("separation", 8)
	vb.add_child(dens_row)
	_density_buttons.clear()
	for prof: Dictionary in GameFeelConfig.get_density_profiles():
		var pid: String = str(prof["id"])
		var db: Button = Button.new()
		db.text = str(prof["short_label"])
		db.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		db.custom_minimum_size = Vector2(0, 44)
		db.add_theme_font_size_override("font_size", 15)
		db.pressed.connect(func() -> void:
			save_manager.sand_density_profile = pid
			save_manager.save_data()
			_refresh_density_buttons()
			sfx.play("tap_ok")
		)
		dens_row.add_child(db)
		_density_buttons[pid] = db

	_density_info_lbl = Label.new()
	_density_info_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_density_info_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_density_info_lbl.add_theme_font_size_override("font_size", 13)
	_density_info_lbl.add_theme_color_override("font_color", AppConfig.TEXT_MUTED)
	vb.add_child(_density_info_lbl)

	var reset_btn: Button = Button.new()
	reset_btn.text = "Reiniciar progreso de niveles"
	reset_btn.custom_minimum_size = Vector2(0, 48)
	reset_btn.add_theme_font_size_override("font_size", 15)
	AppConfig.style_juicy_button(reset_btn, Color("#E7C6B6"), AppConfig.TEXT_DARK, 14, 3)
	reset_btn.pressed.connect(func() -> void:
		save_manager.reset_progress()
		_refresh_progress_ui()
		sfx.play("tap_blocked")
	)
	vb.add_child(reset_btn)

	var about_lbl: Label = Label.new()
	about_lbl.text = "Cozy Sand • Edición para Camila\n100% Offline • Sin anuncios ni compras"
	about_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	about_lbl.add_theme_font_size_override("font_size", 13)
	about_lbl.add_theme_color_override("font_color", AppConfig.TEXT_MUTED)
	vb.add_child(about_lbl)

	var close_btn: Button = Button.new()
	close_btn.text = "Listo"
	close_btn.custom_minimum_size = Vector2(0, 54)
	close_btn.add_theme_font_size_override("font_size", 20)
	if display_font != null:
		close_btn.add_theme_font_override("font", display_font)
	AppConfig.style_juicy_button(close_btn, SandColorPalette.get_sand_color(AppConfig.COLOR_MINT), Color("#FFFFFF"), 16, 5)
	close_btn.pressed.connect(close_all_modals)
	vb.add_child(close_btn)


func _sync_settings_controls() -> void:
	if _music_slider != null:
		_music_slider.set_value_no_signal(save_manager.music_volume)
	if _sfx_slider != null:
		_sfx_slider.set_value_no_signal(save_manager.sfx_volume)
	if _vib_toggle != null:
		_vib_toggle.set_pressed_no_signal(save_manager.vibration_enabled)
	_refresh_density_buttons()


func _refresh_density_buttons() -> void:
	var active_id: String = save_manager.sand_density_profile if save_manager != null else GameFeelConfig.DEFAULT_DENSITY_PROFILE
	for prof: Dictionary in GameFeelConfig.get_density_profiles():
		var pid: String = str(prof["id"])
		var b: Button = _density_buttons.get(pid, null)
		if b != null:
			var is_sel: bool = (pid == active_id)
			var bg: Color = AppConfig.OCEAN_TURQUOISE if is_sel else Color("#EADCC8")
			var fg: Color = Color("#FFFFFF") if is_sel else AppConfig.TEXT_DARK
			AppConfig.style_juicy_button(b, bg, fg, 12, 4 if is_sel else 2)
	if _density_info_lbl != null:
		var ap: Dictionary = GameFeelConfig.get_density_profile(active_id)
		_density_info_lbl.text = "%s • %s" % [str(ap["grid_label"]), str(ap["description"])]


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
	card.custom_minimum_size = Vector2(624, 0)
	card.add_theme_stylebox_override(
		"panel",
		AppConfig.make_panel_style(AppConfig.SURFACE_CARD, border_col, 28, 4, 20)
	)
	center.add_child(card)
	return card


class _TravelJournalBackdrop:
	extends Control

	var _sky_top: Color = Color("#46C6F4")
	var _sky_mid: Color = Color("#24B8CA")
	var _horizon: Color = Color("#DDF7F5")
	var _ground: Color = Color("#F5CE7E")
	var _ground_deep: Color = Color("#E4B35B")
	var _kind: String = "coastal_glints"
	var _p_col: Color = Color(1.0, 0.98, 0.84, 0.65)
	var _t: float = 0.0

	func apply_theme(th: Dictionary) -> void:
		_sky_top = th.get("backdrop_sky_top", _sky_top)
		_sky_mid = th.get("backdrop_sky_mid", _sky_mid)
		_horizon = th.get("backdrop_horizon", _horizon)
		_ground = th.get("backdrop_ground", _ground)
		_ground_deep = th.get("backdrop_ground_deep", _ground_deep)
		_kind = str(th.get("ambient_particle_kind", "coastal_glints"))
		_p_col = th.get("ambient_particle_color", _p_col)
		queue_redraw()

	func step_ambient(delta: float) -> void:
		_t += delta
		if int(_t * 20.0) != int((_t - delta) * 20.0):
			queue_redraw()

	func _draw() -> void:
		var r: Rect2 = Rect2(Vector2.ZERO, size)
		var strips: int = 30
		for i: int in range(strips):
			var t0: float = float(i) / float(strips)
			var y0: float = t0 * r.size.y
			var h: float = (r.size.y / float(strips)) + 1.5
			var col: Color
			if t0 < 0.36:
				col = _sky_top.lerp(_sky_mid, t0 / 0.36)
			elif t0 < 0.48:
				col = _sky_mid.lerp(_horizon, (t0 - 0.36) / 0.12)
			elif t0 < 0.62:
				col = _horizon.lerp(_ground, (t0 - 0.48) / 0.14)
			else:
				col = _ground.lerp(_ground_deep, (t0 - 0.62) / 0.38)
			draw_rect(Rect2(0.0, y0, r.size.x, h), col)

		if _kind == "fireflies":
			draw_circle(Vector2(r.size.x * 0.84, 88.0), 66.0, Color(1.0, 0.96, 0.72, 0.18))
			draw_circle(Vector2(r.size.x * 0.84, 88.0), 34.0, Color(1.0, 0.96, 0.78, 0.38))
			for k: int in range(14):
				var fx: float = fmod(float(k) * 0.19 + 0.06, 0.92) * r.size.x + sin(_t * 0.9 + float(k)) * 18.0
				var fy: float = (0.07 + float(k % 7) * 0.13) * r.size.y + cos(_t * 1.2 + float(k)) * 12.0
				var a: float = 0.35 + 0.55 * (0.5 + 0.5 * sin(_t * 2.2 + float(k) * 1.7))
				draw_circle(Vector2(fx, fy), 11.0, Color(_p_col.r, _p_col.g, _p_col.b, a * 0.28))
				draw_circle(Vector2(fx, fy), 4.0, Color(_p_col.r, _p_col.g, _p_col.b, a))
		else:
			var drift: float = sin(_t * 0.35) * 14.0
			draw_circle(Vector2(r.size.x * 0.86, 86.0), 76.0, Color(1.0, 0.96, 0.72, 0.32))
			draw_circle(Vector2(r.size.x * 0.86, 86.0), 46.0, Color(1.0, 0.95, 0.65, 0.50))
			var cloud: Color = Color(1.0, 1.0, 1.0, 0.38)
			draw_circle(Vector2(110.0 + drift, 92.0), 44.0, cloud)
			draw_circle(Vector2(165.0 + drift, 84.0), 54.0, cloud)
			draw_circle(Vector2(215.0 + drift, 96.0), 36.0, cloud)
