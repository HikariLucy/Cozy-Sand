class_name GranularPlayground
extends Control

## M1.5 — Granular Physics & Selective Collection Visual Playground.
## Features:
## - Selector for 3 original particle artworks (Cupcake Pastel, Flor con Hojas, Gatito Dormido).
## - 5 test collectors with colors, capacities, individual toggles, fill bars, and live status.
## - Decorative grain streams flowing visually from extracted bottom pixels into matching collectors.
## - Slow / Normal / Fast presets + independent speed, gravity, and flow controls.
## - Live comparison toggle between M1 (Dirty Chunks + GPU Dual-R8 Shader) and M0 (Full Scan + CPU RGBA8).
## - Hideable diagnostic PerfOverlay so the artwork & collection remain the visual focus.

const MAIN_SCENE_PATH: String = "res://scenes/main/main.tscn"
const DEFAULT_SEED: int = 2026101

const GRID_PRESETS: Array[Dictionary] = [
	{"label": "128×128", "w": 128, "h": 128, "cap_scale": 1.0, "flow": 8},
	{"label": "192×192", "w": 192, "h": 192, "cap_scale": 2.25, "flow": 14},
	{"label": "256×256", "w": 256, "h": 256, "cap_scale": 4.0, "flow": 22},
]

const SPEED_PRESETS: Array[Dictionary] = [
	{"label": "Lenta", "speed": 0.45, "gravity": 0.70},
	{"label": "Normal", "speed": 1.00, "gravity": 1.00},
	{"label": "Rápida", "speed": 1.85, "gravity": 1.25},
]


class StreamOverlay extends Control:
	## Purely decorative visual droplets arcing from extracted sand pixels into collector slots.
	## Does not affect simulation state or collector capacities.
	const MAX_DROPLETS: int = 220
	var droplets: Array[Dictionary] = []

	func spawn_droplet(start_pos: Vector2, end_pos: Vector2, color: Color) -> void:
		if droplets.size() >= MAX_DROPLETS:
			droplets.pop_front()
		droplets.append({
			"p0": start_pos,
			"p1": end_pos,
			"ctrl": Vector2((start_pos.x + end_pos.x) * 0.5, minf(start_pos.y, end_pos.y) + 28.0),
			"t": 0.0,
			"dur": randf_range(0.22, 0.36),
			"col": color,
			"r": randf_range(2.6, 4.2),
		})

	func clear_droplets() -> void:
		droplets.clear()
		queue_redraw()

	func step_droplets(delta: float) -> void:
		if droplets.is_empty():
			return
		var i: int = droplets.size() - 1
		while i >= 0:
			var d: Dictionary = droplets[i]
			d["t"] = float(d["t"]) + delta / float(d["dur"])
			if float(d["t"]) >= 1.0:
				droplets.remove_at(i)
			i -= 1
		queue_redraw()

	func _draw() -> void:
		for d: Dictionary in droplets:
			var t: float = clampf(float(d["t"]), 0.0, 1.0)
			var omt: float = 1.0 - t
			var p0: Vector2 = d["p0"]
			var ctrl: Vector2 = d["ctrl"]
			var p1: Vector2 = d["p1"]
			var pos: Vector2 = p0 * (omt * omt) + ctrl * (2.0 * omt * t) + p1 * (t * t)
			var col: Color = d["col"]
			col.a = 1.0 - (t * t * 0.25)
			var r: float = float(d["r"]) * (1.0 - 0.2 * t)
			draw_circle(pos, r + 0.8, Color(0.29, 0.23, 0.20, 0.22))
			draw_circle(pos, r, col)


var sim: SandSimulation = null
var renderer: SandRenderer = null
var collectors: Array[SandCollector] = []

var current_artwork_key: String = SandArtworkGenerator.ARTWORK_CUPCAKE
var current_grid_idx: int = 0
var current_speed_idx: int = 1
var m1_mode_enabled: bool = true
var hud_visible: bool = false
var flow_per_collector: int = 8

