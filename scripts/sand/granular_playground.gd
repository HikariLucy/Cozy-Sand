class_name GranularPlayground
extends Control

## M0.3 — Granular Physics Technical Playground.
## Validates cellular-automaton sand, slow controlled outlet flow, speed/pause/reset, and perf metrics.

const MAIN_SCENE_PATH: String = "res://scenes/main/main.tscn"
const DEFAULT_SEED: int = 2026001

const PRESETS: Array[Dictionary] = [
	{"label": "120×120 (~10k)", "w": 120, "h": 120, "drain": 12},
	{"label": "190×190 (~25k)", "w": 190, "h": 190, "drain": 20},
	{"label": "260×260 (~50k)", "w": 260, "h": 260, "drain": 30},
	{"label": "370×370 (~100k)", "w": 370, "h": 370, "drain": 44},
]

var sim: SandSimulation = null
var renderer: SandRenderer = null
var current_preset_idx: int = 0

var _margin: MarginContainer = null
var _sand_view: TextureRect = null
var _perf_overlay: PerfOverlay = null
var _btn_gate: Button = null
var _btn_pause: Button = null
var _speed_slider: HSlider = null
var _speed_label: Label = null
var _drain_slider: HSlider = null
var _drain_label: Label = null
var _preset_buttons: Array[Button] = []


func _ready() -> void:
	theme = AppConfig.build_cozy_theme()
	renderer = SandRenderer.new()
	_build_ui()
	AppConfig.apply_safe_area_margins(_margin, 14)
	load_preset(0)


func _build_ui() -> void:
	var bg: ColorRect = ColorRect.new()
	bg.color = AppConfig.BG_CREAM
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	_margin = MarginContainer.new()
	_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_margin)

	var root_vbox: VBoxContainer = VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 10)
	_margin.add_child(root_vbox)

	# Top navigation header
	var top_bar: HBoxContainer = HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 10)
	root_vbox.add_child(top_bar)

	var btn_back: Button = Button.new()
	btn_back.text = "← Menú"
	btn_back.pressed.connect(_on_back_pressed)
	top_bar.add_child(btn_back)

	var title: Label = Label.new()
	title.text = "M0.3 — Granular Playground"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 22)
	top_bar.add_child(title)

	# Resolution preset selector
	var preset_row: HBoxContainer = HBoxContainer.new()
	preset_row.add_theme_constant_override("separation", 6)
	root_vbox.add_child(preset_row)

	for i: int in range(PRESETS.size()):
		var p_btn: Button = Button.new()
		p_btn.text = str(PRESETS[i]["label"])
		p_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p_btn.add_theme_font_size_override("font_size", 13)
		var idx_copy: int = i
		p_btn.pressed.connect(func() -> void: load_preset(idx_copy))
		preset_row.add_child(p_btn)
		_preset_buttons.append(p_btn)

	# Framed sand canvas
	var frame_panel: PanelContainer = PanelContainer.new()
	frame_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame_panel.add_theme_stylebox_override(
		"panel",
		AppConfig.make_panel_style(Color("#FFF8F0"), AppConfig.BORDER_COCOA, 20, 4, 10)
	)
	root_vbox.add_child(frame_panel)

	var aspect: AspectRatioContainer = AspectRatioContainer.new()
	aspect.ratio = 1.0
	aspect.stretch_mode = AspectRatioContainer.STRETCH_FIT
	aspect.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	aspect.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame_panel.add_child(aspect)

	_sand_view = TextureRect.new()
	_sand_view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sand_view.stretch_mode = TextureRect.STRETCH_SCALE
	_sand_view.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	aspect.add_child(_sand_view)

	# Controls panel
	var ctrl_panel: PanelContainer = PanelContainer.new()
	root_vbox.add_child(ctrl_panel)

	var ctrl_vbox: VBoxContainer = VBoxContainer.new()
	ctrl_vbox.add_theme_constant_override("separation", 8)
	ctrl_panel.add_child(ctrl_vbox)

	var action_row: HBoxContainer = HBoxContainer.new()
	action_row.add_theme_constant_override("separation", 8)
	ctrl_vbox.add_child(action_row)

	_btn_gate = Button.new()
	_btn_gate.text = "Abrir Compuerta"
	_btn_gate.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_gate.pressed.connect(_on_toggle_gate)
	action_row.add_child(_btn_gate)

	_btn_pause = Button.new()
	_btn_pause.text = "Pausar"
	_btn_pause.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_pause.pressed.connect(_on_toggle_pause)
	action_row.add_child(_btn_pause)

	var btn_reset: Button = Button.new()
	btn_reset.text = "Reiniciar"
	btn_reset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_reset.pressed.connect(_on_reset)
	action_row.add_child(btn_reset)

	# Speed slider row
	var speed_row: HBoxContainer = HBoxContainer.new()
	speed_row.add_theme_constant_override("separation", 10)
	ctrl_vbox.add_child(speed_row)

	_speed_label = Label.new()
	_speed_label.text = "Velocidad: 1.00x"
	_speed_label.custom_minimum_size = Vector2(170, 0)
	_speed_label.add_theme_font_size_override("font_size", 15)
	speed_row.add_child(_speed_label)

	_speed_slider = HSlider.new()
	_speed_slider.min_value = 0.25
	_speed_slider.max_value = 2.5
	_speed_slider.step = 0.05
	_speed_slider.value = 1.0
	_speed_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_speed_slider.value_changed.connect(_on_speed_changed)
	speed_row.add_child(_speed_slider)

	# Drain rate slider row
	var drain_row: HBoxContainer = HBoxContainer.new()
	drain_row.add_theme_constant_override("separation", 10)
	ctrl_vbox.add_child(drain_row)

	_drain_label = Label.new()
	_drain_label.text = "Caudal: 12 / tick"
	_drain_label.custom_minimum_size = Vector2(170, 0)
	_drain_label.add_theme_font_size_override("font_size", 15)
	drain_row.add_child(_drain_label)

	_drain_slider = HSlider.new()
	_drain_slider.min_value = 2
	_drain_slider.max_value = 60
	_drain_slider.step = 2
	_drain_slider.value = 12
	_drain_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_drain_slider.value_changed.connect(_on_drain_changed)
	drain_row.add_child(_drain_slider)

	# Performance overlay
	_perf_overlay = PerfOverlay.new()
	root_vbox.add_child(_perf_overlay)


