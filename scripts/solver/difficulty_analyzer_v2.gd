class_name DifficultyAnalyzerV2
extends RefCounted

## Cozy Sand — Difficulty Intelligence v2 (M10.4).
## Preserves M4/M7 DifficultyAnalyzer ("v1_m7") intact for historical comparisons while providing:
## - Five reproducible simulated player profiles (Random, Beginner, Intermediate, Advanced, Expert).
## - Strict separation between solvability, random win rate, policy win rates, traps, sacrifices,
##   planning depth, color anticipation, 5/5 recovery capacity, passive wait ratio, and critical decisions.
## - Native support for BOTH fixed-station and M10.1/M10.2 dynamic Paseo de las Mareas localized extraction.
## - Explicit sample sizes, 95% Wilson confidence intervals, and honest UNKNOWN reporting on budget exhaustion.

const ANALYZER_VERSION: String = "v2_m10"

const PROFILE_RANDOM: String = "random"
const PROFILE_BEGINNER: String = "beginner"
const PROFILE_INTERMEDIATE: String = "intermediate"
const PROFILE_ADVANCED: String = "advanced"
const PROFILE_EXPERT: String = "expert"

const TIER_RELAXING: String = "Relajante"
const TIER_STRATEGIC: String = "Estratégico"
const TIER_HARD: String = "Difícil"
const TIER_EXPERT: String = "Experto"


static func wilson_ci_95(wins: int, n: int) -> Dictionary:
	if n <= 0:
		return {"low": 0.0, "high": 0.0, "n": 0}
	var p: float = float(clampi(wins, 0, n)) / float(n)
	var z: float = 1.95996
	var z2: float = z * z
	var nf: float = float(n)
	var denom: float = 1.0 + z2 / nf
	var center: float = (p + z2 / (2.0 * nf)) / denom
	var half: float = (z * sqrt((p * (1.0 - p) + z2 / (4.0 * nf)) / nf)) / denom
	return {
		"low": snappedf(clampf(center - half, 0.0, 1.0), 0.001),
		"high": snappedf(clampf(center + half, 0.0, 1.0), 0.001),
		"n": n,
	}


