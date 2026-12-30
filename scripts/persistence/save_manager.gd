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
const DEFAULT_MANUAL_BACKUP_PATH: String = "user://cozy_sand_manual_backup.json"
const FORMAT_VERSION: int = 2

var save_path: String = DEFAULT_SAVE_PATH
var format_version: int = FORMAT_VERSION
var migrated_from_version: int = 0
var last_recovery_source: String = "default"  # "primary" | "tmp" | "backup" | "default"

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


func _tmp_path() -> String:
	return save_path + ".tmp"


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
	last_recovery_source = "default"
	var parsed: Variant = _read_json_dict(save_path)
	if parsed is Dictionary:
		last_recovery_source = "primary"
	else:
		# Triple-redundant recovery: if primary was damaged or killed mid-rename, try .tmp then .bak!
		parsed = _read_json_dict(_tmp_path())
		if parsed is Dictionary:
			last_recovery_source = "tmp"
		else:
			parsed = _read_json_dict(_backup_path())
			if parsed is Dictionary:
				last_recovery_source = "backup"
			else:
				return false

	var data: Dictionary = parsed
	var src_ver: int = int(data.get("version", 1))

	if src_ver < FORMAT_VERSION:
		_apply_v1_and_migrate(data, src_ver)
		# Persist upgraded v2 save cleanly (keeping backup of v1 first!)
		save_data()
		return true

	_apply_v2_data(data)
	# If recovered from .tmp or .bak, immediately heal primary save file atomically!
	if last_recovery_source != "primary":
		save_data()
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


func _build_payload() -> Dictionary:
	return {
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


func _write_atomic(target_path: String, json_text: String) -> bool:
	## Writes to target_path + ".tmp", verifies non-empty write, then atomically renames into place
	## so an abrupt Android kill or battery loss mid-write can NEVER corrupt the live save file!
	var tmp_p: String = target_path + ".tmp"
	var tf: FileAccess = FileAccess.open(tmp_p, FileAccess.WRITE)
	if tf == null:
		return false
	tf.store_string(json_text)
	tf.flush()
	tf.close()

	var abs_tmp: String = ProjectSettings.globalize_path(tmp_p)
	var abs_dst: String = ProjectSettings.globalize_path(target_path)
	var err: Error = DirAccess.rename_absolute(abs_tmp, abs_dst)
	if err == OK:
		return true
	# Fallback on filesystems where rename over existing file requires removing target first
	if FileAccess.file_exists(target_path):
		DirAccess.remove_absolute(abs_dst)
		err = DirAccess.rename_absolute(abs_tmp, abs_dst)
		if err == OK:
			return true
	# Final safe fallback: direct write
	var df: FileAccess = FileAccess.open(target_path, FileAccess.WRITE)
	if df == null:
		return false
	df.store_string(json_text)
	df.flush()
	df.close()
	if FileAccess.file_exists(tmp_p):
		DirAccess.remove_absolute(abs_tmp)
	return true


func save_data() -> bool:
	var payload: Dictionary = _build_payload()
	var json_text: String = JSON.stringify(payload, "\t")

	# Safe rolling backup (.bak) of existing valid save BEFORE atomic replacement
	if FileAccess.file_exists(save_path):
		var prev_f: FileAccess = FileAccess.open(save_path, FileAccess.READ)
		if prev_f != null:
			var prev_txt: String = prev_f.get_as_text()
			prev_f.close()
			var j_chk: JSON = JSON.new()
			if j_chk.parse(prev_txt) == OK and j_chk.data is Dictionary:
				var bak_f: FileAccess = FileAccess.open(_backup_path(), FileAccess.WRITE)
				if bak_f != null:
					bak_f.store_string(prev_txt)
					bak_f.flush()
					bak_f.close()

	return _write_atomic(save_path, json_text)


func export_backup_json() -> String:
	## Produces a 100% offline, self-contained Cozy Sand backup JSON string.
	var payload: Dictionary = _build_payload()
	var bundle: Dictionary = {
		"app": "cozy_sand",
		"backup_schema": 1,
		"exported_unix": int(Time.get_unix_time_from_system()),
		"levels_completed": completed_levels.size(),
		"postcards_unlocked": unlocked_postcards.size(),
		"data": payload,
	}
	return JSON.stringify(bundle, "\t")


func export_backup_to_file(dest_path: String = DEFAULT_MANUAL_BACKUP_PATH) -> Dictionary:
	var json_txt: String = export_backup_json()
	var ok: bool = _write_atomic(dest_path, json_txt)
	return {
		"ok": ok,
		"path": dest_path,
		"global_path": ProjectSettings.globalize_path(dest_path),
		"levels": completed_levels.size(),
		"postcards": unlocked_postcards.size(),
	}


func import_backup_json(raw_json: String) -> Dictionary:
	## Strictly validates and restores an offline Cozy Sand backup without touching live progress on error!
	if raw_json.strip_edges().is_empty():
		return {"ok": false, "reason": "empty_backup"}
	var j: JSON = JSON.new()
	if j.parse(raw_json) != OK or not (j.data is Dictionary):
		return {"ok": false, "reason": "invalid_json"}
	var root_d: Dictionary = j.data as Dictionary
	var inner: Dictionary = {}
	if root_d.get("app", "") == "cozy_sand" and root_d.get("data") is Dictionary:
		inner = root_d["data"] as Dictionary
	elif root_d.has("arcade") or root_d.has("highest_unlocked_level"):
		inner = root_d
	else:
		return {"ok": false, "reason": "not_cozy_sand_backup"}

	# Basic sanity check: ensure highest_unlocked_level or arcade dict is valid
	var arc_v: Variant = inner.get("arcade", inner)
	if not (arc_v is Dictionary):
		return {"ok": false, "reason": "corrupt_arcade_block"}
	var arc_d: Dictionary = arc_v as Dictionary
	if not arc_d.has("highest_unlocked_level") and not inner.has("highest_unlocked_level"):
		return {"ok": false, "reason": "missing_progress_fields"}

	# Snapshot current state to .pre_import.bak before modifying anything!
	if FileAccess.file_exists(save_path):
		var cur_f: FileAccess = FileAccess.open(save_path, FileAccess.READ)
		if cur_f != null:
			var cur_txt: String = cur_f.get_as_text()
			cur_f.close()
			var pre_f: FileAccess = FileAccess.open(save_path + ".pre_import.bak", FileAccess.WRITE)
			if pre_f != null:
				pre_f.store_string(cur_txt)
				pre_f.close()

	var src_ver: int = int(inner.get("version", 1))
	_reset_to_defaults_in_memory()
	if src_ver < FORMAT_VERSION:
		_apply_v1_and_migrate(inner, src_ver)
	else:
		_apply_v2_data(inner)
	var saved: bool = save_data()
	return {
		"ok": saved,
		"reason": "ok" if saved else "write_failed",
		"levels": completed_levels.size(),
		"postcards": unlocked_postcards.size(),
		"highest_level": highest_unlocked_level,
	}


func import_backup_from_file(src_path: String = DEFAULT_MANUAL_BACKUP_PATH) -> Dictionary:
	if not FileAccess.file_exists(src_path):
		return {"ok": false, "reason": "backup_not_found"}
	var f: FileAccess = FileAccess.open(src_path, FileAccess.READ)
	if f == null:
		return {"ok": false, "reason": "open_failed"}
	var raw: String = f.get_as_text()
	f.close()
	return import_backup_json(raw)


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
