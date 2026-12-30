class_name SaveManager
extends RefCounted

## 100% offline local JSON persistence for Cozy Sand (Save Format v2 — M3).
## Features:
## - Explicit schema versioning (v1 M2 -> v2 M3 automatic, non-destructive migration preserving owner progress).
## - Safe backup (.bak) creation and graceful recovery from corrupted/invalid JSON files.
## - Idempotent first-victory rewards, chapter badges, and Camila travel postcards (never duplicated on replay).
## - Clean separation between Arcade progression and future Garage Challenge progression.
## - Zero network dependencies, zero ads/monetization state.

const DEFAULT_SAVE_PATH: String = "user://cozy_sand_save.json"
const FORMAT_VERSION: int = 2

var save_path: String = DEFAULT_SAVE_PATH
var format_version: int = FORMAT_VERSION
var migrated_from_version: int = 0

# Arcade progression (preserved 100% compatible with M2)
var highest_unlocked_level: int = 1
var completed_levels: Array[int] = []
var unlocked_destinations: Array[String] = ["dest_01_cherry_beach"]
var completed_destinations: Array[String] = []

# Camila Journey & Idempotent Rewards
var unlocked_postcards: Array[String] = []
var earned_badges: Array[String] = []
var claimed_rewards: Array[String] = []

# Basic player statistics
var total_victories: int = 0
var total_defeats: int = 0

# Player preferences
var music_volume: float = 0.70
var sfx_volume: float = 0.85
var vibration_enabled: bool = true
var sand_density_profile: String = GameFeelConfig.DEFAULT_DENSITY_PROFILE
var visual_style: String = "3d_miniature"  # "3d_miniature" (default) | "pixel_art_prototype"

# Isolated future Garage Challenge state (independent from Arcade)
var garage_challenge_data: Dictionary = {
	"completed_puzzles": [],
	"best_moves": {},
	"medals": {},
}


func _init(p_path: String = DEFAULT_SAVE_PATH) -> void:
	save_path = p_path


func _backup_path() -> String:
	return save_path + ".bak"


func _reset_to_defaults_in_memory() -> void:
	format_version = FORMAT_VERSION
	migrated_from_version = 0
	highest_unlocked_level = 1
	completed_levels.clear()
	unlocked_destinations = ["dest_01_cherry_beach"]
	completed_destinations.clear()
	unlocked_postcards.clear()
	earned_badges.clear()
	claimed_rewards.clear()
	total_victories = 0
	total_defeats = 0
	music_volume = 0.70
	sfx_volume = 0.85
	vibration_enabled = true
	sand_density_profile = GameFeelConfig.DEFAULT_DENSITY_PROFILE
	visual_style = "3d_miniature"
	garage_challenge_data = {
		"completed_puzzles": [],
		"best_moves": {},
		"medals": {},
	}


func load_data() -> bool:
	_reset_to_defaults_in_memory()
	var parsed: Variant = _read_json_dict(save_path)
	if not (parsed is Dictionary):
		# Attempt graceful recovery from backup file if primary is missing or corrupted
		parsed = _read_json_dict(_backup_path())
		if not (parsed is Dictionary):
			return false

	var data: Dictionary = parsed
	var src_ver: int = int(data.get("version", 1))

	if src_ver < FORMAT_VERSION:
		_apply_v1_and_migrate(data, src_ver)
		# Persist upgraded v2 save cleanly (keeping backup of v1 first!)
		save_data()
		return true

	_apply_v2_data(data)
	return true


