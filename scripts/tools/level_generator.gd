class_name LevelGenerator
extends RefCounted

## Assisted constructive + independently-verified level generator for Cozy Sand (M4.5).
## Generates varied, non-trivial irregular multi-orientation parking layouts matched to
## real granular artwork color layers, then validates every candidate independently with
## LevelValidator, PuzzleSolver (real rules + real PuzzleSession + TrafficAuditor), and DifficultyAnalyzer.
## Never returns an unverified candidate as ok=true.


static func generate_verified_level(config: Dictionary) -> Dictionary:
	## config keys:
	##   level_id, level_index, display_name, subtitle, destination_id,
	##   artwork_key, artwork_rle (optional), rng_seed, target_vehicles (int, 10..28),
	##   allow_diagonals (bool), max_attempts (int), random_trials (int)
	var art_key: String = str(config.get("artwork_key", SandArtworkGenerator.ARTWORK_CUPCAKE))
	var art_rle: String = str(config.get("artwork_rle", ""))
	var base_seed: int = int(config.get("rng_seed", 2026500))
	var target_vehicles: int = clampi(int(config.get("target_vehicles", 16)), 8, 30)
	var allow_diagonals: bool = bool(config.get("allow_diagonals", true))
	var max_attempts: int = clampi(int(config.get("max_attempts", 8)), 1, 20)
	var random_trials: int = clampi(int(config.get("random_trials", 8)), 2, 20)
	var sim_w: int = int(config.get("sim_width", 96))
	var sim_h: int = int(config.get("sim_height", 96))

	# 1. Inspect real artwork color distribution & bottom-to-top vertical exposure order
	var probe_sim: SandSimulation = SandSimulation.new(sim_w, sim_h, base_seed)
	LevelSchema.populate_sim_from_level_data(probe_sim, {
		"artwork_key": art_key,
		"artwork_rle": art_rle,
		"rng_seed": base_seed,
	})
	var color_stats: Dictionary = analyze_artwork_layers(probe_sim)
	var active_colors: Array[int] = color_stats["ordered_colors"]
	if active_colors.is_empty():
		return {"ok": false, "reason": "empty_artwork"}

	var best_failure: String = "no_verified_candidate"

	for attempt: int in range(max_attempts):
		var attempt_seed: int = base_seed + attempt * 997
		var archetype: String = str(config.get("layout_archetype", "standard"))
		var candidate_vehicles: Array[Dictionary] = _construct_layout(
			probe_sim,
			color_stats,
			target_vehicles,
			allow_diagonals,
			attempt_seed,
			str(config.get("id_prefix", "gen")),
			archetype
		)
		if candidate_vehicles.size() < active_colors.size():
			best_failure = "layout_too_small"
			continue

		calibrate_exact_capacities(candidate_vehicles, probe_sim)

		var level_data: Dictionary = {
			"schema_version": LevelSchema.SCHEMA_VERSION,
			"level_id": str(config.get("level_id", "gen_%s_%d" % [art_key, attempt_seed])),
			"level_index": int(config.get("level_index", 0)),
			"display_name": str(config.get("display_name", "Nivel Generado")),
			"subtitle": str(config.get("subtitle", "%d vehículos" % candidate_vehicles.size())),
			"destination_id": str(config.get("destination_id", "dest_02_firefly_forest")),
			"artwork_key": art_key,
			"artwork_rle": art_rle,
			"palette_id": str(config.get("palette_id", LevelSchema.DEFAULT_PALETTE_ID)),
			"sim_width": sim_w,
			"sim_height": sim_h,
			"station_slots": PuzzleSession.STATION_SLOT_COUNT,
			"gravity_rate": float(config.get("gravity_rate", 1.0)),
			"collector_flow": int(config.get("collector_flow", PuzzleSession.DEFAULT_COLLECTOR_FLOW)),
			"rng_seed": base_seed,
			"vehicles": candidate_vehicles,
			"obstacles": [],
		}

		if config.has("station_strategy"):
			level_data["station_strategy"] = str(config["station_strategy"])
		if config.has("rules_version"):
			level_data["rules_version"] = str(config["rules_version"])
		if config.has("dash_profile"):
			level_data["dash_profile"] = str(config["dash_profile"])

		# 2. Strict static & physical validation
		var val: Dictionary = LevelValidator.validate_level(level_data)
		if not bool(val["valid"]):
			best_failure = "validation:" + ",".join(val["errors"])
			continue

		# 3. Independent real-rules Solver + real PuzzleSession + TrafficAuditor verification
		var solve_res: Dictionary = PuzzleSolver.solve_level(level_data, 320, 10000, true)
		if int(solve_res["status"]) != PuzzleSolver.SolverStatus.SOLVED:
			best_failure = "solver:" + str(solve_res["status_name"])
			continue

		var sol_seq: Array[String] = []
		for s: Variant in solve_res["solution"]:
			sol_seq.append(str(s))
		level_data["solution_sequence"] = sol_seq
		level_data["verified_solutions"] = [sol_seq.duplicate()]

		# 4. Find genuine defeat trap & analyze strategic difficulty
		var trap: Array[String] = PuzzleSolver.find_defeat_trap(level_data, attempt_seed ^ 0x13579, 14)
		level_data["defeat_sequence"] = trap
		if not trap.is_empty():
			level_data["defeat_traps"] = [trap.duplicate()]

		var diff: Dictionary = DifficultyAnalyzer.analyze_level(level_data, random_trials, solve_res)
		level_data["difficulty_tier"] = str(diff["tier"])
		level_data["difficulty_metrics"] = diff

		# 5. M10.4 Strict non-relaxing difficulty gate (NEVER silently relaxes unmet targets!)
		var strict_targets: Dictionary = config.get("strict_difficulty_targets", {})
		var diff_v2: Dictionary = {}
		if not strict_targets.is_empty():
			diff_v2 = DifficultyAnalyzerV2.analyze_level(level_data, {
				"random_trials": maxi(12, random_trials),
				"beginner_trials": maxi(12, random_trials),
				"intermediate_trials": maxi(12, random_trials),
				"advanced_trials": 6,
				"solver_result": solve_res,
			})
			var gate: Dictionary = check_strict_difficulty_targets(diff_v2, strict_targets)
			if not bool(gate["passed"]):
				best_failure = "difficulty_target_not_met:" + ",".join(gate["failures"])
				continue
			level_data["difficulty_v2"] = diff_v2

		return {
			"ok": true,
			"attempts_used": attempt + 1,
			"level_data": level_data,
			"validation": val,
			"solver": solve_res,
			"difficulty": diff,
			"difficulty_v2": diff_v2,
		}

	return {
		"ok": false,
		"attempts_used": max_attempts,
		"reason": best_failure,
	}


