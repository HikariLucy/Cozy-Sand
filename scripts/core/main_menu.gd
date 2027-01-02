class_name MainMenu
extends Control

## Cozy Sand — Commercial Mobile-Game Main Menu ("Cozy Sand Craft" Art Direction).
## Features:
## - Full-bleed living illustrated backdrop of Camila in the active destination (Beach / Firefly Forest)
##   with animated atmospheric sky, twinkling fireflies/sunbeams, and miniature toy cars cruising a sandy foreground road.
## - Sculpted floating game logo crest (zero generic white web-card boxes or dashboard footers).
## - Floating wood-and-cream game progress medallions (Stars & Postcards) + circular Settings gear.
## - Expressive, glossy breathing Hero Play CTA + tactile Map & Diary medallions in the thumb zone.
## - Illustrated Destination Postcard Plaques, Winding Stepping-Stone Journey Level Map,
##   Scrapbook Postcard Diary, Clean Player-Only Settings, and Safe Reset Confirmation Modal.
## - 100% offline, zero ads/IAP/monetization, zero Dev/Editor controls, safe-area & 20:9 Android ready.

const GAME_LEVEL_SCENE: String = "res://scenes/gameplay/game_level.tscn"
const GARAGE_LEVEL_SCENE: String = "res://scenes/garage/garage_level.tscn"
const CAMILA_HERO_BEACH: String = "res://assets/textures/camila/camila_beach_hero.jpg"
const CAMILA_HERO_FOREST: String = "res://assets/textures/camila/postcard_03_fireflies_trail.jpg"

var save_manager: SaveManager = null
var sfx: SoundFX = null

var _hero_bg_rect: TextureRect = null
var _living_overlay: _LivingMenuDioramaOverlay = null
var _margin: MarginContainer = null

# Top floating game progress pills & logo crest
var _stars_pill_lbl: Label = null
var _postcards_pill_lbl: Label = null
var _chapter_ribbon: Control = null
var _play_btn: Button = null
var _play_sub_lbl: Label = null
var _map_btn: Button = null
var _mode_arcade_btn: Button = null
var _mode_garage_btn: Button = null
var _selected_mode: String = "arcade"
var _garage_select_overlay: GarageLevelSelect = null
var _pilot_m10_overlay: PilotM10Overlay = null

# Crafted Modals (stored as {backdrop, card, body, ribbon})
var _dest_shell: Dictionary = {}
var _destinations_list: VBoxContainer = null
var _levels_shell: Dictionary = {}
var _levels_path_host: VBoxContainer = null
var _selected_dest_id: String = "dest_01_cherry_beach"
var _memories_shell: Dictionary = {}
var _memories_body: VBoxContainer = null
var _postcard_shell: Dictionary = {}
var _postcard_viewer_img: TextureRect = null
var _postcard_viewer_caption: Label = null
var _settings_shell: Dictionary = {}
var _confirm_reset_shell: Dictionary = {}
var _travel_map_overlay: TravelMapOverlay = null
var _travel_diary_view: TravelDiaryView = null
var _wardrobe_overlay: WardrobeOverlay = null
var _retroactive_modal: RetroactiveMemoriesModal = null
var _finale_modal: CampaignFinaleModal = null
var _modal_layer: CanvasLayer = null
var _modal_root: Control = null
var _nav_layer: CanvasLayer = null
var _nav_root: Control = null

var _music_slider: HSlider = null
var _sfx_slider: HSlider = null
var _vib_toggle: CheckButton = null
var _density_buttons: Dictionary = {}
var _density_info_lbl: Label = null
var _backup_status_lbl: Label = null
var _style_buttons: Dictionary = {}


func _ready() -> void:
	theme = AppConfig.build_cozy_theme()
	save_manager = SaveManager.new()
	save_manager.load_data()

	sfx = SoundFX.new()
	sfx.attach_to(self)
	sfx.apply_settings(save_manager)
	sfx.set_audio_state(SoundFX.AudioState.MENU)

	_build_ui()
	_selected_mode = save_manager.last_played_mode if save_manager != null else "arcade"
	AppConfig.apply_safe_area_margins(_margin, 14)
	_refresh_progress_ui()
	CozyUIAnimator.start_breathing_pulse(_play_btn, 0.025, 0.95)

	if GameLevel.pilot_return_to_selector and AppConfig.PILOT_M10_ENABLED:
		GameLevel.pilot_return_to_selector = false
		open_pilot_m10_overlay()
	elif GarageLevel.open_garage_select_on_menu_ready:
		GarageLevel.open_garage_select_on_menu_ready = false
		_selected_mode = "garage"
		_refresh_progress_ui()
		open_garage_selector()
	elif TravelMapOverlay.open_map_on_menu_ready:
		TravelMapOverlay.open_map_on_menu_ready = false
		var wf: int = TravelMapOverlay.pending_walk_from_level
		var wt: int = TravelMapOverlay.pending_walk_to_level
		TravelMapOverlay.pending_walk_from_level = -1
		TravelMapOverlay.pending_walk_to_level = -1
		open_travel_map(wf, wt)
	elif save_manager != null and save_manager.has_pending_retroactive_ceremony() and _retroactive_modal != null:
		_retroactive_modal.show_retroactive_summary(save_manager.pending_retroactive_summary)


func _process(delta: float) -> void:
	if _living_overlay != null:
		_living_overlay.step_diorama(delta)


func open_travel_map(walk_from: int = -1, walk_to: int = -1) -> void:
	close_all_modals(true)
	if _travel_map_overlay != null:
		_travel_map_overlay.save_manager = save_manager
		_travel_map_overlay.open_map(walk_from, walk_to)


func open_destinations_modal() -> void:
	## Opens the Navigable Visual Travel Map (Phase C replaces the flat destination list).
	open_travel_map()


func open_levels_modal(dest_id: String = "") -> void:
	if dest_id != "":
		_selected_dest_id = dest_id
	close_all_modals(true)
	_rebuild_journey_path()
	CozyUIAnimator.pop_in_modal(_levels_shell["backdrop"], _levels_shell["card"])


func open_memories_modal() -> void:
	## Opens the Full-Screen Travel Diary Scrapbook Album (Mobile UX Section 5).
	close_all_modals(true)
	if _travel_diary_view != null:
		_travel_diary_view.save_manager = save_manager
		_travel_diary_view.open_diary()


func get_travel_diary_view() -> TravelDiaryView:
	return _travel_diary_view


func get_wardrobe_overlay() -> WardrobeOverlay:
	return _wardrobe_overlay


func get_retroactive_modal() -> RetroactiveMemoriesModal:
	return _retroactive_modal


func open_wardrobe_overlay(initial_cat: String = CosmeticCatalog.CAT_FRAME) -> void:
	close_all_modals(true)
	if _wardrobe_overlay != null:
		_wardrobe_overlay.save_manager = save_manager
		_wardrobe_overlay.open_wardrobe(initial_cat)


func get_travel_map_overlay() -> TravelMapOverlay:
	return _travel_map_overlay


func get_garage_level_select() -> GarageLevelSelect:
	return _garage_select_overlay


func get_pilot_m10_overlay() -> PilotM10Overlay:
	return _pilot_m10_overlay


func open_garage_selector() -> void:
	close_all_modals(true)
	if _garage_select_overlay != null:
		_garage_select_overlay.open_selector(save_manager)


func open_pilot_m10_overlay() -> void:
	if not AppConfig.PILOT_M10_ENABLED:
		return
	close_all_modals(true)
	if _pilot_m10_overlay != null:
		_pilot_m10_overlay.open_overlay()


func select_mode(mode_name: String) -> void:
	_selected_mode = "garage" if mode_name == "garage" else "arcade"
	if save_manager != null:
		save_manager.last_played_mode = _selected_mode
		save_manager.save_data()
	_refresh_progress_ui()


func open_postcard_viewer(postcard_id: String) -> void:
	for pc: Dictionary in DestinationCatalog.get_postcards():
		if str(pc["id"]) == postcard_id and bool(pc["implemented"]):
			if _postcard_shell.has("ribbon") and _postcard_shell["ribbon"] != null:
				_postcard_shell["ribbon"].call("set_title", str(pc["title"]))
			if _postcard_viewer_caption != null:
				_postcard_viewer_caption.text = str(pc["caption"])
			if _postcard_viewer_img != null:
				var tex: Texture2D = load(str(pc["image_path"])) as Texture2D
				_postcard_viewer_img.texture = tex
			CozyUIAnimator.pop_in_modal(_postcard_shell["backdrop"], _postcard_shell["card"])
			return


func open_settings_modal() -> void:
	close_all_modals(true)
	_sync_settings_controls()
	CozyUIAnimator.pop_in_modal(_settings_shell["backdrop"], _settings_shell["card"])


func open_reset_confirm_modal() -> void:
	CozyUIAnimator.pop_in_modal(_confirm_reset_shell["backdrop"], _confirm_reset_shell["card"])


func close_all_modals(instant: bool = false) -> void:
	if _travel_map_overlay != null:
		_travel_map_overlay.visible = false
	if _travel_diary_view != null:
		_travel_diary_view.visible = false
	if _wardrobe_overlay != null:
		_wardrobe_overlay.visible = false
	if _garage_select_overlay != null:
		_garage_select_overlay.visible = false
	if _pilot_m10_overlay != null:
		_pilot_m10_overlay.visible = false
	var shells: Array[Dictionary] = [
		_dest_shell, _levels_shell, _memories_shell,
		_postcard_shell, _settings_shell, _confirm_reset_shell,
	]
	for sh: Dictionary in shells:
		if sh.is_empty():
			continue
		var bd: Control = sh.get("backdrop", null)
		var cd: Control = sh.get("card", null)
		if bd != null and bd.visible:
			if instant:
				bd.visible = false
			else:
				CozyUIAnimator.pop_out_modal(bd, cd)


