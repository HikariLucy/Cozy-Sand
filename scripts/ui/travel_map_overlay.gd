class_name TravelMapOverlay
extends Control

## Cozy Sand — Navigable Visual Travel Map (Phase C — Living Worlds & Travel Journey).
## Replaces the flat destination list with a continuous, illustrated world journey map:
## - Region 1: Playa de las Cerezas (Levels 1-10) with animated ocean shore, palms, umbrellas & sandy road.
## - Region 2: Bosque de las Luciérnagas (Levels 11-20) with twilight pines, glowing mushrooms, lanterns & fireflies.
## - Regions 3-10: Upcoming scenic destination horizons clearly marked "Próximamente".
## - Animated Camila chibi avatar standing at the active level and walking/hopping along the path
##   when returning from a newly completed level!
## - Supports direct continuous travel flow (GameLevel -> TravelMapOverlay -> Next Level) without
##   forcing a return to the Main Menu.

signal level_selected(level_num: int)
signal diary_requested()
signal closed()

# Cross-scene static handoff so MainMenu can open directly into TravelMap & animate Camila walking!
static var open_map_on_menu_ready: bool = false
static var pending_walk_from_level: int = -1
static var pending_walk_to_level: int = -1

var save_manager: SaveManager = null
var sfx: SoundFX = null

var _backdrop: ColorRect = null
var _card: Control = null
var _scroll: ScrollContainer = null
var _map_canvas: _TravelMapCanvas = null
var _progress_lbl: Label = null
var _camila_sprite: TextureRect = null
var _camila_walk_t: float = 0.0
var _walk_active: bool = false
var _walk_from_pos: Vector2 = Vector2.ZERO
var _walk_to_pos: Vector2 = Vector2.ZERO
var _walk_elapsed: float = 0.0
var _walk_duration: float = 1.05
var _node_positions: Dictionary = {}  # level_num -> Vector2


func setup(p_save: SaveManager, p_sfx: SoundFX) -> void:
	save_manager = p_save
	sfx = p_sfx
	if _backdrop == null:
		_build_ui()


func _build_ui() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false

	var sh: Dictionary = CozyCraftWidgets.create_modal_shell(
		self, "Mapa del Viaje", Color("#1EA8D8"),
		func() -> void:
			if sfx != null:
				sfx.play("tap_ok")
			close_map(),
		sfx, 648.0
	)
	_backdrop = sh["backdrop"]
	_backdrop.visible = true
	_card = sh["card"]
	var body: VBoxContainer = sh["body"]

	# Top compact journey header (Postcards & Stars badges + quick Diary button)
	var hdr: HBoxContainer = HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 8)
	body.add_child(hdr)

	_progress_lbl = Label.new()
	_progress_lbl.text = "Playa de las Cerezas • 0/20 niveles"
	_progress_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_progress_lbl.add_theme_font_size_override("font_size", 15)
	var df: Font = AppConfig.get_display_font()
	if df != null:
		_progress_lbl.add_theme_font_override("font", df)
	_progress_lbl.add_theme_color_override("font_color", AppConfig.TEXT_DARK)
	hdr.add_child(_progress_lbl)

	var diary_btn: Button = Button.new()
	diary_btn.text = "Diario"
	diary_btn.icon = CozyIcons.get_icon("diary", Color("#FFF9ED"), Color("#4B1F78"))
	diary_btn.add_theme_constant_override("icon_max_width", 22)
	diary_btn.custom_minimum_size = Vector2(118, 40)
	diary_btn.add_theme_font_size_override("font_size", 15)
	CozyCraftWidgets.style_candy_button(diary_btn, Color("#984CEB"), Color("#FFFFFF"), 14, 4, sfx, true)
	diary_btn.pressed.connect(func() -> void:
		if sfx != null:
			sfx.play("tap_ok")
		diary_requested.emit()
	)
	hdr.add_child(diary_btn)

	# Framed scrollable illustrated world map viewport
	var map_frame: PanelContainer = PanelContainer.new()
	map_frame.add_theme_stylebox_override("panel", AppConfig.make_panel_style(Color("#DDF4F7"), Color("#B56F31"), 20, 3, 4))
	body.add_child(map_frame)

	_scroll = ScrollContainer.new()
	_scroll.custom_minimum_size = Vector2(0, 700)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	map_frame.add_child(_scroll)

	_map_canvas = _TravelMapCanvas.new()
	_map_canvas.custom_minimum_size = Vector2(584, 2120)
	_map_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_map_canvas)


