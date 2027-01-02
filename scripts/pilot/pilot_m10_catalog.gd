class_name PilotM10Catalog
extends RefCounted

## Cozy Sand — Isolated M10.5 Experimental Pilot Catalog (12 Levels: 4 Families x A/B/C).
## - Completely isolated from the 100 official Arena levels and 100 Garage levels.
## - Never modifies official campaign SaveManager, XP, achievements, postcards, or cosmetics.
## - Supports both Direct Family x Variant browsing AND Balanced Blind Session Order
##   (alternating A/B/C across families, never repeating the same artwork back-to-back,
##   and hiding hypothesis labels during Camila's blind test!).

const PILOT_DIR: String = "res://resources/pilot_m10"
const PILOT_SAVE_PATH: String = "user://cozy_sand_m10_pilot.json"

const FAMILIES: Array[Dictionary] = [
	{
		"id": "rain_garden",
		"index": 1,
		"name": "Jardín de lluvia",
		"artwork_key": PilotM10Artworks.ART_RAIN_GARDEN,
		"destination_id": "dest_02_firefly_forest",
		"theme_level_number": 12,
		"prompt": "Gastar una plaza en un color enterrado para liberar dos salidas útiles.",
	},
	{
		"id": "candy_lighthouse",
		"index": 2,
		"name": "Faro de caramelo",
		"artwork_key": PilotM10Artworks.ART_CANDY_LIGHTHOUSE,
		"destination_id": "dest_04_candy_village",
		"theme_level_number": 32,
		"prompt": "Elegir auto o bus del mismo color según la arena que puede llenar uno ahora.",
	},
	{
		"id": "tide_library",
		"index": 3,
		"name": "Biblioteca de mareas",
		"artwork_key": PilotM10Artworks.ART_TIDE_LIBRARY,
		"destination_id": "dest_09_cloud_islands",
		"theme_level_number": 82,
		"prompt": "Preparar una cascada de tres colores y recuperar varias plazas al caer la base.",
	},
	{
		"id": "star_orchard",
		"index": 4,
		"name": "Huerto de estrellas",
		"artwork_key": PilotM10Artworks.ART_STAR_ORCHARD,
		"destination_id": "dest_03_sakura_garden",
		"theme_level_number": 22,
		"prompt": "Reservar la quinta plaza o usarla para una salida diagonal con dos rutas ganadoras.",
	},
]

const VARIANTS: Array[String] = ["a", "b", "c"]

# Balanced Latin-style blind evaluation sequence:
# Alternates variants A/B/C cleanly and NEVER repeats the same family/artwork back-to-back!
const BLIND_ORDER_IDS: Array[String] = [
	"pilot_01_rain_garden_a",
	"pilot_02_candy_lighthouse_b",
	"pilot_03_tide_library_c",
	"pilot_04_star_orchard_a",
	"pilot_01_rain_garden_b",
	"pilot_02_candy_lighthouse_c",
	"pilot_03_tide_library_a",
	"pilot_04_star_orchard_b",
	"pilot_01_rain_garden_c",
	"pilot_02_candy_lighthouse_a",
	"pilot_03_tide_library_b",
	"pilot_04_star_orchard_c",
]


static func get_all_level_entries() -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	for fam: Dictionary in FAMILIES:
		var f_idx: int = int(fam["index"])
		var f_id: String = str(fam["id"])
		var f_name: String = str(fam["name"])
		for v_code: String in VARIANTS:
			var lvl_id: String = "pilot_%02d_%s_%s" % [f_idx, f_id, v_code]
			var v_upper: String = v_code.to_upper()
			entries.append({
				"level_id": lvl_id,
				"pilot_code": "%s%d" % [v_upper, f_idx],
				"family_id": f_id,
				"family_name": f_name,
				"family_index": f_idx,
				"variant": v_upper,
				"path": "%s/%s.json" % [PILOT_DIR, lvl_id],
				"prompt": str(fam["prompt"]),
				"theme_level_number": int(fam["theme_level_number"]),
			})
	return entries


static func get_blind_session_entries() -> Array[Dictionary]:
	var by_id: Dictionary = {}
	for e: Dictionary in get_all_level_entries():
		by_id[str(e["level_id"])] = e
	var out: Array[Dictionary] = []
	for idx: int in range(BLIND_ORDER_IDS.size()):
		var lid: String = BLIND_ORDER_IDS[idx]
		if by_id.has(lid):
			var copy_e: Dictionary = (by_id[lid] as Dictionary).duplicate(true)
			copy_e["blind_index"] = idx + 1
			copy_e["blind_label"] = "Prueba %d" % (idx + 1)
			out.append(copy_e)
	return out


static func load_pilot_level(level_id: String, blind_mode: bool = false, blind_label: String = "") -> Dictionary:
	var path: String = "%s/%s.json" % [PILOT_DIR, level_id]
	if not FileAccess.file_exists(path):
		return {}
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if not (parsed is Dictionary):
		return {}
	var lvl: Dictionary = LevelSchema.json_dict_to_level_dict(parsed as Dictionary)
	var meta: Dictionary = _find_entry(level_id)
	lvl["pilot_code"] = str(meta.get("pilot_code", "M10"))
	lvl["theme_level_number"] = int(meta.get("theme_level_number", 1))
	if blind_mode and blind_label != "":
		lvl["pilot_blind_label"] = blind_label
	else:
		lvl["pilot_blind_label"] = "Piloto %s" % str(meta.get("pilot_code", "M10"))
	return lvl


static func _find_entry(level_id: String) -> Dictionary:
	for e: Dictionary in get_all_level_entries():
		if str(e["level_id"]) == level_id:
			return e
	return {}


static func load_pilot_progress() -> Dictionary:
	var def_data: Dictionary = {"completed": {}, "attempts": 0}
	if not FileAccess.file_exists(PILOT_SAVE_PATH):
		return def_data
	var f: FileAccess = FileAccess.open(PILOT_SAVE_PATH, FileAccess.READ)
	if f == null:
		return def_data
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if parsed is Dictionary:
		return parsed as Dictionary
	return def_data


static func save_pilot_progress(data: Dictionary) -> void:
	var f: FileAccess = FileAccess.open(PILOT_SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(data, "\t"))
		f.close()


static func mark_pilot_completed(level_id: String, duration_sec: float = 0.0, peak_bays: int = 0) -> void:
	var data: Dictionary = load_pilot_progress()
	if not (data.get("completed", null) is Dictionary):
		data["completed"] = {}
	var comp: Dictionary = data["completed"]
	comp[level_id] = {
		"completed": true,
		"best_sec": snappedf(duration_sec, 0.01),
		"peak_bays": peak_bays,
	}
	data["completed"] = comp
	data["attempts"] = int(data.get("attempts", 0)) + 1
	save_pilot_progress(data)


static func reset_pilot_progress() -> void:
	if FileAccess.file_exists(PILOT_SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PILOT_SAVE_PATH))
	if FileAccess.file_exists(SessionMetricsTracker.DEFAULT_LOG_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SessionMetricsTracker.DEFAULT_LOG_PATH))
