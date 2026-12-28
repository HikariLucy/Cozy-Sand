class_name PuzzleSession
extends RefCounted

## Decoupled, deterministic playable puzzle engine (M3 Traffic-Safe Refinement).
## Integrates:
## - Irregular 8-orientation parking lot with exact SAT swept-OBB blocking.
## - Drive-through 5-slot collection station sized strictly for LONG_BUS (L=3.72, W=1.20):
##   - DEPART_ROAD_Z (-11.20): one-way Eastbound departure boulevard (0.74 air gap ahead of parked LONG_BUS).
##   - STATION_Z (-8.00): 5 bays spaced 2.60 apart (1.40 lateral clearance between adjacent LONG_BUSes).
##   - ROAD_Z (-4.60): one-way Eastbound arrival boardwalk (0.94 straight / 0.20 turning gap behind parked LONG_BUS).
##   - Perimeter arrival ring offset 2.15 outside lot_bounds (> LONG_BUS turning circumradius 1.954).
## - 4 distinct slot states: AVAILABLE, RESERVED, OCCUPIED, RELEASING (slot released ONLY after physical exit!).
## - Continuous OBB-verified transit with smooth acceleration, braking, rounded turns, and priority yielding
##   eliminating vehicle overlaps, clipping, and traffic deadlocks.

enum SessionState {
	PLAYING = 0,
	VICTORY = 1,
	DEFEAT = 2,
}

enum SlotState {
	AVAILABLE = 0,
	RESERVED = 1,
	OCCUPIED = 2,
	RELEASING = 3,
}

const STATION_SLOT_COUNT: int = 5
const DEPART_ROAD_Z: float = -11.20
const STATION_Z: float = -8.00
const ROAD_Z: float = -4.60
const STATION_SLOT_XS: Array[float] = [-5.2, -2.6, 0.0, 2.6, 5.2]
const PERIM_OFFSET: float = 2.15
const TURN_RADIUS: float = 1.25
const TRAFFIC_SAFETY_PAD: float = 0.24
const MERGE_SAFETY_PAD: float = 0.34
const MAX_SUBSTEP_DIST: float = 0.16
const ACCEL_RATE: float = 34.0
const DECEL_RATE: float = 52.0
const DEADLOCK_QUIET_TICKS: int = 12
const DEFAULT_COLLECTOR_FLOW: int = 10

var lot_bounds: Rect2 = Rect2(Vector2(-6.0, -2.9), Vector2(12.0, 9.0))
var exit_road_x: float = 12.5

var level_id: String = ""
var level_name: String = ""
var level_index: int = 0
var state: SessionState = SessionState.PLAYING

var sim: SandSimulation = null
var vehicles: Array[VehicleSpec] = []
var initial_total_particles: int = 0
var initial_by_color: Dictionary = {}

# 5 station slots: explicit SlotState (AVAILABLE / RESERVED / OCCUPIED / RELEASING)
var slots: Array[Dictionary] = []

var moves_made: int = 0
var _quiet_deadlock_ticks: int = 0
var _last_events: Array[Dictionary] = []
var _sim_fixed_dt: float = 1.0 / 60.0
var _sim_accum: float = 0.0
var paused: bool = false
var last_traffic_time_ms: float = 0.0


func setup_level(level_data: Dictionary) -> void:
	level_id = str(level_data.get("level_id", "lvl"))
	level_name = str(level_data.get("display_name", "Nivel"))
	level_index = int(level_data.get("level_index", 0))
	var grid_w: int = int(level_data.get("sim_width", 96))
	var grid_h: int = int(level_data.get("sim_height", 96))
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
		sp.speed = float(entry.get("speed", 11.5))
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
			"state": SlotState.AVAILABLE,
			"reserved_by": "",
			"occupant_id": "",
			"releasing_by": "",
			"collector": null,
		})
	sim.clear_collectors()


