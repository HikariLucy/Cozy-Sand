class_name LevelSchema
extends RefCounted

## Versioned JSON serialization, RLE custom-grid codec, and PNG-to-sand quantizer for Cozy Sand (M4.1).
## Preserves 100% compatibility with M2/M3 runtime level dicts while adding versioned extensibility.

const SCHEMA_VERSION: int = 2
const DEFAULT_PALETTE_ID: String = "cozy_summer_v2"
const MIN_SIM_SIZE: int = 16
const MAX_SIM_SIZE: int = 192
const VALID_DIR_KEYS: Array[String] = ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
const VALID_COLOR_IDS: Array[int] = [1, 2, 3, 4, 5, 6]
const VALID_PALETTE_IDS: Array[String] = ["cozy_summer_v2", "firefly_forest_v1"]


static func dir_to_key(dir: Vector2) -> String:
	var best_key: String = "N"
	var best_dot: float = -2.0
	var dn: Vector2 = dir.normalized() if dir.length_squared() > 0.0001 else Vector2(0.0, -1.0)
	for key: String in VALID_DIR_KEYS:
		var cand: Vector2 = VehicleSpec.dir_from_key(key)
		var d: float = dn.dot(cand)
		if d > best_dot:
			best_dot = d
			best_key = key
	return best_key


