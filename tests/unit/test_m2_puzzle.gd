class_name TestM2Puzzle
extends RefCounted

## Comprehensive M2 Automated Headless Test Suite (Section 18).
## Uses REAL VehicleSpec, VehicleBlocker, PuzzleSession, SandSimulation, LevelCatalog, SaveManager, and GameLevel.
## Zero mocked or falsified physics!

var _passed: int = 0
var _failures: Array[String] = []


func _assert(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failures.append(msg)


func run_all() -> Dictionary:
	_passed = 0
	_failures.clear()

	_test_vehicle_dimensions_and_8_orientations()
	_test_cardinal_diagonal_and_swept_blocking()
	_test_touch_obb_picking()
	_test_atomic_reservations_5_slot_cap_and_no_early_extraction()
	_test_waiting_selective_extraction_exact_capacity_and_slot_release()
	_test_defeat_and_no_premature_defeat()
	_test_deterministic_restart()
	_test_save_manager_persistence()
	_test_all_5_levels_real_solutions_and_defeat_traps()
	_test_offline_and_project_assets()

	return {"passed": _passed, "failures": _failures}


func _test_vehicle_dimensions_and_8_orientations() -> void:
	var car: VehicleSpec = VehicleSpec.new("c", VehicleSpec.VehicleType.SMALL_CAR, 1, Vector2.ZERO, VehicleSpec.DIR_N)
	var mini: VehicleSpec = VehicleSpec.new("m", VehicleSpec.VehicleType.MINIBUS, 2, Vector2.ZERO, VehicleSpec.DIR_NE)
	var bus: VehicleSpec = VehicleSpec.new("b", VehicleSpec.VehicleType.LONG_BUS, 3, Vector2.ZERO, VehicleSpec.DIR_SW)

	_assert(car.get_dimensions().z < mini.get_dimensions().z, "Small Car length < Minibus length")
	_assert(mini.get_dimensions().z < bus.get_dimensions().z, "Minibus length < Long Bus length")
	_assert(car.get_capacity_weight() < mini.get_capacity_weight() and mini.get_capacity_weight() < bus.get_capacity_weight(), "Capacity weights scale Small Car < Minibus < Long Bus")

	var keys: Array[String] = ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
	var unique_dirs: Array[Vector2] = []
	for k: String in keys:
		var d: Vector2 = VehicleSpec.dir_from_key(k)
		_assert(absf(d.length() - 1.0) < 0.001, "Orientation %s is unit length" % k)
		var is_dup: bool = false
		for prev: Vector2 in unique_dirs:
			if prev.distance_to(d) < 0.05:
				is_dup = true
		_assert(not is_dup, "Orientation %s is distinct" % k)
		unique_dirs.append(d)


func _test_cardinal_diagonal_and_swept_blocking() -> void:
	# 1. Diagonal NE blocked by cardinal vehicle mid-path (swept collision check!)
	var diag_car: VehicleSpec = VehicleSpec.new("d_ne", VehicleSpec.VehicleType.SMALL_CAR, 1, Vector2(0.0, 0.0), VehicleSpec.DIR_NE)
	var mid_blocker: VehicleSpec = VehicleSpec.new("mid", VehicleSpec.VehicleType.MINIBUS, 2, Vector2(4.0, -4.0), VehicleSpec.DIR_N)
	var chk_diag: Dictionary = VehicleBlocker.check_path(diag_car, [diag_car, mid_blocker], 14.0, 0.08)
	_assert(bool(chk_diag["blocked"]), "Diagonal NE car blocked by obstacle mid-path (swept OBB)")
	_assert(str(chk_diag["blocker_id"]) == "mid", "Diagonal blocker_id accurately identified")

	# 2. Diagonal NW free when obstacle is off-corridor
	var diag_nw: VehicleSpec = VehicleSpec.new("d_nw", VehicleSpec.VehicleType.SMALL_CAR, 1, Vector2(0.0, 0.0), VehicleSpec.DIR_NW)
	var chk_nw_free: Dictionary = VehicleBlocker.check_path(diag_nw, [diag_nw, mid_blocker], 14.0, 0.08)
	_assert(not bool(chk_nw_free["blocked"]), "Diagonal NW car is free when obstacle is in NE quadrant")

	# 3. Diagonal SE blocked by another diagonal SW vehicle crossing its swept corridor
	var d_se: VehicleSpec = VehicleSpec.new("d_se", VehicleSpec.VehicleType.MINIBUS, 3, Vector2(-3.0, -3.0), VehicleSpec.DIR_SE)
	var d_sw: VehicleSpec = VehicleSpec.new("d_sw", VehicleSpec.VehicleType.SMALL_CAR, 4, Vector2(1.0, 1.0), VehicleSpec.DIR_SW)
	var chk_cross: Dictionary = VehicleBlocker.check_path(d_se, [d_se, d_sw], 14.0, 0.08)
	_assert(bool(chk_cross["blocked"]), "Diagonal SE minibus blocked by diagonal SW car on swept path")

	# 4. Long Bus blocks TWO separate vertical cars simultaneously
	var long_bus: VehicleSpec = VehicleSpec.new("bus", VehicleSpec.VehicleType.LONG_BUS, 2, Vector2(0.0, -2.0), VehicleSpec.DIR_E)
	var car_left: VehicleSpec = VehicleSpec.new("cl", VehicleSpec.VehicleType.SMALL_CAR, 1, Vector2(-1.4, 1.0), VehicleSpec.DIR_N)
	var car_right: VehicleSpec = VehicleSpec.new("cr", VehicleSpec.VehicleType.SMALL_CAR, 3, Vector2(1.4, 1.0), VehicleSpec.DIR_N)
	var all_v: Array[VehicleSpec] = [long_bus, car_left, car_right]
	_assert(not VehicleBlocker.can_exit(car_left, all_v, 14.0, 0.08), "Long Bus blocks left vertical car")
	_assert(not VehicleBlocker.can_exit(car_right, all_v, 14.0, 0.08), "Long Bus blocks right vertical car")
	_assert(VehicleBlocker.can_exit(long_bus, all_v, 14.0, 0.08), "Long Bus itself has clear East exit")


func _test_touch_obb_picking() -> void:
	var diag_v: VehicleSpec = VehicleSpec.new("pick_me", VehicleSpec.VehicleType.MINIBUS, 1, Vector2(2.0, 3.0), VehicleSpec.DIR_NE)
	_assert(GameLevel._point_in_vehicle_obb(Vector2(2.0, 3.0), diag_v, 0.22), "OBB pick hits vehicle center")
	var nose_pt: Vector2 = Vector2(2.0, 3.0) + VehicleSpec.DIR_NE * (diag_v.get_dimensions().z * 0.45)
	_assert(GameLevel._point_in_vehicle_obb(nose_pt, diag_v, 0.22), "OBB pick hits rotated diagonal nose")
	var far_pt: Vector2 = Vector2(2.0, 3.0) + Vector2(2.5, 2.5)
	_assert(not GameLevel._point_in_vehicle_obb(far_pt, diag_v, 0.22), "OBB pick rejects distant point")


func _test_atomic_reservations_5_slot_cap_and_no_early_extraction() -> void:
	var data: Dictionary = LevelCatalog.build_level(1)
	var s: PuzzleSession = PuzzleSession.new()
	s.setup_level(data)

	# Identify 6 free vehicles at start of Level 1 (actually Level 1 has 8 free at start!)
	var free_ids: Array[String] = []
	for v: VehicleSpec in s.vehicles:
		if VehicleBlocker.can_exit(v, s.vehicles, 16.0, 0.08):
			free_ids.append(v.id)
	_assert(free_ids.size() >= 6, "Level 1 has >= 6 unblocked vehicles to test 5-slot cap")

	# Rapidly tap 5 distinct free vehicles without stepping time (concurrent reservations!)
	var slots_claimed: Array[int] = []
	for i: int in range(5):
		var r: Dictionary = s.tap_vehicle(free_ids[i])
		_assert(bool(r["ok"]), "Concurrent tap #%d succeeds" % (i + 1))
		var sl: int = int(r["slot"])
		_assert(not slots_claimed.has(sl), "Atomic reservation gives unique slot %d" % sl)
		slots_claimed.append(sl)

	_assert(s.get_reserved_slot_count() == 5, "Exactly 5 slots reserved")

	# Double-tap on already-dispatched vehicle rejected
	var dup_r: Dictionary = s.tap_vehicle(free_ids[0])
	_assert(not bool(dup_r["ok"]) and str(dup_r["reason"]) == "not_parked", "Double tap on dispatched vehicle rejected")

	# 6th free vehicle rejected with station_full
	var sixth_r: Dictionary = s.tap_vehicle(free_ids[5])
	_assert(not bool(sixth_r["ok"]) and str(sixth_r["reason"]) == "station_full", "6th vehicle rejected when 5 slots reserved")

	# Step 1 tick: vehicles are still driving -> ZERO sand collected yet!
	s.step_fixed(1.0 / 60.0)
	_assert(s.sim.total_collected_particles == 0, "Zero sand extracted before any vehicle reaches the station")


func _test_waiting_selective_extraction_exact_capacity_and_slot_release() -> void:
	var data: Dictionary = LevelCatalog.build_level(1)
	var s: PuzzleSession = PuzzleSession.new()
	s.setup_level(data)

	# Tap buried Mint car first (v7_mnt_car -> Mint is buried above Lemon/Peach in Level 1!)
	var r_mint: Dictionary = s.tap_vehicle("v7_mnt_car")
	_assert(bool(r_mint["ok"]), "Buried Mint car dispatched")
	var v_mint: VehicleSpec = s.find_vehicle("v7_mnt_car")

	# Advance until Mint car arrives in station
	for _i: int in range(180):
		s.step_fixed(1.0 / 30.0)
		if v_mint.state == VehicleSpec.VehicleState.IN_STATION:
			break
	_assert(v_mint.state == VehicleSpec.VehicleState.IN_STATION, "Mint car arrived in station")
	for _i: int in range(25):
		s.step_fixed(1.0 / 30.0)
	_assert(v_mint.collected_sand == 0, "Waiting Mint vehicle extracts 0 grains of wrong colors (no tunneling)")
	var sl0_col: SandCollector = s.slots[v_mint.assigned_slot]["collector"]
	_assert(sl0_col != null and sl0_col.state == SandCollector.CollectorState.WAITING_FOR_COLOR, "Mint collector enters WAITING_FOR_COLOR state")

	# Now dispatch bottom-exposed Lemon, Peach, Sky & Strawberry in sequence (using slots 1..4 while Mint waits in slot 0):
	# This drains the lower layers -> Peach fills to 100% exact capacity, departs, releases its slot,
	# AND once the leaves fall to the bottom, waiting Mint car AUTOMATICALLY wakes up and collects Mint!
	var r_lem: Dictionary = s.tap_vehicle("v1_lem_bus")
	var r_pch: Dictionary = s.tap_vehicle("v2_pch_mini")
	var r_sky: Dictionary = s.tap_vehicle("v10_sky_bus")
	_assert(bool(r_lem["ok"]) and bool(r_pch["ok"]) and bool(r_sky["ok"]), "Lemon, Peach, and Sky vehicles dispatched alongside waiting Mint")
	var v_lem: VehicleSpec = s.find_vehicle("v1_lem_bus")
	var v_str: VehicleSpec = s.find_vehicle("v4_str_mini")
	var v_str2: VehicleSpec = s.find_vehicle("v6_str_bus")
	var str_slot: int = -1
	var str_dispatched: bool = false
	var str2_dispatched: bool = false
	var departed: bool = false
	var slot_released_on_depart: bool = false
	for _i: int in range(1100):
		if not str_dispatched and VehicleBlocker.can_exit(v_str, s.vehicles, 16.0, 0.08):
			var r_str: Dictionary = s.tap_vehicle("v4_str_mini")
			if bool(r_str["ok"]):
				str_dispatched = true
				str_slot = int(r_str["slot"])
		if departed and not str2_dispatched and v_str2 != null and VehicleBlocker.can_exit(v_str2, s.vehicles, 16.0, 0.08):
			var r_str2: Dictionary = s.tap_vehicle("v6_str_bus")
			if bool(r_str2["ok"]):
				str2_dispatched = true
		s.step_fixed(1.0 / 30.0)
		if str_dispatched and not departed and (v_str.state == VehicleSpec.VehicleState.DEPARTING_STATION or v_str.state == VehicleSpec.VehicleState.COMPLETED):
			departed = true
			slot_released_on_depart = (str(s.slots[str_slot]["reserved_by"]) == "")
		if departed and v_mint.collected_sand > 0:
			break
	_assert(v_lem.collected_sand > 0, "Lemon bus selectively collected bottom Lemon sand")
	_assert(departed, "Strawberry minibus filled to exact capacity and departed station")
	_assert(v_str.collected_sand == v_str.get_capacity(), "Strawberry minibus collected exact capacity (%d)" % v_str.get_capacity())
	_assert(slot_released_on_depart, "Departing vehicle immediately released its station slot")
	_assert(v_mint.collected_sand > 0, "Waiting Mint vehicle automatically woke up and collected once upper Mint fell to floor")


func _test_defeat_and_no_premature_defeat() -> void:
	var data: Dictionary = LevelCatalog.build_level(1)
	var s: PuzzleSession = PuzzleSession.new()
	s.setup_level(data)

	var trap: Array = data["defeat_sequence"]
	var tidx: int = 0
	var wait_ticks: int = 0
	while tidx < trap.size() and wait_ticks < 200:
		var r: Dictionary = s.tap_vehicle(str(trap[tidx]))
		if bool(r["ok"]):
			tidx += 1
			if tidx == trap.size():
				break
		s.step_fixed(1.0 / 30.0)
		wait_ticks += 1
	_assert(tidx == trap.size(), "All %d trap vehicles dispatched cleanly" % trap.size())

	# Immediately after tapping 5th vehicle (5th vehicle still driving in transit!): MUST NOT be premature defeat!
	s.step_fixed(1.0 / 30.0)
	_assert(s.state == PuzzleSession.SessionState.PLAYING, "No premature defeat while 5th vehicle is still driving to station")

	# Advance until vehicles settle and deadlock quiet timer completes
	var saw_defeat: bool = false
	for _i: int in range(500):
		s.step_fixed(1.0 / 30.0)
		if s.state == PuzzleSession.SessionState.DEFEAT:
			saw_defeat = true
			break
	_assert(saw_defeat, "Genuine DEFEAT triggers when all 5 slots saturated with inaccessible colors and sand settled")
	_assert(s.sim.total_particles > 0, "Defeat occurred with sand still remaining")


func _test_deterministic_restart() -> void:
	var data: Dictionary = LevelCatalog.build_level(1)
	var s1: PuzzleSession = PuzzleSession.new()
	s1.setup_level(data)
	var init_cells: PackedByteArray = s1.sim.cells.duplicate()
	var init_shades: PackedByteArray = s1.sim.shades.duplicate()

	s1.tap_vehicle("v1_lem_bus")
	for _i: int in range(90):
		s1.step_fixed(1.0 / 30.0)
	var mid_cells_a: PackedByteArray = s1.sim.cells.duplicate()
	_assert(mid_cells_a != init_cells, "Gameplay mutated simulation state")

	# Restart cleanly
	s1.setup_level(data)
	_assert(s1.sim.cells == init_cells and s1.sim.shades == init_shades, "Restart restores exact bit-identical initial simulation state")
	_assert(s1.moves_made == 0 and s1.get_reserved_slot_count() == 0, "Restart zeroes moves and station slots")

	# Replay exact same move + ticks -> deterministic parity!
	s1.tap_vehicle("v1_lem_bus")
	for _i: int in range(90):
		s1.step_fixed(1.0 / 30.0)
	_assert(s1.sim.cells == mid_cells_a, "Deterministic replay after restart matches exact cell-by-cell state")


func _test_save_manager_persistence() -> void:
	var tmp_path: String = "user://test_m2_save_check.json"
	if FileAccess.file_exists(tmp_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_path))

	var sm: SaveManager = SaveManager.new(tmp_path)
	sm.music_volume = 0.45
	sm.sfx_volume = 0.65
	sm.vibration_enabled = false
	sm.mark_level_completed(1, 5)
	sm.mark_level_completed(2, 5)

	var sm2: SaveManager = SaveManager.new(tmp_path)
	var loaded: bool = sm2.load_data()
	_assert(loaded, "SaveManager loads written JSON offline")
	_assert(sm2.highest_unlocked_level == 3, "SaveManager persisted highest_unlocked_level == 3")
	_assert(sm2.is_level_completed(1) and sm2.is_level_completed(2), "SaveManager persisted completed levels [1, 2]")
	_assert(not sm2.is_level_completed(3) and sm2.is_level_unlocked(3), "Level 3 unlocked but not completed")
	_assert(absf(sm2.music_volume - 0.45) < 0.01 and absf(sm2.sfx_volume - 0.65) < 0.01, "Audio volumes persisted accurately")
	_assert(sm2.vibration_enabled == false, "Vibration preference persisted accurately")

	sm2.reset_progress()
	var sm3: SaveManager = SaveManager.new(tmp_path)
	sm3.load_data()
	_assert(sm3.highest_unlocked_level == 1 and sm3.completed_levels.is_empty(), "SaveManager reset_progress clears progression cleanly")

	if FileAccess.file_exists(tmp_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_path))


