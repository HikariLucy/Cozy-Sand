class_name RewardManager
extends RefCounted

## Cozy Sand — Unified Reward, Unlock & Retroactive Migration Coordinator (M8 Phases E & H).
## Guarantees:
## - Single deterministic convergence pass grouping XP, level-ups, achievements, cosmetics & collections.
## - Strict idempotence: never duplicates XP, achievements, or cosmetic unlocks on replay or reboot.
## - Retroactive v2 -> v3 migration ("Los recuerdos de tu viaje"): ONLY awards milestones provable
##   from persisted v2 progress (completed_levels, destinations, postcards); never fabricates stats.

const DESTINATION_COSMETIC_REWARDS: Dictionary = {
	"dest_01_cherry_beach":     ["frame_seashells", "veh_tropical"],
	"dest_02_firefly_forest":   ["frame_enchanted_forest", "title_firefly_friend"],
	"dest_03_sakura_garden":    ["frame_sakura", "title_sakura_keeper"],
	"dest_04_candy_village":    ["frame_candy", "title_sweet_baker"],
	"dest_05_snowy_alps":       ["frame_ice_crystal", "title_alpine_explorer"],
	"dest_06_sunflower_valley": ["frame_sunflowers", "title_sunflower_walker"],
	"dest_07_golden_oasis":     ["frame_golden_oasis", "title_oasis_navigator"],
	"dest_08_lantern_city":     ["frame_night_lanterns", "title_lantern_watcher"],
	"dest_09_cloud_islands":    ["frame_sky_clouds", "title_cloud_captain"],
	"dest_10_home_sweet_home":  ["frame_memory_album", "title_home_heart"],
}


static func evaluate_and_grant(save: SaveManager, base_xp_delta: int = 0, retroactive_only: bool = false, persist: bool = true) -> Dictionary:
	## Runs a deterministic fixed-point reward sweep and returns a single grouped reward bundle!
	if save == null:
		return _empty_bundle()
	CosmeticInventory.ensure_defaults(save)

	var old_xp: int = save.player_xp
	var old_lvl: int = ExperienceManager.compute_level_for_xp(old_xp)
	if base_xp_delta > 0:
		save.player_xp += base_xp_delta

	var new_achs: Array[Dictionary] = []
	var new_cos_ids: Array[String] = []
	var new_cols: Array[String] = []

	var cols_before: Array[String] = CosmeticInventory.get_completed_collections(save)

	# Fixed-point convergence (at most 5 sweeps: achievement -> XP -> level-up -> cosmetic -> collection -> achievement!)
	for _pass: int in range(5):
		var changed: bool = false

		# 1. Destination completion direct cosmetic rewards
		for dest_id: String in save.completed_destinations:
			var d_rewards: Array = DESTINATION_COSMETIC_REWARDS.get(dest_id, [])
			for cid: Variant in d_rewards:
				var c_str: String = str(cid)
				if CosmeticInventory.unlock_cosmetic(save, c_str, true):
					new_cos_ids.append(c_str)
					changed = true

		# 1b. Garage Challenge chapter completion hero-car unlocks (M9 Phase I)
		for g_ch: int in save.get_garage_completed_chapters():
			var gcar_id: String = "gcar_ch%02d" % g_ch
			if CosmeticCatalog.has_item(gcar_id) and CosmeticInventory.unlock_cosmetic(save, gcar_id, true):
				new_cos_ids.append(gcar_id)
				changed = true

		# 2. Player XP level milestone rewards (strictly idempotent via CosmeticInventory!)
		var cur_lvl: int = ExperienceManager.compute_level_for_xp(save.player_xp)
		var ms_map: Dictionary = ExperienceManager.get_milestone_rewards()
		for req_lvl: int in ms_map.keys():
			if cur_lvl >= req_lvl:
				for cid2: Variant in ms_map[req_lvl]:
					var c2_str: String = str(cid2)
					if CosmeticInventory.unlock_cosmetic(save, c2_str, true):
						new_cos_ids.append(c2_str)
						changed = true

		# 3. Evaluate achievements (strictly retroactive_only during v2->v3 backfill!)
		var unlocked_now: Array[Dictionary] = AchievementTracker.evaluate_new_unlocks(save, retroactive_only)
		for ach: Dictionary in unlocked_now:
			new_achs.append(ach)
			var axp: int = int(ach.get("xp_reward", 0))
			if axp > 0:
				save.player_xp += axp
			var acos: String = str(ach.get("cosmetic_reward", ""))
			if acos != "" and CosmeticInventory.unlock_cosmetic(save, acos, true):
				new_cos_ids.append(acos)
			changed = true

		if not changed:
			break

	var cols_after: Array[String] = CosmeticInventory.get_completed_collections(save)
	for col_id: String in cols_after:
		if not cols_before.has(col_id) and not new_cols.has(col_id):
			new_cols.append(col_id)

	var new_lvl: int = ExperienceManager.compute_level_for_xp(save.player_xp)
	var xp_gained: int = save.player_xp - old_xp

	if persist:
		save.save_data()

	return {
		"xp_gained": xp_gained,
		"old_level": old_lvl,
		"new_level": new_lvl,
		"leveled_up": new_lvl > old_lvl,
		"new_achievements": new_achs,
		"new_cosmetics": new_cos_ids,
		"new_collections": new_cols,
		"has_any_reward": (new_lvl > old_lvl) or (not new_achs.is_empty()) or (not new_cos_ids.is_empty()),
	}


