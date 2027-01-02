class_name TestM10Core
extends RefCounted

## Cozy Sand — M10.0, M10.1, M10.2 & Unified Combo Core Verification Suite.
## Covers:
## - M10.0 local experience metrics (pause, abandon, retry, censored 5/5 recovery, single-close,
##   enabled vs disabled bit-exact replay parity, local log persistence & aggregation).
## - M10.1 "Paseo de las Mareas" dynamic station (5-slot atomic reservation, 6th reject, partial load
##   multi-lap return, zero collisions, zero orphaned reservations, pause mid-lap, 30/60/120 FPS parity,
##   x1.75 mandatory-wait fast-forward).
## - M10.2 localized extraction (car/minibus/bus radii, 1x/2x/3x conservation, no tunneling, overlap
##   priority with 3 interleaved collectors, recoverable 5/5, sealed floor defeat proof + diagnosis,
##   last grain at extreme edge).
## - M10.3 unified 3200 ms combo window (first event, ±1 ms boundary, simultaneous events, pause safety).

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

	_test_m10_0_metrics_lifecycle_and_parity()
	_test_m10_1_dynamic_station_invariants_and_laps()
	_test_m10_2_localized_extraction_radii_and_overlap()
	_test_m10_2_recoverable_5_of_5_and_real_defeat_proof()
	_test_m10_2_edge_grain_and_densities_1x_2x_3x()
	_test_m10_1_pause_mid_lap_and_fps_30_60_120_parity()
	_test_m10_1_fast_forward_mandatory_wait()
	_test_m10_3_unified_combo_window()
	_test_m10_3_audio_haptics_and_ux()

	return {
		"passed": _passed,
		"failures": _failures,
	}


static func _make_layered_level(
	strategy: String,
	rows_spec: Array,
	vehicles_spec: Array,
	seed_val: int = 101001
) -> Dictionary:
	var w: int = 48
	var h: int = 48
	var cells: PackedByteArray = PackedByteArray()
	cells.resize(w * h)
	cells.fill(SandSimulation.CELL_EMPTY)
	for y: int in range(h):
		for x: int in range(w):
			if x < 2 or x >= w - 2 or y < 2 or y >= h - 2:
				cells[y * w + x] = SandSimulation.CELL_SOLID
	for band: Dictionary in rows_spec:
		var y0: int = clampi(int(band["y0"]), 2, h - 3)
		var y1: int = clampi(int(band["y1"]), 2, h - 3)
		var x0: int = clampi(int(band.get("x0", 2)), 2, w - 3)
		var x1: int = clampi(int(band.get("x1", w - 3)), 2, w - 3)
		var cid: int = int(band["color"])
		for y: int in range(y0, y1 + 1):
			for x: int in range(x0, x1 + 1):
				cells[y * w + x] = cid
	var rle: String = LevelSchema.encode_grid_rle(cells)
	var vehs: Array[Dictionary] = []
	for vd: Dictionary in vehicles_spec:
		vehs.append(vd.duplicate(true))
	return {
		"level_id": "test_m10_%s" % strategy,
		"display_name": "Test M10",
		"sim_width": w,
		"sim_height": h,
		"artwork_rle": rle,
		"rng_seed": seed_val,
		"collector_flow": 12,
		"station_strategy": strategy,
		"rules_version": PuzzleSession.RULES_M10_TIDE_WALK if strategy == PuzzleSession.STRATEGY_DYNAMIC else PuzzleSession.RULES_M9_FIXED,
		"vehicles": vehs,
	}


