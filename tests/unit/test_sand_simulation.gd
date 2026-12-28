class_name TestSandSimulation
extends RefCounted

## Unit tests for SandSimulation (M0.6).

var failures: Array[String] = []
var passed: int = 0


func _assert(cond: bool, msg: String) -> void:
	if cond:
		passed += 1
	else:
		failures.append(msg)


func run_all() -> Dictionary:
	test_gravity_vertical_fall()
	test_diagonal_sliding()
	test_solid_boundaries_and_internal_walls()
	test_particle_conservation_closed()
	test_particle_conservation_with_outlet()
	test_pause_and_resume()
	test_deterministic_seed_reproducibility()
	test_simulation_independent_of_renderer()
	return {"passed": passed, "failures": failures}


func test_gravity_vertical_fall() -> void:
	var sim: SandSimulation = SandSimulation.new(12, 12, 101)
	sim.build_solid_border(1)
	sim.set_particle(6, 2, AppConfig.COLOR_STRAWBERRY, 128)

	# After 1 step, particle should move from y=2 to y=3
	sim.step()
	_assert(sim.get_cell(6, 2) == SandSimulation.CELL_EMPTY, "Gravity: old cell (6,2) should be empty")
	_assert(sim.get_cell(6, 3) == AppConfig.COLOR_STRAWBERRY, "Gravity: particle should fall to (6,3)")

	# After 20 steps, particle must settle on top of bottom solid border (y=10)
	for _i: int in range(20):
		sim.step()
	_assert(sim.get_cell(6, 10) == AppConfig.COLOR_STRAWBERRY, "Gravity: particle should rest at (6,10)")
	_assert(sim.active_particles == 0, "Gravity: settled particle should yield 0 active particles")


func test_diagonal_sliding() -> void:
	var sim: SandSimulation = SandSimulation.new(11, 11, 202)
	sim.build_solid_border(1)
	# Flat solid floor is at y=10; place a base grain at (5,9) and stack another at (5,8)
	sim.set_particle(5, 9, AppConfig.COLOR_SKY, 128)
	sim.set_particle(5, 8, AppConfig.COLOR_LEMON, 128)

	# Lower grain at (5,9) sits on flat solid floor (4,10),(5,10),(6,10) so it stays put;
	# Upper grain at (5,8) must slide diagonally to (4,9) or (6,9)
	for _i: int in range(10):
		sim.step()

	var slid_left: bool = sim.get_cell(4, 9) == AppConfig.COLOR_LEMON
	var slid_right: bool = sim.get_cell(6, 9) == AppConfig.COLOR_LEMON
	_assert(slid_left or slid_right, "Diagonal: upper grain must slide diagonally off occupied column")
	_assert(sim.get_cell(5, 9) == AppConfig.COLOR_SKY, "Diagonal: lower grain remains on floor at (5,9)")


func test_solid_boundaries_and_internal_walls() -> void:
	var sim: SandSimulation = SandSimulation.new(12, 12, 303)
	sim.build_solid_border(1)
	# Horizontal solid shelf at y=6 across entire interior
	for x: int in range(1, 11):
		sim.set_solid(x, 6)
	# Drop 15 particles above the shelf
	for x: int in range(3, 8):
		for y: int in range(2, 5):
			sim.set_particle(x, y, AppConfig.COLOR_MINT, 128)

	for _i: int in range(40):
		sim.step()

	var leaked: int = 0
	for y: int in range(7, 11):
		for x: int in range(1, 11):
			if sim.get_cell(x, y) != SandSimulation.CELL_EMPTY:
				leaked += 1
	_assert(leaked == 0, "Solid limits: no particles may cross solid shelf (leaked=%d)" % leaked)
	_assert(sim.count_particles_exact() == 15, "Solid limits: all 15 particles stay above shelf")


func test_particle_conservation_closed() -> void:
	var sim: SandSimulation = SandSimulation.new(48, 48, 404)
	SandArtworkGenerator.populate_pastel_sundae(sim, 404)
	var initial_count: int = sim.count_particles_exact()
	_assert(initial_count > 500, "Conservation closed: artwork must populate >500 grains")
	_assert(initial_count == sim.total_particles, "Conservation closed: counter matches exact count initially")

	sim.set_outlet_open(false)
	for _i: int in range(150):
		sim.step()

	var final_exact: int = sim.count_particles_exact()
	_assert(final_exact == initial_count, "Conservation closed: exact count unchanged (%d != %d)" % [final_exact, initial_count])
	_assert(sim.total_particles == initial_count, "Conservation closed: total_particles matches initial")
	_assert(sim.drained_particles == 0, "Conservation closed: drained_particles must remain 0")


