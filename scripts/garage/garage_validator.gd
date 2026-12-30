class_name GarageValidator
extends RefCounted

## Cozy Sand — Strict Offline & Runtime Validator for Garage Challenge Levels (M9 Phase B/E/N).
## Verifies:
## - Valid grid size (6x6 or 7x7), valid exit_row, valid destination/chapter IDs
## - Exactly 1 hero vehicle (horizontal, length 2, on exit_row)
## - Zero overlaps, zero out-of-bounds vehicles or obstacles
## - Puzzle does NOT start already solved
## - Exact BFS solvability + optional independent A* optimality cross-check
## - Exact playback verification on real GarageSession (including medals achievability)


static func validate_level(level: GarageLevelData, verify_astar: bool = false, max_states: int = GarageSolver.DEFAULT_MAX_STATES) -> Dictionary:
	var errors: Array[String] = []
	if level == null:
		return {"valid": false, "errors": ["Nivel nulo"], "solver": {}}

	if level.id == "" or level.number < 1:
		errors.append("ID o número inválido (%s / %d)" % [level.id, level.number])
	if level.grid_w < GarageRules.MIN_BOARD_SIZE or level.grid_w > GarageRules.MAX_BOARD_SIZE:
		errors.append("grid_w fuera de rango: %d" % level.grid_w)
	if level.grid_h < GarageRules.MIN_BOARD_SIZE or level.grid_h > GarageRules.MAX_BOARD_SIZE:
		errors.append("grid_h fuera de rango: %d" % level.grid_h)
	if level.exit_row < 0 or level.exit_row >= level.grid_h:
		errors.append("exit_row fuera de rango: %d" % level.exit_row)
	if level.vehicles.size() > GarageRules.MAX_PACKED_VEHICLES:
		errors.append("Demasiados vehículos (%d > %d)" % [level.vehicles.size(), GarageRules.MAX_PACKED_VEHICLES])

	var hero_count: int = 0
	var seen_ids: Dictionary = {}
	for v: GarageVehicle in level.vehicles:
		if v.id == "" or seen_ids.has(v.id):
			errors.append("ID de vehículo duplicado o vacío: %s" % v.id)
		seen_ids[v.id] = true
		if v.length < 2 or v.length > 3:
			errors.append("Longitud inválida para %s: %d" % [v.id, v.length])
		if v.is_hero:
			hero_count += 1
			if not v.is_horizontal:
				errors.append("El vehículo protagonista debe ser horizontal")
			if v.row != level.exit_row:
				errors.append("El protagonista no está en exit_row (%d != %d)" % [v.row, level.exit_row])
			if v.length != 2:
				errors.append("El protagonista debe tener longitud 2")
	if hero_count != 1:
		errors.append("Debe existir exactamente 1 protagonista (actual=%d)" % hero_count)

	var board: GarageBoard = GarageBoard.new()
	if not board.load_from_level(level):
		errors.append("Superposición o fuera de límites detectada en el tablero inicial")
	if board.is_solved():
		errors.append("El tablero comienza ya resuelto")

	if not errors.is_empty():
		return {"valid": false, "errors": errors, "solver": {}}

	var sol: Dictionary = GarageSolver.solve(board, max_states)
	if not bool(sol.get("solvable", false)):
		errors.append("No se encontró solución exacta (status=%s)" % str(sol.get("status", "")))
		return {"valid": false, "errors": errors, "solver": sol}

	var opt: int = int(sol["optimal_moves"])
	if opt < 1:
		errors.append("optimal_moves debe ser >= 1")

	if verify_astar:
		var astar: Dictionary = GarageSolver.solve_astar_verify(board, max_states)
		if not bool(astar.get("solvable", false)) or int(astar.get("optimal_moves", -1)) != opt:
			errors.append("Discrepancia BFS (%d) vs A* (%d)" % [opt, int(astar.get("optimal_moves", -1))])

	# Replay solution on real GarageSession!
	var sess: GarageSession = GarageSession.new()
	var test_lvl: GarageLevelData = level.duplicate_level()
	test_lvl.optimal_moves = opt
	test_lvl.silver_moves = GarageRules.compute_silver_threshold(opt)
	if not sess.start_level(test_lvl):
		errors.append("GarageSession no pudo iniciar el nivel")
	else:
		var mv_list: Array = sol["moves"] as Array
		for m_raw: Variant in mv_list:
			var m: GarageMove = m_raw as GarageMove
			var res: Dictionary = sess.apply_move(m.vehicle_id, m.delta)
			if not bool(res.get("ok", false)):
				errors.append("Movimiento de solución rechazado en sesión: %s (%d)" % [m.vehicle_id, m.delta])
				break
		if not sess.is_won:
			errors.append("La reproducción de la solución no alcanzó victoria en GarageSession")
		elif sess.move_count != opt:
			errors.append("Conteo de movimientos (%d) difiere del óptimo (%d)" % [sess.move_count, opt])
		elif sess.get_current_medal() != GarageRules.MEDAL_GOLD:
			errors.append("La solución óptima no otorgó Medalla de Oro")

	return {
		"valid": errors.is_empty(),
		"errors": errors,
		"solver": sol,
	}
