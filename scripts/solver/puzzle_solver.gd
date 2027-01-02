class_name PuzzleSolver
extends RefCounted

## Real-rules deterministic automated puzzle solver for Cozy Sand (M4.2).
## Evaluates puzzles strictly under real game rules:
## - Exact SAT swept-OBB blocking (VehicleBlocker.can_exit) & full vehicle dimensions/orientations.
## - Exact 5-slot station capacity with real per-vehicle capacities & automatic departure when full.
## - Real SandSimulation gravity, diagonal slides, bottom-accessible selective color extraction (zero tunneling).
## - Lazy-evaluated Deterministic Best-First / A* search with canonical state hashing & deduplication
##   (only clones & drains SandSimulation when a candidate transition is actually popped from the frontier!).
## - Explicit result statuses:
##   * SOLVED: verified end-to-end on a brand-new real PuzzleSession + TrafficAuditor.
##   * UNSOLVABLE: ONLY when a timing-independent mathematical impossibility proof holds
##     (empty/missing vehicles, insufficient color capacity, or geometric lock cycle making
##     required color capacity unreachable under ANY timing or concurrency).
##   * UNKNOWN: search budget exceeded OR abstract sequential model exhausted without a
##     timing-independent impossibility proof (never falsely classifies concurrent-timing levels!).

enum SolverStatus {
	SOLVED = 0,
	UNSOLVABLE = 1,
	UNKNOWN = 2,
}

const STATUS_NAMES: Dictionary = {
	SolverStatus.SOLVED: "SOLVED",
	SolverStatus.UNSOLVABLE: "UNSOLVABLE",
	SolverStatus.UNKNOWN: "UNKNOWN",
}


static func status_to_string(st: SolverStatus) -> String:
	return str(STATUS_NAMES.get(st, "UNKNOWN"))


