class_name TestM5PremiumPixelAndUX
extends RefCounted

## Automated Verification Suite for Premium Pixel Art (PixelLab PNGs + GPU Shader + Wang Autotiles)
## & Mobile UX (Android Touch-Drag + Inertia Scrolling, Full-Screen Map & Diary, 1220x2712 & 720x1280).

var passed: int = 0
var failures: Array[String] = []


func _assert(cond: bool, msg: String) -> void:
	if cond:
		passed += 1
	else:
		failures.append(msg)


func run_all() -> Dictionary:
	passed = 0
	failures.clear()
	_test_pixellab_vehicles_and_shader()
	_test_pixellab_camila_and_props()
	_test_pixellab_wang_tilesets()
	_test_optimized_sand_parity()
	_test_touch_drag_scroll_map_and_diary()
	_test_mobile_resolutions_and_reachability()
	return {"passed": passed, "failures": failures}


func _test_pixellab_vehicles_and_shader() -> void:
	var vtypes: Array[VehicleSpec.VehicleType] = [
		VehicleSpec.VehicleType.SMALL_CAR,
		VehicleSpec.VehicleType.MINIBUS,
		VehicleSpec.VehicleType.LONG_BUS,
	]
	for vt: VehicleSpec.VehicleType in vtypes:
		for dname: String in PixelArtSprites.DIR_NAMES:
			var tex: Texture2D = PixelArtSprites.get_vehicle_dir_texture(vt, dname)
			_assert(tex != null and tex.get_width() >= 48 and tex.get_height() >= 48,
				"PixelLab vehicle PNG loaded for type=%d dir=%s" % [int(vt), dname])

	_assert(PixelArtSprites.direction_vector_to_name(Vector2(0, 1)) == "south", "South heading maps to south")
	_assert(PixelArtSprites.direction_vector_to_name(Vector2(0, -1)) == "north", "North heading maps to north")
	_assert(PixelArtSprites.direction_vector_to_name(Vector2(1, 0)) == "east", "East heading maps to east")
	_assert(PixelArtSprites.direction_vector_to_name(Vector2(-1, 0)) == "west", "West heading maps to west")
	_assert(PixelArtSprites.direction_vector_to_name(Vector2(1, 1)) == "south-east", "SE heading maps to south-east")

	var colors: Array[int] = [
		AppConfig.COLOR_STRAWBERRY, AppConfig.COLOR_SKY, AppConfig.COLOR_LEMON,
		AppConfig.COLOR_MINT, AppConfig.COLOR_LAVENDER, AppConfig.COLOR_PEACH,
	]
	for cid: int in colors:
		var mat: ShaderMaterial = PixelArtSprites.get_vehicle_material(cid)
		_assert(mat != null and mat.shader != null, "Vehicle GPU color-swap shader created for color_id=%d" % cid)


func _test_pixellab_camila_and_props() -> void:
	for anim: String in ["idle", "walk", "celebrate"]:
		for fi: int in range(4):
			var tex: Texture2D = PixelArtSprites.get_camila_frame(anim, fi)
			_assert(tex != null and tex.get_width() >= 48, "Camila PixelLab %s frame %d loaded" % [anim, fi])
	for dname: String in PixelArtSprites.DIR_NAMES:
		var dtex: Texture2D = PixelArtSprites.get_camila_frame("dir_" + dname, 0)
		_assert(dtex != null and dtex.get_width() >= 48, "Camila PixelLab rotation %s loaded" % dname)

	var props: Array[String] = [
		"beach_palm", "beach_umbrella", "beach_sandcastle", "beach_crab",
		"forest_tree", "forest_lantern", "forest_mushroom", "forest_rock", "station_pier",
	]
	for pname: String in props:
		var ptex: Texture2D = PixelArtSprites.get_prop_texture(pname)
		_assert(ptex != null and ptex.get_width() >= 16 and ptex.get_height() >= 16,
			"PixelLab prop '%s' loaded with valid PNG dimensions" % pname)


func _test_pixellab_wang_tilesets() -> void:
	for ts_name: String in ["beach_ocean_sand", "beach_sand_road", "forest_moss_path"]:
		var ts: Dictionary = PixelArtSprites.get_wang_tileset(ts_name)
		var img: Image = ts.get("image", null)
		var rects: Dictionary = ts.get("rects", {})
		_assert(img != null and img.get_width() == 128 and img.get_height() == 128,
			"Wang tileset '%s' PNG is 128x128" % ts_name)
		_assert(rects.size() == 16, "Wang tileset '%s' parsed all 16 corner masks" % ts_name)
		for m: int in range(16):
			_assert(rects.has(m), "Wang tileset '%s' contains mask %d" % [ts_name, m])


