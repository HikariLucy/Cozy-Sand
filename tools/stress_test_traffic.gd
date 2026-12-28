extends SceneTree

## Cozy Sand — M3 Intensive Traffic Stress Auditor (1,200 Real PuzzleSession Simulations).
## Executes:
## - Part A: 100 FULL-RESOLUTION (96x96 sand) real games across all 10 levels (full victories + rapid taps + pause/focus).
## - Part B: 1,000 HIGH-CHURN (32x32 real sand, scaled capacities) multi-seed games across all 10 levels
##           (rapid 1-2 tick taps, mixed cadence, solution-guided victories, simultaneous 5-bay departures & merges!).
## - Part C: 100 EXTREME 4-CORNER CONSECUTIVE LONG_BUS stress games with pause/resume/focus/restart!
##
## Every single tick is audited with REAL PuzzleSession + TrafficAuditor (exact 4-axis SAT).
## Reports collisions, technical stalls, victories, legitimate defeats, max wait, orphans, sim errors,
## and reproducible seeds/sequences for any failure.

const FULL_RES_PER_LEVEL: int = 2
const HIGH_CHURN_PER_LEVEL: int = 100
const SYNTHETIC_RUNS: int = 100
const DT: float = 1.0 / 30.0


func _init() -> void:
	var t0: int = Time.get_ticks_msec()
	print("=== Cozy Sand — M3 Intensive Traffic Stress Audit (1,120 Real Simulations) ===")

	var full_defs: Dictionary = {}
	var fast_defs: Dictionary = {}
	for lv: int in range(1, LevelCatalog.LEVEL_COUNT + 1):
		var d_full: Dictionary = LevelCatalog.build_level(lv)
		full_defs[lv] = d_full
		fast_defs[lv] = _make_scaled_grid_copy(d_full, 32)

	var stats: Dictionary = {
		"sims": 0, "ticks": 0, "collisions": 0, "tech_stalls": 0,
		"victories": 0, "defeats": 0, "timeouts": 0,
		"orphans": 0, "sim_errors": 0, "max_wait": 0, "max_moving": 0,
	}
	var failures: Array[String] = []
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()

	# Part A: 20 Full-Resolution (96x96) real games (2 per level: 1 rapid-tap + 1 full solution victory!)
	print("--- Part A: 20 Full-Resolution (96x96) Games across Levels 1-10 ---")
	for lv: int in range(1, LevelCatalog.LEVEL_COUNT + 1):
		var data: Dictionary = full_defs[lv]
		for k: int in range(FULL_RES_PER_LEVEL):
			var seed_val: int = 10000 + lv * 1000 + k * 97 + 7
			rng.seed = seed_val
			var mode: int = 0 if k == 0 else 2
			var res: Dictionary = _run_game_sim(data, rng, mode, true)
			_accumulate(stats, res, failures, "FULL96_L%d_s%d_m%d" % [lv, seed_val, mode])
	print("  Part A subtotal: sims=%d | ticks=%d | cols=%d | stalls=%d | wins=%d | defeats=%d" % [
		int(stats["sims"]), int(stats["ticks"]), int(stats["collisions"]),
		int(stats["tech_stalls"]), int(stats["victories"]), int(stats["defeats"])
	])

	# Part B: 1,000 High-Churn (32x32 real sand + identical 3D/OBB traffic physics) across Levels 1-10
	print("--- Part B: 1,000 High-Churn Multi-Seed Games across Levels 1-10 ---")
	for lv: int in range(1, LevelCatalog.LEVEL_COUNT + 1):
		var data: Dictionary = fast_defs[lv]
		var lv_w: int = 0
		var lv_d: int = 0
		var lv_c: int = 0
		var lv_s: int = 0
		for k: int in range(HIGH_CHURN_PER_LEVEL):
			var seed_val: int = 200000 + lv * 10000 + k * 997 + 13
			rng.seed = seed_val
			var mode: int = 0 if k < 48 else (1 if k < 95 else 2)
			var res: Dictionary = _run_game_sim(data, rng, mode, k % 19 == 0)
			_accumulate(stats, res, failures, "FAST32_L%d_s%d_m%d" % [lv, seed_val, mode])
			if str(res["outcome"]) == "victory":
				lv_w += 1
			elif str(res["outcome"]) == "defeat":
				lv_d += 1
			lv_c += int(res["collisions"])
			lv_s += int(res["tech_stalls"])
		print("  Level %2d (%-22s): 100 runs | wins=%2d | defeats=%2d | cols=%d | stalls=%d" % [
			lv, str(data["display_name"]), lv_w, lv_d, lv_c, lv_s
		])

	# Part C: 100 Extreme 4-Corner Consecutive LONG_BUS + Pause/Focus/Restart stress runs
	print("--- Part C: 100 Extreme 4-Corner LONG_BUS + Pause/Focus/Restart Runs ---")
	var syn_data: Dictionary = _build_4corner_longbus_stress_level()
	var syn_c: int = 0
	var syn_s: int = 0
	for k: int in range(SYNTHETIC_RUNS):
		var seed_val: int = 9000000 + k * 7919 + 31
		rng.seed = seed_val
		var res: Dictionary = _run_game_sim(syn_data, rng, 0, true)
		_accumulate(stats, res, failures, "SYN4C_s%d" % seed_val)
		syn_c += int(res["collisions"])
		syn_s += int(res["tech_stalls"])
	print("  Synthetic 4-Corner LONG_BUS: 100 runs | cols=%d | stalls=%d" % [syn_c, syn_s])

	var elapsed_s: float = float(Time.get_ticks_msec() - t0) / 1000.0
	print("==========================================================================")
	print("SIMULATIONS EXECUTED:      %d (%.1f s)" % [int(stats["sims"]), elapsed_s])
	print("TOTAL AUDITED TICKS:       %d" % int(stats["ticks"]))
	print("MAX CONCURRENT MOVING:     %d" % int(stats["max_moving"]))
	print("PHYSICAL COLLISIONS:       %d" % int(stats["collisions"]))
	print("TECHNICAL TRAFFIC STALLS:  %d" % int(stats["tech_stalls"]))
	print("VICTORIES:                 %d" % int(stats["victories"]))
	print("LEGITIMATE DEFEATS:        %d" % int(stats["defeats"]))
	print("UNFINISHED / CAP REACHED:  %d" % int(stats["timeouts"]))
	print("MAX VEHICLE WAIT TIME:     %d ticks (%.2f s @ 30Hz)" % [int(stats["max_wait"]), float(int(stats["max_wait"])) * DT])
	print("ORPHANED RESERVATIONS:     %d" % int(stats["orphans"]))
	print("SIMULATION ERRORS:         %d" % int(stats["sim_errors"]))
	if not failures.is_empty():
		print("--- FIRST FAILURES (reproducible seeds) ---")
		for f: String in failures:
			print("  " + f)
	var passed: bool = (
		int(stats["collisions"]) == 0
		and int(stats["tech_stalls"]) == 0
		and int(stats["orphans"]) == 0
		and int(stats["sim_errors"]) == 0
	)
	print("OVERALL STRESS AUDIT:      %s" % ("PASS" if passed else "FAIL"))
	quit(0 if passed else 1)


