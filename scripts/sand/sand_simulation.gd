class_name SandSimulation
extends RefCounted

## Pure 2D cellular-automaton granular physics engine.
## Completely decoupled from rendering/Node tree for headless determinism and performance.

const CELL_EMPTY: int = 0
const CELL_SOLID: int = 255

var width: int = 0
var height: int = 0
var cells: PackedByteArray = PackedByteArray()
var shades: PackedByteArray = PackedByteArray()

var rng_seed: int = 12345
var _rng_state: int = 12345

var fixed_dt: float = 1.0 / 60.0
var speed_scale: float = 1.0
var paused: bool = false
var accumulator: float = 0.0

var tick_count: int = 0
var total_particles: int = 0
var active_particles: int = 0
var drained_particles: int = 0
var last_step_ms: float = 0.0
var is_dirty: bool = true

var outlet_open: bool = false
var outlet_x_start: int = 0
var outlet_x_end: int = 0
var outlet_y: int = 0
var drain_rate_per_tick: int = 14


func _init(p_width: int = 128, p_height: int = 128, p_seed: int = 2026001) -> void:
	resize(p_width, p_height, p_seed)


func resize(p_width: int, p_height: int, p_seed: int = 2026001) -> void:
	width = maxi(4, p_width)
	height = maxi(4, p_height)
	cells = PackedByteArray()
	cells.resize(width * height)
	cells.fill(CELL_EMPTY)
	shades = PackedByteArray()
	shades.resize(width * height)
	shades.fill(128)

	reset_rng(p_seed)
	tick_count = 0
	total_particles = 0
	active_particles = 0
	drained_particles = 0
	accumulator = 0.0
	last_step_ms = 0.0
	is_dirty = true

	var half_w: int = maxi(2, int(width * 0.07))
	var mid_x: int = width >> 1
	outlet_x_start = clampi(mid_x - half_w, 1, width - 2)
	outlet_x_end = clampi(mid_x + half_w, 1, width - 2)
	outlet_y = maxi(0, height - 2)
	outlet_open = false


func reset_rng(p_seed: int) -> void:
	rng_seed = p_seed
	_rng_state = (p_seed & 0x7FFFFFFF)
	if _rng_state == 0:
		_rng_state = 1


func clear() -> void:
	cells.fill(CELL_EMPTY)
	shades.fill(128)
	tick_count = 0
	total_particles = 0
	active_particles = 0
	drained_particles = 0
	accumulator = 0.0
	is_dirty = true


func build_solid_border(thickness: int = 1) -> void:
	var t: int = clampi(thickness, 1, mini(width >> 1, height >> 1))
	for y: int in range(height):
		for x: int in range(width):
			if x < t or x >= width - t or y < t or y >= height - t:
				set_solid(x, y)
	outlet_y = maxi(0, height - t - 1)
	is_dirty = true


func configure_outlet(x_start: int, x_end: int, drain_rate: int = 14, y_row: int = -1) -> void:
	outlet_x_start = clampi(mini(x_start, x_end), 0, width - 1)
	outlet_x_end = clampi(maxi(x_start, x_end), 0, width - 1)
	drain_rate_per_tick = maxi(1, drain_rate)
	if y_row >= 0:
		outlet_y = clampi(y_row, 0, height - 1)
	is_dirty = true


func set_outlet_open(is_open: bool) -> void:
	if outlet_open != is_open:
		outlet_open = is_open
		is_dirty = true


func set_paused(is_paused: bool) -> void:
	paused = is_paused


func set_speed_scale(scale: float) -> void:
	speed_scale = clampf(scale, 0.1, 4.0)


func in_bounds(x: int, y: int) -> bool:
	return x >= 0 and x < width and y >= 0 and y < height


func get_cell(x: int, y: int) -> int:
	if not in_bounds(x, y):
		return CELL_SOLID
	return cells[y * width + x]


func set_particle(x: int, y: int, color_id: int, shade: int = -1) -> bool:
	if not in_bounds(x, y):
		return false
	if color_id <= CELL_EMPTY or color_id >= CELL_SOLID:
		return false
	var idx: int = y * width + x
	var prev: int = cells[idx]
	if prev == CELL_EMPTY or prev == CELL_SOLID:
		total_particles += 1
	cells[idx] = color_id
	if shade < 0:
		_rng_state = (_rng_state * 1664525 + 1013904223) & 0x7FFFFFFF
		shades[idx] = (_rng_state >> 16) & 255
	else:
		shades[idx] = clampi(shade, 0, 255)
	is_dirty = true
	return true


func set_solid(x: int, y: int) -> bool:
	if not in_bounds(x, y):
		return false
	var idx: int = y * width + x
	var prev: int = cells[idx]
	if prev != CELL_EMPTY and prev != CELL_SOLID:
		total_particles -= 1
	cells[idx] = CELL_SOLID
	shades[idx] = 128
	is_dirty = true
	return true


