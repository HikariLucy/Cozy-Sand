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

# M10.1-2 Strategy & Dynamic Promenade ("Paseo de las Mareas") geometry constants
const STRATEGY_FIXED: String = "fixed"
const STRATEGY_DYNAMIC: String = "dynamic"
const RULES_M9_FIXED: String = "m9_fixed"
const RULES_M10_TIDE_WALK: String = "m10_tide_walk"
const TIDE_LEFT_X: float = -5.6
const TIDE_RIGHT_X: float = 5.6
const TIDE_COLLECT_Z: float = -10.65
const TIDE_RETURN_Z: float = -7.95
const TIDE_ARC_RADIUS: float = 1.35
const TIDE_CENTER_Z: float = -9.30
const TIDE_COLLECT_LEN: float = 11.20
const TIDE_ARC_LEN: float = PI * 1.35
const TIDE_LOOP_LEN: float = 22.40 + 2.0 * PI * 1.35

var lot_bounds: Rect2 = Rect2(Vector2(-6.0, -2.9), Vector2(12.0, 9.0))
var exit_road_x: float = 12.5

var level_id: String = ""
var level_name: String = ""
var level_index: int = 0
var state: SessionState = SessionState.PLAYING
var station_strategy: String = STRATEGY_FIXED
var rules_version: String = RULES_M9_FIXED
var dash_profile: String = GameFeelConfig.DASH_PROFILE_M9
var tide_loop_speed: float = GameFeelConfig.TIDE_LOOP_DEFAULT_SPEED
var auto_fast_forward: bool = false
var is_fast_forwarding: bool = false
var defeat_diagnosis: Dictionary = {}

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


func is_dynamic_station() -> bool:
	return station_strategy == STRATEGY_DYNAMIC


func is_mandatory_wait() -> bool:
	if state != SessionState.PLAYING or paused or is_finishing_victory:
		return false
	if has_technical_traffic_stall():
		return false
	var station_full: bool = get_reserved_slot_count() >= STATION_SLOT_COUNT
	if station_full:
		return true
	return not _has_any_unblocked_parked_vehicle()


static func sample_tide_loop_pose(s_raw: float) -> Dictionary:
	## Exact C1-continuous closed racetrack pose for "Paseo de las Mareas" (M10.1).
	var s: float = fposmod(s_raw, TIDE_LOOP_LEN)
	if s < TIDE_COLLECT_LEN:
		var u: float = clampf(s / TIDE_COLLECT_LEN, 0.0, 1.0)
		return {
			"pos": Vector2(TIDE_LEFT_X + s, TIDE_COLLECT_Z),
			"dir": Vector2(1.0, 0.0),
			"on_collect": true,
			"u": u,
		}
	var s1: float = s - TIDE_COLLECT_LEN
	if s1 < TIDE_ARC_LEN:
		var ang_e: float = -PI * 0.5 + (s1 / TIDE_ARC_LEN) * PI
		return {
			"pos": Vector2(TIDE_RIGHT_X + cos(ang_e) * TIDE_ARC_RADIUS, TIDE_CENTER_Z + sin(ang_e) * TIDE_ARC_RADIUS),
			"dir": Vector2(-sin(ang_e), cos(ang_e)).normalized(),
			"on_collect": false,
			"u": 1.0,
		}
	var s2: float = s1 - TIDE_ARC_LEN
	if s2 < TIDE_COLLECT_LEN:
		return {
			"pos": Vector2(TIDE_RIGHT_X - s2, TIDE_RETURN_Z),
			"dir": Vector2(-1.0, 0.0),
			"on_collect": false,
			"u": 0.0,
		}
	var s3: float = s2 - TIDE_COLLECT_LEN
	var ang_w: float = PI * 0.5 + (s3 / TIDE_ARC_LEN) * PI
	return {
		"pos": Vector2(TIDE_LEFT_X + cos(ang_w) * TIDE_ARC_RADIUS, TIDE_CENTER_Z + sin(ang_w) * TIDE_ARC_RADIUS),
		"dir": Vector2(-sin(ang_w), cos(ang_w)).normalized(),
		"on_collect": false,
		"u": 0.0,
	}


