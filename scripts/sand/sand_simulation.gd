class_name SandSimulation
extends RefCounted

## Pure 2D cellular-automaton granular physics engine (M1 optimized).
## Features:
## - 16x16 (configurable) dirty chunks with automatic sleep & neighbor wake-up.
## - Reference full-scan mode for exact parity validation.
## - Stateless coordinate+tick deterministic PRNG (bit-for-bit identical across chunked & full-scan modes).
## - Zero PackedByteArray Copy-on-Write aliasing during simulation steps.
## - Immutable-to-renderer revision counter (state_revision) instead of shared mutable dirty flags.
## - Per-color exact particle conservation and independent gravity/speed/flow controls.

const CELL_EMPTY: int = 0
const CELL_SOLID: int = 255
const DEFAULT_CHUNK_SIZE: int = 16

var width: int = 0
var height: int = 0
var cells: PackedByteArray = PackedByteArray()
var shades: PackedByteArray = PackedByteArray()
var color_counts: PackedInt32Array = PackedInt32Array()
var extracted_by_color: PackedInt32Array = PackedInt32Array()

var rng_seed: int = 12345
var _shade_rng_state: int = 12345

# Independent timing & physics controls
var fixed_dt: float = 1.0 / 60.0
var speed_scale: float = 1.0
var gravity_rate: float = 1.0
var _gravity_accum: float = 0.0
var max_steps_per_frame: int = 4
var enable_micro_avalanches: bool = false
var paused: bool = false
var hold_until_extraction: bool = false
var accumulator: float = 0.0

# Dirty chunk optimization state
var use_dirty_chunks: bool = true
var chunk_size: int = DEFAULT_CHUNK_SIZE
var chunks_x: int = 0
var chunks_y: int = 0
var total_chunks: int = 0
var active_chunks: int = 0
var sleeping_chunks: int = 0
var _chunk_active: PackedByteArray = PackedByteArray()
var _chunk_next: PackedByteArray = PackedByteArray()
var _band_active_cxs: PackedInt32Array = PackedInt32Array()
var _band_moved: PackedByteArray = PackedByteArray()
var _band_left: PackedByteArray = PackedByteArray()
var _band_right: PackedByteArray = PackedByteArray()
var _empty_bytes: PackedByteArray = PackedByteArray()

# Metrics & read-only revision tracking
var tick_count: int = 0
var gravity_tick_count: int = 0
var total_particles: int = 0
var active_particles: int = 0
var drained_particles: int = 0
var last_step_ms: float = 0.0
var state_revision: int = 1
var is_dirty: bool = true  # Legacy compatibility flag; M1 renderers use state_revision

# Legacy M0 bottom outlet (kept compatible for M0 tests & comparison)
var outlet_open: bool = false
var outlet_x_start: int = 0
var outlet_x_end: int = 0
var outlet_y: int = 0
var drain_rate_per_tick: int = 14

# M1.4 Selective color collectors contract
var collectors: Array[SandCollector] = []
var total_collected_particles: int = 0
var collected_by_collector: Dictionary = {}
var last_extraction_events: Array[Dictionary] = []


func _init(p_width: int = 128, p_height: int = 128, p_seed: int = 2026001) -> void:
	color_counts.resize(256)
	extracted_by_color.resize(256)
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
	color_counts.fill(0)
	extracted_by_color.fill(0)

	_rebuild_chunks()
	reset_rng(p_seed)

	tick_count = 0
	gravity_tick_count = 0
	total_particles = 0
	active_particles = 0
	drained_particles = 0
	total_collected_particles = 0
	collected_by_collector.clear()
	last_extraction_events.clear()
	accumulator = 0.0
	_gravity_accum = 0.0
	last_step_ms = 0.0
	hold_until_extraction = false

	var half_w: int = maxi(2, int(width * 0.07))
	var mid_x: int = width >> 1
	outlet_x_start = clampi(mid_x - half_w, 1, width - 2)
	outlet_x_end = clampi(mid_x + half_w, 1, width - 2)
	outlet_y = maxi(0, height - 2)
	outlet_open = false
	_mark_state_changed()


func set_chunk_size(p_size: int) -> void:
	var clamped: int = clampi(p_size, 4, 64)
	if chunk_size == clamped and total_chunks > 0:
		return
	chunk_size = clamped
	_rebuild_chunks()
	wake_all_chunks()


func _rebuild_chunks() -> void:
	chunks_x = ceili(float(width) / float(chunk_size))
	chunks_y = ceili(float(height) / float(chunk_size))
	total_chunks = chunks_x * chunks_y
	_chunk_active = PackedByteArray()
	_chunk_active.resize(total_chunks)
	_chunk_active.fill(0)
	_chunk_next = PackedByteArray()
	_chunk_next.resize(total_chunks)
	_chunk_next.fill(0)
	_band_active_cxs = PackedInt32Array()
	_band_active_cxs.resize(chunks_x)
	_band_moved = PackedByteArray()
	_band_moved.resize(chunks_x)
	_band_left = PackedByteArray()
	_band_left.resize(chunks_x)
	_band_right = PackedByteArray()
	_band_right.resize(chunks_x)
	active_chunks = 0
	sleeping_chunks = total_chunks


func wake_all_chunks() -> void:
	_chunk_active.fill(1)
	active_chunks = total_chunks
	sleeping_chunks = 0


func sleep_all_chunks() -> void:
	_chunk_active.fill(0)
	_chunk_next.fill(0)
	active_chunks = 0
	sleeping_chunks = total_chunks


