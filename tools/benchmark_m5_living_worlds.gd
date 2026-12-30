extends SceneTree

## Real Desktop Performance Benchmark for Living Worlds & Travel Journey (v0.6.3-m5).
## Explicitly measures & compares on desktop Windows 11 / AMD Radeon RX Vega 10 / gl_compatibility:
##  1. Active Gameplay L13 (Alta 2x2, ~31.5k grains): Current 3D Miniature vs Cozy Pixel Art Prototype!
##  2. Active Gameplay L13 (Ultra 3x3, ~70.8k grains): Cozy Pixel Art Prototype!
##  3. Navigable Visual Travel Map (scroll + animated Camila chibi + props)
##  4. Grand Postcard Reveal Ceremony

const TMP_SAVE: String = "user://tmp_m5_lw_perf.json"


func _initialize() -> void:
	_run()


func _run() -> void:
	print("=== Cozy Sand v0.6.3-m5 — Living Worlds Performance Benchmark ===")
	print("Platform: %s | Renderer: %s | GPU: %s" % [
		OS.get_name(),
		RenderingServer.get_current_rendering_method(),
		RenderingServer.get_video_adapter_name(),
	])

	var sm: SaveManager = SaveManager.new(TMP_SAVE)
	sm.completed_levels = [1, 2, 3, 4, 5]
	sm.highest_unlocked_level = 6
	sm.unlocked_postcards = ["pc_01_sunset"]
	sm.save_data()

	var game_scene: PackedScene = load("res://scenes/gameplay/game_level.tscn") as PackedScene
	GameLevel.selected_level_number = 13
	var game: GameLevel = game_scene.instantiate() as GameLevel
	root.add_child(game)
	await _wait_frames(4)
	game.save_manager = sm

	for case_cfg: Array in [
		["3d_miniature", GameFeelConfig.DENSITY_HIGH, "L13 [3D Miniature | Alta 2x2]"],
		["pixel_art_prototype", GameFeelConfig.DENSITY_HIGH, "L13 [Pixel Art Proto | Alta 2x2]"],
		["pixel_art_prototype", GameFeelConfig.DENSITY_ULTRA, "L13 [Pixel Art Proto | Ultra 3x3]"],
	]:
		game.save_manager.visual_style = str(case_cfg[0])
		game.save_manager.sand_density_profile = str(case_cfg[1])
		game.load_level(13)
		await _wait_frames(10)
		var sol: Array = game._current_level_data.get("solution_sequence", [])
		var frame_ms: Array[float] = []
		var sim_ms: Array[float] = []
		for step: int in range(mini(5, sol.size())):
			game.session.tap_vehicle(str(sol[step]))
			for _f: int in range(20):
				var t0: int = Time.get_ticks_usec()
				await process_frame
				frame_ms.append(float(Time.get_ticks_usec() - t0) / 1000.0)
				sim_ms.append(game._sim_time_ms)
		_print_stats(str(case_cfg[2]) + " Frame", frame_ms)
		_print_stats(str(case_cfg[2]) + " Sim", sim_ms)

	# Postcard Reveal Ceremony
	game.get_postcard_reveal_modal().show_postcard_reveal(DestinationCatalog.get_postcard_for_level(5))
	var pc_ms: Array[float] = await _measure_frames(60)
	_print_stats("Postcard Reveal Ceremony (Sunburst+Photo)", pc_ms)

	# Navigable Visual Travel Map with animated Camila
	game.get_travel_map_overlay().open_map(5, 6)
	var map_ms: Array[float] = await _measure_frames(60)
	_print_stats("Navigable Travel Map (Camila Walk + Props)", map_ms)

	game.queue_free()
	await _wait_frames(2)
	for p: String in [TMP_SAVE, TMP_SAVE + ".bak"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))

	CozyIcons.clear_cache()
	PixelArtSprites.clear_cache()
	print("=================================================================")
	quit(0)


func _wait_frames(n: int) -> void:
	for _i: int in range(n):
		await process_frame


func _measure_frames(n: int) -> Array[float]:
	var arr: Array[float] = []
	for _i: int in range(n):
		var t0: int = Time.get_ticks_usec()
		await process_frame
		arr.append(float(Time.get_ticks_usec() - t0) / 1000.0)
	return arr


func _print_stats(label: String, samples: Array[float]) -> void:
	if samples.is_empty():
		return
	var s: Array[float] = samples.duplicate()
	s.sort()
	var sum: float = 0.0
	for v: float in s:
		sum += v
	var avg: float = sum / float(s.size())
	var p95: float = s[mini(s.size() - 1, int(floor(float(s.size()) * 0.95)))]
	var mx: float = s[s.size() - 1]
	print("  %-46s | avg=%6.2f ms | p95=%6.2f ms | max=%6.2f ms | ~%5.1f FPS" % [label, avg, p95, mx, 1000.0 / maxf(0.1, avg)])
