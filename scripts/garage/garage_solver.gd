class_name GarageSolver
extends RefCounted

## Cozy Sand — Exact Optimal BFS & Independent A* Verifier for Garage Challenge (M9 Phase D).
## Architecture:
## - 3-bit state packing: up to 20 vehicles encoded in a single 64-bit int (pos in 0..6).
## - 49-bit board occupancy bitmask: entire 6x6 (36-bit) or 7x7 (49-bit) grid packed in 1 int64!
## - ZERO GarageBoard allocations inside the search loop -> explores tens of thousands of states
##   in milliseconds in pure GDScript.
## - Every continuous slide of any distance delta != 0 has exact unit cost 1.
## - Strictly distinguishes: STATUS_SOLVED, STATUS_UNSOLVABLE (exhaustive proof),
##   STATUS_UNKNOWN (budget cap reached — NEVER falsely claims unsolvable!), STATUS_INVALID.
## - Supports incremental chunked async stepping via `SolverJob` so Android UI never stalls.

const STATUS_SOLVED: String = "SOLVED"
const STATUS_UNSOLVABLE: String = "UNSOLVABLE"
const STATUS_UNKNOWN: String = "UNKNOWN"
const STATUS_INVALID: String = "INVALID"

const DEFAULT_MAX_STATES: int = 120000


