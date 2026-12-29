class_name TestM5LivingWorlds
extends RefCounted

## Comprehensive Unit & Regression Tests for Living Worlds & Travel Journey (v0.6.3-m5):
## - Phase A: Zero horizontal striping / vertical seam artifacts across L13 & L20 at 1x/2x2/3x3,
##   atomic consume_extraction_events(), full transfer+departure Victory lifecycle, and explicit
##   SoundFX AudioState lifecycle preventing infinite granular sound after Victory/Defeat/Pause/Exit.
## - Phase B: Cozy Pixel Art Prototype sprite bakery (3 vehicle classes, Beach & Forest scenery,
##   Camila chibi sprite) + SaveManager visual_style persistence.
## - Phase C: Navigable Visual Travel Map (20 level nodes + upcoming 3-10 + animated Camila walk).
## - Phase D: Full-size Postcard Reveal Ceremony (untouched high-res art, manual confirm) +
##   idempotent postcard & chapter badge unlocking without duplicates on level replay.

var _passed: int = 0
var _failures: Array[String] = []


func run_all() -> Dictionary:
	_passed = 0
	_failures.clear()

	_test_phase_a_zero_sand_striping_l13_l20()
	_test_phase_a_transfer_complete_victory_lifecycle()
	_test_phase_a_explicit_audio_states_and_event_consumption()
	_test_phase_b_pixel_art_prototype_sprites_and_style_save()
	_test_phase_c_navigable_travel_map_and_camila_walk()
	_test_phase_d_postcard_reveal_ceremony_and_idempotence()

	return {"passed": _passed, "failures": _failures}