func _test_m10_0_metrics_lifecycle_and_parity() -> void:
	var lvl: Dictionary = LevelCatalog.build_level(1)
	var sol: Array = lvl.get("solution_sequence", [])

	# 1. Exact replay parity: metrics enabled vs disabled must produce identical state hash & ticks
	var hashes: Array[int] = []
	var ticks_list: Array[int] = []
	var summary_on: Dictionary = {}
	for enable_m: bool in [true, false]:
		var s: PuzzleSession = PuzzleSession.new()
		s.setup_level(lvl, GameFeelConfig.DENSITY_STANDARD)
		var obs: ProgressionObserver = ProgressionObserver.new()
		obs.stats.metrics.enabled = enable_m
		obs.on_level_loaded(1, 1, null, {
			"mode": "arcade",
			"level_id": str(lvl["level_id"]),
			"variant": "fixed",
			"rules_version": s.rules_version,
			"rng_seed": int(lvl["rng_seed"]),
		})
		var idx: int = 0
		var ticks: int = 0
		while s.state == PuzzleSession.SessionState.PLAYING and ticks < 4000:
			if idx < sol.size() and ticks % 8 == 0:
				var vid: String = str(sol[idx])
				var r: Dictionary = s.tap_vehicle(vid)
				obs.on_tap_result(vid, r, s)
				if bool(r["ok"]):
					idx += 1
			s.step_fixed(1.0 / 30.0)
			var evs: Array[Dictionary] = s.consume_events()
			for ev: Dictionary in evs:
				obs.observe_session_event(ev, s)
			obs.on_step(1.0 / 30.0, 1.0 / 30.0, false, s, s.sim.last_extraction_events.size(), 0.5, 4.0)
			ticks += 1
		hashes.append(s.sim.get_state_hash())
		ticks_list.append(ticks)
		if enable_m:
			summary_on = obs.stats.metrics.close_attempt("victory")
			# Single-close guard: second close must return empty
			var dup_close: Dictionary = obs.stats.metrics.close_attempt("abandoned")
			_check(dup_close.is_empty(), "M10.0 single-close guard must ignore second close_attempt")

	_check(hashes[0] == hashes[1], "M10.0 metrics enabled vs disabled must preserve exact SandSimulation hash")
	_check(ticks_list[0] == ticks_list[1], "M10.0 metrics enabled vs disabled must preserve exact tick count")
	_check(str(summary_on.get("outcome", "")) == "victory", "M10.0 victory summary recorded")
	_check(int(summary_on.get("dispatches_count", 0)) == sol.size(), "M10.0 dispatches_count matches solution length")
	_check(float(summary_on.get("first_valid_tap_sec", -1.0)) >= 0.0, "M10.0 first_valid_tap_sec recorded")
	_check(float(summary_on.get("active_elapsed_sec", 0.0)) > 0.0, "M10.0 active_elapsed_sec positive")
	_check(int((summary_on.get("perf", {}) as Dictionary).get("samples", 0)) > 0, "M10.0 perf samples recorded")

	# 2. Pause exclusion + 5/5 censored recovery on abandon + local log save/load/aggregate
	var tr: SessionMetricsTracker = SessionMetricsTracker.new()
	tr.begin_attempt({"mode": "pilot_m10", "level_id": "p_test", "variant": "B", "density_scale": 1})
	var s2: PuzzleSession = PuzzleSession.new()
	s2.setup_level(lvl, GameFeelConfig.DENSITY_STANDARD)
	# Tap 5 vehicles (fill 5/5) then pause 2 seconds then abandon
	var tapped_5: int = 0
	for v: VehicleSpec in s2.vehicles:
		if tapped_5 >= 5:
			break
		var r2: Dictionary = s2.tap_vehicle(v.id)
		tr.record_tap_result(v.id, r2, s2.get_reserved_slot_count())
		if bool(r2["ok"]):
			tapped_5 += 1
	tr.record_step(0.5, 0.5, false, s2, 0, 0.4, 3.2)
	tr.record_step(2.0, 0.0, true, s2, 0, 0.0, 0.0)  # paused!
	var ab_sum: Dictionary = tr.close_attempt("abandoned")
	_check(absf(float(ab_sum["active_elapsed_sec"]) - 0.5) < 0.01, "M10.0 active clock excludes paused time")
	_check(absf(float(ab_sum["paused_elapsed_sec"]) - 2.0) < 0.01, "M10.0 paused clock tracks pause time separately")
	_check(bool(ab_sum["censored_recovery_open"]), "M10.0 reports censored 5/5 recovery on abandon")
	_check(float(ab_sum["time_at_5_of_5_sec"]) >= 0.49, "M10.0 tracks time_at_5_of_5_sec")

	var tmp_log: String = "user://test_m10_metrics_tmp.json"
	if FileAccess.file_exists(tmp_log):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_log))
	var saved_ok: bool = SessionMetricsTracker.append_summary_to_local_log(summary_on, tmp_log)
	var saved_ok2: bool = SessionMetricsTracker.append_summary_to_local_log(ab_sum, tmp_log)
	var loaded_log: Array = SessionMetricsTracker.load_local_log(tmp_log)
	var agg: Dictionary = SessionMetricsTracker.aggregate_summaries(loaded_log)
	_check(saved_ok and saved_ok2 and loaded_log.size() == 2, "M10.0 local log saves and loads cleanly")
	_check(int(agg.get("wins", 0)) == 1 and int(agg.get("abandons", 0)) == 1 and int(agg.get("censored_recoveries", 0)) == 1, "M10.0 aggregator summarizes wins/abandons/censored")
	if FileAccess.file_exists(tmp_log):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_log))