func get_slot_world_pos(slot_idx: int) -> Vector2:
	if slot_idx < 0 or slot_idx >= slots.size():
		return Vector2(0.0, STATION_Z)
	return slots[slot_idx]["world_pos"]


func get_slot_state(slot_idx: int) -> SlotState:
	if slot_idx < 0 or slot_idx >= slots.size():
		return SlotState.AVAILABLE
	return int(slots[slot_idx]["state"]) as SlotState


func get_reserved_slot_count() -> int:
	## Count of slots currently unavailable (RESERVED, OCCUPIED, or RELEASING).
	var n: int = 0
	for sl: Dictionary in slots:
		if int(sl["state"]) != SlotState.AVAILABLE:
			n += 1
	return n


func get_occupied_slot_count() -> int:
	var n: int = 0
	for sl: Dictionary in slots:
		if int(sl["state"]) == SlotState.OCCUPIED:
			n += 1
	return n


func get_releasing_slot_count() -> int:
	var n: int = 0
	for sl: Dictionary in slots:
		if int(sl["state"]) == SlotState.RELEASING:
			n += 1
	return n


func find_vehicle(vehicle_id: String) -> VehicleSpec:
	for v: VehicleSpec in vehicles:
		if v.id == vehicle_id:
			return v
	return null


func _find_best_available_slot(exit_pt: Vector2) -> int:
	## Only assigns strictly AVAILABLE slots (never RESERVED, OCCUPIED, or RELEASING).
	## Prefers the closest available slot ahead on the Eastbound ROAD_Z so vehicles take crisp short paths.
	if exit_pt.y <= ROAD_Z + 0.35:
		var best_ahead: int = -1
		for i: int in range(slots.size()):
			if int(slots[i]["state"]) == SlotState.AVAILABLE and STATION_SLOT_XS[i] >= exit_pt.x - 0.15:
				best_ahead = i
				break
		if best_ahead >= 0:
			return best_ahead
	for i: int in range(slots.size()):
		if int(slots[i]["state"]) == SlotState.AVAILABLE:
			return i
	return -1


func tap_vehicle(vehicle_id: String) -> Dictionary:
	## Validates trajectory & atomically reserves one strictly AVAILABLE station slot.
	## Never teleports, never double-books a slot, and never assigns a slot still RELEASING.
	if state != SessionState.PLAYING or paused:
		return {"ok": false, "reason": "not_playing"}

	var v: VehicleSpec = find_vehicle(vehicle_id)
	if v == null:
		return {"ok": false, "reason": "not_found"}
	if not v.is_parked():
		return {"ok": false, "reason": "not_parked"}

	# 1. Validate swept-OBB trajectory across the entire parking lot
	var check: Dictionary = VehicleBlocker.check_path(v, vehicles, 18.0, 0.08)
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

	# 2. Atomically reserve a strictly AVAILABLE station slot (max 5 slots)
	var exit_pt: Vector2 = _compute_lot_exit_point(v.position, v.direction)
	var slot_idx: int = _find_best_available_slot(exit_pt)
	if slot_idx < 0:
		_last_events.append({"type": "station_full", "vehicle_id": v.id})
		return {"ok": false, "reason": "station_full"}

	slots[slot_idx]["state"] = SlotState.RESERVED
	slots[slot_idx]["reserved_by"] = v.id
	v.assigned_slot = slot_idx
	v.state = VehicleSpec.VehicleState.EXITING_LOT
	v.current_speed = 2.0
	v.is_waiting_traffic = false
	_build_route_to_slot(v, slot_idx, exit_pt)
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
	var perim_right: float = maxf(STATION_SLOT_XS[STATION_SLOT_COUNT - 1] + 3.2, lot_bounds.position.x + lot_bounds.size.x + PERIM_OFFSET)
	exit_road_x = perim_right + 4.8


