class_name GarageHintSystem
extends RefCounted

## Cozy Sand — Unlimited Free 3-Stage Progressive Hint System (M9 Phase D.2).
## Always solves from the CURRENT arbitrary board state (never replays stale initial solution).
## - Stage 1: Highlight recommended vehicle
## - Stage 2: Show exact direction + distance arrow & target ghost on same board state
## - Stage 3: Allow executing the recommended move via explicit user confirmation
## Uses incremental non-blocking `GarageSolver.SolverJob` and discards stale jobs immediately
## whenever the board changes!

enum Stage {
	IDLE = 0,
	SEARCHING = 1,
	STAGE_1_VEHICLE = 2,
	STAGE_2_DIRECTION = 3,
	STAGE_3_CONFIRM = 4,
	UNAVAILABLE = 5,
}

var stage: Stage = Stage.IDLE
var cached_state_key: int = -1
var cached_move: GarageMove = null
var cached_remaining_moves: int = -1
var active_job: GarageSolver.SolverJob = null
var _pending_target_stage: Stage = Stage.STAGE_1_VEHICLE


func reset_and_cancel() -> void:
	if active_job != null:
		active_job.cancel()
		active_job = null
	stage = Stage.IDLE
	cached_state_key = -1
	cached_move = null
	cached_remaining_moves = -1


func on_board_changed(new_state_key: int) -> void:
	## Immediately cancels stale async searches and clears outdated hints if board state changed.
	if new_state_key != cached_state_key or active_job != null:
		reset_and_cancel()


func request_hint(session: GarageSession, synchronous: bool = false) -> Dictionary:
	## Advances the progressive 3-stage hint flow for `session`'s current board state.
	if session == null or session.board == null or session.is_won:
		reset_and_cancel()
		return get_hint_view_state()

	var cur_key: int = session.get_state_key()

	# If we already have a fresh solution for this exact state, escalate stage!
	if cached_state_key == cur_key and cached_move != null and active_job == null:
		match stage:
			Stage.STAGE_1_VEHICLE:
				stage = Stage.STAGE_2_DIRECTION
			Stage.STAGE_2_DIRECTION:
				stage = Stage.STAGE_3_CONFIRM
			Stage.STAGE_3_CONFIRM:
				# Waiting for explicit confirm_execute_hint() call
				pass
			_:
				stage = Stage.STAGE_1_VEHICLE
		return get_hint_view_state()

	# Start a fresh solver job for this state
	reset_and_cancel()
	cached_state_key = cur_key
	_pending_target_stage = Stage.STAGE_1_VEHICLE
	active_job = GarageSolver.create_job(session.board, GarageSolver.DEFAULT_MAX_STATES)
	stage = Stage.SEARCHING

	if synchronous:
		while active_job != null and not active_job.is_finished():
			active_job.step_chunk(20000)
		_consume_finished_job(session, cur_key)
	else:
		# Do one fast initial chunk right away — 95%+ of levels finish in < 3 ms on frame 0!
		step_async(session, 4500)

	return get_hint_view_state()


func step_async(session: GarageSession, chunk_expansions: int = 3500) -> bool:
	## Called from GarageLevel._process() while `stage == Stage.SEARCHING`.
	## Returns true when the hint transitions out of SEARCHING.
	if active_job == null or session == null or session.board == null:
		return false
	var cur_key: int = session.get_state_key()
	if cur_key != cached_state_key:
		reset_and_cancel()
		return true
	if active_job.step_chunk(chunk_expansions):
		_consume_finished_job(session, cur_key)
		return true
	return false


func confirm_execute_hint(session: GarageSession) -> Dictionary:
	## Stage 3 explicit confirmation: executes the recommended move on `session`.
	if session == null or session.board == null or session.is_won:
		return {"ok": false, "reason": "not_playing"}
	if stage != Stage.STAGE_3_CONFIRM or cached_move == null:
		return {"ok": false, "reason": "not_ready"}
	if session.get_state_key() != cached_state_key:
		reset_and_cancel()
		return {"ok": false, "reason": "stale_state"}
	var mv: GarageMove = cached_move
	reset_and_cancel()
	return session.apply_move(mv.vehicle_id, mv.delta)


func get_hint_view_state() -> Dictionary:
	return {
		"stage": int(stage),
		"searching": stage == Stage.SEARCHING,
		"move": cached_move,
		"vehicle_id": cached_move.vehicle_id if cached_move != null else "",
		"remaining_moves": cached_remaining_moves,
		"can_confirm": stage == Stage.STAGE_3_CONFIRM and cached_move != null,
	}


func _consume_finished_job(session: GarageSession, expected_key: int) -> void:
	if active_job == null:
		return
	var res: Dictionary = active_job.result
	active_job = null
	if session == null or session.get_state_key() != expected_key:
		reset_and_cancel()
		return
	if bool(res.get("solvable", false)) and res.get("first_move") != null:
		cached_move = res["first_move"] as GarageMove
		cached_remaining_moves = int(res.get("optimal_moves", 1))
		stage = _pending_target_stage
		session.register_hint_used()
	else:
		cached_move = null
		cached_remaining_moves = -1
		stage = Stage.UNAVAILABLE