func test_particle_conservation_with_outlet() -> void:
	var sim: SandSimulation = SandSimulation.new(48, 48, 505)
	SandArtworkGenerator.populate_pastel_sundae(sim, 505)
	var initial_count: int = sim.count_particles_exact()

	sim.set_outlet_open(true)
	for _i: int in range(80):
		sim.step()

	var remaining: int = sim.count_particles_exact()
	_assert(sim.drained_particles > 0, "Outlet flow: particles should drain when outlet is open")
	_assert(remaining > 0, "Outlet flow: sand must drain progressively, not vanish instantaneously")
	_assert(
		remaining + sim.drained_particles == initial_count,
		"Conservation outlet: remaining (%d) + drained (%d) == initial (%d)" % [remaining, sim.drained_particles, initial_count]
	)
	_assert(remaining == sim.total_particles, "Conservation outlet: tracked total_particles matches exact count")


func test_pause_and_resume() -> void:
	var sim: SandSimulation = SandSimulation.new(16, 16, 606)
	sim.build_solid_border(1)
	sim.set_particle(8, 2, AppConfig.COLOR_LAVENDER, 128)

	sim.set_paused(true)
	var hash_before: int = sim.get_state_hash()
	var steps_paused: int = sim.advance(0.5)
	_assert(steps_paused == 0, "Pause: advance() must execute 0 steps while paused")
	_assert(sim.get_state_hash() == hash_before, "Pause: grid state must not change while paused")
	_assert(sim.get_cell(8, 2) == AppConfig.COLOR_LAVENDER, "Pause: particle remains frozen at (8,2)")

	sim.set_paused(false)
	var steps_resumed: int = sim.advance(0.05)
	_assert(steps_resumed >= 1, "Resume: advance() must execute steps after unpausing")
	_assert(sim.get_cell(8, 2) == SandSimulation.CELL_EMPTY, "Resume: particle resumes falling")


func test_deterministic_seed_reproducibility() -> void:
	# 1. Identical seed on full pastel artwork with open outlet produces byte-identical output
	var sim_a: SandSimulation = SandSimulation.new(40, 40, 777)
	var sim_b: SandSimulation = SandSimulation.new(40, 40, 777)
	SandArtworkGenerator.populate_pastel_sundae(sim_a, 777)
	SandArtworkGenerator.populate_pastel_sundae(sim_b, 777)
	sim_a.set_outlet_open(true)
	sim_b.set_outlet_open(true)
	for _i: int in range(90):
		sim_a.step()
		sim_b.step()

	_assert(sim_a.get_state_hash() == sim_b.get_state_hash(), "Determinism: same seed must produce identical hash")
	_assert(sim_a.cells == sim_b.cells, "Determinism: same seed must produce byte-identical cell buffers")
	_assert(sim_a.drained_particles == sim_b.drained_particles, "Determinism: same seed drains identical count")

	# 2. Symmetric 1-wide column drop (both diagonals open) diverges deterministically on different seeds
	var pile_a: SandSimulation = SandSimulation.new(25, 25, 777)
	var pile_b: SandSimulation = SandSimulation.new(25, 25, 99991)
	pile_a.build_solid_border(1)
	pile_b.build_solid_border(1)
	for y: int in range(2, 23):
		var cid: int = AppConfig.COLOR_STRAWBERRY if (y % 2 == 0) else AppConfig.COLOR_SKY
		pile_a.set_particle(12, y, cid, 128)
		pile_b.set_particle(12, y, cid, 128)
	for _j: int in range(45):
		pile_a.step()
		pile_b.step()
	_assert(pile_a.cells != pile_b.cells, "Determinism: different seed should diverge when both diagonals are open")


func test_simulation_independent_of_renderer() -> void:
	var sim: SandSimulation = SandSimulation.new(24, 24, 909)
	var sim_obj: Object = sim
	_assert(not (sim_obj is Node), "Decoupling: SandSimulation must not inherit from Node")
	SandArtworkGenerator.populate_pastel_sundae(sim, 909)
	sim.set_outlet_open(true)
	for _i: int in range(25):
		sim.step()
	var hash_no_render: int = sim.get_state_hash()

	# Compare against identical run that syncs SandRenderer every tick
	var sim_with_render: SandSimulation = SandSimulation.new(24, 24, 909)
	var renderer: SandRenderer = SandRenderer.new()
	SandArtworkGenerator.populate_pastel_sundae(sim_with_render, 909)
	sim_with_render.set_outlet_open(true)
	for _i: int in range(25):
		sim_with_render.step()
		renderer.sync_from_simulation(sim_with_render)
	_assert(
		sim_with_render.get_state_hash() == hash_no_render,
		"Decoupling: rendering must have zero side effects on simulation state"
	)