func wake_region(x0: int, y0: int, x1: int, y1: int) -> void:
	var min_cx: int = clampi(mini(x0, x1) / chunk_size, 0, chunks_x - 1)
	var max_cx: int = clampi(maxi(x0, x1) / chunk_size, 0, chunks_x - 1)
	var min_cy: int = clampi(mini(y0, y1) / chunk_size, 0, chunks_y - 1)
	var max_cy: int = clampi(maxi(y0, y1) / chunk_size, 0, chunks_y - 1)
	for cy: int in range(min_cy, max_cy + 1):
		var row_c: int = cy * chunks_x
		for cx: int in range(min_cx, max_cx + 1):
			_chunk_active[row_c + cx] = 1


func _wake_cell_in_active(x: int, y: int) -> void:
	var min_cx: int = maxi(0, (x - 1) / chunk_size)
	var max_cx: int = mini(chunks_x - 1, (x + 1) / chunk_size)
	var min_cy: int = maxi(0, (y - 1) / chunk_size)
	var max_cy: int = mini(chunks_y - 1, (y + 1) / chunk_size)
	for cy: int in range(min_cy, max_cy + 1):
		var row_c: int = cy * chunks_x
		for cx: int in range(min_cx, max_cx + 1):
			_chunk_active[row_c + cx] = 1


func _mark_state_changed() -> void:
	state_revision += 1
	is_dirty = true


func reset_rng(p_seed: int) -> void:
	rng_seed = p_seed
	_shade_rng_state = (p_seed & 0x7FFFFFFF)
	if _shade_rng_state == 0:
		_shade_rng_state = 1


func clear() -> void:
	cells.fill(CELL_EMPTY)
	shades.fill(128)
	color_counts.fill(0)
	extracted_by_color.fill(0)
	sleep_all_chunks()
	tick_count = 0
	gravity_tick_count = 0
	total_particles = 0
	active_particles = 0
	drained_particles = 0
	total_collected_particles = 0
	collected_by_collector.clear()
	last_extraction_events.clear()
	accumulator = 0.0
	_gravity_accum = 0.0
	_mark_state_changed()


func build_solid_border(thickness: int = 1) -> void:
	var t: int = clampi(thickness, 1, mini(width >> 1, height >> 1))
	for y: int in range(height):
		for x: int in range(width):
			if x < t or x >= width - t or y < t or y >= height - t:
				set_solid(x, y)
	outlet_y = maxi(0, height - t - 1)
	_mark_state_changed()


func configure_outlet(x_start: int, x_end: int, drain_rate: int = 14, y_row: int = -1) -> void:
	outlet_x_start = clampi(mini(x_start, x_end), 0, width - 1)
	outlet_x_end = clampi(maxi(x_start, x_end), 0, width - 1)
	drain_rate_per_tick = maxi(1, drain_rate)
	if y_row >= 0:
		outlet_y = clampi(y_row, 0, height - 1)
	_mark_state_changed()


func set_outlet_open(is_open: bool) -> void:
	if outlet_open != is_open:
		outlet_open = is_open
		if is_open:
			hold_until_extraction = false
			wake_region(outlet_x_start - 1, maxi(0, outlet_y - 1), outlet_x_end + 1, outlet_y)
		_mark_state_changed()


func set_paused(is_paused: bool) -> void:
	paused = is_paused


func set_speed_scale(scale: float) -> void:
	speed_scale = clampf(scale, 0.1, 4.0)


func set_gravity_rate(rate: float) -> void:
	gravity_rate = clampf(rate, 0.2, 2.0)


func set_hold_until_extraction(hold: bool) -> void:
	hold_until_extraction = hold
	if not hold:
		wake_all_chunks()


func set_collectors(p_collectors: Array[SandCollector]) -> void:
	collectors = p_collectors
	collected_by_collector.clear()
	for col: SandCollector in collectors:
		if col != null:
			collected_by_collector[col.collector_id] = col.collected_count


func add_collector(col: SandCollector) -> void:
	if col == null:
		return
	collectors.append(col)
	collected_by_collector[col.collector_id] = col.collected_count


func clear_collectors() -> void:
	collectors.clear()
	collected_by_collector.clear()
	last_extraction_events.clear()


func consume_extraction_events() -> Array[Dictionary]:
	## Returns and immediately clears the latest extraction events so visual/audio consumers
	## can NEVER replay stale extraction ticks when paused, finished, or between sim ticks.
	if last_extraction_events.is_empty():
		return []
	var copy: Array[Dictionary] = last_extraction_events.duplicate()
	last_extraction_events.clear()
	return copy


func has_active_collector() -> bool:
	for col: SandCollector in collectors:
		if col != null and col.active and not col.is_full():
			return true
	return false


func is_extraction_floor_sealed(border_thickness: int) -> bool:
	## Mathematical immutability check: below y_bot is the solid frame wall, so NO grain in y_bot
	## can ever move via gravity. If every inner cell of y_bot is non-empty and none match any
	## active waiting collector, y_bot is permanently frozen regardless of upper micro-avalanches!
	var wanted_mask: int = 0
	for col: SandCollector in collectors:
		if col != null and col.active and not col.is_full() and col.color_id >= 1 and col.color_id <= 30:
			wanted_mask |= (1 << col.color_id)
	return is_extraction_floor_sealed_for_colors(border_thickness, wanted_mask)


