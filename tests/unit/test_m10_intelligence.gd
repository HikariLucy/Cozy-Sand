class_name TestM10Intelligence
extends RefCounted

## Cozy Sand — M10.4 Difficulty Intelligence v2 & Dynamic Solver Unit Test Suite.
## Verifies:
## - Dynamic Paseo de las Mareas solver + real PuzzleSession + TrafficAuditor verification (0 collisions).
## - Cadence timing robustness across 4 tap-cadence jitters.
## - Multiple distinct winning route discovery.
## - Honest UNKNOWN / budget_exceeded reporting when search budget is exhausted.
## - DifficultyAnalyzerV2 5 player profiles, Wilson 95% CIs, solvability vs policy separation,
##   and non-relaxing strict target enforcement in LevelGenerator.

var _passed: int = 0
var _failures: Array[String] = []


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failures.append(msg)


func run_all() -> Dictionary:
	_passed = 0
	_failures.clear()

	_test_dynamic_solver_and_real_verification()
	_test_timing_robustness_and_distinct_routes()
	_test_exhausted_budget_reports_unknown()
	_test_difficulty_analyzer_v2_five_profiles_and_wilson_ci()
	_test_strict_difficulty_gate_no_silent_relaxation()

	return {
		"passed": _passed,
		"failures": _failures,
	}


static func _build_rle_from_layers(w: int, h: int, layers: Array[Dictionary]) -> String:
	var sim: SandSimulation = SandSimulation.new(w, h, 2027001)
	sim.build_solid_border(2)
	for layer: Dictionary in layers:
		var x0: int = int(layer["x0"])
		var x1: int = int(layer["x1"])
		var y0: int = int(layer["y0"])
		var y1: int = int(layer["y1"])
		var col: int = int(layer["color"])
		for y: int in range(y0, y1 + 1):
			for x: int in range(x0, x1 + 1):
				sim.set_particle(x, y, col)
	return LevelSchema.encode_grid_rle(sim.cells)


static func _make_dynamic_test_level(strategy: String) -> Dictionary:
	# 48x48 stratified puzzle:
	# Bottom (y=42..45): STRAWBERRY left (2..23, 88 grains), SKY right (24..45, 88 grains)
	# Top (y=36..41): LAVENDER (2..45, 264 grains — BIG tempting top color!)
	# 5 vehicles total (2 bottom, 3 top) with a clear strategic trap if top lavender is tapped before bottom!
	var rle: String = _build_rle_from_layers(48, 48, [
		{"x0": 2, "x1": 23, "y0": 42, "y1": 45, "color": AppConfig.COLOR_STRAWBERRY},
		{"x0": 24, "x1": 45, "y0": 42, "y1": 45, "color": AppConfig.COLOR_SKY},
		{"x0": 2, "x1": 45, "y0": 36, "y1": 41, "color": AppConfig.COLOR_LAVENDER},
	])
	return {
		"level_id": "test_m10_4_" + strategy,
		"display_name": "Test M10.4 " + strategy,
		"sim_width": 48,
		"sim_height": 48,
		"artwork_rle": rle,
		"rng_seed": 2027401,
		"collector_flow": 10,
		"station_strategy": strategy,
		"rules_version": "m10_tide_walk" if strategy == PuzzleSession.STRATEGY_DYNAMIC else "m10_fixed",
		"dash_profile": GameFeelConfig.DASH_PROFILE_M10,
		"vehicles": [
			{"id": "v_str", "type": 0, "color": AppConfig.COLOR_STRAWBERRY, "pos": Vector2(-4.0, -1.5), "dir": VehicleSpec.DIR_W, "capacity": 88},
			{"id": "v_sky", "type": 0, "color": AppConfig.COLOR_SKY, "pos": Vector2(4.0, -1.5), "dir": VehicleSpec.DIR_E, "capacity": 88},
			{"id": "v_lav1", "type": 0, "color": AppConfig.COLOR_LAVENDER, "pos": Vector2(-4.0, 1.0), "dir": VehicleSpec.DIR_W, "capacity": 88},
			{"id": "v_lav2", "type": 0, "color": AppConfig.COLOR_LAVENDER, "pos": Vector2(0.0, 1.0), "dir": VehicleSpec.DIR_N, "capacity": 88},
			{"id": "v_lav3", "type": 0, "color": AppConfig.COLOR_LAVENDER, "pos": Vector2(4.0, 1.0), "dir": VehicleSpec.DIR_E, "capacity": 88},
			{"id": "v_decoy1", "type": 0, "color": AppConfig.COLOR_LAVENDER, "pos": Vector2(-2.0, 3.0), "dir": VehicleSpec.DIR_S, "capacity": 0},
		],
	}


