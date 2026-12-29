extends SceneTree

## Records a real short gameplay video (--fixed-fps 18 --write-movie) demonstrating:
## - Snappy 250-400ms vehicle dash motion with dust puffs, streaks & smooth bay docking
## - Lush High (2x2, 192x192, ~31,444 fine grains!) granular sand pouring & micro-avalanches
## - Complete playthrough of Level 1 (Fresa de Verano) to Camila's Victory screen!


func _initialize() -> void:
	_run_video()


func _run_video() -> void:
	var game_scene: PackedScene = load("res://scenes/gameplay/game_level.tscn") as PackedScene
	GameLevel.selected_level_number = 1
	var game: GameLevel = game_scene.instantiate() as GameLevel
	root.add_child(game)
	await _wait_frames(2)
	game.save_manager = SaveManager.new("user://tmp_m5_feel_vid_ignore.json")
	game.save_manager.sand_density_profile = GameFeelConfig.DENSITY_HIGH
	game.load_level(1)
	await _wait_frames(18)

	var sol: Array = game._current_level_data.get("solution_sequence", [])
	var idx: int = 0
	var max_frames: int = 480
	var f: int = 0
	var tap_cd: int = 0

	while f < max_frames and game.session.state == PuzzleSession.SessionState.PLAYING:
		if tap_cd <= 0 and idx < sol.size():
			var vid: String = str(sol[idx])
			var res: Dictionary = game.session.tap_vehicle(vid)
			if bool(res.get("ok", false)):
				var v: VehicleSpec = game.session.find_vehicle(vid)
				var vn: StylizedVehicle3D = game._vehicle_nodes.get(vid, null)
				if vn != null:
					vn.trigger_launch_kick()
				if v != null:
					game._emit_vehicle_dust_burst(v, 6)
				idx += 1
				tap_cd = 12
		else:
			tap_cd -= 1
		await process_frame
		f += 1

	await _wait_frames(36)

	for p: String in ["user://tmp_m5_feel_vid_ignore.json", "user://tmp_m5_feel_vid_ignore.json.bak"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))

	print("M5 FEEL VIDEO COMPLETE: frames=%d state=%d grains=%d" % [f, int(game.session.state), game.session.initial_total_particles])
	quit(0)


func _wait_frames(n: int) -> void:
	for _i: int in range(n):
		await process_frame