var _margin: MarginContainer = null
var _sand_view: TextureRect = null
var _stream_overlay: StreamOverlay = null
var _perf_overlay: PerfOverlay = null
var _btn_hud: Button = null
var _btn_mode: Button = null
var _btn_pause: Button = null
var _artwork_buttons: Dictionary = {}
var _grid_buttons: Array[Button] = []
var _speed_buttons: Array[Button] = []
var _collector_cards: Array[Dictionary] = []
var _collectors_row: HBoxContainer = null
var _speed_slider: HSlider = null
var _speed_label: Label = null
var _gravity_slider: HSlider = null
var _gravity_label: Label = null
var _flow_slider: HSlider = null
var _flow_label: Label = null


func _ready() -> void:
	theme = AppConfig.build_cozy_theme()
	renderer = SandRenderer.new(SandRenderer.RenderMode.GPU_DUAL_R8)
	renderer.show_outlet_gate = false
	_build_ui()
	AppConfig.apply_safe_area_margins(_margin, 12)
	load_artwork(SandArtworkGenerator.ARTWORK_CUPCAKE)


func _build_ui() -> void:
	var bg: ColorRect = ColorRect.new()
	bg.color = AppConfig.BG_CREAM
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	_margin = MarginContainer.new()
	_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_margin)

	var root_vbox: VBoxContainer = VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 8)
	_margin.add_child(root_vbox)

	# 1. Top bar: Back | Title | Engine Mode (M1/M0) | HUD toggle
	var top_bar: HBoxContainer = HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 6)
	root_vbox.add_child(top_bar)

	var btn_back: Button = Button.new()
	btn_back.text = "← Menú"
	btn_back.add_theme_font_size_override("font_size", 14)
	btn_back.pressed.connect(func() -> void: get_tree().change_scene_to_file(MAIN_SCENE_PATH))
	top_bar.add_child(btn_back)

	var title: Label = Label.new()
	title.text = "M1 — Laboratorio Granular"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 18)
	top_bar.add_child(title)

	_btn_mode = Button.new()
	_btn_mode.text = "M1 GPU"
	_btn_mode.add_theme_font_size_override("font_size", 13)
	_btn_mode.pressed.connect(_on_toggle_engine_mode)
	top_bar.add_child(_btn_mode)

	_btn_hud = Button.new()
	_btn_hud.text = "HUD +"
	_btn_hud.add_theme_font_size_override("font_size", 13)
	_btn_hud.pressed.connect(_on_toggle_hud)
	top_bar.add_child(_btn_hud)

	# 2. Artwork selector row (3 original illustrations) + Grid size selector
	var art_row: HBoxContainer = HBoxContainer.new()
	art_row.add_theme_constant_override("separation", 6)
	root_vbox.add_child(art_row)

	for item: Dictionary in SandArtworkGenerator.get_m1_artwork_catalog():
		var key: String = str(item["key"])
		var btn: Button = Button.new()
		btn.text = str(item["label"])
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.add_theme_font_size_override("font_size", 13)
		btn.pressed.connect(func() -> void: load_artwork(key))
		art_row.add_child(btn)
		_artwork_buttons[key] = btn

	for gi: int in range(GRID_PRESETS.size()):
		var gbtn: Button = Button.new()
		gbtn.text = str(GRID_PRESETS[gi]["label"])
		gbtn.add_theme_font_size_override("font_size", 12)
		var g_idx: int = gi
		gbtn.pressed.connect(func() -> void: _on_select_grid(g_idx))
		art_row.add_child(gbtn)
		_grid_buttons.append(gbtn)

	# 3. Framed sand illustration (primary visual centerpiece)
	var frame_panel: PanelContainer = PanelContainer.new()
	frame_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame_panel.size_flags_stretch_ratio = 1.45
	frame_panel.add_theme_stylebox_override(
		"panel",
		AppConfig.make_panel_style(Color("#FFF8F0"), AppConfig.BORDER_COCOA, 20, 4, 8)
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

	# 4. Five selective color test collectors tray (with fill bars & ON/OFF toggles)
	var col_panel: PanelContainer = PanelContainer.new()
	col_panel.add_theme_stylebox_override(
		"panel",
		AppConfig.make_panel_style(Color("#F3E8DA"), AppConfig.BORDER_COCOA, 16, 2, 8)
	)
	root_vbox.add_child(col_panel)

	var col_vbox: VBoxContainer = VBoxContainer.new()
	col_vbox.add_theme_constant_override("separation", 6)
	col_panel.add_child(col_vbox)

	var col_hint: Label = Label.new()
	col_hint.text = "Recolectores de prueba (toca cada uno para activar / desactivar extracción selectiva):"
	col_hint.add_theme_font_size_override("font_size", 13)
	col_hint.add_theme_color_override("font_color", AppConfig.TEXT_MUTED)
	col_vbox.add_child(col_hint)

	_collectors_row = HBoxContainer.new()
	_collectors_row.add_theme_constant_override("separation", 6)
	col_vbox.add_child(_collectors_row)

	# 5. Compact playback & physics controls card
	var ctrl_panel: PanelContainer = PanelContainer.new()
	ctrl_panel.add_theme_stylebox_override(
		"panel",
		AppConfig.make_panel_style(AppConfig.SURFACE_CARD, AppConfig.BORDER_COCOA, 16, 2, 8)
	)
	root_vbox.add_child(ctrl_panel)

	var ctrl_vbox: VBoxContainer = VBoxContainer.new()
	ctrl_vbox.add_theme_constant_override("separation", 6)
	ctrl_panel.add_child(ctrl_vbox)

	var btn_row: HBoxContainer = HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 6)
	ctrl_vbox.add_child(btn_row)

	_btn_pause = Button.new()
	_btn_pause.text = "Pausar"
	_btn_pause.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_pause.add_theme_font_size_override("font_size", 14)
	_btn_pause.pressed.connect(_on_toggle_pause)
	btn_row.add_child(_btn_pause)

	var btn_reset: Button = Button.new()
	btn_reset.text = "Reiniciar"
	btn_reset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_reset.add_theme_font_size_override("font_size", 14)
	btn_reset.pressed.connect(reset_current)
	btn_row.add_child(btn_reset)

	for si: int in range(SPEED_PRESETS.size()):
		var sbtn: Button = Button.new()
		sbtn.text = str(SPEED_PRESETS[si]["label"])
		sbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sbtn.add_theme_font_size_override("font_size", 13)
		var s_idx: int = si
		sbtn.pressed.connect(func() -> void: apply_speed_preset(s_idx))
		btn_row.add_child(sbtn)
		_speed_buttons.append(sbtn)

	# Fine-grained independent sliders: Speed | Gravity | Flow
	var sliders_grid: GridContainer = GridContainer.new()
	sliders_grid.columns = 2
	sliders_grid.add_theme_constant_override("h_separation", 10)
	sliders_grid.add_theme_constant_override("v_separation", 4)
	ctrl_vbox.add_child(sliders_grid)

	_speed_label = _make_slider_label("Vel. Sim: 1.00x")
	sliders_grid.add_child(_speed_label)
	_speed_slider = _make_slider(0.25, 2.5, 0.05, 1.0, _on_speed_slider_changed)
	sliders_grid.add_child(_speed_slider)

	_gravity_label = _make_slider_label("Gravedad: 1.00x")
	sliders_grid.add_child(_gravity_label)
	_gravity_slider = _make_slider(0.30, 1.60, 0.05, 1.0, _on_gravity_slider_changed)
	sliders_grid.add_child(_gravity_slider)

	_flow_label = _make_slider_label("Caudal: 8 / tick")
	sliders_grid.add_child(_flow_label)
	_flow_slider = _make_slider(2.0, 28.0, 1.0, 8.0, _on_flow_slider_changed)
	sliders_grid.add_child(_flow_slider)

	# 6. Hideable performance overlay (hidden by default so artwork dominates!)
	_perf_overlay = PerfOverlay.new()
	_perf_overlay.visible = hud_visible
	root_vbox.add_child(_perf_overlay)

	# 7. Full-screen mouse-pass decorative grain stream overlay
	_stream_overlay = StreamOverlay.new()
	_stream_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stream_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_stream_overlay)


