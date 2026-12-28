class_name PuzzleSession
extends RefCounted

## Decoupled, deterministic playable puzzle engine (M2 + vertical slice of M3).
## Integrates:
## - Irregular 8-orientation parking lot with exact SAT swept-OBB blocking.
## - 5-slot collection station with atomic slot reservation (prevents double-tap races).
## - Multi-waypoint road transit (no teleportation; extraction begins ONLY upon station arrival).
## - Selective color sand extraction using M1 SandSimulation & SandCollector.
## - Exact Victory (0 particles remaining & exact conservation) and genuine Defeat (deadlock without false positives).

enum SessionState {
	PLAYING = 0,
	VICTORY = 1,
	DEFEAT = 2,
}

const STATION_SLOT_COUNT: int = 5
const ROAD_Z: float = -4.25
const STATION_Z: float = -5.65
const STATION_SLOT_XS: Array[float] = [-4.4, -2.2, 0.0, 2.2, 4.4]
const DEADLOCK_QUIET_TICKS: int = 12
const DEFAULT_COLLECTOR_FLOW: int = 10

var lot_bounds: Rect2 = Rect2(Vector2(-6.0, -2.9), Vector2(12.0, 9.0))
var exit_road_x: float = 10.5

var level_id: String = ""
var level_name: String = ""
var level_index: int = 0
var state: SessionState = SessionState.PLAYING

var sim: SandSimulation = null
var vehicles: Array[VehicleSpec] = []
var initial_total_particles: int = 0
var initial_by_color: Dictionary = {}

# 5 station slots: each dictionary stores reservation, occupant, and active collector
var slots: Array[Dictionary] = []

var moves_made: int = 0
var _quiet_deadlock_ticks: int = 0
var _last_events: Array[Dictionary] = []
var _sim_fixed_dt: float = 1.0 / 60.0
var _sim_accum: float = 0.0
var paused: bool = false


func setup_level(level_data: Dictionary) -> void:
	level_id = str(level_data.get("level_id", "lvl"))
	level_name = str(level_data.get("display_name", "Nivel"))
	level_index = int(level_data.get("level_index", 0))
	var grid_w: int = int(level_data.get("sim_width", 104))
	var grid_h: int = int(level_data.get("sim_height", 104))
	var seed_val: int = int(level_data.get("rng_seed", 2026200))
	var art_key: String = str(level_data.get("artwork_key", SandArtworkGenerator.ARTWORK_CUPCAKE))

	sim = SandSimulation.new(grid_w, grid_h, seed_val)
	sim.use_dirty_chunks = true
	SandArtworkGenerator.populate_by_key(sim, art_key, seed_val)

	initial_total_particles = sim.count_particles_exact()
	initial_by_color.clear()
	for cid: int in range(1, 7):
		initial_by_color[cid] = sim.count_color_exact(cid)

	vehicles.clear()
	var raw_vehicles: Array = level_data.get("vehicles", [])
	for entry: Dictionary in raw_vehicles:
		var sp: VehicleSpec = VehicleSpec.new(
			str(entry["id"]),
			int(entry["type"]) as VehicleSpec.VehicleType,
			int(entry["color"]),
			entry["pos"],
			entry["dir"],
			str(entry.get("name", "")),
			int(entry.get("capacity", 0))
		)
		sp.speed = float(entry.get("speed", 9.0))
		vehicles.append(sp)

	_compute_lot_bounds()
	_init_slots()
	state = SessionState.PLAYING
	moves_made = 0
	_quiet_deadlock_ticks = 0
	_sim_accum = 0.0
	paused = false
	_last_events.clear()


func _init_slots() -> void:
	slots.clear()
	for i: int in range(STATION_SLOT_COUNT):
		slots.append({
			"index": i,
			"world_pos": Vector2(STATION_SLOT_XS[i], STATION_Z),
			"reserved_by": "",
			"occupant_id": "",
			"collector": null,
		})
	sim.clear_collectors()


func get_slot_world_pos(slot_idx: int) -> Vector2:
	if slot_idx < 0 or slot_idx >= slots.size():
		return Vector2(0.0, STATION_Z)
	return slots[slot_idx]["world_pos"]


func get_reserved_slot_count() -> int:
	var n: int = 0
	for sl: Dictionary in slots:
		if str(sl["reserved_by"]) != "":
			n += 1
	return n


func get_occupied_slot_count() -> int:
	var n: int = 0
	for sl: Dictionary in slots:
		if str(sl["occupant_id"]) != "":
			n += 1
	return n


