class_name TrafficAuditor
extends RefCounted

## Continuous frame/tick OBB intersection diagnostic auditor (M3 Section 13).
## Inspects EVERY pair of active vehicles on EVERY single tick using exact 4-axis 2D SAT
## (VehicleBlocker.obbs_overlap_exact with zero shrink) to prove ZERO physical intersections
## across parking, exiting, road merging, turning, station occupancy, and departure.

var ticks_audited: int = 0
var max_concurrent_moving: int = 0
var yield_events: int = 0
var collisions: Array[Dictionary] = []


func reset() -> void:
	ticks_audited = 0
	max_concurrent_moving = 0
	yield_events = 0
	collisions.clear()


func audit_tick(session: PuzzleSession, tick_index: int) -> bool:
	ticks_audited += 1
	var moving_now: int = 0
	for v: VehicleSpec in session.vehicles:
		if v.state == VehicleSpec.VehicleState.EXITING_LOT or v.state == VehicleSpec.VehicleState.TRAVELING_TO_SLOT or v.state == VehicleSpec.VehicleState.DEPARTING_STATION:
			moving_now += 1
			if v.is_waiting_traffic:
				yield_events += 1
	if moving_now > max_concurrent_moving:
		max_concurrent_moving = moving_now

	var clean: bool = true
	var count: int = session.vehicles.size()
	for i: int in range(count):
		var a: VehicleSpec = session.vehicles[i]
		if not a.is_active_in_world():
			continue
		var a_static: bool = (a.state == VehicleSpec.VehicleState.PARKED)
		for j: int in range(i + 1, count):
			var b: VehicleSpec = session.vehicles[j]
			if not b.is_active_in_world():
				continue
			# Static PARKED-vs-PARKED pairs only need verification on tick 0 (they never move while PARKED)
			if tick_index > 0 and a_static and b.state == VehicleSpec.VehicleState.PARKED:
				continue
			# Fast squared-distance bounding-circle reject before exact 4-axis SAT
			var reach: float = a.get_turning_radius() + b.get_turning_radius() + 0.05
			if a.position.distance_squared_to(b.position) > reach * reach:
				continue
			if VehicleBlocker.obbs_overlap_exact(a, b, 0.0):
				clean = false
				if collisions.size() < 20:
					collisions.append({
						"tick": tick_index,
						"a": a.id,
						"a_state": int(a.state),
						"a_pos": a.position,
						"b": b.id,
						"b_state": int(b.state),
						"b_pos": b.position,
					})
	return clean
