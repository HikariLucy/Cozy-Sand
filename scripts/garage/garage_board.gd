class_name GarageBoard
extends RefCounted

## Cozy Sand — Pure Headless Sliding Garage Board State (M9 Phase A/B).
## Maintains a compact PackedInt32Array occupancy grid (-1 empty, -2 obstacle, 0..N-1 vehicle idx)
## and enforces all discrete grid collision, boundary, obstacle, and exit rules deterministically.
## Supports O(1) 3-bit integer state packing for exact BFS solving (up to 20 vehicles in 1 int64).

const CELL_EMPTY: int = -1
const CELL_OBSTACLE: int = -2

var grid_w: int = 6
var grid_h: int = 6
var exit_row: int = 2
var obstacles: Array[Vector2i] = []
var vehicles: Array[GarageVehicle] = []
var hero_index: int = -1

var _grid: PackedInt32Array = PackedInt32Array()
var _id_to_index: Dictionary = {}


func load_from_level(level: GarageLevelData) -> bool:
	grid_w = level.grid_w
	grid_h = level.grid_h
	exit_row = level.exit_row
	obstacles.clear()
	for o: Vector2i in level.obstacles:
		obstacles.append(o)
	vehicles.clear()
	_id_to_index.clear()
	hero_index = -1
	for i: int in range(level.vehicles.size()):
		var v: GarageVehicle = level.vehicles[i].duplicate_vehicle()
		vehicles.append(v)
		_id_to_index[v.id] = i
		if v.is_hero:
			hero_index = i
	return rebuild_grid()


func duplicate_board() -> GarageBoard:
	var b: GarageBoard = GarageBoard.new()
	b.grid_w = grid_w
	b.grid_h = grid_h
	b.exit_row = exit_row
	for o: Vector2i in obstacles:
		b.obstacles.append(o)
	for i: int in range(vehicles.size()):
		var cv: GarageVehicle = vehicles[i].duplicate_vehicle()
		b.vehicles.append(cv)
		b._id_to_index[cv.id] = i
	b.hero_index = hero_index
	b._grid = _grid.duplicate()
	return b


func rebuild_grid() -> bool:
	## Rebuilds occupancy grid and returns false if any obstacle/vehicle is out of bounds or overlaps!
	_grid.resize(grid_w * grid_h)
	_grid.fill(CELL_EMPTY)
	var valid: bool = true

	for o: Vector2i in obstacles:
		if not is_in_bounds(o.x, o.y):
			valid = false
			continue
		var oi: int = o.y * grid_w + o.x
		if _grid[oi] != CELL_EMPTY:
			valid = false
		_grid[oi] = CELL_OBSTACLE

	for i: int in range(vehicles.size()):
		var v: GarageVehicle = vehicles[i]
		for k: int in range(v.length):
			var cx: int = v.col + k if v.is_horizontal else v.col
			var cy: int = v.row if v.is_horizontal else v.row + k
			if not is_in_bounds(cx, cy):
				valid = false
				continue
			var ci: int = cy * grid_w + cx
			if _grid[ci] != CELL_EMPTY:
				valid = false
			_grid[ci] = i
	return valid


func is_in_bounds(cx: int, cy: int) -> bool:
	return cx >= 0 and cx < grid_w and cy >= 0 and cy < grid_h


func get_cell(cx: int, cy: int) -> int:
	if not is_in_bounds(cx, cy):
		return CELL_OBSTACLE
	return _grid[cy * grid_w + cx]


func get_vehicle_index(vehicle_id: String) -> int:
	return int(_id_to_index.get(vehicle_id, -1))


func get_vehicle(vehicle_id: String) -> GarageVehicle:
	var idx: int = get_vehicle_index(vehicle_id)
	if idx < 0 or idx >= vehicles.size():
		return null
	return vehicles[idx]


func get_hero() -> GarageVehicle:
	if hero_index < 0 or hero_index >= vehicles.size():
		return null
	return vehicles[hero_index]


func get_slide_bounds(vehicle_idx: int) -> Vector2i:
	## Returns Vector2i(min_delta, max_delta) along the vehicle's longitudinal axis.
	## min_delta <= 0 (left / up), max_delta >= 0 (right / down).
	if vehicle_idx < 0 or vehicle_idx >= vehicles.size():
		return Vector2i.ZERO
	var v: GarageVehicle = vehicles[vehicle_idx]
	var min_d: int = 0
	var max_d: int = 0

	if v.is_horizontal:
		var c_left: int = v.col - 1
		while c_left >= 0 and _grid[v.row * grid_w + c_left] == CELL_EMPTY:
			min_d -= 1
			c_left -= 1
		var c_right: int = v.col + v.length
		while c_right < grid_w and _grid[v.row * grid_w + c_right] == CELL_EMPTY:
			max_d += 1
			c_right += 1
	else:
		var r_up: int = v.row - 1
		while r_up >= 0 and _grid[r_up * grid_w + v.col] == CELL_EMPTY:
			min_d -= 1
			r_up -= 1
		var r_down: int = v.row + v.length
		while r_down < grid_h and _grid[r_down * grid_w + v.col] == CELL_EMPTY:
			max_d += 1
			r_down += 1

	return Vector2i(min_d, max_d)