func is_extraction_floor_sealed_for_colors(border_thickness: int, wanted_mask: int) -> bool:
	## Checks whether the entire inner bottom row y_bot is packed (zero empty cells) and contains
	## zero grains matching any color bit in wanted_mask (supports both fixed and dynamic looping vehicles).
	if wanted_mask == 0:
		return false
	var x0: int = clampi(border_thickness, 0, width - 1)
	var x1: int = clampi(width - border_thickness - 1, x0, width - 1)
	var y_bot: int = clampi(height - border_thickness - 1, 0, height - 1)
	var rb: int = y_bot * width
	for x: int in range(x0, x1 + 1):
		var cid: int = cells[rb + x]
		if cid == CELL_EMPTY:
			return false
		if cid >= 1 and cid <= 30 and (wanted_mask & (1 << cid)) != 0:
			return false
	return true


func get_extraction_floor_hash(border_thickness: int) -> int:
	## Fast O(width) hash of the bottom extraction row y_bot to detect completely stagnant floors.
	var x0: int = clampi(border_thickness, 0, width - 1)
	var x1: int = clampi(width - border_thickness - 1, x0, width - 1)
	var y_bot: int = clampi(height - border_thickness - 1, 0, height - 1)
	var rb: int = y_bot * width
	var h: int = 2166136261
	for x: int in range(x0, x1 + 1):
		h = ((h ^ cells[rb + x]) * 16777619) & 0x7FFFFFFF
	return h


func get_collected_for(collector_id: String) -> int:
	return int(collected_by_collector.get(collector_id, 0))


func in_bounds(x: int, y: int) -> bool:
	return x >= 0 and x < width and y >= 0 and y < height


func get_cell(x: int, y: int) -> int:
	if not in_bounds(x, y):
		return CELL_SOLID
	return cells[y * width + x]


func get_shade(x: int, y: int) -> int:
	if not in_bounds(x, y):
		return 128
	return shades[y * width + x]


func get_color_count(color_id: int) -> int:
	if color_id <= CELL_EMPTY or color_id >= CELL_SOLID:
		return 0
	return color_counts[color_id]


func get_extracted_color_count(color_id: int) -> int:
	if color_id <= CELL_EMPTY or color_id >= CELL_SOLID:
		return 0
	return extracted_by_color[color_id]


func set_particle(x: int, y: int, color_id: int, shade: int = -1) -> bool:
	if not in_bounds(x, y):
		return false
	if color_id <= CELL_EMPTY or color_id >= CELL_SOLID:
		return false
	var idx: int = y * width + x
	var prev: int = cells[idx]
	if prev == CELL_EMPTY or prev == CELL_SOLID:
		total_particles += 1
	else:
		color_counts[prev] -= 1
	cells[idx] = color_id
	color_counts[color_id] += 1
	if shade < 0:
		_shade_rng_state = (_shade_rng_state * 1664525 + 1013904223) & 0x7FFFFFFF
		shades[idx] = (_shade_rng_state >> 16) & 255
	else:
		shades[idx] = clampi(shade, 0, 255)
	_wake_cell_in_active(x, y)
	_mark_state_changed()
	return true


func set_solid(x: int, y: int) -> bool:
	if not in_bounds(x, y):
		return false
	var idx: int = y * width + x
	var prev: int = cells[idx]
	if prev != CELL_EMPTY and prev != CELL_SOLID:
		total_particles -= 1
		color_counts[prev] -= 1
	cells[idx] = CELL_SOLID
	shades[idx] = 128
	_wake_cell_in_active(x, y)
	_mark_state_changed()
	return true


func clear_cell(x: int, y: int) -> void:
	if not in_bounds(x, y):
		return
	var idx: int = y * width + x
	var prev: int = cells[idx]
	if prev != CELL_EMPTY and prev != CELL_SOLID:
		total_particles -= 1
		color_counts[prev] -= 1
	cells[idx] = CELL_EMPTY
	shades[idx] = 128
	_wake_cell_in_active(x, y)
	_mark_state_changed()


func count_particles_exact() -> int:
	var count: int = 0
	var size: int = cells.size()
	for i: int in range(size):
		var v: int = cells[i]
		if v != CELL_EMPTY and v != CELL_SOLID:
			count += 1
	return count


func count_color_exact(color_id: int) -> int:
	var count: int = 0
	var size: int = cells.size()
	for i: int in range(size):
		if cells[i] == color_id:
			count += 1
	return count


func get_shade_checksum() -> int:
	## Order-independent sum of shade bytes across all active grains (verifies shade conservation).
	var total: int = 0
	var size: int = cells.size()
	for i: int in range(size):
		var v: int = cells[i]
		if v != CELL_EMPTY and v != CELL_SOLID:
			total += shades[i]
	return total


func advance(delta: float, p_max_steps: int = -1) -> int:
	if paused or delta <= 0.0:
		return 0
	var limit: int = max_steps_per_frame if p_max_steps < 0 else maxi(1, p_max_steps)
	accumulator += delta * speed_scale
	var max_accum: float = fixed_dt * float(limit)
	if accumulator > max_accum:
		accumulator = max_accum

	var steps_done: int = 0
	while accumulator >= fixed_dt and steps_done < limit:
		accumulator -= fixed_dt
		step()
		steps_done += 1
	return steps_done