func _read_json_dict(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return null
	var raw: String = f.get_as_text()
	f.close()
	if raw.strip_edges().is_empty():
		return null
	var j: JSON = JSON.new()
	if j.parse(raw) == OK and j.data is Dictionary:
		return j.data
	return null


func _apply_v1_and_migrate(data: Dictionary, src_ver: int) -> void:
	## Non-destructive migration from M2 (v1) to M3 (v2): preserves all completed levels & settings,
	## and backfills any postcards/badges already earned by completed levels.
	migrated_from_version = src_ver
	format_version = FORMAT_VERSION
	highest_unlocked_level = maxi(1, int(data.get("highest_unlocked_level", 1)))
	completed_levels.clear()
	var raw_completed: Variant = data.get("completed_levels", [])
	if raw_completed is Array:
		for item: Variant in raw_completed:
			var lvl_num: int = int(item)
			if lvl_num >= 1 and not completed_levels.has(lvl_num):
				completed_levels.append(lvl_num)
	completed_levels.sort()

	music_volume = clampf(float(data.get("music_volume", 0.70)), 0.0, 1.0)
	sfx_volume = clampf(float(data.get("sfx_volume", 0.85)), 0.0, 1.0)
	vibration_enabled = bool(data.get("vibration_enabled", true))
	total_victories = completed_levels.size()

	# Backfill idempotent rewards, postcards, and chapter completion for already-cleared M2 levels
	for lvl_num: int in completed_levels:
		_grant_level_milestones_idempotent(lvl_num)


func _apply_v2_data(data: Dictionary) -> void:
	format_version = FORMAT_VERSION
	migrated_from_version = 0
	var arcade: Dictionary = data.get("arcade", data) if (data.get("arcade") is Dictionary) else data

	highest_unlocked_level = maxi(1, int(arcade.get("highest_unlocked_level", data.get("highest_unlocked_level", 1))))
	completed_levels.clear()
	var raw_comp: Variant = arcade.get("completed_levels", data.get("completed_levels", []))
	if raw_comp is Array:
		for item: Variant in raw_comp:
			var lvl_num: int = int(item)
			if lvl_num >= 1 and not completed_levels.has(lvl_num):
				completed_levels.append(lvl_num)
	completed_levels.sort()

	unlocked_destinations = _read_str_array(arcade.get("unlocked_destinations", ["dest_01_cherry_beach"]))
	if not unlocked_destinations.has("dest_01_cherry_beach"):
		unlocked_destinations.insert(0, "dest_01_cherry_beach")
	# Backward-compatible destination rename harmonization (M3 -> M4 Dest 2)
	if unlocked_destinations.has("dest_02_enchanted_garden"):
		unlocked_destinations.erase("dest_02_enchanted_garden")
		if not unlocked_destinations.has("dest_02_firefly_forest"):
			unlocked_destinations.append("dest_02_firefly_forest")
	completed_destinations = _read_str_array(arcade.get("completed_destinations", []))
	if completed_destinations.has("dest_02_enchanted_garden"):
		completed_destinations.erase("dest_02_enchanted_garden")
		if not completed_destinations.has("dest_02_firefly_forest"):
			completed_destinations.append("dest_02_firefly_forest")
	# Auto-unlock newly available destinations for returning players who already cleared previous chapter finales!
	for gate: Array in [
		[10, 11, "dest_02_firefly_forest"],
		[20, 21, "dest_03_sakura_garden"],
		[30, 31, "dest_04_candy_village"],
		[40, 41, "dest_05_snowy_alps"],
		[50, 51, "dest_06_sunflower_valley"],
		[60, 61, "dest_07_golden_oasis"],
		[70, 71, "dest_08_lantern_city"],
		[80, 81, "dest_09_cloud_islands"],
		[90, 91, "dest_10_home_sweet_home"],
	]:
		if completed_levels.has(int(gate[0])):
			if highest_unlocked_level < int(gate[1]):
				highest_unlocked_level = int(gate[1])
			var next_d: String = str(gate[2])
			if not unlocked_destinations.has(next_d):
				unlocked_destinations.append(next_d)
	unlocked_postcards = _read_str_array(arcade.get("unlocked_postcards", []))
	earned_badges = _read_str_array(arcade.get("earned_badges", []))
	claimed_rewards = _read_str_array(arcade.get("claimed_rewards", []))

	var stats: Dictionary = data.get("stats", {}) if (data.get("stats") is Dictionary) else {}
	total_victories = maxi(0, int(stats.get("total_victories", completed_levels.size())))
	total_defeats = maxi(0, int(stats.get("total_defeats", 0)))

	var settings: Dictionary = data.get("settings", data) if (data.get("settings") is Dictionary) else data
	music_volume = clampf(float(settings.get("music_volume", 0.70)), 0.0, 1.0)
	sfx_volume = clampf(float(settings.get("sfx_volume", 0.85)), 0.0, 1.0)
	vibration_enabled = bool(settings.get("vibration_enabled", true))
	sand_density_profile = GameFeelConfig.normalize_density_profile(str(settings.get("sand_density_profile", GameFeelConfig.DEFAULT_DENSITY_PROFILE)))
	var raw_style: String = str(settings.get("visual_style", "3d_miniature"))
	visual_style = raw_style if (raw_style == "3d_miniature" or raw_style == "pixel_art_prototype") else "3d_miniature"

	if data.get("garage_challenge") is Dictionary:
		garage_challenge_data = (data["garage_challenge"] as Dictionary).duplicate(true)


func _read_str_array(raw: Variant) -> Array[String]:
	var out: Array[String] = []
	if raw is Array:
		for item: Variant in raw:
			var s: String = str(item)
			if s != "" and not out.has(s):
				out.append(s)
	return out


func save_data() -> bool:
	var payload: Dictionary = {
		"version": FORMAT_VERSION,
		"highest_unlocked_level": highest_unlocked_level,
		"completed_levels": completed_levels,
		"music_volume": music_volume,
		"sfx_volume": sfx_volume,
		"vibration_enabled": vibration_enabled,
		"arcade": {
			"highest_unlocked_level": highest_unlocked_level,
			"completed_levels": completed_levels,
			"unlocked_destinations": unlocked_destinations,
			"completed_destinations": completed_destinations,
			"unlocked_postcards": unlocked_postcards,
			"earned_badges": earned_badges,
			"claimed_rewards": claimed_rewards,
		},
		"stats": {
			"total_victories": total_victories,
			"total_defeats": total_defeats,
		},
		"settings": {
			"music_volume": music_volume,
			"sfx_volume": sfx_volume,
			"vibration_enabled": vibration_enabled,
			"sand_density_profile": sand_density_profile,
			"visual_style": visual_style,
		},
		"garage_challenge": garage_challenge_data,
	}

	var json_text: String = JSON.stringify(payload, "\t")
	# Safe backup of existing valid save before overwriting
	if FileAccess.file_exists(save_path):
		var prev_f: FileAccess = FileAccess.open(save_path, FileAccess.READ)
		if prev_f != null:
			var prev_txt: String = prev_f.get_as_text()
			prev_f.close()
			if JSON.parse_string(prev_txt) is Dictionary:
				var bak_f: FileAccess = FileAccess.open(_backup_path(), FileAccess.WRITE)
				if bak_f != null:
					bak_f.store_string(prev_txt)
					bak_f.close()

	var f: FileAccess = FileAccess.open(save_path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(json_text)
	f.close()
	return true


func claim_level_victory(level_number: int, total_levels: int = LevelCatalog.LEVEL_COUNT) -> Dictionary:
	## Idempotently records a level victory, unlocks next level, grants unique first-clear reward,
	## Camila travel postcard (Levels 5 & 10), and chapter badge (Level 10). Never duplicates rewards on replay!
	total_victories += 1
	var is_first_clear: bool = not completed_levels.has(level_number)
	if level_number >= 1 and is_first_clear:
		completed_levels.append(level_number)
		completed_levels.sort()

	var next_lvl: int = mini(total_levels, level_number + 1)
	if next_lvl > highest_unlocked_level:
		highest_unlocked_level = next_lvl
	var next_dest: Dictionary = DestinationCatalog.get_destination_for_level(next_lvl)
	var next_dest_id: String = str(next_dest.get("id", ""))
	if next_dest_id != "" and bool(next_dest.get("available", false)) and not unlocked_destinations.has(next_dest_id):
		unlocked_destinations.append(next_dest_id)

	var grants: Dictionary = _grant_level_milestones_idempotent(level_number)
	grants["first_clear"] = is_first_clear
	save_data()
	return grants


func _grant_level_milestones_idempotent(level_number: int) -> Dictionary:
	var new_postcards: Array[String] = []
	var new_badges: Array[String] = []
	var new_rewards: Array[String] = []

	var first_reward_id: String = "reward_first_clear_lvl_%02d" % level_number
	if not claimed_rewards.has(first_reward_id):
		claimed_rewards.append(first_reward_id)
		new_rewards.append(first_reward_id)

	# Unlock Camila postcard if this level grants one
	var pc: Dictionary = DestinationCatalog.get_postcard_for_level(level_number)
	if not pc.is_empty():
		var pc_id: String = str(pc["id"])
		if not unlocked_postcards.has(pc_id):
			unlocked_postcards.append(pc_id)
			new_postcards.append(pc_id)
		var pc_rew: String = "reward_postcard_%s" % pc_id
		if not claimed_rewards.has(pc_rew):
			claimed_rewards.append(pc_rew)
			new_rewards.append(pc_rew)

	# Check chapter completion for Destination 1 (all levels in range completed)
	var dest: Dictionary = DestinationCatalog.get_destination_for_level(level_number)
	var dest_id: String = str(dest["id"])
	if not unlocked_destinations.has(dest_id):
		unlocked_destinations.append(dest_id)
	var all_dest_done: bool = true
	for l_req: int in range(int(dest["level_start"]), int(dest["level_end"]) + 1):
		if not completed_levels.has(l_req):
			all_dest_done = false
			break
	if all_dest_done:
		if not completed_destinations.has(dest_id):
			completed_destinations.append(dest_id)
		var badge_id: String = str(dest["chapter_badge_id"])
		if badge_id != "" and not earned_badges.has(badge_id):
			earned_badges.append(badge_id)
			new_badges.append(badge_id)
		var chap_rew: String = "reward_chapter_%s" % dest_id
		if not claimed_rewards.has(chap_rew):
			claimed_rewards.append(chap_rew)
			new_rewards.append(chap_rew)
		# Unlock next playable destination chapter immediately upon completing current chapter finale!
		var next_lvl: int = int(dest["level_end"]) + 1
		if next_lvl <= LevelCatalog.LEVEL_COUNT:
			var next_dest: Dictionary = DestinationCatalog.get_destination_for_level(next_lvl)
			var next_did: String = str(next_dest.get("id", ""))
			if next_did != "" and bool(next_dest.get("available", false)) and not unlocked_destinations.has(next_did):
				unlocked_destinations.append(next_did)

	return {
		"new_postcards": new_postcards,
		"new_badges": new_badges,
		"new_rewards": new_rewards,
	}


func mark_level_completed(level_number: int, total_levels: int = LevelCatalog.LEVEL_COUNT) -> void:
	## Backward-compatible wrapper used by M2 tests & UI.
	claim_level_victory(level_number, total_levels)


func record_defeat() -> void:
	total_defeats += 1
	save_data()


func is_level_unlocked(level_number: int) -> bool:
	return level_number <= highest_unlocked_level


func is_level_completed(level_number: int) -> bool:
	return completed_levels.has(level_number)


func is_postcard_unlocked(postcard_id: String) -> bool:
	return unlocked_postcards.has(postcard_id)


func has_badge(badge_id: String) -> bool:
	return earned_badges.has(badge_id)


func reset_progress() -> void:
	highest_unlocked_level = 1
	completed_levels.clear()
	unlocked_destinations = ["dest_01_cherry_beach"]
	completed_destinations.clear()
	unlocked_postcards.clear()
	earned_badges.clear()
	claimed_rewards.clear()
	total_victories = 0
	total_defeats = 0
	save_data()