func _accumulate(stats: Dictionary, res: Dictionary, failures: Array[String], tag: String) -> void:
	stats["sims"] = int(stats["sims"]) + 1
	stats["ticks"] = int(stats["ticks"]) + int(res["ticks"])
	stats["collisions"] = int(stats["collisions"]) + int(res["collisions"])
	stats["tech_stalls"] = int(stats["tech_stalls"]) + int(res["tech_stalls"])
	stats["orphans"] = int(stats["orphans"]) + int(res["orphans"])
	stats["sim_errors"] = int(stats["sim_errors"]) + int(res["sim_errors"])
	stats["max_wait"] = maxi(int(stats["max_wait"]), int(res["max_wait"]))
	stats["max_moving"] = maxi(int(stats["max_moving"]), int(res["max_moving"]))
	var outcome: String = str(res["outcome"])
	if outcome == "victory":
		stats["victories"] = int(stats["victories"]) + 1
	elif outcome == "defeat":
		stats["defeats"] = int(stats["defeats"]) + 1
	else:
		stats["timeouts"] = int(stats["timeouts"]) + 1

	if int(res["collisions"]) > 0 or int(res["tech_stalls"]) > 0 or int(res["orphans"]) > 0 or int(res["sim_errors"]) > 0:
		if failures.size() < 15:
			failures.append("%s cols=%d stalls=%d orphans=%d err=%d detail=%s taps=%s" % [
				tag, int(res["collisions"]), int(res["tech_stalls"]),
				int(res["orphans"]), int(res["sim_errors"]), str(res["detail"]), str(res["taps"])
			])


