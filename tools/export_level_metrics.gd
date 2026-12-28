extends SceneTree

## Exports complete verified metrics for all 20 playable levels (Levels 1-20: Playa de las Cerezas + Bosque de las Luciérnagas)
## to JSON and CSV using LevelValidator, PuzzleSolver, TrafficAuditor, and DifficultyAnalyzer.

func _init() -> void:
	print("=== Cozy Sand — M4 20-Level Metrics & Traffic Audit Exporter ===")
	var rows: Array[Dictionary] = []
	var valid_n: int = 0
	var solved_n: int = 0
	var zero_col_n: int = 0
	var total_audited_ticks: int = 0

	for idx: int in range(1, LevelCatalog.LEVEL_COUNT + 1):
		var lvl: Dictionary = LevelCatalog.build_level(idx)
		var val: Dictionary = LevelValidator.validate_level(lvl)
		if bool(val["valid"]):
			valid_n += 1

		var sol_res: Dictionary = PuzzleSolver.solve_level(lvl, 350, 12000, true)
		var st_name: String = str(sol_res["status_name"])
		var real_v: Dictionary = sol_res.get("real_verification", {})

		# If solver timed out on a hard level (e.g. L06), still audit its verified catalog solution on real PuzzleSession!
		if int(sol_res["status"]) == PuzzleSolver.SolverStatus.SOLVED:
			solved_n += 1
		else:
			var cat_sol: Array[String] = []
			for s: Variant in lvl.get("solution_sequence", []):
				cat_sol.append(str(s))
			real_v = PuzzleSolver.verify_solution_on_real_session(lvl, cat_sol)

		var cols: int = int(real_v.get("collisions", -1))
		var stalls: int = int(real_v.get("technical_stalls", -1))
		total_audited_ticks += int(real_v.get("ticks", 0))
		if bool(real_v.get("victory", false)) and cols == 0 and stalls == 0:
			zero_col_n += 1

		var diff: Dictionary = DifficultyAnalyzer.analyze_level(lvl, 12, sol_res)
		var row: Dictionary = {
			"level_index": idx,
			"level_id": str(lvl["level_id"]),
			"display_name": str(lvl["display_name"]),
			"destination_id": str(lvl.get("destination_id", DestinationCatalog.get_destination_for_level(idx)["id"])),
			"valid": bool(val["valid"]),
			"solver_status": st_name,
			"solver_nodes": int(sol_res["nodes_expanded"]),
			"solver_ms": snappedf(float(sol_res["elapsed_ms"]), 0.1),
			"real_victory": bool(real_v.get("victory", false)),
			"real_collisions": cols,
			"real_stalls": stalls,
			"real_ticks": int(real_v.get("ticks", 0)),
			"difficulty_tier": str(diff["tier"]),
			"difficulty_score": float(diff["score"]),
			"vehicle_count": int(diff["vehicle_count"]),
			"orientation_count": int(diff["orientation_count"]),
			"diagonal_ratio": float(diff["diagonal_ratio"]),
			"dependency_edges": int(diff["dependency_edges"]),
			"max_dependency_depth": int(diff["max_dependency_depth"]),
			"peak_station_pressure": int(diff["peak_station_pressure"]),
			"avg_station_pressure": float(diff["avg_station_pressure"]),
			"color_anticipation_ratio": float(diff["color_anticipation_ratio"]),
			"avg_legal_branching": float(diff["avg_legal_branching"]),
			"random_win_rate": float(diff["random_win_rate"]),
			"heuristic_win_rate": float(diff["heuristic_win_rate"]),
			"trap_gap": float(diff["trap_gap"]),
		}
		rows.append(row)
		print("L%02d %-22s | val=%s | solver=%-7s (%3d nodes, %6.0fms) | real=%s col=%d stall=%d | %s (%.1f) rnd=%.0f%%" % [
			idx,
			str(lvl["display_name"]),
			"OK" if bool(val["valid"]) else "ERR",
			st_name,
			int(sol_res["nodes_expanded"]),
			float(sol_res["elapsed_ms"]),
			"WIN" if bool(real_v.get("victory", false)) else "FAIL",
			cols,
			stalls,
			str(diff["tier"]),
			float(diff["score"]),
			float(diff["random_win_rate"]) * 100.0,
		])

	var json_ok: bool = LevelGenerator.export_metrics_json(rows, "res://docs/reports/evidence/m4/level_metrics_20.json")
	var csv_ok: bool = LevelGenerator.export_metrics_csv(rows, "res://docs/reports/evidence/m4/level_metrics_20.csv")
	print("--------------------------------------------------------------------------------")
	print("EXPORT SUMMARY: valid=%d/20 | solver_solved=%d/20 | real_zero_col_win=%d/20 | audited_ticks=%d | json=%s csv=%s" % [
		valid_n, solved_n, zero_col_n, total_audited_ticks, str(json_ok), str(csv_ok)
	])
	quit(0 if (valid_n == 20 and zero_col_n == 20 and json_ok and csv_ok) else 1)
