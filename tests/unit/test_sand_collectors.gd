class_name TestSandCollectors
extends RefCounted

## M1.3 & M1.4 unit and regression tests:
## - Selective color extraction only (zero wrong-color extraction).
## - Zero tunneling through obstructing color layers.
## - Exact max capacity enforcement (never exceeds capacity, consumed exactly once).
## - Multiple simultaneous collectors (different colors and shared color).
## - Inaccessible color waiting state (WAITING_FOR_COLOR).
## - Full corner-free drainage when an accessible route exists.
## - All 3 original M1 artworks intact before extraction and strictly particle-based.
## - Exact parity with full-scan reference during selective extraction.

var failures: Array[String] = []
var passed: int = 0


func _assert(cond: bool, msg: String) -> void:
	if cond:
		passed += 1
	else:
		failures.append(msg)


func run_all() -> Dictionary:
	test_only_matching_color_extracted()
	test_no_tunneling_through_other_color_layer()
	test_capacity_limit_exact_and_single_consumption()
	test_multiple_simultaneous_collectors()
	test_complete_drainage_without_corner_trapping()
	test_three_m1_artworks_intact_until_extraction()
	test_selective_extraction_parity_chunked_vs_full()
	test_regression_zero_duplicates_or_lost_grains()
	return {"passed": passed, "failures": failures}


func test_only_matching_color_extracted() -> void:
	var sim: SandSimulation = SandSimulation.new(25, 24, 1101)
	sim.build_solid_border(1)
	# Solid vertical divider at x=12 so Mint doesn't avalanche sideways over Strawberry
	for y: int in range(1, 23):
		sim.set_solid(12, y)
	# Left chamber Strawberry, right chamber Mint resting on bottom floor y=22
	for y: int in range(12, 23):
		for x: int in range(1, 12):
			sim.set_particle(x, y, AppConfig.COLOR_STRAWBERRY, 130)
		for x: int in range(13, 24):
			sim.set_particle(x, y, AppConfig.COLOR_MINT, 150)

	var init_straw: int = sim.count_color_exact(AppConfig.COLOR_STRAWBERRY)
	var init_mint: int = sim.count_color_exact(AppConfig.COLOR_MINT)

	# Collector spans entire bottom floor including Mint side, yet must extract ONLY Strawberry
	var col: SandCollector = SandCollector.new("c_straw", AppConfig.COLOR_STRAWBERRY, 500, 6, 1, 23, 22, 6)
	col.active = true
	sim.set_collectors([col])

	for _i: int in range(80):
		sim.step()

	_assert(sim.count_color_exact(AppConfig.COLOR_MINT) == init_mint, "M1.4 Color filter: Mint count must remain untouched")
	_assert(sim.get_extracted_color_count(AppConfig.COLOR_MINT) == 0, "M1.4 Color filter: 0 Mint grains may be extracted")
	_assert(col.collected_count == init_straw, "M1.4 Color filter: all Strawberry grains extracted (%d/%d)" % [col.collected_count, init_straw])
	_assert(sim.count_color_exact(AppConfig.COLOR_STRAWBERRY) == 0, "M1.4 Color filter: 0 Strawberry remaining")


func test_no_tunneling_through_other_color_layer() -> void:
	var sim: SandSimulation = SandSimulation.new(24, 24, 1102)
	sim.build_solid_border(1)
	# Bottom 3 rows (y=20..22): solid blanket of MINT
	# Rows above (y=12..19): STRAWBERRY sitting on top of MINT
	for y: int in range(20, 23):
		for x: int in range(1, 23):
			sim.set_particle(x, y, AppConfig.COLOR_MINT, 140)
	for y: int in range(12, 20):
		for x: int in range(1, 23):
			sim.set_particle(x, y, AppConfig.COLOR_STRAWBERRY, 120)

	var init_straw: int = sim.count_color_exact(AppConfig.COLOR_STRAWBERRY)
	var col_straw: SandCollector = SandCollector.new("c_straw", AppConfig.COLOR_STRAWBERRY, 500, 8, 1, 22, 22, 12)
	col_straw.active = true
	sim.set_collectors([col_straw])

	for _i: int in range(40):
		sim.step()

	_assert(col_straw.collected_count == 0, "M1.4 No tunnel: Strawberry collector must extract 0 grains while Mint blocks floor")
	_assert(
		col_straw.state == SandCollector.CollectorState.WAITING_FOR_COLOR,
		"M1.4 Waiting state: blocked collector must enter WAITING_FOR_COLOR"
	)
	_assert(sim.count_color_exact(AppConfig.COLOR_STRAWBERRY) == init_straw, "M1.4 No tunnel: all Strawberry grains still present")

	# Now add a Mint collector: once Mint drains away, Strawberry falls onto y=22 and gets collected!
	var col_mint: SandCollector = SandCollector.new("c_mint", AppConfig.COLOR_MINT, 500, 12, 1, 22, 22, 12)
	col_mint.active = true
	sim.add_collector(col_mint)

	for _j: int in range(100):
		sim.step()

	_assert(col_mint.collected_count == 66, "M1.4 Unblock: all 66 Mint grains collected (got %d)" % col_mint.collected_count)
	_assert(col_straw.collected_count == init_straw, "M1.4 Unblock: Strawberry automatically drains after Mint clears")