func step() -> int:
	var t_start: int = Time.get_ticks_usec()
	var moved: int = 0
	last_extraction_events.clear()

	# Release pre-interaction hold automatically once any extraction or collector starts
	var any_collector_running: bool = has_active_collector()
	if hold_until_extraction:
		if outlet_open or any_collector_running:
			hold_until_extraction = false
		else:
			active_particles = 0
			active_chunks = 0
			sleeping_chunks = total_chunks
			last_step_ms = float(Time.get_ticks_usec() - t_start) / 1000.0
			return 0

	# 1. Selective color collectors extraction (M1.4)
	if not collectors.is_empty():
		moved += _step_collectors()

	# 2. Controlled progressive bottom outlet drainage (M0 legacy compatibility)
	if outlet_open and outlet_y >= 0 and outlet_y < height:
		moved += _step_legacy_outlet()

	# 3. Independent gravity cadence (default 1.0 = every tick; scales with 2x2 / 3x3 density)
	_gravity_accum += gravity_rate
	if _gravity_accum >= 1.0:
		var grav_passes: int = mini(4, int(floor(_gravity_accum)))
		_gravity_accum -= float(grav_passes)
		for _gp: int in range(grav_passes):
			if use_dirty_chunks:
				moved += _step_gravity_chunked()
			else:
				moved += _step_gravity_full_scan()
			gravity_tick_count += 1

	tick_count += 1
	active_particles = moved
	if moved > 0:
		_mark_state_changed()
	last_step_ms = float(Time.get_ticks_usec() - t_start) / 1000.0
	return moved


func _step_collectors() -> int:
	## Extracts ONLY physically accessible grains of the requested color directly at region_y.
	## Never tunnels through other colors, never exceeds capacity, consumes capacity exactly once.
	var total_ext: int = 0
	var count_cols: int = collectors.size()
	if count_cols == 0:
		return 0

	# Deterministic collector order: prioritize fuller collectors first so two same-color vehicles
	# finish and depart cleanly instead of splitting grains 50/50 and clogging two station bays!
	var order: Array[int] = []
	order.resize(count_cols)
	for i: int in range(count_cols):
		order[i] = (tick_count + i) % count_cols
	order.sort_custom(func(a: int, b: int) -> bool:
		var ca_col: SandCollector = collectors[a]
		var cb_col: SandCollector = collectors[b]
		if ca_col == null or cb_col == null:
			return ca_col != null
		if ca_col.color_id == cb_col.color_id:
			var ra: int = ca_col.get_remaining_capacity()
			var rb: int = cb_col.get_remaining_capacity()
			if ra != rb:
				return ra < rb
			if ca_col.tap_order > 0 or cb_col.tap_order > 0:
				if ca_col.tap_order != cb_col.tap_order:
					return ca_col.tap_order < cb_col.tap_order
				if ca_col.collector_id != cb_col.collector_id:
					return ca_col.collector_id < cb_col.collector_id
		return a < b
	)

	for k: int in range(count_cols):
		var col: SandCollector = collectors[order[k]]
		if col == null:
			continue
		col.last_extracted_positions.clear()
		col.last_extracted_count = 0

		if not col.active:
			col.state = SandCollector.CollectorState.INACTIVE
			continue
		if col.is_full():
			col.state = SandCollector.CollectorState.FULL
			continue

		var ry: int = col.region_y
		if ry < 0 or ry >= height:
			col.state = SandCollector.CollectorState.WAITING_FOR_COLOR
			continue

		var x_lo: int = clampi(col.region_x_start, 0, width - 1)
		var x_hi: int = clampi(col.region_x_end, 0, width - 1)
		var pref_x: int = clampi(col.preferred_x, x_lo, x_hi)
		var max_dist: int = maxi(pref_x - x_lo, x_hi - pref_x)
		var budget: int = mini(col.max_flow_per_tick, col.get_remaining_capacity())
		var row_base: int = ry * width
		var extracted_now: int = 0

		# Two-pass organic funnel extraction:
		# Pass 0 extracts in a softly tapered, deterministic micro-staggered funnel centered at pref_x
		# so wide color strips drain as natural curved hourglass valleys instead of square vertical shafts.
		# Pass 1 always tops up to the exact collector budget when fewer staggered grains were found,
		# preserving 100% of level timing, balance, and difficulty!
		for pass_i: int in range(2):
			if extracted_now >= budget:
				break
			for d: int in range(max_dist + 1):
				if extracted_now >= budget:
					break
				var candidates_count: int = 1 if d == 0 else 2
				for side_i: int in range(candidates_count):
					if extracted_now >= budget:
						break
					var x: int = pref_x
					if d > 0:
						var right_first: bool = ((tick_count + d) & 1) == 0
						if (side_i == 0 and right_first) or (side_i == 1 and not right_first):
							x = pref_x + d
						else:
							x = pref_x - d
					if x < x_lo or x > x_hi:
						continue
					var idx: int = row_base + x
					if cells[idx] == col.color_id:
						if pass_i == 0 and d > 2:
							var fh: int = ((x * 374761393 + tick_count * 668265263 + d * 1442695041) & 0x7FFFFFFF)
							fh = ((fh ^ (fh >> 13)) * 1274126177) & 0x7FFFFFFF
							# Taper outer wings slightly so the drain curves organically rather than shearing vertically
							var accept_mod: int = 4 if d < 12 else 3
							if (fh % accept_mod) == 0:
								continue
						var sh: int = shades[idx]
						cells[idx] = CELL_EMPTY
						shades[idx] = 128
						total_particles -= 1
						color_counts[col.color_id] -= 1
						extracted_by_color[col.color_id] += 1
						drained_particles += 1
						total_collected_particles += 1
						col.collected_count += 1
						col.last_extracted_count += 1
						col.last_extracted_positions.append(Vector2i(x, ry))
						collected_by_collector[col.collector_id] = col.collected_count
						last_extraction_events.append({
							"collector_id": col.collector_id,
							"color_id": col.color_id,
							"x": x,
							"y": ry,
							"shade": sh,
						})
						_wake_cell_in_active(x, ry)
						extracted_now += 1
						total_ext += 1

		if col.is_full():
			col.state = SandCollector.CollectorState.FULL
		elif extracted_now > 0:
			col.state = SandCollector.CollectorState.COLLECTING
		else:
			col.state = SandCollector.CollectorState.WAITING_FOR_COLOR

	return total_ext