func open_map(walk_from_lvl: int = -1, walk_to_lvl: int = -1) -> void:
	if _backdrop == null:
		_build_ui()
	rebuild_map()
	visible = true
	CozyUIAnimator.pop_in_modal(self, _card)

	var active_lvl: int = clampi(save_manager.highest_unlocked_level if save_manager != null else 1, 1, LevelCatalog.LEVEL_COUNT)
	if walk_from_lvl >= 1 and walk_to_lvl >= 1 and _node_positions.has(walk_from_lvl) and _node_positions.has(walk_to_lvl):
		_start_camila_walk(walk_from_lvl, walk_to_lvl)
		_scroll_to_level(walk_to_lvl)
	else:
		_walk_active = false
		_place_camila_at_level(active_lvl)
		_scroll_to_level(active_lvl)


func close_map() -> void:
	if visible:
		CozyUIAnimator.pop_out_modal(self, _card)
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

	# Region 1 (Playa de las Cerezas: y = 20..760) & Region 2 (Bosque de las Luciérnagas: y = 780..1540)
	var x_wave: Array[float] = [0.22, 0.70, 0.76, 0.28, 0.22, 0.72, 0.76, 0.26, 0.24, 0.52]
	var all_centers: Array[Vector2] = []

	for lvl_num: int in range(1, LevelCatalog.LEVEL_COUNT + 1):
		var is_forest_lvl: bool = lvl_num >= 11
		var local_idx: int = (lvl_num - 1) % 10
		var region_y0: float = 875.0 if is_forest_lvl else 108.0
		var cx: float = x_wave[local_idx] * 584.0
		var cy: float = region_y0 + float(local_idx) * 66.0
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
		var btn: Button = Button.new()
		btn.position = pos - Vector2(30.0, 30.0)
		btn.custom_minimum_size = Vector2(60, 60)
		btn.size = Vector2(60, 60)
		if unlocked:
			btn.text = str(lvl_num)
			btn.add_theme_font_size_override("font_size", 22)
			var txt_c: Color = AppConfig.TEXT_DARK if node_col == SandColorPalette.get_sand_color(AppConfig.COLOR_LEMON) else Color("#FFFFFF")
			CozyCraftWidgets.style_candy_button(btn, node_col, txt_c, 30, 5, sfx, true)
			var target_lvl: int = lvl_num
			btn.pressed.connect(func() -> void:
				if sfx != null:
					sfx.play("tap_ok")
				level_selected.emit(target_lvl)
			)
			if is_current:
				CozyUIAnimator.start_breathing_pulse(btn, 0.07, 0.72)
		else:
			btn.disabled = true
			btn.icon = CozyIcons.get_icon("lock", Color("#FFF8E8"), Color("#6B5B4A"))
			btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
			btn.expand_icon = true
			CozyCraftWidgets.style_candy_button(btn, Color("#CBBCA6"), Color("#7A6A58"), 30, 3, null, false)
		_map_canvas.add_child(btn)

		# Golden star crown for completed levels
		if done:
			var star_ico: TextureRect = TextureRect.new()
			star_ico.texture = CozyIcons.get_icon("star_filled", Color("#FFD236"), Color("#9E5E0A"))
			star_ico.position = pos + Vector2(12.0, -38.0)
			star_ico.size = Vector2(26, 26)
			star_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			star_ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_map_canvas.add_child(star_ico)

		# Postcard milestone marker on Levels 5, 10, 15, 20
		if has_pc:
			var pc_badge: Button = CozyCraftWidgets.create_round_icon_button("diary", Color("#F25C7D") if pc_earned else Color("#B8A58C"), 36, sfx, Color("#FFF9ED"))
			pc_badge.position = pos + Vector2(-44.0, -40.0)
			pc_badge.tooltip_text = str(pc_meta.get("title", "Postal"))
			pc_badge.pressed.connect(func() -> void:
				if sfx != null:
					sfx.play("tap_ok")
				diary_requested.emit()
			)
			_map_canvas.add_child(pc_badge)

		# Compact level name pill cleanly positioned on open side of the S-curve (zero overlap!)
		var on_right: bool = cx < 292.0
		var pill: PanelContainer = PanelContainer.new()
		pill.position = Vector2(cx + 38.0, cy - 12.0) if on_right else Vector2(cx - 196.0, cy - 12.0)
		pill.size = Vector2(158.0, 24.0)
		pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var psb: StyleBoxFlat = StyleBoxFlat.new()
		psb.bg_color = Color(1.0, 0.98, 0.92, 0.90) if unlocked else Color(0.92, 0.87, 0.78, 0.76)
		psb.border_color = node_col.darkened(0.20) if unlocked else Color("#A9967D")
		psb.set_border_width_all(2)
		psb.set_corner_radius_all(10)
		psb.content_margin_left = 7
		psb.content_margin_right = 7
		psb.content_margin_top = 1
		psb.content_margin_bottom = 1
		pill.add_theme_stylebox_override("panel", psb)

		var nlbl: Label = Label.new()
		nlbl.text = str(summaries[lvl_num - 1]["name"])
		nlbl.add_theme_font_size_override("font_size", 12)
		if df != null:
			nlbl.add_theme_font_override("font", df)
		nlbl.add_theme_color_override("font_color", AppConfig.TEXT_DARK if unlocked else AppConfig.TEXT_MUTED)
		nlbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nlbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		nlbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pill.add_child(nlbl)
		_map_canvas.add_child(pill)

	# Region headers (Playa de las Cerezas & Bosque de las Luciérnagas)
	_add_region_banner("1. Playa de las Cerezas", Color("#1EA7D9"), 16.0)
	_add_region_banner("2. Bosque de las Luciérnagas", Color("#1CB872"), 784.0)

	# Upcoming Future Destinations 3-10 along a scenic misty horizon (y = 1565..2095)
	_add_region_banner("Próximos Destinos (Niveles 21–100)", Color("#8C735B"), 1562.0)
	var dests: Array[Dictionary] = DestinationCatalog.get_destinations()
	var fut_y: float = 1630.0
	for d_idx: int in range(2, dests.size()):
		var d: Dictionary = dests[d_idx]
		var th: Dictionary = DestinationTheme.get_theme(str(d["id"]))
		var col_i: int = (d_idx - 2) % 2
		var row_i: int = (d_idx - 2) >> 1
		var fx: float = 18.0 + float(col_i) * 282.0
		var fy: float = fut_y + float(row_i) * 116.0

		var fcard: PanelContainer = PanelContainer.new()
		fcard.position = Vector2(fx, fy)
		fcard.size = Vector2(266.0, 102.0)
		fcard.add_theme_stylebox_override("panel", AppConfig.make_panel_style(Color(0.97, 0.94, 0.88, 0.92), Color("#B8A48A"), 16, 2, 8))
		var fhb: HBoxContainer = HBoxContainer.new()
		fhb.add_theme_constant_override("separation", 8)
		fcard.add_child(fhb)

		var sw: Panel = Panel.new()
		sw.custom_minimum_size = Vector2(46, 76)
		sw.add_theme_stylebox_override("panel", AppConfig.make_panel_style(th["backdrop_sky_top"], Color("#8B7662"), 10, 2, 0))
		var lock_i: TextureRect = TextureRect.new()
		lock_i.texture = CozyIcons.get_icon("lock", Color("#FFF8E8"), Color("#5B4C3D"))
		lock_i.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		lock_i.custom_minimum_size = Vector2(24, 24)
		lock_i.offset_left = -12
		lock_i.offset_right = 12
		lock_i.offset_top = -12
		lock_i.offset_bottom = 12
		lock_i.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		sw.add_child(lock_i)
		fhb.add_child(sw)

		var fvb: VBoxContainer = VBoxContainer.new()
		fvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fvb.add_theme_constant_override("separation", 2)
		fhb.add_child(fvb)

		var fn: Label = Label.new()
		fn.text = "%d. %s" % [int(d["index"]), str(d["name"])]
		fn.add_theme_font_size_override("font_size", 14)
		if df != null:
			fn.add_theme_font_override("font", df)
		fn.add_theme_color_override("font_color", AppConfig.TEXT_DARK)
		fn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		fvb.add_child(fn)

		var fl: Label = Label.new()
		fl.text = "Niveles %d–%d" % [int(d["level_start"]), int(d["level_end"])]
		fl.add_theme_font_size_override("font_size", 12)
		fl.add_theme_color_override("font_color", AppConfig.TEXT_MUTED)
		fvb.add_child(fl)

		var ftag: Label = Label.new()
		ftag.text = "Próximamente"
		ftag.add_theme_font_size_override("font_size", 11)
		ftag.add_theme_color_override("font_color", (th["badge_color"] as Color).darkened(0.20))
		fvb.add_child(ftag)

		_map_canvas.add_child(fcard)

	# Animated Camila Chibi Travel Avatar on top of path!
	_camila_sprite = TextureRect.new()
	_camila_sprite.texture = PixelArtSprites.get_camila_chibi_sprite(0)
	_camila_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_camila_sprite.size = Vector2(48, 64)
	_camila_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_camila_sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_camila_sprite.z_index = 5
	_map_canvas.add_child(_camila_sprite)

	_map_canvas.path_points = all_centers
	_map_canvas.queue_redraw()


