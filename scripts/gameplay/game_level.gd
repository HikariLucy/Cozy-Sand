class_name GameLevel
extends Control

## Cozy Sand Summer — Playable Vertical Slice Gameplay Scene (M2).
## Organizes the 720x1280 portrait screen without scroll:
## - Top ~35%: Level header, progress bar, sculpted wood/sand frame with GPU Dual-R8 granular artwork.
## - Middle ~15% + Bottom ~50%: Unified 3D tropical beachfront SubViewport featuring the boardwalk road,
##   5-slot collection station, irregular 8-orientation parking lot, 3D toy vehicles with rising sand mounds,
##   and smooth cascading sand streams arcing from the artwork directly into collecting vehicles.
## - Includes Camila Victory & Defeat overlays, Settings modal, procedural SFX, and offline SaveManager.

const MAIN_MENU_SCENE: String = "res://scenes/main/main.tscn"
const CAMILA_VICTORY_PATH: String = "res://assets/textures/camila/camila_victory.jpg"
const CAMILA_DEFEAT_PATH: String = "res://assets/textures/camila/camila_defeat.jpg"

static var selected_level_number: int = 1
static var pilot_level_data: Dictionary = {}
static var pilot_return_to_selector: bool = false

var session: PuzzleSession = null
var renderer: SandRenderer = null
var save_manager: SaveManager = null
var sfx: SoundFX = null

var _current_level_num: int = 1
var _current_level_data: Dictionary = {}
var _is_pilot_mode: bool = false
var _initial_souvenir_texture: ImageTexture = null

# Layout & HUD nodes
var _backdrop: _DestinationBackdrop = null
var _margin: MarginContainer = null
var _level_title_lbl: Label = null
var _progress_bar: ProgressBar = null
var _progress_pct_lbl: Label = null
var _station_badge_lbl: Label = null
var _station_pips: Array[Panel] = []
var _sand_rect: TextureRect = null
var _sand_frame_panel: PanelContainer = null
var _playfield_frame: PanelContainer = null
var _current_theme: Dictionary = {}
var _hint_btn: Button = null
var _speed_btn: Button = null
var _combo_banner_panel: PanelContainer = null
var _combo_banner_lbl: Label = null
var _combo_banner_timer: float = 0.0
var _status_hint_lbl: Label = null
var _status_hint_timer: float = 0.0
var _pending_start_hint: bool = false

# Unified 3D Tropical/Forest Scene nodes
var _viewport_container: SubViewportContainer = null
var _subviewport: SubViewport = null
var _pixel_view: PixelPlayfieldView = null
var _world_root: Node3D = null
var _env_node: WorldEnvironment = null
var _sun_light: DirectionalLight3D = null
var _fill_light: DirectionalLight3D = null
var _env_root: Node3D = null
var _vehicles_root: Node3D = null
var _camera: Camera3D = null
var _vehicle_nodes: Dictionary = {} # vehicle_id -> StylizedVehicle3D
var _bay_rim_meshes: Array[MeshInstance3D] = []
var _ambient_orbs: Array[Dictionary] = []
var _ambient_time: float = 0.0
var _bay_labels: Array[PanelContainer] = []
var _bay_fill_bars: Array[ProgressBar] = []
var _bay_title_lbls: Array[Label] = []
var _bay_overlay_root: Control = null
var _bay_strip_cards: Array[PanelContainer] = []
var _bay_strip_dots: Array[Panel] = []
var _bay_strip_bars: Array[ProgressBar] = []
var _bay_strip_lbls: Array[Label] = []

# Structural CanvasLayer hierarchy (guarantees ZERO world/vehicle/particle bleed over modals!)
# Layer 0 (self): Unified Destination Backdrop, Sand Frame, Playfield (Pixel/3D), HUD
# Layer 10: Board FX (_stream_overlay: sand streams, dust, dash trails — strictly below modals)
# Layer 20: Modal Windows (Pause, Settings, Victory, Defeat — dimmed backdrop blocks all board input)
# Layer 30: Full-Screen Navigation (Travel Map, Travel Diary)
# Layer 40: Ceremonies (Full-size Postcard Reveal Modal)
var _fx_layer: CanvasLayer = null
var _fx_root: Control = null
var _modal_layer: CanvasLayer = null
var _modal_root: Control = null
var _nav_layer: CanvasLayer = null
var _nav_root: Control = null
var _ceremony_layer: CanvasLayer = null
var _ceremony_root: Control = null

# Decorative cascading sand streams & sparkles
var _stream_overlay: _SandStreamCanvas = null

# Modals / Overlays (Cozy Sand Craft sculpted dialogs)
var _victory_overlay: Control = null
var _victory_card: Control = null
var _victory_stars: Array[TextureRect] = []
var _victory_souvenir_rect: TextureRect = null
var _victory_subtitle_lbl: Label = null
var _victory_reward_banner: PanelContainer = null
var _victory_reward_lbl: Label = null
var _victory_next_btn: Button = null
var _victory_map_btn: Button = null

var _defeat_overlay: Control = null
var _defeat_card: Control = null
var _defeat_msg_lbl: Label = null
var _pause_overlay: Control = null
var _pause_card: Control = null
var _pause_subtitle_lbl: Label = null
var _settings_overlay: Control = null
var _settings_card: Control = null
var _music_slider: HSlider = null
var _sfx_slider: HSlider = null
var _vib_toggle: CheckButton = null
var _density_buttons: Dictionary = {}
var _density_info_lbl: Label = null
var _style_buttons: Dictionary = {}
var _travel_map_overlay: TravelMapOverlay = null
var _travel_diary_view: TravelDiaryView = null
var _wardrobe_overlay: WardrobeOverlay = null
var _postcard_reveal_modal: PostcardRevealModal = null
var _campaign_finale_modal: CampaignFinaleModal = null
var _dash_trail_accum: float = 0.0
var _just_won_level_num: int = -1
var _last_extracted_frame_count: int = 0

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _sim_time_ms: float = 0.0
var _render_sync_ms: float = 0.0
var _end_overlay_shown: bool = false
var _pending_victory_overlay: bool = false
var _3d_scene_dirty: bool = true
var _hud_last_pct: int = -1
var _hud_last_reserved: int = -1
var _hud_last_active_cols: int = -1
var _hud_bay_cache: Array[String] = ["", "", "", "", ""]
var _progression_observer: ProgressionObserver = ProgressionObserver.new()
var _frame_deco_overlay: _SandFrameDecoOverlay = null
var _reward_toast_panel: PanelContainer = null
var _reward_toast_lbl: Label = null
var _last_reward_bundle: Dictionary = {}


func _ready() -> void:
	theme = AppConfig.build_cozy_theme()
	_rng.seed = 2026077

	save_manager = SaveManager.new()
	save_manager.load_data()

	sfx = SoundFX.new()
	sfx.attach_to(self)
	sfx.apply_settings(save_manager)

	renderer = SandRenderer.new(SandRenderer.RenderMode.GPU_DUAL_R8)
	renderer.show_outlet_gate = false

	_build_ui()
	AppConfig.apply_safe_area_margins(_margin, 8)

	if not pilot_level_data.is_empty():
		load_pilot_level(pilot_level_data)
	else:
		load_level(selected_level_number)


func _exit_tree() -> void:
	if _progression_observer != null and session != null and session.state == PuzzleSession.SessionState.PLAYING:
		_progression_observer.on_attempt_abandoned("exited")
	if sfx != null:
		sfx.set_audio_state(SoundFX.AudioState.TRANSITION)


func load_pilot_level(level_data: Dictionary) -> void:
	## Loads an isolated M10.5 experimental pilot level (ZERO mutation of campaign saves/XP/achievements!).
	_is_pilot_mode = true
	pilot_level_data = level_data.duplicate(true)
	_current_level_num = int(level_data.get("level_number", 1))
	_current_level_data = level_data.duplicate(true)
	var theme_lvl: int = int(level_data.get("theme_level_number", 1))
	_current_theme = DestinationTheme.get_theme_for_level(theme_lvl)
	_setup_session_from_current_data()


func load_level(level_number: int) -> void:
	_is_pilot_mode = false
	pilot_level_data = {}
	_current_level_num = clampi(level_number, 1, LevelCatalog.LEVEL_COUNT)
	selected_level_number = _current_level_num
	_current_level_data = LevelCatalog.build_level(_current_level_num)
	_current_theme = DestinationTheme.get_theme_for_level(_current_level_num)
	_setup_session_from_current_data()


func _setup_session_from_current_data() -> void:
	if sfx != null:
		sfx.stop_all_sfx()
		sfx.set_audio_state(SoundFX.AudioState.PLAYING)
		sfx.set_destination_ambient(str(_current_theme.get("prop_style", "beach")))
	_combo_banner_timer = 0.0
	if _combo_banner_panel != null:
		_combo_banner_panel.visible = false
	_status_hint_timer = 0.0
	if _status_hint_lbl != null:
		_status_hint_lbl.visible = false

	session = PuzzleSession.new()
	var active_density: String = save_manager.sand_density_profile if save_manager != null else GameFeelConfig.DEFAULT_DENSITY_PROFILE
	session.setup_level(_current_level_data, active_density)
	_progression_observer.persist_metrics_log = _is_pilot_mode
	var metrics_cfg: Dictionary = {
		"level_id": str(_current_level_data.get("level_id", "lvl_%d" % _current_level_num)),
		"family": str(_current_level_data.get("pilot_family", "campaign")),
		"variant": str(_current_level_data.get("pilot_variant", "campaign")),
		"rules_version": session.rules_version,
		"station_strategy": session.station_strategy,
		"dash_profile": session.dash_profile,
		"density_profile": session.sand_density_profile,
		"sandbox_mode": _is_pilot_mode,
	}
	_progression_observer.on_level_loaded(_current_level_num, session.sand_density_scale, save_manager, metrics_cfg)
	_last_reward_bundle.clear()
	_end_overlay_shown = false
	_pending_victory_overlay = false

	# Capture crisp CPU souvenir snapshot of the initial intact artwork for the Victory memory card!
	_initial_souvenir_texture = _render_souvenir_texture(session.sim)

	if _level_title_lbl != null:
		if _is_pilot_mode:
			var ptag: String = str(_current_level_data.get("pilot_blind_label", str(_current_level_data.get("pilot_code", "M10"))))
			_level_title_lbl.text = "%s • %s" % [ptag, session.level_name]
		else:
			_level_title_lbl.text = "Nivel %d • %s" % [_current_level_num, session.level_name]
	if _speed_btn != null:
		_speed_btn.visible = session.is_dynamic_station()
		_speed_btn.button_pressed = false
		_sync_speed_button_style()

	_apply_destination_theme_to_ui()
	_hide_all_modals()
	_3d_scene_dirty = true
	_hud_last_pct = -1
	_hud_last_reserved = -1
	_hud_last_active_cols = -1
	_hud_bay_cache = ["", "", "", "", ""]
	if not _is_pixel_mode():
		_rebuild_3d_environment()
		_rebuild_3d_vehicles()
		_frame_camera_to_level()
		_3d_scene_dirty = false
	_apply_visual_style_mode()
	renderer.apply_to_texture_rect(_sand_rect, session.sim, true)
	if _stream_overlay != null:
		_stream_overlay.clear_particles()
	_update_hud_and_bays()
	_just_won_level_num = -1
	if _pending_start_hint:
		_pending_start_hint = false
		_on_hint_pressed()


func _is_pixel_mode() -> bool:
	return save_manager != null and save_manager.visual_style == "pixel_art_prototype"


func _apply_visual_style_mode() -> void:
	var px: bool = _is_pixel_mode()
	if not px and _3d_scene_dirty and session != null:
		_rebuild_3d_environment()
		_rebuild_3d_vehicles()
		_frame_camera_to_level()
		_3d_scene_dirty = false
	if _viewport_container != null:
		_viewport_container.visible = not px
	if _subviewport != null:
		_subviewport.render_target_update_mode = SubViewport.UPDATE_DISABLED if px else SubViewport.UPDATE_ALWAYS
	if _pixel_view != null:
		_pixel_view.visible = px
		if px and session != null:
			_pixel_view.set_vehicle_skin(CosmeticInventory.get_equipped_id(save_manager, CosmeticCatalog.CAT_VEHICLE))
			_pixel_view.bind_session(session, _current_theme)
	if _backdrop != null:
		_backdrop.set_pixel_art_mode(px, str(_current_theme.get("prop_style", "beach")))
	if not _current_theme.is_empty():
		var bk: String = PixelBiomeAtlas.normalize_biome_key(str(_current_theme.get("prop_style", "beach")))
		var bp: Dictionary = PixelBiomeAtlas.get_biome_frame_palette(bk)
		var eq_frame_id: String = CosmeticInventory.get_equipped_id(save_manager, CosmeticCatalog.CAT_FRAME)
		var eq_frame: Dictionary = CosmeticCatalog.get_item(eq_frame_id)
		var custom_frame: bool = (eq_frame_id != "frame_classic_wood" and not eq_frame.is_empty())
		if _sand_frame_panel != null:
			var fs: StyleBoxFlat = _sand_frame_panel.get_theme_stylebox("panel") as StyleBoxFlat
			if fs != null:
				if custom_frame:
					fs.bg_color = eq_frame["outer_color"]
					fs.border_color = eq_frame["border_color"]
				else:
					fs.bg_color = bp["sand_outer"] if px else _current_theme["frame_outer"]
					fs.border_color = bp["sand_border"] if px else _current_theme["frame_border"]
		if _frame_deco_overlay != null:
			_frame_deco_overlay.set_frame_style(eq_frame_id)
		if _playfield_frame != null:
			var ps: StyleBoxFlat = _playfield_frame.get_theme_stylebox("panel") as StyleBoxFlat
			if ps != null:
				ps.bg_color = bp["playfield_outer"] if px else _current_theme["world_bg_color"]
				ps.border_color = bp["playfield_border"] if px else _current_theme["playfield_border"]


func set_visual_style(style_id: String) -> void:
	if save_manager == null:
		return
	var norm: String = "pixel_art_prototype" if style_id == "pixel_art_prototype" else "3d_miniature"
	save_manager.visual_style = norm
	ProgressionObserver.record_visual_style_used(save_manager, norm)
	_apply_visual_style_mode()
	_refresh_style_buttons()


func open_travel_map() -> void:
	if _travel_map_overlay == null:
		return
	_hide_all_modals()
	if session != null and session.state == PuzzleSession.SessionState.PLAYING:
		session.paused = true
	if sfx != null:
		sfx.set_audio_state(SoundFX.AudioState.PAUSED)
	var walk_from: int = _just_won_level_num
	var walk_to: int = clampi(_just_won_level_num + 1, 1, LevelCatalog.LEVEL_COUNT) if _just_won_level_num >= 1 else -1
	_travel_map_overlay.open_map(walk_from, walk_to)


func get_postcard_reveal_modal() -> PostcardRevealModal:
	return _postcard_reveal_modal


func get_campaign_finale_modal() -> CampaignFinaleModal:
	return _campaign_finale_modal


func get_travel_map_overlay() -> TravelMapOverlay:
	return _travel_map_overlay


func get_session() -> PuzzleSession:
	return session


func get_camera() -> Camera3D:
	return _camera


func get_last_sim_ms() -> float:
	return _sim_time_ms


func get_last_render_sync_ms() -> float:
	return _render_sync_ms


func is_victory_visible() -> bool:
	return _victory_overlay != null and _victory_overlay.visible


func is_defeat_visible() -> bool:
	return _defeat_overlay != null and _defeat_overlay.visible


func is_any_modal_active() -> bool:
	## True whenever ANY modal, navigation view, or postcard ceremony is visible (blocks board input!).
	if _pause_overlay != null and _pause_overlay.visible:
		return true
	if _settings_overlay != null and _settings_overlay.visible:
		return true
	if _victory_overlay != null and _victory_overlay.visible:
		return true
	if _defeat_overlay != null and _defeat_overlay.visible:
		return true
	if _travel_map_overlay != null and _travel_map_overlay.visible:
		return true
	if _travel_diary_view != null and _travel_diary_view.visible:
		return true
	if _wardrobe_overlay != null and _wardrobe_overlay.visible:
		return true
	if _postcard_reveal_modal != null and _postcard_reveal_modal.visible:
		return true
	if _campaign_finale_modal != null and _campaign_finale_modal.visible:
		return true
	return false


func get_render_layer_hierarchy() -> Dictionary:
	## Structural audit helper verifying strict ascending CanvasLayer separation across all visual planes.
	return {
		"world_layer": 0,
		"fx_layer": _fx_layer.layer if _fx_layer != null else -1,
		"modal_layer": _modal_layer.layer if _modal_layer != null else -1,
		"nav_layer": _nav_layer.layer if _nav_layer != null else -1,
		"ceremony_layer": _ceremony_layer.layer if _ceremony_layer != null else -1,
		"pixel_max_z": _pixel_view.get_max_internal_z_index() if _pixel_view != null else 0,
	}


func _create_layer_root(layer_name: String, layer_num: int) -> Dictionary:
	var cl: CanvasLayer = CanvasLayer.new()
	cl.name = layer_name
	cl.layer = layer_num
	add_child(cl)
	var root: Control = Control.new()
	root.name = layer_name + "Root"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = theme
	cl.add_child(root)
	return {"layer": cl, "root": root}


func open_pause() -> void:
	if _pause_overlay == null:
		return
	if _settings_overlay != null:
		_settings_overlay.visible = false
	if session != null and session.state == PuzzleSession.SessionState.PLAYING:
		session.paused = true
	if sfx != null:
		sfx.set_audio_state(SoundFX.AudioState.PAUSED)
	if _pause_subtitle_lbl != null and session != null:
		_pause_subtitle_lbl.text = "Nivel %d • %s" % [_current_level_num, session.level_name]
	CozyUIAnimator.pop_in_modal(_pause_overlay, _pause_card)


func close_pause() -> void:
	if _pause_overlay != null and _pause_overlay.visible:
		CozyUIAnimator.pop_out_modal(_pause_overlay, _pause_card)
	if session != null and session.state == PuzzleSession.SessionState.PLAYING:
		session.paused = false
		if sfx != null and not session.is_finishing_victory:
			sfx.set_audio_state(SoundFX.AudioState.PLAYING)


func open_settings() -> void:
	if _settings_overlay == null:
		return
	if _pause_overlay != null:
		_pause_overlay.visible = false
	if session != null and session.state == PuzzleSession.SessionState.PLAYING:
		session.paused = true
	if sfx != null:
		sfx.set_audio_state(SoundFX.AudioState.PAUSED)
	_sync_settings_controls()
	CozyUIAnimator.pop_in_modal(_settings_overlay, _settings_card)


func close_settings() -> void:
	if _settings_overlay != null and _settings_overlay.visible:
		CozyUIAnimator.pop_out_modal(_settings_overlay, _settings_card)
	if session != null and session.state == PuzzleSession.SessionState.PLAYING:
		session.paused = false
		if sfx != null and not session.is_finishing_victory:
			sfx.set_audio_state(SoundFX.AudioState.PLAYING)


func _process(delta: float) -> void:
	if session == null:
		return

	var t0: int = Time.get_ticks_usec()
	session.update(delta, 3)
	_sim_time_ms = float(Time.get_ticks_usec() - t0) / 1000.0

	var tr0: int = Time.get_ticks_usec()
	renderer.apply_to_texture_rect(_sand_rect, session.sim, false)
	_render_sync_ms = float(Time.get_ticks_usec() - tr0) / 1000.0

	if _is_pixel_mode():
		if _pixel_view != null:
			_pixel_view.step_visuals(delta)
	else:
		_sync_3d_vehicles(delta)
		_animate_ambient_scene(delta)
	_emit_vehicle_dash_trails(delta)
	_spawn_sand_streams()
	_process_session_events()
	_progression_observer.on_step(delta, delta, session.paused, session, _last_extracted_frame_count, _sim_time_ms, delta * 1000.0)
	_update_hud_and_bays()

	if _combo_banner_timer > 0.0:
		_combo_banner_timer -= delta
		if _combo_banner_panel != null:
			if _combo_banner_timer <= 0.0:
				_combo_banner_panel.visible = false
			else:
				_combo_banner_panel.modulate.a = clampf(_combo_banner_timer * 2.4, 0.0, 1.0)
	if _status_hint_timer > 0.0:
		_status_hint_timer -= delta
		if _status_hint_lbl != null:
			if _status_hint_timer <= 0.0:
				_status_hint_lbl.visible = false
			else:
				_status_hint_lbl.modulate.a = clampf(_status_hint_timer * 2.2, 0.0, 1.0)

	if _stream_overlay != null:
		_stream_overlay.step_particles(delta)
	if _pending_victory_overlay and not _end_overlay_shown:
		if _stream_overlay == null or not _stream_overlay.has_active_sand_grains():
			_pending_victory_overlay = false
			_end_overlay_shown = true
			_show_victory_overlay()
	elif session.state == PuzzleSession.SessionState.DEFEAT and not _end_overlay_shown:
		_end_overlay_shown = true
		_show_defeat_overlay()
	if _backdrop != null:
		_backdrop.step_ambient(delta)