static func solve_level(
	level_data: Dictionary,
	max_nodes: int = 500,
	max_time_ms: int = 12000,
	verify_real_session: bool = true,
	search_flow_override: int = 64,
	forbidden_openings: Array[String] = []
) -> Dictionary:
	var t_start: int = Time.get_ticks_usec()

	var raw_v: Variant = level_data.get("vehicles", [])
	if not (raw_v is Array) or (raw_v as Array).is_empty():
		return _make_result(SolverStatus.UNSOLVABLE, [], 0, 0, 0, t_start, 0.0, "no_vehicles")

	var is_dynamic: bool = (str(level_data.get("station_strategy", PuzzleSession.STRATEGY_FIXED)) == PuzzleSession.STRATEGY_DYNAMIC)
	var grid_w: int = int(level_data.get("sim_width", 96))
	var grid_h: int = int(level_data.get("sim_height", 96))
	var seed_val: int = int(level_data.get("rng_seed", 2026001))
	var slot_limit: int = int(level_data.get("station_slots", PuzzleSession.STATION_SLOT_COUNT))
	var flow_rate: int = clampi(int(level_data.get("collector_flow", PuzzleSession.DEFAULT_COLLECTOR_FLOW)), 1, 64)
	var search_flow: int = maxi(flow_rate, clampi(search_flow_override, 1, 64))
	var tide_speed: float = clampf(float(level_data.get("tide_loop_speed", GameFeelConfig.TIDE_LOOP_DEFAULT_SPEED)), 5.0, 12.0)

	var init_sim: SandSimulation = SandSimulation.new(grid_w, grid_h, seed_val)
	init_sim.use_dirty_chunks = true
	LevelSchema.populate_sim_from_level_data(init_sim, level_data)
	var init_particles: int = init_sim.count_particles_exact()
	if init_particles <= 0:
		return _make_result(SolverStatus.UNSOLVABLE, [], 0, 0, 0, t_start, 0.0, "empty_artwork")

	var specs: Array[VehicleSpec] = []
	var cap_by_color: PackedInt32Array = PackedInt32Array()
	cap_by_color.resize(8)
	cap_by_color.fill(0)
	for entry: Dictionary in raw_v:
		var sp: VehicleSpec = VehicleSpec.new(
			str(entry["id"]),
			int(entry["type"]) as VehicleSpec.VehicleType,
			int(entry["color"]),
			LevelSchema._parse_vec2(entry["pos"]),
			LevelSchema._parse_vec2(entry.get("dir", VehicleSpec.dir_from_key(str(entry.get("dir_key", "N"))))),
			str(entry.get("name", "")),
			int(entry.get("capacity", 0))
		)
		specs.append(sp)
		if sp.color_id >= 1 and sp.color_id <= 6:
			cap_by_color[sp.color_id] += sp.get_capacity()

	# Mathematical impossibility proof #1 (timing-independent): total vehicle capacity < artwork grains
	for cid: int in range(1, 7):
		if init_sim.count_color_exact(cid) > cap_by_color[cid]:
			return _make_result(SolverStatus.UNSOLVABLE, [], 0, 0, 0, t_start, 0.0, "insufficient_color_capacity:%d" % cid)

	# Compute timing-independent geometric reachability certificate (fixed-point peeling of unblocked vehicles)
	var geo_impossible_reason: String = _check_geometric_reachability_impossibility(specs, init_sim)

	var n_vehicles: int = specs.size()
	var init_parked: PackedInt32Array = PackedInt32Array()
	for i: int in range(n_vehicles):
		init_parked.append(i)

	var root_state: Dictionary = {
		"parked": init_parked,
		"station": [],
		"sim": init_sim,
		"moves": [] as Array[String],
		"peak_bays": 0,
		"tap_seq": 0,
	}

	var visited: Dictionary = {}
	visited[_state_key_for_mode(init_parked, [], init_sim, is_dynamic)] = true

	var open_heap: Array[Dictionary] = []
	var seq_counter: int = 1
	var expanded: int = 0
	var generated: int = 1
	var dedup_hits: int = 0
	var budget_exceeded: bool = false
	var unverified_candidates: int = 0

	# Enqueue initial lazy transitions from root_state
	seq_counter = _enqueue_lazy_children(
		root_state, specs, init_particles, slot_limit, open_heap, seq_counter, forbidden_openings
	)
	generated += open_heap.size()

	while not open_heap.is_empty():
		var search_ms_now: float = float(Time.get_ticks_usec() - t_start) / 1000.0
		if expanded >= max_nodes or search_ms_now >= float(max_time_ms):
			budget_exceeded = true
			break

		var edge: Dictionary = _heap_pop(open_heap)
		var parent: Dictionary = edge["parent"]
		var p_pos: int = int(edge["p_pos"])
		var v_idx: int = int(edge["v_idx"])
		var next_slot: int = int(edge["slot"])
		var accessible_hit: bool = bool(edge["accessible_hit"])

		var cur_sim: SandSimulation = parent["sim"]
		var cur_parked: PackedInt32Array = parent["parked"]
		var cur_station: Array = parent["station"]
		var cur_moves: Array[String] = parent["moves"]
		var next_tap_seq: int = int(parent.get("tap_seq", 0)) + 1
		var v_spec: VehicleSpec = specs[v_idx]

		var next_station: Array = []
		for st_item: Dictionary in cur_station:
			next_station.append(st_item.duplicate())
		next_station.append({
			"idx": v_idx,
			"color": v_spec.color_id,
			"rem": v_spec.get_capacity(),
			"slot": next_slot,
			"loop_s": 0.0,
			"tap_order": next_tap_seq,
			"vtype": v_spec.vehicle_type,
			"prev_grid_x": -1,
		})

		var peak_now: int = maxi(int(parent["peak_bays"]), next_station.size())
		var next_sim: SandSimulation = cur_sim
		if is_dynamic:
			next_sim = cur_sim.clone_state()
			drain_dynamic_until_quiescent(next_sim, next_station, specs, tide_speed, search_flow, 600, 1.0 / 12.0)
		elif accessible_hit or cur_sim.active_particles > 0 or cur_sim.active_chunks > 0:
			next_sim = cur_sim.clone_state()
			_drain_until_quiescent(next_sim, next_station, specs, slot_limit, search_flow)

		# Exact deadlock prune: all 5 slots full after sand settled and grains remain => guaranteed defeat!
		if next_station.size() >= slot_limit and next_sim.total_particles > 0:
			continue

		var next_parked: PackedInt32Array = PackedInt32Array()
		for k: int in range(cur_parked.size()):
			if k != p_pos:
				next_parked.append(cur_parked[k])

		# Dead-end prune: no parked vehicles left and grains remain
		if next_parked.is_empty() and next_sim.total_particles > 0:
			continue

		# Canonical state deduplication (includes quantized loop phases in dynamic mode!)
		var skey: String = _state_key_for_mode(next_parked, next_station, next_sim, is_dynamic)
		if visited.has(skey):
			dedup_hits += 1
			continue
		visited[skey] = true

		expanded += 1

		var next_moves: Array[String] = cur_moves.duplicate()
		next_moves.append(v_spec.id)

		# Goal check: all grains legitimately collected!
		if next_sim.total_particles == 0:
			var t_ver0: int = Time.get_ticks_usec()
			if verify_real_session:
				var ver: Dictionary = verify_solution_on_real_session(level_data, next_moves)
				var ver_ms: float = float(Time.get_ticks_usec() - t_ver0) / 1000.0
				if bool(ver["victory"]):
					var res: Dictionary = _make_result(
						SolverStatus.SOLVED,
						next_moves,
						expanded,
						generated,
						dedup_hits,
						t_start,
						ver_ms,
						"verified_real_session"
					)
					res["real_verification"] = ver
					res["peak_bays_solver"] = peak_now
					res["timed_actions"] = ver.get("timed_actions", [])
					return res
				else:
					unverified_candidates += 1
					continue
			else:
				var res_fast: Dictionary = _make_result(
					SolverStatus.SOLVED,
					next_moves,
					expanded,
					generated,
					dedup_hits,
					t_start,
					0.0,
					"solved_model"
				)
				res_fast["peak_bays_solver"] = peak_now
				return res_fast

		var child_state: Dictionary = {
			"parked": next_parked,
			"station": next_station,
			"sim": next_sim,
			"moves": next_moves,
			"peak_bays": peak_now,
			"tap_seq": next_tap_seq,
		}
		var before_gen: int = seq_counter
		seq_counter = _enqueue_lazy_children(
			child_state, specs, init_particles, slot_limit, open_heap, seq_counter
		)
		generated += (seq_counter - before_gen)

	if budget_exceeded or unverified_candidates > 0:
		return _make_result(
			SolverStatus.UNKNOWN,
			[],
			expanded,
			generated,
			dedup_hits,
			t_start,
			0.0,
			"budget_exceeded" if budget_exceeded else "candidates_failed_real_verify"
		)

	# Soundness guarantee: ONLY declare UNSOLVABLE when a timing-independent proof holds!
	if geo_impossible_reason != "":
		return _make_result(SolverStatus.UNSOLVABLE, [], expanded, generated, dedup_hits, t_start, 0.0, geo_impossible_reason)

	return _make_result(SolverStatus.UNKNOWN, [], expanded, generated, dedup_hits, t_start, 0.0, "abstract_model_exhausted_no_proof")