static func check_strict_difficulty_targets(diff_v2: Dictionary, targets: Dictionary) -> Dictionary:
	## Explicitly enforces M10.4 strategic difficulty targets with ZERO silent relaxation.
	var failures: Array[String] = []
	var rates: Dictionary = diff_v2.get("policy_win_rates", {})
	if targets.has("max_random_win_rate") and float(rates.get(DifficultyAnalyzerV2.PROFILE_RANDOM, 1.0)) > float(targets["max_random_win_rate"]):
		failures.append("random_win_rate=%.3f>%.3f" % [float(rates.get(DifficultyAnalyzerV2.PROFILE_RANDOM, 1.0)), float(targets["max_random_win_rate"])])
	if targets.has("max_beginner_win_rate") and float(rates.get(DifficultyAnalyzerV2.PROFILE_BEGINNER, 1.0)) > float(targets["max_beginner_win_rate"]):
		failures.append("beginner_win_rate=%.3f>%.3f" % [float(rates.get(DifficultyAnalyzerV2.PROFILE_BEGINNER, 1.0)), float(targets["max_beginner_win_rate"])])
	if targets.has("min_planning_depth") and int(diff_v2.get("planning_depth", 0)) < int(targets["min_planning_depth"]):
		failures.append("planning_depth=%d<%d" % [int(diff_v2.get("planning_depth", 0)), int(targets["min_planning_depth"])])
	if targets.has("min_anticipation_ratio") and float(diff_v2.get("anticipation_ratio", 0.0)) < float(targets["min_anticipation_ratio"]):
		failures.append("anticipation=%.3f<%.3f" % [float(diff_v2.get("anticipation_ratio", 0.0)), float(targets["min_anticipation_ratio"])])
	if targets.has("min_score_v2") and float(diff_v2.get("difficulty_score_v2", 0.0)) < float(targets["min_score_v2"]):
		failures.append("score_v2=%.1f<%.1f" % [float(diff_v2.get("difficulty_score_v2", 0.0)), float(targets["min_score_v2"])])
	return {"passed": failures.is_empty(), "failures": failures}