func load_preset(index: int) -> void:
	current_preset_idx = clampi(index, 0, PRESETS.size() - 1)
	var preset: Dictionary = PRESETS[current_preset_idx]
	var w: int = int(preset["w"])
	var h: int = int(preset["h"])
	var drain: int = int(preset["drain"])

	sim = SandSimulation.new(w, h, DEFAULT_SEED)
	SandArtworkGenerator.populate_pastel_sundae(sim, DEFAULT_SEED)
	sim.drain_rate_per_tick = drain
	sim.set_speed_scale(float(_speed_slider.value))
	_drain_slider.value = float(drain)
	_drain_label.text = "Caudal: %d / tick" % drain
	_update_gate_button()
	_update_pause_button()
	_highlight_preset_buttons()

	_sand_view.texture = renderer.sync_from_simulation(sim, true)
	_perf_overlay.update_metrics(sim)


func _highlight_preset_buttons() -> void:
	for i: int in range(_preset_buttons.size()):
		var btn: Button = _preset_buttons[i]
		if i == current_preset_idx:
			btn.add_theme_stylebox_override("normal", AppConfig.make_button_style(AppConfig.ACCENT_LEMON, AppConfig.BORDER_COCOA, 12))
		else:
			btn.remove_theme_stylebox_override("normal")


func _process(delta: float) -> void:
	if sim == null:
		return
	sim.advance(delta, 4)
	_sand_view.texture = renderer.sync_from_simulation(sim, false)
	_perf_overlay.update_metrics(sim)


func _on_toggle_gate() -> void:
	if sim == null:
		return
	sim.set_outlet_open(not sim.outlet_open)
	_update_gate_button()


func _on_toggle_pause() -> void:
	if sim == null:
		return
	sim.set_paused(not sim.paused)
	_update_pause_button()


func _on_reset() -> void:
	load_preset(current_preset_idx)


func _on_speed_changed(val: float) -> void:
	_speed_label.text = "Velocidad: %.2fx" % val
	if sim != null:
		sim.set_speed_scale(val)


func _on_drain_changed(val: float) -> void:
	var rate: int = int(val)
	_drain_label.text = "Caudal: %d / tick" % rate
	if sim != null:
		sim.drain_rate_per_tick = rate


func _update_gate_button() -> void:
	if sim != null and sim.outlet_open:
		_btn_gate.text = "Cerrar Compuerta"
		_btn_gate.add_theme_stylebox_override("normal", AppConfig.make_button_style(AppConfig.ACCENT_MINT, AppConfig.BORDER_COCOA, 14))
	else:
		_btn_gate.text = "Abrir Compuerta"
		_btn_gate.add_theme_stylebox_override("normal", AppConfig.make_button_style(AppConfig.ACCENT_ROSE, AppConfig.BORDER_COCOA, 14))


func _update_pause_button() -> void:
	if sim != null and sim.paused:
		_btn_pause.text = "Reanudar"
		_btn_pause.add_theme_stylebox_override("normal", AppConfig.make_button_style(AppConfig.ACCENT_SKY, AppConfig.BORDER_COCOA, 14))
	else:
		_btn_pause.text = "Pausar"
		_btn_pause.remove_theme_stylebox_override("normal")


func _on_back_pressed() -> void:
	get_tree().change_scene_to_file(MAIN_SCENE_PATH)
