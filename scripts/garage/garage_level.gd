class_name GarageLevel
extends Control

## Cozy Sand — Dedicated Playable Scene Controller for "El Garaje de Camila" (M9 Phases B/C/G/K/L).
## 100% isolated from Arcade GameLevel & SandSimulation (zero sand particles or Arcade nodes loaded!).
## Enforces strict CanvasLayer layering:
##   Layer 0:  Biome full-bleed backdrop + GarageBoardView + GarageTutorial
##   Layer 10: GarageHUD
##   Layer 20: Settings Modal (blocks board input when open)
##   Layer 40: GarageVictoryModal (Victory / Chapter Unlock / G100 Finale / 200-Level Grand Recognition)

const MAIN_MENU_SCENE: String = "res://scenes/main/main.tscn"
static var pending_level_number: int = 1
static var open_garage_select_on_menu_ready: bool = false

var save_manager: SaveManager = null
var sfx: SoundFX = null
var session: GarageSession = null
var hint_system: GarageHintSystem = null

var _bg_rect: ColorRect = null
var _vista_rect: TextureRect = null
var _board_view: GarageBoardView = null
var _tutorial: GarageTutorial = null
var _hud: GarageHUD = null
var _victory_modal: GarageVictoryModal = null

var _hud_layer: CanvasLayer = null
var _modal_layer: CanvasLayer = null
var _ceremony_layer: CanvasLayer = null

# In-game Settings Modal
var _settings_shell: Dictionary = {}
var _music_slider: HSlider = null
var _sfx_slider: HSlider = null
var _vib_toggle: CheckButton = null
var _style_buttons: Dictionary = {}

var _pending_victory_result: Dictionary = {}


func _ready() -> void:
	theme = AppConfig.build_cozy_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	save_manager = SaveManager.new()
	save_manager.load_data()
	save_manager.last_played_mode = "garage"

	sfx = SoundFX.new()
	sfx.attach_to(self)
	sfx.apply_settings(save_manager)

	session = GarageSession.new()
	hint_system = GarageHintSystem.new()

	_build_scene_layers()
	var start_num: int = clampi(pending_level_number, 1, GarageLevelCatalog.LEVEL_COUNT)
	load_garage_level(start_num, true)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_persist_in_progress_if_playing()


func _process(_delta: float) -> void:
	if hint_system != null and hint_system.stage == GarageHintSystem.Stage.SEARCHING:
		if hint_system.step_async(session, 3500):
			_refresh_ui()
			if _board_view != null:
				_board_view.queue_redraw()


func load_garage_level(level_number: int, allow_resume: bool = true) -> bool:
	var lvl: GarageLevelData = GarageLevelCatalog.get_level(level_number)
	if lvl == null:
		return false

	hint_system.reset_and_cancel()
	_pending_victory_result.clear()
	if _victory_modal != null:
		_victory_modal.hide_modal()
	_close_settings_modal(true)

	# Restore saved in-progress state cleanly if player closed app mid-puzzle on this exact level!
	var resumed: bool = false
	if allow_resume and save_manager != null:
		var snap: Dictionary = save_manager.get_garage_in_progress()
		if not snap.is_empty() and str(snap.get("level_id", "")) == lvl.id:
			resumed = session.restore_live_state(lvl, snap)
	if not resumed:
		session.start_level(lvl)

	if save_manager != null:
		var gd: Dictionary = save_manager.get_garage_data()
		gd["last_level"] = lvl.number
		save_manager.last_played_mode = "garage"
		save_manager.save_data()

	# Apply destination biome backdrop & ambient soundscape
	var th: Dictionary = DestinationTheme.get_theme(lvl.destination_id)
	var bkey: String = PixelBiomeAtlas.normalize_biome_key(str(th.get("prop_style", "beach")))
	PixelBiomeAtlas.evict_unused_biomes(bkey)

	if _bg_rect != null:
		_bg_rect.color = (th.get("backdrop_ground", Color("#263442")) as Color).darkened(0.14)
	if _vista_rect != null:
		_vista_rect.texture = PixelBiomeAtlas.get_upper_pixel_vista(bkey)

	var eq_car: String = save_manager.get_garage_equipped_car() if save_manager != null else "gcar_classic"
	var v_style: String = save_manager.visual_style if save_manager != null else "pixel_art_prototype"
	_board_view.setup(session, hint_system, sfx, v_style, eq_car)
	_board_view.input_blocked = false

	var show_intro: bool = save_manager != null and (not bool(save_manager.get_garage_data().get("tutorial_seen", false)))
	_tutorial.show_for_level(lvl, show_intro)

	if sfx != null:
		sfx.set_destination_ambient(bkey)
		sfx.set_audio_state(SoundFX.AudioState.PLAYING)

	_refresh_ui()
	return true


