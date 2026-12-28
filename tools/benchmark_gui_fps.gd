extends Node

## M1.6 Real GUI Frame-Time & FPS Benchmark (gl_compatibility live rendering window).
## Measures real rendered frame time (ms), real FPS, sim tick (ms), render sync (ms),
## active chunks, and static memory in M0 CPU mode vs M1 GPU+Chunks mode.

const WARMUP_FRAMES: int = 25
const MEASURE_FRAMES: int = 90


func _ready() -> void:
	await _run_all()
	get_tree().quit(0)


func _run_all() -> void:
	print("=== Cozy Sand — M1.6 Real GUI Frame-Time & FPS Benchmark (gl_compatibility) ===")
	print("GPU: %s" % RenderingServer.get_video_adapter_name())
	print("| Grid | Particles | Mode | Avg Frame (ms) | P95 Frame (ms) | Real FPS | Avg Sim (ms) | Render Sync (ms) | Chunks (Act/Tot) | Mem (MB) |")
	print("| :--- | ---: | :--- | ---: | ---: | ---: | ---: | ---: | :--- | ---: |")

	var gp_scene: PackedScene = load("res://scenes/playground/granular_playground.tscn")
	var gp: GranularPlayground = gp_scene.instantiate()
	add_child(gp)

	for grid_idx: int in [0, 1, 2]:
		for use_m1: bool in [false, true]:
			gp.current_grid_idx = grid_idx
			gp.m1_mode_enabled = use_m1
			gp.load_artwork(SandArtworkGenerator.ARTWORK_CUPCAKE)
			gp.set_engine_mode_m1(use_m1)
			gp.set_collector_active(0, true)
			gp.set_collector_active(1, true)

			var initial_particles: int = gp.sim.total_particles
			var grid_str: String = "%dx%d" % [gp.sim.width, gp.sim.height]
			var mode_str: String = "M1 (Chunks+GPU)" if use_m1 else "M0 (Full+CPU)"

			for _w: int in range(WARMUP_FRAMES):
				await get_tree().process_frame

			var frame_ms_arr: Array[float] = []
			var sim_sum: float = 0.0
			var ren_sum: float = 0.0
			var chunk_sum: float = 0.0
			var prev_us: int = Time.get_ticks_usec()

			for _f: int in range(MEASURE_FRAMES):
				await get_tree().process_frame
				var now_us: int = Time.get_ticks_usec()
				frame_ms_arr.append(float(now_us - prev_us) / 1000.0)
				prev_us = now_us
				sim_sum += gp.sim.last_step_ms
				ren_sum += gp.renderer.last_total_sync_ms
				chunk_sum += float(gp.sim.active_chunks)

			frame_ms_arr.sort()
			var f_sum: float = 0.0
			for fm: float in frame_ms_arr:
				f_sum += fm
			var avg_f: float = f_sum / float(frame_ms_arr.size())
			var p95_f: float = frame_ms_arr[mini(frame_ms_arr.size() - 1, int(floor(float(frame_ms_arr.size()) * 0.95)))]
			var real_fps: float = 1000.0 / maxf(0.1, avg_f)
			var mem_mb: float = float(OS.get_static_memory_usage()) / 1048576.0

			print("| %s | %d | %s | %.2f | %.2f | %.1f | %.2f | %.2f | %.1f/%d | %.2f |" % [
				grid_str, initial_particles, mode_str,
				avg_f, p95_f, real_fps,
				sim_sum / float(MEASURE_FRAMES),
				ren_sum / float(MEASURE_FRAMES),
				chunk_sum / float(MEASURE_FRAMES), gp.sim.total_chunks,
				mem_mb
			])

	gp.queue_free()
	print("GUI Frame-Time Benchmark complete.")
