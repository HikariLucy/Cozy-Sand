class_name TravelMapOverlay
extends Control

## Cozy Sand — Full-Screen Immersive Navigable Travel Map (10 Playable Regions: Levels 1–100 + Grand Finale Monument).
## Features:
## - Non-overlapping sticky top header in a VBoxContainer above ScrollContainer (ZERO overlap on Level 1!).
## - True Android touch-drag + velocity inertia scrolling via CozyTouchScroll (zero button-drag conflict).
## - Viewport-culled LRU baked PixelBiomeAtlas Wang-autotiled terrain (MAX 4 regions resident in GPU memory!)
##   across all 10 destinations:
##     1. Playa de las Cerezas (1–10)       6. Valle de los Girasoles (51–60)
##     2. Bosque de las Luciérnagas (11–20) 7. Oasis Dorado (61–70)
##     3. Jardín de Sakura (21–30)          8. Ciudad de los Faroles (71–80)
##     4. Pueblo de los Dulces (31–40)      9. Islas de las Nubes (81–90)
##     5. Alpes Nevados (41–50)            10. Hogar, dulce hogar (91–100)
## - Smooth organic cubic Bezier S-curve trails threading through large 80–86px tactile level medallions.
## - Zero Star-on-Pill overlap + crisp bold Fredoka typography + PixelLab Camila idle/walk/celebrate.
## - Collectible postcard medallions beside all 20 milestones (5, 10, 15, ..., 100).
## - Grand Campaign Finale Monument below Level 100 to revisit the Finale celebration at any time.

signal level_selected(level_num: int)
signal diary_requested()
signal finale_requested()
signal closed()

static var open_map_on_menu_ready: bool = false
static var pending_walk_from_level: int = -1
static var pending_walk_to_level: int = -1

const MAP_WIDTH: float = 720.0
const REGION_SPAN_Y: float = 1210.0
const FINALE_START_Y: float = 12100.0
const MAP_HEIGHT: float = 12440.0
const MAX_BAKED_REGIONS: int = 4

var save_manager: SaveManager = null
var sfx: SoundFX = null

var _scroll: ScrollContainer = null
var _touch_scroll: CozyTouchScroll = null
var _map_canvas: _TravelMapCanvas = null
var _top_margin: MarginContainer = null
var _progress_lbl: Label = null
var _arrival_banner: PanelContainer = null
var _arrival_lbl: Label = null
var _camila_sprite: TextureRect = null
var _camila_anim_t: float = 0.0
var _walk_active: bool = false
var _celebrate_timer: float = 0.0
var _walk_from_pos: Vector2 = Vector2.ZERO
var _walk_to_pos: Vector2 = Vector2.ZERO
var _walk_elapsed: float = 0.0
var _walk_duration: float = 1.15
var _walk_target_level: int = -1
var _walk_crosses_region: bool = false
var _node_positions: Dictionary = {}  # level_num -> Vector2
var _region_containers: Array[Control] = []  # 10 viewport-culled region node containers (cuts layout/draw 5x!)
var _finale_monument: Control = null


func setup(p_save: SaveManager, p_sfx: SoundFX) -> void:
	save_manager = p_save
	sfx = p_sfx
	if _scroll == null:
		_build_ui()


func get_scroll_container() -> ScrollContainer:
	return _scroll


func get_touch_scroll() -> CozyTouchScroll:
	return _touch_scroll


func _build_ui() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	z_index = 0

	var bg_base: ColorRect = ColorRect.new()
	bg_base.color = Color("#1F9EC4")
	bg_base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg_base)

	var root_vb: VBoxContainer = VBoxContainer.new()
	root_vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_vb.add_theme_constant_override("separation", 0)
	add_child(root_vb)

	# Persistent Top HUD Bar respecting Android top/side safe area (never covers Level 1!)
	_top_margin = MarginContainer.new()
	_top_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vb.add_child(_top_margin)
	AppConfig.apply_safe_area_margins(_top_margin, 10)
	_top_margin.add_theme_constant_override("margin_bottom", 8)

	var top_bar_panel: PanelContainer = PanelContainer.new()
	top_bar_panel.add_theme_stylebox_override(
		"panel",
		AppConfig.make_panel_style(Color(1.0, 0.98, 0.93, 0.98), Color("#B56F31"), 22, 3, 10)
	)
	_top_margin.add_child(top_bar_panel)

	var hdr: HBoxContainer = HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 10)
	top_bar_panel.add_child(hdr)

	var back_btn: Button = CozyCraftWidgets.create_round_icon_button("back", Color("#1EA8D8"), 60, sfx)
	back_btn.tooltip_text = "Volver"
	back_btn.pressed.connect(func() -> void:
		if sfx != null:
			sfx.play("tap_ok")
		close_map()
	)
	hdr.add_child(back_btn)

	var title_vb: VBoxContainer = VBoxContainer.new()
	title_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_vb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	title_vb.add_theme_constant_override("separation", 2)
	hdr.add_child(title_vb)

	var df: Font = AppConfig.get_display_font()
	var title_lbl: Label = Label.new()
	title_lbl.text = "Mapa del Viaje"
	title_lbl.add_theme_font_size_override("font_size", 25)
	if df != null:
		title_lbl.add_theme_font_override("font", df)
	title_lbl.add_theme_color_override("font_color", AppConfig.TEXT_DARK)
	title_vb.add_child(title_lbl)

	_progress_lbl = Label.new()
	_progress_lbl.text = "Playa de las Cerezas • 0/100 niveles"
	_progress_lbl.add_theme_font_size_override("font_size", 16)
	_progress_lbl.add_theme_color_override("font_color", Color("#6B4423"))
	_progress_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title_vb.add_child(_progress_lbl)

	var jump_btn: Button = CozyCraftWidgets.create_round_icon_button("map", Color("#1EC47C"), 58, sfx)
	jump_btn.tooltip_text = "Ir a mi nivel actual"
	jump_btn.pressed.connect(func() -> void:
		if sfx != null:
			sfx.play("tap_ok")
		jump_to_current_level()
	)
	hdr.add_child(jump_btn)

	var diary_btn: Button = Button.new()
	diary_btn.text = "Diario"
	diary_btn.icon = CozyIcons.get_icon("diary", Color("#FFF9ED"), Color("#4B1F78"))
	diary_btn.add_theme_constant_override("icon_max_width", 26)
	diary_btn.custom_minimum_size = Vector2(128, 58)
	diary_btn.add_theme_font_size_override("font_size", 19)
	CozyCraftWidgets.style_candy_button(diary_btn, Color("#984CEB"), Color("#FFFFFF"), 18, 5, sfx, true)
	diary_btn.pressed.connect(func() -> void:
		if sfx != null:
			sfx.play("tap_ok")
		diary_requested.emit()
	)
	hdr.add_child(diary_btn)

	# Edge-to-edge full-screen vertically scrollable world viewport right below header!
	_scroll = ScrollContainer.new()
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	root_vb.add_child(_scroll)

	_map_canvas = _TravelMapCanvas.new()
	_map_canvas.custom_minimum_size = Vector2(MAP_WIDTH, MAP_HEIGHT)
	_map_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_map_canvas.mouse_filter = Control.MOUSE_FILTER_PASS
	_scroll.add_child(_map_canvas)

	_touch_scroll = CozyTouchScroll.attach(_scroll)
	var vbar: VScrollBar = _scroll.get_v_scroll_bar()
	if vbar != null:
		vbar.value_changed.connect(func(_val: float) -> void:
			_sync_canvas_viewport()
		)

	# Non-blocking cozy toast banner introducing a newly reached destination (auto-fades cleanly!)
	_arrival_banner = PanelContainer.new()
	_arrival_banner.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_arrival_banner.offset_left = -280.0
	_arrival_banner.offset_right = 280.0
	_arrival_banner.offset_top = -124.0
	_arrival_banner.offset_bottom = -36.0
	_arrival_banner.visible = false
	_arrival_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_arrival_banner.add_theme_stylebox_override("panel", AppConfig.make_panel_style(Color("#FFF9ED"), Color("#1EC47C"), 24, 4, 14))
	_arrival_lbl = Label.new()
	_arrival_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_arrival_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_arrival_lbl.add_theme_font_size_override("font_size", 19)
	if df != null:
		_arrival_lbl.add_theme_font_override("font", df)
	_arrival_lbl.add_theme_color_override("font_color", AppConfig.TEXT_DARK)
	_arrival_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_arrival_banner.add_child(_arrival_lbl)
	add_child(_arrival_banner)