func _animate_ambient_scene(delta: float) -> void:
	_ambient_time += delta
	for orb_d: Dictionary in _ambient_orbs:
		var n: Node3D = orb_d["node"] as Node3D
		if n == null or not is_instance_valid(n):
			continue
		var base_p: Vector3 = orb_d["base"]
		var phase: float = float(orb_d["phase"])
		n.position = base_p + Vector3(
			sin(_ambient_time * 1.1 + phase) * 0.28,
			sin(_ambient_time * 1.9 + phase * 1.4) * 0.16,
			cos(_ambient_time * 0.9 + phase) * 0.22
		)


func _apply_destination_theme_to_ui() -> void:
	if _current_theme.is_empty():
		return
	if _backdrop != null:
		_backdrop.apply_theme(_current_theme)
	if _sand_frame_panel != null:
		var fs: StyleBoxFlat = _sand_frame_panel.get_theme_stylebox("panel") as StyleBoxFlat
		if fs != null:
			fs.bg_color = _current_theme["frame_outer"]
			fs.border_color = _current_theme["frame_border"]
	if _playfield_frame != null:
		var ps: StyleBoxFlat = _playfield_frame.get_theme_stylebox("panel") as StyleBoxFlat
		if ps != null:
			ps.bg_color = _current_theme["world_bg_color"]
			ps.border_color = _current_theme["playfield_border"]
	if _env_node != null and _env_node.environment != null:
		_env_node.environment.background_color = _current_theme["world_bg_color"]
		_env_node.environment.ambient_light_color = _current_theme["ambient_light_color"]
		_env_node.environment.ambient_light_energy = float(_current_theme["ambient_light_energy"])
	if _sun_light != null:
		_sun_light.light_color = _current_theme["sun_color"]
		_sun_light.light_energy = float(_current_theme["sun_energy"])
	if _fill_light != null:
		_fill_light.light_color = _current_theme["fill_color"]
		_fill_light.light_energy = float(_current_theme["fill_energy"])


func _build_ui() -> void:
	# Fullscreen destination-themed animated sky/horizon backdrop
	_backdrop = _DestinationBackdrop.new()
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_backdrop)

	_margin = MarginContainer.new()
	_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_margin)

	var main_vbox: VBoxContainer = VBoxContainer.new()
	main_vbox.add_theme_constant_override("separation", 5)
	_margin.add_child(main_vbox)

	# --- TOP BAR (One-hand comfortable 62px medallions, bold readable level HUD & progress bar) ---
	var top_bar: HBoxContainer = HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 6)
	main_vbox.add_child(top_bar)

	var pause_btn: Button = CozyCraftWidgets.create_round_icon_button("pause", Color("#1EA8D8"), 58, sfx)
	pause_btn.tooltip_text = "Pausa"
	pause_btn.pressed.connect(func() -> void:
		sfx.play("tap_ok")
		open_pause()
	)
	top_bar.add_child(pause_btn)

	# Center Carved Wood-and-Cream Level Plaque + Bold Expressive Sand Progress Bar
	var title_card: PanelContainer = PanelContainer.new()
	title_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var hud_sb: StyleBoxFlat = StyleBoxFlat.new()
	hud_sb.bg_color = Color("#FFF9ED")
	hud_sb.border_color = Color("#B56F31")
	hud_sb.border_width_left = 3
	hud_sb.border_width_right = 3
	hud_sb.border_width_top = 3
	hud_sb.border_width_bottom = 6
	hud_sb.set_corner_radius_all(22)
	hud_sb.shadow_color = Color(0.14, 0.08, 0.02, 0.24)
	hud_sb.shadow_size = 5
	hud_sb.shadow_offset = Vector2(0.0, 3.0)
	hud_sb.content_margin_left = 10
	hud_sb.content_margin_right = 10
	hud_sb.content_margin_top = 5
	hud_sb.content_margin_bottom = 6
	title_card.add_theme_stylebox_override("panel", hud_sb)
	top_bar.add_child(title_card)

	var title_vb: VBoxContainer = VBoxContainer.new()
	title_vb.add_theme_constant_override("separation", 4)
	title_card.add_child(title_vb)

	var title_row: HBoxContainer = HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 6)
	title_vb.add_child(title_row)

	_level_title_lbl = Label.new()
	_level_title_lbl.text = "Nivel 1 • Fresa de Verano"
	_level_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_level_title_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_level_title_lbl.add_theme_font_size_override("font_size", 20)
	var df_hud: Font = AppConfig.get_display_font()
	if df_hud != null:
		_level_title_lbl.add_theme_font_override("font", df_hud)
	_level_title_lbl.add_theme_color_override("font_color", AppConfig.TEXT_DARK)
	title_row.add_child(_level_title_lbl)

	_station_badge_lbl = Label.new()
	_station_badge_lbl.text = "0/5"
	_station_badge_lbl.add_theme_font_size_override("font_size", 16)
	if df_hud != null:
		_station_badge_lbl.add_theme_font_override("font", df_hud)
	_station_badge_lbl.add_theme_color_override("font_color", AppConfig.OCEAN_DEEP)
	title_row.add_child(_station_badge_lbl)

	var prog_row: HBoxContainer = HBoxContainer.new()
	prog_row.add_theme_constant_override("separation", 6)
	title_vb.add_child(prog_row)

	_progress_bar = CozyCraftWidgets.create_sand_progress_bar(SandColorPalette.get_ui_accent_color(AppConfig.COLOR_MINT), 18.0)
	_progress_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_progress_bar.value = 0.0
	prog_row.add_child(_progress_bar)

	_progress_pct_lbl = Label.new()
	_progress_pct_lbl.text = "0%"
	_progress_pct_lbl.custom_minimum_size = Vector2(48, 0)
	_progress_pct_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_progress_pct_lbl.add_theme_font_size_override("font_size", 16)
	if df_hud != null:
		_progress_pct_lbl.add_theme_font_override("font", df_hud)
	_progress_pct_lbl.add_theme_color_override("font_color", Color("#14784B"))
	prog_row.add_child(_progress_pct_lbl)

	_speed_btn = Button.new()
	_speed_btn.text = "×1.7"
	_speed_btn.toggle_mode = true
	_speed_btn.visible = false
	_speed_btn.tooltip_text = "Acelerar Paseo de las Mareas (×1.75)"
	_speed_btn.custom_minimum_size = Vector2(54, 24)
	_speed_btn.add_theme_font_size_override("font_size", 13)
	if df_hud != null:
		_speed_btn.add_theme_font_override("font", df_hud)
	_speed_btn.toggled.connect(_on_speed_toggled)
	prog_row.add_child(_speed_btn)

	_hint_btn = Button.new()
	_hint_btn.text = "Pista"
	_hint_btn.tooltip_text = "Sugerir un vehículo táctico (gratis)"
	_hint_btn.custom_minimum_size = Vector2(54, 24)
	_hint_btn.add_theme_font_size_override("font_size", 13)
	if df_hud != null:
		_hint_btn.add_theme_font_override("font", df_hud)
	CozyCraftWidgets.style_candy_button(_hint_btn, Color("#F6B72B"), Color("#4B2806"), 10, 3, sfx, true)
	_hint_btn.pressed.connect(_on_hint_pressed)
	prog_row.add_child(_hint_btn)

	var restart_btn: Button = CozyCraftWidgets.create_round_icon_button("restart", Color("#FF844B"), 58, sfx)
	restart_btn.tooltip_text = "Reiniciar Nivel"
	restart_btn.pressed.connect(_on_restart_pressed)
	top_bar.add_child(restart_btn)

	var settings_btn: Button = CozyCraftWidgets.create_round_icon_button("settings", Color("#FFAE2B"), 58, sfx)
	settings_btn.tooltip_text = "Ajustes"
	settings_btn.pressed.connect(func() -> void:
		sfx.play("tap_ok")
		open_settings()
	)
	top_bar.add_child(settings_btn)

	# --- TOP ~34% ZONE: GENEROUS SCULPTED WOODEN SAND ARTWORK FRAME WITH GOLDEN STUDS ---
	var sand_center: CenterContainer = CenterContainer.new()
	sand_center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main_vbox.add_child(sand_center)

	_sand_frame_panel = PanelContainer.new()
	CozyCraftWidgets.style_sand_frame_wood(_sand_frame_panel, Color("#BA7B3E"), Color("#7A461C"))
	sand_center.add_child(_sand_frame_panel)

	var frame_stack: Control = Control.new()
	frame_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frame_stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame_stack.custom_minimum_size = Vector2(406, 406)
	_sand_frame_panel.add_child(frame_stack)

	var inner_tray: PanelContainer = PanelContainer.new()
	inner_tray.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var inner_style: StyleBoxFlat = StyleBoxFlat.new()
	inner_style.bg_color = Color("#FFF9ED")
	inner_style.border_color = Color("#8D5627")
	inner_style.set_border_width_all(3)
	inner_style.set_corner_radius_all(12)
	inner_style.content_margin_left = 2
	inner_style.content_margin_right = 2
	inner_style.content_margin_top = 2
	inner_style.content_margin_bottom = 2
	inner_tray.add_theme_stylebox_override("panel", inner_style)
	frame_stack.add_child(inner_tray)

	_sand_rect = TextureRect.new()
	_sand_rect.custom_minimum_size = Vector2(396, 396)
	_sand_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sand_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_sand_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	inner_tray.add_child(_sand_rect)

	# Non-obstructive corner ornament overlay for the 12 M8 Sand Artwork Frames (0 px loss to sand!)
	_frame_deco_overlay = _SandFrameDecoOverlay.new()
	_frame_deco_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_frame_deco_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame_stack.add_child(_frame_deco_overlay)

	# --- ALWAYS-VISIBLE 5-BAY LIVE STATION STATUS STRIP (Colors, Fill Bars & Percentages!) ---
	var bay_strip: HBoxContainer = HBoxContainer.new()
	bay_strip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bay_strip.add_theme_constant_override("separation", 6)
	main_vbox.add_child(bay_strip)
	_station_pips.clear()
	_bay_strip_cards.clear()
	_bay_strip_dots.clear()
	_bay_strip_bars.clear()
	_bay_strip_lbls.clear()
	for bi: int in range(PuzzleSession.STATION_SLOT_COUNT):
		var bcard: PanelContainer = PanelContainer.new()
		bcard.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bcard.custom_minimum_size = Vector2(0, 48)
		bcard.add_theme_stylebox_override(
			"panel",
			AppConfig.make_panel_style(Color(1.0, 0.98, 0.93, 0.95), Color("#C49458"), 14, 2, 5)
		)
		bay_strip.add_child(bcard)
		_bay_strip_cards.append(bcard)

		var bvb: VBoxContainer = VBoxContainer.new()
		bvb.add_theme_constant_override("separation", 3)
		bcard.add_child(bvb)

		var bhb: HBoxContainer = HBoxContainer.new()
		bhb.alignment = BoxContainer.ALIGNMENT_CENTER
		bhb.add_theme_constant_override("separation", 5)
		bvb.add_child(bhb)

		var bdot: Panel = Panel.new()
		bdot.custom_minimum_size = Vector2(18, 18)
		bdot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bdot.add_theme_stylebox_override("panel", AppConfig.make_panel_style(Color("#E6D4B5"), Color("#A66830"), 9, 2, 0))
		bhb.add_child(bdot)
		_bay_strip_dots.append(bdot)
		_station_pips.append(bdot)

		var blbl: Label = Label.new()
		blbl.text = "B%d" % (bi + 1)
		blbl.add_theme_font_size_override("font_size", 15)
		if df_hud != null:
			blbl.add_theme_font_override("font", df_hud)
		blbl.add_theme_color_override("font_color", AppConfig.TEXT_MUTED)
		bhb.add_child(blbl)
		_bay_strip_lbls.append(blbl)

		var bbar: ProgressBar = ProgressBar.new()
		bbar.min_value = 0.0
		bbar.max_value = 100.0
		bbar.value = 0.0
		bbar.show_percentage = false
		bbar.custom_minimum_size = Vector2(0, 9)
		var bb_bg: StyleBoxFlat = StyleBoxFlat.new()
		bb_bg.bg_color = Color("#E7D6B8")
		bb_bg.set_corner_radius_all(5)
		var bb_fill: StyleBoxFlat = StyleBoxFlat.new()
		bb_fill.bg_color = Color("#1EC47C")
		bb_fill.set_corner_radius_all(5)
		bbar.add_theme_stylebox_override("background", bb_bg)
		bbar.add_theme_stylebox_override("fill", bb_fill)
		bvb.add_child(bbar)
		_bay_strip_bars.append(bbar)

	# --- MIDDLE 15% + BOTTOM 50% ZONE: UNIFIED 3D DESTINATION STATION + PARKING LOT ---
	_playfield_frame = PanelContainer.new()
	_playfield_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_playfield_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var pf_style: StyleBoxFlat = StyleBoxFlat.new()
	pf_style.bg_color = AppConfig.OCEAN_TURQUOISE
	pf_style.border_color = Color("#FFFFFF")
	pf_style.set_border_width_all(3)
	pf_style.border_width_bottom = 6
	pf_style.set_corner_radius_all(22)
	pf_style.shadow_color = Color(0.08, 0.25, 0.30, 0.24)
	pf_style.shadow_size = 7
	pf_style.shadow_offset = Vector2(0.0, 4.0)
	pf_style.content_margin_left = 4
	pf_style.content_margin_right = 4
	pf_style.content_margin_top = 4
	pf_style.content_margin_bottom = 4
	_playfield_frame.add_theme_stylebox_override("panel", pf_style)
	main_vbox.add_child(_playfield_frame)

	var playfield_stack: Control = Control.new()
	playfield_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	playfield_stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	playfield_stack.clip_contents = true
	_playfield_frame.add_child(playfield_stack)

	_viewport_container = SubViewportContainer.new()
	_viewport_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_viewport_container.stretch = true
	_viewport_container.gui_input.connect(_on_playfield_input)
	_viewport_container.resized.connect(_on_viewport_resized)
	playfield_stack.add_child(_viewport_container)

	_pixel_view = PixelPlayfieldView.new()
	_pixel_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pixel_view.visible = false
	_pixel_view.gui_input.connect(_on_playfield_input)
	playfield_stack.add_child(_pixel_view)

	_subviewport = SubViewport.new()
	_subviewport.own_world_3d = true
	_subviewport.handle_input_locally = false
	_subviewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_subviewport.msaa_3d = Viewport.MSAA_DISABLED
	_viewport_container.add_child(_subviewport)

	_setup_3d_world()

	# Floating compact bay fill indicators over the 5 station slots (non-blocking mouse!)
	_bay_overlay_root = Control.new()
	_bay_overlay_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bay_overlay_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	playfield_stack.add_child(_bay_overlay_root)
	_build_bay_hud_chips()

	# Build dedicated CanvasLayer hierarchy (strictly isolates board/vehicles/FX below all modals!)
	var fx_l: Dictionary = _create_layer_root("BoardFXLayer", 10)
	_fx_layer = fx_l["layer"]
	_fx_root = fx_l["root"]

	var mod_l: Dictionary = _create_layer_root("ModalLayer", 20)
	_modal_layer = mod_l["layer"]
	_modal_root = mod_l["root"]

	var nav_l: Dictionary = _create_layer_root("NavigationLayer", 30)
	_nav_layer = nav_l["layer"]
	_nav_root = nav_l["root"]

	var cer_l: Dictionary = _create_layer_root("CeremonyLayer", 40)
	_ceremony_layer = cer_l["layer"]
	_ceremony_root = cer_l["root"]

	# Decorative cascading sand stream & celebration particle overlay (Layer 10: strictly below modals!)
	_stream_overlay = _SandStreamCanvas.new()
	_stream_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stream_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx_root.add_child(_stream_overlay)

	# Non-blocking M10.3 5-tier combo celebration banner (Layer 10: never blocks taps!)
	_combo_banner_panel = PanelContainer.new()
	_combo_banner_panel.visible = false
	_combo_banner_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_combo_banner_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_combo_banner_panel.offset_left = -210
	_combo_banner_panel.offset_right = 210
	_combo_banner_panel.offset_top = 122
	_combo_banner_panel.offset_bottom = 172
	_combo_banner_panel.add_theme_stylebox_override("panel", AppConfig.make_panel_style(Color("#FFF8E1", 0.96), Color("#FF9F1C"), 22, 3, 8))
	_combo_banner_lbl = Label.new()
	_combo_banner_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_combo_banner_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_combo_banner_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_combo_banner_lbl.add_theme_font_size_override("font_size", 22)
	var df_cb: Font = AppConfig.get_display_font()
	if df_cb != null:
		_combo_banner_lbl.add_theme_font_override("font", df_cb)
	_combo_banner_lbl.add_theme_color_override("font_color", Color("#7C2D09"))
	_combo_banner_panel.add_child(_combo_banner_lbl)
	_fx_root.add_child(_combo_banner_panel)

	# Non-blocking M10.3 tactile hint / station-full / blocker status pill (Layer 10)
	_status_hint_lbl = Label.new()
	_status_hint_lbl.visible = false
	_status_hint_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_status_hint_lbl.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_status_hint_lbl.offset_left = -250
	_status_hint_lbl.offset_right = 250
	_status_hint_lbl.offset_top = 492
	_status_hint_lbl.offset_bottom = 526
	_status_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_hint_lbl.add_theme_font_size_override("font_size", 16)
	if df_cb != null:
		_status_hint_lbl.add_theme_font_override("font", df_cb)
	_status_hint_lbl.add_theme_color_override("font_color", Color("#FFFFFF"))
	_status_hint_lbl.add_theme_color_override("font_outline_color", Color("#2A160B"))
	_status_hint_lbl.add_theme_constant_override("outline_size", 5)
	_fx_root.add_child(_status_hint_lbl)

	# Build Crafted Overlays on Layer 20 (strictly above world, vehicles, HUD & board particles!)
	_build_pause_overlay()
	_build_victory_overlay()
	_build_defeat_overlay()
	_build_settings_overlay()

	# Full-screen Navigation Views on Layer 30 (Travel Diary mounted AFTER Travel Map so Diary opens above Map!)
	_travel_map_overlay = TravelMapOverlay.new()
	_travel_map_overlay.setup(save_manager, sfx)
	_travel_map_overlay.z_index = 0
	_travel_map_overlay.level_selected.connect(func(lvl_num: int) -> void:
		_travel_map_overlay.visible = false
		load_level(lvl_num)
	)
	_travel_map_overlay.diary_requested.connect(func() -> void:
		if _travel_diary_view != null:
			_travel_diary_view.open_diary()
	)
	_travel_map_overlay.finale_requested.connect(func() -> void:
		if _campaign_finale_modal != null:
			_campaign_finale_modal.show_campaign_finale(save_manager, _initial_souvenir_texture)
	)
	_travel_map_overlay.closed.connect(func() -> void:
		if session != null and session.state == PuzzleSession.SessionState.PLAYING:
			session.paused = false
			if sfx != null and not session.is_finishing_victory:
				sfx.set_audio_state(SoundFX.AudioState.PLAYING)
		elif session != null and session.state == PuzzleSession.SessionState.VICTORY:
			_on_go_home()
		elif session != null and session.state == PuzzleSession.SessionState.DEFEAT:
			_show_defeat_overlay()
	)
	_nav_root.add_child(_travel_map_overlay)

	_travel_diary_view = TravelDiaryView.new()
	_travel_diary_view.setup(save_manager, sfx)
	_travel_diary_view.z_index = 0
	_travel_diary_view.wardrobe_requested.connect(func() -> void:
		if _wardrobe_overlay != null:
			_wardrobe_overlay.save_manager = save_manager
			_wardrobe_overlay.open_wardrobe()
	)
	_nav_root.add_child(_travel_diary_view)

	_wardrobe_overlay = WardrobeOverlay.new()
	_wardrobe_overlay.setup(save_manager, sfx)
	_wardrobe_overlay.z_index = 0
	_wardrobe_overlay.cosmetics_changed.connect(func() -> void:
		_3d_scene_dirty = true
		_apply_visual_style_mode()
	)
	_nav_root.add_child(_wardrobe_overlay)

	# Grand Postcard Reveal Ceremony & Level 100 Campaign Finale on Layer 40 (highest in-game layer!)
	_postcard_reveal_modal = PostcardRevealModal.new()
	_postcard_reveal_modal.setup(sfx)
	_postcard_reveal_modal.z_index = 0
	_ceremony_root.add_child(_postcard_reveal_modal)

	_campaign_finale_modal = CampaignFinaleModal.new()
	_campaign_finale_modal.setup(sfx)
	_campaign_finale_modal.z_index = 0
	_campaign_finale_modal.open_diary_requested.connect(func() -> void:
		open_travel_map()
		if _travel_diary_view != null:
			_travel_diary_view.open_diary()
	)
	_campaign_finale_modal.continue_map_requested.connect(func() -> void:
		open_travel_map()
	)
	_ceremony_root.add_child(_campaign_finale_modal)