func test_capacity_limit_exact_and_single_consumption() -> void:
	var sim: SandSimulation = SandSimulation.new(24, 24, 1103)
	sim.build_solid_border(1)
	for y: int in range(6, 23):
		for x: int in range(1, 23):
			sim.set_particle(x, y, AppConfig.COLOR_SKY, 160)

	var init_total: int = sim.count_particles_exact()
	var cap: int = 53
	var col: SandCollector = SandCollector.new("c_sky", AppConfig.COLOR_SKY, cap, 9, 1, 22, 22, 12)
	col.active = true
	sim.set_collectors([col])

	var events_total: int = 0
	for _i: int in range(50):
		sim.step()
		events_total += sim.last_extraction_events.size()

	_assert(col.collected_count == cap, "M1.4 Capacity: collected_count must equal exact cap (%d != %d)" % [col.collected_count, cap])
	_assert(col.get_remaining_capacity() == 0, "M1.4 Capacity: remaining capacity must be 0 when full")
	_assert(col.is_full() and col.state == SandCollector.CollectorState.FULL, "M1.4 Capacity: collector must enter FULL state")
	_assert(events_total == cap, "M1.4 Single consumption: extraction events (%d) == logical collected (%d)" % [events_total, cap])
	_assert(sim.count_particles_exact() + cap == init_total, "M1.4 Capacity conservation: remaining + collected == initial")


func test_multiple_simultaneous_collectors() -> void:
	var sim: SandSimulation = SandSimulation.new(32, 32, 1104)
	sim.build_solid_border(1)
	for y: int in range(10, 31):
		for x: int in range(1, 16):
			sim.set_particle(x, y, AppConfig.COLOR_LEMON, 128)
		for x: int in range(16, 31):
			sim.set_particle(x, y, AppConfig.COLOR_LAVENDER, 128)

	var init_total: int = sim.count_particles_exact()
	var c1: SandCollector = SandCollector.new("c_lem_1", AppConfig.COLOR_LEMON, 120, 6, 1, 30, 30, 6)
	var c2: SandCollector = SandCollector.new("c_lem_2", AppConfig.COLOR_LEMON, 120, 6, 1, 30, 30, 12)
	var c3: SandCollector = SandCollector.new("c_lav_1", AppConfig.COLOR_LAVENDER, 200, 8, 1, 30, 30, 24)
	c1.active = true
	c2.active = true
	c3.active = true
	sim.set_collectors([c1, c2, c3])

	for _i: int in range(80):
		sim.step()

	_assert(c1.collected_count == 120 and c2.collected_count == 120, "M1.4 Multi: two Lemon collectors share flow and fill cleanly")
	_assert(c3.collected_count == 200, "M1.4 Multi: simultaneous Lavender collector fills independently")
	var sum_collected: int = c1.collected_count + c2.collected_count + c3.collected_count
	_assert(sim.total_collected_particles == sum_collected, "M1.4 Multi: total_collected_particles matches sum of collectors")
	_assert(sim.count_particles_exact() + sum_collected == init_total, "M1.4 Multi: exact particle conservation across 3 collectors")


func test_complete_drainage_without_corner_trapping() -> void:
	var sim: SandSimulation = SandSimulation.new(48, 48, 1105)
	SandArtworkGenerator.populate_cupcake_pastel(sim, 1105)
	var init_total: int = sim.count_particles_exact()

	# Activate one collector per color across the full flat extraction surface (no corner lips)
	var cols: Array[SandCollector] = []
	for cid: int in range(1, 7):
		var col: SandCollector = SandCollector.new("all_%d" % cid, cid, 5000, 14, 2, sim.width - 3, sim.height - 3, sim.width >> 1)
		col.active = true
		cols.append(col)
	sim.set_collectors(cols)

	for _i: int in range(420):
		sim.step()
		if sim.total_particles == 0:
			break

	_assert(
		sim.count_particles_exact() == 0,
		"M1.3/M1.4 Complete drainage: Cupcake artwork must drain 100%% with 0 corner-trapped grains (left=%d)" % sim.count_particles_exact()
	)
	_assert(sim.total_collected_particles == init_total, "M1.3/M1.4 Complete drainage: total collected equals exact initial count")


