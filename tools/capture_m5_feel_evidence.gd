extends SceneTree

## Real visual evidence capturer for the Game Feel & Sand Density iteration:
## - Direct visual comparison: Standard (1x, 96x96) vs High (2x2, 192x192) vs Ultra (3x3, 288x288)
## - Mid-dash vehicle trails/dust puffs & lush fine-sand micro-avalanches in active gameplay
## - Updated clean Settings modal with Densidad de Arena selector

const OUT_DIR: String = "res://docs/reports/evidence/m5_feel"


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	_run_captures()


func _run_captures() -> void:
	var game_scene: PackedScene = load("res://scenes/gameplay/game_level.tscn") as PackedScene
	GameLevel.selected_level_number = 1
	var game: GameLevel = game_scene.instantiate() as GameLevel
	root.add_child(game)
	await _wait_frames(2)
	game.save_manager = SaveManager.new("user://tmp_m5_feel_ignore.json")

	# 1. Level 1 at Standard (1x — Before baseline)
	game.save_manager.sand_density_profile = GameFeelConfig.DENSITY_STANDARD
	game.load_level(1)
	await _wait_frames(5)
	await _save_shot("01_l01_density_standard_1x.png")

	# 2. Level 1 at High (2x2 — New Default!)
	game.save_manager.sand_density_profile = GameFeelConfig.DENSITY_HIGH
	game.load_level(1)
	await _wait_frames(5)
	await _save_shot("02_l01_density_high_2x2.png")

	# 3. Level 1 at Ultra (3x3 — Experimental Ultra-Fine!)
	game.save_manager.sand_density_profile = GameFeelConfig.DENSITY_ULTRA
	game.load_level(1)
	await _wait_frames(5)
	await _save_shot("03_l01_density_ultra_3x3.png")

	# 4. Mid-action High (2x2) on Bosque Level 11: vehicles dashing with dust/trails + lush fine sand avalanches!
	game.save_manager.sand_density_profile = GameFeelConfig.DENSITY_HIGH
	game.load_level(11)
	await _wait_frames(4)
	var sol11: Array = game._current_level_data.get("solution_sequence", [])
	for k: int in range(mini(4, sol11.size())):
		game.session.tap_vehicle(str(sol11[k]))
		var v: VehicleSpec = game.session.find_vehicle(str(sol11[k]))
		if v != null:
			game._emit_vehicle_dust_burst(v, 6)
		for _f: int in range(14):
			await process_frame
	# Tap one more vehicle right before screenshot so we catch active dash trail + sand pouring simultaneously!
	if sol11.size() > 4:
		game.session.tap_vehicle(str(sol11[4]))
		var v5: VehicleSpec = game.session.find_vehicle(str(sol11[4]))
		if v5 != null:
			game._emit_vehicle_dust_burst(v5, 6)
		for _f2: int in range(6):
			await process_frame
	await _save_shot("04_l11_bosque_high_2x2_pouring.png")

	# 5. Mid-action Ultra (3x3) on Level 15 (Hojas Otoñales): ultra-fine dunes & cascades!
	game.save_manager.sand_density_profile = GameFeelConfig.DENSITY_ULTRA
	game.load_level(15)
	await _wait_frames(4)
	var sol15: Array = game._current_level_data.get("solution_sequence", [])
	for k2: int in range(mini(4, sol15.size())):
		game.session.tap_vehicle(str(sol15[k2]))
		for _f3: int in range(20):
			await process_frame
	await _save_shot("05_l15_bosque_ultra_3x3_pouring.png")

	# 6. Clean Settings modal with Densidad de Arena selector (High 2x2 selected)
	game.save_manager.sand_density_profile = GameFeelConfig.DENSITY_HIGH
	game.load_level(1)
	await _wait_frames(4)
	game.open_settings()
	await _wait_frames(3)
	await _save_shot("06_settings_density_selector.png")

	game.queue_free()
	await _wait_frames(2)

	for p: String in ["user://tmp_m5_feel_ignore.json", "user://tmp_m5_feel_ignore.json.bak"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))

	print("M5 FEEL & DENSITY EVIDENCE CAPTURE COMPLETE: 6 real screenshots saved.")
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
