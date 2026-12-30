extends SceneTree

## Real Navigation & Gameplay Video Recorder for Mobile Game UI & Artistic Identity (v0.6.2-m5).
## Records a real 320x568 @ 18 FPS AVI showcasing:
##  1. Full-bleed Beach Main Menu with living cruising toy cars & breathing Hero CTA
##  2. Elastic pop-in of Destinations Postcard Plaques -> Winding Stepping-Stone Journey Map
##  3. Smooth warm sand-curtain scene transition into Level 1 (Fresa de Verano, Alta 2x2)
##  4. Active gameplay: fast 4x-6x vehicle dash, dust trails, pouring 2x2 fine sand, HUD progress
##  5. Crafted Pause modal -> Resume -> Celebratory Victory screen (sunbeams, confetti, 3 stars!)
##
## Run with:
##   Godot --path . --resolution 320x568 --fixed-fps 18 --write-movie docs/reports/evidence/m5_ui/m5_ui_navigation_gameplay.avi --script res://tools/record_m5_ui_video.gd

const TMP_SAVE: String = "user://tmp_m5_ui_video.json"


func _initialize() -> void:
	_run_movie()


func _run_movie() -> void:
	var sm: SaveManager = SaveManager.new(TMP_SAVE)
	sm.completed_levels = [1, 2, 3, 4, 5]
	sm.highest_unlocked_level = 6
	sm.unlocked_postcards = ["pc_01_sunset"]
	sm.sand_density_profile = GameFeelConfig.DENSITY_HIGH
	sm.save_data()

	# 1. Full-Bleed Immersive Beach Main Menu (2.5s @ 18fps = 45 frames)
	var menu_scene: PackedScene = load("res://scenes/main/main.tscn") as PackedScene
	var menu: MainMenu = menu_scene.instantiate() as MainMenu
	root.add_child(menu)
	await _wait_frames(2)
	menu.save_manager = sm
	menu._refresh_progress_ui()
	await _wait_frames(45)

	# 2. Destinations Postcard Plaques modal pop-in (2.0s = 36 frames)
	menu.open_destinations_modal()
	await _wait_frames(36)

	# 3. Winding Stepping-Stone Journey Path pop-in (2.2s = 40 frames)
	menu.open_levels_modal("dest_01_cherry_beach")
	await _wait_frames(40)
	menu.close_all_modals()
	await _wait_frames(12)
	menu.queue_free()
	await _wait_frames(2)

	# 4. Live Gameplay — Level 1 (Fresa de Verano) at High (2x2, ~32k grains)
	var game_scene: PackedScene = load("res://scenes/gameplay/game_level.tscn") as PackedScene
	GameLevel.selected_level_number = 1
	var game: GameLevel = game_scene.instantiate() as GameLevel
	root.add_child(game)
	await _wait_frames(2)
	game.save_manager = sm
	game.save_manager.sand_density_profile = GameFeelConfig.DENSITY_HIGH
	game.load_level(1)
	await _wait_frames(18)

	# Execute solution moves sequentially to show snappy dash, dust trails & lush 2x2 sand pouring!
	var sol: Array = game._current_level_data.get("solution_sequence", [])
	for idx: int in range(mini(6, sol.size())):
		var vid: String = str(sol[idx])
		var res: Dictionary = game.session.tap_vehicle(vid)
		if bool(res.get("ok", false)):
			var v: VehicleSpec = game.session.find_vehicle(vid)
			var vn: StylizedVehicle3D = game._vehicle_nodes.get(vid, null)
			if vn != null:
				vn.trigger_launch_kick()
			if v != null:
				game._emit_vehicle_dust_burst(v, 6)
		await _wait_frames(18)

	# 5. Open crafted Pause modal briefly (1.6s = 28 frames) -> Resume
	game.open_pause()
	await _wait_frames(28)
	game.close_pause()
	await _wait_frames(24)

	# 6. Celebratory Victory Overlay with rotating golden sunbeams, confetti & 3 bouncing stars! (3.0s = 54 frames)
	game._end_overlay_shown = true
	game._show_victory_overlay()
	await _wait_frames(54)

	game.queue_free()
	await _wait_frames(2)
	for p: String in [TMP_SAVE, TMP_SAVE + ".bak"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))

	CozyIcons.clear_cache()
	print("M5 MOBILE UI VIDEO RECORDING COMPLETE.")
	quit(0)


func _wait_frames(n: int) -> void:
	for _i: int in range(n):
		await process_frame
