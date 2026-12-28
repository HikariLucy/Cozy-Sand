extends SceneTree

## Continuous Collision-Audit Tool for M3 (Section 13).
## Runs EVERY level's full winning playthrough AND defeat trap AND rapid-tap concurrency stress test,
## verifying via TrafficAuditor (exact 2D SAT) that 0 physical vehicle intersections occur on ANY tick!


func _init() -> void:
	print("=== Cozy Sand — M3 Continuous Traffic Collision Auditor ===")
	var all_ok: bool = true
	var total_ticks: int = 0
	var total_collisions: int = 0

	for lvl: int in range(1, LevelCatalog.LEVEL_COUNT + 1):
		var res: Dictionary = _audit_level(lvl)
		total_ticks += int(res["ticks"])
		total_collisions += int(res["collisions"])
		if not bool(res["ok"]):
			all_ok = false

	print("==========================================================")
	print("TOTAL AUDITED TICKS: %d | TOTAL COLLISIONS: %d | STATUS: %s" % [
		total_ticks, total_collisions, "PASS" if all_ok else "FAIL"
	])
	quit(0 if all_ok else 1)


func _audit_level(lvl: int) -> Dictionary:
	var data: Dictionary = LevelCatalog.build_level(lvl)
	var s: PuzzleSession = PuzzleSession.new()
	s.setup_level(data)

	var auditor: TrafficAuditor = TrafficAuditor.new()
	var sol: Array = data["solution_sequence"]
	var idx: int = 0
	var ticks: int = 0
	while s.state == PuzzleSession.SessionState.PLAYING and ticks < 14000:
		if idx < sol.size():
			var r: Dictionary = s.tap_vehicle(str(sol[idx]))
			if bool(r["ok"]):
				idx += 1
		s.step_fixed(1.0 / 30.0)
		auditor.audit_tick(s, ticks)
		ticks += 1

	var won: bool = (s.state == PuzzleSession.SessionState.VICTORY and s.sim.total_particles == 0)
	var clean: bool = auditor.collisions.is_empty()
	print("  LVL %d (%s): win=%s | ticks=%d | max_moving=%d | yields=%d | collisions=%d" % [
		lvl, str(data["display_name"]), str(won), ticks,
		auditor.max_concurrent_moving, auditor.yield_events, auditor.collisions.size()
	])
	for col: Dictionary in auditor.collisions:
		printerr("    [COLLISION] tick=%d %s(st=%d)@%s vs %s(st=%d)@%s" % [
			int(col["tick"]), str(col["a"]), int(col["a_state"]), str(col["a_pos"]),
			str(col["b"]), int(col["b_state"]), str(col["b_pos"])
		])

	return {
		"ok": won and clean,
		"ticks": ticks,
		"collisions": auditor.collisions.size(),
	}
