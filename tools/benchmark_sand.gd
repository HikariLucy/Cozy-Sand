extends SceneTree

## M1.6 — Comprehensive Comparative Granular Benchmark (Headless CPU + Texture Sync).
## Compares M0 Reference (Full-Scan + CPU RGBA8) vs M1 (16x16 Dirty Chunks + GPU Dual-R8)
## across Scenario A (Worst-Case), Scenario B (Gameplay-Representative), Chunk Sizes (8/16/32),
## and Render Modes (Dual-R8 vs RG8 vs CPU RGBA8).
## NOTE: Desktop measurements must NOT be extrapolated to Android without physical testing.

const WARMUP_TICKS: int = 10
const MEASURED_TICKS: int = 60
const BENCH_SEED: int = 2026101


func _init() -> void:
	print("=== Cozy Sand — M1.6 Comparative Granular Benchmark ===")
	var info: Dictionary = Engine.get_version_info()
	print("Godot Version: %s" % str(info.get("string", "unknown")))
	print("OS: %s | CPU: %s | Threads: %d" % [OS.get_name(), OS.get_processor_name(), OS.get_processor_count()])
	print("Warmup ticks: %d | Measured ticks: %d | Seed: %d" % [WARMUP_TICKS, MEASURED_TICKS, BENCH_SEED])
	print("Initial Static Memory: %.2f MB" % (float(OS.get_static_memory_usage()) / 1048576.0))
	print("")

	_run_scenario_a_worst_case()
	_run_scenario_b_gameplay()
	_run_chunk_size_comparison()
	_run_renderer_mode_comparison()

	print("Final Static Memory: %.2f MB | Peak: %.2f MB" % [
		float(OS.get_static_memory_usage()) / 1048576.0,
		float(OS.get_static_memory_peak_usage()) / 1048576.0,
	])
	print("Benchmark complete.")
	quit(0)


func _run_scenario_a_worst_case() -> void:
	print("## SCENARIO A — Worst Case (High Simultaneous Particle Motion)")
	print("| Target | Grid | Mode | Particles | Avg Sim (ms) | P95 (ms) | Max (ms) | Render Sync (ms) | Total (ms) | Active | Chunks (Act/Tot) |")
	print("| :--- | :--- | :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | :--- |")

	var cases: Array[Dictionary] = [
		{"target": 10000, "w": 128, "h": 140},
		{"target": 25000, "w": 200, "h": 210},
		{"target": 50000, "w": 280, "h": 290},
		{"target": 100000, "w": 380, "h": 400},
	]

	for sc: Dictionary in cases:
		var t: int = int(sc["target"])
		var w: int = int(sc["w"])
		var h: int = int(sc["h"])
		var r_m0: Dictionary = _measure_worst_case(t, w, h, false, SandRenderer.RenderMode.CPU_RGBA8, 16)
		var r_m1: Dictionary = _measure_worst_case(t, w, h, true, SandRenderer.RenderMode.GPU_DUAL_R8, 16)
		_print_row(t, w, h, "M0 Ref (Full+CPU)", r_m0)
		_print_row(t, w, h, "M1 (Chunks+GPU)", r_m1)
		var pct_total: float = (1.0 - (float(r_m1["total_ms"]) / maxf(0.001, float(r_m0["total_ms"])))) * 100.0
		var pct_sim: float = (1.0 - (float(r_m1["avg_ms"]) / maxf(0.001, float(r_m0["avg_ms"])))) * 100.0
		var pct_ren: float = (1.0 - (float(r_m1["render_ms"]) / maxf(0.001, float(r_m0["render_ms"])))) * 100.0
		print("  -> Delta %d: Sim %+.1f%% | Render %+.1f%% | Combined %+.1f%%" % [t, pct_sim, pct_ren, pct_total])
	print("")