func _test_all_5_levels_real_solutions_and_defeat_traps() -> void:
	for lvl_num: int in range(1, LevelCatalog.LEVEL_COUNT + 1):
		var data: Dictionary = LevelCatalog.build_level(lvl_num)
		var s: PuzzleSession = PuzzleSession.new()
		s.setup_level(data)

		# Zero overlaps
		var overlap_found: bool = false
		for i: int in range(s.vehicles.size()):
			for j: int in range(i + 1, s.vehicles.size()):
				if VehicleBlocker.obbs_overlap_static(s.vehicles[i], s.vehicles[j], 0.02):
					overlap_found = true
		_assert(not overlap_found, "Level %d has zero static vehicle overlaps" % lvl_num)

		# Exact capacity coverage per color
		var cap_ok: bool = true
		for cid: int in range(1, 7):
			var grains: int = int(s.initial_by_color.get(cid, 0))
			var cap_sum: int = 0
			for v: VehicleSpec in s.vehicles:
				if v.color_id == cid:
					cap_sum += v.get_capacity()
			if grains != cap_sum:
				cap_ok = false
		_assert(cap_ok, "Level %d vehicle capacities match exact artwork grain counts per color" % lvl_num)

		# Execute real solution sequence to exact VICTORY
		var sol: Array = data["solution_sequence"]
		var idx: int = 0
		var ticks: int = 0
		while s.state == PuzzleSession.SessionState.PLAYING and ticks < 10000:
			if idx < sol.size():
				var res: Dictionary = s.tap_vehicle(str(sol[idx]))
				if bool(res["ok"]):
					idx += 1
			s.step_fixed(1.0 / 30.0)
			ticks += 1
		_assert(s.state == PuzzleSession.SessionState.VICTORY and s.sim.total_particles == 0, "Level %d solution wins cleanly with 0 grains remaining" % lvl_num)

		# Execute real defeat trap to genuine DEFEAT
		var ds: PuzzleSession = PuzzleSession.new()
		ds.setup_level(data)
		var trap: Array = data["defeat_sequence"]
		var didx: int = 0
		var dticks: int = 0
		while ds.state == PuzzleSession.SessionState.PLAYING and dticks < 2000:
			if didx < trap.size():
				var dr: Dictionary = ds.tap_vehicle(str(trap[didx]))
				if bool(dr["ok"]):
					didx += 1
			ds.step_fixed(1.0 / 30.0)
			dticks += 1
		_assert(ds.state == PuzzleSession.SessionState.DEFEAT, "Level %d defeat trap triggers genuine deadlock" % lvl_num)


func _test_offline_and_project_assets() -> void:
	_assert(FileAccess.file_exists("res://scenes/gameplay/game_level.tscn"), "Playable game_level.tscn exists")
	_assert(FileAccess.file_exists("res://assets/textures/camila/camila_beach_hero.jpg"), "Camila hero artwork exists")
	_assert(FileAccess.file_exists("res://assets/textures/camila/camila_victory.jpg"), "Camila victory artwork exists")
	_assert(FileAccess.file_exists("res://assets/textures/camila/camila_defeat.jpg"), "Camila defeat artwork exists")

	var f: FileAccess = FileAccess.open("res://export_presets.cfg", FileAccess.READ)
	_assert(f != null, "export_presets.cfg readable")
	if f != null:
		var txt: String = f.get_as_text()
		f.close()
		_assert(txt.contains("permissions/internet=false"), "Android export enforces 100% offline (permissions/internet=false)")
		_assert(txt.contains("com.hikarilucy.cozysand"), "Android export preserves package id com.hikarilucy.cozysand")
