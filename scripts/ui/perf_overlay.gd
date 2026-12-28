class_name PerfOverlay
extends PanelContainer

## Reusable hideable diagnostic overlay (M1 enhanced).
## Displays FPS, simulation tick ms, render sync ms, active/total particles, chunks, resolution, mode, and speed.

var _grid: GridContainer = null
var _val_fps: Label = null
var _val_tick: Label = null
var _val_render: Label = null
var _val_chunks: Label = null
var _val_active: Label = null
var _val_total: Label = null
var _val_res: Label = null
var _val_speed: Label = null


func _ready() -> void:
	add_theme_stylebox_override(
		"panel",
		AppConfig.make_panel_style(Color("#FFF8F0F0"), AppConfig.BORDER_COCOA, 14, 2, 8)
	)
	_build_ui()


func _build_ui() -> void:
	if _grid != null:
		return
	var root_vbox: VBoxContainer = VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 3)
	add_child(root_vbox)

	var header: Label = Label.new()
	header.text = "Diagnóstico de Rendimiento"
	header.add_theme_font_size_override("font_size", 13)
	header.add_theme_color_override("font_color", AppConfig.TEXT_MUTED)
	root_vbox.add_child(header)

	_grid = GridContainer.new()
	_grid.columns = 4
	_grid.add_theme_constant_override("h_separation", 10)
	_grid.add_theme_constant_override("v_separation", 2)
	root_vbox.add_child(_grid)

	_val_fps = _add_metric("FPS:")
	_val_tick = _add_metric("Sim Tick:")
	_val_render = _add_metric("Render:")
	_val_chunks = _add_metric("Chunks:")
	_val_active = _add_metric("Activas:")
	_val_total = _add_metric("Totales:")
	_val_res = _add_metric("Grid:")
	_val_speed = _add_metric("Velocidad:")


func _add_metric(label_text: String) -> Label:
	var k: Label = Label.new()
	k.text = label_text
	k.add_theme_font_size_override("font_size", 13)
	k.add_theme_color_override("font_color", AppConfig.TEXT_MUTED)
	_grid.add_child(k)

	var v: Label = Label.new()
	v.text = "-"
	v.add_theme_font_size_override("font_size", 13)
	v.add_theme_color_override("font_color", AppConfig.TEXT_DARK)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_child(v)
	return v


func update_metrics(sim: SandSimulation, renderer: SandRenderer = null) -> void:
	if _val_fps == null:
		_build_ui()
	_val_fps.text = "%d" % Engine.get_frames_per_second()
	if sim == null:
		_val_tick.text = "N/A"
		_val_render.text = "N/A"
		_val_chunks.text = "N/A"
		_val_active.text = "N/A"
		_val_total.text = "N/A"
		_val_res.text = "N/A"
		_val_speed.text = "N/A"
		return
	_val_tick.text = "%.2f ms" % sim.last_step_ms
	if renderer != null:
		_val_render.text = "%.2f ms (%s)" % [renderer.last_total_sync_ms, renderer.get_mode_name()]
	else:
		_val_render.text = "-"
	var mode_tag: String = "ON" if sim.use_dirty_chunks else "FULL"
	_val_chunks.text = "%d/%d (%s)" % [sim.active_chunks, sim.total_chunks, mode_tag]
	_val_active.text = "%d" % sim.active_particles
	_val_total.text = "%d (-%d)" % [sim.total_particles, sim.drained_particles]
	_val_res.text = "%dx%d" % [sim.width, sim.height]
	var state_str: String = "PAUSA" if sim.paused else "%.2fx" % sim.speed_scale
	_val_speed.text = state_str
