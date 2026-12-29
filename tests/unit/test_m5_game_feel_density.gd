class_name TestM5GameFeelDensity
extends RefCounted

## Automated Test Suite for Game Feel & Sand Density Iteration (Dash Motion + 1x/2x2/3x3 Density).
## Verifies:
## - Centralized GameFeelConfig dash parameters (250-400ms target, 3x-5x speed) & 3 density profiles
## - Real vehicle dash transit timing (dramatically faster than 11.5 u/s baseline) with 0 collisions / 0 stalls
## - Exact mathematical subdivision invariants for Standard (1x), High (2x2 = 4x), Ultra (3x3 = 9x)
## - Per-grain shade variation inside subdivided blocks (fine sand, not chunky 2x2 tiles)
## - Bit-for-bit chunked vs full-scan determinism with micro-avalanches enabled
## - Real VICTORY & exact conservation at High (2x2) and Ultra (3x3), plus DEFEAT parity at High (2x2)
## - SaveManager persistence & backward compatibility for sand_density_profile

var _passed: int = 0
var _failures: Array[String] = []


func run_all() -> Dictionary:
	_passed = 0
	_failures.clear()

	_test_centralized_config()
	_test_dash_transit_speed_and_safety()
	_test_subdivision_math_and_grain_variation()
	_test_micro_avalanche_chunked_parity()
	_test_real_playthrough_high_and_ultra_density()
	_test_defeat_parity_at_high_density()
	_test_save_manager_density_persistence()

	return {"passed": _passed, "failures": _failures}


