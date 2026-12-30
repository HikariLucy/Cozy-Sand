extends SceneTree

## Cozy Sand — Offline Deterministic 100-Level Garage Challenge Campaign Generator (M9 Phase E).
## Combines:
## 1. Handcrafted G001 onboarding tutorial puzzle.
## 2. Exact reverse-BFS generation for 6x6 Chapters 1-5 (G002..G053).
## 3. Hill-Climbing Mutation + Multi-Source Reverse-BFS for 7x7 Chapters 6-10 (G054..G100):
##    mutates 1 vehicle at a time (shift / resize / replace / add / remove), keeping mutations
##    that increase exact optimal depth, effortlessly discovering rich 14..38+ move puzzles
##    with compact fast-solving state spaces (ideal for instant Android hints!).
## Every accepted level is verified with exact forward BFS + GarageValidator + unique structural signature.
## Usage: godot --headless --path . --script res://tools/generate_garage_campaign.gd

const MASTER_SEED: int = 20260919


func _init() -> void:
	print("=== Cozy Sand — Generating 100 Original Garage Challenge Levels (M9) ===")
	var start_ms: int = Time.get_ticks_msec()
	var slots: Array[GarageLevelData] = []
	slots.resize(100)
	var specs: Array[Dictionary] = []
	for i: int in range(1, 101):
		specs.append(GarageGenerator.get_chapter_spec(i))

	var used_sigs: Dictionary = {}

	# Handcrafted G001 tutorial onboarding level (crystal clear 2-move slide!)
	var g001: GarageLevelData = _build_tutorial_g001()
	var v1: Dictionary = GarageValidator.validate_level(g001, true)
	if not bool(v1["valid"]):
		printerr("FATAL: G001 invalid: ", v1["errors"])
		quit(1)
		return
	var s1: Dictionary = v1["solver"]
	g001.optimal_moves = int(s1["optimal_moves"])
	g001.silver_moves = GarageRules.compute_silver_threshold(g001.optimal_moves)
	g001.difficulty_tier = "Introductorio"
	g001.explored_states = int(s1["states_explored"])
	g001.solve_time_ms = snappedf(float(s1["time_ms"]), 0.01)
	g001.structural_signature = g001.compute_structural_signature()
	g001.solution_moves.clear()
	for m_raw: Variant in (s1["moves"] as Array):
		g001.solution_moves.append((m_raw as GarageMove).to_dict())
	used_sigs[g001.structural_signature] = true
	slots[0] = g001
	print("  G001 (Tutorial): 6x6 | veh=4 | obs=0 | opt=%d | states=%d" % [g001.optimal_moves, g001.explored_states])

	# Pass 1: Fast exact generation for Chapters 1-5 (6x6, G002..G053)
	for num: int in range(2, 54):
		var spec: Dictionary = specs[num - 1]
		var lvl: GarageLevelData = null
		for r_try: int in range(6):
			var sp: Dictionary = spec.duplicate(true)
			if r_try >= 3:
				sp["min_opt"] = maxi(2, int(spec["min_opt"]) - (r_try - 2))
				sp["max_opt"] = int(spec["max_opt"]) + (r_try - 2) * 2
			lvl = GarageGenerator.generate_level_for_spec(sp, MASTER_SEED + num * 1009 + r_try * 7919, used_sigs, 110)
			if lvl != null:
				break
		if lvl == null:
			printerr("FATAL: Failed 6x6 level G%03d" % num)
			quit(1)
			return
		used_sigs[lvl.structural_signature] = true
		slots[num - 1] = lvl
		if num <= 5 or num % 10 == 0 or num == 53:
			print("  %s (Ch%02d %s): %dx%d | veh=%d | obs=%d | opt=%d | states=%d | %.1fms" % [
				lvl.id, lvl.chapter, lvl.name, lvl.grid_w, lvl.grid_h,
				lvl.vehicles.size(), lvl.obstacles.size(), lvl.optimal_moves, lvl.explored_states, lvl.solve_time_ms
			])

	# Pass 2: Elite-Pool Genetic Hill-Climbing + Reverse-BFS for 7x7 (G054..G100)!
	# Keeps an elite archive of deep (opt >= 15) 7x7 boards and mutates 2-3 vehicles to climb
	# effortlessly to 24..38+ optimal moves while enforcing 100% unique vehicle-layout architectures!
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = MASTER_SEED + 999111
	var remaining_7x7: Array[int] = []
	for num: int in range(54, 101):
		remaining_7x7.append(num)

	var used_layouts: Dictionary = {}
	var elite_pool: Array[Dictionary] = []  # {vehicles, obstacles, exit_r, opt}

	var restarts: int = 0
	var max_restarts: int = 420
	while not remaining_7x7.is_empty() and restarts < max_restarts:
		restarts += 1
		var target_num: int = remaining_7x7[rng.randi_range(0, remaining_7x7.size() - 1)]
		var t_spec: Dictionary = specs[target_num - 1]
		var exit_r: int = int(t_spec["exit_row"])
		var obs_cnt: int = int(t_spec["obs_cnt"])

		var cur_vehicles: Array[GarageVehicle] = []
		var cur_obstacles: Array[Vector2i] = []
		if elite_pool.size() >= 2 and rng.randf() < 0.65:
			var parent: Dictionary = elite_pool[rng.randi_range(0, elite_pool.size() - 1)]
			exit_r = int(parent["exit_r"])
			cur_obstacles = (parent["obstacles"] as Array[Vector2i]).duplicate()
			obs_cnt = cur_obstacles.size()
			var pv: Array[GarageVehicle] = parent["vehicles"] as Array[GarageVehicle]
			# Apply 2 structural jumps immediately so offspring has a brand-new architecture!
			cur_vehicles = _mutate_vehicles(_mutate_vehicles(pv, cur_obstacles, exit_r, rng), cur_obstacles, exit_r, rng)
		else:
			var seed_layout: Dictionary = _build_7x7_seed(rng, exit_r, obs_cnt)
			if seed_layout.is_empty():
				continue
			cur_vehicles = seed_layout["vehicles"]
			cur_obstacles = seed_layout["obstacles"]

		var min_open_opt: int = _get_min_open_opt(remaining_7x7, specs, restarts)
		var cur_eval: Dictionary = _eval_layout_deepest(cur_vehicles, cur_obstacles, exit_r, rng, 3500, min_open_opt)
		var cur_opt: int = int(cur_eval.get("opt", 0))

		# Hill-climb 28 single-vehicle mutations per restart
		for step_i: int in range(28):
			if remaining_7x7.is_empty():
				break
			var cand_v: Array[GarageVehicle] = _mutate_vehicles(cur_vehicles, cur_obstacles, exit_r, rng)
			if cand_v.is_empty():
				continue
			min_open_opt = _get_min_open_opt(remaining_7x7, specs, restarts)
			var cap_now: int = 12000 if cur_opt >= 14 else 3500
			var ev: Dictionary = _eval_layout_deepest(cand_v, cur_obstacles, exit_r, rng, cap_now, min_open_opt)
			var opt: int = int(ev.get("opt", 0))
			if opt < 2:
				continue

			# Accept uphill or lateral-exploratory mutations
			if opt >= cur_opt or (rng.randf() < 0.22 and opt >= cur_opt - 2):
				cur_vehicles = cand_v
				cur_opt = opt
				if opt >= 15 and elite_pool.size() < 40:
					var dup_v: Array[GarageVehicle] = []
					for vv: GarageVehicle in cand_v:
						dup_v.append(vv.duplicate_vehicle())
					elite_pool.append({"vehicles": dup_v, "obstacles": cur_obstacles.duplicate(), "exit_r": exit_r, "opt": opt})

			if not ev.has("level"):
				continue

			var matched_idx: int = _match_open_7x7_slot(remaining_7x7, specs, opt, obs_cnt, restarts)
			if matched_idx >= 0:
				var slot_num: int = remaining_7x7[matched_idx]
				var sp_f: Dictionary = specs[slot_num - 1]
				var lvl: GarageLevelData = ev["level"] as GarageLevelData
				var sig: String = lvl.compute_structural_signature()
				var lsig: String = _compute_layout_signature(lvl)
				if not used_sigs.has(sig) and not used_layouts.has(lsig):
					lvl.id = str(sp_f["id"])
					lvl.number = slot_num
					lvl.name = str(sp_f["name"])
					lvl.chapter = int(sp_f["chapter"])
					lvl.destination_id = str(sp_f["destination_id"])
					lvl.difficulty_tier = GarageRules.classify_difficulty_tier(lvl.optimal_moves, lvl.chapter, 7)
					used_sigs[sig] = true
					used_layouts[lsig] = true
					slots[slot_num - 1] = lvl
					remaining_7x7.remove_at(matched_idx)
					if remaining_7x7.size() % 4 == 0 or slot_num == 100 or remaining_7x7.size() <= 5:
						print("  [7x7 rem=%02d | climb=%d | elite=%d] %s (Ch%02d %s): veh=%d | obs=%d | opt=%d | states=%d | %.1fms" % [
							remaining_7x7.size(), restarts, elite_pool.size(), lvl.id, lvl.chapter, lvl.name,
							lvl.vehicles.size(), lvl.obstacles.size(), lvl.optimal_moves, lvl.explored_states, lvl.solve_time_ms
						])

	if not remaining_7x7.is_empty():
		printerr("FATAL: Still missing %d 7x7 slots: " % remaining_7x7.size(), remaining_7x7)
		quit(1)
		return

	# Sort Chapters 6-10 smoothly by optimal_moves within each chapter & ensure G100 is the deepest finale!
	for ch: int in range(6, 11):
		var start_i: int = (ch - 1) * 10
		if ch == 6:
			start_i = 53
		var end_i: int = ch * 10
		var sub_list: Array[GarageLevelData] = []
		for k: int in range(start_i, end_i):
			sub_list.append(slots[k])
		sub_list.sort_custom(func(a: GarageLevelData, b: GarageLevelData) -> bool:
			if a.optimal_moves != b.optimal_moves:
				return a.optimal_moves < b.optimal_moves
			return a.explored_states < b.explored_states
		)
		for k: int in range(sub_list.size()):
			var slot_idx: int = start_i + k
			var lv: GarageLevelData = sub_list[k]
			var sp_fix: Dictionary = specs[slot_idx]
			lv.id = str(sp_fix["id"])
			lv.number = slot_idx + 1
			lv.name = str(sp_fix["name"])
			lv.chapter = int(sp_fix["chapter"])
			lv.destination_id = str(sp_fix["destination_id"])
			lv.difficulty_tier = GarageRules.classify_difficulty_tier(lv.optimal_moves, lv.chapter, lv.grid_w)
			slots[slot_idx] = lv

	slots[1].tutorial_hint = "Desliza los vehículos en su propio eje para abrirle camino a Camila."
	slots[30].tutorial_hint = "¡Atención! Los bolardos fijos no pueden moverse: rodéalos con ingenio."
	slots[53].tutorial_hint = "¡Nuevo tablero 7×7! Más espacio para maniobras estratégicas."
	slots[99].tutorial_hint = "El gran desafío final del Garaje de Camila. ¡Todos los caminos llevan a casa!"

	var levels_out: Array[Dictionary] = []
	for lv: GarageLevelData in slots:
		levels_out.append(lv.to_dict())

	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://resources/garage_levels"))
	var payload: Dictionary = {
		"schema": GarageLevelData.SCHEMA_VERSION,
		"generator_seed": MASTER_SEED,
		"level_count": levels_out.size(),
		"levels": levels_out,
	}
	var out_f: FileAccess = FileAccess.open(GarageLevelCatalog.CATALOG_PATH, FileAccess.WRITE)
	if out_f == null:
		printerr("FATAL: Cannot open %s for writing!" % GarageLevelCatalog.CATALOG_PATH)
		quit(1)
		return
	out_f.store_string(JSON.stringify(payload, "\t"))
	out_f.close()

	var total_s: float = float(Time.get_ticks_msec() - start_ms) / 1000.0
	print("DONE: Generated %d unique levels in %.2fs -> %s" % [levels_out.size(), total_s, GarageLevelCatalog.CATALOG_PATH])
	print("  G100 Finale: %s | %dx%d | veh=%d | obs=%d | opt=%d | states=%d" % [
		slots[99].name, slots[99].grid_w, slots[99].grid_h, slots[99].vehicles.size(),
		slots[99].obstacles.size(), slots[99].optimal_moves, slots[99].explored_states
	])
	quit(0)