static func level_dict_to_json_dict(level_data: Dictionary) -> Dictionary:
	## Serializes a runtime level Dictionary into a strictly JSON-safe Schema v2 Dictionary.
	var serialized_vehicles: Array[Dictionary] = []
	var raw_v: Variant = level_data.get("vehicles", [])
	if raw_v is Array:
		for entry: Variant in raw_v:
			if not (entry is Dictionary):
				continue
			var d: Dictionary = entry
			var p: Vector2 = _parse_vec2(d.get("pos", Vector2.ZERO))
			var dir_k: String = str(d.get("dir_key", ""))
			if dir_k == "":
				dir_k = dir_to_key(_parse_vec2(d.get("dir", VehicleSpec.DIR_N)))
			var v_obj: Dictionary = {
				"id": str(d.get("id", "")),
				"type": int(d.get("type", 0)),
				"color": int(d.get("color", 1)),
				"pos": [snappedf(p.x, 0.001), snappedf(p.y, 0.001)],
				"dir_key": dir_k,
				"capacity": int(d.get("capacity", 0)),
			}
			if d.has("speed"):
				v_obj["speed"] = float(d["speed"])
			if d.has("name") and str(d["name"]) != "":
				v_obj["name"] = str(d["name"])
			serialized_vehicles.append(v_obj)

	var serialized_obstacles: Array[Dictionary] = []
	var raw_o: Variant = level_data.get("obstacles", [])
	if raw_o is Array:
		for obs: Variant in raw_o:
			if not (obs is Dictionary):
				continue
			var od: Dictionary = obs
			var op: Vector2 = _parse_vec2(od.get("pos", Vector2.ZERO))
			var osz: Vector2 = _parse_vec2(od.get("size", Vector2(1.0, 1.0)))
			serialized_obstacles.append({
				"id": str(od.get("id", "obs")),
				"pos": [snappedf(op.x, 0.001), snappedf(op.y, 0.001)],
				"size": [snappedf(osz.x, 0.001), snappedf(osz.y, 0.001)],
				"kind": str(od.get("kind", "pillar")),
			})

	var solutions: Array = []
	if level_data.get("verified_solutions") is Array and not (level_data["verified_solutions"] as Array).is_empty():
		solutions = (level_data["verified_solutions"] as Array).duplicate(true)
	elif level_data.get("solution_sequence") is Array and not (level_data["solution_sequence"] as Array).is_empty():
		solutions = [(level_data["solution_sequence"] as Array).duplicate(true)]

	var traps: Array = []
	if level_data.get("defeat_traps") is Array and not (level_data["defeat_traps"] as Array).is_empty():
		traps = (level_data["defeat_traps"] as Array).duplicate(true)
	elif level_data.get("defeat_sequence") is Array and not (level_data["defeat_sequence"] as Array).is_empty():
		traps = [(level_data["defeat_sequence"] as Array).duplicate(true)]

	var rewards_dict: Dictionary = {}
	if level_data.get("rewards") is Dictionary:
		rewards_dict = (level_data["rewards"] as Dictionary).duplicate(true)
	else:
		var lvl_idx: int = int(level_data.get("level_index", 0))
		if lvl_idx > 0:
			rewards_dict["first_clear_id"] = "reward_first_clear_lvl_%02d" % lvl_idx
			var pc: Dictionary = DestinationCatalog.get_postcard_for_level(lvl_idx)
			if not pc.is_empty():
				rewards_dict["postcard_id"] = str(pc["id"])

	var dest_id: String = str(level_data.get("destination_id", ""))
	if dest_id == "":
		var idx_for_dest: int = int(level_data.get("level_index", 1))
		dest_id = str(DestinationCatalog.get_destination_for_level(maxi(1, idx_for_dest)).get("id", "dest_01_cherry_beach"))

	var out_json: Dictionary = {
		"schema_version": SCHEMA_VERSION,
		"level_id": str(level_data.get("level_id", "custom_level")),
		"level_index": int(level_data.get("level_index", 0)),
		"display_name": str(level_data.get("display_name", "Nivel")),
		"subtitle": str(level_data.get("subtitle", "")),
		"destination_id": dest_id,
		"artwork": {
			"key": str(level_data.get("artwork_key", SandArtworkGenerator.ARTWORK_CUPCAKE)),
			"rle": str(level_data.get("artwork_rle", "")),
			"palette_id": str(level_data.get("palette_id", DEFAULT_PALETTE_ID)),
			"width": int(level_data.get("sim_width", 96)),
			"height": int(level_data.get("sim_height", 96)),
		},
		"physics": {
			"station_slots": int(level_data.get("station_slots", PuzzleSession.STATION_SLOT_COUNT)),
			"gravity_rate": float(level_data.get("gravity_rate", 1.0)),
			"collector_flow": int(level_data.get("collector_flow", PuzzleSession.DEFAULT_COLLECTOR_FLOW)),
			"rng_seed": int(level_data.get("rng_seed", 2026001)),
		},
		"vehicles": serialized_vehicles,
		"obstacles": serialized_obstacles,
		"difficulty": {
			"tier": str(level_data.get("difficulty_tier", "")),
			"metrics": (level_data.get("difficulty_metrics", {}) as Dictionary).duplicate(true) if level_data.get("difficulty_metrics") is Dictionary else {},
		},
		"rewards": rewards_dict,
		"verified_solutions": solutions,
		"defeat_traps": traps,
	}
	if level_data.has("rules_version") and str(level_data["rules_version"]) != "":
		(out_json["physics"] as Dictionary)["rules_version"] = str(level_data["rules_version"])
	if level_data.has("station_strategy") and str(level_data["station_strategy"]) != "":
		(out_json["physics"] as Dictionary)["station_strategy"] = str(level_data["station_strategy"])
	if level_data.has("dash_profile") and str(level_data["dash_profile"]) != "":
		(out_json["physics"] as Dictionary)["dash_profile"] = str(level_data["dash_profile"])
	if level_data.has("tide_loop_speed"):
		(out_json["physics"] as Dictionary)["tide_loop_speed"] = float(level_data["tide_loop_speed"])
	if level_data.has("pilot_family") and str(level_data["pilot_family"]) != "":
		out_json["pilot_family"] = str(level_data["pilot_family"])
	if level_data.has("pilot_variant") and str(level_data["pilot_variant"]) != "":
		out_json["pilot_variant"] = str(level_data["pilot_variant"])
	if level_data.has("pilot_decision_prompt") and str(level_data["pilot_decision_prompt"]) != "":
		out_json["pilot_decision_prompt"] = str(level_data["pilot_decision_prompt"])
	return out_json