func _build_scene_layers() -> void:
	# Layer 0: Full-bleed themed biome backdrop
	_bg_rect = ColorRect.new()
	_bg_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bg_rect.color = Color("#24384A")
	add_child(_bg_rect)

	_vista_rect = TextureRect.new()
	_vista_rect.anchor_left = 0.0
	_vista_rect.anchor_top = 0.0
	_vista_rect.anchor_right = 1.0
	_vista_rect.anchor_bottom = 0.44
	_vista_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_vista_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_vista_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_vista_rect.modulate = Color(1.0, 1.0, 1.0, 0.52)
	add_child(_vista_rect)

	# Central responsive board host (strictly between top HUD & bottom action bar)
	var board_margin: MarginContainer = MarginContainer.new()
	board_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	board_margin.add_theme_constant_override("margin_top", 156)
	board_margin.add_theme_constant_override("margin_bottom", 104)
	board_margin.add_theme_constant_override("margin_left", 6)
	board_margin.add_theme_constant_override("margin_right", 6)
	add_child(board_margin)

	_board_view = GarageBoardView.new()
	_board_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_board_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_board_view.move_committed.connect(_on_board_move_committed)
	_board_view.exit_animation_finished.connect(_on_exit_animation_finished)
	board_margin.add_child(_board_view)

	# Non-blocking tutorial tip banner pinned just above bottom action bar
	_tutorial = GarageTutorial.new()
	_tutorial.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_tutorial.offset_left = 14
	_tutorial.offset_right = -14
	_tutorial.offset_bottom = -96
	_tutorial.offset_top = -184
	_tutorial.dismissed.connect(func() -> void:
		if save_manager != null and session != null and session.level != null and session.level.number == 1:
			save_manager.get_garage_data()["tutorial_seen"] = true
			save_manager.save_data()
	)
	add_child(_tutorial)

	# Layer 10: HUD
	_hud_layer = CanvasLayer.new()
	_hud_layer.layer = 10
	add_child(_hud_layer)

	_hud = GarageHUD.new()
	_hud.back_pressed.connect(_on_back_pressed)
	_hud.settings_pressed.connect(_open_settings_modal)
	_hud.undo_pressed.connect(_on_undo_pressed)
	_hud.redo_pressed.connect(_on_redo_pressed)
	_hud.hint_pressed.connect(_on_hint_pressed)
	_hud.hint_confirm_pressed.connect(_on_hint_confirm_pressed)
	_hud.restart_pressed.connect(_on_restart_pressed)
	_hud_layer.add_child(_hud)
	_hud.apply_safe_areas()

	# Layer 20: Settings Modal
	_modal_layer = CanvasLayer.new()
	_modal_layer.layer = 20
	add_child(_modal_layer)
	_build_settings_modal()

	# Layer 40: Ceremony & Victory Modal
	_ceremony_layer = CanvasLayer.new()
	_ceremony_layer.layer = 40
	add_child(_ceremony_layer)

	_victory_modal = GarageVictoryModal.new()
	_victory_modal.next_level_pressed.connect(func() -> void:
		if session != null and session.level != null and session.level.number < GarageLevelCatalog.LEVEL_COUNT:
			load_garage_level(session.level.number + 1, false)
	)
	_victory_modal.retry_pressed.connect(func() -> void:
		if session != null and session.level != null:
			load_garage_level(session.level.number, false)
	)
	_victory_modal.map_pressed.connect(_on_back_pressed)
	_ceremony_layer.add_child(_victory_modal)


