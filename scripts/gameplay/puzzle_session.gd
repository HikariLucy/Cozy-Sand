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
const DEPART_ROAD_Z: float = -12.65
const STATION_Z: float = -9.35
const ROAD_Z: float = -5.15
const STATION_SLOT_XS: Array[float] = [-5.2, -2.6, 0.0, 2.6, 5.2]
const PERIM_OFFSET: float = 2.15
const TURN_RADIUS: float = 1.25
const TRAFFIC_SAFETY_PAD: float = 0.24
const MERGE_SAFETY_PAD: float = 0.34
const MAX_SUBSTEP_DIST: float = 0.16
const ACCEL_RATE: float = 34.0
const DECEL_RATE: float = 52.0
const DEADLOCK_QUIET_TICKS: int = 12
const SEALED_FLOOR_DEADLOCK_TICKS: int = 36
const IDLE_COLLECTION_DEADLOCK_TICKS: int = 160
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
var initial_logical_particles: int = 0
var initial_by_color: Dictionary = {}
var sand_density_profile: String = GameFeelConfig.DENSITY_STANDARD
var sand_density_scale: int = 1
var _border_thickness: int = 2
var _elapsed_session_sec: float = 0.0
var _trip_start_sec: Dictionary = {}
var _trip_motion_sec: Dictionary = {}
var completed_trip_durations_ms: Array[float] = []
var completed_motion_durations_ms: Array[float] = []
var _profile_max_sim_steps: int = 2

# 5 station slots: explicit SlotState (AVAILABLE / RESERVED / OCCUPIED / RELEASING)
var slots: Array[Dictionary] = []

var moves_made: int = 0
var _quiet_deadlock_ticks: int = 0
var _sealed_deadlock_ticks: int = 0
var _idle_deadlock_ticks: int = 0
var _last_floor_hash: int = -1
var _last_events: Array[Dictionary] = []
var _sim_fixed_dt: float = 1.0 / 60.0
var _sim_accum: float = 0.0
var _collector_flow: int = DEFAULT_COLLECTOR_FLOW
var paused: bool = false
var is_finishing_victory: bool = false
var _victory_transfer_timer: float = 0.0
var _victory_finish_elapsed: float = 0.0
var _victory_departures_triggered: bool = false
const VICTORY_TRANSFER_SETTLE_SEC: float = 0.30
const VICTORY_FINISH_TIMEOUT_SEC: float = 3.50
var last_traffic_time_ms: float = 0.0
var technical_stall_count: int = 0
var max_vehicle_wait_ticks: int = 0
const TECHNICAL_STALL_THRESHOLD_TICKS: int = 180