func _make_slider_label(text_val: String) -> Label:
	var lbl: Label = Label.new()
	lbl.text = text_val
	lbl.custom_minimum_size = Vector2(145, 0)
	lbl.add_theme_font_size_override("font_size", 13)
	return lbl


func _make_slider(min_v: float, max_v: float, step_v: float, init_v: float, cb: Callable) -> HSlider:
	var s: HSlider = HSlider.new()
	s.min_value = min_v
	s.max_value = max_v
	s.step = step_v
	s.value = init_v
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.value_changed.connect(cb)
	return s


func _get_collector_specs_for_artwork(key: String) -> Array[Dictionary]:
	match key:
		SandArtworkGenerator.ARTWORK_FLOWER:
			return [
				{"id": "slot_1", "color": AppConfig.COLOR_PEACH, "cap": 1500},
				{"id": "slot_2", "color": AppConfig.COLOR_MINT, "cap": 2400},
				{"id": "slot_3", "color": AppConfig.COLOR_SKY, "cap": 2000},
				{"id": "slot_4", "color": AppConfig.COLOR_STRAWBERRY, "cap": 1500},
				{"id": "slot_5", "color": AppConfig.COLOR_LEMON, "cap": 1300},
			]
		SandArtworkGenerator.ARTWORK_KITTY:
			return [
				{"id": "slot_1", "color": AppConfig.COLOR_MINT, "cap": 2000},
				{"id": "slot_2", "color": AppConfig.COLOR_SKY, "cap": 1500},
				{"id": "slot_3", "color": AppConfig.COLOR_PEACH, "cap": 2200},
				{"id": "slot_4", "color": AppConfig.COLOR_STRAWBERRY, "cap": 800},
				{"id": "slot_5", "color": AppConfig.COLOR_LAVENDER, "cap": 2200},
			]
		_:
			# Cupcake Pastel
			return [
				{"id": "slot_1", "color": AppConfig.COLOR_MINT, "cap": 1700},
				{"id": "slot_2", "color": AppConfig.COLOR_PEACH, "cap": 1600},
				{"id": "slot_3", "color": AppConfig.COLOR_LEMON, "cap": 1700},
				{"id": "slot_4", "color": AppConfig.COLOR_STRAWBERRY, "cap": 1800},
				{"id": "slot_5", "color": AppConfig.COLOR_LAVENDER, "cap": 1600},
			]