static func json_dict_to_level_dict(json_data: Dictionary) -> Dictionary:
	## Deserializes Schema v1 or v2 JSON Dictionary back into runtime level_data with Vector2 poses.
	var artwork: Dictionary = json_data.get("artwork", {}) if json_data.get("artwork") is Dictionary else {}
	var physics: Dictionary = json_data.get("physics", {}) if json_data.get("physics") is Dictionary else {}
	var diff_blk: Dictionary = json_data.get("difficulty", {}) if json_data.get("difficulty") is Dictionary else {}

	var runtime_vehicles: Array[Dictionary] = []
	var raw_v: Variant = json_data.get("vehicles", [])
	if raw_v is Array:
		for item: Variant in raw_v:
			if not (item is Dictionary):
				continue
			var d: Dictionary = item
			var dir_key: String = str(d.get("dir_key", ""))
			var dir_vec: Vector2 = VehicleSpec.DIR_N
			if dir_key != "":
				dir_vec = VehicleSpec.dir_from_key(dir_key)
			elif d.has("dir"):
				dir_vec = _parse_vec2(d["dir"]).normalized()
				dir_key = dir_to_key(dir_vec)
			else:
				dir_key = "N"
			var rv: Dictionary = {
				"id": str(d.get("id", "")),
				"type": int(d.get("type", 0)),
				"color": int(d.get("color", 1)),
				"pos": _parse_vec2(d.get("pos", Vector2.ZERO)),
				"dir": dir_vec,
				"dir_key": dir_key,
				"capacity": int(d.get("capacity", 0)),
			}
			if d.has("speed"):
				rv["speed"] = float(d["speed"])
			if d.has("name"):
				rv["name"] = str(d["name"])
			runtime_vehicles.append(rv)

	var runtime_obstacles: Array[Dictionary] = []
	var raw_o: Variant = json_data.get("obstacles", [])
	if raw_o is Array:
		for obs: Variant in raw_o:
			if not (obs is Dictionary):
				continue
			var od: Dictionary = obs
			runtime_obstacles.append({
				"id": str(od.get("id", "obs")),
				"pos": _parse_vec2(od.get("pos", Vector2.ZERO)),
				"size": _parse_vec2(od.get("size", Vector2(1.0, 1.0))),
				"kind": str(od.get("kind", "pillar")),
			})

	var solutions: Array = []
	var raw_sols: Variant = json_data.get("verified_solutions", [])
	if raw_sols is Array:
		solutions = (raw_sols as Array).duplicate(true)
	var primary_solution: Array[String] = []
	if not solutions.is_empty() and solutions[0] is Array:
		for step_v: Variant in solutions[0]:
			primary_solution.append(str(step_v))
	elif json_data.get("solution_sequence") is Array:
		for step_v: Variant in json_data["solution_sequence"]:
			primary_solution.append(str(step_v))
		if not primary_solution.is_empty():
			solutions = [primary_solution.duplicate()]

	var traps: Array = []
	var raw_traps: Variant = json_data.get("defeat_traps", [])
	if raw_traps is Array:
		traps = (raw_traps as Array).duplicate(true)
	var primary_defeat: Array[String] = []
	if not traps.is_empty() and traps[0] is Array:
		for step_v: Variant in traps[0]:
			primary_defeat.append(str(step_v))
	elif json_data.get("defeat_sequence") is Array:
		for step_v: Variant in json_data["defeat_sequence"]:
			primary_defeat.append(str(step_v))
		if not primary_defeat.is_empty():
			traps = [primary_defeat.duplicate()]

	var res_dict: Dictionary = {
		"schema_version": int(json_data.get("schema_version", SCHEMA_VERSION)),
		"level_id": str(json_data.get("level_id", "custom_level")),
		"level_index": int(json_data.get("level_index", 0)),
		"display_name": str(json_data.get("display_name", "Nivel")),
		"subtitle": str(json_data.get("subtitle", "")),
		"destination_id": str(json_data.get("destination_id", "dest_01_cherry_beach")),
		"artwork_key": str(artwork.get("key", json_data.get("artwork_key", SandArtworkGenerator.ARTWORK_CUPCAKE))),
		"artwork_rle": str(artwork.get("rle", json_data.get("artwork_rle", ""))),
		"palette_id": str(artwork.get("palette_id", json_data.get("palette_id", DEFAULT_PALETTE_ID))),
		"sim_width": int(artwork.get("width", json_data.get("sim_width", 96))),
		"sim_height": int(artwork.get("height", json_data.get("sim_height", 96))),
		"station_slots": int(physics.get("station_slots", json_data.get("station_slots", PuzzleSession.STATION_SLOT_COUNT))),
		"gravity_rate": float(physics.get("gravity_rate", json_data.get("gravity_rate", 1.0))),
		"collector_flow": int(physics.get("collector_flow", json_data.get("collector_flow", PuzzleSession.DEFAULT_COLLECTOR_FLOW))),
		"rng_seed": int(physics.get("rng_seed", json_data.get("rng_seed", 2026001))),
		"vehicles": runtime_vehicles,
		"obstacles": runtime_obstacles,
		"difficulty_tier": str(diff_blk.get("tier", json_data.get("difficulty_tier", ""))),
		"difficulty_metrics": (diff_blk.get("metrics", {}) as Dictionary).duplicate(true) if diff_blk.get("metrics") is Dictionary else {},
		"rewards": (json_data.get("rewards", {}) as Dictionary).duplicate(true) if json_data.get("rewards") is Dictionary else {},
		"verified_solutions": solutions,
		"defeat_traps": traps,
		"solution_sequence": primary_solution,
		"defeat_sequence": primary_defeat,
	}
	var rv_str: String = str(physics.get("rules_version", json_data.get("rules_version", "")))
	if rv_str != "":
		res_dict["rules_version"] = rv_str
	var strat_str: String = str(physics.get("station_strategy", json_data.get("station_strategy", "")))
	if strat_str != "":
		res_dict["station_strategy"] = strat_str
	var dash_str: String = str(physics.get("dash_profile", json_data.get("dash_profile", "")))
	if dash_str != "":
		res_dict["dash_profile"] = dash_str
	if physics.has("tide_loop_speed") or json_data.has("tide_loop_speed"):
		res_dict["tide_loop_speed"] = float(physics.get("tide_loop_speed", json_data.get("tide_loop_speed", GameFeelConfig.TIDE_LOOP_DEFAULT_SPEED)))
	if json_data.has("pilot_family"):
		res_dict["pilot_family"] = str(json_data["pilot_family"])
	if json_data.has("pilot_variant"):
		res_dict["pilot_variant"] = str(json_data["pilot_variant"])
	if json_data.has("pilot_decision_prompt"):
		res_dict["pilot_decision_prompt"] = str(json_data["pilot_decision_prompt"])
	return res_dict


