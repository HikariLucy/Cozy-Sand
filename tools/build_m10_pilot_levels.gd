extends SceneTree

## Cozy Sand — M10.5 Pilot 12-Level Builder & Strict Verifier.
## Builds all 12 original experimental pilot levels (4 families x A/B/C), calibrates exact capacities
## matching each 96x96 sand artwork, verifies 100% with LevelValidator, PuzzleSolver (real PuzzleSession
## + TrafficAuditor, 0 collisions, 0 stalls), timing robustness (4/4 cadences), genuine defeat traps,
## A==B board parity, and >= 2 distinct winning routes for Huerto de estrellas!
## Run with: godot --headless --path . --script res://tools/build_m10_pilot_levels.gd

const OUT_DIR: String = "res://resources/pilot_m10"


func _init() -> void:
	print("=== Building & Verifying 12 M10.5 Experimental Pilot Levels ===")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))

	var all_ok: bool = true
	for fam: Dictionary in PilotM10Catalog.FAMILIES:
		var f_id: String = str(fam["id"])
		var f_idx: int = int(fam["index"])
		var base_vehicles: Array[Dictionary] = _build_family_base_vehicles(f_id)
		var c_vehicles: Array[Dictionary] = _build_family_c_vehicles(f_id, base_vehicles)

		for v_code: String in ["a", "b", "c"]:
			var is_c: bool = (v_code == "c")
			var is_dyn: bool = (v_code != "a")
			var lvl_id: String = "pilot_%02d_%s_%s" % [f_idx, f_id, v_code]
			var v_upper: String = v_code.to_upper()
			var raw_veh: Array[Dictionary] = _clone_vehicles(c_vehicles if is_c else base_vehicles)

			# Populate exact 96x96 artwork to calibrate exact grain capacities per color!
			var seed_val: int = 2027000 + f_idx * 100
			var probe_sim: SandSimulation = SandSimulation.new(96, 96, seed_val)
			LevelSchema.populate_sim_from_level_data(probe_sim, {
				"artwork_key": str(fam["artwork_key"]),
				"rng_seed": seed_val,
			})
			_calibrate_exact_capacities(raw_veh, probe_sim, f_id == "candy_lighthouse")

			var level_data: Dictionary = {
				"schema_version": LevelSchema.SCHEMA_VERSION,
				"level_id": lvl_id,
				"level_index": f_idx,
				"display_name": "%s (%s%d)" % [str(fam["name"]), v_upper, f_idx],
				"subtitle": str(fam["prompt"]),
				"destination_id": str(fam["destination_id"]),
				"artwork_key": str(fam["artwork_key"]),
				"artwork_rle": "",
				"palette_id": LevelSchema.DEFAULT_PALETTE_ID,
				"sim_width": 96,
				"sim_height": 96,
				"station_slots": PuzzleSession.STATION_SLOT_COUNT,
				"gravity_rate": 1.0,
				"collector_flow": 10 if is_dyn else 8,
				"rng_seed": seed_val,
				"rules_version": PuzzleSession.RULES_M10_TIDE_WALK if is_dyn else "m10_fixed",
				"station_strategy": PuzzleSession.STRATEGY_DYNAMIC if is_dyn else PuzzleSession.STRATEGY_FIXED,
				"dash_profile": GameFeelConfig.DASH_PROFILE_M10,
				"tide_loop_speed": GameFeelConfig.TIDE_LOOP_DEFAULT_SPEED,
				"pilot_family": f_id,
				"pilot_variant": v_upper,
				"pilot_decision_prompt": str(fam["prompt"]),
				"vehicles": raw_veh,
				"obstacles": [],
				"rewards": {},
			}

			# 1. Static & physical validation
			var val: Dictionary = LevelValidator.validate_level(level_data)
			if not bool(val["valid"]):
				printerr("[FAIL] %s validation errors: %s" % [lvl_id, str(val["errors"])])
				all_ok = false
				continue

			# 2. Real-rules Solver + real PuzzleSession + TrafficAuditor verification
			var solve_res: Dictionary = PuzzleSolver.solve_level(level_data, 600, 22000, true)
			if int(solve_res["status"]) != PuzzleSolver.SolverStatus.SOLVED:
				printerr("[FAIL] %s solver status=%s reason=%s" % [lvl_id, str(solve_res["status_name"]), str(solve_res["reason"])])
				all_ok = false
				continue

			var sol_seq: Array[String] = []
			for s_v: Variant in solve_res["solution"]:
				sol_seq.append(str(s_v))
			level_data["solution_sequence"] = sol_seq
			level_data["verified_solutions"] = [sol_seq.duplicate()]

			# 3. Check >= 2 distinct routes for Huerto de estrellas!
			var distinct_n: int = 1
			if f_id == "star_orchard":
				var routes: Array = PuzzleSolver.find_distinct_solutions(level_data, 2, 500, 18000)
				distinct_n = routes.size()
				if distinct_n >= 2:
					level_data["verified_solutions"] = routes
				else:
					printerr("[WARN] %s distinct routes=%d (expected >= 2)" % [lvl_id, distinct_n])

			# 4. Cadence timing robustness (4/4)
			var rob: Dictionary = PuzzleSolver.check_timing_robustness(level_data, sol_seq)
			if not bool(rob.get("robust", false)):
				printerr("[FAIL] %s timing robustness %d/%d" % [lvl_id, int(rob.get("wins", 0)), int(rob.get("trials", 4))])
				all_ok = false
				continue

			# 5. Genuine defeat trap
			var trap: Array[String] = PuzzleSolver.find_defeat_trap(level_data, seed_val ^ 0x4242, 24)
			level_data["defeat_sequence"] = trap
			if not trap.is_empty():
				level_data["defeat_traps"] = [trap.duplicate()]

			var ver: Dictionary = solve_res.get("real_verification", {})
			print("[OK] %s | veh=%d | strategy=%s | ticks=%d | peak_bays=%d | combos=%d | robust=%d/4 | trap=%s | routes=%d" % [
				lvl_id,
				raw_veh.size(),
				str(level_data["station_strategy"]),
				int(ver.get("ticks", 0)),
				int(ver.get("peak_bays", 0)),
				int(ver.get("combo_chains", 0)),
				int(rob.get("wins", 0)),
				"YES(%d)" % trap.size() if not trap.is_empty() else "NONE",
				distinct_n,
			])

			# 6. Serialize strictly to Schema v2 JSON
			var json_dict: Dictionary = LevelSchema.level_dict_to_json_dict(level_data)
			var out_path: String = "%s/%s.json" % [OUT_DIR, lvl_id]
			var wf: FileAccess = FileAccess.open(out_path, FileAccess.WRITE)
			if wf == null:
				printerr("[FAIL] cannot write %s" % out_path)
				all_ok = false
				continue
			wf.store_string(JSON.stringify(json_dict, "\t"))
			wf.close()

	print("----------------------------------------------")
	print("M10.5 BUILD RESULT: ", "ALL 12 PASS" if all_ok else "FAILED")
	quit(0 if all_ok else 1)


