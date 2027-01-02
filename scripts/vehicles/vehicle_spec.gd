class_name VehicleSpec
extends RefCounted

## Pure data specification of a vehicle in the parking grid & road traffic system (XZ plane).
## Supports 3 vehicle classes (Small Car, Minibus, Long Bus), 8 orientations (4 cardinal + 4 diagonal),
## smooth acceleration/braking kinematics, and exact OBB corner queries at arbitrary poses.

enum VehicleType {
	SMALL_CAR = 0,
	MINIBUS = 1,
	LONG_BUS = 2,
}

enum VehicleState {
	PARKED = 0,
	EXITING_LOT = 1,
	TRAVELING_TO_SLOT = 2,
	IN_STATION = 3,
	DEPARTING_STATION = 4,
	COMPLETED = 5,
}

# 8 canonical normalized exit directions on XZ plane (+X = East, +Y/+Z = South)
const DIR_N: Vector2 = Vector2(0.0, -1.0)
const DIR_NE: Vector2 = Vector2(0.70710678, -0.70710678)
const DIR_E: Vector2 = Vector2(1.0, 0.0)
const DIR_SE: Vector2 = Vector2(0.70710678, 0.70710678)
const DIR_S: Vector2 = Vector2(0.0, 1.0)
const DIR_SW: Vector2 = Vector2(-0.70710678, 0.70710678)
const DIR_W: Vector2 = Vector2(-1.0, 0.0)
const DIR_NW: Vector2 = Vector2(-0.70710678, -0.70710678)

var id: String = ""
var display_name: String = ""
var vehicle_type: VehicleType = VehicleType.SMALL_CAR
var color_id: int = AppConfig.COLOR_STRAWBERRY
var position: Vector2 = Vector2.ZERO
var direction: Vector2 = Vector2.RIGHT
var spawn_position: Vector2 = Vector2.ZERO
var spawn_direction: Vector2 = Vector2.RIGHT

var speed: float = GameFeelConfig.BASE_VEHICLE_SPEED
var dash_cruise_speed: float = 0.0
var current_speed: float = 0.0
var is_waiting_traffic: bool = false
var wait_ticks: int = 0
var max_wait_ticks: int = 0
var stall_ticks: int = 0
var last_progress_pos: Vector2 = Vector2.ZERO
var tap_order: int = 0
var merge_point: Vector2 = Vector2.ZERO
var capacity: int = 0
var physical_capacity: int = 0
var collected_sand: int = 0
var assigned_slot: int = -1
var state: VehicleState = VehicleState.PARKED
var exited: bool = false

# Smooth multi-waypoint rounded polyline for road transit, station entry & departure
var waypoints: Array[Vector2] = []
var waypoint_index: int = 0
var lot_exit_waypoint_index: int = 1

# M10.1 Dynamic Station ("Paseo de las Mareas") continuous loop state (unused in M9 fixed mode)
var loop_s: float = -1.0
var loop_laps: int = 0
var loop_on_collect_pass: bool = false
var prev_collect_grid_x: int = -1
var loop_lap_start_hash: int = -1
var loop_lap_start_collected: int = 0
var loop_stagnant_laps: int = 0


func _init(
	p_id: String = "v0",
	p_type: VehicleType = VehicleType.SMALL_CAR,
	p_color_id: int = AppConfig.COLOR_STRAWBERRY,
	p_position: Vector2 = Vector2.ZERO,
	p_direction: Vector2 = Vector2.RIGHT,
	p_display_name: String = "",
	p_capacity: int = 0
) -> void:
	id = p_id
	vehicle_type = p_type
	color_id = p_color_id
	position = p_position
	direction = p_direction.normalized() if p_direction.length_squared() > 0.0001 else Vector2.RIGHT
	spawn_position = position
	spawn_direction = direction
	capacity = p_capacity
	display_name = p_display_name if p_display_name != "" else "%s (%s)" % [get_type_label(), id]


func reset_to_spawn() -> void:
	position = spawn_position
	direction = spawn_direction
	current_speed = 0.0
	dash_cruise_speed = 0.0
	is_waiting_traffic = false
	wait_ticks = 0
	max_wait_ticks = 0
	stall_ticks = 0
	last_progress_pos = spawn_position
	tap_order = 0
	merge_point = Vector2.ZERO
	collected_sand = 0
	assigned_slot = -1
	state = VehicleState.PARKED
	exited = false
	waypoints.clear()
	waypoint_index = 0
	lot_exit_waypoint_index = 1
	loop_s = -1.0
	loop_laps = 0
	loop_on_collect_pass = false
	prev_collect_grid_x = -1
	loop_lap_start_hash = -1
	loop_lap_start_collected = 0
	loop_stagnant_laps = 0