static func save_level_json(level_data: Dictionary, path: String) -> bool:
	var dir_path: String = path.get_base_dir()
	if dir_path != "":
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir_path))
	var json_dict: Dictionary = level_dict_to_json_dict(level_data)
	var text: String = JSON.stringify(json_dict, "\t")
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(text)
	f.close()
	return true


static func load_level_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var raw: String = f.get_as_text()
	f.close()
	var j: JSON = JSON.new()
	if j.parse(raw) != OK or not (j.data is Dictionary):
		return {}
	return json_dict_to_level_dict(j.data as Dictionary)


static func encode_grid_rle(cells: PackedByteArray) -> String:
	## Lossless compact run-length encoding for granular cell grids ("val:count,...").
	if cells.is_empty():
		return ""
	var parts: PackedStringArray = PackedStringArray()
	var prev: int = cells[0]
	var run: int = 1
	for i: int in range(1, cells.size()):
		var v: int = cells[i]
		if v == prev:
			run += 1
		else:
			parts.append("%d:%d" % [prev, run])
			prev = v
			run = 1
	parts.append("%d:%d" % [prev, run])
	return ",".join(parts)


static func decode_grid_rle(rle: String, expected_size: int) -> PackedByteArray:
	var out: PackedByteArray = PackedByteArray()
	if rle.strip_edges() == "" or expected_size <= 0:
		return out
	out.resize(expected_size)
	out.fill(SandSimulation.CELL_EMPTY)
	var write_idx: int = 0
	var tokens: PackedStringArray = rle.split(",", false)
	for tok: String in tokens:
		var pair: PackedStringArray = tok.split(":", false)
		if pair.size() != 2:
			return PackedByteArray()
		var val: int = clampi(int(pair[0]), 0, 255)
		var cnt: int = int(pair[1])
		if cnt <= 0 or write_idx + cnt > expected_size:
			return PackedByteArray()
		for _k: int in range(cnt):
			out[write_idx] = val
			write_idx += 1
	if write_idx != expected_size:
		return PackedByteArray()
	return out


