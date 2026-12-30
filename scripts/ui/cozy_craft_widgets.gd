class_name CozyCraftWidgets
extends RefCounted

## Reusable Sculpted Mobile-Game UI Components ("Cozy Sand Craft").
## Builds tactile candy-glaze buttons with curved top specular shine, carved wooden & stitched
## parchment modal frames with overlapping folded ribbon headers, embossed icon medallions,
## sparkling sand progress tubes, celebratory sunburst victory overlays, and confirmation dialogs.


static func style_candy_button(
	btn: Button,
	base_color: Color,
	text_color: Color = Color("#FFFFFF"),
	radius: int = 20,
	depth: int = 7,
	sfx: SoundFX = null,
	use_display_font: bool = true
) -> void:
	## Transforms a Godot Button into a commercial casual-game tactile candy-bevel button
	## with deep bottom lip, warm drop shadow, top curved gloss shine, bold outlined label,
	## and non-blocking squash & stretch animation.
	AppConfig.style_juicy_button(btn, base_color, text_color, radius, depth)
	if use_display_font:
		var df: Font = AppConfig.get_display_font()
		if df != null:
			btn.add_theme_font_override("font", df)
	if text_color.get_luminance() > 0.65:
		btn.add_theme_color_override("font_outline_color", base_color.darkened(0.62))
		btn.add_theme_constant_override("outline_size", 2)
	else:
		btn.add_theme_constant_override("outline_size", 0)

	# Attach lightweight curved top specular gloss overlay (drawn in _draw, zero texture overhead)
	if not btn.has_node("_CandyGloss"):
		var gloss: _CandyGlossOverlay = _CandyGlossOverlay.new()
		gloss.name = "_CandyGloss"
		gloss.corner_radius = float(radius)
		gloss.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		gloss.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(gloss)

	CozyUIAnimator.attach_button_juice(btn, sfx, 10)


static func make_candy_button(
	label_text: String,
	base_color: Color,
	min_w: float = 140.0,
	min_h: float = 48.0,
	font_size: int = 16,
	sfx: SoundFX = null
) -> Button:
	var btn: Button = Button.new()
	btn.text = label_text
	btn.custom_minimum_size = Vector2(min_w, min_h)
	btn.add_theme_font_size_override("font_size", font_size)
	style_candy_button(btn, base_color, Color("#FFFFFF"), 18, 6, sfx, true)
	return btn


static func create_round_icon_button(
	icon_name: String,
	bg_color: Color,
	diameter: int = 56,
	sfx: SoundFX = null,
	icon_color: Color = Color("#FFFFFF")
) -> Button:
	var btn: Button = Button.new()
	btn.custom_minimum_size = Vector2(diameter, diameter)
	btn.icon = CozyIcons.get_icon(icon_name, icon_color, bg_color.darkened(0.58))
	btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn.expand_icon = true
	var pad: int = maxi(8, int(round(float(diameter) * 0.20)))
	var rad: int = int(ceil(float(diameter) * 0.5))
	style_candy_button(btn, bg_color, icon_color, rad, 5, sfx, false)
	for st_name: String in ["normal", "hover", "pressed", "focus"]:
		var sb: StyleBoxFlat = btn.get_theme_stylebox(st_name) as StyleBoxFlat
		if sb != null:
			sb.content_margin_left = pad
			sb.content_margin_right = pad
			sb.content_margin_top = pad - 1
			sb.content_margin_bottom = pad + 2
	return btn


static func create_ribbon_banner(title_text: String, ribbon_color: Color, min_width: float = 360.0) -> Control:
	var banner: _FoldedRibbonBanner = _FoldedRibbonBanner.new()
	banner.title_text = title_text
	banner.ribbon_color = ribbon_color
	banner.custom_minimum_size = Vector2(min_width, 66)
	banner.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return banner


static func create_wood_parchment_panel(wood_color: Color = Color("#BD7636"), padding: int = 18) -> PanelContainer:
	## Layered honey-wood outer frame with stitched warm parchment inset & brass corner rivets.
	var outer: PanelContainer = PanelContainer.new()
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color("#FFF9ED")
	sb.border_color = wood_color
	sb.border_width_left = 7
	sb.border_width_right = 7
	sb.border_width_top = 7
	sb.border_width_bottom = 12
	sb.set_corner_radius_all(28)
	sb.shadow_color = Color(0.14, 0.08, 0.03, 0.34)
	sb.shadow_size = 12
	sb.shadow_offset = Vector2(0.0, 6.0)
	sb.content_margin_left = padding + 4
	sb.content_margin_right = padding + 4
	sb.content_margin_top = padding + 24
	sb.content_margin_bottom = padding + 4
	outer.add_theme_stylebox_override("panel", sb)

	var deco: _ParchmentDecoOverlay = _ParchmentDecoOverlay.new()
	deco.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	deco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outer.add_child(deco)
	return outer


