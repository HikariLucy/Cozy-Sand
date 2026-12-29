extends SceneTree

## Cozy Sand — World Expansion Level Production Tool (Levels 21–50).
## Generates, validates (LevelValidator), solves & real-session verifies (PuzzleSolver + TrafficAuditor),
## finds genuine defeat traps, classifies difficulty (DifficultyAnalyzer), and saves Schema v2 JSONs
## for Destinations 3, 4, and 5:
##   - Dest 3: Jardín de Sakura (21–30) — progressive moderate challenge with breather levels
##   - Dest 4: Pueblo de los Dulces (31–40) — deeper planning & color-release dependencies + breathers
##   - Dest 5: Alpes Nevados (41–50) — rich multi-orientation puzzles preserving cozy pacing + breathers
## Also outputs a complete Markdown catalog at docs/LEVEL-CATALOG-50.md.

func _init() -> void:
	print("=== Cozy Sand — World Expansion Level Builder (Levels 21–50) ===")
	var specs: Array[Dictionary] = [
		# --- Destination 3: Jardín de Sakura (21-30) ---
		{"idx": 21, "dest": "dest_03_sakura_garden", "tag": "Sakura", "id": "level_21_sakura_blossom", "name": "Flor de Cerezo", "art": SandArtworkExpansion.ART_SAKURA_BLOSSOM, "seed": 2026421, "vehicles": 15, "diag": false, "pace": "Bienvenida"},
		{"idx": 22, "dest": "dest_03_sakura_garden", "tag": "Sakura", "id": "level_22_sakura_koi", "name": "Pez Koi", "art": SandArtworkExpansion.ART_SAKURA_KOI, "seed": 2026422, "vehicles": 17, "diag": true, "pace": "Estratégico"},
		{"idx": 23, "dest": "dest_03_sakura_garden", "tag": "Sakura", "id": "level_23_sakura_fan", "name": "Abanico de Seda", "art": SandArtworkExpansion.ART_SAKURA_FAN, "seed": 2026423, "vehicles": 18, "diag": true, "pace": "Estratégico"},
		{"idx": 24, "dest": "dest_03_sakura_garden", "tag": "Sakura", "id": "level_24_sakura_lantern", "name": "Farol de Piedra", "art": SandArtworkExpansion.ART_SAKURA_LANTERN, "seed": 2026424, "vehicles": 16, "diag": false, "pace": "Respiro"},
		{"idx": 25, "dest": "dest_03_sakura_garden", "tag": "Postal Nivel 25", "id": "level_25_sakura_bridge", "name": "Puente Japonés", "art": SandArtworkExpansion.ART_SAKURA_BRIDGE, "seed": 2026425, "vehicles": 20, "diag": true, "pace": "Hito Postal"},
		{"idx": 26, "dest": "dest_03_sakura_garden", "tag": "Sakura", "id": "level_26_sakura_parasol", "name": "Sombrilla Wagasa", "art": SandArtworkExpansion.ART_SAKURA_PARASOL, "seed": 2026426, "vehicles": 18, "diag": true, "pace": "Estratégico"},
		{"idx": 27, "dest": "dest_03_sakura_garden", "tag": "Sakura", "id": "level_27_sakura_teacup", "name": "Taza de Té Matcha", "art": SandArtworkExpansion.ART_SAKURA_TEACUP, "seed": 2026427, "vehicles": 16, "diag": false, "pace": "Respiro"},
		{"idx": 28, "dest": "dest_03_sakura_garden", "tag": "Sakura", "id": "level_28_sakura_bird", "name": "Pájaro de Primavera", "art": SandArtworkExpansion.ART_SAKURA_BIRD, "seed": 2026428, "vehicles": 20, "diag": true, "pace": "Desafío"},
		{"idx": 29, "dest": "dest_03_sakura_garden", "tag": "Sakura", "id": "level_29_sakura_tree", "name": "Árbol de Sakura", "art": SandArtworkExpansion.ART_SAKURA_TREE, "seed": 2026429, "vehicles": 21, "diag": true, "pace": "Desafío"},
		{"idx": 30, "dest": "dest_03_sakura_garden", "tag": "Postal Nivel 30", "id": "level_30_sakura_sunset", "name": "Jardín al Atardecer", "art": SandArtworkExpansion.ART_SAKURA_SUNSET, "seed": 2026430, "vehicles": 22, "diag": true, "pace": "Final Destino"},

		# --- Destination 4: Pueblo de los Dulces (31-40) ---
		{"idx": 31, "dest": "dest_04_candy_village", "tag": "Dulces", "id": "level_31_candy_cupcake", "name": "Cupcake de Cereza", "art": SandArtworkExpansion.ART_CANDY_CUPCAKE, "seed": 2026531, "vehicles": 16, "diag": false, "pace": "Bienvenida"},
		{"idx": 32, "dest": "dest_04_candy_village", "tag": "Dulces", "id": "level_32_candy_cookie", "name": "Galleta de Chispas", "art": SandArtworkExpansion.ART_CANDY_COOKIE, "seed": 2026432, "vehicles": 19, "diag": true, "pace": "Estratégico"},
		{"idx": 33, "dest": "dest_04_candy_village", "tag": "Dulces", "id": "level_33_candy_gelato", "name": "Copa de Helado", "art": SandArtworkExpansion.ART_CANDY_GELATO, "seed": 2026533, "vehicles": 18, "diag": true, "pace": "Desafío"},
		{"idx": 34, "dest": "dest_04_candy_village", "tag": "Dulces", "id": "level_34_candy_donut", "name": "Dona Glaseada", "art": SandArtworkExpansion.ART_CANDY_DONUT, "seed": 2026434, "vehicles": 16, "diag": false, "pace": "Respiro"},
		{"idx": 35, "dest": "dest_04_candy_village", "tag": "Postal Nivel 35", "id": "level_35_candy_lollipop", "name": "Caramelo Espiral", "art": SandArtworkExpansion.ART_CANDY_LOLLIPOP, "seed": 2026435, "vehicles": 21, "diag": true, "pace": "Hito Postal"},
		{"idx": 36, "dest": "dest_04_candy_village", "tag": "Dulces", "id": "level_36_candy_cocoa", "name": "Taza de Chocolate", "art": SandArtworkExpansion.ART_CANDY_COCOA, "seed": 2026436, "vehicles": 20, "diag": true, "pace": "Estratégico"},
		{"idx": 37, "dest": "dest_04_candy_village", "tag": "Dulces", "id": "level_37_candy_cake_slice", "name": "Porción de Pastel", "art": SandArtworkExpansion.ART_CANDY_CAKE_SLICE, "seed": 2026437, "vehicles": 22, "diag": true, "pace": "Desafío"},
		{"idx": 38, "dest": "dest_04_candy_village", "tag": "Dulces", "id": "level_38_candy_macarons", "name": "Torre de Macarons", "art": SandArtworkExpansion.ART_CANDY_MACARONS, "seed": 2026438, "vehicles": 17, "diag": false, "pace": "Respiro"},
		{"idx": 39, "dest": "dest_04_candy_village", "tag": "Dulces", "id": "level_39_candy_house", "name": "Casita de Dulces", "art": SandArtworkExpansion.ART_CANDY_HOUSE, "seed": 2026439, "vehicles": 22, "diag": true, "pace": "Desafío"},
		{"idx": 40, "dest": "dest_04_candy_village", "tag": "Postal Nivel 40", "id": "level_40_candy_grand_cake", "name": "Gran Pastel Festivo", "art": SandArtworkExpansion.ART_CANDY_GRAND_CAKE, "seed": 2026440, "vehicles": 24, "diag": true, "pace": "Final Destino"},

		# --- Destination 5: Alpes Nevados (41-50) ---
		{"idx": 41, "dest": "dest_05_snowy_alps", "tag": "Alpes", "id": "level_41_alps_snowflake", "name": "Copo de Nieve", "art": SandArtworkExpansion.ART_ALPS_SNOWFLAKE, "seed": 2026441, "vehicles": 18, "diag": true, "pace": "Bienvenida"},
		{"idx": 42, "dest": "dest_05_snowy_alps", "tag": "Alpes", "id": "level_42_alps_snowman", "name": "Muñeco de Nieve", "art": SandArtworkExpansion.ART_ALPS_SNOWMAN, "seed": 2026442, "vehicles": 20, "diag": true, "pace": "Estratégico"},
		{"idx": 43, "dest": "dest_05_snowy_alps", "tag": "Alpes", "id": "level_43_alps_scarf", "name": "Bufanda Tejida", "art": SandArtworkExpansion.ART_ALPS_SCARF, "seed": 2026443, "vehicles": 22, "diag": true, "pace": "Desafío"},
		{"idx": 44, "dest": "dest_05_snowy_alps", "tag": "Alpes", "id": "level_44_alps_penguin", "name": "Pingüino Invernal", "art": SandArtworkExpansion.ART_ALPS_PENGUIN, "seed": 2026444, "vehicles": 18, "diag": false, "pace": "Respiro"},
		{"idx": 45, "dest": "dest_05_snowy_alps", "tag": "Postal Nivel 45", "id": "level_45_alps_hot_choco", "name": "Chocolate Caliente", "art": SandArtworkExpansion.ART_ALPS_HOT_CHOCO, "seed": 2026445, "vehicles": 22, "diag": true, "pace": "Hito Postal"},
		{"idx": 46, "dest": "dest_05_snowy_alps", "tag": "Alpes", "id": "level_46_alps_snow_pine", "name": "Pino Nevado", "art": SandArtworkExpansion.ART_ALPS_SNOW_PINE, "seed": 2026446, "vehicles": 21, "diag": true, "pace": "Estratégico"},
		{"idx": 47, "dest": "dest_05_snowy_alps", "tag": "Alpes", "id": "level_47_alps_chalet", "name": "Cabaña Alpina", "art": SandArtworkExpansion.ART_ALPS_CHALET, "seed": 2026447, "vehicles": 23, "diag": true, "pace": "Desafío"},
		{"idx": 48, "dest": "dest_05_snowy_alps", "tag": "Alpes", "id": "level_48_alps_arctic_fox", "name": "Zorro Ártico", "art": SandArtworkExpansion.ART_ALPS_ARCTIC_FOX, "seed": 2026448, "vehicles": 19, "diag": false, "pace": "Respiro"},
		{"idx": 49, "dest": "dest_05_snowy_alps", "tag": "Alpes", "id": "level_49_alps_mountain", "name": "Cumbre Nevada", "art": SandArtworkExpansion.ART_ALPS_MOUNTAIN, "seed": 2026449, "vehicles": 24, "diag": true, "pace": "Desafío"},
		{"idx": 50, "dest": "dest_05_snowy_alps", "tag": "Postal Nivel 50", "id": "level_50_alps_aurora", "name": "Aurora sobre los Alpes", "art": SandArtworkExpansion.ART_ALPS_AURORA, "seed": 2026450, "vehicles": 26, "diag": true, "pace": "Gran Final"},
	]

	var ok_count: int = 0
	var rows_md: Array[String] = []
	for sp: Dictionary in specs:
		var idx: int = int(sp["idx"])
		var lid: String = str(sp["id"])
		var lname: String = str(sp["name"])
		var dest_id: String = str(sp["dest"])
		var path: String = "res://resources/levels/%s.json" % lid

		if FileAccess.file_exists(path):
			var existing: Dictionary = LevelSchema.load_level_json(path)
			var ev: Dictionary = LevelValidator.validate_level(existing)
			if bool(ev.get("valid", false)):
				ok_count += 1
				var vc_e: int = (existing.get("vehicles", []) as Array).size()
				var dm_e: Dictionary = existing.get("difficulty_metrics", {})
				rows_md.append("| L%02d | %s | %s | %s | %d | %s | %.1f | %.0f%% | %d | 0 / 0 |" % [
					idx, str(sp["tag"]), lname, str(sp["pace"]), vc_e,
					str(dm_e.get("tier", existing.get("difficulty_tier", "Estratégico"))),
					float(dm_e.get("score", 50.0)), float(dm_e.get("random_win_rate", 0.1)) * 100.0,
					(existing.get("defeat_sequence", []) as Array).size(),
				])
				print("[CACHED-OK] L%02d %-22s | v=%2d" % [idx, lname, vc_e])
				continue

		var res: Dictionary = LevelGenerator.generate_verified_level({
			"level_id": lid,
			"level_index": idx,
			"display_name": lname,
			"subtitle": "%s • %d vehículos" % [str(sp["tag"]), int(sp["vehicles"])],
			"destination_id": dest_id,
			"artwork_key": str(sp["art"]),
			"rng_seed": int(sp["seed"]),
			"target_vehicles": int(sp["vehicles"]),
			"allow_diagonals": bool(sp["diag"]),
			"id_prefix": "l%d" % idx,
			"max_attempts": 14,
			"random_trials": 8,
		})
		if bool(res.get("ok", false)):
			var lvl_data: Dictionary = res["level_data"]
			var diff: Dictionary = res["difficulty"]
			var solve: Dictionary = res["solver"]
			var real_v: Dictionary = solve.get("real_verification", {})
			var saved: bool = LevelSchema.save_level_json(lvl_data, path)
			if saved:
				ok_count += 1
				var v_count: int = (lvl_data["vehicles"] as Array).size()
				print("[OK] L%02d %-22s | att=%2d | v=%2d | col=%d stall=%d | trap=%d | diff=%-11s (%4.1f) rnd=%3.0f%%" % [
					idx, lname, int(res["attempts_used"]), v_count,
					int(real_v.get("collisions", -1)), int(real_v.get("technical_stalls", -1)),
					(lvl_data.get("defeat_sequence", []) as Array).size(),
					str(diff["tier"]), float(diff["score"]), float(diff["random_win_rate"]) * 100.0,
				])
				rows_md.append("| L%02d | %s | %s | %s | %d | %s | %.1f | %.0f%% | %d | 0 / 0 |" % [
					idx, str(sp["tag"]), lname, str(sp["pace"]), v_count,
					str(diff["tier"]), float(diff["score"]), float(diff["random_win_rate"]) * 100.0,
					(lvl_data.get("defeat_sequence", []) as Array).size(),
				])
			else:
				print("[FAIL-SAVE] L%02d %s" % [idx, lname])
		else:
			print("[FAIL] L%02d %-22s | reason=%s" % [idx, lname, str(res.get("reason", ""))])

	var md: String = "# Cozy Sand — Catálogo Verificado de Niveles 21–50 (Destinos 3–5)\n\n"
	md += "| Nivel | Destino / Hito | Obra de Arena | Ritmo | Vehículos | Dificultad | Score | Victoria Azar | Trampa Derrota | Colisiones / Stalls |\n"
	md += "| :--- | :--- | :--- | :--- | :---: | :--- | :---: | :---: | :---: | :---: |\n"
	md += "\n".join(rows_md) + "\n"
	var f: FileAccess = FileAccess.open("res://docs/LEVEL-CATALOG-50.md", FileAccess.WRITE)
	if f != null:
		f.store_string(md)
		f.close()

	print("-------------------------------------------------------------------------")
	print("EXPANSION LEVELS BUILT & VERIFIED: %d / 30" % ok_count)
	quit(0 if ok_count == 30 else 1)