func open_map(walk_from_lvl: int = -1, walk_to_lvl: int = -1) -> void:
	if _scroll == null:
		_build_ui()
	rebuild_map()
	visible = true
	if _arrival_banner != null:
		_arrival_banner.visible = false
	if DisplayServer.get_name() == "headless" or not is_inside_tree():
		modulate.a = 1.0
	else:
		modulate.a = 0.0
		var tw: Tween = create_tween()
		tw.tween_property(self, "modulate:a", 1.0, 0.18)

	var active_lvl: int = clampi(save_manager.highest_unlocked_level if save_manager != null else 1, 1, LevelCatalog.LEVEL_COUNT)
	if walk_from_lvl >= 1 and walk_to_lvl >= 1 and _node_positions.has(walk_from_lvl) and _node_positions.has(walk_to_lvl):
		_start_camila_walk(walk_from_lvl, walk_to_lvl)
		_scroll_to_level(walk_to_lvl)
	else:
		_walk_active = false
		_celebrate_timer = 0.0
		_place_camila_at_level(active_lvl)
		_scroll_to_level(active_lvl)
	_sync_canvas_viewport()


func close_map() -> void:
	if visible:
		visible = false
		closed.emit()


static func get_baked_region_cache_count() -> int:
	return _TravelMapCanvas.get_baked_region_count()


static func clear_baked_region_cache() -> void:
	_TravelMapCanvas.clear_baked_cache()


func jump_to_current_level() -> void:
	var active_lvl: int = clampi(save_manager.highest_unlocked_level if save_manager != null else 1, 1, LevelCatalog.LEVEL_COUNT)
	_scroll_to_level(active_lvl)
	_sync_canvas_viewport()


func _sync_canvas_viewport() -> void:
	if _map_canvas == null or _scroll == null:
		return
	var sy: float = float(_scroll.scroll_vertical)
	var vh: float = maxf(960.0, _scroll.size.y if _scroll.size.y > 10.0 else 1280.0)
	_map_canvas.set_viewport_window(sy, sy + vh)
	# Viewport-cull off-screen region Control containers so scrolling 100 levels stays ultra-smooth!
	var cmin: float = sy - 380.0
	var cmax: float = sy + vh + 380.0
	for r_i: int in range(_region_containers.size()):
		var rc: Control = _region_containers[r_i]
		if rc != null:
			var ry0: float = float(r_i) * REGION_SPAN_Y
			rc.visible = (ry0 + REGION_SPAN_Y >= cmin and ry0 <= cmax)
	if _finale_monument != null:
		_finale_monument.visible = (FINALE_START_Y <= cmax)


func is_walking_animation_active() -> bool:
	return _walk_active


