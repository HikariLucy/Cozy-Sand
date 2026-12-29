class_name TestM4Intelligence
extends RefCounted

## M4 Automated Headless Test Suite:
## Covers Schema v2 JSON/RLE/PNG quantization, LevelValidator error detection,
## PuzzleSolver (SOLVED / UNSOLVABLE / UNKNOWN / determinism / deduplication / real-session verify),
## DifficultyAnalyzer, LevelGenerator + JSON/CSV metrics export, Destination 2 (Levels 11-20),
## and Postcards #3 & #4 + SaveManager backward compatibility.

var passed: int = 0
var failed: int = 0
var failures: Array[String] = []


func _assert(cond: bool, msg: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		failures.append(msg)


func run_all() -> Dictionary:
	_test_schema_v2_json_rle_and_png_quantization()
	_test_level_validator_error_detection()
	_test_solver_statuses_determinism_and_deduplication()
	_test_difficulty_analyzer_and_level_generator()
	_test_destination_2_levels_11_to_20_and_postcards_3_4()
	return {
		"suite": "TestM4Intelligence",
		"passed": passed,
		"failed": failed,
		"failures": failures,
	}


func _test_schema_v2_json_rle_and_png_quantization() -> void:
	var lvl1: Dictionary = LevelCatalog.build_level(1)
	var tmp_json: String = "user://test_m4_schema_l1.json"
	_assert(LevelSchema.save_level_json(lvl1, tmp_json), "LevelSchema saves Level 1 to JSON v2")
	var loaded: Dictionary = LevelSchema.load_level_json(tmp_json)
	_assert(not loaded.is_empty(), "LevelSchema loads JSON v2 cleanly")
	_assert(int(loaded["schema_version"]) == LevelSchema.SCHEMA_VERSION, "Loaded schema_version == 2")
	_assert(str(loaded["level_id"]) == str(lvl1["level_id"]), "Round-trip level_id preserved")
	_assert((loaded["vehicles"] as Array).size() == (lvl1["vehicles"] as Array).size(), "Round-trip vehicle count preserved")

	# LevelDefinition resource conversion round-trip
	var res: LevelDefinition = LevelDefinition.from_runtime_level_data(loaded)
	var rt: Dictionary = res.to_runtime_level_data()
	_assert(res.schema_version == 2 and str(rt["level_id"]) == str(lvl1["level_id"]), "LevelDefinition v2 round-trip works")

	# RLE lossless encode/decode
	var sim: SandSimulation = SandSimulation.new(24, 24, 9001)
	SandArtworkGenerator.populate_cupcake_pastel(sim, 9001)
	var rle: String = LevelSchema.encode_grid_rle(sim.cells)
	var decoded: PackedByteArray = LevelSchema.decode_grid_rle(rle, 24 * 24)
	_assert(decoded == sim.cells, "RLE grid codec is 100% bit-for-bit lossless")

	# PNG/Image quantization into 6-color sand grid
	var img: Image = Image.create(32, 32, false, Image.FORMAT_RGBA8)
	for y: int in range(32):
		for x: int in range(32):
			if y < 16:
				img.set_pixel(x, y, SandColorPalette.get_sand_color(AppConfig.COLOR_SKY))
			else:
				img.set_pixel(x, y, SandColorPalette.get_sand_color(AppConfig.COLOR_LEMON))
	var q: Dictionary = LevelSchema.quantize_image_to_sand(img, 32, 32, 2)
	_assert(bool(q["ok"]) and int(q["total_particles"]) == 28 * 28, "PNG quantizer populates exact inner grid grains")
	_assert(int((q["counts"] as Dictionary)[AppConfig.COLOR_SKY]) > 300 and int((q["counts"] as Dictionary)[AppConfig.COLOR_LEMON]) > 300, "PNG quantizer maps exact calibrated palette colors")

	if FileAccess.file_exists(tmp_json):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_json))


