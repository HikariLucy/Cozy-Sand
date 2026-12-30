class_name GarageLevelData
extends RefCounted

## Cozy Sand — Garage Challenge Versioned Level Resource Data (M9 Phase B/E).
## Decoupled static puzzle definition serialized in resources/garage_levels/garage_levels.json.

const SCHEMA_VERSION: int = 1

var id: String = "G001"
var number: int = 1
var name: String = "Salida de Playa"
var destination_id: String = "dest_01_cherry_beach"
var chapter: int = 1
var grid_w: int = 6
var grid_h: int = 6
var exit_row: int = 2
var obstacles: Array[Vector2i] = []
var vehicles: Array[GarageVehicle] = []

# Pre-audited exact solver & difficulty metadata
var optimal_moves: int = 1
var silver_moves: int = 3
var difficulty_tier: String = "Introductorio"
var explored_states: int = 0
var solve_time_ms: float = 0.0
var structural_signature: String = ""
var solution_moves: Array[Dictionary] = []
var tutorial_hint: String = ""


func get_hero_vehicle() -> GarageVehicle:
	for v: GarageVehicle in vehicles:
		if v.is_hero:
			return v
	return null


func get_occupancy_ratio() -> float:
	var total_cells: int = maxi(1, grid_w * grid_h)
	var occ: int = obstacles.size()
	for v: GarageVehicle in vehicles:
		occ += v.length
	return float(occ) / float(total_cells)


func compute_structural_signature() -> String:
	## Color-permutation-invariant & ID-invariant canonical board signature!
	## Guarantees zero structural duplicates or pure color swaps across all 100 puzzles.
	var parts: Array[String] = []
	parts.append("%dx%d@r%d" % [grid_w, grid_h, exit_row])
	var obs_strs: Array[String] = []
	for o: Vector2i in obstacles:
		obs_strs.append("%d,%d" % [o.x, o.y])
	obs_strs.sort()
	parts.append("O[" + ";".join(obs_strs) + "]")
	var veh_strs: Array[String] = []
	for v: GarageVehicle in vehicles:
		var tag: String = "H*" if v.is_hero else ("H" if v.is_horizontal else "V")
		veh_strs.append("%s%d:%d,%d" % [tag, v.length, v.col, v.row])
	veh_strs.sort()
	parts.append("V[" + ";".join(veh_strs) + "]")
	return "|".join(parts)


func duplicate_level() -> GarageLevelData:
	return GarageLevelData.from_dict(to_dict())


func to_dict() -> Dictionary:
	var obs_arr: Array[Array] = []
	for o: Vector2i in obstacles:
		obs_arr.append([o.x, o.y])
	var veh_arr: Array[Dictionary] = []
	for v: GarageVehicle in vehicles:
		veh_arr.append(v.to_dict())
	var sig: String = structural_signature if structural_signature != "" else compute_structural_signature()
	return {
		"schema": SCHEMA_VERSION,
		"id": id,
		"number": number,
		"name": name,
		"destination_id": destination_id,
		"chapter": chapter,
		"grid_w": grid_w,
		"grid_h": grid_h,
		"exit_row": exit_row,
		"obstacles": obs_arr,
		"vehicles": veh_arr,
		"optimal_moves": optimal_moves,
		"silver_moves": silver_moves if silver_moves >= optimal_moves else GarageRules.compute_silver_threshold(optimal_moves),
		"difficulty_tier": difficulty_tier,
		"explored_states": explored_states,
		"solve_time_ms": solve_time_ms,
		"signature": sig,
		"solution_moves": solution_moves,
		"tutorial_hint": tutorial_hint,
	}


static func from_dict(d: Dictionary) -> GarageLevelData:
	var lvl: GarageLevelData = GarageLevelData.new()
	lvl.id = str(d.get("id", "G001"))
	lvl.number = int(d.get("number", 1))
	lvl.name = str(d.get("name", "Desafío %d" % lvl.number))
	lvl.destination_id = str(d.get("destination_id", "dest_01_cherry_beach"))
	lvl.chapter = clampi(int(d.get("chapter", 1)), 1, 10)
	lvl.grid_w = clampi(int(d.get("grid_w", 6)), GarageRules.MIN_BOARD_SIZE, GarageRules.MAX_BOARD_SIZE)
	lvl.grid_h = clampi(int(d.get("grid_h", 6)), GarageRules.MIN_BOARD_SIZE, GarageRules.MAX_BOARD_SIZE)
	lvl.exit_row = clampi(int(d.get("exit_row", 2)), 0, lvl.grid_h - 1)
	lvl.obstacles.clear()
	for o_raw: Variant in (d.get("obstacles", []) as Array):
		if o_raw is Array and (o_raw as Array).size() >= 2:
			var oa: Array = o_raw as Array
			lvl.obstacles.append(Vector2i(int(oa[0]), int(oa[1])))
	lvl.vehicles.clear()
	for v_raw: Variant in (d.get("vehicles", []) as Array):
		if v_raw is Dictionary:
			lvl.vehicles.append(GarageVehicle.from_dict(v_raw as Dictionary))
	lvl.optimal_moves = maxi(1, int(d.get("optimal_moves", 1)))
	lvl.silver_moves = int(d.get("silver_moves", GarageRules.compute_silver_threshold(lvl.optimal_moves)))
	lvl.difficulty_tier = str(d.get("difficulty_tier", GarageRules.classify_difficulty_tier(lvl.optimal_moves, lvl.chapter, lvl.grid_w)))
	lvl.explored_states = int(d.get("explored_states", 0))
	lvl.solve_time_ms = float(d.get("solve_time_ms", 0.0))
	lvl.structural_signature = str(d.get("signature", ""))
	if lvl.structural_signature == "":
		lvl.structural_signature = lvl.compute_structural_signature()
	lvl.solution_moves.clear()
	for s_raw: Variant in (d.get("solution_moves", []) as Array):
		if s_raw is Dictionary:
			lvl.solution_moves.append((s_raw as Dictionary).duplicate(true))
	lvl.tutorial_hint = str(d.get("tutorial_hint", ""))
	return lvl
