class_name TestM10PilotLevels
extends RefCounted

## M10.5 Verification Suite: 12 Experimental Pilot Levels, A==B Parity, Real-Session
## Replay & Traffic Integrity, Multi-Route Huerto de Estrellas, Density Parity & Campaign Isolation.

var passed: int = 0
var failures: Array[String] = []


func _check(cond: bool, msg: String) -> void:
	if cond:
		passed += 1
	else:
		failures.append(msg)


func run_all() -> Dictionary:
	passed = 0
	failures.clear()

	_test_catalog_and_parity()
	_test_all_12_validate_and_replay()
	_test_dynamic_density_parity()
	_test_pilot_isolation_from_campaign()

	return {"passed": passed, "failures": failures}


func _test_catalog_and_parity() -> void:
	var all_lvls: Array[Dictionary] = PilotM10Catalog.get_all_level_entries()
	_check(all_lvls.size() == 12, "PilotM10Catalog should expose exactly 12 levels, got %d" % all_lvls.size())

	var blind_lvls: Array[Dictionary] = PilotM10Catalog.get_blind_session_entries()
	_check(blind_lvls.size() == 12, "Blind session order should expose 12 unique levels, got %d" % blind_lvls.size())

	var seen_ids: Dictionary = {}
	for d: Dictionary in blind_lvls:
		seen_ids[str(d.get("level_id", ""))] = true
	_check(seen_ids.size() == 12, "Blind session IDs must all be unique")

	# Verify exact A == B board parity across all 4 families
	for fam: Dictionary in PilotM10Catalog.FAMILIES:
		var fid: String = str(fam["id"])
		var fidx: int = int(fam["index"])
		var a_id: String = "pilot_%02d_%s_a" % [fidx, fid]
		var b_id: String = "pilot_%02d_%s_b" % [fidx, fid]
		var c_id: String = "pilot_%02d_%s_c" % [fidx, fid]
		var a: Dictionary = PilotM10Catalog.load_pilot_level(a_id)
		var b: Dictionary = PilotM10Catalog.load_pilot_level(b_id)
		var c: Dictionary = PilotM10Catalog.load_pilot_level(c_id)
		_check(not a.is_empty() and not b.is_empty() and not c.is_empty(), "Family %s A/B/C JSONs must load" % fid)
		if a.is_empty() or b.is_empty() or c.is_empty():
			continue

		_check(str(a.get("station_strategy", "")) == PuzzleSession.STRATEGY_FIXED, "%s must be fixed" % a_id)
		_check(str(b.get("station_strategy", "")) == PuzzleSession.STRATEGY_DYNAMIC, "%s must be dynamic" % b_id)
		_check(str(c.get("station_strategy", "")) == PuzzleSession.STRATEGY_DYNAMIC, "%s must be dynamic" % c_id)
		_check(str(a.get("artwork_key", "")) == str(b.get("artwork_key", "")), "%s vs %s artwork parity" % [a_id, b_id])
		_check(int(a.get("rng_seed", 0)) == int(b.get("rng_seed", 0)), "%s vs %s seed parity" % [a_id, b_id])

		var va: Array = a.get("vehicles", [])
		var vb: Array = b.get("vehicles", [])
		_check(va.size() == vb.size(), "%s vs %s vehicle count parity (%d vs %d)" % [a_id, b_id, va.size(), vb.size()])
		if va.size() == vb.size():
			var all_match: bool = true
			for i: int in range(va.size()):
				var da: Dictionary = va[i]
				var db: Dictionary = vb[i]
				if (
					str(da.get("id", "")) != str(db.get("id", ""))
					or int(da.get("type", -1)) != int(db.get("type", -1))
					or int(da.get("color", -1)) != int(db.get("color", -1))
					or int(da.get("capacity", -1)) != int(db.get("capacity", -1))
					or str(da.get("dir_key", "")) != str(db.get("dir_key", ""))
				):
					all_match = false
					break
				var pa: Vector2 = LevelSchema._parse_vec2(da.get("pos", Vector2.ZERO))
				var pb: Vector2 = LevelSchema._parse_vec2(db.get("pos", Vector2.ZERO))
				if pa.distance_to(pb) > 0.001:
					all_match = false
					break
			_check(all_match, "%s vs %s exact vehicle layout & capacity parity" % [a_id, b_id])

		# C variant must have >= B vehicles (deeper blocking/sacrifices)
		var vc: Array = c.get("vehicles", [])
		_check(vc.size() >= vb.size(), "%s must have >= vehicles than %s" % [c_id, b_id])