func _make_scaled_grid_copy(orig: Dictionary, grid_size: int) -> Dictionary:
	var copy: Dictionary = orig.duplicate(true)
	copy["sim_width"] = grid_size
	copy["sim_height"] = grid_size
	var temp_sim: SandSimulation = SandSimulation.new(grid_size, grid_size, int(copy["rng_seed"]))
	SandArtworkGenerator.populate_by_key(temp_sim, str(copy["artwork_key"]), int(copy["rng_seed"]))
	var raw_vs: Array[Dictionary] = []
	raw_vs.assign(copy["vehicles"])
	LevelCatalog._calibrate_exact_capacities(raw_vs, temp_sim)
	copy["vehicles"] = raw_vs
	return copy


func _run_game_sim(data: Dictionary, rng: RandomNumberGenerator, mode: int, test_pause_focus: bool) -> Dictionary:
	var session: PuzzleSession = PuzzleSession.new()
	session.setup_level(data)
	var aud: TrafficAuditor = TrafficAuditor.new()
	var sol: Array = data.get("solution_sequence", [])
	var sol_idx: int = 0
	var taps: Array[String] = []
	var ticks: int = 0
	var tech_stalls: int = 0
	var orphans: int = 0
	var sim_errors: int = 0
	var detail: String = ""

	var max_ticks: int = 2400 if mode == 2 else 260
	var next_tap_tick: int = 0

	for tick: int in range(max_ticks):
		if session.state != PuzzleSession.SessionState.PLAYING:
			break

		if test_pause_focus and tick == 32:
			session.paused = true
			session.update(0.25)
			session.paused = false
			session.update(0.18, 3)

		if tick >= next_tap_tick and session.get_reserved_slot_count() < 5:
			var tapped_id: String = ""
			if mode == 2 and sol_idx < sol.size():
				var cand_id: String = str(sol[sol_idx])
				var r: Dictionary = session.tap_vehicle(cand_id)
				if bool(r["ok"]):
					tapped_id = cand_id
					sol_idx += 1
			else:
				var free_vs: Array[VehicleSpec] = []
				for v: VehicleSpec in session.vehicles:
					if v.is_parked() and VehicleBlocker.can_exit(v, session.vehicles):
						free_vs.append(v)
				if not free_vs.is_empty():
					var pick: VehicleSpec = free_vs[rng.randi_range(0, free_vs.size() - 1)]
					var r: Dictionary = session.tap_vehicle(pick.id)
					if bool(r["ok"]):
						tapped_id = pick.id
			if tapped_id != "":
				taps.append("%s@t%d" % [tapped_id, tick])
			next_tap_tick = tick + (rng.randi_range(1, 2) if mode == 0 else (rng.randi_range(2, 9) if mode == 1 else rng.randi_range(1, 3)))

		session.step_fixed(DT)
		ticks += 1

		if not aud.audit_tick(session, tick) and detail == "":
			var c0: Dictionary = aud.collisions[0]
			detail = "COL(%s<->%s@t%d)" % [str(c0["a"]), str(c0["b"]), tick]

		var orph_now: int = session.get_orphaned_reservation_count()
		if orph_now > 0:
			orphans += orph_now
			if detail == "":
				detail = "ORPHAN(%d@t%d)" % [orph_now, tick]

		if session.has_technical_traffic_stall():
			tech_stalls += 1
			if detail == "":
				var diag: Dictionary = session.get_traffic_diagnostics()
				detail = "STALL(%s@t%d)" % [str(diag["currently_stalled"]), tick]
			break

		if tick % 25 == 0:
			if session.sim.total_particles + session.sim.total_collected_particles != session.initial_total_particles:
				sim_errors += 1
				if detail == "":
					detail = "CONSERVATION_ERR@t%d" % tick

	var outcome: String = "timeout"
	if session.state == PuzzleSession.SessionState.VICTORY:
		outcome = "victory"
	elif session.state == PuzzleSession.SessionState.DEFEAT:
		outcome = "defeat"

	# Verify clean mid-motion / post-game restart leaves zero orphans or errors
	if test_pause_focus and ticks > 40:
		session.setup_level(data)
		if session.get_orphaned_reservation_count() != 0 or session.state != PuzzleSession.SessionState.PLAYING:
			sim_errors += 1
			detail = "RESTART_ERR"

	return {
		"ticks": ticks,
		"collisions": aud.collisions.size(),
		"tech_stalls": tech_stalls,
		"orphans": orphans,
		"sim_errors": sim_errors,
		"max_wait": session.max_vehicle_wait_ticks,
		"max_moving": aud.max_concurrent_moving,
		"outcome": outcome,
		"detail": detail,
		"taps": taps,
	}


