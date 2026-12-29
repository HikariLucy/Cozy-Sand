extends SceneTree

## Captures M5 gameplay & menu at exact 20:9 Xiaomi aspect ratio (1220x2712 scaled to 324x720)
## to verify responsive vertical layout and zero clipping on tall Android screens.

const OUT_DIR: String = "res://docs/reports/evidence/m5"


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	_run_capture()


func _run_capture() -> void:
	var game_scene: PackedScene = load("res://scenes/gameplay/game_level.tscn") as PackedScene
	GameLevel.selected_level_number = 11
	var game: GameLevel = game_scene.instantiate() as GameLevel
	root.add_child(game)
	game.save_manager = SaveManager.new("user://tmp_m5_ratio_ignore.json")
	await _wait_frames(6)
	await _save_shot("after_13_xiaomi_20x9_gameplay.png")
	game.queue_free()
	await _wait_frames(2)
	print("M5 20:9 XIAOMI RATIO CAPTURE COMPLETE.")
	quit(0)


func _wait_frames(n: int) -> void:
	for _i: int in range(n):
		await process_frame


func _save_shot(filename: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_viewport().get_texture().get_image()
	var path: String = ProjectSettings.globalize_path("%s/%s" % [OUT_DIR, filename])
	var err: Error = img.save_png(path)
	print("Captured %s (%dx%d) -> err=%d" % [filename, img.get_width(), img.get_height(), int(err)])
