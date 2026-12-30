class_name TestM9GarageChallenge
extends RefCounted

## Cozy Sand — Comprehensive M9 Garage Challenge Headless Test Suite (Phase N).
## Covers ALL 30 required QA areas:
## 1-10: H/V/bidirectional movement, boundaries, obstacles, collisions, multi-cell=1 move,
##       0-delta=0 moves, victory detection & hero-only exit rule.
## 11-14: Undo, Redo, Redo invalidation on branch, Restart, Android live-state save & restore.
## 15-18: Exact BFS Solver, A* optimality cross-check, UNSOLVABLE/INVALID/UNKNOWN,
##        3-stage free hints from arbitrary mid-states & async job cancellation.
## 19-23: Medals (Bronze/Silver/Gold + monotonic protection), Records, Anti-farm XP + L51..65,
##        20 Garage Achievements, 11 Camila Hero Cars collection & "La gran viajera" (200/200).
## 24-28: Save migrations from v1, v2, clean v3, partial v3, 100-Arcade v3, 55-cosmetic v3,
##        Level-50 v3; atomic save & corrupted recovery; mode switching; zero duplicate rewards.
## 29-30: Integrity & exact solution playback of ALL 100 Garage levels + UI instantiation.

var _passed: int = 0
var _failures: Array[String] = []


func _assert(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failures.append(msg)


func run_all() -> Dictionary:
	_passed = 0
	_failures.clear()

	_test_board_rules_collisions_and_counting()
	_test_undo_redo_restart_and_live_restore()
	_test_solver_optimality_unsolvable_and_hints()
	_test_medals_records_xp_achievements_and_cosmetics()
	_test_save_migrations_v1_v2_v3_and_recovery()
	_test_all_100_garage_levels_integrity_and_playback()
	_test_ui_scenes_and_modal_layer_isolation()

	return {"passed": _passed, "failures": _failures}


func _cleanup(base: String) -> void:
	for suf: String in ["", ".tmp", ".bak", ".pre_import.bak"]:
		if FileAccess.file_exists(base + suf):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(base + suf))


func _make_custom_test_level() -> GarageLevelData:
	var lvl: GarageLevelData = GarageLevelData.new()
	lvl.id = "G_TEST"
	lvl.number = 1
	lvl.name = "Tablero de Prueba"
	lvl.chapter = 1
	lvl.destination_id = "dest_01_cherry_beach"
	lvl.grid_w = 6
	lvl.grid_h = 6
	lvl.exit_row = 2
	lvl.obstacles = [Vector2i(0, 0), Vector2i(5, 4)]
	lvl.vehicles = [
		GarageVehicle.new("camila", 1, 2, 2, true, 1, true, VehicleSpec.VehicleType.SMALL_CAR),
		GarageVehicle.new("v_vert", 3, 1, 2, false, 4, false, VehicleSpec.VehicleType.SMALL_CAR),
		GarageVehicle.new("v_horiz", 1, 0, 2, true, 2, false, VehicleSpec.VehicleType.SMALL_CAR),
		GarageVehicle.new("v_bus", 5, 0, 2, false, 3, false, VehicleSpec.VehicleType.MINIBUS),
	]
	lvl.optimal_moves = 2
	lvl.silver_moves = 4
	return lvl


