extends SceneTree

## Cozy Sand — M8 Reproducible Progression & XP Economy Simulation (Phase B).
## Runs a deterministic campaign simulation across all 100 levels (10 destinations, 20 postcards,
## natural achievements, and post-campaign mastery/replay sessions) and prints exact tables!


func _init() -> void:
	var tmp_p: String = "user://m8_xp_sim_tmp.json"
	for suf: String in ["", ".tmp", ".bak"]:
		if FileAccess.file_exists(tmp_p + suf):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_p + suf))

	var sm: SaveManager = SaveManager.new(tmp_p)
	sm.retroactive_migration_applied = true
	var obs: ProgressionObserver = ProgressionObserver.new()

	print("=== COZY SAND M8 — REPRODUCIBLE PROGRESSION SIMULATION ===")
	print("Total XP for Level 50: %d | Achievements: %d | Cosmetics: %d (50 unlockable + 5 defaults)" % [
		ExperienceManager.get_max_total_xp(),
		AchievementCatalog.get_all().size(),
		CosmeticCatalog.get_all_items().size(),
	])
	print("")
	print("| Destino | Niveles | XP Acum. | Nivel Jugadora | Logros | Cosméticos (no def.) | Colecciones |")
	print("|---|---:|---:|---:|---:|---:|---:|")

	var dests: Array[Dictionary] = DestinationCatalog.get_destinations()
	for d_i: int in range(dests.size()):
		var d: Dictionary = dests[d_i]
		var s_lvl: int = int(d["level_start"])
		var e_lvl: int = int(d["level_end"])
		for lv: int in range(s_lvl, e_lvl + 1):
			obs.on_level_loaded(lv, 2, sm)
			# Realistic player behavior: ~45% clean clears, ~55% <=4 bays, ~16 vehicles avg, ~7000 logical grains avg
			if (lv % 2) == 0:
				obs.stats.record_blocked_tap()
			obs.stats.record_station_usage(4 if (lv % 5 != 0) else 5)
			for vi: int in range(16):
				var vt: int = VehicleSpec.VehicleType.LONG_BUS if (vi % 5 == 0) else VehicleSpec.VehicleType.SMALL_CAR
				obs.stats.record_vehicle_filled(vt, 1750, 1000 + vi * (2000 if (vi % 4 == 0) else 4500))
			if lv == 15:
				ProgressionObserver.record_postcard_zoomed(sm)
				ProgressionObserver.record_visual_style_used(sm, "pixel_art_prototype")
				ProgressionObserver.record_visual_style_used(sm, "3d_miniature")
			var grants: Dictionary = sm.claim_level_victory(lv, 100)
			var tier: String = "Experto" if AchievementTracker.EXPERT_LEVEL_NUMBERS.has(lv) else ("Difícil" if (lv % 3 == 0) else "Estratégico")
			obs.on_match_victory(sm, grants, null, {"difficulty": {"tier": tier}})
			if lv == 12:
				ProgressionObserver.record_cosmetic_equipped(sm, "frame_seashells")

		var snap: Dictionary = ExperienceManager.get_progress_snapshot(sm.player_xp)
		print("| %d. %s | %d–%d | %d | **Nv. %d** | %d/%d | %d/50 | %d/5 |" % [
			d_i + 1, str(d["name"]), s_lvl, e_lvl, sm.player_xp, int(snap["level"]),
			sm.unlocked_achievements.size(), AchievementCatalog.get_all().size(),
			CosmeticInventory.count_non_default_unlocked(sm),
			CosmeticInventory.get_completed_collections(sm).size(),
		])

	# Simulate post-campaign replay + comeback on Level 2 until reaching Level 50 & full collection!
	obs.on_level_loaded(2, 2, sm)
	sm.record_defeat()
	obs.on_match_defeat(sm)
	var extra_games: int = 0
	while (ExperienceManager.compute_level_for_xp(sm.player_xp) < ExperienceManager.MAX_LEVEL or CosmeticInventory.count_non_default_unlocked(sm) < 50) and extra_games < 300:
		extra_games += 1
		var rlvl: int = 1 + (extra_games % 100)
		obs.on_level_loaded(rlvl, 2, sm)
		obs.stats.record_station_usage(4)
		for vi2: int in range(16):
			var vt2: int = VehicleSpec.VehicleType.LONG_BUS if (vi2 % 4 == 0) else VehicleSpec.VehicleType.MINIBUS
			obs.stats.record_vehicle_filled(vt2, 1800, 1000 + vi2 * 2200)
		var rgrants: Dictionary = sm.claim_level_victory(rlvl, 100)
		obs.on_match_victory(sm, rgrants, null, {})

	var final_snap: Dictionary = ExperienceManager.get_progress_snapshot(sm.player_xp)
	print("")
	print("POST-CAMPAIGN EXTRA REPLAYS TO MAX LEVEL 50 & FULL COLLECTION: %d partidas adicionales (~%d min)" % [extra_games, int(round(float(extra_games) * 1.5))])
	print("FINAL STATE: XP=%d | Level=%d/50 | Achievements=%d/%d | Cosmetics=%d/50 | Collections=%d/5" % [
		sm.player_xp, int(final_snap["level"]),
		sm.unlocked_achievements.size(), AchievementCatalog.get_all().size(),
		CosmeticInventory.count_non_default_unlocked(sm),
		CosmeticInventory.get_completed_collections(sm).size(),
	])
	# Print any achievements still locked (to verify 100% are reachable!)
	var missing_a: Array[String] = []
	for a: Dictionary in AchievementCatalog.get_all():
		if not sm.unlocked_achievements.has(str(a["id"])):
			missing_a.append(str(a["id"]))
	var missing_c: Array[String] = []
	for c: Dictionary in CosmeticCatalog.get_all_items():
		if not CosmeticInventory.is_unlocked(sm, str(c["id"])):
			missing_c.append(str(c["id"]))
	print("UNREACHED ACHIEVEMENTS: %s" % str(missing_a))
	print("UNREACHED COSMETICS: %s" % str(missing_c))

	for suf2: String in ["", ".tmp", ".bak"]:
		if FileAccess.file_exists(tmp_p + suf2):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_p + suf2))
	quit(0)