static func _check_geometric_reachability_impossibility(specs: Array[VehicleSpec], sim: SandSimulation) -> String:
	## Timing-independent geometric fixed-point proof:
	## Iteratively peels every vehicle that can geometrically exit the lot (ignoring station limits & timing).
	## Any vehicle still remaining can NEVER leave the lot under ANY timing/concurrency.
	## If reachable capacity for any active artwork color < grains of that color, the level is strictly UNSOLVABLE.
	var remaining: Array[VehicleSpec] = specs.duplicate()
	var reachable_cap: PackedInt32Array = PackedInt32Array()
	reachable_cap.resize(8)
	reachable_cap.fill(0)

	while not remaining.is_empty():
		var peeled: bool = false
		for i: int in range(remaining.size() - 1, -1, -1):
			var v: VehicleSpec = remaining[i]
			if VehicleBlocker.can_exit(v, remaining, 18.0, 0.0):
				if v.color_id >= 1 and v.color_id <= 6:
					reachable_cap[v.color_id] += v.get_capacity()
				remaining.remove_at(i)
				peeled = true
		if not peeled:
			break

	for cid: int in range(1, 7):
		var needed: int = sim.count_color_exact(cid)
		if needed > reachable_cap[cid]:
			return "geometric_lock_unreachable_color:%d:needed=%d:reachable=%d" % [cid, needed, reachable_cap[cid]]
	return ""


static func _enqueue_lazy_children(
	state_node: Dictionary,
	specs: Array[VehicleSpec],
	init_particles: int,
	slot_limit: int,
	open_heap: Array[Dictionary],
	seq_counter: int,
	forbidden_openings: Array[String] = []
) -> int:
	var cur_station: Array = state_node["station"]
	var cur_parked: PackedInt32Array = state_node["parked"]
	if cur_station.size() >= slot_limit or cur_parked.is_empty():
		return seq_counter

	var next_slot: int = _first_free_slot(cur_station, slot_limit)
	if next_slot < 0:
		return seq_counter

	var cur_sim: SandSimulation = state_node["sim"]
	var parked_specs: Array[VehicleSpec] = []
	for p_idx: int in cur_parked:
		parked_specs.append(specs[p_idx])

	var accessible: PackedInt32Array = cur_sim.get_bottom_accessible_colors()
	var hop_dist: Dictionary = _compute_blocker_hops(parked_specs, accessible)

	# Count which colors are already sitting in the station (avoid piling duplicate waiting colors)
	var station_color_cnt: PackedInt32Array = PackedInt32Array()
	station_color_cnt.resize(8)
	station_color_cnt.fill(0)
	for st: Dictionary in cur_station:
		var sc: int = int(st["color"])
		if sc >= 1 and sc <= 6:
			station_color_cnt[sc] += 1

	var particles_ratio: float = float(cur_sim.total_particles) / float(maxi(1, init_particles))
	var occ_after: int = cur_station.size() + 1

	# Check whether any unblocked vehicle already matches an accessible color
	var has_unblocked_accessible: bool = false
	var unblocked_indices: Array[int] = []
	for p_pos_c: int in range(cur_parked.size()):
		var v_idx_c: int = cur_parked[p_pos_c]
		var v_spec_c: VehicleSpec = specs[v_idx_c]
		if not forbidden_openings.is_empty() and forbidden_openings.has(v_spec_c.id):
			continue
		if VehicleBlocker.can_exit(v_spec_c, parked_specs, 18.0, 0.0):
			unblocked_indices.append(p_pos_c)
			if accessible[v_spec_c.color_id] > 0:
				has_unblocked_accessible = true

	for p_pos: int in unblocked_indices:
		var v_idx: int = cur_parked[p_pos]
		var v_spec: VehicleSpec = specs[v_idx]

		var acc_cnt: int = accessible[v_spec.color_id]
		var is_acc: bool = acc_cnt > 0
		var hops: int = int(hop_dist.get(v_spec.id, 99))

		# Estimate priority cleanly BEFORE running SandSimulation:
		# - Strong preference for moves that immediately drain accessible sand (preferring full bay departures!)
		# - High priority for direct unblockers of accessible colors (especially when no accessible vehicle is free!)
		# - Strong penalty for filling bays with unrelated colors that neither drain nor unblock.
		var est_progress: float = particles_ratio * 1200.0
		var move_score: float = 0.0
		if is_acc:
			var est_drain_frac: float = float(mini(v_spec.get_capacity(), cur_sim.get_color_count(v_spec.color_id))) / float(maxi(1, init_particles))
			move_score = -220.0 - est_drain_frac * 420.0 - minf(float(acc_cnt), 64.0) * 1.4
		elif hops < 99:
			var unblock_boost: float = -160.0 if not has_unblocked_accessible else -38.0
			move_score = unblock_boost + float(hops - 1) * 30.0
		else:
			move_score = 130.0 + float(station_color_cnt[v_spec.color_id]) * 35.0

		var bay_pen: float = float(cur_station.size()) * 30.0
		if not is_acc:
			if occ_after >= slot_limit:
				# Filling 5th slot with a non-accessible color is an immediate guaranteed deadlock!
				continue
			var bay_mult: float = 16.0 if hops <= 1 else 26.0
			bay_pen += float(occ_after) * bay_mult
			if occ_after == slot_limit - 1 and (has_unblocked_accessible or hops > 2):
				bay_pen += 75.0

		var prio: float = est_progress + float(cur_parked.size() - 1) * 10.0 + bay_pen + move_score

		_heap_push(open_heap, {
			"priority": prio,
			"seq_id": seq_counter,
			"parent": state_node,
			"p_pos": p_pos,
			"v_idx": v_idx,
			"slot": next_slot,
			"accessible_hit": is_acc,
		})
		seq_counter += 1

	return seq_counter