func find_vehicle(vehicle_id: String) -> VehicleSpec:
	for v: VehicleSpec in vehicles:
		if v.id == vehicle_id:
			return v
	return null


func _find_first_free_slot() -> int:
	for i: int in range(slots.size()):
		if str(slots[i]["reserved_by"]) == "":
			return i
	return -1


func tap_vehicle(vehicle_id: String) -> Dictionary:
	## Validates trajectory & atomically reserves one of the 5 station slots.
	## Never teleports and never allows two rapid taps to claim the same slot.
	if state != SessionState.PLAYING or paused:
		return {"ok": false, "reason": "not_playing"}

	var v: VehicleSpec = find_vehicle(vehicle_id)
	if v == null:
		return {"ok": false, "reason": "not_found"}
	if not v.is_parked():
		return {"ok": false, "reason": "not_parked"}

	# 1. Validate swept-OBB trajectory across the entire parking lot
	var check: Dictionary = VehicleBlocker.check_path(v, vehicles, 16.0, 0.08)
	if bool(check["blocked"]):
		_last_events.append({
			"type": "blocked",
			"vehicle_id": v.id,
			"blocker_id": str(check["blocker_id"]),
		})
		return {
			"ok": false,
			"reason": "blocked",
			"blocker_id": str(check["blocker_id"]),
		}

	# 2. Atomically reserve a free station slot (strict max 5 slots)
	var slot_idx: int = _find_first_free_slot()
	if slot_idx < 0:
		_last_events.append({"type": "station_full", "vehicle_id": v.id})
		return {"ok": false, "reason": "station_full"}

	slots[slot_idx]["reserved_by"] = v.id
	v.assigned_slot = slot_idx
	v.state = VehicleSpec.VehicleState.EXITING_LOT
	v.waypoints = _build_route_to_slot(v, slot_idx)
	v.waypoint_index = 0
	moves_made += 1
	_quiet_deadlock_ticks = 0

	_last_events.append({
		"type": "dispatched",
		"vehicle_id": v.id,
		"slot": slot_idx,
	})
	return {
		"ok": true,
		"reason": "dispatched",
		"slot": slot_idx,
	}


func _compute_lot_bounds() -> void:
	var min_x: float = -5.2
	var max_x: float = 5.2
	var min_z: float = -2.8
	var max_z: float = 4.6
	for v: VehicleSpec in vehicles:
		for c: Vector2 in v.get_corners_2d(0.2):
			min_x = minf(min_x, c.x)
			max_x = maxf(max_x, c.x)
			min_z = minf(min_z, c.y)
			max_z = maxf(max_z, c.y)
	lot_bounds = Rect2(
		Vector2(min_x - 0.5, minf(-2.8, min_z - 0.4)),
		Vector2((max_x - min_x) + 1.0, (max_z - minf(-2.8, min_z - 0.4)) + 0.9)
	)
	exit_road_x = maxf(8.6, lot_bounds.position.x + lot_bounds.size.x + 2.5)


func _build_route_to_slot(v: VehicleSpec, slot_idx: int) -> Array[Vector2]:
	## Builds a smooth, visible non-teleporting route:
	## 1) Exit parking lot strictly along arrow direction to perimeter road.
	## 2) Follow perimeter road cleanly to the station's horizontal lane (ROAD_Z).
	## 3) Pull straight into the reserved station bay facing the sand frame.
	var route: Array[Vector2] = []
	var exit_pt: Vector2 = _compute_lot_exit_point(v.position, v.direction)
	route.append(exit_pt)

	var slot_pos: Vector2 = get_slot_world_pos(slot_idx)
	var perim_left: float = lot_bounds.position.x - 0.85
	var perim_right: float = lot_bounds.position.x + lot_bounds.size.x + 0.85
	var perim_bottom: float = lot_bounds.position.y + lot_bounds.size.y + 0.75

	if exit_pt.y > ROAD_Z + 0.3:
		if exit_pt.y >= perim_bottom - 0.2:
			var side_x: float = perim_left if exit_pt.x < 0.0 else perim_right
			route.append(Vector2(side_x, exit_pt.y))
			route.append(Vector2(side_x, ROAD_Z))
		else:
			route.append(Vector2(exit_pt.x, ROAD_Z))

	route.append(Vector2(slot_pos.x, ROAD_Z))
	route.append(slot_pos)
	return route