static func create_modal_shell(
	parent: Control,
	title_text: String,
	ribbon_color: Color,
	close_callback: Callable,
	sfx: SoundFX = null,
	card_width: float = 610.0,
	show_close_x: bool = true
) -> Dictionary:
	## Builds a crafted game dialog with overlapping folded ribbon crest & circular X medallion.
	var backdrop: ColorRect = ColorRect.new()
	backdrop.color = Color(0.06, 0.14, 0.20, 0.72)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.visible = false
	parent.add_child(backdrop)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.add_child(center)

	var wrapper: VBoxContainer = VBoxContainer.new()
	wrapper.custom_minimum_size = Vector2(card_width, 0)
	wrapper.add_theme_constant_override("separation", -28)
	center.add_child(wrapper)

	# Top floating crest row (ribbon centered + circular X button overlapping right corner)
	var crest_row: Control = Control.new()
	crest_row.custom_minimum_size = Vector2(card_width, 68)
	crest_row.z_index = 2
	wrapper.add_child(crest_row)

	var ribbon: _FoldedRibbonBanner = _FoldedRibbonBanner.new()
	ribbon.title_text = title_text
	ribbon.ribbon_color = ribbon_color
	ribbon.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	ribbon.custom_minimum_size = Vector2(minf(card_width - 86.0, 460.0), 64)
	ribbon.offset_left = -ribbon.custom_minimum_size.x * 0.5
	ribbon.offset_right = ribbon.custom_minimum_size.x * 0.5
	ribbon.offset_top = -32.0
	ribbon.offset_bottom = 32.0
	crest_row.add_child(ribbon)

	var close_btn: Button = null
	if show_close_x:
		close_btn = create_round_icon_button("close", Color("#EE5253"), 52, sfx)
		close_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		close_btn.offset_left = -46.0
		close_btn.offset_right = 6.0
		close_btn.offset_top = 8.0
		close_btn.offset_bottom = 60.0
		if close_callback.is_valid():
			close_btn.pressed.connect(close_callback)
		crest_row.add_child(close_btn)

	var card: PanelContainer = create_wood_parchment_panel(ribbon_color.darkened(0.20), 22)
	card.custom_minimum_size = Vector2(card_width, 0)
	wrapper.add_child(card)

	var body: VBoxContainer = VBoxContainer.new()
	body.add_theme_constant_override("separation", 12)
	card.add_child(body)

	return {
		"backdrop": backdrop,
		"card": wrapper,
		"panel": card,
		"body": body,
		"ribbon": ribbon,
		"close_btn": close_btn,
	}


static func create_sand_progress_bar(fill_color: Color, height: float = 16.0) -> ProgressBar:
	var bar: ProgressBar = ProgressBar.new()
	bar.show_percentage = false
	bar.min_value = 0.0
	bar.max_value = 100.0
	bar.custom_minimum_size = Vector2(0, height)
	var bg: StyleBoxFlat = StyleBoxFlat.new()
	bg.bg_color = Color("#E8D3B0")
	bg.border_color = Color("#A8733A")
	bg.set_border_width_all(2)
	bg.set_corner_radius_all(int(height * 0.5))
	var fill: StyleBoxFlat = StyleBoxFlat.new()
	fill.bg_color = fill_color
	fill.border_color = fill_color.lightened(0.32)
	fill.border_width_top = 3
	fill.border_width_bottom = 2
	fill.set_corner_radius_all(int(height * 0.5))
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)
	return bar


static func create_victory_burst_layer() -> Control:
	var burst: _VictorySunburstCanvas = _VictorySunburstCanvas.new()
	burst.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	burst.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return burst


static func style_sand_frame_wood(frame_panel: PanelContainer, outer_col: Color, rim_col: Color) -> void:
	## Upgrades the sand artwork container into a tactile carved wooden picture frame with golden studs.
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = outer_col
	sb.border_color = rim_col
	sb.border_width_left = 4
	sb.border_width_right = 4
	sb.border_width_top = 4
	sb.border_width_bottom = 8
	sb.set_corner_radius_all(22)
	sb.shadow_color = Color(0.14, 0.07, 0.02, 0.30)
	sb.shadow_size = 10
	sb.shadow_offset = Vector2(0.0, 5.0)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	frame_panel.add_theme_stylebox_override("panel", sb)

	if not frame_panel.has_node("_WoodStuds"):
		var studs: _WoodFrameStudsOverlay = _WoodFrameStudsOverlay.new()
		studs.name = "_WoodStuds"
		studs.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		studs.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame_panel.add_child(studs)


