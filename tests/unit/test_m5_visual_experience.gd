class_name TestM5VisualExperience
extends RefCounted

## Unit & Regression Tests for M5 — Visual Travel Experience & Cozy Craftsmanship.
## Verifies:
## - 10-destination reusable DestinationTheme catalog alignment & Beach/Forest distinctness
## - SIL OFL 1.1 Fredoka typography availability & AppConfig cozy theme integration
## - Section 3 compliance: zero Dev/Editor/Playground controls in player-facing MainMenu
##   and internal tools excluded from Android distribution export_presets.cfg
## - Collectible miniature 3D vehicle models preserve exact VehicleSpec logical footprints
## - Granular sand shader resource compiles/loads cleanly
## - SaveManager compatibility preserves M4 player progress & postcards across update

var _passed: int = 0
var _failures: Array[String] = []


func run_all() -> Dictionary:
	_passed = 0
	_failures.clear()

	_test_destination_themes_all_ten()
	_test_destination_theme_for_level_mapping()
	_test_typography_and_theme()
	_test_player_ui_has_no_dev_controls()
	_test_export_preset_m5_and_tool_exclusions()
	_test_vehicle_models_preserve_logical_footprints()
	_test_sand_shader_loads()
	_test_save_compatibility_across_m4_to_m5()

	return {"passed": _passed, "failures": _failures}


