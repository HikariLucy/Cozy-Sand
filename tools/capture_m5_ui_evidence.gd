extends SceneTree

## Real visual evidence capturer for Mobile Game UI & Artistic Identity (v0.6.2-m5).
## Captures all 12 redesigned screens at 450x800 (matching 9:16 portrait layout):
##  01_menu_beach_immersive.png
##  02_menu_forest_immersive.png
##  03_destinations_postcards.png
##  04_levels_journey_path.png
##  05_gameplay_beach_hud.png
##  06_gameplay_forest_hud.png
##  07_pause_modal.png
##  08_victory_celebration.png
##  09_defeat_modal.png
##  10_settings_crafted.png
##  11_confirm_reset_modal.png
##  12_diary_crafted.png

const OUT_DIR: String = "res://docs/reports/evidence/m5_ui"
const TMP_SAVE: String = "user://tmp_m5_ui_evidence.json"


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	_run_captures()


func _run_captures() -> void:
	# Prepare a realistic progressed save (levels 1-5 done, 1 postcard unlocked) for Beach menu & Journey map
	var sm: SaveManager = SaveManager.new(TMP_SAVE)
	sm.completed_levels = [1, 2, 3, 4, 5]
	sm.highest_unlocked_level = 6
	sm.unlocked_postcards = ["pc_01_sunset"]
	sm.total_victories = 5
	sm.sand_density_profile = GameFeelConfig.DENSITY_HIGH
	sm.save_data()

	var menu_scene: PackedScene = load("res://scenes/main/main.tscn") as PackedScene
	var menu: MainMenu = menu_scene.instantiate() as MainMenu
	root.add_child(menu)
	await _wait_frames(3)
	menu.save_manager = sm
	menu._refresh_progress_ui()
	await _wait_frames(25)
	await _save_shot("01_menu_beach_immersive.png")

	# 03. Destinations Postcard Plaques
	menu.open_destinations_modal()
	await _wait_frames(26)
	await _save_shot("03_destinations_postcards.png")
	menu.close_all_modals()
	await _wait_frames(6)

	# 04. Winding Stepping-Stone Journey Level Map (Playa de las Cerezas, L1-L5 cleared, L6 active!)
	menu.open_levels_modal("dest_01_cherry_beach")
	await _wait_frames(26)
	await _save_shot("04_levels_journey_path.png")
	menu.close_all_modals()
	await _wait_frames(6)

	# 10. Crafted Settings Modal (from Menu, showing icons & Densidad de Arena selector, zero Dev buttons)
	menu.open_settings_modal()
	await _wait_frames(26)
	await _save_shot("10_settings_crafted.png")

	# 11. Safe Reset Confirmation Modal
	menu.open_reset_confirm_modal()
	await _wait_frames(26)
	await _save_shot("11_confirm_reset_modal.png")
	menu.close_all_modals()
	await _wait_frames(6)

	# 12. Camila Travel Diary (with Postcard 1 unlocked + 2-4 previewed)
	menu.open_memories_modal()
	await _wait_frames(26)
	await _save_shot("12_diary_crafted.png")
	menu.close_all_modals()
	await _wait_frames(6)

	# 02. Firefly Forest Full-Bleed Immersive Menu (progress at Level 12)
	sm.completed_levels = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11]
	sm.highest_unlocked_level = 12
	sm.unlocked_postcards = ["pc_01_sunset", "pc_02_farewell_beach"]
	sm.earned_badges = ["badge_dest_01"]
	sm.save_data()
	menu._refresh_progress_ui()
	await _wait_frames(28)
	await _save_shot("02_menu_forest_immersive.png")

	menu.queue_free()
	await _wait_frames(3)

	# --- GAMEPLAY SCREENS ---
	var game_scene: PackedScene = load("res://scenes/gameplay/game_level.tscn") as PackedScene
	GameLevel.selected_level_number = 1
	var game: GameLevel = game_scene.instantiate() as GameLevel
	root.add_child(game)
	await _wait_frames(3)
	game.save_manager = sm
	game.save_manager.sand_density_profile = GameFeelConfig.DENSITY_HIGH

	# 05. Beach Gameplay HUD (Level 1 — Fresa de Verano, Alta 2x2)
	game.load_level(1)
	await _wait_frames(10)
	await _save_shot("05_gameplay_beach_hud.png")

	# 07. Dedicated Crafted Pause Modal
	game.open_pause()
	await _wait_frames(26)
	await _save_shot("07_pause_modal.png")
	game.close_pause()
	await _wait_frames(10)

	# 06. Firefly Forest Gameplay Mid-Action (Level 11 — Hongo Mágico, pouring 2x2 sand + vehicles in bays!)
	game.load_level(11)
	await _wait_frames(6)
	var sol11: Array = game._current_level_data.get("solution_sequence", [])
	for k: int in range(mini(4, sol11.size())):
		game.session.tap_vehicle(str(sol11[k]))
		var v: VehicleSpec = game.session.find_vehicle(str(sol11[k]))
		if v != null:
			game._emit_vehicle_dust_burst(v, 5)
		for _f: int in range(14):
			await process_frame
	await _save_shot("06_gameplay_forest_hud.png")

	# 08. Celebratory Animated Victory Overlay (golden sunbeams, confetti, 3 bouncing stars!)
	game._end_overlay_shown = true
	game._show_victory_overlay()
	await _wait_frames(44)
	await _save_shot("08_victory_celebration.png")

	# 09. Crafted Defeat Modal
	game.load_level(1)
	await _wait_frames(6)
	game._end_overlay_shown = true
	game._show_defeat_overlay()
	await _wait_frames(28)
	await _save_shot("09_defeat_modal.png")

	game.queue_free()
	await _wait_frames(2)

	for p: String in [TMP_SAVE, TMP_SAVE + ".bak"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))

	CozyIcons.clear_cache()
	print("M5 MOBILE UI CRAFT EVIDENCE COMPLETE: 12 real screenshots saved.")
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
