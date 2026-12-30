class_name GarageMove
extends RefCounted

## Cozy Sand — Garage Challenge Discrete Atomic Slide Move (M9 Phase A/B).
## Rule A.2: Any continuous slide of >= 1 cell along a vehicle's axis counts as EXACTLY 1 move.
## Returning to origin (delta == 0) is NOT a valid move and is never recorded.

var vehicle_id: String = ""
var vehicle_index: int = -1
var from_pos: Vector2i = Vector2i.ZERO
var to_pos: Vector2i = Vector2i.ZERO
var delta: int = 0
var is_exit_move: bool = false


func _init(
	p_vehicle_id: String = "",
	p_vehicle_index: int = -1,
	p_from: Vector2i = Vector2i.ZERO,
	p_to: Vector2i = Vector2i.ZERO,
	p_delta: int = 0,
	p_is_exit: bool = false
) -> void:
	vehicle_id = p_vehicle_id
	vehicle_index = p_vehicle_index
	from_pos = p_from
	to_pos = p_to
	delta = p_delta
	is_exit_move = p_is_exit


func is_valid() -> bool:
	return vehicle_id != "" and delta != 0 and from_pos != to_pos


func to_dict() -> Dictionary:
	return {
		"vid": vehicle_id,
		"vidx": vehicle_index,
		"from": [from_pos.x, from_pos.y],
		"to": [to_pos.x, to_pos.y],
		"delta": delta,
		"exit": is_exit_move,
	}


static func from_dict(d: Dictionary) -> GarageMove:
	var f_arr: Array = d.get("from", [0, 0]) as Array
	var t_arr: Array = d.get("to", [0, 0]) as Array
	var fp: Vector2i = Vector2i(int(f_arr[0]), int(f_arr[1])) if f_arr.size() >= 2 else Vector2i.ZERO
	var tp: Vector2i = Vector2i(int(t_arr[0]), int(t_arr[1])) if t_arr.size() >= 2 else Vector2i.ZERO
	return GarageMove.new(
		str(d.get("vid", "")),
		int(d.get("vidx", -1)),
		fp,
		tp,
		int(d.get("delta", 0)),
		bool(d.get("exit", false))
	)


func describe_es(is_horizontal: bool) -> String:
	var steps: int = absi(delta)
	var unit: String = "casilla" if steps == 1 else "casillas"
	if is_exit_move:
		return "¡Desliza el auto de Camila hacia la salida!"
	if is_horizontal:
		var dir_str: String = "la derecha" if delta > 0 else "la izquierda"
		return "Desliza %d %s hacia %s" % [steps, unit, dir_str]
	var dir_v: String = "abajo" if delta > 0 else "arriba"
	return "Desliza %d %s hacia %s" % [steps, unit, dir_v]