func _test_m10_1_dynamic_station_invariants_and_laps() -> void:
	# 6 vehicles in lot, all free: 5 red/yellow/blue + 6th rejected when 5/5 full!
	# Bottom band has 220 red grains on right half (x=24..45), 220 sky grains on left half (x=2..23).
	var lvl: Dictionary = _make_layered_level(
		PuzzleSession.STRATEGY_DYNAMIC,
		[
			{"x0": 2, "x1": 23, "y0": 36, "y1": 45, "color": AppConfig.COLOR_SKY},        # 22*10 = 220
			{"x0": 24, "x1": 45, "y0": 36, "y1": 45, "color": AppConfig.COLOR_STRAWBERRY}, # 22*10 = 220
		],
		[
			{"id": "c1", "type": 0, "color": AppConfig.COLOR_STRAWBERRY, "pos": Vector2(-4.0, -1.5), "dir": VehicleSpec.DIR_W, "capacity": 110},
			{"id": "c2", "type": 0, "color": AppConfig.COLOR_STRAWBERRY, "pos": Vector2(-4.0, 0.5), "dir": VehicleSpec.DIR_W, "capacity": 110},
			{"id": "c3", "type": 0, "color": AppConfig.COLOR_SKY, "pos": Vector2(-4.0, 2.5), "dir": VehicleSpec.DIR_W, "capacity": 110},
			{"id": "c4", "type": 0, "color": AppConfig.COLOR_SKY, "pos": Vector2(4.0, -1.5), "dir": VehicleSpec.DIR_E, "capacity": 110},
			{"id": "c5", "type": 1, "color": AppConfig.COLOR_LEMON, "pos": Vector2(4.0, 0.5), "dir": VehicleSpec.DIR_E, "capacity": 80},
			{"id": "c6", "type": 0, "color": AppConfig.COLOR_MINT, "pos": Vector2(4.0, 2.5), "dir": VehicleSpec.DIR_E, "capacity": 80},
		]
	)
	var sess: PuzzleSession = PuzzleSession.new()
	sess.setup_level(lvl, GameFeelConfig.DENSITY_STANDARD)
	_check(sess.is_dynamic_station(), "M10.1 dynamic strategy active")
	_check(sess.rules_version == PuzzleSession.RULES_M10_TIDE_WALK, "M10.1 rules_version == m10_tide_walk")

	# Tap 5 vehicles -> all 5 reserve atomically; 6th MUST be rejected with station_full!
	var r1: Dictionary = sess.tap_vehicle("c1")
	var r2: Dictionary = sess.tap_vehicle("c2")
	var r3: Dictionary = sess.tap_vehicle("c3")
	var r4: Dictionary = sess.tap_vehicle("c4")
	var r5: Dictionary = sess.tap_vehicle("c5")
	var r6: Dictionary = sess.tap_vehicle("c6")
	_check(bool(r1["ok"]) and bool(r2["ok"]) and bool(r3["ok"]) and bool(r4["ok"]) and bool(r5["ok"]), "M10.1 first 5 taps accepted")
	_check(not bool(r6["ok"]) and str(r6["reason"]) == "station_full", "M10.1 6th tap rejected with station_full")
	_check(sess.get_reserved_slot_count() == 5, "M10.1 reserved slot count == 5")

	var auditor: TrafficAuditor = TrafficAuditor.new()
	var saw_lap: bool = false
	var saw_return_partial_or_empty: bool = false
	var saw_slot_release: bool = false
	var max_orphans: int = 0

	for tick: int in range(1800):
		sess.step_fixed(1.0 / 60.0)
		auditor.audit_tick(sess, tick)
		max_orphans = maxi(max_orphans, sess.get_orphaned_reservation_count())
		for ev: Dictionary in sess.consume_events():
			if str(ev.get("type", "")) == "vehicle_lap_completed":
				saw_lap = true
			elif str(ev.get("type", "")) == "slot_released":
				saw_slot_release = true
		var v5: VehicleSpec = sess.find_vehicle("c5")
		if v5 != null and v5.is_looping_station() and not v5.loop_on_collect_pass:
			saw_return_partial_or_empty = true
		# Conservation invariant on EVERY tick!
		var sum_rem: int = sess.sim.total_particles
		var sum_col: int = sess.sim.total_collected_particles
		if sum_rem + sum_col != sess.initial_total_particles:
			_check(false, "M10.2 grain conservation violated at tick %d" % tick)
			break
		if sess.state != PuzzleSession.SessionState.PLAYING:
			break

	_check(auditor.collisions.is_empty(), "M10.1 zero SAT collisions across 5 concurrent Tide-Walk vehicles (got %d)" % auditor.collisions.size())
	_check(max_orphans == 0, "M10.1 zero orphaned reservations (got %d)" % max_orphans)
	_check(not sess.has_technical_traffic_stall(), "M10.1 zero technical traffic stalls")
	_check(saw_lap, "M10.1 incomplete vehicle (c5) completes full Tide-Walk lap and keeps its slot")
	_check(saw_return_partial_or_empty, "M10.1 vehicle traverses return lane with 0 cargo keeping slot")
	_check(saw_slot_release, "M10.1 full vehicles depart automatically and release slots cleanly")
	_check(sess.state == PuzzleSession.SessionState.VICTORY, "M10.1 all 440 grains collected -> VICTORY (state=%d, rem=%d)" % [int(sess.state), sess.sim.total_particles])


