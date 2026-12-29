extends SceneTree

## Real Visual Evidence Capturer for Living Worlds & Travel Journey (v0.6.3-m5):
## Captures side-by-side comparisons and every new Phase A–D experience at 450x800:
##  01_phase_b_beach_3d_current.png         (Current 3D Miniature — Playa L01)
##  02_phase_b_beach_pixel_prototype.png    (New Pixel Art Prototype — Playa L01, Alta 2x2 sand!)
##  03_phase_b_forest_3d_current.png        (Current 3D Miniature — Bosque L11 mid-action)
##  04_phase_b_forest_pixel_prototype.png   (New Pixel Art Prototype — Bosque L11 mid-action, Alta 2x2 sand!)
##  05_phase_a_l13_buho_smooth_sand.png     (Level 13 Búho mid-avalanche — ZERO horizontal stripes!)
##  06_phase_a_l20_luna_smooth_sand.png     (Level 20 Luna mid-avalanche — ZERO horizontal stripes!)
##  07_phase_c_travel_map_beach.png         (Navigable Visual Travel Map — Playa + Camila Avatar!)
##  08_phase_c_travel_map_forest.png        (Navigable Visual Travel Map — Bosque + Camila walking!)
##  09_phase_d_postcard_reveal_ceremony.png (Full-size Grand Postcard Reveal Ceremony — untouched art!)
##  10_phase_d_scrapbook_album_diary.png    (Redesigned Travel Scrapbook Album Diary!)
##  11_settings_visual_style_toggle.png     (Clean Settings with Densidad + Estilo Visual toggle!)

const OUT_DIR: String = "res://docs/reports/evidence/m5_living_worlds"
const TMP_SAVE: String = "user://tmp_m5_lw_capture.json"


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	_run()


func _run() -> void:
	var sm: SaveManager = SaveManager.new(TMP_SAVE)
	sm.completed_levels = [1, 2, 3, 4, 5]
	sm.highest_unlocked_level = 6
	sm.unlocked_postcards = ["pc_01_sunset"]
	sm.earned_badges = []
	sm.sand_density_profile = GameFeelConfig.DENSITY_HIGH
	sm.visual_style = "3d_miniature"
	sm.save_data()

	# --- GAMEPLAY COMPARISONS (Phase A & Phase B) ---
	var game_scene: PackedScene = load("res://scenes/gameplay/game_level.tscn") as PackedScene
	GameLevel.selected_level_number = 1
	var game: GameLevel = game_scene.instantiate() as GameLevel
	root.add_child(game)
	await _wait_frames(3)
	game.save_manager = sm

	# 01. Beach L01 — Current 3D Miniature
	game.set_visual_style("3d_miniature")
	game.load_level(1)
	await _wait_frames(8)
	await _save_shot("01_phase_b_beach_3d_current.png")

	# 02. Beach L01 — Cozy Pixel Art Prototype (with High 2x2 sand!)
	game.set_visual_style("pixel_art_prototype")
	await _wait_frames(10)
	await _save_shot("02_phase_b_beach_pixel_prototype.png")

	# 03. Forest L11 — Current 3D Miniature mid-action (pouring 2x2 sand, zero stripes!)
	game.set_visual_style("3d_miniature")
	game.load_level(11)
	await _wait_frames(6)
	var sol11: Array = game._current_level_data.get("solution_sequence", [])
	for k: int in range(mini(4, sol11.size())):
		game.session.tap_vehicle(str(sol11[k]))
		await _wait_frames(16)
	await _save_shot("03_phase_b_forest_3d_current.png")

	# 04. Forest L11 — Cozy Pixel Art Prototype (exact same mid-action state!)
	game.set_visual_style("pixel_art_prototype")
	await _wait_frames(8)
	await _save_shot("04_phase_b_forest_pixel_prototype.png")

	# 05. Phase A Verification: Level 13 (Búho) mid-avalanche at Alta 2x2 (ZERO stripes!)
	game.set_visual_style("pixel_art_prototype")
	game.load_level(13)
	await _wait_frames(5)
	var sol13: Array = game._current_level_data.get("solution_sequence", [])
	for k13: int in range(mini(5, sol13.size())):
		game.session.tap_vehicle(str(sol13[k13]))
		await _wait_frames(16)
	await _save_shot("05_phase_a_l13_buho_smooth_sand.png")

	# 06. Phase A Verification: Level 20 (Luna entre Árboles) mid-avalanche at Alta 2x2 (ZERO stripes!)
	game.load_level(20)
	await _wait_frames(5)
	var sol20: Array = game._current_level_data.get("solution_sequence", [])
	for k20: int in range(mini(5, sol20.size())):
		game.session.tap_vehicle(str(sol20[k20]))
		await _wait_frames(18)
	await _save_shot("06_phase_a_l20_luna_smooth_sand.png")

	# 09. Phase D: Grand Full-Size Postcard Reveal Ceremony (Level 5 — untouched Camila art!)
	var pc5: Dictionary = DestinationCatalog.get_postcard_for_level(5)
	game.get_postcard_reveal_modal().show_postcard_reveal(pc5)
	await _wait_frames(28)
	await _save_shot("09_phase_d_postcard_reveal_ceremony.png")

	game.queue_free()
	await _wait_frames(3)

	# --- TRAVEL MAP & SCRAPBOOK ALBUM DIARY (Phase C & Phase D) ---
	var menu_scene: PackedScene = load("res://scenes/main/main.tscn") as PackedScene
	var menu: MainMenu = menu_scene.instantiate() as MainMenu
	root.add_child(menu)
	await _wait_frames(3)
	menu.save_manager = sm
	menu._refresh_progress_ui()

	# 07. Phase C: Navigable Travel Map — Playa de las Cerezas (Camila at Level 6!)
	menu.open_travel_map(-1, -1)
	await _wait_frames(26)
	await _save_shot("07_phase_c_travel_map_beach.png")

	# 08. Phase C: Navigable Travel Map — Bosque de las Luciérnagas (Camila walking 11 -> 12!)
	sm.completed_levels = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11]
	sm.highest_unlocked_level = 12
	sm.unlocked_postcards = ["pc_01_sunset", "pc_02_farewell_beach"]
	sm.earned_badges = ["badge_dest_01"]
	sm.save_data()
	menu.open_travel_map(11, 12)
	await _wait_frames(26)
	await _save_shot("08_phase_c_travel_map_forest.png")
	menu.close_all_modals(true)

	# 10. Phase D: Redesigned Travel Scrapbook Album Diary
	menu.open_memories_modal()
	await _wait_frames(26)
	await _save_shot("10_phase_d_scrapbook_album_diary.png")

	# 11. Settings with Densidad + Estilo Visual toggle
	menu.open_settings_modal()
	await _wait_frames(26)
	await _save_shot("11_settings_visual_style_toggle.png")

	menu.queue_free()
	await _wait_frames(2)
	for p: String in [TMP_SAVE, TMP_SAVE + ".bak"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))

	CozyIcons.clear_cache()
	PixelArtSprites.clear_cache()
	print("M5 LIVING WORLDS VISUAL EVIDENCE COMPLETE: 11 real screenshots saved.")
	quit(0)


func _wait_frames(n: int) -> void:
	for _i: int in range(n):
		await process_frame


func _save_shot(filename: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_viewport().get_texture().get_image()
	var path: String = ProjectSettings.globalize_path("%s/%s" % [OUT_DIR, filename])
	var err: Error = img.save_png(path)
	print("Captured %s (%dx%d) -> err=%d" % [filename, img.get_width(), img.get_height(), int(err)])