func _step_legacy_outlet() -> int:
	var drained_this_tick: int = 0
	var center_x: int = (outlet_x_start + outlet_x_end) >> 1
	var span: int = outlet_x_end - outlet_x_start + 1
	var row_base: int = outlet_y * width
	for offset_step: int in range(span):
		if drained_this_tick >= drain_rate_per_tick:
			break
		var delta_x: int = (offset_step + 1) >> 1
		var x: int = center_x + delta_x if (offset_step & 1) == 0 else center_x - delta_x
		if x < outlet_x_start or x > outlet_x_end:
			continue
		var idx_out: int = row_base + x
		var val_out: int = cells[idx_out]
		if val_out != CELL_EMPTY and val_out != CELL_SOLID:
			cells[idx_out] = CELL_EMPTY
			shades[idx_out] = 128
			total_particles -= 1
			color_counts[val_out] -= 1
			extracted_by_color[val_out] += 1
			drained_particles += 1
			drained_this_tick += 1
			_wake_cell_in_active(x, outlet_y)
	return drained_this_tick


func _step_gravity_full_scan() -> int:
	## Reference full-scan cellular automaton pass (no chunk skipping).
	## Moves PackedByteArray ownership to local variables (refcount=1) for fast local indexing with zero CoW copy.
	var moved: int = 0
	var w: int = width
	var h: int = height
	var tick_parity: int = gravity_tick_count & 1
	var tick_hash: int = (gravity_tick_count * 1442695041 + rng_seed * 1664525) & 0x7FFFFFFF

	var c: PackedByteArray = cells
	cells = _empty_bytes
	var s: PackedByteArray = shades
	shades = _empty_bytes

	for y: int in range(h - 2, -1, -1):
		var row_offset: int = y * w
		var below_offset: int = row_offset + w
		# Consistent horizontal scan direction across all rows per tick (alternates each tick)
		# prevents opposite-row shear striping during avalanches!
		var left_to_right: bool = (tick_parity == 0)
		var y_hash: int = (y * 668265263 + tick_hash) & 0x7FFFFFFF

		var x: int = 0 if left_to_right else w - 1
		var x_end: int = w if left_to_right else -1
		var x_step: int = 1 if left_to_right else -1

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
					# Physical side-clearance rule: a grain may slide diagonally into (x±1, y+1) ONLY
					# when the adjacent cell (x±1, y) is empty — prevents tunneling through walls and
					# prevents stealing vacancies underneath falling vertical columns (eliminating
					# horizontal zebra stripes and vertical guillotine seams)!
					var can_left: bool = x > 0 and c[idx - 1] == CELL_EMPTY and c[below_idx - 1] == CELL_EMPTY
					var can_right: bool = x < w - 1 and c[idx + 1] == CELL_EMPTY and c[below_idx + 1] == CELL_EMPTY
					if can_left and can_right:
						var h_val: int = (x * 374761393 + y_hash) & 0x7FFFFFFF
						h_val = ((h_val ^ (h_val >> 13)) * 1274126177) & 0x7FFFFFFF
						if (h_val & 65536) != 0:
							c[below_idx - 1] = color_id
							s[below_idx - 1] = s[idx]
							c[idx] = CELL_EMPTY
						else:
							c[below_idx + 1] = color_id
							s[below_idx + 1] = s[idx]
							c[idx] = CELL_EMPTY
						moved += 1
					elif can_left:
						c[below_idx - 1] = color_id
						s[below_idx - 1] = s[idx]
						c[idx] = CELL_EMPTY
						moved += 1
					elif can_right:
						c[below_idx + 1] = color_id
						s[below_idx + 1] = s[idx]
						c[idx] = CELL_EMPTY
						moved += 1
					elif enable_micro_avalanches:
						# Gentle organic 2-cell slope avalanche (~35 deg angle of repose)
						var can_av_l: bool = x > 1 and c[idx - 1] == CELL_EMPTY and c[below_idx - 2] == CELL_EMPTY
						var can_av_r: bool = x < w - 2 and c[idx + 1] == CELL_EMPTY and c[below_idx + 2] == CELL_EMPTY
						if can_av_l or can_av_r:
							var av_h: int = (x * 374761393 + y_hash) & 0x7FFFFFFF
							av_h = ((av_h ^ (av_h >> 13)) * 1274126177) & 0x7FFFFFFF
							if (av_h & GameFeelConfig.MICRO_AVALANCHE_PROB_MASK) == 0:
								if can_av_l and can_av_r:
									if (av_h & 65536) != 0:
										c[below_idx - 2] = color_id
										s[below_idx - 2] = s[idx]
									else:
										c[below_idx + 2] = color_id
										s[below_idx + 2] = s[idx]
								elif can_av_l:
									c[below_idx - 2] = color_id
									s[below_idx - 2] = s[idx]
								else:
									c[below_idx + 2] = color_id
									s[below_idx + 2] = s[idx]
								c[idx] = CELL_EMPTY
								moved += 1
			x += x_step

	cells = c
	shades = s
	active_chunks = total_chunks
	sleeping_chunks = 0
	return moved


