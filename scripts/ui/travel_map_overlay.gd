class_name TravelMapOverlay
extends Control

## Cozy Sand — Full-Screen Immersive Navigable Travel Map (Mobile UX & Living Worlds).
## Transformed from a cramped floating modal into an edge-to-edge vertically scrollable world journey:
## - True Android touch-drag + velocity inertia scrolling via CozyTouchScroll (zero button-drag conflict).
## - Large 80x80 tactile level nodes (>= 48dp mobile target) with bold 30px numbers and clear
##   completed / available / locked visual states.
## - Organic curved paths threading through Playa de las Cerezas & Bosque de las Luciérnagas
##   decorated with genuine PixelLab handcrafted biome sprites (palms, umbrellas, sandcastle, crabs,
##   ancient twilight trees, glowing lanterns, bioluminescent mushrooms, mossy rocks).
## - Authentic PixelLab RPG Camila character (idle, 4-frame walk along the trail, and celebrate jump!).
## - Collectible postcard milestone medallions right beside Levels 5, 10, 15, 20.
## - Upcoming destinations 3–10 integrated organically along a misty continuing world trail.
## - Sticky top bar with large accessible Back & Diary controls respecting Android safe areas.

signal level_selected(level_num: int)
signal diary_requested()
signal closed()

static var open_map_on_menu_ready: bool = false
static var pending_walk_from_level: int = -1
static var pending_walk_to_level: int = -1

const MAP_WIDTH: float = 720.0
const MAP_HEIGHT: float = 3260.0

var save_manager: SaveManager = null
var sfx: SoundFX = null

var _scroll: ScrollContainer = null
var _touch_scroll: CozyTouchScroll = null
var _map_canvas: _TravelMapCanvas = null
var _top_margin: MarginContainer = null
var _progress_lbl: Label = null
var _camila_sprite: TextureRect = null
var _camila_anim_t: float = 0.0
var _walk_active: bool = false
var _celebrate_timer: float = 0.0
var _walk_from_pos: Vector2 = Vector2.ZERO
var _walk_to_pos: Vector2 = Vector2.ZERO
var _walk_elapsed: float = 0.0
var _walk_duration: float = 1.10
var _node_positions: Dictionary = {}  # level_num -> Vector2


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
	z_index = 20

	# Edge-to-edge full-screen vertically scrollable world viewport
	_scroll = ScrollContainer.new()
	_scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	add_child(_scroll)

	_map_canvas = _TravelMapCanvas.new()
	_map_canvas.custom_minimum_size = Vector2(MAP_WIDTH, MAP_HEIGHT)
	_map_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_map_canvas.mouse_filter = Control.MOUSE_FILTER_PASS
	_scroll.add_child(_map_canvas)

	_touch_scroll = CozyTouchScroll.attach(_scroll)

	# Persistent floating top HUD bar (stays accessible while scrolling full-screen map!)
	_top_margin = MarginContainer.new()
	_top_margin.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_top_margin.offset_bottom = 112.0
	_top_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_top_margin)
	AppConfig.apply_safe_area_margins(_top_margin, 12)

	var top_bar_panel: PanelContainer = PanelContainer.new()
	top_bar_panel.add_theme_stylebox_override(
		"panel",
		AppConfig.make_panel_style(Color(1.0, 0.98, 0.93, 0.95), Color("#B56F31"), 24, 3, 10)
	)
	_top_margin.add_child(top_bar_panel)

	var hdr: HBoxContainer = HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 10)
	top_bar_panel.add_child(hdr)

	var back_btn: Button = CozyCraftWidgets.create_round_icon_button("back", Color("#1EA8D8"), 58, sfx)
	back_btn.tooltip_text = "Volver"
	back_btn.pressed.connect(func() -> void:
		if sfx != null:
			sfx.play("tap_ok")
		close_map()
	)
	hdr.add_child(back_btn)

	var title_vb: VBoxContainer = VBoxContainer.new()
	title_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_vb.add_theme_constant_override("separation", 2)
	hdr.add_child(title_vb)

	var df: Font = AppConfig.get_display_font()
	var title_lbl: Label = Label.new()
	title_lbl.text = "Mapa del Viaje"
	title_lbl.add_theme_font_size_override("font_size", 24)
	if df != null:
		title_lbl.add_theme_font_override("font", df)
	title_lbl.add_theme_color_override("font_color", AppConfig.TEXT_DARK)
	title_vb.add_child(title_lbl)

	_progress_lbl = Label.new()
	_progress_lbl.text = "Playa de las Cerezas • 0/20 niveles • 0/4 postales"
	_progress_lbl.add_theme_font_size_override("font_size", 15)
	_progress_lbl.add_theme_color_override("font_color", AppConfig.TEXT_MUTED)
	_progress_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title_vb.add_child(_progress_lbl)

	var diary_btn: Button = Button.new()
	diary_btn.text = "Diario"
	diary_btn.icon = CozyIcons.get_icon("diary", Color("#FFF9ED"), Color("#4B1F78"))
	diary_btn.add_theme_constant_override("icon_max_width", 28)
	diary_btn.custom_minimum_size = Vector2(138, 56)
	diary_btn.add_theme_font_size_override("font_size", 19)
	CozyCraftWidgets.style_candy_button(diary_btn, Color("#984CEB"), Color("#FFFFFF"), 18, 5, sfx, true)
	diary_btn.pressed.connect(func() -> void:
		if sfx != null:
			sfx.play("tap_ok")
		diary_requested.emit()
	)
	hdr.add_child(diary_btn)


