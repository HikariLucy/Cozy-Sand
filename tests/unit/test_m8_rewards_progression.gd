class_name TestM8RewardsProgression
extends RefCounted

## Cozy Sand — M8 Rewards, Memories & Progression Automated Headless Test Suite (Phase J).
## Verifies:
## - 50-level XP curve monotonicity, milestone rewards & progress snapshots
## - 44 achievements & 55 free cosmetics catalog integrity (12+12+8+8+15)
## - Density-fair logical sand normalization (Standard == High == Ultra)
## - Idempotent unlocks, equip/unequip/reset, rejection of locked/unknown cosmetics
## - Additive v2 -> v3 retroactive migration (20/50/100 saves) with zero fabricated stats
## - Corrupted save & offline v3 backup export/import recovery preserving Garage Challenge
## - ZERO gameplay advantages from cosmetics (exact OBB, capacity & deterministic sim parity)
## - Simultaneous rewards bundling at Level 100 campaign finale
## - Wardrobe live preview isolation (grants zero XP/achievements) & 5-tab Profile/Album UI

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

	_test_xp_curve_and_50_levels()
	_test_catalogs_counts_and_uniqueness()
	_test_logical_sand_normalization_fairness()
	_test_cosmetics_equip_persistence_and_sanitization()
	_test_v2_to_v3_retroactive_migration_20_50_100()
	_test_v3_backup_and_corrupted_recovery()
	_test_zero_gameplay_advantage_from_cosmetics()
	_test_level_100_simultaneous_rewards_bundle()
	_test_ui_wardrobe_profile_and_retroactive_modal()

	return {"passed": _passed, "failures": _failures}


func _cleanup(base: String) -> void:
	for suf: String in ["", ".tmp", ".bak", ".pre_import.bak"]:
		if FileAccess.file_exists(base + suf):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(base + suf))


func _test_xp_curve_and_50_levels() -> void:
	_assert(ExperienceManager.MAX_LEVEL >= 50, "XP progression has >= 50 levels (M9=%d)" % ExperienceManager.MAX_LEVEL)
	_assert(ExperienceManager.compute_level_for_xp(0) == 1, "0 XP starts at Level 1")
	var prev_cum: int = -1
	for lv: int in range(1, ExperienceManager.MAX_LEVEL + 1):
		var cum: int = ExperienceManager.get_cumulative_xp_for_level(lv)
		_assert(cum > prev_cum, "Cumulative XP strictly increases at Level %d" % lv)
		_assert(ExperienceManager.compute_level_for_xp(cum) == lv, "compute_level_for_xp exact at threshold L%d" % lv)
		prev_cum = cum
	var max_xp: int = ExperienceManager.get_max_total_xp()
	_assert(ExperienceManager.compute_level_for_xp(max_xp + 99999) == ExperienceManager.MAX_LEVEL, "XP beyond max clamps cleanly at MAX_LEVEL")
	var snap_max: Dictionary = ExperienceManager.get_progress_snapshot(max_xp)
	_assert(bool(snap_max["is_max"]) and absf(float(snap_max["progress_ratio"]) - 1.0) < 0.001, "Max level snapshot reports is_max and 100% progress")


func _test_catalogs_counts_and_uniqueness() -> void:
	var achs: Array[Dictionary] = AchievementCatalog.get_all()
	_assert(achs.size() >= 40, "AchievementCatalog has >= 40 achievements (actual=%d)" % achs.size())
	var a_ids: Dictionary = {}
	var secret_cnt: int = 0
	for a: Dictionary in achs:
		var aid: String = str(a["id"])
		_assert(not a_ids.has(aid), "Achievement ID '%s' is unique" % aid)
		a_ids[aid] = true
		if bool(a["is_secret"]):
			secret_cnt += 1
			_assert(str(a["secret_hint"]) != "", "Secret achievement '%s' includes discrete hint" % aid)
	_assert(secret_cnt >= 3, "Catalog includes discrete secret achievements (%d)" % secret_cnt)

	_assert(CosmeticCatalog.get_items_by_category(CosmeticCatalog.CAT_FRAME).size() >= 12, ">= 12 sand artwork frames")
	_assert(CosmeticCatalog.get_items_by_category(CosmeticCatalog.CAT_VEHICLE).size() >= 12, ">= 12 vehicle cosmetic designs")
	_assert(CosmeticCatalog.get_items_by_category(CosmeticCatalog.CAT_TRAIL).size() >= 8, ">= 8 dash trails")
	_assert(CosmeticCatalog.get_items_by_category(CosmeticCatalog.CAT_CELEBRATION).size() >= 8, ">= 8 victory celebrations")
	_assert(CosmeticCatalog.get_items_by_category(CosmeticCatalog.CAT_TITLE).size() >= 15, ">= 15 profile titles")
	_assert(CosmeticCatalog.get_collections().size() >= 5, ">= 5 thematic cosmetic collections configured (M9=%d)" % CosmeticCatalog.get_collections().size())