func _build_ui() -> void:
	# 1. FULL-BLEED IMMERSIVE ILLUSTRATED BACKDROP (Camila in active destination world!)
	_hero_bg_rect = TextureRect.new()
	_hero_bg_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hero_bg_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hero_bg_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_hero_bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hero_bg_rect)

	# 2. LIVING DIORAMA FOREGROUND OVERLAY (top sky glow, drifting clouds/fireflies, sandy dune & miniature cruising cars!)
	_living_overlay = _LivingMenuDioramaOverlay.new()
	_living_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_living_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_living_overlay)

	# 3. SAFE-AREA FOREGROUND HUD & THUMB DOCK
	_margin = MarginContainer.new()
	_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_margin)

	var root_vb: VBoxContainer = VBoxContainer.new()
	root_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_theme_constant_override("separation", 8)
	_margin.add_child(root_vb)

	# --- TOP BAR: Sculpted Progress Medallions (Stars + Postcards) & Circular Settings Gear ---
	var top_bar: HBoxContainer = HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 10)
	root_vb.add_child(top_bar)

	var stars_pill: Dictionary = _make_floating_stat_pill("star_filled", Color("#FFD236"), Color("#9E5E0A"), "0 / 100")
	_stars_pill_lbl = stars_pill["label"]
	top_bar.add_child(stars_pill["panel"])

	var pc_pill: Dictionary = _make_floating_stat_pill("diary", Color("#FFF3DE"), Color("#7B4326"), "0 / 20")
	_postcards_pill_lbl = pc_pill["label"]
	top_bar.add_child(pc_pill["panel"])

	var top_spacer: Control = Control.new()
	top_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_child(top_spacer)

	var wardrobe_btn: Button = CozyCraftWidgets.create_round_icon_button("star_filled", Color("#8E5CE6"), 58, sfx)
	wardrobe_btn.tooltip_text = "Vestidor de Camila"
	wardrobe_btn.pressed.connect(func() -> void:
		sfx.play("tap_ok")
		open_wardrobe_overlay()
	)
	top_bar.add_child(wardrobe_btn)

	var gear_btn: Button = CozyCraftWidgets.create_round_icon_button("settings", Color("#FFAE2B"), 58, sfx)
	gear_btn.pressed.connect(func() -> void:
		sfx.play("tap_ok")
		open_settings_modal()
	)
	top_bar.add_child(gear_btn)

	# --- HERO SCULPTED GAME LOGO CREST (No white web card! Floats cleanly over sunlit sky) ---
	var logo_box: VBoxContainer = VBoxContainer.new()
	logo_box.alignment = BoxContainer.ALIGNMENT_CENTER
	logo_box.add_theme_constant_override("separation", 2)
	root_vb.add_child(logo_box)

	var logo_crest: _CozyLogoCrest = _CozyLogoCrest.new()
	logo_crest.custom_minimum_size = Vector2(540, 118)
	logo_crest.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	logo_box.add_child(logo_crest)

	_chapter_ribbon = CozyCraftWidgets.create_ribbon_banner("Playa de las Cerezas", Color("#1EA7D9"), 370.0)
	logo_box.add_child(_chapter_ribbon)

	# --- OPEN BREATHING SCENE WINDOW (Lets Camila & her Beach/Forest world shine!) ---
	var scene_spacer: Control = Control.new()
	scene_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scene_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_vb.add_child(scene_spacer)

	# --- BOTTOM THUMB DOCK (Dual Mode Selector + Hero Play CTA + Map & Diary Medallions) ---
	var dock_vb: VBoxContainer = VBoxContainer.new()
	dock_vb.add_theme_constant_override("separation", 10)
	root_vb.add_child(dock_vb)

	# Dual Mode Selector Row: Aventura de Arena (100) | El Garaje de Camila (100)
	var mode_row: HBoxContainer = HBoxContainer.new()
	mode_row.alignment = BoxContainer.ALIGNMENT_CENTER
	mode_row.add_theme_constant_override("separation", 12)
	dock_vb.add_child(mode_row)

	_mode_arcade_btn = Button.new()
	_mode_arcade_btn.text = "Aventura de Arena\n100 niveles"
	_mode_arcade_btn.custom_minimum_size = Vector2(272, 60)
	_mode_arcade_btn.add_theme_font_size_override("font_size", 16)
	_mode_arcade_btn.pressed.connect(func() -> void:
		sfx.play("tap_ok")
		select_mode("arcade")
	)
	mode_row.add_child(_mode_arcade_btn)

	_mode_garage_btn = Button.new()
	_mode_garage_btn.text = "El Garaje de Camila\n100 desafíos"
	_mode_garage_btn.custom_minimum_size = Vector2(272, 60)
	_mode_garage_btn.add_theme_font_size_override("font_size", 16)
	_mode_garage_btn.pressed.connect(func() -> void:
		sfx.play("tap_ok")
		select_mode("garage")
	)
	mode_row.add_child(_mode_garage_btn)

	# Hero Play Button (Expressive, glossy, candy-beveled, plump play icon)
	var play_wrap: CenterContainer = CenterContainer.new()
	dock_vb.add_child(play_wrap)

	_play_btn = Button.new()
	_play_btn.custom_minimum_size = Vector2(560, 82)
	_play_btn.text = "¡JUGAR NIVEL 1!"
	_play_btn.icon = CozyIcons.get_icon("play", Color("#FFFFFF"), Color("#8F1436"))
	_play_btn.expand_icon = false
	_play_btn.add_theme_constant_override("icon_max_width", 40)
	_play_btn.add_theme_constant_override("h_separation", 14)
	_play_btn.add_theme_font_size_override("font_size", 28)
	CozyCraftWidgets.style_candy_button(_play_btn, Color("#F23B6A"), Color("#FFFFFF"), 28, 9, sfx, true)
	_play_btn.pressed.connect(_on_play_pressed)
	play_wrap.add_child(_play_btn)

	# Subtle warm pill under Play showing current level name
	var sub_center: CenterContainer = CenterContainer.new()
	dock_vb.add_child(sub_center)
	var sub_pill: PanelContainer = PanelContainer.new()
	sub_pill.add_theme_stylebox_override("panel", AppConfig.make_panel_style(Color(0.20, 0.11, 0.05, 0.56), Color(1.0, 0.90, 0.65, 0.55), 14, 2, 6))
	_play_sub_lbl = Label.new()
	_play_sub_lbl.text = "Fresa de Verano • Sin anuncios ni compras"
	_play_sub_lbl.add_theme_font_size_override("font_size", 14)
	_play_sub_lbl.add_theme_color_override("font_color", Color("#FFF8E8"))
	sub_pill.add_child(_play_sub_lbl)
	sub_center.add_child(sub_pill)

	# Secondary Action Row: Mapa de Destinos / Garajes + Diario de Camila (Thumb-friendly dual medallions)
	var nav_row: HBoxContainer = HBoxContainer.new()
	nav_row.alignment = BoxContainer.ALIGNMENT_CENTER
	nav_row.add_theme_constant_override("separation", 16)
	dock_vb.add_child(nav_row)

	_map_btn = Button.new()
	_map_btn.text = "Destinos"
	_map_btn.icon = CozyIcons.get_icon("map", Color("#FFF7E4"), Color("#0B5070"))
	_map_btn.add_theme_constant_override("icon_max_width", 34)
	_map_btn.add_theme_constant_override("h_separation", 10)
	_map_btn.custom_minimum_size = Vector2(268, 64)
	_map_btn.add_theme_font_size_override("font_size", 22)
	CozyCraftWidgets.style_candy_button(_map_btn, Color("#1EA8D8"), Color("#FFFFFF"), 22, 7, sfx, true)
	_map_btn.pressed.connect(func() -> void:
		sfx.play("tap_ok")
		if _selected_mode == "garage":
			open_garage_selector()
		else:
			open_destinations_modal()
	)
	nav_row.add_child(_map_btn)

	var diary_btn: Button = Button.new()
	diary_btn.text = "Diario"
	diary_btn.icon = CozyIcons.get_icon("diary", Color("#FFF7E4"), Color("#4D2080"))
	diary_btn.add_theme_constant_override("icon_max_width", 34)
	diary_btn.add_theme_constant_override("h_separation", 10)
	diary_btn.custom_minimum_size = Vector2(268, 66)
	diary_btn.add_theme_font_size_override("font_size", 22)
	CozyCraftWidgets.style_candy_button(diary_btn, Color("#984CEB"), Color("#FFFFFF"), 22, 7, sfx, true)
	diary_btn.pressed.connect(func() -> void:
		sfx.play("tap_ok")
		open_memories_modal()
	)
	nav_row.add_child(diary_btn)

	# Temporary friendly entry for M10.5 Pilot (12 isolated experimental levels, zero dev tools)
	if AppConfig.PILOT_M10_ENABLED:
		var pilot_center: CenterContainer = CenterContainer.new()
		dock_vb.add_child(pilot_center)
		var pilot_btn: Button = Button.new()
		pilot_btn.name = "PilotM10EntryButton"
		pilot_btn.text = "Piloto M10 • 12 Niveles Especiales"
		pilot_btn.icon = CozyIcons.get_icon("star_filled", Color("#FFE878"), Color("#0A5B52"))
		pilot_btn.add_theme_constant_override("icon_max_width", 26)
		pilot_btn.add_theme_constant_override("h_separation", 8)
		pilot_btn.custom_minimum_size = Vector2(552, 54)
		pilot_btn.add_theme_font_size_override("font_size", 18)
		CozyCraftWidgets.style_candy_button(pilot_btn, Color("#0E9F8E"), Color("#FFFFFF"), 18, 6, sfx, true)
		pilot_btn.pressed.connect(func() -> void:
			sfx.play("tap_ok")
			open_pilot_m10_overlay()
		)
		pilot_center.add_child(pilot_btn)

	# Bottom padding above miniature toy-car road
	var road_pad: Control = Control.new()
	road_pad.custom_minimum_size = Vector2(0, 14 if AppConfig.PILOT_M10_ENABLED else 44)
	road_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dock_vb.add_child(road_pad)

	# Dedicated CanvasLayer hierarchy for Main Menu modals (Layer 20) & full-screen Travel Map/Diary (Layer 30)
	_modal_layer = CanvasLayer.new()
	_modal_layer.name = "MenuModalLayer"
	_modal_layer.layer = 20
	add_child(_modal_layer)
	_modal_root = Control.new()
	_modal_root.name = "MenuModalRoot"
	_modal_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_modal_root.theme = theme
	_modal_layer.add_child(_modal_root)

	_nav_layer = CanvasLayer.new()
	_nav_layer.name = "MenuNavigationLayer"
	_nav_layer.layer = 30
	add_child(_nav_layer)
	_nav_root = Control.new()
	_nav_root.name = "MenuNavigationRoot"
	_nav_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_nav_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_nav_root.theme = theme
	_nav_layer.add_child(_nav_root)

	# Build sculpted secondary modals (Layer 20) & Navigable Visual Travel Map / Diary (Layer 30)
	_build_destinations_modal()
	_build_levels_modal()
	_build_memories_modal()
	_build_postcard_viewer_modal()
	_build_settings_modal()
	_build_confirm_reset_modal()

	_travel_map_overlay = TravelMapOverlay.new()
	_travel_map_overlay.setup(save_manager, sfx)
	_travel_map_overlay.z_index = 0
	_travel_map_overlay.level_selected.connect(func(lvl_num: int) -> void:
		_launch_level(lvl_num)
	)
	_travel_map_overlay.diary_requested.connect(func() -> void:
		if _travel_diary_view != null:
			_travel_diary_view.save_manager = save_manager
			_travel_diary_view.open_diary()
	)
	_travel_map_overlay.finale_requested.connect(func() -> void:
		if _finale_modal != null:
			_finale_modal.show_campaign_finale(save_manager)
	)
	_nav_root.add_child(_travel_map_overlay)

	_travel_diary_view = TravelDiaryView.new()
	_travel_diary_view.setup(save_manager, sfx)
	_travel_diary_view.z_index = 0
	_travel_diary_view.wardrobe_requested.connect(func() -> void:
		open_wardrobe_overlay()
	)
	_nav_root.add_child(_travel_diary_view)

	_wardrobe_overlay = WardrobeOverlay.new()
	_wardrobe_overlay.setup(save_manager, sfx)
	_wardrobe_overlay.z_index = 0
	_wardrobe_overlay.cosmetics_changed.connect(func() -> void:
		_refresh_progress_ui()
	)
	_nav_root.add_child(_wardrobe_overlay)

	_garage_select_overlay = GarageLevelSelect.new()
	_garage_select_overlay.z_index = 0
	_garage_select_overlay.level_selected.connect(func(g_num: int) -> void:
		_launch_garage_level(g_num)
	)
	_garage_select_overlay.wardrobe_pressed.connect(func() -> void:
		open_wardrobe_overlay(CosmeticCatalog.CAT_GARAGE_CAR)
	)
	_garage_select_overlay.back_pressed.connect(func() -> void:
		_refresh_progress_ui()
	)
	_nav_root.add_child(_garage_select_overlay)

	if AppConfig.PILOT_M10_ENABLED:
		_pilot_m10_overlay = PilotM10Overlay.new()
		_pilot_m10_overlay.setup(sfx)
		_pilot_m10_overlay.z_index = 1
		_pilot_m10_overlay.pilot_level_selected.connect(func(lvl_data: Dictionary) -> void:
			_launch_pilot_level(lvl_data)
		)
		_nav_root.add_child(_pilot_m10_overlay)

	_retroactive_modal = RetroactiveMemoriesModal.new()
	_retroactive_modal.setup(sfx)
	_retroactive_modal.z_index = 0
	_retroactive_modal.dismissed.connect(func() -> void:
		if save_manager != null:
			save_manager.dismiss_retroactive_ceremony()
		_refresh_progress_ui()
	)
	_retroactive_modal.open_wardrobe_requested.connect(func() -> void:
		if save_manager != null:
			save_manager.dismiss_retroactive_ceremony()
		open_wardrobe_overlay()
	)
	_nav_root.add_child(_retroactive_modal)

	_finale_modal = CampaignFinaleModal.new()
	_finale_modal.setup(sfx)
	_finale_modal.z_index = 0
	_finale_modal.open_diary_requested.connect(func() -> void:
		if _finale_modal != null:
			_finale_modal.close_finale()
		if _travel_diary_view != null:
			_travel_diary_view.save_manager = save_manager
			_travel_diary_view.open_diary()
	)
	_finale_modal.continue_map_requested.connect(func() -> void:
		if _finale_modal != null:
			_finale_modal.close_finale()
	)
	_nav_root.add_child(_finale_modal)


