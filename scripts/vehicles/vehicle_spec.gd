class_name VehicleSpec
extends RefCounted

## Pure data specification of a vehicle in the parking grid (XZ plane).

enum VehicleType {
	SMALL_CAR = 0,
	MINIBUS = 1,
	LONG_BUS = 2,
}

var id: String = ""
var display_name: String = ""
var vehicle_type: VehicleType = VehicleType.SMALL_CAR
var color_id: int = AppConfig.COLOR_STRAWBERRY
var position: Vector2 = Vector2.ZERO
var direction: Vector2 = Vector2.RIGHT
var speed: float = 7.5
var exited: bool = false


func _init(
	p_id: String = "v0",
	p_type: VehicleType = VehicleType.SMALL_CAR,
	p_color_id: int = AppConfig.COLOR_STRAWBERRY,
	p_position: Vector2 = Vector2.ZERO,
	p_direction: Vector2 = Vector2.RIGHT,
	p_display_name: String = ""
) -> void:
	id = p_id
	vehicle_type = p_type
	color_id = p_color_id
	position = p_position
	direction = p_direction.normalized() if p_direction.length_squared() > 0.0001 else Vector2.RIGHT
	display_name = p_display_name if p_display_name != "" else "%s (%s)" % [get_type_label(), id]


func get_dimensions() -> Vector3:
	# Returns Vector3(width_x, height_y, length_forward)
	match vehicle_type:
		VehicleType.SMALL_CAR:
			return Vector3(1.05, 0.78, 1.85)
		VehicleType.MINIBUS:
			return Vector3(1.12, 0.96, 2.75)
		VehicleType.LONG_BUS:
			return Vector3(1.18, 1.08, 3.75)
		_:
			return Vector3(1.05, 0.78, 1.85)


func get_width() -> float:
	return get_dimensions().x


func get_height() -> float:
	return get_dimensions().y


func get_length() -> float:
	return get_dimensions().z


func get_capacity() -> int:
	match vehicle_type:
		VehicleType.SMALL_CAR:
			return 10
		VehicleType.MINIBUS:
			return 20
		VehicleType.LONG_BUS:
			return 30
		_:
			return 10


func get_type_label() -> String:
	match vehicle_type:
		VehicleType.SMALL_CAR:
			return "Auto"
		VehicleType.MINIBUS:
			return "Minibus"
		VehicleType.LONG_BUS:
			return "Bus"
		_:
			return "Vehicle"


func get_corners_2d() -> Array[Vector2]:
	var fwd: Vector2 = direction.normalized()
	var right: Vector2 = Vector2(-fwd.y, fwd.x)
	var half_l: float = get_length() * 0.5
	var half_w: float = get_width() * 0.5
	var f_vec: Vector2 = fwd * half_l
	var r_vec: Vector2 = right * half_w
	return [
		position + f_vec + r_vec,
		position + f_vec - r_vec,
		position - f_vec - r_vec,
		position - f_vec + r_vec,
	]
