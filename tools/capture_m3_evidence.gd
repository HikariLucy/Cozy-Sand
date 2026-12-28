extends Control

## Automated M3 Real-Render Evidence Capture Tool (Section 18).
## Captures all required M3 screenshots into docs/reports/evidence/m3/.

const OUT_DIR: String = "res://docs/reports/evidence/m3"
const SCRATCH_SAVE: String = "user://cozy_sand_m3_capture_tmp.json"

var _stage: int = 0
var _wait: int = 0
var _menu: MainMenu = null
var _game: GameLevel = null


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	_advance(0, 6)


func _process(_delta: float) -> void:
	if _wait > 0:
		_wait -= 1
		return
	_run_stage()


func _advance(next_s: int, w: int = 6) -> void:
	_stage = next_s
	_wait = w


func _clear() -> void:
	if _menu != null:
		_menu.queue_free()
		_menu = null
	if _game != null:
		_game.queue_free()
		_game = null


func _save(fname: String) -> void:
	var img: Image = get_viewport().get_texture().get_image()
	var err: Error = img.save_png(ProjectSettings.globalize_path(OUT_DIR + "/" + fname))
	print("[M3 CAPTURE] %s (%dx%d, err=%d)" % [fname, img.get_width(), img.get_height(), int(err)])


func _run_stage() -> void:
	match _stage:
		0:
			_clear()
			var mp: PackedScene = load("res://scenes/main/main.tscn") as PackedScene
			_menu = mp.instantiate() as MainMenu
			add_child(_menu)
			# Use isolated scratch save path so real user save is never touched
			_menu.save_manager.save_path = SCRATCH_SAVE
			_menu.save_manager.reset_progress()
			for lv: int in range(1, 11):
				_menu.save_manager.claim_level_victory(lv, 10)
			_menu.save_manager.record_defeat()
			_menu._refresh_progress_ui()
			_advance(1, 8)
		1:
			_save("03_menu_updated_m3.png")
			_menu.open_destinations_modal()
			_advance(2, 6)
		2:
			_save("04_destinations_selector.png")
			_menu.open_levels_modal()
			_advance(3, 6)
		3:
			_save("05_levels_1_to_10.png")
			_menu.open_memories_modal()
			_advance(4, 6)
		4:
			_save("06_memories_gallery_unlocked.png")
			_menu.open_postcard_viewer("pc_01_sunset")
			_advance(5, 6)
		5:
			_save("07_postcard_01_sunset.png")
			_menu.open_postcard_viewer("pc_02_farewell_beach")
			_advance(6, 6)
		6:
			_save("08_postcard_02_farewell.png")
			_menu.save_manager.reset_progress()
			# Launch live GameLevel for Levels 6..10 + traffic demo + Level 5 postcard reward victory!
			_clear()
			var gp: PackedScene = load("res://scenes/gameplay/game_level.tscn") as PackedScene
			_game = gp.instantiate() as GameLevel
			add_child(_game)
			_game.save_manager.save_path = SCRATCH_SAVE
			_game.load_level(6)
			_advance(7, 8)
		7:
			_save("10_level_06_palmera.png")
			_game.load_level(7)
			_advance(8, 8)
		8:
			_save("11_level_07_estrella.png")
			_game.load_level(8)
			_advance(9, 8)
		9:
			_save("12_level_08_velero.png")
			_game.load_level(9)
			_advance(10, 8)
		10:
			_save("13_level_09_pina.png")
			_game.load_level(10)
			_advance(11, 8)
		11:
			_save("14_level_10_atardecer.png")
			# 15: Multi-vehicle traffic demonstration: LONG_BUS parked + LONG_BUS passing + departing bus!
			_game.load_level(6)
			var s: PuzzleSession = _game.get_session()
			var sol: Array = LevelCatalog.build_level(6)["solution_sequence"]
			var idx: int = 0
			for _t: int in range(155):
				if idx < 7 and s.get_reserved_slot_count() < 5:
					if bool(s.tap_vehicle(str(sol[idx]))["ok"]):
						idx += 1
				s.step_fixed(1.0 / 30.0)
				_game._spawn_sand_streams()
				_game._stream_overlay.step_particles(1.0 / 60.0)
			_game._sync_3d_vehicles(1.0 / 30.0)
			_game.renderer.apply_to_texture_rect(_game._sand_rect, s.sim, true)
			_game._update_hud_and_bays()
			_advance(12, 4)
		12:
			_save("15_traffic_long_bus_clear.png")
			# 09: Real Level 5 victory triggering Postcard #1 unlock banner!
			_game.save_manager.reset_progress()
			_game.load_level(5)
			var s5: PuzzleSession = _game.get_session()
			var sol5: Array = LevelCatalog.build_level(5)["solution_sequence"]
			var idx5: int = 0
			for _t: int in range(3000):
				if idx5 < sol5.size():
					if bool(s5.tap_vehicle(str(sol5[idx5]))["ok"]):
						idx5 += 1
				s5.step_fixed(1.0 / 30.0)
				if s5.state == PuzzleSession.SessionState.VICTORY:
					break
			_game._sync_3d_vehicles(1.0 / 30.0)
			_game.renderer.apply_to_texture_rect(_game._sand_rect, s5.sim, true)
			_game._process_session_events()
			_game.save_manager.reset_progress()
			_advance(13, 6)
		13:
			_save("09_victory_postcard_reward.png")
			DirAccess.remove_absolute(ProjectSettings.globalize_path(SCRATCH_SAVE))
			DirAccess.remove_absolute(ProjectSettings.globalize_path(SCRATCH_SAVE + ".bak"))
			print("=== M3 Visual Evidence Capture Complete ===")
			get_tree().quit(0)