static func analyze_artwork_layers(sim: SandSimulation) -> Dictionary:
	## Measures per-color grain counts and mean vertical Y depth (highest Y = bottom-most / earliest exposed).
	var counts: Dictionary = {}
	var max_y: Dictionary = {}
	var sum_y: Dictionary = {}
	for cid: int in LevelSchema.VALID_COLOR_IDS:
		counts[cid] = 0
		max_y[cid] = -1
		sum_y[cid] = 0

	for y: int in range(sim.height):
		var row_base: int = y * sim.width
		for x: int in range(sim.width):
			var v: int = sim.cells[row_base + x]
			if v >= 1 and v <= 6:
				counts[v] = int(counts[v]) + 1
				sum_y[v] = int(sum_y[v]) + y
				if y > int(max_y[v]):
					max_y[v] = y

	var active: Array[int] = []
	for cid: int in LevelSchema.VALID_COLOR_IDS:
		if int(counts[cid]) > 0:
			active.append(cid)

	# Sort active colors from bottom-most (exposed earliest) to top-most (buried deepest)
	active.sort_custom(func(a: int, b: int) -> bool:
		var score_a: float = float(max_y[a]) * 0.65 + (float(sum_y[a]) / float(maxi(1, int(counts[a])))) * 0.35
		var score_b: float = float(max_y[b]) * 0.65 + (float(sum_y[b]) / float(maxi(1, int(counts[b])))) * 0.35
		return score_a > score_b
	)

	return {
		"counts": counts,
		"max_y": max_y,
		"ordered_colors": active,
		"bottom_accessible": sim.get_bottom_accessible_colors(),
	}


