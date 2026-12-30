extends SceneTree

## Cozy Sand — M9 75-Second Real Gameplay & Feature Demo Video Recorder (Phase O).
## Run via Godot Movie Maker:
##   godot --path . --resolution 540x960 --write-movie build/videos/cozy_sand_m9_garage_challenge_demo.avi --fixed-fps 24 --quit-after 1800 --script res://tools/record_m9_demo.gd

var _frame: int = 0
var _mm: MainMenu = null
var _gl: GarageLevel = null
var _sol_step: int = 0


func _init() -> void:
	call_deferred("_setup_scene")


func _setup_scene() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/videos"))
	_mm = (load("res://scenes/main/main.tscn") as PackedScene).instantiate() as MainMenu
	root.add_child(_mm)
	if _mm.get_retroactive_modal() != null:
		_mm.get_retroactive_modal().visible = false
	_mm.close_all_modals(true)
	_mm.save_manager.save_path = "user://_tmp_m9_video_save.json"
	for cid: String in ["gcar_ch01", "gcar_ch03", "gcar_ch07", "gcar_ch10"]:
		CosmeticInventory.unlock_cosmetic(_mm.save_manager, cid, false)
	_mm.save_manager.get_garage_data()["highest_unlocked"] = 100
	_mm._selected_mode = "arcade"
	_mm._refresh_progress_ui()


