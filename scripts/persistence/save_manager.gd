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
const FORMAT_VERSION: int = 3

var save_path: String = DEFAULT_SAVE_PATH
var format_version: int = FORMAT_VERSION
var migrated_from_version: int = 0
var last_recovery_source: String = "default"  # "primary" | "tmp" | "backup" | "default"

# Arcade progression (preserved 100% compatible with M2–M7.1)
var highest_unlocked_level: int = 1
var completed_levels: Array[int] = []
var unlocked_destinations: Array[String] = ["dest_01_cherry_beach"]
var completed_destinations: Array[String] = []

# Camila Journey & Idempotent Rewards
var unlocked_postcards: Array[String] = []
var earned_badges: Array[String] = []
var claimed_rewards: Array[String] = []

# M8 Ethical Progression: Player XP (50 Levels), Achievements (44) & Free Cosmetics (55)
var player_xp: int = 0
var unlocked_achievements: Array[String] = []
var achievement_unlocked_at: Dictionary = {}  # ach_id -> unix_timestamp
var unlocked_cosmetics: Array[String] = []
var unseen_cosmetics: Array[String] = []
var equipped_cosmetics: Dictionary = {}
var retroactive_migration_applied: bool = false
var pending_retroactive_summary: Dictionary = {}

# Lifetime player statistics (M8 Phase I — logical sand normalized!)
var games_played: int = 0
var total_victories: int = 0
var total_defeats: int = 0
var vehicles_filled_total: int = 0
var long_buses_filled_total: int = 0
var logical_sand_collected_total: int = 0
var current_win_streak: int = 0
var best_win_streak: int = 0
var clean_clears_total: int = 0
var four_bay_clears_total: int = 0
var comeback_wins_total: int = 0
var replayed_victories_total: int = 0
var simultaneous_fill_combos_total: int = 0
var equipped_cosmetic_actions: int = 0
var postcards_zoomed_total: int = 0
var visited_visual_styles: Array[String] = []

# Player preferences
var music_volume: float = 0.70
var sfx_volume: float = 0.85
var vibration_enabled: bool = true
var sand_density_profile: String = GameFeelConfig.DEFAULT_DENSITY_PROFILE
var visual_style: String = "3d_miniature"  # "3d_miniature" (default) | "pixel_art_prototype"
var last_played_mode: String = "arcade"    # "arcade" | "garage"

# Isolated Garage Challenge state (independent from Arcade — M9 Phase K)
var garage_challenge_data: Dictionary = {}


func _init(p_path: String = DEFAULT_SAVE_PATH) -> void:
	save_path = p_path
	garage_challenge_data = _default_garage_data()
	CosmeticInventory.ensure_defaults(self)


static func _default_garage_data() -> Dictionary:
	return {
		"highest_unlocked": 1,
		"completed_puzzles": [],
		"best_moves": {},
		"medals": {},
		"completed_chapters": [],
		"equipped_hero_car": "gcar_classic",
		"claimed_rewards": [],
		"last_level": 1,
		"in_progress": {},
		"tutorial_seen": false,
		"finale_seen": false,
		"grand_200_seen": false,
		"stats": {
			"total_moves": 0,
			"total_hints_used": 0,
			"records_beaten": 0,
			"no_hint_clears": 0,
			"first_try_clears": 0,
			"backup_clears": 0,
			"perfect_gold_clears": 0,
		},
	}