func rebuild_map() -> void:
	if _map_canvas == null:
		return
	for ch: Node in _map_canvas.get_children():
		ch.queue_free()
	_node_positions.clear()
	_region_containers.clear()
	_finale_monument = null

	var completed: Array[int] = save_manager.completed_levels if save_manager != null else []
	var highest: int = clampi(save_manager.highest_unlocked_level if save_manager != null else 1, 1, LevelCatalog.LEVEL_COUNT)
	var unlocked_pcs: Array[String] = save_manager.unlocked_postcards if save_manager != null else []
	var df: Font = AppConfig.get_display_font()

	var active_dest: Dictionary = DestinationCatalog.get_destination_for_level(highest)
	if _progress_lbl != null:
		_progress_lbl.text = "%s • %d/%d niveles • %d/%d postales" % [
			str(active_dest.get("name", "Playa")),
			completed.size(), LevelCatalog.LEVEL_COUNT,
			unlocked_pcs.size(), DestinationCatalog.get_implemented_postcard_count(),
		]

	var summaries: Array[Dictionary] = LevelCatalog.get_level_summaries()
	var palette_cycle: Array[Color] = [
		SandColorPalette.get_sand_color(AppConfig.COLOR_STRAWBERRY),
		SandColorPalette.get_sand_color(AppConfig.COLOR_SKY),
		SandColorPalette.get_sand_color(AppConfig.COLOR_LEMON),
		SandColorPalette.get_sand_color(AppConfig.COLOR_MINT),
		SandColorPalette.get_sand_color(AppConfig.COLOR_LAVENDER),
		SandColorPalette.get_sand_color(AppConfig.COLOR_PEACH),
	]

	var map_w: float = maxf(MAP_WIDTH, size.x)
	_map_canvas.custom_minimum_size = Vector2(map_w, MAP_HEIGHT)

	# Create 10 lightweight region containers for O(1) viewport culling of 300+ off-screen controls!
	for r_c_idx: int in range(10):
		var rc: Control = Control.new()
		rc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_map_canvas.add_child(rc)
		_region_containers.append(rc)

	# Generous organic winding S-curve across all 10 playable regions (Levels 1–100)!
	var x_wave: Array[float] = [0.27, 0.70, 0.72, 0.28, 0.27, 0.71, 0.72, 0.28, 0.28, 0.52]
	var all_centers: Array[Vector2] = []

	for lvl_num: int in range(1, LevelCatalog.LEVEL_COUNT + 1):
		var region_idx: int = clampi((lvl_num - 1) / 10, 0, 9)
		var r_host: Control = _region_containers[region_idx]
		var local_idx: int = (lvl_num - 1) % 10
		var region_y0: float = float(region_idx) * REGION_SPAN_Y + 156.0
		var cx: float = x_wave[local_idx] * map_w
		var cy: float = region_y0 + float(local_idx) * 106.0
		var pos: Vector2 = Vector2(cx, cy)
		_node_positions[lvl_num] = pos
		all_centers.append(pos)

		var unlocked: bool = lvl_num <= highest
		var done: bool = completed.has(lvl_num)
		var is_current: bool = (lvl_num == highest)
		var pc_meta: Dictionary = DestinationCatalog.get_postcard_for_level(lvl_num)
		var has_pc: bool = not pc_meta.is_empty()
		var pc_earned: bool = has_pc and unlocked_pcs.has(str(pc_meta.get("id", "")))

		var node_col: Color = palette_cycle[(lvl_num - 1) % palette_cycle.size()]
		var node_d: float = 86.0 if is_current else 80.0
		var btn: Button = Button.new()
		btn.position = pos - Vector2(node_d * 0.5, node_d * 0.5)
		btn.custom_minimum_size = Vector2(node_d, node_d)
		btn.size = Vector2(node_d, node_d)
		btn.mouse_filter = Control.MOUSE_FILTER_PASS
		if unlocked:
			btn.text = str(lvl_num)
			btn.add_theme_font_size_override("font_size", 35 if is_current else 31)
			var is_light: bool = (node_col == SandColorPalette.get_sand_color(AppConfig.COLOR_LEMON))
			var txt_c: Color = AppConfig.TEXT_DARK if is_light else Color("#FFFFFF")
			CozyCraftWidgets.style_candy_button(btn, node_col, txt_c, int(node_d * 0.5), 7, sfx, true)
			if not is_light:
				btn.add_theme_constant_override("outline_size", 4)
			var target_lvl: int = lvl_num
			btn.pressed.connect(func() -> void:
				if _touch_scroll != null and _touch_scroll.is_click_suppressed():
					return
				if sfx != null:
					sfx.play("tap_ok")
				level_selected.emit(target_lvl)
			)
			if is_current:
				CozyUIAnimator.start_breathing_pulse(btn, 0.065, 0.72)
		else:
			btn.disabled = true
			btn.icon = CozyIcons.get_icon("lock", Color("#FFF8E8"), Color("#6B5B4A"))
			btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
			btn.expand_icon = true
			CozyCraftWidgets.style_candy_button(btn, Color("#CBBCA6"), Color("#7A6A58"), int(node_d * 0.5), 4, null, false)
		r_host.add_child(btn)

		var on_right: bool = cx < map_w * 0.50

		# Golden star crown on the OUTER top shoulder (OPPOSITE the signpost pill — ZERO overlap!)
		if done:
			var star_ico: TextureRect = TextureRect.new()
			star_ico.texture = CozyIcons.get_icon("star_filled", Color("#FFD236"), Color("#8F4F06"))
			var star_dx: float = -58.0 if on_right else 22.0
			star_ico.position = pos + Vector2(star_dx, -58.0)
			star_ico.size = Vector2(34, 34)
			star_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			star_ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
			r_host.add_child(star_ico)

		# Collectible Postcard Milestone Medallion beside Levels 5..100
		if has_pc:
			var pc_badge: Button = CozyCraftWidgets.create_round_icon_button("diary", Color("#F24A6E") if pc_earned else Color("#B8A58C"), 54, sfx, Color("#FFF9ED"))
			var pc_dx: float = -96.0 if on_right else 46.0
			pc_badge.position = pos + Vector2(pc_dx, -22.0)
			pc_badge.tooltip_text = str(pc_meta.get("title", "Postal"))
			pc_badge.mouse_filter = Control.MOUSE_FILTER_PASS
			pc_badge.pressed.connect(func() -> void:
				if _touch_scroll != null and _touch_scroll.is_click_suppressed():
					return
				if sfx != null:
					sfx.play("tap_ok")
				diary_requested.emit()
			)
			r_host.add_child(pc_badge)

		# Carved parchment trail signpost plaque on the open horizontal side of the curve!
		var pill_w: float = 248.0
		var pill: PanelContainer = PanelContainer.new()
		pill.position = Vector2(cx + 50.0, cy - 20.0) if on_right else Vector2(cx - pill_w - 50.0, cy - 20.0)
		pill.size = Vector2(pill_w, 40.0)
		pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var psb: StyleBoxFlat = StyleBoxFlat.new()
		psb.bg_color = Color(1.0, 0.98, 0.92, 0.96) if unlocked else Color(0.92, 0.87, 0.78, 0.84)
		psb.border_color = node_col.darkened(0.24) if unlocked else Color("#A9967D")
		psb.set_border_width_all(3)
		psb.border_width_bottom = 5
		psb.set_corner_radius_all(16)
		psb.shadow_color = Color(0.14, 0.08, 0.03, 0.24)
		psb.shadow_size = 4
		psb.shadow_offset = Vector2(0.0, 2.0)
		psb.content_margin_left = 12
		psb.content_margin_right = 12
		psb.content_margin_top = 4
		psb.content_margin_bottom = 4
		pill.add_theme_stylebox_override("panel", psb)

		var nlbl: Label = Label.new()
		nlbl.text = str(summaries[lvl_num - 1]["name"])
		nlbl.add_theme_font_size_override("font_size", 18)
		if df != null:
			nlbl.add_theme_font_override("font", df)
		nlbl.add_theme_color_override("font_color", AppConfig.TEXT_DARK if unlocked else AppConfig.TEXT_MUTED)
		nlbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nlbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		nlbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pill.add_child(nlbl)
		r_host.add_child(pill)

	# Region Ribbon Landmarks for ALL 10 playable destinations!
	var dests: Array[Dictionary] = DestinationCatalog.get_destinations()
	for r_idx: int in range(mini(10, dests.size())):
		var d_info: Dictionary = dests[r_idx]
		var r_col: Color = d_info.get("accent_color", Color("#1EA7D9"))
		var r_y: float = float(r_idx) * REGION_SPAN_Y + 28.0
		_add_region_banner("%d. %s" % [r_idx + 1, str(d_info["name"])], r_col, r_y, map_w, _region_containers[r_idx])

	# Grand Campaign Finale Monument at the end of Region 10 (Levels 1–100)
	var finale_done: bool = completed.has(LevelCatalog.LEVEL_COUNT)
	var mon: PanelContainer = PanelContainer.new()
	var mon_w: float = minf(map_w - 48.0, 560.0)
	mon.position = Vector2((map_w - mon_w) * 0.5, FINALE_START_Y + 34.0)
	mon.size = Vector2(mon_w, 250.0)
	mon.mouse_filter = Control.MOUSE_FILTER_PASS
	mon.add_theme_stylebox_override(
		"panel",
		AppConfig.make_panel_style(
			Color("#FFF8E8") if finale_done else Color(0.96, 0.92, 0.84, 0.94),
			Color("#E5A21A") if finale_done else Color("#A98E6C"),
			28, 4, 18
		)
	)
	var mon_vb: VBoxContainer = VBoxContainer.new()
	mon_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	mon_vb.add_theme_constant_override("separation", 10)
	mon.add_child(mon_vb)

	var mon_t: Label = Label.new()
	mon_t.text = "Gran Final del Viaje — 10 Destinos" if finale_done else "Meta del Viaje — Nivel 100"
	mon_t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mon_t.add_theme_font_size_override("font_size", 24)
	if df != null:
		mon_t.add_theme_font_override("font", df)
	mon_t.add_theme_color_override("font_color", AppConfig.TEXT_DARK)
	mon_vb.add_child(mon_t)

	var mon_sub: Label = Label.new()
	mon_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mon_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mon_sub.add_theme_font_size_override("font_size", 16)
	mon_sub.add_theme_color_override("font_color", Color("#6B4423"))
	if finale_done:
		mon_sub.text = "¡Completaste la aventura completa de Camila! (%d/%d niveles • %d/%d postales)" % [
			completed.size(), LevelCatalog.LEVEL_COUNT,
			unlocked_pcs.size(), DestinationCatalog.get_implemented_postcard_count(),
		]
	else:
		mon_sub.text = "Supera el Nivel 100 en Hogar, dulce hogar para celebrar el regreso a casa y completar el álbum de 20 postales."
	mon_vb.add_child(mon_sub)

	if finale_done:
		var fin_btn: Button = Button.new()
		fin_btn.text = "Revivir Celebración Final"
		fin_btn.custom_minimum_size = Vector2(360, 62)
		fin_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		fin_btn.add_theme_font_size_override("font_size", 21)
		CozyCraftWidgets.style_candy_button(fin_btn, Color("#F2A81D"), Color("#4A2606"), 22, 6, sfx, true)
		fin_btn.pressed.connect(func() -> void:
			if _touch_scroll != null and _touch_scroll.is_click_suppressed():
				return
			if sfx != null:
				sfx.play("tap_ok")
			finale_requested.emit()
		)
		mon_vb.add_child(fin_btn)
	_map_canvas.add_child(mon)
	_finale_monument = mon

	# Authentic PixelLab RPG Camila Avatar (idle / walk / celebrate animations!)
	_camila_sprite = TextureRect.new()
	_camila_sprite.texture = PixelArtSprites.get_camila_frame("idle", 0)
	_camila_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_camila_sprite.size = Vector2(92, 92)
	_camila_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_camila_sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_camila_sprite.z_index = 0
	_map_canvas.add_child(_camila_sprite)

	_map_canvas.path_points = all_centers
	_map_canvas.future_points.clear()
	_sync_canvas_viewport()
	_map_canvas.queue_redraw()

	if _touch_scroll != null:
		_touch_scroll.call_deferred("fix_child_mouse_filters")