func get_perimeter_rect() -> Rect2:
	var left: float = minf(STATION_SLOT_XS[0] - 3.2, lot_bounds.position.x - PERIM_OFFSET)
	var right: float = maxf(STATION_SLOT_XS[STATION_SLOT_COUNT - 1] + 3.2, lot_bounds.position.x + lot_bounds.size.x + PERIM_OFFSET)
	var top: float = ROAD_Z
	var bottom: float = lot_bounds.position.y + lot_bounds.size.y + PERIM_OFFSET
	return Rect2(Vector2(left, top), Vector2(right - left, bottom - top))


func _build_route_to_slot(v: VehicleSpec, slot_idx: int, exit_pt: Vector2) -> void:
	## Builds a smooth, rounded-corner clockwise one-way loop route:
	## - perim_right: Southbound (+Z)
	## - perim_bottom: Westbound (-X)
	## - perim_left: Northbound (-Z)
	## - ROAD_Z (-4.20): Eastbound (+X) -> smooth 90 deg turn North into Bay (STATION_Z = -7.20)
	## Because EVERY perimeter road is strictly one-way, head-on deadlocks are mathematically impossible.
	var perim: Rect2 = get_perimeter_rect()
	var p_left: float = perim.position.x
	var p_right: float = perim.position.x + perim.size.x
	var p_bottom: float = perim.position.y + perim.size.y
	var slot_pos: Vector2 = get_slot_world_pos(slot_idx)

	var raw_pts: Array[Vector2] = [v.position, exit_pt]

	var on_top: bool = absf(exit_pt.y - ROAD_Z) <= 0.15
	var on_left: bool = absf(exit_pt.x - p_left) <= 0.15
	var on_right: bool = absf(exit_pt.x - p_right) <= 0.15
	var on_bottom: bool = absf(exit_pt.y - p_bottom) <= 0.15

	if on_top:
		if exit_pt.x <= slot_pos.x + 0.10:
			# Direct Eastbound glide along ROAD_Z straight into bay!
			if absf(exit_pt.x - slot_pos.x) > 0.15:
				raw_pts.append(Vector2(slot_pos.x, ROAD_Z))
		else:
			# Bay is to the West: follow clockwise one-way ring cleanly (no counterflow!)
			raw_pts.append(Vector2(p_right, ROAD_Z))
			raw_pts.append(Vector2(p_right, p_bottom))
			raw_pts.append(Vector2(p_left, p_bottom))
			raw_pts.append(Vector2(p_left, ROAD_Z))
			raw_pts.append(Vector2(slot_pos.x, ROAD_Z))
	elif on_left:
		raw_pts.append(Vector2(p_left, ROAD_Z))
		raw_pts.append(Vector2(slot_pos.x, ROAD_Z))
	elif on_bottom:
		raw_pts.append(Vector2(p_left, p_bottom))
		raw_pts.append(Vector2(p_left, ROAD_Z))
		raw_pts.append(Vector2(slot_pos.x, ROAD_Z))
	elif on_right:
		raw_pts.append(Vector2(p_right, p_bottom))
		raw_pts.append(Vector2(p_left, p_bottom))
		raw_pts.append(Vector2(p_left, ROAD_Z))
		raw_pts.append(Vector2(slot_pos.x, ROAD_Z))
	else:
		raw_pts.append(Vector2(p_left, ROAD_Z))
		raw_pts.append(Vector2(slot_pos.x, ROAD_Z))

	raw_pts.append(slot_pos)

	var smoothed: Array[Vector2] = _smooth_polyline_corners(raw_pts, TURN_RADIUS)
	v.waypoints = smoothed
	# Store exact merge entry point for clean merge-box reservation before entering perimeter road
	v.lot_exit_waypoint_index = 1
	for k: int in range(smoothed.size()):
		if smoothed[k].distance_to(exit_pt) <= TURN_RADIUS + 0.45:
			v.lot_exit_waypoint_index = maxi(1, k + 1)
			break


