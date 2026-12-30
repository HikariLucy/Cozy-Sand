extends SceneTree

## Cozy Sand — M8 Rewards, Memories & Progression Visual Evidence Capture Script (Phase K).
## Captures real GPU-rendered screenshots (720x1280 + 540x1200 Android 20:9):
## 1. MainMenu with top Wardrobe button & clean composition
## 2. Retroactive Ceremony ("Los recuerdos de tu viaje") for upgraded 50-level player
## 3. Expanded Profile & Album: Mi viaje (Profile), Logros (44), Colecciones (5), Estadísticas
## 4. Full-screen Interactive Wardrobe (Frames, Vehicles, Trails/Celebrations with Before->Preview)
## 5. Gameplay Pixel Art Premium with Camila Edition cosmetics (frame_camila_cherries + veh_camila_edition + trail_petals)
## 6. Gameplay 3D Miniature with Camila Edition cosmetics (verifying 3D equivalence!)
## 7. Android 20:9 aspect ratio validation on Wardrobe & Profile

var _out_dir: String = "res://docs/evidence/m8/"


func _init() -> void:
	call_deferred("_run_captures")


func _wait_frames(n: int) -> void:
	for _i: int in range(n):
		await process_frame


func _snap(filename: String) -> void:
	await _wait_frames(4)
	var img: Image = root.get_viewport().get_texture().get_image()
	if img != null:
		var path: String = ProjectSettings.globalize_path(_out_dir + filename)
		img.save_png(path)
		print("CAPTURED: %s (%dx%d)" % [filename, img.get_width(), img.get_height()])


func _cleanup_tmp(p: String) -> void:
	for suf: String in ["", ".tmp", ".bak", ".pre_import.bak"]:
		if FileAccess.file_exists(p + suf):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p + suf))


func _run_captures() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out_dir))
	DisplayServer.window_set_size(Vector2i(720, 1280))
	await _wait_frames(5)

	var tmp_p: String = "user://m8_capture_tmp_save.json"
	_cleanup_tmp(tmp_p)

	# Build a realistic migrated 50-level save so ALL screens show rich real data!
	var sm: SaveManager = SaveManager.new(tmp_p)
	for lv: int in range(1, 51):
		sm.claim_level_victory(lv, 100)
	sm.visual_style = "pixel_art_prototype"
	sm.sand_density_profile = GameFeelConfig.DENSITY_HIGH
	sm.logical_sand_collected_total = 345200
	sm.vehicles_filled_total = 812
	sm.long_buses_filled_total = 146
	sm.clean_clears_total = 24
	sm.four_bay_clears_total = 31
	sm.best_win_streak = 9
	sm.games_played = 54
	sm.total_defeats = 4
	RewardManager.apply_retroactive_migration(sm)
	RewardManager.evaluate_and_grant(sm, 6500, false, true)
	# Also unlock Camila edition for visual showcase
	CosmeticInventory.unlock_cosmetic(sm, "veh_camila_edition", true)
	CosmeticInventory.unlock_cosmetic(sm, "frame_camila_cherries", true)
	CosmeticInventory.unlock_cosmetic(sm, "trail_petals", true)
	CosmeticInventory.unlock_cosmetic(sm, "cel_gold_sparkles", true)
	CosmeticInventory.equip_cosmetic(sm, "frame_camila_cherries", false)
	CosmeticInventory.equip_cosmetic(sm, "veh_camila_edition", false)
	CosmeticInventory.equip_cosmetic(sm, "trail_petals", false)
	CosmeticInventory.equip_cosmetic(sm, "cel_gold_sparkles", true)

	# 1. MainMenu + Retroactive Memories Ceremony ("Los recuerdos de tu viaje")
	var menu_scene: PackedScene = load("res://scenes/main/main.tscn") as PackedScene
	var mm: Control = menu_scene.instantiate() as Control
	root.add_child(mm)
	await _wait_frames(5)
	mm.save_manager = sm
	mm.call("_refresh_progress_ui")
	await _snap("m8_main_menu_clean.png")

	var retro: RetroactiveMemoriesModal = mm.call("get_retroactive_modal") as RetroactiveMemoriesModal
	if retro != null:
		retro.show_retroactive_summary(sm.pending_retroactive_summary)
		await _wait_frames(12)
		await _snap("m8_retroactive_memories_ceremony.png")
		retro.close_ceremony()

	# 2. Expanded Profile & Album (Mi viaje, Logros, Colecciones, Estadísticas)
	var td: TravelDiaryView = mm.call("get_travel_diary_view") as TravelDiaryView
	if td != null:
		td.save_manager = sm
		td.open_diary("profile")
		await _wait_frames(8)
		await _snap("m8_profile_mi_viaje.png")

		td.set_active_tab("achievements")
		await _wait_frames(6)
		await _snap("m8_album_logros.png")

		td.set_active_tab("collections")
		await _wait_frames(6)
		await _snap("m8_album_colecciones.png")

		td.set_active_tab("stats")
		await _wait_frames(6)
		await _snap("m8_album_estadisticas.png")
		td.close_diary()

	# 3. Full-Screen Interactive Wardrobe (Vehicles + live preview + Before->Preview)
	var ward: WardrobeOverlay = mm.call("get_wardrobe_overlay") as WardrobeOverlay
	if ward != null:
		ward.save_manager = sm
		ward.open_wardrobe(CosmeticCatalog.CAT_VEHICLE)
		await _wait_frames(14)
		await _snap("m8_wardrobe_vehicles_preview.png")

		ward.open_wardrobe(CosmeticCatalog.CAT_FRAME)
		await _wait_frames(10)
		await _snap("m8_wardrobe_frames_preview.png")

		# 20:9 Tall Android check on Wardrobe
		DisplayServer.window_set_size(Vector2i(540, 1200))
		await _wait_frames(8)
		await _snap("m8_android_20x9_wardrobe.png")
		ward.close_wardrobe()

	mm.queue_free()
	await _wait_frames(4)

	# 4. Live Gameplay with Equipped M8 Cosmetics (Pixel Art Premium & 3D Miniature!)
	DisplayServer.window_set_size(Vector2i(720, 1280))
	await _wait_frames(5)
	var lvl_scene: PackedScene = load("res://scenes/gameplay/game_level.tscn") as PackedScene
	var gl: GameLevel = lvl_scene.instantiate() as GameLevel
	root.add_child(gl)
	await _wait_frames(4)
	gl.save_manager = sm
	gl.set_visual_style("pixel_art_prototype")
	gl.load_level(25)
	await _wait_frames(4)
	var sol25: Array = gl._current_level_data.get("solution_sequence", [])
	for k: int in range(mini(3, sol25.size())):
		gl.session.tap_vehicle(str(sol25[k]))
		await _wait_frames(10)
	await _wait_frames(12)
	await _snap("m8_gameplay_pixel_cosmetics.png")

	# 3D Miniature equivalence with Camila Edition vehicle cosmetics + Cherry Frame!
	gl.set_visual_style("3d_miniature")
	gl.load_level(25)
	await _wait_frames(6)
	for k2: int in range(mini(2, sol25.size())):
		gl.session.tap_vehicle(str(sol25[k2]))
		await _wait_frames(10)
	await _wait_frames(10)
	await _snap("m8_gameplay_3d_cosmetics.png")

	gl.queue_free()
	_cleanup_tmp(tmp_p)
	quit(0)