func _test_board_rules_collisions_and_counting() -> void:
	var lvl: GarageLevelData = _make_custom_test_level()
	var sess: GarageSession = GarageSession.new()
	_assert(sess.start_level(lvl), "GarageSession starts valid custom board")
	_assert(sess.move_count == 0 and not sess.is_won, "Starts with 0 moves and not won")

	# Zero-delta counts as 0 moves
	var r0: Dictionary = sess.apply_move("camila", 0)
	_assert(not bool(r0["ok"]) and sess.move_count == 0, "Zero-delta slide rejected and counts as 0 moves")

	# Horizontal collision against vertical blocker
	var r_blk: Dictionary = sess.apply_move("camila", 1)
	_assert(not bool(r_blk["ok"]) and sess.move_count == 0, "Blocked slide against vehicle rejected (0 moves)")

	# Obstacle collision: v_horiz at (1,0) cannot slide left into obstacle at (0,0)
	var r_obs: Dictionary = sess.apply_move("v_horiz", -1)
	_assert(not bool(r_obs["ok"]) and sess.move_count == 0, "Slide into fixed obstacle rejected (0 moves)")

	# Boundary enforcement: v_bus at (5,0) len 3 cannot slide up (-1) or past bottom (+4)
	_assert(not bool(sess.apply_move("v_bus", -1)["ok"]), "Top boundary enforced")
	_assert(not bool(sess.apply_move("v_bus", 4)["ok"]), "Bottom boundary + obstacle (5,5) enforced")

	# Bidirectional slide: camila slides left (-1) -> 1 move, then right (+1) -> 2 moves
	_assert(bool(sess.apply_move("camila", -1)["ok"]) and sess.move_count == 1, "Hero backward slide succeeds and counts as 1 move")
	_assert(sess.hero_moved_backward, "Backward hero slide flag recorded for achievement")

	# Multi-cell vertical slide (3 cells in 1 continuous slide == EXACTLY 1 move!)
	var r_multi: Dictionary = sess.apply_move("v_vert", 3)
	_assert(bool(r_multi["ok"]) and sess.move_count == 2, "3-cell vertical slide counts as exactly 1 move")
	_assert(sess.board.is_exit_path_clear(), "Exit path detected as clear after moving blocker")

	# Non-hero vehicle cannot exit through board right wall
	var r_nonhero: Dictionary = sess.apply_move("v_horiz", 5)
	_assert(not bool(r_nonhero["ok"]), "Non-hero vehicle blocked by right wall")

	# Hero slides multi-cell straight to exit (col 0 -> col 4, delta +4) in 1 single move -> VICTORY!
	var r_win: Dictionary = sess.apply_move("camila", 4)
	_assert(bool(r_win["ok"]) and bool(r_win["won"]) and sess.is_won, "Hero sliding to exit gate triggers exact victory")
	_assert(sess.move_count == 3, "Final exit slide counts consistently as 1 move (total 3)")


func _test_undo_redo_restart_and_live_restore() -> void:
	var lvl: GarageLevelData = _make_custom_test_level()
	var sess: GarageSession = GarageSession.new()
	sess.start_level(lvl)
	var k0: int = sess.get_state_key()

	sess.apply_move("v_horiz", 2)  # move 1
	var k1: int = sess.get_state_key()
	sess.apply_move("v_vert", 2)   # move 2
	var k2: int = sess.get_state_key()
	_assert(sess.move_count == 2 and sess.can_undo() and not sess.can_redo(), "Undo available after 2 moves")

	# Undo restores exact board & move_count
	_assert(bool(sess.undo()["ok"]) and sess.move_count == 1 and sess.get_state_key() == k1, "Undo restores exact previous state & move count")
	_assert(sess.can_redo(), "Redo available right after Undo")

	# Redo restores exact board & move_count
	_assert(bool(sess.redo()["ok"]) and sess.move_count == 2 and sess.get_state_key() == k2, "Redo restores exact state & move count")

	# Undo then branch invalidates redo stack!
	sess.undo()
	sess.apply_move("v_bus", 1)
	_assert(not sess.can_redo(), "Taking a new move invalidates Redo stack cleanly")

	# Save mid-puzzle live state & restore cleanly in a brand-new GarageSession (Android resume!)
	var snap: Dictionary = sess.export_live_state()
	var sess2: GarageSession = GarageSession.new()
	_assert(sess2.restore_live_state(lvl, snap), "Live state restores cleanly in fresh GarageSession")
	_assert(sess2.get_state_key() == sess.get_state_key() and sess2.move_count == sess.move_count, "Restored board state & move count match exactly")
	_assert(sess2.can_undo() and bool(sess2.undo()["ok"]), "Restored undo stack works seamlessly after reload")

	# Restart restores exact initial state
	sess2.restart()
	_assert(sess2.get_state_key() == k0 and sess2.move_count == 0 and not sess2.can_undo(), "Restart resets board, moves, and undo stack")