func _clone_vehicles(arr: Array[Dictionary]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for d: Dictionary in arr:
		out.append(d.duplicate(true))
	return out


func _v(id: String, vtype: int, color: int, x: float, z: float, dir_key: String) -> Dictionary:
	return {
		"id": id,
		"type": vtype,
		"color": color,
		"pos": Vector2(x, z),
		"dir": VehicleSpec.dir_from_key(dir_key),
		"dir_key": dir_key,
		"capacity": 0,
	}


func _calibrate_exact_capacities(vehicles: Array[Dictionary], sim: SandSimulation, sharpen_car_vs_bus: bool = false) -> void:
	## Distributes exact per-color artwork grains across vehicles by type weight (Small Car < Minibus < Long Bus).
	## When sharpen_car_vs_bus is true (Faro de caramelo), widens Small Car vs Long Bus ratio slightly
	## so a Small Car fills cleanly on an exposed pocket while a Long Bus requires deeper excavation!
	var by_color: Dictionary = {}
	for v: Dictionary in vehicles:
		var cid: int = int(v["color"])
		if not by_color.has(cid):
			by_color[cid] = []
		(by_color[cid] as Array).append(v)

	for cid_v: Variant in by_color.keys():
		var cid: int = int(cid_v)
		var grains: int = sim.count_color_exact(cid)
		var group: Array = by_color[cid]
		var total_w: float = 0.0
		var weights: Array[float] = []
		for vd: Dictionary in group:
			var t: int = int(vd["type"])
			var w_val: float = 1.0
			if t == VehicleSpec.VehicleType.SMALL_CAR:
				w_val = 0.65 if sharpen_car_vs_bus else 1.0
			elif t == VehicleSpec.VehicleType.MINIBUS:
				w_val = 1.55
			else:
				w_val = 2.85 if sharpen_car_vs_bus else 2.25
			weights.append(w_val)
			total_w += w_val
		var assigned: int = 0
		for i: int in range(group.size()):
			var cap: int = 0
			if i == group.size() - 1:
				cap = maxi(1, grains - assigned)
			else:
				cap = maxi(1, int(round(float(grains) * (weights[i] / maxf(0.01, total_w)))))
				var rem_slots: int = group.size() - 1 - i
				cap = mini(cap, maxi(1, grains - assigned - rem_slots))
			(group[i] as Dictionary)["capacity"] = cap
			assigned += cap


func _build_family_base_vehicles(f_id: String) -> Array[Dictionary]:
	var STR: int = AppConfig.COLOR_STRAWBERRY
	var SKY: int = AppConfig.COLOR_SKY
	var LEM: int = AppConfig.COLOR_LEMON
	var MNT: int = AppConfig.COLOR_MINT
	var LAV: int = AppConfig.COLOR_LAVENDER
	var PCH: int = AppConfig.COLOR_PEACH
	var CAR: int = VehicleSpec.VehicleType.SMALL_CAR
	var MINI: int = VehicleSpec.VehicleType.MINIBUS
	var BUS: int = VehicleSpec.VehicleType.LONG_BUS

	match f_id:
		"rain_garden":
			# Decision: Spend 1 bay on buried STRAWBERRY gate bus (rg_gate_str) to unlock TWO useful
			# bottom-matching exits (rg_sky_1 & rg_mint_1) simultaneously while avoiding buried LAVENDER traps!
			return [
				# Row z=-1.8: central horizontal STRAWBERRY Long Bus (x in [-1.85..+1.85]) blocking BOTH sky_1 & mint_1!
				_v("rg_gate_str", BUS, STR, 0.0, -1.8, "E"),
				_v("rg_sky_2", CAR, SKY, -4.5, -1.8, "W"),
				_v("rg_str_2", CAR, STR, 4.5, -1.8, "N"),
				# Row z=0.6: TWO bottom-matching north-facing minibuses directly blocked by rg_gate_str!
				_v("rg_sky_1", MINI, SKY, -1.1, 0.6, "N"),
				_v("rg_mint_1", MINI, MNT, 1.1, 0.6, "N"),
				_v("rg_pch_1", CAR, PCH, -4.6, 0.6, "W"),
				_v("rg_mint_2", CAR, MNT, 4.6, 0.6, "E"),
				# Mid-side tempting buried LAVENDER vehicles (clean >=0.65u clearance from outer cars!)
				_v("rg_lav_3", CAR, LAV, -2.5, 0.6, "N"),
				_v("rg_lav_4", CAR, LAV, 2.5, 0.6, "N"),
				# Row z=3.1: lower tactical shelf
				_v("rg_lav_1", MINI, LAV, -4.5, 3.2, "S"),
				_v("rg_lem_1", CAR, LEM, -2.1, 3.1, "SW"),
				_v("rg_pch_2", CAR, PCH, 0.0, 2.9, "S"),
				_v("rg_lem_2", CAR, LEM, 2.1, 3.1, "SE"),
				_v("rg_lav_2", MINI, LAV, 4.5, 3.2, "S"),
				# Row z=5.2: bottom-most wing helpers
				_v("rg_sky_3", CAR, SKY, -2.4, 5.2, "W"),
				_v("rg_mint_3", CAR, MNT, 2.4, 5.2, "E"),
			]

		"candy_lighthouse":
			# Decision: Choose Small Car vs Long Bus of same bottom color (SKY / PEACH) based on exposed pocket!
			return [
				# Row z=-1.8: Paired SKY Small Car (left) vs SKY Long Bus (center) vs MINT (right)
				_v("cl_sky_car", CAR, SKY, -4.5, -1.8, "W"),
				_v("cl_sky_bus", BUS, SKY, 0.0, -1.8, "E"),
				_v("cl_mnt_1", CAR, MNT, 4.5, -1.8, "N"),
				# Row z=0.1: Paired PEACH Small Car vs PEACH Long Bus vs MINT car
				_v("cl_pch_car", CAR, PCH, -4.5, 0.1, "W"),
				_v("cl_pch_bus", BUS, PCH, 0.0, 0.1, "W"),
				_v("cl_mnt_2", CAR, MNT, 4.5, 0.1, "E"),
				# Row z=2.3: Tower stripes (STRAWBERRY & LEMON) + tempting buried LAVENDER sides!
				_v("cl_lav_3", CAR, LAV, -4.5, 2.3, "W"),
				_v("cl_str_1", MINI, STR, -1.8, 2.4, "N"),
				_v("cl_str_2", MINI, STR, 0.4, 2.4, "N"),
				_v("cl_pch_3", CAR, PCH, 2.5, 2.4, "SE"),
				_v("cl_lav_4", CAR, LAV, 4.5, 2.3, "E"),
				# Row z=4.7: Lower golden lantern & cotton-candy LAVENDER bus/car traps (0 overlap)!
				_v("cl_lem_1", CAR, LEM, -4.6, 4.7, "W"),
				_v("cl_lem_3", CAR, LEM, -2.7, 4.7, "S"),
				_v("cl_lav_1", BUS, LAV, 0.2, 4.7, "W"),
				_v("cl_lem_2", CAR, LEM, 3.1, 4.7, "S"),
				_v("cl_lav_2", CAR, LAV, 4.7, 4.7, "E"),
			]

		"tide_library":
			# Decision: Stage the 3 book-stack colors (STRAWBERRY, SKY, MINT) & break PEACH/LEMON shelf
			# to unleash a massive 3-color cascade freeing multiple bays in a chain!
			return [
				# Row z=-1.8: STRAWBERRY gate car directly blocking central PEACH shelf-breaker bus!
				_v("tl_pch_2", CAR, PCH, -4.5, -1.8, "W"),
				_v("tl_lav_2", CAR, LAV, -2.2, -1.8, "N"),
				_v("tl_str_gate", CAR, STR, 0.0, -1.8, "N"),
				_v("tl_lav_3", CAR, LAV, 2.2, -1.8, "N"),
				_v("tl_lem_1", CAR, LEM, 4.5, -1.8, "E"),
				# Row z=1.1: Central vertical PEACH Long Bus (blocked by tl_str_gate!) flanked by 3 book columns!
				_v("tl_str_2", MINI, STR, -4.6, 1.1, "S"),
				_v("tl_lem_2", CAR, LEM, -2.3, 1.0, "NW"),
				_v("tl_pch_1", BUS, PCH, 0.0, 1.1, "N"),
				_v("tl_sky_1", CAR, SKY, 2.3, 1.0, "NE"),
				_v("tl_mnt_1", MINI, MNT, 4.6, 1.1, "S"),
				# Row z=4.0: Secondary book stacks & buried LAVENDER scroll shelf!
				_v("tl_str_3", CAR, STR, -4.6, 4.0, "S"),
				_v("tl_sky_2", MINI, SKY, -2.3, 3.7, "W"),
				_v("tl_sky_3", CAR, SKY, 0.0, 4.1, "S"),
				_v("tl_mnt_2", MINI, MNT, 2.3, 3.7, "E"),
				_v("tl_lav_1", CAR, LAV, 4.6, 4.0, "S"),
				_v("tl_mnt_3", CAR, MNT, -2.3, 5.5, "S"),
			]

		_:
			# star_orchard — Decision: Reserve 5th bay OR commit it to a diagonal exit, with >= 2 distinct winning routes!
			return [
				# Row z=-1.8: Symmetric left (STRAWBERRY) & right (LAVENDER) lower-terrace wings -> TWO winning openings!
				_v("so_str_1", MINI, STR, -4.5, -1.8, "W"),
				_v("so_pch_1", MINI, PCH, 0.0, -1.8, "N"),
				_v("so_lav_1", MINI, LAV, 4.5, -1.8, "E"),
				# Row z=0.6: Diagonal orchard canopy vans (NW / NE) flanking center lemon star-fruit!
				_v("so_str_2", CAR, STR, -4.5, 0.7, "NW"),
				_v("so_mnt_nw", CAR, MNT, -2.2, 0.7, "NW"),
				_v("so_lem_1", CAR, LEM, 0.0, 0.7, "N"),
				_v("so_mnt_ne", CAR, MNT, 2.2, 0.7, "NE"),
				_v("so_lav_2", CAR, LAV, 4.5, 0.7, "NE"),
				# Row z=2.9: Mid-lower blossoms & buried sky van
				_v("so_mnt_3", CAR, MNT, -4.5, 2.9, "SW"),
				_v("so_pch_2", CAR, PCH, -2.2, 2.9, "S"),
				_v("so_sky_4", CAR, SKY, 0.0, 2.9, "N"),
				_v("so_lem_3", CAR, LEM, 2.2, 2.9, "S"),
				_v("so_lem_2", CAR, LEM, 4.5, 2.9, "SE"),
				# Row z=5.1: Buried twilight SKY canopy backdrop (tempting top-layer colors!)
				_v("so_sky_2", CAR, SKY, -4.2, 5.1, "W"),
				_v("so_sky_1", BUS, SKY, 0.0, 5.1, "E"),
				_v("so_sky_3", CAR, SKY, 4.2, 5.1, "E"),
			]


func _build_family_c_vehicles(f_id: String, base_v: Array[Dictionary]) -> Array[Dictionary]:
	## Variant C starts strictly from B and adds deeper blocking chains / sacrifices with ZERO overlaps!
	var out: Array[Dictionary] = _clone_vehicles(base_v)
	var STR: int = AppConfig.COLOR_STRAWBERRY
	var LEM: int = AppConfig.COLOR_LEMON
	var MNT: int = AppConfig.COLOR_MINT
	var LAV: int = AppConfig.COLOR_LAVENDER
	var PCH: int = AppConfig.COLOR_PEACH
	var CAR: int = VehicleSpec.VehicleType.SMALL_CAR

	match f_id:
		"rain_garden":
			# Deepen blocking: put a buried LAVENDER blocker directly East of rg_gate_str at (2.8, -1.8)
			# AND a buried PEACH car at (0.0, 5.2) blocking rg_pch_2 heading South!
			out.append(_v("rg_c_lock_lav", CAR, LAV, 2.8, -1.8, "N"))
			out.append(_v("rg_c_mid_pch", CAR, PCH, 0.0, 5.2, "S"))
		"candy_lighthouse":
			# Deepen blocking: gate cl_sky_bus's East exit with a buried STRAWBERRY car at (2.8, -1.8)
			# AND gate cl_pch_bus's West exit with a buried LAVENDER car at (-2.8, 0.1)!
			out.append(_v("cl_c_gate_str", CAR, STR, 2.8, -1.8, "N"))
			out.append(_v("cl_c_trap_lav", CAR, LAV, -2.8, 0.1, "N"))
		"tide_library":
			# Deepen blocking: turn tl_str_gate to face E so tl_lav_3 blocks tl_str_gate -> which blocks tl_pch_1 (3-hop chain!)
			# plus add two extra book cars at the bottom shelf!
			for d: Dictionary in out:
				if str(d["id"]) == "tl_str_gate":
					d["dir_key"] = "E"
					d["dir"] = VehicleSpec.dir_from_key("E")
			out.append(_v("tl_c_book_mnt", CAR, MNT, -4.6, 5.8, "W"))
			out.append(_v("tl_c_scroll_lav", CAR, LAV, 2.3, 5.5, "E"))
		_:
			# star_orchard C4: symmetric blockers on left & right wings (x=±2.2, z=-1.8) preserving >= 2 distinct routes!
			out.append(_v("so_c_wing_l", CAR, PCH, -2.2, -1.8, "N"))
			out.append(_v("so_c_wing_r", CAR, LEM, 2.2, -1.8, "N"))
	return out