func _test_m10_2_localized_extraction_radii_and_overlap() -> void:
	# 1. Verify radii ordering: SMALL_CAR < MINIBUS < LONG_BUS
	var r_car: float = GameFeelConfig.get_local_extraction_radius_ratio(VehicleSpec.VehicleType.SMALL_CAR)
	var r_mini: float = GameFeelConfig.get_local_extraction_radius_ratio(VehicleSpec.VehicleType.MINIBUS)
	var r_bus: float = GameFeelConfig.get_local_extraction_radius_ratio(VehicleSpec.VehicleType.LONG_BUS)
	_check(r_car >= 0.06 and r_car <= 0.09, "M10.2 car radius in 6-9%% (got %.3f)" % r_car)
	_check(r_mini >= 0.09 and r_mini <= 0.13, "M10.2 minibus radius in 9-13%% (got %.3f)" % r_mini)
	_check(r_bus >= 0.13 and r_bus <= 0.17, "M10.2 bus radius in 13-17%% (got %.3f)" % r_bus)
	_check(r_car < r_mini and r_mini < r_bus, "M10.2 radii strictly increasing by vehicle size")

	# 2. Overlap priority with 3 interleaved collectors (two same color + one other color):
	#    No grain duplicated, lower remaining capacity prioritized, tie-break by tap_order & id!
	var sim: SandSimulation = SandSimulation.new(48, 48, 999)
	sim.build_solid_border(2)
	for x: int in range(10, 30):
		sim.set_particle(x, 45, AppConfig.COLOR_STRAWBERRY)
	for x: int in range(20, 36):
		sim.set_particle(x, 44, AppConfig.COLOR_SKY)
	var init_str: int = sim.count_color_exact(AppConfig.COLOR_STRAWBERRY)
	var init_sky: int = sim.count_color_exact(AppConfig.COLOR_SKY)

	var col_a: SandCollector = SandCollector.new("v_a", AppConfig.COLOR_STRAWBERRY, 100, 8, 10, 29, 45, 20)
	col_a.collected_count = 95  # remaining = 5 (MUST go first!)
	col_a.tap_order = 2
	col_a.active = true
	var col_b: SandCollector = SandCollector.new("v_b", AppConfig.COLOR_STRAWBERRY, 100, 8, 10, 29, 45, 20)
	col_b.collected_count = 50  # remaining = 50
	col_b.tap_order = 1
	col_b.active = true
	var col_c: SandCollector = SandCollector.new("v_c", AppConfig.COLOR_SKY, 100, 8, 10, 35, 45, 24)
	col_c.tap_order = 3
	col_c.active = true
	sim.set_collectors([col_b, col_c, col_a])
	sim.step()
	_check(col_a.is_full() and col_a.collected_count == 100, "M10.2 fuller same-color collector prioritized to finish (got %d)" % col_a.collected_count)
	_check(col_b.collected_count <= 58 and col_b.collected_count > 50, "M10.2 second same-color collector receives remaining grains without duplication")
	_check(col_c.collected_count == 0, "M10.2 sky collector NEVER tunnels through strawberry bottom layer")
	_check(sim.count_color_exact(AppConfig.COLOR_STRAWBERRY) + sim.get_extracted_color_count(AppConfig.COLOR_STRAWBERRY) == init_str, "M10.2 exact strawberry mass conservation")
	_check(sim.count_color_exact(AppConfig.COLOR_SKY) + sim.get_extracted_color_count(AppConfig.COLOR_SKY) == init_sky, "M10.2 exact sky mass conservation")