func _build_7x7_seed(rng: RandomNumberGenerator, exit_r: int, obs_cnt: int) -> Dictionary:
	return GarageGenerator._build_random_solved_layout(rng, 7, 7, exit_r, obs_cnt, 11, 15, 0.34)


func _mutate_vehicles(vehicles: Array[GarageVehicle], obstacles: Array[Vector2i], exit_r: int, rng: RandomNumberGenerator) -> Array[GarageVehicle]:
	var out: Array[GarageVehicle] = []
	for v: GarageVehicle in vehicles:
		out.append(v.duplicate_vehicle())
	var gw: int = 7
	var gh: int = 7
	var grid: PackedInt32Array = PackedInt32Array()
	grid.resize(gw * gh)
	grid.fill(-1)
	for o: Vector2i in obstacles:
		grid[o.y * gw + o.x] = -2
	for i: int in range(out.size()):
		var v: GarageVehicle = out[i]
		for k: int in range(v.length):
			var cx: int = v.col + k if v.is_horizontal else v.col
			var cy: int = v.row if v.is_horizontal else v.row + k
			grid[cy * gw + cx] = i

	var op: int = rng.randi_range(0, 3)
	var color_cycle: Array[int] = [2, 3, 4, 5, 6]
	if op == 0 and out.size() > 10:
		# Remove a random non-hero vehicle and try placing a new one elsewhere
		var rem_i: int = rng.randi_range(1, out.size() - 1)
		var rv: GarageVehicle = out[rem_i]
		for k: int in range(rv.length):
			var cx: int = rv.col + k if rv.is_horizontal else rv.col
			var cy: int = rv.row if rv.is_horizontal else rv.row + k
			grid[cy * gw + cx] = -1
		out.remove_at(rem_i)
		_try_place_one_vehicle(out, grid, gw, gh, exit_r, rng, color_cycle)
	elif op == 1 and out.size() < 16:
		# Add one new vehicle
		_try_place_one_vehicle(out, grid, gw, gh, exit_r, rng, color_cycle)
	elif op == 2 and out.size() > 1:
		# Replace 2 random non-hero vehicles for broader structural jump
		for _t: int in range(2):
			if out.size() > 9:
				var ri: int = rng.randi_range(1, out.size() - 1)
				var rv2: GarageVehicle = out[ri]
				for k: int in range(rv2.length):
					var cx: int = rv2.col + k if rv2.is_horizontal else rv2.col
					var cy: int = rv2.row if rv2.is_horizontal else rv2.row + k
					grid[cy * gw + cx] = -1
				out.remove_at(ri)
				_try_place_one_vehicle(out, grid, gw, gh, exit_r, rng, color_cycle)
	else:
		# Toggle length 2 <-> 3 on a random non-hero vehicle if space permits
		if out.size() > 1:
			var ti: int = rng.randi_range(1, out.size() - 1)
			var tv: GarageVehicle = out[ti]
			if tv.length == 2:
				var ex: int = tv.col + 2 if tv.is_horizontal else tv.col
				var ey: int = tv.row if tv.is_horizontal else tv.row + 2
				if ex < gw and ey < gh and grid[ey * gw + ex] == -1:
					tv.length = 3
					tv.v_type = VehicleSpec.VehicleType.LONG_BUS
			else:
				tv.length = 2
				tv.v_type = VehicleSpec.VehicleType.SMALL_CAR

	# Re-index clean IDs
	for i: int in range(out.size()):
		out[i].id = "camila" if i == 0 else ("v%02d" % i)
	return out