# ==============================================================================
# Internal Lightweight Custom-Drawn Craft Overlays (zero extra textures/nodes)
# ==============================================================================

class _CandyGlossOverlay:
	extends Control

	var corner_radius: float = 18.0

	func _draw() -> void:
		if size.x < 24.0 or size.y < 18.0:
			return
		# Curved glossy specular highlight strip along the top edge (signature casual mobile game feel)
		var inset_x: float = minf(size.x * 0.14, maxf(10.0, corner_radius * 0.65))
		var top_y: float = 5.0
		var shine_h: float = clampf(size.y * 0.22, 5.0, 12.0)
		var shine_w: float = maxf(8.0, size.x - inset_x * 2.0)
		var sb: StyleBoxFlat = StyleBoxFlat.new()
		sb.bg_color = Color(1.0, 1.0, 1.0, 0.22)
		sb.set_corner_radius_all(int(shine_h * 0.5))
		draw_style_box(sb, Rect2(inset_x, top_y, shine_w, shine_h))
		# Small bright pearl glint dot near top-left
		draw_circle(Vector2(inset_x + 6.0, top_y + shine_h * 0.45), minf(3.2, shine_h * 0.28), Color(1.0, 1.0, 1.0, 0.44))


class _ParchmentDecoOverlay:
	extends Control

	func _draw() -> void:
		if size.x < 40.0 or size.y < 40.0:
			return
		# PanelContainer lays out children inside content_margin, so negative inset frames
		# the parchment perimeter cleanly outside all body content with zero text overlap!
		var r: Rect2 = Rect2(-12.0, -14.0, size.x + 24.0, size.y + 28.0)
		var stitch_col: Color = Color(0.82, 0.67, 0.46, 0.45)
		draw_rect(r, stitch_col, false, 2.0)
		var corners: Array[Vector2] = [
			Vector2(-8.0, -10.0),
			Vector2(size.x + 8.0, -10.0),
			Vector2(-8.0, size.y + 10.0),
			Vector2(size.x + 8.0, size.y + 10.0),
		]
		for pt: Vector2 in corners:
			draw_circle(pt + Vector2(0.0, 1.5), 4.0, Color(0.45, 0.24, 0.08, 0.42))
			draw_circle(pt, 3.6, Color("#FFD666"))
			draw_circle(pt - Vector2(1.0, 1.0), 1.3, Color("#FFF7D6"))


class _WoodFrameStudsOverlay:
	extends Control

	func _draw() -> void:
		if size.x < 60.0 or size.y < 60.0:
			return
		var pts: Array[Vector2] = [
			Vector2(13.0, 13.0),
			Vector2(size.x - 13.0, 13.0),
			Vector2(13.0, size.y - 16.0),
			Vector2(size.x - 13.0, size.y - 16.0),
		]
		for pt: Vector2 in pts:
			draw_circle(pt + Vector2(0.0, 1.5), 4.8, Color(0.24, 0.12, 0.04, 0.55))
			draw_circle(pt, 4.2, Color("#FFD24C"))
			draw_circle(pt - Vector2(1.1, 1.1), 1.6, Color("#FFF9DB"))