func _make_floating_stat_pill(icon_name: String, icon_fill: Color, icon_out: Color, init_text: String) -> Dictionary:
	var pill: PanelContainer = PanelContainer.new()
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color("#FFF8EA")
	sb.border_color = Color("#B56F31")
	sb.border_width_left = 3
	sb.border_width_right = 3
	sb.border_width_top = 3
	sb.border_width_bottom = 6
	sb.set_corner_radius_all(24)
	sb.shadow_color = Color(0.14, 0.08, 0.03, 0.28)
	sb.shadow_size = 5
	sb.shadow_offset = Vector2(0.0, 3.0)
	sb.content_margin_left = 10
	sb.content_margin_right = 14
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	pill.add_theme_stylebox_override("panel", sb)

	var hb: HBoxContainer = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	pill.add_child(hb)

	var ico: TextureRect = TextureRect.new()
	ico.texture = CozyIcons.get_icon(icon_name, icon_fill, icon_out)
	ico.custom_minimum_size = Vector2(30, 30)
	ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hb.add_child(ico)

	var lbl: Label = Label.new()
	lbl.text = init_text
	lbl.add_theme_font_size_override("font_size", 18)
	var df: Font = AppConfig.get_display_font()
	if df != null:
		lbl.add_theme_font_override("font", df)
	lbl.add_theme_color_override("font_color", AppConfig.TEXT_DARK)
	hb.add_child(lbl)

	return {"panel": pill, "label": lbl}


func _refresh_progress_ui() -> void:
	var next_lvl: int = clampi(save_manager.highest_unlocked_level, 1, LevelCatalog.LEVEL_COUNT)
	var summaries: Array[Dictionary] = LevelCatalog.get_level_summaries()
	var lvl_name: String = str(summaries[next_lvl - 1]["name"])
	var active_dest: Dictionary = DestinationCatalog.get_destination_for_level(next_lvl)
	var dest_id: String = str(active_dest.get("id", "dest_01_cherry_beach"))
	var dest_theme: Dictionary = DestinationTheme.get_theme(dest_id)

	if _living_overlay != null:
		_living_overlay.apply_theme(dest_theme)

	if _hero_bg_rect != null:
		var hero_path: String = str(active_dest.get("cover_path", ""))
		if hero_path == "":
			hero_path = CAMILA_HERO_BEACH
		var tex: Texture2D = load(hero_path) as Texture2D
		if tex != null:
			_hero_bg_rect.texture = tex

	if _chapter_ribbon != null:
		_chapter_ribbon.set("ribbon_color", dest_theme["badge_color"])
		_chapter_ribbon.call("set_title", str(dest_theme["name"]))

	if _mode_arcade_btn != null and _mode_garage_btn != null:
		var a_cnt: int = save_manager.completed_levels.size()
		var g_cnt: int = save_manager.get_garage_completed_count()
		_mode_arcade_btn.text = "Aventura de Arena\n%d / 100 niveles" % a_cnt
		_mode_garage_btn.text = "El Garaje de Camila\n%d / 100 desafíos" % g_cnt
		if _selected_mode == "garage":
			CozyCraftWidgets.style_candy_button(_mode_arcade_btn, Color("#D8C6AC"), Color("#4A301D"), 18, 3, sfx, false)
			CozyCraftWidgets.style_candy_button(_mode_garage_btn, Color("#E52B50"), Color("#FFFFFF"), 18, 7, sfx, true)
		else:
			CozyCraftWidgets.style_candy_button(_mode_arcade_btn, Color("#1EA8D8"), Color("#FFFFFF"), 18, 7, sfx, true)
			CozyCraftWidgets.style_candy_button(_mode_garage_btn, Color("#D8C6AC"), Color("#4A301D"), 18, 3, sfx, false)

	if _play_btn != null:
		if _selected_mode == "garage":
			var g_next: int = save_manager.get_garage_highest_unlocked()
			var in_prog: Dictionary = save_manager.get_garage_in_progress()
			if not in_prog.is_empty():
				g_next = clampi(int(in_prog.get("level_number", g_next)), 1, GarageLevelCatalog.LEVEL_COUNT)
				_play_btn.text = "Continuar G%03d" % g_next
			else:
				_play_btn.text = "Garaje G%03d • ¡Jugar!" % g_next
			CozyCraftWidgets.style_candy_button(_play_btn, Color("#E52B50"), Color("#FFFFFF"), 28, 9, sfx, true)
			if _play_sub_lbl != null:
				var glv: GarageLevelData = GarageLevelCatalog.get_level(g_next)
				var gname: String = glv.name if glv != null else "El Garaje de Camila"
				_play_sub_lbl.text = "%s • Pistas gratis • 100%% Offline" % gname
			if _map_btn != null:
				_map_btn.text = "Garajes"
		else:
			if save_manager.completed_levels.is_empty():
				_play_btn.text = "¡Jugar Nivel 1!"
			else:
				_play_btn.text = "Nivel %d • ¡Jugar!" % next_lvl
			CozyCraftWidgets.style_candy_button(_play_btn, Color("#F23B6A"), Color("#FFFFFF"), 28, 9, sfx, true)
			if _play_sub_lbl != null:
				_play_sub_lbl.text = "%s • 100%% Offline • Sin anuncios" % lvl_name
			if _map_btn != null:
				_map_btn.text = "Destinos"

	if _stars_pill_lbl != null:
		var tot_200: int = save_manager.completed_levels.size() + save_manager.get_garage_completed_count()
		_stars_pill_lbl.text = "%d / 200" % tot_200
	if _postcards_pill_lbl != null:
		_postcards_pill_lbl.text = "%d / %d" % [save_manager.unlocked_postcards.size(), DestinationCatalog.get_implemented_postcard_count()]


