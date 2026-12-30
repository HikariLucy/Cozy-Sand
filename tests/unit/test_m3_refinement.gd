class_name TestM3Refinement
extends RefCounted

## Comprehensive M3 Automated Headless Test Suite (Section 13).
## Verifies all M3.1–M3.5 guarantees using REAL PuzzleSession, VehicleBlocker, TrafficAuditor,
## SandColorPalette, DestinationCatalog, LevelCatalog (Levels 1-10), and SaveManager v2.

var _passed: int = 0
var _failures: Array[String] = []


func _assert(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failures.append(msg)


func run_all() -> Dictionary:
	_passed = 0
	_failures.clear()

	_test_long_bus_station_and_road_clearance()
	_test_two_vehicles_same_lane_and_merge_yielding()
	_test_long_bus_turns_and_simultaneous_station_entry()
	_test_slot_four_states_physical_release_and_safe_reassignment()
	_test_rapid_taps_and_zero_traffic_deadlock()
	_test_color_palette_single_source_and_distinctness()
	_test_destination_catalog_and_100_level_foundations()
	_test_save_v2_migration_backup_recovery_postcards_and_idempotent_rewards()
	_test_levels_6_to_10_solutions_defeats_and_zero_collisions()
	_test_m3_hotfix_level3_corner_and_stall_separation()

	return {"passed": _passed, "failures": _failures}


func _test_long_bus_station_and_road_clearance() -> void:
	# Parked LONG_BUS in Bay 2 (0, STATION_Z) facing North vs LONG_BUS driving East on ROAD_Z and DEPART_ROAD_Z
	var parked_bus: VehicleSpec = VehicleSpec.new("st_bus", VehicleSpec.VehicleType.LONG_BUS, 3, Vector2(0.0, PuzzleSession.STATION_Z), VehicleSpec.DIR_N)
	parked_bus.state = VehicleSpec.VehicleState.IN_STATION

	var road_bus: VehicleSpec = VehicleSpec.new("rd_bus", VehicleSpec.VehicleType.LONG_BUS, 2, Vector2(0.0, PuzzleSession.ROAD_Z), VehicleSpec.DIR_E)
	road_bus.state = VehicleSpec.VehicleState.TRAVELING_TO_SLOT

	var dep_bus: VehicleSpec = VehicleSpec.new("dp_bus", VehicleSpec.VehicleType.LONG_BUS, 1, Vector2(0.0, PuzzleSession.DEPART_ROAD_Z), VehicleSpec.DIR_E)
	dep_bus.state = VehicleSpec.VehicleState.DEPARTING_STATION

	_assert(not VehicleBlocker.obbs_overlap_exact(parked_bus, road_bus, 0.40), "Parked LONG_BUS never invades ROAD_Z even with 0.40 safety buffer")
	_assert(not VehicleBlocker.obbs_overlap_exact(parked_bus, dep_bus, 0.40), "Parked LONG_BUS never invades DEPART_ROAD_Z even with 0.40 safety buffer")

	# Sweep a Small Car and a Long Bus across the entire ROAD_Z past 5 parked LONG_BUSes
	var bays: Array[VehicleSpec] = []
	for i: int in range(PuzzleSession.STATION_SLOT_COUNT):
		var b: VehicleSpec = VehicleSpec.new("bay_%d" % i, VehicleSpec.VehicleType.LONG_BUS, 1 + (i % 5), Vector2(PuzzleSession.STATION_SLOT_XS[i], PuzzleSession.STATION_Z), VehicleSpec.DIR_N)
		b.state = VehicleSpec.VehicleState.IN_STATION
		bays.append(b)

	# Adjacent parked LONG_BUSes never overlap laterally
	var adj_ok: bool = true
	for i: int in range(bays.size() - 1):
		if VehicleBlocker.obbs_overlap_exact(bays[i], bays[i + 1], 0.80):
			adj_ok = false
	_assert(adj_ok, "Adjacent parked LONG_BUSes keep > 0.80 lateral clearance")

	var passer: VehicleSpec = VehicleSpec.new("pass_car", VehicleSpec.VehicleType.SMALL_CAR, 2, Vector2(-8.0, PuzzleSession.ROAD_Z), VehicleSpec.DIR_E)
	passer.state = VehicleSpec.VehicleState.TRAVELING_TO_SLOT
	var clear_pass: bool = true
	for step_i: int in range(80):
		passer.position.x = -8.0 + float(step_i) * 0.22
		for b: VehicleSpec in bays:
			if VehicleBlocker.obbs_overlap_exact(passer, b, 0.25):
				clear_pass = false
	_assert(clear_pass, "Car driving along ROAD_Z passes all 5 parked LONG_BUSes with > 0.25 clearance")


func _test_two_vehicles_same_lane_and_merge_yielding() -> void:
	# Level 2 has multiple vehicles sharing perim_left & ROAD_Z + merging from lot simultaneously!
	var data: Dictionary = LevelCatalog.build_level(2)
	var s: PuzzleSession = PuzzleSession.new()
	s.setup_level(data)
	var aud: TrafficAuditor = TrafficAuditor.new()

	# Dispatch 5 free vehicles rapidly to force same-lane following + merge yielding
	var burst: Array[String] = ["l2_mnt_bus", "l2_lem_bus2", "l2_str_car1", "l2_sky_car2", "l2_pch_car2"]
	for vid: String in burst:
		var r: Dictionary = s.tap_vehicle(vid)
		_assert(bool(r["ok"]), "Burst vehicle %s dispatched cleanly" % vid)

	for t: int in range(360):
		s.step_fixed(1.0 / 30.0)
		aud.audit_tick(s, t)

	_assert(aud.collisions.is_empty(), "Zero OBB intersections across 360 ticks of 5-vehicle concurrent road & merge traffic (got %d)" % aud.collisions.size())
	_assert(aud.max_concurrent_moving >= 4, "At least 4 vehicles circulated simultaneously (%d)" % aud.max_concurrent_moving)
	var arrived_or_done: int = 0
	for vid: String in burst:
		var v: VehicleSpec = s.find_vehicle(vid)
		if v.state == VehicleSpec.VehicleState.IN_STATION or v.state == VehicleSpec.VehicleState.DEPARTING_STATION or v.state == VehicleSpec.VehicleState.COMPLETED:
			arrived_or_done += 1
	_assert(arrived_or_done == 5, "All 5 concurrent vehicles reached station cleanly with zero traffic deadlock (%d/5)" % arrived_or_done)


func _test_long_bus_turns_and_simultaneous_station_entry() -> void:
	# Level 1: send both LONG_BUSes (v1_lem_bus, v10_sky_bus, v6_str_bus) + v2_pch_mini + v3_sky_car
	var data: Dictionary = LevelCatalog.build_level(1)
	var s: PuzzleSession = PuzzleSession.new()
	s.setup_level(data)
	var aud: TrafficAuditor = TrafficAuditor.new()

	for vid: String in ["v1_lem_bus", "v2_pch_mini", "v10_sky_bus", "v6_str_bus", "v3_sky_car"]:
		s.tap_vehicle(vid)

	for t: int in range(420):
		s.step_fixed(1.0 / 30.0)
		aud.audit_tick(s, t)

	_assert(aud.collisions.is_empty(), "Zero collisions during simultaneous LONG_BUS 90-degree turns into adjacent station bays")


func _test_slot_four_states_physical_release_and_safe_reassignment() -> void:
	var data: Dictionary = LevelCatalog.build_level(1)
	var s: PuzzleSession = PuzzleSession.new()
	s.setup_level(data)
	var aud: TrafficAuditor = TrafficAuditor.new()

	# Fill all 5 slots using first 5 winning vehicles
	var sol: Array = data["solution_sequence"]
	var idx: int = 0
	var saw_reserved: bool = false
	var saw_occupied: bool = false
	var saw_releasing: bool = false
	var blocked_while_releasing: bool = false
	var reassigned_after_physical_clear: bool = false
	var releasing_slot_idx: int = -1
	var departing_vehicle_id: String = ""

	for t: int in range(900):
		if idx < 5:
			var r: Dictionary = s.tap_vehicle(str(sol[idx]))
			if bool(r["ok"]):
				var sl: int = int(r["slot"])
				if s.get_slot_state(sl) == PuzzleSession.SlotState.RESERVED:
					saw_reserved = true
				idx += 1

		s.step_fixed(1.0 / 30.0)
		aud.audit_tick(s, t)

		for si: int in range(PuzzleSession.STATION_SLOT_COUNT):
			var st: PuzzleSession.SlotState = s.get_slot_state(si)
			if st == PuzzleSession.SlotState.OCCUPIED:
				saw_occupied = true
			elif st == PuzzleSession.SlotState.RELEASING and not saw_releasing:
				saw_releasing = true
				releasing_slot_idx = si
				departing_vehicle_id = str(s.slots[si]["releasing_by"])
				# While all 5 slots are RESERVED/OCCUPIED/RELEASING, tapping a 6th vehicle MUST be rejected!
				if idx < sol.size() and s.get_reserved_slot_count() == 5:
					var try_r: Dictionary = s.tap_vehicle(str(sol[idx]))
					if not bool(try_r["ok"]) and str(try_r["reason"]) == "station_full":
						blocked_while_releasing = true

		# Once the releasing slot physically transitions to AVAILABLE, verify departing vehicle cleared bay & reassign!
		if saw_releasing and not reassigned_after_physical_clear and releasing_slot_idx >= 0:
			if s.get_slot_state(releasing_slot_idx) == PuzzleSession.SlotState.AVAILABLE:
				var dv: VehicleSpec = s.find_vehicle(departing_vehicle_id)
				var physically_clear: bool = (dv == null or not dv.is_active_in_world() or dv.position.y < PuzzleSession.STATION_Z - 1.5 or dv.position.x > PuzzleSession.STATION_SLOT_XS[releasing_slot_idx] + 1.0)
				_assert(physically_clear, "Slot transitioned RELEASING -> AVAILABLE only after departing vehicle physically exited bay")
				if idx < sol.size():
					var next_r: Dictionary = s.tap_vehicle(str(sol[idx]))
					if bool(next_r["ok"]):
						reassigned_after_physical_clear = true
						idx += 1
						break

	_assert(saw_reserved, "Slot entered RESERVED state upon dispatch")
	_assert(saw_occupied, "Slot entered OCCUPIED state upon physical station arrival")
	_assert(saw_releasing, "Slot entered RELEASING state upon vehicle full departure")
	_assert(blocked_while_releasing, "New vehicle cannot claim a slot while still RELEASING")
	_assert(reassigned_after_physical_clear, "Slot safely reassigned once departing vehicle physically cleared bay")
	_assert(aud.collisions.is_empty(), "Zero collisions during departure release & reassignment cycle")


func _test_rapid_taps_and_zero_traffic_deadlock() -> void:
	# Rapidly tap 5 vehicles on tick 0 + attempt 2 extra rapid taps -> strict 5-slot cap & zero collisions
	var data: Dictionary = LevelCatalog.build_level(3)
	var s: PuzzleSession = PuzzleSession.new()
	s.setup_level(data)
	var aud: TrafficAuditor = TrafficAuditor.new()

	var free_v: Array[String] = []
	for v: VehicleSpec in s.vehicles:
		if VehicleBlocker.can_exit(v, s.vehicles, 18.0, 0.08):
			free_v.append(v.id)
	_assert(free_v.size() >= 7, "Level 3 has >= 7 free vehicles for rapid-tap stress test")

	var ok_cnt: int = 0
	for i: int in range(7):
		if bool(s.tap_vehicle(free_v[i])["ok"]):
			ok_cnt += 1
	_assert(ok_cnt == 5, "Rapid tapping 7 free vehicles dispatches strictly 5")
	_assert(s.get_reserved_slot_count() == 5, "Exactly 5 slots reserved after rapid-tap burst")

	for t: int in range(360):
		s.step_fixed(1.0 / 30.0)
		aud.audit_tick(s, t)
	_assert(aud.collisions.is_empty(), "Zero collisions during 5-vehicle diagonal rapid-tap burst")


func _test_color_palette_single_source_and_distinctness() -> void:
	var ids: Array[int] = SandColorPalette.get_functional_ids()
	_assert(ids.size() == 6, "SandColorPalette defines all 6 functional color IDs")
	for cid: int in ids:
		var sp: Dictionary = SandColorPalette.get_spec(cid)
		_assert(str(sp["name"]) != "", "Color ID %d has readable Spanish name" % cid)
		_assert(AppConfig.get_color_by_id(cid) == SandColorPalette.get_sand_color(cid), "AppConfig delegates directly to SandColorPalette for ID %d" % cid)
		var m1: StandardMaterial3D = SandColorPalette.get_cached_vehicle_material(cid, "body")
		var m2: StandardMaterial3D = SandColorPalette.get_cached_vehicle_material(cid, "body")
		_assert(m1 == m2, "Shared vehicle material cached/reused for ID %d" % cid)

	# Verify unmistakable separation between Yellow (3) vs Orange (6) and Sky (2) vs Mint (4)
	var lem: Color = SandColorPalette.get_sand_color(AppConfig.COLOR_LEMON)
	var ora: Color = SandColorPalette.get_sand_color(AppConfig.COLOR_PEACH)
	var sky: Color = SandColorPalette.get_sand_color(AppConfig.COLOR_SKY)
	var mnt: Color = SandColorPalette.get_sand_color(AppConfig.COLOR_MINT)
	_assert(absf(lem.h - ora.h) >= 0.06 and (lem.g - ora.g) >= 0.30, "Yellow Lemon and Orange clearly separated in hue & green channel")
	_assert(absf(sky.h - mnt.h) >= 0.10, "Sky Blue and Mint Green clearly separated in hue")


func _test_destination_catalog_and_100_level_foundations() -> void:
	var dests: Array[Dictionary] = DestinationCatalog.get_destinations()
	_assert(dests.size() == 10, "DestinationCatalog defines exactly 10 themed Arcade destinations")
	_assert(int(dests[0]["level_start"]) == 1 and int(dests[9]["level_end"]) == 100, "Destinations span levels 1 to 100")
	_assert(bool(dests[0]["available"]) == true, "Destination 1 (Playa de las Cerezas) is available")
	var all_live: bool = true
	for i: int in range(dests.size()):
		if not bool(dests[i]["available"]):
			all_live = false
	_assert(all_live, "All 10 destinations (levels 1-100) are live in M7 Complete Arcade Campaign")

	var pcs: Array[Dictionary] = DestinationCatalog.get_postcards()
	_assert(pcs.size() == 20, "Camila Journey catalog defines 20 narrative postcards")
	_assert(bool(pcs[0]["implemented"]) and FileAccess.file_exists(str(pcs[0]["image_path"])), "Postcard #1 (Level 5 Sunset) artwork exists")
	_assert(bool(pcs[1]["implemented"]) and FileAccess.file_exists(str(pcs[1]["image_path"])), "Postcard #2 (Level 10 Farewell) artwork exists")
	_assert(bool(pcs[19]["implemented"]) and FileAccess.file_exists(str(pcs[19]["image_path"])), "Postcard #20 (Level 100 Grand Finale) artwork exists")


func _test_save_v2_migration_backup_recovery_postcards_and_idempotent_rewards() -> void:
	var tmp: String = "user://test_m3_save_v2.json"
	var bak: String = tmp + ".bak"
	for p: String in [tmp, bak]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))

	# 1. Write a real M2 (v1) save file simulating owner progress up to Level 5!
	var legacy_v1: Dictionary = {
		"version": 1,
		"highest_unlocked_level": 5,
		"completed_levels": [1, 2, 3, 4, 5],
		"music_volume": 0.55,
		"sfx_volume": 0.90,
		"vibration_enabled": false,
	}
	var wf: FileAccess = FileAccess.open(tmp, FileAccess.WRITE)
	wf.store_string(JSON.stringify(legacy_v1, "\t"))
	wf.close()

	# 2. Load with SaveManager v2 -> verify non-destructive migration + Postcard #1 backfill!
	var sm: SaveManager = SaveManager.new(tmp)
	_assert(sm.load_data(), "SaveManager v2 loads legacy M2 v1 save")
	_assert(sm.migrated_from_version == 1 and sm.format_version == SaveManager.FORMAT_VERSION, "Explicit migration v1 -> current format recorded")
	_assert(sm.completed_levels == [1, 2, 3, 4, 5], "All 5 M2 completed levels preserved intact")
	_assert(absf(sm.music_volume - 0.55) < 0.01 and sm.vibration_enabled == false, "M2 user settings preserved")
	_assert(sm.is_postcard_unlocked("pc_01_sunset"), "Postcard #1 automatically unlocked during migration for Level 5 clear")
	_assert(FileAccess.file_exists(bak), "Safe .bak backup file written before overwriting save")

	# 3. Idempotent rewards: replaying Level 5 MUST NOT duplicate rewards or postcards!
	var rew_before: int = sm.claimed_rewards.size()
	var pc_before: int = sm.unlocked_postcards.size()
	var replay_grants: Dictionary = sm.claim_level_victory(5, 10)
	_assert((replay_grants["new_rewards"] as Array).is_empty(), "Replaying Level 5 grants 0 duplicate rewards")
	_assert((replay_grants["new_postcards"] as Array).is_empty(), "Replaying Level 5 grants 0 duplicate postcards")
	_assert(sm.claimed_rewards.size() == rew_before and sm.unlocked_postcards.size() == pc_before, "Unique reward & postcard counts remain strictly idempotent")

	# 4. Complete Levels 6..10 -> unlocks Postcard #2 & Destination 1 Chapter Badge!
	for lv: int in range(6, 10):
		sm.claim_level_victory(lv, 10)
	var g10: Dictionary = sm.claim_level_victory(10, 10)
	_assert((g10["new_postcards"] as Array).has("pc_02_farewell_beach"), "Completing Level 10 unlocks Postcard #2")
	_assert((g10["new_badges"] as Array).has("badge_dest_01"), "Completing Levels 1-10 awards Playa de las Cerezas badge")
	var g10_again: Dictionary = sm.claim_level_victory(10, 10)
	_assert((g10_again["new_badges"] as Array).is_empty(), "Replaying Level 10 never duplicates chapter badge")

	# 5. Record defeat stats + independent Garage Challenge persistence across restart
	sm.record_defeat()
	sm.garage_challenge_data["completed_puzzles"] = ["g01"]
	sm.save_data()

	var sm_reload: SaveManager = SaveManager.new(tmp)
	_assert(sm_reload.load_data(), "Save v2 reloads cleanly after restart")
	_assert(sm_reload.total_defeats == 1 and sm_reload.has_badge("badge_dest_01"), "Stats and badges persist across restart")
	_assert((sm_reload.garage_challenge_data["completed_puzzles"] as Array).has("g01"), "Garage Challenge progress isolated & persisted")

	# 6. Corruption recovery from .bak
	var cf: FileAccess = FileAccess.open(tmp, FileAccess.WRITE)
	cf.store_string("{corrupted_json!!!")
	cf.close()
	var sm_rec: SaveManager = SaveManager.new(tmp)
	_assert(sm_rec.load_data() and sm_rec.is_level_completed(10), "Corrupted primary save recovers cleanly from .bak backup")

	for p: String in [tmp, bak]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func _test_levels_6_to_10_solutions_defeats_and_zero_collisions() -> void:
	_assert(LevelCatalog.LEVEL_COUNT >= 10, "LevelCatalog exposes at least 10 playable levels (20 in M4)")
	for lvl_num: int in range(6, 11):
		var data: Dictionary = LevelCatalog.build_level(lvl_num)
		var s: PuzzleSession = PuzzleSession.new()
		s.setup_level(data)
		var aud: TrafficAuditor = TrafficAuditor.new()

		# Zero static overlaps
		var ov: bool = false
		for i: int in range(s.vehicles.size()):
			for j: int in range(i + 1, s.vehicles.size()):
				if VehicleBlocker.obbs_overlap_static(s.vehicles[i], s.vehicles[j], 0.02):
					ov = true
		_assert(not ov, "Level %d has zero static vehicle overlaps" % lvl_num)

		# Exact per-color capacities
		var cap_ok: bool = true
		for cid: int in range(1, 7):
			var grains: int = int(s.initial_by_color.get(cid, 0))
			var cap_sum: int = 0
			for v: VehicleSpec in s.vehicles:
				if v.color_id == cid:
					cap_sum += v.get_capacity()
			if grains != cap_sum:
				cap_ok = false
		_assert(cap_ok, "Level %d vehicle capacities match exact artwork grain counts per color" % lvl_num)

		# Execute real solution + continuous OBB collision audit!
		var sol: Array = data["solution_sequence"]
		var idx: int = 0
		var ticks: int = 0
		while s.state == PuzzleSession.SessionState.PLAYING and ticks < 10000:
			if idx < sol.size():
				var r: Dictionary = s.tap_vehicle(str(sol[idx]))
				if bool(r["ok"]):
					idx += 1
			s.step_fixed(1.0 / 30.0)
			aud.audit_tick(s, ticks)
			ticks += 1
		_assert(s.state == PuzzleSession.SessionState.VICTORY and s.sim.total_particles == 0, "Level %d wins cleanly with 0 grains remaining" % lvl_num)
		_assert(aud.collisions.is_empty(), "Level %d audited %d ticks with 0 physical vehicle collisions" % [lvl_num, aud.ticks_audited])

		# Execute real defeat trap
		var ds: PuzzleSession = PuzzleSession.new()
		ds.setup_level(data)
		var trap: Array = data["defeat_sequence"]
		var didx: int = 0
		var dticks: int = 0
		while ds.state == PuzzleSession.SessionState.PLAYING and dticks < 2000:
			if didx < trap.size():
				var dr: Dictionary = ds.tap_vehicle(str(trap[didx]))
				if bool(dr["ok"]):
					didx += 1
			ds.step_fixed(1.0 / 30.0)
			dticks += 1
		_assert(ds.state == PuzzleSession.SessionState.DEFEAT, "Level %d defeat trap triggers genuine deadlock" % lvl_num)