func _build_bay_hud_chips() -> void:
	_bay_labels.clear()
	_bay_fill_bars.clear()
	_bay_title_lbls.clear()
	var df: Font = AppConfig.get_display_font()
	for i: int in range(PuzzleSession.STATION_SLOT_COUNT):
		var chip: PanelContainer = PanelContainer.new()
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip.custom_minimum_size = Vector2(84, 38)
		chip.add_theme_stylebox_override(
			"panel",
			AppConfig.make_panel_style(Color(1.0, 0.99, 0.96, 0.96), AppConfig.WOOD_FRAME, 11, 2, 4)
		)
		_bay_overlay_root.add_child(chip)

		var vb: VBoxContainer = VBoxContainer.new()
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_theme_constant_override("separation", 3)
		chip.add_child(vb)

		var lbl: Label = Label.new()
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.text = "#%d" % (i + 1)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 14)
		if df != null:
			lbl.add_theme_font_override("font", df)
		lbl.add_theme_color_override("font_color", AppConfig.TEXT_DARK)
		vb.add_child(lbl)

		var bar: ProgressBar = ProgressBar.new()
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.min_value = 0.0
		bar.max_value = 100.0
		bar.value = 0.0
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(70, 10)
		var bg_sb: StyleBoxFlat = StyleBoxFlat.new()
		bg_sb.bg_color = Color("#EFE0C4")
		bg_sb.set_corner_radius_all(5)
		var fill_sb: StyleBoxFlat = StyleBoxFlat.new()
		fill_sb.bg_color = AppConfig.OCEAN_TURQUOISE
		fill_sb.set_corner_radius_all(5)
		bar.add_theme_stylebox_override("background", bg_sb)
		bar.add_theme_stylebox_override("fill", fill_sb)
		vb.add_child(bar)

		_bay_labels.append(chip)
		_bay_title_lbls.append(lbl)
		_bay_fill_bars.append(bar)


func _setup_3d_world() -> void:
	_world_root = Node3D.new()
	_subviewport.add_child(_world_root)

	# Balanced gl_compatibility lighting calibrated per destination (preserves SandColorPalette fidelity!)
	_env_node = WorldEnvironment.new()
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#1BA8BE")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#F5F8FC")
	env.ambient_light_energy = 0.28
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_env_node.environment = env
	_world_root.add_child(_env_node)

	_sun_light = DirectionalLight3D.new()
	_sun_light.light_color = Color("#FFF9F0")
	_sun_light.light_energy = 0.54
	_sun_light.shadow_enabled = true
	_sun_light.shadow_bias = 0.04
	_sun_light.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_sun_light.directional_shadow_max_distance = 36.0
	_sun_light.rotation_degrees = Vector3(-56.0, 32.0, 0.0)
	_world_root.add_child(_sun_light)

	_fill_light = DirectionalLight3D.new()
	_fill_light.light_color = Color("#9FE7F5")
	_fill_light.light_energy = 0.14
	_fill_light.shadow_enabled = false
	_fill_light.rotation_degrees = Vector3(-35.0, -145.0, 0.0)
	_world_root.add_child(_fill_light)

	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.size = 15.0
	_camera.near = 0.5
	_camera.far = 90.0
	_world_root.add_child(_camera)

	_env_root = Node3D.new()
	_world_root.add_child(_env_root)

	_vehicles_root = Node3D.new()
	_world_root.add_child(_vehicles_root)


func _rebuild_3d_environment() -> void:
	for ch: Node in _env_root.get_children():
		ch.queue_free()
	_bay_rim_meshes.clear()
	_ambient_orbs.clear()

	var th: Dictionary = _current_theme if not _current_theme.is_empty() else DestinationTheme.get_theme_for_level(_current_level_num)
	var prop_style: String = str(th.get("prop_style", "beach"))

	var bounds: Rect2 = session.lot_bounds
	var perim: Rect2 = session.get_perimeter_rect()
	var perim_l: float = perim.position.x
	var perim_r: float = perim.position.x + perim.size.x
	var perim_b: float = perim.position.y + perim.size.y
	var lot_cx: float = bounds.position.x + bounds.size.x * 0.5
	var lot_cz: float = bounds.position.y + bounds.size.y * 0.5
	var lot_w: float = bounds.size.x
	var lot_h: float = bounds.size.y
	var road_w: float = 1.65

	# 1. Outer Destination Surround (Turquoise Ocean vs Deep Emerald Moss Glade)
	_add_3d_box(_env_root, Vector3(72.0, 0.1, 72.0), Vector3(lot_cx, -0.30, lot_cz), _mat(th["outer_ground"], 0.48), false)

	# 2. Shoreline Foam / Mossy Clearing Rim Band
	var island_w: float = maxf((perim_r - perim_l) + 5.4, 22.4)
	var island_top: float = PuzzleSession.DEPART_ROAD_Z - 1.50
	var island_bot: float = perim_b + 2.5
	var island_h: float = island_bot - island_top
	var island_cz: float = (island_top + island_bot) * 0.5
	_add_3d_box(_env_root, Vector3(island_w + 1.6, 0.12, island_h + 1.6), Vector3(lot_cx, -0.22, island_cz), _mat(th["rim_band"], 0.68), false)

	# 3. Main Destination Island Ground (Golden Beach Sand vs Sunlit Woodland Meadow)
	_add_3d_box(_env_root, Vector3(island_w, 0.16, island_h), Vector3(lot_cx, -0.14, island_cz), _mat(th["island_ground"], 0.92), false)

	# 4. One-Way Clockwise Perimeter Road + Dedicated Drive-Through Departure Boulevard
	var road_mat: StandardMaterial3D = _mat(th["road_surface"], 0.90)
	var dash_mat: StandardMaterial3D = _mat(th["road_dash"], 0.72)

	var top_lane_len: float = (perim_r - perim_l) + road_w
	var top_lane_cx: float = (perim_l + perim_r) * 0.5
	_add_3d_box(_env_root, Vector3(top_lane_len, 0.08, road_w), Vector3(top_lane_cx, -0.05, PuzzleSession.ROAD_Z), road_mat, false)

	var dep_x0: float = PuzzleSession.STATION_SLOT_XS[0] - 1.6
	var dep_x1: float = session.exit_road_x + 4.0
	_add_3d_box(_env_root, Vector3(dep_x1 - dep_x0, 0.08, road_w), Vector3((dep_x0 + dep_x1) * 0.5, -0.05, PuzzleSession.DEPART_ROAD_Z), road_mat, false)

	var dash_x: float = perim_l + 0.6
	while dash_x < perim_r - 0.5:
		_add_3d_box(_env_root, Vector3(0.75, 0.02, 0.12), Vector3(dash_x, 0.0, PuzzleSession.ROAD_Z), dash_mat, false)
		dash_x += 1.65
	var dep_dx: float = dep_x0 + 0.6
	while dep_dx < dep_x1 - 0.5:
		_add_3d_box(_env_root, Vector3(0.75, 0.02, 0.12), Vector3(dep_dx, 0.0, PuzzleSession.DEPART_ROAD_Z), dash_mat, false)
		dep_dx += 1.65

	var side_len: float = (perim_b - PuzzleSession.ROAD_Z) + road_w
	var side_cz: float = (PuzzleSession.ROAD_Z + perim_b) * 0.5
	_add_3d_box(_env_root, Vector3(road_w, 0.08, side_len), Vector3(perim_l, -0.05, side_cz), road_mat, false)
	_add_3d_box(_env_root, Vector3(road_w, 0.08, side_len), Vector3(perim_r, -0.05, side_cz), road_mat, false)
	_add_3d_box(_env_root, Vector3((perim_r - perim_l) + road_w, 0.08, road_w), Vector3(top_lane_cx, -0.05, perim_b), road_mat, false)

	# 5. Destination-Themed Parking Lot Pad & Sculpted Stone Curb
	_add_3d_box(_env_root, Vector3(lot_w + 0.52, 0.10, lot_h + 0.52), Vector3(lot_cx, -0.055, lot_cz), _mat(th["lot_curb"], 0.88), false)
	_add_3d_box(_env_root, Vector3(lot_w - 0.06, 0.11, lot_h - 0.06), Vector3(lot_cx, -0.044, lot_cz), _mat(th["lot_surface"], 0.94), false)
	_add_3d_box(_env_root, Vector3(lot_w - 0.36, 0.015, 0.08), Vector3(lot_cx, 0.016, bounds.position.y + 0.16), dash_mat, false)
	_add_3d_box(_env_root, Vector3(lot_w - 0.36, 0.015, 0.08), Vector3(lot_cx, 0.016, bounds.position.y + bounds.size.y - 0.16), dash_mat, false)

	# 6. Collection Terminal: M10 Paseo de las Mareas boardwalk loop OR M9 5-Bay Drive-Through Dock
	var post_mat: StandardMaterial3D = _mat(th["station_post"], 0.85)
	var lantern_glow_mat: StandardMaterial3D = _mat(Color("#FFE066"), 0.25)
	lantern_glow_mat.emission_enabled = true
	lantern_glow_mat.emission = Color("#FFCC33")
	lantern_glow_mat.emission_energy_multiplier = 0.85

	if session.is_dynamic_station():
		var loop_w: float = (PuzzleSession.TIDE_RIGHT_X - PuzzleSession.TIDE_LEFT_X) + PuzzleSession.TIDE_ARC_RADIUS * 2.0 + 1.9
		var loop_h: float = PuzzleSession.TIDE_ARC_RADIUS * 2.0 + 1.9
		_add_3d_box(_env_root, Vector3(loop_w, 0.14, loop_h), Vector3(0.0, -0.06, PuzzleSession.TIDE_CENTER_Z), _mat(th["station_deck"], 0.86), false)
		# North collect promenade & South return boardwalk lanes
		var straight_w: float = (PuzzleSession.TIDE_RIGHT_X - PuzzleSession.TIDE_LEFT_X) + 1.6
		_add_3d_box(_env_root, Vector3(straight_w, 0.06, 1.68), Vector3(0.0, 0.00, PuzzleSession.TIDE_COLLECT_Z), _mat(th["station_bay"], 0.84), false)
		_add_3d_box(_env_root, Vector3(straight_w, 0.06, 1.62), Vector3(0.0, -0.01, PuzzleSession.TIDE_RETURN_Z), _mat(th["station_bay"].darkened(0.08), 0.88), false)
		# Central tidal planter island separating collect & return directions
		_add_3d_box(_env_root, Vector3(straight_w - 0.8, 0.16, 1.05), Vector3(0.0, 0.05, PuzzleSession.TIDE_CENTER_Z), _mat(th["outer_ground"], 0.65), false)
		for i: int in range(PuzzleSession.STATION_SLOT_COUNT):
			var sx: float = PuzzleSession.STATION_SLOT_XS[i]
			var rim_mesh: MeshInstance3D = _add_3d_box(
				_env_root,
				Vector3(1.55, 0.12, 0.30),
				Vector3(sx, 0.08, PuzzleSession.TIDE_CENTER_Z),
				_mat(th["station_rim_idle"], 0.50),
				false
			)
			_bay_rim_meshes.append(rim_mesh)
	else:
		var term_w: float = (PuzzleSession.STATION_SLOT_XS[PuzzleSession.STATION_SLOT_COUNT - 1] - PuzzleSession.STATION_SLOT_XS[0]) + 2.9
		_add_3d_box(_env_root, Vector3(term_w, 0.14, 4.18), Vector3(0.0, -0.06, PuzzleSession.STATION_Z), _mat(th["station_deck"], 0.86), false)
		for i: int in range(PuzzleSession.STATION_SLOT_COUNT):
			var sx: float = PuzzleSession.STATION_SLOT_XS[i]
			_add_3d_box(_env_root, Vector3(1.88, 0.06, 3.88), Vector3(sx, 0.00, PuzzleSession.STATION_Z), _mat(th["station_bay"], 0.86), false)
			if i < PuzzleSession.STATION_SLOT_COUNT - 1:
				var div_x: float = (sx + PuzzleSession.STATION_SLOT_XS[i + 1]) * 0.5
				_add_3d_box(_env_root, Vector3(0.18, 0.14, 3.70), Vector3(div_x, 0.04, PuzzleSession.STATION_Z), post_mat, false)
				_add_3d_box(_env_root, Vector3(0.24, 0.34, 0.24), Vector3(div_x, 0.20, PuzzleSession.STATION_Z - 1.72), post_mat, true)
				if prop_style == "forest":
					_add_3d_box(_env_root, Vector3(0.18, 0.18, 0.18), Vector3(div_x, 0.44, PuzzleSession.STATION_Z - 1.72), lantern_glow_mat, false)
				else:
					_add_3d_box(_env_root, Vector3(0.26, 0.08, 0.26), Vector3(div_x, 0.40, PuzzleSession.STATION_Z - 1.72), _mat(Color("#FFF5DE"), 0.65), false)
			var rim_mesh: MeshInstance3D = _add_3d_box(
				_env_root,
				Vector3(1.84, 0.10, 0.26),
				Vector3(sx, 0.035, PuzzleSession.STATION_Z - 1.96),
				_mat(th["station_rim_idle"], 0.50),
				false
			)
			_bay_rim_meshes.append(rim_mesh)

	# 7. Destination-Specific Stylized Low-Poly 3D Props (strictly outside perimeter road — zero puzzle obstruction!)
	var corner_spots: Array[Vector3] = [
		Vector3(perim_l - 1.85, 0.0, PuzzleSession.STATION_Z - 0.3),
		Vector3(perim_r + 1.85, 0.0, PuzzleSession.STATION_Z - 0.3),
		Vector3(perim_l - 1.85, 0.0, perim_b + 1.15),
		Vector3(perim_r + 1.85, 0.0, perim_b + 1.15),
	]
	if prop_style == "forest":
		for idx_p: int in range(corner_spots.size()):
			_add_pine_tree(_env_root, corner_spots[idx_p], 0.92 + float(idx_p % 2) * 0.16)
		# Spotted magical toadstools & mossy woodland clusters along outer clearing
		_add_toadstool_cluster(_env_root, Vector3(perim_l - 1.80, 0.0, lot_cz - 0.4))
		_add_toadstool_cluster(_env_root, Vector3(perim_r + 1.80, 0.0, lot_cz + 0.3))
		_add_toadstool_cluster(_env_root, Vector3(lot_cx - 3.6, 0.0, perim_b + 1.30))
		_add_toadstool_cluster(_env_root, Vector3(lot_cx + 3.6, 0.0, perim_b + 1.30))
		_add_pine_tree(_env_root, Vector3(perim_l - 1.75, 0.0, PuzzleSession.ROAD_Z + 1.5), 0.78)
		_add_pine_tree(_env_root, Vector3(perim_r + 1.75, 0.0, PuzzleSession.ROAD_Z + 1.5), 0.82)
		# Softly floating golden 3D fireflies around outer forest clearing
		var orb_spots: Array[Vector3] = [
			Vector3(perim_l - 1.6, 1.35, PuzzleSession.STATION_Z + 1.1),
			Vector3(perim_r + 1.6, 1.45, PuzzleSession.STATION_Z + 0.9),
			Vector3(perim_l - 1.5, 1.20, lot_cz + 1.4),
			Vector3(perim_r + 1.5, 1.30, lot_cz - 1.2),
			Vector3(lot_cx - 2.2, 1.15, perim_b + 1.2),
			Vector3(lot_cx + 2.4, 1.25, perim_b + 1.1),
		]
		var ff_mesh: SphereMesh = SphereMesh.new()
		ff_mesh.radius = 0.11
		ff_mesh.height = 0.22
		ff_mesh.radial_segments = 8
		ff_mesh.rings = 5
		for fi: int in range(orb_spots.size()):
			var fmi: MeshInstance3D = MeshInstance3D.new()
			fmi.mesh = ff_mesh
			fmi.material_override = lantern_glow_mat
			fmi.position = orb_spots[fi]
			fmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_env_root.add_child(fmi)
			_ambient_orbs.append({"node": fmi, "base": orb_spots[fi], "phase": float(fi) * 1.15})
	else:
		for idx_p: int in range(corner_spots.size()):
			_add_palm_tree(_env_root, corner_spots[idx_p], float(idx_p) * 1.15)
		_add_beach_umbrella(_env_root, Vector3(perim_l - 1.85, 0.0, lot_cz), SandColorPalette.get_sand_color(AppConfig.COLOR_STRAWBERRY))
		_add_beach_umbrella(_env_root, Vector3(perim_r + 1.85, 0.0, lot_cz), SandColorPalette.get_sand_color(AppConfig.COLOR_SKY))
		_add_coastal_prop_cluster(_env_root, Vector3(perim_l - 1.60, 0.0, PuzzleSession.ROAD_Z + 1.5))
		_add_coastal_prop_cluster(_env_root, Vector3(perim_r + 1.60, 0.0, PuzzleSession.ROAD_Z + 1.5))
		_add_coastal_prop_cluster(_env_root, Vector3(lot_cx - 3.5, 0.0, perim_b + 1.35))
		_add_coastal_prop_cluster(_env_root, Vector3(lot_cx + 3.5, 0.0, perim_b + 1.35))


func _add_pine_tree(parent: Node3D, base_pos: Vector3, scale_f: float) -> void:
	var tree: Node3D = Node3D.new()
	tree.position = base_pos
	tree.scale = Vector3.ONE * scale_f
	parent.add_child(tree)

	var trunk_mat: StandardMaterial3D = _mat(Color("#6E4526"), 0.88)
	var pine_dark: StandardMaterial3D = _mat(Color("#257A4F"), 0.78)
	var pine_mid: StandardMaterial3D = _mat(Color("#2FA364"), 0.74)

	var trunk: CylinderMesh = CylinderMesh.new()
	trunk.top_radius = 0.14
	trunk.bottom_radius = 0.20
	trunk.height = 0.85
	trunk.radial_segments = 8
	var tmi: MeshInstance3D = MeshInstance3D.new()
	tmi.mesh = trunk
	tmi.material_override = trunk_mat
	tmi.position = Vector3(0.0, 0.42, 0.0)
	tmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	tree.add_child(tmi)

	for tier: int in range(3):
		var cone: CylinderMesh = CylinderMesh.new()
		cone.top_radius = 0.05
		cone.bottom_radius = 0.92 - float(tier) * 0.22
		cone.height = 0.92
		cone.radial_segments = 9
		var cmi: MeshInstance3D = MeshInstance3D.new()
		cmi.mesh = cone
		cmi.material_override = pine_dark if tier % 2 == 0 else pine_mid
		cmi.position = Vector3(0.0, 1.05 + float(tier) * 0.54, 0.0)
		cmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		tree.add_child(cmi)


