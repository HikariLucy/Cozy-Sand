class_name DifficultyAnalyzer
extends RefCounted

## Strategic difficulty classification engine for Cozy Sand (M4.3).
## Evaluates levels purely on strategic puzzle properties (never traffic bugs or awkward controls):
## - Vehicle dependency graph depth & initially-blocked ratio.
## - Planning depth & color anticipation (how often a needed color is buried or blocked).
## - 5-bay station occupancy pressure along real solutions.
## - Legal branching factor & orientation diversity.
## - Deterministic random-policy vs heuristic/solver win rate (trap density).
## Classifies levels into: Relajante, Estratégico, Difícil, Experto.

const TIER_RELAXING: String = "Relajante"
const TIER_STRATEGIC: String = "Estratégico"
const TIER_HARD: String = "Difícil"
const TIER_EXPERT: String = "Experto"


static func analyze_level(
	level_data: Dictionary,
	random_trials: int = 12,
	solver_result: Dictionary = {}
) -> Dictionary:
	var raw_v: Variant = level_data.get("vehicles", [])
	var specs: Array[VehicleSpec] = []
	var dir_keys: Dictionary = {}
	var diag_count: int = 0

	if raw_v is Array:
		for entry: Dictionary in raw_v:
			var dvec: Vector2 = LevelSchema._parse_vec2(entry.get("dir", VehicleSpec.dir_from_key(str(entry.get("dir_key", "N")))))
			var dk: String = LevelSchema.dir_to_key(dvec)
			dir_keys[dk] = true
			if dk.length() == 2:
				diag_count += 1
			specs.append(VehicleSpec.new(
				str(entry["id"]),
				int(entry["type"]) as VehicleSpec.VehicleType,
				int(entry["color"]),
				LevelSchema._parse_vec2(entry["pos"]),
				dvec,
				"",
				int(entry.get("capacity", 0))
			))

	var n_v: int = specs.size()
	if n_v == 0:
		return {
			"tier": TIER_RELAXING,
			"score": 0.0,
			"vehicle_count": 0,
		}

	# 1. Static blocking dependency graph (direct blockers + max DAG chain depth)
	var dep_map: Dictionary = {}
	var dep_edges: int = 0
	var blocked_init: int = 0
	for sp: VehicleSpec in specs:
		var chk: Dictionary = VehicleBlocker.check_path(sp, specs, 18.0, 0.0)
		if bool(chk["blocked"]):
			blocked_init += 1
			dep_edges += 1
			dep_map[sp.id] = str(chk["blocker_id"])

	var max_dep_depth: int = 0
	for sp: VehicleSpec in specs:
		var depth: int = 0
		var curr: String = sp.id
		var seen: Dictionary = {}
		while dep_map.has(curr) and not seen.has(curr):
			seen[curr] = true
			curr = str(dep_map[curr])
			depth += 1
		if depth > max_dep_depth:
			max_dep_depth = depth

	var blocked_ratio: float = float(blocked_init) / float(n_v)
	var diag_ratio: float = float(diag_count) / float(n_v)

	# 2. Obtain solution sequence (from solver_result, level_data, or quick solver call)
	var sol_seq: Array[String] = []
	var heuristic_solved: bool = false
	if not solver_result.is_empty() and int(solver_result.get("status", PuzzleSolver.SolverStatus.UNKNOWN)) == PuzzleSolver.SolverStatus.SOLVED:
		for s: Variant in solver_result.get("solution", []):
			sol_seq.append(str(s))
		heuristic_solved = true
	elif level_data.get("solution_sequence") is Array and not (level_data["solution_sequence"] as Array).is_empty():
		for s: Variant in level_data["solution_sequence"]:
			sol_seq.append(str(s))
		heuristic_solved = true
	else:
		var solved_now: Dictionary = PuzzleSolver.solve_level(level_data, 250, 4000, false)
		if int(solved_now["status"]) == PuzzleSolver.SolverStatus.SOLVED:
			for s: Variant in solved_now["solution"]:
				sol_seq.append(str(s))
			heuristic_solved = true

	# 3. Replay solution in fast exact sand model to measure bay pressure, color anticipation & branching
	var trace: Dictionary = _measure_solution_trace(level_data, specs, sol_seq)

	# 4. Deterministic Monte Carlo random-policy trials vs heuristic solver
	var mc: Dictionary = _run_random_policy_trials(level_data, specs, random_trials)
	var random_win_rate: float = float(mc["win_rate"])
	var random_defeat_rate: float = 1.0 - random_win_rate
	var heuristic_win_rate: float = 1.0 if heuristic_solved else 0.0

	# 5. Composite strategic score (0..100) calibrated across Relajante -> Estratégico -> Difícil -> Experto
	var s_trap: float = random_defeat_rate * 26.0
	var s_bay: float = clampf((float(trace["peak_bays"]) / 5.0) * 10.0 + (float(trace["avg_bays"]) / 4.2) * 10.0, 0.0, 20.0)
	var s_anticipation: float = clampf(float(trace["color_anticipation_ratio"]) * 22.0, 0.0, 22.0)
	var s_deps: float = clampf(blocked_ratio * 14.0 + float(mini(max_dep_depth, 4)) * 2.5, 0.0, 20.0)
	var s_scale: float = clampf((float(n_v - 8) / 24.0) * 8.0 + diag_ratio * 4.0, 0.0, 12.0)

	var score: float = clampf(s_trap + s_bay + s_anticipation + s_deps + s_scale, 0.0, 100.0)
	var tier: String = classify_score(score)

	return {
		"tier": tier,
		"score": snappedf(score, 0.1),
		"vehicle_count": n_v,
		"orientation_count": dir_keys.size(),
		"diagonal_ratio": snappedf(diag_ratio, 0.001),
		"dependency_edges": dep_edges,
		"max_dependency_depth": max_dep_depth,
		"initially_blocked_count": blocked_init,
		"initially_blocked_ratio": snappedf(blocked_ratio, 0.001),
		"peak_station_pressure": int(trace["peak_bays"]),
		"avg_station_pressure": snappedf(float(trace["avg_bays"]), 0.01),
		"color_anticipation_ratio": snappedf(float(trace["color_anticipation_ratio"]), 0.001),
		"avg_legal_branching": snappedf(float(trace["avg_branching"]), 0.01),
		"planning_depth": int(trace["planning_depth"]),
		"random_trials": random_trials,
		"random_wins": int(mc["wins"]),
		"random_defeats": int(mc["defeats"]),
		"random_win_rate": snappedf(random_win_rate, 0.001),
		"heuristic_win_rate": snappedf(heuristic_win_rate, 0.001),
		"trap_gap": snappedf(maxf(0.0, heuristic_win_rate - random_win_rate), 0.001),
	}