static func _construct_layout(
	sim: SandSimulation,
	color_stats: Dictionary,
	target_vehicles: int,
	allow_diagonals: bool,
	seed_val: int,
	id_prefix: String,
	archetype: String = "standard"
) -> Array[Dictionary]:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_val

	var counts: Dictionary = color_stats["counts"]
	var ordered_colors: Array[int] = color_stats["ordered_colors"]
	var total_grains: int = maxi(1, sim.count_particles_exact())

	# 1. Allocate vehicle counts per color proportional to grain share (at least 1-2 per active color)
	var quotas: Dictionary = {}
	var assigned_n: int = 0
	for cid: int in ordered_colors:
		var share: int = maxi(1, int(round(float(target_vehicles) * (float(counts[cid]) / float(total_grains)))))
		quotas[cid] = share
		assigned_n += share
	while assigned_n > target_vehicles:
		var best_c: int = ordered_colors[0]
		var best_q: int = 0
		for cid: int in ordered_colors:
			if int(quotas[cid]) > best_q and int(quotas[cid]) > 1:
				best_q = int(quotas[cid])
				best_c = cid
		if best_q <= 1:
			break
		quotas[best_c] = int(quotas[best_c]) - 1
		assigned_n -= 1
	while assigned_n < target_vehicles:
		var cid_add: int = ordered_colors[assigned_n % ordered_colors.size()]
		quotas[cid_add] = int(quotas[cid_add]) + 1
		assigned_n += 1

	# 2. Build vehicle roster with varied Small Car / Minibus / Long Bus classes
	var roster: Array[Dictionary] = []
	var color_rank: Dictionary = {}
	for r_i: int in range(ordered_colors.size()):
		color_rank[ordered_colors[r_i]] = r_i

	for cid: int in ordered_colors:
		var q: int = int(quotas[cid])
		for k: int in range(q):
			var vtype: VehicleSpec.VehicleType = VehicleSpec.VehicleType.SMALL_CAR
			if q >= 3 and k == 0:
				vtype = VehicleSpec.VehicleType.LONG_BUS
			elif q >= 2 and k <= 1:
				vtype = VehicleSpec.VehicleType.MINIBUS if (rng.randf() < 0.65) else VehicleSpec.VehicleType.LONG_BUS
			else:
				vtype = VehicleSpec.VehicleType.SMALL_CAR if (rng.randf() < 0.60) else VehicleSpec.VehicleType.MINIBUS
			roster.append({
				"color": cid,
				"type": vtype,
				"rank": int(color_rank[cid]),
				"seq": k + 1,
			})

	# Place Long Buses first so they form strong structural dividers, then Minibuses, then Small Cars
	roster.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ta: int = int(a["type"])
		var tb: int = int(b["type"])
		if ta != tb:
			return ta > tb
		return int(a["rank"]) < int(b["rank"])
	)

	var placed_dicts: Array[Dictionary] = []
	var placed_specs: Array[VehicleSpec] = []

	# Candidate anchor slots selected by spatial layout archetype (5 distinct topologies for genuine puzzle variety!)
	var zones: Array[Dictionary] = _get_archetype_zones(archetype, allow_diagonals)

	# Shuffle zone order deterministically for layout variety
	for i: int in range(zones.size() - 1, 0, -1):
		var j: int = rng.randi() % (i + 1)
		var tmp: Dictionary = zones[i]
		zones[i] = zones[j]
		zones[j] = tmp

	var used_zones: Dictionary = {}
	var v_counter: int = 1
	for item: Dictionary in roster:
		var vtype: VehicleSpec.VehicleType = int(item["type"]) as VehicleSpec.VehicleType
		var vcol: int = int(item["color"])
		var placed_ok: bool = false

		for z_i: int in range(zones.size()):
			if used_zones.has(z_i):
				continue
			var zdef: Dictionary = zones[z_i]
			var base_pos: Vector2 = Vector2(
				float(zdef["x"]) + rng.randf_range(-0.18, 0.18),
				float(zdef["z"]) + rng.randf_range(-0.14, 0.14)
			)
			var dirs: Array = zdef["dirs"]
			var d_key: String = str(dirs[rng.randi() % dirs.size()])
			var vid: String = "%s_c%d_%02d" % [id_prefix, vcol, v_counter]

			var cand_spec: VehicleSpec = VehicleSpec.new(
				vid,
				vtype,
				vcol,
				base_pos,
				VehicleSpec.dir_from_key(d_key),
				"",
				100
			)

			var collides: bool = false
			for existing: VehicleSpec in placed_specs:
				if VehicleBlocker.obbs_overlap_static(cand_spec, existing, -0.18):
					collides = true
					break
			if collides:
				continue

			# Ensure we don't accidentally create a mutual 2-cycle deadlock between two vehicles!
			var test_list: Array[VehicleSpec] = placed_specs.duplicate()
			test_list.append(cand_spec)
			if _has_mutual_lock_cycle(test_list):
				continue

			placed_specs.append(cand_spec)
			placed_dicts.append({
				"id": vid,
				"type": int(vtype),
				"color": vcol,
				"pos": Vector2(snappedf(base_pos.x, 0.05), snappedf(base_pos.y, 0.05)),
				"dir": VehicleSpec.dir_from_key(d_key),
				"dir_key": d_key,
				"capacity": 100,
			})
			used_zones[z_i] = true
			v_counter += 1
			placed_ok = true
			break

		if not placed_ok:
			# Fallback: downgrade to Small Car and retry any remaining open zone
			for z_i: int in range(zones.size()):
				if used_zones.has(z_i):
					continue
				var zdef2: Dictionary = zones[z_i]
				var base_pos2: Vector2 = Vector2(float(zdef2["x"]), float(zdef2["z"]))
				var dirs2: Array = zdef2["dirs"]
				var d_key2: String = str(dirs2[0])
				var vid2: String = "%s_c%d_%02d" % [id_prefix, vcol, v_counter]
				var cand2: VehicleSpec = VehicleSpec.new(vid2, VehicleSpec.VehicleType.SMALL_CAR, vcol, base_pos2, VehicleSpec.dir_from_key(d_key2), "", 100)
				var col2: bool = false
				for existing2: VehicleSpec in placed_specs:
					if VehicleBlocker.obbs_overlap_static(cand2, existing2, -0.16):
						col2 = true
						break
				if col2:
					continue
				var test_list2: Array[VehicleSpec] = placed_specs.duplicate()
				test_list2.append(cand2)
				if _has_mutual_lock_cycle(test_list2):
					continue
				placed_specs.append(cand2)
				placed_dicts.append({
					"id": vid2,
					"type": int(VehicleSpec.VehicleType.SMALL_CAR),
					"color": vcol,
					"pos": Vector2(snappedf(base_pos2.x, 0.05), snappedf(base_pos2.y, 0.05)),
					"dir": VehicleSpec.dir_from_key(d_key2),
					"dir_key": d_key2,
					"capacity": 100,
				})
				used_zones[z_i] = true
				v_counter += 1
				break

	return placed_dicts