func _smooth_polyline_corners(pts: Array[Vector2], radius: float) -> Array[Vector2]:
	## Converts sharp polyline corners into smooth 4-segment circular arcs so long buses rotate
	## continuously without sudden 90-degree heading snaps or swept corner clipping.
	var cleaned: Array[Vector2] = []
	for p: Vector2 in pts:
		if cleaned.is_empty() or cleaned[cleaned.size() - 1].distance_to(p) > 0.08:
			cleaned.append(p)
	if cleaned.size() <= 2:
		var out_simple: Array[Vector2] = []
		for i: int in range(1, cleaned.size()):
			out_simple.append(cleaned[i])
		return out_simple

	var result: Array[Vector2] = []
	for i: int in range(1, cleaned.size() - 1):
		var prev_p: Vector2 = cleaned[i - 1]
		var curr_p: Vector2 = cleaned[i]
		var next_p: Vector2 = cleaned[i + 1]
		var in_v: Vector2 = curr_p - prev_p
		var out_v: Vector2 = next_p - curr_p
		var in_len: float = in_v.length()
		var out_len: float = out_v.length()
		if in_len < 0.05 or out_len < 0.05:
			continue
		var d_in: Vector2 = in_v / in_len
		var d_out: Vector2 = out_v / out_len
		if d_in.dot(d_out) > 0.985:
			result.append(curr_p)
			continue

		var r: float = minf(radius, minf(in_len * 0.42, out_len * 0.42))
		var p_start: Vector2 = curr_p - d_in * r
		var p_end: Vector2 = curr_p + d_out * r
		# Quadratic Bezier arc approximation (4 smooth points per corner)
		for s: int in range(5):
			var t: float = float(s) / 4.0
			var inv: float = 1.0 - t
			var q: Vector2 = (inv * inv) * p_start + (2.0 * inv * t) * curr_p + (t * t) * p_end
			if result.is_empty() or result[result.size() - 1].distance_to(q) > 0.05:
				result.append(q)

	var last_pt: Vector2 = cleaned[cleaned.size() - 1]
	if result.is_empty() or result[result.size() - 1].distance_to(last_pt) > 0.05:
		result.append(last_pt)
	return result


func _compute_lot_exit_point(start: Vector2, dir: Vector2) -> Vector2:
	var d: Vector2 = dir.normalized()
	var perim: Rect2 = get_perimeter_rect()
	var x_min: float = perim.position.x
	var x_max: float = perim.position.x + perim.size.x
	var z_min: float = perim.position.y
	var z_max: float = perim.position.y + perim.size.y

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
	slots[slot_idx]["state"] = SlotState.OCCUPIED
	slots[slot_idx]["occupant_id"] = v.id
	slots[slot_idx]["reserved_by"] = v.id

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
	## Transitions slot OCCUPIED -> RELEASING.
	## CRITICAL M3 RULE: Slot is NOT marked AVAILABLE until v physically exits the bay onto DEPART_ROAD_Z!
	var slot_idx: int = v.assigned_slot
	if slot_idx >= 0 and slot_idx < slots.size():
		var col: SandCollector = slots[slot_idx]["collector"]
		if col != null:
			col.active = false
		slots[slot_idx]["collector"] = null
		slots[slot_idx]["occupant_id"] = ""
		slots[slot_idx]["reserved_by"] = ""
		slots[slot_idx]["releasing_by"] = v.id
		slots[slot_idx]["state"] = SlotState.RELEASING
		_sync_sim_collectors()

	v.state = VehicleSpec.VehicleState.DEPARTING_STATION
	v.current_speed = 2.0
	v.is_waiting_traffic = false
	# Drive-through forward exit: pull straight North out of bay onto DEPART_ROAD_Z, then turn East off-screen!
	var dep_raw: Array[Vector2] = [
		v.position,
		Vector2(v.position.x, DEPART_ROAD_Z),
		Vector2(exit_road_x, DEPART_ROAD_Z),
	]
	v.waypoints = _smooth_polyline_corners(dep_raw, TURN_RADIUS)
	v.waypoint_index = 0
	_quiet_deadlock_ticks = 0
	_last_events.append({
		"type": "vehicle_full_departing",
		"vehicle_id": v.id,
		"slot": slot_idx,
	})


