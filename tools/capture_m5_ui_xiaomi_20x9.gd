extends SceneTree

## Real 20:9 Xiaomi aspect ratio (324x720, proportional to 1220x2712) evidence capturer
## for Mobile Game UI & Artistic Identity (v0.6.2-m5).

const OUT_DIR: String = "res://docs/reports/evidence/m5_ui"
const TMP_SAVE: String = "user://tmp_m5_ui_xiaomi.json"


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	_run_captures()


func _run_captures() -> void:
	var sm: SaveManager = SaveManager.new(TMP_SAVE)
	sm.completed_levels = [1, 2, 3, 4, 5]
	sm.highest_unlocked_level = 6
	sm.unlocked_postcards = ["pc_01_sunset"]
	sm.sand_density_profile = GameFeelConfig.DENSITY_HIGH
	sm.save_data()

	var menu_scene: PackedScene = load("res://scenes/main/main.tscn") as PackedScene
	var menu: MainMenu = menu_scene.instantiate() as MainMenu
	root.add_child(menu)
	await _wait_frames(3)
	menu.save_manager = sm
	menu._refresh_progress_ui()
	await _wait_frames(24)
	await _save_shot("13_xiaomi_20x9_menu.png")
	menu.queue_free()
	await _wait_frames(3)

	var game_scene: PackedScene = load("res://scenes/gameplay/game_level.tscn") as PackedScene
	GameLevel.selected_level_number = 1
	var game: GameLevel = game_scene.instantiate() as GameLevel
	root.add_child(game)
	await _wait_frames(3)
	game.save_manager = sm
	game.load_level(1)
	await _wait_frames(10)
	await _save_shot("14_xiaomi_20x9_gameplay.png")
	game.queue_free()
	await _wait_frames(2)

	for p: String in [TMP_SAVE, TMP_SAVE + ".bak"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))

	CozyIcons.clear_cache()
	print("M5 MOBILE UI 20:9 XIAOMI EVIDENCE COMPLETE: 2 real screenshots saved.")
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