func can_slide(vehicle_idx: int, delta: int) -> bool:
	if delta == 0 or vehicle_idx < 0 or vehicle_idx >= vehicles.size():
		return false
	var bounds: Vector2i = get_slide_bounds(vehicle_idx)
	return delta >= bounds.x and delta <= bounds.y


func apply_slide(vehicle_idx: int, delta: int) -> GarageMove:
	## Attempts to slide vehicle `vehicle_idx` by `delta` cells along its axis.
	## Returns a valid GarageMove on success, or an invalid GarageMove (delta == 0) if blocked/illegal.
	if not can_slide(vehicle_idx, delta):
		return GarageMove.new()
	var v: GarageVehicle = vehicles[vehicle_idx]
	var from_p: Vector2i = Vector2i(v.col, v.row)

	# Clear old cells
	for k: int in range(v.length):
		var ox: int = v.col + k if v.is_horizontal else v.col
		var oy: int = v.row if v.is_horizontal else v.row + k
		_grid[oy * grid_w + ox] = CELL_EMPTY

	# Move vehicle
	if v.is_horizontal:
		v.col += delta
	else:
		v.row += delta

	# Occupy new cells
	for k: int in range(v.length):
		var nx: int = v.col + k if v.is_horizontal else v.col
		var ny: int = v.row if v.is_horizontal else v.row + k
		_grid[ny * grid_w + nx] = vehicle_idx

	var to_p: Vector2i = Vector2i(v.col, v.row)
	var exit_hit: bool = v.is_hero and v.is_horizontal and v.row == exit_row and (v.col + v.length == grid_w)
	return GarageMove.new(v.id, vehicle_idx, from_p, to_p, delta, exit_hit)


func is_solved() -> bool:
	## Official Goal Predicate (Phase A.2): Camila's hero vehicle has reached the right exit gate.
	if hero_index < 0 or hero_index >= vehicles.size():
		return false
	var hero: GarageVehicle = vehicles[hero_index]
	return hero.is_hero and hero.is_horizontal and hero.row == exit_row and (hero.col + hero.length == grid_w)


func is_exit_path_clear() -> bool:
	## Returns true when zero obstacles/vehicles sit between Camila's hero front and the exit gate!
	if hero_index < 0 or hero_index >= vehicles.size():
		return false
	var hero: GarageVehicle = vehicles[hero_index]
	if not hero.is_horizontal or hero.row != exit_row:
		return false
	for c: int in range(hero.col + hero.length, grid_w):
		if _grid[exit_row * grid_w + c] != CELL_EMPTY:
			return false
	return true


func count_exit_blockers() -> int:
	## Exact number of distinct vehicles/obstacles currently blocking Camila's exit lane.
	if hero_index < 0 or hero_index >= vehicles.size():
		return 0
	var hero: GarageVehicle = vehicles[hero_index]
	if not hero.is_horizontal or hero.row != exit_row:
		return 0
	var seen: Dictionary = {}
	var blockers: int = 0
	for c: int in range(hero.col + hero.length, grid_w):
		var cell_v: int = _grid[exit_row * grid_w + c]
		if cell_v == CELL_OBSTACLE:
			blockers += 1
		elif cell_v >= 0 and not seen.has(cell_v):
			seen[cell_v] = true
			blockers += 1
	return blockers


func pack_state_int() -> int:
	## Packs all vehicle longitudinal coordinates (0..6 -> 3 bits each) into a single 64-bit int.
	## Valid for up to GarageRules.MAX_PACKED_VEHICLES (20 vehicles).
	var key: int = 0
	for i: int in range(vehicles.size()):
		var v: GarageVehicle = vehicles[i]
		var pos: int = v.col if v.is_horizontal else v.row
		key |= (pos & 7) << (i * 3)
	return key


func unpack_state_int(state_key: int) -> void:
	for i: int in range(vehicles.size()):
		var pos: int = (state_key >> (i * 3)) & 7
		vehicles[i].set_axis_pos(pos)
	rebuild_grid()


func get_positions_array() -> Array[int]:
	var arr: Array[int] = []
	for v: GarageVehicle in vehicles:
		arr.append(v.get_axis_pos())
	return arr


func restore_positions_array(positions: Array) -> bool:
	if positions.size() != vehicles.size():
		return false
	for i: int in range(vehicles.size()):
		vehicles[i].set_axis_pos(int(positions[i]))
	return rebuild_grid()