func open_map(walk_from_lvl: int = -1, walk_to_lvl: int = -1) -> void:
	if _scroll == null:
		_build_ui()
	rebuild_map()
	visible = true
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


func close_map() -> void:
	if visible:
		visible = false
		closed.emit()


func is_walking_animation_active() -> bool:
	return _walk_active


func rebuild_map() -> void:
	if _map_canvas == null:
		return
	for ch: Node in _map_canvas.get_children():
		ch.queue_free()
	_node_positions.clear()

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

	# Generous organic winding S-curve across full screen width!
	var x_wave: Array[float] = [0.27, 0.71, 0.74, 0.29, 0.26, 0.72, 0.74, 0.28, 0.27, 0.52]
	var all_centers: Array[Vector2] = []

	for lvl_num: int in range(1, LevelCatalog.LEVEL_COUNT + 1):
		var is_forest_lvl: bool = lvl_num >= 11
		var local_idx: int = (lvl_num - 1) % 10
		var region_y0: float = 1360.0 if is_forest_lvl else 210.0
		var cx: float = x_wave[local_idx] * map_w
		var cy: float = region_y0 + float(local_idx) * 102.0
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
		var node_d: float = 82.0 if is_current else 76.0
		var btn: Button = Button.new()
		btn.position = pos - Vector2(node_d * 0.5, node_d * 0.5)
		btn.custom_minimum_size = Vector2(node_d, node_d)
		btn.size = Vector2(node_d, node_d)
		btn.mouse_filter = Control.MOUSE_FILTER_PASS
		if unlocked:
			btn.text = str(lvl_num)
			btn.add_theme_font_size_override("font_size", 32 if is_current else 28)
			var txt_c: Color = AppConfig.TEXT_DARK if node_col == SandColorPalette.get_sand_color(AppConfig.COLOR_LEMON) else Color("#FFFFFF")
			CozyCraftWidgets.style_candy_button(btn, node_col, txt_c, int(node_d * 0.5), 7, sfx, true)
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
		_map_canvas.add_child(btn)

		# Golden star crown on completed levels
		if done:
			var star_ico: TextureRect = TextureRect.new()
			star_ico.texture = CozyIcons.get_icon("star_filled", Color("#FFD236"), Color("#9E5E0A"))
			star_ico.position = pos + Vector2(18.0, -52.0)
			star_ico.size = Vector2(36, 36)
			star_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			star_ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_map_canvas.add_child(star_ico)

		# Collectible Postcard Milestone Medallion beside Levels 5, 10, 15, 20
		if has_pc:
			var pc_badge: Button = CozyCraftWidgets.create_round_icon_button("diary", Color("#F24A6E") if pc_earned else Color("#B8A58C"), 50, sfx, Color("#FFF9ED"))
			pc_badge.position = pos + Vector2(-62.0, -48.0)
			pc_badge.tooltip_text = str(pc_meta.get("title", "Postal"))
			pc_badge.mouse_filter = Control.MOUSE_FILTER_PASS
			pc_badge.pressed.connect(func() -> void:
				if _touch_scroll != null and _touch_scroll.is_click_suppressed():
					return
				if sfx != null:
					sfx.play("tap_ok")
				diary_requested.emit()
			)
			_map_canvas.add_child(pc_badge)

		# Legible level name pill on the open horizontal side of the curve (zero overlap!)
		var on_right: bool = cx < map_w * 0.50
		var pill_w: float = 200.0
		var pill: PanelContainer = PanelContainer.new()
		pill.position = Vector2(cx + 48.0, cy - 16.0) if on_right else Vector2(cx - pill_w - 48.0, cy - 16.0)
		pill.size = Vector2(pill_w, 34.0)
		pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var psb: StyleBoxFlat = StyleBoxFlat.new()
		psb.bg_color = Color(1.0, 0.98, 0.93, 0.94) if unlocked else Color(0.92, 0.87, 0.78, 0.82)
		psb.border_color = node_col.darkened(0.22) if unlocked else Color("#A9967D")
		psb.set_border_width_all(2)
		psb.set_corner_radius_all(14)
		psb.content_margin_left = 10
		psb.content_margin_right = 10
		psb.content_margin_top = 3
		psb.content_margin_bottom = 3
		pill.add_theme_stylebox_override("panel", psb)

		var nlbl: Label = Label.new()
		nlbl.text = str(summaries[lvl_num - 1]["name"])
		nlbl.add_theme_font_size_override("font_size", 16)
		if df != null:
			nlbl.add_theme_font_override("font", df)
		nlbl.add_theme_color_override("font_color", AppConfig.TEXT_DARK if unlocked else AppConfig.TEXT_MUTED)
		nlbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nlbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		nlbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pill.add_child(nlbl)
		_map_canvas.add_child(pill)

	# Region Ribbon Landmarks
	_add_region_banner("1. Playa de las Cerezas", Color("#1EA7D9"), 116.0, map_w)
	_add_region_banner("2. Bosque de las Luciérnagas", Color("#1CB872"), 1258.0, map_w)
	_add_region_banner("Horizontes del Viaje (Próximamente)", Color("#8C6E52"), 2410.0, map_w)

	# Upcoming Future Destinations 3–10 integrated organically along a continuing scenic world trail!
	var dests: Array[Dictionary] = DestinationCatalog.get_destinations()
	var fut_points: Array[Vector2] = []
	for d_idx: int in range(2, dests.size()):
		var d: Dictionary = dests[d_idx]
		var th: Dictionary = DestinationTheme.get_theme(str(d["id"]))
		var local_f: int = d_idx - 2
		var fx: float = (0.30 if (local_f % 2) == 0 else 0.70) * map_w
		var fy: float = 2520.0 + float(local_f) * 86.0
		fut_points.append(Vector2(fx, fy))

		# Scenic misty destination milestone medallion on the continuing world path
		var med: PanelContainer = PanelContainer.new()
		med.position = Vector2(fx - 135.0, fy - 30.0)
		med.size = Vector2(270.0, 62.0)
		med.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var accent_f: Color = th.get("badge_color", Color("#9B846B"))
		med.add_theme_stylebox_override("panel", AppConfig.make_panel_style(Color(0.98, 0.95, 0.89, 0.92), accent_f, 22, 3, 8))
		var mhb: HBoxContainer = HBoxContainer.new()
		mhb.add_theme_constant_override("separation", 10)
		mhb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		med.add_child(mhb)

		var dot: Panel = Panel.new()
		dot.custom_minimum_size = Vector2(40, 40)
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dot.add_theme_stylebox_override("panel", AppConfig.make_panel_style(th["backdrop_sky_top"], accent_f.darkened(0.25), 20, 2, 0))
		var lock_i: TextureRect = TextureRect.new()
		lock_i.texture = CozyIcons.get_icon("lock", Color("#FFF8E8"), Color("#5B4C3D"))
		lock_i.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		lock_i.offset_left = -11
		lock_i.offset_right = 11
		lock_i.offset_top = -11
		lock_i.offset_bottom = 11
		lock_i.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		lock_i.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dot.add_child(lock_i)
		mhb.add_child(dot)

		var mvb: VBoxContainer = VBoxContainer.new()
		mvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mvb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var mn: Label = Label.new()
		mn.text = "%d. %s" % [int(d["index"]), str(d["name"])]
		mn.add_theme_font_size_override("font_size", 16)
		if df != null:
			mn.add_theme_font_override("font", df)
		mn.add_theme_color_override("font_color", AppConfig.TEXT_DARK)
		mn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		mn.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mvb.add_child(mn)
		var ms: Label = Label.new()
		ms.text = "Niveles %d–%d • Próximo destino" % [int(d["level_start"]), int(d["level_end"])]
		ms.add_theme_font_size_override("font_size", 13)
		ms.add_theme_color_override("font_color", AppConfig.TEXT_MUTED)
		ms.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mvb.add_child(ms)
		mhb.add_child(mvb)
		_map_canvas.add_child(med)

	# Authentic PixelLab RPG Camila Avatar (idle / walk / celebrate animations!)
	_camila_sprite = TextureRect.new()
	_camila_sprite.texture = PixelArtSprites.get_camila_frame("idle", 0)
	_camila_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_camila_sprite.size = Vector2(88, 88)
	_camila_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_camila_sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_camila_sprite.z_index = 8
	_map_canvas.add_child(_camila_sprite)

	_map_canvas.path_points = all_centers
	_map_canvas.future_points = fut_points
	_map_canvas.queue_redraw()

	if _touch_scroll != null:
		_touch_scroll.call_deferred("fix_child_mouse_filters")