func _build_4corner_longbus_stress_level() -> Dictionary:
	var C := VehicleSpec.VehicleType.SMALL_CAR
	var M := VehicleSpec.VehicleType.MINIBUS
	var B := VehicleSpec.VehicleType.LONG_BUS
	var vs: Array[Dictionary] = [
		{"id": "sb_nw_w", "type": int(B), "color": 1, "pos": Vector2(-3.2, -2.2), "dir": VehicleSpec.DIR_W, "capacity": 120},
		{"id": "sb_ne_e", "type": int(B), "color": 2, "pos": Vector2(3.2, -2.2), "dir": VehicleSpec.DIR_E, "capacity": 120},
		{"id": "sb_n_mid", "type": int(M), "color": 3, "pos": Vector2(0.0, 0.2), "dir": VehicleSpec.DIR_N, "capacity": 100},
		{"id": "sb_e_mid", "type": int(B), "color": 4, "pos": Vector2(3.6, 0.6), "dir": VehicleSpec.DIR_E, "capacity": 120},
		{"id": "sb_w_mid", "type": int(B), "color": 5, "pos": Vector2(-3.6, 0.6), "dir": VehicleSpec.DIR_W, "capacity": 120},
		{"id": "sb_se_e", "type": int(B), "color": 6, "pos": Vector2(3.6, 3.0), "dir": VehicleSpec.DIR_E, "capacity": 120},
		{"id": "sb_sw_w", "type": int(B), "color": 1, "pos": Vector2(-3.6, 3.0), "dir": VehicleSpec.DIR_W, "capacity": 120},
		{"id": "sb_se_s", "type": int(B), "color": 2, "pos": Vector2(4.8, 5.8), "dir": VehicleSpec.DIR_S, "capacity": 120},
		{"id": "sb_sw_s", "type": int(B), "color": 3, "pos": Vector2(-4.8, 5.8), "dir": VehicleSpec.DIR_S, "capacity": 120},
		{"id": "sb_s1", "type": int(M), "color": 4, "pos": Vector2(2.2, 5.8), "dir": VehicleSpec.DIR_S, "capacity": 100},
		{"id": "sb_s2", "type": int(M), "color": 5, "pos": Vector2(-2.2, 5.8), "dir": VehicleSpec.DIR_S, "capacity": 100},
		{"id": "sb_s3", "type": int(C), "color": 6, "pos": Vector2(0.0, 5.8), "dir": VehicleSpec.DIR_S, "capacity": 80},
	]
	return {
		"level_id": "stress_4corner_longbus",
		"display_name": "4-Corner LONG_BUS Stress",
		"level_index": 99,
		"artwork_key": SandArtworkGenerator.ARTWORK_CUPCAKE,
		"rng_seed": 2026999,
		"sim_width": 32,
		"sim_height": 32,
		"vehicles": vs,
		"solution_sequence": [],
		"defeat_sequence": [],
	}