func _add_region_banner(title: String, col: Color, y_pos: float, map_w: float, parent_ctrl: Control = null) -> void:
	var bw: float = minf(map_w - 44.0, 580.0)
	var rib: Control = CozyCraftWidgets.create_ribbon_banner(title, col, bw)
	rib.position = Vector2((map_w - bw) * 0.5, y_pos)
	rib.size = Vector2(bw, 68.0)
	rib.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if parent_ctrl != null:
		parent_ctrl.add_child(rib)
	else:
		_map_canvas.add_child(rib)


func _place_camila_at_level(lvl_num: int) -> void:
	if _camila_sprite == null or not _node_positions.has(lvl_num):
		return
	var pt: Vector2 = _node_positions[lvl_num]
	_camila_sprite.position = pt + Vector2(-46.0, -112.0)


func _start_camila_walk(from_lvl: int, to_lvl: int) -> void:
	_walk_from_pos = (_node_positions[from_lvl] as Vector2) + Vector2(-46.0, -112.0)
	_walk_to_pos = (_node_positions[to_lvl] as Vector2) + Vector2(-46.0, -112.0)
	_walk_elapsed = 0.0
	_walk_active = true
	_celebrate_timer = 0.0
	_walk_target_level = to_lvl
	_walk_crosses_region = (((from_lvl - 1) / 10) != ((to_lvl - 1) / 10))
	if _camila_sprite != null:
		_camila_sprite.position = _walk_from_pos