func _check_releasing_slots_physical_clearance() -> void:
	## Promotes a slot from RELEASING -> AVAILABLE ONLY once its departing vehicle's entire OBB
	## has physically cleared the bay footprint (front/rear clear of STATION_Z bay zone).
	for i: int in range(slots.size()):
		var sl: Dictionary = slots[i]
		if int(sl["state"]) != SlotState.RELEASING:
			continue
		var dep_id: String = str(sl["releasing_by"])
		var dv: VehicleSpec = find_vehicle(dep_id)
		var cleared: bool = false
		if dv == null or not dv.is_active_in_world():
			cleared = true
		else:
			# Verify departing vehicle's southernmost OBB corner is completely North of the bay zone
			# OR its westernmost OBB corner is completely East of bay i's footprint!
			var bay_x: float = STATION_SLOT_XS[i]
			var bay_north_edge: float = STATION_Z - 1.90
			var bay_east_edge: float = bay_x + 1.05
			var corners: Array[Vector2] = dv.get_corners_2d(0.10)
			var max_z: float = -INF
			var min_x: float = INF
			for c: Vector2 in corners:
				if c.y > max_z:
					max_z = c.y
				if c.x < min_x:
					min_x = c.x
			if max_z <= bay_north_edge or min_x >= bay_east_edge:
				cleared = true

		if cleared:
			sl["state"] = SlotState.AVAILABLE
			sl["releasing_by"] = ""
			sl["reserved_by"] = ""
			sl["occupant_id"] = ""
			_last_events.append({
				"type": "slot_released",
				"slot": i,
				"vehicle_id": dep_id,
			})


func consume_events() -> Array[Dictionary]:
	var copy: Array[Dictionary] = _last_events.duplicate()
	_last_events.clear()
	return copy


func update(delta: float, max_sim_steps: int = 3) -> void:
	if paused or state != SessionState.PLAYING or delta <= 0.0:
		return

	var t_tr: int = Time.get_ticks_usec()
	_update_vehicle_transits(delta)
	_check_releasing_slots_physical_clearance()
	last_traffic_time_ms = float(Time.get_ticks_usec() - t_tr) / 1000.0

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
	var t_tr: int = Time.get_ticks_usec()
	_update_vehicle_transits(dt)
	_check_releasing_slots_physical_clearance()
	last_traffic_time_ms = float(Time.get_ticks_usec() - t_tr) / 1000.0
	step_logic_tick()


func _priority_key(v: VehicleSpec) -> float:
	## Strict downstream traffic priority prevents circular waits:
	## 1) DEPARTING_STATION (easternmost first — always clears departure boulevard!)
	## 2) TRAVELING_TO_SLOT (shortest remaining path distance first — physically ahead moves first!)
	## 3) EXITING_LOT (merges onto perimeter road cleanly when merge zone is clear!)
	match v.state:
		VehicleSpec.VehicleState.DEPARTING_STATION:
			# Vehicles already committed onto DEPART_ROAD_Z ALWAYS outrank vehicles still inside a bay!
			var bay_hold_z: float = DEPART_ROAD_Z + 0.90 + v.get_length() * 0.5
			if v.position.y < bay_hold_z:
				return 0.0 - v.position.x * 0.05
			return 50.0 - v.position.x * 0.05
		VehicleSpec.VehicleState.TRAVELING_TO_SLOT:
			return 100.0 + _remaining_path_distance(v)
		VehicleSpec.VehicleState.EXITING_LOT:
			return 500.0 + _remaining_path_distance(v)
		_:
			return 900.0