static func _get_archetype_zones(archetype: String, allow_diagonals: bool) -> Array[Dictionary]:
	match archetype:
		"diagonal_diamond":
			return [
				{"x": 0.0, "z": -2.2, "dirs": ["E", "W"]},
				{"x": -4.6, "z": -1.2, "dirs": ["NW", "W"] if allow_diagonals else ["W", "N"]},
				{"x": 4.6, "z": -1.2, "dirs": ["NE", "E"] if allow_diagonals else ["E", "N"]},
				{"x": -2.4, "z": 0.2, "dirs": ["NW", "N"] if allow_diagonals else ["N", "W"]},
				{"x": 2.4, "z": 0.2, "dirs": ["NE", "N"] if allow_diagonals else ["N", "E"]},
				{"x": -5.0, "z": 1.8, "dirs": ["W", "NW"] if allow_diagonals else ["W"]},
				{"x": 0.0, "z": 1.8, "dirs": ["N", "W", "E"]},
				{"x": 5.0, "z": 1.8, "dirs": ["E", "NE"] if allow_diagonals else ["E"]},
				{"x": -2.6, "z": 3.3, "dirs": ["SW", "W", "N"] if allow_diagonals else ["W", "N"]},
				{"x": 2.6, "z": 3.3, "dirs": ["SE", "E", "N"] if allow_diagonals else ["E", "N"]},
				{"x": -4.9, "z": 4.9, "dirs": ["SW", "S"] if allow_diagonals else ["S", "W"]},
				{"x": 0.0, "z": 4.8, "dirs": ["S", "N", "E"]},
				{"x": 4.9, "z": 4.9, "dirs": ["SE", "S"] if allow_diagonals else ["S", "E"]},
				{"x": -2.4, "z": 6.8, "dirs": ["SW", "S", "W"] if allow_diagonals else ["S", "W"]},
				{"x": 2.4, "z": 6.8, "dirs": ["SE", "S", "E"] if allow_diagonals else ["S", "E"]},
				{"x": 0.0, "z": 8.4, "dirs": ["W", "E", "S"]},
				{"x": -4.2, "z": 7.6, "dirs": ["SW", "W"] if allow_diagonals else ["W", "S"]},
				{"x": 4.2, "z": 7.6, "dirs": ["SE", "E"] if allow_diagonals else ["E", "S"]},
				{"x": -3.2, "z": -1.8, "dirs": ["W", "NW"] if allow_diagonals else ["W"]},
				{"x": 3.2, "z": -1.8, "dirs": ["E", "NE"] if allow_diagonals else ["E"]},
				{"x": -1.2, "z": 2.4, "dirs": ["N", "S"]},
				{"x": 1.2, "z": 2.4, "dirs": ["N", "S"]},
				{"x": -3.6, "z": 5.8, "dirs": ["W", "S"]},
				{"x": 3.6, "z": 5.8, "dirs": ["E", "S"]},
				{"x": -5.2, "z": 3.5, "dirs": ["W", "SW"] if allow_diagonals else ["W"]},
				{"x": 5.2, "z": 3.5, "dirs": ["E", "SE"] if allow_diagonals else ["E"]},
			]
		"courtyard_lock":
			return [
				{"x": -2.6, "z": -2.2, "dirs": ["W"]},
				{"x": 2.6, "z": -2.2, "dirs": ["E"]},
				{"x": -5.2, "z": 0.2, "dirs": ["N", "W"]},
				{"x": -5.2, "z": 3.6, "dirs": ["S", "W"]},
				{"x": 5.2, "z": 0.2, "dirs": ["N", "E"]},
				{"x": 5.2, "z": 3.6, "dirs": ["S", "E"]},
				{"x": -2.6, "z": 7.0, "dirs": ["W", "S"]},
				{"x": 2.6, "z": 7.0, "dirs": ["E", "S"]},
				{"x": -2.5, "z": 0.2, "dirs": ["N", "W"]},
				{"x": 0.0, "z": 0.2, "dirs": ["N", "E"]},
				{"x": 2.5, "z": 0.2, "dirs": ["N", "E"]},
				{"x": -2.5, "z": 2.5, "dirs": ["W", "N", "E"]},
				{"x": 0.0, "z": 2.5, "dirs": ["E", "W", "S"]},
				{"x": 2.5, "z": 2.5, "dirs": ["E", "S"]},
				{"x": -2.5, "z": 4.8, "dirs": ["S", "W", "N"]},
				{"x": 0.0, "z": 4.8, "dirs": ["S", "N"]},
				{"x": 2.5, "z": 4.8, "dirs": ["S", "E", "N"]},
				{"x": -5.2, "z": 6.6, "dirs": ["SW", "S"] if allow_diagonals else ["S", "W"]},
				{"x": 5.2, "z": 6.6, "dirs": ["SE", "S"] if allow_diagonals else ["S", "E"]},
				{"x": 0.0, "z": 7.4, "dirs": ["S", "W", "E"]},
				{"x": -4.0, "z": -1.4, "dirs": ["NW", "W"] if allow_diagonals else ["W"]},
				{"x": 4.0, "z": -1.4, "dirs": ["NE", "E"] if allow_diagonals else ["E"]},
				{"x": -1.3, "z": 1.3, "dirs": ["N", "W"]},
				{"x": 1.3, "z": 1.3, "dirs": ["N", "E"]},
				{"x": -1.3, "z": 3.7, "dirs": ["S", "W"]},
				{"x": 1.3, "z": 3.7, "dirs": ["S", "E"]},
			]
		"twin_artery":
			return [
				{"x": -3.2, "z": -2.2, "dirs": ["W", "E"]},
				{"x": 3.2, "z": -2.2, "dirs": ["E", "W"]},
				{"x": -4.8, "z": 0.0, "dirs": ["N", "NW"] if allow_diagonals else ["N", "W"]},
				{"x": -1.6, "z": 0.0, "dirs": ["N", "W"]},
				{"x": 1.6, "z": 0.0, "dirs": ["N", "E"]},
				{"x": 4.8, "z": 0.0, "dirs": ["N", "NE"] if allow_diagonals else ["N", "E"]},
				{"x": -3.4, "z": 2.2, "dirs": ["W", "E"]},
				{"x": 3.4, "z": 2.2, "dirs": ["E", "W"]},
				{"x": 0.0, "z": 2.2, "dirs": ["N", "S"]},
				{"x": -4.8, "z": 4.4, "dirs": ["W", "SW", "S"] if allow_diagonals else ["W", "S"]},
				{"x": -1.6, "z": 4.4, "dirs": ["N", "S"]},
				{"x": 1.6, "z": 4.4, "dirs": ["N", "S"]},
				{"x": 4.8, "z": 4.4, "dirs": ["E", "SE", "S"] if allow_diagonals else ["E", "S"]},
				{"x": -3.2, "z": 6.8, "dirs": ["W", "S"]},
				{"x": 0.0, "z": 6.8, "dirs": ["S", "W", "E"]},
				{"x": 3.2, "z": 6.8, "dirs": ["E", "S"]},
				{"x": -4.8, "z": 8.4, "dirs": ["SW", "S"] if allow_diagonals else ["S"]},
				{"x": -1.6, "z": 8.4, "dirs": ["S", "W"]},
				{"x": 1.6, "z": 8.4, "dirs": ["S", "E"]},
				{"x": 4.8, "z": 8.4, "dirs": ["SE", "S"] if allow_diagonals else ["S"]},
				{"x": -3.2, "z": 1.1, "dirs": ["W", "N"]},
				{"x": 3.2, "z": 1.1, "dirs": ["E", "N"]},
				{"x": -3.2, "z": 5.5, "dirs": ["W", "S"]},
				{"x": 3.2, "z": 5.5, "dirs": ["E", "S"]},
				{"x": 0.0, "z": -1.2, "dirs": ["E", "W"]},
				{"x": 0.0, "z": 5.6, "dirs": ["S", "N"]},
			]
		"layered_fortress":
			return [
				{"x": -2.8, "z": -2.2, "dirs": ["W"]},
				{"x": 2.8, "z": -2.2, "dirs": ["E"]},
				{"x": -5.6, "z": 0.2, "dirs": ["NW", "W"] if allow_diagonals else ["W", "N"]},
				{"x": -3.0, "z": 0.2, "dirs": ["N"]},
				{"x": -0.6, "z": 0.2, "dirs": ["N", "W"]},
				{"x": 1.8, "z": 0.2, "dirs": ["N", "E"]},
				{"x": 4.8, "z": 0.2, "dirs": ["NE", "E"] if allow_diagonals else ["E", "N"]},
				{"x": -5.4, "z": 2.6, "dirs": ["W"]},
				{"x": -1.6, "z": 2.6, "dirs": ["W", "E"]},
				{"x": 2.4, "z": 2.6, "dirs": ["E", "W"]},
				{"x": 5.6, "z": 2.6, "dirs": ["E"]},
				{"x": -5.6, "z": 5.0, "dirs": ["SW", "W"] if allow_diagonals else ["W", "S"]},
				{"x": -3.0, "z": 5.0, "dirs": ["N", "S"]},
				{"x": -0.6, "z": 5.0, "dirs": ["N", "S"]},
				{"x": 1.8, "z": 5.0, "dirs": ["N", "S"]},
				{"x": 4.8, "z": 5.0, "dirs": ["SE", "E"] if allow_diagonals else ["E", "S"]},
				{"x": -4.6, "z": 7.6, "dirs": ["S", "SW"] if allow_diagonals else ["S"]},
				{"x": -1.8, "z": 7.6, "dirs": ["S", "W"]},
				{"x": 1.0, "z": 7.6, "dirs": ["S", "E"]},
				{"x": 3.8, "z": 7.6, "dirs": ["S", "SE"] if allow_diagonals else ["S"]},
				{"x": -5.4, "z": 9.4, "dirs": ["W", "S"]},
				{"x": -2.0, "z": 9.4, "dirs": ["S", "W"]},
				{"x": 1.8, "z": 9.4, "dirs": ["S", "E"]},
				{"x": 5.2, "z": 9.4, "dirs": ["E", "S"]},
				{"x": -4.2, "z": 1.4, "dirs": ["W", "N"]},
				{"x": 3.6, "z": 1.4, "dirs": ["E", "N"]},
				{"x": -4.2, "z": 6.3, "dirs": ["W", "S"]},
				{"x": 3.6, "z": 6.3, "dirs": ["E", "S"]},
			]
		_:
			return [
				{"x": -2.4, "z": -2.2, "dirs": ["W", "E"]},
				{"x": 2.4, "z": -2.2, "dirs": ["E", "W"]},
				{"x": -4.9, "z": 0.1, "dirs": ["NW", "W", "N"] if allow_diagonals else ["W", "N"]},
				{"x": -2.4, "z": 0.2, "dirs": ["N", "W"]},
				{"x": 0.0, "z": 0.1, "dirs": ["N", "E", "W"]},
				{"x": 2.4, "z": 0.2, "dirs": ["N", "E"]},
				{"x": 4.9, "z": 0.1, "dirs": ["NE", "E", "N"] if allow_diagonals else ["E", "N"]},
				{"x": -4.8, "z": 2.4, "dirs": ["W", "SW", "N"] if allow_diagonals else ["W", "N"]},
				{"x": -2.2, "z": 2.4, "dirs": ["E", "W", "N"]},
				{"x": 0.4, "z": 2.4, "dirs": ["W", "E", "N"]},
				{"x": 2.6, "z": 2.4, "dirs": ["N", "E", "S"]},
				{"x": 4.9, "z": 2.4, "dirs": ["E", "SE", "S"] if allow_diagonals else ["E", "S"]},
				{"x": -4.7, "z": 4.7, "dirs": ["SW", "W", "S"] if allow_diagonals else ["W", "S"]},
				{"x": -2.3, "z": 4.7, "dirs": ["N", "S", "W"]},
				{"x": 0.0, "z": 4.7, "dirs": ["N", "S", "E"]},
				{"x": 2.3, "z": 4.7, "dirs": ["N", "S", "E"]},
				{"x": 4.7, "z": 4.7, "dirs": ["SE", "E", "S"] if allow_diagonals else ["E", "S"]},
				{"x": -3.2, "z": 6.9, "dirs": ["W", "S", "SW"] if allow_diagonals else ["W", "S"]},
				{"x": 0.0, "z": 6.9, "dirs": ["S", "W", "E"]},
				{"x": 3.2, "z": 6.9, "dirs": ["E", "S", "SE"] if allow_diagonals else ["E", "S"]},
				{"x": -5.0, "z": -1.4, "dirs": ["NW", "W"] if allow_diagonals else ["W"]},
				{"x": 5.0, "z": -1.4, "dirs": ["NE", "E"] if allow_diagonals else ["E"]},
				{"x": -3.6, "z": 1.3, "dirs": ["W", "N"]},
				{"x": 3.6, "z": 1.3, "dirs": ["E", "N"]},
				{"x": -3.6, "z": 3.6, "dirs": ["W", "S"]},
				{"x": 3.6, "z": 3.6, "dirs": ["E", "S"]},
				{"x": -1.2, "z": 3.6, "dirs": ["N", "S"]},
				{"x": 1.2, "z": 3.6, "dirs": ["N", "S"]},
			]