func load_artwork(key: String) -> void:
	current_artwork_key = key
	var gpreset: Dictionary = GRID_PRESETS[current_grid_idx]
	var w: int = int(gpreset["w"])
	var h: int = int(gpreset["h"])
	var cap_scale: float = float(gpreset["cap_scale"])
	flow_per_collector = int(gpreset["flow"])

	sim = SandSimulation.new(w, h, DEFAULT_SEED)
	sim.use_dirty_chunks = m1_mode_enabled
	SandArtworkGenerator.populate_by_key(sim, current_artwork_key, DEFAULT_SEED)

	# Configure 5 selective collectors across the wide corner-free bottom floor (y = h - 3)
	collectors.clear()
	var specs: Array[Dictionary] = _get_collector_specs_for_artwork(current_artwork_key)
	var inner_lo: int = 2
	var inner_hi: int = w - 3
	var inner_w: float = float(inner_hi - inner_lo)
	for i: int in range(specs.size()):
		var sp: Dictionary = specs[i]
		var pref_x: int = inner_lo + int(round(((float(i) + 0.5) / float(specs.size())) * inner_w))
		var scaled_cap: int = maxi(100, int(round(float(sp["cap"]) * cap_scale)))
		var col: SandCollector = SandCollector.new(
			str(sp["id"]),
			int(sp["color"]),
			scaled_cap,
			flow_per_collector,
			inner_lo,
			inner_hi,
			h - 3,
			pref_x
		)
		collectors.append(col)
	sim.set_collectors(collectors)

	_rebuild_collector_cards()
	_flow_slider.set_value_no_signal(float(flow_per_collector))
	_flow_label.text = "Caudal: %d / tick" % flow_per_collector
	apply_speed_preset(current_speed_idx)
	_stream_overlay.clear_droplets()
	_update_pause_button()
	_update_mode_button()
	_highlight_selectors()

	renderer.apply_to_texture_rect(_sand_view, sim, true)
	_perf_overlay.update_metrics(sim, renderer)