func _on_play_pressed() -> void:
	sfx.play("tap_ok")
	if _selected_mode == "garage":
		var g_target: int = save_manager.get_garage_highest_unlocked()
		var in_prog: Dictionary = save_manager.get_garage_in_progress()
		if not in_prog.is_empty():
			g_target = clampi(int(in_prog.get("level_number", g_target)), 1, GarageLevelCatalog.LEVEL_COUNT)
		_launch_garage_level(g_target)
		return
	var target: int = clampi(save_manager.highest_unlocked_level, 1, LevelCatalog.LEVEL_COUNT)
	_launch_level(target)


func _launch_level(level_num: int) -> void:
	if save_manager != null:
		save_manager.last_played_mode = "arcade"
		save_manager.save_data()
	if sfx != null:
		sfx.set_audio_state(SoundFX.AudioState.TRANSITION)
	GameLevel.pilot_level_data = {}
	GameLevel.pilot_return_to_selector = false
	GameLevel.selected_level_number = clampi(level_num, 1, LevelCatalog.LEVEL_COUNT)
	AppConfig.transition_to_scene(self, GAME_LEVEL_SCENE)


func _launch_pilot_level(level_data: Dictionary) -> void:
	if level_data.is_empty():
		return
	if sfx != null:
		sfx.set_audio_state(SoundFX.AudioState.TRANSITION)
	GameLevel.pilot_level_data = level_data.duplicate(true)
	GameLevel.pilot_return_to_selector = true
	AppConfig.transition_to_scene(self, GAME_LEVEL_SCENE)


func _launch_garage_level(level_num: int) -> void:
	if save_manager != null:
		save_manager.last_played_mode = "garage"
		save_manager.save_data()
	if sfx != null:
		sfx.set_audio_state(SoundFX.AudioState.TRANSITION)
	GarageLevel.pending_level_number = clampi(level_num, 1, GarageLevelCatalog.LEVEL_COUNT)
	AppConfig.transition_to_scene(self, GARAGE_LEVEL_SCENE)


# ==============================================================================
# 1. DESTINATIONS MODAL — Illustrated Postcard Plaques (10 Chapters)
# ==============================================================================

func _build_destinations_modal() -> void:
	_dest_shell = CozyCraftWidgets.create_modal_shell(
		_modal_root, "Mapa de Destinos", Color("#1EA8D8"),
		func() -> void:
			sfx.play("tap_ok")
			close_all_modals(),
		sfx, 632.0
	)
	var body: VBoxContainer = _dest_shell["body"]

	var sub: Label = Label.new()
	sub.text = "El viaje de Camila • 10 destinos • 100 niveles planificados"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 14)
	sub.add_theme_color_override("font_color", AppConfig.TEXT_MUTED)
	body.add_child(sub)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 620)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)

	_destinations_list = VBoxContainer.new()
	_destinations_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_destinations_list.add_theme_constant_override("separation", 12)
	scroll.add_child(_destinations_list)
	CozyTouchScroll.attach(scroll)


func _rebuild_destinations_list() -> void:
	if _destinations_list == null:
		return
	for ch: Node in _destinations_list.get_children():
		ch.queue_free()

	var df: Font = AppConfig.get_display_font()
	var dests: Array[Dictionary] = DestinationCatalog.get_destinations()
	for dest: Dictionary in dests:
		var did: String = str(dest["id"])
		var avail: bool = bool(dest["available"])
		var lv_s: int = int(dest["level_start"])
		var lv_e: int = int(dest["level_end"])
		var th: Dictionary = DestinationTheme.get_theme(did)
		var accent: Color = th.get("badge_color", dest["accent_color"])

		var cleared_in_dest: int = 0
		for lv: int in range(lv_s, lv_e + 1):
			if save_manager.completed_levels.has(lv):
				cleared_in_dest += 1
		var dest_done: bool = avail and cleared_in_dest >= (lv_e - lv_s + 1)

		var plaque: PanelContainer = PanelContainer.new()
		var p_bg: Color = Color("#FFF9ED") if avail else Color("#EFE4D2")
		var p_rim: Color = accent if avail else Color("#B8A48A")
		plaque.add_theme_stylebox_override("panel", AppConfig.make_panel_style(p_bg, p_rim, 20, 3, 10))
		_destinations_list.add_child(plaque)

		var hb: HBoxContainer = HBoxContainer.new()
		hb.add_theme_constant_override("separation", 12)
		plaque.add_child(hb)

		# Mini illustrated world color swatch medallion
		var swatch: _MiniWorldSwatch = _MiniWorldSwatch.new()
		swatch.sky_col = th["backdrop_sky_top"]
		swatch.mid_col = th["backdrop_horizon"]
		swatch.ground_col = th["backdrop_ground"]
		swatch.is_locked = not avail
		swatch.is_done = dest_done
		swatch.custom_minimum_size = Vector2(72, 72)
		hb.add_child(swatch)

		var info_vb: VBoxContainer = VBoxContainer.new()
		info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_vb.add_theme_constant_override("separation", 3)
		hb.add_child(info_vb)

		var name_lbl: Label = Label.new()
		name_lbl.text = "%d. %s" % [int(dest["index"]), str(dest["name"])]
		name_lbl.add_theme_font_size_override("font_size", 19)
		if df != null:
			name_lbl.add_theme_font_override("font", df)
		name_lbl.add_theme_color_override("font_color", AppConfig.TEXT_DARK if avail else AppConfig.TEXT_MUTED)
		info_vb.add_child(name_lbl)

		var desc_lbl: Label = Label.new()
		desc_lbl.text = "Niveles %d–%d • %s" % [lv_s, lv_e, str(dest.get("subtitle", ""))]
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_lbl.add_theme_font_size_override("font_size", 13)
		desc_lbl.add_theme_color_override("font_color", AppConfig.TEXT_MUTED)
		info_vb.add_child(desc_lbl)

		if avail:
			var prog_row: HBoxContainer = HBoxContainer.new()
			prog_row.add_theme_constant_override("separation", 8)
			info_vb.add_child(prog_row)

			var bar: ProgressBar = CozyCraftWidgets.create_sand_progress_bar(accent, 14.0)
			bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			bar.value = float(cleared_in_dest) / float(maxi(1, lv_e - lv_s + 1)) * 100.0
			prog_row.add_child(bar)

			var cnt_lbl: Label = Label.new()
			cnt_lbl.text = "%d/%d" % [cleared_in_dest, lv_e - lv_s + 1]
			cnt_lbl.add_theme_font_size_override("font_size", 13)
			cnt_lbl.add_theme_color_override("font_color", accent.darkened(0.25))
			prog_row.add_child(cnt_lbl)

			var go_btn: Button = Button.new()
			go_btn.text = "Explorar"
			go_btn.custom_minimum_size = Vector2(114, 52)
			go_btn.add_theme_font_size_override("font_size", 16)
			CozyCraftWidgets.style_candy_button(go_btn, accent, Color("#FFFFFF"), 16, 5, sfx, true)
			go_btn.pressed.connect(func() -> void:
				sfx.play("tap_ok")
				open_levels_modal(did)
			)
			hb.add_child(go_btn)
		else:
			var soon_lbl: Label = Label.new()
			soon_lbl.text = "Próximamente"
			soon_lbl.add_theme_font_size_override("font_size", 13)
			soon_lbl.add_theme_color_override("font_color", Color("#9B846B"))
			hb.add_child(soon_lbl)


# ==============================================================================
# 2. LEVEL SELECTION MODAL — Winding Stepping-Stone Journey Path!
# ==============================================================================

func _build_levels_modal() -> void:
	_levels_shell = CozyCraftWidgets.create_modal_shell(
		_modal_root, "Playa de las Cerezas", Color("#1EA7D9"),
		func() -> void:
			sfx.play("tap_ok")
			close_all_modals(),
		sfx, 632.0
	)
	var body: VBoxContainer = _levels_shell["body"]

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 610)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)

	_levels_path_host = VBoxContainer.new()
	_levels_path_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_levels_path_host)
	CozyTouchScroll.attach(scroll)

	var back_btn: Button = Button.new()
	back_btn.text = "← Volver a Destinos"
	back_btn.custom_minimum_size = Vector2(0, 52)
	back_btn.add_theme_font_size_override("font_size", 18)
	CozyCraftWidgets.style_candy_button(back_btn, Color("#1EA8D8"), Color("#FFFFFF"), 18, 5, sfx, true)
	back_btn.pressed.connect(func() -> void:
		sfx.play("tap_ok")
		open_destinations_modal()
	)
	body.add_child(back_btn)