static func _has_mutual_lock_cycle(specs: Array[VehicleSpec]) -> bool:
	## Detects static blocking cycles (A blocks B ... blocks A) by peeling all unblocked vehicles.
	## If any vehicles remain after iterative peeling, a geometric lock cycle exists!
	var remaining: Array[VehicleSpec] = specs.duplicate()
	while not remaining.is_empty():
		var removed_any: bool = false
		for i: int in range(remaining.size() - 1, -1, -1):
			if VehicleBlocker.can_exit(remaining[i], remaining, 18.0, 0.0):
				remaining.remove_at(i)
				removed_any = true
		if not removed_any:
			return true
	return false


static func calibrate_exact_capacities(vehicles: Array[Dictionary], sim: SandSimulation) -> void:
	## Distributes exact artwork grain counts per color across the level's vehicles by class weight.
	for cid: int in LevelSchema.VALID_COLOR_IDS:
		var target_grains: int = sim.count_color_exact(cid)
		var group: Array[Dictionary] = []
		var weight_sum: float = 0.0
		for v: Dictionary in vehicles:
			if int(v["color"]) == cid:
				group.append(v)
				var tmp: VehicleSpec = VehicleSpec.new("w", int(v["type"]) as VehicleSpec.VehicleType)
				weight_sum += tmp.get_capacity_weight()
		if group.is_empty() or target_grains <= 0:
			continue
		var assigned_sum: int = 0
		for i: int in range(group.size()):
			var v: Dictionary = group[i]
			if i == group.size() - 1:
				v["capacity"] = maxi(1, target_grains - assigned_sum)
			else:
				var tmp: VehicleSpec = VehicleSpec.new("w", int(v["type"]) as VehicleSpec.VehicleType)
				var share: int = maxi(1, int(round(float(target_grains) * (tmp.get_capacity_weight() / weight_sum))))
				var max_allowed: int = target_grains - assigned_sum - (group.size() - 1 - i)
				share = clampi(share, 1, maxi(1, max_allowed))
				v["capacity"] = share
				assigned_sum += share