func _is_vehicle_turning(v: VehicleSpec) -> bool:
	if v.state != VehicleSpec.VehicleState.TRAVELING_TO_SLOT and v.state != VehicleSpec.VehicleState.DEPARTING_STATION:
		return false
	if v.waypoint_index + 1 >= v.waypoints.size():
		return false
	var d0: Vector2 = (v.waypoints[v.waypoint_index] - v.position).normalized()
	var d1: Vector2 = (v.waypoints[v.waypoint_index + 1] - v.waypoints[v.waypoint_index]).normalized()
	if d0.length_squared() < 0.01 or d1.length_squared() < 0.01:
		return false
	return d0.dot(d1) < 0.985


func _is_merge_box_blocked(v: VehicleSpec, merge_pt: Vector2, is_departure_merge: bool) -> bool:
	## Holds a merging vehicle strictly BEFORE the road lane if any higher-priority road vehicle
	## is occupying or about to cross the merge box — preventing T-junction nose-in deadlocks!
	for other: VehicleSpec in vehicles:
		if other == v or not other.is_active_in_world():
			continue
		if is_departure_merge:
			if other.state != VehicleSpec.VehicleState.DEPARTING_STATION:
				continue
			# Yield to any departing vehicle already on DEPART_ROAD_Z passing in front of our bay
			if absf(other.position.y - DEPART_ROAD_Z) <= 1.25:
				var dx: float = other.position.x - merge_pt.x
				if dx > -(other.get_length() * 0.5 + v.get_width() * 0.5 + 2.4) and dx < (other.get_length() * 0.5 + v.get_width() * 0.5 + 1.2):
					return true
		else:
			if other.state != VehicleSpec.VehicleState.TRAVELING_TO_SLOT:
				continue
			var clear_r: float = v.get_turning_radius() + other.get_turning_radius() + 1.35
			if other.position.distance_to(merge_pt) < clear_r:
				return true
			# Also check if other is moving directly toward merge_pt within braking + merge-entry distance
			var to_merge: Vector2 = merge_pt - other.position
			var dist_m: float = to_merge.length()
			if dist_m < clear_r + 5.2 and dist_m > 0.01 and (to_merge / dist_m).dot(other.direction) > 0.60:
				return true
	return false


var _frame_active_vehicles: Array[VehicleSpec] = []
var _frame_prio_map: Dictionary = {}


func _would_collide_in_traffic(v: VehicleSpec, cand_pos: Vector2, cand_dir: Vector2, safety_pad: float, my_prio: float) -> bool:
	var v_turn_r: float = v.get_turning_radius()
	var v_half_l: float = v.get_length() * 0.5
	var cand_dist_step: float = v.position.distance_to(cand_pos)
	for other: VehicleSpec in _frame_active_vehicles:
		if other == v:
			continue
		var other_turn_r: float = other.get_turning_radius()
		# Fast inline bounding-circle rejection avoids GDScript function-call overhead for distant vehicles
		var max_r: float = v_turn_r + other_turn_r + safety_pad + cand_dist_step + 0.90
		var dx: float = cand_pos.x - other.position.x
		var dz: float = cand_pos.y - other.position.y
		if dx * dx + dz * dz > max_r * max_r:
			continue

		# Parked vehicles inside the lot use margin matching VehicleBlocker.check_path (-0.06)
		# so any vehicle cleared by check_path exits cleanly without grazing false positives.
		var eff_pad: float = -0.06 if other.state == VehicleSpec.VehicleState.PARKED else safety_pad
		if other.state != VehicleSpec.VehicleState.PARKED:
			var rel_other: Vector2 = other.position - v.position
			if rel_other.dot(cand_dir) < -0.25 and (dx * dx + dz * dz) > v.position.distance_squared_to(other.position):
				eff_pad = 0.02
		if VehicleBlocker.swept_step_collides(v, v.position, cand_pos, v.direction, cand_dir, other, eff_pad):
			return true

		# One-way following & corner tail-swing clearance (for BOTH arrival ring and departure boulevard!):
		# A trailing vehicle stays cleanly outside a higher-priority vehicle's turning envelope
		# so the front vehicle NEVER gets its rear bumper pinned while rotating 90 degrees!
		if v.state == other.state and (v.state == VehicleSpec.VehicleState.TRAVELING_TO_SLOT or v.state == VehicleSpec.VehicleState.DEPARTING_STATION):
			var other_prio: float = float(_frame_prio_map.get(other.id, 999.0))
			if other_prio < my_prio:
				var to_other: Vector2 = other.position - v.position
				var dist_now: float = to_other.length()
				if dist_now > 0.01 and (to_other / dist_now).dot(cand_dir) > 0.40:
					var keepout: float = (other_turn_r + v_half_l + 0.65) if _is_vehicle_turning(other) else (other.get_length() * 0.5 + v_half_l + 0.55)
					var cand_d: float = sqrt(dx * dx + dz * dz)
					if cand_d < keepout and cand_d < dist_now:
						return true
	return false