func _test_dynamic_solver_and_real_verification() -> void:
	var lvl: Dictionary = _make_dynamic_test_level(PuzzleSession.STRATEGY_DYNAMIC)
	# Remove 0-capacity decoy for clean exact capacity match
	(lvl["vehicles"] as Array).pop_back()
	var res: Dictionary = PuzzleSolver.solve_level(lvl, 200, 8000, true)
	_check(int(res["status"]) == PuzzleSolver.SolverStatus.SOLVED, "M10.4 dynamic solver solves dynamic Paseo de las Mareas puzzle (got %s: %s)" % [str(res["status_name"]), str(res["reason"])])
	var ver: Dictionary = res.get("real_verification", {})
	_check(bool(ver.get("victory", false)), "M10.4 dynamic solution verified on real PuzzleSession")
	_check(int(ver.get("collisions", -1)) == 0, "M10.4 dynamic real verification has 0 collisions")
	_check(int(ver.get("technical_stalls", -1)) == 0, "M10.4 dynamic real verification has 0 technical stalls")
	_check(int(ver.get("remaining_particles", -1)) == 0, "M10.4 dynamic real verification collects 100%% grains")
	_check(not (res.get("timed_actions", []) as Array).is_empty(), "M10.4 dynamic solver records timed_actions")


func _test_timing_robustness_and_distinct_routes() -> void:
	var lvl: Dictionary = _make_dynamic_test_level(PuzzleSession.STRATEGY_DYNAMIC)
	(lvl["vehicles"] as Array).pop_back()
	var routes: Array = PuzzleSolver.find_distinct_solutions(lvl, 2, 200, 6000)
	_check(routes.size() >= 2, "M10.4 find_distinct_solutions discovers >= 2 distinct opening routes (got %d)" % routes.size())
	if routes.size() >= 2:
		var r0: Array = routes[0]
		var r1: Array = routes[1]
		_check(str(r0[0]) != str(r1[0]), "M10.4 distinct routes have different opening vehicles (%s vs %s)" % [str(r0[0]), str(r1[0])])
		var rob: Dictionary = PuzzleSolver.check_timing_robustness(lvl, r0)
		_check(bool(rob.get("robust", false)) and int(rob.get("wins", 0)) == 4, "M10.4 winning route is robust across all 4 tap cadences (%d/4)" % int(rob.get("wins", 0)))


func _test_exhausted_budget_reports_unknown() -> void:
	# Tight node budget (max_nodes = 1) on a 5-vehicle puzzle MUST return UNKNOWN + budget_exceeded!
	var lvl: Dictionary = _make_dynamic_test_level(PuzzleSession.STRATEGY_DYNAMIC)
	(lvl["vehicles"] as Array).pop_back()
	var res: Dictionary = PuzzleSolver.solve_level(lvl, 1, 5000, false)
	_check(int(res["status"]) == PuzzleSolver.SolverStatus.UNKNOWN, "M10.4 exhausted search returns UNKNOWN (got %s)" % str(res["status_name"]))
	_check(str(res["reason"]) == "budget_exceeded", "M10.4 exhausted search records reason='budget_exceeded' (got %s)" % str(res["reason"]))


