class_name AppConfig
extends RefCounted

## Cozy Sand Summer — Core vibrant tropical palette, resolution constants, 3D-depth UI theme, and safe-area helper.

const LOGICAL_WIDTH: int = 720
const LOGICAL_HEIGHT: int = 1280
const PILOT_M10_ENABLED: bool = true

# Core sand & vehicle color IDs (100% compatible with M0/M1 tests, upgraded to vibrant tropical summer tones)
const COLOR_EMPTY: int = 0
const COLOR_STRAWBERRY: int = 1   # Cherry / Coral Pink
const COLOR_SKY: int = 2          # Tropical Sky / Turquoise
const COLOR_LEMON: int = 3        # Sunny Golden Lemon
const COLOR_MINT: int = 4         # Tropical Palm Mint
const COLOR_LAVENDER: int = 5     # Sunset Berry Lavender
const COLOR_PEACH: int = 6        # Warm Beach Peach / Sand Coral
const CELL_SOLID: int = 255

# Cozy Sand Summer UI & Beach Palette
const BG_CREAM: Color = Color("#FFF6E5")
const BG_SAND_LIGHT: Color = Color("#FCE8BE")
const BG_SAND_GOLD: Color = Color("#F2CB7E")
const OCEAN_TURQUOISE: Color = Color("#1EB8C8")
const OCEAN_DEEP: Color = Color("#1289A1")
const SKY_SUMMER: Color = Color("#5CD3F7")
const PALM_GREEN: Color = Color("#2FA866")
const CHERRY_RED: Color = Color("#E83F5B")
const WOOD_FRAME: Color = Color("#C98A4B")
const WOOD_DARK: Color = Color("#8C5527")

const SURFACE_CARD: Color = Color("#FFFDF7")
const SURFACE_PANEL: Color = Color("#F9E7C4")
const BORDER_COCOA: Color = Color("#C89B63")
const TEXT_DARK: Color = Color("#3D281C")
const TEXT_MUTED: Color = Color("#7A5942")

const ACCENT_ROSE: Color = Color("#F25C7D")
const ACCENT_ROSE_HOVER: Color = Color("#E14367")
const ACCENT_SKY: Color = Color("#35BDF2")
const ACCENT_MINT: Color = Color("#2DC79E")
const ACCENT_LEMON: Color = Color("#FFD045")
const ACCENT_PEACH: Color = Color("#FF8A54")
const ACCENT_LAVENDER: Color = Color("#B574EB")

static var _palette_cache: Dictionary = {}
static var _ui_font_cache: Font = null
static var _display_font_cache: Font = null

const FREDOKA_FONT_PATH: String = "res://assets/fonts/Fredoka-Variable.ttf"


static func get_ui_font() -> Font:
	if _ui_font_cache != null:
		return _ui_font_cache
	var base: FontFile = load(FREDOKA_FONT_PATH) as FontFile
	if base != null:
		var fv: FontVariation = FontVariation.new()
		fv.base_font = base
		fv.variation_opentype = {"wght": 600}
		fv.variation_embolden = 0.24
		_ui_font_cache = fv
	return _ui_font_cache


static func get_display_font() -> Font:
	if _display_font_cache != null:
		return _display_font_cache
	var base: FontFile = load(FREDOKA_FONT_PATH) as FontFile
	if base != null:
		var fv: FontVariation = FontVariation.new()
		fv.base_font = base
		fv.variation_opentype = {"wght": 700}
		fv.variation_embolden = 0.55
		_display_font_cache = fv
	return _display_font_cache


