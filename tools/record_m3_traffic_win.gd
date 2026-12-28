extends Control

## Real M3 Gameplay Video Recorder: Complete WON Playthrough of Level 6 (Palmera al Sol — 16 vehicles).
## Demonstrates multiple vehicles circulating simultaneously, yielding cleanly without any clipping,
## passing parked LONG_BUSes on ROAD_Z, drive-through departures on DEPART_ROAD_Z, calibrated colors,
## cascading sand streams, rising 3D sand mounds, and Victory overlay.

const SCRATCH_SAVE: String = "user://cozy_sand_m3_video_tmp.json"

var _game: GameLevel = null
var _solution: Array = []
var _step_idx: int = 0
var _frame: int = 0
var _victory_hold: int = 0


func _ready() -> void:
	var packed: PackedScene = load("res://scenes/gameplay/game_level.tscn") as PackedScene
	_game = packed.instantiate() as GameLevel
	add_child(_game)
	_game.save_manager.save_path = SCRATCH_SAVE
	_game.load_level(6)
	_solution = LevelCatalog.build_level(6)["solution_sequence"]


func _cleanup_tmp() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SCRATCH_SAVE))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SCRATCH_SAVE + ".bak"))


func _process(_delta: float) -> void:
	_frame += 1
	var s: PuzzleSession = _game.get_session()
	if s == null:
		return

	if s.state == PuzzleSession.SessionState.PLAYING:
		if _frame >= 18 and _frame % 5 == 0 and _step_idx < _solution.size() and s.get_reserved_slot_count() < 5:
			var r: Dictionary = s.tap_vehicle(str(_solution[_step_idx]))
			if bool(r["ok"]):
				var vn: StylizedVehicle3D = _game._vehicle_nodes.get(str(_solution[_step_idx]), null)
				if vn != null:
					vn.trigger_pop_feedback()
				_step_idx += 1
	elif s.state == PuzzleSession.SessionState.VICTORY:
		_victory_hold += 1
		if _victory_hold >= 48:
			_cleanup_tmp()
			print("[VIDEO M3] Level 6 complete at frame %d" % _frame)
			get_tree().quit(0)

	if _frame >= 1400:
		_cleanup_tmp()
		print("[VIDEO M3] Safety timeout at frame %d" % _frame)
		get_tree().quit(0)