static func classify_score(score: float) -> String:
	if score < 46.0:
		return TIER_RELAXING
	if score < 58.0:
		return TIER_STRATEGIC
	if score < 68.0:
		return TIER_HARD
	return TIER_EXPERT


static func _measure_solution_trace(level_data: Dictionary, specs: Array[VehicleSpec], sol_seq: Array[String]) -> Dictionary:
	var grid_w: int = int(level_data.get("sim_width", 96))
	var grid_h: int = int(level_data.get("sim_height", 96))
	var seed_val: int = int(level_data.get("rng_seed", 2026001))
	var slot_limit: int = int(level_data.get("station_slots", PuzzleSession.STATION_SLOT_COUNT))
	var flow_rate: int = clampi(int(level_data.get("collector_flow", PuzzleSession.DEFAULT_COLLECTOR_FLOW)), 1, 64)

	var sim: SandSimulation = SandSimulation.new(grid_w, grid_h, seed_val)
	sim.use_dirty_chunks = true
	LevelSchema.populate_sim_from_level_data(sim, level_data)

	var id_to_idx: Dictionary = {}
	var parked: Array[int] = []
	for i: int in range(specs.size()):
		id_to_idx[specs[i].id] = i
		parked.append(i)

	var station: Array = []
	var peak_bays: int = 0
	var bay_sum: int = 0
	var branch_sum: int = 0
	var anticipation_steps: int = 0
	var max_wait_chain: int = 0
	var cur_wait_chain: int = 0
	var steps_done: int = 0

	for sid: String in sol_seq:
		if not id_to_idx.has(sid):
			continue
		var v_idx: int = int(id_to_idx[sid])
		if not parked.has(v_idx):
			continue

		var p_specs: Array[VehicleSpec] = []
		for pi: int in parked:
			p_specs.append(specs[pi])

		var legal_n: int = 0
		for ps: VehicleSpec in p_specs:
			if VehicleBlocker.can_exit(ps, p_specs, 18.0, 0.0):
				legal_n += 1
		branch_sum += legal_n

		var accessible: PackedInt32Array = sim.get_bottom_accessible_colors()
		var needed_anticipation: bool = accessible[specs[v_idx].color_id] == 0
		if needed_anticipation:
			anticipation_steps += 1
			cur_wait_chain += 1
			max_wait_chain = maxi(max_wait_chain, cur_wait_chain)
		else:
			cur_wait_chain = 0

		var slot_i: int = PuzzleSolver._first_free_slot(station, slot_limit)
		if slot_i < 0:
			break
		parked.erase(v_idx)
		station.append({"idx": v_idx, "color": specs[v_idx].color_id, "rem": specs[v_idx].get_capacity(), "slot": slot_i})
		peak_bays = maxi(peak_bays, station.size())
		bay_sum += station.size()
		steps_done += 1

		if not needed_anticipation or sim.active_particles > 0 or sim.active_chunks > 0:
			PuzzleSolver._drain_until_quiescent(sim, station, specs, slot_limit, maxi(flow_rate, 28))

	return {
		"peak_bays": peak_bays,
		"avg_bays": float(bay_sum) / float(maxi(1, steps_done)),
		"avg_branching": float(branch_sum) / float(maxi(1, steps_done)),
		"color_anticipation_ratio": float(anticipation_steps) / float(maxi(1, steps_done)),
		"planning_depth": maxi(1, max_wait_chain + (1 if peak_bays >= 3 else 0)),
	}


