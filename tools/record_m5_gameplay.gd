extends SceneTree

## Records a real short M5 gameplay video (--fixed-fps 18 --write-movie)
## showcasing Level 11 (Bosque de las Luciérnagas — Hongo Mágico) live play:
## upgraded miniature 3D vehicles, twilight fireflies & lanterns, tactile sand shader,
## ribbon sand streams, rising 3D cargo mounds, and Camila's Victory screen!


func _initialize() -> void:
	_run_video()


func _run_video() -> void:
	var game_scene: PackedScene = load("res://scenes/gameplay/game_level.tscn") as PackedScene
	GameLevel.selected_level_number = 11
	var game: GameLevel = game_scene.instantiate() as GameLevel
	root.add_child(game)
	game.save_manager = SaveManager.new("user://tmp_m5_vid_ignore.json")
	await _wait_frames(18)

	var sol: Array = game._current_level_data.get("solution_sequence", [])
	var idx: int = 0
	var max_frames: int = 520
	var f: int = 0
	var tap_cooldown: int = 0

	while f < max_frames and game.session.state == PuzzleSession.SessionState.PLAYING:
		if tap_cooldown <= 0 and idx < sol.size():
			var res: Dictionary = game.session.tap_vehicle(str(sol[idx]))
			if bool(res.get("ok", false)):
				idx += 1
				tap_cooldown = 16
		else:
			tap_cooldown -= 1
		await process_frame
		f += 1

	# Hold briefly on Victory celebration (or mid-play culmination)
	await _wait_frames(36)

	for p: String in ["user://tmp_m5_vid_ignore.json", "user://tmp_m5_vid_ignore.json.bak"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))

	print("M5 GAMEPLAY VIDEO COMPLETE: frames=%d state=%d" % [f, int(game.session.state)])
	quit(0)


func _wait_frames(n: int) -> void:
	for _i: int in range(n):
		await process_frame
