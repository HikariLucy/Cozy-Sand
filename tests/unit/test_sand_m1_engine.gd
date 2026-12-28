class_name TestSandM1Engine
extends RefCounted

## M1.1 unit & regression tests: dirty chunks, cross-chunk particles, sleep/wake,
## bit-for-bit full-scan parity, per-color conservation, shade conservation, and revision tracking.

var failures: Array[String] = []
var passed: int = 0


func _assert(cond: bool, msg: String) -> void:
	if cond:
		passed += 1
	else:
		failures.append(msg)


func run_all() -> Dictionary:
	test_dirty_chunks_exact_parity_with_full_scan()
	test_chunk_sleep_and_automatic_wakeup()
	test_cross_chunk_boundary_fall_and_diagonal()
	test_per_color_and_shade_conservation()
	test_revision_counter_monotonic_and_reset()
	test_hold_until_extraction_keeps_artwork_intact()
	test_renderer_modes_and_read_only_contract()
	return {"passed": passed, "failures": failures}


func test_dirty_chunks_exact_parity_with_full_scan() -> void:
	var sim_chunked: SandSimulation = SandSimulation.new(64, 64, 4242)
	var sim_full: SandSimulation = SandSimulation.new(64, 64, 4242)
	sim_chunked.use_dirty_chunks = true
	sim_full.use_dirty_chunks = false

	SandArtworkGenerator.populate_pastel_sundae(sim_chunked, 4242)
	SandArtworkGenerator.populate_pastel_sundae(sim_full, 4242)

	sim_chunked.set_outlet_open(true)
	sim_full.set_outlet_open(true)

	for _i: int in range(120):
		sim_chunked.step()
		sim_full.step()

	_assert(
		sim_chunked.cells == sim_full.cells,
		"M1.1 Parity: dirty-chunk mode must produce byte-identical cells to full-scan reference"
	)
	_assert(
		sim_chunked.shades == sim_full.shades,
		"M1.1 Parity: dirty-chunk mode must produce byte-identical shades to full-scan reference"
	)
	_assert(
		sim_chunked.drained_particles == sim_full.drained_particles,
		"M1.1 Parity: drained particle count must match full-scan reference"
	)
	_assert(
		sim_chunked.sleeping_chunks > 0,
		"M1.1 Chunks: idle regions must sleep during localized drainage (sleeping=%d)" % sim_chunked.sleeping_chunks
	)


func test_chunk_sleep_and_automatic_wakeup() -> void:
	var sim: SandSimulation = SandSimulation.new(48, 48, 1001)
	sim.build_solid_border(1)
	# Place a settled 4x4 block at the bottom of chunk (1, 2)
	for y: int in range(43, 47):
		for x: int in range(20, 24):
			sim.set_particle(x, y, AppConfig.COLOR_MINT, 150)

	# Run a few ticks until all chunks go to sleep
	for _i: int in range(6):
		sim.step()
	_assert(sim.active_chunks == 0, "M1.1 Sleep: settled grid should have 0 active chunks (got %d)" % sim.active_chunks)
	_assert(sim.sleeping_chunks == sim.total_chunks, "M1.1 Sleep: all chunks should be sleeping")

	# Remove one grain at the bottom row (22, 46): must wake chunk and collapse column above it!
	sim.clear_cell(22, 46)
	sim.step()
	_assert(sim.active_chunks > 0, "M1.1 Wakeup: removing support must wake sleeping chunk")
	for _j: int in range(10):
		sim.step()
	_assert(sim.get_cell(22, 46) == AppConfig.COLOR_MINT, "M1.1 Wakeup: sand above vacated cell must fall into (22,46)")


func test_cross_chunk_boundary_fall_and_diagonal() -> void:
	var sim: SandSimulation = SandSimulation.new(48, 48, 3030)
	sim.set_chunk_size(16)
	sim.build_solid_border(1)

	# Drop particles right on vertical chunk seam (x=15,16) and above horizontal seam (y=14,15)
	sim.set_particle(15, 14, AppConfig.COLOR_STRAWBERRY, 111)
	sim.set_particle(16, 14, AppConfig.COLOR_SKY, 222)
	sim.set_particle(15, 15, AppConfig.COLOR_LEMON, 177)

	var shade_sum_before: int = sim.get_shade_checksum()
	for _i: int in range(60):
		sim.step()

	_assert(sim.count_particles_exact() == 3, "M1.1 Seam: all 3 grains crossing chunk boundaries conserved")
	_assert(sim.get_shade_checksum() == shade_sum_before, "M1.1 Seam: shades preserved across chunk crossings")
	# All 3 must have reached the bottom floor (y=46) across chunk y=0 -> y=1 -> y=2
	var at_bottom: int = 0
	for x: int in range(1, 47):
		if sim.get_cell(x, 46) != SandSimulation.CELL_EMPTY:
			at_bottom += 1
	_assert(at_bottom == 3, "M1.1 Seam: all 3 grains crossed horizontal & vertical chunk seams to floor (got %d)" % at_bottom)