func _run_scenario_b_gameplay() -> void:
	print("## SCENARIO B — Gameplay Representative (Cupcake Artwork + Localized Selective Extraction)")
	print("| Target | Grid | Mode | Particles | Avg Sim (ms) | P95 (ms) | Max (ms) | Render Sync (ms) | Total (ms) | Active | Chunks (Act/Tot) |")
	print("| :--- | :--- | :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | :--- |")

	var cases: Array[Dictionary] = [
		{"target": 10000, "w": 112, "h": 112},
		{"target": 25000, "w": 174, "h": 174},
		{"target": 50000, "w": 244, "h": 244},
		{"target": 100000, "w": 344, "h": 344},
	]

	for sc: Dictionary in cases:
		var t: int = int(sc["target"])
		var w: int = int(sc["w"])
		var h: int = int(sc["h"])
		var r_m0: Dictionary = _measure_gameplay(w, h, false, SandRenderer.RenderMode.CPU_RGBA8, 16)
		var r_m1: Dictionary = _measure_gameplay(w, h, true, SandRenderer.RenderMode.GPU_DUAL_R8, 16)
		_print_row(t, w, h, "M0 Ref (Full+CPU)", r_m0)
		_print_row(t, w, h, "M1 (Chunks+GPU)", r_m1)
		var pct_total: float = (1.0 - (float(r_m1["total_ms"]) / maxf(0.001, float(r_m0["total_ms"])))) * 100.0
		var pct_sim: float = (1.0 - (float(r_m1["avg_ms"]) / maxf(0.001, float(r_m0["avg_ms"])))) * 100.0
		var pct_ren: float = (1.0 - (float(r_m1["render_ms"]) / maxf(0.001, float(r_m0["render_ms"])))) * 100.0
		print("  -> Delta %d: Sim %+.1f%% | Render %+.1f%% | Combined %+.1f%%" % [t, pct_sim, pct_ren, pct_total])
	print("")


func _run_chunk_size_comparison() -> void:
	print("## CHUNK SIZE EVALUATION (Gameplay Representative ~25k, 174x174)")
	print("| Chunk Size | Avg Sim (ms) | P95 (ms) | Max (ms) | Active Chunks | Sleeping Chunks | Total Chunks |")
	print("| :--- | ---: | ---: | ---: | ---: | ---: | ---: |")
	for cs: int in [8, 16, 32]:
		var r: Dictionary = _measure_gameplay(174, 174, true, SandRenderer.RenderMode.GPU_DUAL_R8, cs)
		print("| %dx%d | %.2f | %.2f | %.2f | %.1f | %.1f | %d |" % [
			cs, cs, float(r["avg_ms"]), float(r["p95_ms"]), float(r["max_ms"]),
			float(r["avg_chunks"]), float(r["total_chunks"]) - float(r["avg_chunks"]), int(r["total_chunks"])
		])
	print("")


func _run_renderer_mode_comparison() -> void:
	print("## RENDERER MODE EVALUATION (Prep + Upload Cost per Dirty Frame)")
	print("| Target | Grid | Mode | Prep CPU (ms) | Upload (ms) | Total Sync (ms) |")
	print("| :--- | :--- | :--- | ---: | ---: | ---: |")
	var cases: Array[Dictionary] = [
		{"target": 10000, "w": 128, "h": 140},
		{"target": 25000, "w": 200, "h": 210},
		{"target": 50000, "w": 280, "h": 290},
		{"target": 100000, "w": 380, "h": 400},
	]
	for sc: Dictionary in cases:
		var t: int = int(sc["target"])
		var w: int = int(sc["w"])
		var h: int = int(sc["h"])
		var sim: SandSimulation = SandSimulation.new(w, h, BENCH_SEED)
		SandArtworkGenerator.populate_benchmark_fill(sim, t, BENCH_SEED)
		for mode: SandRenderer.RenderMode in [
			SandRenderer.RenderMode.CPU_RGBA8,
			SandRenderer.RenderMode.GPU_RG8,
			SandRenderer.RenderMode.GPU_DUAL_R8,
		]:
			var rend: SandRenderer = SandRenderer.new(mode)
			rend.sync_from_simulation(sim, true) # warmup
			var prep_sum: float = 0.0
			var up_sum: float = 0.0
			var tot_sum: float = 0.0
			var reps: int = 12
			for _r: int in range(reps):
				rend.sync_from_simulation(sim, true)
				prep_sum += rend.last_prep_ms
				up_sum += rend.last_upload_ms
				tot_sum += rend.last_total_sync_ms
			print("| %d | %dx%d | %s | %.2f | %.2f | %.2f |" % [
				t, w, h, rend.get_mode_name(),
				prep_sum / float(reps), up_sum / float(reps), tot_sum / float(reps)
			])
	print("")