static func transition_to_scene(caller: Node, scene_path: String) -> void:
	## Playful tactile sand-curtain scene transition with floating Cozy Sand medallion (~300ms total).
	if caller == null or not caller.is_inside_tree():
		return
	var tree: SceneTree = caller.get_tree()
	if tree == null or DisplayServer.get_name() == "headless":
		if tree != null:
			tree.change_scene_to_file(scene_path)
		return
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 120

	var veil: ColorRect = ColorRect.new()
	veil.color = Color("#FCE8BE")
	veil.modulate.a = 0.0
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(veil)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.add_child(center)

	var badge: PanelContainer = PanelContainer.new()
	badge.add_theme_stylebox_override("panel", make_panel_style(Color("#FFF9ED"), Color("#C67D3B"), 40, 5, 16))
	var icon_tr: TextureRect = TextureRect.new()
	icon_tr.texture = CozyIcons.get_icon("cherry", Color("#F23B6A"), Color("#5C1828"))
	icon_tr.custom_minimum_size = Vector2(56, 56)
	icon_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	badge.add_child(icon_tr)
	badge.pivot_offset = Vector2(44, 44)
	badge.scale = Vector2(0.55, 0.55)
	center.add_child(badge)

	tree.root.add_child(layer)
	var tw: Tween = tree.create_tween()
	tw.tween_property(veil, "modulate:a", 1.0, 0.14).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(badge, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void:
		tree.change_scene_to_file(scene_path)
	)
	tw.tween_interval(0.03)
	tw.tween_property(veil, "modulate:a", 0.0, 0.18).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(badge, "scale", Vector2(1.18, 1.18), 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(layer.queue_free)


static func get_palette() -> Dictionary:
	return SandColorPalette.get_sand_palette()


static func get_color_by_id(color_id: int) -> Color:
	return SandColorPalette.get_sand_color(color_id)


static func get_color_name(color_id: int) -> String:
	return SandColorPalette.get_display_name(color_id)


static func make_panel_style(
	bg_color: Color = SURFACE_CARD,
	border_color: Color = BORDER_COCOA,
	radius: int = 18,
	border_width: int = 3,
	padding: int = 12
) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = bg_color
	style.border_color = border_color
	style.set_border_width_all(border_width)
	style.border_width_bottom = border_width + 3
	style.set_corner_radius_all(radius)
	style.shadow_color = Color(0.24, 0.14, 0.06, 0.16)
	style.shadow_size = 5
	style.shadow_offset = Vector2(0.0, 3.0)
	style.content_margin_left = padding
	style.content_margin_right = padding
	style.content_margin_top = padding
	style.content_margin_bottom = padding
	return style


static func make_button_style(
	bg_color: Color,
	border_color: Color = BORDER_COCOA,
	radius: int = 16,
	depth: int = 5
) -> StyleBoxFlat:
	## Juicy mobile-game tactile button with bottom 3D bevel depth and soft drop shadow.
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = bg_color
	style.border_color = border_color
	style.border_width_left = 2
	style.border_width_right = 2
	style.border_width_top = 2
	style.border_width_bottom = 2 + maxi(0, depth)
	style.set_corner_radius_all(radius)
	style.shadow_color = Color(0.18, 0.10, 0.04, 0.22)
	style.shadow_size = 4
	style.shadow_offset = Vector2(0.0, 3.0)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 10
	style.content_margin_bottom = 10 + maxi(0, depth - 2)
	return style


static func style_juicy_button(btn: Button, bg: Color, text_col: Color = Color("#FFFFFF"), radius: int = 18, depth: int = 6) -> void:
	var rim: Color = bg.darkened(0.28)
	btn.add_theme_stylebox_override("normal", make_button_style(bg, rim, radius, depth))
	btn.add_theme_stylebox_override("hover", make_button_style(bg.lightened(0.08), rim, radius, depth))
	btn.add_theme_stylebox_override("pressed", make_button_style(bg.darkened(0.08), rim, radius, 2))
	btn.add_theme_stylebox_override("focus", make_button_style(bg.lightened(0.06), rim, radius, depth))
	btn.add_theme_stylebox_override("disabled", make_button_style(Color("#D9CCB8"), Color("#B09F89"), radius, 3))
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", text_col)
	btn.add_theme_color_override("font_pressed_color", text_col)
	btn.add_theme_color_override("font_focus_color", text_col)


static func build_cozy_theme() -> Theme:
	var theme: Theme = Theme.new()
	theme.default_font_size = 18
	var ui_font: Font = get_ui_font()
	if ui_font != null:
		theme.default_font = ui_font

	theme.set_color("font_color", "Label", TEXT_DARK)
	theme.set_color("font_color", "Button", TEXT_DARK)
	theme.set_color("font_hover_color", "Button", TEXT_DARK)
	theme.set_color("font_pressed_color", "Button", TEXT_DARK)
	theme.set_color("font_focus_color", "Button", TEXT_DARK)
	theme.set_color("font_disabled_color", "Button", TEXT_MUTED)

	theme.set_stylebox("normal", "Button", make_button_style(SURFACE_CARD, BORDER_COCOA, 14, 4))
	theme.set_stylebox("hover", "Button", make_button_style(Color("#FFF2DA"), ACCENT_PEACH, 14, 4))
	theme.set_stylebox("pressed", "Button", make_button_style(Color("#F6DFB8"), ACCENT_ROSE, 14, 2))
	theme.set_stylebox("focus", "Button", make_button_style(Color("#FFF2DA"), ACCENT_PEACH, 14, 4))
	theme.set_stylebox("disabled", "Button", make_button_style(SURFACE_PANEL, BORDER_COCOA, 14, 2))

	theme.set_stylebox("panel", "PanelContainer", make_panel_style())

	var slider_bg: StyleBoxFlat = StyleBoxFlat.new()
	slider_bg.bg_color = Color("#EEDBB8")
	slider_bg.border_color = BORDER_COCOA
	slider_bg.set_border_width_all(2)
	slider_bg.set_corner_radius_all(8)
	slider_bg.content_margin_top = 5
	slider_bg.content_margin_bottom = 5
	theme.set_stylebox("slider", "HSlider", slider_bg)

	var grabber_area: StyleBoxFlat = StyleBoxFlat.new()
	grabber_area.bg_color = OCEAN_TURQUOISE
	grabber_area.set_corner_radius_all(8)
	theme.set_stylebox("grabber_area", "HSlider", grabber_area)
	theme.set_stylebox("grabber_area_highlight", "HSlider", grabber_area)

	return theme


static func apply_safe_area_margins(margin_container: MarginContainer, base_padding: int = 16) -> void:
	if margin_container == null:
		return
	var top_extra: int = 0
	var bottom_extra: int = 0
	var left_extra: int = 0
	var right_extra: int = 0

	if OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios"):
		var safe: Rect2i = DisplayServer.get_display_safe_area()
		var win_size: Vector2i = DisplayServer.window_get_size()
		if win_size.x > 0 and win_size.y > 0 and safe.size.x > 0 and safe.size.y > 0:
			# With stretch/mode="canvas_items" + stretch/aspect="expand", canvas scale is uniform!
			var vp_sz: Vector2 = margin_container.get_viewport_rect().size if margin_container.is_inside_tree() else Vector2(LOGICAL_WIDTH, LOGICAL_HEIGHT)
			var scale_x: float = (vp_sz.x if vp_sz.x > 10.0 else float(LOGICAL_WIDTH)) / float(win_size.x)
			var scale_y: float = (vp_sz.y if vp_sz.y > 10.0 else float(LOGICAL_HEIGHT)) / float(win_size.y)
			top_extra = int(round(float(safe.position.y) * scale_y))
			left_extra = int(round(float(safe.position.x) * scale_x))
			right_extra = int(round(float(win_size.x - (safe.position.x + safe.size.x)) * scale_x))
			bottom_extra = int(round(float(win_size.y - (safe.position.y + safe.size.y)) * scale_y))

	margin_container.add_theme_constant_override("margin_top", base_padding + maxi(0, top_extra))
	margin_container.add_theme_constant_override("margin_bottom", base_padding + maxi(0, bottom_extra))
	margin_container.add_theme_constant_override("margin_left", base_padding + maxi(0, left_extra))
	margin_container.add_theme_constant_override("margin_right", base_padding + maxi(0, right_extra))
