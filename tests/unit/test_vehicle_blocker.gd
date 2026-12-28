class_name TestVehicleBlocker
extends RefCounted

## Unit tests for VehicleSpec and VehicleBlocker (M0.6).

var failures: Array[String] = []
var passed: int = 0


func _assert(cond: bool, msg: String) -> void:
	if cond:
		passed += 1
	else:
		failures.append(msg)


func run_all() -> Dictionary:
	test_vehicle_dimensions_distinct()
	test_blocked_vehicle_cannot_move()
	test_free_vehicle_moves_rectilinear()
	test_unblocking_after_blocker_exits()
	test_parallel_lane_does_not_false_block()
	return {"passed": passed, "failures": failures}


func test_vehicle_dimensions_distinct() -> void:
	var car: VehicleSpec = VehicleSpec.new("car", VehicleSpec.VehicleType.SMALL_CAR)
	var mini: VehicleSpec = VehicleSpec.new("mini", VehicleSpec.VehicleType.MINIBUS)
	var bus: VehicleSpec = VehicleSpec.new("bus", VehicleSpec.VehicleType.LONG_BUS)

	_assert(car.get_length() < mini.get_length(), "Dimensions: Small Car must be shorter than Minibus")
	_assert(mini.get_length() < bus.get_length(), "Dimensions: Minibus must be shorter than Long Bus")
	_assert(car.get_capacity() < mini.get_capacity() and mini.get_capacity() < bus.get_capacity(), "Capacity scales with vehicle class")


func test_blocked_vehicle_cannot_move() -> void:
	var bus: VehicleSpec = VehicleSpec.new(
		"bus_sky", VehicleSpec.VehicleType.LONG_BUS, AppConfig.COLOR_SKY,
		Vector2(0.0, -2.0), Vector2(1.0, 0.0)
	)
	var minibus: VehicleSpec = VehicleSpec.new(
		"minibus_rose", VehicleSpec.VehicleType.MINIBUS, AppConfig.COLOR_STRAWBERRY,
		Vector2(0.0, 1.0), Vector2(0.0, -1.0)
	)
	var all: Array[VehicleSpec] = [bus, minibus]

	var check: Dictionary = VehicleBlocker.check_path(minibus, all)
	_assert(bool(check["blocked"]) == true, "Blocking: Minibus facing Bus must be reported blocked")
	_assert(str(check["blocker_id"]) == "bus_sky", "Blocking: blocker_id must identify bus_sky")

	var pos_before: Vector2 = minibus.position
	var res: Dictionary = VehicleBlocker.try_move_rectilinear(minibus, all, 1.5)
	_assert(bool(res["moved"]) == false, "Blocking: try_move_rectilinear must refuse movement when blocked")
	_assert(minibus.position == pos_before, "Blocking: blocked vehicle position must stay unchanged")


func test_free_vehicle_moves_rectilinear() -> void:
	var bus: VehicleSpec = VehicleSpec.new(
		"bus_sky", VehicleSpec.VehicleType.LONG_BUS, AppConfig.COLOR_SKY,
		Vector2(0.0, -2.0), Vector2(1.0, 0.0)
	)
	var car_free: VehicleSpec = VehicleSpec.new(
		"car_mint", VehicleSpec.VehicleType.SMALL_CAR, AppConfig.COLOR_MINT,
		Vector2(3.5, 1.0), Vector2(0.0, -1.0)
	)
	var all: Array[VehicleSpec] = [bus, car_free]

	_assert(VehicleBlocker.can_exit(car_free, all), "Free path: car_mint in clear lane must be free")
	var start_pos: Vector2 = car_free.position
	var res: Dictionary = VehicleBlocker.try_move_rectilinear(car_free, all, 2.0)
	_assert(bool(res["moved"]) == true, "Free path: car_mint should move")
	_assert(car_free.position.is_equal_approx(start_pos + Vector2(0.0, -2.0)), "Free path: car_mint moved strictly along arrow")


func test_unblocking_after_blocker_exits() -> void:
	var bus: VehicleSpec = VehicleSpec.new(
		"bus_sky", VehicleSpec.VehicleType.LONG_BUS, AppConfig.COLOR_SKY,
		Vector2(0.0, -2.0), Vector2(1.0, 0.0)
	)
	var minibus: VehicleSpec = VehicleSpec.new(
		"minibus_rose", VehicleSpec.VehicleType.MINIBUS, AppConfig.COLOR_STRAWBERRY,
		Vector2(0.0, 1.0), Vector2(0.0, -1.0)
	)
	var all: Array[VehicleSpec] = [bus, minibus]

	_assert(not VehicleBlocker.can_exit(minibus, all), "Unblocking: minibus initially blocked")
	_assert(VehicleBlocker.can_exit(bus, all), "Unblocking: bus is initially free")

	bus.exited = true
	_assert(VehicleBlocker.can_exit(minibus, all), "Unblocking: minibus becomes free after bus exits")
	var res: Dictionary = VehicleBlocker.try_move_rectilinear(minibus, all, 3.0)
	_assert(bool(res["moved"]) == true, "Unblocking: minibus can now advance straight ahead")


func test_parallel_lane_does_not_false_block() -> void:
	var car_a: VehicleSpec = VehicleSpec.new(
		"car_a", VehicleSpec.VehicleType.SMALL_CAR, AppConfig.COLOR_PEACH,
		Vector2(-1.8, 0.0), Vector2(0.0, -1.0)
	)
	var car_b: VehicleSpec = VehicleSpec.new(
		"car_b", VehicleSpec.VehicleType.SMALL_CAR, AppConfig.COLOR_LAVENDER,
		Vector2(1.8, -2.5), Vector2(0.0, -1.0)
	)
	var all: Array[VehicleSpec] = [car_a, car_b]
	_assert(VehicleBlocker.can_exit(car_a, all), "Parallel lanes: vehicle in adjacent lane must not block car_a")