func _add_toadstool_cluster(parent: Node3D, base_pos: Vector3) -> void:
	var grp: Node3D = Node3D.new()
	grp.position = base_pos
	parent.add_child(grp)

	var stem_mat: StandardMaterial3D = _mat(Color("#F7E6C4"), 0.82)
	var cap_mat: StandardMaterial3D = _mat(Color("#DC3B5B"), 0.65)
	var spot_mat: StandardMaterial3D = _mat(Color("#FFF6D8"), 0.70)
	var bush_mat: StandardMaterial3D = _mat(Color("#36995C"), 0.82)

	for idx_m: int in range(2):
		var off: Vector3 = Vector3(-0.22, 0.0, -0.10) if idx_m == 0 else Vector3(0.32, 0.0, 0.18)
		var sc: float = 1.0 if idx_m == 0 else 0.72
		var st: CylinderMesh = CylinderMesh.new()
		st.top_radius = 0.11 * sc
		st.bottom_radius = 0.14 * sc
		st.height = 0.36 * sc
		st.radial_segments = 8
		var smi: MeshInstance3D = MeshInstance3D.new()
		smi.mesh = st
		smi.material_override = stem_mat
		smi.position = off + Vector3(0.0, 0.18 * sc, 0.0)
		grp.add_child(smi)

		var cap: SphereMesh = SphereMesh.new()
		cap.radius = 0.34 * sc
		cap.height = 0.34 * sc
		cap.radial_segments = 10
		cap.rings = 5
		var cmi: MeshInstance3D = MeshInstance3D.new()
		cmi.mesh = cap
		cmi.material_override = cap_mat
		cmi.position = off + Vector3(0.0, 0.36 * sc, 0.0)
		cmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		grp.add_child(cmi)

		_add_3d_box(grp, Vector3(0.09 * sc, 0.05, 0.09 * sc), off + Vector3(0.08 * sc, 0.51 * sc, 0.06 * sc), spot_mat, false)
		_add_3d_box(grp, Vector3(0.08 * sc, 0.05, 0.08 * sc), off + Vector3(-0.10 * sc, 0.49 * sc, -0.05 * sc), spot_mat, false)

	var fern: SphereMesh = SphereMesh.new()
	fern.radius = 0.28
	fern.height = 0.32
	fern.radial_segments = 8
	fern.rings = 5
	var fmi: MeshInstance3D = MeshInstance3D.new()
	fmi.mesh = fern
	fmi.material_override = bush_mat
	fmi.position = Vector3(0.45, 0.12, -0.24)
	grp.add_child(fmi)


func _add_palm_tree(parent: Node3D, base_pos: Vector3, yaw: float) -> void:
	var tree: Node3D = Node3D.new()
	tree.position = base_pos
	tree.rotation.y = yaw
	parent.add_child(tree)

	var trunk_mat: StandardMaterial3D = _mat(Color("#9D6538"), 0.88)
	var leaf_mat: StandardMaterial3D = _mat(Color("#34B368"), 0.72)
	var coco_mat: StandardMaterial3D = _mat(Color("#693D1E"), 0.85)

	# Slightly curved segmented trunk
	for seg: int in range(4):
		var cy: CylinderMesh = CylinderMesh.new()
		cy.top_radius = 0.16 - float(seg) * 0.02
		cy.bottom_radius = 0.20 - float(seg) * 0.02
		cy.height = 0.58
		cy.radial_segments = 8
		var mi: MeshInstance3D = MeshInstance3D.new()
		mi.mesh = cy
		mi.material_override = trunk_mat
		mi.position = Vector3(float(seg) * 0.08, 0.28 + float(seg) * 0.50, 0.0)
		mi.rotation_degrees = Vector3(0.0, 0.0, -7.0 * float(seg))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		tree.add_child(mi)

	var crown_pos: Vector3 = Vector3(0.28, 2.08, 0.0)
	# 6 Lush drooping palm fronds
	for f: int in range(6):
		var frond_pivot: Node3D = Node3D.new()
		frond_pivot.position = crown_pos
		frond_pivot.rotation.y = float(f) * (TAU / 6.0)
		tree.add_child(frond_pivot)

		var leaf: MeshInstance3D = _add_3d_box(frond_pivot, Vector3(0.42, 0.08, 1.35), Vector3(0.0, -0.08, 0.65), leaf_mat, true)
		leaf.rotation_degrees = Vector3(24.0, 0.0, 0.0)

	# 2 Little coconuts
	for c: int in range(2):
		var sp: SphereMesh = SphereMesh.new()
		sp.radius = 0.12
		sp.height = 0.24
		var cm: MeshInstance3D = MeshInstance3D.new()
		cm.mesh = sp
		cm.material_override = coco_mat
		cm.position = crown_pos + Vector3(0.14 if c == 0 else -0.10, -0.15, 0.10 if c == 0 else -0.12)
		tree.add_child(cm)


func _add_beach_umbrella(parent: Node3D, base_pos: Vector3, accent: Color) -> void:
	var u: Node3D = Node3D.new()
	u.position = base_pos
	parent.add_child(u)
	_add_3d_box(u, Vector3(0.08, 1.25, 0.08), Vector3(0.0, 0.62, 0.0), _mat(Color("#FFF2D6"), 0.60), true)

	var cone: CylinderMesh = CylinderMesh.new()
	cone.top_radius = 0.05
	cone.bottom_radius = 0.82
	cone.height = 0.36
	cone.radial_segments = 8
	var top: MeshInstance3D = MeshInstance3D.new()
	top.mesh = cone
	top.material_override = _mat(accent, 0.58)
	top.position = Vector3(0.0, 1.28, 0.0)
	top.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	u.add_child(top)


func _add_coastal_prop_cluster(parent: Node3D, base_pos: Vector3) -> void:
	## Original low-poly tropical vegetation, smooth coastal stones & coral shell accent outside roads.
	var grp: Node3D = Node3D.new()
	grp.position = base_pos
	parent.add_child(grp)

	var bush_mat: StandardMaterial3D = _mat(Color("#249E5A"), 0.78)
	var stone_mat: StandardMaterial3D = _mat(Color("#9A958C"), 0.90)
	var shell_mat: StandardMaterial3D = _mat(Color("#F0745C"), 0.65)

	for b_off: Vector3 in [Vector3(0.0, 0.20, 0.0), Vector3(0.32, 0.16, 0.18), Vector3(-0.26, 0.15, 0.22)]:
		var sp: SphereMesh = SphereMesh.new()
		sp.radius = 0.28
		sp.height = 0.42
		sp.radial_segments = 8
		sp.rings = 5
		var mi: MeshInstance3D = MeshInstance3D.new()
		mi.mesh = sp
		mi.material_override = bush_mat
		mi.position = b_off
		grp.add_child(mi)

	var rock: SphereMesh = SphereMesh.new()
	rock.radius = 0.22
	rock.height = 0.24
	rock.radial_segments = 7
	rock.rings = 4
	var rmi: MeshInstance3D = MeshInstance3D.new()
	rmi.mesh = rock
	rmi.material_override = stone_mat
	rmi.position = Vector3(-0.48, 0.08, -0.20)
	grp.add_child(rmi)

	_add_3d_box(grp, Vector3(0.22, 0.05, 0.22), Vector3(0.55, 0.02, -0.25), shell_mat, false)


func _rebuild_3d_vehicles() -> void:
	for ch: Node in _vehicles_root.get_children():
		ch.queue_free()
	_vehicle_nodes.clear()

	var veh_skin: String = CosmeticInventory.get_equipped_id(save_manager, CosmeticCatalog.CAT_VEHICLE)
	for sp: VehicleSpec in session.vehicles:
		var node: StylizedVehicle3D = StylizedVehicle3D.new()
		_vehicles_root.add_child(node)
		node.setup(sp, veh_skin)
		_vehicle_nodes[sp.id] = node


func _sync_3d_vehicles(delta: float = 0.0) -> void:
	for sp: VehicleSpec in session.vehicles:
		var node: StylizedVehicle3D = _vehicle_nodes.get(sp.id, null)
		if node != null:
			node.sync_transform(delta)


func _frame_camera_to_level() -> void:
	if _camera == null or session == null:
		return
	var perim: Rect2 = session.get_perimeter_rect()
	var min_x: float = perim.position.x - 0.85
	var max_x: float = perim.position.x + perim.size.x + 0.85
	var min_z: float = PuzzleSession.DEPART_ROAD_Z - 1.15
	var max_z: float = perim.position.y + perim.size.y + 0.95

	var cx: float = (min_x + max_x) * 0.5
	var cz: float = (min_z + max_z) * 0.5
	var world_w: float = max_x - min_x
	var world_h: float = max_z - min_z

	var vp_size: Vector2 = _viewport_container.size if _viewport_container != null else Vector2(696.0, 720.0)
	if vp_size.x < 10.0 or vp_size.y < 10.0:
		vp_size = Vector2(696.0, 720.0)
	var aspect: float = vp_size.x / vp_size.y

	# Tight vertical framing maximizing vehicle tap targets on mobile portrait screens
	var needed_h: float = world_h * 0.88 + 1.05
	var needed_h_from_w: float = (world_w + 0.95) / maxf(0.45, aspect)
	_camera.size = maxf(needed_h, needed_h_from_w)
	_camera.look_at_from_position(Vector3(cx, 20.0, cz + 10.6), Vector3(cx, 0.0, cz), Vector3.UP)


func _on_viewport_resized() -> void:
	_frame_camera_to_level()


func _on_playfield_input(event: InputEvent) -> void:
	if is_any_modal_active():
		return
	if session == null or session.state != PuzzleSession.SessionState.PLAYING or session.paused:
		return

	var tap_pos: Vector2 = Vector2(-1.0, -1.0)
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			tap_pos = mb.position
	elif event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event
		if st.pressed:
			tap_pos = st.position

	if tap_pos.x < 0.0:
		return

	var picked: VehicleSpec = _pixel_view.pick_parked_vehicle_at_local(tap_pos) if (_is_pixel_mode() and _pixel_view != null) else _pick_parked_vehicle_at_screen_pos(tap_pos)
	if picked == null:
		return

	var res: Dictionary = session.tap_vehicle(picked.id)
	_progression_observer.on_tap_result(picked.id, res, session)
	var v_node: StylizedVehicle3D = _vehicle_nodes.get(picked.id, null)
	if bool(res["ok"]):
		if _is_pixel_mode() and _pixel_view != null:
			_pixel_view.set_hint_vehicle("")
			_pixel_view.trigger_launch_kick(picked.id)
		elif v_node != null:
			v_node.trigger_launch_kick()
		_emit_vehicle_dust_burst(picked, 6)
		sfx.play_vehicle_launch(picked.vehicle_type)
		sfx.vibrate_select()
	else:
		var reason: String = str(res.get("reason", ""))
		if _is_pixel_mode() and _pixel_view != null:
			_pixel_view.trigger_blocked_feedback(picked.id)
		elif v_node != null:
			v_node.trigger_blocked_feedback()
		if reason == "blocked":
			var b_id: String = str(res.get("blocker_id", ""))
			if _is_pixel_mode() and _pixel_view != null:
				_pixel_view.trigger_blocker_highlight(b_id)
				_pixel_view.trigger_launch_kick(b_id)
			else:
				var b_node: StylizedVehicle3D = _vehicle_nodes.get(b_id, null)
				if b_node != null:
					b_node.trigger_pop_feedback()
			_show_status_hint("Camino bloqueado — libera primero el vehículo delante")
		elif reason == "station_full":
			_show_status_hint("Estación llena (5/5) — espera a que salga un vehículo")
			if _station_badge_lbl != null:
				CozyUIAnimator.bounce_pop(_station_badge_lbl, 1.24, 0.0)
		sfx.play("tap_blocked")
		sfx.vibrate_blocked()


func _pick_parked_vehicle_at_screen_pos(local_pos: Vector2) -> VehicleSpec:
	if _camera == null or _subviewport == null:
		return null
	var cont_size: Vector2 = _viewport_container.size
	var vp_size: Vector2 = Vector2(_subviewport.size)
	if cont_size.x <= 1.0 or cont_size.y <= 1.0:
		return null
	var vp_pos: Vector2 = Vector2(
		(local_pos.x / cont_size.x) * vp_size.x,
		(local_pos.y / cont_size.y) * vp_size.y
	)
	var ray_origin: Vector3 = _camera.project_ray_origin(vp_pos)
	var ray_dir: Vector3 = _camera.project_ray_normal(vp_pos)
	if absf(ray_dir.y) < 0.0001:
		return null

	# Intersect ray with mid-body plane y = 0.45 for crisp visual hit alignment
	var t: float = (0.45 - ray_origin.y) / ray_dir.y
	if t < 0.0:
		return null
	var hit: Vector3 = ray_origin + ray_dir * t
	var hit_2d: Vector2 = Vector2(hit.x, hit.z)

	var best: VehicleSpec = null
	var best_dist: float = INF
	for v: VehicleSpec in session.vehicles:
		if not v.is_parked():
			continue
		if _point_in_vehicle_obb(hit_2d, v, 0.22):
			var d: float = hit_2d.distance_squared_to(v.position)
			if d < best_dist:
				best_dist = d
				best = v
	return best


static func _point_in_vehicle_obb(pt: Vector2, v: VehicleSpec, touch_margin: float = 0.22) -> bool:
	var rel: Vector2 = pt - v.position
	var fwd: Vector2 = v.direction.normalized()
	var right: Vector2 = Vector2(-fwd.y, fwd.x)
	var dims: Vector3 = v.get_dimensions()
	var local_x: float = absf(rel.dot(right))
	var local_z: float = absf(rel.dot(fwd))
	return local_x <= (dims.x * 0.5 + touch_margin) and local_z <= (dims.z * 0.5 + touch_margin)


func _project_world_to_overlay(world_pt: Vector3) -> Vector2:
	if _is_pixel_mode() and _pixel_view != null:
		return _pixel_view.world_to_global(Vector2(world_pt.x, world_pt.z))
	if _camera == null or not _camera.is_inside_tree() or _viewport_container == null or _subviewport == null:
		return Vector2(-999.0, -999.0)
	var vp_size: Vector2 = Vector2(_subviewport.size)
	if vp_size.x <= 1.0 or vp_size.y <= 1.0:
		return Vector2(-999.0, -999.0)
	var vp_rect_global: Rect2 = _viewport_container.get_global_rect()
	var proj: Vector2 = _camera.unproject_position(world_pt)
	return vp_rect_global.position + Vector2(
		(proj.x / vp_size.x) * vp_rect_global.size.x,
		(proj.y / vp_size.y) * vp_rect_global.size.y
	)


func _emit_vehicle_dust_burst(v: VehicleSpec, count: int) -> void:
	if _stream_overlay == null or v == null:
		return
	var rear_off: Vector2 = -v.direction * (v.get_length() * 0.45)
	var screen_pt: Vector2 = _project_world_to_overlay(Vector3(v.position.x + rear_off.x, 0.22, v.position.y + rear_off.y))
	if screen_pt.x < -100.0:
		return
	var dust_col: Color = _current_theme.get("lot_surface", Color("#E9D7B0")).lightened(0.32)
	for _i: int in range(count):
		_stream_overlay.spawn_dust_puff(screen_pt, dust_col, _rng)


func _emit_vehicle_dash_trails(delta: float) -> void:
	if _stream_overlay == null or session == null or session.paused or session.state != PuzzleSession.SessionState.PLAYING:
		return
	_dash_trail_accum += delta
	if _dash_trail_accum < 0.028:
		return
	_dash_trail_accum = 0.0
	var eq_trail: Dictionary = CosmeticInventory.get_equipped_item(save_manager, CosmeticCatalog.CAT_TRAIL)
	var trail_cols: Array = eq_trail.get("colors", [])
	var trail_shape_str: String = str(eq_trail.get("shape", "dust"))
	var dust_col: Color = _current_theme.get("lot_surface", Color("#EAD8B4")).lightened(0.35)
	for v: VehicleSpec in session.vehicles:
		if not v.is_in_transit() or v.is_waiting_traffic:
			continue
		if v.current_speed < GameFeelConfig.DASH_TRAIL_MIN_SPEED:
			continue
		var fwd: Vector2 = v.direction.normalized()
		var rear_world: Vector2 = v.position - fwd * (v.get_length() * 0.48)
		var back_world: Vector2 = rear_world - fwd * 1.15
		var p_start: Vector2 = _project_world_to_overlay(Vector3(rear_world.x, 0.30, rear_world.y))
		var p_end: Vector2 = _project_world_to_overlay(Vector3(back_world.x, 0.30, back_world.y))
		if p_start.x < -100.0 or p_end.x < -100.0:
			continue
		var tint: Color = SandColorPalette.get_stream_color(v.color_id).lightened(0.45)
		if trail_shape_str != "dust" and not trail_cols.is_empty():
			tint = trail_cols[_rng.randi_range(0, trail_cols.size() - 1)]
		_stream_overlay.spawn_dash_streak(p_start, p_end, tint, _rng)
		if _rng.randf() < 0.65:
			var puff_c: Color = tint if trail_shape_str != "dust" else dust_col
			_stream_overlay.spawn_dust_puff(p_start, puff_c, _rng, trail_shape_str)


func _spawn_sand_streams() -> void:
	_last_extracted_frame_count = 0
	if _stream_overlay == null or _sand_rect == null or _camera == null or _viewport_container == null:
		return
	# Consume events atomically so paused/finished states can NEVER replay stale extraction ticks!
	var events: Array[Dictionary] = session.sim.consume_extraction_events()
	_last_extracted_frame_count = events.size()
	if events.is_empty():
		if sfx != null:
			sfx.set_ambient_duck(0.0)
		return

	var d_prof: Dictionary = GameFeelConfig.get_density_profile(session.sand_density_profile)
	var stream_cap: int = int(d_prof.get("stream_cap_per_tick", 16))
	var density_scale: int = maxi(1, session.sand_density_scale)

	if not session.paused and session.state == PuzzleSession.SessionState.PLAYING and not session.is_finishing_victory:
		var active_cols: int = 0
		for sl_c: Dictionary in session.slots:
			var sc_obj: SandCollector = sl_c["collector"]
			if sc_obj != null and sc_obj.state == SandCollector.CollectorState.COLLECTING:
				active_cols += 1
		var flow_intensity: float = clampf(float(events.size()) / 14.0, 0.35, 2.5) * (1.0 + 0.18 * float(density_scale - 1))
		sfx.play_sand_shimmer(flow_intensity, maxi(1, active_cols))
		sfx.vibrate_sand_flow()

	var sand_rect_global: Rect2 = _sand_rect.get_global_rect()
	if not _is_pixel_mode():
		var vp_size: Vector2 = Vector2(_subviewport.size)
		if vp_size.x <= 1.0 or vp_size.y <= 1.0:
			return

	var step_skip: int = maxi(1, events.size() / maxi(1, stream_cap))
	var grain_size_scale: float = 1.0 if density_scale == 1 else (0.78 if density_scale == 2 else 0.66)
	var pulsed_collectors: Dictionary = {}
	for i: int in range(0, events.size(), step_skip):
		var ev: Dictionary = events[i]
		var gx: float = float(int(ev["x"])) / float(maxi(1, session.sim.width))
		var gy: float = float(int(ev["y"])) / float(maxi(1, session.sim.height))
		var start_pt: Vector2 = sand_rect_global.position + Vector2(gx * sand_rect_global.size.x, gy * sand_rect_global.size.y)

		var cid_str: String = str(ev["collector_id"])
		var v: VehicleSpec = session.find_vehicle(cid_str)
		if v == null:
			continue
		if _is_pixel_mode() and _pixel_view != null and not pulsed_collectors.has(cid_str):
			pulsed_collectors[cid_str] = true
			_pixel_view.trigger_sand_receive(cid_str)
		var world_target: Vector3 = Vector3(v.position.x, 1.05, v.position.y)
		var end_pt: Vector2 = _project_world_to_overlay(world_target)
		if end_pt.x < -100.0:
			continue
		var col: Color = SandColorPalette.get_stream_color(int(ev["color_id"]))
		_stream_overlay.spawn_grain(start_pt, end_pt, col, _rng, grain_size_scale)


