class_name GarageProgression
extends RefCounted

## Cozy Sand — Garage Challenge Progression, Medal, Record, Chapter & XP Coordinator (M9 Phases F/I/J/K).
## Completely decoupled from Arcade PuzzleSession; integrates cleanly with SaveManager,
## ExperienceManager, RewardManager, AchievementTracker, and CosmeticInventory.
## Guarantees:
## - Lower medals on replay NEVER overwrite higher earned medals.
## - Anti-farm XP: first clear, first Silver, first Gold, genuine record beat & first chapter clear only.
## - Idempotent chapter unlocks of the 10 special Camila hero car designs ("El Garaje de Camila").
## - Special G100 Finale & 200-Level Grand Recognition ("La gran viajera").


static func record_victory(save: SaveManager, session: GarageSession) -> Dictionary:
	if save == null or session == null or session.level == null or not session.is_won:
		return {"ok": false}

	var lvl: GarageLevelData = session.level
	var gd: Dictionary = save.get_garage_data()
	var stats: Dictionary = gd["stats"] as Dictionary
	var comp_list: Array = gd["completed_puzzles"] as Array
	var best_moves_map: Dictionary = gd["best_moves"] as Dictionary
	var medals_map: Dictionary = gd["medals"] as Dictionary
	var claimed: Array = gd["claimed_rewards"] as Array
	var ch_done: Array = gd["completed_chapters"] as Array

	var moves_used: int = session.move_count
	var earned_medal: String = session.get_current_medal()
	var is_first_clear: bool = not comp_list.has(lvl.id)
	var prev_best: int = int(best_moves_map.get(lvl.id, 0))
	var prev_medal: String = str(medals_map.get(lvl.id, GarageRules.MEDAL_NONE))
	var is_new_record: bool = (prev_best == 0) or (moves_used < prev_best)

	# 1. Update completion, unlock next level, best moves & strictly monotonic medal!
	if is_first_clear:
		comp_list.append(lvl.id)
	var next_lvl: int = mini(GarageLevelCatalog.LEVEL_COUNT, lvl.number + 1)
	if next_lvl > int(gd["highest_unlocked"]):
		gd["highest_unlocked"] = next_lvl
	gd["last_level"] = lvl.number
	gd["in_progress"] = {}  # Clear mid-puzzle state on victory!

	if is_new_record:
		best_moves_map[lvl.id] = moves_used
		if prev_best > 0:
			stats["records_beaten"] = int(stats.get("records_beaten", 0)) + 1

	var final_medal: String = GarageRules.best_medal(prev_medal, earned_medal)
	medals_map[lvl.id] = final_medal
	var medal_upgraded: bool = GarageRules.medal_rank(final_medal) > GarageRules.medal_rank(prev_medal)

	# 2. Update truthful lifetime Garage stats (anti-inflation!)
	stats["total_moves"] = int(stats.get("total_moves", 0)) + maxi(moves_used, session.total_session_moves_made)
	stats["total_hints_used"] = int(stats.get("total_hints_used", 0)) + session.hints_used

	# Skill milestone tracking (per unique level idempotently to avoid trivial replay farming!)
	if session.hints_used == 0:
		var nh_key: String = "g_no_hint_%s" % lvl.id
		if not claimed.has(nh_key):
			claimed.append(nh_key)
			stats["no_hint_clears"] = int(stats.get("no_hint_clears", 0)) + 1

	if session.undo_count == 0 and session.restart_count == 0 and session.hints_used == 0:
		var ft_key: String = "g_first_try_%s" % lvl.id
		if not claimed.has(ft_key):
			claimed.append(ft_key)
			stats["first_try_clears"] = int(stats.get("first_try_clears", 0)) + 1

	if session.hero_moved_backward:
		var bk_key: String = "g_backup_%s" % lvl.id
		if not claimed.has(bk_key):
			claimed.append(bk_key)
			stats["backup_clears"] = int(stats.get("backup_clears", 0)) + 1

	if earned_medal == GarageRules.MEDAL_GOLD and session.hints_used == 0 and session.undo_count == 0:
		var pg_key: String = "g_perf_gold_%s" % lvl.id
		if not claimed.has(pg_key):
			claimed.append(pg_key)
			stats["perfect_gold_clears"] = int(stats.get("perfect_gold_clears", 0)) + 1

	# 3. Compute anti-farm XP delta!
	var xp_delta: int = 0
	var first_key: String = "g_clear_%s" % lvl.id
	if not claimed.has(first_key):
		claimed.append(first_key)
		xp_delta += ExperienceManager.XP_GARAGE_FIRST_CLEAR

	if GarageRules.medal_rank(earned_medal) >= GarageRules.medal_rank(GarageRules.MEDAL_SILVER):
		var sil_key: String = "g_silver_%s" % lvl.id
		if not claimed.has(sil_key):
			claimed.append(sil_key)
			xp_delta += ExperienceManager.XP_GARAGE_FIRST_SILVER

	if earned_medal == GarageRules.MEDAL_GOLD:
		var gold_key: String = "g_gold_%s" % lvl.id
		if not claimed.has(gold_key):
			claimed.append(gold_key)
			xp_delta += ExperienceManager.XP_GARAGE_FIRST_GOLD

	# Record beat bonus (only when genuinely improving over a prior recorded clear!)
	if is_new_record and prev_best > 0:
		xp_delta += ExperienceManager.XP_GARAGE_RECORD_BEAT

	# 4. Check Chapter completion (all 10 levels in lvl.chapter completed!)
	var ch_num: int = lvl.chapter
	var ch_info: Dictionary = GarageLevelCatalog.get_chapter(ch_num)
	var all_ch_done: bool = true
	for n: int in range(int(ch_info.get("level_start", 1)), int(ch_info.get("level_end", 10)) + 1):
		if not comp_list.has("G%03d" % n):
			all_ch_done = false
			break

	var chapter_just_completed: bool = false
	var unlocked_chapter_car: String = ""
	if all_ch_done:
		if not ch_done.has(ch_num):
			ch_done.append(ch_num)
			ch_done.sort()
			chapter_just_completed = true
		var ch_xp_key: String = "g_chapter_%02d" % ch_num
		if not claimed.has(ch_xp_key):
			claimed.append(ch_xp_key)
			xp_delta += ExperienceManager.XP_GARAGE_CHAPTER_COMPLETE
		var reward_car_id: String = str(ch_info.get("reward_vehicle_id", "gcar_ch%02d" % ch_num))
		if CosmeticInventory.unlock_cosmetic(save, reward_car_id, true):
			unlocked_chapter_car = reward_car_id

	# 5. Evaluate global XP, Level-ups, Achievements (including 20 Garage ones & 200-level Grand Title!)
	save.last_played_mode = "garage"
	var bundle: Dictionary = RewardManager.evaluate_and_grant(save, xp_delta, false, false)

	var is_g100_finale: bool = (lvl.number == GarageLevelCatalog.LEVEL_COUNT) and (not bool(gd.get("finale_seen", false)))
	if is_g100_finale:
		gd["finale_seen"] = true

	var total_200: int = save.completed_levels.size() + comp_list.size()
	var is_grand_200: bool = (total_200 >= 200) and (not bool(gd.get("grand_200_seen", false)))
	if is_grand_200:
		gd["grand_200_seen"] = true

	save.save_data()

	return {
		"ok": true,
		"level_id": lvl.id,
		"level_number": lvl.number,
		"moves": moves_used,
		"optimal_moves": lvl.optimal_moves,
		"silver_moves": lvl.silver_moves,
		"earned_medal": earned_medal,
		"best_medal": final_medal,
		"medal_upgraded": medal_upgraded,
		"is_first_clear": is_first_clear,
		"is_new_record": is_new_record,
		"prev_best": prev_best,
		"chapter_just_completed": chapter_just_completed,
		"chapter_num": ch_num,
		"unlocked_chapter_car": unlocked_chapter_car,
		"is_g100_finale": is_g100_finale,
		"is_grand_200": is_grand_200,
		"total_200": total_200,
		"xp_gained": int(bundle.get("xp_gained", 0)),
		"old_level": int(bundle.get("old_level", 1)),
		"new_level": int(bundle.get("new_level", 1)),
		"leveled_up": bool(bundle.get("leveled_up", false)),
		"new_achievements": bundle.get("new_achievements", []),
		"new_cosmetics": bundle.get("new_cosmetics", []),
		"new_collections": bundle.get("new_collections", []),
	}


