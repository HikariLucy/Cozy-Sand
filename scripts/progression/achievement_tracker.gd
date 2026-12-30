class_name AchievementTracker
extends RefCounted

## Cozy Sand — Deterministic Verifiable Achievement Evaluator (M8 Phase C).
## Computes exact progress for all 44 achievements directly from SaveManager state.
## Never grants duplicates, never invents historical metrics during v2->v3 migration.

const EXPERT_LEVEL_NUMBERS: Array[int] = [12, 67]


static func get_metric_value(save: SaveManager, metric: String) -> int:
	if save == null:
		return 0
	match metric:
		"unique_levels_completed":
			return save.completed_levels.size()
		"destinations_completed":
			return save.completed_destinations.size()
		"unlocked_destinations_count":
			return save.unlocked_destinations.size()
		"postcards_unlocked":
			return save.unlocked_postcards.size()
		"cosmetics_unlocked_non_default":
			return CosmeticInventory.count_non_default_unlocked(save)
		"collections_completed":
			return CosmeticInventory.get_completed_collections(save).size()
		"clean_clears":
			return save.clean_clears_total
		"four_bay_clears":
			return save.four_bay_clears_total
		"expert_levels_completed":
			var ex_c: int = 0
			for lv: int in EXPERT_LEVEL_NUMBERS:
				if save.completed_levels.has(lv):
					ex_c += 1
			return ex_c
		"best_win_streak":
			return save.best_win_streak
		"comeback_wins":
			return save.comeback_wins_total
		"replayed_victories":
			return save.replayed_victories_total
		"logical_sand_collected":
			return save.logical_sand_collected_total
		"vehicles_filled":
			return save.vehicles_filled_total
		"long_buses_filled":
			return save.long_buses_filled_total
		"simultaneous_fill_combos":
			return save.simultaneous_fill_combos_total
		"completed_level_5":
			return 1 if save.completed_levels.has(5) else 0
		"completed_level_20":
			return 1 if save.completed_levels.has(20) else 0
		"completed_level_30":
			return 1 if save.completed_levels.has(30) else 0
		"completed_level_98":
			return 1 if save.completed_levels.has(98) else 0
		"completed_level_100":
			return 1 if save.completed_levels.has(100) else 0
		"equipped_cosmetic_actions":
			return save.equipped_cosmetic_actions
		"postcards_zoomed":
			return save.postcards_zoomed_total
		"visual_styles_tried_count":
			return save.visited_visual_styles.size()
		# M9 Garage Challenge metrics
		"garage_completed":
			return save.get_garage_completed_count()
		"garage_gold_medals":
			return int(save.get_garage_medal_counts().get(GarageRules.MEDAL_GOLD, 0))
		"garage_no_hint_clears":
			return int(save.get_garage_stats().get("no_hint_clears", 0))
		"garage_first_try_clears":
			return int(save.get_garage_stats().get("first_try_clears", 0))
		"garage_backup_clears":
			return int(save.get_garage_stats().get("backup_clears", 0))
		"garage_perfect_gold_clears":
			return int(save.get_garage_stats().get("perfect_gold_clears", 0))
		"garage_cars_unlocked":
			var gc_cnt: int = 0
			for cid: String in save.unlocked_cosmetics:
				if cid.begins_with("gcar_ch"):
					gc_cnt += 1
			return gc_cnt
		"garage_chapters_completed":
			return save.get_garage_completed_chapters().size()
		"garage_completed_100":
			return 1 if save.is_garage_level_completed("G100") else 0
		"total_200_levels_completed":
			return save.completed_levels.size() + save.get_garage_completed_count()
		_:
			return 0


static func evaluate_new_unlocks(save: SaveManager, retroactive_only: bool = false) -> Array[Dictionary]:
	## Scans all achievements, unlocks newly satisfied ones idempotently with timestamp,
	## and returns the list of newly unlocked achievement dictionaries.
	var newly_unlocked: Array[Dictionary] = []
	if save == null:
		return newly_unlocked
	var now_unix: int = int(Time.get_unix_time_from_system())
	for ach: Dictionary in AchievementCatalog.get_all():
		var aid: String = str(ach["id"])
		if save.unlocked_achievements.has(aid):
			continue
		if retroactive_only and not bool(ach.get("retroactive_safe", false)):
			continue
		var cur_val: int = get_metric_value(save, str(ach["metric"]))
		var target: int = int(ach["target"])
		if cur_val >= target:
			save.unlocked_achievements.append(aid)
			save.achievement_unlocked_at[aid] = now_unix
			newly_unlocked.append(ach)
	return newly_unlocked


static func get_achievement_state(save: SaveManager, ach_id: String) -> Dictionary:
	var ach: Dictionary = AchievementCatalog.get_achievement(ach_id)
	if ach.is_empty():
		return {}
	var unlocked: bool = save != null and save.unlocked_achievements.has(ach_id)
	var target: int = maxi(1, int(ach["target"]))
	var cur: int = target if unlocked else mini(target, get_metric_value(save, str(ach["metric"])))
	var ts: int = int(save.achievement_unlocked_at.get(ach_id, 0)) if save != null else 0
	return {
		"id": ach_id,
		"name": str(ach["name"]),
		"description": str(ach["description"]),
		"category": str(ach["category"]),
		"icon": str(ach["icon"]),
		"is_secret": bool(ach["is_secret"]),
		"secret_hint": str(ach["secret_hint"]),
		"current": cur,
		"target": target,
		"ratio": clampf(float(cur) / float(target), 0.0, 1.0),
		"unlocked": unlocked,
		"unlocked_at_unix": ts,
		"xp_reward": int(ach["xp_reward"]),
		"cosmetic_reward": str(ach["cosmetic_reward"]),
	}


static func get_all_states(save: SaveManager) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for ach: Dictionary in AchievementCatalog.get_all():
		out.append(get_achievement_state(save, str(ach["id"])))
	return out