func _process_session_events() -> void:
	var evs: Array[Dictionary] = session.consume_events()
	for ev: Dictionary in evs:
		# Single unified source of truth for combos, stats, achievements & M10.0 metrics!
		var active_ms: int = int(round(_progression_observer.stats.metrics.active_elapsed_sec * 1000.0)) if (_progression_observer.stats != null and _progression_observer.stats.metrics != null) else Time.get_ticks_msec()
		var obs_res: Dictionary = _progression_observer.observe_session_event(ev, session, active_ms)
		var ev_type: String = str(ev.get("type", ""))
		match ev_type:
			"arrived_station":
				sfx.play("arrived")
				var av_id: String = str(ev.get("vehicle_id", ""))
				var av: VehicleSpec = session.find_vehicle(av_id)
				if _is_pixel_mode() and _pixel_view != null:
					_pixel_view.trigger_dock_settle(av_id)
				else:
					var vn: StylizedVehicle3D = _vehicle_nodes.get(av_id, null)
					if vn != null:
						vn.trigger_dock_settle()
				if av != null:
					_emit_vehicle_dust_burst(av, 4)
			"vehicle_full_departing":
				var combo_cnt: int = int(obs_res.get("combo_count", 1))
				var combo_tier: int = int(obs_res.get("combo_tier", 1))
				sfx.play("vehicle_full")
				if combo_cnt >= 2:
					sfx.play_combo_chime(combo_tier)
					_show_combo_banner(combo_cnt, combo_tier)
				sfx.play("dash_whoosh", 0.08)
				sfx.vibrate_vehicle_full(combo_tier)
				var dv_id: String = str(ev.get("vehicle_id", ""))
				var dv: VehicleSpec = session.find_vehicle(dv_id)
				if _is_pixel_mode() and _pixel_view != null:
					_pixel_view.trigger_launch_kick(dv_id)
					_pixel_view.trigger_full_glint(dv_id)
				else:
					var fvn: StylizedVehicle3D = _vehicle_nodes.get(dv_id, null)
					if fvn != null:
						fvn.trigger_launch_kick()
				if dv != null:
					_emit_vehicle_dust_burst(dv, 8)
					if _stream_overlay != null:
						var sp_pt: Vector2 = _project_world_to_overlay(Vector3(dv.position.x, 0.85, dv.position.y))
						if sp_pt.x > -100.0:
							_stream_overlay.spawn_combo_burst(sp_pt, combo_tier, SandColorPalette.get_stream_color(dv.color_id), _rng)
			"sand_depleted":
				if sfx != null:
					sfx.stop_sand_audio()
					sfx.play("last_grain_sparkle", 0.03)
			"victory":
				if sfx != null:
					sfx.set_audio_state(SoundFX.AudioState.VICTORY)
				if not _end_overlay_shown:
					_pending_victory_overlay = true
			"defeat":
				if sfx != null:
					sfx.set_audio_state(SoundFX.AudioState.DEFEAT)
				if not _end_overlay_shown:
					_end_overlay_shown = true
					_show_defeat_overlay()


func _update_hud_and_bays() -> void:
	if session == null:
		return
	var pct: float = session.get_progress_ratio() * 100.0
	var pct_i: int = int(round(pct))
	if pct_i != _hud_last_pct:
		_hud_last_pct = pct_i
		if _progress_bar != null:
			_progress_bar.value = pct
		if _progress_pct_lbl != null:
			_progress_pct_lbl.text = "%d%%" % pct_i
	var reserved: int = session.get_reserved_slot_count()
	var active_collecting: int = 0
	for sl_a: Dictionary in session.slots:
		var ca: SandCollector = sl_a["collector"]
		if ca != null and ca.state == SandCollector.CollectorState.COLLECTING:
			active_collecting += 1
	if reserved != _hud_last_reserved or active_collecting != _hud_last_active_cols:
		_hud_last_reserved = reserved
		_hud_last_active_cols = active_collecting
		if _station_badge_lbl != null:
			if reserved >= PuzzleSession.STATION_SLOT_COUNT:
				_station_badge_lbl.text = "5/5 • Activa" if active_collecting > 0 else "5/5 • Llena"
				_station_badge_lbl.add_theme_color_override("font_color", Color("#C9660A") if active_collecting > 0 else AppConfig.CHERRY_RED)
			elif reserved == PuzzleSession.STATION_SLOT_COUNT - 1:
				_station_badge_lbl.text = "4/5 • ¡Última!"
				_station_badge_lbl.add_theme_color_override("font_color", Color("#C9660A"))
			else:
				_station_badge_lbl.text = "%d/5" % reserved
				_station_badge_lbl.add_theme_color_override("font_color", AppConfig.OCEAN_DEEP)

	# Dirty-cached 5-Bay Live Station Strip (differentiates Libre / En ruta / Recogiendo / Espera / Saliendo!)
	for pi: int in range(mini(_bay_strip_cards.size(), session.slots.size())):
		var psl: Dictionary = session.slots[pi]
		var p_state: int = int(psl["state"])
		var p_occ: String = str(psl["occupant_id"])
		var p_res: String = str(psl["reserved_by"])
		var p_col_ctrl: SandCollector = psl["collector"]
		var p_vid: String = p_occ if p_occ != "" else p_res
		var pv: VehicleSpec = session.find_vehicle(p_vid) if p_vid != "" else null
		var col_st: int = int(p_col_ctrl.state) if p_col_ctrl != null else -1
		var f_pct_chk: int = int(round(pv.get_fill_ratio() * 100.0)) if pv != null else -1
		var cid_chk: int = pv.color_id if pv != null else 0
		var on_pass: int = 1 if (pv != null and pv.loop_on_collect_pass) else 0
		var bay_sig: String = "%d|%d|%d|%d|%d|%d" % [p_state, cid_chk, f_pct_chk, col_st, 1 if p_occ != "" else 0, on_pass]
		if pi < _hud_bay_cache.size() and _hud_bay_cache[pi] == bay_sig:
			continue
		if pi < _hud_bay_cache.size():
			_hud_bay_cache[pi] = bay_sig

		var card_sb: StyleBoxFlat = _bay_strip_cards[pi].get_theme_stylebox("panel") as StyleBoxFlat
		var dot_sb: StyleBoxFlat = _bay_strip_dots[pi].get_theme_stylebox("panel") as StyleBoxFlat
		var bar_fill_sb: StyleBoxFlat = _bay_strip_bars[pi].get_theme_stylebox("fill") as StyleBoxFlat
		var blbl: Label = _bay_strip_lbls[pi]
		var bbar: ProgressBar = _bay_strip_bars[pi]

		if p_state == PuzzleSession.SlotState.RELEASING:
			if dot_sb != null:
				dot_sb.bg_color = Color("#1EC47C")
			if card_sb != null:
				card_sb.border_color = Color("#1EC47C")
				card_sb.bg_color = Color("#EAFFF4", 0.96)
			if bar_fill_sb != null:
				bar_fill_sb.bg_color = Color("#1EC47C")
			bbar.value = 100.0
			blbl.text = "✓ Sale"
			blbl.add_theme_color_override("font_color", Color("#14784B"))
		elif pv != null:
			var acc_c: Color = SandColorPalette.get_ui_accent_color(pv.color_id)
			if dot_sb != null:
				dot_sb.bg_color = acc_c
			if card_sb != null:
				card_sb.border_color = acc_c
				card_sb.bg_color = Color(1.0, 0.98, 0.93, 0.96)
			if bar_fill_sb != null:
				bar_fill_sb.bg_color = acc_c
			bbar.value = float(f_pct_chk)
			if p_occ == "":
				blbl.text = "→ %d" % (pi + 1)
				blbl.add_theme_color_override("font_color", acc_c.darkened(0.20))
			elif p_col_ctrl != null and p_col_ctrl.state == SandCollector.CollectorState.COLLECTING:
				blbl.text = "● %d%%" % f_pct_chk
				blbl.add_theme_color_override("font_color", Color("#14784B"))
			elif session.is_dynamic_station() and pv.is_looping_station() and not pv.loop_on_collect_pass:
				blbl.text = "↻ %d%%" % f_pct_chk
				blbl.add_theme_color_override("font_color", Color("#9B5E14"))
			elif p_col_ctrl != null and p_col_ctrl.state == SandCollector.CollectorState.WAITING_FOR_COLOR:
				blbl.text = "⏱ %d%%" % f_pct_chk if f_pct_chk > 0 else "⏱ Espera"
				blbl.add_theme_color_override("font_color", AppConfig.CHERRY_RED)
			else:
				blbl.text = "%d%%" % f_pct_chk
				blbl.add_theme_color_override("font_color", AppConfig.TEXT_DARK)
		else:
			if dot_sb != null:
				dot_sb.bg_color = Color("#E6D4B5")
			if card_sb != null:
				card_sb.border_color = Color("#C49458")
				card_sb.bg_color = Color(1.0, 0.98, 0.93, 0.95)
			bbar.value = 0.0
			blbl.text = "Libre"
			blbl.add_theme_color_override("font_color", AppConfig.TEXT_MUTED)

	if _is_pixel_mode():
		for lbl_b: PanelContainer in _bay_labels:
			if lbl_b != null and lbl_b.visible:
				lbl_b.visible = false
		return

	# Update 3D bay rim glow colors ONLY when in 3D Miniature mode
	for i: int in range(PuzzleSession.STATION_SLOT_COUNT):
		var sl: Dictionary = session.slots[i]
		var sl_state: int = int(sl["state"])
		var res_id: String = str(sl["reserved_by"])
		var occ_id: String = str(sl["occupant_id"])
		var col: SandCollector = sl["collector"]

		var v: VehicleSpec = session.find_vehicle(occ_id if occ_id != "" else res_id) if (occ_id != "" or res_id != "") else null
		if i < _bay_rim_meshes.size():
			var rim_mat: StandardMaterial3D = _bay_rim_meshes[i].material_override as StandardMaterial3D
			if rim_mat != null:
				if sl_state == PuzzleSession.SlotState.RELEASING:
					rim_mat.albedo_color = Color("#9BE0B2")
					rim_mat.emission_enabled = false
				elif v != null:
					var acc_c: Color = SandColorPalette.get_ui_accent_color(v.color_id)
					rim_mat.albedo_color = acc_c
					var is_collecting_now: bool = (col != null and col.state == SandCollector.CollectorState.COLLECTING)
					rim_mat.emission_enabled = is_collecting_now
					if is_collecting_now:
						rim_mat.emission = acc_c
						rim_mat.emission_energy_multiplier = 0.35 + 0.25 * sin(_ambient_time * 10.0)
				else:
					var idle_rim: Color = _current_theme.get("station_rim_idle", Color("#D4B483"))
					rim_mat.albedo_color = idle_rim
					rim_mat.emission_enabled = false

		if i < _bay_labels.size():
			# Dedicated 5-Bay Live Station Strip above the playfield displays all 5 bays, colors & % cleanly
			# without ever obstructing the vehicles or wooden loading dock below!
			_bay_labels[i].visible = false


func _build_pause_overlay() -> void:
	var sh: Dictionary = CozyCraftWidgets.create_modal_shell(
		_modal_root, "Pausa", Color("#1EA8D8"),
		func() -> void:
			sfx.play("tap_ok")
			close_pause(),
		sfx, 540.0
	)
	_pause_overlay = sh["backdrop"]
	_pause_card = sh["card"]
	var vb: VBoxContainer = sh["body"]

	_pause_subtitle_lbl = Label.new()
	_pause_subtitle_lbl.text = "Nivel 1 • Fresa de Verano"
	_pause_subtitle_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pause_subtitle_lbl.add_theme_font_size_override("font_size", 17)
	_pause_subtitle_lbl.add_theme_color_override("font_color", AppConfig.TEXT_MUTED)
	vb.add_child(_pause_subtitle_lbl)

	var cont_btn: Button = Button.new()
	cont_btn.text = "Continuar"
	cont_btn.icon = CozyIcons.get_icon("play", Color("#FFFFFF"), Color("#0B5C38"))
	cont_btn.add_theme_constant_override("icon_max_width", 30)
	cont_btn.add_theme_constant_override("h_separation", 10)
	cont_btn.custom_minimum_size = Vector2(0, 62)
	cont_btn.add_theme_font_size_override("font_size", 22)
	CozyCraftWidgets.style_candy_button(cont_btn, Color("#1EC47C"), Color("#FFFFFF"), 20, 7, sfx, true)
	cont_btn.pressed.connect(func() -> void:
		sfx.play("tap_ok")
		close_pause()
	)
	vb.add_child(cont_btn)

	var rest_btn: Button = Button.new()
	rest_btn.text = "Reiniciar Nivel"
	rest_btn.icon = CozyIcons.get_icon("restart", Color("#FFFFFF"), Color("#8F3810"))
	rest_btn.add_theme_constant_override("icon_max_width", 28)
	rest_btn.add_theme_constant_override("h_separation", 10)
	rest_btn.custom_minimum_size = Vector2(0, 56)
	rest_btn.add_theme_font_size_override("font_size", 19)
	CozyCraftWidgets.style_candy_button(rest_btn, Color("#FF844B"), Color("#FFFFFF"), 18, 6, sfx, true)
	rest_btn.pressed.connect(_on_restart_pressed)
	vb.add_child(rest_btn)

	var set_btn: Button = Button.new()
	set_btn.text = "Ajustes"
	set_btn.icon = CozyIcons.get_icon("settings", Color("#FFFFFF"), Color("#8C5506"))
	set_btn.add_theme_constant_override("icon_max_width", 28)
	set_btn.add_theme_constant_override("h_separation", 10)
	set_btn.custom_minimum_size = Vector2(0, 56)
	set_btn.add_theme_font_size_override("font_size", 19)
	CozyCraftWidgets.style_candy_button(set_btn, Color("#FFAE2B"), Color("#FFFFFF"), 18, 6, sfx, true)
	set_btn.pressed.connect(func() -> void:
		sfx.play("tap_ok")
		open_settings()
	)
	vb.add_child(set_btn)

	var map_btn: Button = Button.new()
	map_btn.text = "Mapa del Viaje"
	map_btn.icon = CozyIcons.get_icon("map", Color("#FFFFFF"), Color("#0B5070"))
	map_btn.add_theme_constant_override("icon_max_width", 28)
	map_btn.add_theme_constant_override("h_separation", 10)
	map_btn.custom_minimum_size = Vector2(0, 54)
	map_btn.add_theme_font_size_override("font_size", 18)
	CozyCraftWidgets.style_candy_button(map_btn, Color("#1EA8D8"), Color("#FFFFFF"), 18, 5, sfx, true)
	map_btn.pressed.connect(func() -> void:
		sfx.play("tap_ok")
		open_travel_map()
	)
	vb.add_child(map_btn)

	var home_btn: Button = Button.new()
	home_btn.text = "Menú Principal"
	home_btn.icon = CozyIcons.get_icon("home", Color("#FFFFFF"), Color("#5D2D8A"))
	home_btn.add_theme_constant_override("icon_max_width", 26)
	home_btn.add_theme_constant_override("h_separation", 10)
	home_btn.custom_minimum_size = Vector2(0, 50)
	home_btn.add_theme_font_size_override("font_size", 17)
	CozyCraftWidgets.style_candy_button(home_btn, Color("#984CEB"), Color("#FFFFFF"), 18, 5, sfx, true)
	home_btn.pressed.connect(_on_go_home)
	vb.add_child(home_btn)


func _build_victory_overlay() -> void:
	var sh: Dictionary = CozyCraftWidgets.create_modal_shell(
		_modal_root, "¡Nivel Completado!", Color("#1EC47C"),
		Callable(), sfx, 616.0, false
	)
	_victory_overlay = sh["backdrop"]
	_victory_card = sh["card"]
	# Rotating golden celebration sunbeams + sand confetti behind the dialog card!
	var burst_layer: Control = CozyCraftWidgets.create_victory_burst_layer()
	_victory_overlay.add_child(burst_layer)
	_victory_overlay.move_child(burst_layer, 0)

	var vb: VBoxContainer = sh["body"]
	vb.alignment = BoxContainer.ALIGNMENT_CENTER

	# 3 Arched Golden Trophy Stars (pop in sequentially on Victory!)
	var stars_row: HBoxContainer = HBoxContainer.new()
	stars_row.alignment = BoxContainer.ALIGNMENT_CENTER
	stars_row.add_theme_constant_override("separation", 12)
	vb.add_child(stars_row)
	_victory_stars.clear()
	for si: int in range(3):
		var st_ico: TextureRect = TextureRect.new()
		st_ico.texture = CozyIcons.get_icon("star_filled", Color("#FFD236"), Color("#9B5B08"))
		var sz: float = 72.0 if si == 1 else 56.0
		st_ico.custom_minimum_size = Vector2(sz, sz)
		st_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		stars_row.add_child(st_ico)
		_victory_stars.append(st_ico)

	_victory_subtitle_lbl = Label.new()
	_victory_subtitle_lbl.text = "Fresa de Verano • 100% arena recolectada"
	_victory_subtitle_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_victory_subtitle_lbl.add_theme_font_size_override("font_size", 16)
	_victory_subtitle_lbl.add_theme_color_override("font_color", AppConfig.TEXT_MUTED)
	vb.add_child(_victory_subtitle_lbl)

	# Side-by-side Camila Joyful Portrait + Completed Artwork Souvenir!
	var art_row: HBoxContainer = HBoxContainer.new()
	art_row.alignment = BoxContainer.ALIGNMENT_CENTER
	art_row.add_theme_constant_override("separation", 14)
	vb.add_child(art_row)

	var cam_frame: PanelContainer = _wrap_image_card(CAMILA_VICTORY_PATH, Vector2(204, 204), AppConfig.ACCENT_ROSE)
	art_row.add_child(cam_frame)

	var souv_frame: PanelContainer = PanelContainer.new()
	souv_frame.add_theme_stylebox_override("panel", AppConfig.make_panel_style(Color("#FFF9ED"), AppConfig.WOOD_FRAME, 18, 3, 6))
	var souv_vb: VBoxContainer = VBoxContainer.new()
	souv_vb.add_theme_constant_override("separation", 4)
	souv_frame.add_child(souv_vb)

	_victory_souvenir_rect = TextureRect.new()
	_victory_souvenir_rect.custom_minimum_size = Vector2(164, 164)
	_victory_souvenir_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_victory_souvenir_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_victory_souvenir_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	souv_vb.add_child(_victory_souvenir_rect)

	var souv_cap: Label = Label.new()
	souv_cap.text = "Recuerdo del Nivel"
	souv_cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	souv_cap.add_theme_font_size_override("font_size", 13)
	souv_cap.add_theme_color_override("font_color", AppConfig.TEXT_MUTED)
	souv_vb.add_child(souv_cap)
	art_row.add_child(souv_frame)

	_victory_reward_banner = PanelContainer.new()
	_victory_reward_banner.visible = false
	_victory_reward_banner.add_theme_stylebox_override(
		"panel",
		AppConfig.make_panel_style(Color("#FFF2CF"), AppConfig.ACCENT_PEACH, 14, 2, 10)
	)
	_victory_reward_lbl = Label.new()
	_victory_reward_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_victory_reward_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_victory_reward_lbl.add_theme_font_size_override("font_size", 15)
	_victory_reward_lbl.add_theme_color_override("font_color", AppConfig.TEXT_DARK)
	_victory_reward_banner.add_child(_victory_reward_lbl)
	vb.add_child(_victory_reward_banner)

	_victory_map_btn = Button.new()
	_victory_map_btn.text = "Continuar en el Mapa"
	_victory_map_btn.icon = CozyIcons.get_icon("map", Color("#FFFFFF"), Color("#0B5C38"))
	_victory_map_btn.add_theme_constant_override("icon_max_width", 30)
	_victory_map_btn.add_theme_constant_override("h_separation", 10)
	_victory_map_btn.custom_minimum_size = Vector2(0, 68)
	_victory_map_btn.add_theme_font_size_override("font_size", 24)
	CozyCraftWidgets.style_candy_button(_victory_map_btn, Color("#1EC47C"), Color("#FFFFFF"), 22, 8, sfx, true)
	_victory_map_btn.pressed.connect(func() -> void:
		sfx.play("tap_ok")
		if _is_pilot_mode:
			pilot_return_to_selector = true
			_on_go_home()
		else:
			open_travel_map()
	)
	vb.add_child(_victory_map_btn)

	var vic_nav_row: HBoxContainer = HBoxContainer.new()
	vic_nav_row.add_theme_constant_override("separation", 10)
	vb.add_child(vic_nav_row)

	_victory_next_btn = Button.new()
	_victory_next_btn.text = "Siguiente Nivel"
	_victory_next_btn.icon = CozyIcons.get_icon("play", Color("#FFFFFF"), Color("#0B5070"))
	_victory_next_btn.add_theme_constant_override("icon_max_width", 26)
	_victory_next_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_victory_next_btn.custom_minimum_size = Vector2(0, 56)
	_victory_next_btn.add_theme_font_size_override("font_size", 18)
	CozyCraftWidgets.style_candy_button(_victory_next_btn, Color("#1EA8D8"), Color("#FFFFFF"), 18, 6, sfx, true)
	_victory_next_btn.pressed.connect(_on_next_level_pressed)
	vic_nav_row.add_child(_victory_next_btn)

	var menu_btn: Button = Button.new()
	menu_btn.text = "Inicio"
	menu_btn.icon = CozyIcons.get_icon("home", Color("#FFFFFF"), Color("#5D2D8A"))
	menu_btn.add_theme_constant_override("icon_max_width", 24)
	menu_btn.custom_minimum_size = Vector2(138, 56)
	menu_btn.add_theme_font_size_override("font_size", 18)
	CozyCraftWidgets.style_candy_button(menu_btn, Color("#984CEB"), Color("#FFFFFF"), 18, 5, sfx, true)
	menu_btn.pressed.connect(_on_go_home)
	vic_nav_row.add_child(menu_btn)