func _process(_delta: float) -> bool:
	_frame += 1

	# 0-72 (0-3s): Main Menu Arcade -> switch to El Garaje de Camila!
	if _frame == 72 and _mm != null:
		_mm.select_mode("garage")
	# 144-288 (6-12s): Open Garage Level Selector (100 challenges) & smooth scroll!
	elif _frame == 144 and _mm != null:
		_mm.open_garage_selector()
	elif _frame > 180 and _frame < 270 and _mm != null:
		var sel: GarageLevelSelect = _mm.get_garage_level_select()
		if sel != null and sel._scroll != null:
			sel._scroll.scroll_vertical += 14
	# 288-408 (12-17s): Open Wardrobe -> "Garaje" tab showcasing Camila's special cars!
	elif _frame == 288 and _mm != null:
		_mm.open_wardrobe_overlay(CosmeticCatalog.CAT_GARAGE_CAR)
	elif _frame == 345 and _mm != null:
		_mm.get_wardrobe_overlay()._preview_selection[CosmeticCatalog.CAT_GARAGE_CAR] = "gcar_ch03"
		_mm.get_wardrobe_overlay()._sync_preview_panel()
	elif _frame == 380 and _mm != null:
		_mm.get_wardrobe_overlay()._preview_selection[CosmeticCatalog.CAT_GARAGE_CAR] = "gcar_ch10"
		_mm.get_wardrobe_overlay()._sync_preview_panel()
	# 420 (17.5s): Launch G001 Tutorial & live gameplay!
	elif _frame == 420:
		if _mm != null:
			_mm.queue_free()
			_mm = null
		GarageLevel.pending_level_number = 1
		_gl = (load("res://scenes/garage/garage_level.tscn") as PackedScene).instantiate() as GarageLevel
		root.add_child(_gl)
		_gl.save_manager.save_path = "user://_tmp_m9_video_save.json"
		_gl.save_manager.visual_style = "pixel_art_prototype"
		_gl.save_manager.get_garage_data()["tutorial_seen"] = false
		_gl.load_garage_level(1, false)
	# 500: Dismiss tutorial & request 3-stage Hint!
	elif _frame == 500 and _gl != null:
		_gl._tutorial.visible = false
		_gl._on_hint_pressed()
	elif _frame == 550 and _gl != null:
		_gl._on_hint_pressed()  # Stage 2 arrow!
	elif _frame == 610 and _gl != null:
		_gl._on_hint_pressed()  # Stage 3 confirm!
	elif _frame == 660 and _gl != null:
		_gl._on_hint_confirm_pressed()  # Executes step 1!
	elif _frame == 710 and _gl != null:
		_gl._on_undo_pressed()  # Demonstrate Undo!
	elif _frame == 755 and _gl != null:
		_gl._on_redo_pressed()  # Demonstrate Redo!
	elif _frame == 810 and _gl != null:
		# Execute final exit move on G001 -> Gold medal + exit celebration!
		var hero: GarageVehicle = _gl.session.board.get_hero()
		var bnd: Vector2i = _gl.session.get_slide_bounds(hero.id)
		var res: Dictionary = _gl.session.apply_move(hero.id, bnd.y)
		_gl._on_board_move_committed(res)
	# 960 (40s): Switch to Chapter 3 Sakura (G025) with Sakura car!
	elif _frame == 960 and _gl != null:
		CosmeticInventory.unlock_cosmetic(_gl.save_manager, "gcar_ch03", false)
		_gl.save_manager.set_garage_equipped_car("gcar_ch03", false)
		_gl.load_garage_level(25, false)
		_gl._tutorial.visible = false
		_sol_step = 0
	elif _frame > 990 and _frame < 1180 and (_frame % 26 == 0) and _gl != null and not _gl.session.is_won:
		if _sol_step < _gl.session.level.solution_moves.size():
			var m: GarageMove = GarageMove.from_dict(_gl.session.level.solution_moves[_sol_step] as Dictionary)
			_sol_step += 1
			var res: Dictionary = _gl.session.apply_move(m.vehicle_id, m.delta)
			_gl._board_view.sync_from_session_animated(m.vehicle_id)
			_gl._on_board_move_committed(res)
	# 1220 (50.8s): Switch to Chapter 7 Oasis 7x7 with fixed obstacles + Miniatura 3D!
	elif _frame == 1220 and _gl != null:
		CosmeticInventory.unlock_cosmetic(_gl.save_manager, "gcar_ch07", false)
		_gl.save_manager.set_garage_equipped_car("gcar_ch07", false)
		_gl.save_manager.visual_style = "3d_miniature"
		_gl.load_garage_level(68, false)
		_gl._tutorial.visible = false
	elif _frame == 1310 and _gl != null:
		_gl.save_manager.visual_style = "pixel_art_prototype"
		_gl.load_garage_level(85, false)  # Chapter 9 Cloud Islands 7x7
		_gl._tutorial.visible = false
	# 1420 (59s): Switch to G100 Grand Finale ("Todos los caminos a casa") + play finale moves & ceremony!
	elif _frame == 1420 and _gl != null:
		CosmeticInventory.unlock_cosmetic(_gl.save_manager, "gcar_ch10", false)
		_gl.save_manager.set_garage_equipped_car("gcar_ch10", false)
		_gl.load_garage_level(100, false)
		_gl._tutorial.visible = false
		_gl._board_view.queue_redraw()
	elif _frame == 1500 and _gl != null:
		# Fast-forward to last 3 moves of G100 so viewer sees the dramatic exit!
		var sol_m: Array = _gl.session.level.solution_moves
		var cut: int = maxi(0, sol_m.size() - 3)
		for k: int in range(cut):
			var mk: GarageMove = GarageMove.from_dict(sol_m[k] as Dictionary)
			_gl.session.apply_move(mk.vehicle_id, mk.delta)
		_gl._board_view.sync_from_session_animated("")
		_gl._refresh_ui()
		_sol_step = cut
	elif _frame > 1530 and _frame < 1660 and (_frame % 32 == 0) and _gl != null and not _gl.session.is_won:
		var sol_m: Array = _gl.session.level.solution_moves
		if _sol_step < sol_m.size():
			var m2: GarageMove = GarageMove.from_dict(sol_m[_sol_step] as Dictionary)
			_sol_step += 1
			var r2: Dictionary = _gl.session.apply_move(m2.vehicle_id, m2.delta)
			_gl._board_view.sync_from_session_animated(m2.vehicle_id)
			_gl._on_board_move_committed(r2)
	elif _frame == 1710 and _gl != null:
		_gl._victory_modal.show_victory(_gl.session.level, {
			"earned_medal": GarageRules.MEDAL_GOLD, "moves": _gl.session.level.optimal_moves,
			"optimal_moves": _gl.session.level.optimal_moves, "is_new_record": true,
			"xp_gained": 1000, "leveled_up": true, "new_level": 65,
			"chapter_just_completed": true, "chapter_num": 10, "unlocked_chapter_car": "gcar_ch10",
			"is_g100_finale": true, "is_grand_200": true, "new_achievements": [{"id": "ach_g_grand_200"}],
		}, "gcar_ch10")
	elif _frame >= 1795:
		for suf: String in ["", ".tmp", ".bak"]:
			var tp: String = "user://_tmp_m9_video_save.json" + suf
			if FileAccess.file_exists(tp):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(tp))
		quit(0)
		return true
	return false