func _rebuild_collector_cards() -> void:
	for child: Node in _collectors_row.get_children():
		child.queue_free()
	_collector_cards.clear()

	for i: int in range(collectors.size()):
		var col: SandCollector = collectors[i]
		var base_c: Color = AppConfig.get_color_by_id(col.color_id)

		var card: PanelContainer = PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override(
			"panel",
			AppConfig.make_panel_style(AppConfig.SURFACE_CARD, AppConfig.BORDER_COCOA, 12, 2, 6)
		)
		_collectors_row.add_child(card)

		var vbox: VBoxContainer = VBoxContainer.new()
		vbox.add_theme_constant_override("separation", 4)
		card.add_child(vbox)

		var toggle_btn: Button = Button.new()
		toggle_btn.text = "%s\nOFF" % AppConfig.get_color_name(col.color_id)
		toggle_btn.add_theme_font_size_override("font_size", 12)
		toggle_btn.custom_minimum_size = Vector2(0, 44)
		toggle_btn.add_theme_stylebox_override(
			"normal",
			AppConfig.make_button_style(base_c.lightened(0.35), base_c.darkened(0.15), 10)
		)
		var idx_copy: int = i
		toggle_btn.pressed.connect(func() -> void: toggle_collector(idx_copy))
		vbox.add_child(toggle_btn)

		var bar: ProgressBar = ProgressBar.new()
		bar.min_value = 0.0
		bar.max_value = float(col.max_capacity)
		bar.value = 0.0
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(0, 12)
		var fill_style: StyleBoxFlat = StyleBoxFlat.new()
		fill_style.bg_color = base_c
		fill_style.set_corner_radius_all(5)
		var bg_style: StyleBoxFlat = StyleBoxFlat.new()
		bg_style.bg_color = Color("#EDE2D4")
		bg_style.set_corner_radius_all(5)
		bar.add_theme_stylebox_override("fill", fill_style)
		bar.add_theme_stylebox_override("background", bg_style)
		vbox.add_child(bar)

		var count_lbl: Label = Label.new()
		count_lbl.text = "0/%d" % col.max_capacity
		count_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		count_lbl.add_theme_font_size_override("font_size", 11)
		vbox.add_child(count_lbl)

		var state_lbl: Label = Label.new()
		state_lbl.text = "Inactivo"
		state_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		state_lbl.add_theme_font_size_override("font_size", 11)
		state_lbl.add_theme_color_override("font_color", AppConfig.TEXT_MUTED)
		vbox.add_child(state_lbl)

		_collector_cards.append({
			"card": card,
			"btn": toggle_btn,
			"bar": bar,
			"count_lbl": count_lbl,
			"state_lbl": state_lbl,
			"last_mode": -1,
			"last_count": -1,
			"last_state": -1,
			"style_btn_off": AppConfig.make_button_style(base_c.lightened(0.40), AppConfig.BORDER_COCOA, 10),
			"style_btn_on": AppConfig.make_button_style(base_c, AppConfig.TEXT_DARK, 10),
			"style_btn_full": AppConfig.make_button_style(base_c.darkened(0.05), AppConfig.TEXT_DARK, 10),
			"style_card_off": AppConfig.make_panel_style(AppConfig.SURFACE_CARD, AppConfig.BORDER_COCOA, 12, 2, 6),
			"style_card_on": AppConfig.make_panel_style(Color("#FFFDF9"), base_c.darkened(0.25), 12, 3, 6),
			"style_card_full": AppConfig.make_panel_style(Color("#F0F7F4"), AppConfig.ACCENT_MINT, 12, 2, 6),
		})


func toggle_collector(index: int) -> void:
	if index < 0 or index >= collectors.size():
		return
	var col: SandCollector = collectors[index]
	if col.is_full():
		return
	set_collector_active(index, not col.active)


func set_collector_active(index: int, is_active: bool) -> void:
	if index < 0 or index >= collectors.size():
		return
	var col: SandCollector = collectors[index]
	col.active = is_active
	if not is_active and not col.is_full():
		col.state = SandCollector.CollectorState.INACTIVE
	_refresh_collector_cards()