func _rebuild_journey_path() -> void:
	if _levels_path_host == null:
		return
	for ch: Node in _levels_path_host.get_children():
		ch.queue_free()

	var dest: Dictionary = DestinationCatalog.get_destination_by_id(_selected_dest_id)
	var th: Dictionary = DestinationTheme.get_theme(_selected_dest_id)
	var lv_start: int = int(dest.get("level_start", 1))
	var lv_end: int = int(dest.get("level_end", 10))
	if _levels_shell.has("ribbon") and _levels_shell["ribbon"] != null:
		_levels_shell["ribbon"].set("ribbon_color", th["badge_color"])
		_levels_shell["ribbon"].call("set_title", str(dest.get("name", "Niveles")))

	var summaries: Array[Dictionary] = LevelCatalog.get_level_summaries()
	var path_canvas: _SteppingStonePathCanvas = _SteppingStonePathCanvas.new()
	path_canvas.bg_tint = th["backdrop_ground"]
	path_canvas.path_tint = Color("#EAD1A2") if str(th["prop_style"]) == "beach" else Color("#CBB58A")
	path_canvas.custom_minimum_size = Vector2(560, 1240)
	path_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_levels_path_host.add_child(path_canvas)

	var palette_cycle: Array[Color] = [
		SandColorPalette.get_sand_color(AppConfig.COLOR_STRAWBERRY),
		SandColorPalette.get_sand_color(AppConfig.COLOR_SKY),
		SandColorPalette.get_sand_color(AppConfig.COLOR_LEMON),
		SandColorPalette.get_sand_color(AppConfig.COLOR_MINT),
		SandColorPalette.get_sand_color(AppConfig.COLOR_LAVENDER),
		SandColorPalette.get_sand_color(AppConfig.COLOR_PEACH),
	]

	# Winding S-curve positions for the 10 chapter levels
	var x_pattern: Array[float] = [0.24, 0.72, 0.76, 0.28, 0.22, 0.70, 0.76, 0.28, 0.24, 0.52]
	var centers: Array[Vector2] = []
	var df: Font = AppConfig.get_display_font()

	var local_idx: int = 0
	for lvl_num: int in range(lv_start, lv_end + 1):
		if lvl_num < 1 or lvl_num > summaries.size():
			continue
		var s: Dictionary = summaries[lvl_num - 1]
		var unlocked: bool = lvl_num <= save_manager.highest_unlocked_level
		var done: bool = save_manager.completed_levels.has(lvl_num)
		var is_current: bool = (lvl_num == save_manager.highest_unlocked_level)
		var has_pc: bool = not DestinationCatalog.get_postcard_for_level(lvl_num).is_empty()

		var cx: float = x_pattern[local_idx % x_pattern.size()] * 560.0
		var cy: float = 64.0 + float(local_idx) * 116.0
		centers.append(Vector2(cx, cy))

		var node_col: Color = palette_cycle[(lvl_num - 1) % palette_cycle.size()]
		var node_btn: Button = Button.new()
		node_btn.position = Vector2(cx - 38.0, cy - 38.0)
		node_btn.custom_minimum_size = Vector2(76, 76)
		node_btn.size = Vector2(76, 76)
		if unlocked:
			node_btn.text = str(lvl_num)
			node_btn.add_theme_font_size_override("font_size", 26)
			var txt_c: Color = AppConfig.TEXT_DARK if node_col == SandColorPalette.get_sand_color(AppConfig.COLOR_LEMON) else Color("#FFFFFF")
			CozyCraftWidgets.style_candy_button(node_btn, node_col, txt_c, 38, 6, sfx, true)
			node_btn.pressed.connect(func() -> void:
				sfx.play("tap_ok")
				_launch_level(lvl_num)
			)
			if is_current:
				CozyUIAnimator.start_breathing_pulse(node_btn, 0.06, 0.72)
		else:
			node_btn.disabled = true
			node_btn.icon = CozyIcons.get_icon("lock", Color("#FFF8E8"), Color("#6B5B4A"))
			node_btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
			node_btn.expand_icon = true
			CozyCraftWidgets.style_candy_button(node_btn, Color("#CBBCA6"), Color("#7A6A58"), 38, 4, null, false)
		path_canvas.add_child(node_btn)

		# Golden Star Crown neatly on top-right of completed stone
		if done:
			var star_ico: TextureRect = TextureRect.new()
			star_ico.texture = CozyIcons.get_icon("star_filled", Color("#FFD236"), Color("#9E5E0A"))
			star_ico.position = Vector2(cx + 16.0, cy - 48.0)
			star_ico.size = Vector2(30, 30)
			star_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			star_ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
			path_canvas.add_child(star_ico)

		# Postcard cherry-seal badge on top-left of Levels 5, 10, 15, 20
		if has_pc:
			var pc_ico: TextureRect = TextureRect.new()
			pc_ico.texture = CozyIcons.get_icon("diary", Color("#FFF8E8"), Color("#7C3048"))
			pc_ico.position = Vector2(cx - 48.0, cy - 46.0)
			pc_ico.size = Vector2(28, 28)
			pc_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			pc_ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
			path_canvas.add_child(pc_ico)

		# Clean cream pill label centered BELOW the stepping stone (zero star/badge overlap!)
		var lbl_pill: PanelContainer = PanelContainer.new()
		lbl_pill.position = Vector2(clampf(cx - 92.0, 8.0, 560.0 - 192.0), cy + 36.0)
		lbl_pill.size = Vector2(184.0, 26.0)
		lbl_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var lpsb: StyleBoxFlat = StyleBoxFlat.new()
		lpsb.bg_color = Color(1.0, 0.98, 0.93, 0.90) if unlocked else Color(0.92, 0.87, 0.78, 0.75)
		lpsb.border_color = node_col.darkened(0.22) if unlocked else Color("#B8A58C")
		lpsb.set_border_width_all(2)
		lpsb.set_corner_radius_all(12)
		lpsb.content_margin_left = 8
		lpsb.content_margin_right = 8
		lpsb.content_margin_top = 2
		lpsb.content_margin_bottom = 2
		lbl_pill.add_theme_stylebox_override("panel", lpsb)

		var name_lbl: Label = Label.new()
		name_lbl.text = str(s["name"])
		name_lbl.add_theme_font_size_override("font_size", 14)
		if df != null:
			name_lbl.add_theme_font_override("font", df)
		name_lbl.add_theme_color_override("font_color", AppConfig.TEXT_DARK if unlocked else AppConfig.TEXT_MUTED)
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl_pill.add_child(name_lbl)
		path_canvas.add_child(lbl_pill)

		local_idx += 1

	path_canvas.node_centers = centers
	path_canvas.queue_redraw()


# ==============================================================================
# 3. CAMILA TRAVEL DIARY MODAL & POSTCARD VIEWER
# ==============================================================================

func _build_memories_modal() -> void:
	_memories_shell = CozyCraftWidgets.create_modal_shell(
		_modal_root, "Diario de Camila", Color("#984CEB"),
		func() -> void:
			sfx.play("tap_ok")
			close_all_modals(),
		sfx, 632.0
	)
	var body: VBoxContainer = _memories_shell["body"]

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 640)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)

	_memories_body = VBoxContainer.new()
	_memories_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_memories_body.add_theme_constant_override("separation", 14)
	scroll.add_child(_memories_body)
	CozyTouchScroll.attach(scroll)


