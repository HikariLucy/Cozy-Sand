extends Control

## Real Gameplay Video Recorder #2: Genuine DEFEAT Playthrough caused by wrong strategic order (Level 1).
## Run with: godot --path . --resolution 320x568 --fixed-fps 18 --write-movie docs/reports/evidence/m2/m2_playthrough_defeat.avi res://tools/record_m2_defeat.tscn

var _game: GameLevel = null
var _trap: Array = []
var _step_idx: int = 0
var _frame: int = 0
var _defeat_hold: int = 0


func _ready() -> void:
	var packed: PackedScene = load("res://scenes/gameplay/game_level.tscn") as PackedScene
	_game = packed.instantiate() as GameLevel
	add_child(_game)
	_game.load_level(1)
	var data: Dictionary = LevelCatalog.build_level(1)
	_trap = data["defeat_sequence"]


func _process(_delta: float) -> void:
	_frame += 1
	var s: PuzzleSession = _game.get_session()
	if s == null:
		return

	if s.state == PuzzleSession.SessionState.PLAYING:
		# Show a blocked tap attempt first at frame 16 so viewer sees blocked feedback, then send 5 wrong vehicles!
		if _frame == 16:
			s.tap_vehicle("v4_str_mini")
			var bn: StylizedVehicle3D = _game._vehicle_nodes.get("v4_str_mini", null)
			if bn != null:
				bn.trigger_blocked_feedback()
		elif _frame >= 30 and _frame % 10 == 0 and _step_idx < _trap.size():
			var r: Dictionary = s.tap_vehicle(str(_trap[_step_idx]))
			if bool(r["ok"]):
				var vn: StylizedVehicle3D = _game._vehicle_nodes.get(str(_trap[_step_idx]), null)
				if vn != null:
					vn.trigger_pop_feedback()
				_step_idx += 1
	elif s.state == PuzzleSession.SessionState.DEFEAT:
		_defeat_hold += 1
		if _defeat_hold >= 48:
			print("[VIDEO DEFEAT] Completed cleanly at frame %d" % _frame)
			get_tree().quit(0)

	if _frame >= 650:
		print("[VIDEO DEFEAT] Safety timeout at frame %d" % _frame)
		get_tree().quit(0)
