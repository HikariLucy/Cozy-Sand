extends SceneTree

## Cozy Sand — M7 Complete Arcade Campaign Visual Capture & Real Rendered Performance Benchmark.
## Captures real GUI rendered screenshots of:
## - ALL 10 Destinations in unified Pixel Art Premium (Beach -> Home Sweet Home)
## - 100-Level Viewport-Culled Travel Map (Regions 6–10 + Grand Finale Monument)
## - 20-Postcard Memory-Scalable Travel Diary
## - Postcard #20 Reveal Ceremony ("El álbum completo de Camila")
## - Level 100 Grand Campaign Finale Ceremony
## Benchmarks REAL rendered (non-headless) performance:
## - Gameplay FPS / Avg ms / P95 ms / Sim ms / Sync ms across Standard, High (2x2), and Ultra (3x3)
## - 100-Level Travel Map scroll FPS & bounded LRU cache sizes
## - Static memory footprint (MB) and destination load time (ms)

var _out_dir: String = "res://docs/evidence/m7/"


func _init() -> void:
	call_deferred("_run_all")


func _wait_frames(n: int) -> void:
	for _i: int in range(n):
		await process_frame


func _snap(filename: String) -> void:
	await _wait_frames(3)
	var img: Image = root.get_viewport().get_texture().get_image()
	if img != null:
		var path: String = ProjectSettings.globalize_path(_out_dir + filename)
		img.save_png(path)
		print("CAPTURED: %s (%dx%d)" % [filename, img.get_width(), img.get_height()])


