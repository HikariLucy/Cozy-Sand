extends SceneTree

## Development verifier for M2 levels (Section 16).
## Validates using REAL PuzzleSession + REAL VehicleBlocker + REAL SandSimulation:
## 1. Zero static OBB overlaps among parked vehicles.
## 2. Exact capacity sum per color == exact artwork particle count.
## 3. Executing recorded solution_sequence reaches VICTORY with 0 remaining particles.
## 4. Executing recorded defeat_sequence reaches genuine DEFEAT (deadlock).


func _init() -> void:
	print("=== Cozy Sand — M3 Level Verifier (%d Levels) ===" % LevelCatalog.LEVEL_COUNT)
	var all_ok: bool = true

	for lvl_num: int in range(1, LevelCatalog.LEVEL_COUNT + 1):
		var ok: bool = _verify_level(lvl_num)
		if not ok:
			all_ok = false

	print("================================================")
	print("OVERALL LEVEL VERIFICATION: %s" % ("PASS" if all_ok else "FAIL"))
	quit(0 if all_ok else 1)


func _verify_level(lvl_num: int) -> bool:
	var data: Dictionary = LevelCatalog.build_level(lvl_num)
	var lvl_name: String = str(data["display_name"])
	var session: PuzzleSession = PuzzleSession.new()
	session.setup_level(data)

	var ok: bool = true
	print("--- Level %d: %s (%d vehicles, %d grains) ---" % [
		lvl_num, lvl_name, session.vehicles.size(), session.initial_total_particles
	])

	# 1. Check zero static overlaps
	var overlaps: int = 0
	for i: int in range(session.vehicles.size()):
		for j: int in range(i + 1, session.vehicles.size()):
			var va: VehicleSpec = session.vehicles[i]
			var vb: VehicleSpec = session.vehicles[j]
			if VehicleBlocker.obbs_overlap_static(va, vb, 0.02):
				printerr("  [OVERLAP] %s and %s overlap!" % [va.id, vb.id])
				overlaps += 1
	if overlaps > 0:
		ok = false

	# 2. Check exact per-color capacity coverage
	for cid: int in range(1, 7):
		var grains: int = int(session.initial_by_color.get(cid, 0))
		var cap_sum: int = 0
		for v: VehicleSpec in session.vehicles:
			if v.color_id == cid:
				cap_sum += v.get_capacity()
		if grains != cap_sum:
			printerr("  [CAPACITY MISMATCH] color %d: grains=%d vs cap_sum=%d" % [cid, grains, cap_sum])
			ok = false

	# 3. Execute recorded solution_sequence using REAL PuzzleSession
	var sol: Array = data["solution_sequence"]
	var step_idx: int = 0
	var max_ticks: int = 12000
	var ticks: int = 0
	while session.state == PuzzleSession.SessionState.PLAYING and ticks < max_ticks:
		if step_idx < sol.size():
			var next_id: String = str(sol[step_idx])
			var v: VehicleSpec = session.find_vehicle(next_id)
			if v != null and v.is_parked():
				var res: Dictionary = session.tap_vehicle(next_id)
				if bool(res["ok"]):
					step_idx += 1
				elif str(res["reason"]) == "blocked":
					# Wait briefly if a blocker is currently EXITING_LOT
					var blocker: VehicleSpec = session.find_vehicle(str(res.get("blocker_id", "")))
					if blocker != null and blocker.state == VehicleSpec.VehicleState.PARKED:
						printerr("  [SOLUTION BLOCKED] %s blocked by still-parked %s at step %d" % [next_id, blocker.id, step_idx])
						ok = false
						break
		session.step_fixed(1.0 / 30.0)
		ticks += 1

	if session.state != PuzzleSession.SessionState.VICTORY:
		printerr("  [SOLUTION FAILED] ended in state=%d after %d ticks (step %d/%d, grains left=%d, reserved=%d)" % [
			int(session.state), ticks, step_idx, sol.size(), session.sim.total_particles, session.get_reserved_slot_count()
		])
		for sl: Dictionary in session.slots:
			if str(sl["reserved_by"]) != "":
				var sv: VehicleSpec = session.find_vehicle(str(sl["reserved_by"]))
				if sv != null:
					printerr("    slot %d: %s color=%d collected=%d/%d" % [int(sl["index"]), sv.id, sv.color_id, sv.collected_sand, sv.get_capacity()])
		ok = false
	else:
		print("  [WIN OK] Cleared in %d ticks (%d moves, 0 grains left)" % [ticks, session.moves_made])

	# 4. Execute recorded defeat_sequence to prove genuine strategic defeat
	var def_seq: Array = data["defeat_sequence"]
	if not def_seq.is_empty():
		var d_session: PuzzleSession = PuzzleSession.new()
		d_session.setup_level(data)
		var d_idx: int = 0
		var d_ticks: int = 0
		while d_session.state == PuzzleSession.SessionState.PLAYING and d_ticks < 2400:
			if d_idx < def_seq.size():
				var d_res: Dictionary = d_session.tap_vehicle(str(def_seq[d_idx]))
				if bool(d_res["ok"]):
					d_idx += 1
			d_session.step_fixed(1.0 / 30.0)
			d_ticks += 1
		if d_session.state != PuzzleSession.SessionState.DEFEAT:
			printerr("  [DEFEAT TRAP FAILED] expected DEFEAT, got state=%d (tapped %d/%d, reserved=%d, grains=%d)" % [
				int(d_session.state), d_idx, def_seq.size(), d_session.get_reserved_slot_count(), d_session.sim.total_particles
			])
			ok = false
		else:
			print("  [DEFEAT TRAP OK] Deadlock triggered cleanly after %d ticks (%d moves)" % [d_ticks, d_session.moves_made])

	return ok