func _build_defeat_overlay() -> void:
	var sh: Dictionary = CozyCraftWidgets.create_modal_shell(
		_modal_root, "¡Vaya, estación bloqueada!", Color("#FF7A59"),
		Callable(), sfx, 592.0, false
	)
	_defeat_overlay = sh["backdrop"]
	_defeat_card = sh["card"]
	var vb: VBoxContainer = sh["body"]
	vb.alignment = BoxContainer.ALIGNMENT_CENTER

	var cam_center: CenterContainer = CenterContainer.new()
	cam_center.add_child(_wrap_image_card(CAMILA_DEFEAT_PATH, Vector2(214, 214), AppConfig.ACCENT_PEACH))
	vb.add_child(cam_center)

	_defeat_msg_lbl = Label.new()
	_defeat_msg_lbl.text = "Los 5 espacios están ocupados y no queda arena visible para estos colores.\n¡Intenta liberar primero los colores del fondo!"
	_defeat_msg_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_defeat_msg_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_defeat_msg_lbl.add_theme_font_size_override("font_size", 16)
	_defeat_msg_lbl.add_theme_color_override("font_color", AppConfig.TEXT_DARK)
	vb.add_child(_defeat_msg_lbl)

	var retry_btn: Button = Button.new()
	retry_btn.text = "Reintentar Nivel"
	retry_btn.icon = CozyIcons.get_icon("restart", Color("#FFFFFF"), Color("#8F1436"))
	retry_btn.add_theme_constant_override("icon_max_width", 28)
	retry_btn.add_theme_constant_override("h_separation", 10)
	retry_btn.custom_minimum_size = Vector2(0, 64)
	retry_btn.add_theme_font_size_override("font_size", 22)
	CozyCraftWidgets.style_candy_button(retry_btn, Color("#F23B6A"), Color("#FFFFFF"), 22, 7, sfx, true)
	retry_btn.pressed.connect(_on_restart_pressed)
	vb.add_child(retry_btn)

	var retry_hint_btn: Button = Button.new()
	retry_hint_btn.text = "Reintentar con Pista inicial"
	retry_hint_btn.custom_minimum_size = Vector2(0, 50)
	retry_hint_btn.add_theme_font_size_override("font_size", 17)
	CozyCraftWidgets.style_candy_button(retry_hint_btn, Color("#F6B72B"), Color("#4B2806"), 18, 5, sfx, true)
	retry_hint_btn.pressed.connect(func() -> void:
		_pending_start_hint = true
		_on_restart_pressed()
	)
	vb.add_child(retry_hint_btn)

	var def_nav_row: HBoxContainer = HBoxContainer.new()
	def_nav_row.add_theme_constant_override("separation", 10)
	vb.add_child(def_nav_row)

	var def_map_btn: Button = Button.new()
	def_map_btn.text = "Mapa / Piloto"
	def_map_btn.icon = CozyIcons.get_icon("map", Color("#FFFFFF"), Color("#0B5070"))
	def_map_btn.add_theme_constant_override("icon_max_width", 24)
	def_map_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	def_map_btn.custom_minimum_size = Vector2(0, 52)
	def_map_btn.add_theme_font_size_override("font_size", 17)
	CozyCraftWidgets.style_candy_button(def_map_btn, Color("#1EA8D8"), Color("#FFFFFF"), 18, 5, sfx, true)
	def_map_btn.pressed.connect(func() -> void:
		sfx.play("tap_ok")
		if _is_pilot_mode:
			pilot_return_to_selector = true
			_on_go_home()
		else:
			open_travel_map()
	)
	def_nav_row.add_child(def_map_btn)

	var home_btn: Button = Button.new()
	home_btn.text = "Inicio"
	home_btn.custom_minimum_size = Vector2(130, 52)
	home_btn.add_theme_font_size_override("font_size", 17)
	CozyCraftWidgets.style_candy_button(home_btn, Color("#984CEB"), Color("#FFFFFF"), 18, 5, sfx, true)
	home_btn.pressed.connect(_on_go_home)
	def_nav_row.add_child(home_btn)


func _build_settings_overlay() -> void:
	var sh: Dictionary = CozyCraftWidgets.create_modal_shell(
		_modal_root, "Ajustes", Color("#FFAE2B"),
		func() -> void:
			sfx.play("tap_ok")
			close_settings(),
		sfx, 608.0
	)
	_settings_overlay = sh["backdrop"]
	_settings_card = sh["card"]
	var vb_outer: VBoxContainer = sh["body"]
	var set_scroll: ScrollContainer = ScrollContainer.new()
	set_scroll.custom_minimum_size = Vector2(0, 520)
	set_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb_outer.add_child(set_scroll)
	var vb: VBoxContainer = VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 12)
	set_scroll.add_child(vb)
	CozyTouchScroll.attach(set_scroll)

	var style_lbl: Label = Label.new()
	style_lbl.text = "Estilo Visual del Escenario"
	style_lbl.add_theme_font_size_override("font_size", 17)
	style_lbl.add_theme_color_override("font_color", AppConfig.TEXT_DARK)
	vb.add_child(style_lbl)

	var style_row: HBoxContainer = HBoxContainer.new()
	style_row.add_theme_constant_override("separation", 8)
	vb.add_child(style_row)
	_style_buttons.clear()
	for st_entry: Array in [["pixel_art_prototype", "Pixel Art Premium"], ["3d_miniature", "Miniatura 3D"]]:
		var sid: String = str(st_entry[0])
		var sb_btn: Button = Button.new()
		sb_btn.text = str(st_entry[1])
		sb_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sb_btn.custom_minimum_size = Vector2(0, 56)
		sb_btn.add_theme_font_size_override("font_size", 17)
		sb_btn.pressed.connect(func() -> void:
			sfx.play("tap_ok")
			set_visual_style(sid)
		)
		style_row.add_child(sb_btn)
		_style_buttons[sid] = sb_btn

	var dens_lbl: Label = Label.new()
	dens_lbl.text = "Densidad de Arena (reinicia el nivel actual al cambiar)"
	dens_lbl.add_theme_font_size_override("font_size", 15)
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
		db.custom_minimum_size = Vector2(0, 50)
		db.add_theme_font_size_override("font_size", 16)
		db.pressed.connect(_on_density_selected.bind(pid))
		dens_row.add_child(db)
		_density_buttons[pid] = db

	_density_info_lbl = Label.new()
	_density_info_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_density_info_lbl.add_theme_font_size_override("font_size", 14)
	_density_info_lbl.add_theme_color_override("font_color", AppConfig.TEXT_MUTED)
	vb.add_child(_density_info_lbl)

	var mus_lbl: Label = Label.new()
	mus_lbl.text = "Ambiente natural del destino (oleaje, brisa, nieve)"
	mus_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mus_lbl.add_theme_font_size_override("font_size", 16)
	vb.add_child(mus_lbl)

	_music_slider = HSlider.new()
	_music_slider.min_value = 0.0
	_music_slider.max_value = 1.0
	_music_slider.step = 0.05
	_music_slider.value_changed.connect(_on_music_changed)
	vb.add_child(_music_slider)

	var sfx_lbl: Label = Label.new()
	sfx_lbl.text = "Efectos de sonido (SFX)"
	sfx_lbl.add_theme_font_size_override("font_size", 16)
	vb.add_child(sfx_lbl)

	_sfx_slider = HSlider.new()
	_sfx_slider.min_value = 0.0
	_sfx_slider.max_value = 1.0
	_sfx_slider.step = 0.05
	_sfx_slider.value_changed.connect(_on_sfx_changed)
	vb.add_child(_sfx_slider)

	_vib_toggle = CheckButton.new()
	_vib_toggle.text = "Vibración táctil"
	_vib_toggle.icon = CozyIcons.get_icon("haptic", Color("#F25C7D"), Color("#5C1828"))
	_vib_toggle.add_theme_constant_override("icon_max_width", 26)
	_vib_toggle.add_theme_font_size_override("font_size", 18)
	_vib_toggle.toggled.connect(_on_vibration_toggled)
	vb.add_child(_vib_toggle)

	var resume_btn: Button = Button.new()
	resume_btn.text = "Continuar Partida"
	resume_btn.custom_minimum_size = Vector2(0, 58)
	resume_btn.add_theme_font_size_override("font_size", 21)
	CozyCraftWidgets.style_candy_button(resume_btn, Color("#1EC47C"), Color("#FFFFFF"), 18, 6, sfx, true)
	resume_btn.pressed.connect(func() -> void:
		sfx.play("tap_ok")
		close_settings()
	)
	vb.add_child(resume_btn)

	var row_btns: HBoxContainer = HBoxContainer.new()
	row_btns.add_theme_constant_override("separation", 10)
	vb.add_child(row_btns)

	var rest_btn: Button = Button.new()
	rest_btn.text = "Reiniciar"
	rest_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rest_btn.custom_minimum_size = Vector2(0, 50)
	CozyCraftWidgets.style_candy_button(rest_btn, Color("#FF844B"), Color("#FFFFFF"), 16, 5, sfx, true)
	rest_btn.pressed.connect(_on_restart_pressed)
	row_btns.add_child(rest_btn)

	var home_btn: Button = Button.new()
	home_btn.text = "Ir al Inicio"
	home_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	home_btn.custom_minimum_size = Vector2(0, 50)
	CozyCraftWidgets.style_candy_button(home_btn, Color("#1EA8D8"), Color("#FFFFFF"), 16, 5, sfx, true)
	home_btn.pressed.connect(_on_go_home)
	row_btns.add_child(home_btn)


func _show_victory_overlay() -> void:
	if session != null:
		session.paused = true
	if sfx != null:
		sfx.set_audio_state(SoundFX.AudioState.VICTORY)
	_just_won_level_num = _current_level_num
	sfx.play("victory")
	sfx.vibrate(45)

	if _victory_souvenir_rect != null and _initial_souvenir_texture != null:
		_victory_souvenir_rect.texture = _initial_souvenir_texture
	if _victory_subtitle_lbl != null:
		_victory_subtitle_lbl.text = "%s • %d granos recolectados" % [session.level_name, session.initial_total_particles]

	if _stream_overlay != null:
		var eq_cel: Dictionary = CosmeticInventory.get_equipped_item(save_manager, CosmeticCatalog.CAT_CELEBRATION)
		_stream_overlay.spawn_celebration_burst(size * 0.5, _rng, eq_cel)

	# M10.5 Pilot Mode Isolation: NEVER mutates campaign SaveManager, XP, achievements, or postcards!
	if _is_pilot_mode:
		_last_reward_bundle = _progression_observer.on_match_victory(null, {}, session, _current_level_data)
		_record_isolated_pilot_win(_current_level_data, _progression_observer.last_attempt_summary)
		if _victory_reward_banner != null and _victory_reward_lbl != null:
			_victory_reward_lbl.text = "Nivel piloto M10 completado (progreso aislado de la campaña oficial)."
			_victory_reward_banner.visible = true
		if _victory_map_btn != null:
			_victory_map_btn.text = "Volver al Piloto M10"
		if _victory_next_btn != null:
			_victory_next_btn.text = "Repetir Nivel"
		_present_victory_card()
		return

	var grants: Dictionary = save_manager.claim_level_victory(_current_level_num, LevelCatalog.LEVEL_COUNT)
	_last_reward_bundle = _progression_observer.on_match_victory(save_manager, grants, session, _current_level_data)

	var unlocked_pc_meta: Dictionary = {}
	if _victory_reward_banner != null and _victory_reward_lbl != null:
		var lines: Array[String] = []
		var new_pcs: Array = grants.get("new_postcards", [])
		for pc_id: Variant in new_pcs:
			var pc_meta: Dictionary = DestinationCatalog.get_postcard_for_level(_current_level_num)
			if not pc_meta.is_empty():
				unlocked_pc_meta = pc_meta
			var pc_title: String = str(pc_meta.get("title", str(pc_id)))
			lines.append("Postal del Viaje guardada: «%s»" % pc_title)
		var new_badges: Array = grants.get("new_badges", [])
		var cur_dest: Dictionary = DestinationCatalog.get_destination_for_level(_current_level_num)
		var cur_badge_name: String = str(cur_dest.get("chapter_badge_name", "Recuerdo del Capítulo"))
		for _b: Variant in new_badges:
			lines.append("Distintivo de Destino: %s" % cur_badge_name)
		if lines.is_empty():
			_victory_reward_banner.visible = false
		else:
			_victory_reward_lbl.text = "\n".join(lines)
			_victory_reward_banner.visible = true

	if _victory_map_btn != null:
		_victory_map_btn.text = "Continuar en el Mapa"
	if _victory_next_btn != null:
		if _current_level_num < LevelCatalog.LEVEL_COUNT:
			_victory_next_btn.text = "Siguiente: Nivel %d" % (_current_level_num + 1)
		else:
			_victory_next_btn.text = "¡Destino Completado! Mapa"
	_show_grouped_reward_toast(_last_reward_bundle)

	var is_grand_finale: bool = (_current_level_num == LevelCatalog.LEVEL_COUNT and _campaign_finale_modal != null)
	if not unlocked_pc_meta.is_empty() and _postcard_reveal_modal != null:
		var after_pc: Callable = func() -> void:
			if is_grand_finale:
				_campaign_finale_modal.show_campaign_finale(save_manager, _initial_souvenir_texture)
			else:
				open_travel_map()
		if _postcard_reveal_modal.confirmed_saved.is_connected(after_pc):
			_postcard_reveal_modal.confirmed_saved.disconnect(after_pc)
		_postcard_reveal_modal.confirmed_saved.connect(after_pc, CONNECT_ONE_SHOT)
		_postcard_reveal_modal.show_postcard_reveal(unlocked_pc_meta)
	elif is_grand_finale:
		_campaign_finale_modal.show_campaign_finale(save_manager, _initial_souvenir_texture)
	elif DisplayServer.get_name() == "headless" or not is_inside_tree():
		open_travel_map()
	else:
		var won_level_snapshot: int = _current_level_num
		var tw: Tween = create_tween()
		tw.tween_interval(0.45)
		tw.tween_callback(func() -> void:
			if session != null and session.state == PuzzleSession.SessionState.VICTORY and _current_level_num == won_level_snapshot:
				open_travel_map()
		)


func _present_victory_card() -> void:
	CozyUIAnimator.pop_in_modal(_victory_overlay, _victory_card)
	for si: int in range(_victory_stars.size()):
		CozyUIAnimator.bounce_pop(_victory_stars[si], 1.24, 0.14 + float(si) * 0.11)


func _show_defeat_overlay() -> void:
	if session != null:
		session.paused = true
	if sfx != null:
		sfx.set_audio_state(SoundFX.AudioState.DEFEAT)
	var d_reason: String = str(session.defeat_diagnosis.get("reason", "deadlock")) if session != null else "deadlock"
	if _is_pilot_mode:
		_progression_observer.on_match_defeat(null, d_reason)
	else:
		save_manager.record_defeat()
		_progression_observer.on_match_defeat(save_manager, d_reason)
	if _defeat_msg_lbl != null:
		_defeat_msg_lbl.text = _format_defeat_diagnosis(session.defeat_diagnosis if session != null else {})
	sfx.play("defeat")
	sfx.vibrate(65)
	CozyUIAnimator.pop_in_modal(_defeat_overlay, _defeat_card)


func _hide_all_modals() -> void:
	if _victory_overlay != null:
		_victory_overlay.visible = false
	if _defeat_overlay != null:
		_defeat_overlay.visible = false
	if _pause_overlay != null:
		_pause_overlay.visible = false
	if _settings_overlay != null:
		_settings_overlay.visible = false
	if _travel_map_overlay != null:
		_travel_map_overlay.visible = false
	if _travel_diary_view != null:
		_travel_diary_view.visible = false
	if _wardrobe_overlay != null:
		_wardrobe_overlay.visible = false
	if _postcard_reveal_modal != null:
		_postcard_reveal_modal.visible = false
	if _campaign_finale_modal != null:
		_campaign_finale_modal.visible = false


func _sync_settings_controls() -> void:
	if _music_slider != null:
		_music_slider.set_value_no_signal(save_manager.music_volume)
	if _sfx_slider != null:
		_sfx_slider.set_value_no_signal(save_manager.sfx_volume)
	if _vib_toggle != null:
		_vib_toggle.set_pressed_no_signal(save_manager.vibration_enabled)
	_refresh_density_buttons()
	_refresh_style_buttons()


func _refresh_style_buttons() -> void:
	var active_st: String = save_manager.visual_style if save_manager != null else "3d_miniature"
	for sid: String in _style_buttons.keys():
		var b: Button = _style_buttons[sid]
		if b != null:
			var is_sel: bool = (sid == active_st)
			var bg: Color = Color("#1EC47C") if is_sel else Color("#E9D7BC")
			var fg: Color = Color("#FFFFFF") if is_sel else AppConfig.TEXT_DARK
			CozyCraftWidgets.style_candy_button(b, bg, fg, 14, 5 if is_sel else 2, sfx, is_sel)


func _refresh_density_buttons() -> void:
	var active_id: String = save_manager.sand_density_profile if save_manager != null else GameFeelConfig.DEFAULT_DENSITY_PROFILE
	for prof: Dictionary in GameFeelConfig.get_density_profiles():
		var pid: String = str(prof["id"])
		var b: Button = _density_buttons.get(pid, null)
		if b != null:
			var is_sel: bool = (pid == active_id)
			var bg: Color = Color("#1EA8D8") if is_sel else Color("#E9D7BC")
			var fg: Color = Color("#FFFFFF") if is_sel else AppConfig.TEXT_DARK
			CozyCraftWidgets.style_candy_button(b, bg, fg, 14, 5 if is_sel else 2, sfx, is_sel)
	if _density_info_lbl != null:
		var ap: Dictionary = GameFeelConfig.get_density_profile(active_id)
		var rec_d: Dictionary = GameFeelConfig.get_recommended_density_profile()
		_density_info_lbl.text = "%s • %s\nSugerido aquí: %s (siempre editable)" % [
			str(ap["grid_label"]), str(ap["description"]), str(rec_d["label"])
		]


func _on_density_selected(profile_id: String) -> void:
	var norm: String = GameFeelConfig.normalize_density_profile(profile_id)
	if save_manager != null and save_manager.sand_density_profile != norm:
		save_manager.sand_density_profile = norm
		save_manager.save_data()
		_refresh_density_buttons()
		sfx.play("tap_ok")
		if _is_pilot_mode:
			load_pilot_level(_current_level_data)
		else:
			load_level(_current_level_num)


func _on_music_changed(val: float) -> void:
	save_manager.music_volume = val
	sfx.apply_settings(save_manager)
	save_manager.save_data()