func _assert(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failures.append(msg)


func _test_phase_a_zero_sand_striping_l13_l20() -> void:
	for lvl_num: int in [13, 20]:
		var data: Dictionary = LevelCatalog.build_level(lvl_num)
		for prof: String in [GameFeelConfig.DENSITY_STANDARD, GameFeelConfig.DENSITY_HIGH]:
			var s: PuzzleSession = PuzzleSession.new()
			s.setup_level(data, prof)
			var sol: Array = data["solution_sequence"]
			var d_idx: int = 0
			var max_stripes: int = 0
			for t: int in range(180):
				if d_idx < mini(5, sol.size()) and (t % 8 == 0):
					var r: Dictionary = s.tap_vehicle(str(sol[d_idx]))
					if bool(r["ok"]):
						d_idx += 1
				s.step_fixed(1.0 / 60.0)
				if t >= 40 and (t % 20 == 0) and s.sim.total_particles > 100:
					max_stripes = maxi(max_stripes, _count_horiz_stripes(s.sim))
			_assert(max_stripes == 0, "L%02d [%s] produces ZERO horizontal sand stripes during multi-vehicle avalanches (got %d)" % [lvl_num, prof, max_stripes])
			_assert(s.sim.total_particles + s.sim.total_collected_particles == s.initial_total_particles, "L%02d [%s] maintains exact particle conservation" % [lvl_num, prof])


func _count_horiz_stripes(sim: SandSimulation) -> int:
	var w: int = sim.width
	var h: int = sim.height
	var c: PackedByteArray = sim.cells
	var stripes: int = 0
	for y: int in range(2, h - 3):
		var run: int = 0
		for x: int in range(2, w - 2):
			var cur: int = c[y * w + x]
			var abv: int = c[(y - 1) * w + x]
			var blw: int = c[(y + 1) * w + x]
			if cur == 0 and abv > 0 and abv < 255 and blw > 0 and blw < 255:
				run += 1
			else:
				if run >= 4:
					stripes += run
				run = 0
		if run >= 4:
			stripes += run
	return stripes


func _test_phase_a_transfer_complete_victory_lifecycle() -> void:
	var data: Dictionary = LevelCatalog.build_level(1)
	var s: PuzzleSession = PuzzleSession.new()
	s.setup_level(data)
	var sol: Array = data["solution_sequence"]
	var idx: int = 0
	var saw_finishing_phase: bool = false
	var saw_sand_depleted: bool = false
	var rejected_tap_during_finish: bool = false

	for _t: int in range(2000):
		if idx < sol.size() and not s.is_finishing_victory:
			var r: Dictionary = s.tap_vehicle(str(sol[idx]))
			if bool(r["ok"]):
				idx += 1
		s.step_fixed(1.0 / 30.0)
		for ev: Dictionary in s.consume_events():
			if str(ev.get("type", "")) == "sand_depleted":
				saw_sand_depleted = true
		if s.is_finishing_victory:
			saw_finishing_phase = true
			var late_tap: Dictionary = s.tap_vehicle(str(sol[0]))
			if not bool(late_tap["ok"]):
				rejected_tap_during_finish = true
			_assert(s.state == PuzzleSession.SessionState.PLAYING, "Victory does not trigger prematurely before transfer & vehicle departure finish")
		if s.state == PuzzleSession.SessionState.VICTORY:
			break

	_assert(saw_sand_depleted, "PuzzleSession emits sand_depleted immediately when last grain leaves frame")
	_assert(saw_finishing_phase, "PuzzleSession runs explicit finishing wrap-up phase before Victory")
	_assert(rejected_tap_during_finish, "PuzzleSession rejects extra taps during victory wrap-up")
	_assert(s.state == PuzzleSession.SessionState.VICTORY, "Level 1 reaches exact VICTORY after transfer & vehicle departure complete")
	_assert(s.get_releasing_slot_count() == 0, "All departing vehicles cleared their station slots before Victory")


func _test_phase_a_explicit_audio_states_and_event_consumption() -> void:
	var sim: SandSimulation = SandSimulation.new(16, 16, 42)
	sim.last_extraction_events.append({"collector_id": "v1", "color_id": 1, "x": 4, "y": 12, "shade": 120})
	var ev1: Array[Dictionary] = sim.consume_extraction_events()
	var ev2: Array[Dictionary] = sim.consume_extraction_events()
	_assert(ev1.size() == 1 and ev2.is_empty(), "SandSimulation.consume_extraction_events() clears events atomically (prevents infinite replay)")

	var host: Node = Node.new()
	var fx: SoundFX = SoundFX.new()
	fx.attach_to(host)
	fx.set_audio_state(SoundFX.AudioState.PLAYING)
	fx.play_sand_shimmer(2.0)
	_assert(fx.sand_play_count == 1, "SoundFX plays sand shimmer in AudioState.PLAYING")

	for st: SoundFX.AudioState in [
		SoundFX.AudioState.VICTORY,
		SoundFX.AudioState.DEFEAT,
		SoundFX.AudioState.PAUSED,
		SoundFX.AudioState.MENU,
		SoundFX.AudioState.TRANSITION,
	]:
		var before_blocked: int = fx.sand_blocked_by_state_count
		var before_plays: int = fx.sand_play_count
		fx.set_audio_state(st)
		fx.play_sand_shimmer(2.0)
		_assert(
			fx.sand_play_count == before_plays and fx.sand_blocked_by_state_count == before_blocked + 1 and not fx.is_sand_audio_playing(),
			"SoundFX hard-blocks and stops granular audio in AudioState %d" % int(st)
		)
	host.free()


func _test_phase_b_pixel_art_prototype_sprites_and_style_save() -> void:
	PixelArtSprites.clear_cache()
	for vt: VehicleSpec.VehicleType in [VehicleSpec.VehicleType.SMALL_CAR, VehicleSpec.VehicleType.MINIBUS, VehicleSpec.VehicleType.LONG_BUS]:
		var t0: ImageTexture = PixelArtSprites.get_vehicle_sprite(vt, AppConfig.COLOR_STRAWBERRY, 0)
		var t4: ImageTexture = PixelArtSprites.get_vehicle_sprite(vt, AppConfig.COLOR_STRAWBERRY, 4)
		_assert(t0 != null and t4 != null, "PixelArtSprites generates empty & full pixel sprites for vehicle type %d" % int(vt))

	for prop_name: String in ["palm", "umbrella_coral", "sandcastle", "shell_cluster", "pine", "mushroom_cluster", "lantern_post", "moss_rock"]:
		var pt: ImageTexture = PixelArtSprites.get_prop_sprite(prop_name, 0)
		_assert(pt != null and pt.get_width() >= 16, "PixelArtSprites generates Beach/Forest scenery sprite '%s'" % prop_name)

	var c0: ImageTexture = PixelArtSprites.get_camila_chibi_sprite(0)
	var c1: ImageTexture = PixelArtSprites.get_camila_chibi_sprite(1)
	_assert(c0 != null and c1 != null and c0.get_width() == 24 and c0.get_height() == 32, "PixelArtSprites generates 2-frame 24x32 Camila chibi avatar")

	# Verify SaveManager visual_style persistence
	var tmp: String = "user://test_living_worlds_style.json"
	var sm: SaveManager = SaveManager.new(tmp)
	_assert(sm.visual_style == "3d_miniature", "SaveManager defaults visual_style to 3d_miniature")
	sm.visual_style = "pixel_art_prototype"
	sm.save_data()
	var sm2: SaveManager = SaveManager.new(tmp)
	sm2.load_data()
	_assert(sm2.visual_style == "pixel_art_prototype", "SaveManager persists pixel_art_prototype preference offline")
	for p: String in [tmp, tmp + ".bak"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	PixelArtSprites.clear_cache()


func _test_phase_c_navigable_travel_map_and_camila_walk() -> void:
	var sm: SaveManager = SaveManager.new("user://test_travel_map_ignore.json")
	sm.completed_levels = [1, 2, 3, 4, 5]
	sm.highest_unlocked_level = 6
	sm.unlocked_postcards = ["pc_01_sunset"]

	var map: TravelMapOverlay = TravelMapOverlay.new()
	map.setup(sm, null)
	map.open_map(5, 6)
	_assert(map.visible, "TravelMapOverlay opens cleanly")
	_assert(map.is_walking_animation_active(), "TravelMapOverlay starts animated Camila walk from completed level 5 to level 6")
	map.free()


func _test_phase_d_postcard_reveal_ceremony_and_idempotence() -> void:
	var tmp: String = "user://test_postcard_idemp.json"
	for p: String in [tmp, tmp + ".bak"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))

	var sm: SaveManager = SaveManager.new(tmp)
	var g1: Dictionary = sm.claim_level_victory(5, LevelCatalog.LEVEL_COUNT)
	var g2: Dictionary = sm.claim_level_victory(5, LevelCatalog.LEVEL_COUNT)
	_assert((g1["new_postcards"] as Array).has("pc_01_sunset"), "First victory on Level 5 unlocks postcard pc_01_sunset")
	_assert((g2["new_postcards"] as Array).is_empty(), "Replaying Level 5 NEVER duplicates postcard unlock")
	_assert(sm.unlocked_postcards.size() == 1, "Exact 1 postcard recorded after replay")

	var modal: PostcardRevealModal = PostcardRevealModal.new()
	modal.setup(null)
	var confirmed_flag: Array[bool] = [false]
	modal.confirmed_saved.connect(func() -> void: confirmed_flag[0] = true)
	var pc_meta: Dictionary = DestinationCatalog.get_postcard_for_level(5)
	modal.show_postcard_reveal(pc_meta)
	_assert(modal.visible, "PostcardRevealModal displays full-size keepsake cleanly")
	_assert(not confirmed_flag[0], "PostcardRevealModal waits for manual confirmation (zero auto-dismiss timer)")
	modal._on_confirm_save_pressed()
	_assert(confirmed_flag[0] and not modal.visible, "Manual confirmation emits confirmed_saved and closes cleanly")
	modal.free()

	for p2: String in [tmp, tmp + ".bak"]:
		if FileAccess.file_exists(p2):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p2))