static func get_chapter_progress(save: SaveManager, chapter_num: int) -> Dictionary:
	var ch_info: Dictionary = GarageLevelCatalog.get_chapter(chapter_num)
	if ch_info.is_empty():
		return {"completed": 0, "total": 10, "gold": 0, "silver": 0, "bronze": 0, "unlocked": false}
	var l_start: int = int(ch_info["level_start"])
	var l_end: int = int(ch_info["level_end"])
	var comp: int = 0
	var gold: int = 0
	var silver: int = 0
	var bronze: int = 0
	var highest: int = save.get_garage_highest_unlocked() if save != null else 1
	for n: int in range(l_start, l_end + 1):
		var lid: String = "G%03d" % n
		if save != null and save.is_garage_level_completed(lid):
			comp += 1
		var m: String = save.get_garage_medal(lid) if save != null else GarageRules.MEDAL_NONE
		if m == GarageRules.MEDAL_GOLD:
			gold += 1
		elif m == GarageRules.MEDAL_SILVER:
			silver += 1
		elif m == GarageRules.MEDAL_BRONZE:
			bronze += 1
	return {
		"chapter": chapter_num,
		"completed": comp,
		"total": l_end - l_start + 1,
		"gold": gold,
		"silver": silver,
		"bronze": bronze,
		"unlocked": highest >= l_start,
		"is_complete": comp >= (l_end - l_start + 1),
	}