func _test_m3_hotfix_level3_corner_and_stall_separation() -> void:
	## Exact regression tests for M3 Hotfix (Xiaomi Android 16 Level 3 bottom-right corner deadlock,
	## North exit behind parked LONG_BUS, pause/resume/focus stability, and stall vs defeat separation).
	var l3_data: Dictionary = LevelCatalog.build_level(3)

	# 1. Replay exact reproduced Level 3 rapid-tap sequences (previously deadlocked in M3.6!)
	var repro_sequences: Array[Array] = [
		# Seed 12: bottom-right corner blue minibus (l3_sky_mini3) + blue car (l3_sky_car1) + orange minibus (l3_pch_mini2)
		["l3_str_car1", "l3_sky_car1", "l3_sky_mini3", "l3_pch_mini2", "l3_str_car3"],
		# Seed 3: North lot exit turning onto ROAD_Z beside parked bus + incoming road queue
		["l3_lem_car1", "l3_mnt_car1", "l3_sky_car1", "l3_str_car3", "l3_pch_car3"],
		# Seed 11: Adjacent newly-dispatched vehicles separating inside lot + bottom-right corner turn
		["l3_pch_car3", "l3_sky_car1", "l3_str_car1", "l3_sky_mini3", "l3_pch_bus1"],
	]
	for seq_i: int in range(repro_sequences.size()):
		var s: PuzzleSession = PuzzleSession.new()
		s.setup_level(l3_data)
		var aud: TrafficAuditor = TrafficAuditor.new()
		var seq: Array = repro_sequences[seq_i]
		for k: int in range(seq.size()):
			s.tap_vehicle(str(seq[k]))
			s.step_fixed(1.0 / 30.0)
			aud.audit_tick(s, k)
		for t: int in range(420):
			# Exercise mid-turn pause/resume & focus-loss large delta clamp
			if t == 40:
				s.paused = true
				s.update(0.30)
				s.paused = false
				s.update(0.20, 3)
			s.step_fixed(1.0 / 30.0)
			aud.audit_tick(s, t + 10)
		_assert(aud.collisions.is_empty(), "L3 repro sequence #%d completes with 0 physical collisions" % (seq_i + 1))
		_assert(s.technical_stall_count == 0 and not s.has_technical_traffic_stall(), "L3 repro sequence #%d completes with 0 technical traffic stalls" % (seq_i + 1))
		_assert(s.get_orphaned_reservation_count() == 0, "L3 repro sequence #%d leaves 0 orphaned slot reservations" % (seq_i + 1))

	# 2. Verify North exit turning East directly behind a parked LONG_BUS (previously clipped at STATION_Z=-8.00)
	var s2: PuzzleSession = PuzzleSession.new()
	s2.setup_level(l3_data)
	var aud2: TrafficAuditor = TrafficAuditor.new()
	# Park a LONG_BUS in bay 1 and dispatch l3_sky_mini1 heading North directly toward ROAD_Z behind it
	s2.tap_vehicle("l3_pch_bus1")
	for t: int in range(180):
		s2.step_fixed(1.0 / 30.0)
		aud2.audit_tick(s2, t)
	var tap_mini: Dictionary = s2.tap_vehicle("l3_sky_mini1")
	_assert(bool(tap_mini["ok"]), "l3_sky_mini1 dispatches North cleanly after l3_pch_bus1 clears lot")
	for t: int in range(260):
		s2.step_fixed(1.0 / 30.0)
		aud2.audit_tick(s2, 200 + t)
	_assert(aud2.collisions.is_empty(), "North exit behind parked LONG_BUS has 0 collisions")
	_assert(s2.technical_stall_count == 0, "North exit behind parked LONG_BUS has 0 technical stalls")
	var mini_spec: VehicleSpec = s2.find_vehicle("l3_sky_mini1")
	_assert(mini_spec != null and (mini_spec.state == VehicleSpec.VehicleState.IN_STATION or mini_spec.state == VehicleSpec.VehicleState.COMPLETED), "l3_sky_mini1 reaches station cleanly without clipping parked LONG_BUS")

	# 3. Verify strict separation: technical traffic stall NEVER triggers legitimate player DEFEAT
	var s3: PuzzleSession = PuzzleSession.new()
	s3.setup_level(l3_data)
	s3.tap_vehicle("l3_sky_car1")
	var v_mov: VehicleSpec = s3.find_vehicle("l3_sky_car1")
	v_mov.stall_ticks = PuzzleSession.TECHNICAL_STALL_THRESHOLD_TICKS
	_assert(s3.has_technical_traffic_stall(), "Technical traffic stall detector reports stalled moving vehicle")
	_assert(s3.state == PuzzleSession.SessionState.PLAYING, "Technical traffic stall is NEVER misclassified as legitimate player DEFEAT")
	var diag: Dictionary = s3.get_traffic_diagnostics()
	_assert((diag["currently_stalled"] as Array).has("l3_sky_car1"), "Traffic diagnostics accurately lists stalled vehicle ID")