func _compute_lot_exit_point(start: Vector2, dir: Vector2) -> Vector2:
	var d: Vector2 = dir.normalized()
	var x_min: float = lot_bounds.position.x - 0.85
	var x_max: float = lot_bounds.position.x + lot_bounds.size.x + 0.85
	var z_min: float = ROAD_Z
	var z_max: float = lot_bounds.position.y + lot_bounds.size.y + 0.75

	var t_best: float = INF
	if absf(d.x) > 0.0001:
		var tx: float = (x_max - start.x) / d.x if d.x > 0.0 else (x_min - start.x) / d.x
		if tx > 0.0 and tx < t_best:
			t_best = tx
	if absf(d.y) > 0.0001:
		var tz: float = (z_max - start.y) / d.y if d.y > 0.0 else (z_min - start.y) / d.y
		if tz > 0.0 and tz < t_best:
			t_best = tz
	if t_best == INF:
		t_best = 4.0
	return start + d * t_best


func _activate_station_collector(v: VehicleSpec) -> void:
	var slot_idx: int = v.assigned_slot
	if slot_idx < 0 or slot_idx >= slots.size():
		return
	slots[slot_idx]["occupant_id"] = v.id

	# Preferred X aligns visually with bay #1..#5 while scanning the full corner-free bottom floor
	var inner_lo: int = 2
	var inner_hi: int = sim.width - 3
	var inner_w: float = float(inner_hi - inner_lo)
	var pref_x: int = inner_lo + int(round(((float(slot_idx) + 0.5) / float(STATION_SLOT_COUNT)) * inner_w))

	var col: SandCollector = SandCollector.new(
		v.id,
		v.color_id,
		v.get_capacity(),
		DEFAULT_COLLECTOR_FLOW,
		inner_lo,
		inner_hi,
		sim.height - 3,
		pref_x
	)
	col.active = true
	slots[slot_idx]["collector"] = col
	_sync_sim_collectors()
	_last_events.append({
		"type": "arrived_station",
		"vehicle_id": v.id,
		"slot": slot_idx,
	})


func _sync_sim_collectors() -> void:
	var active_list: Array[SandCollector] = []
	for sl: Dictionary in slots:
		var col: SandCollector = sl["collector"]
		if col != null:
			active_list.append(col)
	sim.set_collectors(active_list)


func _start_vehicle_departure(v: VehicleSpec) -> void:
	var slot_idx: int = v.assigned_slot
	if slot_idx >= 0 and slot_idx < slots.size():
		var col: SandCollector = slots[slot_idx]["collector"]
		if col != null:
			col.active = false
		slots[slot_idx]["collector"] = null
		slots[slot_idx]["occupant_id"] = ""
		slots[slot_idx]["reserved_by"] = ""
		_sync_sim_collectors()

	v.state = VehicleSpec.VehicleState.DEPARTING_STATION
	v.waypoints = [
		Vector2(v.position.x, ROAD_Z),
		Vector2(exit_road_x, ROAD_Z),
	]
	v.waypoint_index = 0
	_quiet_deadlock_ticks = 0
	_last_events.append({
		"type": "vehicle_full_departing",
		"vehicle_id": v.id,
		"slot": slot_idx,
	})


func consume_events() -> Array[Dictionary]:
	var copy: Array[Dictionary] = _last_events.duplicate()
	_last_events.clear()
	return copy


func update(delta: float, max_sim_steps: int = 3) -> void:
	if paused or state != SessionState.PLAYING or delta <= 0.0:
		return

	# 1. Advance smooth vehicle movement along waypoints
	_update_vehicle_transits(delta)

	# 2. Fixed-timestep granular simulation + selective station extraction
	_sim_accum += delta
	var max_accum: float = _sim_fixed_dt * float(maxi(1, max_sim_steps))
	if _sim_accum > max_accum:
		_sim_accum = max_accum
	var steps: int = 0
	while _sim_accum >= _sim_fixed_dt and steps < max_sim_steps:
		_sim_accum -= _sim_fixed_dt
		step_logic_tick()
		steps += 1


func step_fixed(dt: float = 1.0 / 60.0) -> void:
	## Deterministic single-tick update for headless verification and unit tests.
	if paused or state != SessionState.PLAYING:
		return
	_update_vehicle_transits(dt)
	step_logic_tick()