func _rebuild_memories_gallery() -> void:
	## Phase D — Handcrafted Travel Scrapbook Album (not an administrative stats table!).
	## Separates Destination Badges (chapter seals) from Illustrated Travel Postcards (mounted photos)
	## and sealed mystery envelopes for locked memories.
	if _memories_body == null:
		return
	for ch: Node in _memories_body.get_children():
		ch.queue_free()

	var df: Font = AppConfig.get_display_font()

	# 1. Warm Album Title Strip & Destination Chapter Seals Shelf
	var album_hdr: PanelContainer = PanelContainer.new()
	album_hdr.add_theme_stylebox_override("panel", AppConfig.make_panel_style(Color("#FFF5DE"), Color("#C98A4B"), 20, 3, 12))
	var ah_vb: VBoxContainer = VBoxContainer.new()
	ah_vb.add_theme_constant_override("separation", 8)
	album_hdr.add_child(ah_vb)

	var album_title: Label = Label.new()
	album_title.text = "Álbum del Viaje de Camila"
	album_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	album_title.add_theme_font_size_override("font_size", 20)
	if df != null:
		album_title.add_theme_font_override("font", df)
	album_title.add_theme_color_override("font_color", Color("#7C3A1D"))
	ah_vb.add_child(album_title)

	var seals_row: HBoxContainer = HBoxContainer.new()
	seals_row.alignment = BoxContainer.ALIGNMENT_CENTER
	seals_row.add_theme_constant_override("separation", 10)
	ah_vb.add_child(seals_row)

	for dest: Dictionary in DestinationCatalog.get_destinations():
		if not bool(dest["available"]):
			continue
		var bid: String = str(dest["chapter_badge_id"])
		var has_b: bool = save_manager.earned_badges.has(bid)
		var seal_card: PanelContainer = PanelContainer.new()
		seal_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var s_bg: Color = Color("#E8FBF0") if has_b else Color("#F5E8D0")
		var s_rim: Color = Color("#1EC47C") if has_b else Color("#C4A57B")
		seal_card.add_theme_stylebox_override("panel", AppConfig.make_panel_style(s_bg, s_rim, 14, 2, 8))
		var shb: HBoxContainer = HBoxContainer.new()
		shb.add_theme_constant_override("separation", 6)
		seal_card.add_child(shb)

		var sico: TextureRect = TextureRect.new()
		sico.texture = CozyIcons.get_icon("star_filled" if has_b else "star_empty", Color("#FFD236") if has_b else Color("#C9B79C"), Color("#8F5508"))
		sico.custom_minimum_size = Vector2(24, 24)
		sico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		shb.add_child(sico)

		var svb2: VBoxContainer = VBoxContainer.new()
		svb2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var sn: Label = Label.new()
		sn.text = str(dest["chapter_badge_name"])
		sn.add_theme_font_size_override("font_size", 12)
		if df != null:
			sn.add_theme_font_override("font", df)
		sn.add_theme_color_override("font_color", Color("#14784B") if has_b else AppConfig.TEXT_DARK)
		sn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		svb2.add_child(sn)
		var ss: Label = Label.new()
		ss.text = "Distintivo ganado" if has_b else "Completa %s" % str(dest["name"])
		ss.add_theme_font_size_override("font_size", 11)
		ss.add_theme_color_override("font_color", Color("#189E60") if has_b else AppConfig.TEXT_MUTED)
		svb2.add_child(ss)
		shb.add_child(svb2)
		seals_row.add_child(seal_card)
	_memories_body.add_child(album_hdr)

	# 2. Mounted Scrapbook Postcards (untouched high-res Camila art!) & Sealed Mystery Envelopes
	for pc: Dictionary in DestinationCatalog.get_postcards():
		if not bool(pc["implemented"]):
			continue
		var pc_id: String = str(pc["id"])
		var unlocked: bool = save_manager.unlocked_postcards.has(pc_id)
		var dest_info: Dictionary = DestinationCatalog.get_destination_by_id(str(pc.get("destination_id", "dest_01_cherry_beach")))

		var card: PanelContainer = PanelContainer.new()
		card.add_theme_stylebox_override(
			"panel",
			AppConfig.make_panel_style(Color("#FFFDF7") if unlocked else Color("#F4E8D4"), Color("#D68542") if unlocked else Color("#BAA486"), 22, 3, 14)
		)
		var cvb: VBoxContainer = VBoxContainer.new()
		cvb.add_theme_constant_override("separation", 8)
		card.add_child(cvb)

		var top_row: HBoxContainer = HBoxContainer.new()
		top_row.add_theme_constant_override("separation", 8)
		cvb.add_child(top_row)

		var stamp: PanelContainer = PanelContainer.new()
		stamp.add_theme_stylebox_override("panel", AppConfig.make_panel_style(Color("#FFE8C8") if unlocked else Color("#E5D5BC"), Color("#C9793B") if unlocked else Color("#A8957B"), 10, 2, 5))
		var st_l: Label = Label.new()
		st_l.text = "NIVEL %d • %s" % [int(pc["unlock_level"]), str(dest_info.get("name", "")).to_upper()]
		st_l.add_theme_font_size_override("font_size", 11)
		st_l.add_theme_color_override("font_color", Color("#8F451A") if unlocked else AppConfig.TEXT_MUTED)
		stamp.add_child(st_l)
		top_row.add_child(stamp)

		if unlocked:
			var tl: Label = Label.new()
			tl.text = "«%s»" % str(pc["title"])
			tl.add_theme_font_size_override("font_size", 21)
			if df != null:
				tl.add_theme_font_override("font", df)
			tl.add_theme_color_override("font_color", Color("#7C2B40"))
			cvb.add_child(tl)

			# Polaroid cream mounting mat preserving original high-res art (ZERO auto-pixelation!)
			var mat: PanelContainer = PanelContainer.new()
			mat.add_theme_stylebox_override("panel", AppConfig.make_panel_style(Color("#FFFFFF"), Color("#E6C89E"), 14, 2, 8))
			var img_r: TextureRect = TextureRect.new()
			img_r.custom_minimum_size = Vector2(0, 232)
			img_r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			img_r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			img_r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			img_r.texture = load(str(pc["image_path"])) as Texture2D
			mat.add_child(img_r)
			cvb.add_child(mat)

			var cap: Label = Label.new()
			cap.text = str(pc["caption"])
			cap.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			cap.add_theme_font_size_override("font_size", 14)
			cap.add_theme_color_override("font_color", AppConfig.TEXT_DARK)
			cvb.add_child(cap)

			var view_btn: Button = Button.new()
			view_btn.text = "Observar en Grande"
			view_btn.icon = CozyIcons.get_icon("diary", Color("#FFF9ED"), Color("#0B5070"))
			view_btn.add_theme_constant_override("icon_max_width", 24)
			view_btn.custom_minimum_size = Vector2(0, 48)
			view_btn.add_theme_font_size_override("font_size", 16)
			CozyCraftWidgets.style_candy_button(view_btn, Color("#1EA8D8"), Color("#FFFFFF"), 16, 4, sfx, true)
			view_btn.pressed.connect(func() -> void:
				sfx.play("tap_ok")
				open_postcard_viewer(pc_id)
			)
			cvb.add_child(view_btn)
		else:
			# Sealed Mystery Envelope look for undiscovered postcards!
			var env_row: HBoxContainer = HBoxContainer.new()
			env_row.add_theme_constant_override("separation", 12)
			cvb.add_child(env_row)

			var seal_ico: TextureRect = TextureRect.new()
			seal_ico.texture = CozyIcons.get_icon("lock", Color("#FFF8E8"), Color("#8F451A"))
			seal_ico.custom_minimum_size = Vector2(44, 44)
			seal_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			env_row.add_child(seal_ico)

			var env_vb: VBoxContainer = VBoxContainer.new()
			env_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var env_t: Label = Label.new()
			env_t.text = "Sobre Sellado — Recuerdo por Descubrir"
			env_t.add_theme_font_size_override("font_size", 16)
			if df != null:
				env_t.add_theme_font_override("font", df)
			env_t.add_theme_color_override("font_color", AppConfig.TEXT_DARK)
			env_vb.add_child(env_t)
			var hint: Label = Label.new()
			hint.text = "Completa el Nivel %d para abrir esta postal y guardarla en tu álbum." % int(pc.get("unlock_level", 5))
			hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			hint.add_theme_font_size_override("font_size", 13)
			hint.add_theme_color_override("font_color", AppConfig.TEXT_MUTED)
			env_vb.add_child(hint)
			env_row.add_child(env_vb)

		_memories_body.add_child(card)


func _build_postcard_viewer_modal() -> void:
	_postcard_shell = CozyCraftWidgets.create_modal_shell(
		_modal_root, "Postal de Camila", Color("#FF8A54"),
		func() -> void:
			sfx.play("tap_ok")
			CozyUIAnimator.pop_out_modal(_postcard_shell["backdrop"], _postcard_shell["card"]),
		sfx, 636.0
	)
	var body: VBoxContainer = _postcard_shell["body"]

	var img_frame: PanelContainer = PanelContainer.new()
	img_frame.add_theme_stylebox_override("panel", AppConfig.make_panel_style(Color("#FFFDF8"), Color("#D4A16A"), 18, 4, 8))
	_postcard_viewer_img = TextureRect.new()
	_postcard_viewer_img.custom_minimum_size = Vector2(0, 400)
	_postcard_viewer_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_postcard_viewer_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	img_frame.add_child(_postcard_viewer_img)
	body.add_child(img_frame)

	_postcard_viewer_caption = Label.new()
	_postcard_viewer_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_postcard_viewer_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_postcard_viewer_caption.add_theme_font_size_override("font_size", 16)
	body.add_child(_postcard_viewer_caption)


# ==============================================================================
# 4. CLEAN PLAYER-ONLY SETTINGS & SAFE RESET CONFIRMATION MODAL
# ==============================================================================