func _add_region_banner(title: String, col: Color, y_pos: float, map_w: float) -> void:
	var bw: float = minf(map_w - 48.0, 560.0)
	var rib: Control = CozyCraftWidgets.create_ribbon_banner(title, col, bw)
	rib.position = Vector2((map_w - bw) * 0.5, y_pos)
	rib.size = Vector2(bw, 64.0)
	rib.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map_canvas.add_child(rib)


func _place_camila_at_level(lvl_num: int) -> void:
	if _camila_sprite == null or not _node_positions.has(lvl_num):
		return
	var pt: Vector2 = _node_positions[lvl_num]
	_camila_sprite.position = pt + Vector2(-44.0, -108.0)


func _start_camila_walk(from_lvl: int, to_lvl: int) -> void:
	_walk_from_pos = (_node_positions[from_lvl] as Vector2) + Vector2(-44.0, -108.0)
	_walk_to_pos = (_node_positions[to_lvl] as Vector2) + Vector2(-44.0, -108.0)
	_walk_elapsed = 0.0
	_walk_active = true
	_celebrate_timer = 0.0
	if _camila_sprite != null:
		_camila_sprite.position = _walk_from_pos


func _scroll_to_level(lvl_num: int) -> void:
	if _scroll == null or not _node_positions.has(lvl_num):
		return
	var pt: Vector2 = _node_positions[lvl_num]
	var view_h: float = maxf(640.0, size.y)
	var target_y: float = maxf(0.0, pt.y - view_h * 0.45)
	if _touch_scroll != null:
		_touch_scroll.call_deferred("scroll_to_y", target_y, true)
	else:
		_scroll.set_deferred("scroll_vertical", int(target_y))