static func _compute_blocker_hops(parked_specs: Array[VehicleSpec], accessible: PackedInt32Array) -> Dictionary:
	## Computes exact minimum dependency hops from any parked vehicle to a vehicle of an accessible color:
	## hop 0 = accessible color itself; hop 1 = directly blocks a hop-0 vehicle; hop k = blocks a hop-(k-1) vehicle.
	var hops: Dictionary = {}
	var frontier: Array[VehicleSpec] = []
	var by_id: Dictionary = {}
	for ps: VehicleSpec in parked_specs:
		by_id[ps.id] = ps
		if accessible[ps.color_id] > 0:
			hops[ps.id] = 0
			frontier.append(ps)

	var cur_hop: int = 0
	while not frontier.is_empty() and cur_hop < 8:
		var next_frontier: Array[VehicleSpec] = []
		for v: VehicleSpec in frontier:
			var chk: Dictionary = VehicleBlocker.check_path(v, parked_specs, 18.0, 0.0)
			if bool(chk["blocked"]):
				var b_id: String = str(chk["blocker_id"])
				if not hops.has(b_id) and by_id.has(b_id):
					hops[b_id] = cur_hop + 1
					next_frontier.append(by_id[b_id])
		frontier = next_frontier
		cur_hop += 1

	return hops


static func _drain_until_quiescent(
	sim: SandSimulation,
	station: Array,
	specs: Array[VehicleSpec],
	slot_limit: int,
	flow_rate: int
) -> int:
	## Runs the REAL SandSimulation with real SandCollectors until extraction stops and sand settles.
	## Full collectors depart automatically (freeing their bay), exactly matching PuzzleSession rules.
	var start_particles: int = sim.total_particles
	var inner_lo: int = 2
	var inner_hi: int = sim.width - 3
	var inner_w: float = float(inner_hi - inner_lo)

	var active_cols: Array[SandCollector] = []
	for st_item: Dictionary in station:
		var v_idx: int = int(st_item["idx"])
		var s_idx: int = int(st_item["slot"])
		var pref_x: int = inner_lo + int(round(((float(s_idx) + 0.5) / float(maxi(1, slot_limit))) * inner_w))
		var col: SandCollector = SandCollector.new(
			specs[v_idx].id,
			int(st_item["color"]),
			int(st_item["rem"]),
			flow_rate,
			inner_lo,
			inner_hi,
			sim.height - 3,
			pref_x
		)
		col.active = true
		active_cols.append(col)
	sim.set_collectors(active_cols)

	var quiet_ticks: int = 0
	var max_ticks: int = 2400
	for _t: int in range(max_ticks):
		sim.step()
		var any_extracting: bool = false
		var departed_any: bool = false

		for i: int in range(station.size() - 1, -1, -1):
			var col: SandCollector = active_cols[i]
			var rem: int = col.get_remaining_capacity()
			station[i]["rem"] = rem
			if col.state == SandCollector.CollectorState.COLLECTING:
				any_extracting = true
			if col.is_full():
				station.remove_at(i)
				active_cols.remove_at(i)
				departed_any = true
				any_extracting = true

		if departed_any:
			sim.set_collectors(active_cols)

		if sim.total_particles == 0:
			break

		if any_extracting or sim.active_particles > 0 or sim.active_chunks > 0:
			quiet_ticks = 0
		else:
			quiet_ticks += 1
			if quiet_ticks >= 2:
				break

	sim.clear_collectors()
	return start_particles - sim.total_particles


