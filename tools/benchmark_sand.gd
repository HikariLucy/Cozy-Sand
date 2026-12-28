extends SceneTree

## Headless granular physics benchmark for Cozy Sand (M0.5).
## Measures real CPU tick times for 10,000 / 25,000 / 50,000 / 100,000 particles.
## NOTE: Desktop measurements must NOT be claimed as Android device performance.

const WARMUP_TICKS: int = 5
const MEASURED_TICKS: int = 60
const BENCH_SEED: int = 2026001


func _init() -> void:
	print("=== Cozy Sand — Granular Physics Benchmark (M0.5) ===")
	var info: Dictionary = Engine.get_version_info()
	print("Godot Version: %s" % str(info.get("string", "unknown")))
	print("OS: %s | CPU: %s | Threads: %d" % [OS.get_name(), OS.get_processor_name(), OS.get_processor_count()])
	print("Warmup ticks: %d | Measured ticks: %d | Seed: %d" % [WARMUP_TICKS, MEASURED_TICKS, BENCH_SEED])
	print("")

	var scenarios: Array[Dictionary] = [
		{"target": 10000, "w": 128, "h": 140},
		{"target": 25000, "w": 200, "h": 210},
		{"target": 50000, "w": 280, "h": 290},
		{"target": 100000, "w": 380, "h": 400},
	]

	print("| Target | Grid | Actual Particles | Avg Tick (ms) | P95 Tick (ms) | Max Tick (ms) | Avg Active | Render Sync (ms) |")
	print("| :--- | :--- | ---: | ---: | ---: | ---: | ---: | ---: |")

	for sc: Dictionary in scenarios:
		var target: int = int(sc["target"])
		var w: int = int(sc["w"])
		var h: int = int(sc["h"])
		_run_scenario(target, w, h)

	print("")
	print("Benchmark complete.")
	quit(0)


func _run_scenario(target: int, w: int, h: int) -> void:
	var sim: SandSimulation = SandSimulation.new(w, h, BENCH_SEED)
	var placed: int = SandArtworkGenerator.populate_benchmark_fill(sim, target, BENCH_SEED)
	var renderer: SandRenderer = SandRenderer.new()

	for _w: int in range(WARMUP_TICKS):
		sim.step()

	var tick_times: Array[float] = []
	var active_sum: int = 0
	var render_ms_sum: float = 0.0
	var render_samples: int = 0

	for i: int in range(MEASURED_TICKS):
		sim.step()
		tick_times.append(sim.last_step_ms)
		active_sum += sim.active_particles
		if i % 6 == 0:
			var rt0: int = Time.get_ticks_usec()
			renderer.sync_from_simulation(sim, true)
			render_ms_sum += float(Time.get_ticks_usec() - rt0) / 1000.0
			render_samples += 1

	tick_times.sort()
	var sum_ms: float = 0.0
	for t: float in tick_times:
		sum_ms += t
	var avg_ms: float = sum_ms / float(tick_times.size())
	var p95_idx: int = mini(tick_times.size() - 1, int(floor(float(tick_times.size()) * 0.95)))
	var p95_ms: float = tick_times[p95_idx]
	var max_ms: float = tick_times[tick_times.size() - 1]
	var avg_active: float = float(active_sum) / float(MEASURED_TICKS)
	var avg_render_ms: float = render_ms_sum / float(maxi(1, render_samples))

	print("| %d | %dx%d | %d | %.2f | %.2f | %.2f | %.0f | %.2f |" % [
		target, w, h, placed, avg_ms, p95_ms, max_ms, avg_active, avg_render_ms
	])