func _test_m10_2_recoverable_5_of_5_and_real_defeat_proof() -> void:
	# Case A: Recoverable 5/5!
	# Bottom row has SKY on far right (x=36..45); 4 wrong colors + 1 SKY vehicle all enter 5/5.
	# Even while SKY is on the return lane or far left, session MUST NOT declare defeat and MUST recover!
	var lvl_rec: Dictionary = _make_layered_level(
		PuzzleSession.STRATEGY_DYNAMIC,
		[
			{"x0": 2, "x1": 35, "y0": 42, "y1": 45, "color": AppConfig.COLOR_LAVENDER},
			{"x0": 36, "x1": 45, "y0": 42, "y1": 45, "color": AppConfig.COLOR_SKY}, # 40 grains
		],
		[
			{"id": "w1", "type": 0, "color": AppConfig.COLOR_STRAWBERRY, "pos": Vector2(-4.0, -1.5), "dir": VehicleSpec.DIR_W, "capacity": 50},
			{"id": "w2", "type": 0, "color": AppConfig.COLOR_LEMON, "pos": Vector2(-4.0, 0.5), "dir": VehicleSpec.DIR_W, "capacity": 50},
			{"id": "w3", "type": 0, "color": AppConfig.COLOR_MINT, "pos": Vector2(-4.0, 2.5), "dir": VehicleSpec.DIR_W, "capacity": 50},
			{"id": "w4", "type": 0, "color": AppConfig.COLOR_PEACH, "pos": Vector2(4.0, -1.5), "dir": VehicleSpec.DIR_E, "capacity": 50},
			{"id": "hero_sky", "type": 0, "color": AppConfig.COLOR_SKY, "pos": Vector2(4.0, 0.5), "dir": VehicleSpec.DIR_E, "capacity": 40},
		]
	)
	var s_rec: PuzzleSession = PuzzleSession.new()
	s_rec.setup_level(lvl_rec, GameFeelConfig.DENSITY_STANDARD)
	for vid: String in ["w1", "w2", "w3", "w4", "hero_sky"]:
		s_rec.tap_vehicle(vid)
	var recovered_below_5: bool = false
	for _t: int in range(1200):
		s_rec.step_fixed(1.0 / 60.0)
		if s_rec.find_vehicle("hero_sky").exited and s_rec.get_reserved_slot_count() <= 4:
			recovered_below_5 = true
			break
		if s_rec.state == PuzzleSession.SessionState.DEFEAT:
			break
	_check(s_rec.state != PuzzleSession.SessionState.DEFEAT, "M10.2 recoverable 5/5 NEVER triggers premature defeat")
	_check(recovered_below_5, "M10.2 recoverable 5/5 completes sky vehicle and frees a slot")

	# Case B: Sealed bottom floor (5 non-matching colors, bottom packed with LAVENDER) -> genuine DEFEAT with diagnosis!
	var lvl_dead: Dictionary = _make_layered_level(
		PuzzleSession.STRATEGY_DYNAMIC,
		[
			{"x0": 2, "x1": 45, "y0": 40, "y1": 45, "color": AppConfig.COLOR_LAVENDER},
		],
		[
			{"id": "d1", "type": 0, "color": AppConfig.COLOR_STRAWBERRY, "pos": Vector2(-4.0, -1.5), "dir": VehicleSpec.DIR_W, "capacity": 50},
			{"id": "d2", "type": 0, "color": AppConfig.COLOR_LEMON, "pos": Vector2(-4.0, 0.5), "dir": VehicleSpec.DIR_W, "capacity": 50},
			{"id": "d3", "type": 0, "color": AppConfig.COLOR_MINT, "pos": Vector2(-4.0, 2.5), "dir": VehicleSpec.DIR_W, "capacity": 50},
			{"id": "d4", "type": 0, "color": AppConfig.COLOR_PEACH, "pos": Vector2(4.0, -1.5), "dir": VehicleSpec.DIR_E, "capacity": 50},
			{"id": "d5", "type": 0, "color": AppConfig.COLOR_SKY, "pos": Vector2(4.0, 0.5), "dir": VehicleSpec.DIR_E, "capacity": 50},
		]
	)
	var s_dead: PuzzleSession = PuzzleSession.new()
	s_dead.setup_level(lvl_dead, GameFeelConfig.DENSITY_STANDARD)
	for vid: String in ["d1", "d2", "d3", "d4", "d5"]:
		s_dead.tap_vehicle(vid)
	for _t2: int in range(1200):
		s_dead.step_fixed(1.0 / 60.0)
		if s_dead.state != PuzzleSession.SessionState.PLAYING:
			break
	_check(s_dead.state == PuzzleSession.SessionState.DEFEAT, "M10.2 sealed bottom floor declares genuine DEFEAT")
	_check(bool(s_dead.defeat_diagnosis.get("sealed_floor", false)), "M10.2 defeat_diagnosis confirms sealed_floor")
	_check((s_dead.defeat_diagnosis.get("accessible_colors", []) as Array).has(AppConfig.COLOR_LAVENDER), "M10.2 defeat_diagnosis identifies accessible bottom color")