static func populate_sim_from_level_data(sim: SandSimulation, level_data: Dictionary) -> void:
	## Populates a SandSimulation from either an RLE custom/PNG-imported artwork or a named procedural artwork.
	var seed_val: int = int(level_data.get("rng_seed", 2026001))
	var rle: String = str(level_data.get("artwork_rle", ""))
	if rle != "":
		var decoded: PackedByteArray = decode_grid_rle(rle, sim.width * sim.height)
		if decoded.size() == sim.width * sim.height:
			sim.load_from_cells(decoded, seed_val)
		else:
			SandArtworkGenerator.populate_by_key(sim, str(level_data.get("artwork_key", SandArtworkGenerator.ARTWORK_CUPCAKE)), seed_val)
	else:
		SandArtworkGenerator.populate_by_key(sim, str(level_data.get("artwork_key", SandArtworkGenerator.ARTWORK_CUPCAKE)), seed_val)
	var grav: float = float(level_data.get("gravity_rate", 1.0))
	sim.set_gravity_rate(grav)


static func quantize_image_to_sand(
	img: Image,
	target_w: int = 96,
	target_h: int = 96,
	border_thickness: int = 2,
	alpha_threshold: float = 0.25
) -> Dictionary:
	## Converts an original PNG/Image into a 6-color Cozy Sand granular grid using perceptual RGB distance.
	## Builds a 2-cell solid border and returns {ok, cells, rle, counts, total_particles}.
	if img == null or img.is_empty():
		return {"ok": false, "error": "empty_image"}

	var work: Image = img.duplicate()
	if work.is_compressed():
		work.decompress()
	work.convert(Image.FORMAT_RGBA8)
	var inner_w: int = maxi(4, target_w - border_thickness * 2)
	var inner_h: int = maxi(4, target_h - border_thickness * 2)
	work.resize(inner_w, inner_h, Image.INTERPOLATE_BILINEAR)

	var pal: Dictionary = SandColorPalette.get_sand_palette()
	var pal_colors: Array[Color] = []
	for cid: int in VALID_COLOR_IDS:
		pal_colors.append(pal.get(cid, Color.WHITE))

	var cells: PackedByteArray = PackedByteArray()
	cells.resize(target_w * target_h)
	cells.fill(SandSimulation.CELL_EMPTY)

	var counts: Dictionary = {1: 0, 2: 0, 3: 0, 4: 0, 5: 0, 6: 0}
	var total_particles: int = 0

	for y: int in range(target_h):
		var row_base: int = y * target_w
		for x: int in range(target_w):
			if x < border_thickness or x >= target_w - border_thickness or y < border_thickness or y >= target_h - border_thickness:
				cells[row_base + x] = SandSimulation.CELL_SOLID
				continue
			var px: Color = work.get_pixel(x - border_thickness, y - border_thickness)
			if px.a < alpha_threshold:
				continue
			var best_id: int = _nearest_palette_color_id(px, pal_colors)
			cells[row_base + x] = best_id
			counts[best_id] = int(counts[best_id]) + 1
			total_particles += 1

	return {
		"ok": true,
		"width": target_w,
		"height": target_h,
		"cells": cells,
		"rle": encode_grid_rle(cells),
		"counts": counts,
		"total_particles": total_particles,
	}


static func _nearest_palette_color_id(px: Color, pal_colors: Array[Color]) -> int:
	# Perceptual redmean weighted RGB distance preserves warm vs cool separation (yellow vs orange vs pink)
	var best_idx: int = 0
	var best_d: float = INF
	for i: int in range(pal_colors.size()):
		var c: Color = pal_colors[i]
		var r_mean: float = (px.r + c.r) * 0.5
		var dr: float = px.r - c.r
		var dg: float = px.g - c.g
		var db: float = px.b - c.b
		var dist: float = (2.0 + r_mean) * dr * dr + 4.0 * dg * dg + (3.0 - r_mean) * db * db
		if dist < best_d:
			best_d = dist
			best_idx = i
	return VALID_COLOR_IDS[best_idx]


static func _parse_vec2(val: Variant) -> Vector2:
	if val is Vector2:
		return val as Vector2
	if val is Array and (val as Array).size() >= 2:
		return Vector2(float(val[0]), float(val[1]))
	if val is Dictionary:
		var d: Dictionary = val
		return Vector2(float(d.get("x", 0.0)), float(d.get("y", d.get("z", 0.0))))
	return Vector2.ZERO
