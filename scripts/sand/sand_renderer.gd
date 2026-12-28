class_name SandRenderer
extends RefCounted

## Decoupled GPU/CPU renderer for SandSimulation (M1.2).
## Supports three selectable modes for production and objective benchmarking:
## - GPU_DUAL_R8 (default): uploads sim.cells (R8) + sim.shades (R8) directly to GPU shader (zero CPU pixel loop).
## - GPU_RG8: interleaves cells+shades into one RG8 texture on CPU and renders via GPU shader.
## - CPU_RGBA8: M0 diagnostic fallback expanding RGBA8 on CPU without a shader.
## Strictly read-only with respect to SandSimulation: uses sim.state_revision and never mutates sim.

enum RenderMode {
	GPU_DUAL_R8 = 0,
	GPU_RG8 = 1,
	CPU_RGBA8 = 2,
}

const SHADE_LEVELS: int = 16
const SHADER_PATH: String = "res://scripts/sand/sand_render.gdshader"

var render_mode: RenderMode = RenderMode.GPU_DUAL_R8
var show_outlet_gate: bool = true

var width: int = 0
var height: int = 0

# GPU Dual-R8 buffers
var _cells_image: Image = null
var _cells_texture: ImageTexture = null
var _shades_image: Image = null
var _shades_texture: ImageTexture = null

# GPU RG8 buffers
var _rg8_buffer: PackedByteArray = PackedByteArray()
var _rg8_image: Image = null
var _rg8_texture: ImageTexture = null

# CPU RGBA8 fallback buffers (M0 reference)
var pixel_buffer: PackedByteArray = PackedByteArray()
var image: Image = null
var texture: ImageTexture = null
var _lut_rgba: PackedByteArray = PackedByteArray()

# Shared GPU ShaderMaterial & 256x1 Palette Texture
var _palette_image: Image = null
var _palette_texture: ImageTexture = null
var shader_material: ShaderMaterial = null

# Read-only revision tracking (never mutates SandSimulation)
var _last_synced_revision: int = -1
var _last_synced_mode: int = -1
var _last_synced_sim_id: int = 0

# Honest diagnostic timings (ms)
var last_prep_ms: float = 0.0
var last_upload_ms: float = 0.0
var last_total_sync_ms: float = 0.0


func _init(p_mode: RenderMode = RenderMode.GPU_DUAL_R8) -> void:
	render_mode = p_mode
	_build_color_lut_and_palette()
	_init_shader_material()


func set_render_mode(p_mode: RenderMode) -> void:
	if render_mode != p_mode:
		render_mode = p_mode
		_last_synced_mode = -1


func get_mode_name() -> String:
	match render_mode:
		RenderMode.GPU_DUAL_R8:
			return "GPU Dual-R8"
		RenderMode.GPU_RG8:
			return "GPU RG8"
		RenderMode.CPU_RGBA8:
			return "CPU RGBA8"
		_:
			return "Unknown"


func _build_color_lut_and_palette() -> void:
	_lut_rgba = PackedByteArray()
	_lut_rgba.resize(256 * SHADE_LEVELS * 4)

	var pal_bytes: PackedByteArray = PackedByteArray()
	pal_bytes.resize(256 * 4)

	var pal: Dictionary = AppConfig.get_palette()
	var fallback: Color = Color("#CCCCCC")

	for cid: int in range(256):
		var base: Color = pal.get(cid, fallback)
		var po: int = cid * 4
		pal_bytes[po] = int(round(base.r * 255.0))
		pal_bytes[po + 1] = int(round(base.g * 255.0))
		pal_bytes[po + 2] = int(round(base.b * 255.0))
		pal_bytes[po + 3] = 255

		for lvl: int in range(SHADE_LEVELS):
			var offset: int = (cid * SHADE_LEVELS + lvl) * 4
			var c: Color = base
			if cid != SandSimulation.CELL_EMPTY and cid != SandSimulation.CELL_SOLID:
				var t: float = (float(lvl) / float(SHADE_LEVELS - 1)) * 2.0 - 1.0
				var factor: float = 1.0 + t * 0.065
				c = Color(
					clampf(base.r * factor, 0.0, 1.0),
					clampf(base.g * factor, 0.0, 1.0),
					clampf(base.b * factor, 0.0, 1.0),
					1.0
				)
			_lut_rgba[offset] = int(round(c.r * 255.0))
			_lut_rgba[offset + 1] = int(round(c.g * 255.0))
			_lut_rgba[offset + 2] = int(round(c.b * 255.0))
			_lut_rgba[offset + 3] = 255

	_palette_image = Image.create_from_data(256, 1, false, Image.FORMAT_RGBA8, pal_bytes)
	_palette_texture = ImageTexture.create_from_image(_palette_image)