func _test_m10_2_edge_grain_and_densities_1x_2x_3x() -> void:
	# Single grain at far-left edge (x=2) and far-right edge (x=45), plus small pile in middle across 1x, 2x, 3x!
	var lvl_edge: Dictionary = _make_layered_level(
		PuzzleSession.STRATEGY_DYNAMIC,
		[
			{"x0": 2, "x1": 2, "y0": 45, "y1": 45, "color": AppConfig.COLOR_STRAWBERRY},
			{"x0": 45, "x1": 45, "y0": 45, "y1": 45, "color": AppConfig.COLOR_STRAWBERRY},
			{"x0": 20, "x1": 27, "y0": 42, "y1": 45, "color": AppConfig.COLOR_STRAWBERRY}, # 32 grains + 2 edge = 34
		],
		[
			{"id": "edge_car", "type": 0, "color": AppConfig.COLOR_STRAWBERRY, "pos": Vector2(-4.0, 0.0), "dir": VehicleSpec.DIR_W, "capacity": 34},
		]
	)
	for prof: String in [GameFeelConfig.DENSITY_STANDARD, GameFeelConfig.DENSITY_HIGH, GameFeelConfig.DENSITY_ULTRA]:
		var s: PuzzleSession = PuzzleSession.new()
		s.setup_level(lvl_edge, prof)
		s.tap_vehicle("edge_car")
		for _t: int in range(2000):
			s.step_fixed(1.0 / 60.0)
			if s.state != PuzzleSession.SessionState.PLAYING:
				break
		_check(s.state == PuzzleSession.SessionState.VICTORY and s.sim.total_particles == 0, "M10.2 extreme edge grains collected at density=%s (rem=%d)" % [prof, s.sim.total_particles])
		_check(s.sim.total_collected_particles == s.initial_total_particles, "M10.2 exact conservation at density=%s" % prof)


func _test_m10_1_pause_mid_lap_and_fps_30_60_120_parity() -> void:
	var lvl: Dictionary = _make_layered_level(
		PuzzleSession.STRATEGY_DYNAMIC,
		[
			{"x0": 10, "x1": 35, "y0": 40, "y1": 45, "color": AppConfig.COLOR_MINT}, # 26*6 = 156
		],
		[
			{"id": "m1", "type": 1, "color": AppConfig.COLOR_MINT, "pos": Vector2(-4.0, 0.0), "dir": VehicleSpec.DIR_W, "capacity": 156},
		]
	)

	# 1. Pause mid-lap preserves exact position, loop_s, and sand hash!
	var sp: PuzzleSession = PuzzleSession.new()
	sp.setup_level(lvl, GameFeelConfig.DENSITY_STANDARD)
	sp.tap_vehicle("m1")
	for _i: int in range(120):
		sp.step_fixed(1.0 / 60.0)
	var v_before: VehicleSpec = sp.find_vehicle("m1")
	var s_before: float = v_before.loop_s
	var h_before: int = sp.sim.get_state_hash()
	sp.paused = true
	for _p: int in range(60):
		sp.update(1.0 / 60.0)
		sp.step_fixed(1.0 / 60.0)
	_check(absf(v_before.loop_s - s_before) < 0.0001 and sp.sim.get_state_hash() == h_before, "M10.1 pause mid-lap freezes simulation identically")
	sp.paused = false
	for _j: int in range(1200):
		sp.step_fixed(1.0 / 60.0)
		if sp.state != PuzzleSession.SessionState.PLAYING:
			break
	_check(sp.state == PuzzleSession.SessionState.VICTORY, "M10.1 resumes cleanly after mid-lap pause to VICTORY")

	# 2. 30 / 60 / 120 FPS update() determinism over 2.0 seconds of real time!
	var hashes_fps: Array[int] = []
	var loop_s_fps: Array[float] = []
	for fps: int in [30, 60, 120]:
		var sf: PuzzleSession = PuzzleSession.new()
		sf.setup_level(lvl, GameFeelConfig.DENSITY_STANDARD)
		sf.tap_vehicle("m1")
		var dt_f: float = 1.0 / float(fps)
		var total_frames: int = fps * 2  # exactly 2.0 seconds -> exactly 120 fixed 60 Hz ticks!
		for _f: int in range(total_frames):
			sf.update(dt_f)
		hashes_fps.append(sf.sim.get_state_hash())
		loop_s_fps.append(sf.find_vehicle("m1").loop_s)
	_check(hashes_fps[0] == hashes_fps[1] and hashes_fps[1] == hashes_fps[2], "M10.1 30/60/120 FPS produce identical SandSimulation hash (%d/%d/%d)" % [hashes_fps[0], hashes_fps[1], hashes_fps[2]])
	_check(absf(loop_s_fps[0] - loop_s_fps[1]) < 0.001 and absf(loop_s_fps[1] - loop_s_fps[2]) < 0.001, "M10.1 30/60/120 FPS produce identical loop_s")