func _add_region_banner(title: String, col: Color, y_pos: float) -> void:
	var rib: Control = CozyCraftWidgets.create_ribbon_banner(title, col, 450.0)
	rib.position = Vector2((584.0 - 450.0) * 0.5, y_pos)
	rib.size = Vector2(450.0, 56.0)
	rib.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map_canvas.add_child(rib)


func _place_camila_at_level(lvl_num: int) -> void:
	if _camila_sprite == null or not _node_positions.has(lvl_num):
		return
	var pt: Vector2 = _node_positions[lvl_num]
	_camila_sprite.position = pt + Vector2(-24.0, -76.0)


func _start_camila_walk(from_lvl: int, to_lvl: int) -> void:
	_walk_from_pos = (_node_positions[from_lvl] as Vector2) + Vector2(-24.0, -76.0)
	_walk_to_pos = (_node_positions[to_lvl] as Vector2) + Vector2(-24.0, -76.0)
	_walk_elapsed = 0.0
	_walk_active = true
	if _camila_sprite != null:
		_camila_sprite.position = _walk_from_pos


func _scroll_to_level(lvl_num: int) -> void:
	if _scroll == null or not _node_positions.has(lvl_num):
		return
	var pt: Vector2 = _node_positions[lvl_num]
	var target_y: int = maxi(0, int(pt.y) - 290)
	_scroll.set_deferred("scroll_vertical", target_y)


