extends SceneTree

## Real visual evidence capturer for M4 (Editor, PNG quantization, Destination 2,
## improved vertical gameplay framing, Levels 11/15/20, Diary with 4 Postcards, Postcards #3 & #4).

const OUT_DIR: String = "res://docs/reports/evidence/m4"


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	_run_captures()


func _run_captures() -> void:
	# 1. Visual Level Editor on Level 11 (Hongo Mágico) with live Solver & Difficulty metrics!
	var ed_scene: PackedScene = load("res://scenes/tools/level_editor.tscn") as PackedScene
	var editor: Control = ed_scene.instantiate() as Control
	root.add_child(editor)
	await _wait_frames(3)
	editor.load_campaign_level(11)
	editor.run_solver_now()
	editor.run_difficulty_now()
	await _wait_frames(4)
	await _save_shot("01_visual_editor_overview.png")

	# 2. Visual Level Editor after PNG/Image import & 6-color sand quantization!
	editor.import_png_file(ProjectSettings.globalize_path("res://assets/textures/camila/postcard_03_fireflies_trail.jpg"))
	await _wait_frames(4)
	await _save_shot("02_visual_editor_png_import.png")
	editor.queue_free()
	await _wait_frames(2)

	# 3. Main Menu: Destination Selector (Playa + Bosque live) & 4-Postcard Diary + Postcards #3 & #4
	var menu_scene: PackedScene = load("res://scenes/main/main.tscn") as PackedScene
	var menu: MainMenu = menu_scene.instantiate() as MainMenu
	root.add_child(menu)
	await _wait_frames(3)
	# Unlock all 20 levels & 4 postcards temporarily in memory for evidence screenshots
	menu.save_manager.highest_unlocked_level = 20
	for lv: int in range(1, 21):
		if not menu.save_manager.completed_levels.has(lv):
			menu.save_manager.completed_levels.append(lv)
	for pc_id: String in ["pc_01_sunset", "pc_02_farewell_beach", "pc_03_fireflies_trail", "pc_04_forest_moon"]:
		if not menu.save_manager.unlocked_postcards.has(pc_id):
			menu.save_manager.unlocked_postcards.append(pc_id)
	for b_id: String in ["badge_dest_01", "badge_dest_02"]:
		if not menu.save_manager.earned_badges.has(b_id):
			menu.save_manager.earned_badges.append(b_id)
	menu._refresh_progress_ui()
	menu.open_destinations_modal()
	await _wait_frames(3)
	await _save_shot("03_destinations_bosque_live.png")

	menu.open_memories_modal()
	await _wait_frames(3)
	await _save_shot("07_diary_4_postcards.png")

	menu.open_postcard_viewer("pc_03_fireflies_trail")
	await _wait_frames(3)
	await _save_shot("08_postcard_03_fireflies.png")

	menu.open_postcard_viewer("pc_04_forest_moon")
	await _wait_frames(3)
	await _save_shot("09_postcard_04_forest_moon.png")
	menu.queue_free()
	await _wait_frames(2)

	# 4. Improved Vertical Gameplay Framing + Bosque de las Luciérnagas Levels 11, 15 (mid-collection), 20!
	var game_scene: PackedScene = load("res://scenes/gameplay/game_level.tscn") as PackedScene
	GameLevel.selected_level_number = 11
	var game: GameLevel = game_scene.instantiate() as GameLevel
	root.add_child(game)
	await _wait_frames(4)
	await _save_shot("04_level_11_hongo_magico.png")

	# Level 15 mid-extraction with synchronized sand streams & rising 3D cargo mounds
	game.load_level(15)
	await _wait_frames(3)
	var sol15: Array = game._current_level_data.get("solution_sequence", [])
	for step_k: int in range(mini(4, sol15.size())):
		game.session.tap_vehicle(str(sol15[step_k]))
		for _f: int in range(28):
			await process_frame
	await _save_shot("05_level_15_hojas_otonales.png")

	# Level 20 Finale — Luna entre Árboles
	game.load_level(20)
	await _wait_frames(4)
	await _save_shot("06_level_20_luna_arboles.png")

	game.queue_free()
	await _wait_frames(2)
	print("M4 EVIDENCE CAPTURE COMPLETE: 9 real screenshots saved.")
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
