extends SceneTree

## Objective Before/After Performance Profiler for Cozy Sand (M5 Premium Pixel Art).
## Separates CPU SandSimulation, SandRenderer upload, PuzzleSession traffic, and scene frame time
## across Standard (1x), High (2x2), and Ultra (3x3) densities on Level 1 & Level 20.

func _init() -> void:
	print("=== COZY SAND — SEPARATED PERFORMANCE PROFILER ===")
	print("OS: %s | CPU threads: %d" % [OS.get_name(), OS.get_processor_count()])
	var levels: Array[int] = [1, 13, 20]
	var profiles: Array[String] = ["standard", "high", "ultra"]

	for prof: String in profiles:
		for lvl_num: int in levels:
			var lvl: Dictionary = LevelCatalog.build_level(lvl_num)
			var sess: PuzzleSession = PuzzleSession.new()
			sess.setup_level(lvl, prof)
			var rend: SandRenderer = SandRenderer.new(SandRenderer.RenderMode.GPU_DUAL_R8)
			rend.show_outlet_gate = false

			# Dispatch first 3 movable vehicles to trigger heavy simultaneous extraction + avalanche!
			var dispatched: int = 0
			for v: VehicleSpec in sess.vehicles:
				if dispatched >= 3:
					break
				var tap_r: Dictionary = sess.tap_vehicle(v.id)
				if bool(tap_r.get("dispatched", false)):
					dispatched += 1

			# Warmup 45 ticks so vehicles reach station bays and active avalanche begins
			for _w: int in range(45):
				sess.update(1.0 / 60.0, 2)

			var ticks: int = 120
			var sim_us_total: int = 0
			var traffic_us_total: int = 0
			var upload_us_total: int = 0
			var max_active_chunks: int = 0
			var grains_start: int = sess.sim.total_particles

			for _i: int in range(ticks):
				var t0: int = Time.get_ticks_usec()
				sess.update(1.0 / 60.0, 2)
				var t1: int = Time.get_ticks_usec()
				sim_us_total += int(sess.sim.last_step_ms * 1000.0)
				traffic_us_total += maxi(0, (t1 - t0) - int(sess.sim.last_step_ms * 1000.0))
				max_active_chunks = maxi(max_active_chunks, sess.sim.active_chunks)

				var tu0: int = Time.get_ticks_usec()
				rend.sync_from_simulation(sess.sim, false)
				upload_us_total += Time.get_ticks_usec() - tu0

			var sim_ms: float = float(sim_us_total) / float(ticks) / 1000.0
			var traf_ms: float = float(traffic_us_total) / float(ticks) / 1000.0
			var up_ms: float = float(upload_us_total) / float(ticks) / 1000.0
			var total_ms: float = sim_ms + traf_ms + up_ms
			var est_fps: float = minf(60.0, 1000.0 / maxf(0.1, total_ms))
			print("PROF=%-8s | L%02d (%dx%d, %d grains) | sim=%.2fms | traffic=%.2fms | tex_sync=%.2fms | total=%.2fms | est_cpu_fps=%.1f | max_chunks=%d/%d" % [
				prof, lvl_num, sess.sim.width, sess.sim.height, grains_start,
				sim_ms, traf_ms, up_ms, total_ms, est_fps, max_active_chunks, sess.sim.total_chunks
			])

	quit(0)