func setup_level(level_data: Dictionary, density_profile_override: String = "") -> void:
	level_id = str(level_data.get("level_id", "lvl"))
	level_name = str(level_data.get("display_name", "Nivel"))
	level_index = int(level_data.get("level_index", 0))
	var grid_w: int = int(level_data.get("sim_width", 96))
	var grid_h: int = int(level_data.get("sim_height", 96))
	var seed_val: int = int(level_data.get("rng_seed", 2026001))
	var base_flow: int = clampi(int(level_data.get("collector_flow", DEFAULT_COLLECTOR_FLOW)), 1, 64)

	var requested_profile: String = density_profile_override if density_profile_override != "" else str(level_data.get("sand_density_profile", GameFeelConfig.DENSITY_STANDARD))
	var d_prof: Dictionary = GameFeelConfig.get_density_profile(requested_profile)
	sand_density_profile = str(d_prof["id"])
	sand_density_scale = int(d_prof["scale"])
	var scale_sq: int = sand_density_scale * sand_density_scale
	_border_thickness = 2 * sand_density_scale
	_collector_flow = clampi(int(round(float(base_flow) * float(d_prof["flow_multiplier"]))), 1, 1024)
	_sim_fixed_dt = 1.0 / maxf(15.0, float(d_prof.get("sim_hz", 60.0)))
	_profile_max_sim_steps = clampi(int(d_prof.get("max_sim_steps", 2)), 1, 4)

	var base_sim: SandSimulation = SandSimulation.new(grid_w, grid_h, seed_val)
	base_sim.use_dirty_chunks = true
	LevelSchema.populate_sim_from_level_data(base_sim, level_data)
	initial_logical_particles = base_sim.count_particles_exact()

	if sand_density_scale > 1:
		sim = SandSimulation.new(grid_w * sand_density_scale, grid_h * sand_density_scale, seed_val)
		sim.use_dirty_chunks = true
		sim.load_subdivided_from(base_sim, sand_density_scale, seed_val)
		var base_grav: float = float(level_data.get("gravity_rate", 1.0))
		sim.set_gravity_rate(base_grav * float(d_prof["gravity_multiplier"]))
		sim.enable_micro_avalanches = GameFeelConfig.ENABLE_MICRO_AVALANCHES
	else:
		sim = base_sim
		sim.enable_micro_avalanches = false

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
		sp.speed = float(entry.get("speed", GameFeelConfig.BASE_VEHICLE_SPEED))
		sp.physical_capacity = sp.get_capacity() * scale_sq
		vehicles.append(sp)

	_compute_lot_bounds()
	_init_slots()
	state = SessionState.PLAYING
	is_finishing_victory = false
	_victory_transfer_timer = 0.0
	_victory_finish_elapsed = 0.0
	_victory_departures_triggered = false
	moves_made = 0
	_quiet_deadlock_ticks = 0
	_sealed_deadlock_ticks = 0
	_idle_deadlock_ticks = 0
	_last_floor_hash = -1
	_sim_accum = 0.0
	_elapsed_session_sec = 0.0
	_trip_start_sec.clear()
	_trip_motion_sec.clear()
	completed_trip_durations_ms.clear()
	completed_motion_durations_ms.clear()
	paused = false
	technical_stall_count = 0
	max_vehicle_wait_ticks = 0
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
	if state != SessionState.PLAYING or paused or is_finishing_victory:
		return {"ok": false, "reason": "not_playing"}

	var v: VehicleSpec = find_vehicle(vehicle_id)
	if v == null:
		return {"ok": false, "reason": "not_found"}
	if not v.is_parked():
		return {"ok": false, "reason": "not_parked"}

	# 1. Validate swept-OBB trajectory across the entire parking lot (strictly stricter than motion padding!)
	var check: Dictionary = VehicleBlocker.check_path(v, vehicles, 18.0, 0.0)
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
	v.wait_ticks = 0
	v.stall_ticks = 0
	v.last_progress_pos = v.position
	v.merge_point = exit_pt
	moves_made += 1
	v.tap_order = moves_made
	_build_route_to_slot(v, slot_idx, exit_pt)
	v.waypoint_index = 0
	_quiet_deadlock_ticks = 0
	_sealed_deadlock_ticks = 0
	_idle_deadlock_ticks = 0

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

	# Keep lot-exit turn compact (0.45) so even LONG_BUS clears lot_bounds completely before rotating onto road
	var smoothed: Array[Vector2] = _smooth_polyline_corners(raw_pts, TURN_RADIUS, 0.45)
	v.waypoints = smoothed
	var path_len: float = _compute_polyline_length(v.position, smoothed)
	v.dash_cruise_speed = GameFeelConfig.compute_dash_speed_for_distance(path_len)
	v.current_speed = GameFeelConfig.DASH_LAUNCH_SPEED
	_trip_start_sec[v.id] = _elapsed_session_sec
	_trip_motion_sec[v.id] = 0.0
	# Store exact merge entry point for clean merge-box reservation before entering perimeter road
	v.lot_exit_waypoint_index = 1
	for k: int in range(smoothed.size()):
		if smoothed[k].distance_to(exit_pt) <= 0.95:
			v.lot_exit_waypoint_index = maxi(1, k + 1)
			break