func _step_gravity_chunked() -> int:
	## Dirty-chunk cellular automaton pass.
	## Visits rows bottom-to-top and active chunks in exact row scan order so results are
	## bit-for-bit identical to _step_gravity_full_scan() while skipping sleeping regions.
	## Uses local move-semantics (refcount=1) to eliminate PackedByteArray CoW copies and member lookups.
	var moved: int = 0
	var w: int = width
	var h: int = height
	var cs: int = chunk_size
	var cx_count: int = chunks_x
	var cy_count: int = chunks_y
	var tick_parity: int = gravity_tick_count & 1
	var tick_hash: int = (gravity_tick_count * 1442695041 + rng_seed * 1664525) & 0x7FFFFFFF

	var c: PackedByteArray = cells
	cells = _empty_bytes
	var s: PackedByteArray = shades
	shades = _empty_bytes
	var ca: PackedByteArray = _chunk_active
	_chunk_active = _empty_bytes
	var cn: PackedByteArray = _chunk_next
	_chunk_next = _empty_bytes
	cn.fill(0)

	var processed_chunks: int = 0
	var left_to_right: bool = (tick_parity == 0)
	var x_step: int = 1 if left_to_right else -1
	var cx_start: int = 0 if left_to_right else cx_count - 1
	var cx_end: int = cx_count if left_to_right else -1
	var cx_step: int = 1 if left_to_right else -1
	var guard_pad: int = 2 if enable_micro_avalanches else 1
	var fast_no_av: bool = not enable_micro_avalanches

	for cy: int in range(cy_count - 1, -1, -1):
		var c_row_base: int = cy * cx_count

		var row_has_active: bool = false
		for cx_check: int in range(cx_count):
			if ca[c_row_base + cx_check] != 0:
				row_has_active = true
				processed_chunks += 1
		if not row_has_active:
			continue

		var y_min: int = cy * cs
		var y_max: int = mini(h - 2, y_min + cs - 1)
		if y_max < y_min:
			continue

		for y: int in range(y_max, y_min - 1, -1):
			var row_offset: int = y * w
			var below_offset: int = row_offset + w
			var y_hash: int = (y * 668265263 + tick_hash) & 0x7FFFFFFF

			var cx: int = cx_start
			while cx != cx_end:
				if ca[c_row_base + cx] != 0:
					var chunk_x0: int = cx * cs
					var chunk_x1: int = mini(w - 1, chunk_x0 + cs - 1)
					var chunk_moved: bool = false
					var touched_left: bool = false
					var touched_right: bool = false
					var left_guard: int = chunk_x0 + guard_pad
					var right_guard: int = chunk_x1 - guard_pad

					if fast_no_av and chunk_x0 > 0 and chunk_x1 < w - 1:
						var idx: int = row_offset + (chunk_x0 if left_to_right else chunk_x1)
						var idx_end: int = row_offset + ((chunk_x1 + 1) if left_to_right else (chunk_x0 - 1))
						var l_guard_idx: int = row_offset + left_guard
						var r_guard_idx: int = row_offset + right_guard
						while idx != idx_end:
							var color_id: int = c[idx]
							if color_id == 0 or color_id == 255:
								idx += x_step
								continue
							var below_idx: int = idx + w
							if c[below_idx] == 0:
								c[below_idx] = color_id
								s[below_idx] = s[idx]
								c[idx] = 0
								moved += 1
								chunk_moved = true
								if idx <= l_guard_idx:
									touched_left = true
								elif idx >= r_guard_idx:
									touched_right = true
							else:
								var l_empty: bool = c[idx - 1] == 0
								var r_empty: bool = c[idx + 1] == 0
								if l_empty or r_empty:
									var can_left: bool = l_empty and c[below_idx - 1] == 0
									var can_right: bool = r_empty and c[below_idx + 1] == 0
									if can_left and can_right:
										var h_val: int = ((idx - row_offset) * 374761393 + y_hash) & 0x7FFFFFFF
										h_val = ((h_val ^ (h_val >> 13)) * 1274126177) & 0x7FFFFFFF
										if (h_val & 65536) != 0:
											c[below_idx - 1] = color_id
											s[below_idx - 1] = s[idx]
										else:
											c[below_idx + 1] = color_id
											s[below_idx + 1] = s[idx]
										c[idx] = 0
										moved += 1
										chunk_moved = true
										if idx <= l_guard_idx:
											touched_left = true
										if idx >= r_guard_idx:
											touched_right = true
									elif can_left:
										c[below_idx - 1] = color_id
										s[below_idx - 1] = s[idx]
										c[idx] = 0
										moved += 1
										chunk_moved = true
										if idx <= l_guard_idx:
											touched_left = true
										if idx >= r_guard_idx:
											touched_right = true
									elif can_right:
										c[below_idx + 1] = color_id
										s[below_idx + 1] = s[idx]
										c[idx] = 0
										moved += 1
										chunk_moved = true
										if idx <= l_guard_idx:
											touched_left = true
										if idx >= r_guard_idx:
											touched_right = true
							idx += x_step
					else:
						var x: int = chunk_x0 if left_to_right else chunk_x1
						var x_end: int = (chunk_x1 + 1) if left_to_right else (chunk_x0 - 1)
						while x != x_end:
							var idx: int = row_offset + x
							var color_id: int = c[idx]
							if color_id == CELL_EMPTY or color_id == CELL_SOLID:
								x += x_step
								continue
							var below_idx: int = below_offset + x
							if c[below_idx] == CELL_EMPTY:
								c[below_idx] = color_id
								s[below_idx] = s[idx]
								c[idx] = CELL_EMPTY
								moved += 1
								chunk_moved = true
								if x <= left_guard:
									touched_left = true
								elif x >= right_guard:
									touched_right = true
							else:
								var can_left: bool = x > 0 and c[idx - 1] == CELL_EMPTY and c[below_idx - 1] == CELL_EMPTY
								var can_right: bool = x < w - 1 and c[idx + 1] == CELL_EMPTY and c[below_idx + 1] == CELL_EMPTY
								if can_left and can_right:
									var h_val: int = (x * 374761393 + y_hash) & 0x7FFFFFFF
									h_val = ((h_val ^ (h_val >> 13)) * 1274126177) & 0x7FFFFFFF
									if (h_val & 65536) != 0:
										c[below_idx - 1] = color_id
										s[below_idx - 1] = s[idx]
										c[idx] = CELL_EMPTY
									else:
										c[below_idx + 1] = color_id
										s[below_idx + 1] = s[idx]
										c[idx] = CELL_EMPTY
									moved += 1
									chunk_moved = true
									if x <= left_guard:
										touched_left = true
									if x >= right_guard:
										touched_right = true
								elif can_left:
									c[below_idx - 1] = color_id
									s[below_idx - 1] = s[idx]
									c[idx] = CELL_EMPTY
									moved += 1
									chunk_moved = true
									if x <= left_guard:
										touched_left = true
									if x >= right_guard:
										touched_right = true
								elif can_right:
									c[below_idx + 1] = color_id
									s[below_idx + 1] = s[idx]
									c[idx] = CELL_EMPTY
									moved += 1
									chunk_moved = true
									if x <= left_guard:
										touched_left = true
									if x >= right_guard:
										touched_right = true
								elif enable_micro_avalanches:
									var can_av_l: bool = x > 1 and c[idx - 1] == CELL_EMPTY and c[below_idx - 2] == CELL_EMPTY
									var can_av_r: bool = x < w - 2 and c[idx + 1] == CELL_EMPTY and c[below_idx + 2] == CELL_EMPTY
									if can_av_l or can_av_r:
										var av_h: int = (x * 374761393 + y_hash) & 0x7FFFFFFF
										av_h = ((av_h ^ (av_h >> 13)) * 1274126177) & 0x7FFFFFFF
										if (av_h & GameFeelConfig.MICRO_AVALANCHE_PROB_MASK) == 0:
											if can_av_l and can_av_r:
												if (av_h & 65536) != 0:
													c[below_idx - 2] = color_id
													s[below_idx - 2] = s[idx]
												else:
													c[below_idx + 2] = color_id
													s[below_idx + 2] = s[idx]
											elif can_av_l:
												c[below_idx - 2] = color_id
												s[below_idx - 2] = s[idx]
											else:
												c[below_idx + 2] = color_id
												s[below_idx + 2] = s[idx]
											c[idx] = CELL_EMPTY
											moved += 1
											chunk_moved = true
											if x <= left_guard:
												touched_left = true
											if x >= right_guard:
												touched_right = true
										else:
											cn[c_row_base + cx] = 1
							x += x_step

					if chunk_moved:
						cn[c_row_base + cx] = 1
						if touched_left and cx > 0:
							cn[c_row_base + cx - 1] = 1
							ca[c_row_base + cx - 1] = 1
							if cy > 0:
								cn[c_row_base - cx_count + cx - 1] = 1
								ca[c_row_base - cx_count + cx - 1] = 1
							if cy + 1 < cy_count:
								cn[c_row_base + cx_count + cx - 1] = 1
						if touched_right and cx + 1 < cx_count:
							cn[c_row_base + cx + 1] = 1
							ca[c_row_base + cx + 1] = 1
							if cy > 0:
								cn[c_row_base - cx_count + cx + 1] = 1
								ca[c_row_base - cx_count + cx + 1] = 1
							if cy + 1 < cy_count:
								cn[c_row_base + cx_count + cx + 1] = 1
						if y == y_min and cy > 0:
							cn[c_row_base - cx_count + cx] = 1
							ca[c_row_base - cx_count + cx] = 1
							if cx > 0:
								cn[c_row_base - cx_count + cx - 1] = 1
								ca[c_row_base - cx_count + cx - 1] = 1
							if cx + 1 < cx_count:
								cn[c_row_base - cx_count + cx + 1] = 1
								ca[c_row_base - cx_count + cx + 1] = 1
						if y == y_max and cy + 1 < cy_count:
							cn[c_row_base + cx_count + cx] = 1
				cx += cx_step

	cells = c
	shades = s
	_chunk_active = cn
	_chunk_next = ca

	active_chunks = processed_chunks
	sleeping_chunks = total_chunks - processed_chunks
	return moved