func _update_vehicle_transits(delta: float) -> void:
	_frame_active_vehicles.clear()
	_frame_prio_map.clear()
	var movers: Array[VehicleSpec] = []
	for v: VehicleSpec in vehicles:
		if not v.is_active_in_world():
			continue
		_frame_active_vehicles.append(v)
		if v.state == VehicleSpec.VehicleState.EXITING_LOT or v.state == VehicleSpec.VehicleState.TRAVELING_TO_SLOT or v.state == VehicleSpec.VehicleState.DEPARTING_STATION:
			movers.append(v)
			_frame_prio_map[v.id] = _priority_key(v)

	if movers.is_empty():
		return

	# Sort movers by precomputed downstream priority
	movers.sort_custom(func(a: VehicleSpec, b: VehicleSpec) -> bool:
		return float(_frame_prio_map[a.id]) < float(_frame_prio_map[b.id])
	)

	for v: VehicleSpec in movers:
		_advance_single_vehicle_safely(v, delta, float(_frame_prio_map[v.id]))


func _advance_single_vehicle_safely(v: VehicleSpec, delta: float, my_prio: float) -> void:
	# Smooth acceleration toward target speed; gentle deceleration near final bay stop
	var target_spd: float = v.speed
	var dist_to_end: float = _remaining_path_distance(v)
	if v.state == VehicleSpec.VehicleState.TRAVELING_TO_SLOT and dist_to_end < 1.8:
		target_spd = lerpf(2.8, v.speed, clampf(dist_to_end / 1.8, 0.0, 1.0))

	if not v.is_waiting_traffic:
		v.current_speed = minf(target_spd, v.current_speed + ACCEL_RATE * delta)
	else:
		# Probe with gentle creep speed when waiting to see if road ahead cleared
		v.current_speed = maxf(2.6, v.current_speed - DECEL_RATE * delta)

	var move_budget: float = v.current_speed * delta
	var blocked_now: bool = false

	while move_budget > 0.0001 and v.waypoint_index < v.waypoints.size():
		var target: Vector2 = v.waypoints[v.waypoint_index]
		var to_target: Vector2 = target - v.position
		var dist: float = to_target.length()
		if dist <= 0.002:
			v.position = target
			v.waypoint_index += 1
			if v.state == VehicleSpec.VehicleState.EXITING_LOT and v.waypoint_index >= v.lot_exit_waypoint_index:
				v.state = VehicleSpec.VehicleState.TRAVELING_TO_SLOT
			continue

		var step_len: float = minf(move_budget, minf(dist, MAX_SUBSTEP_DIST))
		var cand_dir: Vector2 = to_target / dist
		var cand_pos: Vector2 = v.position + cand_dir * step_len

		# Merge-box reservation BEFORE crossing from lot into perimeter road lane:
		# Holds vehicle cleanly inside the lot so passing perimeter traffic is NEVER obstructed!
		if v.state == VehicleSpec.VehicleState.EXITING_LOT:
			var road_inner_rect: Rect2 = get_perimeter_rect().grow(-1.45)
			var cur_nose: Vector2 = v.position + cand_dir * (v.get_length() * 0.5)
			var next_nose: Vector2 = cand_pos + cand_dir * (v.get_length() * 0.5)
			if road_inner_rect.has_point(cur_nose) and not road_inner_rect.has_point(next_nose):
				var merge_pt: Vector2 = _compute_lot_exit_point(v.position, cand_dir)
				if _is_merge_box_blocked(v, merge_pt, false):
					blocked_now = true
					v.current_speed = 0.0
					break
				# Merge box is clear! Commit into road lane with full road priority
				v.state = VehicleSpec.VehicleState.TRAVELING_TO_SLOT
				my_prio = _priority_key(v)
				_frame_prio_map[v.id] = my_prio

		# Merge-box reservation BEFORE pulling out of station bay onto DEPART_ROAD_Z
		if v.state == VehicleSpec.VehicleState.DEPARTING_STATION:
			var bay_hold_z: float = DEPART_ROAD_Z + 0.90 + v.get_length() * 0.5
			if v.position.y >= bay_hold_z and cand_pos.y < bay_hold_z:
				if _is_merge_box_blocked(v, Vector2(v.position.x, DEPART_ROAD_Z), true):
					blocked_now = true
					v.current_speed = 0.0
					break

		if _would_collide_in_traffic(v, cand_pos, cand_dir, TRAFFIC_SAFETY_PAD, my_prio):
			blocked_now = true
			v.current_speed = 0.0
			break

		v.position = cand_pos
		v.direction = cand_dir
		move_budget -= step_len

		if v.position.distance_to(target) <= 0.004:
			v.position = target
			v.waypoint_index += 1
			if v.state == VehicleSpec.VehicleState.EXITING_LOT and v.waypoint_index >= v.lot_exit_waypoint_index:
				v.state = VehicleSpec.VehicleState.TRAVELING_TO_SLOT

	v.is_waiting_traffic = blocked_now

	if v.waypoint_index >= v.waypoints.size():
		if v.state == VehicleSpec.VehicleState.EXITING_LOT or v.state == VehicleSpec.VehicleState.TRAVELING_TO_SLOT:
			v.state = VehicleSpec.VehicleState.IN_STATION
			v.direction = VehicleSpec.DIR_N
			v.current_speed = 0.0
			v.is_waiting_traffic = false
			_activate_station_collector(v)
		elif v.state == VehicleSpec.VehicleState.DEPARTING_STATION:
			v.state = VehicleSpec.VehicleState.COMPLETED
			v.exited = true
			v.current_speed = 0.0
			v.is_waiting_traffic = false


	# Helper moved above _advance_single_vehicle_safely