func _build_settings_modal() -> void:
	var m_root: Control = Control.new()
	m_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	m_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m_root.theme = theme
	_modal_layer.add_child(m_root)
	_settings_shell = CozyCraftWidgets.create_modal_shell(m_root, "Ajustes del Garaje", Color("#F5A623"), func() -> void: _close_settings_modal(false), sfx, 480.0)
	var bd: Control = _settings_shell["backdrop"] as Control
	bd.visible = false

	var body: VBoxContainer = _settings_shell["body"] as VBoxContainer
	var ui: Font = AppConfig.get_ui_font()

	var m_lbl: Label = Label.new()
	m_lbl.text = "Música ambiental"
	m_lbl.add_theme_font_override("font", ui)
	m_lbl.add_theme_font_size_override("font_size", 16)
	m_lbl.add_theme_color_override("font_color", Color("#3D2314"))
	body.add_child(m_lbl)

	_music_slider = HSlider.new()
	_music_slider.min_value = 0.0
	_music_slider.max_value = 1.0
	_music_slider.step = 0.05
	_music_slider.value = save_manager.music_volume
	_music_slider.value_changed.connect(func(v: float) -> void:
		save_manager.music_volume = v
		sfx.apply_settings(save_manager)
		save_manager.save_data()
	)
	body.add_child(_music_slider)

	var s_lbl: Label = Label.new()
	s_lbl.text = "Efectos sonoros"
	s_lbl.add_theme_font_override("font", ui)
	s_lbl.add_theme_font_size_override("font_size", 16)
	s_lbl.add_theme_color_override("font_color", Color("#3D2314"))
	body.add_child(s_lbl)

	_sfx_slider = HSlider.new()
	_sfx_slider.min_value = 0.0
	_sfx_slider.max_value = 1.0
	_sfx_slider.step = 0.05
	_sfx_slider.value = save_manager.sfx_volume
	_sfx_slider.value_changed.connect(func(v: float) -> void:
		save_manager.sfx_volume = v
		sfx.apply_settings(save_manager)
		save_manager.save_data()
	)
	body.add_child(_sfx_slider)

	_vib_toggle = CheckButton.new()
	_vib_toggle.text = "Vibración táctil"
	_vib_toggle.button_pressed = save_manager.vibration_enabled
	_vib_toggle.toggled.connect(func(on: bool) -> void:
		save_manager.vibration_enabled = on
		sfx.apply_settings(save_manager)
		save_manager.save_data()
	)
	body.add_child(_vib_toggle)

	var st_lbl: Label = Label.new()
	st_lbl.text = "Estilo visual"
	st_lbl.add_theme_font_override("font", ui)
	st_lbl.add_theme_font_size_override("font_size", 16)
	st_lbl.add_theme_color_override("font_color", Color("#3D2314"))
	body.add_child(st_lbl)

	var st_row: HBoxContainer = HBoxContainer.new()
	st_row.add_theme_constant_override("separation", 10)
	body.add_child(st_row)

	for pair: Array in [["pixel_art_prototype", "Pixel Art"], ["3d_miniature", "Miniatura 3D"]]:
		var key: String = str(pair[0])
		var b: Button = CozyCraftWidgets.make_candy_button(str(pair[1]), Color("#4D8FE8"), 140, 46, 15)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void:
			save_manager.visual_style = key
			ProgressionObserver.record_visual_style_used(save_manager, key)
			save_manager.save_data()
			_board_view.set_visual_style(key)
			_refresh_style_buttons()
		)
		st_row.add_child(b)
		_style_buttons[key] = b
	_refresh_style_buttons()

	var close_btn: Button = CozyCraftWidgets.make_candy_button("Continuar jugando", Color("#28BA68"), 220, 50, 17)
	close_btn.pressed.connect(func() -> void: _close_settings_modal(false))
	body.add_child(close_btn)


func _refresh_style_buttons() -> void:
	for k: String in _style_buttons.keys():
		var b: Button = _style_buttons[k] as Button
		b.modulate = Color("#FFFFFF") if save_manager.visual_style == k else Color(0.72, 0.72, 0.76)