func _refresh_collector_cards() -> void:
	for i: int in range(mini(collectors.size(), _collector_cards.size())):
		var col: SandCollector = collectors[i]
		var ui: Dictionary = _collector_cards[i]
		var mode_key: int = 2 if col.is_full() else (1 if col.active else 0)
		if int(ui["last_mode"]) != mode_key:
			ui["last_mode"] = mode_key
			var card: PanelContainer = ui["card"]
			var btn: Button = ui["btn"]
			var tag: String = "LLENO" if mode_key == 2 else ("ON" if mode_key == 1 else "OFF")
			btn.text = "%s\n%s" % [AppConfig.get_color_name(col.color_id), tag]
			if mode_key == 2:
				btn.add_theme_stylebox_override("normal", ui["style_btn_full"])
				card.add_theme_stylebox_override("panel", ui["style_card_full"])
			elif mode_key == 1:
				btn.add_theme_stylebox_override("normal", ui["style_btn_on"])
				card.add_theme_stylebox_override("panel", ui["style_card_on"])
			else:
				btn.add_theme_stylebox_override("normal", ui["style_btn_off"])
				card.add_theme_stylebox_override("panel", ui["style_card_off"])

		if int(ui["last_count"]) != col.collected_count:
			ui["last_count"] = col.collected_count
			var bar: ProgressBar = ui["bar"]
			var count_lbl: Label = ui["count_lbl"]
			bar.max_value = float(col.max_capacity)
			bar.value = float(col.collected_count)
			count_lbl.text = "%d/%d" % [col.collected_count, col.max_capacity]

		if int(ui["last_state"]) != int(col.state):
			ui["last_state"] = int(col.state)
			var state_lbl: Label = ui["state_lbl"]
			state_lbl.text = col.get_state_label()


func _process(delta: float) -> void:
	if sim == null:
		return
	var steps: int = sim.advance(delta, 4)
	if steps > 0 and not sim.last_extraction_events.is_empty():
		_spawn_visual_streams()
	_stream_overlay.step_droplets(delta)
	renderer.apply_to_texture_rect(_sand_view, sim, false)
	_refresh_collector_cards()
	if _perf_overlay.visible:
		_perf_overlay.update_metrics(sim, renderer)


func _spawn_visual_streams() -> void:
	if _sand_view == null or _collector_cards.is_empty():
		return
	var sand_rect: Rect2 = _sand_view.get_global_rect()
	if sand_rect.size.x <= 1.0 or sand_rect.size.y <= 1.0:
		return
	var overlay_origin: Vector2 = _stream_overlay.global_position
	var map_idx: Dictionary = {}
	for i: int in range(collectors.size()):
		map_idx[collectors[i].collector_id] = i

	# Sample up to 14 visual droplets per frame for crisp, lively stream without clutter
	var stride: int = maxi(1, sim.last_extraction_events.size() / 14)
	for ei: int in range(0, sim.last_extraction_events.size(), stride):
		var ev: Dictionary = sim.last_extraction_events[ei]
		var cid_str: String = str(ev["collector_id"])
		if not map_idx.has(cid_str):
			continue
		var slot_idx: int = int(map_idx[cid_str])
		var card: PanelContainer = _collector_cards[slot_idx]["card"]
		var card_rect: Rect2 = card.get_global_rect()
		var gx: float = (float(ev["x"]) + 0.5) / float(sim.width)
		var gy: float = (float(ev["y"]) + 0.5) / float(sim.height)
		var p_start: Vector2 = sand_rect.position + Vector2(gx * sand_rect.size.x, gy * sand_rect.size.y) - overlay_origin
		var p_end: Vector2 = Vector2(card_rect.position.x + card_rect.size.x * 0.5, card_rect.position.y + 8.0) - overlay_origin
		_stream_overlay.spawn_droplet(p_start, p_end, AppConfig.get_color_by_id(int(ev["color_id"])))


func apply_speed_preset(idx: int) -> void:
	current_speed_idx = clampi(idx, 0, SPEED_PRESETS.size() - 1)
	var sp: Dictionary = SPEED_PRESETS[current_speed_idx]
	var spd: float = float(sp["speed"])
	var grv: float = float(sp["gravity"])
	_speed_slider.set_value_no_signal(spd)
	_gravity_slider.set_value_no_signal(grv)
	_speed_label.text = "Vel. Sim: %.2fx" % spd
	_gravity_label.text = "Gravedad: %.2fx" % grv
	if sim != null:
		sim.set_speed_scale(spd)
		sim.set_gravity_rate(grv)
	_highlight_selectors()