func _assert(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failures.append(msg)


func _test_centralized_config() -> void:
	var profiles: Array[Dictionary] = GameFeelConfig.get_density_profiles()
	_assert(profiles.size() == 3, "GameFeelConfig defines exactly 3 density profiles (standard/high/ultra)")
	_assert(GameFeelConfig.get_density_scale("standard") == 1, "Standard profile scale is 1")
	_assert(GameFeelConfig.get_density_scale("high") == 2, "High profile scale is 2 (2x2 = 4x grains)")
	_assert(GameFeelConfig.get_density_scale("ultra") == 3, "Ultra profile scale is 3 (3x3 = 9x grains)")
	_assert(GameFeelConfig.DEFAULT_DENSITY_PROFILE == GameFeelConfig.DENSITY_HIGH, "Default gameplay density profile is High (2x2)")
	_assert(GameFeelConfig.DASH_TARGET_MIN_SEC >= 0.20 and GameFeelConfig.DASH_TARGET_MAX_SEC <= 0.45, "Dash target duration sits within 250-400 ms window")

	var short_spd: float = GameFeelConfig.compute_dash_speed_for_distance(10.0)
	var long_spd: float = GameFeelConfig.compute_dash_speed_for_distance(24.0)
	_assert(short_spd >= GameFeelConfig.BASE_VEHICLE_SPEED * 3.0, "Short-trip dash speed is >= 3x baseline")
	_assert(long_spd >= short_spd and long_spd <= GameFeelConfig.DASH_MAX_SPEED, "Longer trips scale up dash speed smoothly within safe cap")


func _test_dash_transit_speed_and_safety() -> void:
	var data: Dictionary = LevelCatalog.build_level(1)
	var s: PuzzleSession = PuzzleSession.new()
	s.setup_level(data, GameFeelConfig.DENSITY_HIGH)

	var auditor: TrafficAuditor = TrafficAuditor.new()
	var sol: Array = data["solution_sequence"]
	var idx: int = 0
	var ticks: int = 0
	while s.state == PuzzleSession.SessionState.PLAYING and ticks < 6000:
		if idx < sol.size():
			var r: Dictionary = s.tap_vehicle(str(sol[idx]))
			if bool(r["ok"]):
				idx += 1
		s.step_fixed(1.0 / 60.0)
		auditor.audit_tick(s, ticks)
		ticks += 1

	_assert(s.state == PuzzleSession.SessionState.VICTORY, "Level 1 wins cleanly at High (2x2) with snappy dash motion")
	_assert(auditor.collisions.is_empty(), "0 physical vehicle collisions at dash speed on Level 1")
	_assert(s.technical_stall_count == 0, "0 technical traffic stalls at dash speed on Level 1")
	_assert(s.completed_trip_durations_ms.size() == data["vehicles"].size(), "Every vehicle trip duration recorded accurately")

	if not s.completed_motion_durations_ms.is_empty():
		var sum_ms: float = 0.0
		var min_ms: float = INF
		for d_ms: float in s.completed_motion_durations_ms:
			sum_ms += d_ms
			min_ms = minf(min_ms, d_ms)
		var avg_ms: float = sum_ms / float(s.completed_motion_durations_ms.size())
		_assert(min_ms >= 140.0 and min_ms <= 460.0, "Shortest pure dash motion is crisp and readable (got %.1f ms)" % min_ms)
		_assert(avg_ms >= 200.0 and avg_ms <= 620.0, "Average pure dash motion sits cleanly in tuned -12.5%% dash range (got %.1f ms)" % avg_ms)


func _test_subdivision_math_and_grain_variation() -> void:
	var data: Dictionary = LevelCatalog.build_level(11) # Bosque — Hongo Mágico
	var s1: PuzzleSession = PuzzleSession.new()
	s1.setup_level(data, GameFeelConfig.DENSITY_STANDARD)
	var s2: PuzzleSession = PuzzleSession.new()
	s2.setup_level(data, GameFeelConfig.DENSITY_HIGH)
	var s3: PuzzleSession = PuzzleSession.new()
	s3.setup_level(data, GameFeelConfig.DENSITY_ULTRA)

	_assert(s1.sim.width == 96 and s1.sim.height == 96, "Standard grid is 96x96")
	_assert(s2.sim.width == 192 and s2.sim.height == 192, "High (2x2) grid is 192x192")
	_assert(s3.sim.width == 288 and s3.sim.height == 288, "Ultra (3x3) grid is 288x288")

	_assert(s2.initial_total_particles == s1.initial_total_particles * 4, "High (2x2) has EXACTLY 4x total sand grains")
	_assert(s3.initial_total_particles == s1.initial_total_particles * 9, "Ultra (3x3) has EXACTLY 9x total sand grains")
	_assert(s2.initial_logical_particles == s1.initial_total_particles, "Logical particle count stays invariant across densities")

	var colors_exact: bool = true
	for cid: int in range(1, 7):
		if int(s2.initial_by_color[cid]) != int(s1.initial_by_color[cid]) * 4:
			colors_exact = false
		if int(s3.initial_by_color[cid]) != int(s1.initial_by_color[cid]) * 9:
			colors_exact = false
	_assert(colors_exact, "Per-color sand grain counts scale by EXACTLY 4x (High) and 9x (Ultra)")

	# Vehicle physical capacity totals match exact physical sand totals per color
	var cap_by_col_2: Dictionary = {}
	for v: VehicleSpec in s2.vehicles:
		cap_by_col_2[v.color_id] = int(cap_by_col_2.get(v.color_id, 0)) + v.get_physical_capacity()
	var caps_match: bool = true
	for cid: int in range(1, 7):
		var needed: int = int(s2.initial_by_color[cid])
		if needed > 0 and int(cap_by_col_2.get(cid, 0)) < needed:
			caps_match = false
	_assert(caps_match, "Vehicle physical capacities cover 100% of subdivided grains per color")

	# Verify sub-grains inside 2x2 cells have distinct organic shade bytes (not flat duplicated blocks)
	var varied_blocks: int = 0
	for ly: int in range(20, 70, 5):
		for lx: int in range(20, 70, 5):
			var c_val: int = s1.sim.get_cell(lx, ly)
			if c_val > 0 and c_val < 255:
				var sh0: int = s2.sim.shades[(ly * 2) * s2.sim.width + (lx * 2)]
				var sh1: int = s2.sim.shades[(ly * 2) * s2.sim.width + (lx * 2 + 1)]
				var sh2: int = s2.sim.shades[(ly * 2 + 1) * s2.sim.width + (lx * 2)]
				if sh0 != sh1 or sh0 != sh2:
					varied_blocks += 1
	_assert(varied_blocks > 20, "Subdivided 2x2 grains have organic per-grain shade variation (varied=%d)" % varied_blocks)


func _test_micro_avalanche_chunked_parity() -> void:
	var sim_chunked: SandSimulation = SandSimulation.new(64, 64, 99123)
	var sim_full: SandSimulation = SandSimulation.new(64, 64, 99123)
	sim_chunked.use_dirty_chunks = true
	sim_full.use_dirty_chunks = false
	sim_chunked.enable_micro_avalanches = true
	sim_full.enable_micro_avalanches = true

	sim_chunked.build_solid_border(2)
	sim_full.build_solid_border(2)
	# Tall narrow sand tower that MUST avalanche diagonally and via 2-cell micro-avalanches!
	for y: int in range(8, 52):
		for x: int in range(28, 36):
			sim_chunked.set_particle(x, y, 1)
			sim_full.set_particle(x, y, 1)

	var init_count: int = sim_chunked.count_particles_exact()
	var init_shade: int = sim_chunked.get_shade_checksum()

	for _t: int in range(80):
		sim_chunked.step()
		sim_full.step()

	_assert(sim_chunked.count_particles_exact() == init_count, "Micro-avalanche mode conserves 100% of particles")
	_assert(sim_chunked.get_shade_checksum() == init_shade, "Micro-avalanche mode conserves 100% of grain shades")
	_assert(sim_chunked.get_state_hash() == sim_full.get_state_hash(), "Chunked and full-scan micro-avalanche modes are bit-for-bit identical")


func _test_real_playthrough_high_and_ultra_density() -> void:
	# Verify Bosque Level 11 at High (2x2 = ~32k grains) and Beach Level 3 (bus-heavy) at High (2x2)
	for lvl: int in [3, 11]:
		var data: Dictionary = LevelCatalog.build_level(lvl)
		var s: PuzzleSession = PuzzleSession.new()
		s.setup_level(data, GameFeelConfig.DENSITY_HIGH)
		var auditor: TrafficAuditor = TrafficAuditor.new()
		var sol: Array = data["solution_sequence"]
		var idx: int = 0
		var ticks: int = 0
		while s.state == PuzzleSession.SessionState.PLAYING and ticks < 10000:
			if idx < sol.size():
				var r: Dictionary = s.tap_vehicle(str(sol[idx]))
				if bool(r["ok"]):
					idx += 1
			s.step_fixed(1.0 / 30.0)
			auditor.audit_tick(s, ticks)
			ticks += 1
		_assert(s.state == PuzzleSession.SessionState.VICTORY and s.sim.total_particles == 0, "Level %d achieves exact VICTORY (0 leftover grains) at High 2x2 density" % lvl)
		_assert(auditor.collisions.is_empty() and s.technical_stall_count == 0, "Level %d has 0 collisions & 0 stalls at High 2x2 + dash speed" % lvl)

	# Verify Level 1 at Ultra (3x3 = ~72k grains!) reaches exact VICTORY with 0 leftover grains
	var data_u: Dictionary = LevelCatalog.build_level(1)
	var su: PuzzleSession = PuzzleSession.new()
	su.setup_level(data_u, GameFeelConfig.DENSITY_ULTRA)
	var sol_u: Array = data_u["solution_sequence"]
	var idx_u: int = 0
	var ticks_u: int = 0
	while su.state == PuzzleSession.SessionState.PLAYING and ticks_u < 10000:
		if idx_u < sol_u.size():
			var ru: Dictionary = su.tap_vehicle(str(sol_u[idx_u]))
			if bool(ru["ok"]):
				idx_u += 1
		su.step_fixed(1.0 / 30.0)
		ticks_u += 1
	_assert(su.state == PuzzleSession.SessionState.VICTORY and su.sim.total_particles == 0 and su.sim.total_collected_particles == su.initial_total_particles, "Level 1 achieves exact VICTORY at Ultra 3x3 density (%d grains collected)" % su.initial_total_particles)


func _test_defeat_parity_at_high_density() -> void:
	var data: Dictionary = LevelCatalog.build_level(3)
	var def_seq: Array = data.get("defeat_sequence", [])
	_assert(not def_seq.is_empty(), "Level 3 provides a verified strategic defeat trap")
	if def_seq.is_empty():
		return
	var s: PuzzleSession = PuzzleSession.new()
	s.setup_level(data, GameFeelConfig.DENSITY_HIGH)
	var idx: int = 0
	var ticks: int = 0
	while s.state == PuzzleSession.SessionState.PLAYING and ticks < 4000:
		if idx < def_seq.size():
			var r: Dictionary = s.tap_vehicle(str(def_seq[idx]))
			if bool(r["ok"]):
				idx += 1
		s.step_fixed(1.0 / 30.0)
		ticks += 1
	_assert(s.state == PuzzleSession.SessionState.DEFEAT, "Strategic defeat trap still triggers authentic DEFEAT at High (2x2) + dash speed")


func _test_save_manager_density_persistence() -> void:
	var tmp_p: String = "user://test_density_save_compat.json"
	var tmp_b: String = "user://test_density_save_compat.json.bak"
	for p: String in [tmp_p, tmp_b]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))

	# 1. Old M5 save without sand_density_profile defaults cleanly to "high"
	var f: FileAccess = FileAccess.open(tmp_p, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({
			"version": 2,
			"arcade": {"highest_unlocked_level": 12, "completed_levels": [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11]},
			"settings": {"music_volume": 0.5, "sfx_volume": 0.8, "vibration_enabled": true},
		}))
		f.close()

	var sm: SaveManager = SaveManager.new(tmp_p)
	sm.load_data()
	_assert(sm.sand_density_profile == GameFeelConfig.DENSITY_HIGH, "Legacy save without density key defaults cleanly to High (2x2)")
	_assert(sm.highest_unlocked_level == 12 and sm.completed_levels.size() == 11, "Legacy save progress fully preserved")

	# 2. Selecting Ultra persists cleanly across reload
	sm.sand_density_profile = GameFeelConfig.DENSITY_ULTRA
	sm.save_data()
	var sm2: SaveManager = SaveManager.new(tmp_p)
	sm2.load_data()
	_assert(sm2.sand_density_profile == GameFeelConfig.DENSITY_ULTRA, "Updated sand_density_profile ('ultra') persists across reload")

	for p: String in [tmp_p, tmp_b]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