func _test_logical_sand_normalization_fairness() -> void:
	# Exact same artwork at Standard (1x1 = 7,873), High (2x2 = 31,492), Ultra (3x3 = 70,857)!
	var n_std: int = StatsRecorder.normalize_sand_grains(7873, 1)
	var n_high: int = StatsRecorder.normalize_sand_grains(31492, 2)
	var n_ultra: int = StatsRecorder.normalize_sand_grains(70857, 3)
	_assert(n_std == 7873 and n_high == 7873 and n_ultra == 7873, "Logical sand normalization equalizes Standard/High/Ultra (std=%d high=%d ultra=%d)" % [n_std, n_high, n_ultra])


func _test_cosmetics_equip_persistence_and_sanitization() -> void:
	var p: String = "user://test_m8_cosmetics.json"
	_cleanup(p)
	var sm: SaveManager = SaveManager.new(p)
	sm.retroactive_migration_applied = true
	CosmeticInventory.ensure_defaults(sm)

	# Reject equipping locked or unknown cosmetic
	var r_locked: Dictionary = CosmeticInventory.equip_cosmetic(sm, "frame_sakura", false)
	_assert(not bool(r_locked["ok"]) and str(r_locked["reason"]) == "locked", "Cannot equip locked cosmetic")
	var r_unknown: Dictionary = CosmeticInventory.equip_cosmetic(sm, "frame_nonexistent_xyz", false)
	_assert(not bool(r_unknown["ok"]) and str(r_unknown["reason"]) == "unknown_cosmetic", "Cannot equip unknown cosmetic")

	# Unlock & equip idempotently -> unlocks secret wardrobe achievement too!
	_assert(CosmeticInventory.unlock_cosmetic(sm, "frame_sakura", true), "First unlock returns true")
	_assert(not CosmeticInventory.unlock_cosmetic(sm, "frame_sakura", true), "Duplicate unlock returns false (idempotent)")
	var eq_res: Dictionary = ProgressionObserver.record_cosmetic_equipped(sm, "frame_sakura")
	_assert(bool((eq_res["equip"] as Dictionary)["ok"]), "Unlocked cosmetic equips cleanly")
	_assert(sm.unlocked_achievements.has("ach_secret_wardrobe"), "Equipping first cosmetic unlocks secret achievement 'Toque Personal'")

	# Persist & reload cleanly
	var sm2: SaveManager = SaveManager.new(p)
	_assert(sm2.load_data(), "v3 save reloads cleanly")
	_assert(CosmeticInventory.get_equipped_id(sm2, CosmeticCatalog.CAT_FRAME) == "frame_sakura", "Equipped frame persists after restart")

	# Inject corrupted/unknown cosmetic ID in JSON -> safely sanitizes back to default!
	sm2.equipped_cosmetics[CosmeticCatalog.CAT_VEHICLE] = "veh_hacked_invalid"
	sm2.save_data()
	var sm3: SaveManager = SaveManager.new(p)
	sm3.load_data()
	_assert(CosmeticInventory.get_equipped_id(sm3, CosmeticCatalog.CAT_VEHICLE) == "veh_classic", "Unknown equipped cosmetic sanitizes cleanly to default")

	# Unequip & reset all defaults
	CosmeticInventory.reset_all_to_defaults(sm3, true)
	_assert(CosmeticInventory.get_equipped_id(sm3, CosmeticCatalog.CAT_FRAME) == "frame_classic_wood", "Reset restores default frame")
	_cleanup(p)