static func analyze_level(
	level_data: Dictionary,
	options: Dictionary = {}
) -> Dictionary:
	## Runs full M10.4 Difficulty Intelligence v2 evaluation on a level (fixed OR dynamic).
	## options keys (all optional):
	##   random_trials (int, default 30)
	##   beginner_trials (int, default 30)
	##   intermediate_trials (int, default 30)
	##   advanced_trials (int, default 10)
	##   expert_max_nodes (int, default 450)
	##   expert_max_time_ms (int, default 8000)
	##   verify_real_session (bool, default true)
	##   check_distinct_routes (bool, default false)
	##   check_timing_robustness (bool, default false)
	##   solver_result (Dictionary, optional precomputed PuzzleSolver result)
	var t0: int = Time.get_ticks_usec()
	var n_random: int = clampi(int(options.get("random_trials", 30)), 1, 200)
	var n_beginner: int = clampi(int(options.get("beginner_trials", 30)), 1, 200)
	var n_inter: int = clampi(int(options.get("intermediate_trials", 30)), 1, 200)
	var n_adv: int = clampi(int(options.get("advanced_trials", 10)), 1, 60)
	var exp_nodes: int = maxi(40, int(options.get("expert_max_nodes", 450)))
	var exp_ms: int = maxi(500, int(options.get("expert_max_time_ms", 8000)))
	var verify_real: bool = bool(options.get("verify_real_session", true))
	var check_distinct: bool = bool(options.get("check_distinct_routes", false))
	var check_timing: bool = bool(options.get("check_timing_robustness", false))

	var is_dynamic: bool = (str(level_data.get("station_strategy", PuzzleSession.STRATEGY_FIXED)) == PuzzleSession.STRATEGY_DYNAMIC)
	var specs: Array[VehicleSpec] = _parse_specs(level_data)
	var n_v: int = specs.size()
	if n_v == 0:
		return {
			"analyzer_version": ANALYZER_VERSION,
			"station_strategy": PuzzleSession.STRATEGY_DYNAMIC if is_dynamic else PuzzleSession.STRATEGY_FIXED,
			"solvability_status": "UNSOLVABLE",
			"solvability_reason": "no_vehicles",
			"difficulty_score_v2": 0.0,
			"difficulty_tier_v2": TIER_RELAXING,
		}

	# 1. Static blocking DAG & orientation structure
	var dep_stats: Dictionary = _compute_static_dependency_stats(specs)

	# 2. Expert bounded solver (NEVER treats stored solution_sequence as a heuristic win!)
	var solver_res: Dictionary = options.get("solver_result", {})
	if solver_res.is_empty():
		solver_res = PuzzleSolver.solve_level(level_data, exp_nodes, exp_ms, verify_real)
	var solv_status_int: int = int(solver_res.get("status", PuzzleSolver.SolverStatus.UNKNOWN))
	var solv_status: String = PuzzleSolver.status_to_string(solv_status_int as PuzzleSolver.SolverStatus)
	var solv_reason: String = str(solver_res.get("reason", ""))
	var sol_seq: Array[String] = []
	for s_v: Variant in solver_res.get("solution", []):
		sol_seq.append(str(s_v))
	var expert_win_rate: float = 1.0 if solv_status_int == PuzzleSolver.SolverStatus.SOLVED else 0.0

	# 3. Four behavioral player policies (Random, Beginner, Intermediate, Advanced) on matching physics!
	var base_sim: SandSimulation = _build_initial_sim(level_data)
	var p_random: Dictionary = _run_policy_trials(level_data, specs, base_sim, PROFILE_RANDOM, n_random, is_dynamic)
	var p_beginner: Dictionary = _run_policy_trials(level_data, specs, base_sim, PROFILE_BEGINNER, n_beginner, is_dynamic)
	var p_inter: Dictionary = _run_policy_trials(level_data, specs, base_sim, PROFILE_INTERMEDIATE, n_inter, is_dynamic)
	var p_adv: Dictionary = _run_policy_trials(level_data, specs, base_sim, PROFILE_ADVANCED, n_adv, is_dynamic)

	# 4. Accurate trace analysis along the verified winning path (no silent 5/5 truncation!)
	var trace: Dictionary = _measure_verified_trace(level_data, specs, base_sim, sol_seq, is_dynamic, solver_res)

	# 5. Legal opening quality & tempting trap detection
	var opening_eval: Dictionary = _evaluate_opening_moves_and_traps(level_data, specs, base_sim, is_dynamic)

	# 6. Optional distinct winning routes & cadence timing robustness
	var distinct_routes: int = 1 if solv_status_int == PuzzleSolver.SolverStatus.SOLVED else 0
	if check_distinct and solv_status_int == PuzzleSolver.SolverStatus.SOLVED:
		var routes: Array = PuzzleSolver.find_distinct_solutions(level_data, 2, maxi(180, exp_nodes / 2), maxi(2500, exp_ms / 2))
		distinct_routes = maxi(1, routes.size())

	var timing_rob: Dictionary = {"checked": false, "robust": true, "wins": 0, "trials": 0}
	if check_timing and solv_status_int == PuzzleSolver.SolverStatus.SOLVED and not sol_seq.is_empty():
		timing_rob = PuzzleSolver.check_timing_robustness(level_data, sol_seq)
		timing_rob["checked"] = true

	# 7. Recovery capacity across intermediate & advanced pressure episodes
	var total_pressure_eps: int = int(p_inter["pressure_episodes"]) + int(p_adv["pressure_episodes"])
	var total_recoveries: int = int(p_inter["recoveries"]) + int(p_adv["recoveries"])
	var recovery_cap: float = float(total_recoveries) / float(maxi(1, total_pressure_eps)) if total_pressure_eps > 0 else 1.0

	# 8. Composite Difficulty Score v2 (calibrated cleanly across Relajante -> Estratégico -> Difícil -> Experto)
	var r_wr: float = float(p_random["win_rate"])
	var b_wr: float = float(p_beginner["win_rate"])
	var i_wr: float = float(p_inter["win_rate"])
	var a_wr: float = float(p_adv["win_rate"])

	var s_skill_grad: float = clampf((1.0 - r_wr) * 18.0 + (1.0 - b_wr) * 12.0 + (1.0 - i_wr) * 10.0, 0.0, 36.0)
	var s_anticipation: float = clampf(float(trace["anticipation_ratio"]) * 24.0 + float(mini(int(trace["slot_sacrifices"]), 4)) * 3.0, 0.0, 22.0)
	var s_pressure: float = clampf((float(trace["peak_bays"]) / 5.0) * 8.0 + (float(trace["avg_bays"]) / 4.2) * 8.0, 0.0, 16.0)
	var s_deps: float = clampf(float(dep_stats["blocked_ratio"]) * 10.0 + float(mini(int(dep_stats["max_dep_depth"]), 4)) * 2.0, 0.0, 16.0)
	var s_decisions: float = clampf(float(mini(int(trace["critical_decisions_count"]), 8)) * 1.25 + float(mini(int(opening_eval["tempting_traps"]), 3)) * 2.0, 0.0, 10.0)
	var score_v2: float = clampf(s_skill_grad + s_anticipation + s_pressure + s_deps + s_decisions, 0.0, 100.0)
	var tier_v2: String = classify_score_v2(score_v2)

	var elapsed_ms: float = float(Time.get_ticks_usec() - t0) / 1000.0
	return {
		"analyzer_version": ANALYZER_VERSION,
		"level_id": str(level_data.get("level_id", "")),
		"station_strategy": PuzzleSession.STRATEGY_DYNAMIC if is_dynamic else PuzzleSession.STRATEGY_FIXED,
		"rules_version": str(level_data.get("rules_version", "")),
		"vehicle_count": n_v,
		"solvability_status": solv_status,
		"solvability_reason": solv_reason,
		"verified_real_session": verify_real and solv_status_int == PuzzleSolver.SolverStatus.SOLVED,
		"solution_length": sol_seq.size(),
		"policy_win_rates": {
			PROFILE_RANDOM: snappedf(r_wr, 0.001),
			PROFILE_BEGINNER: snappedf(b_wr, 0.001),
			PROFILE_INTERMEDIATE: snappedf(i_wr, 0.001),
			PROFILE_ADVANCED: snappedf(a_wr, 0.001),
			PROFILE_EXPERT: snappedf(expert_win_rate, 0.001),
		},
		"policy_trials": {
			PROFILE_RANDOM: n_random,
			PROFILE_BEGINNER: n_beginner,
			PROFILE_INTERMEDIATE: n_inter,
			PROFILE_ADVANCED: n_adv,
			PROFILE_EXPERT: 1,
		},
		"policy_ci95": {
			PROFILE_RANDOM: wilson_ci_95(int(p_random["wins"]), n_random),
			PROFILE_BEGINNER: wilson_ci_95(int(p_beginner["wins"]), n_beginner),
			PROFILE_INTERMEDIATE: wilson_ci_95(int(p_inter["wins"]), n_inter),
			PROFILE_ADVANCED: wilson_ci_95(int(p_adv["wins"]), n_adv),
		},
		"skill_gap_expert_vs_random": snappedf(maxf(0.0, expert_win_rate - r_wr), 0.001),
		"skill_gap_advanced_vs_beginner": snappedf(maxf(0.0, a_wr - b_wr), 0.001),
		"legal_winning_move_ratio": snappedf(float(opening_eval["legal_winning_move_ratio"]), 0.001),
		"tempting_traps": int(opening_eval["tempting_traps"]),
		"planning_depth": int(trace["planning_depth"]),
		"anticipation_ratio": snappedf(float(trace["anticipation_ratio"]), 0.001),
		"dependency_depth": int(dep_stats["max_dep_depth"]),
		"dependency_edges": int(dep_stats["dep_edges"]),
		"initially_blocked_ratio": snappedf(float(dep_stats["blocked_ratio"]), 0.001),
		"orientation_count": int(dep_stats["orientation_count"]),
		"station_pressure_avg": snappedf(float(trace["avg_bays"]), 0.01),
		"station_pressure_peak": int(trace["peak_bays"]),
		"slot_sacrifices": int(trace["slot_sacrifices"]),
		"five_bay_rescues": int(trace["five_bay_rescues"]),
		"passive_wait_ratio": snappedf(float(trace["passive_wait_ratio"]), 0.001),
		"recovery_capacity": snappedf(recovery_cap, 0.001),
		"critical_decisions_count": int(trace["critical_decisions_count"]),
		"combo_chains": int(trace["combo_chains"]),
		"distinct_winning_routes": distinct_routes,
		"timing_robustness": timing_rob,
		"difficulty_score_v2": snappedf(score_v2, 0.1),
		"difficulty_tier_v2": tier_v2,
		"elapsed_ms": snappedf(elapsed_ms, 0.1),
	}


