extends Control

## Real Gameplay Video Recorder #1: Complete WON Playthrough of Level 1 (Fresa de Verano).
## Run with: godot --path . --resolution 320x568 --fixed-fps 18 --write-movie docs/reports/evidence/m2/m2_playthrough_win.avi res://tools/record_m2_win.tscn

var _game: GameLevel = null
var _solution: Array = []
var _step_idx: int = 0
var _frame: int = 0
var _victory_hold: int = 0


func _ready() -> void:
	var packed: PackedScene = load("res://scenes/gameplay/game_level.tscn") as PackedScene
	_game = packed.instantiate() as GameLevel
	add_child(_game)
	_game.load_level(1)
	var data: Dictionary = LevelCatalog.build_level(1)
	_solution = data["solution_sequence"]


func _process(_delta: float) -> void:
	_frame += 1
	var s: PuzzleSession = _game.get_session()
	if s == null:
		return

	if s.state == PuzzleSession.SessionState.PLAYING:
		# Brief intact preview for first 18 frames (1 second), then dispatch solution vehicles smoothly
		if _frame >= 18 and _frame % 6 == 0 and _step_idx < _solution.size() and s.get_reserved_slot_count() < 5:
			var r: Dictionary = s.tap_vehicle(str(_solution[_step_idx]))
			if bool(r["ok"]):
				var vn: StylizedVehicle3D = _game._vehicle_nodes.get(str(_solution[_step_idx]), null)
				if vn != null:
					vn.trigger_pop_feedback()
				_step_idx += 1
	elif s.state == PuzzleSession.SessionState.VICTORY:
		_victory_hold += 1
		if _victory_hold >= 48:
			_game.save_manager.reset_progress()
			print("[VIDEO WIN] Completed cleanly at frame %d" % _frame)
			get_tree().quit(0)

	if _frame >= 1100:
		_game.save_manager.reset_progress()
		print("[VIDEO WIN] Safety timeout at frame %d" % _frame)
		get_tree().quit(0)
