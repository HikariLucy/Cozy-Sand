extends SceneTree

## Real Desktop Performance Benchmark for Mobile Game UI & Artistic Identity (v0.6.2-m5).
## Measures real OpenGL Compatibility frame times on desktop Windows 11 (explicitly labeled Desktop,
## NEVER extrapolated to Android) across:
##  1. Main Menu living diorama idle + modal open/close transitions (Destinations, Levels, Settings, Diary)
##  2. Active Gameplay with Cozy Craft HUD & overlays at Alta (2x2, ~32k grains)
##  3. Active Gameplay with Cozy Craft HUD & overlays at Ultra (3x3, ~71k grains)

const TMP_SAVE: String = "user://tmp_m5_ui_perf.json"


func _initialize() -> void:
	_run_bench()


func _run_bench() -> void:
	print("=== Cozy Sand v0.6.2-m5 — UI Transitions & High/Ultra Gameplay Benchmark ===")
	print("Platform: %s | Renderer: %s | GPU: %s" % [
		OS.get_name(),
		RenderingServer.get_current_rendering_method(),
		RenderingServer.get_video_adapter_name(),
	])

	var sm: SaveManager = SaveManager.new(TMP_SAVE)
	sm.completed_levels = [1, 2, 3, 4, 5]
	sm.highest_unlocked_level = 6
	sm.unlocked_postcards = ["pc_01_sunset"]
	sm.sand_density_profile = GameFeelConfig.DENSITY_HIGH
	sm.save_data()

	# 1. Main Menu Living Diorama + Modal Pop-In/Out Transitions
	var menu_scene: PackedScene = load("res://scenes/main/main.tscn") as PackedScene
	var menu: MainMenu = menu_scene.instantiate() as MainMenu
	root.add_child(menu)
	await _wait_frames(15) # Warmup
	menu.save_manager = sm
	menu._refresh_progress_ui()

	var menu_idle_ms: Array[float] = await _measure_frames(90)
	_print_stats("Main Menu (Living Diorama Idle)", menu_idle_ms)

	# Transition stress: open/close Destinations -> Levels -> Diary -> Settings
	var trans_ms: Array[float] = []
	menu.open_destinations_modal()
	trans_ms.append_array(await _measure_frames(22))
	menu.open_levels_modal("dest_01_cherry_beach")
	trans_ms.append_array(await _measure_frames(22))
	menu.open_memories_modal()
	trans_ms.append_array(await _measure_frames(22))
	menu.open_settings_modal()
	trans_ms.append_array(await _measure_frames(22))
	menu.close_all_modals()
	trans_ms.append_array(await _measure_frames(16))
	_print_stats("UI Modal Transitions (4 Modals + Pop-In/Out)", trans_ms)

	menu.queue_free()
	await _wait_frames(4)

	# 2. Active Gameplay — Alta (2x2) & Ultra (3x3) on Level 11 (Hongo Mágico)
	var game_scene: PackedScene = load("res://scenes/gameplay/game_level.tscn") as PackedScene
	GameLevel.selected_level_number = 11
	var game: GameLevel = game_scene.instantiate() as GameLevel
	root.add_child(game)
	await _wait_frames(4)
	game.save_manager = sm

	for prof_id: String in [GameFeelConfig.DENSITY_HIGH, GameFeelConfig.DENSITY_ULTRA]:
		game.save_manager.sand_density_profile = prof_id
		game.load_level(11)
		await _wait_frames(12) # Warmup
		var sol: Array = game._current_level_data.get("solution_sequence", [])
		var frame_times: Array[float] = []
		var sim_times: Array[float] = []
		var grains_initial: int = game.session.initial_total_particles
		var grid_str: String = "%dx%d" % [game.session.sim.width, game.session.sim.height]

		for step: int in range(mini(5, sol.size())):
			game.session.tap_vehicle(str(sol[step]))
			for _f: int in range(24):
				var t0: int = Time.get_ticks_usec()
				await process_frame
				var dt_ms: float = float(Time.get_ticks_usec() - t0) / 1000.0
				frame_times.append(dt_ms)
				sim_times.append(game._sim_time_ms)

		_print_stats("Gameplay L11 [%s | %s | %d grains] Frame" % [prof_id, grid_str, grains_initial], frame_times)
		_print_stats("Gameplay L11 [%s | %s] Sim Tick" % [prof_id, grid_str], sim_times)

	# 3. Celebratory Victory Overlay (Rotating Sunbeams + 42 Confetti + 3 Stars)
	game._end_overlay_shown = true
	game._show_victory_overlay()
	var vic_ms: Array[float] = await _measure_frames(60)
	_print_stats("Victory Celebration Overlay (Sunbeams+Confetti)", vic_ms)

	game.queue_free()
	await _wait_frames(2)
	for p: String in [TMP_SAVE, TMP_SAVE + ".bak"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))

	CozyIcons.clear_cache()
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
	var fps_est: float = 1000.0 / maxf(0.1, avg)
	print("  %-52s | avg=%6.2f ms | p95=%6.2f ms | max=%6.2f ms | ~%5.1f FPS" % [label, avg, p95, mx, fps_est])