static func classify_score_v2(score: float) -> String:
	if score < 38.0:
		return TIER_RELAXING
	if score < 56.0:
		return TIER_STRATEGIC
	if score < 72.0:
		return TIER_HARD
	return TIER_EXPERT


static func _parse_specs(level_data: Dictionary) -> Array[VehicleSpec]:
	var specs: Array[VehicleSpec] = []
	var raw_v: Variant = level_data.get("vehicles", [])
	if raw_v is Array:
		for entry: Dictionary in raw_v:
			var dvec: Vector2 = LevelSchema._parse_vec2(entry.get("dir", VehicleSpec.dir_from_key(str(entry.get("dir_key", "N")))))
			specs.append(VehicleSpec.new(
				str(entry["id"]),
				int(entry["type"]) as VehicleSpec.VehicleType,
				int(entry["color"]),
				LevelSchema._parse_vec2(entry["pos"]),
				dvec,
				str(entry.get("name", "")),
				int(entry.get("capacity", 0))
			))
	return specs


static func _build_initial_sim(level_data: Dictionary) -> SandSimulation:
	var grid_w: int = int(level_data.get("sim_width", 96))
	var grid_h: int = int(level_data.get("sim_height", 96))
	var seed_val: int = int(level_data.get("rng_seed", 2026001))
	var sim: SandSimulation = SandSimulation.new(grid_w, grid_h, seed_val)
	sim.use_dirty_chunks = true
	LevelSchema.populate_sim_from_level_data(sim, level_data)
	return sim


