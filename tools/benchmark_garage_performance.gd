extends SceneTree

## Cozy Sand — Garage Challenge Controlled Performance & Memory Profiler (M9 Phase M).
## Run live (NOT headless) with VSync disabled for honest desktop GPU metrics:
##   godot --path . --resolution 720x1280 --disable-vsync --script res://tools/benchmark_garage_performance.gd


func _init() -> void:
	call_deferred("_run_bench")


func _run_bench() -> void:
	await process_frame
	await process_frame
	print("=== Cozy Sand — M9 Garage Challenge Controlled Performance Profiler ===")
	print("GPU: %s | Viewport: %s" % [RenderingServer.get_video_adapter_name(), str(root.get_visible_rect().size)])

	var gl_scene: PackedScene = load("res://scenes/garage/garage_level.tscn") as PackedScene
	var t_load0: int = Time.get_ticks_usec()
	GarageLevel.pending_level_number = 1
	var gl: GarageLevel = gl_scene.instantiate() as GarageLevel
	root.add_child(gl)
	await process_frame
	await process_frame
	var load_ms: float = float(Time.get_ticks_usec() - t_load0) / 1000.0
	print("SCENE_LOAD_MS=%.2f | MEM_MB=%.1f" % [load_ms, float(OS.get_static_memory_usage()) / (1024.0 * 1024.0)])

	# 1. Measure 6x6 Pixel Art (180 frames)
	gl.save_manager.visual_style = "pixel_art_prototype"
	gl.load_garage_level(10, false)
	await _measure_frames("GARAGE_6x6_PIXEL", 180)

	# 2. Measure 7x7 Pixel Art (180 frames)
	gl.load_garage_level(100, false)
	await _measure_frames("GARAGE_7x7_PIXEL", 180)

	# 3. Measure 7x7 Miniatura 3D (180 frames)
	gl.save_manager.visual_style = "3d_miniature"
	gl.load_garage_level(100, false)
	await _measure_frames("GARAGE_7x7_3D", 180)

	# 4. Rapid 10-destination Garage switching latency & bounded cache check!
	gl.save_manager.visual_style = "pixel_art_prototype"
	var sw_times: Array[float] = []
	for ch: int in range(1, 11):
		var t0: int = Time.get_ticks_usec()
		gl.load_garage_level(ch * 10, false)
		await process_frame
		sw_times.append(float(Time.get_ticks_usec() - t0) / 1000.0)
	var sw_avg: float = 0.0
	var sw_max: float = 0.0
	for v: float in sw_times:
		sw_avg += v
		sw_max = maxf(sw_max, v)
	sw_avg /= float(sw_times.size())
	var cstats: Dictionary = PixelBiomeAtlas.get_cache_stats()
	print("GARAGE_10_DEST_SWITCH: avg=%.2fms | max=%.2fms | wang=%d vista=%d | mem=%.1fMB" % [
		sw_avg, sw_max, int(cstats["wang_cached"]), int(cstats["vistas_cached"]),
		float(OS.get_static_memory_usage()) / (1024.0 * 1024.0)
	])

	# 5. Prolonged drag/move/undo/hint session stability (240 frames)
	gl.load_garage_level(65, false)
	var sess_times: Array[float] = []
	for f_i: int in range(240):
		var ft0: int = Time.get_ticks_usec()
		if f_i % 40 == 10 and not gl.session.is_won:
			gl.hint_system.request_hint(gl.session, true)
		elif f_i % 40 == 25 and gl.session.can_undo():
			gl.session.undo()
		await process_frame
		sess_times.append(float(Time.get_ticks_usec() - ft0) / 1000.0)
	_print_stats("GARAGE_PROLONGED_240F", sess_times)

	# 6. Repeated scene create/free leak check (8 cycles)
	gl.queue_free()
	await process_frame
	var mem_start: float = float(OS.get_static_memory_usage()) / (1024.0 * 1024.0)
	for cy: int in range(8):
		GarageLevel.pending_level_number = ((cy * 12) % 100) + 1
		var g_tmp: GarageLevel = gl_scene.instantiate() as GarageLevel
		root.add_child(g_tmp)
		await process_frame
		g_tmp.queue_free()
		await process_frame
	var mem_end: float = float(OS.get_static_memory_usage()) / (1024.0 * 1024.0)
	print("REPEATED_LOAD_8X: mem_start=%.1fMB -> mem_end=%.1fMB (delta=%+.2fMB)" % [mem_start, mem_end, mem_end - mem_start])

	# 7. Mode switch timing (MainMenu <-> GarageLevel)
	var mm_scene: PackedScene = load("res://scenes/main/main.tscn") as PackedScene
	var tm0: int = Time.get_ticks_usec()
	var mm: MainMenu = mm_scene.instantiate() as MainMenu
	root.add_child(mm)
	await process_frame
	var mm_ms: float = float(Time.get_ticks_usec() - tm0) / 1000.0
	mm.open_garage_selector()
	await process_frame
	await process_frame
	await _measure_frames("GARAGE_MAP_100_IDLE", 90)
	print("MAIN_MENU_SWITCH_MS=%.2f | FINAL_MEM_MB=%.1f" % [mm_ms, float(OS.get_static_memory_usage()) / (1024.0 * 1024.0)])
	quit(0)


func _measure_frames(label: String, count: int) -> void:
	# Warmup 10 frames
	for _w: int in range(10):
		await process_frame
	var times: Array[float] = []
	var prev_us: int = Time.get_ticks_usec()
	for _i: int in range(count):
		await process_frame
		var now_us: int = Time.get_ticks_usec()
		times.append(float(now_us - prev_us) / 1000.0)
		prev_us = now_us
	_print_stats(label, times)


func _print_stats(label: String, times: Array[float]) -> void:
	if times.is_empty():
		return
	var sorted: Array[float] = times.duplicate()
	sorted.sort()
	var sum_v: float = 0.0
	for v: float in sorted:
		sum_v += v
	var avg: float = sum_v / float(sorted.size())
	var p95: float = sorted[clampi(int(floor(float(sorted.size() - 1) * 0.95)), 0, sorted.size() - 1)]
	var p99: float = sorted[clampi(int(floor(float(sorted.size() - 1) * 0.99)), 0, sorted.size() - 1)]
	var fps: float = 1000.0 / maxf(0.1, avg)
	var mem: float = float(OS.get_static_memory_usage()) / (1024.0 * 1024.0)
	print("%s: avg=%.2fms | p95=%.2fms | p99=%.2fms | fps=%.1f | mem=%.1fMB" % [label, avg, p95, p99, fps, mem])
