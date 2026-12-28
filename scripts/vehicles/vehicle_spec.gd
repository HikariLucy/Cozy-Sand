class_name VehicleSpec
extends RefCounted

## Pure data specification of a vehicle in the parking grid (XZ plane).
## Supports 3 vehicle classes (Small Car, Minibus, Long Bus) and 8 orientations (4 cardinal + 4 diagonal).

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

var speed: float = 8.5
var capacity: int = 0
var collected_sand: int = 0
var assigned_slot: int = -1
var state: VehicleState = VehicleState.PARKED
var exited: bool = false

# Smooth multi-waypoint path for road transit & station arrival
var waypoints: Array[Vector2] = []
var waypoint_index: int = 0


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
	collected_sand = 0
	assigned_slot = -1
	state = VehicleState.PARKED
	exited = false
	waypoints.clear()
	waypoint_index = 0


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
	return get_dimensions().x


func get_height() -> float:
	return get_dimensions().y


func get_length() -> float:
	return get_dimensions().z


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


func get_fill_ratio() -> float:
	var cap: int = get_capacity()
	if cap <= 0:
		return 1.0
	return clampf(float(collected_sand) / float(cap), 0.0, 1.0)


func is_parked() -> bool:
	return state == VehicleState.PARKED and not exited


func is_occupying_lot() -> bool:
	return (state == VehicleState.PARKED or state == VehicleState.EXITING_LOT) and not exited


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


func get_corners_2d(padding: float = 0.0) -> Array[Vector2]:
	var fwd: Vector2 = direction.normalized()
	var right: Vector2 = Vector2(-fwd.y, fwd.x)
	var half_l: float = maxf(0.05, get_length() * 0.5 + padding)
	var half_w: float = maxf(0.05, get_width() * 0.5 + padding)
	var f_vec: Vector2 = fwd * half_l
	var r_vec: Vector2 = right * half_w
	return [
		position + f_vec + r_vec,
		position + f_vec - r_vec,
		position - f_vec - r_vec,
		position - f_vec + r_vec,
	]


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