func _init_shader_material() -> void:
	var shader: Shader = load(SHADER_PATH) as Shader
	if shader == null:
		return
	shader_material = ShaderMaterial.new()
	shader_material.shader = shader
	shader_material.set_shader_parameter("palette_tex", _palette_texture)


func ensure_buffers(p_width: int, p_height: int) -> void:
	if width == p_width and height == p_height:
		_ensure_mode_textures()
		return
	width = p_width
	height = p_height
	_cells_image = null
	_cells_texture = null
	_shades_image = null
	_shades_texture = null
	_rg8_image = null
	_rg8_texture = null
	image = null
	texture = null
	_ensure_mode_textures()


func _ensure_mode_textures() -> void:
	match render_mode:
		RenderMode.GPU_DUAL_R8:
			if _cells_image == null:
				_cells_image = Image.create(width, height, false, Image.FORMAT_R8)
				_cells_texture = ImageTexture.create_from_image(_cells_image)
				_shades_image = Image.create(width, height, false, Image.FORMAT_R8)
				_shades_texture = ImageTexture.create_from_image(_shades_image)
		RenderMode.GPU_RG8:
			if _rg8_image == null:
				_rg8_buffer = PackedByteArray()
				_rg8_buffer.resize(width * height * 2)
				_rg8_image = Image.create(width, height, false, Image.FORMAT_RG8)
				_rg8_texture = ImageTexture.create_from_image(_rg8_image)
		RenderMode.CPU_RGBA8:
			if image == null:
				pixel_buffer = PackedByteArray()
				pixel_buffer.resize(width * height * 4)
				image = Image.create(width, height, false, Image.FORMAT_RGBA8)
				texture = ImageTexture.create_from_image(image)


func get_active_texture() -> ImageTexture:
	match render_mode:
		RenderMode.GPU_DUAL_R8:
			return _cells_texture
		RenderMode.GPU_RG8:
			return _rg8_texture
		_:
			return texture


func get_active_material() -> Material:
	if render_mode == RenderMode.CPU_RGBA8:
		return null
	return shader_material


func apply_to_texture_rect(rect: TextureRect, sim: SandSimulation, force: bool = false) -> void:
	if rect == null or sim == null:
		return
	var tex: ImageTexture = sync_from_simulation(sim, force)
	if rect.texture != tex:
		rect.texture = tex
	var desired_mat: Material = get_active_material()
	if rect.material != desired_mat:
		rect.material = desired_mat
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func sync_from_simulation(sim: SandSimulation, force: bool = false) -> ImageTexture:
	ensure_buffers(sim.width, sim.height)
	var sim_id: int = sim.get_instance_id()
	var needs_update: bool = force or sim_id != _last_synced_sim_id or sim.state_revision != _last_synced_revision or int(render_mode) != _last_synced_mode
	if not needs_update:
		last_prep_ms = 0.0
		last_upload_ms = 0.0
		last_total_sync_ms = 0.0
		return get_active_texture()

	var t0: int = Time.get_ticks_usec()
	match render_mode:
		RenderMode.GPU_DUAL_R8:
			_sync_gpu_dual_r8(sim)
		RenderMode.GPU_RG8:
			_sync_gpu_rg8(sim)
		RenderMode.CPU_RGBA8:
			_sync_cpu_rgba8(sim)

	last_total_sync_ms = float(Time.get_ticks_usec() - t0) / 1000.0
	_last_synced_revision = sim.state_revision
	_last_synced_mode = int(render_mode)
	_last_synced_sim_id = sim_id
	return get_active_texture()


