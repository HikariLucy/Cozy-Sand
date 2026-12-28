class_name SaveManager
extends RefCounted

## 100% offline local JSON persistence for Cozy Sand progression and settings (M2).

const DEFAULT_SAVE_PATH: String = "user://cozy_sand_save.json"

var save_path: String = DEFAULT_SAVE_PATH
var highest_unlocked_level: int = 1
var completed_levels: Array[int] = []
var music_volume: float = 0.70
var sfx_volume: float = 0.85
var vibration_enabled: bool = true


func _init(p_path: String = DEFAULT_SAVE_PATH) -> void:
	save_path = p_path


func load_data() -> bool:
	if not FileAccess.file_exists(save_path):
		return false
	var f: FileAccess = FileAccess.open(save_path, FileAccess.READ)
	if f == null:
		return false
	var raw: String = f.get_as_text()
	f.close()

	var parsed: Variant = JSON.parse_string(raw)
	if not (parsed is Dictionary):
		return false
	var data: Dictionary = parsed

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
	return true


func save_data() -> bool:
	var payload: Dictionary = {
		"version": 1,
		"highest_unlocked_level": highest_unlocked_level,
		"completed_levels": completed_levels,
		"music_volume": music_volume,
		"sfx_volume": sfx_volume,
		"vibration_enabled": vibration_enabled,
	}
	var f: FileAccess = FileAccess.open(save_path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(payload, "\t"))
	f.close()
	return true


func mark_level_completed(level_number: int, total_levels: int = 5) -> void:
	if level_number >= 1 and not completed_levels.has(level_number):
		completed_levels.append(level_number)
		completed_levels.sort()
	var next_lvl: int = mini(total_levels, level_number + 1)
	if next_lvl > highest_unlocked_level:
		highest_unlocked_level = next_lvl
	save_data()


func is_level_unlocked(level_number: int) -> bool:
	return level_number <= highest_unlocked_level


func is_level_completed(level_number: int) -> bool:
	return completed_levels.has(level_number)


func reset_progress() -> void:
	highest_unlocked_level = 1
	completed_levels.clear()
	save_data()