func _remaining_path_distance(v: VehicleSpec) -> float:
	if v.waypoint_index >= v.waypoints.size():
		return 0.0
	var total: float = v.position.distance_to(v.waypoints[v.waypoint_index])
	for i: int in range(v.waypoint_index, v.waypoints.size() - 1):
		total += v.waypoints[i].distance_to(v.waypoints[i + 1])
	return total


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
		state = SessionState.VICTORY
		_last_events.append({"type": "victory"})
		return

	# Check genuine Defeat (NEVER premature while vehicles are moving, departing/releasing, collecting, or sand is falling!)
	if _has_vehicle_in_transit() or get_releasing_slot_count() > 0 or any_collecting or sim.active_particles > 0 or sim.active_chunks > 0:
		_quiet_deadlock_ticks = 0
		return

	var station_full: bool = get_reserved_slot_count() >= STATION_SLOT_COUNT
	var has_legal_lot_move: bool = (not station_full) and _has_any_unblocked_parked_vehicle()

	if not has_legal_lot_move:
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
			if VehicleBlocker.can_exit(v, vehicles, 18.0, 0.08):
				return true
	return false


func get_progress_ratio() -> float:
	if initial_total_particles <= 0:
		return 1.0
	return clampf(float(sim.total_collected_particles) / float(initial_total_particles), 0.0, 1.0)
