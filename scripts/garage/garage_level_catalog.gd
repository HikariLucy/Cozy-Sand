class_name GarageLevelCatalog
extends RefCounted

## Cozy Sand — Static Versioned 100-Level Garage Challenge Catalog (M9 Phase E).
## Loads pre-generated, exact-BFS-verified levels from `res://resources/garage_levels/garage_levels.json`.
## Zero runtime generation on Android! Instant O(1) lookup by level number (1..100) or ID ("G001".."G100").

const LEVEL_COUNT: int = 100
const CHAPTER_COUNT: int = 10
const LEVELS_PER_CHAPTER: int = 10
const CATALOG_PATH: String = "res://resources/garage_levels/garage_levels.json"

static var _levels_cache: Array[GarageLevelData] = []
static var _by_id_cache: Dictionary = {}
static var _chapters_cache: Array[Dictionary] = []


static func reload_catalog() -> void:
	_levels_cache.clear()
	_by_id_cache.clear()
	_chapters_cache.clear()
	_ensure_loaded()


static func _ensure_loaded() -> void:
	if not _levels_cache.is_empty():
		return
	if FileAccess.file_exists(CATALOG_PATH):
		var f: FileAccess = FileAccess.open(CATALOG_PATH, FileAccess.READ)
		if f != null:
			var txt: String = f.get_as_text()
			f.close()
			var parsed: Variant = JSON.parse_string(txt)
			if parsed is Dictionary:
				var arr: Array = (parsed as Dictionary).get("levels", []) as Array
				for raw: Variant in arr:
					if raw is Dictionary:
						var lvl: GarageLevelData = GarageLevelData.from_dict(raw as Dictionary)
						_levels_cache.append(lvl)
						_by_id_cache[lvl.id] = lvl
	_build_chapters_meta()


static func _build_chapters_meta() -> void:
	_chapters_cache.clear()
	var dests: Array[Dictionary] = DestinationCatalog.get_destinations()
	for ch: int in range(1, CHAPTER_COUNT + 1):
		var d_idx: int = clampi(ch - 1, 0, dests.size() - 1)
		var d: Dictionary = dests[d_idx] if not dests.is_empty() else {}
		var dest_id: String = str(d.get("id", GarageGenerator.CHAPTER_DESTINATIONS[ch - 1]))
		var dest_name: String = str(d.get("name", "Destino %d" % ch))
		var g_title: String = GarageGenerator.CHAPTER_GARAGE_TITLES[ch - 1]
		var reward_car_id: String = "gcar_ch%02d" % ch
		_chapters_cache.append({
			"chapter": ch,
			"destination_id": dest_id,
			"destination_name": dest_name,
			"garage_title": g_title,
			"level_start": (ch - 1) * LEVELS_PER_CHAPTER + 1,
			"level_end": ch * LEVELS_PER_CHAPTER,
			"reward_vehicle_id": reward_car_id,
		})


static func get_all_levels() -> Array[GarageLevelData]:
	_ensure_loaded()
	return _levels_cache


static func get_level_count() -> int:
	_ensure_loaded()
	return _levels_cache.size()


static func get_level(level_number: int) -> GarageLevelData:
	_ensure_loaded()
	if level_number < 1 or level_number > _levels_cache.size():
		return null
	return _levels_cache[level_number - 1].duplicate_level()


static func get_level_by_id(level_id: String) -> GarageLevelData:
	_ensure_loaded()
	if not _by_id_cache.has(level_id):
		return null
	return (_by_id_cache[level_id] as GarageLevelData).duplicate_level()


static func get_chapters() -> Array[Dictionary]:
	_ensure_loaded()
	return _chapters_cache


static func get_chapter(chapter_num: int) -> Dictionary:
	_ensure_loaded()
	var idx: int = clampi(chapter_num - 1, 0, _chapters_cache.size() - 1)
	if idx < 0 or idx >= _chapters_cache.size():
		return {}
	return _chapters_cache[idx]


static func get_chapter_for_level(level_number: int) -> Dictionary:
	var ch: int = clampi(((level_number - 1) / LEVELS_PER_CHAPTER) + 1, 1, CHAPTER_COUNT)
	return get_chapter(ch)


static func get_levels_in_chapter(chapter_num: int) -> Array[GarageLevelData]:
	_ensure_loaded()
	var out: Array[GarageLevelData] = []
	var ch_info: Dictionary = get_chapter(chapter_num)
	if ch_info.is_empty():
		return out
	for num: int in range(int(ch_info["level_start"]), int(ch_info["level_end"]) + 1):
		var lv: GarageLevelData = get_level(num)
		if lv != null:
			out.append(lv)
	return out
