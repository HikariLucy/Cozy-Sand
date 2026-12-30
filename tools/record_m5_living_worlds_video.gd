extends SceneTree

## Comparative Real Video Recorder for Living Worlds & Travel Journey (v0.6.3-m5).
## Records a real 450x800 @ 18 FPS AVI showcasing:
##  1. Navigable Visual Travel Map with Camila walking from Level 1 -> Level 2
##  2. Gameplay in Current 3D Miniature style -> live switch to Cozy Pixel Art Prototype (Beach L01)
##  3. Bosque L13 (Búho) in Pixel Art Prototype with multi-vehicle Alta 2x2 smooth sand avalanches (ZERO stripes!)
##  4. Grand Full-Size Postcard Reveal Ceremony -> manual tuck-into-diary glide animation!

const TMP_SAVE: String = "user://tmp_m5_lw_video.json"


func _initialize() -> void:
	_run()


func _run() -> void:
	var sm: SaveManager = SaveManager.new(TMP_SAVE)
	sm.completed_levels = [1, 2, 3, 4]
	sm.highest_unlocked_level = 5
	sm.unlocked_postcards = []
	sm.sand_density_profile = GameFeelConfig.DENSITY_HIGH
	sm.visual_style = "3d_miniature"
	sm.save_data()

	# 1. Navigable Visual Travel Map with animated Camila walking 4 -> 5! (42 frames)
	var menu_scene: PackedScene = load("res://scenes/main/main.tscn") as PackedScene
	var menu: MainMenu = menu_scene.instantiate() as MainMenu
	root.add_child(menu)
	await _wait_frames(2)
	menu.save_manager = sm
	menu._refresh_progress_ui()
	menu.open_travel_map(4, 5)
	await _wait_frames(48)
	menu.queue_free()
	await _wait_frames(2)

	# 2. Gameplay: Current 3D Miniature -> Live Toggle to Cozy Pixel Art Prototype (Beach L01)
	var game_scene: PackedScene = load("res://scenes/gameplay/game_level.tscn") as PackedScene
	GameLevel.selected_level_number = 1
	var game: GameLevel = game_scene.instantiate() as GameLevel
	root.add_child(game)
	await _wait_frames(2)
	game.save_manager = sm
	game.set_visual_style("3d_miniature")
	game.load_level(1)
	await _wait_frames(28)

	game.set_visual_style("pixel_art_prototype")
	var sol1: Array = game._current_level_data.get("solution_sequence", [])
	for k: int in range(mini(4, sol1.size())):
		game.session.tap_vehicle(str(sol1[k]))
		await _wait_frames(18)

	# 3. Bosque L13 (Búho) in Pixel Art Prototype: silky curved sand funnel with 5 vehicles!
	game.load_level(13)
	await _wait_frames(12)
	var sol13: Array = game._current_level_data.get("solution_sequence", [])
	for k13: int in range(mini(5, sol13.size())):
		game.session.tap_vehicle(str(sol13[k13]))
		await _wait_frames(16)
	await _wait_frames(24)

	# 4. Grand Postcard Reveal Ceremony -> manual confirm tuck-into-diary animation!
	var pc5: Dictionary = DestinationCatalog.get_postcard_for_level(5)
	game.get_postcard_reveal_modal().show_postcard_reveal(pc5)
	await _wait_frames(42)
	game.get_postcard_reveal_modal()._on_confirm_save_pressed()
	await _wait_frames(22)

	game.queue_free()
	await _wait_frames(2)
	for p: String in [TMP_SAVE, TMP_SAVE + ".bak"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))

	CozyIcons.clear_cache()
	PixelArtSprites.clear_cache()
	print("M5 LIVING WORLDS VIDEO RECORDING COMPLETE.")
	quit(0)


func _wait_frames(n: int) -> void:
	for _i: int in range(n):
		await process_frame