func get_state_hash() -> int:
	# Deterministic FNV-1a style hash over cells + shades
	var h: int = 2166136261
	var size: int = cells.size()
	for i: int in range(size):
		h = ((h ^ cells[i]) * 16777619) & 0x7FFFFFFF
	return h


func load_subdivided_from(src: SandSimulation, scale_factor: int, p_seed: int = 2026001) -> void:
	## Subdivides every cell of a canonical logical artwork into an exact SxS grid of independent
	## fine sand grains (scale_factor = 1, 2, or 3), preserving exact silhouette, border geometry,
	## and exact per-color proportions (color_counts[c] == src.color_counts[c] * S * S).
	var s: int = clampi(scale_factor, 1, 3)
	resize(src.width * s, src.height * s, p_seed)
	var src_w: int = src.width
	var src_h: int = src.height
	var dst_w: int = width
	var src_c: PackedByteArray = src.cells
	var src_s: PackedByteArray = src.shades
	var rng_state: int = (p_seed * 1664525 + 1013904223) & 0x7FFFFFFF

	for ly: int in range(src_h):
		var src_row: int = ly * src_w
		var base_y: int = ly * s
		for lx: int in range(src_w):
			var cid: int = src_c[src_row + lx]
			if cid == CELL_EMPTY:
				continue
			var base_x: int = lx * s
			if cid == CELL_SOLID:
				for sy: int in range(s):
					var dst_row_s: int = (base_y + sy) * dst_w
					for sx: int in range(s):
						cells[dst_row_s + base_x + sx] = CELL_SOLID
						shades[dst_row_s + base_x + sx] = 128
			else:
				var parent_sh: int = src_s[src_row + lx]
				for sy: int in range(s):
					var dst_row: int = (base_y + sy) * dst_w
					for sx: int in range(s):
						# Individual deterministic quartz micro-variation per sub-grain (no chunky NxN blocks!)
						rng_state = (rng_state * 1664525 + 1013904223) & 0x7FFFFFFF
						var jitter: int = ((rng_state >> 16) & 127) - 64
						var grain_sh: int = clampi((parent_sh + jitter * 2 + (rng_state & 63) - 32), 0, 255)
						var di: int = dst_row + base_x + sx
						cells[di] = cid
						shades[di] = grain_sh
						total_particles += 1
						color_counts[cid] += 1

	hold_until_extraction = src.hold_until_extraction
	sleep_all_chunks()
	_mark_state_changed()


