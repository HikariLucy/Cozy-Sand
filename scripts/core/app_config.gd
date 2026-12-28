class_name AppConfig
extends RefCounted

## Core palette, resolution constants, cozy pastel UI theme builder, and safe-area helper.

const LOGICAL_WIDTH: int = 720
const LOGICAL_HEIGHT: int = 1280

const COLOR_EMPTY: int = 0
const COLOR_STRAWBERRY: int = 1
const COLOR_SKY: int = 2
const COLOR_LEMON: int = 3
const COLOR_MINT: int = 4
const COLOR_LAVENDER: int = 5
const COLOR_PEACH: int = 6
const CELL_SOLID: int = 255

const BG_CREAM: Color = Color("#FAF4EC")
const SURFACE_CARD: Color = Color("#FFF9F2")
const SURFACE_PANEL: Color = Color("#F3E8DA")
const BORDER_COCOA: Color = Color("#D7C4B0")
const TEXT_DARK: Color = Color("#4A3B32")
const TEXT_MUTED: Color = Color("#7A675B")
const ACCENT_ROSE: Color = Color("#F48FB1")
const ACCENT_ROSE_HOVER: Color = Color("#F06292")
const ACCENT_SKY: Color = Color("#81D4FA")
const ACCENT_MINT: Color = Color("#80CBC4")
const ACCENT_LEMON: Color = Color("#FFE082")
const ACCENT_PEACH: Color = Color("#FFAB91")
const ACCENT_LAVENDER: Color = Color("#CE93D8")

static var _palette_cache: Dictionary = {}


static func get_palette() -> Dictionary:
	if _palette_cache.is_empty():
		_palette_cache = {
			COLOR_EMPTY: Color("#FFF8F0"),
			COLOR_STRAWBERRY: Color("#F48FB1"),
			COLOR_SKY: Color("#81D4FA"),
			COLOR_LEMON: Color("#FFE082"),
			COLOR_MINT: Color("#80CBC4"),
			COLOR_LAVENDER: Color("#CE93D8"),
			COLOR_PEACH: Color("#FFAB91"),
			CELL_SOLID: Color("#D7C4B0"),
		}
	return _palette_cache


static func get_color_by_id(color_id: int) -> Color:
	var pal: Dictionary = get_palette()
	if pal.has(color_id):
		return pal[color_id]
	return Color("#CCCCCC")


static func get_color_name(color_id: int) -> String:
	match color_id:
		COLOR_STRAWBERRY:
			return "Strawberry"
		COLOR_SKY:
			return "Sky"
		COLOR_LEMON:
			return "Lemon"
		COLOR_MINT:
			return "Mint"
		COLOR_LAVENDER:
			return "Lavender"
		COLOR_PEACH:
			return "Peach"
		CELL_SOLID:
			return "Solid"
		_:
			return "Empty"


static func make_panel_style(
	bg_color: Color = SURFACE_CARD,
	border_color: Color = BORDER_COCOA,
	radius: int = 16,
	border_width: int = 2,
	padding: int = 12
) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = bg_color
	style.border_color = border_color
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(radius)
	style.content_margin_left = padding
	style.content_margin_right = padding
	style.content_margin_top = padding
	style.content_margin_bottom = padding
	return style


static func make_button_style(
	bg_color: Color,
	border_color: Color = BORDER_COCOA,
	radius: int = 14
) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = bg_color
	style.border_color = border_color
	style.set_border_width_all(2)
	style.set_corner_radius_all(radius)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	return style


static func build_cozy_theme() -> Theme:
	var theme: Theme = Theme.new()
	theme.default_font_size = 18

	theme.set_color("font_color", "Label", TEXT_DARK)
	theme.set_color("font_color", "Button", TEXT_DARK)
	theme.set_color("font_hover_color", "Button", TEXT_DARK)
	theme.set_color("font_pressed_color", "Button", TEXT_DARK)
	theme.set_color("font_focus_color", "Button", TEXT_DARK)
	theme.set_color("font_disabled_color", "Button", TEXT_MUTED)

	var btn_normal: StyleBoxFlat = make_button_style(SURFACE_CARD, BORDER_COCOA)
	var btn_hover: StyleBoxFlat = make_button_style(Color("#FFF1E6"), ACCENT_ROSE)
	var btn_pressed: StyleBoxFlat = make_button_style(Color("#F6DFD2"), ACCENT_ROSE_HOVER)
	var btn_disabled: StyleBoxFlat = make_button_style(SURFACE_PANEL, BORDER_COCOA)

	theme.set_stylebox("normal", "Button", btn_normal)
	theme.set_stylebox("hover", "Button", btn_hover)
	theme.set_stylebox("pressed", "Button", btn_pressed)
	theme.set_stylebox("focus", "Button", btn_hover)
	theme.set_stylebox("disabled", "Button", btn_disabled)

	theme.set_stylebox("panel", "PanelContainer", make_panel_style())

	var slider_bg: StyleBoxFlat = StyleBoxFlat.new()
	slider_bg.bg_color = SURFACE_PANEL
	slider_bg.border_color = BORDER_COCOA
	slider_bg.set_border_width_all(1)
	slider_bg.set_corner_radius_all(6)
	slider_bg.content_margin_top = 4
	slider_bg.content_margin_bottom = 4
	theme.set_stylebox("slider", "HSlider", slider_bg)

	var grabber_area: StyleBoxFlat = StyleBoxFlat.new()
	grabber_area.bg_color = ACCENT_ROSE
	grabber_area.set_corner_radius_all(6)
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
			var scale_y: float = float(LOGICAL_HEIGHT) / float(win_size.y)
			var scale_x: float = float(LOGICAL_WIDTH) / float(win_size.x)
			top_extra = int(round(float(safe.position.y) * scale_y))
			left_extra = int(round(float(safe.position.x) * scale_x))
			right_extra = int(round(float(win_size.x - (safe.position.x + safe.size.x)) * scale_x))
			bottom_extra = int(round(float(win_size.y - (safe.position.y + safe.size.y)) * scale_y))

	margin_container.add_theme_constant_override("margin_top", base_padding + maxi(0, top_extra))
	margin_container.add_theme_constant_override("margin_bottom", base_padding + maxi(0, bottom_extra))
	margin_container.add_theme_constant_override("margin_left", base_padding + maxi(0, left_extra))
	margin_container.add_theme_constant_override("margin_right", base_padding + maxi(0, right_extra))
