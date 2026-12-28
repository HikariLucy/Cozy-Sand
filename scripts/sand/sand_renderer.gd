class_name SandRenderer
extends RefCounted

## Decoupled texture renderer for SandSimulation.
## Converts compact PackedByteArray cells+shades into an ImageTexture without touching simulation logic.

const SHADE_LEVELS: int = 16

var width: int = 0
var height: int = 0
var pixel_buffer: PackedByteArray = PackedByteArray()
var image: Image = null
var texture: ImageTexture = null

# Flat LUT: color_id (0..255) * SHADE_LEVELS * 4 bytes (RGBA)
var _lut_rgba: PackedByteArray = PackedByteArray()


func _init() -> void:
	_build_color_lut()


func _build_color_lut() -> void:
	_lut_rgba = PackedByteArray()
	_lut_rgba.resize(256 * SHADE_LEVELS * 4)
	var pal: Dictionary = AppConfig.get_palette()
	var fallback: Color = Color("#CCCCCC")

	for cid: int in range(256):
		var base: Color = pal.get(cid, fallback)
		for lvl: int in range(SHADE_LEVELS):
			var offset: int = (cid * SHADE_LEVELS + lvl) * 4
			var c: Color = base
			if cid != SandSimulation.CELL_EMPTY and cid != SandSimulation.CELL_SOLID:
				# Subtle organic grain shade variation (-6% to +6%)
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


func ensure_buffers(p_width: int, p_height: int) -> void:
	if width == p_width and height == p_height and image != null and texture != null:
		return
	width = p_width
	height = p_height
	pixel_buffer = PackedByteArray()
	pixel_buffer.resize(width * height * 4)
	image = Image.create(width, height, false, Image.FORMAT_RGBA8)
	texture = ImageTexture.create_from_image(image)


func sync_from_simulation(sim: SandSimulation, force: bool = false) -> ImageTexture:
	ensure_buffers(sim.width, sim.height)
	if not sim.is_dirty and not force:
		return texture

	var cells: PackedByteArray = sim.cells
	var shades: PackedByteArray = sim.shades
	var lut: PackedByteArray = _lut_rgba
	var buf: PackedByteArray = pixel_buffer
	var total: int = width * height

	for i: int in range(total):
		var cid: int = cells[i]
		var lvl: int = shades[i] >> 4
		var lut_idx: int = (cid * SHADE_LEVELS + lvl) << 2
		var dst: int = i << 2
		buf[dst] = lut[lut_idx]
		buf[dst + 1] = lut[lut_idx + 1]
		buf[dst + 2] = lut[lut_idx + 2]
		buf[dst + 3] = 255

	# Highlight bottom outlet gate visually on the bottom solid rows
	var gate_y_start: int = mini(height - 1, sim.outlet_y + 1)
	var gate_r: int = 255 if sim.outlet_open else 166
	var gate_g: int = 248 if sim.outlet_open else 138
	var gate_b: int = 240 if sim.outlet_open else 116
	for gy: int in range(gate_y_start, height):
		var row_off: int = gy * width
		for gx: int in range(sim.outlet_x_start, sim.outlet_x_end + 1):
			var dst_g: int = (row_off + gx) << 2
			buf[dst_g] = gate_r
			buf[dst_g + 1] = gate_g
			buf[dst_g + 2] = gate_b
			buf[dst_g + 3] = 255

	pixel_buffer = buf
	image.set_data(width, height, false, Image.FORMAT_RGBA8, pixel_buffer)
	texture.update(image)
	sim.is_dirty = false
	return texture