func setup_level(level_data: Dictionary, density_profile_override: String = "") -> void:
	level_id = str(level_data.get("level_id", "lvl"))
	level_name = str(level_data.get("display_name", "Nivel"))
	level_index = int(level_data.get("level_index", 0))

	var req_rules: String = str(level_data.get("rules_version", ""))
	var req_strat: String = str(level_data.get("station_strategy", ""))
	if req_strat == STRATEGY_DYNAMIC or req_rules == RULES_M10_TIDE_WALK:
		station_strategy = STRATEGY_DYNAMIC
		rules_version = RULES_M10_TIDE_WALK
	else:
		station_strategy = STRATEGY_FIXED
		rules_version = req_rules if req_rules != "" else RULES_M9_FIXED

	var req_dash: String = str(level_data.get("dash_profile", ""))
	if req_dash == GameFeelConfig.DASH_PROFILE_M10 or req_dash == GameFeelConfig.DASH_PROFILE_M9:
		dash_profile = req_dash
	else:
		dash_profile = GameFeelConfig.DASH_PROFILE_M10 if (station_strategy == STRATEGY_DYNAMIC or rules_version == "m10_fixed") else GameFeelConfig.DASH_PROFILE_M9
	tide_loop_speed = clampf(float(level_data.get("tide_loop_speed", GameFeelConfig.TIDE_LOOP_DEFAULT_SPEED)), 5.0, 12.0)
	auto_fast_forward = bool(level_data.get("auto_fast_forward", false))
	is_fast_forwarding = false
	defeat_diagnosis.clear()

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
	var flow_boost: float = 1.65 if station_strategy == STRATEGY_DYNAMIC else 1.0
	_collector_flow = clampi(int(round(float(base_flow) * float(d_prof["flow_multiplier"]) * flow_boost)), 1, 1024)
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


func get_free_slot_count() -> int:
	return maxi(0, STATION_SLOT_COUNT - get_reserved_slot_count())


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
	var min_left_pad: float = -12.2 if station_strategy == STRATEGY_DYNAMIC else (STATION_SLOT_XS[0] - 3.2)
	var max_right_pad: float = 9.5 if station_strategy == STRATEGY_DYNAMIC else (STATION_SLOT_XS[STATION_SLOT_COUNT - 1] + 3.2)
	var left: float = minf(min_left_pad, lot_bounds.position.x - PERIM_OFFSET)
	var right: float = maxf(max_right_pad, lot_bounds.position.x + lot_bounds.size.x + PERIM_OFFSET)
	var top: float = ROAD_Z
	var bottom: float = lot_bounds.position.y + lot_bounds.size.y + PERIM_OFFSET
	return Rect2(Vector2(left, top), Vector2(right - left, bottom - top))