func _test_all_12_validate_and_replay() -> void:
	for entry: Dictionary in PilotM10Catalog.get_all_level_entries():
		var lid: String = str(entry["level_id"])
		var data: Dictionary = PilotM10Catalog.load_pilot_level(lid)
		_check(not data.is_empty(), "Loaded pilot level %s" % lid)
		if data.is_empty():
			continue

		var val: Dictionary = LevelValidator.validate_level(data)
		_check(bool(val.get("valid", false)), "%s passes LevelValidator (errs=%s)" % [lid, str(val.get("errors", []))])

		var sol_raw: Array = data.get("solution_sequence", [])
		var sol: Array[String] = []
		for s: Variant in sol_raw:
			sol.append(str(s))
		_check(not sol.is_empty(), "%s has embedded verified solution" % lid)

		var ver: Dictionary = PuzzleSolver.verify_solution_on_real_session(data, sol)
		_check(bool(ver.get("victory", false)), "%s replays to VICTORY on real PuzzleSession" % lid)
		_check(int(ver.get("collisions", 1)) == 0, "%s has 0 traffic collisions" % lid)
		_check(int(ver.get("technical_stalls", 1)) == 0, "%s has 0 technical stalls" % lid)
		_check(int(ver.get("orphaned_reservations", 1)) == 0, "%s has 0 orphaned reservations" % lid)
		_check(
			int(ver.get("collected_particles", 0)) == int(ver.get("initial_particles", -1)) and int(ver.get("remaining_particles", 1)) == 0,
			"%s exact grain conservation (%d/%d)" % [lid, int(ver.get("collected_particles", 0)), int(ver.get("initial_particles", 0))]
		)

		# Verify Huerto de estrellas has >= 2 distinct opening routes
		if str(data.get("pilot_family", "")) == "star_orchard":
			var routes: Array = data.get("verified_solutions", [])
			_check(routes.size() >= 2, "%s must contain >= 2 distinct verified solutions, got %d" % [lid, routes.size()])
			if routes.size() >= 2:
				var r0: Array = routes[0]
				var r1: Array = routes[1]
				_check(not r0.is_empty() and not r1.is_empty() and str(r0[0]) != str(r1[0]), "%s distinct routes must differ at opening" % lid)


func _test_dynamic_density_parity() -> void:
	var b1: Dictionary = PilotM10Catalog.load_pilot_level("pilot_01_rain_garden_b")
	if b1.is_empty():
		_check(false, "pilot_01_rain_garden_b missing for density test")
		return
	var sol: Array[String] = []
	for s: Variant in b1.get("solution_sequence", []):
		sol.append(str(s))

	for mult: int in [1, 2, 3]:
		var scaled: Dictionary = b1.duplicate(true)
		scaled["density_multiplier"] = mult
		var ver: Dictionary = PuzzleSolver.verify_solution_on_real_session(scaled, sol)
		_check(bool(ver.get("victory", false)) and int(ver.get("collisions", 1)) == 0, "Dynamic pilot B1 density %dx passes with 0 collisions" % mult)


func _test_pilot_isolation_from_campaign() -> void:
	# Snapshot SaveManager campaign state before pilot progress write
	var sm_before: SaveManager = SaveManager.new()
	sm_before.load_data()
	var camp_lvl_before: int = sm_before.completed_levels.size()
	var xp_before: int = sm_before.player_xp
	var post_before: int = sm_before.unlocked_postcards.size()
	var gar_before: int = sm_before.get_garage_completed_count()

	# Snapshot & restore pilot save file cleanly
	var orig_pilot: Dictionary = PilotM10Catalog.load_pilot_progress()
	PilotM10Catalog.mark_pilot_completed("pilot_01_rain_garden_b", 28.5, 4)
	var after_pilot: Dictionary = PilotM10Catalog.load_pilot_progress()
	var comp_map: Dictionary = after_pilot.get("completed", {})
	_check(comp_map.has("pilot_01_rain_garden_b"), "Pilot progress writes cleanly to isolated pilot save")
	PilotM10Catalog.save_pilot_progress(orig_pilot)

	# Verify SaveManager campaign progress untouched!
	var sm_after: SaveManager = SaveManager.new()
	sm_after.load_data()
	_check(sm_after.completed_levels.size() == camp_lvl_before, "Pilot completion must not mutate campaign completed_levels")
	_check(sm_after.player_xp == xp_before, "Pilot completion must not mutate campaign XP")
	_check(sm_after.unlocked_postcards.size() == post_before, "Pilot completion must not mutate unlocked_postcards")
	_check(sm_after.get_garage_completed_count() == gar_before, "Pilot completion must not mutate Garage progress")