func _measure_worst_case(target: int, w: int, h: int, use_chunks: bool, r_mode: SandRenderer.RenderMode, cs: int) -> Dictionary:
	var sim: SandSimulation = SandSimulation.new(w, h, BENCH_SEED)
	sim.set_chunk_size(cs)
	sim.use_dirty_chunks = use_chunks
	var placed: int = SandArtworkGenerator.populate_benchmark_fill(sim, target, BENCH_SEED)
	var rend: SandRenderer = SandRenderer.new(r_mode)
	rend.sync_from_simulation(sim, true)
	return _run_timed_loop(sim, rend, placed)


func _measure_gameplay(w: int, h: int, use_chunks: bool, r_mode: SandRenderer.RenderMode, cs: int) -> Dictionary:
	var sim: SandSimulation = SandSimulation.new(w, h, BENCH_SEED)
	sim.set_chunk_size(cs)
	sim.use_dirty_chunks = use_chunks
	SandArtworkGenerator.populate_cupcake_pastel(sim, BENCH_SEED)
	var placed: int = sim.total_particles
	var flow: int = maxi(8, int(round(float(w) * 0.07)))
	var c1: SandCollector = SandCollector.new("m1", AppConfig.COLOR_MINT, 50000, flow, 2, w - 3, h - 3, int(float(w) * 0.25))
	var c2: SandCollector = SandCollector.new("p1", AppConfig.COLOR_PEACH, 50000, flow, 2, w - 3, h - 3, int(float(w) * 0.50))
	c1.active = true
	c2.active = true
	sim.set_collectors([c1, c2])
	var rend: SandRenderer = SandRenderer.new(r_mode)
	rend.sync_from_simulation(sim, true)
	return _run_timed_loop(sim, rend, placed)


func _run_timed_loop(sim: SandSimulation, rend: SandRenderer, placed: int) -> Dictionary:
	for _w: int in range(WARMUP_TICKS):
		sim.step()
	rend.sync_from_simulation(sim, false)

	var tick_times: Array[float] = []
	var active_sum: int = 0
	var chunk_sum: int = 0
	var render_sum: float = 0.0

	for _i: int in range(MEASURED_TICKS):
		sim.step()
		tick_times.append(sim.last_step_ms)
		active_sum += sim.active_particles
		chunk_sum += sim.active_chunks
		rend.sync_from_simulation(sim, false)
		render_sum += rend.last_total_sync_ms

	tick_times.sort()
	var sum_ms: float = 0.0
	for t: float in tick_times:
		sum_ms += t
	var avg_ms: float = sum_ms / float(tick_times.size())
	var p95_idx: int = mini(tick_times.size() - 1, int(floor(float(tick_times.size()) * 0.95)))
	var p95_ms: float = tick_times[p95_idx]
	var max_ms: float = tick_times[tick_times.size() - 1]
	var avg_ren: float = render_sum / float(MEASURED_TICKS)

	return {
		"particles": placed,
		"avg_ms": avg_ms,
		"p95_ms": p95_ms,
		"max_ms": max_ms,
		"render_ms": avg_ren,
		"total_ms": avg_ms + avg_ren,
		"avg_active": float(active_sum) / float(MEASURED_TICKS),
		"avg_chunks": float(chunk_sum) / float(MEASURED_TICKS),
		"total_chunks": sim.total_chunks,
	}


func _print_row(target: int, w: int, h: int, label: String, r: Dictionary) -> void:
	print("| %d | %dx%d | %s | %d | %.2f | %.2f | %.2f | %.2f | %.2f | %.0f | %.1f/%d |" % [
		target, w, h, label, int(r["particles"]),
		float(r["avg_ms"]), float(r["p95_ms"]), float(r["max_ms"]),
		float(r["render_ms"]), float(r["total_ms"]),
		float(r["avg_active"]), float(r["avg_chunks"]), int(r["total_chunks"])
	])
