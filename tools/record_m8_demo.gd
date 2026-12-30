extends SceneTree

## Cozy Sand — M8 Rewards, Memories & Progression 60-Second Demo Video (~1,440 frames @ 24 FPS).
## Showcases the complete M8 experience:
## 1. Main Menu + Retroactive Rewards Ceremony ("Los recuerdos de tu viaje") (~9s)
## 2. Camila's Expanded Profile & Album across all 5 tabs (Mi viaje, Logros, Colecciones, Estadísticas, Postales) (~16s)
## 3. Full-Screen Interactive Wardrobe (browsing Frames/Vehicles/Trails/Celebrations + live demo & equip) (~15s)
## 4. Live Pixel Art Premium Gameplay with equipped Camila Edition cosmetics, petal trails & pouring sand (~12s)
## 5. Live 3D Miniature Gameplay equivalence + Victory Celebration Burst & grouped XP/Achievement toast (~8s)


func _init() -> void:
	call_deferred("_record")


func _wait_frames(n: int) -> void:
	for _i: int in range(n):
		await process_frame


func _cleanup_tmp(p: String) -> void:
	for suf: String in ["", ".tmp", ".bak", ".pre_import.bak"]:
		if FileAccess.file_exists(p + suf):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p + suf))


func _record() -> void:
	var tmp_p: String = "user://m8_video_tmp_save.json"
	_cleanup_tmp(tmp_p)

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
	CosmeticInventory.unlock_cosmetic(sm, "veh_camila_edition", true)
	CosmeticInventory.unlock_cosmetic(sm, "frame_camila_cherries", true)
	CosmeticInventory.unlock_cosmetic(sm, "trail_petals", true)
	CosmeticInventory.unlock_cosmetic(sm, "cel_gold_sparkles", true)

	# --- ACT 1: Main Menu + Retroactive Ceremony (216 frames = 9.0s) ---
	var menu_scene: PackedScene = load("res://scenes/main/main.tscn") as PackedScene
	var mm: Control = menu_scene.instantiate() as Control
	root.add_child(mm)
	await _wait_frames(6)
	mm.save_manager = sm
	mm.call("_refresh_progress_ui")
	await _wait_frames(54)

	var retro: RetroactiveMemoriesModal = mm.call("get_retroactive_modal") as RetroactiveMemoriesModal
	if retro != null:
		retro.show_retroactive_summary(sm.pending_retroactive_summary)
		await _wait_frames(156)
		retro.close_ceremony()

	# --- ACT 2: Camila's 5-Tab Profile & Album (384 frames = 16.0s) ---
	var td: TravelDiaryView = mm.call("get_travel_diary_view") as TravelDiaryView
	if td != null:
		td.save_manager = sm
		td.open_diary("profile")
		await _wait_frames(96)
		td.set_active_tab("achievements")
		await _wait_frames(84)
		td.set_active_tab("collections")
		await _wait_frames(72)
		td.set_active_tab("stats")
		await _wait_frames(72)
		td.set_active_tab("postcards")
		await _wait_frames(60)
		td.close_diary()

	# --- ACT 3: Interactive Wardrobe & Live Diorama Preview (360 frames = 15.0s) ---
	var ward: WardrobeOverlay = mm.call("get_wardrobe_overlay") as WardrobeOverlay
	if ward != null:
		ward.save_manager = sm
		ward.open_wardrobe(CosmeticCatalog.CAT_FRAME)
		await _wait_frames(60)
		CosmeticInventory.equip_cosmetic(sm, "frame_camila_cherries", false)
		ward.open_wardrobe(CosmeticCatalog.CAT_FRAME)
		await _wait_frames(60)

		CosmeticInventory.equip_cosmetic(sm, "veh_camila_edition", false)
		ward.open_wardrobe(CosmeticCatalog.CAT_VEHICLE)
		await _wait_frames(96)

		CosmeticInventory.equip_cosmetic(sm, "trail_petals", false)
		ward.open_wardrobe(CosmeticCatalog.CAT_TRAIL)
		await _wait_frames(60)

		CosmeticInventory.equip_cosmetic(sm, "cel_gold_sparkles", true)
		ward.open_wardrobe(CosmeticCatalog.CAT_CELEBRATION)
		if ward._preview_canvas != null:
			ward._preview_canvas.trigger_celebration_demo()
		await _wait_frames(84)
		ward.close_wardrobe()

	mm.queue_free()
	await _wait_frames(4)

	# --- ACT 4: Live Pixel Art Premium Gameplay with Cosmetics (288 frames = 12.0s) ---
	var lvl_scene: PackedScene = load("res://scenes/gameplay/game_level.tscn") as PackedScene
	var gl: GameLevel = lvl_scene.instantiate() as GameLevel
	root.add_child(gl)
	await _wait_frames(4)
	gl.save_manager = sm
	gl.set_visual_style("pixel_art_prototype")
	gl.load_level(25)
	await _wait_frames(12)
	var sol25: Array = gl._current_level_data.get("solution_sequence", [])
	for k: int in range(mini(5, sol25.size())):
		gl.session.tap_vehicle(str(sol25[k]))
		await _wait_frames(22)
	await _wait_frames(40)

	# Switch to Dest 10 Home Sweet Home L100 with Camila Edition cosmetics!
	gl.load_level(100)
	await _wait_frames(10)
	var sol100: Array = gl._current_level_data.get("solution_sequence", [])
	for k2: int in range(mini(4, sol100.size())):
		gl.session.tap_vehicle(str(sol100[k2]))
		await _wait_frames(18)
	await _wait_frames(40)

	# --- ACT 5: 3D Miniature Cosmetic Equivalence + Celebration Burst & Reward Toast (192 frames = 8.0s) ---
	gl.set_visual_style("3d_miniature")
	gl.load_level(1)
	await _wait_frames(10)
	var sol1: Array = gl._current_level_data.get("solution_sequence", [])
	for k3: int in range(mini(3, sol1.size())):
		gl.session.tap_vehicle(str(sol1[k3]))
		await _wait_frames(20)
	if gl._stream_overlay != null:
		gl._stream_overlay.spawn_celebration_burst(gl.size * 0.5, gl._rng, CosmeticCatalog.get_item("cel_gold_sparkles"))
	gl.call("_show_grouped_reward_toast", {
		"xp_gained": 420,
		"leveled_up": true,
		"new_level": 35,
		"new_achievements": [{"id": "ach_camila_cherries"}],
		"new_cosmetics": ["veh_camila_edition"],
	})
	await _wait_frames(122)

	gl.queue_free()
	_cleanup_tmp(tmp_p)
	quit(0)