func _test_difficulty_analyzer_v2_five_profiles_and_wilson_ci() -> void:
	# Wilson CI sanity
	var ci_half: Dictionary = DifficultyAnalyzerV2.wilson_ci_95(15, 30)
	_check(float(ci_half["low"]) > 0.30 and float(ci_half["high"]) < 0.70, "M10.4 Wilson 95%% CI for 15/30 is sensible [%.3f, %.3f]" % [float(ci_half["low"]), float(ci_half["high"])])
	var ci_zero: Dictionary = DifficultyAnalyzerV2.wilson_ci_95(0, 30)
	_check(float(ci_zero["low"]) == 0.0 and float(ci_zero["high"]) < 0.14, "M10.4 Wilson 95%% CI for 0/30 bounded cleanly")

	# Trap puzzle where 5 large LAVENDER vehicles tempt Beginner (top layer = 75% of sand) into 5/5 deadlock,
	# while bottom layer is sealed by STRAWBERRY!
	var rle: String = _build_rle_from_layers(48, 48, [
		{"x0": 2, "x1": 45, "y0": 44, "y1": 45, "color": AppConfig.COLOR_STRAWBERRY}, # 88 grains
		{"x0": 2, "x1": 45, "y0": 34, "y1": 43, "color": AppConfig.COLOR_LAVENDER},   # 440 grains (5x88)
	])
	var trap_lvl: Dictionary = {
		"level_id": "test_m10_4_trap",
		"display_name": "Trap Test",
		"sim_width": 48,
		"sim_height": 48,
		"artwork_rle": rle,
		"rng_seed": 2027499,
		"collector_flow": 12,
		"station_strategy": PuzzleSession.STRATEGY_DYNAMIC,
		"rules_version": "m10_tide_walk",
		"vehicles": [
			{"id": "t_str", "type": 0, "color": AppConfig.COLOR_STRAWBERRY, "pos": Vector2(-4.0, -1.5), "dir": VehicleSpec.DIR_W, "capacity": 88},
			{"id": "t_l1", "type": 0, "color": AppConfig.COLOR_LAVENDER, "pos": Vector2(-4.0, 0.5), "dir": VehicleSpec.DIR_W, "capacity": 88},
			{"id": "t_l2", "type": 0, "color": AppConfig.COLOR_LAVENDER, "pos": Vector2(-4.0, 2.5), "dir": VehicleSpec.DIR_W, "capacity": 88},
			{"id": "t_l3", "type": 0, "color": AppConfig.COLOR_LAVENDER, "pos": Vector2(4.0, -1.5), "dir": VehicleSpec.DIR_E, "capacity": 88},
			{"id": "t_l4", "type": 0, "color": AppConfig.COLOR_LAVENDER, "pos": Vector2(4.0, 0.5), "dir": VehicleSpec.DIR_E, "capacity": 88},
			{"id": "t_l5", "type": 0, "color": AppConfig.COLOR_LAVENDER, "pos": Vector2(4.0, 2.5), "dir": VehicleSpec.DIR_E, "capacity": 88},
		],
	}

	var report: Dictionary = DifficultyAnalyzerV2.analyze_level(trap_lvl, {
		"random_trials": 20,
		"beginner_trials": 20,
		"intermediate_trials": 10,
		"advanced_trials": 4,
		"expert_max_nodes": 180,
		"expert_max_time_ms": 6000,
		"verify_real_session": true,
	})
	_check(str(report["analyzer_version"]) == "v2_m10", "M10.4 analyzer_version == v2_m10")
	_check(str(report["solvability_status"]) == "SOLVED", "M10.4 trap level is SOLVED by Expert")
	var rates: Dictionary = report["policy_win_rates"]
	_check(rates.has("random") and rates.has("beginner") and rates.has("intermediate") and rates.has("advanced") and rates.has("expert"), "M10.4 reports all 5 player profiles")
	_check(float(rates["beginner"]) < float(rates["intermediate"]), "M10.4 Beginner falls for top-layer lavender trap (%.2f < Inter %.2f)" % [float(rates["beginner"]), float(rates["intermediate"])])
	_check(float(rates["advanced"]) >= 0.99 and float(rates["expert"]) >= 0.99, "M10.4 Advanced & Expert solve trap level cleanly")
	_check(report.has("legal_winning_move_ratio") and report.has("planning_depth") and report.has("anticipation_ratio") and report.has("recovery_capacity"), "M10.4 outputs all separated strategic indicators")


func _test_strict_difficulty_gate_no_silent_relaxation() -> void:
	var mock_diff: Dictionary = {
		"policy_win_rates": {"random": 0.85, "beginner": 0.70, "intermediate": 0.90, "advanced": 1.0, "expert": 1.0},
		"planning_depth": 1,
		"anticipation_ratio": 0.0,
		"difficulty_score_v2": 32.0,
	}
	var gate_fail: Dictionary = LevelGenerator.check_strict_difficulty_targets(mock_diff, {
		"max_random_win_rate": 0.25,
		"min_planning_depth": 3,
		"min_score_v2": 60.0,
	})
	_check(not bool(gate_fail["passed"]), "M10.4 strict difficulty gate rejects unmet candidate without silent relaxation")
	_check((gate_fail["failures"] as Array).size() == 3, "M10.4 strict difficulty gate enumerates all 3 unmet criteria")

	var gate_pass: Dictionary = LevelGenerator.check_strict_difficulty_targets(mock_diff, {
		"max_random_win_rate": 0.90,
		"min_planning_depth": 1,
	})
	_check(bool(gate_pass["passed"]), "M10.4 strict difficulty gate accepts compliant candidate")