func _process(delta: float) -> void:
	if not visible:
		return
	_camila_anim_t += delta
	if _map_canvas != null:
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

	func _ready() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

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

		# --- REGION 1: PLAYA DE LAS CEREZAS (y = 0 .. 1240) ---
		draw_rect(Rect2(0.0, 0.0, w, 1240.0), Color("#F8DE9C"))
		# Sparkling turquoise ocean coastlines left & right with gentle animated foam waves
		draw_rect(Rect2(0.0, 0.0, 56.0, 1240.0), Color("#26B7D9"))
		draw_rect(Rect2(w - 56.0, 0.0, 56.0, 1240.0), Color("#26B7D9"))
		draw_rect(Rect2(52.0, 0.0, 10.0, 1240.0), Color("#7BE8F7", 0.55))
		draw_rect(Rect2(w - 62.0, 0.0, 10.0, 1240.0), Color("#7BE8F7", 0.55))
		var wave_shift: float = sin(_t * 2.0) * 5.0
		for wy: int in range(30, 1220, 62):
			draw_rect(Rect2(48.0 + wave_shift, float(wy), 12.0, 32.0), Color(1.0, 0.99, 0.95, 0.78))
			draw_rect(Rect2(w - 60.0 - wave_shift, float(wy + 26), 12.0, 32.0), Color(1.0, 0.99, 0.95, 0.78))

		# Handcrafted PixelLab Beach Scenery Props framing the sandy journey!
		var beach_props: Array[Array] = [
			["beach_palm", Vector2(78, 290), 96.0], ["beach_umbrella", Vector2(w - 92, 230), 66.0],
			["beach_sandcastle", Vector2(w - 92, 470), 74.0], ["beach_palm", Vector2(78, 640), 104.0],
			["beach_crab", Vector2(105, 810), 48.0], ["beach_umbrella", Vector2(w - 90, 820), 68.0],
			["beach_palm", Vector2(w - 82, 1050), 98.0], ["beach_sandcastle", Vector2(96, 1110), 72.0],
		]
		for bp: Array in beach_props:
			_draw_tex(str(bp[0]), bp[1], float(bp[2]))

		# Scenic mossy woodland bridge transition between Beach & Firefly Forest
		draw_rect(Rect2(0.0, 1228.0, w, 24.0), Color("#3B7A50"))

		# --- REGION 2: BOSQUE DE LAS LUCIÉRNAGAS (y = 1244 .. 2394) ---
		draw_rect(Rect2(0.0, 1244.0, w, 1150.0), Color("#194439"))
		draw_rect(Rect2(34.0, 1244.0, w - 68.0, 1150.0), Color("#235A47"))

		var forest_props: Array[Array] = [
			["forest_tree", Vector2(82, 1440), 106.0], ["forest_lantern", Vector2(w - 88, 1410), 72.0],
			["forest_mushroom", Vector2(w - 90, 1650), 66.0], ["forest_tree", Vector2(82, 1780), 112.0],
			["forest_lantern", Vector2(90, 2000), 72.0], ["forest_tree", Vector2(w - 82, 1960), 110.0],
			["forest_mushroom", Vector2(98, 2220), 66.0], ["forest_rock", Vector2(w - 92, 2240), 64.0],
		]
		for fp: Array in forest_props:
			_draw_tex(str(fp[0]), fp[1], float(fp[2]))

		# Twinkling golden fireflies drifting across Region 2!
		for fi: int in range(18):
			var fx: float = fposmod(float(fi) * 97.0 + 48.0, w - 96.0) + 48.0 + sin(_t * 1.4 + float(fi)) * 16.0
			var fy: float = 1320.0 + fposmod(float(fi) * 131.0, 1020.0) + cos(_t * 1.7 + float(fi)) * 10.0
			var fa: float = 0.30 + 0.62 * (0.5 + 0.5 * sin(_t * 2.9 + float(fi) * 1.6))
			draw_circle(Vector2(fx, fy), 9.0, Color(1.0, 0.94, 0.42, fa * 0.24))
			draw_circle(Vector2(fx, fy), 3.2, Color(1.0, 0.98, 0.72, fa))

		# --- REGIONS 3-10 MISTY WORLD HORIZON (y = 2394 .. end) ---
		draw_rect(Rect2(0.0, 2394.0, w, maxf(10.0, h - 2394.0)), Color("#EDE0C8"))

		# Organic curved footpaths connecting all 20 playable levels (quadratic Bezier curves!)
		for i: int in range(path_points.size() - 1):
			var a: Vector2 = path_points[i]
			var b: Vector2 = path_points[i + 1]
			var is_f_seg: bool = (i >= 10)
			var rim_c: Color = Color("#4E341D") if is_f_seg else Color("#B88547")
			var road_c: Color = Color("#BEA373") if is_f_seg else Color("#EDD3A0")
			_draw_curved_path(a, b, rim_c, road_c, 28.0, 20.0)

		# Soft dashed horizon trail continuing organically into future destinations 3–10!
		if not path_points.is_empty() and not future_points.is_empty():
			_draw_curved_path(path_points[path_points.size() - 1], future_points[0], Color("#B9A489", 0.55), Color("#DFCBB0", 0.75), 20.0, 13.0)
			for fi2: int in range(future_points.size() - 1):
				_draw_curved_path(future_points[fi2], future_points[fi2 + 1], Color("#B9A489", 0.55), Color("#DFCBB0", 0.75), 20.0, 13.0)

	func _draw_curved_path(a: Vector2, b: Vector2, rim_c: Color, road_c: Color, rim_w: float, road_w: float) -> void:
		var mid: Vector2 = (a + b) * 0.5
		var ctrl: Vector2 = mid + Vector2((b.x - a.x) * 0.16, 0.0)
		var prev: Vector2 = a
		var steps: int = 10
		for s: int in range(1, steps + 1):
			var u: float = float(s) / float(steps)
			var inv: float = 1.0 - u
			var pt: Vector2 = (inv * inv) * a + (2.0 * inv * u) * ctrl + (u * u) * b
			draw_line(prev, pt, rim_c, rim_w, true)
			prev = pt
		prev = a
		for s2: int in range(1, steps + 1):
			var u2: float = float(s2) / float(steps)
			var inv2: float = 1.0 - u2
			var pt2: Vector2 = (inv2 * inv2) * a + (2.0 * inv2 * u2) * ctrl + (u2 * u2) * b
			draw_line(prev, pt2, road_c, road_w, true)
			if s2 % 2 == 0 and s2 < steps:
				draw_circle(pt2, 4.0, Color(1.0, 0.98, 0.92, 0.75))
			prev = pt2

	func _draw_tex(prop_name: String, center_pos: Vector2, target_h: float) -> void:
		var tex: Texture2D = PixelArtSprites.get_prop_texture(prop_name)
		if tex == null:
			return
		var tsz: Vector2 = tex.get_size()
		var sc: float = target_h / maxf(1.0, tsz.y)
		var draw_sz: Vector2 = tsz * sc
		draw_texture_rect(tex, Rect2(center_pos - draw_sz * 0.5, draw_sz), false)