static func _compute_static_dependency_stats(specs: Array[VehicleSpec]) -> Dictionary:
	var dep_map: Dictionary = {}
	var dep_edges: int = 0
	var blocked_init: int = 0
	var dir_keys: Dictionary = {}
	for sp: VehicleSpec in specs:
		dir_keys[LevelSchema.dir_to_key(sp.direction)] = true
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
	return {
		"dep_edges": dep_edges,
		"blocked_init": blocked_init,
		"blocked_ratio": float(blocked_init) / float(maxi(1, specs.size())),
		"max_dep_depth": max_dep_depth,
		"orientation_count": dir_keys.size(),
	}


static func _run_policy_trials(
	level_data: Dictionary,
	specs: Array[VehicleSpec],
	base_sim: SandSimulation,
	profile: String,
	trials: int,
	is_dynamic: bool
) -> Dictionary:
	var seed_val: int = int(level_data.get("rng_seed", 2026001))
	var slot_limit: int = int(level_data.get("station_slots", PuzzleSession.STATION_SLOT_COUNT))
	var flow_rate: int = clampi(int(level_data.get("collector_flow", PuzzleSession.DEFAULT_COLLECTOR_FLOW)), 1, 64)
	var tide_speed: float = clampf(float(level_data.get("tide_loop_speed", GameFeelConfig.TIDE_LOOP_DEFAULT_SPEED)), 5.0, 12.0)

	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	var profile_salt: int = 0x111111
	match profile:
		PROFILE_BEGINNER:
			profile_salt = 0x222222
		PROFILE_INTERMEDIATE:
			profile_salt = 0x333333
		PROFILE_ADVANCED:
			profile_salt = 0x444444
	rng.seed = seed_val ^ profile_salt

	var wins: int = 0
	var defeats: int = 0
	var pressure_episodes: int = 0
	var recoveries: int = 0

	for _t: int in range(maxi(1, trials)):
		var sim: SandSimulation = base_sim.clone_state()
		var parked: Array[int] = []
		for i: int in range(specs.size()):
			parked.append(i)
		var station: Array = []
		var tap_seq: int = 0
		var in_pressure: bool = false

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

			var pick: int = _pick_move_for_profile(profile, legal, parked, p_specs, specs, sim, station, slot_limit, is_dynamic, tide_speed, flow_rate, rng)
			var slot_i: int = PuzzleSolver._first_free_slot(station, slot_limit)
			if slot_i < 0:
				break
			tap_seq += 1
			parked.erase(pick)
			station.append({
				"idx": pick,
				"color": specs[pick].color_id,
				"rem": specs[pick].get_capacity(),
				"slot": slot_i,
				"loop_s": 0.0,
				"tap_order": tap_seq,
				"vtype": specs[pick].vehicle_type,
				"prev_grid_x": -1,
			})
			if station.size() >= slot_limit - 1 and not in_pressure:
				in_pressure = true
				pressure_episodes += 1

			_drain_step_for_strategy(sim, station, specs, slot_limit, flow_rate, is_dynamic, tide_speed)

			if in_pressure and station.size() <= slot_limit - 2:
				recoveries += 1
				in_pressure = false

		if sim.total_particles == 0:
			wins += 1
			if in_pressure:
				recoveries += 1
		else:
			defeats += 1

	var total: int = maxi(1, wins + defeats)
	return {
		"wins": wins,
		"defeats": defeats,
		"win_rate": float(wins) / float(total),
		"pressure_episodes": pressure_episodes,
		"recoveries": recoveries,
	}


