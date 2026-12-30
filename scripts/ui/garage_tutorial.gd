class_name GarageTutorial
extends PanelContainer

## Cozy Sand — Friendly Non-Blocking Interactive Tutorial Banner for Garage Challenge (M9 Phase A/E).
## Guides Camila seamlessly on G001 (and milestone mechanics on G031 obstacles / G054 7x7)
## without blocking board drag gestures or forcing slow modal walls!

signal dismissed()

var _title_lbl: Label = null
var _body_lbl: Label = null
var _ok_btn: Button = null


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color("#FFF7E8", 0.96)
	sb.border_color = Color("#E52B50")
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(18)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	add_theme_stylebox_override("panel", sb)

	var hb: HBoxContainer = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	add_child(hb)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 2)
	hb.add_child(vb)

	_title_lbl = Label.new()
	_title_lbl.add_theme_font_override("font", AppConfig.get_display_font())
	_title_lbl.add_theme_font_size_override("font_size", 16)
	_title_lbl.add_theme_color_override("font_color", Color("#C21C40"))
	vb.add_child(_title_lbl)

	_body_lbl = Label.new()
	_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body_lbl.add_theme_font_override("font", AppConfig.get_ui_font())
	_body_lbl.add_theme_font_size_override("font_size", 14)
	_body_lbl.add_theme_color_override("font_color", Color("#4D3020"))
	vb.add_child(_body_lbl)

	_ok_btn = CozyCraftWidgets.make_candy_button("¡Entendido!", Color("#28BA68"), 118, 42, 15)
	_ok_btn.pressed.connect(func() -> void:
		visible = false
		emit_signal("dismissed")
	)
	hb.add_child(_ok_btn)


func show_for_level(level: GarageLevelData, show_intro: bool) -> void:
	if level == null:
		visible = false
		return
	if level.number == 1 and show_intro:
		_title_lbl.text = "¡Bienvenida a El Garaje de Camila!"
		_body_lbl.text = "Arrastra el auto azul hacia abajo con el dedo y luego lleva el auto rojo cereza de Camila hacia la salida. Cada arrastre cuenta como 1 movimiento."
		visible = true
	elif level.tutorial_hint != "":
		_title_lbl.text = "Consejo de Camila · %s" % level.id
		_body_lbl.text = level.tutorial_hint
		visible = true
	else:
		visible = false
