extends SceneTree

## Cozy Sand — Garage Challenge Exact Solver & Hint Latency Benchmark (M9 Phase M/N).
## Benchmarks exact BFS, independent A* verifier, memory footprint, and arbitrary mid-state
## hint computation across all 100 levels.

func _init() -> void:
	print("=== Cozy Sand — Garage Solver & Hint Benchmark (100 Levels) ===")
	var levels: Array[GarageLevelData] = GarageLevelCatalog.get_all_levels()
	if levels.size() != 100:
		printerr("Need 100 levels!")
		quit(1)
		return

	var bfs_times: Array[float] = []
	var astar_times: Array[float] = []
	var hint_times: Array[float] = []
	var bfs_states_sum: int = 0
	var astar_states_sum: int = 0
	var max_mem_bytes: int = 0
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 424242

	for lvl: GarageLevelData in levels:
		var b: GarageBoard = GarageBoard.new()
		b.load_from_level(lvl)
		var r_bfs: Dictionary = GarageSolver.solve(b, 120000)
		var r_ast: Dictionary = GarageSolver.solve_astar_verify(b, 120000)
		bfs_times.append(float(r_bfs["time_ms"]))
		astar_times.append(float(r_ast["time_ms"]))
		bfs_states_sum += int(r_bfs["states_explored"])
		astar_states_sum += int(r_ast["states_explored"])
		max_mem_bytes = maxi(max_mem_bytes, int(r_bfs.get("approx_mem_bytes", 0)))

		# Simulate player making 2 random moves, then requesting a real-time hint!
		var sess: GarageSession = GarageSession.new()
		sess.start_level(lvl)
		for _k: int in range(2):
			if sess.is_won:
				break
			var vi: int = rng.randi_range(0, sess.board.vehicles.size() - 1)
			var bnd: Vector2i = sess.board.get_slide_bounds(vi)
			if bnd.y > 0:
				sess.apply_move(sess.board.vehicles[vi].id, 1)
			elif bnd.x < 0:
				sess.apply_move(sess.board.vehicles[vi].id, -1)
		if not sess.is_won:
			var t0: int = Time.get_ticks_usec()
			var hints: GarageHintSystem = GarageHintSystem.new()
			hints.request_hint(sess, true)
			hint_times.append(float(Time.get_ticks_usec() - t0) / 1000.0)

	bfs_times.sort()
	astar_times.sort()
	hint_times.sort()

	print("BFS   (100 lvls): avg=%.2fms | p50=%.2fms | p95=%.2fms | max=%.2fms | avg_states=%d | peak_mem=%.1f KB" % [
		_avg(bfs_times), _pct(bfs_times, 0.50), _pct(bfs_times, 0.95), bfs_times.back(),
		bfs_states_sum / 100, float(max_mem_bytes) / 1024.0
	])
	print("A*    (100 lvls): avg=%.2fms | p50=%.2fms | p95=%.2fms | max=%.2fms | avg_states=%d" % [
		_avg(astar_times), _pct(astar_times, 0.50), _pct(astar_times, 0.95), astar_times.back(),
		astar_states_sum / 100
	])
	print("HINTS (midstate): avg=%.2fms | p50=%.2fms | p95=%.2fms | max=%.2fms (n=%d)" % [
		_avg(hint_times), _pct(hint_times, 0.50), _pct(hint_times, 0.95),
		hint_times.back() if not hint_times.is_empty() else 0.0, hint_times.size()
	])
	quit(0)


func _avg(arr: Array[float]) -> float:
	if arr.is_empty():
		return 0.0
	var s: float = 0.0
	for v: float in arr:
		s += v
	return s / float(arr.size())


func _pct(arr: Array[float], p: float) -> float:
	if arr.is_empty():
		return 0.0
	return arr[clampi(int(floor(float(arr.size() - 1) * p)), 0, arr.size() - 1)]
