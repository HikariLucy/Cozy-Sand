extends SceneTree

## Cozy Sand v0.7.0-m5 Movie Maker Demo Video Recorder (~16s @ 24 FPS):
## Showcases unified Pixel Art Premium across Beach, Sakura, Candy Village & Snowy Alps,
## clean Settings modal (zero vehicle bleed-through!), and smooth 5-region Travel Map scrolling!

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

	gl.save_manager.visual_style = "pixel_art_prototype"
	gl.save_manager.sand_density_profile = GameFeelConfig.DENSITY_HIGH
	gl.save_manager.highest_unlocked_level = 50
	gl.save_manager.completed_levels.clear()
	for lv: int in range(1, 50):
		gl.save_manager.completed_levels.append(lv)
	gl.save_manager.unlocked_postcards = [
		"pc_01_sunset", "pc_02_farewell_beach", "pc_03_fireflies_trail", "pc_04_forest_moon",
		"pc_05_sakura_bridge", "pc_06_sakura_picnic", "pc_07_bakery", "pc_08_sweet_plaza",
		"pc_09_chalet", "pc_10_summit_view",
	]
	gl.set_visual_style("pixel_art_prototype")

	# 1. Sakura (L25) active pouring gameplay (~3.5s)
	gl.load_level(25)
	await _wait_frames(10)
	var sol25: Array = gl._current_level_data.get("solution_sequence", [])
	for k: int in range(mini(3, sol25.size())):
		gl.session.tap_vehicle(str(sol25[k]))
		await _wait_frames(16)
	await _wait_frames(24)

	# 2. Open Settings over active Pixel Art board (proving ZERO vehicle overlap! ~2s)
	gl.open_settings()
	await _wait_frames(40)
	gl.close_settings()
	await _wait_frames(8)

	# 3. Candy Village (L35) pouring (~2.5s)
	gl.load_level(35)
	await _wait_frames(10)
	var sol35: Array = gl._current_level_data.get("solution_sequence", [])
	for k2: int in range(mini(2, sol35.size())):
		gl.session.tap_vehicle(str(sol35[k2]))
		await _wait_frames(16)
	await _wait_frames(20)

	# 4. Snowy Alps (L50) pouring (~2.5s)
	gl.load_level(50)
	await _wait_frames(10)
	var sol50: Array = gl._current_level_data.get("solution_sequence", [])
	for k3: int in range(mini(2, sol50.size())):
		gl.session.tap_vehicle(str(sol50[k3]))
		await _wait_frames(16)
	await _wait_frames(20)

	# 5. Smooth Travel Map pan across Sakura -> Candy -> Alps (~4s)
	gl.open_travel_map()
	await _wait_frames(10)
	var tm: TravelMapOverlay = gl.get_travel_map_overlay()
	var sc: CozyTouchScroll = tm.get_touch_scroll()
	var y_start: float = TravelMapOverlay.REGION_SPAN_Y * 2.0
	var y_end: float = TravelMapOverlay.REGION_SPAN_Y * 4.25
	for f: int in range(84):
		var u: float = float(f) / 83.0
		sc.scroll_to_y(lerpf(y_start, y_end, u), true)
		await _wait_frames(1)

	gl.queue_free()
	quit(0)
