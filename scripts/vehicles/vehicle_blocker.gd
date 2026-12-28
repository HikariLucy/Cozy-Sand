class_name VehicleBlocker
extends RefCounted

## Exact 2D Separating Axis Theorem (SAT) swept-OBB collision, blocking, and live-traffic detector.
## Supports all 8 orientations (cardinal + diagonal), full vehicle body dimensions,
## curved-turn swept micro-step collision checking, and exact clearance calculation without PhysicsServer3D.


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


static func obbs_overlap_poses(
	pos_a: Vector2,
	dir_a: Vector2,
	spec_a: VehicleSpec,
	pos_b: Vector2,
	dir_b: Vector2,
	spec_b: VehicleSpec,
	safety_padding: float = 0.0
) -> bool:
	## Exact 4-axis SAT test between two arbitrary oriented poses (with optional safety inflation).
	if spec_a == null or spec_b == null:
		return false
	var fa: Vector2 = dir_a.normalized() if dir_a.length_squared() > 0.0001 else Vector2.RIGHT
	var ra: Vector2 = Vector2(-fa.y, fa.x)
	var fb: Vector2 = dir_b.normalized() if dir_b.length_squared() > 0.0001 else Vector2.RIGHT
	var rb: Vector2 = Vector2(-fb.y, fb.x)
	var half_pad: float = safety_padding * 0.5
	return _obbs_intersect(
		spec_a.get_corners_at(pos_a, fa, half_pad),
		[fa, ra],
		spec_b.get_corners_at(pos_b, fb, half_pad),
		[fb, rb],
		0.0005
	)


static func obbs_overlap_exact(a: VehicleSpec, b: VehicleSpec, safety_padding: float = 0.0) -> bool:
	## True if current physical OBBs of a and b intersect (safety_padding=0 tests real geometric overlap).
	if a == null or b == null or a == b or a.id == b.id:
		return false
	if not a.is_active_in_world() or not b.is_active_in_world():
		return false
	return obbs_overlap_poses(a.position, a.direction, a, b.position, b.direction, b, safety_padding)


static func swept_step_collides(
	spec_a: VehicleSpec,
	from_pos: Vector2,
	to_pos: Vector2,
	from_dir: Vector2,
	to_dir: Vector2,
	other: VehicleSpec,
	safety_padding: float = 0.14
) -> bool:
	## Verifies a moving & rotating vehicle's full OBB across a micro-step (start/mid/end + swept corridor)
	## against another active vehicle. Prevents tunneling, corner-clipping on turns, and rear-ending.
	if spec_a == null or other == null or spec_a == other or spec_a.id == other.id:
		return false
	if not other.is_active_in_world():
		return false

	# Fast bounding-circle rejection before exact SAT
	var delta_v: Vector2 = to_pos - from_pos
	var step_dist: float = delta_v.length()
	var max_reach: float = spec_a.get_turning_radius() + other.get_turning_radius() + safety_padding + step_dist + 0.25
	var max_reach_sq: float = max_reach * max_reach
	if from_pos.distance_squared_to(other.position) > max_reach_sq and to_pos.distance_squared_to(other.position) > max_reach_sq:
		return false

	# Straight-line fast path (~95% of traffic substeps): one swept OBB strictly contains start, mid, and end!
	if step_dist > 0.01 and from_dir.dot(to_dir) > 0.999:
		var fwd_s: Vector2 = to_dir.normalized()
		var right_s: Vector2 = Vector2(-fwd_s.y, fwd_s.x)
		var half_pad_s: float = safety_padding * 0.5
		var swept_s: Array[Vector2] = _build_swept_corners(
			from_pos,
			fwd_s,
			right_s,
			spec_a.get_length() * 0.5 + half_pad_s,
			spec_a.get_width() * 0.5 + half_pad_s,
			step_dist
		)
		var fb_s: Vector2 = other.direction.normalized()
		var rb_s: Vector2 = Vector2(-fb_s.y, fb_s.x)
		return _obbs_intersect(swept_s, [fwd_s, right_s], other.get_corners_2d(half_pad_s), [fb_s, rb_s], 0.0005)

	# Curved / turning micro-step: test end pose, mid rotation pose, and swept corridor
	if obbs_overlap_poses(to_pos, to_dir, spec_a, other.position, other.direction, other, safety_padding):
		return true
	var mid_pos: Vector2 = (from_pos + to_pos) * 0.5
	var mid_dir: Vector2 = (from_dir + to_dir)
	if mid_dir.length_squared() < 0.0001:
		mid_dir = to_dir
	else:
		mid_dir = mid_dir.normalized()
	if obbs_overlap_poses(mid_pos, mid_dir, spec_a, other.position, other.direction, other, safety_padding):
		return true

	if step_dist > 0.04:
		var fwd: Vector2 = to_dir.normalized()
		var right: Vector2 = Vector2(-fwd.y, fwd.x)
		var half_pad: float = safety_padding * 0.5
		var swept_c: Array[Vector2] = _build_swept_corners(
			from_pos,
			fwd,
			right,
			spec_a.get_length() * 0.5 + half_pad,
			spec_a.get_width() * 0.5 + half_pad,
			step_dist
		)
		var fb: Vector2 = other.direction.normalized()
		var rb: Vector2 = Vector2(-fb.y, fb.x)
		if _obbs_intersect(swept_c, [fwd, right], other.get_corners_2d(half_pad), [fb, rb], 0.0005):
			return true

	return false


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
	margin: float = 0.0
) -> Dictionary:
	## Sweeps vehicle's full oriented body along vehicle.direction up to exit_distance.
	## Uses exact 4-axis SAT so diagonal & cardinal vehicles never suffer false positives or tunneling.
	## When margin <= 0.0, inflates swept width by +0.015 so dispatch clearance is strictly stricter than
	## motion clearance (+0.005) and exact zero-shrink collision auditing (0.000).
	var fwd: Vector2 = vehicle.direction.normalized()
	var right: Vector2 = Vector2(-fwd.y, fwd.x)
	var half_l: float = vehicle.get_length() * 0.5
	var body_pad: float = 0.015 if margin <= 0.0 else -margin
	var half_w: float = maxf(0.05, vehicle.get_width() * 0.5 + body_pad)
	var eff_margin: float = maxf(0.02, margin)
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
		var rear_limit: float = vehicle.position.dot(fwd) - half_l + eff_margin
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

		var allowed: float = maxf(0.0, lo - eff_margin)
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
	margin: float = 0.0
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