func _run_all() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out_dir))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	DisplayServer.window_set_size(Vector2i(720, 1280))
	await _wait_frames(4)

	var lvl_scene: PackedScene = load("res://scenes/gameplay/game_level.tscn") as PackedScene
	var gl: GameLevel = lvl_scene.instantiate() as GameLevel
	root.add_child(gl)
	await _wait_frames(3)

	# Keep player save clean in isolated temp path!
	gl.save_manager = SaveManager.new("user://m7_capture_tmp_save.json")
	gl.save_manager.visual_style = "pixel_art_prototype"
	gl.save_manager.sand_density_profile = GameFeelConfig.DENSITY_HIGH
	gl.set_visual_style("pixel_art_prototype")

	# 1. Capture ALL 10 Destinations in unified Pixel Art Premium & measure per-destination load ms!
	var dest_shots: Array[Array] = [
		[1,   "m7_dest01_beach.png",     2],
		[13,  "m7_dest02_forest.png",    2],
		[25,  "m7_dest03_sakura.png",    2],
		[35,  "m7_dest04_candy.png",     2],
		[45,  "m7_dest05_alps.png",      2],
		[55,  "m7_dest06_sunflower.png", 2],
		[65,  "m7_dest07_oasis.png",     2],
		[75,  "m7_dest08_lanterns.png",  2],
		[85,  "m7_dest09_clouds.png",    2],
		[100, "m7_dest10_home.png",      2],
	]
	var load_ms_max: float = 0.0
	var load_ms_sum: float = 0.0
	for entry: Array in dest_shots:
		var lnum: int = int(entry[0])
		var fname: String = str(entry[1])
		var taps: int = int(entry[2])
		var t0: int = Time.get_ticks_usec()
		gl.load_level(lnum)
		var lms: float = float(Time.get_ticks_usec() - t0) / 1000.0
		load_ms_sum += lms
		load_ms_max = maxf(load_ms_max, lms)
		await _wait_frames(4)
		var sol: Array = gl._current_level_data.get("solution_sequence", [])
		var tapped: int = 0
		for _step: int in range(54):
			if tapped < taps and tapped < sol.size():
				var r: Dictionary = gl.session.tap_vehicle(str(sol[tapped]))
				if bool(r["ok"]):
					tapped += 1
			await _wait_frames(1)
		await _snap(fname)

	var atlas_stats: Dictionary = PixelBiomeAtlas.get_cache_stats()
	var sfx_stats: Dictionary = gl.sfx.get_ambient_cache_stats()
	print("BENCH_LOAD_10_DESTS: avg_load_ms=%.2f max_load_ms=%.2f wang_cached=%d vista_cached=%d ambient_cached=%d static_mem_mb=%.1f" % [
		load_ms_sum / 10.0, load_ms_max,
		int(atlas_stats["wang_cached"]), int(atlas_stats["vistas_cached"]), int(sfx_stats["cached_ambients"]),
		float(OS.get_static_memory_usage()) / (1024.0 * 1024.0),
	])

	# 2. Real Rendered Gameplay Benchmark across Standard, High (2x2), and Ultra (3x3) on Level 100!
	for prof_id: String in [GameFeelConfig.DENSITY_STANDARD, GameFeelConfig.DENSITY_HIGH, GameFeelConfig.DENSITY_ULTRA]:
		gl.save_manager.sand_density_profile = prof_id
		gl.load_level(100)
		await _wait_frames(5)
		var sol100: Array = gl._current_level_data.get("solution_sequence", [])
		for k: int in range(mini(3, sol100.size())):
			gl.session.tap_vehicle(str(sol100[k]))
		await _wait_frames(14)

		var frame_ms_list: Array[float] = []
		var sim_sum: float = 0.0
		var sync_sum: float = 0.0
		var frames_n: int = 90
		var prev_us: int = Time.get_ticks_usec()
		for _f: int in range(frames_n):
			await process_frame
			var now_us: int = Time.get_ticks_usec()
			frame_ms_list.append(float(now_us - prev_us) / 1000.0)
			prev_us = now_us
			sim_sum += gl.get_last_sim_ms()
			sync_sum += gl.get_last_render_sync_ms()
		frame_ms_list.sort()
		var avg_ms: float = 0.0
		for v: float in frame_ms_list:
			avg_ms += v
		avg_ms /= float(maxi(1, frame_ms_list.size()))
		var p95_ms: float = frame_ms_list[mini(frame_ms_list.size() - 1, int(floor(float(frame_ms_list.size()) * 0.95)))]
		print("BENCH_RENDER_M7_%s: avg_ms=%.2f p95_ms=%.2f est_fps=%.1f sim_ms=%.2f sync_ms=%.2f grains=%d mem_mb=%.1f" % [
			prof_id.to_upper(), avg_ms, p95_ms, 1000.0 / maxf(0.1, avg_ms),
			sim_sum / float(frames_n), sync_sum / float(frames_n),
			gl.session.initial_total_particles,
			float(OS.get_static_memory_usage()) / (1024.0 * 1024.0),
		])

	# 3. Populate full 100/100 campaign completion in temp save to capture Map, Diary, Postcard #20 & Finale!
	for lv: int in range(1, 101):
		gl.save_manager.claim_level_victory(lv, 100)

	# 3a. 100-Level Travel Map captures + live scroll FPS benchmark!
	var tm: TravelMapOverlay = gl.get_travel_map_overlay()
	tm.save_manager = gl.save_manager
	gl.open_travel_map()
	await _wait_frames(5)
	var sc: CozyTouchScroll = tm.get_touch_scroll()
	sc.scroll_to_y(TravelMapOverlay.REGION_SPAN_Y * 5.0, true)
	await _snap("m7_map_dest06_sunflower.png")
	sc.scroll_to_y(TravelMapOverlay.REGION_SPAN_Y * 7.0, true)
	await _snap("m7_map_dest08_lanterns.png")
	sc.scroll_to_y(TravelMapOverlay.REGION_SPAN_Y * 9.0 + 360.0, true)
	await _snap("m7_map_dest10_home_finale.png")

	var map_ms_list: Array[float] = []
	var prev_map_us: int = Time.get_ticks_usec()
	for mf: int in range(60):
		var u: float = float(mf) / 59.0
		sc.scroll_to_y(lerpf(0.0, TravelMapOverlay.FINALE_START_Y, u), true)
		await process_frame
		var now_m: int = Time.get_ticks_usec()
		map_ms_list.append(float(now_m - prev_map_us) / 1000.0)
		prev_map_us = now_m
	map_ms_list.sort()
	var m_avg: float = 0.0
	for mv: float in map_ms_list:
		m_avg += mv
	m_avg /= float(maxi(1, map_ms_list.size()))
	print("BENCH_MAP_100_SCROLL: avg_ms=%.2f est_fps=%.1f baked_regions=%d mem_mb=%.1f" % [
		m_avg, 1000.0 / maxf(0.1, m_avg),
		TravelMapOverlay.get_baked_region_cache_count(),
		float(OS.get_static_memory_usage()) / (1024.0 * 1024.0),
	])
	tm.close_map()

	# 3b. 20-Postcard Travel Diary capture (scrolled to Hogar, dulce hogar & Album Complete footer!)
	gl._travel_diary_view.save_manager = gl.save_manager
	gl._travel_diary_view.open_diary()
	await _wait_frames(5)
	var d_max_y: float = maxf(0.0, gl._travel_diary_view.get_scroll_container().get_v_scroll_bar().max_value - 1280.0)
	gl._travel_diary_view.get_touch_scroll().scroll_to_y(d_max_y, true)
	await _snap("m7_diary_20_postcards.png")
	gl._travel_diary_view.close_diary()

	# 3c. Postcard #20 Reveal Ceremony ("El álbum completo de Camila")
	var pc20: Dictionary = DestinationCatalog.get_postcard_for_level(100)
	gl.get_postcard_reveal_modal().show_postcard_reveal(pc20)
	await _wait_frames(8)
	await _snap("m7_postcard_20_reveal.png")
	gl.get_postcard_reveal_modal().visible = false

	# 3d. Level 100 Grand Campaign Finale Ceremony
	gl.get_campaign_finale_modal().show_campaign_finale(gl.save_manager, gl._initial_souvenir_texture)
	await _wait_frames(8)
	await _snap("m7_campaign_finale_ceremony.png")

	# Cleanup temp save
	for p: String in ["user://m7_capture_tmp_save.json", "user://m7_capture_tmp_save.json.bak"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))

	gl.queue_free()
	print("=== M7 CAPTURE & RENDERED BENCHMARK SUITE COMPLETE ===")
	quit(0)