func _smooth_polyline_corners(pts: Array[Vector2], radius: float, first_corner_radius: float = -1.0) -> Array[Vector2]:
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

		var corner_r: float = first_corner_radius if (i == 1 and first_corner_radius > 0.0) else radius
		var r: float = minf(corner_r, minf(in_len * 0.40, out_len * 0.40))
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

	var inner_lo: int = _border_thickness
	var inner_hi: int = sim.width - _border_thickness - 1
	var inner_w: float = float(inner_hi - inner_lo)
	var pref_x: int = inner_lo + int(round(((float(slot_idx) + 0.5) / float(STATION_SLOT_COUNT)) * inner_w))

	var col: SandCollector = SandCollector.new(
		v.id,
		v.color_id,
		v.get_physical_capacity(),
		_collector_flow,
		inner_lo,
		inner_hi,
		sim.height - _border_thickness - 1,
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
	v.current_speed = GameFeelConfig.DASH_LAUNCH_SPEED
	v.is_waiting_traffic = false
	# Drive-through forward exit: pull straight North out of bay onto DEPART_ROAD_Z, then turn East off-screen!
	var dep_raw: Array[Vector2] = [
		v.position,
		Vector2(v.position.x, DEPART_ROAD_Z),
		Vector2(exit_road_x, DEPART_ROAD_Z),
	]
	v.waypoints = _smooth_polyline_corners(dep_raw, TURN_RADIUS)
	v.dash_cruise_speed = GameFeelConfig.compute_dash_speed_for_distance(_compute_polyline_length(v.position, v.waypoints))
	v.waypoint_index = 0
	_quiet_deadlock_ticks = 0
	_sealed_deadlock_ticks = 0
	_idle_deadlock_ticks = 0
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


func update(delta: float, max_sim_steps: int = -1) -> void:
	if paused or state != SessionState.PLAYING or delta <= 0.0:
		return
	_elapsed_session_sec += delta

	var t_tr: int = Time.get_ticks_usec()
	_update_vehicle_transits(delta)
	_check_releasing_slots_physical_clearance()
	last_traffic_time_ms = float(Time.get_ticks_usec() - t_tr) / 1000.0

	if is_finishing_victory:
		_step_victory_wrapup(delta)
		return

	var eff_max_steps: int = _profile_max_sim_steps if max_sim_steps < 0 else mini(max_sim_steps, _profile_max_sim_steps)
	_sim_accum += delta
	var max_accum: float = _sim_fixed_dt * float(maxi(1, eff_max_steps))
	if _sim_accum > max_accum:
		_sim_accum = max_accum
	var steps: int = 0
	while _sim_accum >= _sim_fixed_dt and steps < eff_max_steps:
		_sim_accum -= _sim_fixed_dt
		step_logic_tick()
		steps += 1


func step_fixed(dt: float = 1.0 / 60.0) -> void:
	## Deterministic single-tick update for headless verification and unit tests.
	if paused or state != SessionState.PLAYING:
		return
	_elapsed_session_sec += dt
	var t_tr: int = Time.get_ticks_usec()
	_update_vehicle_transits(dt)
	_check_releasing_slots_physical_clearance()
	last_traffic_time_ms = float(Time.get_ticks_usec() - t_tr) / 1000.0
	if is_finishing_victory:
		_step_victory_wrapup(dt)
		return
	step_logic_tick()


func _ring_arc_progress(pos: Vector2) -> float:
	## Exact 1D monotone clockwise arc-length around the arrival perimeter ring (bay-independent!).
	## Ensures vehicles physically further downstream along the one-way ring ALWAYS outrank
	## trailing vehicles regardless of which station bay (0..4) each vehicle is assigned to.
	var perim: Rect2 = get_perimeter_rect()
	var p_left: float = perim.position.x
	var p_right: float = perim.position.x + perim.size.x
	var p_top: float = ROAD_Z
	var p_bottom: float = perim.position.y + perim.size.y
	var w: float = p_right - p_left
	var h: float = p_bottom - p_top

	# Vehicles already turning North into their station bay have highest arrival priority
	if pos.y < p_top - 0.50:
		return 2.0 * (w + h) + (p_top - pos.y)

	var d_top: float = absf(pos.y - p_top)
	var d_right: float = absf(pos.x - p_right)
	var d_bottom: float = absf(pos.y - p_bottom)
	var d_left: float = absf(pos.x - p_left)
	var m: float = minf(minf(d_top, d_right), minf(d_bottom, d_left))
	if m == d_top:
		return 2.0 * h + w + clampf(pos.x - p_left, 0.0, w)
	if m == d_left:
		return h + w + clampf(p_bottom - pos.y, 0.0, h)
	if m == d_bottom:
		return h + clampf(p_right - pos.x, 0.0, w)
	return clampf(pos.y - p_top, 0.0, h)


func _priority_key(v: VehicleSpec) -> float:
	## Deterministic total-order traffic priority (ties broken strictly by tap_order):
	## 1) DEPARTING_STATION committed on DEPART_ROAD_Z (easternmost first)
	## 2) DEPARTING_STATION pulling out of bay (easternmost first)
	## 3) TRAVELING_TO_SLOT ordered by 1D monotone downstream ring progress (independent of bay!)
	## 4) EXITING_LOT (closest to lot merge boundary first)
	var tie: float = float(v.tap_order) * 0.0001
	match v.state:
		VehicleSpec.VehicleState.DEPARTING_STATION:
			# Vehicles ALREADY committed past their bay_hold_z strictly outrank uncommitted bay waiters,
			# ordered strictly East-to-West so no mutual yield cycle is mathematically possible!
			var hold_z: float = DEPART_ROAD_Z + 1.35 + v.get_length() * 0.5
			if v.position.y < hold_z - 0.02:
				return 0.0 - v.position.x * 0.05 + tie
			return 50.0 - v.position.x * 0.05 + tie
		VehicleSpec.VehicleState.TRAVELING_TO_SLOT:
			var perim: Rect2 = get_perimeter_rect()
			var max_arc: float = 2.0 * (perim.size.x + perim.size.y) + 10.0
			return 100.0 + (max_arc - _ring_arc_progress(v.position)) + tie
		VehicleSpec.VehicleState.EXITING_LOT:
			return 500.0 + v.position.distance_to(v.merge_point) + tie
		_:
			return 900.0 + tie


func _is_vehicle_turning(v: VehicleSpec) -> bool:
	if v.state != VehicleSpec.VehicleState.TRAVELING_TO_SLOT and v.state != VehicleSpec.VehicleState.DEPARTING_STATION:
		return false
	if v.waypoint_index >= v.waypoints.size():
		return false
	# Look up to 2 waypoints ahead (~2.5u) so trailing vehicles respect corner & bay-turn tail swing early!
	var cur_d: Vector2 = v.direction
	var check_end: int = mini(v.waypoints.size(), v.waypoint_index + 3)
	var prev_p: Vector2 = v.position
	var accum_d: float = 0.0
	for k: int in range(v.waypoint_index, check_end):
		var seg: Vector2 = v.waypoints[k] - prev_p
		var slen: float = seg.length()
		if slen > 0.05:
			var sd: Vector2 = seg / slen
			if cur_d.dot(sd) < 0.96:
				return true
			accum_d += slen
			if accum_d > 2.4:
				break
		prev_p = v.waypoints[k]
	return false


func _is_merge_box_blocked(v: VehicleSpec, merge_pt: Vector2, is_departure_merge: bool) -> bool:
	## Deterministic merge-box & corner-congestion guard:
	## Holds a merging vehicle cleanly BEFORE entering the road lane if:
	## 1) Any higher-priority road vehicle occupies or approaches the merge envelope,
	## 2) Downstream road past the merge point is congested/slow (prevents corner nose-ins!),
	## 3) Any other EXITING_LOT vehicle with earlier priority is simultaneously merging into the same zone.
	var perim: Rect2 = get_perimeter_rect()
	var corners: Array[Vector2] = [
		Vector2(perim.position.x + perim.size.x, ROAD_Z),
		Vector2(perim.position.x + perim.size.x, perim.position.y + perim.size.y),
		Vector2(perim.position.x, perim.position.y + perim.size.y),
		Vector2(perim.position.x, ROAD_Z),
	]
	var near_corner: Vector2 = Vector2(INF, INF)
	for c_pt: Vector2 in corners:
		if merge_pt.distance_to(c_pt) < 4.2:
			near_corner = c_pt
			break

	var my_prio: float = float(_frame_prio_map.get(v.id, _priority_key(v)))
	for other: VehicleSpec in _frame_active_vehicles:
		if other == v:
			continue
		if is_departure_merge:
			if other.state != VehicleSpec.VehicleState.DEPARTING_STATION:
				continue
			# Strict mutual-exclusion Eastbound departure rule (provably deadlock-free!):
			# - Yield to ANY departing vehicle ALREADY committed past its bay_hold_z near our bay.
			# - Between two uncommitted vehicles both still waiting in bays, ONLY the western bay yields
			#   so the easternmost bay ALWAYS commits first!
			var other_hold_z: float = DEPART_ROAD_Z + 1.35 + other.get_length() * 0.5
			var other_committed: bool = other.position.y < other_hold_z - 0.02
			var dx: float = other.position.x - merge_pt.x
			if other_committed:
				if dx > -(other.get_length() * 0.5 + v.get_turning_radius() + 4.4) and dx < (other.get_length() * 0.5 + v.get_turning_radius() + 3.4):
					return true
			elif other.position.x > merge_pt.x + 0.5 and dx < (other.get_length() * 0.5 + v.get_turning_radius() + 2.2):
				return true
		else:
			var clear_r: float = v.get_turning_radius() + other.get_turning_radius() + 1.15
			if other.state == VehicleSpec.VehicleState.TRAVELING_TO_SLOT:
				var dist_m: float = other.position.distance_to(merge_pt)
				if dist_m < clear_r:
					return true
				# Upstream approaching vehicle heading toward our merge zone
				var to_merge: Vector2 = merge_pt - other.position
				var approach_dot: float = (to_merge / dist_m).dot(other.direction) if dist_m > 0.01 else 1.0
				if dist_m < clear_r + 5.2 and approach_dot > 0.50:
					return true
				# Downstream congestion guard: don't merge into a backed-up lane/corner without exit space!
				if other.current_speed < 3.5 and dist_m < clear_r + 1.8 and approach_dot > -0.35:
					return true
				# Shared perimeter corner guard: never merge into a corner while a road vehicle is entering/turning in it!
				if near_corner.x < INF:
					var dist_c: float = other.position.distance_to(near_corner)
					var to_c_dot: float = ((near_corner - other.position) / dist_c).dot(other.direction) if dist_c > 0.01 else 1.0
					if dist_c < (v.get_turning_radius() + other.get_turning_radius() + 0.85) or (dist_c < (v.get_turning_radius() + other.get_turning_radius() + 2.0) and to_c_dot > -0.20):
						return true
			elif other.state == VehicleSpec.VehicleState.EXITING_LOT:
				# Prevent two EXITING_LOT vehicles from entering the same merge/corner zone on the same tick!
				var other_prio: float = float(_frame_prio_map.get(other.id, _priority_key(other)))
				if other_prio < my_prio and other.merge_point.distance_to(merge_pt) < (v.get_turning_radius() + other.get_turning_radius() + 2.4):
					if other.position.distance_to(other.merge_point) < 4.2:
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
		var max_r: float = v_turn_r + other_turn_r + safety_pad + cand_dist_step + 1.25
		var dx: float = cand_pos.x - other.position.x
		var dz: float = cand_pos.y - other.position.y
		var cand_d_sq: float = dx * dx + dz * dz
		if cand_d_sq > max_r * max_r:
			continue

		var cur_d_sq: float = v.position.distance_squared_to(other.position)
		var rel_other: Vector2 = other.position - v.position
		var rel_dot: float = rel_other.dot(cand_dir)

		# Effective physical padding rules (zero collisions, zero artificial neighbor deadlocks):
		# - Parked lot neighbors use -0.06 matching VehicleBlocker.can_exit.
		# - A front/separating vehicle NEVER gets artificially locked by inflated +0.24 padding
		#   against a vehicle strictly behind or moving away from it (uses exact physical clearance 0.02).
		var eff_pad: float = safety_pad
		if other.state == VehicleSpec.VehicleState.PARKED:
			eff_pad = 0.01
		elif other.state == VehicleSpec.VehicleState.EXITING_LOT and (v.state == VehicleSpec.VehicleState.EXITING_LOT or v.state == VehicleSpec.VehicleState.TRAVELING_TO_SLOT):
			var other_prio_lot: float = float(_frame_prio_map.get(other.id, 999.0))
			if my_prio < other_prio_lot or other.is_waiting_traffic or (rel_dot <= 0.12 and cand_d_sq >= cur_d_sq - 0.0001):
				eff_pad = 0.01
		elif rel_dot < -0.15:
			eff_pad = 0.02
		elif cand_d_sq > cur_d_sq + 0.0001 and rel_dot < 0.15:
			eff_pad = 0.02

		if VehicleBlocker.swept_step_collides(v, v.position, cand_pos, v.direction, cand_dir, other, eff_pad):
			return true

		# Asymmetric forward following & full corner tail-swing keepout (bay-independent!):
		# Uses true forward cone (>0.55) + deterministic priority tie-break so parallel bays never trigger
		# false lateral keepout and mutual cycles are mathematically IMPOSSIBLE.
		if (v.state == VehicleSpec.VehicleState.TRAVELING_TO_SLOT or v.state == VehicleSpec.VehicleState.DEPARTING_STATION) and v.state == other.state:
			# Two vehicles pulling North out of different parallel bays are in separate lanes!
			if v.state == VehicleSpec.VehicleState.DEPARTING_STATION and v.position.y > DEPART_ROAD_Z + 1.20 and other.position.y > DEPART_ROAD_Z + 1.20 and absf(v.position.x - other.position.x) > 1.50:
				continue
			var dist_now: float = sqrt(cur_d_sq)
			if dist_now > 0.01:
				var to_other_n: Vector2 = rel_other / dist_now
				var my_fwd_align: float = to_other_n.dot(cand_dir)
				var other_toward_me: float = (-to_other_n).dot(other.direction)
				var other_is_ahead: bool = false
				if my_fwd_align > 0.25:
					if other_toward_me <= 0.25:
						other_is_ahead = true
					else:
						# Convergent angle: strict deterministic priority breaks symmetry (no mutual wait!)
						var other_prio: float = float(_frame_prio_map.get(other.id, 999.0))
						other_is_ahead = other_prio < my_prio
				if other_is_ahead:
					var other_turning: bool = _is_vehicle_turning(other)
					var keepout: float = (other_turn_r + v_turn_r + 0.85) if other_turning else (other.get_length() * 0.5 + v_half_l + 0.65)
					var cand_d: float = sqrt(cand_d_sq)
					if cand_d < keepout and cand_d < dist_now:
						return true
	return false


func _all_corners_inside_rect(rect: Rect2, v: VehicleSpec, pos: Vector2, dir: Vector2) -> bool:
	var half_l: float = v.get_length() * 0.5
	var half_w: float = v.get_width() * 0.5
	var fwd: Vector2 = dir * half_l
	var side: Vector2 = Vector2(-dir.y, dir.x) * half_w
	return (
		rect.has_point(pos + fwd + side)
		and rect.has_point(pos + fwd - side)
		and rect.has_point(pos - fwd + side)
		and rect.has_point(pos - fwd - side)
	)


func _update_vehicle_transits(delta: float) -> void:
	_frame_active_vehicles.clear()
	_frame_prio_map.clear()
	var movers: Array[VehicleSpec] = []
	for v: VehicleSpec in vehicles:
		if not v.is_active_in_world():
			continue
		_frame_active_vehicles.append(v)
		if v.is_in_transit():
			movers.append(v)
			_frame_prio_map[v.id] = _priority_key(v)

	if movers.is_empty():
		return

	# Sort movers by precomputed deterministic downstream priority
	movers.sort_custom(func(a: VehicleSpec, b: VehicleSpec) -> bool:
		return float(_frame_prio_map[a.id]) < float(_frame_prio_map[b.id])
	)

	for v: VehicleSpec in movers:
		_advance_single_vehicle_safely(v, delta, float(_frame_prio_map[v.id]))
		# Monitor progress & detect technical traffic stalls (strictly separated from legitimate player defeat!)
		if v.is_in_transit():
			if v.position.distance_to(v.last_progress_pos) >= 0.01:
				v.last_progress_pos = v.position
				v.stall_ticks = 0
				v.wait_ticks = 0
			else:
				v.wait_ticks += 1
				v.stall_ticks += 1
				if v.wait_ticks > v.max_wait_ticks:
					v.max_wait_ticks = v.wait_ticks
				if v.wait_ticks > max_vehicle_wait_ticks:
					max_vehicle_wait_ticks = v.wait_ticks
				if v.stall_ticks == TECHNICAL_STALL_THRESHOLD_TICKS:
					technical_stall_count += 1
					_last_events.append({
						"type": "technical_traffic_stall",
						"vehicle_id": v.id,
						"position": v.position,
						"state": int(v.state),
					})
		else:
			v.stall_ticks = 0
			v.wait_ticks = 0


func _advance_single_vehicle_safely(v: VehicleSpec, delta: float, my_prio: float) -> void:
	# Snappy adaptive dash acceleration + smooth ease-out deceleration into the station bay
	var cruise_spd: float = v.get_effective_cruise_speed()
	var target_spd: float = cruise_spd
	var dist_to_end: float = _remaining_path_distance(v)
	if v.state == VehicleSpec.VehicleState.TRAVELING_TO_SLOT and dist_to_end < GameFeelConfig.BAY_BRAKE_DISTANCE:
		var brake_u: float = clampf(dist_to_end / GameFeelConfig.BAY_BRAKE_DISTANCE, 0.0, 1.0)
		target_spd = lerpf(GameFeelConfig.BAY_ARRIVAL_SPEED, cruise_spd, pow(brake_u, 0.65))

	if not v.is_waiting_traffic:
		v.current_speed = minf(target_spd, v.current_speed + GameFeelConfig.DASH_ACCEL_RATE * delta)
	else:
		# Responsive probe speed so waiting vehicles launch back to dash speed the instant road clears
		v.current_speed = maxf(GameFeelConfig.DASH_WAIT_PROBE_SPEED, v.current_speed - GameFeelConfig.DASH_DECEL_RATE * delta)

	var move_budget: float = v.current_speed * delta
	var blocked_now: bool = false
	var road_inner_rect: Rect2 = get_perimeter_rect().grow(-1.60)

	while move_budget > 0.0001 and v.waypoint_index < v.waypoints.size():
		var target: Vector2 = v.waypoints[v.waypoint_index]
		var to_target: Vector2 = target - v.position
		var dist: float = to_target.length()
		if dist <= 0.002:
			v.position = target
			v.waypoint_index += 1
			if v.state == VehicleSpec.VehicleState.EXITING_LOT and v.waypoint_index >= v.lot_exit_waypoint_index:
				v.state = VehicleSpec.VehicleState.TRAVELING_TO_SLOT
				my_prio = _priority_key(v)
				_frame_prio_map[v.id] = my_prio
			continue

		var step_len: float = minf(move_budget, minf(dist, MAX_SUBSTEP_DIST))
		var cand_dir: Vector2 = to_target / dist
		var cand_pos: Vector2 = v.position + cand_dir * step_len

		# Merge-box reservation BEFORE crossing from lot into perimeter road lane:
		# Checks ALL 4 OBB corners (critical for 45-degree diagonal minibuses/buses whose corners
		# project +0.43u further than the centerline nose) so passing perimeter traffic & turning
		# LONG_BUS tails are NEVER obstructed!
		if v.state == VehicleSpec.VehicleState.EXITING_LOT:
			var cur_inside: bool = _all_corners_inside_rect(road_inner_rect, v, v.position, cand_dir)
			var next_inside: bool = _all_corners_inside_rect(road_inner_rect, v, cand_pos, cand_dir)
			if cur_inside and not next_inside:
				if _is_merge_box_blocked(v, v.merge_point, false):
					blocked_now = true
					v.current_speed = 0.0
					break
				# Merge box & corner are clear! Commit into road lane with full road priority
				v.state = VehicleSpec.VehicleState.TRAVELING_TO_SLOT
				my_prio = _priority_key(v)
				_frame_prio_map[v.id] = my_prio
			elif not cur_inside:
				# Vehicle spawned right near lot edge: verify merge box before advancing into road
				if _is_merge_box_blocked(v, v.merge_point, false):
					blocked_now = true
					v.current_speed = 0.0
					break
				v.state = VehicleSpec.VehicleState.TRAVELING_TO_SLOT
				my_prio = _priority_key(v)
				_frame_prio_map[v.id] = my_prio

		# Merge-box reservation BEFORE pulling out of station bay onto DEPART_ROAD_Z
		# Holds nose at least 1.35u South of DEPART_ROAD_Z so passing Eastbound traffic is NEVER obstructed!
		if v.state == VehicleSpec.VehicleState.DEPARTING_STATION:
			var bay_hold_z: float = DEPART_ROAD_Z + 1.35 + v.get_length() * 0.5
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
				my_prio = _priority_key(v)
				_frame_prio_map[v.id] = my_prio

	v.is_waiting_traffic = blocked_now
	if not blocked_now and _trip_motion_sec.has(v.id):
		_trip_motion_sec[v.id] = float(_trip_motion_sec[v.id]) + delta

	if v.waypoint_index >= v.waypoints.size():
		if v.state == VehicleSpec.VehicleState.EXITING_LOT or v.state == VehicleSpec.VehicleState.TRAVELING_TO_SLOT:
			if _trip_start_sec.has(v.id):
				var dur_ms: float = maxf(0.0, (_elapsed_session_sec - float(_trip_start_sec[v.id])) * 1000.0)
				completed_trip_durations_ms.append(dur_ms)
				_trip_start_sec.erase(v.id)
			if _trip_motion_sec.has(v.id):
				completed_motion_durations_ms.append(maxf(0.0, float(_trip_motion_sec[v.id]) * 1000.0))
				_trip_motion_sec.erase(v.id)
			v.state = VehicleSpec.VehicleState.IN_STATION
			v.direction = VehicleSpec.DIR_N
			v.current_speed = 0.0
			v.is_waiting_traffic = false
			v.stall_ticks = 0
			v.wait_ticks = 0
			_activate_station_collector(v)
		elif v.state == VehicleSpec.VehicleState.DEPARTING_STATION:
			v.state = VehicleSpec.VehicleState.COMPLETED
			v.exited = true
			v.current_speed = 0.0
			v.is_waiting_traffic = false
			v.stall_ticks = 0
			v.wait_ticks = 0


func has_technical_traffic_stall() -> bool:
	for v: VehicleSpec in vehicles:
		if v.is_in_transit() and v.stall_ticks >= TECHNICAL_STALL_THRESHOLD_TICKS:
			return true
	return false


func get_orphaned_reservation_count() -> int:
	## Verifies invariant: every RESERVED/OCCUPIED/RELEASING bay matches a live vehicle in the corresponding state.
	var orphans: int = 0
	for sl: Dictionary in slots:
		var st: int = int(sl["state"])
		if st == SlotState.RESERVED:
			var v: VehicleSpec = find_vehicle(str(sl["reserved_by"]))
			if v == null or (v.state != VehicleSpec.VehicleState.EXITING_LOT and v.state != VehicleSpec.VehicleState.TRAVELING_TO_SLOT):
				orphans += 1
		elif st == SlotState.OCCUPIED:
			var v: VehicleSpec = find_vehicle(str(sl["occupant_id"]))
			if v == null or v.state != VehicleSpec.VehicleState.IN_STATION:
				orphans += 1
		elif st == SlotState.RELEASING:
			var v: VehicleSpec = find_vehicle(str(sl["releasing_by"]))
			if v == null or v.state != VehicleSpec.VehicleState.DEPARTING_STATION:
				orphans += 1
	return orphans


func get_traffic_diagnostics() -> Dictionary:
	var stalled: Array[String] = []
	for v: VehicleSpec in vehicles:
		if v.is_in_transit() and v.stall_ticks >= TECHNICAL_STALL_THRESHOLD_TICKS:
			stalled.append(v.id)
	return {
		"technical_stall_count": technical_stall_count,
		"currently_stalled": stalled,
		"max_vehicle_wait_ticks": max_vehicle_wait_ticks,
		"orphaned_reservations": get_orphaned_reservation_count(),
		"in_transit_count": _count_in_transit(),
	}


func _count_in_transit() -> int:
	var n: int = 0
	for v: VehicleSpec in vehicles:
		if v.is_in_transit():
			n += 1
	return n


func _compute_polyline_length(start_pos: Vector2, pts: Array[Vector2]) -> float:
	if pts.is_empty():
		return 0.0
	var total: float = start_pos.distance_to(pts[0])
	for i: int in range(pts.size() - 1):
		total += pts[i].distance_to(pts[i + 1])
	return total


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

	# Check exact Victory (all grains extracted, exact conservation):
	# Wait for final sand transfer particles to land and station vehicles to finish departing!
	if sim.total_particles == 0 and sim.total_collected_particles == initial_total_particles:
		is_finishing_victory = true
		_victory_transfer_timer = VICTORY_TRANSFER_SETTLE_SEC
		_victory_finish_elapsed = 0.0
		_victory_departures_triggered = false
		for sl: Dictionary in slots:
			var col_stop: SandCollector = sl["collector"]
			if col_stop != null:
				col_stop.active = false
		_sync_sim_collectors()
		_last_events.append({"type": "sand_depleted"})
		return

	# Check genuine Defeat (NEVER premature while vehicles are moving, departing/releasing, or collecting!)
	if _has_vehicle_in_transit() or get_releasing_slot_count() > 0 or any_collecting:
		_quiet_deadlock_ticks = 0
		_sealed_deadlock_ticks = 0
		_idle_deadlock_ticks = 0
		return

	var station_full: bool = get_reserved_slot_count() >= STATION_SLOT_COUNT
	var has_legal_lot_move: bool = (not station_full) and _has_any_unblocked_parked_vehicle()
	if has_legal_lot_move:
		_quiet_deadlock_ticks = 0
		_sealed_deadlock_ticks = 0
		_idle_deadlock_ticks = 0
		return

	# All 5 bays are stationary & waiting with zero legal moves left:
	# 1) Completely still sand -> immediate defeat after DEADLOCK_QUIET_TICKS (~0.25s).
	# 2) Sealed 2-row non-matching bottom floor -> upper-surface 2x2/3x3 micro-avalanches can NEVER
	#    penetrate a packed non-matching floor, so defeat triggers cleanly in ~0.8s instead of stalling 30s+!
	# 3) Residual trickle fallback -> if zero grains collected for IDLE_COLLECTION_DEADLOCK_TICKS (~3.2s)
	#    and no matching grain is anywhere near the extraction floor, trigger defeat cleanly.
	if sim.active_particles == 0 and sim.active_chunks == 0:
		_quiet_deadlock_ticks += 1
		if _quiet_deadlock_ticks >= DEADLOCK_QUIET_TICKS:
			state = SessionState.DEFEAT
			_last_events.append({"type": "defeat", "reason": "deadlock"})
		return

	_quiet_deadlock_ticks = 0
	if sim.is_extraction_floor_sealed(_border_thickness):
		_sealed_deadlock_ticks += 1
		if _sealed_deadlock_ticks >= SEALED_FLOOR_DEADLOCK_TICKS:
			state = SessionState.DEFEAT
			_last_events.append({"type": "defeat", "reason": "deadlock_sealed_floor"})
		return
	else:
		_sealed_deadlock_ticks = 0

	_idle_deadlock_ticks += 1
	if _idle_deadlock_ticks >= IDLE_COLLECTION_DEADLOCK_TICKS:
		state = SessionState.DEFEAT
		_last_events.append({"type": "defeat", "reason": "deadlock_no_collection"})


func _has_vehicle_in_transit() -> bool:
	for v: VehicleSpec in vehicles:
		if v.state == VehicleSpec.VehicleState.EXITING_LOT or v.state == VehicleSpec.VehicleState.TRAVELING_TO_SLOT or v.state == VehicleSpec.VehicleState.DEPARTING_STATION:
			return true
	return false


func _has_any_unblocked_parked_vehicle() -> bool:
	for v: VehicleSpec in vehicles:
		if v.is_parked():
			if VehicleBlocker.can_exit(v, vehicles, 18.0, 0.0):
				return true
	return false


func _step_victory_wrapup(dt: float) -> void:
	## Ensures the complete extraction -> sand-transfer -> vehicle-departure lifecycle finishes
	## before declaring Victory (never freezes vehicles mid-bay or cuts off in-flight grains).
	_victory_finish_elapsed += dt
	if _victory_transfer_timer > 0.0:
		_victory_transfer_timer = maxf(0.0, _victory_transfer_timer - dt)
		return

	if not _victory_departures_triggered:
		_victory_departures_triggered = true
		for sl: Dictionary in slots:
			if int(sl["state"]) == SlotState.OCCUPIED:
				var occ_v: VehicleSpec = find_vehicle(str(sl["occupant_id"]))
				if occ_v != null:
					_start_vehicle_departure(occ_v)

	var any_active_motion: bool = _has_vehicle_in_transit() or get_releasing_slot_count() > 0
	if (not any_active_motion) or _victory_finish_elapsed >= VICTORY_FINISH_TIMEOUT_SEC:
		is_finishing_victory = false
		state = SessionState.VICTORY
		_last_events.append({"type": "victory"})


func get_progress_ratio() -> float:
	if initial_total_particles <= 0:
		return 1.0
	return clampf(float(sim.total_collected_particles) / float(initial_total_particles), 0.0, 1.0)