static func drain_dynamic_until_quiescent(
	sim: SandSimulation,
	station: Array,
	specs: Array[VehicleSpec],
	tide_speed: float = GameFeelConfig.TIDE_LOOP_DEFAULT_SPEED,
	flow_rate: int = PuzzleSession.DEFAULT_COLLECTOR_FLOW,
	max_ticks: int = 2400,
	sim_dt: float = 1.0 / 60.0
) -> int:
	## Runs the REAL SandSimulation coupled with M10.1/M10.2 Paseo de las Mareas moving localized collectors!
	## Vehicles circulate along the loop [0, TIDE_LOOP_LEN) with non-overtaking spacing, localized swept radius
	## bands on the collect pass, partial-load retention, and exact sealed-floor / stagnant-cycle stop proofs.
	if station.is_empty() or sim.total_particles == 0:
		return 0
	var start_particles: int = sim.total_particles
	var border: int = 2
	var inner_lo: int = border
	var inner_hi: int = sim.width - border - 1
	var inner_w: float = float(maxi(1, inner_hi - inner_lo))
	var loop_len: float = PuzzleSession.TIDE_LOOP_LEN
	var straight_len: float = PuzzleSession.TIDE_RIGHT_X - PuzzleSession.TIDE_LEFT_X
	var dt: float = maxf(0.005, sim_dt)
	var step_s: float = tide_speed * dt
	var orig_grav_rate: float = sim.gravity_rate
	if dt > (1.0 / 45.0):
		sim.gravity_rate = clampf(orig_grav_rate * (dt / (1.0 / 60.0)), 1.0, 4.0)

	var active_cols: Array[SandCollector] = []
	var lap_start_hashes: PackedInt64Array = PackedInt64Array()
	var lap_start_rem: PackedInt32Array = PackedInt32Array()
	var stagnant_laps: PackedInt32Array = PackedInt32Array()

	for st_item: Dictionary in station:
		var v_idx: int = int(st_item["idx"])
		var v_sp: VehicleSpec = specs[v_idx]
		var col: SandCollector = SandCollector.new(
			v_sp.id,
			int(st_item["color"]),
			int(st_item["rem"]),
			flow_rate,
			inner_lo,
			inner_lo - 1,
			sim.height - border - 1,
			inner_lo
		)
		col.tap_order = int(st_item.get("tap_order", 1))
		col.active = false
		active_cols.append(col)
		lap_start_hashes.append(sim.get_state_hash())
		lap_start_rem.append(int(st_item["rem"]))
		stagnant_laps.append(0)
	sim.set_collectors(active_cols)

	var quiet_ticks: int = 0
	for _t: int in range(max_ticks):
		# 1. Advance loop_s monotonically with non-overtaking spacing
		var n_st: int = station.size()
		var any_col_active: bool = false
		for i: int in range(n_st):
			var s_cur: float = float(station[i].get("loop_s", 0.0))
			var v_i: VehicleSpec = specs[int(station[i]["idx"])]
			var allowed_step: float = step_s
			for j: int in range(n_st):
				if i == j:
					continue
				var s_other: float = float(station[j].get("loop_s", 0.0))
				var gap: float = fposmod(s_other - s_cur, loop_len)
				var min_gap: float = (v_i.get_length() + specs[int(station[j]["idx"])].get_length()) * 0.5 + 0.55
				if gap > 0.001 and gap < min_gap + step_s:
					allowed_step = minf(allowed_step, maxf(0.0, gap - min_gap))
			var next_s: float = s_cur + allowed_step
			if next_s >= loop_len:
				next_s -= loop_len
				var cur_h: int = sim.get_state_hash()
				var cur_r: int = int(station[i]["rem"])
				if cur_h == lap_start_hashes[i] and cur_r == lap_start_rem[i]:
					stagnant_laps[i] += 1
				else:
					stagnant_laps[i] = 0
				lap_start_hashes[i] = cur_h
				lap_start_rem[i] = cur_r
				station[i]["prev_grid_x"] = -1
			station[i]["loop_s"] = next_s

			# 2. Update swept localized extraction band on North collect pass [0, straight_len]
			var col_i: SandCollector = active_cols[i]
			if next_s <= straight_len:
				var u: float = clampf(next_s / maxf(0.01, straight_len), 0.0, 1.0)
				var gx: int = clampi(inner_lo + int(round(u * inner_w)), inner_lo, inner_hi)
				var rad_ratio: float = GameFeelConfig.get_local_extraction_radius_ratio(v_i.vehicle_type)
				var half_w: int = maxi(2, int(round(inner_w * rad_ratio)))
				var prev_gx: int = int(station[i].get("prev_grid_x", -1))
				var band_lo: int = gx - half_w
				var band_hi: int = gx + half_w
				if prev_gx >= inner_lo and prev_gx <= inner_hi:
					band_lo = mini(band_lo, prev_gx - half_w)
					band_hi = maxi(band_hi, prev_gx + half_w)
				if next_s <= 0.6:
					band_lo = inner_lo
				elif next_s >= straight_len - 0.6:
					band_hi = inner_hi
				col_i.region_x_start = clampi(band_lo, inner_lo, inner_hi)
				col_i.region_x_end = clampi(band_hi, inner_lo, inner_hi)
				col_i.preferred_x = gx
				col_i.active = true
				any_col_active = true
				station[i]["prev_grid_x"] = gx
			else:
				col_i.active = false
				station[i]["prev_grid_x"] = -1

		# 3. Step real cellular automaton (skip exact no-op when all vehicles are on South return & sand settled)
		var any_extracting: bool = false
		var departed_any: bool = false
		if any_col_active or sim.active_particles > 0 or sim.active_chunks > 0:
			sim.step()
			for i: int in range(station.size() - 1, -1, -1):
				var col_r: SandCollector = active_cols[i]
				var rem: int = col_r.get_remaining_capacity()
				station[i]["rem"] = rem
				if col_r.state == SandCollector.CollectorState.COLLECTING:
					any_extracting = true
				if col_r.is_full():
					station.remove_at(i)
					active_cols.remove_at(i)
					lap_start_hashes.remove_at(i)
					lap_start_rem.remove_at(i)
					stagnant_laps.remove_at(i)
					departed_any = true
					any_extracting = true

		if departed_any:
			sim.set_collectors(active_cols)
		if sim.total_particles == 0 or station.is_empty():
			break

		# 4. Real mathematical stop checks: sealed floor OR all vehicles completed 1 full stagnant lap!
		var wanted_mask: int = 0
		var all_stagnant: bool = true
		for i: int in range(station.size()):
			var cid_m: int = int(station[i]["color"])
			if cid_m >= 1 and cid_m <= 30:
				wanted_mask |= (1 << cid_m)
			if stagnant_laps[i] < 1:
				all_stagnant = false

		if any_extracting or sim.active_particles > 0 or sim.active_chunks > 0:
			quiet_ticks = 0
		else:
			quiet_ticks += 1
			if quiet_ticks >= 4 and sim.is_extraction_floor_sealed_for_colors(border, wanted_mask):
				break
			if quiet_ticks >= 4 and all_stagnant:
				break

	sim.gravity_rate = orig_grav_rate
	sim.clear_collectors()
	return start_particles - sim.total_particles


