extends SceneTree

## Cozy Sand — M7.1 Campaign Polish & Android Excellence Visual Capture Script.
## Captures real GPU-rendered screenshots (720x1280 + 540x1200 20:9 Xiaomi aspect ratio):
## - All 10 elevated Pixel Art Premium destinations (Beach -> Home Sweet Home)
## - Side-by-side Before (M7) vs After (M7.1) pixel-art comparison collage for Destinations 6-10
## - Travel Map with sticky "Mi Nivel" jump button
## - MainMenu Settings with Adaptive Density Hint & Offline Local Backup Export/Import
## - Warm non-frustrating Defeat modal & Settings overlay (modal layer isolation check)
## - 20:9 Android tall aspect ratio validation

var _out_dir: String = "res://docs/evidence/m71/"


func _init() -> void:
	call_deferred("_run_captures")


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


func _build_before_after_collage(pairs: Array, out_filename: String) -> void:
	## Combines M7 BEFORE (left) and M7.1 AFTER (right) PNGs side-by-side for visual review!
	var cell_w: int = 360
	var cell_h: int = 640
	var pad: int = 16
	var cols: int = 2
	var rows: int = pairs.size()
	var total_w: int = pad + cols * (cell_w + pad)
	var total_h: int = pad + rows * (cell_h + pad)
	var canvas: Image = Image.create(total_w, total_h, false, Image.FORMAT_RGBA8)
	canvas.fill(Color("#1D1B22"))
	for r_i: int in range(rows):
		var before_p: String = ProjectSettings.globalize_path(str(pairs[r_i][0]))
		var after_p: String = ProjectSettings.globalize_path(str(pairs[r_i][1]))
		var y0: int = pad + r_i * (cell_h + pad)
		for c_i: int in range(2):
			var p: String = before_p if c_i == 0 else after_p
			var im: Image = Image.new()
			if im.load(p) == OK:
				im.resize(cell_w, cell_h, Image.INTERPOLATE_BILINEAR)
				if im.get_format() != Image.FORMAT_RGBA8:
					im.convert(Image.FORMAT_RGBA8)
				canvas.blit_rect(im, Rect2i(0, 0, cell_w, cell_h), Vector2i(pad + c_i * (cell_w + pad), y0))
	var out_p: String = ProjectSettings.globalize_path(_out_dir + out_filename)
	canvas.save_png(out_p)
	print("COLLAGE: %s (%dx%d)" % [out_filename, total_w, total_h])


func _run_captures() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out_dir))
	DisplayServer.window_set_size(Vector2i(720, 1280))
	await _wait_frames(5)

	# 1. MainMenu + Settings modal (Adaptive Density Hint + Offline Local Backup UI)
	var menu_scene: PackedScene = load("res://scenes/main/main.tscn") as PackedScene
	var mm: Control = menu_scene.instantiate() as Control
	root.add_child(mm)
	await _wait_frames(6)
	mm.save_manager = SaveManager.new("user://m71_cap_tmp_save.json")
	for lv: int in range(1, 51):
		mm.save_manager.claim_level_victory(lv, 100)
	mm.save_manager.visual_style = "pixel_art_prototype"
	mm.save_manager.sand_density_profile = GameFeelConfig.DENSITY_HIGH
	mm.call("_refresh_progress_ui")
	mm.call("open_settings_modal")
	await _wait_frames(12)
	await _snap("m71_settings_backup_and_hint.png")
	mm.queue_free()
	await _wait_frames(4)

	# 2. Gameplay — All 10 Elevated Pixel Art Premium Destinations
	var lvl_scene: PackedScene = load("res://scenes/gameplay/game_level.tscn") as PackedScene
	var gl: GameLevel = lvl_scene.instantiate() as GameLevel
	root.add_child(gl)
	await _wait_frames(4)

	gl.save_manager = SaveManager.new("user://m71_cap_tmp_save.json")
	gl.save_manager.visual_style = "pixel_art_prototype"
	gl.save_manager.sand_density_profile = GameFeelConfig.DENSITY_HIGH
	gl.set_visual_style("pixel_art_prototype")

	var dest_shots: Array[Array] = [
		[1,   "m71_dest01_beach.png",     2],
		[13,  "m71_dest02_forest.png",    2],
		[25,  "m71_dest03_sakura.png",    2],
		[35,  "m71_dest04_candy.png",     2],
		[45,  "m71_dest05_alps.png",      2],
		[55,  "m71_dest06_sunflower.png", 2],
		[65,  "m71_dest07_oasis.png",     2],
		[75,  "m71_dest08_lanterns.png",  2],
		[85,  "m71_dest09_clouds.png",    2],
		[100, "m71_dest10_home.png",      2],
	]
	for entry: Array in dest_shots:
		var lnum: int = int(entry[0])
		var fname: String = str(entry[1])
		var taps: int = int(entry[2])
		gl.load_level(lnum)
		await _wait_frames(4)
		var sol: Array = gl._current_level_data.get("solution_sequence", [])
		var tapped: int = 0
		for _step: int in range(44):
			if tapped < taps and tapped < sol.size():
				var r: Dictionary = gl.session.tap_vehicle(str(sol[tapped]))
				if bool(r["ok"]):
					tapped += 1
			await _wait_frames(1)
		await _snap(fname)

	# 3. Modal layer isolation check: Warm Defeat overlay over active vehicles
	gl.call("_show_defeat_overlay")
	await _wait_frames(12)
	await _snap("m71_defeat_modal_clean.png")

	# 4. Travel Map with sticky "Mi Nivel" jump button
	for lv2: int in range(1, 76):
		gl.save_manager.claim_level_victory(lv2, 100)
	var tm: TravelMapOverlay = gl.get_travel_map_overlay()
	tm.save_manager = gl.save_manager
	gl.open_travel_map()
	await _wait_frames(6)
	tm.jump_to_current_level()
	await _wait_frames(6)
	await _snap("m71_travel_map_jump_button.png")
	tm.close_map()

	# 5. Tall Android 20:9 aspect ratio check (Xiaomi 1220x2712 -> 540x1200 logical scale)
	DisplayServer.window_set_size(Vector2i(540, 1200))
	await _wait_frames(6)
	gl.load_level(100)
	await _wait_frames(8)
	await _snap("m71_android_20x9_dest10_home.png")

	# 6. Build Before (M7) vs After (M7.1) comparison collage for Destinations 6-10!
	_build_before_after_collage([
		["res://docs/evidence/m7/m7_dest06_sunflower.png", _out_dir + "m71_dest06_sunflower.png"],
		["res://docs/evidence/m7/m7_dest07_oasis.png",     _out_dir + "m71_dest07_oasis.png"],
		["res://docs/evidence/m7/m7_dest08_lanterns.png",  _out_dir + "m71_dest08_lanterns.png"],
		["res://docs/evidence/m7/m7_dest09_clouds.png",    _out_dir + "m71_dest09_clouds.png"],
		["res://docs/evidence/m7/m7_dest10_home.png",      _out_dir + "m71_dest10_home.png"],
	], "m71_before_after_dest06_10.png")

	for p: String in [
		"user://m71_cap_tmp_save.json", "user://m71_cap_tmp_save.json.bak",
		"user://m71_cap_tmp_save.json.tmp", "user://m71_cap_tmp_save.json.pre_import.bak",
	]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))

	gl.queue_free()
	quit(0)