class SolverJob extends RefCounted:
	var status: String = "RUNNING"
	var grid_w: int = 6
	var grid_h: int = 6
	var exit_row: int = 2
	var hero_idx: int = -1
	var hero_goal_col: int = 4
	var num_vehicles: int = 0
	var max_states: int = DEFAULT_MAX_STATES
	var start_usec: int = 0
	var cancelled: bool = false

	# Precomputed flat per-vehicle descriptors
	var v_ids: Array[String] = []
	var v_horiz: PackedByteArray = PackedByteArray()
	var v_fixed: PackedByteArray = PackedByteArray()  # row if horiz, col if vert
	var v_len: PackedByteArray = PackedByteArray()
	var obs_mask: int = 0

	# BFS state storage
	var queue: PackedInt64Array = PackedInt64Array()
	var q_head: int = 0
	var q_tail: int = 0
	var visited_parent: Dictionary = {}   # state_int -> parent_state_int (-1 for root)
	var visited_move: Dictionary = {}     # state_int -> packed_move ((v_idx << 8) | ((delta + 16) & 0xFF))
	var root_state: int = 0
	var solved_state: int = -1
	var states_explored: int = 0
	var result: Dictionary = {}

	func cancel() -> void:
		cancelled = true
		status = "CANCELLED"

	func is_finished() -> bool:
		return status != "RUNNING"

	func step_chunk(max_expansions: int = 3000) -> bool:
		## Advances BFS by up to `max_expansions` states without blocking the main thread.
		## Returns true once finished (SOLVED / UNSOLVABLE / UNKNOWN / CANCELLED / INVALID).
		if cancelled:
			status = "CANCELLED"
			return true
		if status != "RUNNING":
			return true

		var gw: int = grid_w
		var gh: int = grid_h
		var nv: int = num_vehicles
		var h_idx: int = hero_idx
		var h_shift: int = h_idx * 3
		var h_goal: int = hero_goal_col
		var base_obs: int = obs_mask
		var expanded_now: int = 0

		while q_head < q_tail and expanded_now < max_expansions:
			var cur: int = queue[q_head]
			q_head += 1
			states_explored += 1
			expanded_now += 1

			# Build full 49-bit occupancy bitmask for `cur`
			var occ: int = base_obs
			for i: int in range(nv):
				var pos: int = (cur >> (i * 3)) & 7
				var ln: int = v_len[i]
				if v_horiz[i] == 1:
					var r: int = v_fixed[i]
					var bit0: int = r * gw + pos
					occ |= (1 << bit0) | (1 << (bit0 + 1))
					if ln == 3:
						occ |= (1 << (bit0 + 2))
				else:
					var c: int = v_fixed[i]
					var bit0: int = pos * gw + c
					occ |= (1 << bit0) | (1 << (bit0 + gw))
					if ln == 3:
						occ |= (1 << (bit0 + gw + gw))

			# Expand all unit-cost slides (any distance delta != 0)
			for i: int in range(nv):
				var shift: int = i * 3
				var pos: int = (cur >> shift) & 7
				var ln: int = v_len[i]
				var clear_mask: int = ~(7 << shift)
				var base_state: int = cur & clear_mask

				if v_horiz[i] == 1:
					var r_off: int = v_fixed[i] * gw
					# Slide LEFT (delta = -1, -2, ...)
					var nc: int = pos - 1
					while nc >= 0:
						if (occ & (1 << (r_off + nc))) != 0:
							break
						var nxt: int = base_state | (nc << shift)
						if not visited_parent.has(nxt):
							visited_parent[nxt] = cur
							visited_move[nxt] = (i << 8) | ((nc - pos) + 16)
							if q_tail >= queue.size():
								queue.resize(maxi(256, queue.size() * 2))
							queue[q_tail] = nxt
							q_tail += 1
						nc -= 1

					# Slide RIGHT (delta = +1, +2, ...)
					var rc: int = pos + ln
					var np: int = pos + 1
					while rc < gw:
						if (occ & (1 << (r_off + rc))) != 0:
							break
						var nxt_r: int = base_state | (np << shift)
						if not visited_parent.has(nxt_r):
							visited_parent[nxt_r] = cur
							visited_move[nxt_r] = (i << 8) | ((np - pos) + 16)
							if i == h_idx and np == h_goal:
								solved_state = nxt_r
								_finalize(GarageSolver.STATUS_SOLVED)
								return true
							if q_tail >= queue.size():
								queue.resize(maxi(256, queue.size() * 2))
							queue[q_tail] = nxt_r
							q_tail += 1
						rc += 1
						np += 1
				else:
					var col_c: int = v_fixed[i]
					# Slide UP (delta = -1, -2, ...)
					var nr: int = pos - 1
					while nr >= 0:
						if (occ & (1 << (nr * gw + col_c))) != 0:
							break
						var nxt_u: int = base_state | (nr << shift)
						if not visited_parent.has(nxt_u):
							visited_parent[nxt_u] = cur
							visited_move[nxt_u] = (i << 8) | ((nr - pos) + 16)
							if q_tail >= queue.size():
								queue.resize(maxi(256, queue.size() * 2))
							queue[q_tail] = nxt_u
							q_tail += 1
						nr -= 1

					# Slide DOWN (delta = +1, +2, ...)
					var dr: int = pos + ln
					var np_d: int = pos + 1
					while dr < gh:
						if (occ & (1 << (dr * gw + col_c))) != 0:
							break
						var nxt_d: int = base_state | (np_d << shift)
						if not visited_parent.has(nxt_d):
							visited_parent[nxt_d] = cur
							visited_move[nxt_d] = (i << 8) | ((np_d - pos) + 16)
							if q_tail >= queue.size():
								queue.resize(maxi(256, queue.size() * 2))
							queue[q_tail] = nxt_d
							q_tail += 1
						dr += 1
						np_d += 1

			if visited_parent.size() >= max_states:
				_finalize(GarageSolver.STATUS_UNKNOWN)
				return true

		if q_head >= q_tail:
			_finalize(GarageSolver.STATUS_UNSOLVABLE)
			return true
		return false

	func _finalize(final_status: String) -> void:
		status = final_status
		var elapsed_ms: float = float(Time.get_ticks_usec() - start_usec) / 1000.0
		var moves_out: Array[GarageMove] = []
		if final_status == GarageSolver.STATUS_SOLVED and solved_state != -1:
			var rev: Array[Dictionary] = []
			var st: int = solved_state
			while st != root_state and visited_parent.has(st):
				var p_st: int = int(visited_parent[st])
				var pm: int = int(visited_move[st])
				var vi: int = pm >> 8
				var dlt: int = (pm & 0xFF) - 16
				var old_pos: int = (p_st >> (vi * 3)) & 7
				var new_pos: int = (st >> (vi * 3)) & 7
				rev.append({"vi": vi, "d": dlt, "old": old_pos, "new": new_pos})
				st = p_st
			rev.reverse()
			for step_i: int in range(rev.size()):
				var rec: Dictionary = rev[step_i]
				var vi: int = int(rec["vi"])
				var dlt: int = int(rec["d"])
				var old_p: int = int(rec["old"])
				var new_p: int = int(rec["new"])
				var horiz: bool = (v_horiz[vi] == 1)
				var fx: int = v_fixed[vi]
				var fp: Vector2i = Vector2i(old_p, fx) if horiz else Vector2i(fx, old_p)
				var tp: Vector2i = Vector2i(new_p, fx) if horiz else Vector2i(fx, new_p)
				var is_ex: bool = (vi == hero_idx and new_p == hero_goal_col)
				moves_out.append(GarageMove.new(v_ids[vi], vi, fp, tp, dlt, is_ex))

		result = {
			"status": final_status,
			"solvable": final_status == GarageSolver.STATUS_SOLVED,
			"optimal_moves": moves_out.size() if final_status == GarageSolver.STATUS_SOLVED else -1,
			"moves": moves_out,
			"first_move": moves_out[0] if not moves_out.is_empty() else null,
			"states_explored": states_explored,
			"states_visited": visited_parent.size(),
			"time_ms": elapsed_ms,
			"approx_mem_bytes": visited_parent.size() * 64 + queue.size() * 8,
		}