func _update_vehicle_transits(delta: float) -> void:
	for v: VehicleSpec in vehicles:
		if v.state == VehicleSpec.VehicleState.EXITING_LOT or v.state == VehicleSpec.VehicleState.TRAVELING_TO_SLOT or v.state == VehicleSpec.VehicleState.DEPARTING_STATION:
			var move_budget: float = v.speed * delta
			while move_budget > 0.0001 and v.waypoint_index < v.waypoints.size():
				var target: Vector2 = v.waypoints[v.waypoint_index]
				var to_target: Vector2 = target - v.position
				var dist: float = to_target.length()
				if dist <= 0.001:
					v.position = target
					v.waypoint_index += 1
					if v.state == VehicleSpec.VehicleState.EXITING_LOT and v.waypoint_index == 1:
						v.state = VehicleSpec.VehicleState.TRAVELING_TO_SLOT
					continue
				v.direction = to_target / dist
				if move_budget >= dist:
					v.position = target
					move_budget -= dist
					v.waypoint_index += 1
					if v.state == VehicleSpec.VehicleState.EXITING_LOT and v.waypoint_index == 1:
						v.state = VehicleSpec.VehicleState.TRAVELING_TO_SLOT
				else:
					v.position += v.direction * move_budget
					move_budget = 0.0

			if v.waypoint_index >= v.waypoints.size():
				if v.state == VehicleSpec.VehicleState.EXITING_LOT or v.state == VehicleSpec.VehicleState.TRAVELING_TO_SLOT:
					v.state = VehicleSpec.VehicleState.IN_STATION
					v.direction = VehicleSpec.DIR_N
					_activate_station_collector(v)
				elif v.state == VehicleSpec.VehicleState.DEPARTING_STATION:
					v.state = VehicleSpec.VehicleState.COMPLETED
					v.exited = true


func step_logic_tick() -> void:
	if state != SessionState.PLAYING:
		return

	sim.step()

	# Sync collected sand counts from collectors back to station vehicles & depart full vehicles
	var any_collecting: bool = false
	for sl: Dictionary in slots:
		var col: SandCollector = sl["collector"]
		if col == null:
			continue
		var v: VehicleSpec = find_vehicle(col.collector_id)
		if v != null:
			v.collected_sand = col.collected_count
			if col.state == SandCollector.CollectorState.COLLECTING:
				any_collecting = true
			if col.is_full():
				_start_vehicle_departure(v)
				any_collecting = true

	# Check exact Victory (all grains collected, exact conservation)
	if sim.total_particles == 0 and sim.total_collected_particles == initial_total_particles:
		# Allow any remaining station vehicles with 0 left of their color to finish cleanly -> instant victory!
		state = SessionState.VICTORY
		_last_events.append({"type": "victory"})
		return

	# Check genuine Defeat (NEVER premature while vehicles are moving, collecting, or sand is falling!)
	if _has_vehicle_in_transit() or any_collecting or sim.active_particles > 0 or sim.active_chunks > 0:
		_quiet_deadlock_ticks = 0
		return

	var station_full: bool = get_reserved_slot_count() >= STATION_SLOT_COUNT
	var has_legal_lot_move: bool = (not station_full) and _has_any_unblocked_parked_vehicle()

	if not has_legal_lot_move:
		# Also ensure if sim is still on hold_until_extraction with parked free moves, we wouldn't be here;
		# if 0 legal moves exist AND 0 active extraction AND sand is settled -> genuine deadlock!
		_quiet_deadlock_ticks += 1
		if _quiet_deadlock_ticks >= DEADLOCK_QUIET_TICKS:
			state = SessionState.DEFEAT
			_last_events.append({"type": "defeat", "reason": "deadlock"})
	else:
		_quiet_deadlock_ticks = 0


func _has_vehicle_in_transit() -> bool:
	for v: VehicleSpec in vehicles:
		if v.state == VehicleSpec.VehicleState.EXITING_LOT or v.state == VehicleSpec.VehicleState.TRAVELING_TO_SLOT or v.state == VehicleSpec.VehicleState.DEPARTING_STATION:
			return true
	return false


func _has_any_unblocked_parked_vehicle() -> bool:
	for v: VehicleSpec in vehicles:
		if v.is_parked():
			if VehicleBlocker.can_exit(v, vehicles, 16.0, 0.08):
				return true
	return false


func get_progress_ratio() -> float:
	if initial_total_particles <= 0:
		return 1.0
	return clampf(float(sim.total_collected_particles) / float(initial_total_particles), 0.0, 1.0)