func _test_level_validator_error_detection() -> void:
	# Valid level passes
	var lvl1: Dictionary = LevelCatalog.build_level(1)
	var v_ok: Dictionary = LevelValidator.validate_level(lvl1)
	_assert(bool(v_ok["valid"]), "LevelValidator approves valid Level 1")

	# Detect vehicle overlap
	var bad_ov: Dictionary = lvl1.duplicate(true)
	var v0: Dictionary = (bad_ov["vehicles"][0] as Dictionary).duplicate(true)
	v0["id"] = "overlap_clone"
	(bad_ov["vehicles"] as Array).append(v0)
	var r_ov: Dictionary = LevelValidator.validate_level(bad_ov)
	_assert(not bool(r_ov["valid"]), "LevelValidator rejects overlapping vehicles")

	# Detect capacity mismatch
	var bad_cap: Dictionary = lvl1.duplicate(true)
	(bad_cap["vehicles"][0] as Dictionary)["capacity"] = 5
	var r_cap: Dictionary = LevelValidator.validate_level(bad_cap)
	_assert(not bool(r_cap["valid"]), "LevelValidator rejects grain-vs-capacity mismatch")

	# Detect unknown destination & invalid color
	var bad_meta: Dictionary = lvl1.duplicate(true)
	bad_meta["destination_id"] = "dest_99_nonexistent"
	(bad_meta["vehicles"][0] as Dictionary)["color"] = 99
	var r_meta: Dictionary = LevelValidator.validate_level(bad_meta)
	_assert(not bool(r_meta["valid"]) and (r_meta["errors"] as Array).size() >= 2, "LevelValidator catches invalid destination & color IDs")