static func _pick_move_for_profile(
	profile: String,
	legal: Array[int],
	parked: Array[int],
	p_specs: Array[VehicleSpec],
	specs: Array[VehicleSpec],
	sim: SandSimulation,
	station: Array,
	slot_limit: int,
	is_dynamic: bool,
	tide_speed: float,
	flow_rate: int,
	rng: RandomNumberGenerator
) -> int:
	if profile == PROFILE_RANDOM or legal.size() == 1:
		return legal[rng.randi() % legal.size()]

	if profile == PROFILE_BEGINNER:
		# Beginner prefers the most visually abundant color in the ENTIRE artwork (falls for top-layer traps!).
		var best_pick: int = legal[0]
		var best_sc: float = -1e9
		for pi: int in legal:
			var v: VehicleSpec = specs[pi]
			var total_c: float = float(sim.get_color_count(v.color_id))
			var noise: float = rng.randf_range(-120.0, 120.0)
			var sc: float = total_c + noise
			if sc > best_sc:
				best_sc = sc
				best_pick = pi
		return best_pick

	var accessible: PackedInt32Array = sim.get_bottom_accessible_colors()
	var hops: Dictionary = PuzzleSolver._compute_blocker_hops(p_specs, accessible)

	if profile == PROFILE_INTERMEDIATE:
		# Intermediate reads bottom-accessible colors & prefers completable capacities; uses 1-hop unblocks when needed.
		var best_pick: int = legal[0]
		var best_sc: float = -1e9
		var free_after: int = slot_limit - (station.size() + 1)
		for pi: int in legal:
			var v: VehicleSpec = specs[pi]
			var acc_n: int = accessible[v.color_id]
			var h: int = int(hops.get(v.id, 99))
			var sc: float = rng.randf_range(-8.0, 8.0)
			if acc_n > 0:
				sc += 200.0 + float(mini(acc_n, 80)) * 1.5
				if sim.get_color_count(v.color_id) >= v.get_capacity():
					sc += 45.0
			elif h == 1:
				sc += 65.0 if free_after >= 1 else -40.0
			elif h == 2:
				sc += 20.0 if free_after >= 2 else -70.0
			else:
				sc -= 100.0
			if sc > best_sc:
				best_sc = sc
				best_pick = pi
		return best_pick

	# PROFILE_ADVANCED: 2-step lookahead on cloned sand + bay reservation + unblock evaluation!
	var scored: Array[Dictionary] = []
	for pi: int in legal:
		var v: VehicleSpec = specs[pi]
		var acc_n: int = accessible[v.color_id]
		var h: int = int(hops.get(v.id, 99))
		var pre_sc: float = 0.0
		if acc_n > 0:
			pre_sc = 300.0 + float(mini(acc_n, 80)) * 2.0
		elif h < 99:
			pre_sc = 120.0 - float(h) * 28.0
		else:
			pre_sc = -80.0
		scored.append({"idx": pi, "pre": pre_sc})
	scored.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a["pre"]) > float(b["pre"])
	)

	var top_k: int = mini(scored.size(), 5)
	var best_adv: int = int(scored[0]["idx"])
	var best_adv_sc: float = -1e9
	for k: int in range(top_k):
		var cand: int = int(scored[k]["idx"])
		var sim_c: SandSimulation = sim.clone_state()
		var st_c: Array = []
		for s_it: Dictionary in station:
			st_c.append(s_it.duplicate())
		var sl_i: int = PuzzleSolver._first_free_slot(st_c, slot_limit)
		if sl_i < 0:
			continue
		st_c.append({
			"idx": cand,
			"color": specs[cand].color_id,
			"rem": specs[cand].get_capacity(),
			"slot": sl_i,
			"loop_s": 0.0,
			"tap_order": 999,
			"vtype": specs[cand].vehicle_type,
			"prev_grid_x": -1,
		})
		var drained: int = _drain_step_for_strategy(sim_c, st_c, specs, slot_limit, flow_rate, is_dynamic, tide_speed)
		if sim_c.total_particles == 0:
			return cand
		if st_c.size() >= slot_limit:
			continue # Immediate deadlock -> strongly rejected by Advanced!

		# Evaluate resulting board: freed slots, newly unblocked bottom matches, and particles removed!
		var next_p_specs: Array[VehicleSpec] = []
		for p2: int in parked:
			if p2 != cand:
				next_p_specs.append(specs[p2])
		var next_acc: PackedInt32Array = sim_c.get_bottom_accessible_colors()
		var free_acc_after: int = 0
		for nps: VehicleSpec in next_p_specs:
			if next_acc[nps.color_id] > 0 and VehicleBlocker.can_exit(nps, next_p_specs, 18.0, 0.0):
				free_acc_after += 1

		var eval_sc: float = (
			float(drained) * 1.6
			+ float(slot_limit - st_c.size()) * 95.0
			+ float(free_acc_after) * 55.0
			+ rng.randf_range(-4.0, 4.0)
		)
		if eval_sc > best_adv_sc:
			best_adv_sc = eval_sc
			best_adv = cand
	return best_adv