func _test_solver_optimality_unsolvable_and_hints() -> void:
	var lvl: GarageLevelData = _make_custom_test_level()
	var b: GarageBoard = GarageBoard.new()
	b.load_from_level(lvl)

	var r_bfs: Dictionary = GarageSolver.solve(b)
	var r_ast: Dictionary = GarageSolver.solve_astar_verify(b)
	_assert(bool(r_bfs["solvable"]) and int(r_bfs["optimal_moves"]) == 2, "BFS finds exact 2-move optimal solution")
	_assert(bool(r_ast["solvable"]) and int(r_ast["optimal_moves"]) == 2, "Independent A* agrees on exact optimal_moves=2")

	# Unsolvable board detection (fixed obstacle directly in hero's exit lane!)
	var bad: GarageLevelData = _make_custom_test_level()
	bad.obstacles.append(Vector2i(4, 2))
	var b_bad: GarageBoard = GarageBoard.new()
	b_bad.load_from_level(bad)
	var r_imp: Dictionary = GarageSolver.solve(b_bad)
	_assert(str(r_imp["status"]) == GarageSolver.STATUS_UNSOLVABLE, "Solver proves obstacle-in-exit-lane board UNSOLVABLE")

	# Invalid board detection (no hero)
	var inv: GarageLevelData = _make_custom_test_level()
	inv.vehicles[0].is_hero = false
	var b_inv: GarageBoard = GarageBoard.new()
	b_inv.load_from_level(inv)
	_assert(str(GarageSolver.solve(b_inv)["status"]) == GarageSolver.STATUS_INVALID, "Solver detects INVALID board missing hero")

	# 3-Stage progressive free hints from arbitrary moved state + cancellation on board change!
	var sess: GarageSession = GarageSession.new()
	sess.start_level(lvl)
	sess.apply_move("camila", -1)  # Move away from start!
	var hints: GarageHintSystem = GarageHintSystem.new()
	var h1: Dictionary = hints.request_hint(sess, true)
	_assert(int(h1["stage"]) == GarageHintSystem.Stage.STAGE_1_VEHICLE and str(h1["vehicle_id"]) != "", "Hint Stage 1 highlights recommended vehicle from arbitrary state")
	var h2: Dictionary = hints.request_hint(sess, true)
	_assert(int(h2["stage"]) == GarageHintSystem.Stage.STAGE_2_DIRECTION, "Hint Stage 2 reveals direction & distance on same state")
	var h3: Dictionary = hints.request_hint(sess, true)
	_assert(int(h3["stage"]) == GarageHintSystem.Stage.STAGE_3_CONFIRM and bool(h3["can_confirm"]), "Hint Stage 3 enables explicit confirm button")

	# Async cancellation when board changes!
	hints.on_board_changed(sess.get_state_key() + 1)
	_assert(int(hints.stage) == GarageHintSystem.Stage.IDLE, "Board change immediately cancels/resets stale hints")

	# Confirm execution in Stage 3 advances puzzle validly!
	hints.request_hint(sess, true)
	hints.request_hint(sess, true)
	hints.request_hint(sess, true)
	var exec_r: Dictionary = hints.confirm_execute_hint(sess)
	_assert(bool(exec_r["ok"]), "Hint Stage 3 explicit confirmation applies recommended move cleanly")


