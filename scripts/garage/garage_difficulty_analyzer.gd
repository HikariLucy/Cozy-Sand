class_name GarageDifficultyAnalyzer
extends RefCounted

## Cozy Sand — Quantitative Difficulty & Puzzle Quality Analyzer for Garage Challenge (M9 Phase E).
## Measures real strategic depth beyond raw board fullness:
## - Optimal moves & BFS search space size
## - Occupancy ratio, vehicle & obstacle counts
## - Distinct required vehicles used in optimal solution
## - Preparatory moves before Camila's hero vehicle can move at all
## - Initial branching factor & first-move selectivity (how many legal moves actually stay optimal)
## - Composite difficulty score (0..100) & difficulty tier


static func analyze_level(level: GarageLevelData, precomputed_solver: Dictionary = {}) -> Dictionary:
	var board: GarageBoard = GarageBoard.new()
	if not board.load_from_level(level):
		return {"valid": false}

	var sol: Dictionary = precomputed_solver
	if sol.is_empty():
		sol = GarageSolver.solve(board)
	if not bool(sol.get("solvable", false)):
		return {"valid": false, "status": str(sol.get("status", "UNSOLVABLE"))}

	var opt: int = int(sol["optimal_moves"])
	var moves: Array = sol["moves"] as Array
	var explored: int = int(sol.get("states_explored", 0))
	var time_ms: float = float(sol.get("time_ms", 0.0))

	# Distinct vehicles actually moved in optimal solution + preparatory moves before first hero move
	var used_vehicles: Dictionary = {}
	var prep_moves: int = 0
	var hero_moved_yet: bool = false
	var hero_backed_up: bool = false
	var hero_id: String = board.get_hero().id if board.get_hero() != null else "hero"

	for m_raw: Variant in moves:
		var m: GarageMove = m_raw as GarageMove
		used_vehicles[m.vehicle_id] = true
		if m.vehicle_id == hero_id:
			hero_moved_yet = true
			if m.delta < 0:
				hero_backed_up = true
		elif not hero_moved_yet:
			prep_moves += 1

	# Initial branching factor (all legal first slides from starting board)
	var legal_first_moves: int = 0
	for i: int in range(board.vehicles.size()):
		var bnd: Vector2i = board.get_slide_bounds(i)
		legal_first_moves += absi(bnd.x) + absi(bnd.y)

	var occ_pct: float = level.get_occupancy_ratio() * 100.0
	var req_ratio: float = float(used_vehicles.size()) / float(maxi(1, level.vehicles.size()))

	# Composite difficulty score (0..100) weighted by true strategic depth
	var score: float = clampf(
		float(opt) * 2.4
		+ log(float(maxi(2, explored))) * 3.2
		+ float(prep_moves) * 1.4
		+ req_ratio * 12.0
		+ (4.0 if hero_backed_up else 0.0)
		+ float(level.obstacles.size()) * 1.5,
		4.0,
		100.0
	)
	var tier: String = GarageRules.classify_difficulty_tier(opt, level.chapter, level.grid_w)

	return {
		"valid": true,
		"id": level.id,
		"number": level.number,
		"name": level.name,
		"chapter": level.chapter,
		"destination_id": level.destination_id,
		"grid_size": "%dx%d" % [level.grid_w, level.grid_h],
		"vehicles": level.vehicles.size(),
		"obstacles": level.obstacles.size(),
		"occupancy_pct": snappedf(occ_pct, 0.1),
		"optimal_moves": opt,
		"silver_moves": GarageRules.compute_silver_threshold(opt),
		"required_vehicles": used_vehicles.size(),
		"preparatory_moves": prep_moves,
		"hero_backed_up": hero_backed_up,
		"initial_branching": legal_first_moves,
		"explored_states": explored,
		"solve_time_ms": snappedf(time_ms, 0.01),
		"difficulty_score": snappedf(score, 0.1),
		"difficulty_tier": tier,
		"signature": level.compute_structural_signature(),
	}