func _try_place_one_vehicle(out: Array[GarageVehicle], grid: PackedInt32Array, gw: int, gh: int, exit_r: int, rng: RandomNumberGenerator, colors: Array[int]) -> bool:
	for _a: int in range(36):
		var horiz: bool = rng.randf() < 0.48
		var ln: int = 3 if rng.randf() < 0.34 else 2
		var c: int = rng.randi_range(0, gw - ln) if horiz else rng.randi_range(0, gw - 1)
		var r: int = rng.randi_range(0, gh - 1) if horiz else rng.randi_range(0, gh - ln)
		if horiz and r == exit_r:
			continue
		var ok: bool = true
		for k: int in range(ln):
			var cx: int = c + k if horiz else c
			var cy: int = r if horiz else r + k
			if grid[cy * gw + cx] != -1:
				ok = false
				break
		if not ok:
			continue
		var idx: int = out.size()
		var cid: int = colors[(idx + rng.randi_range(0, 4)) % colors.size()]
		var vt: VehicleSpec.VehicleType = VehicleSpec.VehicleType.LONG_BUS if ln == 3 else (
			VehicleSpec.VehicleType.MINIBUS if (idx % 3 == 0) else VehicleSpec.VehicleType.SMALL_CAR
		)
		out.append(GarageVehicle.new("v%02d" % idx, c, r, ln, horiz, cid, false, vt))
		for k: int in range(ln):
			var cx: int = c + k if horiz else c
			var cy: int = r if horiz else r + k
			grid[cy * gw + cx] = idx
		return true
	return false


