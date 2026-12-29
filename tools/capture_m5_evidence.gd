extends SceneTree

## Real visual evidence capturer for M5 — Visual Travel Experience & Cozy Craftsmanship.
## Captures "After" screenshots matching M4 "Before" baselines plus new M5 showcases:
## - Main Menu (Playa de las Cerezas & Bosque de las Luciérnagas travel journal backdrops)
## - 10-Destination Travel Map, 2-Column Level Grid, 4-Postcard Diary, Clean Player Settings
## - Gameplay: Beach L01, Forest L11, Mid-Collection L15 (streams + glowing bays + cargo), L05 30-vehicle showcase
## - Victory & Defeat overlays (with Camila & keepsake artwork)

const OUT_DIR: String = "res://docs/reports/evidence/m5"


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	_run_captures()


func _run_captures() -> void:
	var menu_scene: PackedScene = load("res://scenes/main/main.tscn") as PackedScene
	var menu: MainMenu = menu_scene.instantiate() as MainMenu
	root.add_child(menu)
	await _wait_frames(4)

	# Use isolated in-memory SaveManager so real user progress is never touched
	menu.save_manager = SaveManager.new("user://tmp_m5_evidence_ignore.json")
	menu.save_manager.highest_unlocked_level = 1
	menu.save_manager.completed_levels.clear()
	menu._refresh_progress_ui()
	await _wait_frames(4)
	await _save_shot("after_01_menu_beach.png")

	# Unlock through Level 15 so Main Menu switches to Bosque de las Luciérnagas backdrop & hero card
	menu.save_manager.highest_unlocked_level = 15
	for lv: int in range(1, 15):
		menu.save_manager.completed_levels.append(lv)
	menu.save_manager.unlocked_destinations = ["dest_01_cherry_beach", "dest_02_firefly_forest"]
	menu.save_manager.completed_destinations = ["dest_01_cherry_beach"]
	menu.save_manager.unlocked_postcards = [
		"pc_01_sunset", "pc_02_farewell_beach", "pc_03_fireflies_trail", "pc_04_forest_moon"
	]
	menu.save_manager.earned_badges = ["badge_dest_01", "badge_dest_02"]
	menu._refresh_progress_ui()
	await _wait_frames(4)
	await _save_shot("after_02_menu_forest.png")

	# 10-Destination Travel Map
	menu.open_destinations_modal()
	await _wait_frames(3)
	await _save_shot("after_03_destinations_10.png")

	# 2-Column Cozy Level Grid (Playa de las Cerezas)
	menu.open_levels_modal("dest_01_cherry_beach")
	await _wait_frames(3)
	await _save_shot("after_04_levels_grid.png")

	# Clean Player-Only Settings Modal (ZERO Dev/Editor options!)
	menu.open_settings_modal()
	await _wait_frames(3)
	await _save_shot("after_11_settings_clean.png")

	# Camila's Visual Travel Diary (4 illustrated postcards + 2 badges)
	menu.open_memories_modal()
	await _wait_frames(3)
	await _save_shot("after_12_diary.png")

	menu.queue_free()
	await _wait_frames(2)

	# Gameplay: Destination 1 — Playa de las Cerezas (Level 1 — Fresa de Verano)
	var game_scene: PackedScene = load("res://scenes/gameplay/game_level.tscn") as PackedScene
	GameLevel.selected_level_number = 1
	var game: GameLevel = game_scene.instantiate() as GameLevel
	root.add_child(game)
	game.save_manager = SaveManager.new("user://tmp_m5_evidence_ignore.json")
	await _wait_frames(6)
	await _save_shot("after_05_beach_l01.png")

	# Gameplay: Destination 2 — Bosque de las Luciérnagas (Level 11 — Hongo Mágico)
	game.load_level(11)
	await _wait_frames(6)
	await _save_shot("after_06_forest_l11.png")

	# Gameplay Mid-Collection: Level 15 (Hojas Otoñales) with ribbon sand streams & rising 3D cargo mounds
	game.load_level(15)
	await _wait_frames(4)
	var sol15: Array = game._current_level_data.get("solution_sequence", [])
	for step_k: int in range(mini(5, sol15.size())):
		game.session.tap_vehicle(str(sol15[step_k]))
		for _f: int in range(26):
			await process_frame
	await _save_shot("after_07_gameplay_collecting.png")

	# Miniature 3D Vehicles Showcase: Level 5 (Cerezas de Camila — 30 vehicles, all 3 classes & 6 calibrated colors)
	game.load_level(5)
	await _wait_frames(6)
	await _save_shot("after_08_vehicles_showcase.png")

	# Victory Overlay (on Level 11 with Camila celebratory art & keepsake artwork)
	game.load_level(11)
	await _wait_frames(4)
	game._show_victory_overlay()
	await _wait_frames(6)
	await _save_shot("after_09_victory.png")

	# Defeat Overlay (with Camila supportive art, zero monetization!)
	game.load_level(11)
	await _wait_frames(4)
	game._show_defeat_overlay()
	await _wait_frames(4)
	await _save_shot("after_10_defeat.png")

	game.queue_free()
	await _wait_frames(2)

	# Clean up temp save file
	for p: String in ["user://tmp_m5_evidence_ignore.json", "user://tmp_m5_evidence_ignore.json.bak"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))

	print("M5 EVIDENCE CAPTURE COMPLETE: 12 real screenshots saved.")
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