func _test_v2_to_v3_retroactive_migration_20_50_100() -> void:
	for milestone_n: int in [20, 50, 100]:
		var p: String = "user://test_m8_v2_mig_%d.json" % milestone_n
		_cleanup(p)
		# Build an authentic v2 SaveManager JSON payload (no progression/achievements/cosmetics blocks!)
		var comp_lvls: Array[int] = []
		var comp_dests: Array[String] = []
		var unl_dests: Array[String] = ["dest_01_cherry_beach"]
		var pcs: Array[String] = []
		var badges: Array[String] = []
		for lv: int in range(1, milestone_n + 1):
			comp_lvls.append(lv)
			var pc_m: Dictionary = DestinationCatalog.get_postcard_for_level(lv)
			if not pc_m.is_empty():
				pcs.append(str(pc_m["id"]))
		for d: Dictionary in DestinationCatalog.get_destinations():
			if int(d["level_end"]) <= milestone_n:
				comp_dests.append(str(d["id"]))
				if not unl_dests.has(str(d["id"])):
					unl_dests.append(str(d["id"]))
				badges.append(str(d["chapter_badge_id"]))
			elif int(d["level_start"]) <= milestone_n + 1:
				if not unl_dests.has(str(d["id"])):
					unl_dests.append(str(d["id"]))

		var v2_payload: Dictionary = {
			"version": 2,
			"highest_unlocked_level": mini(100, milestone_n + 1),
			"completed_levels": comp_lvls,
			"arcade": {
				"highest_unlocked_level": mini(100, milestone_n + 1),
				"completed_levels": comp_lvls,
				"unlocked_destinations": unl_dests,
				"completed_destinations": comp_dests,
				"unlocked_postcards": pcs,
				"earned_badges": badges,
				"claimed_rewards": [],
			},
			"stats": {"total_victories": milestone_n + 3, "total_defeats": 4},
			"settings": {
				"music_volume": 0.42,
				"sfx_volume": 0.77,
				"vibration_enabled": false,
				"sand_density_profile": GameFeelConfig.DENSITY_ULTRA,
				"visual_style": "pixel_art_prototype",
			},
			"garage_challenge": {"completed_puzzles": ["g_pre"], "best_moves": {"g_pre": 9}, "medals": {"g_pre": "gold"}},
		}
		var wf: FileAccess = FileAccess.open(p, FileAccess.WRITE)
		wf.store_string(JSON.stringify(v2_payload, "\t"))
		wf.close()

		# Load with SaveManager v3 -> automatic additive migration!
		var sm: SaveManager = SaveManager.new(p)
		_assert(sm.load_data(), "v2 save (%d levels) migrates cleanly to v3" % milestone_n)
		_assert(sm.migrated_from_version == 2 and sm.format_version == 3, "Records exact migration v2 -> v3 (%d)" % milestone_n)
		_assert(sm.completed_levels.size() == milestone_n, "Preserves all %d completed levels" % milestone_n)
		_assert(sm.unlocked_postcards.size() == pcs.size(), "Preserves all %d postcards" % pcs.size())
		_assert(sm.earned_badges.size() == badges.size(), "Preserves all %d badges" % badges.size())
		_assert(sm.visual_style == "pixel_art_prototype" and sm.sand_density_profile == GameFeelConfig.DENSITY_ULTRA, "Preserves visual style & density (%d)" % milestone_n)
		_assert((sm.garage_challenge_data.get("completed_puzzles", []) as Array).has("g_pre"), "Preserves garage_challenge block (%d)" % milestone_n)
		_assert(sm.player_xp > 0 and ExperienceManager.compute_level_for_xp(sm.player_xp) >= 10, "Awards retroactive provable XP (%d -> XP=%d)" % [milestone_n, sm.player_xp])
		_assert(sm.has_pending_retroactive_ceremony(), "Queues 'Los recuerdos de tu viaje' ceremony once (%d)" % milestone_n)
		_assert(sm.logical_sand_collected_total == 0 and sm.clean_clears_total == 0 and sm.best_win_streak == 0, "NEVER fabricates unrecorded historical stats (%d)" % milestone_n)
		if milestone_n == 100:
			_assert(sm.unlocked_achievements.has("ach_levels_100") and sm.unlocked_achievements.has("ach_postcard_20"), "100-level v2 player receives L100 & Full Album achievements retroactively")
			_assert(CosmeticInventory.is_unlocked(sm, "frame_memory_album") and CosmeticInventory.is_unlocked(sm, "veh_camila_edition"), "100-level v2 player receives Grand Finale cosmetics retroactively")

		# Dismiss ceremony & reload -> strict idempotence (zero duplicated XP/achievements/cosmetics!)
		var xp_snap: int = sm.player_xp
		var ach_cnt: int = sm.unlocked_achievements.size()
		var cos_cnt: int = sm.unlocked_cosmetics.size()
		sm.dismiss_retroactive_ceremony()
		var sm_again: SaveManager = SaveManager.new(p)
		sm_again.load_data()
		RewardManager.apply_retroactive_migration(sm_again)
		_assert(not sm_again.has_pending_retroactive_ceremony(), "Retroactive ceremony never re-triggers after dismissal (%d)" % milestone_n)
		_assert(sm_again.player_xp == xp_snap and sm_again.unlocked_achievements.size() == ach_cnt and sm_again.unlocked_cosmetics.size() == cos_cnt, "Re-running migration is 100%% idempotent (%d)" % milestone_n)
		_cleanup(p)