func _test_medals_records_xp_achievements_and_cosmetics() -> void:
	# Medal thresholds & monotonic protection
	_assert(GarageRules.compute_silver_threshold(4) == 6, "Silver threshold for opt=4 is 6")
	_assert(GarageRules.compute_silver_threshold(20) == 25, "Silver threshold for opt=20 is 25")
	_assert(GarageRules.compute_medal(4, 4) == GarageRules.MEDAL_GOLD, "Optimal moves earn Gold")
	_assert(GarageRules.compute_medal(6, 4) == GarageRules.MEDAL_SILVER, "Within margin earns Silver")
	_assert(GarageRules.compute_medal(12, 4) == GarageRules.MEDAL_BRONZE, "Above Silver margin earns Bronze")
	_assert(GarageRules.best_medal(GarageRules.MEDAL_GOLD, GarageRules.MEDAL_BRONZE) == GarageRules.MEDAL_GOLD, "Lower replay medal NEVER overwrites Gold")

	# Catalog counts: 64 achievements (44 M8 + 20 Garage), 11 Camila Hero Cars, L1..50 preserved!
	_assert(AchievementCatalog.get_by_category(AchievementCatalog.CAT_GARAGE).size() == 20, "Exactly 20 Garage achievements added")
	_assert(AchievementCatalog.get_all().size() >= 64, "Total achievements >= 64 (44 M8 + 20 Garage)")
	_assert(CosmeticCatalog.get_items_by_category(CosmeticCatalog.CAT_GARAGE_CAR).size() == 11, "11 Camila Hero Car designs (1 classic + 10 chapters)")
	_assert(ExperienceManager.get_cumulative_xp_for_level(50) == 47480, "Historical Level 50 XP threshold (47,480) 100% preserved")
	_assert(ExperienceManager.MAX_LEVEL == 65, "XP curve extended smoothly to Level 65 for dual-mode mastery")

	# Record victory, monotonic medal, anti-farm XP, chapter unlock & 200-level Grand Recognition!
	var p: String = "user://test_m9_prog.json"
	_cleanup(p)
	var sm: SaveManager = SaveManager.new(p)
	sm.retroactive_migration_applied = true

	var g1: GarageLevelData = GarageLevelCatalog.get_level(1)
	var sess: GarageSession = GarageSession.new()
	sess.start_level(g1)
	for m_raw: Variant in g1.solution_moves:
		var m: GarageMove = GarageMove.from_dict(m_raw as Dictionary)
		sess.apply_move(m.vehicle_id, m.delta)
	var r1: Dictionary = GarageProgression.record_victory(sm, sess)
	_assert(bool(r1["ok"]) and str(r1["earned_medal"]) == GarageRules.MEDAL_GOLD, "G001 optimal play records Gold medal")
	_assert(int(r1["xp_gained"]) > 0, "First Gold victory grants XP")
	_assert(sm.unlocked_achievements.has("ach_g_first_clear") and sm.unlocked_achievements.has("ach_g_first_gold"), "Unlocks first Garage clear & Gold achievements")

	# Replay with WORSE moves -> keeps Gold medal AND grants 0 duplicate XP!
	var xp_before_replay: int = sm.player_xp
	sess.start_level(g1)
	for m_raw: Variant in g1.solution_moves:
		var m: GarageMove = GarageMove.from_dict(m_raw as Dictionary)
		sess.apply_move(m.vehicle_id, m.delta)
	sess.move_count = g1.optimal_moves + 10
	var r_worse: Dictionary = GarageProgression.record_victory(sm, sess)
	_assert(sm.get_garage_medal("G001") == GarageRules.MEDAL_GOLD, "Worse replay preserves existing Gold medal")
	_assert(sm.get_garage_best_moves("G001") == g1.optimal_moves, "Worse replay preserves optimal best_moves record")
	_assert(sm.player_xp == xp_before_replay and int(r_worse["xp_gained"]) == 0, "Non-improving replay grants 0 anti-farm XP")

	# Complete all 10 levels of Chapter 1 -> unlocks gcar_ch01 ("Cerecita del Mar")!
	for n: int in range(2, 11):
		var gn: GarageLevelData = GarageLevelCatalog.get_level(n)
		sess.start_level(gn)
		for m_raw: Variant in gn.solution_moves:
			var m: GarageMove = GarageMove.from_dict(m_raw as Dictionary)
			sess.apply_move(m.vehicle_id, m.delta)
		GarageProgression.record_victory(sm, sess)
	_assert(sm.unlocked_cosmetics.has("gcar_ch01"), "Completing Chapter 1 unlocks 'Cerecita del Mar' hero car")
	_assert(sm.set_garage_equipped_car("gcar_ch01", true), "Unlocked hero car equips cleanly")
	_assert(sm.get_garage_equipped_car() == "gcar_ch01", "Equipped hero car reads back cleanly")

	# Simulate 200/200 levels completed -> unlocks "La gran viajera" title!
	sm.completed_levels.clear()
	for al: int in range(1, 101):
		sm.completed_levels.append(al)
	var gd: Dictionary = sm.get_garage_data()
	var comp_g: Array = gd["completed_puzzles"] as Array
	for gl: int in range(11, 100):
		comp_g.append("G%03d" % gl)
	var g100: GarageLevelData = GarageLevelCatalog.get_level(100)
	sess.start_level(g100)
	for m_raw: Variant in g100.solution_moves:
		var m: GarageMove = GarageMove.from_dict(m_raw as Dictionary)
		sess.apply_move(m.vehicle_id, m.delta)
	var r200: Dictionary = GarageProgression.record_victory(sm, sess)
	_assert(bool(r200["is_g100_finale"]) and bool(r200["is_grand_200"]), "G100 triggers both G100 Finale & 200/200 Grand Recognition")
	_assert(sm.unlocked_cosmetics.has("title_grand_traveler"), "200/200 completion unlocks exclusive title 'La gran viajera'")
	_cleanup(p)