func test_three_m1_artworks_intact_until_extraction() -> void:
	for entry: Dictionary in SandArtworkGenerator.get_m1_artwork_catalog():
		var key: String = str(entry["key"])
		var sim: SandSimulation = SandSimulation.new(64, 64, 2026)
		SandArtworkGenerator.populate_by_key(sim, key, 2026)
		var count0: int = sim.count_particles_exact()
		var hash0: int = sim.get_state_hash()

		_assert(count0 > 2000, "M1.3 Artwork (%s): populated with >2000 individual grains (got %d)" % [key, count0])
		# Verify multiple distinct colors are present
		var distinct_colors: int = 0
		for cid: int in range(1, 7):
			if sim.get_color_count(cid) > 0:
				distinct_colors += 1
		_assert(distinct_colors >= 5, "M1.3 Artwork (%s): must include >=5 pastel colors (got %d)" % [key, distinct_colors])

		# Run 30 idle ticks before extraction: artwork must stay 100% intact
		for _i: int in range(30):
			sim.step()
		_assert(sim.get_state_hash() == hash0, "M1.3 Artwork (%s): remains completely intact prior to extraction" % key)


func test_selective_extraction_parity_chunked_vs_full() -> void:
	var sim_c: SandSimulation = SandSimulation.new(48, 48, 7777)
	var sim_f: SandSimulation = SandSimulation.new(48, 48, 7777)
	sim_c.use_dirty_chunks = true
	sim_f.use_dirty_chunks = false

	SandArtworkGenerator.populate_flower_with_leaves(sim_c, 7777)
	SandArtworkGenerator.populate_flower_with_leaves(sim_f, 7777)

	var col_c1: SandCollector = SandCollector.new("mint", AppConfig.COLOR_MINT, 400, 8, 2, 45, 45, 16)
	var col_c2: SandCollector = SandCollector.new("peach", AppConfig.COLOR_PEACH, 400, 8, 2, 45, 45, 32)
	var col_f1: SandCollector = SandCollector.new("mint", AppConfig.COLOR_MINT, 400, 8, 2, 45, 45, 16)
	var col_f2: SandCollector = SandCollector.new("peach", AppConfig.COLOR_PEACH, 400, 8, 2, 45, 45, 32)
	col_c1.active = true
	col_c2.active = true
	col_f1.active = true
	col_f2.active = true
	sim_c.set_collectors([col_c1, col_c2])
	sim_f.set_collectors([col_f1, col_f2])

	for _i: int in range(120):
		sim_c.step()
		sim_f.step()

	_assert(sim_c.cells == sim_f.cells, "M1.4 Parity: selective extraction chunked == full-scan cells")
	_assert(sim_c.shades == sim_f.shades, "M1.4 Parity: selective extraction chunked == full-scan shades")
	_assert(col_c1.collected_count == col_f1.collected_count, "M1.4 Parity: collector 1 exact count matches")
	_assert(col_c2.collected_count == col_f2.collected_count, "M1.4 Parity: collector 2 exact count matches")


func test_regression_zero_duplicates_or_lost_grains() -> void:
	var sim: SandSimulation = SandSimulation.new(48, 48, 9991)
	SandArtworkGenerator.populate_sleeping_kitty(sim, 9991)
	var init_by_color: Dictionary = {}
	for cid: int in range(1, 7):
		init_by_color[cid] = sim.count_color_exact(cid)

	var cols: Array[SandCollector] = [
		SandCollector.new("c_mint", AppConfig.COLOR_MINT, 300, 7, 2, 45, 45, 12),
		SandCollector.new("c_sky", AppConfig.COLOR_SKY, 300, 7, 2, 45, 45, 24),
		SandCollector.new("c_peach", AppConfig.COLOR_PEACH, 300, 7, 2, 45, 45, 36),
	]
	for col: SandCollector in cols:
		col.active = true
	sim.set_collectors(cols)

	# Pause mid-way, toggle collector off and on, change speed, verify invariants hold every step
	for t: int in range(120):
		if t == 30:
			sim.set_paused(true)
			sim.advance(0.25)
			sim.set_paused(false)
		if t == 50:
			cols[0].active = false
		if t == 70:
			cols[0].active = true
		sim.step()

	for cid: int in range(1, 7):
		var rem: int = sim.count_color_exact(cid)
		var ext: int = sim.get_extracted_color_count(cid)
		_assert(
			rem + ext == int(init_by_color[cid]),
			"M1.8 Regression conservation: color %d rem(%d)+ext(%d) == init(%d)" % [cid, rem, ext, int(init_by_color[cid])]
		)
	var total_col: int = cols[0].collected_count + cols[1].collected_count + cols[2].collected_count
	_assert(total_col == sim.total_collected_particles, "M1.8 Regression: sum of collector counts == sim.total_collected_particles")
	_assert(sim.count_particles_exact() == sim.total_particles, "M1.8 Regression: exact cell count == tracked total_particles")