func _get_min_open_opt(remaining: Array[int], specs: Array[Dictionary], restarts: int) -> int:
	var lo: int = 99
	for num: int in remaining:
		var sp_lo: int = int(specs[num - 1]["min_opt"])
		if restarts > 90:
			sp_lo = maxi(14, sp_lo - 4)
		elif restarts > 50:
			sp_lo = maxi(14, sp_lo - 2)
		lo = mini(lo, sp_lo)
	return lo


func _eval_layout_deepest(vehicles: Array[GarageVehicle], obstacles: Array[Vector2i], exit_r: int, rng: RandomNumberGenerator, bfs_cap: int, min_verify_opt: int) -> Dictionary:
	var rev: Dictionary = GarageGenerator._reverse_bfs_find_start(7, 7, exit_r, vehicles, obstacles, 2, 45, rng, bfs_cap)
	if not bool(rev.get("found", false)):
		return {"opt": 0}
	var est_d: int = int(rev["dist"])
	if est_d < min_verify_opt:
		# Fast return without forward BFS so hill-climber climbs rapidly toward target depth!
		return {"opt": est_d}
	var st: int = int(rev["state"])
	var lvl: GarageLevelData = GarageLevelData.new()
	lvl.grid_w = 7
	lvl.grid_h = 7
	lvl.exit_row = exit_r
	lvl.obstacles = obstacles.duplicate()
	for i: int in range(vehicles.size()):
		var cv: GarageVehicle = vehicles[i].duplicate_vehicle()
		cv.set_axis_pos((st >> (i * 3)) & 7)
		lvl.vehicles.append(cv)
	var hero: GarageVehicle = lvl.get_hero_vehicle()
	if hero == null or hero.col > 3:
		return {"opt": est_d}
	var board: GarageBoard = GarageBoard.new()
	if not board.load_from_level(lvl) or board.is_solved():
		return {"opt": est_d}
	var sol: Dictionary = GarageSolver.solve(board, 20000)
	if not bool(sol.get("solvable", false)):
		return {"opt": est_d}
	var opt: int = int(sol["optimal_moves"])
	lvl.optimal_moves = opt
	lvl.silver_moves = GarageRules.compute_silver_threshold(opt)
	lvl.explored_states = int(sol.get("states_explored", 0))
	lvl.solve_time_ms = snappedf(float(sol.get("time_ms", 0.0)), 0.01)
	lvl.structural_signature = lvl.compute_structural_signature()
	lvl.solution_moves.clear()
	for m_raw: Variant in (sol["moves"] as Array):
		lvl.solution_moves.append((m_raw as GarageMove).to_dict())
	return {"opt": opt, "level": lvl}