static func _drain_step_for_strategy(
	sim: SandSimulation,
	station: Array,
	specs: Array[VehicleSpec],
	slot_limit: int,
	flow_rate: int,
	is_dynamic: bool,
	tide_speed: float
) -> int:
	if is_dynamic:
		return PuzzleSolver.drain_dynamic_until_quiescent(sim, station, specs, tide_speed, flow_rate)
	return PuzzleSolver._drain_until_quiescent(sim, station, specs, slot_limit, maxi(flow_rate, 28))


static func _measure_verified_trace(
	level_data: Dictionary,
	specs: Array[VehicleSpec],
	base_sim: SandSimulation,
	sol_seq: Array[String],
	is_dynamic: bool,
	solver_res: Dictionary
) -> Dictionary:
	if sol_seq.is_empty():
		return {
			"peak_bays": 0,
			"avg_bays": 0.0,
			"anticipation_ratio": 0.0,
			"planning_depth": 0,
			"slot_sacrifices": 0,
			"five_bay_rescues": 0,
			"critical_decisions_count": 0,
			"passive_wait_ratio": 0.0,
			"combo_chains": 0,
		}

	var slot_limit: int = int(level_data.get("station_slots", PuzzleSession.STATION_SLOT_COUNT))
	var flow_rate: int = clampi(int(level_data.get("collector_flow", PuzzleSession.DEFAULT_COLLECTOR_FLOW)), 1, 64)
	var tide_speed: float = clampf(float(level_data.get("tide_loop_speed", GameFeelConfig.TIDE_LOOP_DEFAULT_SPEED)), 5.0, 12.0)

	var sim: SandSimulation = base_sim.clone_state()
	var id_to_idx: Dictionary = {}
	var parked: Array[int] = []
	for i: int in range(specs.size()):
		id_to_idx[specs[i].id] = i
		parked.append(i)

	var station: Array = []
	var peak_bays: int = 0
	var bay_sum: int = 0
	var anticipation_steps: int = 0
	var slot_sacrifices: int = 0
	var five_bay_rescues: int = 0
	var critical_decisions: int = 0
	var max_wait_chain: int = 0
	var cur_wait_chain: int = 0
	var steps_done: int = 0
	var tap_seq: int = 0

	for sid: String in sol_seq:
		if not id_to_idx.has(sid):
			continue
		var v_idx: int = int(id_to_idx[sid])
		if not parked.has(v_idx):
			continue

		var p_specs: Array[VehicleSpec] = []
		for pi: int in parked:
			p_specs.append(specs[pi])
		var accessible: PackedInt32Array = sim.get_bottom_accessible_colors()
		var hops: Dictionary = PuzzleSolver._compute_blocker_hops(p_specs, accessible)
		var legal_acc: int = 0
		var legal_total: int = 0
		for ps: VehicleSpec in p_specs:
			if VehicleBlocker.can_exit(ps, p_specs, 18.0, 0.0):
				legal_total += 1
				if accessible[ps.color_id] > 0:
					legal_acc += 1

		var v_spec: VehicleSpec = specs[v_idx]
		var is_non_acc: bool = accessible[v_spec.color_id] == 0
		var v_hop: int = int(hops.get(v_spec.id, 99))
		if is_non_acc:
			anticipation_steps += 1
			cur_wait_chain += 1
			max_wait_chain = maxi(max_wait_chain, cur_wait_chain)
			if v_hop <= 2:
				slot_sacrifices += 1
		else:
			cur_wait_chain = 0

		# Critical decision: multiple legal choices exist AND either high pressure (>=3 bays) OR must choose non-obvious unblock/order!
		if legal_total >= 2 and (station.size() >= 3 or is_non_acc or (legal_acc == 1 and legal_total >= 3)):
			critical_decisions += 1

		var slot_i: int = PuzzleSolver._first_free_slot(station, slot_limit)
		if slot_i < 0:
			# Drain once more if a vehicle was mid-cycle before inserting (never silently break!)
			_drain_step_for_strategy(sim, station, specs, slot_limit, flow_rate, is_dynamic, tide_speed)
			slot_i = PuzzleSolver._first_free_slot(station, slot_limit)
			if slot_i < 0:
				continue

		tap_seq += 1
		parked.erase(v_idx)
		station.append({
			"idx": v_idx,
			"color": v_spec.color_id,
			"rem": v_spec.get_capacity(),
			"slot": slot_i,
			"loop_s": 0.0,
			"tap_order": tap_seq,
			"vtype": v_spec.vehicle_type,
			"prev_grid_x": -1,
		})
		var occ_before_drain: int = station.size()
		peak_bays = maxi(peak_bays, occ_before_drain)
		bay_sum += occ_before_drain
		steps_done += 1

		_drain_step_for_strategy(sim, station, specs, slot_limit, flow_rate, is_dynamic, tide_speed)
		if occ_before_drain >= slot_limit and station.size() < slot_limit:
			five_bay_rescues += 1

	var real_ver: Dictionary = solver_res.get("real_verification", {})
	var passive_wait_ratio: float = float(real_ver.get("passive_wait_ratio", 0.0))
	var combo_chains: int = int(real_ver.get("combo_chains", 0))
	var peak_final: int = maxi(peak_bays, int(real_ver.get("peak_bays", 0)))
	var avg_final: float = float(bay_sum) / float(maxi(1, steps_done))
	if real_ver.has("avg_bays") and float(real_ver["avg_bays"]) > 0.0:
		avg_final = float(real_ver["avg_bays"])

	return {
		"peak_bays": peak_final,
		"avg_bays": avg_final,
		"anticipation_ratio": float(anticipation_steps) / float(maxi(1, steps_done)),
		"planning_depth": maxi(1, max_wait_chain + (1 if peak_final >= 4 else 0)),
		"slot_sacrifices": slot_sacrifices,
		"five_bay_rescues": maxi(five_bay_rescues, int(real_ver.get("five_bay_rescues", 0))),
		"critical_decisions_count": critical_decisions,
		"passive_wait_ratio": passive_wait_ratio,
		"combo_chains": combo_chains,
	}