static func apply_retroactive_migration(save: SaveManager) -> Dictionary:
	## Idempotent v2 -> v3 retroactive reward calculation (M8 Phase H).
	## Awards ONLY experience, achievements & cosmetics strictly provable from existing
	## completed_levels, completed_destinations, and unlocked_postcards.
	if save == null:
		return _empty_bundle()
	CosmeticInventory.ensure_defaults(save)
	if save.retroactive_migration_applied:
		return _empty_bundle()

	save.retroactive_migration_applied = true
	if save.completed_levels.is_empty() and save.unlocked_postcards.is_empty() and save.completed_destinations.is_empty():
		# Brand new player: no retroactive banner needed
		save.pending_retroactive_summary = {}
		return _empty_bundle()

	# Reconstruct strictly provable campaign XP (never fabricates unrecorded skill/sand stats!)
	var provable_xp: int = 0
	for lv: int in save.completed_levels:
		provable_xp += ExperienceManager.XP_LEVEL_FIRST_CLEAR
		if AchievementTracker.EXPERT_LEVEL_NUMBERS.has(lv):
			provable_xp += ExperienceManager.XP_LEVEL_EXPERT_BONUS
	provable_xp += save.completed_destinations.size() * ExperienceManager.XP_DESTINATION_COMPLETE
	provable_xp += save.unlocked_postcards.size() * ExperienceManager.XP_POSTCARD_UNLOCK

	# Track current visual style as visited
	if save.visual_style != "" and not save.visited_visual_styles.has(save.visual_style):
		save.visited_visual_styles.append(save.visual_style)

	# Set provable games_played floor from existing victories + defeats
	if save.games_played < (save.total_victories + save.total_defeats):
		save.games_played = save.total_victories + save.total_defeats

	var bundle: Dictionary = evaluate_and_grant(save, provable_xp, true, false)
	var ach_ids: Array[String] = []
	for a: Dictionary in bundle["new_achievements"]:
		ach_ids.append(str(a["id"]))

	save.pending_retroactive_summary = {
		"levels_preserved": save.completed_levels.size(),
		"destinations_preserved": save.completed_destinations.size(),
		"postcards_preserved": save.unlocked_postcards.size(),
		"xp_granted": int(bundle["xp_gained"]),
		"new_level": int(bundle["new_level"]),
		"achievement_ids": ach_ids,
		"cosmetic_ids": bundle["new_cosmetics"],
		"collection_ids": bundle["new_collections"],
	}
	return bundle


static func _empty_bundle() -> Dictionary:
	return {
		"xp_gained": 0,
		"old_level": 1,
		"new_level": 1,
		"leveled_up": false,
		"new_achievements": [],
		"new_cosmetics": [],
		"new_collections": [],
		"has_any_reward": false,
	}
