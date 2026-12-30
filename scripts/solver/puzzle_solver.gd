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
	search_flow_override: int = 64
) -> Dictionary:
	var t_start: int = Time.get_ticks_usec()

	var raw_v: Variant = level_data.get("vehicles", [])
	if not (raw_v is Array) or (raw_v as Array).is_empty():
		return _make_result(SolverStatus.UNSOLVABLE, [], 0, 0, 0, t_start, 0.0, "no_vehicles")

	var grid_w: int = int(level_data.get("sim_width", 96))
	var grid_h: int = int(level_data.get("sim_height", 96))
	var seed_val: int = int(level_data.get("rng_seed", 2026001))
	var slot_limit: int = int(level_data.get("station_slots", PuzzleSession.STATION_SLOT_COUNT))
	var flow_rate: int = clampi(int(level_data.get("collector_flow", PuzzleSession.DEFAULT_COLLECTOR_FLOW)), 1, 64)
	var search_flow: int = maxi(flow_rate, clampi(search_flow_override, 1, 64))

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
	}

	var visited: Dictionary = {}
	visited[_canonical_state_key(init_parked, [], init_sim)] = true

	var open_heap: Array[Dictionary] = []
	var seq_counter: int = 1
	var expanded: int = 0
	var generated: int = 1
	var dedup_hits: int = 0
	var budget_exceeded: bool = false
	var unverified_candidates: int = 0

	# Enqueue initial lazy transitions from root_state
	seq_counter = _enqueue_lazy_children(
		root_state, specs, init_particles, slot_limit, open_heap, seq_counter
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
		var v_spec: VehicleSpec = specs[v_idx]

		var next_station: Array = []
		for st_item: Dictionary in cur_station:
			next_station.append(st_item.duplicate())
		next_station.append({
			"idx": v_idx,
			"color": v_spec.color_id,
			"rem": v_spec.get_capacity(),
			"slot": next_slot,
		})

		var peak_now: int = maxi(int(parent["peak_bays"]), next_station.size())
		var next_sim: SandSimulation = cur_sim
		if accessible_hit or cur_sim.active_particles > 0 or cur_sim.active_chunks > 0:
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

		# Canonical state deduplication
		var skey: String = _canonical_state_key(next_parked, next_station, next_sim)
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
	# Otherwise, because our abstract sequential model omits concurrent mid-transit overlaps & exact flow timing,
	# conservatively return UNKNOWN rather than risking a false UNSOLVABLE classification.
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
	seq_counter: int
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
	max_ticks: int = 12000
) -> Dictionary:
	## Independently replays a move sequence against a brand-new real PuzzleSession + TrafficAuditor.
	## Uses realistic legal wait actions (waiting while active extraction/departures settle so same-color
	## vehicles do not split grains mid-drain) and guarantees genuine VICTORY, exact grain conservation,
	## zero collisions, and zero technical stalls.
	var session: PuzzleSession = PuzzleSession.new()
	session.setup_level(level_data)
	var auditor: TrafficAuditor = TrafficAuditor.new()
	auditor.reset()

	var move_idx: int = 0
	var ticks: int = 0
	var peak_bays: int = 0
	var sum_bays: int = 0
	var tap_ticks: int = 0
	var wait_for_move: int = 0

	while ticks < max_ticks and session.state == PuzzleSession.SessionState.PLAYING:
		if move_idx < moves.size():
			var next_id: String = moves[move_idx]
			var v: VehicleSpec = session.find_vehicle(next_id)
			if v == null:
				break
			if v.is_parked():
				# Legal player wait action: wait while active vehicles/departures/extraction settle
				# so real PuzzleSession matches the solver's exact sequential state transitions.
				var should_wait: bool = (
					session._has_vehicle_in_transit()
					or session.get_releasing_slot_count() > 0
					or session.sim.active_particles > 0
					or session.sim.active_chunks > 0
				)
				if not should_wait:
					for sl: Dictionary in session.slots:
						var col: SandCollector = sl["collector"]
						if col != null and col.state == SandCollector.CollectorState.COLLECTING:
							should_wait = true
							break

				if not should_wait:
					var res: Dictionary = session.tap_vehicle(next_id)
					if bool(res["ok"]):
						move_idx += 1
						wait_for_move = 0
						var occ: int = session.get_reserved_slot_count()
						peak_bays = maxi(peak_bays, occ)
						sum_bays += occ
						tap_ticks += 1
					else:
						wait_for_move += 1
						if wait_for_move > 2400:
							break
			else:
				move_idx += 1

		session.step_fixed(dt)
		auditor.audit_tick(session, ticks)
		ticks += 1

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
	}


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
