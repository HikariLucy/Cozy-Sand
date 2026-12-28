class_name MainMenu
extends Control

## M0 Main Entry Scene — Launcher for Technical Playgrounds.

const GRANULAR_SCENE: String = "res://scenes/playground/granular_playground.tscn"
const VEHICLE_SCENE: String = "res://scenes/playground/vehicle_playground.tscn"
const COMBINED_SCENE: String = "res://scenes/playground/combined_playground.tscn"

var _margin: MarginContainer = null


func _ready() -> void:
	theme = AppConfig.build_cozy_theme()
	_build_ui()
	AppConfig.apply_safe_area_margins(_margin, 24)


func _build_ui() -> void:
	var bg: ColorRect = ColorRect.new()
	bg.color = AppConfig.BG_CREAM
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	_margin = MarginContainer.new()
	_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_margin)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 18)
	_margin.add_child(vbox)

	# Title card
	var hero_card: PanelContainer = PanelContainer.new()
	hero_card.add_theme_stylebox_override(
		"panel",
		AppConfig.make_panel_style(AppConfig.SURFACE_CARD, AppConfig.BORDER_COCOA, 24, 3, 24)
	)
	vbox.add_child(hero_card)

	var hero_vbox: VBoxContainer = VBoxContainer.new()
	hero_vbox.add_theme_constant_override("separation", 8)
	hero_card.add_child(hero_vbox)

	var badge: Label = Label.new()
	badge.text = "HITO M0 — FOUNDATION & TECHNICAL PLAYGROUND"
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.add_theme_font_size_override("font_size", 14)
	badge.add_theme_color_override("font_color", AppConfig.TEXT_MUTED)
	hero_vbox.add_child(badge)

	var title: Label = Label.new()
	title.text = "Cozy Sand"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 46)
	hero_vbox.add_child(title)

	var subtitle: Label = Label.new()
	subtitle.text = "Laboratorio técnico de física granular 2D y vehículos 3D en cámara ortográfica.\nOffline • Sin anuncios • Godot 4"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle.add_theme_font_size_override("font_size", 16)
	subtitle.add_theme_color_override("font_color", AppConfig.TEXT_MUTED)
	hero_vbox.add_child(subtitle)

	# Pastel swatch bar
	var swatches: HBoxContainer = HBoxContainer.new()
	swatches.alignment = BoxContainer.ALIGNMENT_CENTER
	swatches.add_theme_constant_override("separation", 10)
	hero_vbox.add_child(swatches)
	for cid: int in [
		AppConfig.COLOR_STRAWBERRY,
		AppConfig.COLOR_SKY,
		AppConfig.COLOR_LEMON,
		AppConfig.COLOR_MINT,
		AppConfig.COLOR_LAVENDER,
		AppConfig.COLOR_PEACH,
	]:
		var dot: Panel = Panel.new()
		dot.custom_minimum_size = Vector2(28, 12)
		dot.add_theme_stylebox_override(
			"panel",
			AppConfig.make_panel_style(AppConfig.get_color_by_id(cid), AppConfig.BORDER_COCOA, 6, 1, 0)
		)
		swatches.add_child(dot)

	# Playground launcher buttons
	_add_launch_button(
		vbox,
		"M0.3 — Granular Physics Playground",
		"Ilustración pastel, compuerta controlada, velocidad regulable y métricas.",
		AppConfig.ACCENT_ROSE,
		GRANULAR_SCENE
	)
	_add_launch_button(
		vbox,
		"M0.4 — Vehicle 3D Playground",
		"Auto, minibús y bus 3D en cámara ortográfica con bloqueos y flechas.",
		AppConfig.ACCENT_SKY,
		VEHICLE_SCENE
	)
	_add_launch_button(
		vbox,
		"Vista Combinada 2D + 3D (Vertical 720×1280)",
		"Arena 2D arriba, maqueta de 5 espacios en medio, parking 3D abajo.",
		AppConfig.ACCENT_MINT,
		COMBINED_SCENE
	)

	# Footer info
	var info: Dictionary = Engine.get_version_info()
	var ver_str: String = "Godot %d.%d.%d-%s | 720×1280 Portrait | gl_compatibility" % [
		int(info.get("major", 4)),
		int(info.get("minor", 0)),
		int(info.get("patch", 0)),
		str(info.get("status", "stable")),
	]
	var footer: Label = Label.new()
	footer.text = ver_str
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer.add_theme_font_size_override("font_size", 14)
	footer.add_theme_color_override("font_color", AppConfig.TEXT_MUTED)
	vbox.add_child(footer)


func _add_launch_button(
	parent: VBoxContainer,
	heading: String,
	desc: String,
	accent: Color,
	scene_path: String
) -> void:
	var btn: Button = Button.new()
	btn.custom_minimum_size = Vector2(0, 92)
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.text = "%s\n%s" % [heading, desc]
	btn.add_theme_font_size_override("font_size", 17)
	btn.add_theme_stylebox_override("normal", AppConfig.make_button_style(accent.lightened(0.42), accent.darkened(0.15), 18))
	btn.add_theme_stylebox_override("hover", AppConfig.make_button_style(accent.lightened(0.28), accent.darkened(0.22), 18))
	btn.add_theme_stylebox_override("pressed", AppConfig.make_button_style(accent.lightened(0.15), accent.darkened(0.30), 18))
	btn.pressed.connect(func() -> void: get_tree().change_scene_to_file(scene_path))
	parent.add_child(btn)
