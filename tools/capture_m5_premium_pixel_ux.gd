extends SceneTree

## Real Visual Capture, Real FPS Profiler & Video Frame Recorder for:
## - Premium Pixel Art Showcase (Playa de las Cerezas L1, Bosque de las Luciérnagas L13 & L20)
## - Side-by-side comparison vs Miniatura 3D
## - Mobile UX Full-Screen Travel Map & Travel Diary vertical touch-scroll captures + 1220x2712 check!

const EV_DIR: String = "res://docs/evidence"
const FRAMES_DIR: String = "C:/Users/FGS/.gemini/antigravity/brain/1a0345b7-9e1b-4fa2-bee5-2112da7d6e68/scratch/video_frames"

var _frame_idx: int = 0


func _init() -> void:
	call_deferred("_run")


func _save_shot(filename: String) -> void:
	await process_frame
	await process_frame
	var img: Image = root.get_texture().get_image()
	var out_p: String = ProjectSettings.globalize_path(EV_DIR + "/" + filename)
	img.save_png(out_p)
	print("CAPTURED: %s (%dx%d)" % [filename, img.get_width(), img.get_height()])


func _save_video_frame() -> void:
	var img: Image = root.get_texture().get_image()
	var p: String = "%s/frame_%04d.png" % [FRAMES_DIR, _frame_idx]
	img.save_png(p)
	_frame_idx += 1


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(EV_DIR))
	DirAccess.make_dir_recursive_absolute(FRAMES_DIR)
	DisplayServer.window_set_size(Vector2i(720, 1280))
	await process_frame
	await process_frame

	# 1. Load GameLevel — Level 1 (Playa de las Cerezas)
	var game_sc: PackedScene = load("res://scenes/gameplay/game_level.tscn") as PackedScene
	var game: GameLevel = game_sc.instantiate() as GameLevel
	GameLevel.selected_level_number = 1
	root.add_child(game)
	await process_frame
	await process_frame

	# 1A. Miniatura 3D baseline capture of L01
	game.set_visual_style("3d_miniature")
	game.load_level(1)
	for _i: int in range(6):
		await process_frame
	await _save_shot("m5_miniature3d_beach_l01.png")

	# Measure real 3D FPS during active High (2x2) extraction on L01
	_dispatch_first_n(game, 3)
	var fps_3d: Dictionary = await _measure_live_frames(game, 60)
	print("LIVE_FPS_3D_L01_HIGH: avg_frame_ms=%.2f est_fps=%.1f sim_ms=%.2f" % [fps_3d["avg_ms"], fps_3d["fps"], fps_3d["sim_ms"]])

	# 1B. Premium Pixel Art capture of L01 (Playa de las Cerezas) + video clip!
	game.set_visual_style("pixel_art_prototype")
	game.load_level(1)
	for _i: int in range(6):
		await process_frame
	await _save_shot("m5_premium_pixel_beach_l01.png")

	# Measure fair real GPU FPS in Premium Pixel Art (ZERO disk PNG writes inside timing loop!)
	_dispatch_first_n(game, 3)
	var fps_px: Dictionary = await _measure_live_frames(game, 60)
	print("LIVE_FPS_PIXEL_L01_HIGH: avg_frame_ms=%.2f est_fps=%.1f sim_ms=%.2f" % [fps_px["avg_ms"], fps_px["fps"], fps_px["sim_ms"]])

	# Now record lively gameplay video clip of Playa de las Cerezas L01 (fresh reload)
	game.load_level(1)
	for _k: int in range(4):
		await process_frame
	_dispatch_first_n(game, 3)
	for f: int in range(40):
		await process_frame
		if f == 20:
			await _save_shot("m5_premium_pixel_beach_l01_active.png")
		_save_video_frame()

	# 2. Bosque de las Luciérnagas — Level 13 & Level 20!
	game.load_level(13)
	for _i: int in range(6):
		await process_frame
	await _save_shot("m5_premium_pixel_forest_l13.png")
	_dispatch_first_n(game, 3)
	for f: int in range(40):
		await process_frame
		if f == 20:
			await _save_shot("m5_premium_pixel_forest_l13_active.png")
		_save_video_frame()

	game.load_level(20)
	for _i: int in range(6):
		await process_frame
	await _save_shot("m5_premium_pixel_forest_l20.png")

	game.set_visual_style("3d_miniature")
	game.load_level(20)
	for _i: int in range(6):
		await process_frame
	await _save_shot("m5_miniature3d_forest_l20.png")

	game.queue_free()
	await process_frame

	# 3. Main Menu + Full-Screen Immersive Travel Map + Full-Screen Travel Diary (Touch Scroll!)
	var menu_sc: PackedScene = load("res://scenes/main/main.tscn") as PackedScene
	var menu: MainMenu = menu_sc.instantiate() as MainMenu
	root.add_child(menu)
	await process_frame
	await process_frame

	# Populate rich travel progress so postcards & both regions shine in captures!
	menu.save_manager.completed_levels = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12]
	menu.save_manager.highest_unlocked_level = 13
	menu.save_manager.unlocked_postcards = ["pc_01_sunset", "pc_02_farewell_beach"]
	menu.save_manager.earned_badges = ["badge_dest_01"]
	menu._refresh_progress_ui()

	# Open Full-Screen Travel Map with Camila walking from L12 -> L13!
	menu.open_travel_map(12, 13)
	for _i: int in range(8):
		await process_frame

	var map_ov: TravelMapOverlay = menu.get_travel_map_overlay()
	var m_ctrl: CozyTouchScroll = map_ov.get_touch_scroll()
	m_ctrl.scroll_to_y(0.0, true)
	for _i: int in range(4):
		await process_frame
	await _save_shot("m5_mobile_ux_map_beach.png")

	# Smoothly touch-drag scroll down the Full-Screen Travel Map for video & forest/bottom captures!
	for step_s: int in range(30):
		var target_y: float = (float(step_s) / 29.0) * float(m_ctrl.get_max_scroll_y())
		m_ctrl.scroll_to_y(target_y, true)
		await process_frame
		if step_s == 16:
			await _save_shot("m5_mobile_ux_map_forest.png")
		if step_s == 29:
			await _save_shot("m5_mobile_ux_map_horizons.png")
		_save_video_frame()

	# Open Full-Screen Travel Diary Album & touch-drag scroll!
	menu.open_memories_modal()
	for _i: int in range(6):
		await process_frame
	var diary: TravelDiaryView = menu.get_travel_diary_view()
	var d_ctrl: CozyTouchScroll = diary.get_touch_scroll()
	await _save_shot("m5_mobile_ux_diary_top.png")
	for step_d: int in range(24):
		var dy: float = (float(step_d) / 23.0) * float(d_ctrl.get_max_scroll_y())
		d_ctrl.scroll_to_y(dy, true)
		await process_frame
		if step_d == 18:
			await _save_shot("m5_mobile_ux_diary_scrolled.png")
		_save_video_frame()

	# 4. Verify Xiaomi 20:9 high-DPI aspect ratio (610x1356 scaled 1:2 of 1220x2712!)
	DisplayServer.window_set_size(Vector2i(610, 1356))
	menu.open_travel_map(-1, -1)
	for _i: int in range(8):
		await process_frame
	await _save_shot("m5_mobile_ux_map_20_9.png")

	print("=== ALL CAPTURES & %d VIDEO FRAMES COMPLETE ===" % _frame_idx)
	quit(0)


func _dispatch_first_n(game: GameLevel, count: int) -> void:
	var sess: PuzzleSession = game.get_session()
	if sess == null:
		return
	var sent: int = 0
	for v: VehicleSpec in sess.vehicles:
		if sent >= count:
			break
		var r: Dictionary = sess.tap_vehicle(v.id)
		if bool(r.get("ok", false)):
			sent += 1


func _measure_live_frames(game: GameLevel, n_frames: int) -> Dictionary:
	var t0: int = Time.get_ticks_usec()
	var sim_sum: float = 0.0
	for _i: int in range(n_frames):
		await process_frame
		sim_sum += game.get_last_sim_ms()
	var avg_ms: float = float(Time.get_ticks_usec() - t0) / float(n_frames) / 1000.0
	return {
		"avg_ms": avg_ms,
		"fps": minf(60.0, 1000.0 / maxf(0.1, avg_ms)),
		"sim_ms": sim_sum / float(n_frames),
	}