func set_engine_mode_m1(use_m1: bool) -> void:
	m1_mode_enabled = use_m1
	if sim != null:
		sim.use_dirty_chunks = m1_mode_enabled
		if m1_mode_enabled:
			sim.wake_all_chunks()
	renderer.set_render_mode(SandRenderer.RenderMode.GPU_DUAL_R8 if m1_mode_enabled else SandRenderer.RenderMode.CPU_RGBA8)
	_update_mode_button()
	if sim != null:
		renderer.apply_to_texture_rect(_sand_view, sim, true)
		_perf_overlay.update_metrics(sim, renderer)


func set_hud_visible(vis: bool) -> void:
	hud_visible = vis
	_perf_overlay.visible = hud_visible
	_btn_hud.text = "HUD −" if hud_visible else "HUD +"
	if hud_visible and sim != null:
		_perf_overlay.update_metrics(sim, renderer)


func reset_current() -> void:
	load_artwork(current_artwork_key)


func _on_select_grid(idx: int) -> void:
	current_grid_idx = clampi(idx, 0, GRID_PRESETS.size() - 1)
	load_artwork(current_artwork_key)


func _on_toggle_engine_mode() -> void:
	set_engine_mode_m1(not m1_mode_enabled)


func _on_toggle_hud() -> void:
	set_hud_visible(not hud_visible)


func _on_toggle_pause() -> void:
	if sim == null:
		return
	sim.set_paused(not sim.paused)
	_update_pause_button()


func _on_speed_slider_changed(val: float) -> void:
	_speed_label.text = "Vel. Sim: %.2fx" % val
	if sim != null:
		sim.set_speed_scale(val)


func _on_gravity_slider_changed(val: float) -> void:
	_gravity_label.text = "Gravedad: %.2fx" % val
	if sim != null:
		sim.set_gravity_rate(val)


func _on_flow_slider_changed(val: float) -> void:
	flow_per_collector = int(val)
	_flow_label.text = "Caudal: %d / tick" % flow_per_collector
	for col: SandCollector in collectors:
		col.max_flow_per_tick = flow_per_collector


func _update_pause_button() -> void:
	if sim != null and sim.paused:
		_btn_pause.text = "Reanudar"
		_btn_pause.add_theme_stylebox_override("normal", AppConfig.make_button_style(AppConfig.ACCENT_SKY, AppConfig.BORDER_COCOA, 12))
	else:
		_btn_pause.text = "Pausar"
		_btn_pause.remove_theme_stylebox_override("normal")


func _update_mode_button() -> void:
	if m1_mode_enabled:
		_btn_mode.text = "M1 GPU"
		_btn_mode.add_theme_stylebox_override("normal", AppConfig.make_button_style(AppConfig.ACCENT_MINT, AppConfig.BORDER_COCOA, 12))
	else:
		_btn_mode.text = "M0 CPU"
		_btn_mode.add_theme_stylebox_override("normal", AppConfig.make_button_style(AppConfig.ACCENT_PEACH, AppConfig.BORDER_COCOA, 12))


func _highlight_selectors() -> void:
	for key: String in _artwork_buttons.keys():
		var btn: Button = _artwork_buttons[key]
		if key == current_artwork_key:
			btn.add_theme_stylebox_override("normal", AppConfig.make_button_style(AppConfig.ACCENT_ROSE.lightened(0.25), AppConfig.TEXT_DARK, 12))
		else:
			btn.remove_theme_stylebox_override("normal")

	for i: int in range(_grid_buttons.size()):
		var gbtn: Button = _grid_buttons[i]
		if i == current_grid_idx:
			gbtn.add_theme_stylebox_override("normal", AppConfig.make_button_style(AppConfig.ACCENT_LEMON, AppConfig.TEXT_DARK, 10))
		else:
			gbtn.remove_theme_stylebox_override("normal")

	for j: int in range(_speed_buttons.size()):
		var sbtn: Button = _speed_buttons[j]
		if j == current_speed_idx:
			sbtn.add_theme_stylebox_override("normal", AppConfig.make_button_style(AppConfig.ACCENT_SKY.lightened(0.20), AppConfig.TEXT_DARK, 12))
		else:
			sbtn.remove_theme_stylebox_override("normal")
