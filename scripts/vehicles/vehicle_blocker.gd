class_name VehicleBlocker
extends RefCounted

## Exact 2D Separating Axis Theorem (SAT) swept-OBB collision & blocking detector.
## Supports all 8 orientations (cardinal + diagonal), full vehicle body dimensions,
## irregular parking layouts, and full-path trajectory verification without PhysicsServer3D.


static func _project_corners(corners: Array[Vector2], axis: Vector2) -> Vector2:
	var lo: float = INF
	var hi: float = -INF
	for c: Vector2 in corners:
		var p: float = c.dot(axis)
		if p < lo:
			lo = p
		if p > hi:
			hi = p
	return Vector2(lo, hi)


static func _obbs_intersect(
	corners_a: Array[Vector2],
	axes_a: Array[Vector2],
	corners_b: Array[Vector2],
	axes_b: Array[Vector2],
	eps: float = 0.001
) -> bool:
	for axis: Vector2 in axes_a:
		var pa: Vector2 = _project_corners(corners_a, axis)
		var pb: Vector2 = _project_corners(corners_b, axis)
		if pa.y <= pb.x + eps or pb.y <= pa.x + eps:
			return false
	for axis: Vector2 in axes_b:
		var pa: Vector2 = _project_corners(corners_a, axis)
		var pb: Vector2 = _project_corners(corners_b, axis)
		if pa.y <= pb.x + eps or pb.y <= pa.x + eps:
			return false
	return true


static func _build_swept_corners(
	pos: Vector2,
	fwd: Vector2,
	right: Vector2,
	half_l: float,
	half_w: float,
	travel_dist: float
) -> Array[Vector2]:
	## Builds exact 2D OBB covering the vehicle from its current rear bumper (-half_l)
	## all the way to its front bumper after moving forward by travel_dist (+half_l + travel_dist).
	var rear_pt: Vector2 = pos - fwd * half_l
	var front_pt: Vector2 = pos + fwd * (half_l + travel_dist)
	var r_vec: Vector2 = right * half_w
	return [
		front_pt + r_vec,
		front_pt - r_vec,
		rear_pt - r_vec,
		rear_pt + r_vec,
	]


static func obbs_overlap_static(a: VehicleSpec, b: VehicleSpec, margin: float = 0.04) -> bool:
	## Exact static OBB overlap check (used by level validator to ensure zero initial intersections).
	if a == null or b == null or a == b:
		return false
	var fa: Vector2 = a.direction.normalized()
	var ra: Vector2 = Vector2(-fa.y, fa.x)
	var fb: Vector2 = b.direction.normalized()
	var rb: Vector2 = Vector2(-fb.y, fb.x)
	return _obbs_intersect(
		a.get_corners_2d(-margin * 0.5),
		[fa, ra],
		b.get_corners_2d(-margin * 0.5),
		[fb, rb]
	)


static func check_path(
	vehicle: VehicleSpec,
	all_vehicles: Array[VehicleSpec],
	exit_distance: float = 16.0,
	margin: float = 0.08
) -> Dictionary:
	## Sweeps vehicle's full oriented body along vehicle.direction up to exit_distance.
	## Uses exact 4-axis SAT so diagonal & cardinal vehicles never suffer false positives or tunneling.
	var fwd: Vector2 = vehicle.direction.normalized()
	var right: Vector2 = Vector2(-fwd.y, fwd.x)
	var half_l: float = vehicle.get_length() * 0.5
	var half_w: float = maxf(0.05, vehicle.get_width() * 0.5 - margin)
	var axes_a: Array[Vector2] = [fwd, right]
	var full_swept: Array[Vector2] = _build_swept_corners(
		vehicle.position, fwd, right, half_l, half_w, exit_distance
	)

	var blocked: bool = false
	var blocker_id: String = ""
	var max_travel: float = exit_distance

	for other: VehicleSpec in all_vehicles:
		if other == null or other == vehicle or other.id == vehicle.id:
			continue
		if not other.is_occupying_lot():
			continue

		var other_corners: Array[Vector2] = other.get_corners_2d(0.0)
		var other_fwd: Vector2 = other.direction.normalized()
		var other_right: Vector2 = Vector2(-other_fwd.y, other_fwd.x)
		var axes_b: Array[Vector2] = [other_fwd, other_right]

		# Ignore vehicles strictly behind our current rear bumper
		var proj_other_f: Vector2 = _project_corners(other_corners, fwd)
		var rear_limit: float = vehicle.position.dot(fwd) - half_l + margin
		if proj_other_f.y <= rear_limit:
			continue

		# Exact 4-axis SAT test against full swept corridor
		if not _obbs_intersect(full_swept, axes_a, other_corners, axes_b):
			continue

		# Find exact safe travel distance before contact via 12-step binary search (<0.004 precision)
		var lo: float = 0.0
		var hi: float = exit_distance
		for _step: int in range(12):
			var mid: float = (lo + hi) * 0.5
			var test_box: Array[Vector2] = _build_swept_corners(
				vehicle.position, fwd, right, half_l, half_w, mid
			)
			if _obbs_intersect(test_box, axes_a, other_corners, axes_b):
				hi = mid
			else:
				lo = mid

		var allowed: float = maxf(0.0, lo - margin)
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
	exit_distance: float = 16.0,
	margin: float = 0.08
) -> bool:
	var result: Dictionary = check_path(vehicle, all_vehicles, exit_distance, margin)
	return not bool(result["blocked"])


static func try_move_rectilinear(
	vehicle: VehicleSpec,
	all_vehicles: Array[VehicleSpec],
	step_distance: float,
	exit_distance: float = 16.0,
	margin: float = 0.08
) -> Dictionary:
	## Moves vehicle strictly along its arrow direction ONLY when its entire exit corridor is clear.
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