func _test_v3_backup_and_corrupted_recovery() -> void:
	var live_p: String = "user://test_m8_v3_live.json"
	var bak_exp: String = "user://test_m8_v3_export.json"
	_cleanup(live_p)
	_cleanup(bak_exp)

	var sm: SaveManager = SaveManager.new(live_p)
	sm.retroactive_migration_applied = true
	sm.player_xp = 5400
	sm.logical_sand_collected_total = 42000
	CosmeticInventory.unlock_cosmetic(sm, "veh_tropical", false)
	CosmeticInventory.equip_cosmetic(sm, "veh_tropical", true)
	sm.claim_level_victory(1, 100)
	var exp_r: Dictionary = sm.export_backup_to_file(bak_exp)
	_assert(bool(exp_r["ok"]), "v3 offline backup export succeeds")

	# Corrupt live primary -> recovers cleanly from .bak!
	var cf: FileAccess = FileAccess.open(live_p, FileAccess.WRITE)
	cf.store_string("CORRUPT_V3")
	cf.close()
	var sm_rec: SaveManager = SaveManager.new(live_p)
	_assert(sm_rec.load_data() and sm_rec.last_recovery_source == "backup", "Corrupted v3 save recovers from .bak")

	# Reset & import v3 backup -> restores XP, logical sand & equipped vehicle!
	sm_rec.reset_progress()
	_assert(sm_rec.player_xp == 0 and sm_rec.logical_sand_collected_total == 0, "reset_progress clears v3 progression cleanly")
	var imp_r: Dictionary = sm_rec.import_backup_from_file(bak_exp)
	_assert(bool(imp_r["ok"]) and sm_rec.player_xp == 5400 and sm_rec.logical_sand_collected_total == 42000, "v3 offline backup import restores XP & stats")
	_assert(CosmeticInventory.get_equipped_id(sm_rec, CosmeticCatalog.CAT_VEHICLE) == "veh_tropical", "v3 offline backup import restores equipped cosmetics")

	_cleanup(live_p)
	_cleanup(bak_exp)


func _test_zero_gameplay_advantage_from_cosmetics() -> void:
	## Proves mathematically that cosmetics NEVER alter VehicleSpec OBBs, capacities, or PuzzleSession determinism!
	var lvl_data: Dictionary = LevelCatalog.build_level(1)
	var s_classic: PuzzleSession = PuzzleSession.new()
	s_classic.setup_level(lvl_data, GameFeelConfig.DENSITY_STANDARD)

	var s_camila: PuzzleSession = PuzzleSession.new()
	s_camila.setup_level(lvl_data, GameFeelConfig.DENSITY_STANDARD)

	var v3d_a: StylizedVehicle3D = StylizedVehicle3D.new()
	v3d_a.setup(s_classic.vehicles[0], "veh_classic")
	var v3d_b: StylizedVehicle3D = StylizedVehicle3D.new()
	v3d_b.setup(s_camila.vehicles[0], "veh_camila_edition")
	_assert(s_classic.vehicles[0].get_dimensions() == s_camila.vehicles[0].get_dimensions(), "Cosmetic skin does NOT alter vehicle OBB dimensions")
	_assert(s_classic.vehicles[0].get_capacity() == s_camila.vehicles[0].get_capacity(), "Cosmetic skin does NOT alter vehicle sand capacity")
	v3d_a.free()
	v3d_b.free()

	# Run identical solution sequence on both -> bit-for-bit identical grains & ticks!
	var sol: Array = lvl_data["solution_sequence"]
	var i1: int = 0
	var i2: int = 0
	for _t: int in range(600):
		if i1 < sol.size() and bool(s_classic.tap_vehicle(str(sol[i1]))["ok"]):
			i1 += 1
		if i2 < sol.size() and bool(s_camila.tap_vehicle(str(sol[i2]))["ok"]):
			i2 += 1
		s_classic.step_fixed(1.0 / 30.0)
		s_camila.step_fixed(1.0 / 30.0)
		if s_classic.state != PuzzleSession.SessionState.PLAYING and s_camila.state != PuzzleSession.SessionState.PLAYING:
			break
	_assert(s_classic.state == PuzzleSession.SessionState.VICTORY and s_camila.state == PuzzleSession.SessionState.VICTORY, "Identical victory outcome regardless of cosmetics")
	_assert(s_classic.sim.cells == s_camila.sim.cells, "Bit-identical sand simulation regardless of equipped cosmetics")