static func _state_key_for_mode(parked: PackedInt32Array, station: Array, sim: SandSimulation, is_dynamic: bool) -> String:
	if not is_dynamic:
		return _canonical_state_key(parked, station, sim)
	var p_parts: PackedStringArray = PackedStringArray()
	for p: int in parked:
		p_parts.append(str(p))
	var straight_len: float = PuzzleSession.TIDE_RIGHT_X - PuzzleSession.TIDE_LEFT_X
	var s_parts: Array[String] = []
	for st: Dictionary in station:
		var phase_q: int = 0 if float(st.get("loop_s", 0.0)) <= straight_len else 1
		s_parts.append("%d:%d:%d" % [int(st["color"]), int(st["rem"]), phase_q])
	s_parts.sort()
	return "D|%s|%s|%d|%d" % [",".join(p_parts), ",".join(s_parts), sim.total_particles, sim.get_state_hash()]


static func _canonical_state_key(parked: PackedInt32Array, station: Array, sim: SandSimulation) -> String:
	## Order-independent canonical state key for exact transposition deduplication.
	var p_parts: PackedStringArray = PackedStringArray()
	for p: int in parked:
		p_parts.append(str(p))

	var s_parts: Array[String] = []
	for st: Dictionary in station:
		s_parts.append("%d:%d" % [int(st["color"]), int(st["rem"])])
	s_parts.sort()

	return "%s|%s|%d|%d" % [",".join(p_parts), ",".join(s_parts), sim.total_particles, sim.get_state_hash()]


static func _first_free_slot(station: Array, slot_limit: int) -> int:
	var used: Dictionary = {}
	for st: Dictionary in station:
		used[int(st["slot"])] = true
	for i: int in range(slot_limit):
		if not used.has(i):
			return i
	return -1


static func _heap_push(heap: Array[Dictionary], item: Dictionary) -> void:
	heap.append(item)
	var i: int = heap.size() - 1
	while i > 0:
		var parent: int = (i - 1) >> 1
		if _node_less(heap[i], heap[parent]):
			var tmp: Dictionary = heap[i]
			heap[i] = heap[parent]
			heap[parent] = tmp
			i = parent
		else:
			break


static func _heap_pop(heap: Array[Dictionary]) -> Dictionary:
	var top: Dictionary = heap[0]
	var last: Dictionary = heap.pop_back()
	if not heap.is_empty():
		heap[0] = last
		var i: int = 0
		var n: int = heap.size()
		while true:
			var left: int = (i << 1) + 1
			var right: int = left + 1
			var smallest: int = i
			if left < n and _node_less(heap[left], heap[smallest]):
				smallest = left
			if right < n and _node_less(heap[right], heap[smallest]):
				smallest = right
			if smallest != i:
				var tmp: Dictionary = heap[i]
				heap[i] = heap[smallest]
				heap[smallest] = tmp
				i = smallest
			else:
				break
	return top


static func _node_less(a: Dictionary, b: Dictionary) -> bool:
	var pa: float = float(a["priority"])
	var pb: float = float(b["priority"])
	if absf(pa - pb) > 0.0001:
		return pa < pb
	return int(a["seq_id"]) < int(b["seq_id"])


static func _make_result(
	st: SolverStatus,
	sol: Array[String],
	expanded: int,
	generated: int,
	dedup_hits: int,
	t_start_usec: int,
	verify_ms: float,
	reason: String
) -> Dictionary:
	var total_ms: float = float(Time.get_ticks_usec() - t_start_usec) / 1000.0
	var search_ms: float = maxf(0.0, total_ms - verify_ms)
	return {
		"status": st,
		"status_name": status_to_string(st),
		"solution": sol,
		"nodes_expanded": expanded,
		"nodes_generated": generated,
		"dedup_hits": dedup_hits,
		"search_ms": search_ms,
		"verify_ms": verify_ms,
		"elapsed_ms": total_ms,
		"reason": reason,
	}