func _test_m10_1_fast_forward_mandatory_wait() -> void:
	var lvl: Dictionary = _make_layered_level(
		PuzzleSession.STRATEGY_DYNAMIC,
		[
			{"x0": 2, "x1": 45, "y0": 42, "y1": 45, "color": AppConfig.COLOR_SKY},
		],
		[
			{"id": "f1", "type": 0, "color": AppConfig.COLOR_STRAWBERRY, "pos": Vector2(-4.0, -1.5), "dir": VehicleSpec.DIR_W, "capacity": 50},
			{"id": "f2", "type": 0, "color": AppConfig.COLOR_LEMON, "pos": Vector2(-4.0, 0.5), "dir": VehicleSpec.DIR_W, "capacity": 50},
			{"id": "f3", "type": 0, "color": AppConfig.COLOR_MINT, "pos": Vector2(-4.0, 2.5), "dir": VehicleSpec.DIR_W, "capacity": 50},
			{"id": "f4", "type": 0, "color": AppConfig.COLOR_PEACH, "pos": Vector2(4.0, -1.5), "dir": VehicleSpec.DIR_E, "capacity": 50},
			{"id": "f5", "type": 0, "color": AppConfig.COLOR_SKY, "pos": Vector2(4.0, 0.5), "dir": VehicleSpec.DIR_E, "capacity": 176},
		]
	)
	var s_norm: PuzzleSession = PuzzleSession.new()
	s_norm.setup_level(lvl, GameFeelConfig.DENSITY_STANDARD)
	s_norm.auto_fast_forward = false
	var s_ff: PuzzleSession = PuzzleSession.new()
	s_ff.setup_level(lvl, GameFeelConfig.DENSITY_STANDARD)
	s_ff.auto_fast_forward = true
	for vid: String in ["f1", "f2", "f3", "f4", "f5"]:
		s_norm.tap_vehicle(vid)
		s_ff.tap_vehicle(vid)
	var saw_ff: bool = false
	var saw_normal_return: bool = false
	for _f: int in range(180):
		s_norm.update(1.0 / 60.0)
		s_ff.update(1.0 / 60.0)
		if s_ff.is_fast_forwarding:
			saw_ff = true
		elif saw_ff and s_ff.get_reserved_slot_count() < 5:
			saw_normal_return = true
	_check(saw_ff, "M10.1 x1.75 fast-forward activates during mandatory 5/5 wait")
	_check(s_ff.sim.tick_count > s_norm.sim.tick_count, "M10.1 fast-forward advances more fixed simulation steps (%d > %d)" % [s_ff.sim.tick_count, s_norm.sim.tick_count])
	_check(saw_normal_return or s_ff.state == PuzzleSession.SessionState.VICTORY, "M10.1 fast-forward returns to normal speed or finishes cleanly when slot opens")


func _test_m10_3_unified_combo_window() -> void:
	_check(GameFeelConfig.COMBO_WINDOW_MS == 3200, "M10.3 unified combo window is 3200 ms")
	var c1: Dictionary = GameFeelConfig.evaluate_combo_step(1000, -1, 0)
	_check(int(c1["chain_count"]) == 1 and not bool(c1["is_combo"]) and int(c1["tier"]) == 1, "M10.3 first event starts chain=1")
	# Simultaneous event (delta = 0 ms)
	var c2: Dictionary = GameFeelConfig.evaluate_combo_step(1000, int(c1["last_full_ms"]), int(c1["chain_count"]))
	_check(int(c2["chain_count"]) == 2 and bool(c2["is_combo"]) and int(c2["tier"]) == 2, "M10.3 simultaneous event chains cleanly")
	# Exact inclusive threshold (delta = 3200 ms)
	var c3: Dictionary = GameFeelConfig.evaluate_combo_step(4200, int(c2["last_full_ms"]), int(c2["chain_count"]))
	_check(int(c3["chain_count"]) == 3 and bool(c3["is_combo"]) and int(c3["tier"]) == 3, "M10.3 exact 3200 ms threshold chains")
	# Threshold + 1 ms (delta = 3201 ms) -> resets to chain 1!
	var c4: Dictionary = GameFeelConfig.evaluate_combo_step(7401, int(c3["last_full_ms"]), int(c3["chain_count"]))
	_check(int(c4["chain_count"]) == 1 and not bool(c4["is_combo"]) and int(c4["tier"]) == 1, "M10.3 3201 ms resets chain")

	# StatsRecorder uses identical 3200 ms window + pauses do not break active-clock combos
	var sr: StatsRecorder = StatsRecorder.new()
	sr.begin_match(1, 1, {"mode": "arcade", "level_id": "combo_t"})
	var r_a: Dictionary = sr.record_vehicle_filled(VehicleSpec.VehicleType.SMALL_CAR, 100, 1000)
	var r_b: Dictionary = sr.record_vehicle_filled(VehicleSpec.VehicleType.SMALL_CAR, 100, 4200)
	var r_c: Dictionary = sr.record_vehicle_filled(VehicleSpec.VehicleType.SMALL_CAR, 100, 7401)
	_check(int(r_a["chain_count"]) == 1 and int(r_b["chain_count"]) == 2 and int(r_c["chain_count"]) == 1, "M10.3 StatsRecorder matches unified 3200 ms combo window")
	_check(sr.match_simultaneous_combos == 1 and sr.match_best_combo_chain == 2, "M10.3 StatsRecorder records exact combo count & best chain")