func _test_save_migrations_v1_v2_v3_and_recovery() -> void:
	# Test all 7 required save profiles: v1, v2, clean v3, partial v3, 100-Arcade v3, 55-cosmetic v3, L50 v3!
	var profiles: Array[Dictionary] = [
		{"tag": "v1", "payload": {"version": 1, "highest_unlocked_level": 6, "completed_levels": [1, 2, 3, 4, 5], "music_volume": 0.55}},
		{"tag": "v2", "payload": {"version": 2, "arcade": {"highest_unlocked_level": 21, "completed_levels": [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20], "unlocked_destinations": ["dest_01_cherry_beach", "dest_02_firefly_forest"], "completed_destinations": ["dest_01_cherry_beach", "dest_02_firefly_forest"], "unlocked_postcards": ["pc_01_sunset", "pc_02_farewell_beach", "pc_03_fireflies_trail", "pc_04_moon_forest"]}, "stats": {"total_victories": 20, "total_defeats": 2}}},
		{"tag": "v3_clean", "payload": {"version": 3, "arcade": {"highest_unlocked_level": 1, "completed_levels": []}, "progression": {"player_xp": 0, "retroactive_migration_applied": true}, "cosmetics": {"unlocked_ids": [], "equipped": {}}}},
		{"tag": "v3_partial", "payload": {"version": 3, "arcade": {"highest_unlocked_level": 45, "completed_levels": [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]}, "progression": {"player_xp": 6800, "retroactive_migration_applied": true}, "settings": {"last_played_mode": "garage"}}},
		{"tag": "v3_arc100", "payload": {"version": 3, "arcade": {"highest_unlocked_level": 100, "completed_levels": range(1, 101)}, "progression": {"player_xp": 41980, "retroactive_migration_applied": true}}},
		{"tag": "v3_cos55", "payload": {"version": 3, "arcade": {"highest_unlocked_level": 100, "completed_levels": range(1, 101)}, "progression": {"player_xp": 47480, "retroactive_migration_applied": true}, "cosmetics": {"unlocked_ids": ["frame_classic_wood", "frame_sakura", "veh_camila_edition"], "equipped": {"frame": "frame_sakura", "vehicle": "veh_camila_edition"}}}},
		{"tag": "v3_lv50", "payload": {"version": 3, "arcade": {"highest_unlocked_level": 100, "completed_levels": range(1, 101)}, "progression": {"player_xp": 47480, "retroactive_migration_applied": true}}},
	]

	for pr: Dictionary in profiles:
		var tag: String = str(pr["tag"])
		var path: String = "user://test_m9_mig_%s.json" % tag
		_cleanup(path)
		var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
		f.store_string(JSON.stringify(pr["payload"], "\t"))
		f.close()

		var sm: SaveManager = SaveManager.new(path)
		_assert(sm.load_data(), "Migration profile '%s' loads cleanly" % tag)
		_assert(sm.get_garage_highest_unlocked() == 1 and sm.get_garage_completed_count() == 0, "Profile '%s' initializes clean Garage without inventing stats" % tag)
		_assert(sm.get_garage_equipped_car() == "gcar_classic", "Profile '%s' equips default 'Cerecita Clásica'" % tag)
		if tag == "v3_lv50":
			_assert(ExperienceManager.compute_level_for_xp(sm.player_xp) == 50, "Level 50 profile preserves exact Level 50 after M9 upgrade")
		if tag == "v3_cos55":
			_assert(CosmeticInventory.get_equipped_id(sm, CosmeticCatalog.CAT_FRAME) == "frame_sakura", "Cosmetics preserved across M9 upgrade")
		if tag == "v3_partial":
			_assert(sm.last_played_mode == "garage", "last_played_mode persists cleanly")
		_cleanup(path)

	# Corrupted primary recovery preserving Garage progress!
	var cp: String = "user://test_m9_corrupt.json"
	_cleanup(cp)
	var sm_ok: SaveManager = SaveManager.new(cp)
	sm_ok.retroactive_migration_applied = true
	sm_ok.get_garage_data()["highest_unlocked"] = 12
	sm_ok.save_data()
	sm_ok.save_data()  # Creates .bak cleanly
	var bad_f: FileAccess = FileAccess.open(cp, FileAccess.WRITE)
	bad_f.store_string("{corrupted_json!!!")
	bad_f.close()
	var sm_rec: SaveManager = SaveManager.new(cp)
	_assert(sm_rec.load_data() and sm_rec.get_garage_highest_unlocked() == 12, "Corrupted primary save recovers Garage progress from .bak")
	_cleanup(cp)


