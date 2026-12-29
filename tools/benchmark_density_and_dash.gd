extends SceneTree

## Objective Benchmark: Multi-Density Sand Profiles (Standard 1x / High 2x2 / Ultra 3x3)
## and Adaptive Snappy Vehicle Dash Durations across active gameplay ticks.
## Run headless or windowed: godot --headless --path . --script res://tools/benchmark_density_and_dash.gd


func _init() -> void:
	print("=== Cozy Sand — Game Feel & Multi-Density Benchmark ===")
	var info: Dictionary = Engine.get_version_info()
	print("Engine: Godot %s | OS: %s" % [str(info.get("string", "?")), OS.get_name()])

	# 1. Measure real vehicle dash transit durations across 4 varied levels
	print("\n--- 1. Vehicle Dash Transit Durations (ms) ---")
	for lvl: int in [1, 3, 5, 11]:
		var data: Dictionary = LevelCatalog.build_level(lvl)
		var s: PuzzleSession = PuzzleSession.new()
		s.setup_level(data, GameFeelConfig.DENSITY_HIGH)
		var sol: Array = data["solution_sequence"]
		var idx: int = 0
		var ticks: int = 0
		while s.state == PuzzleSession.SessionState.PLAYING and ticks < 10000:
			if idx < sol.size():
				var r: Dictionary = s.tap_vehicle(str(sol[idx]))
				if bool(r["ok"]):
					idx += 1
			s.step_fixed(1.0 / 60.0)
			ticks += 1
		var durs: Array[float] = s.completed_motion_durations_ms
		durs.sort()
		var sum_ms: float = 0.0
		for d: float in durs:
			sum_ms += d
		var avg_ms: float = sum_ms / float(maxi(1, durs.size()))
		var med_ms: float = durs[durs.size() >> 1] if not durs.is_empty() else 0.0
		var min_ms: float = durs[0] if not durs.is_empty() else 0.0
		var max_ms: float = durs[durs.size() - 1] if not durs.is_empty() else 0.0
		var tot_durs: Array[float] = s.completed_trip_durations_ms
		var sum_tot: float = 0.0
		for td: float in tot_durs:
			sum_tot += td
		var avg_tot: float = sum_tot / float(maxi(1, tot_durs.size()))
		print("  LVL %02d (%s, %d veh): pure_dash min=%.0f | med=%.0f | avg=%.0f | max=%.0f ms (w/queue avg=%.0f ms) | stalls=%d" % [
			lvl, str(data["display_name"]), durs.size(), min_ms, med_ms, avg_ms, max_ms, avg_tot, s.technical_stall_count
		])

	# 2. Benchmark Standard (1x), High (2x2), and Ultra (3x3) active extraction simulation ticks
	print("\n--- 2. Granular Sand Density Profiles (Level 11 — Hongo Mágico, Active Extraction) ---")
	var lvl11: Dictionary = LevelCatalog.build_level(11)
	for prof: Dictionary in GameFeelConfig.get_density_profiles():
		var pid: String = str(prof["id"])
		var s: PuzzleSession = PuzzleSession.new()
		s.setup_level(lvl11, pid)
		var sol: Array = lvl11["solution_sequence"]

		# Dispatch first 4 vehicles so sand is actively pouring & cascading across multiple columns
		var idx: int = 0
		var warmup: int = 0
		while warmup < 60:
			if idx < mini(4, sol.size()):
				var r: Dictionary = s.tap_vehicle(str(sol[idx]))
				if bool(r["ok"]):
					idx += 1
			s.step_fixed(1.0 / 60.0)
			warmup += 1

		var samples: Array[float] = []
		var active_chunks_sum: int = 0
		var active_grains_sum: int = 0
		var sample_ticks: int = 240
		for _t: int in range(sample_ticks):
			if idx < sol.size():
				var r2: Dictionary = s.tap_vehicle(str(sol[idx]))
				if bool(r2["ok"]):
					idx += 1
			var t0: int = Time.get_ticks_usec()
			s.step_fixed(1.0 / 60.0)
			var dt_ms: float = float(Time.get_ticks_usec() - t0) / 1000.0
			samples.append(dt_ms)
			active_chunks_sum += s.sim.active_chunks
			active_grains_sum += s.sim.active_particles
			if s.state != PuzzleSession.SessionState.PLAYING:
				break

		samples.sort()
		var tot_ms: float = 0.0
		for v: float in samples:
			tot_ms += v
		var avg_tick_ms: float = tot_ms / float(maxi(1, samples.size()))
		var p95_idx: int = clampi(int(float(samples.size()) * 0.95), 0, samples.size() - 1)
		var p95_ms: float = samples[p95_idx] if not samples.is_empty() else 0.0
		var avg_chunks: float = float(active_chunks_sum) / float(maxi(1, samples.size()))
		var avg_moved: float = float(active_grains_sum) / float(maxi(1, samples.size()))
		var tex_kb: float = float(s.sim.width * s.sim.height * 2) / 1024.0
		print("  %-8s (%dx%d | %6d grains | Dual-R8 %.1f KB): avg_tick=%.2f ms | p95=%.2f ms | avg_active_chunks=%.1f/%d | avg_moving=%.0f/tick" % [
			pid.to_upper(), s.sim.width, s.sim.height, s.initial_total_particles, tex_kb,
			avg_tick_ms, p95_ms, avg_chunks, s.sim.total_chunks, avg_moved
		])

	print("=== Benchmark Complete ===")
	quit(0)
