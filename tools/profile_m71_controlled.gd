extends SceneTree

## Cozy Sand — M7.1 Controlled Per-Subsystem Performance Profiler (FASE F).
## Runs SOLO (no background contention) to measure exact per-subsystem latencies on real rendered GPU:
## - Total frame time (Avg / P95 / P99 / Est FPS)
## - Sim ms (PuzzleSession.step_fixed = SandSimulation + Traffic)
## - Sand GPU sync ms (SandRenderer.sync_from_simulation Dual-R8 upload)
## - Pixel/3D View sync ms
## - Destination switch cold/warm load latency (ms)
## - 100-Level Travel Map scroll latency & static memory footprint (MB)


func _init() -> void:
	call_deferred("_run_profile")


func _wait_frames(n: int) -> void:
	for _i: int in range(n):
		await process_frame


func _run_profile() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	DisplayServer.window_set_size(Vector2i(720, 1280))
	await _wait_frames(6)

	var lvl_scene: PackedScene = load("res://scenes/gameplay/game_level.tscn") as PackedScene
	var gl: GameLevel = lvl_scene.instantiate() as GameLevel
	root.add_child(gl)
	await _wait_frames(4)

	gl.save_manager = SaveManager.new("user://m71_profile_tmp_save.json")
	gl.save_manager.visual_style = "pixel_art_prototype"
	gl.set_visual_style("pixel_art_prototype")

	print("=== COZY SAND M7.1 — CONTROLLED LIVE GPU PROFILER ===")
	print("Renderer: %s | Viewport: 720x1280 | VSync: OFF" % RenderingServer.get_video_adapter_name())

	# 1. Active pouring gameplay profile across Standard (1x1), High (2x2), Ultra (3x3) in Pixel Art Premium
	for style_id: String in ["pixel_art_prototype", "3d_miniature"]:
		gl.save_manager.visual_style = style_id
		gl.set_visual_style(style_id)
		var profiles: Array[String] = []
		if style_id == "pixel_art_prototype":
			profiles = [GameFeelConfig.DENSITY_STANDARD, GameFeelConfig.DENSITY_HIGH, GameFeelConfig.DENSITY_ULTRA]
		else:
			profiles = [GameFeelConfig.DENSITY_HIGH]
		for prof_id: String in profiles:
			gl.save_manager.sand_density_profile = prof_id
			var t_load0: int = Time.get_ticks_usec()
			gl.load_level(100)
			var load_ms: float = float(Time.get_ticks_usec() - t_load0) / 1000.0
			await _wait_frames(6)

			# Tap 3 vehicles and wait until sand is ACTUALLY pouring so all densities are measured under peak load!
			var sol: Array = gl._current_level_data.get("solution_sequence", [])
			for k: int in range(mini(3, sol.size())):
				gl.session.tap_vehicle(str(sol[k]))
			var init_g: int = gl.session.initial_total_particles
			var wait_f: int = 0
			while wait_f < 180 and gl.session.sim.total_particles >= init_g:
				await process_frame
				wait_f += 1
			await _wait_frames(8)

			var frames_n: int = 120
			var f_ms: Array[float] = []
			var sim_sum: float = 0.0
			var sync_sum: float = 0.0
			var traffic_sum: float = 0.0
			var g_start: int = gl.session.sim.total_particles
			var prev_us: int = Time.get_ticks_usec()
			for _f: int in range(frames_n):
				await process_frame
				var now_us: int = Time.get_ticks_usec()
				f_ms.append(float(now_us - prev_us) / 1000.0)
				prev_us = now_us
				sim_sum += gl.get_last_sim_ms()
				sync_sum += gl.get_last_render_sync_ms()
				traffic_sum += gl.session.last_traffic_time_ms
			var g_poured: int = g_start - gl.session.sim.total_particles
			f_ms.sort()
			var avg_ms: float = 0.0
			for v: float in f_ms:
				avg_ms += v
			avg_ms /= float(frames_n)
			var p95_ms: float = f_ms[mini(frames_n - 1, int(floor(float(frames_n) * 0.95)))]
			var p99_ms: float = f_ms[mini(frames_n - 1, int(floor(float(frames_n) * 0.99)))]
			print("PROFILE [%s | %s]: avg=%.2fms p95=%.2fms p99=%.2fms fps=%.1f | sim=%.2fms (traffic=%.2fms) sync=%.2fms | poured=%d | load=%.1fms | grains=%d | mem=%.1fMB" % [
				style_id, prof_id.to_upper(), avg_ms, p95_ms, p99_ms, 1000.0 / maxf(0.1, avg_ms),
				sim_sum / float(frames_n), traffic_sum / float(frames_n), sync_sum / float(frames_n),
				g_poured, load_ms, gl.session.initial_total_particles,
				float(OS.get_static_memory_usage()) / (1024.0 * 1024.0),
			])

	# 2. Destination-Switch Latency across all 10 Biomes (cold LRU churn)
	gl.save_manager.visual_style = "pixel_art_prototype"
	gl.save_manager.sand_density_profile = GameFeelConfig.DENSITY_HIGH
	gl.set_visual_style("pixel_art_prototype")
	PixelBiomeAtlas.clear_cache()
	var d_lvls: Array[int] = [1, 11, 21, 31, 41, 51, 61, 71, 81, 91]
	var switch_ms: Array[float] = []
	for dl: int in d_lvls:
		var t0: int = Time.get_ticks_usec()
		gl.load_level(dl)
		switch_ms.append(float(Time.get_ticks_usec() - t0) / 1000.0)
		await _wait_frames(2)
	var sw_avg: float = 0.0
	var sw_max: float = 0.0
	for s: float in switch_ms:
		sw_avg += s
		sw_max = maxf(sw_max, s)
	sw_avg /= float(switch_ms.size())
	var a_st: Dictionary = PixelBiomeAtlas.get_cache_stats()
	var s_st: Dictionary = gl.sfx.get_ambient_cache_stats()
	print("PROFILE [10-DEST SWITCH]: avg=%.1fms max=%.1fms | wang=%d vista=%d ambient=%d | mem=%.1fMB" % [
		sw_avg, sw_max, int(a_st["wang_cached"]), int(a_st["vistas_cached"]), int(s_st["cached_ambients"]),
		float(OS.get_static_memory_usage()) / (1024.0 * 1024.0),
	])

	# 3. 100-Level Travel Map Scroll Profile
	for lv: int in range(1, 101):
		gl.save_manager.claim_level_victory(lv, 100)
	var tm: TravelMapOverlay = gl.get_travel_map_overlay()
	tm.save_manager = gl.save_manager
	gl.open_travel_map()
	await _wait_frames(5)
	var sc: CozyTouchScroll = tm.get_touch_scroll()
	var map_ms: Array[float] = []
	var prev_m: int = Time.get_ticks_usec()
	for mf: int in range(90):
		var u: float = float(mf) / 89.0
		sc.scroll_to_y(lerpf(0.0, TravelMapOverlay.FINALE_START_Y, u), true)
		await process_frame
		var now_m: int = Time.get_ticks_usec()
		map_ms.append(float(now_m - prev_m) / 1000.0)
		prev_m = now_m
	map_ms.sort()
	var m_avg: float = 0.0
	for mv: float in map_ms:
		m_avg += mv
	m_avg /= float(map_ms.size())
	var m_p95: float = map_ms[mini(map_ms.size() - 1, int(floor(float(map_ms.size()) * 0.95)))]
	print("PROFILE [MAP 100 SCROLL]: avg=%.2fms p95=%.2fms fps=%.1f | baked_regions=%d | mem=%.1fMB" % [
		m_avg, m_p95, 1000.0 / maxf(0.1, m_avg),
		TravelMapOverlay.get_baked_region_cache_count(),
		float(OS.get_static_memory_usage()) / (1024.0 * 1024.0),
	])
	tm.close_map()

	# 4. Headless Pure-Sim Benchmark (clearly separated from live GPU FPS!)
	var d100: Dictionary = LevelCatalog.build_level(100)
	for prof_h: String in [GameFeelConfig.DENSITY_STANDARD, GameFeelConfig.DENSITY_HIGH, GameFeelConfig.DENSITY_ULTRA]:
		var ps: PuzzleSession = PuzzleSession.new()
		ps.setup_level(d100, prof_h)
		var sol_h: Array = d100["solution_sequence"]
		for k2: int in range(mini(3, sol_h.size())):
			ps.tap_vehicle(str(sol_h[k2]))
		for _w: int in range(25):
			ps.step_fixed(1.0 / 60.0)
		var t_h0: int = Time.get_ticks_usec()
		var steps_h: int = 120
		for _s: int in range(steps_h):
			ps.step_fixed(1.0 / 60.0)
		var h_ms: float = float(Time.get_ticks_usec() - t_h0) / (1000.0 * float(steps_h))
		print("BENCH_PURE_SIM_CPU [%s]: avg_step=%.2fms (active_chunks=%d/%d, grains=%d)" % [
			prof_h.to_upper(), h_ms, ps.sim.active_chunks, ps.sim.total_chunks, ps.sim.total_particles
		])

	for p: String in ["user://m71_profile_tmp_save.json", "user://m71_profile_tmp_save.json.bak"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))

	gl.queue_free()
	print("=== M7.1 CONTROLLED PROFILER COMPLETE ===")
	quit(0)