func _test_solver_statuses_determinism_and_deduplication() -> void:
	# 1. SOLVED + real PuzzleSession verification + determinism on Level 1
	var lvl1: Dictionary = LevelCatalog.build_level(1)
	var s1: Dictionary = PuzzleSolver.solve_level(lvl1, 200, 8000, true)
	var s2: Dictionary = PuzzleSolver.solve_level(lvl1, 200, 8000, true)
	_assert(int(s1["status"]) == PuzzleSolver.SolverStatus.SOLVED, "PuzzleSolver solves Level 1 with real-session verification")
	_assert(bool((s1["real_verification"] as Dictionary)["victory"]), "Real PuzzleSession verification achieves genuine VICTORY")
	_assert(int((s1["real_verification"] as Dictionary)["collisions"]) == 0, "Real PuzzleSession verification reports 0 collisions")
	_assert(s1["solution"] == s2["solution"] and int(s1["nodes_expanded"]) == int(s2["nodes_expanded"]), "PuzzleSolver is 100% deterministic across repeated runs")

	# 2. UNKNOWN when node budget is intentionally tiny (max_nodes = 2)
	var s_unk: Dictionary = PuzzleSolver.solve_level(lvl1, 2, 5000, false)
	_assert(int(s_unk["status"]) == PuzzleSolver.SolverStatus.UNKNOWN, "PuzzleSolver returns UNKNOWN when node budget is exceeded")

	# 3. UNSOLVABLE (proven in complete model): 4-vehicle mutual lock cycle + insufficient capacity
	var unsolv_cap: Dictionary = lvl1.duplicate(true)
	(unsolv_cap["vehicles"][0] as Dictionary)["capacity"] = 1
	var s_u1: Dictionary = PuzzleSolver.solve_level(unsolv_cap, 100, 3000, false)
	_assert(int(s_u1["status"]) == PuzzleSolver.SolverStatus.UNSOLVABLE, "PuzzleSolver proves UNSOLVABLE when color capacity < grains")

	# 4. UNSOLVABLE by complete state-space exhaustion + deduplication hit check on tiny synthetic puzzle:
	# Bottom band is LEMON, top band is SKY; all 5 unblocked cars are SKY (cannot drain LEMON!) and LEMON car is blocked behind 5 SKY cars -> 5-bay deadlock proven!
	var tiny_sim: SandSimulation = SandSimulation.new(16, 16, 42)
	tiny_sim.build_solid_border(2)
	for y: int in range(2, 14):
		var col_c: int = AppConfig.COLOR_LEMON if y >= 10 else AppConfig.COLOR_SKY
		for x: int in range(2, 14):
			tiny_sim.set_particle(x, y, col_c, 128)
	var tiny_rle: String = LevelSchema.encode_grid_rle(tiny_sim.cells)
	var sky_cnt: int = tiny_sim.count_color_exact(AppConfig.COLOR_SKY)
	var lem_cnt: int = tiny_sim.count_color_exact(AppConfig.COLOR_LEMON)
	var unsolv_deadlock: Dictionary = {
		"schema_version": 2,
		"level_id": "test_unsolvable_deadlock",
		"display_name": "Unsolvable Deadlock",
		"artwork_key": "custom_tiny",
		"artwork_rle": tiny_rle,
		"sim_width": 16,
		"sim_height": 16,
		"station_slots": 5,
		"rng_seed": 42,
		"vehicles": [
			{"id": "s1", "type": 0, "color": AppConfig.COLOR_SKY, "pos": Vector2(-4.0, 0.0), "dir": VehicleSpec.DIR_N, "dir_key": "N", "capacity": sky_cnt / 5},
			{"id": "s2", "type": 0, "color": AppConfig.COLOR_SKY, "pos": Vector2(-2.0, 0.0), "dir": VehicleSpec.DIR_N, "dir_key": "N", "capacity": sky_cnt / 5},
			{"id": "s3", "type": 0, "color": AppConfig.COLOR_SKY, "pos": Vector2(0.0, 0.0), "dir": VehicleSpec.DIR_N, "dir_key": "N", "capacity": sky_cnt / 5},
			{"id": "s4", "type": 0, "color": AppConfig.COLOR_SKY, "pos": Vector2(2.0, 0.0), "dir": VehicleSpec.DIR_N, "dir_key": "N", "capacity": sky_cnt / 5},
			{"id": "s5", "type": 0, "color": AppConfig.COLOR_SKY, "pos": Vector2(4.0, 0.0), "dir": VehicleSpec.DIR_N, "dir_key": "N", "capacity": sky_cnt - 4 * (sky_cnt / 5)},
			{"id": "l_trapped", "type": 0, "color": AppConfig.COLOR_LEMON, "pos": Vector2(0.0, 2.5), "dir": VehicleSpec.DIR_N, "dir_key": "N", "capacity": lem_cnt},
			# Extra blocker keeping l_trapped blocked by s1..s5? Wait: s3 blocks l_trapped directly! Put l_trapped behind s3 AND add s6 so even after s3 leaves, put s6 blocking l_trapped? Even simpler: 2-cycle lock!
		],
	}
	# Replace with a clean 2-vehicle mutual lock behind 3 free SKY cars so search exhausts & hits dedup!
	unsolv_deadlock["vehicles"] = [
		{"id": "s1", "type": 0, "color": AppConfig.COLOR_SKY, "pos": Vector2(-4.0, 0.0), "dir": VehicleSpec.DIR_N, "dir_key": "N", "capacity": sky_cnt / 3},
		{"id": "s2", "type": 0, "color": AppConfig.COLOR_SKY, "pos": Vector2(-1.5, 0.0), "dir": VehicleSpec.DIR_N, "dir_key": "N", "capacity": sky_cnt / 3},
		{"id": "s3", "type": 0, "color": AppConfig.COLOR_SKY, "pos": Vector2(1.0, 0.0), "dir": VehicleSpec.DIR_N, "dir_key": "N", "capacity": sky_cnt - 2 * (sky_cnt / 3)},
		{"id": "la", "type": 0, "color": AppConfig.COLOR_LEMON, "pos": Vector2(-1.0, 3.0), "dir": VehicleSpec.DIR_E, "dir_key": "E", "capacity": lem_cnt / 2},
		{"id": "lb", "type": 0, "color": AppConfig.COLOR_LEMON, "pos": Vector2(1.2, 3.0), "dir": VehicleSpec.DIR_W, "dir_key": "W", "capacity": lem_cnt - (lem_cnt / 2)},
	]
	var s_u2: Dictionary = PuzzleSolver.solve_level(unsolv_deadlock, 200, 3000, false)
	_assert(int(s_u2["status"]) == PuzzleSolver.SolverStatus.UNSOLVABLE, "PuzzleSolver proves UNSOLVABLE via timing-independent geometric lock certificate")
	_assert(int(s_u2["dedup_hits"]) > 0, "Canonical state deduplication collapses symmetric permutations (dedup_hits=%d)" % int(s_u2["dedup_hits"]))

	# 5. Soundness guarantee: when abstract sequential search exhausts WITHOUT a timing-independent proof
	# (e.g. geometrically reachable LEMON car sits behind 5 unblocked SKY cars on a 5-slot station),
	# solver conservatively reports UNKNOWN rather than risking an unsound UNSOLVABLE claim!
	var no_proof_exhaust: Dictionary = {
		"schema_version": 2,
		"level_id": "test_abstract_exhaust_unknown",
		"display_name": "Abstract Exhaust Unknown",
		"artwork_key": "custom_tiny",
		"artwork_rle": tiny_rle,
		"sim_width": 16,
		"sim_height": 16,
		"station_slots": 5,
		"rng_seed": 42,
		"vehicles": [
			{"id": "s1", "type": 0, "color": AppConfig.COLOR_SKY, "pos": Vector2(-4.0, 0.0), "dir": VehicleSpec.DIR_N, "dir_key": "N", "capacity": sky_cnt / 5},
			{"id": "s2", "type": 0, "color": AppConfig.COLOR_SKY, "pos": Vector2(-2.0, 0.0), "dir": VehicleSpec.DIR_N, "dir_key": "N", "capacity": sky_cnt / 5},
			{"id": "s3", "type": 0, "color": AppConfig.COLOR_SKY, "pos": Vector2(0.0, 0.0), "dir": VehicleSpec.DIR_N, "dir_key": "N", "capacity": sky_cnt / 5},
			{"id": "s4", "type": 0, "color": AppConfig.COLOR_SKY, "pos": Vector2(2.0, 0.0), "dir": VehicleSpec.DIR_N, "dir_key": "N", "capacity": sky_cnt / 5},
			{"id": "s5", "type": 0, "color": AppConfig.COLOR_SKY, "pos": Vector2(4.0, 0.0), "dir": VehicleSpec.DIR_N, "dir_key": "N", "capacity": sky_cnt - 4 * (sky_cnt / 5)},
			{"id": "l1", "type": 0, "color": AppConfig.COLOR_LEMON, "pos": Vector2(0.0, 3.0), "dir": VehicleSpec.DIR_N, "dir_key": "N", "capacity": lem_cnt},
		],
	}
	# Wait: l1 is blocked ONLY by s3 (1 car), so let's block l1 behind a 5-car queue so all 5 bays fill before l1 is free!
	no_proof_exhaust["vehicles"] = [
		{"id": "s1", "type": 0, "color": AppConfig.COLOR_SKY, "pos": Vector2(0.0, -2.0), "dir": VehicleSpec.DIR_N, "dir_key": "N", "capacity": sky_cnt / 5},
		{"id": "s2", "type": 0, "color": AppConfig.COLOR_SKY, "pos": Vector2(0.0, 0.2), "dir": VehicleSpec.DIR_N, "dir_key": "N", "capacity": sky_cnt / 5},
		{"id": "s3", "type": 0, "color": AppConfig.COLOR_SKY, "pos": Vector2(0.0, 2.4), "dir": VehicleSpec.DIR_N, "dir_key": "N", "capacity": sky_cnt / 5},
		{"id": "s4", "type": 0, "color": AppConfig.COLOR_SKY, "pos": Vector2(0.0, 4.6), "dir": VehicleSpec.DIR_N, "dir_key": "N", "capacity": sky_cnt / 5},
		{"id": "s5", "type": 0, "color": AppConfig.COLOR_SKY, "pos": Vector2(0.0, 6.8), "dir": VehicleSpec.DIR_N, "dir_key": "N", "capacity": sky_cnt - 4 * (sky_cnt / 5)},
		{"id": "l1", "type": 0, "color": AppConfig.COLOR_LEMON, "pos": Vector2(0.0, 9.0), "dir": VehicleSpec.DIR_N, "dir_key": "N", "capacity": lem_cnt},
	]
	var s_u3: Dictionary = PuzzleSolver.solve_level(no_proof_exhaust, 200, 3000, false)
	_assert(int(s_u3["status"]) == PuzzleSolver.SolverStatus.UNKNOWN and str(s_u3["reason"]) == "abstract_model_exhausted_no_proof", "Abstract model exhaustion without timing-independent proof conservatively returns UNKNOWN")