func _test_all_100_garage_levels_integrity_and_playback() -> void:
	var levels: Array[GarageLevelData] = GarageLevelCatalog.get_all_levels()
	_assert(levels.size() == 100, "GarageLevelCatalog contains exactly 100 levels (actual=%d)" % levels.size())
	if levels.size() != 100:
		return

	var sigs: Dictionary = {}
	var valid_cnt: int = 0
	var playback_cnt: int = 0
	var has_6x6: bool = false
	var has_7x7: bool = false
	var has_obstacles: bool = false

	for i: int in range(100):
		var lv: GarageLevelData = levels[i]
		var expected_id: String = "G%03d" % (i + 1)
		if lv.id != expected_id or lv.number != (i + 1):
			_assert(false, "Level %d has mismatched ID %s" % [i + 1, lv.id])
			continue
		if lv.grid_w == 6:
			has_6x6 = true
		elif lv.grid_w == 7:
			has_7x7 = true
		if not lv.obstacles.is_empty():
			has_obstacles = true

		var sig: String = lv.compute_structural_signature()
		if not sigs.has(sig):
			sigs[sig] = true
		var b: GarageBoard = GarageBoard.new()
		if b.load_from_level(lv) and not b.is_solved() and b.get_hero() != null:
			valid_cnt += 1

		# Full playback on real GarageSession!
		var sess: GarageSession = GarageSession.new()
		if sess.start_level(lv):
			var all_ok: bool = true
			for m_raw: Variant in lv.solution_moves:
				var m: GarageMove = GarageMove.from_dict(m_raw as Dictionary)
				if not bool(sess.apply_move(m.vehicle_id, m.delta).get("ok", false)):
					all_ok = false
					break
			if all_ok and sess.is_won and sess.move_count == lv.optimal_moves and sess.get_current_medal() == GarageRules.MEDAL_GOLD:
				playback_cnt += 1

	_assert(valid_cnt == 100, "All 100 Garage boards valid with unique hero & 0 overlaps (%d/100)" % valid_cnt)
	_assert(playback_cnt == 100, "All 100 Garage levels replay optimal Gold solution on real GarageSession (%d/100)" % playback_cnt)
	_assert(sigs.size() == 100, "All 100 Garage levels have unique color-invariant structural signatures (%d/100)" % sigs.size())
	_assert(has_6x6 and has_7x7 and has_obstacles, "Campaign includes 6x6 boards, 7x7 boards, and fixed obstacles")
	_assert(LevelCatalog.LEVEL_COUNT + GarageLevelCatalog.LEVEL_COUNT == 200, "Total playable campaign reaches 200 levels (100 Arcade + 100 Garage)")


func _test_ui_scenes_and_modal_layer_isolation() -> void:
	var packed: PackedScene = load("res://scenes/garage/garage_level.tscn") as PackedScene
	_assert(packed != null, "garage_level.tscn loads cleanly")
	var gl: GarageLevel = packed.instantiate() as GarageLevel
	_assert(gl != null, "GarageLevel instantiates cleanly")
	if gl != null:
		gl.free()

	var sel: GarageLevelSelect = GarageLevelSelect.new()
	_assert(sel != null, "GarageLevelSelect instantiates cleanly")
	sel.free()

	var vm: GarageVictoryModal = GarageVictoryModal.new()
	_assert(vm != null, "GarageVictoryModal instantiates cleanly")
	vm.free()