static func _run_random_policy_trials(level_data: Dictionary, specs: Array[VehicleSpec], trials: int) -> Dictionary:
	var grid_w: int = int(level_data.get("sim_width", 96))
	var grid_h: int = int(level_data.get("sim_height", 96))
	var seed_val: int = int(level_data.get("rng_seed", 2026001))
	var slot_limit: int = int(level_data.get("station_slots", PuzzleSession.STATION_SLOT_COUNT))
	var flow_rate: int = clampi(int(level_data.get("collector_flow", PuzzleSession.DEFAULT_COLLECTOR_FLOW)), 1, 64)

	var base_sim: SandSimulation = SandSimulation.new(grid_w, grid_h, seed_val)
	base_sim.use_dirty_chunks = true
	LevelSchema.populate_sim_from_level_data(base_sim, level_data)

	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_val ^ 0x5A17C0DE

	var wins: int = 0
	var defeats: int = 0

	for _t: int in range(maxi(1, trials)):
		var sim: SandSimulation = base_sim.clone_state()
		var parked: Array[int] = []
		for i: int in range(specs.size()):
			parked.append(i)
		var station: Array = []

		while sim.total_particles > 0 and station.size() < slot_limit and not parked.is_empty():
			var p_specs: Array[VehicleSpec] = []
			for pi: int in parked:
				p_specs.append(specs[pi])
			var legal: Array[int] = []
			for pi: int in parked:
				if VehicleBlocker.can_exit(specs[pi], p_specs, 18.0, 0.0):
					legal.append(pi)
			if legal.is_empty():
				break
			var accessible: PackedInt32Array = sim.get_bottom_accessible_colors()
			var pick: int = legal[rng.randi() % legal.size()]
			var slot_i: int = PuzzleSolver._first_free_slot(station, slot_limit)
			if slot_i < 0:
				break
			parked.erase(pick)
			station.append({"idx": pick, "color": specs[pick].color_id, "rem": specs[pick].get_capacity(), "slot": slot_i})
			if accessible[specs[pick].color_id] > 0 or sim.active_particles > 0 or sim.active_chunks > 0:
				PuzzleSolver._drain_until_quiescent(sim, station, specs, slot_limit, maxi(flow_rate, 28))

		if sim.total_particles == 0:
			wins += 1
		else:
			defeats += 1

	var total: int = maxi(1, wins + defeats)
	return {
		"wins": wins,
		"defeats": defeats,
		"win_rate": float(wins) / float(total),
	}