func clone_state() -> SandSimulation:
	## Deep-copies simulation state (cells, shades, counts, chunks, counters) without collectors.
	## Used by PuzzleSolver & DifficultyAnalyzer to branch deterministically over real sand physics.
	var copy: SandSimulation = SandSimulation.new(width, height, rng_seed)
	copy.cells = cells.duplicate()
	copy.shades = shades.duplicate()
	copy.color_counts = color_counts.duplicate()
	copy.extracted_by_color = extracted_by_color.duplicate()
	copy._shade_rng_state = _shade_rng_state
	copy.fixed_dt = fixed_dt
	copy.speed_scale = speed_scale
	copy.gravity_rate = gravity_rate
	copy._gravity_accum = _gravity_accum
	copy.max_steps_per_frame = max_steps_per_frame
	copy.paused = paused
	copy.hold_until_extraction = hold_until_extraction
	copy.accumulator = accumulator
	copy.use_dirty_chunks = use_dirty_chunks
	copy.chunk_size = chunk_size
	copy.chunks_x = chunks_x
	copy.chunks_y = chunks_y
	copy.total_chunks = total_chunks
	copy.active_chunks = active_chunks
	copy.sleeping_chunks = sleeping_chunks
	copy._chunk_active = _chunk_active.duplicate()
	copy._chunk_next = _chunk_next.duplicate()
	copy.tick_count = tick_count
	copy.gravity_tick_count = gravity_tick_count
	copy.total_particles = total_particles
	copy.active_particles = active_particles
	copy.drained_particles = drained_particles
	copy.total_collected_particles = total_collected_particles
	copy.outlet_open = outlet_open
	copy.outlet_x_start = outlet_x_start
	copy.outlet_x_end = outlet_x_end
	copy.outlet_y = outlet_y
	copy.drain_rate_per_tick = drain_rate_per_tick
	copy.state_revision = state_revision
	copy.is_dirty = true
	return copy


func get_bottom_accessible_colors(row_y: int = -1, x_start: int = 2, x_end: int = -1) -> PackedInt32Array:
	## Counts physically accessible sand grains per color (1..6) on the extraction surface row.
	var counts: PackedInt32Array = PackedInt32Array()
	counts.resize(8)
	counts.fill(0)
	var ry: int = (height - 3) if row_y < 0 else clampi(row_y, 0, height - 1)
	var x0: int = clampi(x_start, 0, width - 1)
	var x1: int = clampi((width - 3) if x_end < 0 else x_end, x0, width - 1)
	var row_base: int = ry * width
	for x: int in range(x0, x1 + 1):
		var v: int = cells[row_base + x]
		if v >= 1 and v <= 6:
			counts[v] += 1
	return counts


func load_from_cells(p_cells: PackedByteArray, p_seed: int = -1) -> bool:
	## Loads an externally provided cell array (e.g. RLE-decoded or PNG-quantized artwork)
	## preserving exact counts, deterministic shades, and pre-interaction hold.
	if p_cells.size() != width * height:
		return false
	clear()
	if p_seed >= 0:
		reset_rng(p_seed)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = rng_seed
	for y: int in range(height):
		var row_base: int = y * width
		for x: int in range(width):
			var v: int = p_cells[row_base + x]
			if v == CELL_SOLID:
				set_solid(x, y)
			elif v > CELL_EMPTY and v < CELL_SOLID:
				set_particle(x, y, v, rng.randi_range(68, 214))
	var gate_half: int = maxi(4, int(float(width) * 0.09))
	var mid_x: int = width >> 1
	var recommended_drain: int = maxi(8, int(round(float(width) * 0.09)))
	configure_outlet(mid_x - gate_half, mid_x + gate_half, recommended_drain, height - 3)
	set_outlet_open(false)
	set_hold_until_extraction(true)
	sleep_all_chunks()
	return true
