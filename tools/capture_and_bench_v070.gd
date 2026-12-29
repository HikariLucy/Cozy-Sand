extends SceneTree

## Cozy Sand — v0.7.0-m5 World Expansion, Visual Cohesion & Performance Verification Tool.
## Captures real rendered screenshots of:
## - Modal layer isolation proof (Settings over active Pixel Art Beach + Victory over Sakura)
## - All 5 Unified Pixel Art Premium Destinations (Beach, Forest, Sakura, Candy Village, Snowy Alps)
## - Expanded 5-Region Travel Map & 10-Postcard Travel Diary
## Also executes reproducible rendered multi-vehicle High (2x2) & Ultra (3x3) frame-time benchmarks
## reporting Avg ms, P95 ms, Sim ms, Sync ms, and Est FPS cleanly!

var _out_dir: String = "res://docs/evidence/"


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
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	DisplayServer.window_set_size(Vector2i(720, 1280))
	await _wait_frames(4)

	var lvl_scene: PackedScene = load("res://scenes/gameplay/game_level.tscn") as PackedScene
	var gl: GameLevel = lvl_scene.instantiate() as GameLevel
	root.add_child(gl)
	await _wait_frames(3)

	# Switch to approved Pixel Art Premium style + High (2x2) density
	gl.save_manager.visual_style = "pixel_art_prototype"
	gl.save_manager.sand_density_profile = GameFeelConfig.DENSITY_HIGH
	gl.save_manager.save_data()
	gl.set_visual_style("pixel_art_prototype")

	# 1. Capture ALL 5 Unified Pixel Art Destinations!
	var dest_shots: Array[Array] = [
		[1, "m5_v070_dest1_beach.png", 3],
		[13, "m5_v070_dest2_forest.png", 2],
		[25, "m5_v070_dest3_sakura.png", 2],
		[35, "m5_v070_dest4_candy.png", 2],
		[50, "m5_v070_dest5_alps.png", 2],
	]
	for entry: Array in dest_shots:
		var lnum: int = int(entry[0])
		var fname: String = str(entry[1])
		var taps: int = int(entry[2])
		gl.load_level(lnum)
		await _wait_frames(4)
		# Tap first N valid solution vehicles so sand pours & 5-bay live strip is active!
		var sol: Array = gl._current_level_data.get("solution_sequence", [])
		var tapped: int = 0
		for _step: int in range(60):
			if tapped < taps and tapped < sol.size():
				var r: Dictionary = gl.session.tap_vehicle(str(sol[tapped]))
				if bool(r["ok"]):
					tapped += 1
			await _wait_frames(1)
		await _snap(fname)

	# 2. Structural Modal Isolation Proof (Settings & Victory over active Pixel Art Beach & Sakura!)
	gl.load_level(1)
	await _wait_frames(4)
	var sol1: Array = gl._current_level_data.get("solution_sequence", [])
	for _s: int in range(3):
		if _s < sol1.size():
			gl.session.tap_vehicle(str(sol1[_s]))
			await _wait_frames(12)
	gl.open_settings()
	await _wait_frames(6)
	await _snap("m5_v070_modal_settings_clean.png")
	gl.close_settings()

	gl.load_level(25)
	await _wait_frames(4)
	gl.call("_present_victory_card")
	await _wait_frames(8)
	await _snap("m5_v070_modal_victory_clean.png")
	gl.call("_hide_all_modals")

	# 3. Reproducible Rendered Performance Benchmark (Avg ms, P95 ms, Sim ms, Sync ms at High & Ultra!)
	for prof_id: String in [GameFeelConfig.DENSITY_HIGH, GameFeelConfig.DENSITY_ULTRA]:
		gl.save_manager.sand_density_profile = prof_id
		gl.load_level(25)
		await _wait_frames(5)
		var sol25: Array = gl._current_level_data.get("solution_sequence", [])
		for k: int in range(mini(3, sol25.size())):
			gl.session.tap_vehicle(str(sol25[k]))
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
		print("BENCH_RENDER_PIXEL_%s: avg_ms=%.2f p95_ms=%.2f est_fps=%.1f sim_ms=%.2f sync_ms=%.2f grains=%d" % [
			prof_id.to_upper(), avg_ms, p95_ms, 1000.0 / maxf(0.1, avg_ms),
			sim_sum / float(frames_n), sync_sum / float(frames_n), gl.session.initial_total_particles
		])

	# 4. Expanded 5-Region Travel Map & 10-Postcard Diary Captures
	gl.save_manager.highest_unlocked_level = 45
	gl.save_manager.completed_levels.clear()
	for lv: int in range(1, 45):
		gl.save_manager.completed_levels.append(lv)
	gl.save_manager.unlocked_postcards = [
		"pc_01_sunset", "pc_02_farewell_beach", "pc_03_fireflies_trail", "pc_04_forest_moon",
		"pc_05_sakura_bridge", "pc_06_sakura_picnic", "pc_07_bakery", "pc_08_sweet_plaza",
		"pc_09_chalet", "pc_10_summit_view",
	]
	gl.save_manager.earned_badges = ["badge_dest_01", "badge_dest_02", "badge_dest_03", "badge_dest_04", "badge_dest_05"]

	gl.open_travel_map()
	await _wait_frames(5)
	var tm: TravelMapOverlay = gl.get_travel_map_overlay()
	tm.get_touch_scroll().scroll_to_y(TravelMapOverlay.REGION_SPAN_Y * 2.0, true)
	await _snap("m5_v070_map_sakura.png")
	tm.get_touch_scroll().scroll_to_y(TravelMapOverlay.REGION_SPAN_Y * 3.0, true)
	await _snap("m5_v070_map_candy.png")
	tm.get_touch_scroll().scroll_to_y(TravelMapOverlay.REGION_SPAN_Y * 4.0, true)
	await _snap("m5_v070_map_alps.png")
	tm.close_map()

	gl._travel_diary_view.save_manager = gl.save_manager
	gl._travel_diary_view.open_diary()
	await _wait_frames(4)
	gl._travel_diary_view.get_touch_scroll().scroll_to_y(2100.0, true)
	await _snap("m5_v070_diary_expansion_postcards.png")

	gl.queue_free()
	print("=== v0.7.0 CAPTURE & BENCHMARK SUITE COMPLETE ===")
	quit(0)