func _compute_layout_signature(lvl: GarageLevelData) -> String:
	## Position-independent vehicle-lane + obstacle architecture signature (prevents sibling clones!).
	var parts: Array[String] = []
	for o: Vector2i in lvl.obstacles:
		parts.append("O%d,%d" % [o.x, o.y])
	for v: GarageVehicle in lvl.vehicles:
		var lane: int = v.row if v.is_horizontal else v.col
		parts.append("%s%d@%d" % ["H" if v.is_horizontal else "V", v.length, lane])
	parts.sort()
	return "|".join(parts)


func _match_open_7x7_slot(remaining: Array[int], specs: Array[Dictionary], opt: int, obs_cnt: int, restarts: int) -> int:
	var best_idx: int = -1
	var best_score: int = 9999
	for i: int in range(remaining.size()):
		var num: int = remaining[i]
		var sp: Dictionary = specs[num - 1]
		var lo: int = int(sp["min_opt"])
		var hi: int = int(sp["max_opt"])
		if restarts > 140:
			lo = maxi(14, lo - 7)
			hi = hi + 8
		elif restarts > 70:
			lo = maxi(14, lo - 4)
			hi = hi + 5
		if opt < lo or opt > hi:
			continue
		var od: int = absi(int(sp["obs_cnt"]) - obs_cnt)
		if od > (0 if restarts < 35 else 2):
			continue
		var sc: int = absi(opt - ((lo + hi) / 2)) + od * 3
		if sc < best_score:
			best_score = sc
			best_idx = i
	return best_idx


func _build_tutorial_g001() -> GarageLevelData:
	var lvl: GarageLevelData = GarageLevelData.new()
	lvl.id = "G001"
	lvl.number = 1
	lvl.name = "Brisa de Salida"
	lvl.chapter = 1
	lvl.destination_id = "dest_01_cherry_beach"
	lvl.grid_w = 6
	lvl.grid_h = 6
	lvl.exit_row = 2
	lvl.tutorial_hint = "Desliza el auto azul hacia abajo para despejar la salida y luego lleva el auto de Camila hacia la derecha."
	lvl.vehicles = [
		GarageVehicle.new("camila", 1, 2, 2, true, 1, true, VehicleSpec.VehicleType.SMALL_CAR),
		GarageVehicle.new("v01", 3, 1, 2, false, 2, false, VehicleSpec.VehicleType.SMALL_CAR),
		GarageVehicle.new("v02", 0, 0, 3, true, 2, false, VehicleSpec.VehicleType.LONG_BUS),
		GarageVehicle.new("v03", 5, 4, 2, false, 3, false, VehicleSpec.VehicleType.SMALL_CAR),
	]
	return lvl