func _test_m10_3_audio_haptics_and_ux() -> void:
	# 1. M10 dash profile is strictly more energetic than M9 control profile
	var p_m9: Dictionary = GameFeelConfig.get_dash_profile_params(GameFeelConfig.DASH_PROFILE_M9)
	var p_m10: Dictionary = GameFeelConfig.get_dash_profile_params(GameFeelConfig.DASH_PROFILE_M10)
	_check(float(p_m10["max_speed"]) > float(p_m9["max_speed"]), "M10.3 M10 dash max_speed > M9")
	_check(float(p_m10["target_min_sec"]) < float(p_m9["target_min_sec"]), "M10.3 M10 dash target_min_sec < M9")
	_check(float(p_m10["accel_rate"]) > float(p_m9["accel_rate"]), "M10.3 M10 dash accel_rate > M9")

	# 2. SoundFX M10.3 methods respect mute & vibration preferences cleanly
	var host: Node = Node.new()
	var sfx: SoundFX = SoundFX.new()
	sfx.attach_to(host)
	sfx.sfx_volume = 0.0
	sfx.vibration_enabled = false
	sfx.play_vehicle_launch(VehicleSpec.VehicleType.SMALL_CAR)
	sfx.play_vehicle_launch(VehicleSpec.VehicleType.MINIBUS)
	sfx.play_vehicle_launch(VehicleSpec.VehicleType.LONG_BUS)
	sfx.play_combo_chime(5)
	sfx.vibrate_select()
	sfx.vibrate_blocked()
	sfx.vibrate_vehicle_full(5)
	sfx.set_ambient_duck(0.4)
	_check(sfx.sand_play_count == 0, "M10.3 SoundFX respects muted sfx_volume=0")
	host.free()

	# 3. GameLevel defeat diagnosis formatting & 5-tier combo clamp
	var gl: GameLevel = GameLevel.new()
	var msg_sealed: String = gl._format_defeat_diagnosis({
		"reason": "deadlock_sealed_floor",
		"sealed_floor": true,
		"station_colors": [AppConfig.COLOR_STRAWBERRY, AppConfig.COLOR_SKY],
		"accessible_colors": [AppConfig.COLOR_LAVENDER],
	})
	_check(msg_sealed.find("sellada") >= 0 and msg_sealed.find(AppConfig.get_color_name(AppConfig.COLOR_LAVENDER)) >= 0, "M10.3 defeat explanation names accessible sealing color")
	var msg_cycle: String = gl._format_defeat_diagnosis({
		"reason": "deadlock_full_cycle_inaccessible",
		"sealed_floor": false,
		"station_colors": [AppConfig.COLOR_MINT],
		"accessible_colors": [],
	})
	_check(msg_cycle.find("Paseo") >= 0, "M10.3 defeat explanation describes full stagnant Tide-Walk cycle")
	gl.free()

	# 4. Five-tier combo progression caps cleanly at tier 5
	var c_prev_ms: int = 100
	var c_chain: int = 0
	var tiers: Array[int] = []
	for step_i: int in range(6):
		var cr: Dictionary = GameFeelConfig.evaluate_combo_step(c_prev_ms + 500, c_prev_ms if step_i > 0 else -1, c_chain)
		c_prev_ms = int(cr["last_full_ms"])
		c_chain = int(cr["chain_count"])
		tiers.append(int(cr["tier"]))
	_check(tiers == [1, 2, 3, 4, 5, 5], "M10.3 5-tier combo ladder progresses 1..5 and caps at 5 (got %s)" % str(tiers))