func _on_sfx_changed(val: float) -> void:
	save_manager.sfx_volume = val
	sfx.apply_settings(save_manager)
	save_manager.save_data()
	sfx.play("tap_ok")


func _on_vibration_toggled(on: bool) -> void:
	save_manager.vibration_enabled = on
	sfx.apply_settings(save_manager)
	save_manager.save_data()
	if on:
		sfx.vibrate(25)


func _on_restart_pressed() -> void:
	if sfx != null:
		sfx.stop_all_sfx()
		sfx.play("tap_ok")
	if _is_pilot_mode:
		load_pilot_level(_current_level_data)
	else:
		load_level(_current_level_num)


func _on_next_level_pressed() -> void:
	if sfx != null:
		sfx.stop_all_sfx()
		sfx.play("tap_ok")
	if _is_pilot_mode:
		load_pilot_level(_current_level_data)
		return
	if _current_level_num < LevelCatalog.LEVEL_COUNT:
		load_level(_current_level_num + 1)
	else:
		_on_go_home()


func _on_go_home() -> void:
	if _progression_observer != null and session != null and session.state == PuzzleSession.SessionState.PLAYING:
		_progression_observer.on_attempt_abandoned("exited")
	if _is_pilot_mode:
		pilot_level_data = {}
	if sfx != null:
		sfx.set_audio_state(SoundFX.AudioState.TRANSITION)
	AppConfig.transition_to_scene(self, MAIN_MENU_SCENE)


func _on_speed_toggled(pressed: bool) -> void:
	if session != null:
		session.auto_fast_forward = pressed
	_sync_speed_button_style()
	if sfx != null:
		sfx.play("tap_ok")


func _sync_speed_button_style() -> void:
	if _speed_btn == null:
		return
	var on: bool = _speed_btn.button_pressed
	var bg: Color = Color("#1EA8D8") if on else Color("#E9D7BC")
	var fg: Color = Color("#FFFFFF") if on else AppConfig.TEXT_DARK
	CozyCraftWidgets.style_candy_button(_speed_btn, bg, fg, 10, 3 if on else 2, sfx, on)


func _on_hint_pressed() -> void:
	if session == null or session.state != PuzzleSession.SessionState.PLAYING:
		return
	var rec_id: String = _compute_tactical_hint_vehicle_id()
	if rec_id == "":
		_show_status_hint("Espera a que se libere una plaza en la estación")
		if sfx != null:
			sfx.play("tap_blocked")
		return
	_progression_observer.on_hint_used()
	if _is_pixel_mode() and _pixel_view != null:
		_pixel_view.set_hint_vehicle(rec_id)
	else:
		var v_node: StylizedVehicle3D = _vehicle_nodes.get(rec_id, null)
		if v_node != null:
			v_node.trigger_pop_feedback()
	var rv: VehicleSpec = session.find_vehicle(rec_id)
	var cname: String = AppConfig.get_color_name(rv.color_id) if rv != null else "recomendado"
	_show_status_hint("Pista: prueba enviar el vehículo %s resaltado" % cname)
	if sfx != null:
		sfx.play("tap_ok")


func _compute_tactical_hint_vehicle_id() -> String:
	if session == null or session.get_free_slot_count() <= 0:
		return ""
	var parked_specs: Array[VehicleSpec] = []
	for pv: VehicleSpec in session.vehicles:
		if pv.is_parked():
			parked_specs.append(pv)
	var bottom_counts: Dictionary = _count_bottom_accessible_colors()
	var best_id: String = ""
	var best_score: float = -1e9
	for v: VehicleSpec in parked_specs:
		var chk: Dictionary = VehicleBlocker.check_path(v, parked_specs, 18.0, 0.0)
		if bool(chk.get("blocked", true)):
			continue
		var sc: float = 0.0
		var bot_c: int = int(bottom_counts.get(v.color_id, 0))
		if bot_c > 0:
			sc += 200.0 + float(mini(bot_c, 600))
		# Reward unblocking parked vehicles whose color is currently needed at the bottom!
		var unblocked: int = 0
		for other: VehicleSpec in parked_specs:
			if other.id == v.id:
				continue
			var o_chk: Dictionary = VehicleBlocker.check_path(other, parked_specs, 18.0, 0.0)
			if bool(o_chk.get("blocked", false)) and str(o_chk.get("blocker_id", "")) == v.id:
				unblocked += 1
				if int(bottom_counts.get(other.color_id, 0)) > 0:
					sc += 95.0
				else:
					sc += 28.0
		sc += float(unblocked) * 12.0
		if sc > best_score:
			best_score = sc
			best_id = v.id
	return best_id


func _count_bottom_accessible_colors() -> Dictionary:
	var counts: Dictionary = {}
	if session == null or session.sim == null:
		return counts
	var sim_ref: SandSimulation = session.sim
	var b: int = session._border_thickness
	var y_top: int = maxi(b, sim_ref.height - b - maxi(6, 4 * session.sand_density_scale))
	var y_bot: int = sim_ref.height - b - 1
	for y: int in range(y_top, y_bot + 1):
		var row: int = y * sim_ref.width
		for x: int in range(b, sim_ref.width - b):
			var c: int = sim_ref.cells[row + x]
			if c >= 1 and c <= 6:
				counts[c] = int(counts.get(c, 0)) + 1
	return counts


func _show_combo_banner(combo_count: int, combo_tier: int) -> void:
	if _combo_banner_panel == null or _combo_banner_lbl == null:
		return
	var title: String = "×%d ¡Cadena!" % combo_count
	var bg_c: Color = Color("#FFF8E1", 0.96)
	var bd_c: Color = Color("#FFAE2B")
	var fg_c: Color = Color("#7C2D09")
	match combo_tier:
		3:
			title = "×%d ¡Gran Flujo!" % combo_count
			bg_c = Color("#FFF1D6", 0.97)
			bd_c = Color("#FF7A3D")
			fg_c = Color("#7D2206")
		4:
			title = "×%d ¡Cascada Dorada!" % combo_count
			bg_c = Color("#FFF0F5", 0.97)
			bd_c = Color("#F23B6A")
			fg_c = Color("#870F34")
		5:
			title = "×%d ¡MAESTRA DE ARENA!" % combo_count
			bg_c = Color("#F5EAFF", 0.98)
			bd_c = Color("#984CEB")
			fg_c = Color("#4B1580")
	_combo_banner_lbl.text = "★ " + title + " ★"
	_combo_banner_lbl.add_theme_color_override("font_color", fg_c)
	_combo_banner_panel.add_theme_stylebox_override("panel", AppConfig.make_panel_style(bg_c, bd_c, 22, 3, 8))
	_combo_banner_panel.visible = true
	_combo_banner_panel.modulate.a = 1.0
	_combo_banner_timer = 1.45 + float(combo_tier) * 0.15
	CozyUIAnimator.bounce_pop(_combo_banner_panel, 1.14 + float(combo_tier - 2) * 0.04, 0.0)


func _show_status_hint(text: String) -> void:
	if _status_hint_lbl == null:
		return
	_status_hint_lbl.text = text
	_status_hint_lbl.visible = true
	_status_hint_lbl.modulate.a = 1.0
	_status_hint_timer = 2.4


func _format_defeat_diagnosis(diag: Dictionary) -> String:
	var reason: String = str(diag.get("reason", ""))
	var slot_cols: Array = diag.get("station_colors", [])
	var bot_cols: Array = diag.get("accessible_colors", [])
	var slot_names: Array[String] = []
	for sc: Variant in slot_cols:
		var nm: String = AppConfig.get_color_name(int(sc))
		if not slot_names.has(nm):
			slot_names.append(nm)
	var bot_names: Array[String] = []
	for bc: Variant in bot_cols:
		var bnm: String = AppConfig.get_color_name(int(bc))
		if not bot_names.has(bnm):
			bot_names.append(bnm)
	if reason == "deadlock_sealed_floor" or bool(diag.get("sealed_floor", false)):
		if not slot_names.is_empty() and not bot_names.is_empty():
			return "Las 5 plazas tienen %s, pero la base de la arena está sellada por %s.\n¡Reserva al menos una plaza para abrir la capa inferior!" % [", ".join(slot_names), ", ".join(bot_names)]
	elif reason == "deadlock_full_cycle_inaccessible":
		if not slot_names.is_empty():
			return "Las 5 plazas (%s) completaron una vuelta entera al Paseo sin alcanzar arena de su color.\n¡Abre paso primero a los colores visibles en la base!" % ", ".join(slot_names)
	return "Los 5 espacios están ocupados y ningún vehículo puede extraer arena accesible.\n¡Intenta liberar primero los colores del fondo!"


func _record_isolated_pilot_win(level_data: Dictionary, attempt_summary: Dictionary) -> void:
	var pid: String = str(level_data.get("level_id", ""))
	if pid == "":
		return
	var path: String = "user://cozy_sand_m10_pilot.json"
	var data: Dictionary = {"completed": {}, "attempts": 0}
	if FileAccess.file_exists(path):
		var f: FileAccess = FileAccess.open(path, FileAccess.READ)
		if f != null:
			var parsed: Variant = JSON.parse_string(f.get_as_text())
			f.close()
			if parsed is Dictionary:
				data = parsed as Dictionary
	var completed: Dictionary = data.get("completed", {})
	var prev: Dictionary = completed.get(pid, {})
	completed[pid] = {
		"wins": int(prev.get("wins", 0)) + 1,
		"best_active_sec": minf(float(prev.get("best_active_sec", 99999.0)), float(attempt_summary.get("active_elapsed_sec", 0.0))),
		"best_combo": maxi(int(prev.get("best_combo", 0)), int(attempt_summary.get("combo_max", 0))),
	}
	data["completed"] = completed
	data["attempts"] = int(data.get("attempts", 0)) + 1
	var tmp: String = path + ".tmp"
	var wf: FileAccess = FileAccess.open(tmp, FileAccess.WRITE)
	if wf != null:
		wf.store_string(JSON.stringify(data, "\t"))
		wf.close()
		DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(path))


func _make_modal_backdrop(tint: Color) -> ColorRect:
	var bg: ColorRect = ColorRect.new()
	bg.color = tint
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.visible = false
	add_child(bg)
	return bg


func _make_modal_card(parent: Control, border_col: Color) -> PanelContainer:
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	parent.add_child(center)

	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(600, 0)
	card.add_theme_stylebox_override(
		"panel",
		AppConfig.make_panel_style(AppConfig.SURFACE_CARD, border_col, 26, 4, 22)
	)
	center.add_child(card)
	return card


func _wrap_image_card(res_path: String, img_size: Vector2, rim: Color) -> PanelContainer:
	var frame: PanelContainer = PanelContainer.new()
	frame.add_theme_stylebox_override("panel", AppConfig.make_panel_style(Color("#FFF7E6"), rim, 20, 3, 6))
	var tr: TextureRect = TextureRect.new()
	tr.custom_minimum_size = img_size
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var tex: Texture2D = load(res_path) as Texture2D
	if tex != null:
		tr.texture = tex
	frame.add_child(tr)
	return frame


func _render_souvenir_texture(sim: SandSimulation) -> ImageTexture:
	## Fast stride-sampled 96x96 souvenir thumbnail (<1.5ms even on Ultra 3x3 — zero SandRenderer churn!).
	var stride: int = maxi(1, session.sand_density_scale if session != null else 1)
	var out_w: int = maxi(1, sim.width / stride)
	var out_h: int = maxi(1, sim.height / stride)
	var buf: PackedByteArray = PackedByteArray()
	buf.resize(out_w * out_h * 4)
	var pal: Dictionary = AppConfig.get_palette()
	var lut_r: PackedByteArray = PackedByteArray(); lut_r.resize(256)
	var lut_g: PackedByteArray = PackedByteArray(); lut_g.resize(256)
	var lut_b: PackedByteArray = PackedByteArray(); lut_b.resize(256)
	for cid: int in range(256):
		var c: Color = pal.get(cid, Color("#F6EFE2"))
		lut_r[cid] = int(round(c.r * 255.0))
		lut_g[cid] = int(round(c.g * 255.0))
		lut_b[cid] = int(round(c.b * 255.0))
	var cells: PackedByteArray = sim.cells
	var sw: int = sim.width
	var dst_i: int = 0
	for oy: int in range(out_h):
		var srow: int = (oy * stride) * sw
		for ox: int in range(out_w):
			var cid2: int = cells[srow + ox * stride]
			buf[dst_i] = lut_r[cid2]
			buf[dst_i + 1] = lut_g[cid2]
			buf[dst_i + 2] = lut_b[cid2]
			buf[dst_i + 3] = 255
			dst_i += 4
	var img: Image = Image.create_from_data(out_w, out_h, false, Image.FORMAT_RGBA8, buf)
	return ImageTexture.create_from_image(img)


func _mat(col: Color, rough: float) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	return m


func _add_3d_box(parent: Node3D, box_size: Vector3, pos: Vector3, mat: StandardMaterial3D, shadow: bool) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = box_size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


class _DestinationBackdrop:
	extends Control

	var _sky_top: Color = Color("#46C6F4")
	var _sky_mid: Color = Color("#24B8CA")
	var _horizon: Color = Color("#DDF7F5")
	var _ground: Color = Color("#F5CE7E")
	var _ground_deep: Color = Color("#E4B35B")
	var _kind: String = "coastal_glints"
	var _p_col: Color = Color(1.0, 0.98, 0.84, 0.55)
	var _t: float = 0.0
	var _grad_tex: ImageTexture = null
	var _pixel_mode: bool = false
	var _biome_key: String = "beach"

	func set_pixel_art_mode(enabled: bool, prop_style: String) -> void:
		_pixel_mode = enabled
		_biome_key = PixelBiomeAtlas.normalize_biome_key(prop_style)
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if enabled else CanvasItem.TEXTURE_FILTER_LINEAR
		queue_redraw()

	func apply_theme(th: Dictionary) -> void:
		_sky_top = th.get("backdrop_sky_top", _sky_top)
		_sky_mid = th.get("backdrop_sky_mid", _sky_mid)
		_horizon = th.get("backdrop_horizon", _horizon)
		_ground = th.get("backdrop_ground", _ground)
		_ground_deep = th.get("backdrop_ground_deep", _ground_deep)
		_kind = str(th.get("ambient_particle_kind", "coastal_glints"))
		_p_col = th.get("ambient_particle_color", _p_col)
		_biome_key = PixelBiomeAtlas.normalize_biome_key(str(th.get("prop_style", "beach")))
		_bake_gradient_texture()
		queue_redraw()

	func _bake_gradient_texture() -> void:
		var gh: int = 128
		var img: Image = Image.create(1, gh, false, Image.FORMAT_RGBA8)
		for y: int in range(gh):
			var t0: float = float(y) / float(gh - 1)
			var col: Color
			if t0 < 0.24:
				col = _sky_top.lerp(_sky_mid, t0 / 0.24)
			elif t0 < 0.42:
				col = _sky_mid.lerp(_horizon, (t0 - 0.24) / 0.18)
			elif t0 < 0.65:
				col = _horizon.lerp(_ground, (t0 - 0.42) / 0.23)
			else:
				col = _ground.lerp(_ground_deep, (t0 - 0.65) / 0.35)
			img.set_pixel(0, y, col)
		_grad_tex = ImageTexture.create_from_image(img)

	func step_ambient(delta: float) -> void:
		var prev: float = _t
		_t += delta
		if int(_t * 15.0) != int(prev * 15.0):
			queue_redraw()

	func _draw() -> void:
		var r: Rect2 = Rect2(Vector2.ZERO, size)
		if _pixel_mode:
			# Unified 16-bit Pixel Art Premium upper vista seamlessly joining the lower playfield!
			var split_y: float = r.size.y * 0.46
			var vista: ImageTexture = PixelBiomeAtlas.get_upper_pixel_vista(_biome_key)
			if vista != null:
				draw_texture_rect(vista, Rect2(0.0, 0.0, r.size.x, split_y), false)
			var bp: Dictionary = PixelBiomeAtlas.get_biome_frame_palette(_biome_key)
			draw_rect(Rect2(0.0, split_y - 2.0, r.size.x, r.size.y - split_y + 4.0), bp["playfield_outer"])
			# Crisp animated pixel atmospheric accents flanking the sand frame (never behind sand!)
			match _biome_key:
				"forest":
					for k: int in range(10):
						var fx: float = (0.04 + 0.07 * float(k % 2)) * r.size.x if k < 5 else (0.87 + 0.07 * float(k % 2)) * r.size.x
						var fy: float = 96.0 + float(k % 5) * 76.0 + sin(_t * 1.4 + float(k)) * 10.0
						var alpha: float = 0.35 + 0.55 * (0.5 + 0.5 * sin(_t * 2.4 + float(k) * 1.3))
						draw_rect(Rect2(fx - 4.0, fy - 4.0, 8.0, 8.0), Color(1.0, 0.92, 0.42, alpha * 0.28))
						draw_rect(Rect2(fx - 2.0, fy - 2.0, 4.0, 4.0), Color(1.0, 0.98, 0.72, alpha))
				"sakura":
					for pk: int in range(12):
						var px: float = (0.03 + 0.08 * float(pk % 2)) * r.size.x if pk < 6 else (0.87 + 0.08 * float(pk % 2)) * r.size.x
						var py: float = fposmod(84.0 + float(pk) * 62.0 + _t * 22.0, split_y - 24.0) + 24.0
						draw_rect(Rect2(px + sin(_t * 1.6 + float(pk)) * 6.0, py, 6.0, 4.0), Color("#FFB8D4", 0.85))
				"candy":
					for ck: int in range(10):
						var cx: float = (0.04 + 0.07 * float(ck % 2)) * r.size.x if ck < 5 else (0.88 + 0.07 * float(ck % 2)) * r.size.x
						var cy: float = 104.0 + float(ck % 5) * 68.0 + cos(_t * 1.8 + float(ck)) * 8.0
						var ca: float = 0.40 + 0.50 * (0.5 + 0.5 * sin(_t * 2.9 + float(ck)))
						draw_rect(Rect2(cx, cy, 5.0, 5.0), Color("#FFF4A8", ca))
				"alps":
					for sk: int in range(16):
						var sx: float = (0.03 + 0.08 * float(sk % 2)) * r.size.x if sk < 8 else (0.86 + 0.08 * float(sk % 2)) * r.size.x
						var sy: float = fposmod(40.0 + float(sk) * 44.0 + _t * 28.0, split_y - 16.0) + 16.0
						draw_rect(Rect2(sx + sin(_t + float(sk)) * 5.0, sy, 4.0, 4.0), Color(1.0, 1.0, 1.0, 0.85))
				"sunflower":
					for gk: int in range(12):
						var gx: float = (0.03 + 0.08 * float(gk % 2)) * r.size.x if gk < 6 else (0.86 + 0.08 * float(gk % 2)) * r.size.x
						var gy: float = 80.0 + float(gk % 6) * 58.0 + sin(_t * 1.5 + float(gk)) * 9.0
						var ga: float = 0.40 + 0.50 * (0.5 + 0.5 * sin(_t * 2.5 + float(gk)))
						draw_rect(Rect2(gx, gy, 5.0, 5.0), Color("#FFE24A", ga))
				"oasis":
					for ok: int in range(10):
						var ox: float = (0.03 + 0.07 * float(ok % 2)) * r.size.x if ok < 5 else (0.87 + 0.07 * float(ok % 2)) * r.size.x
						var oy: float = 96.0 + float(ok % 5) * 66.0 + cos(_t * 1.3 + float(ok)) * 7.0
						draw_rect(Rect2(ox + sin(_t * 1.8 + float(ok)) * 6.0, oy, 8.0, 3.0), Color("#FFF0A6", 0.70))
				"lanterns":
					for lk: int in range(10):
						var lx: float = (0.04 + 0.07 * float(lk % 2)) * r.size.x if lk < 5 else (0.87 + 0.07 * float(lk % 2)) * r.size.x
						var ly: float = fposmod(split_y - 24.0 - (float(lk) * 54.0 + _t * 18.0), split_y - 36.0) + 24.0
						var la: float = 0.48 + 0.42 * (0.5 + 0.5 * sin(_t * 2.6 + float(lk)))
						draw_rect(Rect2(lx - 2.0, ly - 2.0, 10.0, 10.0), Color(1.0, 0.76, 0.28, la * 0.28))
						draw_rect(Rect2(lx, ly, 6.0, 7.0), Color("#FFD266", la))
				"clouds":
					for ck2: int in range(8):
						var cx2: float = (0.03 if ck2 < 4 else 0.86) * r.size.x + sin(_t * 0.7 + float(ck2)) * 10.0
						var cy2: float = 92.0 + float(ck2 % 4) * 76.0
						draw_rect(Rect2(cx2, cy2, 18.0, 5.0), Color(1.0, 1.0, 1.0, 0.72))
				"home":
					for hk: int in range(10):
						var hx: float = (0.04 + 0.07 * float(hk % 2)) * r.size.x if hk < 5 else (0.87 + 0.07 * float(hk % 2)) * r.size.x
						var hy: float = 88.0 + float(hk % 5) * 68.0 + sin(_t * 1.4 + float(hk)) * 9.0
						var ha: float = 0.42 + 0.50 * (0.5 + 0.5 * sin(_t * 2.6 + float(hk)))
						draw_rect(Rect2(hx, hy, 5.0, 5.0), Color("#FF748C", ha) if hk % 2 == 0 else Color("#FFE684", ha))
				_:
					var drift_p: float = sin(_t * 0.45) * 8.0
					for wk: int in range(6):
						var wx: float = (0.04 if wk < 3 else 0.88) * r.size.x + drift_p
						var wy: float = 285.0 + float(wk % 3) * 38.0
						draw_rect(Rect2(wx, wy, 14.0, 4.0), Color(0.95, 1.0, 1.0, 0.65))
			return

		if _grad_tex == null:
			_bake_gradient_texture()
		draw_texture_rect(_grad_tex, r, false)

		if _kind == "fireflies":
			draw_circle(Vector2(r.size.x * 0.88, 92.0), 54.0, Color(1.0, 0.96, 0.72, 0.16))
			draw_circle(Vector2(r.size.x * 0.88, 92.0), 28.0, Color(1.0, 0.95, 0.75, 0.30))
			for k: int in range(10):
				var fx: float = (0.06 + 0.08 * float(k % 2)) * r.size.x if k < 5 else (0.86 + 0.08 * float(k % 2)) * r.size.x
				var fy: float = 95.0 + float(k % 5) * 82.0 + sin(_t * 1.4 + float(k)) * 12.0
				var alpha: float = 0.35 + 0.45 * (0.5 + 0.5 * sin(_t * 2.4 + float(k) * 1.3))
				draw_circle(Vector2(fx, fy), 9.0, Color(_p_col.r, _p_col.g, _p_col.b, alpha * 0.30))
				draw_circle(Vector2(fx, fy), 3.6, Color(_p_col.r, _p_col.g, _p_col.b, alpha))
		else:
			var drift: float = sin(_t * 0.35) * 12.0
			draw_circle(Vector2(r.size.x * 0.88, 84.0), 58.0, Color(1.0, 0.96, 0.70, 0.24))
			var cloud: Color = Color(1.0, 1.0, 1.0, 0.30)
			draw_circle(Vector2(r.size.x * 0.12 + drift, 66.0), 42.0, cloud)
			draw_circle(Vector2(r.size.x * 0.20 + drift, 56.0), 48.0, cloud)
			draw_circle(Vector2(r.size.x * 0.84 - drift * 0.7, 78.0), 44.0, cloud)
			draw_circle(Vector2(r.size.x * 0.92 - drift * 0.7, 70.0), 34.0, cloud)