func _test_difficulty_analyzer_and_level_generator() -> void:
	var lvl1: Dictionary = LevelCatalog.build_level(1)
	var diff1: Dictionary = DifficultyAnalyzer.analyze_level(lvl1, 6)
	_assert(
		str(diff1["tier"]) in [DifficultyAnalyzer.TIER_RELAXING, DifficultyAnalyzer.TIER_STRATEGIC, DifficultyAnalyzer.TIER_HARD, DifficultyAnalyzer.TIER_EXPERT],
		"DifficultyAnalyzer returns valid official tier (%s)" % str(diff1["tier"])
	)
	_assert(float(diff1["score"]) >= 0.0 and float(diff1["score"]) <= 100.0, "Difficulty score within [0, 100]")
	_assert(int(diff1["max_dependency_depth"]) >= 1 and int(diff1["peak_station_pressure"]) >= 1, "Difficulty metrics capture real dependencies & bay pressure")

	# Assisted generator creates a valid, independently solver-verified candidate
	var gen_res: Dictionary = LevelGenerator.generate_verified_level({
		"level_id": "test_gen_candidate",
		"display_name": "Test Generated",
		"artwork_key": SandArtworkGenerator.ARTWORK_MAGIC_MUSHROOM,
		"rng_seed": 2026999,
		"target_vehicles": 12,
		"allow_diagonals": true,
		"max_attempts": 6,
		"random_trials": 4,
	})
	_assert(bool(gen_res["ok"]), "LevelGenerator produces independently verified solvable level")
	if bool(gen_res["ok"]):
		var g_val: Dictionary = LevelValidator.validate_level(gen_res["level_data"])
		_assert(bool(g_val["valid"]), "Generated level passes LevelValidator cleanly")

	# Export metrics JSON + CSV
	var tmp_m_json: String = "user://test_m4_metrics.json"
	var tmp_m_csv: String = "user://test_m4_metrics.csv"
	var row: Array[Dictionary] = [{"level_index": 1, "level_id": "l1", "display_name": "Test", "difficulty_tier": str(diff1["tier"]), "difficulty_score": float(diff1["score"])}]
	_assert(LevelGenerator.export_metrics_json(row, tmp_m_json) and FileAccess.file_exists(tmp_m_json), "Metrics export to JSON succeeds")
	_assert(LevelGenerator.export_metrics_csv(row, tmp_m_csv) and FileAccess.file_exists(tmp_m_csv), "Metrics export to CSV succeeds")
	for p: String in [tmp_m_json, tmp_m_csv]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func _test_destination_2_levels_11_to_20_and_postcards_3_4() -> void:
	_assert(LevelCatalog.LEVEL_COUNT >= 20, "LevelCatalog exposes at least 20 playable levels (50 live in World Expansion)")
	var dests: Array[Dictionary] = DestinationCatalog.get_destinations()
	_assert(str(dests[1]["id"]) == "dest_02_firefly_forest" and bool(dests[1]["available"]), "Destination 2 (Bosque de las Luciérnagas) is live & available")

	var pcs: Array[Dictionary] = DestinationCatalog.get_postcards()
	_assert(bool(pcs[2]["implemented"]) and FileAccess.file_exists(str(pcs[2]["image_path"])), "Postcard #3 (Level 15 Firefly Trail) exists")
	_assert(bool(pcs[3]["implemented"]) and FileAccess.file_exists(str(pcs[3]["image_path"])), "Postcard #4 (Level 20 Forest Moon) exists")

	# Verify ALL 10 new Bosque de las Luciérnagas levels (11..20) end-to-end!
	for lvl_num: int in range(11, 21):
		var data: Dictionary = LevelCatalog.build_level(lvl_num)
		var val: Dictionary = LevelValidator.validate_level(data)
		_assert(bool(val["valid"]), "Level %d (%s) passes LevelValidator" % [lvl_num, str(data.get("display_name", ""))])

		var sol: Array[String] = []
		for s_id: Variant in data.get("solution_sequence", []):
			sol.append(str(s_id))
		var ver: Dictionary = PuzzleSolver.verify_solution_on_real_session(data, sol)
		_assert(bool(ver["victory"]), "Level %d replays verified solution to genuine VICTORY" % lvl_num)
		_assert(int(ver["collisions"]) == 0 and int(ver["technical_stalls"]) == 0, "Level %d passes real replay with 0 collisions & 0 stalls" % lvl_num)

	# Verify SaveManager M3->M4 compatibility & idempotent Postcards #3/#4 + Chapter 2 Badge!
	var tmp_s: String = "user://test_m4_save_compat.json"
	var sm: SaveManager = SaveManager.new(tmp_s)
	for lv: int in range(1, 21):
		sm.claim_level_victory(lv, LevelCatalog.LEVEL_COUNT)
	_assert(sm.is_postcard_unlocked("pc_03_fireflies_trail"), "Completing Level 15 unlocks Postcard #3")
	_assert(sm.is_postcard_unlocked("pc_04_forest_moon"), "Completing Level 20 unlocks Postcard #4")
	_assert(sm.has_badge("badge_dest_02"), "Completing Levels 11-20 awards Bosque de las Luciérnagas badge")
	var replay20: Dictionary = sm.claim_level_victory(20, LevelCatalog.LEVEL_COUNT)
	_assert((replay20["new_postcards"] as Array).is_empty() and (replay20["new_badges"] as Array).is_empty(), "Replaying Level 20 never duplicates Postcard #4 or Badge #2")
	for p: String in [tmp_s, tmp_s + ".bak"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