static func verify_solution_on_real_session(
	level_data: Dictionary,
	moves: Array[String],
	dt: float = 1.0 / 30.0,
	max_ticks: int = 16000,
	tap_cadence_jitter: int = 0
) -> Dictionary:
	## Independently replays a move sequence against a brand-new real PuzzleSession + TrafficAuditor.
	## Supports BOTH fixed-station and M10.1/M10.2 dynamic Paseo de las Mareas sessions, records timed actions,
	## passive wait ratio, 5/5 rescues, unified 3200 ms combos, and enforces 0 collisions + exact conservation.
	var session: PuzzleSession = PuzzleSession.new()
	session.setup_level(level_data)
	var is_dyn: bool = session.is_dynamic_station()
	var step_dt: float = (1.0 / 60.0) if is_dyn else dt
	var auditor: TrafficAuditor = TrafficAuditor.new()
	auditor.reset()

	var move_idx: int = 0
	var ticks: int = 0
	var peak_bays: int = 0
	var sum_bays: int = 0
	var tap_ticks: int = 0
	var wait_for_move: int = 0
	var ticks_since_last_tap: int = 0
	var passive_wait_ticks: int = 0
	var was_at_five: bool = false
	var five_bay_rescues: int = 0
	var timed_actions: Array[Dictionary] = []
	var combo_last_ms: int = -1
	var combo_chain: int = 0
	var combo_chains: int = 0

	while ticks < max_ticks and session.state == PuzzleSession.SessionState.PLAYING:
		if move_idx < moves.size():
			var next_id: String = moves[move_idx]
			var v: VehicleSpec = session.find_vehicle(next_id)
			if v == null:
				break
			if v.is_parked():
				var should_wait: bool = (
					session._has_vehicle_in_transit()
					or session.get_releasing_slot_count() > 0
					or session.get_free_slot_count() <= 0
				)
				if not should_wait:
					if is_dyn:
						# In dynamic mode, wait for active sand flow to settle OR tap after cadence jitter
						var any_col: bool = false
						for sl_d: Dictionary in session.slots:
							var col_d: SandCollector = sl_d["collector"]
							if col_d != null and col_d.state == SandCollector.CollectorState.COLLECTING:
								any_col = true
								break
						if (any_col or session.sim.active_particles > 0) and ticks_since_last_tap < 180:
							should_wait = true
						elif ticks_since_last_tap < tap_cadence_jitter:
							should_wait = true
					else:
						if session.sim.active_particles > 0 or session.sim.active_chunks > 0:
							should_wait = true
						if not should_wait:
							for sl: Dictionary in session.slots:
								var col: SandCollector = sl["collector"]
								if col != null and col.state == SandCollector.CollectorState.COLLECTING:
									should_wait = true
									break
						if not should_wait and ticks_since_last_tap < tap_cadence_jitter:
							should_wait = true

				if not should_wait:
					var res: Dictionary = session.tap_vehicle(next_id)
					if bool(res["ok"]):
						move_idx += 1
						wait_for_move = 0
						ticks_since_last_tap = 0
						var occ: int = session.get_reserved_slot_count()
						peak_bays = maxi(peak_bays, occ)
						sum_bays += occ
						tap_ticks += 1
						timed_actions.append({"vehicle_id": next_id, "tick": ticks})
					else:
						wait_for_move += 1
						if wait_for_move > 3600:
							break
			else:
				move_idx += 1

		var col_before: int = session.sim.total_collected_particles
		session.step_fixed(step_dt)
		auditor.audit_tick(session, ticks)
		ticks += 1
		ticks_since_last_tap += 1

		var occ_now: int = session.get_reserved_slot_count()
		if occ_now >= PuzzleSession.STATION_SLOT_COUNT:
			was_at_five = true
		elif was_at_five and occ_now < PuzzleSession.STATION_SLOT_COUNT:
			five_bay_rescues += 1
			was_at_five = false

		if session.sim.total_collected_particles == col_before and occ_now > 0:
			passive_wait_ticks += 1

		var evs: Array[Dictionary] = session.consume_events()
		var now_ms: int = int(round(float(ticks) * step_dt * 1000.0))
		for ev: Dictionary in evs:
			if str(ev.get("type", "")) == "vehicle_full_departing":
				var cr: Dictionary = GameFeelConfig.evaluate_combo_step(now_ms, combo_last_ms, combo_chain)
				combo_last_ms = int(cr["last_full_ms"])
				combo_chain = int(cr["chain_count"])
				if bool(cr["is_combo"]):
					combo_chains += 1

		if session.has_technical_traffic_stall():
			break

	var is_win: bool = (
		session.state == PuzzleSession.SessionState.VICTORY
		and session.sim.total_particles == 0
		and session.sim.total_collected_particles == session.initial_total_particles
		and auditor.collisions.is_empty()
		and not session.has_technical_traffic_stall()
	)
	return {
		"victory": is_win,
		"final_state": int(session.state),
		"ticks": ticks,
		"duration_sec": snappedf(float(ticks) * step_dt, 0.01),
		"moves_applied": move_idx,
		"moves_total": moves.size(),
		"remaining_particles": session.sim.total_particles,
		"collected_particles": session.sim.total_collected_particles,
		"initial_particles": session.initial_total_particles,
		"collisions": auditor.collisions.size(),
		"technical_stalls": session.technical_stall_count,
		"orphaned_reservations": session.get_orphaned_reservation_count(),
		"peak_bays": peak_bays,
		"avg_bays": float(sum_bays) / float(maxi(1, tap_ticks)),
		"five_bay_rescues": five_bay_rescues,
		"passive_wait_ratio": float(passive_wait_ticks) / float(maxi(1, ticks)),
		"combo_chains": combo_chains,
		"timed_actions": timed_actions,
	}