func test_per_color_and_shade_conservation() -> void:
	var sim: SandSimulation = SandSimulation.new(48, 48, 5050)
	SandArtworkGenerator.populate_pastel_sundae(sim, 5050)

	var initial_by_color: Dictionary = {}
	for cid: int in range(1, 7):
		initial_by_color[cid] = sim.count_color_exact(cid)
		_assert(
			sim.get_color_count(cid) == int(initial_by_color[cid]),
			"M1.1 Color count: tracked count for color %d matches exact" % cid
		)

	var initial_shade_sum: int = sim.get_shade_checksum()
	sim.set_outlet_open(false)
	for _i: int in range(80):
		sim.step()

	_assert(sim.get_shade_checksum() == initial_shade_sum, "M1.1 Shades: total shade checksum conserved when closed")
	for cid: int in range(1, 7):
		_assert(
			sim.count_color_exact(cid) == int(initial_by_color[cid]),
			"M1.1 Color conservation closed: color %d exact count preserved" % cid
		)

	# Now open outlet and verify remaining + extracted == initial for EVERY color
	sim.set_outlet_open(true)
	for _j: int in range(90):
		sim.step()
	for cid: int in range(1, 7):
		var rem: int = sim.count_color_exact(cid)
		var ext: int = sim.get_extracted_color_count(cid)
		_assert(
			rem + ext == int(initial_by_color[cid]),
			"M1.1 Color conservation open: color %d rem(%d)+ext(%d) == init(%d)" % [cid, rem, ext, int(initial_by_color[cid])]
		)


func test_revision_counter_monotonic_and_reset() -> void:
	var sim: SandSimulation = SandSimulation.new(20, 20, 707)
	sim.build_solid_border(1)
	var rev0: int = sim.state_revision
	sim.set_particle(10, 2, AppConfig.COLOR_PEACH, 140)
	var rev1: int = sim.state_revision
	_assert(rev1 > rev0, "M1.1 Revision: set_particle increments state_revision")

	sim.step()
	var rev2: int = sim.state_revision
	_assert(rev2 > rev1, "M1.1 Revision: movement step increments state_revision")

	# Settle completely and confirm idle step does NOT needlessly bump revision
	for _i: int in range(30):
		sim.step()
	var rev_settled: int = sim.state_revision
	sim.step()
	_assert(sim.state_revision == rev_settled, "M1.1 Revision: settled idle tick keeps state_revision stable")

	sim.clear()
	_assert(sim.total_particles == 0 and sim.drained_particles == 0, "M1.1 Reset: clear() resets counters")


func test_hold_until_extraction_keeps_artwork_intact() -> void:
	var sim: SandSimulation = SandSimulation.new(40, 40, 808)
	sim.build_solid_border(1)
	# Place particles suspended in mid-air with hold_until_extraction=true
	sim.set_particle(20, 5, AppConfig.COLOR_LAVENDER, 128)
	sim.set_hold_until_extraction(true)
	var hash_before: int = sim.get_state_hash()

	for _i: int in range(25):
		sim.step()
	_assert(sim.get_state_hash() == hash_before, "M1.1 Hold: artwork remains 100% intact before extraction starts")

	# Opening outlet releases hold and lets physics run immediately
	sim.set_outlet_open(true)
	sim.step()
	_assert(sim.get_state_hash() != hash_before, "M1.1 Hold: opening extraction activates gravity immediately")


func test_renderer_modes_and_read_only_contract() -> void:
	var sim: SandSimulation = SandSimulation.new(32, 32, 9090)
	SandArtworkGenerator.populate_pastel_sundae(sim, 9090)
	var rev_before: int = sim.state_revision
	var dirty_before: bool = sim.is_dirty

	for mode: SandRenderer.RenderMode in [
		SandRenderer.RenderMode.GPU_DUAL_R8,
		SandRenderer.RenderMode.GPU_RG8,
		SandRenderer.RenderMode.CPU_RGBA8,
	]:
		var rend: SandRenderer = SandRenderer.new(mode)
		var tex: ImageTexture = rend.sync_from_simulation(sim, false)
		_assert(tex != null, "M1.2 Renderer (%s): must return valid ImageTexture" % rend.get_mode_name())
		_assert(sim.state_revision == rev_before, "M1.2 Read-only: renderer must never mutate sim.state_revision")
		_assert(sim.is_dirty == dirty_before, "M1.2 Read-only: renderer must never mutate sim.is_dirty")

		# Second sync without simulation change must skip work (0.0 ms prep & upload)
		rend.sync_from_simulation(sim, false)
		_assert(
			rend.last_total_sync_ms == 0.0,
			"M1.2 Revision skip (%s): unchanged revision must skip texture upload" % rend.get_mode_name()
		)

	var gpu_rend: SandRenderer = SandRenderer.new(SandRenderer.RenderMode.GPU_DUAL_R8)
	_assert(gpu_rend.get_active_material() is ShaderMaterial, "M1.2 Shader: GPU_DUAL_R8 must provide ShaderMaterial")
	var cpu_rend: SandRenderer = SandRenderer.new(SandRenderer.RenderMode.CPU_RGBA8)
	_assert(cpu_rend.get_active_material() == null, "M1.2 Fallback: CPU_RGBA8 must not attach a shader material")