static func create_job(board: GarageBoard, max_states: int = DEFAULT_MAX_STATES) -> SolverJob:
	var job: SolverJob = SolverJob.new()
	job.start_usec = Time.get_ticks_usec()
	job.max_states = maxi(256, max_states)

	if board == null or not board.rebuild_grid():
		job._finalize(STATUS_INVALID)
		return job
	if board.grid_w < GarageRules.MIN_BOARD_SIZE or board.grid_w > GarageRules.MAX_BOARD_SIZE:
		job._finalize(STATUS_INVALID)
		return job
	if board.grid_h < GarageRules.MIN_BOARD_SIZE or board.grid_h > GarageRules.MAX_BOARD_SIZE:
		job._finalize(STATUS_INVALID)
		return job
	if board.vehicles.is_empty() or board.vehicles.size() > GarageRules.MAX_PACKED_VEHICLES:
		job._finalize(STATUS_INVALID)
		return job

	var hero_count: int = 0
	var h_idx: int = -1
	for i: int in range(board.vehicles.size()):
		if board.vehicles[i].is_hero:
			hero_count += 1
			h_idx = i
	if hero_count != 1:
		job._finalize(STATUS_INVALID)
		return job

	var hero: GarageVehicle = board.vehicles[h_idx]
	if not hero.is_horizontal or hero.row != board.exit_row:
		job._finalize(STATUS_INVALID)
		return job

	# Check no fixed obstacle sits on hero's exit row to the right of hero
	for o: Vector2i in board.obstacles:
		if o.y == board.exit_row and o.x >= hero.col:
			job._finalize(STATUS_UNSOLVABLE)
			return job

	job.grid_w = board.grid_w
	job.grid_h = board.grid_h
	job.exit_row = board.exit_row
	job.hero_idx = h_idx
	job.hero_goal_col = board.grid_w - hero.length
	job.num_vehicles = board.vehicles.size()

	job.v_ids.clear()
	job.v_horiz.resize(job.num_vehicles)
	job.v_fixed.resize(job.num_vehicles)
	job.v_len.resize(job.num_vehicles)
	for i: int in range(job.num_vehicles):
		var v: GarageVehicle = board.vehicles[i]
		job.v_ids.append(v.id)
		job.v_horiz[i] = 1 if v.is_horizontal else 0
		job.v_fixed[i] = v.row if v.is_horizontal else v.col
		job.v_len[i] = v.length

	var om: int = 0
	for o: Vector2i in board.obstacles:
		om |= (1 << (o.y * board.grid_w + o.x))
	job.obs_mask = om

	job.root_state = board.pack_state_int()
	if hero.col == job.hero_goal_col:
		job.solved_state = job.root_state
		job.visited_parent[job.root_state] = -1
		job._finalize(STATUS_SOLVED)
		return job

	job.queue.resize(1024)
	job.queue[0] = job.root_state
	job.q_head = 0
	job.q_tail = 1
	job.visited_parent[job.root_state] = -1
	job.status = "RUNNING"
	return job