func _test_optimized_sand_parity() -> void:
	# Verify our fast interior chunked loop produces 100% bit-for-bit identical output to full scan!
	var lvl: Dictionary = LevelCatalog.build_level(1)
	var s_chunk: PuzzleSession = PuzzleSession.new()
	var s_full: PuzzleSession = PuzzleSession.new()
	s_chunk.setup_level(lvl, "high")
	s_full.setup_level(lvl, "high")
	s_chunk.sim.use_dirty_chunks = true
	s_chunk.sim.wake_all_chunks()
	s_full.sim.use_dirty_chunks = false

	var v0: String = s_chunk.vehicles[0].id
	s_chunk.tap_vehicle(v0)
	s_full.tap_vehicle(v0)
	for _t: int in range(90):
		s_chunk.step_fixed(1.0 / 60.0)
		s_full.step_fixed(1.0 / 60.0)

	_assert(s_chunk.sim.total_particles == s_full.sim.total_particles,
		"Optimized chunked sim particle count matches full-scan (%d vs %d)" % [s_chunk.sim.total_particles, s_full.sim.total_particles])
	_assert(s_chunk.sim.get_state_hash() == s_full.sim.get_state_hash(),
		"Optimized chunked sim state hash matches full-scan bit-for-bit")


func _test_touch_drag_scroll_map_and_diary() -> void:
	var sm: SaveManager = SaveManager.new()
	sm.completed_levels = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15]
	sm.highest_unlocked_level = 16
	sm.unlocked_postcards = ["pc_01_sunset", "pc_02_farewell_beach", "pc_03_fireflies_trail"]

	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var map_v: TravelMapOverlay = TravelMapOverlay.new()
	map_v.setup(sm, null)
	if tree != null:
		tree.root.add_child(map_v)
	map_v.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	map_v.size = Vector2(720, 1280)
	map_v.open_map(-1, -1)

	var m_scroll: ScrollContainer = map_v.get_scroll_container()
	var m_ctrl: CozyTouchScroll = map_v.get_touch_scroll()
	_assert(m_scroll != null and m_ctrl != null, "TravelMapOverlay has CozyTouchScroll attached")
	m_scroll.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	m_scroll.size = Vector2(720, 1280)
	var max_map_y: int = m_ctrl.get_max_scroll_y()
	m_scroll.get_v_scroll_bar().max_value = float(max_map_y) + 1280.0
	m_scroll.get_v_scroll_bar().page = 1280.0
	_assert(max_map_y > 1200, "Full-screen TravelMap has deep vertical scroll range (%d px)" % max_map_y)

	# Simulate real Android touch drag upward (scrolling down!)
	m_ctrl.scroll_to_y(0.0, true)
	var after_drag_y: int = m_ctrl.simulate_touch_drag(Vector2(360, 900), Vector2(360, 320), 10)
	_assert(after_drag_y > 400, "Android touch-drag scrolls TravelMap downward cleanly (%d px)" % after_drag_y)
	_assert(m_ctrl.is_click_suppressed(), "TravelMap suppresses accidental button tap right after touch-drag")

	# Scroll all the way to bottom & back to top
	m_ctrl.scroll_to_y(float(max_map_y), true)
	_assert(m_scroll.scroll_vertical >= max_map_y - 2, "TravelMap reaches bottom upcoming destinations")
	m_ctrl.scroll_to_y(0.0, true)
	_assert(m_scroll.scroll_vertical == 0, "TravelMap returns cleanly to top (y=0)")

	# Full-screen TravelDiaryView touch-drag test
	var diary: TravelDiaryView = TravelDiaryView.new()
	diary.setup(sm, null)
	if tree != null:
		tree.root.add_child(diary)
	diary.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	diary.size = Vector2(720, 1280)
	diary.open_diary()
	var d_scroll: ScrollContainer = diary.get_scroll_container()
	var d_ctrl: CozyTouchScroll = diary.get_touch_scroll()
	_assert(d_scroll != null and d_ctrl != null, "TravelDiaryView has CozyTouchScroll attached")
	d_scroll.size = Vector2(692, 1140)
	var max_diary_y: int = d_ctrl.get_max_scroll_y()
	d_scroll.get_v_scroll_bar().max_value = float(max_diary_y) + 1140.0
	d_scroll.get_v_scroll_bar().page = 1140.0
	_assert(max_diary_y > 300, "Full-screen TravelDiary has vertical scroll range (%d px)" % max_diary_y)
	var d_after: int = d_ctrl.simulate_touch_drag(Vector2(360, 880), Vector2(360, 380), 8)
	_assert(d_after > 250, "Android touch-drag scrolls TravelDiary downward (%d px)" % d_after)

	map_v.free()
	diary.free()


func _test_mobile_resolutions_and_reachability() -> void:
	# Verify both 720x1280 (16:9) and Xiaomi 1220x2712 (20:9 high-DPI) layouts
	var sm: SaveManager = SaveManager.new()
	sm.highest_unlocked_level = 20
	for res: Vector2 in [Vector2(720, 1280), Vector2(1220, 2712)]:
		var map_v: TravelMapOverlay = TravelMapOverlay.new()
		map_v.setup(sm, null)
		map_v.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
		map_v.size = res
		map_v.rebuild_map()
		var sc: ScrollContainer = map_v.get_scroll_container()
		sc.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
		sc.size = res
		var ctrl: CozyTouchScroll = map_v.get_touch_scroll()
		_assert(ctrl.get_max_scroll_y() > 400, "TravelMap scrollable at %dx%d (max=%d)" % [int(res.x), int(res.y), ctrl.get_max_scroll_y()])
		map_v.free()
