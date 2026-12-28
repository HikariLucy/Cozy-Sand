extends SceneTree

## M4.5/M4.7 Assisted Level Production Tool:
## Generates, validates (LevelValidator), solves & real-session verifies (PuzzleSolver + TrafficAuditor),
## finds genuine defeat traps, classifies difficulty (DifficultyAnalyzer), and saves Levels 11-20
## (Destination 2: Bosque de las Luciérnagas) as Schema v2 JSON files in res://resources/levels/.
## Also exports verified Schema v2 JSONs for Levels 1-10.

func _init() -> void:
	print("=== Cozy Sand — M4 Bosque de las Luciérnagas Level Builder (Levels 11-20) ===")
	var specs: Array[Dictionary] = [
		{"idx": 11, "id": "level_11_magic_mushroom", "name": "Hongo Mágico", "art": SandArtworkGenerator.ARTWORK_MAGIC_MUSHROOM, "seed": 2026411, "vehicles": 14, "diag": false},
		{"idx": 12, "id": "level_12_butterfly", "name": "Mariposa", "art": SandArtworkGenerator.ARTWORK_BUTTERFLY, "seed": 2026412, "vehicles": 15, "diag": true},
		{"idx": 13, "id": "level_13_owl", "name": "Búho", "art": SandArtworkGenerator.ARTWORK_OWL, "seed": 2026413, "vehicles": 16, "diag": true},
		{"idx": 14, "id": "level_14_wildflowers", "name": "Flores Silvestres", "art": SandArtworkGenerator.ARTWORK_WILDFLOWERS, "seed": 2026414, "vehicles": 17, "diag": true},
		{"idx": 15, "id": "level_15_autumn_leaves", "name": "Hojas Otoñales", "art": SandArtworkGenerator.ARTWORK_AUTUMN_LEAVES, "seed": 2026415, "vehicles": 18, "diag": true},
		{"idx": 16, "id": "level_16_forest_cabin", "name": "Cabaña del Bosque", "art": SandArtworkGenerator.ARTWORK_FOREST_CABIN, "seed": 2026416, "vehicles": 18, "diag": true},
		{"idx": 17, "id": "level_17_fireflies", "name": "Luciérnagas", "art": SandArtworkGenerator.ARTWORK_FIREFLIES, "seed": 2026417, "vehicles": 19, "diag": true},
		{"idx": 18, "id": "level_18_fox", "name": "Zorro", "art": SandArtworkGenerator.ARTWORK_FOX, "seed": 2026418, "vehicles": 20, "diag": true},
		{"idx": 19, "id": "level_19_forest_teapot", "name": "Tetera del Bosque", "art": SandArtworkGenerator.ARTWORK_FOREST_TEAPOT, "seed": 2026419, "vehicles": 20, "diag": true},
		{"idx": 20, "id": "level_20_moon_trees", "name": "Luna entre Árboles", "art": SandArtworkGenerator.ARTWORK_MOON_TREES, "seed": 2026420, "vehicles": 22, "diag": true},
	]

	var ok_count: int = 0
	for sp: Dictionary in specs:
		var idx: int = int(sp["idx"])
		var lid: String = str(sp["id"])
		var lname: String = str(sp["name"])
		var res: Dictionary = LevelGenerator.generate_verified_level({
			"level_id": lid,
			"level_index": idx,
			"display_name": lname,
			"subtitle": "%s • %d vehículos" % ["Postal Nivel %d" % idx if (idx == 15 or idx == 20) else "Bosque", int(sp["vehicles"])],
			"destination_id": "dest_02_firefly_forest",
			"artwork_key": str(sp["art"]),
			"rng_seed": int(sp["seed"]),
			"target_vehicles": int(sp["vehicles"]),
			"allow_diagonals": bool(sp["diag"]),
			"id_prefix": "l%d" % idx,
			"max_attempts": 10,
			"random_trials": 10,
		})
		if bool(res.get("ok", false)):
			var lvl_data: Dictionary = res["level_data"]
			var diff: Dictionary = res["difficulty"]
			var solve: Dictionary = res["solver"]
			var real_v: Dictionary = solve.get("real_verification", {})
			var path: String = "res://resources/levels/%s.json" % lid
			var saved: bool = LevelSchema.save_level_json(lvl_data, path)
			if saved:
				ok_count += 1
				print("[OK] L%02d %-20s | att=%d | v=%2d | nodes=%3d ms=%6.0f | col=%d stall=%d | trap=%d | diff=%-11s (%4.1f) rnd=%3.0f%%" % [
					idx,
					lname,
					int(res["attempts_used"]),
					(lvl_data["vehicles"] as Array).size(),
					int(solve["nodes_expanded"]),
					float(solve["elapsed_ms"]),
					int(real_v.get("collisions", -1)),
					int(real_v.get("technical_stalls", -1)),
					(lvl_data.get("defeat_sequence", []) as Array).size(),
					str(diff["tier"]),
					float(diff["score"]),
					float(diff["random_win_rate"]) * 100.0,
				])
			else:
				print("[FAIL-SAVE] L%02d %s" % [idx, lname])
		else:
			print("[FAIL] L%02d %-20s | reason=%s" % [idx, lname, str(res.get("reason", ""))])

	# Also export Levels 1-10 as Schema v2 JSON files for complete data-driven archive parity
	for i: int in range(1, 11):
		var lvl10: Dictionary = LevelCatalog.build_level(i)
		lvl10["destination_id"] = "dest_01_cherry_beach"
		var p10: String = "res://resources/levels/%s.json" % str(lvl10["level_id"])
		LevelSchema.save_level_json(lvl10, p10)

	print("-------------------------------------------------------------------------")
	print("FOREST LEVELS BUILT & VERIFIED: %d / 10" % ok_count)
	quit(0 if ok_count == 10 else 1)