class _FoldedRibbonBanner:
	extends Control

	var title_text: String = "COZY SAND"
	var ribbon_color: Color = Color("#F25C7D")

	func set_title(new_title: String) -> void:
		title_text = new_title
		queue_redraw()

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		if w < 80.0 or h < 30.0:
			return
		var dark: Color = ribbon_color.darkened(0.32)
		var rim: Color = ribbon_color.darkened(0.46)
		var tail_w: float = 28.0
		var body_x0: float = 18.0
		var body_w: float = w - 36.0
		var body_h: float = h - 10.0

		# Left & right notched ribbon tails behind main banner
		var l_tail: PackedVector2Array = PackedVector2Array([
			Vector2(0.0, 12.0), Vector2(tail_w + 8.0, 12.0),
			Vector2(tail_w + 8.0, h - 2.0), Vector2(0.0, h - 2.0),
			Vector2(11.0, (h + 10.0) * 0.5),
		])
		var r_tail: PackedVector2Array = PackedVector2Array([
			Vector2(w, 12.0), Vector2(w - tail_w - 8.0, 12.0),
			Vector2(w - tail_w - 8.0, h - 2.0), Vector2(w, h - 2.0),
			Vector2(w - 11.0, (h + 10.0) * 0.5),
		])
		draw_colored_polygon(l_tail, dark)
		draw_colored_polygon(r_tail, dark)

		# Main sculpted banner body with drop shadow & top glossy highlight
		var sb: StyleBoxFlat = StyleBoxFlat.new()
		sb.bg_color = ribbon_color
		sb.border_color = rim
		sb.border_width_left = 3
		sb.border_width_right = 3
		sb.border_width_top = 3
		sb.border_width_bottom = 7
		sb.set_corner_radius_all(18)
		sb.shadow_color = Color(0.14, 0.06, 0.02, 0.30)
		sb.shadow_size = 6
		sb.shadow_offset = Vector2(0.0, 4.0)
		draw_style_box(sb, Rect2(body_x0, 2.0, body_w, body_h))

		# Gloss shine strip
		var gloss_sb: StyleBoxFlat = StyleBoxFlat.new()
		gloss_sb.bg_color = Color(1.0, 1.0, 1.0, 0.24)
		gloss_sb.set_corner_radius_all(6)
		draw_style_box(gloss_sb, Rect2(body_x0 + 16.0, 7.0, body_w - 32.0, 10.0))

		# Golden studs on banner ends
		for sx: float in [body_x0 + 14.0, body_x0 + body_w - 14.0]:
			draw_circle(Vector2(sx, 2.0 + body_h * 0.48), 4.0, Color("#FFE066"))
			draw_circle(Vector2(sx - 1.0, 1.0 + body_h * 0.48), 1.4, Color("#FFFFFF"))

		# Bold outlined display title centered cleanly
		var f: Font = AppConfig.get_display_font()
		if f == null:
			f = ThemeDB.fallback_font
		var font_sz: int = 24 if title_text.length() <= 20 else 20
		var str_sz: Vector2 = f.get_string_size(title_text, HORIZONTAL_ALIGNMENT_CENTER, -1, font_sz)
		var baseline_y: float = 2.0 + body_h * 0.5 + str_sz.y * 0.26
		var pos: Vector2 = Vector2((w - str_sz.x) * 0.5, baseline_y)
		draw_string_outline(f, pos + Vector2(0.0, 2.0), title_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_sz, 5, Color(0.18, 0.08, 0.03, 0.45))
		draw_string_outline(f, pos, title_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_sz, 3, rim)
		draw_string(f, pos, title_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_sz, Color("#FFFFFF"))


class _VictorySunburstCanvas:
	extends Control

	var _t: float = 0.0
	var _confetti: Array[Dictionary] = []

	func _ready() -> void:
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = 2026999
		var cols: Array[Color] = [
			Color("#F23B6A"), Color("#1A9DF2"), Color("#FFD21E"),
			Color("#18C478"), Color("#984CEB"), Color("#FF7824"),
		]
		for _i: int in range(42):
			_confetti.append({
				"x": rng.randf(),
				"y": rng.randf(),
				"spd": rng.randf_range(0.06, 0.16),
				"sway": rng.randf_range(0.015, 0.045),
				"ph": rng.randf_range(0.0, TAU),
				"r": rng.randf_range(4.0, 7.5),
				"col": cols[rng.randi_range(0, cols.size() - 1)],
			})

	func _process(delta: float) -> void:
		if not visible:
			return
		var prev_t: float = _t
		_t += delta
		if int(_t * 30.0) != int(prev_t * 30.0):
			queue_redraw()

	func _draw() -> void:
		var c: Vector2 = Vector2(size.x * 0.5, size.y * 0.36)
		var max_r: float = maxf(size.x, size.y) * 0.72
		# Rotating soft golden celebration sunbeams
		var rays: int = 12
		for i: int in range(rays):
			var a0: float = _t * 0.28 + (float(i) / float(rays)) * TAU
			var a1: float = a0 + (TAU / float(rays)) * 0.42
			var poly: PackedVector2Array = PackedVector2Array([
				c,
				c + Vector2(cos(a0), sin(a0)) * max_r,
				c + Vector2(cos(a1), sin(a1)) * max_r,
			])
			draw_colored_polygon(poly, Color(1.0, 0.92, 0.52, 0.11))

		# Gentle warm glow halo behind modal
		draw_circle(c, 220.0, Color(1.0, 0.95, 0.68, 0.14))

		# Floating celebratory sand-confetti & sparkles
		for cf: Dictionary in _confetti:
			var fy: float = fposmod(float(cf["y"]) + _t * float(cf["spd"]), 1.0)
			var fx: float = float(cf["x"]) + sin(_t * 2.2 + float(cf["ph"])) * float(cf["sway"])
			var pt: Vector2 = Vector2(fx * size.x, fy * size.y)
			var col: Color = cf["col"]
			var r: float = float(cf["r"])
			draw_circle(pt, r, Color(col.r, col.g, col.b, 0.78))
			draw_circle(pt - Vector2(1.2, 1.2), r * 0.38, Color(1.0, 1.0, 1.0, 0.55))