func _open_settings_modal() -> void:
	if _board_view != null:
		_board_view.input_blocked = true
	if sfx != null:
		sfx.set_audio_state(SoundFX.AudioState.PAUSED)
		sfx.play("tap_ok", 0.03)
	_refresh_style_buttons()
	CozyUIAnimator.pop_in_modal(_settings_shell["backdrop"], _settings_shell["card"])


func _close_settings_modal(instant: bool) -> void:
	if _settings_shell.has("backdrop") and _settings_shell["backdrop"] != null:
		(_settings_shell["backdrop"] as Control).visible = false
	if _board_view != null and (_victory_modal == null or not _victory_modal.visible):
		_board_view.input_blocked = false
	if not instant and sfx != null and session != null and not session.is_won:
		sfx.set_audio_state(SoundFX.AudioState.PLAYING)


func _on_board_move_committed(res: Dictionary) -> void:
	hint_system.on_board_changed(session.get_state_key())
	if bool(res.get("won", false)):
		_handle_victory()
	else:
		_persist_in_progress_if_playing()
	_refresh_ui()


func _handle_victory() -> void:
	_tutorial.visible = false
	_board_view.input_blocked = true
	if sfx != null:
		sfx.set_audio_state(SoundFX.AudioState.VICTORY)
	_pending_victory_result = GarageProgression.record_victory(save_manager, session)
	_board_view.trigger_victory_exit_animation()


func _on_exit_animation_finished() -> void:
	if sfx != null:
		sfx.play("garage_medal", 0.02)
	var eq_car: String = save_manager.get_garage_equipped_car() if save_manager != null else "gcar_classic"
	_victory_modal.show_victory(session.level, _pending_victory_result, eq_car)


func _on_undo_pressed() -> void:
	var res: Dictionary = session.undo()
	if bool(res.get("ok", false)):
		hint_system.on_board_changed(session.get_state_key())
		var mv: GarageMove = res["move"] as GarageMove
		_board_view.sync_from_session_animated(mv.vehicle_id)
		if sfx != null:
			sfx.play("garage_snap", 0.05)
		_persist_in_progress_if_playing()
		_refresh_ui()


func _on_redo_pressed() -> void:
	var res: Dictionary = session.redo()
	if bool(res.get("ok", false)):
		hint_system.on_board_changed(session.get_state_key())
		var mv: GarageMove = res["move"] as GarageMove
		_board_view.sync_from_session_animated(mv.vehicle_id)
		if sfx != null:
			sfx.play("garage_snap", 0.05)
		_persist_in_progress_if_playing()
		_refresh_ui()


func _on_hint_pressed() -> void:
	if session == null or session.is_won:
		return
	if sfx != null:
		sfx.play("tap_ok", 0.04)
	hint_system.request_hint(session, false)
	_refresh_ui()
	_board_view.queue_redraw()


func _on_hint_confirm_pressed() -> void:
	var res: Dictionary = hint_system.confirm_execute_hint(session)
	if bool(res.get("ok", false)):
		var mv: GarageMove = res["move"] as GarageMove
		_board_view.sync_from_session_animated(mv.vehicle_id)
		if bool(res.get("won", false)):
			_handle_victory()
		else:
			if sfx != null:
				sfx.play("garage_snap", 0.03)
			_persist_in_progress_if_playing()
		_refresh_ui()
		_board_view.queue_redraw()


func _on_restart_pressed() -> void:
	hint_system.reset_and_cancel()
	session.restart()
	if save_manager != null:
		save_manager.clear_garage_in_progress(true)
	_board_view.sync_from_session_animated("")
	if sfx != null:
		sfx.play("tap_ok", 0.04)
	_refresh_ui()


func _on_back_pressed() -> void:
	_persist_in_progress_if_playing()
	hint_system.reset_and_cancel()
	if sfx != null:
		sfx.set_audio_state(SoundFX.AudioState.TRANSITION)
	open_garage_select_on_menu_ready = true
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)


func _persist_in_progress_if_playing() -> void:
	if save_manager == null or session == null or session.level == null:
		return
	if session.is_won:
		save_manager.clear_garage_in_progress(true)
	elif session.move_count > 0:
		save_manager.save_garage_in_progress(session.export_live_state(), true)


func _refresh_ui() -> void:
	if _hud != null:
		_hud.update_state(session, save_manager, hint_system.get_hint_view_state())