func _show_new_destination_intro(lvl_num: int) -> void:
	if _arrival_banner == null or _arrival_lbl == null:
		return
	var dest: Dictionary = DestinationCatalog.get_destination_for_level(lvl_num)
	_arrival_lbl.text = "¡Bienvenida a %s!\n%s" % [str(dest.get("name", "")), str(dest.get("subtitle", ""))]
	var sb: StyleBoxFlat = _arrival_banner.get_theme_stylebox("panel") as StyleBoxFlat
	if sb != null:
		sb.border_color = dest.get("accent_color", Color("#1EC47C"))
	_arrival_banner.visible = true
	_arrival_banner.modulate.a = 0.0
	var tw: Tween = create_tween()
	tw.tween_property(_arrival_banner, "modulate:a", 1.0, 0.25)
	tw.tween_interval(3.4)
	tw.tween_property(_arrival_banner, "modulate:a", 0.0, 0.45)
	tw.tween_callback(func() -> void:
		if _arrival_banner != null:
			_arrival_banner.visible = false
	)


func _scroll_to_level(lvl_num: int) -> void:
	if _scroll == null or not _node_positions.has(lvl_num):
		return
	var pt: Vector2 = _node_positions[lvl_num]
	var view_h: float = maxf(640.0, _scroll.size.y if _scroll.size.y > 10.0 else size.y)
	var target_y: float = maxf(0.0, pt.y - view_h * 0.45)
	if _map_canvas != null:
		_map_canvas.set_viewport_window(target_y, target_y + view_h)
	if _touch_scroll != null:
		_touch_scroll.call_deferred("scroll_to_y", target_y, true)
	else:
		_scroll.set_deferred("scroll_vertical", int(target_y))


func _process(delta: float) -> void:
	if not visible:
		return
	_camila_anim_t += delta
	if _map_canvas != null:
		_sync_canvas_viewport()
		_map_canvas.step_anim(delta)
	if _camila_sprite != null:
		if _walk_active:
			var wf: int = int(floor(_camila_anim_t * 9.0)) % 4
			_camila_sprite.texture = PixelArtSprites.get_camila_frame("walk", wf)
			_walk_elapsed += delta
			var u: float = clampf(_walk_elapsed / _walk_duration, 0.0, 1.0)
			var smooth_u: float = u * u * (3.0 - 2.0 * u)
			var hop: float = absf(sin(u * PI * 4.0)) * 16.0
			_camila_sprite.position = _walk_from_pos.lerp(_walk_to_pos, smooth_u) - Vector2(0.0, hop)
			if u >= 1.0:
				_walk_active = false
				_celebrate_timer = 1.6
				_camila_sprite.position = _walk_to_pos
				if sfx != null:
					sfx.play("arrived")
				if _walk_crosses_region and _walk_target_level >= 11:
					_show_new_destination_intro(_walk_target_level)
		elif _celebrate_timer > 0.0:
			_celebrate_timer -= delta
			var cf: int = int(floor(_camila_anim_t * 7.0)) % 4
			_camila_sprite.texture = PixelArtSprites.get_camila_frame("celebrate", cf)
		else:
			var idf: int = int(floor(_camila_anim_t * 3.8)) % 4
			_camila_sprite.texture = PixelArtSprites.get_camila_frame("idle", idf)


