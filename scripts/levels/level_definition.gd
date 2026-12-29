class_name LevelDefinition
extends Resource

## Versioned, extensible data-driven level resource contract (M4.1 — Schema v2).
## Decoupled from engine/rendering nodes so levels can be authored in the visual editor,
## serialized to JSON, validated by LevelValidator, solved by PuzzleSolver, and played offline.

@export var schema_version: int = 2
@export var level_id: String = "m0_sample"
@export var level_index: int = 0
@export var display_name: String = "M0 Pastel Sundae"
@export var subtitle: String = ""
@export var destination_id: String = "dest_01_cherry_beach"

@export var artwork_key: String = "pastel_sundae"
@export var artwork_rle: String = ""
@export var palette_id: String = "cozy_summer_v2"
@export var sim_width: int = 96
@export var sim_height: int = 96

@export var station_slots: int = 5
@export var gravity_rate: float = 1.0
@export var collector_flow: int = 10
@export var rng_seed: int = 2026001

@export var vehicle_entries: Array[Dictionary] = []
@export var obstacles: Array[Dictionary] = []

@export var difficulty_tier: String = ""
@export var difficulty_metrics: Dictionary = {}
@export var rewards: Dictionary = {}
@export var verified_solutions: Array = []
@export var defeat_traps: Array = []


func to_runtime_level_data() -> Dictionary:
	var primary_solution: Array[String] = []
	if not verified_solutions.is_empty() and verified_solutions[0] is Array:
		for step_id: Variant in verified_solutions[0]:
			primary_solution.append(str(step_id))
	var primary_defeat: Array[String] = []
	if not defeat_traps.is_empty() and defeat_traps[0] is Array:
		for step_id: Variant in defeat_traps[0]:
			primary_defeat.append(str(step_id))

	var cloned_vehicles: Array[Dictionary] = []
	for v: Dictionary in vehicle_entries:
		cloned_vehicles.append(v.duplicate(true))

	var cloned_obstacles: Array[Dictionary] = []
	for o: Dictionary in obstacles:
		cloned_obstacles.append(o.duplicate(true))

	return {
		"schema_version": schema_version,
		"level_id": level_id,
		"level_index": level_index,
		"display_name": display_name,
		"subtitle": subtitle,
		"destination_id": destination_id,
		"artwork_key": artwork_key,
		"artwork_rle": artwork_rle,
		"palette_id": palette_id,
		"sim_width": sim_width,
		"sim_height": sim_height,
		"station_slots": station_slots,
		"gravity_rate": gravity_rate,
		"collector_flow": collector_flow,
		"rng_seed": rng_seed,
		"vehicles": cloned_vehicles,
		"obstacles": cloned_obstacles,
		"difficulty_tier": difficulty_tier,
		"difficulty_metrics": difficulty_metrics.duplicate(true),
		"rewards": rewards.duplicate(true),
		"verified_solutions": verified_solutions.duplicate(true),
		"defeat_traps": defeat_traps.duplicate(true),
		"solution_sequence": primary_solution,
		"defeat_sequence": primary_defeat,
	}


static func from_runtime_level_data(data: Dictionary) -> LevelDefinition:
	var res: LevelDefinition = LevelDefinition.new()
	res.schema_version = int(data.get("schema_version", LevelSchema.SCHEMA_VERSION))
	res.level_id = str(data.get("level_id", "custom_level"))
	res.level_index = int(data.get("level_index", 0))
	res.display_name = str(data.get("display_name", "Nivel Personalizado"))
	res.subtitle = str(data.get("subtitle", ""))
	res.destination_id = str(data.get("destination_id", "dest_01_cherry_beach"))
	res.artwork_key = str(data.get("artwork_key", SandArtworkGenerator.ARTWORK_CUPCAKE))
	res.artwork_rle = str(data.get("artwork_rle", ""))
	res.palette_id = str(data.get("palette_id", LevelSchema.DEFAULT_PALETTE_ID))
	res.sim_width = int(data.get("sim_width", 96))
	res.sim_height = int(data.get("sim_height", 96))
	res.station_slots = int(data.get("station_slots", PuzzleSession.STATION_SLOT_COUNT))
	res.gravity_rate = float(data.get("gravity_rate", 1.0))
	res.collector_flow = int(data.get("collector_flow", PuzzleSession.DEFAULT_COLLECTOR_FLOW))
	res.rng_seed = int(data.get("rng_seed", 2026001))

	res.vehicle_entries.clear()
	var raw_v: Variant = data.get("vehicles", [])
	if raw_v is Array:
		for entry: Variant in raw_v:
			if entry is Dictionary:
				res.vehicle_entries.append((entry as Dictionary).duplicate(true))

	res.obstacles.clear()
	var raw_o: Variant = data.get("obstacles", [])
	if raw_o is Array:
		for obs: Variant in raw_o:
			if obs is Dictionary:
				res.obstacles.append((obs as Dictionary).duplicate(true))

	res.difficulty_tier = str(data.get("difficulty_tier", ""))
	if data.get("difficulty_metrics") is Dictionary:
		res.difficulty_metrics = (data["difficulty_metrics"] as Dictionary).duplicate(true)
	if data.get("rewards") is Dictionary:
		res.rewards = (data["rewards"] as Dictionary).duplicate(true)

	var v_sols: Variant = data.get("verified_solutions", [])
	if v_sols is Array and not (v_sols as Array).is_empty():
		res.verified_solutions = (v_sols as Array).duplicate(true)
	elif data.get("solution_sequence") is Array and not (data["solution_sequence"] as Array).is_empty():
		res.verified_solutions = [(data["solution_sequence"] as Array).duplicate(true)]

	var d_traps: Variant = data.get("defeat_traps", [])
	if d_traps is Array and not (d_traps as Array).is_empty():
		res.defeat_traps = (d_traps as Array).duplicate(true)
	elif data.get("defeat_sequence") is Array and not (data["defeat_sequence"] as Array).is_empty():
		res.defeat_traps = [(data["defeat_sequence"] as Array).duplicate(true)]

	return res