class _SandStreamCanvas:
	extends Control

	## Zero-allocation pooled particle canvas using parallel Packed*Arrays + O(1) swap-remove.
	## Eliminates per-frame Dictionary & Array GC churn and halves GPU CanvasItem draw calls!
	const MAX_PARTICLES: int = GameFeelConfig.STREAM_MAX_PARTICLES
	var _count: int = 0
	var _kind: PackedInt32Array = PackedInt32Array()
	var _p0: PackedVector2Array = PackedVector2Array()
	var _p1: PackedVector2Array = PackedVector2Array()
	var _p2: PackedVector2Array = PackedVector2Array()
	var _t: PackedFloat32Array = PackedFloat32Array()
	var _dur: PackedFloat32Array = PackedFloat32Array()
	var _r: PackedFloat32Array = PackedFloat32Array()
	var _col: PackedColorArray = PackedColorArray()
	var _shape: PackedInt32Array = PackedInt32Array()

	func _init() -> void:
		_kind.resize(MAX_PARTICLES)
		_p0.resize(MAX_PARTICLES)
		_p1.resize(MAX_PARTICLES)
		_p2.resize(MAX_PARTICLES)
		_t.resize(MAX_PARTICLES)
		_dur.resize(MAX_PARTICLES)
		_r.resize(MAX_PARTICLES)
		_col.resize(MAX_PARTICLES)
		_shape.resize(MAX_PARTICLES)

	static func _shape_code(shape_name: String) -> int:
		match shape_name:
			"petals", "leaves":
				return 1
			"stars", "gold_sparkles":
				return 2
			"bubbles", "fireflies":
				return 3
			"snowflakes":
				return 4
			_:
				return 0

	func clear_particles() -> void:
		if _count > 0:
			_count = 0
			queue_redraw()

	func has_active_sand_grains() -> bool:
		for i: int in range(_count):
			if _kind[i] == 0:
				return true
		return false

	func spawn_grain(start_pt: Vector2, end_pt: Vector2, col: Color, rng: RandomNumberGenerator, size_scale: float = 1.0) -> void:
		if _count >= MAX_PARTICLES:
			return
		var i: int = _count
		_count += 1
		var mid: Vector2 = (start_pt + end_pt) * 0.5 + Vector2(rng.randf_range(-18.0, 18.0), -22.0)
		_kind[i] = 0
		_p0[i] = start_pt + Vector2(rng.randf_range(-4.0, 4.0), 0.0)
		_p1[i] = mid
		_p2[i] = end_pt + Vector2(rng.randf_range(-9.0, 9.0), rng.randf_range(-4.0, 4.0))
		_t[i] = 0.0
		_dur[i] = rng.randf_range(0.21, 0.31)
		_r[i] = rng.randf_range(3.0, 4.8) * size_scale
		_col[i] = col

	func spawn_dust_puff(pt: Vector2, col: Color, rng: RandomNumberGenerator, shape_name: String = "dust") -> void:
		if _count >= MAX_PARTICLES:
			return
		var i: int = _count
		_count += 1
		var ang: float = rng.randf_range(0.0, TAU)
		var spd: float = rng.randf_range(18.0, 58.0)
		_kind[i] = 2
		_p0[i] = pt + Vector2(rng.randf_range(-4.0, 4.0), rng.randf_range(-3.0, 3.0))
		_p1[i] = Vector2(cos(ang), sin(ang)) * spd
		_t[i] = 0.0
		_dur[i] = rng.randf_range(0.18, 0.30)
		_r[i] = rng.randf_range(3.5, 6.8)
		_col[i] = col
		_shape[i] = _shape_code(shape_name)

	func spawn_dash_streak(p_start: Vector2, p_end: Vector2, col: Color, rng: RandomNumberGenerator) -> void:
		if _count >= MAX_PARTICLES:
			return
		var i: int = _count
		_count += 1
		var jitter: Vector2 = Vector2(rng.randf_range(-6.0, 6.0), rng.randf_range(-4.0, 4.0))
		_kind[i] = 3
		_p0[i] = p_start + jitter
		_p2[i] = p_end + jitter
		_t[i] = 0.0
		_dur[i] = 0.14
		_r[i] = rng.randf_range(2.2, 3.6)
		_col[i] = col

	func spawn_combo_burst(center: Vector2, tier: int, accent_col: Color, rng: RandomNumberGenerator) -> void:
		## 5-tier non-blocking combo visual feedback (M10.3): expanding ring(s) + star shower!
		var t_clamped: int = clampi(tier, 1, GameFeelConfig.COMBO_MAX_TIER)
		var ring_count: int = 1 if t_clamped < 4 else 2
		for rc: int in range(ring_count):
			if _count >= MAX_PARTICLES:
				break
			var ri: int = _count
			_count += 1
			_kind[ri] = 4
			_p0[ri] = center
			_t[ri] = 0.0
			_dur[ri] = 0.34 + float(t_clamped) * 0.05 + float(rc) * 0.10
			_r[ri] = 28.0 + float(t_clamped) * 14.0 + float(rc) * 18.0
			_col[ri] = Color("#FFD54A") if (t_clamped >= 4 and rc == 1) else accent_col
			_shape[ri] = 0
		var star_count: int = 4 + t_clamped * 4
		for _s: int in range(star_count):
			if _count >= MAX_PARTICLES:
				break
			var si: int = _count
			_count += 1
			var ang: float = rng.randf_range(0.0, TAU)
			var spd: float = rng.randf_range(45.0, 115.0 + float(t_clamped) * 32.0)
			_kind[si] = 2
			_p0[si] = center + Vector2(rng.randf_range(-8.0, 8.0), rng.randf_range(-8.0, 8.0))
			_p1[si] = Vector2(cos(ang), sin(ang)) * spd
			_t[si] = 0.0
			_dur[si] = rng.randf_range(0.28, 0.48 + float(t_clamped) * 0.04)
			_r[si] = rng.randf_range(3.6, 5.4 + float(t_clamped) * 0.5)
			_col[si] = Color("#FFF199") if (rng.randf() < 0.45) else accent_col.lightened(0.25)
			_shape[si] = 2

	func spawn_celebration_burst(center: Vector2, rng: RandomNumberGenerator, cel_meta: Dictionary = {}) -> void:
		var cols: Array = cel_meta.get("colors", [
			AppConfig.ACCENT_ROSE, AppConfig.ACCENT_LEMON, AppConfig.ACCENT_SKY,
			AppConfig.ACCENT_MINT, AppConfig.ACCENT_PEACH, AppConfig.ACCENT_LAVENDER,
		])
		if cols.is_empty():
			cols = [AppConfig.ACCENT_ROSE, AppConfig.ACCENT_LEMON, AppConfig.ACCENT_SKY]
		var scode: int = _shape_code(str(cel_meta.get("shape", "confetti")))
		for _k: int in range(64):
			if _count >= MAX_PARTICLES:
				break
			var i: int = _count
			_count += 1
			var ang: float = rng.randf_range(0.0, TAU)
			var spd: float = rng.randf_range(120.0, 420.0)
			_kind[i] = 1
			_p0[i] = center
			_p1[i] = Vector2(cos(ang), sin(ang)) * spd + Vector2(0.0, -140.0)
			_t[i] = 0.0
			_dur[i] = rng.randf_range(0.75, 1.45)
			_r[i] = rng.randf_range(4.0, 7.5)
			_col[i] = cols[rng.randi_range(0, cols.size() - 1)]
			_shape[i] = scode

	func step_particles(delta: float) -> void:
		if _count == 0:
			return
		var i: int = 0
		var drag: float = 1.0 - minf(0.85, delta * 6.5)
		while i < _count:
			var nt: float = _t[i] + delta
			if nt >= _dur[i]:
				_count -= 1
				if i < _count:
					_kind[i] = _kind[_count]
					_p0[i] = _p0[_count]
					_p1[i] = _p1[_count]
					_p2[i] = _p2[_count]
					_t[i] = _t[_count]
					_dur[i] = _dur[_count]
					_r[i] = _r[_count]
					_col[i] = _col[_count]
					_shape[i] = _shape[_count]
				continue
			_t[i] = nt
			var k: int = _kind[i]
			if k == 1:
				var vel: Vector2 = _p1[i]
				vel.y += 420.0 * delta
				_p1[i] = vel
				_p0[i] = _p0[i] + vel * delta
			elif k == 2:
				var dvel: Vector2 = _p1[i] * drag
				_p1[i] = dvel
				_p0[i] = _p0[i] + dvel * delta
			i += 1
		queue_redraw()

	func _draw() -> void:
		for i: int in range(_count):
			var u: float = clampf(_t[i] / maxf(0.01, _dur[i]), 0.0, 1.0)
			var col: Color = _col[i]
			var kind: int = _kind[i]
			if kind == 0:
				var inv: float = 1.0 - u
				var p0: Vector2 = _p0[i]
				var p1: Vector2 = _p1[i]
				var p2: Vector2 = _p2[i]
				var pos: Vector2 = (inv * inv) * p0 + (2.0 * inv * u) * p1 + (u * u) * p2
				var r: float = _r[i] * (1.0 - 0.18 * u)
				var u_prev: float = maxf(0.0, u - 0.10)
				var inv_p: float = 1.0 - u_prev
				var prev_pos: Vector2 = (inv_p * inv_p) * p0 + (2.0 * inv_p * u_prev) * p1 + (u_prev * u_prev) * p2
				# Continuous tapered silky sand ribbon + crisp pixel-art grain core (2x fewer draw calls!)
				draw_line(prev_pos, pos, Color(col.r, col.g, col.b, 0.56), r * 1.35)
				draw_rect(Rect2(pos.x - r, pos.y - r, r * 2.0, r * 2.0), col)
				if u > 0.86:
					var sp_a: float = (1.0 - u) / 0.14
					var sr: float = r * 1.8 * sp_a
					draw_rect(Rect2(p2.x - sr, p2.y - sr * 0.6, sr * 2.0, sr * 1.2), Color(1.0, 0.98, 0.86, 0.60 * sp_a))
			elif kind == 2:
				var fade: float = (1.0 - u) * (1.0 - u)
				var pr: float = _r[i] * (0.65 + 0.85 * u)
				_draw_shaped_fx(_p0[i], pr, Color(col.r, col.g, col.b, 0.72 * fade), _shape[i])
			elif kind == 3:
				var fade_s: float = 1.0 - u
				draw_line(_p0[i], _p2[i], Color(col.r, col.g, col.b, 0.42 * fade_s), _r[i] * fade_s)
			elif kind == 4:
				var ease_out: float = 1.0 - (1.0 - u) * (1.0 - u)
				var cur_rad: float = 8.0 + _r[i] * ease_out
				var fade_r: float = (1.0 - u) * (1.0 - u)
				draw_arc(_p0[i], cur_rad, 0.0, TAU, 24, Color(col.r, col.g, col.b, 0.85 * fade_r), 3.6 * (1.0 - 0.55 * u))
			else:
				col.a = 1.0 - u
				_draw_shaped_fx(_p0[i], _r[i], col, _shape[i])

	func _draw_shaped_fx(pt: Vector2, rad: float, c: Color, scode: int) -> void:
		match scode:
			1:
				# Petal / Leaf silhouette
				draw_rect(Rect2(pt.x - rad * 1.15, pt.y - rad * 0.60, rad * 2.30, rad * 1.20), c)
				draw_rect(Rect2(pt.x - rad * 0.55, pt.y - rad * 0.90, rad * 1.10, rad * 0.55), c.lightened(0.22))
			2:
				# 4-point star / golden sparkle
				draw_rect(Rect2(pt.x - rad * 0.35, pt.y - rad * 1.25, rad * 0.70, rad * 2.50), c)
				draw_rect(Rect2(pt.x - rad * 1.25, pt.y - rad * 0.35, rad * 2.50, rad * 0.70), c)
			3:
				# Bubble / Firefly glowing orb
				draw_circle(pt, rad * 0.95, Color(c.r, c.g, c.b, c.a * 0.45))
				draw_arc(pt, rad * 0.95, 0.0, TAU, 10, c, 1.4)
			4:
				# Snowflake crystal cross
				draw_line(pt - Vector2(rad, 0.0), pt + Vector2(rad, 0.0), c, 1.6)
				draw_line(pt - Vector2(0.0, rad), pt + Vector2(0.0, rad), c, 1.6)
				draw_line(pt - Vector2(rad * 0.7, rad * 0.7), pt + Vector2(rad * 0.7, rad * 0.7), c, 1.2)
			_:
				draw_rect(Rect2(pt.x - rad, pt.y - rad, rad * 2.0, rad * 2.0), c)


func _show_grouped_reward_toast(bundle: Dictionary) -> void:
	## Discrete, non-blocking grouped reward celebration banner on CeremonyLayer (M8 Phase E)!
	if bundle.is_empty() or _ceremony_root == null:
		return
	var xp_g: int = int(bundle.get("xp_gained", 0))
	var new_achs: Array = bundle.get("new_achievements", [])
	var new_cos: Array = bundle.get("new_cosmetics", [])
	var lvl_up: bool = bool(bundle.get("leveled_up", false))
	if xp_g <= 0 and new_achs.is_empty() and new_cos.is_empty():
		return
	var parts: Array[String] = []
	if xp_g > 0:
		parts.append("+%d XP" % xp_g)
	if lvl_up:
		parts.append("¡Nivel %d!" % int(bundle.get("new_level", 1)))
	if not new_achs.is_empty():
		parts.append("%d logro%s" % [new_achs.size(), "" if new_achs.size() == 1 else "s"])
	if not new_cos.is_empty():
		parts.append("%d cosmético%s nuevo%s" % [new_cos.size(), "" if new_cos.size() == 1 else "s", "" if new_cos.size() == 1 else "s"])
	if _reward_toast_panel == null:
		_reward_toast_panel = PanelContainer.new()
		_reward_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_reward_toast_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
		_reward_toast_panel.offset_left = -260
		_reward_toast_panel.offset_right = 260
		_reward_toast_panel.offset_top = 18
		_reward_toast_panel.offset_bottom = 76
		_reward_toast_panel.add_theme_stylebox_override("panel", AppConfig.make_panel_style(Color("#FFF8E6", 0.96), Color("#FFAE2B"), 20, 3, 10))
		_reward_toast_lbl = Label.new()
		_reward_toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_reward_toast_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_reward_toast_lbl.add_theme_font_size_override("font_size", 17)
		var df: Font = AppConfig.get_display_font()
		if df != null:
			_reward_toast_lbl.add_theme_font_override("font", df)
		_reward_toast_lbl.add_theme_color_override("font_color", Color("#6B3712"))
		_reward_toast_panel.add_child(_reward_toast_lbl)
		_ceremony_root.add_child(_reward_toast_panel)
	_reward_toast_lbl.text = "★ " + " • ".join(parts)
	_reward_toast_panel.visible = true
	if is_inside_tree() and DisplayServer.get_name() != "headless":
		_reward_toast_panel.modulate.a = 0.0
		var tw: Tween = create_tween()
		tw.tween_property(_reward_toast_panel, "modulate:a", 1.0, 0.18)
		tw.tween_interval(2.6)
		tw.tween_property(_reward_toast_panel, "modulate:a", 0.0, 0.35)
		tw.tween_callback(func() -> void:
			if _reward_toast_panel != null:
				_reward_toast_panel.visible = false
		)


class _SandFrameDecoOverlay:
	extends Control

	var _frame_id: String = "frame_classic_wood"

	func set_frame_style(frame_id: String) -> void:
		if _frame_id != frame_id:
			_frame_id = frame_id
			queue_redraw()

	func _draw() -> void:
		if _frame_id == "" or _frame_id == "frame_classic_wood":
			return
		var meta: Dictionary = CosmeticCatalog.get_item(_frame_id)
		if meta.is_empty():
			return
		var ac: Color = meta.get("accent_color", Color("#FFD54A"))
		var oc: Color = meta.get("outer_color", Color("#B5743E"))
		var motif: String = str(meta.get("motif", "wood"))
		var w: float = size.x
		var h: float = size.y
		if w < 20.0 or h < 20.0:
			return
		var corners: Array[Vector2] = [Vector2(8, 8), Vector2(w - 8, 8), Vector2(8, h - 8), Vector2(w - 8, h - 8)]
		for cp: Vector2 in corners:
			draw_circle(cp, 7.5, oc.darkened(0.35))
			draw_circle(cp, 5.5, ac)
			if motif == "cherries":
				draw_circle(cp + Vector2(-2.2, 1.0), 3.0, Color("#E82246"))
				draw_circle(cp + Vector2(2.2, 1.0), 3.0, Color("#E82246"))
			elif motif == "sakura":
				draw_circle(cp, 3.0, Color("#FF88B4"))
			elif motif == "album" or motif == "oasis" or motif == "lantern":
				draw_rect(Rect2(cp.x - 2.5, cp.y - 2.5, 5.0, 5.0), Color("#FFF7CC"))