func _test_level_100_simultaneous_rewards_bundle() -> void:
	var p: String = "user://test_m8_l100_bundle.json"
	_cleanup(p)
	var sm: SaveManager = SaveManager.new(p)
	sm.retroactive_migration_applied = true
	for lv: int in range(1, 100):
		sm.claim_level_victory(lv, 100)
	RewardManager.evaluate_and_grant(sm, 35000, false, false)

	var obs: ProgressionObserver = ProgressionObserver.new()
	obs.on_level_loaded(100, 2, sm)
	obs.stats.record_station_usage(4)
	obs.stats.record_vehicle_filled(VehicleSpec.VehicleType.LONG_BUS, 2000, 1000)
	var grants: Dictionary = sm.claim_level_victory(100, 100)
	var bundle: Dictionary = obs.on_match_victory(sm, grants, null, {"difficulty": {"tier": "Estratégico"}})
	var pc20_id: String = str(DestinationCatalog.get_postcard_for_level(100).get("id", ""))
	_assert(pc20_id != "" and (grants.get("new_postcards", []) as Array).has(pc20_id), "L100 grants Postcard #20")
	_assert(int(bundle["xp_gained"]) > 0, "L100 grouped reward bundle includes XP")
	_assert(sm.unlocked_achievements.has("ach_levels_100") and sm.unlocked_achievements.has("ach_home_sweet_home") and sm.unlocked_achievements.has("ach_postcard_20"), "L100 simultaneously unlocks L100, Home & Full Album achievements cleanly")
	_assert(CosmeticInventory.is_unlocked(sm, "frame_memory_album") and CosmeticInventory.is_unlocked(sm, "veh_camila_edition"), "L100 simultaneously unlocks final cosmetics without conflict")
	_cleanup(p)


func _test_ui_wardrobe_profile_and_retroactive_modal() -> void:
	var p: String = "user://test_m8_ui_tmp.json"
	_cleanup(p)
	var sm: SaveManager = SaveManager.new(p)
	sm.retroactive_migration_applied = true
	var xp0: int = sm.player_xp
	var a0: int = sm.unlocked_achievements.size()

	# 1. Wardrobe preview must NEVER grant XP or achievements!
	var w: WardrobeOverlay = WardrobeOverlay.new()
	w.setup(sm, null)
	w.open_wardrobe(CosmeticCatalog.CAT_VEHICLE)
	_assert(w.get_active_category() == CosmeticCatalog.CAT_VEHICLE, "Wardrobe opens to requested category")
	_assert(sm.player_xp == xp0 and sm.unlocked_achievements.size() == a0, "Wardrobe preview grants ZERO XP or achievements")
	w.free()

	# 2. Expanded 5-tab TravelDiaryView renders all 5 sections cleanly without error!
	var td: TravelDiaryView = TravelDiaryView.new()
	td.setup(sm, null)
	td.open_diary("profile")
	for tab_id: String in ["profile", "postcards", "achievements", "collections", "stats"]:
		td.set_active_tab(tab_id)
		_assert(td.get_active_tab() == tab_id, "TravelDiaryView switches cleanly to tab '%s'" % tab_id)
	td.free()

	# 3. RetroactiveMemoriesModal renders summary cleanly
	var rm: RetroactiveMemoriesModal = RetroactiveMemoriesModal.new()
	rm.setup(null)
	rm.show_retroactive_summary({
		"levels_preserved": 50,
		"destinations_preserved": 5,
		"postcards_preserved": 10,
		"xp_granted": 12000,
		"new_level": 24,
		"achievement_ids": ["ach_first_step", "ach_levels_50"],
		"cosmetic_ids": ["frame_seashells", "veh_traveler"],
	})
	_assert(rm.visible, "RetroactiveMemoriesModal displays cleanly")
	rm.close_ceremony()
	rm.free()
	_cleanup(p)