static func export_metrics_json(rows: Array[Dictionary], path: String) -> bool:
	var dir_path: String = path.get_base_dir()
	if dir_path != "":
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir_path))
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify({"schema_version": LevelSchema.SCHEMA_VERSION, "levels": rows}, "\t"))
	f.close()
	return true


static func export_metrics_csv(rows: Array[Dictionary], path: String) -> bool:
	var dir_path: String = path.get_base_dir()
	if dir_path != "":
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir_path))
	var headers: Array[String] = [
		"level_index", "level_id", "display_name", "destination_id",
		"valid", "solver_status", "solver_nodes", "solver_ms", "real_collisions",
		"difficulty_tier", "difficulty_score", "vehicle_count", "orientation_count",
		"diagonal_ratio", "dependency_edges", "max_dependency_depth",
		"peak_station_pressure", "avg_station_pressure", "color_anticipation_ratio",
		"avg_legal_branching", "random_win_rate", "heuristic_win_rate", "trap_gap"
	]
	var lines: PackedStringArray = PackedStringArray()
	lines.append(",".join(headers))
	for r: Dictionary in rows:
		var vals: PackedStringArray = PackedStringArray()
		for h: String in headers:
			var raw: String = str(r.get(h, ""))
			if raw.contains(",") or raw.contains("\""):
				raw = "\"%s\"" % raw.replace("\"", "\"\"")
			vals.append(raw)
		lines.append(",".join(vals))
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string("\n".join(lines) + "\n")
	f.close()
	return true
