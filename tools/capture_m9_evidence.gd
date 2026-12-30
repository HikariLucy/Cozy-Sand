extends SceneTree

## Cozy Sand — M9 Visual Evidence Screenshot Capturer (Phase O).
## Captures ALL required real Godot screenshots into `docs/evidence/m9/` without modifying user's real save!

const OUT_DIR: String = "res://docs/evidence/m9"


func _init() -> void:
	call_deferred("_run_captures")


func _run_captures() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	await process_frame
	await process_frame
	print("=== Cozy Sand — Capturing M9 Visual Evidence ===")

	# 1. Main Menu + Dual Mode Selector + Garage Map + Wardrobe + Diary Stats
	var mm: MainMenu = (load("res://scenes/main/main.tscn") as PackedScene).instantiate() as MainMenu
	root.add_child(mm)
	await _wait(4)
	if mm.get_retroactive_modal() != null:
		mm.get_retroactive_modal().visible = false
	mm.close_all_modals(true)
	# Populate rich demo state strictly in RAM (never overwrites owner's real save file!)
	mm.save_manager.save_path = "user://_tmp_m9_capture_save.json"
	for lv: int in range(1, 51):
		if not mm.save_manager.completed_levels.has(lv):
			mm.save_manager.completed_levels.append(lv)
	mm.save_manager.highest_unlocked_level = 51
	var gd: Dictionary = mm.save_manager.get_garage_data()
	gd["highest_unlocked"] = 35
	var gcomp: Array = gd["completed_puzzles"] as Array
	var gmed: Dictionary = gd["medals"] as Dictionary
	var gbm: Dictionary = gd["best_moves"] as Dictionary
	for n: int in range(1, 35):
		var gid: String = "G%03d" % n
		gcomp.append(gid)
		gmed[gid] = GarageRules.MEDAL_GOLD if (n % 3 != 0) else (GarageRules.MEDAL_SILVER if (n % 6 != 0) else GarageRules.MEDAL_BRONZE)
		gbm[gid] = 4 + (n % 8)
	gd["completed_chapters"] = [1, 2, 3]
	var gst: Dictionary = gd["stats"] as Dictionary
	gst["total_moves"] = 342
	gst["records_beaten"] = 9
	gst["no_hint_clears"] = 28
	gst["total_hints_used"] = 6
	for cid: String in ["gcar_ch01", "gcar_ch02", "gcar_ch03", "gcar_ch04", "gcar_ch05", "gcar_ch10"]:
		CosmeticInventory.unlock_cosmetic(mm.save_manager, cid, false)
	mm.save_manager.player_xp = 24800

	mm._selected_mode = "arcade"
	mm._refresh_progress_ui()
	await _wait(3)
	await _snap("m9_main_menu_dual_modes.png")

	mm._selected_mode = "garage"
	mm._refresh_progress_ui()
	await _wait(3)
	await _snap("m9_main_menu_garage_selected.png")

	mm.open_garage_selector()
	await _wait(4)
	await _snap("m9_garage_map_selector.png")
	mm.get_garage_level_select().close_selector()

	mm.open_wardrobe_overlay(CosmeticCatalog.CAT_GARAGE_CAR)
	await _wait(4)
	await _snap("m9_wardrobe_camila_cars.png")
	mm.get_wardrobe_overlay().close_wardrobe()

	mm.open_memories_modal()
	await _wait(3)
	mm.get_travel_diary_view().set_active_tab("stats")
	await _wait(4)
	await _snap("m9_diary_garage_stats.png")
	mm.queue_free()
	await _wait(2)

	# 2. All 10 Destination Chapters (G001, G010..G100) + Tutorial + 3D + Drag + Hint + Modals!
	GarageLevel.pending_level_number = 1
	var gl: GarageLevel = (load("res://scenes/garage/garage_level.tscn") as PackedScene).instantiate() as GarageLevel
	root.add_child(gl)
	await _wait(3)
	gl.save_manager.save_path = "user://_tmp_m9_capture_save.json"
	gl.save_manager.visual_style = "pixel_art_prototype"
	gl.save_manager.get_garage_data()["tutorial_seen"] = false
	gl.load_garage_level(1, false)
	await _wait(4)
	await _snap("m9_tutorial_g001.png")

	gl._tutorial.visible = false
	await _wait(2)
	await _snap("m9_g001_beach.png")

	# Capture all 10 destination milestones (G010..G100) with matching Camila chapter cars!
	var dest_shots: Array[Array] = [
		[10, "m9_g010_beach.png", "gcar_ch01"],
		[20, "m9_g020_forest.png", "gcar_ch02"],
		[30, "m9_g030_sakura.png", "gcar_ch03"],
		[40, "m9_g040_candy.png", "gcar_ch04"],
		[50, "m9_g050_alps.png", "gcar_ch05"],
		[60, "m9_g060_sunflower.png", "gcar_ch06"],
		[70, "m9_g070_oasis.png", "gcar_ch07"],
		[80, "m9_g080_lanterns.png", "gcar_ch08"],
		[90, "m9_g090_clouds.png", "gcar_ch09"],
		[100, "m9_g100_home.png", "gcar_ch10"],
	]
	for ds: Array in dest_shots:
		var num: int = int(ds[0])
		var fname: String = str(ds[1])
		var car_id: String = str(ds[2])
		CosmeticInventory.unlock_cosmetic(gl.save_manager, car_id, false)
		gl.save_manager.set_garage_equipped_car(car_id, false)
		gl.load_garage_level(num, false)
		gl._tutorial.visible = false
		await _wait(4)
		await _snap(fname)

	# Miniatura 3D visual style screenshot
	gl.save_manager.visual_style = "3d_miniature"
	gl.load_garage_level(35, false)
	gl._tutorial.visible = false
	await _wait(4)
	await _snap("m9_gameplay_3d_miniature.png")

	# Live Drag active screenshot (vehicle lifted + glowing valid track!)
	gl.save_manager.visual_style = "pixel_art_prototype"
	gl.load_garage_level(15, false)
	gl._tutorial.visible = false
	await _wait(3)
	var bv: GarageBoardView = gl._board_view
	for vi: int in range(gl.session.board.vehicles.size()):
		var bnd: Vector2i = gl.session.board.get_slide_bounds(vi)
		if bnd.y > 0 or bnd.x < 0:
			var v: GarageVehicle = gl.session.board.vehicles[vi]
			bv._dragging_idx = vi
			bv._dragging_id = v.id
			bv._drag_bounds = bnd
			var shift_f: float = 0.65 if bnd.y > 0 else -0.65
			bv._vis_pos[v.id] = Vector2(float(v.col) + (shift_f if v.is_horizontal else 0.0), float(v.row) + (0.0 if v.is_horizontal else shift_f))
			bv.queue_redraw()
			break
	await _wait(3)
	await _snap("m9_drag_active.png")
	bv._cancel_drag()

	# Progressive 3-Stage Hint Stage 2 (glowing vehicle + directional arrow + target ghost!)
	gl.hint_system.request_hint(gl.session, true)
	gl.hint_system.request_hint(gl.session, true)
	gl._refresh_ui()
	bv.queue_redraw()
	await _wait(3)
	await _snap("m9_hint_stage2_arrow.png")

	# Victory Gold Medal Modal
	var lv15: GarageLevelData = gl.session.level
	gl._victory_modal.show_victory(lv15, {
		"earned_medal": GarageRules.MEDAL_GOLD, "moves": lv15.optimal_moves, "optimal_moves": lv15.optimal_moves,
		"is_new_record": true, "xp_gained": 215, "leveled_up": false, "chapter_just_completed": false,
		"unlocked_chapter_car": "", "is_g100_finale": false, "is_grand_200": false, "new_achievements": [{"id": "a"}],
	}, "gcar_ch02")
	await _wait(20)
	await _snap("m9_victory_gold_medal.png")

	# Chapter Unlock Modal (with live Camila car showcase!)
	gl._victory_modal.show_victory(GarageLevelCatalog.get_level(30), {
		"earned_medal": GarageRules.MEDAL_GOLD, "moves": 12, "optimal_moves": 12,
		"is_new_record": true, "xp_gained": 515, "leveled_up": true, "new_level": 36,
		"chapter_just_completed": true, "chapter_num": 3, "unlocked_chapter_car": "gcar_ch03",
		"is_g100_finale": false, "is_grand_200": false, "new_achievements": [],
	}, "gcar_ch03")
	await _wait(20)
	await _snap("m9_chapter_car_unlock.png")

	# G100 Grand Finale Modal ("Todos los caminos llevan a casa")
	gl.load_garage_level(100, false)
	gl._tutorial.visible = false
	gl._victory_modal.show_victory(GarageLevelCatalog.get_level(100), {
		"earned_medal": GarageRules.MEDAL_GOLD, "moves": gl.session.level.optimal_moves, "optimal_moves": gl.session.level.optimal_moves,
		"is_new_record": true, "xp_gained": 950, "leveled_up": true, "new_level": 56,
		"chapter_just_completed": true, "chapter_num": 10, "unlocked_chapter_car": "gcar_ch10",
		"is_g100_finale": true, "is_grand_200": false, "new_achievements": [{"id": "a"}, {"id": "b"}],
	}, "gcar_ch10")
	await _wait(20)
	await _snap("m9_finale_g100_home.png")

	# 200-Level Grand Recognition ("La gran viajera")
	gl._victory_modal.show_victory(GarageLevelCatalog.get_level(100), {
		"earned_medal": GarageRules.MEDAL_GOLD, "moves": gl.session.level.optimal_moves, "optimal_moves": gl.session.level.optimal_moves,
		"is_new_record": false, "xp_gained": 1000, "leveled_up": true, "new_level": 65,
		"chapter_just_completed": false, "chapter_num": 10, "unlocked_chapter_car": "",
		"is_g100_finale": false, "is_grand_200": true, "new_achievements": [{"id": "ach_g_grand_200"}],
	}, "gcar_ch10")
	await _wait(20)
	await _snap("m9_grand_200_recognition.png")

	# Cleanup temp capture save
	for suf: String in ["", ".tmp", ".bak"]:
		var tp: String = "user://_tmp_m9_capture_save.json" + suf
		if FileAccess.file_exists(tp):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(tp))

	print("DONE: Captured 21 base M9 visual evidence screenshots in %s" % OUT_DIR)
	quit(0)


func _wait(frames: int) -> void:
	for _i: int in range(frames):
		await process_frame


func _snap(filename: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	if img != null:
		img.save_png(ProjectSettings.globalize_path(OUT_DIR + "/" + filename))
		print("  CAPTURED: %s (%dx%d)" % [filename, img.get_width(), img.get_height()])
