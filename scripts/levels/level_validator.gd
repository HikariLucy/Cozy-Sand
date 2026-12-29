class_name LevelValidator
extends RefCounted

## Comprehensive static & physical validator for Cozy Sand Level Schema v2 (M4.1).
## Detects geometry overlaps, out-of-bounds placements, invalid colors/types/orientations,
## missing references, capacity mismatches against real granular sand counts, and zero-move starts.


static func validate_level(level_data: Dictionary) -> Dictionary:
	var errors: Array[String] = []
	var warnings: Array[String] = []

	if level_data.is_empty():
		return {"valid": false, "errors": ["empty_level_data"], "warnings": [], "stats": {}}

	# 1. Metadata & schema checks
	var schema_ver: int = int(level_data.get("schema_version", LevelSchema.SCHEMA_VERSION))
	if schema_ver < 1 or schema_ver > LevelSchema.SCHEMA_VERSION:
		errors.append("unsupported_schema_version:%d" % schema_ver)

	var lvl_id: String = str(level_data.get("level_id", "")).strip_edges()
	if lvl_id == "":
		errors.append("missing_level_id")

	var disp_name: String = str(level_data.get("display_name", "")).strip_edges()
	if disp_name == "":
		errors.append("missing_display_name")

	var dest_id: String = str(level_data.get("destination_id", ""))
	if dest_id != "":
		var dest_exists: bool = false
		for d: Dictionary in DestinationCatalog.get_destinations():
			if str(d["id"]) == dest_id:
				dest_exists = true
				break
		if not dest_exists:
			errors.append("unknown_destination_id:%s" % dest_id)

	var pal_id: String = str(level_data.get("palette_id", LevelSchema.DEFAULT_PALETTE_ID))
	if not LevelSchema.VALID_PALETTE_IDS.has(pal_id):
		errors.append("unknown_palette_id:%s" % pal_id)

	var sim_w: int = int(level_data.get("sim_width", 96))
	var sim_h: int = int(level_data.get("sim_height", 96))
	if sim_w < LevelSchema.MIN_SIM_SIZE or sim_w > LevelSchema.MAX_SIM_SIZE or sim_h < LevelSchema.MIN_SIM_SIZE or sim_h > LevelSchema.MAX_SIM_SIZE:
		errors.append("invalid_sim_dimensions:%dx%d" % [sim_w, sim_h])

	var slots: int = int(level_data.get("station_slots", PuzzleSession.STATION_SLOT_COUNT))
	if slots != PuzzleSession.STATION_SLOT_COUNT:
		errors.append("invalid_station_slots:%d" % slots)

	var grav: float = float(level_data.get("gravity_rate", 1.0))
	if grav <= 0.0 or grav > 2.0:
		errors.append("invalid_gravity_rate:%.2f" % grav)

	var flow: int = int(level_data.get("collector_flow", PuzzleSession.DEFAULT_COLLECTOR_FLOW))
	if flow <= 0 or flow > 64:
		errors.append("invalid_collector_flow:%d" % flow)

	# 2. Artwork validation (procedural key OR valid RLE custom grid)
	var rle: String = str(level_data.get("artwork_rle", ""))
	var art_key: String = str(level_data.get("artwork_key", ""))
	if rle != "":
		var decoded: PackedByteArray = LevelSchema.decode_grid_rle(rle, sim_w * sim_h)
		if decoded.size() != sim_w * sim_h:
			errors.append("corrupt_artwork_rle")
	elif art_key == "":
		errors.append("missing_artwork_reference")

	# 3. Vehicles validation
	var raw_vehicles: Variant = level_data.get("vehicles", [])
	if not (raw_vehicles is Array) or (raw_vehicles as Array).is_empty():
		errors.append("no_vehicles_defined")
		return {"valid": false, "errors": errors, "warnings": warnings, "stats": {}}

	var specs: Array[VehicleSpec] = []
	var id_set: Dictionary = {}
	var cap_by_color: Dictionary = {1: 0, 2: 0, 3: 0, 4: 0, 5: 0, 6: 0}
	var count_by_color: Dictionary = {1: 0, 2: 0, 3: 0, 4: 0, 5: 0, 6: 0}

	for idx_v: int in range((raw_vehicles as Array).size()):
		var item: Variant = raw_vehicles[idx_v]
		if not (item is Dictionary):
			errors.append("vehicle_not_dict:%d" % idx_v)
			continue
		var vd: Dictionary = item
		var vid: String = str(vd.get("id", "")).strip_edges()
		if vid == "":
			errors.append("vehicle_missing_id:%d" % idx_v)
			continue
		if id_set.has(vid):
			errors.append("duplicate_vehicle_id:%s" % vid)
		id_set[vid] = true

		var vtype: int = int(vd.get("type", -1))
		if vtype < 0 or vtype > 2:
			errors.append("invalid_vehicle_type:%s:%d" % [vid, vtype])
			vtype = 0

		var vcol: int = int(vd.get("color", 0))
		if not LevelSchema.VALID_COLOR_IDS.has(vcol):
			errors.append("invalid_vehicle_color:%s:%d" % [vid, vcol])

		var vpos: Vector2 = LevelSchema._parse_vec2(vd.get("pos", Vector2.ZERO))
		if is_nan(vpos.x) or is_nan(vpos.y) or is_inf(vpos.x) or is_inf(vpos.y):
			errors.append("non_finite_vehicle_pos:%s" % vid)
		elif absf(vpos.x) > 14.0 or vpos.y < PuzzleSession.ROAD_Z + 1.3 or vpos.y > 16.0:
			errors.append("vehicle_out_of_lot_bounds:%s:(%.2f,%.2f)" % [vid, vpos.x, vpos.y])

		var vdir: Vector2 = LevelSchema._parse_vec2(vd.get("dir", VehicleSpec.DIR_N))
		if vdir.length_squared() < 0.01:
			errors.append("zero_vehicle_direction:%s" % vid)
			vdir = VehicleSpec.DIR_N

		var vcap: int = int(vd.get("capacity", 0))
		if vcap <= 0:
			errors.append("non_positive_capacity:%s:%d" % [vid, vcap])

		var sp: VehicleSpec = VehicleSpec.new(vid, vtype as VehicleSpec.VehicleType, vcol, vpos, vdir, "", vcap)
		specs.append(sp)
		if LevelSchema.VALID_COLOR_IDS.has(vcol):
			cap_by_color[vcol] = int(cap_by_color[vcol]) + maxi(0, vcap)
			count_by_color[vcol] = int(count_by_color[vcol]) + 1

	# 4. Static OBB overlap checks (zero physical intersections permitted)
	var overlap_count: int = 0
	for i: int in range(specs.size()):
		for j: int in range(i + 1, specs.size()):
			if VehicleBlocker.obbs_overlap_static(specs[i], specs[j], 0.0):
				overlap_count += 1
				errors.append("vehicle_overlap:%s+%s" % [specs[i].id, specs[j].id])

	# 5. Obstacles validation & vehicle-vs-obstacle overlap check
	var raw_obs: Variant = level_data.get("obstacles", [])
	if raw_obs is Array:
		for o_idx: int in range((raw_obs as Array).size()):
			var o_item: Variant = raw_obs[o_idx]
			if not (o_item is Dictionary):
				errors.append("obstacle_not_dict:%d" % o_idx)
				continue
			var od: Dictionary = o_item
			var opos: Vector2 = LevelSchema._parse_vec2(od.get("pos", Vector2.ZERO))
			var osize: Vector2 = LevelSchema._parse_vec2(od.get("size", Vector2.ZERO))
			if osize.x <= 0.05 or osize.y <= 0.05:
				errors.append("invalid_obstacle_size:%d" % o_idx)
				continue
			var orect: Rect2 = Rect2(opos - osize * 0.5, osize)
			for sp: VehicleSpec in specs:
				for c: Vector2 in sp.get_corners_2d(0.0):
					if orect.has_point(c):
						errors.append("vehicle_obstacle_overlap:%s" % sp.id)
						break

	# 6. Initial unblocked vehicle check
	var unblocked_count: int = 0
	for sp: VehicleSpec in specs:
		if VehicleBlocker.can_exit(sp, specs, 18.0, 0.0):
			unblocked_count += 1
	if not specs.is_empty() and unblocked_count == 0:
		errors.append("all_vehicles_initially_blocked")

	# 7. Real granular sand count vs capacity parity per color
	var grain_by_color: Dictionary = {1: 0, 2: 0, 3: 0, 4: 0, 5: 0, 6: 0}
	var total_grains: int = 0
	if sim_w >= LevelSchema.MIN_SIM_SIZE and sim_w <= LevelSchema.MAX_SIM_SIZE and sim_h >= LevelSchema.MIN_SIM_SIZE and sim_h <= LevelSchema.MAX_SIM_SIZE:
		var sim: SandSimulation = SandSimulation.new(sim_w, sim_h, int(level_data.get("rng_seed", 2026001)))
		LevelSchema.populate_sim_from_level_data(sim, level_data)
		total_grains = sim.count_particles_exact()
		if total_grains <= 0:
			errors.append("artwork_has_zero_grains")
		for cid: int in LevelSchema.VALID_COLOR_IDS:
			var g: int = sim.count_color_exact(cid)
			grain_by_color[cid] = g
			var cap_c: int = int(cap_by_color[cid])
			if g > 0 and cap_c != g:
				errors.append("capacity_mismatch:color_%d:grains=%d:cap=%d" % [cid, g, cap_c])
			elif g == 0 and int(count_by_color[cid]) > 0:
				errors.append("unused_color_vehicles:color_%d:count=%d" % [cid, int(count_by_color[cid])])

	# 8. Solution references check (if declared)
	var sol_seq: Variant = level_data.get("solution_sequence", [])
	if sol_seq is Array and not (sol_seq as Array).is_empty():
		var seen_sol: Dictionary = {}
		for step_v: Variant in sol_seq:
			var sid: String = str(step_v)
			if not id_set.has(sid):
				errors.append("solution_unknown_vehicle:%s" % sid)
			if seen_sol.has(sid):
				errors.append("solution_duplicate_vehicle:%s" % sid)
			seen_sol[sid] = true
		if seen_sol.size() != specs.size():
			warnings.append("solution_length_differs_from_vehicle_count:%d/%d" % [seen_sol.size(), specs.size()])

	return {
		"valid": errors.is_empty(),
		"errors": errors,
		"warnings": warnings,
		"stats": {
			"vehicle_count": specs.size(),
			"initially_unblocked": unblocked_count,
			"static_overlaps": overlap_count,
			"total_grains": total_grains,
			"grains_by_color": grain_by_color,
			"capacity_by_color": cap_by_color,
			"vehicles_by_color": count_by_color,
		},
	}
