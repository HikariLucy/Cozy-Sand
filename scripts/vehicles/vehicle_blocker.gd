class_name VehicleBlocker
extends RefCounted

## Pure geometric swept-corridor blocking detector for vehicles on the XZ plane.
## Works with axis-aligned and rotated/irregular vehicle layouts without requiring PhysicsServer3D.


static func check_path(
	vehicle: VehicleSpec,
	all_vehicles: Array[VehicleSpec],
	exit_distance: float = 14.0,
	margin: float = 0.08
) -> Dictionary:
	var fwd: Vector2 = vehicle.direction.normalized()
	var right: Vector2 = Vector2(-fwd.y, fwd.x)
	var half_l: float = vehicle.get_length() * 0.5
	var half_w: float = vehicle.get_width() * 0.5

	var blocked: bool = false
	var blocker_id: String = ""
	var max_travel: float = exit_distance

	for other: VehicleSpec in all_vehicles:
		if other == null or other == vehicle or other.id == vehicle.id or other.exited:
			continue

		var corners: Array[Vector2] = other.get_corners_2d()
		var min_f: float = INF
		var max_f: float = -INF
		var min_r: float = INF
		var max_r: float = -INF

		for corner: Vector2 in corners:
			var rel: Vector2 = corner - vehicle.position
			var pf: float = rel.dot(fwd)
			var pr: float = rel.dot(right)
			if pf < min_f:
				min_f = pf
			if pf > max_f:
				max_f = pf
			if pr < min_r:
				min_r = pr
			if pr > max_r:
				max_r = pr

		# Check if other vehicle overlaps our lateral corridor
		if max_r <= -half_w + margin or min_r >= half_w - margin:
			continue

		# Ignore vehicles strictly behind our rear bumper
		if max_f <= -half_l + margin:
			continue

		# Compute clearance from our front bumper to other vehicle's nearest point along fwd
		var gap: float = min_f - half_l
		if gap < exit_distance:
			var allowed: float = maxf(0.0, gap - margin)
			if not blocked or allowed < max_travel:
				blocked = true
				blocker_id = other.id
				max_travel = allowed

	return {
		"blocked": blocked,
		"blocker_id": blocker_id,
		"max_travel_distance": max_travel,
	}


static func can_exit(
	vehicle: VehicleSpec,
	all_vehicles: Array[VehicleSpec],
	exit_distance: float = 14.0,
	margin: float = 0.08
) -> bool:
	var result: Dictionary = check_path(vehicle, all_vehicles, exit_distance, margin)
	return not bool(result["blocked"])


static func try_move_rectilinear(
	vehicle: VehicleSpec,
	all_vehicles: Array[VehicleSpec],
	step_distance: float,
	exit_distance: float = 14.0,
	margin: float = 0.08
) -> Dictionary:
	## Moves vehicle strictly along its arrow direction ONLY when its exit corridor is unobstructed.
	var check: Dictionary = check_path(vehicle, all_vehicles, exit_distance, margin)
	if bool(check["blocked"]):
		return {
			"moved": false,
			"blocked": true,
			"blocker_id": str(check["blocker_id"]),
			"distance_moved": 0.0,
		}
	var dist: float = maxf(0.0, step_distance)
	vehicle.position += vehicle.direction.normalized() * dist
	return {
		"moved": dist > 0.0,
		"blocked": false,
		"blocker_id": "",
		"distance_moved": dist,
	}
