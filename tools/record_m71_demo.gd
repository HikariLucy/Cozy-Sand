extends SceneTree

## Cozy Sand — M7.1 Campaign Polish & Android Excellence Demo Video (~18s @ 24 FPS).
## Showcases:
## - Elevated Pixel Art Premium destinations with Game Feel 2.0 sand bounce, full glint & zero-alloc streams
## - Clean modal layer isolation & Travel Map 10-region viewport-culled scroll + Jump-to-Current button
## - Warm, responsive 60 FPS target gameplay experience

func _init() -> void:
	call_deferred("_record")


func _wait_frames(n: int) -> void:
	for _i: int in range(n):
		await process_frame


func _record() -> void:
	var lvl_scene: PackedScene = load("res://scenes/gameplay/game_level.tscn") as PackedScene
	var gl: GameLevel = lvl_scene.instantiate() as GameLevel
	root.add_child(gl)
	await _wait_frames(3)

	gl.save_manager = SaveManager.new("user://m71_vid_tmp_save.json")
	gl.save_manager.visual_style = "pixel_art_prototype"
	gl.save_manager.sand_density_profile = GameFeelConfig.DENSITY_HIGH
	for lv: int in range(1, 101):
		gl.save_manager.claim_level_victory(lv, 100)
	gl.set_visual_style("pixel_art_prototype")

	# Showcase 5 elevated destinations with live vehicle dash + Game Feel 2.0 pouring & cargo bounce
	for lvl_num: int in [1, 25, 55, 75, 100]:
		gl.load_level(lvl_num)
		await _wait_frames(6)
		var sol: Array = gl._current_level_data.get("solution_sequence", [])
		for k: int in range(mini(4, sol.size())):
			gl.session.tap_vehicle(str(sol[k]))
			await _wait_frames(11)
		await _wait_frames(18)

	# Smooth Travel Map scroll across destinations + Jump-to-Current-Level UX
	var tm: TravelMapOverlay = gl.get_travel_map_overlay()
	tm.save_manager = gl.save_manager
	gl.open_travel_map()
	await _wait_frames(10)
	var sc: CozyTouchScroll = tm.get_touch_scroll()
	for f: int in range(60):
		var u: float = float(f) / 59.0
		sc.scroll_to_y(lerpf(0.0, TravelMapOverlay.REGION_SPAN_Y * 9.2, u), true)
		await _wait_frames(1)
	await _wait_frames(14)

	for p: String in ["user://m71_vid_tmp_save.json", "user://m71_vid_tmp_save.json.bak", "user://m71_vid_tmp_save.json.tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))

	gl.queue_free()
	quit(0)
