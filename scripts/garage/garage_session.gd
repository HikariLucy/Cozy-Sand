class_name GarageSession
extends RefCounted

## Cozy Sand — Pure Headless Garage Challenge Session (M9 Phase A/B/D).
## 100% decoupled from Arcade PuzzleSession & SandSimulation.
## Manages:
## - Authoritative GarageBoard state
## - Exact continuous-slide move counter (1 slide = 1 move; 0-delta = 0 moves)
## - Full Undo & Redo history stacks with redo invalidation on branch
## - Restart preserving initial board cleanly
## - Hint usage & special skill flags (no-hints, first-try, hero-backed-up)
## - Serializable live-state snapshot for seamless Android resume (Phase K)

var level: GarageLevelData = null
var board: GarageBoard = null
var move_count: int = 0
var is_won: bool = false
var hints_used: int = 0
var undo_count: int = 0
var restart_count: int = 0
var hero_moved_backward: bool = false
var total_session_moves_made: int = 0  # Tracks moves made during play (never inflated by undo/redo!)

var _undo_stack: Array[GarageMove] = []
var _redo_stack: Array[GarageMove] = []
var _events: Array[Dictionary] = []


func start_level(p_level: GarageLevelData) -> bool:
	if p_level == null:
		return false
	level = p_level.duplicate_level()
	board = GarageBoard.new()
	if not board.load_from_level(level):
		return false
	move_count = 0
	is_won = board.is_solved()
	hints_used = 0
	undo_count = 0
	restart_count = 0
	hero_moved_backward = false
	total_session_moves_made = 0
	_undo_stack.clear()
	_redo_stack.clear()
	_events.clear()
	_push_event("level_started", {"level_id": level.id, "number": level.number})
	return true


func restart() -> void:
	if level == null:
		return
	board = GarageBoard.new()
	board.load_from_level(level)
	move_count = 0
	is_won = board.is_solved()
	restart_count += 1
	hero_moved_backward = false
	_undo_stack.clear()
	_redo_stack.clear()
	_push_event("restarted", {"level_id": level.id})


func get_slide_bounds(vehicle_id: String) -> Vector2i:
	if board == null or is_won:
		return Vector2i.ZERO
	var idx: int = board.get_vehicle_index(vehicle_id)
	return board.get_slide_bounds(idx)


func apply_move(vehicle_id: String, delta: int) -> Dictionary:
	## Applies a single continuous slide of `delta` cells. Returns {ok, move, won, path_just_cleared}.
	if board == null or is_won:
		return {"ok": false, "reason": "not_playing"}
	if delta == 0:
		return {"ok": false, "reason": "zero_delta"}
	var idx: int = board.get_vehicle_index(vehicle_id)
	if idx < 0:
		return {"ok": false, "reason": "unknown_vehicle"}

	var was_clear: bool = board.is_exit_path_clear()
	var mv: GarageMove = board.apply_slide(idx, delta)
	if not mv.is_valid():
		_push_event("move_blocked", {"vehicle_id": vehicle_id, "delta": delta})
		return {"ok": false, "reason": "blocked"}

	move_count += 1
	total_session_moves_made += 1
	_undo_stack.append(mv)
	_redo_stack.clear()

	if idx == board.hero_index and delta < 0:
		hero_moved_backward = true

	var now_clear: bool = board.is_exit_path_clear()
	var path_just_cleared: bool = (not was_clear) and now_clear and (not mv.is_exit_move)
	if path_just_cleared:
		_push_event("exit_path_cleared", {"move_count": move_count})

	_push_event("move_applied", {
		"vehicle_id": mv.vehicle_id,
		"delta": mv.delta,
		"move_count": move_count,
		"is_exit_move": mv.is_exit_move,
	})

	if board.is_solved():
		is_won = true
		var medal: String = get_current_medal()
		_push_event("victory", {
			"level_id": level.id,
			"number": level.number,
			"moves": move_count,
			"optimal_moves": level.optimal_moves,
			"medal": medal,
			"hints_used": hints_used,
			"clean_first_try": (undo_count == 0 and restart_count == 0 and hints_used == 0),
			"hero_moved_backward": hero_moved_backward,
		})

	return {
		"ok": true,
		"move": mv,
		"won": is_won,
		"path_just_cleared": path_just_cleared,
	}


func can_undo() -> bool:
	return (not is_won) and (not _undo_stack.is_empty())


func can_redo() -> bool:
	return (not is_won) and (not _redo_stack.is_empty())


