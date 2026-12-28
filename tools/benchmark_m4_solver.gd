extends SceneTree

## Real-rules Solver & Difficulty Benchmark (M4.2 / M4.3).
## Runs LevelValidator, PuzzleSolver (real rules + real PuzzleSession verification),
## and DifficultyAnalyzer across all playable levels in LevelCatalog.

func _init() -> void:
	print("=== Cozy Sand — M4 Solver & Difficulty Benchmark ===")
	var total_solved: int = 0
	var total_valid: int = 0
	var total_ms: float = 0.0
	var n_levels: int = LevelCatalog.LEVEL_COUNT

	for lvl_idx: int in range(1, n_levels + 1):
		var lvl: Dictionary = LevelCatalog.build_level(lvl_idx)
		var val: Dictionary = LevelValidator.validate_level(lvl)
		if bool(val["valid"]):
			total_valid += 1

		var solve_res: Dictionary = PuzzleSolver.solve_level(lvl, 400, 12000, true)
		var st_name: String = str(solve_res["status_name"])
		if int(solve_res["status"]) == PuzzleSolver.SolverStatus.SOLVED:
			total_solved += 1
		total_ms += float(solve_res["elapsed_ms"])

		var diff: Dictionary = DifficultyAnalyzer.analyze_level(lvl, 12, solve_res)
		var real_v: Dictionary = solve_res.get("real_verification", {})

		print("L%02d %-22s | val=%s | solver=%-10s nodes=%3d gen=%4d dedup=%3d ms=%7.1f | real_col=%d stall=%d | diff=%-11s (%4.1f) dep=%d bay=%d/%0.2f rnd_win=%4.0f%%" % [
			lvl_idx,
			str(lvl["display_name"]),
			"OK" if bool(val["valid"]) else "ERR:" + ",".join(val["errors"]),
			st_name,
			int(solve_res["nodes_expanded"]),
			int(solve_res["nodes_generated"]),
			int(solve_res["dedup_hits"]),
			float(solve_res["elapsed_ms"]),
			int(real_v.get("collisions", -1)),
			int(real_v.get("technical_stalls", -1)),
			str(diff["tier"]),
			float(diff["score"]),
			int(diff["max_dependency_depth"]),
			int(diff["peak_station_pressure"]),
			float(diff["avg_station_pressure"]),
			float(diff["random_win_rate"]) * 100.0,
		])

	print("----------------------------------------------------")
	print("SUMMARY: valid=%d/%d solved=%d/%d total_solver_ms=%.1f" % [total_valid, n_levels, total_solved, n_levels, total_ms])
	quit(0 if (total_valid == n_levels and total_solved == n_levels) else 1)