static func solve(board: GarageBoard, max_states: int = DEFAULT_MAX_STATES) -> Dictionary:
	## Synchronous exact BFS solver returning guaranteed minimum-move solution.
	var job: SolverJob = create_job(board, max_states)
	while not job.is_finished():
		job.step_chunk(20000)
	return job.result


static func solve_level(level: GarageLevelData, max_states: int = DEFAULT_MAX_STATES) -> Dictionary:
	var board: GarageBoard = GarageBoard.new()
	if not board.load_from_level(level):
		return {
			"status": STATUS_INVALID,
			"solvable": false,
			"optimal_moves": -1,
			"moves": [],
			"first_move": null,
			"states_explored": 0,
			"states_visited": 0,
			"time_ms": 0.0,
			"approx_mem_bytes": 0,
		}
	return solve(board, max_states)


static func solve_astar_verify(board: GarageBoard, max_states: int = DEFAULT_MAX_STATES) -> Dictionary:
	## Independent A* search using admissible heuristic:
	##   h(s) = 0 if hero at goal, else 1 + count(distinct vertical blockers in exit lane).
	## Since each blocker in the exit lane must move at least once (cost >= 1) and hero must
	## move at least once (cost >= 1), h(s) <= h*(s) ALWAYS -> mathematically admissible!
	## Used in QA audit to independently cross-verify BFS optimal move counts.
	var start_us: int = Time.get_ticks_usec()
	var job: SolverJob = create_job(board, max_states)
	if job.is_finished():
		return job.result

	var gw: int = job.grid_w
	var gh: int = job.grid_h
	var nv: int = job.num_vehicles
	var h_idx: int = job.hero_idx
	var h_shift: int = h_idx * 3
	var h_goal: int = job.hero_goal_col
	var h_len: int = job.v_len[h_idx]
	var er_off: int = job.exit_row * gw
	var base_obs: int = job.obs_mask

	# Bucketed priority queue (f = g + h in 0..96) -> O(1) push/pop!
	var buckets: Array[Array] = []
	for _b: int in range(128):
		buckets.append([])

	var g_cost: Dictionary = {}
	var root: int = job.root_state
	g_cost[root] = 0
	var root_h: int = _heuristic_blockers(root, gw, er_off, h_idx, h_len, h_goal, nv, job.v_horiz, job.v_fixed, job.v_len)
	buckets[mini(127, root_h)].append(root)
	var min_f: int = mini(127, root_h)
	var explored: int = 0

	while true:
		while min_f < 128 and buckets[min_f].is_empty():
			min_f += 1
		if min_f >= 128:
			return {
				"status": STATUS_UNSOLVABLE,
				"solvable": false,
				"optimal_moves": -1,
				"states_explored": explored,
				"time_ms": float(Time.get_ticks_usec() - start_us) / 1000.0,
			}

		var cur: int = int(buckets[min_f].pop_back())
		var cur_g: int = int(g_cost[cur])
		var cur_h: int = _heuristic_blockers(cur, gw, er_off, h_idx, h_len, h_goal, nv, job.v_horiz, job.v_fixed, job.v_len)
		if cur_g + cur_h > min_f:
			continue

		explored += 1
		if ((cur >> h_shift) & 7) == h_goal:
			return {
				"status": STATUS_SOLVED,
				"solvable": true,
				"optimal_moves": cur_g,
				"states_explored": explored,
				"time_ms": float(Time.get_ticks_usec() - start_us) / 1000.0,
			}

		if g_cost.size() >= max_states:
			return {
				"status": STATUS_UNKNOWN,
				"solvable": false,
				"optimal_moves": -1,
				"states_explored": explored,
				"time_ms": float(Time.get_ticks_usec() - start_us) / 1000.0,
			}

		var occ: int = base_obs
		for i: int in range(nv):
			var pos: int = (cur >> (i * 3)) & 7
			var ln: int = job.v_len[i]
			if job.v_horiz[i] == 1:
				var bit0: int = job.v_fixed[i] * gw + pos
				occ |= (1 << bit0) | (1 << (bit0 + 1))
				if ln == 3:
					occ |= (1 << (bit0 + 2))
			else:
				var bit0: int = pos * gw + job.v_fixed[i]
				occ |= (1 << bit0) | (1 << (bit0 + gw))
				if ln == 3:
					occ |= (1 << (bit0 + gw + gw))

		var ng: int = cur_g + 1
		for i: int in range(nv):
			var shift: int = i * 3
			var pos: int = (cur >> shift) & 7
			var ln: int = job.v_len[i]
			var base_st: int = cur & ~(7 << shift)
			if job.v_horiz[i] == 1:
				var r_off: int = job.v_fixed[i] * gw
				var nc: int = pos - 1
				while nc >= 0 and (occ & (1 << (r_off + nc))) == 0:
					var nxt: int = base_st | (nc << shift)
					if not g_cost.has(nxt) or ng < int(g_cost[nxt]):
						g_cost[nxt] = ng
						var nf: int = mini(127, ng + _heuristic_blockers(nxt, gw, er_off, h_idx, h_len, h_goal, nv, job.v_horiz, job.v_fixed, job.v_len))
						buckets[nf].append(nxt)
						if nf < min_f:
							min_f = nf
					nc -= 1
				var rc: int = pos + ln
				var np: int = pos + 1
				while rc < gw and (occ & (1 << (r_off + rc))) == 0:
					var nxt_r: int = base_st | (np << shift)
					if not g_cost.has(nxt_r) or ng < int(g_cost[nxt_r]):
						g_cost[nxt_r] = ng
						var nf_r: int = mini(127, ng + _heuristic_blockers(nxt_r, gw, er_off, h_idx, h_len, h_goal, nv, job.v_horiz, job.v_fixed, job.v_len))
						buckets[nf_r].append(nxt_r)
						if nf_r < min_f:
							min_f = nf_r
					rc += 1
					np += 1
			else:
				var col_c: int = job.v_fixed[i]
				var nr: int = pos - 1
				while nr >= 0 and (occ & (1 << (nr * gw + col_c))) == 0:
					var nxt_u: int = base_st | (nr << shift)
					if not g_cost.has(nxt_u) or ng < int(g_cost[nxt_u]):
						g_cost[nxt_u] = ng
						var nf_u: int = mini(127, ng + _heuristic_blockers(nxt_u, gw, er_off, h_idx, h_len, h_goal, nv, job.v_horiz, job.v_fixed, job.v_len))
						buckets[nf_u].append(nxt_u)
						if nf_u < min_f:
							min_f = nf_u
					nr -= 1
				var dr: int = pos + ln
				var np_d: int = pos + 1
				while dr < gh and (occ & (1 << (dr * gw + col_c))) == 0:
					var nxt_d: int = base_st | (np_d << shift)
					if not g_cost.has(nxt_d) or ng < int(g_cost[nxt_d]):
						g_cost[nxt_d] = ng
						var nf_d: int = mini(127, ng + _heuristic_blockers(nxt_d, gw, er_off, h_idx, h_len, h_goal, nv, job.v_horiz, job.v_fixed, job.v_len))
						buckets[nf_d].append(nxt_d)
						if nf_d < min_f:
							min_f = nf_d
					dr += 1
					np_d += 1
	return {"status": STATUS_UNKNOWN, "solvable": false, "optimal_moves": -1, "states_explored": explored, "time_ms": 0.0}


static func _heuristic_blockers(
	st: int,
	gw: int,
	_er_off: int,
	h_idx: int,
	h_len: int,
	h_goal: int,
	nv: int,
	v_horiz: PackedByteArray,
	v_fixed: PackedByteArray,
	v_len: PackedByteArray
) -> int:
	var h_col: int = (st >> (h_idx * 3)) & 7
	if h_col == h_goal:
		return 0
	var exit_r: int = v_fixed[h_idx]
	var front_c: int = h_col + h_len
	var blockers: int = 0
	for i: int in range(nv):
		if i == h_idx:
			continue
		var pos: int = (st >> (i * 3)) & 7
		if v_horiz[i] == 0:
			var c: int = v_fixed[i]
			if c >= front_c and c < gw and pos <= exit_r and exit_r < pos + v_len[i]:
				blockers += 1
		else:
			if v_fixed[i] == exit_r and pos >= front_c:
				blockers += 1
	return 1 + blockers