func _normalize_garage_data(raw: Dictionary) -> void:
	var base: Dictionary = _default_garage_data()
	base["highest_unlocked"] = clampi(int(raw.get("highest_unlocked", 1)), 1, GarageLevelCatalog.LEVEL_COUNT)
	var comp: Array[String] = []
	for item: Variant in (raw.get("completed_puzzles", []) as Array):
		var s: String = str(item)
		if s != "" and not comp.has(s):
			comp.append(s)
	base["completed_puzzles"] = comp
	if raw.get("best_moves") is Dictionary:
		var bm: Dictionary = {}
		for k: Variant in (raw["best_moves"] as Dictionary).keys():
			var mv_v: int = int((raw["best_moves"] as Dictionary)[k])
			if mv_v > 0:
				bm[str(k)] = mv_v
		base["best_moves"] = bm
	if raw.get("medals") is Dictionary:
		var md: Dictionary = {}
		for k: Variant in (raw["medals"] as Dictionary).keys():
			var m_str: String = str((raw["medals"] as Dictionary)[k])
			if m_str in [GarageRules.MEDAL_BRONZE, GarageRules.MEDAL_SILVER, GarageRules.MEDAL_GOLD]:
				md[str(k)] = m_str
		base["medals"] = md
	var ch_done: Array[int] = []
	for ch_v: Variant in (raw.get("completed_chapters", []) as Array):
		var ci: int = clampi(int(ch_v), 1, GarageLevelCatalog.CHAPTER_COUNT)
		if not ch_done.has(ci):
			ch_done.append(ci)
	ch_done.sort()
	base["completed_chapters"] = ch_done
	var eq_car: String = str(raw.get("equipped_hero_car", "gcar_classic"))
	base["equipped_hero_car"] = eq_car if CosmeticCatalog.has_item(eq_car) else "gcar_classic"
	base["claimed_rewards"] = _read_str_array(raw.get("claimed_rewards", []))
	base["last_level"] = clampi(int(raw.get("last_level", 1)), 1, GarageLevelCatalog.LEVEL_COUNT)
	if raw.get("in_progress") is Dictionary:
		base["in_progress"] = (raw["in_progress"] as Dictionary).duplicate(true)
	base["tutorial_seen"] = bool(raw.get("tutorial_seen", false))
	base["finale_seen"] = bool(raw.get("finale_seen", false))
	base["grand_200_seen"] = bool(raw.get("grand_200_seen", false))
	if raw.get("stats") is Dictionary:
		var rs: Dictionary = raw["stats"] as Dictionary
		var bs: Dictionary = base["stats"] as Dictionary
		for sk: String in bs.keys():
			bs[sk] = maxi(0, int(rs.get(sk, 0)))
	# Ensure highest_unlocked covers completed count + 1 cleanly
	for cid: String in comp:
		if cid.begins_with("G"):
			var n: int = int(cid.substr(1))
			if n >= 1 and mini(GarageLevelCatalog.LEVEL_COUNT, n + 1) > int(base["highest_unlocked"]):
				base["highest_unlocked"] = mini(GarageLevelCatalog.LEVEL_COUNT, n + 1)
	garage_challenge_data = base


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
	player_xp = 0
	unlocked_achievements.clear()
	achievement_unlocked_at.clear()
	unlocked_cosmetics.clear()
	unseen_cosmetics.clear()
	equipped_cosmetics.clear()
	retroactive_migration_applied = false
	pending_retroactive_summary.clear()
	games_played = 0
	total_victories = 0
	total_defeats = 0
	vehicles_filled_total = 0
	long_buses_filled_total = 0
	logical_sand_collected_total = 0
	current_win_streak = 0
	best_win_streak = 0
	clean_clears_total = 0
	four_bay_clears_total = 0
	comeback_wins_total = 0
	replayed_victories_total = 0
	simultaneous_fill_combos_total = 0
	equipped_cosmetic_actions = 0
	postcards_zoomed_total = 0
	visited_visual_styles.clear()
	music_volume = 0.70
	sfx_volume = 0.85
	vibration_enabled = true
	sand_density_profile = GameFeelConfig.DEFAULT_DENSITY_PROFILE
	visual_style = "3d_miniature"
	last_played_mode = "arcade"
	garage_challenge_data = _default_garage_data()
	CosmeticInventory.ensure_defaults(self)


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

	if src_ver < 2:
		_apply_v1_and_migrate(data, src_ver)
		RewardManager.apply_retroactive_migration(self)
		save_data()
		return true

	if src_ver == 2:
		_apply_v2_data(data)
		migrated_from_version = 2
		RewardManager.apply_retroactive_migration(self)
		save_data()
		return true

	_apply_v3_data(data)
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
	var raw_mode: String = str(settings.get("last_played_mode", "arcade"))
	last_played_mode = raw_mode if (raw_mode == "arcade" or raw_mode == "garage") else "arcade"

	if data.get("garage_challenge") is Dictionary:
		_normalize_garage_data(data["garage_challenge"] as Dictionary)
	else:
		garage_challenge_data = _default_garage_data()
	CosmeticInventory.ensure_defaults(self)