func undo() -> Dictionary:
	if not can_undo():
		return {"ok": false, "reason": "cannot_undo"}
	var last_mv: GarageMove = _undo_stack.pop_back()
	var rev: GarageMove = board.apply_slide(last_mv.vehicle_index, -last_mv.delta)
	if not rev.is_valid():
		# Fallback safety rebuild
		_undo_stack.append(last_mv)
		return {"ok": false, "reason": "undo_integrity_error"}
	_redo_stack.append(last_mv)
	move_count = maxi(0, move_count - 1)
	undo_count += 1
	_push_event("undo", {"vehicle_id": last_mv.vehicle_id, "move_count": move_count})
	return {"ok": true, "move": last_mv, "move_count": move_count}


func redo() -> Dictionary:
	if not can_redo():
		return {"ok": false, "reason": "cannot_redo"}
	var next_mv: GarageMove = _redo_stack.pop_back()
	var reapplied: GarageMove = board.apply_slide(next_mv.vehicle_index, next_mv.delta)
	if not reapplied.is_valid():
		_redo_stack.append(next_mv)
		return {"ok": false, "reason": "redo_integrity_error"}
	_undo_stack.append(next_mv)
	move_count += 1
	_push_event("redo", {"vehicle_id": next_mv.vehicle_id, "move_count": move_count})
	return {"ok": true, "move": next_mv, "move_count": move_count}


func register_hint_used() -> void:
	hints_used += 1
	_push_event("hint_used", {"hints_used": hints_used})


func get_current_medal() -> String:
	if level == null:
		return GarageRules.MEDAL_NONE
	return GarageRules.compute_medal(move_count, level.optimal_moves, level.silver_moves)


func get_state_key() -> int:
	return board.pack_state_int() if board != null else 0


func consume_events() -> Array[Dictionary]:
	var out: Array[Dictionary] = _events.duplicate(true)
	_events.clear()
	return out


func export_live_state() -> Dictionary:
	## Compact mid-puzzle snapshot persisted in SaveManager so Android background/kill resumes cleanly.
	if level == null or board == null or is_won:
		return {}
	var u_arr: Array[Dictionary] = []
	for m: GarageMove in _undo_stack:
		u_arr.append(m.to_dict())
	var r_arr: Array[Dictionary] = []
	for rm: GarageMove in _redo_stack:
		r_arr.append(rm.to_dict())
	return {
		"level_id": level.id,
		"level_number": level.number,
		"positions": board.get_positions_array(),
		"move_count": move_count,
		"hints_used": hints_used,
		"undo_count": undo_count,
		"restart_count": restart_count,
		"hero_moved_backward": hero_moved_backward,
		"undo_stack": u_arr,
		"redo_stack": r_arr,
	}


func restore_live_state(p_level: GarageLevelData, snap: Dictionary) -> bool:
	## Restores an exact mid-puzzle state including board positions, move count, and undo/redo history.
	if p_level == null or snap.is_empty():
		return false
	if str(snap.get("level_id", "")) != p_level.id:
		return false
	if not start_level(p_level):
		return false
	var pos_arr: Array = snap.get("positions", []) as Array
	if not board.restore_positions_array(pos_arr):
		# Invalid snapshot: cleanly stay on fresh start
		start_level(p_level)
		return false
	move_count = maxi(0, int(snap.get("move_count", 0)))
	hints_used = maxi(0, int(snap.get("hints_used", 0)))
	undo_count = maxi(0, int(snap.get("undo_count", 0)))
	restart_count = maxi(0, int(snap.get("restart_count", 0)))
	hero_moved_backward = bool(snap.get("hero_moved_backward", false))
	_undo_stack.clear()
	for u_raw: Variant in (snap.get("undo_stack", []) as Array):
		if u_raw is Dictionary:
			var um: GarageMove = GarageMove.from_dict(u_raw as Dictionary)
			if um.is_valid():
				_undo_stack.append(um)
	_redo_stack.clear()
	for r_raw: Variant in (snap.get("redo_stack", []) as Array):
		if r_raw is Dictionary:
			var rm: GarageMove = GarageMove.from_dict(r_raw as Dictionary)
			if rm.is_valid():
				_redo_stack.append(rm)
	is_won = board.is_solved()
	return true


func _push_event(kind: String, payload: Dictionary) -> void:
	var ev: Dictionary = payload.duplicate(true)
	ev["type"] = kind
	_events.append(ev)