func _sync_gpu_dual_r8(sim: SandSimulation) -> void:
	# Zero CPU per-pixel loop: pass compact R8 buffers directly to Image/ImageTexture
	last_prep_ms = 0.0
	var t_up: int = Time.get_ticks_usec()
	_cells_image.set_data(width, height, false, Image.FORMAT_R8, sim.cells)
	_cells_texture.update(_cells_image)
	_shades_image.set_data(width, height, false, Image.FORMAT_R8, sim.shades)
	_shades_texture.update(_shades_image)
	last_upload_ms = float(Time.get_ticks_usec() - t_up) / 1000.0

	if shader_material != null:
		shader_material.set_shader_parameter("use_rg8_packed", false)
		shader_material.set_shader_parameter("shades_tex", _shades_texture)
		shader_material.set_shader_parameter("grid_size", Vector2(float(width), float(height)))
		shader_material.set_shader_parameter("show_outlet_gate", show_outlet_gate)
		shader_material.set_shader_parameter("outlet_open", sim.outlet_open)
		shader_material.set_shader_parameter("outlet_x_range", Vector2(float(sim.outlet_x_start), float(sim.outlet_x_end)))
		shader_material.set_shader_parameter("outlet_y_row", float(sim.outlet_y))


func _sync_gpu_rg8(sim: SandSimulation) -> void:
	var t_prep: int = Time.get_ticks_usec()
	var total: int = width * height
	for i: int in range(total):
		var dst: int = i << 1
		_rg8_buffer[dst] = sim.cells[i]
		_rg8_buffer[dst + 1] = sim.shades[i]
	last_prep_ms = float(Time.get_ticks_usec() - t_prep) / 1000.0

	var t_up: int = Time.get_ticks_usec()
	_rg8_image.set_data(width, height, false, Image.FORMAT_RG8, _rg8_buffer)
	_rg8_texture.update(_rg8_image)
	last_upload_ms = float(Time.get_ticks_usec() - t_up) / 1000.0

	if shader_material != null:
		shader_material.set_shader_parameter("use_rg8_packed", true)
		shader_material.set_shader_parameter("grid_size", Vector2(float(width), float(height)))
		shader_material.set_shader_parameter("show_outlet_gate", show_outlet_gate)
		shader_material.set_shader_parameter("outlet_open", sim.outlet_open)
		shader_material.set_shader_parameter("outlet_x_range", Vector2(float(sim.outlet_x_start), float(sim.outlet_x_end)))
		shader_material.set_shader_parameter("outlet_y_row", float(sim.outlet_y))


func _sync_cpu_rgba8(sim: SandSimulation) -> void:
	var t_prep: int = Time.get_ticks_usec()
	var total: int = width * height
	for i: int in range(total):
		var cid: int = sim.cells[i]
		var lvl: int = sim.shades[i] >> 4
		var lut_idx: int = (cid * SHADE_LEVELS + lvl) << 2
		var dst: int = i << 2
		pixel_buffer[dst] = _lut_rgba[lut_idx]
		pixel_buffer[dst + 1] = _lut_rgba[lut_idx + 1]
		pixel_buffer[dst + 2] = _lut_rgba[lut_idx + 2]
		pixel_buffer[dst + 3] = 255

	if show_outlet_gate:
		var gate_y_start: int = mini(height - 1, sim.outlet_y + 1)
		var gate_r: int = 255 if sim.outlet_open else 166
		var gate_g: int = 248 if sim.outlet_open else 138
		var gate_b: int = 240 if sim.outlet_open else 116
		for gy: int in range(gate_y_start, height):
			var row_off: int = gy * width
			for gx: int in range(sim.outlet_x_start, sim.outlet_x_end + 1):
				var dst_g: int = (row_off + gx) << 2
				pixel_buffer[dst_g] = gate_r
				pixel_buffer[dst_g + 1] = gate_g
				pixel_buffer[dst_g + 2] = gate_b
				pixel_buffer[dst_g + 3] = 255
	last_prep_ms = float(Time.get_ticks_usec() - t_prep) / 1000.0

	var t_up: int = Time.get_ticks_usec()
	image.set_data(width, height, false, Image.FORMAT_RGBA8, pixel_buffer)
	texture.update(image)
	last_upload_ms = float(Time.get_ticks_usec() - t_up) / 1000.0