func _process(delta: float) -> void:
	if not visible:
		return
	_camila_walk_t += delta
	if _map_canvas != null:
		_map_canvas.step_anim(delta)
	if _camila_sprite != null:
		var frame_idx: int = int(floor(_camila_walk_t * (7.5 if _walk_active else 2.2))) & 1
		_camila_sprite.texture = PixelArtSprites.get_camila_chibi_sprite(frame_idx)
		if _walk_active:
			_walk_elapsed += delta
			var u: float = clampf(_walk_elapsed / _walk_duration, 0.0, 1.0)
			var smooth_u: float = u * u * (3.0 - 2.0 * u)
			var hop: float = absf(sin(u * PI * 4.0)) * 14.0
			_camila_sprite.position = _walk_from_pos.lerp(_walk_to_pos, smooth_u) - Vector2(0.0, hop)
			if u >= 1.0:
				_walk_active = false
				_camila_sprite.position = _walk_to_pos
				if sfx != null:
					sfx.play("arrived")


class _TravelMapCanvas:
	extends Control

	var path_points: Array[Vector2] = []
	var _t: float = 0.0

	func _ready() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	func step_anim(delta: float) -> void:
		var prev: float = _t
		_t += delta
		if int(_t * 8.0) != int(prev * 8.0):
			queue_redraw()

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		if w < 10.0 or h < 10.0:
			return
		var anim_f: int = int(floor(_t * 2.0)) & 1

		# --- REGION 1: PLAYA DE LAS CEREZAS (y = 0 .. 770) ---
		draw_rect(Rect2(0.0, 0.0, w, 770.0), Color("#FCE5B0"))
		# Turquoise ocean waves lapping on left & right coastal edges
		draw_rect(Rect2(0.0, 0.0, 38.0, 770.0), Color("#30C4E2"))
		draw_rect(Rect2(w - 38.0, 0.0, 38.0, 770.0), Color("#30C4E2"))
		var wave_shift: float = sin(_t * 2.0) * 4.0
		for wy: int in range(20, 750, 48):
			draw_rect(Rect2(34.0 + wave_shift, float(wy), 8.0, 26.0), Color(1.0, 0.99, 0.94, 0.72))
			draw_rect(Rect2(w - 42.0 - wave_shift, float(wy + 20), 8.0, 26.0), Color(1.0, 0.99, 0.94, 0.72))

		# Pixel art coastal props framing Region 1
		var beach_props: Array[Array] = [
			["palm", Vector2(56, 175), 54.0], ["umbrella_coral", Vector2(512, 130), 42.0],
			["sandcastle", Vector2(518, 330), 46.0], ["palm", Vector2(58, 465), 56.0],
			["umbrella_sky", Vector2(516, 560), 44.0], ["shell_cluster", Vector2(92, 665), 32.0],
			["palm", Vector2(518, 690), 54.0],
		]
		for bp: Array in beach_props:
			var ptex: ImageTexture = PixelArtSprites.get_prop_sprite(str(bp[0]), anim_f)
			var ppos: Vector2 = bp[1]
			var psz: float = float(bp[2])
			draw_texture_rect(ptex, Rect2(ppos - Vector2(psz * 0.5, psz * 0.5), Vector2(psz, psz)), false)

		# Scenic wooden bridge / coastal transition strip between Region 1 & Region 2
		draw_rect(Rect2(0.0, 766.0, w, 16.0), Color("#468757"))

		# --- REGION 2: BOSQUE DE LAS LUCIÉRNAGAS (y = 776 .. 1552) ---
		draw_rect(Rect2(0.0, 776.0, w, 776.0), Color("#265947"))
		draw_rect(Rect2(24.0, 776.0, w - 48.0, 776.0), Color("#306B52"))

		var forest_props: Array[Array] = [
			["pine", Vector2(56, 920), 52.0], ["lantern_post", Vector2(520, 910), 44.0],
			["mushroom_cluster", Vector2(522, 1085), 42.0], ["pine", Vector2(54, 1185), 56.0],
			["lantern_post", Vector2(58, 1340), 44.0], ["pine", Vector2(520, 1315), 56.0],
			["mushroom_cluster", Vector2(88, 1465), 42.0], ["moss_rock", Vector2(506, 1475), 36.0],
		]
		for fp: Array in forest_props:
			var ftex: ImageTexture = PixelArtSprites.get_prop_sprite(str(fp[0]), anim_f)
			var fpos: Vector2 = fp[1]
			var fsz: float = float(fp[2])
			draw_texture_rect(ftex, Rect2(fpos - Vector2(fsz * 0.5, fsz * 0.5), Vector2(fsz, fsz)), false)

		# Twinkling golden fireflies across Region 2
		for fi: int in range(14):
			var fx: float = fposmod(float(fi) * 79.0 + 40.0, w - 80.0) + 40.0 + sin(_t * 1.4 + float(fi)) * 12.0
			var fy: float = 840.0 + fposmod(float(fi) * 113.0, 670.0) + cos(_t * 1.8 + float(fi)) * 8.0
			var fa: float = 0.35 + 0.55 * (0.5 + 0.5 * sin(_t * 3.0 + float(fi) * 1.7))
			draw_circle(Vector2(fx, fy), 6.0, Color(1.0, 0.94, 0.45, fa * 0.25))
			draw_circle(Vector2(fx, fy), 2.5, Color(1.0, 0.98, 0.65, fa))

		# --- REGIONS 3-10 HORIZON (y = 1552 .. end) ---
		draw_rect(Rect2(0.0, 1552.0, w, maxf(10.0, h - 1552.0)), Color("#EFE2C8"))

		# Winding continuous travel footpath connecting all 20 level nodes!
		for i: int in range(path_points.size() - 1):
			var a: Vector2 = path_points[i]
			var b: Vector2 = path_points[i + 1]
			var is_f_seg: bool = (i >= 10)
			var rim_c: Color = Color("#634427") if is_f_seg else Color("#C49456")
			var road_c: Color = Color("#BFA476") if is_f_seg else Color("#EAD09C")
			draw_line(a, b, rim_c, 22.0, true)
			draw_line(a, b, road_c, 16.0, true)
			for s: int in range(1, 5):
				var mp: Vector2 = a.lerp(b, float(s) / 5.0)
				draw_circle(mp, 3.0, Color(1.0, 0.98, 0.92, 0.80))
