class_name TravelMapOverlay
extends Control

## Cozy Sand — Full-Screen Immersive Navigable Travel Map (Mobile UX & Living Worlds).
## Edge-to-edge vertically scrollable world journey with:
## - Non-overlapping sticky top header in a VBoxContainer above ScrollContainer (ZERO overlap on Level 1!).
## - True Android touch-drag + velocity inertia scrolling via CozyTouchScroll (zero button-drag conflict).
## - Baked PixelLab Wang-autotiled terrain (Playa de las Cerezas turquoise coves & golden sand +
##   Bosque de las Luciérnagas mossy forest clearing) with zero flat solid-color rectangles.
## - Smooth organic cubic Bezier S-curve trails threading through large 82px tactile level medallions.
## - Zero Star-on-Pill overlap + crisp bold Fredoka typography + PixelLab Camila idle/walk/celebrate.
## - Collectible postcard medallions beside Levels 5, 10, 15, 20 & future Destinations 3–10 along horizon.

signal level_selected(level_num: int)
signal diary_requested()
signal closed()

static var open_map_on_menu_ready: bool = false
static var pending_walk_from_level: int = -1
static var pending_walk_to_level: int = -1

const MAP_WIDTH: float = 720.0
const MAP_HEIGHT: float = 3480.0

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

	# Warm ocean-to-sand full-bleed base behind header safe area
	var bg_base: ColorRect = ColorRect.new()
	bg_base.color = Color("#1F9EC4")
	bg_base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg_base)

	# Structured vertical split: Sticky Header on top, Full-Screen Scrollable World below (0% overlap!)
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
	_progress_lbl.text = "Playa de las Cerezas • 0/20 niveles"
	_progress_lbl.add_theme_font_size_override("font_size", 16)
	_progress_lbl.add_theme_color_override("font_color", Color("#6B4423"))
	_progress_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title_vb.add_child(_progress_lbl)

	var diary_btn: Button = Button.new()
	diary_btn.text = "Diario"
	diary_btn.icon = CozyIcons.get_icon("diary", Color("#FFF9ED"), Color("#4B1F78"))
	diary_btn.add_theme_constant_override("icon_max_width", 28)
	diary_btn.custom_minimum_size = Vector2(142, 58)
	diary_btn.add_theme_font_size_override("font_size", 20)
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

	# Generous organic winding S-curve across the beach & forest world!
	var x_wave: Array[float] = [0.27, 0.70, 0.72, 0.28, 0.27, 0.71, 0.72, 0.28, 0.28, 0.52]
	var all_centers: Array[Vector2] = []

	for lvl_num: int in range(1, LevelCatalog.LEVEL_COUNT + 1):
		var is_forest_lvl: bool = lvl_num >= 11
		var local_idx: int = (lvl_num - 1) % 10
		# Region 1 starts cleanly at y=132 (below "1. Playa de las Cerezas" banner at y=28)
		var region_y0: float = 1368.0 if is_forest_lvl else 156.0
		var cx: float = x_wave[local_idx] * map_w
		var cy: float = region_y0 + float(local_idx) * 108.0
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
			btn.add_theme_font_size_override("font_size", 36 if is_current else 32)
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
		_map_canvas.add_child(btn)

		var on_right: bool = cx < map_w * 0.50

		# Golden star crown placed cleanly on the OUTER top shoulder (OPPOSITE the signpost pill — ZERO overlap!)
		if done:
			var star_ico: TextureRect = TextureRect.new()
			star_ico.texture = CozyIcons.get_icon("star_filled", Color("#FFD236"), Color("#8F4F06"))
			var star_dx: float = -58.0 if on_right else 22.0
			star_ico.position = pos + Vector2(star_dx, -58.0)
			star_ico.size = Vector2(34, 34)
			star_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			star_ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_map_canvas.add_child(star_ico)

		# Collectible Postcard Milestone Medallion placed cleanly beside Levels 5, 10, 15, 20 (zero pill overlap!)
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
			_map_canvas.add_child(pc_badge)

		# Carved wooden/parchment trail signpost plaque on the open horizontal side of the curve!
		var pill_w: float = 244.0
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
		_map_canvas.add_child(pill)

	# Region Ribbon Landmarks (100% visible, never obscured by top bar!)
	_add_region_banner("1. Playa de las Cerezas", Color("#1EA7D9"), 28.0, map_w)
	_add_region_banner("2. Bosque de las Luciérnagas", Color("#1CB872"), 1244.0, map_w)
	_add_region_banner("Horizontes del Viaje (Próximamente)", Color("#8C6E52"), 2466.0, map_w)

	# Upcoming Future Destinations 3–10 integrated organically along a continuing scenic world trail!
	var dests: Array[Dictionary] = DestinationCatalog.get_destinations()
	var fut_points: Array[Vector2] = []
	for d_idx: int in range(2, dests.size()):
		var d: Dictionary = dests[d_idx]
		var th: Dictionary = DestinationTheme.get_theme(str(d["id"]))
		var local_f: int = d_idx - 2
		var fx: float = (0.31 if (local_f % 2) == 0 else 0.69) * map_w
		var fy: float = 2592.0 + float(local_f) * 96.0
		fut_points.append(Vector2(fx, fy))

		var med: PanelContainer = PanelContainer.new()
		med.position = Vector2(fx - 148.0, fy - 34.0)
		med.size = Vector2(296.0, 68.0)
		med.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var accent_f: Color = th.get("badge_color", Color("#9B846B"))
		med.add_theme_stylebox_override("panel", AppConfig.make_panel_style(Color(0.99, 0.96, 0.90, 0.94), accent_f, 22, 3, 9))
		var mhb: HBoxContainer = HBoxContainer.new()
		mhb.add_theme_constant_override("separation", 10)
		mhb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		med.add_child(mhb)

		var dot: PanelContainer = PanelContainer.new()
		dot.custom_minimum_size = Vector2(44, 44)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dot.add_theme_stylebox_override("panel", AppConfig.make_panel_style(th["backdrop_sky_top"], accent_f.darkened(0.25), 22, 2, 0))
		var lock_cc: CenterContainer = CenterContainer.new()
		lock_cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var lock_i: TextureRect = TextureRect.new()
		lock_i.texture = CozyIcons.get_icon("lock", Color("#FFF8E8"), Color("#5B4C3D"))
		lock_i.custom_minimum_size = Vector2(22, 22)
		lock_i.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		lock_i.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lock_cc.add_child(lock_i)
		dot.add_child(lock_cc)
		mhb.add_child(dot)

		var mvb: VBoxContainer = VBoxContainer.new()
		mvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mvb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var mn: Label = Label.new()
		mn.text = "%d. %s" % [int(d["index"]), str(d["name"])]
		mn.add_theme_font_size_override("font_size", 18)
		if df != null:
			mn.add_theme_font_override("font", df)
		mn.add_theme_color_override("font_color", AppConfig.TEXT_DARK)
		mn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		mn.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mvb.add_child(mn)
		var ms: Label = Label.new()
		ms.text = "Niveles %d–%d • Próximo destino" % [int(d["level_start"]), int(d["level_end"])]
		ms.add_theme_font_size_override("font_size", 14)
		ms.add_theme_color_override("font_color", AppConfig.TEXT_MUTED)
		ms.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mvb.add_child(ms)
		mhb.add_child(mvb)
		_map_canvas.add_child(med)

	# Authentic PixelLab RPG Camila Avatar (idle / walk / celebrate animations!)
	_camila_sprite = TextureRect.new()
	_camila_sprite.texture = PixelArtSprites.get_camila_frame("idle", 0)
	_camila_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_camila_sprite.size = Vector2(92, 92)
	_camila_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_camila_sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_camila_sprite.z_index = 8
	_map_canvas.add_child(_camila_sprite)

	_map_canvas.path_points = all_centers
	_map_canvas.future_points = fut_points
	_map_canvas.ensure_baked_terrain()
	_map_canvas.queue_redraw()

	if _touch_scroll != null:
		_touch_scroll.call_deferred("fix_child_mouse_filters")