static func _evaluate_opening_moves_and_traps(
	level_data: Dictionary,
	specs: Array[VehicleSpec],
	base_sim: SandSimulation,
	is_dynamic: bool
) -> Dictionary:
	var slot_limit: int = int(level_data.get("station_slots", PuzzleSession.STATION_SLOT_COUNT))
	var flow_rate: int = clampi(int(level_data.get("collector_flow", PuzzleSession.DEFAULT_COLLECTOR_FLOW)), 1, 64)
	var tide_speed: float = clampf(float(level_data.get("tide_loop_speed", GameFeelConfig.TIDE_LOOP_DEFAULT_SPEED)), 5.0, 12.0)

	var legal_open: Array[int] = []
	for i: int in range(specs.size()):
		if VehicleBlocker.can_exit(specs[i], specs, 18.0, 0.0):
			legal_open.append(i)
	if legal_open.is_empty():
		return {"legal_winning_move_ratio": 0.0, "tempting_traps": 0}

	var total_grains: float = float(maxi(1, base_sim.total_particles))
	var acc0: PackedInt32Array = base_sim.get_bottom_accessible_colors()
	var winning_open: int = 0
	var tempting_traps: int = 0
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = int(level_data.get("rng_seed", 2026001)) ^ 0x777777

	for pi: int in legal_open:
		var v: VehicleSpec = specs[pi]
		var color_share: float = float(base_sim.get_color_count(v.color_id)) / total_grains
		# Quick 4-rollout intermediate continuation after forcing this opening move
		var rollout_wins: int = 0
		for _r: int in range(4):
			var sim: SandSimulation = base_sim.clone_state()
			var parked: Array[int] = []
			for k: int in range(specs.size()):
				if k != pi:
					parked.append(k)
			var station: Array = [{
				"idx": pi,
				"color": v.color_id,
				"rem": v.get_capacity(),
				"slot": 0,
				"loop_s": 0.0,
				"tap_order": 1,
				"vtype": v.vehicle_type,
				"prev_grid_x": -1,
			}]
			_drain_step_for_strategy(sim, station, specs, slot_limit, flow_rate, is_dynamic, tide_speed)
			var tap_seq: int = 1
			while sim.total_particles > 0 and station.size() < slot_limit and not parked.is_empty():
				var p_specs: Array[VehicleSpec] = []
				for p_idx: int in parked:
					p_specs.append(specs[p_idx])
				var leg: Array[int] = []
				for p_idx: int in parked:
					if VehicleBlocker.can_exit(specs[p_idx], p_specs, 18.0, 0.0):
						leg.append(p_idx)
				if leg.is_empty():
					break
				var nxt: int = _pick_move_for_profile(PROFILE_INTERMEDIATE, leg, parked, p_specs, specs, sim, station, slot_limit, is_dynamic, tide_speed, flow_rate, rng)
				var sl: int = PuzzleSolver._first_free_slot(station, slot_limit)
				if sl < 0:
					break
				tap_seq += 1
				parked.erase(nxt)
				station.append({
					"idx": nxt,
					"color": specs[nxt].color_id,
					"rem": specs[nxt].get_capacity(),
					"slot": sl,
					"loop_s": 0.0,
					"tap_order": tap_seq,
					"vtype": specs[nxt].vehicle_type,
					"prev_grid_x": -1,
				})
				_drain_step_for_strategy(sim, station, specs, slot_limit, flow_rate, is_dynamic, tide_speed)
			if sim.total_particles == 0:
				rollout_wins += 1
		if rollout_wins > 0:
			winning_open += 1
		elif color_share >= 0.14 and acc0[v.color_id] == 0:
			tempting_traps += 1

	return {
		"legal_winning_move_ratio": float(winning_open) / float(maxi(1, legal_open.size())),
		"tempting_traps": tempting_traps,
	}