func is_in_transit() -> bool:
	return state == VehicleState.EXITING_LOT or state == VehicleState.TRAVELING_TO_SLOT or state == VehicleState.DEPARTING_STATION


func is_looping_station() -> bool:
	return state == VehicleState.IN_STATION and loop_s >= 0.0


func get_dimensions() -> Vector3:
	# Returns Vector3(width_x, height_y, length_forward)
	match vehicle_type:
		VehicleType.SMALL_CAR:
			return Vector3(1.06, 0.80, 1.82)
		VehicleType.MINIBUS:
			return Vector3(1.14, 0.96, 2.72)
		VehicleType.LONG_BUS:
			return Vector3(1.20, 1.10, 3.72)
		_:
			return Vector3(1.06, 0.80, 1.82)


func get_width() -> float:
	match vehicle_type:
		VehicleType.SMALL_CAR:
			return 1.06
		VehicleType.MINIBUS:
			return 1.14
		VehicleType.LONG_BUS:
			return 1.20
		_:
			return 1.06


func get_height() -> float:
	match vehicle_type:
		VehicleType.SMALL_CAR:
			return 0.80
		VehicleType.MINIBUS:
			return 0.96
		VehicleType.LONG_BUS:
			return 1.10
		_:
			return 0.80


func get_length() -> float:
	match vehicle_type:
		VehicleType.SMALL_CAR:
			return 1.82
		VehicleType.MINIBUS:
			return 2.72
		VehicleType.LONG_BUS:
			return 3.72
		_:
			return 1.82


func get_turning_radius() -> float:
	match vehicle_type:
		VehicleType.SMALL_CAR:
			return 1.0531
		VehicleType.MINIBUS:
			return 1.4746
		VehicleType.LONG_BUS:
			return 1.9541
		_:
			return 1.0531


func get_capacity() -> int:
	if capacity > 0:
		return capacity
	match vehicle_type:
		VehicleType.SMALL_CAR:
			return 10
		VehicleType.MINIBUS:
			return 20
		VehicleType.LONG_BUS:
			return 30
		_:
			return 10


func get_capacity_weight() -> float:
	match vehicle_type:
		VehicleType.SMALL_CAR:
			return 1.0
		VehicleType.MINIBUS:
			return 1.85
		VehicleType.LONG_BUS:
			return 2.85
		_:
			return 1.0


func get_physical_capacity() -> int:
	if physical_capacity > 0:
		return physical_capacity
	return get_capacity()


func get_effective_cruise_speed() -> float:
	if dash_cruise_speed > 0.0:
		return dash_cruise_speed
	return speed


func get_fill_ratio() -> float:
	var cap: int = get_physical_capacity()
	if cap <= 0:
		return 1.0
	return clampf(float(collected_sand) / float(cap), 0.0, 1.0)


func is_parked() -> bool:
	return state == VehicleState.PARKED and not exited


func is_occupying_lot() -> bool:
	return (state == VehicleState.PARKED or state == VehicleState.EXITING_LOT) and not exited


func is_active_in_world() -> bool:
	return state != VehicleState.COMPLETED and not exited


func get_type_label() -> String:
	match vehicle_type:
		VehicleType.SMALL_CAR:
			return "Auto"
		VehicleType.MINIBUS:
			return "Minibús"
		VehicleType.LONG_BUS:
			return "Bus"
		_:
			return "Vehículo"


func get_corners_at(p_pos: Vector2, p_dir: Vector2, padding: float = 0.0) -> Array[Vector2]:
	var fwd: Vector2 = p_dir.normalized() if p_dir.length_squared() > 0.0001 else Vector2.RIGHT
	var right: Vector2 = Vector2(-fwd.y, fwd.x)
	var half_l: float = maxf(0.05, get_length() * 0.5 + padding)
	var half_w: float = maxf(0.05, get_width() * 0.5 + padding)
	var f_vec: Vector2 = fwd * half_l
	var r_vec: Vector2 = right * half_w
	return [
		p_pos + f_vec + r_vec,
		p_pos + f_vec - r_vec,
		p_pos - f_vec - r_vec,
		p_pos - f_vec + r_vec,
	]


func get_corners_2d(padding: float = 0.0) -> Array[Vector2]:
	return get_corners_at(position, direction, padding)


static func dir_from_key(key: String) -> Vector2:
	match key.to_upper():
		"N":
			return DIR_N
		"NE":
			return DIR_NE
		"E":
			return DIR_E
		"SE":
			return DIR_SE
		"S":
			return DIR_S
		"SW":
			return DIR_SW
		"W":
			return DIR_W
		"NW":
			return DIR_NW
		_:
			return DIR_N
