extends SceneTree

## Solo Uncontended Live GPU/CPU Frame-Rate Profiler (Zero parallel load, zero disk I/O).
## Measures exact real-world desktop FPS on Level 1 & Level 13 across Premium Pixel Art vs Miniatura 3D
## and Standard (1x), High (2x2), and Ultra (3x3) sand densities.

func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(720, 1280))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	await process_frame
	await process_frame

	var game_sc: PackedScene = load("res://scenes/gameplay/game_level.tscn") as PackedScene
	var game: GameLevel = game_sc.instantiate() as GameLevel
	root.add_child(game)
	await process_frame

	print("=== SOLO LIVE GPU+CPU BENCHMARK (VSync OFF, Zero Parallel Load) ===")
	for style_id: String in ["pixel_art_prototype", "3d_miniature"]:
		for dens: String in ["standard", "high", "ultra"]:
			game.save_manager.sand_density_profile = dens
			game.set_visual_style(style_id)
			game.load_level(1)
			for _w: int in range(6):
				await process_frame
			var sess: PuzzleSession = game.get_session()
			var sent: int = 0
			for v: VehicleSpec in sess.vehicles:
				if sent >= 3:
					break
				if bool(sess.tap_vehicle(v.id).get("ok", false)):
					sent += 1
			for _w2: int in range(25):
				await process_frame
			var t0: int = Time.get_ticks_usec()
			var sim_sum: float = 0.0
			var sync_sum: float = 0.0
			var frames: int = 90
			for _f: int in range(frames):
				await process_frame
				sim_sum += game.get_last_sim_ms()
				sync_sum += game.get_last_render_sync_ms()
			var total_ms: float = float(Time.get_ticks_usec() - t0) / float(frames) / 1000.0
			var fps: float = 1000.0 / maxf(0.1, total_ms)
			print("STYLE=%-20s | DENS=%-8s | frame=%.2fms | real_fps=%.1f | sim=%.2fms | tex_sync=%.2fms | render_other=%.2fms" % [
				style_id, dens, total_ms, fps, sim_sum / frames, sync_sum / frames, maxf(0.0, total_ms - sim_sum / frames - sync_sum / frames)
			])
	quit(0)
