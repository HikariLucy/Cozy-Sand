extends SceneTree

## Cozy Sand — M7 Complete Arcade Campaign Movie Maker Demo Video (~20s @ 24 FPS).
## Showcases Destinations 6–10 (Sunflower Valley, Golden Oasis, Lantern City, Cloud Islands, Home Sweet Home),
## Postcard #20 Reveal, Level 100 Grand Campaign Finale Ceremony, 20-Postcard Diary, and 100-Level Travel Map!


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

	gl.save_manager = SaveManager.new("user://m7_video_tmp_save.json")
	gl.save_manager.visual_style = "pixel_art_prototype"
	gl.save_manager.sand_density_profile = GameFeelConfig.DENSITY_HIGH
	for lv: int in range(1, 101):
		gl.save_manager.claim_level_victory(lv, 100)
	gl.set_visual_style("pixel_art_prototype")

	# 1. Dest 6: Valle de los Girasoles (L55) (~2.2s)
	gl.load_level(55)
	await _wait_frames(6)
	var sol55: Array = gl._current_level_data.get("solution_sequence", [])
	for k: int in range(mini(3, sol55.size())):
		gl.session.tap_vehicle(str(sol55[k]))
		await _wait_frames(12)
	await _wait_frames(12)

	# 2. Dest 7: Oasis Dorado (L65) (~2.2s)
	gl.load_level(65)
	await _wait_frames(6)
	var sol65: Array = gl._current_level_data.get("solution_sequence", [])
	for k2: int in range(mini(3, sol65.size())):
		gl.session.tap_vehicle(str(sol65[k2]))
		await _wait_frames(12)
	await _wait_frames(12)

	# 3. Dest 8: Ciudad de los Faroles (L75) (~2.2s)
	gl.load_level(75)
	await _wait_frames(6)
	var sol75: Array = gl._current_level_data.get("solution_sequence", [])
	for k3: int in range(mini(3, sol75.size())):
		gl.session.tap_vehicle(str(sol75[k3]))
		await _wait_frames(12)
	await _wait_frames(12)

	# 4. Dest 9: Islas de las Nubes (L85) (~2.2s)
	gl.load_level(85)
	await _wait_frames(6)
	var sol85: Array = gl._current_level_data.get("solution_sequence", [])
	for k4: int in range(mini(3, sol85.size())):
		gl.session.tap_vehicle(str(sol85[k4]))
		await _wait_frames(12)
	await _wait_frames(12)

	# 5. Dest 10: Hogar, dulce hogar — Nivel 100 (~2.2s)
	gl.load_level(100)
	await _wait_frames(6)
	var sol100: Array = gl._current_level_data.get("solution_sequence", [])
	for k5: int in range(mini(3, sol100.size())):
		gl.session.tap_vehicle(str(sol100[k5]))
		await _wait_frames(12)
	await _wait_frames(12)

	# 6. Postcard #20 Reveal Ceremony (~2.2s)
	var pc20: Dictionary = DestinationCatalog.get_postcard_for_level(100)
	gl.get_postcard_reveal_modal().show_postcard_reveal(pc20)
	await _wait_frames(52)
	gl.get_postcard_reveal_modal().visible = false

	# 7. Grand Campaign Finale Ceremony (~3.0s)
	gl.get_campaign_finale_modal().show_campaign_finale(gl.save_manager, gl._initial_souvenir_texture)
	await _wait_frames(72)
	gl.get_campaign_finale_modal().close_finale()

	# 8. 100-Level Travel Map smooth pan across Destinations 6–10 to Finale Monument (~3.5s)
	var tm: TravelMapOverlay = gl.get_travel_map_overlay()
	tm.save_manager = gl.save_manager
	gl.open_travel_map()
	await _wait_frames(8)
	var sc: CozyTouchScroll = tm.get_touch_scroll()
	var y_start: float = TravelMapOverlay.REGION_SPAN_Y * 5.0
	var y_end: float = TravelMapOverlay.REGION_SPAN_Y * 9.35
	for f: int in range(76):
		var u: float = float(f) / 75.0
		sc.scroll_to_y(lerpf(y_start, y_end, u), true)
		await _wait_frames(1)

	for p: String in ["user://m7_video_tmp_save.json", "user://m7_video_tmp_save.json.bak"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))

	gl.queue_free()
	quit(0)