func _build_settings_modal() -> void:
	## Strictly player-facing Settings (ZERO developer tools, ZERO editor buttons per M5 Section 3!).
	_settings_shell = CozyCraftWidgets.create_modal_shell(
		_modal_root, "Ajustes", Color("#FFAE2B"),
		func() -> void:
			sfx.play("tap_ok")
			close_all_modals(),
		sfx, 614.0
	)
	var vb_outer: VBoxContainer = _settings_shell["body"]
	var set_scroll: ScrollContainer = ScrollContainer.new()
	set_scroll.custom_minimum_size = Vector2(0, 560)
	set_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb_outer.add_child(set_scroll)
	var vb: VBoxContainer = VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 12)
	set_scroll.add_child(vb)
	CozyTouchScroll.attach(set_scroll)

	vb.add_child(_make_setting_heading("map", "Estilo Visual del Escenario"))
	var st_row: HBoxContainer = HBoxContainer.new()
	st_row.add_theme_constant_override("separation", 8)
	vb.add_child(st_row)
	_style_buttons.clear()
	for st_e: Array in [["pixel_art_prototype", "Pixel Art Premium"], ["3d_miniature", "Miniatura 3D"]]:
		var sid: String = str(st_e[0])
		var sbtn: Button = Button.new()
		sbtn.text = str(st_e[1])
		sbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sbtn.custom_minimum_size = Vector2(0, 56)
		sbtn.add_theme_font_size_override("font_size", 17)
		sbtn.pressed.connect(func() -> void:
			save_manager.visual_style = sid
			ProgressionObserver.record_visual_style_used(save_manager, sid)
			_refresh_style_buttons()
			sfx.play("tap_ok")
		)
		st_row.add_child(sbtn)
		_style_buttons[sid] = sbtn

	vb.add_child(_make_setting_heading("sand", "Densidad de Arena"))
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
	_density_info_lbl.add_theme_font_size_override("font_size", 14)
	_density_info_lbl.add_theme_color_override("font_color", AppConfig.TEXT_MUTED)
	vb.add_child(_density_info_lbl)

	vb.add_child(_make_setting_heading("music", "Ambiente natural por destino"))
	_music_slider = HSlider.new()
	_music_slider.min_value = 0.0
	_music_slider.max_value = 1.0
	_music_slider.step = 0.05
	_music_slider.value_changed.connect(func(v: float) -> void:
		save_manager.music_volume = v
		sfx.apply_settings(save_manager)
		save_manager.save_data()
	)
	vb.add_child(_music_slider)

	vb.add_child(_make_setting_heading("sound", "Efectos de sonido (SFX)"))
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
	_vib_toggle.icon = CozyIcons.get_icon("haptic", Color("#F25C7D"), Color("#5C1828"))
	_vib_toggle.add_theme_constant_override("icon_max_width", 26)
	_vib_toggle.add_theme_font_size_override("font_size", 18)
	_vib_toggle.toggled.connect(func(on: bool) -> void:
		save_manager.vibration_enabled = on
		sfx.apply_settings(save_manager)
		save_manager.save_data()
		if on:
			sfx.vibrate(22)
	)
	vb.add_child(_vib_toggle)

	vb.add_child(_make_setting_heading("diary", "Respaldo Local de Progreso (100% Offline)"))
	var bak_row: HBoxContainer = HBoxContainer.new()
	bak_row.add_theme_constant_override("separation", 8)
	vb.add_child(bak_row)

	var exp_btn: Button = Button.new()
	exp_btn.text = "Guardar Respaldo"
	exp_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	exp_btn.custom_minimum_size = Vector2(0, 50)
	exp_btn.add_theme_font_size_override("font_size", 15)
	CozyCraftWidgets.style_candy_button(exp_btn, Color("#1EA8D8"), Color("#FFFFFF"), 15, 4, sfx, true)
	exp_btn.pressed.connect(func() -> void:
		var res: Dictionary = save_manager.export_backup_to_file()
		if bool(res.get("ok", false)):
			sfx.play("arrived")
			if _backup_status_lbl != null:
				_backup_status_lbl.text = "Respaldo guardado (%d niveles, %d postales)" % [int(res["levels"]), int(res["postcards"])]
				_backup_status_lbl.add_theme_color_override("font_color", Color("#14784B"))
		else:
			sfx.play("tap_blocked")
			if _backup_status_lbl != null:
				_backup_status_lbl.text = "No se pudo guardar el respaldo local."
				_backup_status_lbl.add_theme_color_override("font_color", Color("#C23636"))
	)
	bak_row.add_child(exp_btn)

	var imp_btn: Button = Button.new()
	imp_btn.text = "Restaurar Respaldo"
	imp_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	imp_btn.custom_minimum_size = Vector2(0, 50)
	imp_btn.add_theme_font_size_override("font_size", 15)
	CozyCraftWidgets.style_candy_button(imp_btn, Color("#8E5CE6"), Color("#FFFFFF"), 15, 4, sfx, true)
	imp_btn.pressed.connect(func() -> void:
		var res: Dictionary = save_manager.import_backup_from_file()
		if bool(res.get("ok", false)):
			sfx.play("vehicle_full")
			_sync_settings_controls()
			_refresh_progress_ui()
			if _backup_status_lbl != null:
				_backup_status_lbl.text = "Progreso restaurado (%d niveles, %d postales)" % [int(res["levels"]), int(res["postcards"])]
				_backup_status_lbl.add_theme_color_override("font_color", Color("#14784B"))
		else:
			sfx.play("tap_blocked")
			if _backup_status_lbl != null:
				var reason: String = str(res.get("reason", ""))
				_backup_status_lbl.text = "Aún no existe un respaldo guardado." if reason == "backup_not_found" else "El respaldo no es válido; tu progreso sigue intacto."
				_backup_status_lbl.add_theme_color_override("font_color", Color("#9E5420"))
	)
	bak_row.add_child(imp_btn)

	_backup_status_lbl = Label.new()
	_backup_status_lbl.text = "Tu progreso se protege automáticamente en este dispositivo."
	_backup_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_backup_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_backup_status_lbl.add_theme_font_size_override("font_size", 13)
	_backup_status_lbl.add_theme_color_override("font_color", AppConfig.TEXT_MUTED)
	vb.add_child(_backup_status_lbl)

	var reset_btn: Button = Button.new()
	reset_btn.text = "Reiniciar progreso de niveles"
	reset_btn.custom_minimum_size = Vector2(0, 48)
	reset_btn.add_theme_font_size_override("font_size", 15)
	CozyCraftWidgets.style_candy_button(reset_btn, Color("#E9967A"), Color("#FFFFFF"), 16, 4, sfx, true)
	reset_btn.pressed.connect(func() -> void:
		sfx.play("tap_ok")
		open_reset_confirm_modal()
	)
	vb.add_child(reset_btn)

	var done_btn: Button = Button.new()
	done_btn.text = "Listo"
	done_btn.custom_minimum_size = Vector2(0, 56)
	done_btn.add_theme_font_size_override("font_size", 22)
	CozyCraftWidgets.style_candy_button(done_btn, Color("#1EC47C"), Color("#FFFFFF"), 20, 6, sfx, true)
	done_btn.pressed.connect(func() -> void:
		sfx.play("tap_ok")
		close_all_modals()
	)
	vb.add_child(done_btn)


func _build_confirm_reset_modal() -> void:
	_confirm_reset_shell = CozyCraftWidgets.create_modal_shell(
		_modal_root, "¿Reiniciar Viaje?", Color("#EE5253"),
		func() -> void:
			sfx.play("tap_ok")
			CozyUIAnimator.pop_out_modal(_confirm_reset_shell["backdrop"], _confirm_reset_shell["card"]),
		sfx, 540.0
	)
	var vb: VBoxContainer = _confirm_reset_shell["body"]

	var msg: Label = Label.new()
	msg.text = "Esto volverá tu avance al Nivel 1 y cerrará las postales desbloqueadas.\n¿Segura que quieres empezar de nuevo?"
	msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	msg.add_theme_font_size_override("font_size", 16)
	vb.add_child(msg)

	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	vb.add_child(row)

	var cancel_btn: Button = Button.new()
	cancel_btn.text = "Cancelar"
	cancel_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cancel_btn.custom_minimum_size = Vector2(0, 54)
	cancel_btn.add_theme_font_size_override("font_size", 18)
	CozyCraftWidgets.style_candy_button(cancel_btn, Color("#1EA8D8"), Color("#FFFFFF"), 18, 5, sfx, true)
	cancel_btn.pressed.connect(func() -> void:
		sfx.play("tap_ok")
		CozyUIAnimator.pop_out_modal(_confirm_reset_shell["backdrop"], _confirm_reset_shell["card"])
	)
	row.add_child(cancel_btn)

	var yes_btn: Button = Button.new()
	yes_btn.text = "Sí, reiniciar"
	yes_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	yes_btn.custom_minimum_size = Vector2(0, 54)
	yes_btn.add_theme_font_size_override("font_size", 18)
	CozyCraftWidgets.style_candy_button(yes_btn, Color("#EE5253"), Color("#FFFFFF"), 18, 5, sfx, true)
	yes_btn.pressed.connect(func() -> void:
		save_manager.reset_progress()
		_refresh_progress_ui()
		sfx.play("tap_blocked")
		close_all_modals()
	)
	row.add_child(yes_btn)


func _make_setting_heading(icon_name: String, label_text: String) -> HBoxContainer:
	var hb: HBoxContainer = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	var ico: TextureRect = TextureRect.new()
	ico.texture = CozyIcons.get_icon(icon_name, Color("#FFAE2B"), Color("#5E3514"))
	ico.custom_minimum_size = Vector2(26, 26)
	ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hb.add_child(ico)
	var lbl: Label = Label.new()
	lbl.text = label_text
	lbl.add_theme_font_size_override("font_size", 16)
	lbl.add_theme_color_override("font_color", AppConfig.TEXT_DARK)
	hb.add_child(lbl)
	return hb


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


# ==============================================================================
# Internal Crafted Visual Controls (Living Menu Diorama, Logo Crest, Path, Swatch)
# ==============================================================================