static func check_timing_robustness(level_data: Dictionary, moves: Array[String]) -> Dictionary:
	## Replays moves across 4 distinct player tap cadences (immediate, +0.1s, +0.25s, +0.5s jitter)
	## to guarantee winning routes are strategic, never fragile to millisecond timing!
	var cadences: Array[int] = [0, 6, 15, 30]
	var wins: int = 0
	var results: Array[Dictionary] = []
	for jit: int in cadences:
		var ver: Dictionary = verify_solution_on_real_session(level_data, moves, 1.0 / 30.0, 16000, jit)
		var ok: bool = bool(ver.get("victory", false))
		if ok:
			wins += 1
		results.append({
			"jitter_ticks": jit,
			"victory": ok,
			"collisions": int(ver.get("collisions", 0)),
			"ticks": int(ver.get("ticks", 0)),
		})
	return {
		"robust": wins == cadences.size(),
		"wins": wins,
		"trials": cadences.size(),
		"cadence_results": results,
	}


static func find_distinct_solutions(
	level_data: Dictionary,
	target_count: int = 2,
	max_nodes: int = 350,
	max_time_ms: int = 5000
) -> Array:
	## Finds up to target_count genuinely distinct verified winning routes (different opening vehicles).
	var found: Array = []
	var forbidden: Array[String] = []
	for _k: int in range(maxi(1, target_count)):
		var res: Dictionary = solve_level(level_data, max_nodes, max_time_ms, true, 64, forbidden)
		if int(res.get("status", SolverStatus.UNKNOWN)) != SolverStatus.SOLVED:
			break
		var sol: Array[String] = []
		for s: Variant in res.get("solution", []):
			sol.append(str(s))
		if sol.is_empty():
			break
		found.append(sol)
		forbidden.append(sol[0])
	return found


static func find_defeat_trap(level_data: Dictionary, rng_seed: int = 777123, max_attempts: int = 24) -> Array[String]:
	## Searches for a genuine legal move sequence that saturates all 5 bays into legitimate DEFEAT.
	var grid_w: int = int(level_data.get("sim_width", 96))
	var grid_h: int = int(level_data.get("sim_height", 96))
	var seed_val: int = int(level_data.get("rng_seed", 2026001))
	var slot_limit: int = int(level_data.get("station_slots", PuzzleSession.STATION_SLOT_COUNT))
	var flow_rate: int = clampi(int(level_data.get("collector_flow", PuzzleSession.DEFAULT_COLLECTOR_FLOW)), 1, 64)

	var base_sim: SandSimulation = SandSimulation.new(grid_w, grid_h, seed_val)
	base_sim.use_dirty_chunks = true
	LevelSchema.populate_sim_from_level_data(base_sim, level_data)

	var specs: Array[VehicleSpec] = []
	for entry: Dictionary in level_data.get("vehicles", []):
		specs.append(VehicleSpec.new(
			str(entry["id"]),
			int(entry["type"]) as VehicleSpec.VehicleType,
			int(entry["color"]),
			LevelSchema._parse_vec2(entry["pos"]),
			LevelSchema._parse_vec2(entry.get("dir", VehicleSpec.dir_from_key(str(entry.get("dir_key", "N"))))),
			"",
			int(entry.get("capacity", 0))
		))

	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = rng_seed

	for attempt: int in range(max_attempts):
		var sim: SandSimulation = base_sim.clone_state()
		var parked: Array[int] = []
		for i: int in range(specs.size()):
			parked.append(i)
		var station: Array = []
		var seq: Array[String] = []

		while station.size() < slot_limit and not parked.is_empty() and sim.total_particles > 0:
			var p_specs: Array[VehicleSpec] = []
			for pi: int in parked:
				p_specs.append(specs[pi])
			var accessible: PackedInt32Array = sim.get_bottom_accessible_colors()
			var bad_choices: Array[int] = []
			var all_choices: Array[int] = []
			for pi: int in parked:
				if VehicleBlocker.can_exit(specs[pi], p_specs, 18.0, 0.0):
					all_choices.append(pi)
					if accessible[specs[pi].color_id] == 0:
						bad_choices.append(pi)
			if all_choices.is_empty():
				break
			var pool: Array[int] = bad_choices if (not bad_choices.is_empty() and (attempt < max_attempts - 6)) else all_choices
			var pick: int = pool[rng.randi() % pool.size()]
			var slot_i: int = _first_free_slot(station, slot_limit)
			if slot_i < 0:
				break
			parked.erase(pick)
			station.append({"idx": pick, "color": specs[pick].color_id, "rem": specs[pick].get_capacity(), "slot": slot_i})
			seq.append(specs[pick].id)
			if accessible[specs[pick].color_id] > 0 or sim.active_particles > 0 or sim.active_chunks > 0:
				_drain_until_quiescent(sim, station, specs, slot_limit, maxi(flow_rate, 32))

		if station.size() >= slot_limit and sim.total_particles > 0:
			var session: PuzzleSession = PuzzleSession.new()
			session.setup_level(level_data)
			for vid: String in seq:
				var wait_t: int = 0
				while wait_t < 400 and session.state == PuzzleSession.SessionState.PLAYING:
					var r: Dictionary = session.tap_vehicle(vid)
					if bool(r["ok"]):
						break
					session.step_fixed(1.0 / 30.0)
					wait_t += 1
			for _t: int in range(1800):
				if session.state != PuzzleSession.SessionState.PLAYING:
					break
				session.step_fixed(1.0 / 30.0)
			if session.state == PuzzleSession.SessionState.DEFEAT:
				return seq

	return []