class _TravelMapCanvas:
	extends Control

	var path_points: Array[Vector2] = []
	var future_points: Array[Vector2] = []
	var _t: float = 0.0
	var _view_y0: float = 0.0
	var _view_y1: float = 1400.0

	# Bounded LRU cache: NEVER holds all 10 destination region maps in GPU RAM simultaneously!
	static var _baked_region_tex: Dictionary = {}  # biome_key -> ImageTexture
	static var _baked_lru: Array[String] = []

	func _ready() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	static func get_baked_region_count() -> int:
		return _baked_region_tex.size()

	static func clear_baked_cache() -> void:
		_baked_region_tex.clear()
		_baked_lru.clear()

	func set_viewport_window(y0: float, y1: float) -> void:
		var changed: bool = absf(y0 - _view_y0) > 24.0 or absf(y1 - _view_y1) > 24.0
		_view_y0 = y0
		_view_y1 = y1
		if changed:
			queue_redraw()

	func ensure_baked_terrain() -> void:
		# On-demand viewport-only baking: only warm the currently visible region(s).
		var idx: int = clampi(int(_view_y0 / TravelMapOverlay.REGION_SPAN_Y), 0, 9)
		var keys: Array[String] = ["beach", "forest", "sakura", "candy", "alps", "sunflower", "oasis", "lanterns", "clouds", "home"]
		_get_or_bake_region_tex(keys[idx])

	func _get_or_bake_region_tex(biome_key: String) -> ImageTexture:
		if _baked_region_tex.has(biome_key):
			_baked_lru.erase(biome_key)
			_baked_lru.append(biome_key)
			return _baked_region_tex[biome_key] as ImageTexture
		var tex: ImageTexture = _bake_single_region_tex(biome_key)
		_baked_region_tex[biome_key] = tex
		_baked_lru.append(biome_key)
		while _baked_lru.size() > TravelMapOverlay.MAX_BAKED_REGIONS:
			var oldest: String = _baked_lru.pop_front()
			_baked_region_tex.erase(oldest)
		return tex

	func _bake_single_region_tex(biome_key: String) -> ImageTexture:
		var cols: int = 12
		var rows: int = 16
		var tw: int = 32
		var th: int = 32
		var img: Image = Image.create(cols * tw, rows * th, false, Image.FORMAT_RGBA8)
		var ts: Dictionary = PixelBiomeAtlas.get_biome_outer_tileset(biome_key)
		var sheet: Image = ts.get("image", null) as Image
		var rects: Dictionary = ts.get("rects", {})
		if sheet == null or rects.is_empty():
			img.fill(Color("#EADBC1"))
			return ImageTexture.create_from_image(img)

		if biome_key == "forest" or biome_key == "lanterns":
			var r0: Rect2i = rects.get(0, Rect2i(0, 0, tw, th))
			for ty: int in range(rows):
				for tx: int in range(cols):
					img.blit_rect(sheet, r0, Vector2i(tx * tw, ty * th))
		else:
			var stride: int = cols + 1
			var grid: PackedByteArray = PackedByteArray()
			grid.resize(stride * (rows + 1))
			for gy: int in range(rows + 1):
				var wave_l: float = 1.3 + sin(float(gy) * 0.62 + float(biome_key.length())) * 0.70
				var wave_r: float = float(cols) - 1.3 + cos(float(gy) * 0.54) * 0.70
				var row_off: int = gy * stride
				for gx: int in range(cols + 1):
					grid[row_off + gx] = 1 if (float(gx) >= wave_l and float(gx) <= wave_r) else 0
			var fallback_r: Rect2i = rects.get(15, Rect2i(0, 0, tw, th))
			for ty2: int in range(rows):
				var r_top: int = ty2 * stride
				var r_bot: int = (ty2 + 1) * stride
				for tx2: int in range(cols):
					var mask: int = (grid[r_top + tx2] << 3) | (grid[r_top + tx2 + 1] << 2) | (grid[r_bot + tx2] << 1) | grid[r_bot + tx2 + 1]
					var r2: Rect2i = rects.get(mask, fallback_r)
					img.blit_rect(sheet, r2, Vector2i(tx2 * tw, ty2 * th))
		return ImageTexture.create_from_image(img)

	func step_anim(delta: float) -> void:
		var prev: float = _t
		_t += delta
		if int(_t * 10.0) != int(prev * 10.0):
			queue_redraw()

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		if w < 10.0 or h < 10.0:
			return

		var regions: Array[Array] = [
			["beach",     0.0,                                 Color("#2D6B46")],
			["forest",    TravelMapOverlay.REGION_SPAN_Y,      Color("#D87298")],
			["sakura",    TravelMapOverlay.REGION_SPAN_Y * 2.0, Color("#E68BA0")],
			["candy",     TravelMapOverlay.REGION_SPAN_Y * 3.0, Color("#5AA2D4")],
			["alps",      TravelMapOverlay.REGION_SPAN_Y * 4.0, Color("#C49424")],
			["sunflower", TravelMapOverlay.REGION_SPAN_Y * 5.0, Color("#D68E28")],
			["oasis",     TravelMapOverlay.REGION_SPAN_Y * 6.0, Color("#B0483A")],
			["lanterns",  TravelMapOverlay.REGION_SPAN_Y * 7.0, Color("#7CBEE6")],
			["clouds",    TravelMapOverlay.REGION_SPAN_Y * 8.0, Color("#A87344")],
			["home",      TravelMapOverlay.REGION_SPAN_Y * 9.0, Color("#E5A21A")],
		]

		var cull_min: float = _view_y0 - 360.0
		var cull_max: float = _view_y1 + 360.0

		for r_i: int in range(regions.size()):
			var bk: String = str(regions[r_i][0])
			var y0: float = float(regions[r_i][1])
			var y1: float = y0 + TravelMapOverlay.REGION_SPAN_Y
			if y1 < cull_min or y0 > cull_max:
				continue
			var div_c: Color = regions[r_i][2]
			var tex: ImageTexture = _get_or_bake_region_tex(bk)
			if tex != null:
				draw_texture_rect(tex, Rect2(0.0, y0, w, TravelMapOverlay.REGION_SPAN_Y), false)
			if bk == "forest" or bk == "lanterns":
				var edge_w: float = w / 12.0
				draw_rect(Rect2(0.0, y0, edge_w, TravelMapOverlay.REGION_SPAN_Y), Color(0.04, 0.08, 0.06, 0.28))
				draw_rect(Rect2(w - edge_w, y0, edge_w, TravelMapOverlay.REGION_SPAN_Y), Color(0.04, 0.08, 0.06, 0.28))
			_draw_region_props_and_fx(bk, y0, w)
			draw_rect(Rect2(0.0, y1 - 12.0, w, 24.0), Color(div_c.r, div_c.g, div_c.b, 0.85))
			draw_rect(Rect2(0.0, y1 - 6.0, w, 12.0), Color(div_c.lightened(0.24).r, div_c.lightened(0.24).g, div_c.lightened(0.24).b, 0.78))

		# Finale Monument warm hearth floor below Region 10
		if TravelMapOverlay.FINALE_START_Y <= cull_max:
			draw_rect(Rect2(0.0, TravelMapOverlay.FINALE_START_Y - 12.0, w, maxf(10.0, h - (TravelMapOverlay.FINALE_START_Y - 12.0))), Color("#F3E2C0"))

		# Viewport-culled smooth organic cubic Bezier S-curve trails across all 100 playable levels!
		var road_styles: Array[Array] = [
			[Color("#A97339"), Color("#F5DFB0")], # 0 beach
			[Color("#3F2A18"), Color("#C4A978")], # 1 forest
			[Color("#8D3D52"), Color("#FFE3EC")], # 2 sakura
			[Color("#A85B48"), Color("#FCE6CC")], # 3 candy
			[Color("#486985"), Color("#DCEEF9")], # 4 alps
			[Color("#8E6520"), Color("#F9E4A0")], # 5 sunflower
			[Color("#9E5E24"), Color("#FBE0AD")], # 6 oasis
			[Color("#4C2722"), Color("#D9A87E")], # 7 lanterns
			[Color("#5B82A8"), Color("#EFF8FF")], # 8 clouds
			[Color("#7D4D27"), Color("#F7E4C4")], # 9 home
		]
		for i: int in range(path_points.size() - 1):
			var a: Vector2 = path_points[i]
			var b: Vector2 = path_points[i + 1]
			if maxf(a.y, b.y) < cull_min or minf(a.y, b.y) > cull_max:
				continue
			var reg: int = clampi(i / 10, 0, road_styles.size() - 1)
			_draw_organic_s_curve(a, b, road_styles[reg][0], road_styles[reg][1], 32.0, 22.0)

	func _draw_region_props_and_fx(bk: String, y0: float, w: float) -> void:
		var props: Array[Array] = []
		match bk:
			"beach":
				props = [
					["beach_palm", Vector2(72, y0 + 230), 100.0], ["beach_umbrella", Vector2(w - 76, y0 + 175), 70.0],
					["beach_sandcastle", Vector2(w - 82, y0 + 430), 76.0], ["beach_palm", Vector2(72, y0 + 610), 106.0],
					["beach_crab", Vector2(96, y0 + 790), 50.0], ["beach_umbrella", Vector2(w - 76, y0 + 795), 70.0],
					["beach_palm", Vector2(w - 74, y0 + 1040), 100.0], ["beach_sandcastle", Vector2(88, y0 + 1090), 74.0],
				]
			"forest":
				props = [
					["forest_tree", Vector2(72, y0 + 215), 110.0], ["forest_lantern", Vector2(w - 76, y0 + 195), 76.0],
					["forest_mushroom", Vector2(w - 78, y0 + 445), 70.0], ["forest_tree", Vector2(72, y0 + 575), 112.0],
					["forest_lantern", Vector2(82, y0 + 800), 76.0], ["forest_tree", Vector2(w - 72, y0 + 770), 110.0],
					["forest_mushroom", Vector2(86, y0 + 1030), 70.0], ["forest_rock", Vector2(w - 80, y0 + 1050), 68.0],
				]
			"sakura":
				props = [
					["sakura_tree", Vector2(72, y0 + 220), 112.0], ["sakura_lantern", Vector2(w - 76, y0 + 190), 76.0],
					["sakura_koi", Vector2(w - 58, y0 + 440), 58.0], ["sakura_tree", Vector2(72, y0 + 590), 112.0],
					["sakura_lantern", Vector2(82, y0 + 810), 76.0], ["sakura_tree", Vector2(w - 72, y0 + 785), 110.0],
					["sakura_koi", Vector2(58, y0 + 1030), 58.0], ["sakura_rock", Vector2(w - 80, y0 + 1055), 68.0],
				]
			"candy":
				props = [
					["candy_tree", Vector2(72, y0 + 220), 104.0], ["candy_awning", Vector2(w - 76, y0 + 190), 74.0],
					["candy_house", Vector2(w - 80, y0 + 445), 78.0], ["candy_tree", Vector2(72, y0 + 600), 106.0],
					["candy_lantern", Vector2(82, y0 + 810), 74.0], ["candy_awning", Vector2(w - 76, y0 + 795), 74.0],
					["candy_house", Vector2(88, y0 + 1040), 78.0], ["candy_tree", Vector2(w - 74, y0 + 1045), 104.0],
				]
			"alps":
				props = [
					["alps_pine", Vector2(72, y0 + 220), 112.0], ["alps_lantern", Vector2(w - 76, y0 + 190), 76.0],
					["alps_snowman", Vector2(w - 80, y0 + 445), 76.0], ["alps_pine", Vector2(72, y0 + 600), 112.0],
					["alps_lantern", Vector2(82, y0 + 810), 76.0], ["alps_pine", Vector2(w - 72, y0 + 785), 110.0],
					["alps_snowman", Vector2(86, y0 + 1040), 76.0], ["alps_rock", Vector2(w - 80, y0 + 1055), 68.0],
				]
			"sunflower":
				props = [
					["sunflower_tree", Vector2(72, y0 + 220), 106.0], ["sunflower_bloom", Vector2(w - 76, y0 + 190), 74.0],
					["sunflower_mill", Vector2(w - 80, y0 + 445), 96.0], ["sunflower_tree", Vector2(72, y0 + 600), 108.0],
					["sunflower_bloom", Vector2(84, y0 + 810), 74.0], ["sunflower_tree", Vector2(w - 74, y0 + 785), 106.0],
					["sunflower_mill", Vector2(82, y0 + 1035), 94.0], ["sunflower_bloom", Vector2(w - 76, y0 + 1050), 76.0],
				]
			"oasis":
				props = [
					["oasis_palm", Vector2(72, y0 + 220), 108.0], ["oasis_tent", Vector2(w - 78, y0 + 195), 78.0],
					["oasis_lantern", Vector2(w - 76, y0 + 445), 74.0], ["oasis_palm", Vector2(72, y0 + 600), 108.0],
					["oasis_lantern", Vector2(82, y0 + 810), 74.0], ["oasis_tent", Vector2(w - 78, y0 + 795), 78.0],
					["oasis_lantern", Vector2(84, y0 + 1040), 74.0], ["oasis_palm", Vector2(w - 74, y0 + 1045), 104.0],
				]
			"lanterns":
				props = [
					["lantern_tree", Vector2(76, y0 + 220), 106.0], ["lantern_paper", Vector2(w - 74, y0 + 190), 72.0],
					["lantern_stall", Vector2(w - 80, y0 + 445), 82.0], ["lantern_paper", Vector2(74, y0 + 600), 72.0],
					["lantern_tree", Vector2(82, y0 + 810), 106.0], ["lantern_paper", Vector2(w - 74, y0 + 785), 72.0],
					["lantern_stall", Vector2(84, y0 + 1040), 82.0], ["lantern_paper", Vector2(w - 74, y0 + 1055), 72.0],
				]
			"clouds":
				props = [
					["cloud_balloon", Vector2(74, y0 + 220), 92.0], ["cloud_lighthouse", Vector2(w - 76, y0 + 195), 96.0],
					["cloud_tree", Vector2(w - 76, y0 + 445), 100.0], ["cloud_balloon", Vector2(74, y0 + 600), 92.0],
					["cloud_lighthouse", Vector2(82, y0 + 810), 96.0], ["cloud_balloon", Vector2(w - 74, y0 + 785), 90.0],
					["cloud_tree", Vector2(84, y0 + 1040), 100.0], ["cloud_lighthouse", Vector2(w - 76, y0 + 1055), 96.0],
				]
			"home":
				props = [
					["home_cherry_tree", Vector2(72, y0 + 220), 110.0], ["home_cottage", Vector2(w - 80, y0 + 195), 84.0],
					["home_flower", Vector2(w - 78, y0 + 445), 62.0], ["home_cherry_tree", Vector2(72, y0 + 600), 110.0],
					["home_lantern", Vector2(82, y0 + 810), 76.0], ["home_cottage", Vector2(w - 80, y0 + 795), 84.0],
					["home_flower", Vector2(86, y0 + 1040), 62.0], ["home_cherry_tree", Vector2(w - 74, y0 + 1050), 108.0],
				]

		for p_e: Array in props:
			var pname: String = str(p_e[0])
			if pname.ends_with("_lantern") or pname == "lantern_paper":
				var glow_a: float = 0.24 + 0.10 * sin(_t * 3.1)
				draw_circle(p_e[1] as Vector2, 52.0, Color(1.0, 0.84, 0.36, glow_a))
			_draw_tex(pname, p_e[1] as Vector2, float(p_e[2]))

		# Lightweight animated biome accents
		for k: int in range(12):
			var fx: float = fposmod(float(k) * 97.0 + 44.0, w - 88.0) + 44.0 + sin(_t * 1.3 + float(k)) * 12.0
			var fy: float = y0 + 90.0 + fposmod(float(k) * 119.0 + (_t * 24.0 if (bk == "sakura" or bk == "alps" or bk == "sunflower" or bk == "home") else (-_t * 18.0 if bk == "lanterns" else 0.0)), TravelMapOverlay.REGION_SPAN_Y - 140.0)
			if bk == "forest" or bk == "lanterns":
				var fa: float = 0.30 + 0.62 * (0.5 + 0.5 * sin(_t * 2.9 + float(k) * 1.6))
				var gc: Color = Color(1.0, 0.94, 0.42, fa * 0.26) if bk == "forest" else Color(1.0, 0.62, 0.24, fa * 0.30)
				draw_circle(Vector2(fx, fy), 9.0, gc)
				draw_circle(Vector2(fx, fy), 3.4, Color(1.0, 0.96, 0.72, fa))
			elif bk == "sakura":
				draw_rect(Rect2(fx, fy, 6.0, 4.0), Color("#FFB4D0", 0.84))
			elif bk == "candy" or bk == "sunflower" or bk == "oasis":
				var ca: float = 0.38 + 0.52 * (0.5 + 0.5 * sin(_t * 3.0 + float(k)))
				draw_rect(Rect2(fx, fy, 5.0, 5.0), Color("#FFE47A", ca))
			elif bk == "alps" or bk == "clouds":
				draw_rect(Rect2(fx, fy, 6.0, 5.0), Color(1.0, 1.0, 1.0, 0.85))
			elif bk == "home":
				draw_rect(Rect2(fx, fy, 5.0, 4.0), Color("#FF9EB5", 0.82))
			else:
				var sa: float = 0.36 + 0.34 * sin(_t * 2.4 + float(k))
				draw_circle(Vector2(26.0 if k % 2 == 0 else w - 26.0, fy), 3.6, Color(1.0, 1.0, 0.96, sa))

	func _draw_organic_s_curve(a: Vector2, b: Vector2, rim_c: Color, road_c: Color, rim_w: float, road_w: float) -> void:
		var mid_y: float = (a.y + b.y) * 0.5
		var c1: Vector2 = Vector2(a.x, mid_y)
		var c2: Vector2 = Vector2(b.x, mid_y)
		var pts: PackedVector2Array = PackedVector2Array()
		var steps: int = 16
		for s: int in range(steps + 1):
			var u: float = float(s) / float(steps)
			var inv: float = 1.0 - u
			var pt: Vector2 = (inv * inv * inv) * a \
				+ (3.0 * inv * inv * u) * c1 \
				+ (3.0 * inv * u * u) * c2 \
				+ (u * u * u) * b
			pts.append(pt)
		var sh_pts: PackedVector2Array = PackedVector2Array()
		for p: Vector2 in pts:
			sh_pts.append(p + Vector2(0.0, 4.0))
		draw_polyline(sh_pts, Color(0.12, 0.07, 0.03, 0.22), rim_w + 4.0, true)
		draw_polyline(pts, rim_c, rim_w, true)
		draw_polyline(pts, road_c, road_w, true)
		for k: int in range(2, steps, 3):
			draw_circle(pts[k], 4.2, Color(1.0, 0.99, 0.94, 0.80))

	func _draw_tex(prop_name: String, center_pos: Vector2, target_h: float) -> void:
		var tex: Texture2D = PixelBiomeAtlas.get_biome_prop_texture(prop_name)
		if tex == null:
			return
		var tsz: Vector2 = tex.get_size()
		var sc: float = target_h / maxf(1.0, tsz.y)
		var draw_sz: Vector2 = tsz * sc
		draw_texture_rect(tex, Rect2(center_pos - draw_sz * 0.5, draw_sz), false)