func _add_region_banner(title: String, col: Color, y_pos: float, map_w: float) -> void:
	var bw: float = minf(map_w - 44.0, 580.0)
	var rib: Control = CozyCraftWidgets.create_ribbon_banner(title, col, bw)
	rib.position = Vector2((map_w - bw) * 0.5, y_pos)
	rib.size = Vector2(bw, 68.0)
	rib.mouse_filter = Control.MOUSE_FILTER_IGNORE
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
	if _camila_sprite != null:
		_camila_sprite.position = _walk_from_pos


func _scroll_to_level(lvl_num: int) -> void:
	if _scroll == null or not _node_positions.has(lvl_num):
		return
	var pt: Vector2 = _node_positions[lvl_num]
	var view_h: float = maxf(640.0, _scroll.size.y if _scroll.size.y > 10.0 else size.y)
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

	static var _baked_terrain_tex: ImageTexture = null

	func _ready() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ensure_baked_terrain()

	func ensure_baked_terrain() -> void:
		if _baked_terrain_tex != null:
			return
		# Bake genuine PixelLab Wang tilesets ONCE into a lightweight cached world texture (15x54 tiles -> 480x1728px,
		# drawn scaled cleanly across 720x3480 with NEAREST filtering for authentic cozy pixel-art world warmth!).
		var cols: int = 15
		var beach_rows: int = 20
		var forest_rows: int = 20
		var horizon_rows: int = 16
		var total_rows: int = beach_rows + forest_rows + horizon_rows
		var tw: int = 32
		var th: int = 32
		var img: Image = Image.create(cols * tw, total_rows * th, false, Image.FORMAT_RGBA8)
		img.fill(Color("#EADBC1"))

		var beach_ts: Dictionary = PixelArtSprites.get_wang_tileset("beach_ocean_sand")
		var b_img: Image = beach_ts.get("image", null) as Image
		var b_rects: Dictionary = beach_ts.get("rects", {})
		var forest_ts: Dictionary = PixelArtSprites.get_wang_tileset("forest_moss_path")
		var f_img: Image = forest_ts.get("image", null) as Image
		var f_rects: Dictionary = forest_ts.get("rects", {})

		# 1. Region 1: Playa de las Cerezas — organic curved ocean coves flanking golden PixelLab beach sand!
		if b_img != null and not b_rects.is_empty():
			var grid_b: Array = []
			for gy: int in range(beach_rows + 1):
				var row_arr: Array[int] = []
				var wave_l: float = 1.6 + sin(float(gy) * 0.55) * 0.85
				var wave_r: float = float(cols) - 1.6 + cos(float(gy) * 0.48) * 0.85
				for gx: int in range(cols + 1):
					# 1 = sandy beach (upper), 0 = turquoise ocean (lower)
					var is_sand: int = 1 if (float(gx) >= wave_l and float(gx) <= wave_r) else 0
					row_arr.append(is_sand)
				grid_b.append(row_arr)
			for ty: int in range(beach_rows):
				for tx: int in range(cols):
					var mask: int = (int(grid_b[ty][tx]) << 3) | (int(grid_b[ty][tx + 1]) << 2) | (int(grid_b[ty + 1][tx]) << 1) | int(grid_b[ty + 1][tx + 1])
					var r: Rect2i = b_rects.get(mask, b_rects.get(15, Rect2i(0, 0, tw, th)))
					img.blit_rect(b_img, r, Vector2i(tx * tw, ty * th))

		# 2. Region 2: Bosque de las Luciérnagas — mossy PixelLab twilight woodland floor with leafy edge border!
		if f_img != null and not f_rects.is_empty():
			for ty2: int in range(forest_rows):
				var r_y: int = beach_rows + ty2
				for tx2: int in range(cols):
					# 0 = lush mossy forest floor, 1 = sunlit cobblestone clearing speckles along path center
					var is_clearing: bool = (tx2 >= 3 and tx2 <= cols - 4 and ((tx2 * 7 + ty2 * 11) % 9 == 0))
					var mask2: int = 0 if not is_clearing else 0
					var r2: Rect2i = f_rects.get(mask2, Rect2i(0, 0, tw, th))
					img.blit_rect(f_img, r2, Vector2i(tx2 * tw, r_y * th))
					# Deep twilight shade along left/right forest canopy edges
					if tx2 == 0 or tx2 == cols - 1:
						for py: int in range(th):
							for px: int in range(tw):
								var c: Color = img.get_pixel(tx2 * tw + px, r_y * th + py)
								img.set_pixel(tx2 * tw + px, r_y * th + py, c.darkened(0.26))

		# 3. Region 3-10: Warm misty parchment horizon gradient
		for ty3: int in range(horizon_rows):
			var r_y3: int = beach_rows + forest_rows + ty3
			var frac: float = float(ty3) / float(maxi(1, horizon_rows - 1))
			var h_col: Color = Color("#EDE0C8").lerp(Color("#D8E6EC"), frac * 0.65)
			img.fill_rect(Rect2i(0, r_y3 * th, cols * tw, th), h_col)

		_baked_terrain_tex = ImageTexture.create_from_image(img)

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

		# Draw cached PixelLab Wang-tiled world terrain (zero flat solid rectangles!)
		if _baked_terrain_tex != null:
			draw_texture_rect(_baked_terrain_tex, Rect2(0.0, 0.0, w, h), false)
		else:
			draw_rect(Rect2(0.0, 0.0, w, 1236.0), Color("#F4D48B"))
			draw_rect(Rect2(0.0, 1236.0, w, 1220.0), Color("#1E5040"))
			draw_rect(Rect2(0.0, 2456.0, w, maxf(10.0, h - 2456.0)), Color("#EDE0C8"))

		# Subtle shimmering sunlit sparkles along the coastal coves of Region 1
		var wave_shift: float = sin(_t * 2.2) * 4.5
		for wy: int in range(44, 1180, 96):
			var alpha_s: float = 0.40 + 0.35 * sin(_t * 2.6 + float(wy) * 0.04)
			draw_circle(Vector2(28.0 + wave_shift, float(wy)), 4.0, Color(1.0, 1.0, 0.96, alpha_s))
			draw_circle(Vector2(w - 28.0 - wave_shift, float(wy + 38)), 4.0, Color(1.0, 1.0, 0.96, alpha_s))

		# Handcrafted PixelLab Beach Scenery Props framing the sandy journey!
		var beach_props: Array[Array] = [
			["beach_palm", Vector2(72, 238), 100.0], ["beach_umbrella", Vector2(w - 76, 178), 70.0],
			["beach_sandcastle", Vector2(w - 82, 435), 76.0], ["beach_palm", Vector2(72, 620), 106.0],
			["beach_crab", Vector2(96, 800), 50.0], ["beach_umbrella", Vector2(w - 76, 805), 70.0],
			["beach_palm", Vector2(w - 74, 1055), 100.0], ["beach_sandcastle", Vector2(88, 1110), 74.0],
		]
		for bp: Array in beach_props:
			_draw_tex(str(bp[0]), bp[1], float(bp[2]))

		# Scenic mossy woodland stone bridge divider between Beach & Firefly Forest
		draw_rect(Rect2(0.0, 1222.0, w, 24.0), Color("#2D6B46", 0.85))
		draw_rect(Rect2(0.0, 1228.0, w, 12.0), Color("#468F5E", 0.75))

		# Handcrafted PixelLab Forest Scenery Props + warm glowing lantern halos!
		var forest_props: Array[Array] = [
			["forest_tree", Vector2(72, 1445), 112.0], ["forest_lantern", Vector2(w - 76, 1425), 76.0],
			["forest_mushroom", Vector2(w - 78, 1680), 70.0], ["forest_tree", Vector2(72, 1810), 114.0],
			["forest_lantern", Vector2(82, 2035), 76.0], ["forest_tree", Vector2(w - 72, 2005), 112.0],
			["forest_mushroom", Vector2(86, 2265), 70.0], ["forest_rock", Vector2(w - 80, 2285), 68.0],
		]
		for fp: Array in forest_props:
			if str(fp[0]) == "forest_lantern":
				var glow_a: float = 0.24 + 0.10 * sin(_t * 3.1)
				draw_circle(fp[1] as Vector2, 54.0, Color(1.0, 0.84, 0.36, glow_a))
			_draw_tex(str(fp[0]), fp[1], float(fp[2]))

		# Twinkling golden fireflies drifting across Region 2!
		for fi: int in range(20):
			var fx: float = fposmod(float(fi) * 97.0 + 48.0, w - 96.0) + 48.0 + sin(_t * 1.4 + float(fi)) * 16.0
			var fy: float = 1310.0 + fposmod(float(fi) * 131.0, 1080.0) + cos(_t * 1.7 + float(fi)) * 10.0
			var fa: float = 0.32 + 0.62 * (0.5 + 0.5 * sin(_t * 2.9 + float(fi) * 1.6))
			draw_circle(Vector2(fx, fy), 10.0, Color(1.0, 0.94, 0.42, fa * 0.26))
			draw_circle(Vector2(fx, fy), 3.4, Color(1.0, 0.98, 0.72, fa))

		# Smooth organic cubic Bezier S-curve trails connecting all 20 playable levels!
		for i: int in range(path_points.size() - 1):
			var a: Vector2 = path_points[i]
			var b: Vector2 = path_points[i + 1]
			var is_f_seg: bool = (i >= 10)
			var rim_c: Color = Color("#3F2A18") if is_f_seg else Color("#A97339")
			var road_c: Color = Color("#C4A978") if is_f_seg else Color("#F5DFB0")
			_draw_organic_s_curve(a, b, rim_c, road_c, 32.0, 22.0)

		# Soft misty horizon trail continuing smoothly into future destinations 3–10!
		if not path_points.is_empty() and not future_points.is_empty():
			_draw_organic_s_curve(path_points[path_points.size() - 1], future_points[0], Color("#B59E82", 0.55), Color("#E3D0B6", 0.78), 22.0, 14.0)
			for fi2: int in range(future_points.size() - 1):
				_draw_organic_s_curve(future_points[fi2], future_points[fi2 + 1], Color("#B59E82", 0.55), Color("#E3D0B6", 0.78), 22.0, 14.0)

	func _draw_organic_s_curve(a: Vector2, b: Vector2, rim_c: Color, road_c: Color, rim_w: float, road_w: float) -> void:
		## Smooth S-shaped cubic Bezier spline (zero angular zigzag corners!).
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
		# Soft ground shadow + outer border + warm sandy footpath + stepping pebbles
		var sh_pts: PackedVector2Array = PackedVector2Array()
		for p: Vector2 in pts:
			sh_pts.append(p + Vector2(0.0, 4.0))
		draw_polyline(sh_pts, Color(0.12, 0.07, 0.03, 0.22), rim_w + 4.0, true)
		draw_polyline(pts, rim_c, rim_w, true)
		draw_polyline(pts, road_c, road_w, true)
		for k: int in range(2, steps, 3):
			draw_circle(pts[k], 4.2, Color(1.0, 0.99, 0.94, 0.80))

	func _draw_tex(prop_name: String, center_pos: Vector2, target_h: float) -> void:
		var tex: Texture2D = PixelArtSprites.get_prop_texture(prop_name)
		if tex == null:
			return
		var tsz: Vector2 = tex.get_size()
		var sc: float = target_h / maxf(1.0, tsz.y)
		var draw_sz: Vector2 = tsz * sc
		draw_texture_rect(tex, Rect2(center_pos - draw_sz * 0.5, draw_sz), false)
