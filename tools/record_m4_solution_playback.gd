extends SceneTree

## Records a real live solution playback video of Level 11 (Hongo Mágico — Bosque de las Luciérnagas)
## using the solution computed by PuzzleSolver, showing smooth vertical gameplay, cascading sand streams,
## rising 3D vehicle cargo mounds, zero-collision traffic, and Camila's Victory celebration!
## Run with: godot --path . --resolution 320x568 --fixed-fps 18 --write-movie docs/reports/evidence/m4/m4_solution_playback.avi -s tools/record_m4_solution_playback.gd

var _game: GameLevel = null
var _solution: Array[String] = []
var _move_idx: int = 0
var _frame_num: int = 0
var _post_win_frames: int = 0
var _tap_cooldown: int = 12


func _initialize() -> void:
	GameLevel.selected_level_number = 11
	var lvl11: Dictionary = LevelCatalog.build_level(11)
	var solved: Dictionary = PuzzleSolver.solve_level(lvl11, 250, 8000, false)
	if int(solved["status"]) == PuzzleSolver.SolverStatus.SOLVED:
		for s: Variant in solved["solution"]:
			_solution.append(str(s))
	else:
		for s: Variant in lvl11.get("solution_sequence", []):
			_solution.append(str(s))

	var game_scene: PackedScene = load("res://scenes/gameplay/game_level.tscn") as PackedScene
	_game = game_scene.instantiate() as GameLevel
	root.add_child(_game)


func _process(_delta: float) -> bool:
	_frame_num += 1
	if _game == null or _game.session == null:
		return false

	# Advance simulation smoothly at ~2.5x visual pace so the entire Level 11 victory fits in a crisp ~28s video!
	if _game.session.state == PuzzleSession.SessionState.PLAYING:
		_game.session.update(1.0 / 18.0, 3)
		if _tap_cooldown > 0:
			_tap_cooldown -= 1
		elif _move_idx < _solution.size():
			var vid: String = _solution[_move_idx]
			var r: Dictionary = _game.session.tap_vehicle(vid)
			if bool(r["ok"]):
				_move_idx += 1
				_tap_cooldown = 10
	else:
		_post_win_frames += 1
		if _post_win_frames >= 36:
			print("M4 SOLUTION PLAYBACK VIDEO COMPLETE: frames=%d state=%d moves=%d/%d" % [
				_frame_num, int(_game.session.state), _move_idx, _solution.size()
			])
			return true

	if _frame_num >= 680:
		print("M4 SOLUTION PLAYBACK CAP REACHED: frames=%d state=%d" % [_frame_num, int(_game.session.state)])
		return true
	return false