func _build_route_to_slot(v: VehicleSpec, slot_idx: int, exit_pt: Vector2) -> void:
	## Builds a smooth, rounded-corner clockwise one-way loop route:
	## - Fixed mode: perim ring -> ROAD_Z Eastbound -> 90 deg North into fixed bay.
	## - Dynamic mode ("Paseo de las Mareas"): perim ring -> West staging (p_left, TIDE_COLLECT_Z) -> East into Tide-Walk entry (TIDE_LEFT_X, TIDE_COLLECT_Z).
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

	if station_strategy == STRATEGY_DYNAMIC:
		var entry_pt: Vector2 = Vector2(TIDE_LEFT_X, TIDE_COLLECT_Z)
		if on_top:
			raw_pts.append(Vector2(p_right, ROAD_Z))
			raw_pts.append(Vector2(p_right, p_bottom))
			raw_pts.append(Vector2(p_left, p_bottom))
			raw_pts.append(Vector2(p_left, TIDE_COLLECT_Z))
		elif on_right:
			raw_pts.append(Vector2(p_right, p_bottom))
			raw_pts.append(Vector2(p_left, p_bottom))
			raw_pts.append(Vector2(p_left, TIDE_COLLECT_Z))
		elif on_bottom:
			raw_pts.append(Vector2(p_left, p_bottom))
			raw_pts.append(Vector2(p_left, TIDE_COLLECT_Z))
		else:
			raw_pts.append(Vector2(p_left, TIDE_COLLECT_Z))
		raw_pts.append(entry_pt)
	else:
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
	var dp: Dictionary = GameFeelConfig.get_dash_profile_params(dash_profile)
	v.dash_cruise_speed = GameFeelConfig.compute_dash_speed_for_profile(path_len, dash_profile)
	v.current_speed = float(dp["launch_speed"])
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
	var y_bot: int = sim.height - _border_thickness - 1

	var col: SandCollector = null
	if station_strategy == STRATEGY_DYNAMIC:
		v.loop_s = 0.0
		v.loop_laps = 0
		v.loop_on_collect_pass = true
		v.prev_collect_grid_x = inner_lo
		v.loop_lap_start_hash = sim.get_state_hash()
		v.loop_lap_start_collected = v.collected_sand
		v.loop_stagnant_laps = 0
		var pose0: Dictionary = sample_tide_loop_pose(0.0)
		v.position = pose0["pos"]
		v.direction = pose0["dir"]
		var rad_cells: int = _compute_local_radius_cells(v.vehicle_type, inner_hi - inner_lo + 1)
		col = SandCollector.new(
			v.id,
			v.color_id,
			v.get_physical_capacity(),
			_collector_flow,
			inner_lo,
			clampi(inner_lo + rad_cells, inner_lo, inner_hi),
			y_bot,
			inner_lo
		)
		col.tap_order = v.tap_order
		col.active = true
	else:
		var pref_x: int = inner_lo + int(round(((float(slot_idx) + 0.5) / float(STATION_SLOT_COUNT)) * inner_w))
		col = SandCollector.new(
			v.id,
			v.color_id,
			v.get_physical_capacity(),
			_collector_flow,
			inner_lo,
			inner_hi,
			y_bot,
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


func _compute_local_radius_cells(vehicle_type: int, inner_span: int) -> int:
	var ratio: float = GameFeelConfig.get_local_extraction_radius_ratio(vehicle_type)
	return maxi(2, int(round(float(maxi(4, inner_span)) * ratio)))


func _update_dynamic_collectors() -> void:
	if station_strategy != STRATEGY_DYNAMIC:
		return
	var inner_lo: int = _border_thickness
	var inner_hi: int = sim.width - _border_thickness - 1
	var inner_span: int = maxi(1, inner_hi - inner_lo)
	var y_bot: int = sim.height - _border_thickness - 1

	for sl: Dictionary in slots:
		if int(sl["state"]) != SlotState.OCCUPIED:
			continue
		var col: SandCollector = sl["collector"]
		var v: VehicleSpec = find_vehicle(str(sl["occupant_id"]))
		if col == null or v == null or not v.is_looping_station():
			continue
		if v.loop_s < TIDE_COLLECT_LEN:
			var u: float = clampf(v.loop_s / TIDE_COLLECT_LEN, 0.0, 1.0)
			var center_x: int = inner_lo + int(round(u * float(inner_span)))
			var rad: int = _compute_local_radius_cells(v.vehicle_type, inner_span + 1)
			# Swept extraction band between ticks guarantees zero skipped grains at any FPS or x1.75 speed!
			var sweep_lo: int = center_x
			var sweep_hi: int = center_x
			if v.prev_collect_grid_x >= inner_lo and v.prev_collect_grid_x <= center_x:
				sweep_lo = v.prev_collect_grid_x
			v.prev_collect_grid_x = center_x
			var x_lo: int = clampi(sweep_lo - rad, inner_lo, inner_hi)
			var x_hi: int = clampi(sweep_hi + rad, inner_lo, inner_hi)
			col.set_region(x_lo, x_hi, y_bot, center_x)
			col.active = true
			v.loop_on_collect_pass = true
		else:
			col.active = false
			v.loop_on_collect_pass = false
			v.prev_collect_grid_x = -1


func _sync_sim_collectors() -> void:
	var active_list: Array[SandCollector] = []
	for sl: Dictionary in slots:
		var col: SandCollector = sl["collector"]
		if col != null:
			active_list.append(col)
	sim.set_collectors(active_list)


func _start_vehicle_departure(v: VehicleSpec) -> void:
	## Transitions slot OCCUPIED -> RELEASING.
	## CRITICAL M3/M10 RULE: Slot is NOT marked AVAILABLE until v physically clears the bay/promenade onto DEPART_ROAD_Z!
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

	v.loop_s = -1.0
	v.loop_on_collect_pass = false
	v.prev_collect_grid_x = -1
	v.state = VehicleSpec.VehicleState.DEPARTING_STATION
	var dp: Dictionary = GameFeelConfig.get_dash_profile_params(dash_profile)
	v.current_speed = float(dp["launch_speed"])
	v.is_waiting_traffic = false
	var dep_raw: Array[Vector2] = []
	if station_strategy == STRATEGY_DYNAMIC:
		# Smooth diagonal peel-off North-East onto DEPART_ROAD_Z so trailing Tide-Walk vehicles keep flowing!
		var peel_x: float = minf(exit_road_x - 2.0, v.position.x + 1.35)
		dep_raw = [
			v.position,
			Vector2(peel_x, DEPART_ROAD_Z),
			Vector2(exit_road_x, DEPART_ROAD_Z),
		]
	else:
		# Drive-through forward exit: pull straight North out of bay onto DEPART_ROAD_Z, then turn East off-screen!
		dep_raw = [
			v.position,
			Vector2(v.position.x, DEPART_ROAD_Z),
			Vector2(exit_road_x, DEPART_ROAD_Z),
		]
	v.waypoints = _smooth_polyline_corners(dep_raw, TURN_RADIUS)
	v.dash_cruise_speed = GameFeelConfig.compute_dash_speed_for_profile(_compute_polyline_length(v.position, v.waypoints), dash_profile)
	v.waypoint_index = 0
	_quiet_deadlock_ticks = 0
	_sealed_deadlock_ticks = 0
	_idle_deadlock_ticks = 0
	_last_events.append({
		"type": "vehicle_full_departing",
		"vehicle_id": v.id,
		"slot": slot_idx,
		"collected": v.collected_sand,
	})


func _check_releasing_slots_physical_clearance() -> void:
	## Promotes a slot from RELEASING -> AVAILABLE ONLY once its departing vehicle's entire OBB
	## has physically cleared the bay / promenade footprint.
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
			var corners: Array[Vector2] = dv.get_corners_2d(0.10)
			var max_z: float = -INF
			var min_x: float = INF
			for c: Vector2 in corners:
				if c.y > max_z:
					max_z = c.y
				if c.x < min_x:
					min_x = c.x
			if station_strategy == STRATEGY_DYNAMIC:
				if max_z <= TIDE_COLLECT_Z - 1.05 or min_x >= TIDE_RIGHT_X + 2.4:
					cleared = true
			else:
				var bay_x: float = STATION_SLOT_XS[i]
				var bay_north_edge: float = STATION_Z - 1.90
				var bay_east_edge: float = bay_x + 1.05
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
		is_fast_forwarding = false
		return

	# Dynamic strategy runs strictly on fixed-dt ticks for 30/60/120 FPS determinism and x1.75 fast-forward!
	if station_strategy == STRATEGY_DYNAMIC:
		is_fast_forwarding = auto_fast_forward and is_mandatory_wait()
		var speed_mult: float = GameFeelConfig.TIDE_FAST_FORWARD_MULT if is_fast_forwarding else 1.0
		var base_cap: int = _profile_max_sim_steps if max_sim_steps < 0 else maxi(max_sim_steps, _profile_max_sim_steps)
		var eff_cap: int = maxi(4, int(ceil(float(base_cap) * speed_mult * 2.0)))
		_sim_accum += delta * speed_mult
		var max_accum: float = _sim_fixed_dt * float(eff_cap)
		if _sim_accum > max_accum:
			_sim_accum = max_accum
		var steps: int = 0
		while _sim_accum >= _sim_fixed_dt and steps < eff_cap and state == SessionState.PLAYING:
			_sim_accum -= _sim_fixed_dt
			step_fixed(_sim_fixed_dt)
			steps += 1
		return

	# M9 Fixed strategy (100% preserved)
	is_fast_forwarding = false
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
	var max_accum2: float = _sim_fixed_dt * float(maxi(1, eff_max_steps))
	if _sim_accum > max_accum2:
		_sim_accum = max_accum2
	var steps2: int = 0
	while _sim_accum >= _sim_fixed_dt and steps2 < eff_max_steps:
		_sim_accum -= _sim_fixed_dt
		step_logic_tick()
		steps2 += 1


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

	if station_strategy == STRATEGY_DYNAMIC:
		if pos.y < p_top - 0.50:
			return 2.0 * (w + h) + (p_top - pos.y) + maxf(0.0, pos.x - p_left)
		var d_top_d: float = absf(pos.y - p_top)
		var d_right_d: float = absf(pos.x - p_right)
		var d_bottom_d: float = absf(pos.y - p_bottom)
		var d_left_d: float = absf(pos.x - p_left)
		var md: float = minf(minf(d_top_d, d_right_d), minf(d_bottom_d, d_left_d))
		if md == d_left_d:
			return 2.0 * w + h + clampf(p_bottom - pos.y, 0.0, h)
		if md == d_bottom_d:
			return w + h + clampf(p_right - pos.x, 0.0, w)
		if md == d_right_d:
			return w + clampf(pos.y - p_top, 0.0, h)
		return clampf(pos.x - p_left, 0.0, w)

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
	var loopers: Array[VehicleSpec] = []
	for v: VehicleSpec in vehicles:
		if not v.is_active_in_world():
			continue
		_frame_active_vehicles.append(v)
		if v.is_in_transit():
			movers.append(v)
			_frame_prio_map[v.id] = _priority_key(v)
		elif station_strategy == STRATEGY_DYNAMIC and v.is_looping_station():
			loopers.append(v)

	# 1. Advance dynamic Tide-Walk loopers first (continuous non-overtaking circulation)
	if not loopers.is_empty():
		_advance_tide_loop_vehicles(loopers, delta)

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


func _advance_tide_loop_vehicles(loopers: Array[VehicleSpec], delta: float) -> void:
	## Deterministic, collision-free, non-overtaking circulation along "Paseo de las Mareas".
	## Every looping vehicle advances along exact 1D loop coordinate s in [0, TIDE_LOOP_LEN)
	## with strict minimum arc-length gap + exact 4-axis SAT guard against departing/entering traffic.
	loopers.sort_custom(func(a: VehicleSpec, b: VehicleSpec) -> bool:
		if absf(a.loop_s - b.loop_s) > 0.001:
			return a.loop_s > b.loop_s
		return a.tap_order < b.tap_order
	)
	# Courtesy merge-gap window: if a vehicle has waited >= 20 ticks at the West Tide-Walk staging gate,
	# loopers on the South straightaway [TIDE_LOOP_LEN-10.6, TIDE_LOOP_LEN-7.4] yield politely before req_behind
	# so every looper already on the West arc clears cleanly and a guaranteed collision-free gap opens!
	var has_entry_waiter: bool = false
	for av: VehicleSpec in _frame_active_vehicles:
		if av.state == VehicleSpec.VehicleState.TRAVELING_TO_SLOT and av.wait_ticks >= 20 and av.position.y <= TIDE_COLLECT_Z + 1.2 and av.position.x <= TIDE_LEFT_X - TIDE_ARC_RADIUS:
			has_entry_waiter = true
			break

	var base_budget: float = tide_loop_speed * delta
	for v: VehicleSpec in loopers:
		if has_entry_waiter and v.loop_s >= TIDE_LOOP_LEN - 10.6 and v.loop_s <= TIDE_LOOP_LEN - 7.4:
			v.current_speed = 0.0
			v.is_waiting_traffic = true
			continue
		var rem_budget: float = base_budget
		var moved_any: bool = false
		while rem_budget > 0.0001:
			var step_s: float = minf(rem_budget, MAX_SUBSTEP_DIST)
			var old_s: float = v.loop_s
			var cand_s: float = fposmod(old_s + step_s, TIDE_LOOP_LEN)

			# Strict non-overtaking arc spacing against every other looper ahead on the closed ring
			var blocked_ring: bool = false
			for other: VehicleSpec in loopers:
				if other == v:
					continue
				var gap_now: float = fposmod(other.loop_s - old_s, TIDE_LOOP_LEN)
				var gap_next: float = fposmod(other.loop_s - cand_s, TIDE_LOOP_LEN)
				var min_arc: float = (v.get_length() + other.get_length()) * 0.5 + 0.85
				if gap_now < min_arc + 1.5 and (gap_next < min_arc or gap_next > gap_now):
					blocked_ring = true
					break
			if blocked_ring:
				break

			var pose: Dictionary = sample_tide_loop_pose(cand_s)
			var cand_pos: Vector2 = pose["pos"]
			var cand_dir: Vector2 = pose["dir"]

			# Exact 4-axis SAT guard against every other active vehicle (including departing & entering vehicles)
			var hit_other: bool = false
			for other_a: VehicleSpec in _frame_active_vehicles:
				if other_a == v:
					continue
				if VehicleBlocker.swept_step_collides(v, v.position, cand_pos, v.direction, cand_dir, other_a, 0.14):
					hit_other = true
					break
			if hit_other:
				break

			v.loop_s = cand_s
			v.position = cand_pos
			v.direction = cand_dir
			v.current_speed = tide_loop_speed
			v.is_waiting_traffic = false
			rem_budget -= step_s
			moved_any = true

			# Full lap completion check (wrapped past s=0)
			if cand_s < old_s:
				v.loop_laps += 1
				var cur_hash: int = sim.get_state_hash()
				if v.collected_sand == v.loop_lap_start_collected and cur_hash == v.loop_lap_start_hash and sim.active_particles == 0 and sim.active_chunks == 0:
					v.loop_stagnant_laps += 1
				else:
					v.loop_stagnant_laps = 0
					v.loop_lap_start_hash = cur_hash
					v.loop_lap_start_collected = v.collected_sand
				_last_events.append({
					"type": "vehicle_lap_completed",
					"vehicle_id": v.id,
					"laps": v.loop_laps,
					"fill_ratio": v.get_fill_ratio(),
				})
		if not moved_any:
			v.current_speed = 0.0
			v.is_waiting_traffic = true


func _is_tide_entry_blocked(v: VehicleSpec) -> bool:
	## Holds an arriving vehicle cleanly at entry_hold_x (West staging lane) if any looping vehicle
	## could reach the West arc during the vehicle's closing transit to s=0 (provably deadlock-free!).
	var v_half: float = v.get_length() * 0.5
	var entry_pose: Dictionary = sample_tide_loop_pose(0.0)
	var entry_pos: Vector2 = entry_pose["pos"]
	for other: VehicleSpec in _frame_active_vehicles:
		if other == v:
			continue
		if other.is_looping_station():
			var req_ahead: float = v_half + other.get_length() * 0.5 + 0.75
			var req_behind: float = v_half + other.get_length() * 0.5 + 3.40
			if other.loop_s < req_ahead or other.loop_s > (TIDE_LOOP_LEN - req_behind):
				return true
		elif other.state == VehicleSpec.VehicleState.DEPARTING_STATION:
			if other.position.distance_to(entry_pos) < (v.get_turning_radius() + other.get_turning_radius() + 0.85):
				return true
	return false


func _advance_single_vehicle_safely(v: VehicleSpec, delta: float, my_prio: float) -> void:
	# Snappy adaptive dash acceleration + smooth ease-out deceleration into the station bay / promenade
	var dp: Dictionary = GameFeelConfig.get_dash_profile_params(dash_profile)
	var cruise_spd: float = v.get_effective_cruise_speed()
	var target_spd: float = cruise_spd
	var dist_to_end: float = _remaining_path_distance(v)
	if v.state == VehicleSpec.VehicleState.TRAVELING_TO_SLOT and dist_to_end < GameFeelConfig.BAY_BRAKE_DISTANCE:
		var brake_u: float = clampf(dist_to_end / GameFeelConfig.BAY_BRAKE_DISTANCE, 0.0, 1.0)
		var end_spd: float = tide_loop_speed if station_strategy == STRATEGY_DYNAMIC else GameFeelConfig.BAY_ARRIVAL_SPEED
		target_spd = lerpf(end_spd, cruise_spd, pow(brake_u, 0.65))

	if not v.is_waiting_traffic:
		v.current_speed = minf(target_spd, v.current_speed + float(dp["accel_rate"]) * delta)
	else:
		# Responsive probe speed so waiting vehicles launch back to dash speed the instant road clears
		v.current_speed = maxf(GameFeelConfig.DASH_WAIT_PROBE_SPEED, v.current_speed - float(dp["decel_rate"]) * delta)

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

		# Dynamic Tide-Walk West entry merge guard (holds cleanly 1.80u clear of West arc tail-swing envelope)
		if station_strategy == STRATEGY_DYNAMIC and v.state == VehicleSpec.VehicleState.TRAVELING_TO_SLOT:
			var entry_hold_x: float = TIDE_LEFT_X - TIDE_ARC_RADIUS - v.get_length() * 0.5 - 1.80
			if v.position.y <= TIDE_COLLECT_Z + 1.2 and v.position.x <= entry_hold_x and cand_pos.x > entry_hold_x:
				if _is_tide_entry_blocked(v):
					blocked_now = true
					v.current_speed = 0.0
					break

		# Merge-box reservation BEFORE pulling out of station bay onto DEPART_ROAD_Z
		# Holds nose at least 1.35u South of DEPART_ROAD_Z so passing Eastbound traffic is NEVER obstructed!
		if v.state == VehicleSpec.VehicleState.DEPARTING_STATION:
			var bay_hold_z: float = (DEPART_ROAD_Z + 1.10) if station_strategy == STRATEGY_DYNAMIC else (DEPART_ROAD_Z + 1.35 + v.get_length() * 0.5)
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
			v.direction = VehicleSpec.DIR_E if station_strategy == STRATEGY_DYNAMIC else VehicleSpec.DIR_N
			v.current_speed = tide_loop_speed if station_strategy == STRATEGY_DYNAMIC else 0.0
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


func build_defeat_diagnosis(reason: String) -> Dictionary:
	## Explains the exact simulation proof behind a defeat (accessible bottom colors vs occupied slot colors).
	var accessible_counts: PackedInt32Array = sim.get_bottom_accessible_colors(
		sim.height - _border_thickness - 1,
		_border_thickness,
		sim.width - _border_thickness - 1
	)
	var accessible_colors: Array[int] = []
	for cid: int in range(1, 7):
		if accessible_counts[cid] > 0:
			accessible_colors.append(cid)
	var station_colors: Array[int] = []
	var wanted_mask: int = 0
	for sl: Dictionary in slots:
		var col: SandCollector = sl["collector"]
		if col != null and not col.is_full():
			if not station_colors.has(col.color_id):
				station_colors.append(col.color_id)
			if col.color_id >= 1 and col.color_id <= 30:
				wanted_mask |= (1 << col.color_id)
	var parked_left: int = 0
	for v: VehicleSpec in vehicles:
		if v.is_parked():
			parked_left += 1
	return {
		"reason": reason,
		"strategy": station_strategy,
		"rules_version": rules_version,
		"accessible_colors": accessible_colors,
		"station_colors": station_colors,
		"sealed_floor": sim.is_extraction_floor_sealed_for_colors(_border_thickness, wanted_mask),
		"remaining_particles": sim.total_particles,
		"parked_remaining": parked_left,
		"occupied_slots": get_reserved_slot_count(),
	}


func step_logic_tick() -> void:
	if state != SessionState.PLAYING:
		return

	if station_strategy == STRATEGY_DYNAMIC:
		_update_dynamic_collectors()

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
			if col.state == SandCollector.CollectorState.COLLECTING or col.last_extracted_count > 0:
				any_collecting = true
				v.loop_stagnant_laps = 0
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
	if _has_vehicle_in_transit() or get_releasing_slot_count() > 0 or any_collecting or has_technical_traffic_stall():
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

	if station_strategy == STRATEGY_DYNAMIC:
		# M10.2 Real Non-Timer-Only Defeat Proof for Paseo de las Mareas:
		# 5/5 occupied can still be recoverable while looping vehicles return to matching bottom sand!
		# Proof A: Packed bottom row has zero empty cells & zero grains matching ANY looping vehicle color.
		# Proof B: Sand is completely settled AND every looping vehicle completed >= 1 full stabilized lap
		#          with zero extraction and identical sand state hash (repeated deterministic state).
		var wanted_mask: int = 0
		var all_stagnant_cycle: bool = true
		var looper_count: int = 0
		for sl: Dictionary in slots:
			if int(sl["state"]) == SlotState.OCCUPIED:
				var col_d: SandCollector = sl["collector"]
				var vd: VehicleSpec = find_vehicle(str(sl["occupant_id"]))
				if col_d != null and not col_d.is_full() and col_d.color_id >= 1 and col_d.color_id <= 30:
					wanted_mask |= (1 << col_d.color_id)
				if vd != null and vd.is_looping_station():
					looper_count += 1
					if vd.loop_stagnant_laps < 1:
						all_stagnant_cycle = false

		if sim.is_extraction_floor_sealed_for_colors(_border_thickness, wanted_mask):
			_sealed_deadlock_ticks += 1
			if (sim.active_particles == 0 and sim.active_chunks == 0 and _sealed_deadlock_ticks >= DEADLOCK_QUIET_TICKS) or _sealed_deadlock_ticks >= SEALED_FLOOR_DEADLOCK_TICKS:
				defeat_diagnosis = build_defeat_diagnosis("deadlock_sealed_floor")
				state = SessionState.DEFEAT
				_last_events.append({"type": "defeat", "reason": "deadlock_sealed_floor", "diagnosis": defeat_diagnosis})
			return
		_sealed_deadlock_ticks = 0

		if sim.active_particles == 0 and sim.active_chunks == 0 and looper_count > 0 and all_stagnant_cycle:
			defeat_diagnosis = build_defeat_diagnosis("deadlock_full_cycle_inaccessible")
			state = SessionState.DEFEAT
			_last_events.append({"type": "defeat", "reason": "deadlock_full_cycle_inaccessible", "diagnosis": defeat_diagnosis})
		return

	# Fixed-station M9 genuine Defeat proofs (preserved + enriched with defeat_diagnosis):
	if sim.active_particles == 0 and sim.active_chunks == 0:
		_quiet_deadlock_ticks += 1
		if _quiet_deadlock_ticks >= DEADLOCK_QUIET_TICKS:
			defeat_diagnosis = build_defeat_diagnosis("deadlock")
			state = SessionState.DEFEAT
			_last_events.append({"type": "defeat", "reason": "deadlock", "diagnosis": defeat_diagnosis})
		return

	_quiet_deadlock_ticks = 0
	if sim.is_extraction_floor_sealed(_border_thickness):
		_sealed_deadlock_ticks += 1
		if _sealed_deadlock_ticks >= SEALED_FLOOR_DEADLOCK_TICKS:
			defeat_diagnosis = build_defeat_diagnosis("deadlock_sealed_floor")
			state = SessionState.DEFEAT
			_last_events.append({"type": "defeat", "reason": "deadlock_sealed_floor", "diagnosis": defeat_diagnosis})
		return
	else:
		_sealed_deadlock_ticks = 0

	_idle_deadlock_ticks += 1
	if _idle_deadlock_ticks >= IDLE_COLLECTION_DEADLOCK_TICKS:
		defeat_diagnosis = build_defeat_diagnosis("deadlock_no_collection")
		state = SessionState.DEFEAT
		_last_events.append({"type": "defeat", "reason": "deadlock_no_collection", "diagnosis": defeat_diagnosis})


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