func clear_cell(x: int, y: int) -> void:
	if not in_bounds(x, y):
		return
	var idx: int = y * width + x
	var prev: int = cells[idx]
	if prev != CELL_EMPTY and prev != CELL_SOLID:
		total_particles -= 1
	cells[idx] = CELL_EMPTY
	shades[idx] = 128
	is_dirty = true


func count_particles_exact() -> int:
	var count: int = 0
	var size: int = cells.size()
	for i: int in range(size):
		var v: int = cells[i]
		if v != CELL_EMPTY and v != CELL_SOLID:
			count += 1
	return count


func advance(delta: float, max_steps: int = 6) -> int:
	if paused or delta <= 0.0:
		return 0
	accumulator += delta * speed_scale
	var max_accum: float = fixed_dt * float(max_steps)
	if accumulator > max_accum:
		accumulator = max_accum

	var steps_done: int = 0
	while accumulator >= fixed_dt and steps_done < max_steps:
		accumulator -= fixed_dt
		step()
		steps_done += 1
	return steps_done


func step() -> int:
	var t_start: int = Time.get_ticks_usec()
	var moved: int = 0
	var w: int = width
	var h: int = height
	var c: PackedByteArray = cells
	var s: PackedByteArray = shades
	var rng: int = _rng_state

	# 1. Controlled progressive bottom outlet drainage
	if outlet_open and outlet_y >= 0 and outlet_y < h:
		var drained_this_tick: int = 0
		var center_x: int = (outlet_x_start + outlet_x_end) >> 1
		var span: int = outlet_x_end - outlet_x_start + 1
		var row_base: int = outlet_y * w
		for offset_step: int in range(span):
			if drained_this_tick >= drain_rate_per_tick:
				break
			var delta_x: int = (offset_step + 1) >> 1
			var x: int = center_x + delta_x if (offset_step & 1) == 0 else center_x - delta_x
			if x < outlet_x_start or x > outlet_x_end:
				continue
			var idx_out: int = row_base + x
			var val_out: int = c[idx_out]
			if val_out != CELL_EMPTY and val_out != CELL_SOLID:
				c[idx_out] = CELL_EMPTY
				s[idx_out] = 128
				total_particles -= 1
				drained_particles += 1
				drained_this_tick += 1
				moved += 1

	# 2. Bottom-to-top cellular automaton pass with alternating horizontal scan
	var tick_parity: int = tick_count & 1
	for y: int in range(h - 2, -1, -1):
		var row_offset: int = y * w
		var below_offset: int = row_offset + w
		var left_to_right: bool = ((y + tick_parity) & 1) == 0

		var x_start: int = 0 if left_to_right else w - 1
		var x_end: int = w if left_to_right else -1
		var x_step: int = 1 if left_to_right else -1

		var x: int = x_start
		while x != x_end:
			var idx: int = row_offset + x
			var color_id: int = c[idx]
			if color_id != CELL_EMPTY and color_id != CELL_SOLID:
				var below_idx: int = below_offset + x
				if c[below_idx] == CELL_EMPTY:
					c[below_idx] = color_id
					s[below_idx] = s[idx]
					c[idx] = CELL_EMPTY
					moved += 1
				else:
					rng = (rng * 1664525 + 1013904223) & 0x7FFFFFFF
					var try_left_first: bool = (rng & 65536) != 0
					var can_left: bool = x > 0 and c[below_idx - 1] == CELL_EMPTY
					var can_right: bool = x < w - 1 and c[below_idx + 1] == CELL_EMPTY

					if try_left_first:
						if can_left:
							c[below_idx - 1] = color_id
							s[below_idx - 1] = s[idx]
							c[idx] = CELL_EMPTY
							moved += 1
						elif can_right:
							c[below_idx + 1] = color_id
							s[below_idx + 1] = s[idx]
							c[idx] = CELL_EMPTY
							moved += 1
					else:
						if can_right:
							c[below_idx + 1] = color_id
							s[below_idx + 1] = s[idx]
							c[idx] = CELL_EMPTY
							moved += 1
						elif can_left:
							c[below_idx - 1] = color_id
							s[below_idx - 1] = s[idx]
							c[idx] = CELL_EMPTY
							moved += 1
			x += x_step

	_rng_state = rng
	cells = c
	shades = s
	tick_count += 1
	active_particles = moved
	if moved > 0:
		is_dirty = true
	last_step_ms = float(Time.get_ticks_usec() - t_start) / 1000.0
	return moved


func get_state_hash() -> int:
	# Fast FNV-1a 64-bit style deterministic hash over cells for reproducibility tests
	var h: int = 2166136261
	var size: int = cells.size()
	for i: int in range(size):
		h = ((h ^ cells[i]) * 16777619) & 0x7FFFFFFF
	return h