func _assert(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failures.append(msg)


func _test_destination_themes_all_ten() -> void:
	var dests: Array[Dictionary] = DestinationCatalog.get_destinations()
	_assert(dests.size() == 10, "DestinationCatalog must define exactly 10 destinations")

	var required_keys: Array[String] = [
		"id", "name", "prop_style", "stamp_label", "badge_color",
		"backdrop_sky_top", "backdrop_ground", "ambient_particle_kind",
		"world_bg_color", "ambient_light_color", "sun_color",
		"outer_ground", "island_ground", "road_surface", "lot_surface",
		"station_deck", "station_bay", "frame_outer", "hud_accent",
	]

	var seen_styles: Dictionary = {}
	var live_count: int = 0
	for d: Dictionary in dests:
		var did: String = str(d["id"])
		var th: Dictionary = DestinationTheme.get_theme(did)
		_assert(str(th.get("id", "")) == did, "DestinationTheme id matches catalog for %s" % did)
		_assert(str(th.get("name", "")) == str(d["name"]), "DestinationTheme name matches catalog for %s" % did)
		var all_keys_ok: bool = true
		for k: String in required_keys:
			if not th.has(k):
				all_keys_ok = false
		_assert(all_keys_ok, "DestinationTheme %s contains all required palette keys" % did)
		seen_styles[str(th.get("prop_style", ""))] = true
		if bool(d.get("available", false)):
			live_count += 1

	_assert(seen_styles.size() == 10, "All 10 destinations have distinct prop_style identifiers")
	_assert(live_count == 2, "Exactly 2 destinations (levels 1-20) are live in M5; 3-10 remain upcoming")

	var beach: Dictionary = DestinationTheme.get_theme("dest_01_cherry_beach")
	var forest: Dictionary = DestinationTheme.get_theme("dest_02_firefly_forest")
	_assert(str(beach["prop_style"]) == "beach", "Dest 1 uses beach prop_style")
	_assert(str(forest["prop_style"]) == "forest", "Dest 2 uses forest prop_style")
	_assert(beach["outer_ground"] != forest["outer_ground"], "Beach and Forest outer ground palettes differ")
	_assert(beach["island_ground"] != forest["island_ground"], "Beach and Forest island palettes differ")
	_assert(str(beach["ambient_particle_kind"]) != str(forest["ambient_particle_kind"]), "Beach and Forest ambient particle motifs differ")


func _test_destination_theme_for_level_mapping() -> void:
	_assert(str(DestinationTheme.get_theme_for_level(1)["id"]) == "dest_01_cherry_beach", "Level 1 maps to Playa de las Cerezas")
	_assert(str(DestinationTheme.get_theme_for_level(10)["id"]) == "dest_01_cherry_beach", "Level 10 maps to Playa de las Cerezas")
	_assert(str(DestinationTheme.get_theme_for_level(11)["id"]) == "dest_02_firefly_forest", "Level 11 maps to Bosque de las Luciérnagas")
	_assert(str(DestinationTheme.get_theme_for_level(20)["id"]) == "dest_02_firefly_forest", "Level 20 maps to Bosque de las Luciérnagas")
	_assert(str(DestinationTheme.get_theme_for_level(21)["id"]) == "dest_03_sakura_garden", "Level 21 maps to Jardín de Sakura")
	_assert(str(DestinationTheme.get_theme_for_level(95)["id"]) == "dest_10_home_sweet_home", "Level 95 maps to Hogar, dulce hogar")


func _test_typography_and_theme() -> void:
	_assert(FileAccess.file_exists("res://assets/fonts/Fredoka-Variable.ttf"), "Fredoka-Variable.ttf exists in assets/fonts")
	_assert(FileAccess.file_exists("res://assets/fonts/OFL-Fredoka.txt"), "SIL OFL 1.1 license file exists alongside Fredoka")
	var ui_font: Font = AppConfig.get_ui_font()
	var disp_font: Font = AppConfig.get_display_font()
	_assert(ui_font != null, "AppConfig.get_ui_font() loads valid Font")
	_assert(disp_font != null, "AppConfig.get_display_font() loads valid Font")
	var th: Theme = AppConfig.build_cozy_theme()
	_assert(th != null and th.default_font != null, "AppConfig.build_cozy_theme() binds rounded default_font")


func _test_player_ui_has_no_dev_controls() -> void:
	var packed: PackedScene = load("res://scenes/main/main.tscn") as PackedScene
	_assert(packed != null, "main.tscn loads cleanly")
	if packed == null:
		return
	var menu: MainMenu = packed.instantiate() as MainMenu
	_assert(menu != null, "MainMenu instantiates cleanly")
	_assert(not menu.has_method("open_dev_modal"), "MainMenu exposes NO open_dev_modal() method (Section 3)")

	# Inspect script source to ensure zero references to dev playgrounds or internal editor
	var src: String = FileAccess.get_file_as_string("res://scripts/core/main_menu.gd")
	_assert(src.find("level_editor.tscn") == -1, "main_menu.gd has zero links to internal level_editor.tscn")
	_assert(src.find("playground.tscn") == -1, "main_menu.gd has zero links to internal M0/M1 playground scenes")
	_assert(src.find("_dev_modal") == -1, "main_menu.gd contains no _dev_modal")

	menu.free()


func _test_export_preset_m5_and_tool_exclusions() -> void:
	var cfg_text: String = FileAccess.get_file_as_string("res://export_presets.cfg")
	var vc_rx: RegEx = RegEx.new()
	vc_rx.compile("version/code=(\\d+)")
	var vc_m: RegExMatch = vc_rx.search(cfg_text)
	var vc_val: int = int(vc_m.get_string(1)) if vc_m != null else 0
	_assert(
		vc_val >= 7,
		"export_presets.cfg maintains strictly increasing Android versionCode (>=7)"
	)
	_assert(
		cfg_text.find("version/name=\"0.6.5-m5\"") != -1 or cfg_text.find("version/name=\"0.6.4-m5\"") != -1 or cfg_text.find("version/name=\"0.6.3-m5\"") != -1 or cfg_text.find("version/name=\"0.6.2-m5\"") != -1 or cfg_text.find("version/name=\"0.6.1-m5\"") != -1 or cfg_text.find("version/name=\"0.6.0-m5\"") != -1,
		"export_presets.cfg sets M5 versionName (0.6.5-m5)"
	)
	_assert(cfg_text.find("com.hikarilucy.cozysand") != -1, "export_presets.cfg preserves package ID com.hikarilucy.cozysand")
	_assert(cfg_text.find("scenes/tools/*") != -1 and cfg_text.find("scripts/tools/*") != -1, "export_presets.cfg excludes internal editor & tool scenes/scripts")
	_assert(cfg_text.find("scenes/playground/*") != -1 and cfg_text.find("scripts/solver/*") != -1, "export_presets.cfg excludes playgrounds and internal solver from distribution APK")


func _test_vehicle_models_preserve_logical_footprints() -> void:
	# Exact calibrated M3/M4 collision dimensions must NEVER drift during M5 visual upgrade!
	var s_car: VehicleSpec = VehicleSpec.new("m5_s", VehicleSpec.VehicleType.SMALL_CAR, 1, Vector2.ZERO, VehicleSpec.DIR_N)
	var s_mini: VehicleSpec = VehicleSpec.new("m5_m", VehicleSpec.VehicleType.MINIBUS, 3, Vector2.ZERO, VehicleSpec.DIR_N)
	var s_bus: VehicleSpec = VehicleSpec.new("m5_b", VehicleSpec.VehicleType.LONG_BUS, 5, Vector2.ZERO, VehicleSpec.DIR_N)
	_assert(s_car.get_dimensions().is_equal_approx(Vector3(1.06, 0.80, 1.82)), "SMALL_CAR logical dimensions unchanged (1.06 x 0.80 x 1.82)")
	_assert(s_mini.get_dimensions().is_equal_approx(Vector3(1.14, 0.96, 2.72)), "MINIBUS logical dimensions unchanged (1.14 x 0.96 x 2.72)")
	_assert(s_bus.get_dimensions().is_equal_approx(Vector3(1.20, 1.10, 3.72)), "LONG_BUS logical dimensions unchanged (1.20 x 1.10 x 3.72)")

	var specs: Array[VehicleSpec] = [s_car, s_mini, s_bus]
	var built_ok: bool = true
	for spec: VehicleSpec in specs:
		var visual: StylizedVehicle3D = StylizedVehicle3D.new()
		visual.setup(spec)
		if visual.get_child_count() == 0:
			built_ok = false
		visual.sync_transform(0.016)
		visual.update_fill_visual(0.5)
		visual.free()
	_assert(built_ok, "StylizedVehicle3D builds cached miniature 3D meshes for all 3 classes cleanly")


func _test_sand_shader_loads() -> void:
	var sh: Shader = load("res://scripts/sand/sand_render.gdshader") as Shader
	_assert(sh != null, "Enhanced M5 sand_render.gdshader loads as valid Shader resource")
	if sh != null:
		_assert(sh.code.find("sub_uv") != -1 and sh.code.find("bevel") != -1 and sh.code.find("glint") != -1, "M5 sand_render.gdshader includes individual-grain micro-relief and quartz glints")


func _test_save_compatibility_across_m4_to_m5() -> void:
	var tmp_path: String = "user://test_m5_compat_save.json"
	var tmp_bak: String = "user://test_m5_compat_save.json.bak"
	if FileAccess.file_exists(tmp_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_path))
	if FileAccess.file_exists(tmp_bak):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_bak))

	# Simulate an existing M4 player's saved file on device
	var m4_payload: Dictionary = {
		"version": 2,
		"arcade": {
			"highest_unlocked_level": 16,
			"completed_levels": [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15],
			"unlocked_destinations": ["dest_01_cherry_beach", "dest_02_firefly_forest"],
			"completed_destinations": ["dest_01_cherry_beach"],
			"unlocked_postcards": [
				"pc_01_sunset",
				"pc_02_farewell_beach",
				"pc_03_fireflies_trail",
			],
			"earned_badges": ["badge_dest_01"],
			"claimed_rewards": ["reward_first_clear_lvl_10", "reward_postcard_pc_02_farewell_beach"],
		},
		"stats": {"total_victories": 15, "total_defeats": 4},
		"settings": {
			"music_volume": 0.65,
			"sfx_volume": 0.9,
			"vibration_enabled": true,
		},
	}
	var f: FileAccess = FileAccess.open(tmp_path, FileAccess.WRITE)
	_assert(f != null, "Temp M4 save file created for compatibility test")
	if f != null:
		f.store_string(JSON.stringify(m4_payload, "\t"))
		f.close()

	var sm: SaveManager = SaveManager.new(tmp_path)
	sm.load_data()
	_assert(sm.highest_unlocked_level == 16, "M4->M5 update preserves highest_unlocked_level=16")
	_assert(sm.completed_levels.size() == 15, "M4->M5 update preserves all 15 completed levels")
	_assert(sm.unlocked_postcards.size() == 3, "M4->M5 update preserves all 3 unlocked Camila postcards")
	_assert(sm.completed_destinations.has("dest_01_cherry_beach"), "M4->M5 update preserves Dest 1 completion")
	_assert(is_equal_approx(sm.music_volume, 0.65), "M4->M5 update preserves player audio settings")

	# Re-completing level 10 must be idempotent (no duplicate postcard/reward)
	var reward_repeat: Dictionary = sm.claim_level_victory(10)
	_assert((reward_repeat.get("new_postcards", []) as Array).is_empty(), "Repeating level 10 does not duplicate postcard rewards")
	_assert(sm.unlocked_postcards.size() == 3, "Postcard count stays exact after repeat")

	if FileAccess.file_exists(tmp_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_path))
	if FileAccess.file_exists(tmp_bak):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_bak))