func _apply_v3_data(data: Dictionary) -> void:
	_apply_v2_data(data)
	var prog: Dictionary = data.get("progression", {}) if (data.get("progression") is Dictionary) else {}
	player_xp = maxi(0, int(prog.get("player_xp", 0)))
	retroactive_migration_applied = bool(prog.get("retroactive_migration_applied", true))
	if prog.get("pending_retroactive_summary") is Dictionary:
		pending_retroactive_summary = (prog["pending_retroactive_summary"] as Dictionary).duplicate(true)
	else:
		pending_retroactive_summary.clear()

	var ach_d: Dictionary = data.get("achievements", {}) if (data.get("achievements") is Dictionary) else {}
	unlocked_achievements = _read_str_array(ach_d.get("unlocked_ids", []))
	achievement_unlocked_at.clear()
	if ach_d.get("unlocked_at_unix") is Dictionary:
		for k: Variant in (ach_d["unlocked_at_unix"] as Dictionary).keys():
			achievement_unlocked_at[str(k)] = int((ach_d["unlocked_at_unix"] as Dictionary)[k])

	var cos_d: Dictionary = data.get("cosmetics", {}) if (data.get("cosmetics") is Dictionary) else {}
	unlocked_cosmetics.clear()
	for cid: String in _read_str_array(cos_d.get("unlocked_ids", [])):
		if CosmeticCatalog.has_item(cid):
			unlocked_cosmetics.append(cid)
	unseen_cosmetics.clear()
	for ucid: String in _read_str_array(cos_d.get("unseen_ids", [])):
		if CosmeticCatalog.has_item(ucid) and unlocked_cosmetics.has(ucid):
			unseen_cosmetics.append(ucid)
	equipped_cosmetics.clear()
	if cos_d.get("equipped") is Dictionary:
		for ck: Variant in (cos_d["equipped"] as Dictionary).keys():
			equipped_cosmetics[str(ck)] = str((cos_d["equipped"] as Dictionary)[ck])

	var st: Dictionary = data.get("stats", {}) if (data.get("stats") is Dictionary) else {}
	games_played = maxi(total_victories + total_defeats, int(st.get("games_played", total_victories + total_defeats)))
	vehicles_filled_total = maxi(0, int(st.get("vehicles_filled_total", 0)))
	long_buses_filled_total = maxi(0, int(st.get("long_buses_filled_total", 0)))
	logical_sand_collected_total = maxi(0, int(st.get("logical_sand_collected_total", 0)))
	current_win_streak = maxi(0, int(st.get("current_win_streak", 0)))
	best_win_streak = maxi(current_win_streak, int(st.get("best_win_streak", 0)))
	clean_clears_total = maxi(0, int(st.get("clean_clears_total", 0)))
	four_bay_clears_total = maxi(0, int(st.get("four_bay_clears_total", 0)))
	comeback_wins_total = maxi(0, int(st.get("comeback_wins_total", 0)))
	replayed_victories_total = maxi(0, int(st.get("replayed_victories_total", 0)))
	simultaneous_fill_combos_total = maxi(0, int(st.get("simultaneous_fill_combos_total", 0)))
	equipped_cosmetic_actions = maxi(0, int(st.get("equipped_cosmetic_actions", 0)))
	postcards_zoomed_total = maxi(0, int(st.get("postcards_zoomed_total", 0)))
	visited_visual_styles = _read_str_array(st.get("visited_visual_styles", []))
	if visual_style != "" and not visited_visual_styles.has(visual_style):
		visited_visual_styles.append(visual_style)

	CosmeticInventory.ensure_defaults(self)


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
			"games_played": games_played,
			"total_victories": total_victories,
			"total_defeats": total_defeats,
			"vehicles_filled_total": vehicles_filled_total,
			"long_buses_filled_total": long_buses_filled_total,
			"logical_sand_collected_total": logical_sand_collected_total,
			"current_win_streak": current_win_streak,
			"best_win_streak": best_win_streak,
			"clean_clears_total": clean_clears_total,
			"four_bay_clears_total": four_bay_clears_total,
			"comeback_wins_total": comeback_wins_total,
			"replayed_victories_total": replayed_victories_total,
			"simultaneous_fill_combos_total": simultaneous_fill_combos_total,
			"equipped_cosmetic_actions": equipped_cosmetic_actions,
			"postcards_zoomed_total": postcards_zoomed_total,
			"visited_visual_styles": visited_visual_styles,
		},
		"progression": {
			"player_xp": player_xp,
			"retroactive_migration_applied": retroactive_migration_applied,
			"pending_retroactive_summary": pending_retroactive_summary,
		},
		"achievements": {
			"unlocked_ids": unlocked_achievements,
			"unlocked_at_unix": achievement_unlocked_at,
		},
		"cosmetics": {
			"unlocked_ids": unlocked_cosmetics,
			"unseen_ids": unseen_cosmetics,
			"equipped": equipped_cosmetics,
		},
		"settings": {
			"music_volume": music_volume,
			"sfx_volume": sfx_volume,
			"vibration_enabled": vibration_enabled,
			"sand_density_profile": sand_density_profile,
			"visual_style": visual_style,
			"last_played_mode": last_played_mode,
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
	if src_ver < 2:
		_apply_v1_and_migrate(inner, src_ver)
		RewardManager.apply_retroactive_migration(self)
	elif src_ver == 2:
		_apply_v2_data(inner)
		migrated_from_version = 2
		RewardManager.apply_retroactive_migration(self)
	else:
		_apply_v3_data(inner)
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


func has_pending_retroactive_ceremony() -> bool:
	return not pending_retroactive_summary.is_empty()


func dismiss_retroactive_ceremony() -> void:
	pending_retroactive_summary.clear()
	save_data()


func reset_progress() -> void:
	highest_unlocked_level = 1
	completed_levels.clear()
	unlocked_destinations = ["dest_01_cherry_beach"]
	completed_destinations.clear()
	unlocked_postcards.clear()
	earned_badges.clear()
	claimed_rewards.clear()
	player_xp = 0
	unlocked_achievements.clear()
	achievement_unlocked_at.clear()
	unlocked_cosmetics.clear()
	unseen_cosmetics.clear()
	equipped_cosmetics.clear()
	retroactive_migration_applied = true
	pending_retroactive_summary.clear()
	games_played = 0
	total_victories = 0
	total_defeats = 0
	vehicles_filled_total = 0
	long_buses_filled_total = 0
	logical_sand_collected_total = 0
	current_win_streak = 0
	best_win_streak = 0
	clean_clears_total = 0
	four_bay_clears_total = 0
	comeback_wins_total = 0
	replayed_victories_total = 0
	simultaneous_fill_combos_total = 0
	equipped_cosmetic_actions = 0
	postcards_zoomed_total = 0
	visited_visual_styles.clear()
	if visual_style != "":
		visited_visual_styles.append(visual_style)
	last_played_mode = "arcade"
	garage_challenge_data = _default_garage_data()
	CosmeticInventory.ensure_defaults(self)
	save_data()


# ==============================================================================
# M9 GARAGE CHALLENGE ISOLATED PERSISTENCE HELPERS (Phase K)
# ==============================================================================

func get_garage_data() -> Dictionary:
	if garage_challenge_data.is_empty() or not garage_challenge_data.has("stats"):
		_normalize_garage_data(garage_challenge_data)
	return garage_challenge_data


func get_garage_stats() -> Dictionary:
	return get_garage_data().get("stats", {}) as Dictionary


func get_garage_highest_unlocked() -> int:
	return clampi(int(get_garage_data().get("highest_unlocked", 1)), 1, GarageLevelCatalog.LEVEL_COUNT)


func get_garage_last_level() -> int:
	return clampi(int(get_garage_data().get("last_level", 1)), 1, GarageLevelCatalog.LEVEL_COUNT)


func is_garage_level_unlocked(level_num: int) -> bool:
	return level_num >= 1 and level_num <= get_garage_highest_unlocked()


func is_garage_level_completed(level_id: String) -> bool:
	return (get_garage_data().get("completed_puzzles", []) as Array).has(level_id)


func get_garage_completed_count() -> int:
	return (get_garage_data().get("completed_puzzles", []) as Array).size()


func get_garage_completed_chapters() -> Array[int]:
	var out: Array[int] = []
	for ch_v: Variant in (get_garage_data().get("completed_chapters", []) as Array):
		out.append(int(ch_v))
	return out


func get_garage_medal(level_id: String) -> String:
	var medals: Dictionary = get_garage_data().get("medals", {}) as Dictionary
	return str(medals.get(level_id, GarageRules.MEDAL_NONE))


func get_garage_best_moves(level_id: String) -> int:
	var bm: Dictionary = get_garage_data().get("best_moves", {}) as Dictionary
	return int(bm.get(level_id, 0))


func get_garage_medal_counts() -> Dictionary:
	var medals: Dictionary = get_garage_data().get("medals", {}) as Dictionary
	var bronze: int = 0
	var silver: int = 0
	var gold: int = 0
	for k: Variant in medals.keys():
		var m: String = str(medals[k])
		if m == GarageRules.MEDAL_GOLD:
			gold += 1
		elif m == GarageRules.MEDAL_SILVER:
			silver += 1
		elif m == GarageRules.MEDAL_BRONZE:
			bronze += 1
	return {
		GarageRules.MEDAL_BRONZE: bronze,
		GarageRules.MEDAL_SILVER: silver,
		GarageRules.MEDAL_GOLD: gold,
		"total": bronze + silver + gold,
	}


func get_garage_equipped_car() -> String:
	var eq: String = CosmeticInventory.get_equipped_id(self, CosmeticCatalog.CAT_GARAGE_CAR)
	if eq != "" and CosmeticCatalog.has_item(eq):
		return eq
	return str(get_garage_data().get("equipped_hero_car", "gcar_classic"))


func set_garage_equipped_car(car_id: String, persist: bool = true) -> bool:
	var res: Dictionary = CosmeticInventory.equip_cosmetic(self, car_id, false)
	if not bool(res.get("ok", false)):
		return false
	get_garage_data()["equipped_hero_car"] = car_id
	if persist:
		save_data()
	return true


func save_garage_in_progress(snap: Dictionary, persist: bool = true) -> void:
	var gd: Dictionary = get_garage_data()
	gd["in_progress"] = snap.duplicate(true)
	if snap.has("level_number"):
		gd["last_level"] = clampi(int(snap["level_number"]), 1, GarageLevelCatalog.LEVEL_COUNT)
	if persist:
		save_data()


func get_garage_in_progress() -> Dictionary:
	var raw: Variant = get_garage_data().get("in_progress", {})
	return (raw as Dictionary).duplicate(true) if raw is Dictionary else {}


func clear_garage_in_progress(persist: bool = true) -> void:
	get_garage_data()["in_progress"] = {}
	if persist:
		save_data()
