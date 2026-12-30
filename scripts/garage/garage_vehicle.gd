class_name GarageVehicle
extends RefCounted

## Cozy Sand — Garage Challenge Logical Vehicle Entity (M9 Phase A/B).
## Pure headless representation of a sliding vehicle locked to a single longitudinal axis.
## - Horizontal vehicle: occupies (col .. col + length - 1, row), slides along X (cols).
## - Vertical vehicle:   occupies (col, row .. row + length - 1), slides along Y (rows).
## - Hero vehicle (`is_hero = true`): Camila's signature vehicle; always horizontal on `exit_row`,
##   length 2, visually distinguished by cherry emblem/stripes/crown badge (not color alone!).

var id: String = ""
var col: int = 0
var row: int = 0
var length: int = 2
var is_horizontal: bool = true
var color_id: int = 1
var is_hero: bool = false
var v_type: VehicleSpec.VehicleType = VehicleSpec.VehicleType.SMALL_CAR


func _init(
	p_id: String = "",
	p_col: int = 0,
	p_row: int = 0,
	p_length: int = 2,
	p_horizontal: bool = true,
	p_color_id: int = 1,
	p_is_hero: bool = false,
	p_v_type: VehicleSpec.VehicleType = VehicleSpec.VehicleType.SMALL_CAR
) -> void:
	id = p_id
	col = p_col
	row = p_row
	length = clampi(p_length, 2, 3)
	is_horizontal = p_horizontal
	color_id = clampi(p_color_id, 1, 6)
	is_hero = p_is_hero
	if p_length >= 3:
		v_type = VehicleSpec.VehicleType.LONG_BUS
	else:
		v_type = p_v_type if p_v_type != VehicleSpec.VehicleType.LONG_BUS else VehicleSpec.VehicleType.SMALL_CAR


func get_axis_pos() -> int:
	return col if is_horizontal else row


func set_axis_pos(pos: int) -> void:
	if is_horizontal:
		col = pos
	else:
		row = pos


func get_occupied_cells() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for k: int in range(length):
		if is_horizontal:
			out.append(Vector2i(col + k, row))
		else:
			out.append(Vector2i(col, row + k))
	return out


func duplicate_vehicle() -> GarageVehicle:
	return GarageVehicle.new(id, col, row, length, is_horizontal, color_id, is_hero, v_type)


func to_dict() -> Dictionary:
	return {
		"id": id,
		"col": col,
		"row": row,
		"length": length,
		"horiz": is_horizontal,
		"color": color_id,
		"hero": is_hero,
		"type": int(v_type),
	}


static func from_dict(d: Dictionary) -> GarageVehicle:
	var ln: int = clampi(int(d.get("length", 2)), 2, 3)
	var vt: VehicleSpec.VehicleType = VehicleSpec.VehicleType.LONG_BUS if ln >= 3 else (int(d.get("type", 0)) as VehicleSpec.VehicleType)
	return GarageVehicle.new(
		str(d.get("id", "v0")),
		int(d.get("col", 0)),
		int(d.get("row", 0)),
		ln,
		bool(d.get("horiz", true)),
		clampi(int(d.get("color", 1)), 1, 6),
		bool(d.get("hero", false)),
		vt
	)