class _CozyLogoCrest:
	extends Control

	func _draw() -> void:
		var f: Font = AppConfig.get_display_font()
		if f == null:
			f = ThemeDB.fallback_font
		var cx: float = size.x * 0.5
		# Soft feather-edged warm sunlit glow behind floating logo (zero hard circular edge!)
		draw_circle(Vector2(cx, 56.0), 170.0, Color(1.0, 0.97, 0.85, 0.04))
		draw_circle(Vector2(cx, 56.0), 120.0, Color(1.0, 0.97, 0.85, 0.04))
		draw_circle(Vector2(cx, 56.0), 75.0, Color(1.0, 0.97, 0.85, 0.05))

		var title: String = "COZY SAND"
		var fsz: int = 62
		var t_sz: Vector2 = f.get_string_size(title, HORIZONTAL_ALIGNMENT_CENTER, -1, fsz)
		var pos: Vector2 = Vector2(cx - t_sz.x * 0.5, 76.0)
		# Deep caramel shadow + thick cocoa game-logo outline + warm cream-gold fill
		draw_string_outline(f, pos + Vector2(0.0, 6.0), title, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, 16, Color(0.20, 0.08, 0.03, 0.65))
		draw_string_outline(f, pos, title, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, 13, Color("#5A2C12"))
		draw_string_outline(f, pos - Vector2(0.0, 1.5), title, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, 6, Color("#FFE28A"))
		draw_string(f, pos, title, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, Color("#FFFDF5"))

		# Six vibrant signature sand-color pearls curving gracefully below the logo
		var cols: Array[Color] = [
			SandColorPalette.get_sand_color(AppConfig.COLOR_STRAWBERRY),
			SandColorPalette.get_sand_color(AppConfig.COLOR_SKY),
			SandColorPalette.get_sand_color(AppConfig.COLOR_LEMON),
			SandColorPalette.get_sand_color(AppConfig.COLOR_MINT),
			SandColorPalette.get_sand_color(AppConfig.COLOR_LAVENDER),
			SandColorPalette.get_sand_color(AppConfig.COLOR_PEACH),
		]
		for i: int in range(cols.size()):
			var px: float = cx + (float(i) - 2.5) * 28.0
			var py: float = 98.0 + absf(float(i) - 2.5) * 1.4
			draw_circle(Vector2(px, py + 2.0), 8.5, Color(0.20, 0.09, 0.03, 0.45))
			draw_circle(Vector2(px, py), 7.5, Color("#5A2C12"))
			draw_circle(Vector2(px, py), 5.6, cols[i])
			draw_circle(Vector2(px - 1.6, py - 1.6), 2.0, Color(1.0, 1.0, 1.0, 0.60))


class _LivingMenuDioramaOverlay:
	extends Control

	var _t: float = 0.0
	var _is_forest: bool = false
	var _ground_col: Color = Color("#E8BC6B")
	var _ground_deep: Color = Color("#C99443")

	func apply_theme(th: Dictionary) -> void:
		_is_forest = str(th.get("prop_style", "beach")) == "forest"
		_ground_col = th.get("backdrop_ground", Color("#E8BC6B"))
		_ground_deep = th.get("backdrop_ground_deep", Color("#C99443"))
		queue_redraw()

	func step_diorama(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		if w < 10.0 or h < 10.0:
			return

		# Subtle top atmospheric scrim so logo & floating pills read crisply over full-bleed art
		var top_col: Color = Color(0.06, 0.16, 0.24, 0.46) if _is_forest else Color(0.08, 0.46, 0.68, 0.36)
		for i: int in range(8):
			var frac: float = 1.0 - (float(i) / 8.0)
			draw_rect(Rect2(0.0, float(i) * (h * 0.034), w, h * 0.036), Color(top_col.r, top_col.g, top_col.b, top_col.a * frac * frac))

		# Animated ambient sky sparkles / drifting sunlit clouds or golden fireflies
		if _is_forest:
			for k: int in range(14):
				var fx: float = fposmod(0.08 + float(k) * 0.17 + sin(_t * 0.6 + float(k)) * 0.03, 0.92) * w
				var fy: float = (0.14 + float(k % 5) * 0.14) * h + cos(_t * 1.1 + float(k) * 1.4) * 14.0
				var a: float = 0.30 + 0.55 * (0.5 + 0.5 * sin(_t * 2.6 + float(k) * 1.9))
				draw_circle(Vector2(fx, fy), 10.0, Color(1.0, 0.92, 0.45, a * 0.26))
				draw_circle(Vector2(fx, fy), 3.6, Color(1.0, 0.97, 0.72, a))
		else:
			var drift: float = sin(_t * 0.32) * 18.0
			var c_col: Color = Color(1.0, 1.0, 1.0, 0.22)
			draw_circle(Vector2(w * 0.14 + drift, h * 0.09), 44.0, c_col)
			draw_circle(Vector2(w * 0.22 + drift, h * 0.08), 52.0, c_col)
			draw_circle(Vector2(w * 0.84 - drift * 0.8, h * 0.11), 46.0, c_col)

		# Soft bottom warm ground bank framing the thumb dock + miniature cruising toy-car road!
		var bank_y: float = h - 220.0
		for s_i: int in range(10):
			var u: float = float(s_i) / 10.0
			draw_rect(Rect2(0.0, bank_y + u * 220.0, w, 24.0), Color(_ground_deep.r, _ground_deep.g, _ground_deep.b, u * 0.78))

		# Miniature sandy/cobblestone road strip along the very bottom
		var road_y: float = h - 54.0
		draw_rect(Rect2(0.0, road_y - 4.0, w, 46.0), Color("#7D5836"))
		draw_rect(Rect2(0.0, road_y, w, 38.0), Color("#695E54"))
		for d: int in range(12):
			var dx: float = fposmod(float(d) * 72.0 - _t * 16.0, w + 72.0) - 36.0
			draw_rect(Rect2(dx, road_y + 17.0, 34.0, 4.0), Color("#F4E7CC", 0.72))

		# Three adorable miniature Cozy Sand toy vehicles cruising across the bottom diorama!
		var cars: Array[Dictionary] = [
			{"offset": 0.12, "spd": 0.068, "len": 44.0, "col": SandColorPalette.get_sand_color(AppConfig.COLOR_STRAWBERRY)},
			{"offset": 0.52, "spd": 0.056, "len": 60.0, "col": SandColorPalette.get_sand_color(AppConfig.COLOR_SKY)},
			{"offset": 0.84, "spd": 0.062, "len": 74.0, "col": SandColorPalette.get_sand_color(AppConfig.COLOR_LEMON)},
		]
		for car: Dictionary in cars:
			var cx: float = fposmod(float(car["offset"]) + _t * float(car["spd"]), 1.24) * w - w * 0.12
			var clen: float = float(car["len"])
			var ccol: Color = car["col"]
			var cy: float = road_y + 12.0
			# Tiny dust puff behind toy car
			draw_circle(Vector2(cx - 10.0, cy + 12.0), 4.5, Color(1.0, 0.96, 0.86, 0.42))
			# Shadow + miniature rounded body + cream stripe + windows + wheels
			draw_rect(Rect2(cx + 2.0, cy + 16.0, clen, 5.0), Color(0.12, 0.07, 0.03, 0.35))
			var body_sb: StyleBoxFlat = StyleBoxFlat.new()
			body_sb.bg_color = ccol
			body_sb.border_color = ccol.darkened(0.42)
			body_sb.set_border_width_all(2)
			body_sb.set_corner_radius_all(8)
			draw_style_box(body_sb, Rect2(cx, cy - 2.0, clen, 18.0))
			draw_rect(Rect2(cx + 4.0, cy + 1.0, clen - 12.0, 6.0), Color("#D8F4FF", 0.82))
			draw_circle(Vector2(cx + 11.0, cy + 16.0), 5.0, Color("#2E282A"))
			draw_circle(Vector2(cx + clen - 11.0, cy + 16.0), 5.0, Color("#2E282A"))
			draw_circle(Vector2(cx + 11.0, cy + 16.0), 2.2, Color("#FFF4D4"))
			draw_circle(Vector2(cx + clen - 11.0, cy + 16.0), 2.2, Color("#FFF4D4"))


class _SteppingStonePathCanvas:
	extends Control

	var bg_tint: Color = Color("#F5CE7E")
	var path_tint: Color = Color("#E8CD9A")
	var node_centers: Array[Vector2] = []

	func _draw() -> void:
		var r: Rect2 = Rect2(Vector2.ZERO, size)
		var bg_sb: StyleBoxFlat = StyleBoxFlat.new()
		bg_sb.bg_color = bg_tint.lightened(0.55)
		bg_sb.set_corner_radius_all(20)
		draw_style_box(bg_sb, r)

		# Winding cozy footpath connecting all 10 journey medallions
		for i: int in range(node_centers.size() - 1):
			var a: Vector2 = node_centers[i]
			var b: Vector2 = node_centers[i + 1]
			draw_line(a, b, Color("#A87946", 0.45), 22.0, true)
			draw_line(a, b, path_tint, 14.0, true)
			# Dotted trail pebbles along path
			for step_k: int in range(1, 5):
				var u: float = float(step_k) / 5.0
				draw_circle(a.lerp(b, u), 2.8, Color("#FFF9EA", 0.72))


class _MiniWorldSwatch:
	extends Control

	var sky_col: Color = Color("#46C6F4")
	var mid_col: Color = Color("#DDF7F5")
	var ground_col: Color = Color("#F5CE7E")
	var is_locked: bool = false
	var is_done: bool = false

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		draw_rect(Rect2(2.0, 2.0, w - 4.0, h * 0.46), sky_col)
		draw_rect(Rect2(2.0, h * 0.46, w - 4.0, h * 0.16), mid_col)
		draw_rect(Rect2(2.0, h * 0.62, w - 4.0, h * 0.36 - 2.0), ground_col)
		draw_circle(Vector2(w * 0.74, h * 0.25), 9.0, Color(1.0, 0.96, 0.72, 0.85))
		var rim_sb: StyleBoxFlat = StyleBoxFlat.new()
		rim_sb.bg_color = Color(0, 0, 0, 0)
		rim_sb.border_color = Color("#9A6533") if not is_locked else Color("#A59580")
		rim_sb.set_border_width_all(3)
		rim_sb.set_corner_radius_all(14)
		draw_style_box(rim_sb, Rect2(Vector2.ZERO, size))
		if is_locked:
			var lock_t: Texture2D = CozyIcons.get_icon("lock", Color("#FFF8E8"), Color("#5D4F40"))
			draw_texture_rect(lock_t, Rect2(w * 0.25, h * 0.25, w * 0.5, h * 0.5), false)
		elif is_done:
			var star_t: Texture2D = CozyIcons.get_icon("star_filled", Color("#FFD236"), Color("#8F5408"))
			draw_texture_rect(star_t, Rect2(w * 0.25, h * 0.22, w * 0.5, h * 0.5), false)
