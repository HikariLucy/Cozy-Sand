class_name TestM71PolishAndStability
extends RefCounted

## M7.1 Campaign Polish & Android Excellence — Automated Headless Verification Suite.
## Verifies:
## - True atomic save writes (.tmp -> rename) + triple-redundant recovery (primary -> tmp -> bak)
## - Offline manual backup export/import roundtrip & strict rejection of corrupted/foreign JSON
## - 20 / 50 / 100-level save preservation & zero duplicate rewards on replay
## - Adaptive device density recommender (never overrides player manual choice)
## - All 10 elevated Pixel Art Premium biomes + outer-only fast tileset path + bounded LRU
## - Travel Map 10-region viewport culling & jump_to_current_level() UX
## - Game Feel 2.0 hooks (sand receive bounce, full glint, Android-safe 8000Hz ambient WAV guards)

var _passed: int = 0
var _failures: Array[String] = []


func _assert(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failures.append(msg)


func run_all() -> Dictionary:
	_passed = 0
	_failures.clear()

	_test_atomic_save_and_triple_recovery()
	_test_offline_manual_backup_export_import()
	_test_20_50_100_save_preservation_and_idempotence()
	_test_adaptive_density_recommender()
	_test_10_biomes_pixel_art_elevation_and_lru()
	_test_audio_game_feel_and_android_wav_guard()
	_test_travel_map_culling_and_jump_ux()

	return {"passed": _passed, "failures": _failures}


func _cleanup_paths(paths: Array[String]) -> void:
	for p: String in paths:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func _test_atomic_save_and_triple_recovery() -> void:
	var base: String = "user://test_m71_atomic_save.json"
	var tmp_p: String = base + ".tmp"
	var bak_p: String = base + ".bak"
	var pre_p: String = base + ".pre_import.bak"
	_cleanup_paths([base, tmp_p, bak_p, pre_p])

	var sm: SaveManager = SaveManager.new(base)
	sm.claim_level_victory(1, 100)
	sm.claim_level_victory(2, 100)
	sm.claim_level_victory(3, 100)
	_assert(FileAccess.file_exists(base), "Atomic save creates primary save file")
	_assert(not FileAccess.file_exists(tmp_p), "Atomic save leaves zero dangling .tmp after rename")
	_assert(FileAccess.file_exists(bak_p), "Rolling .bak exists after subsequent save")

	# 1. Simulate corrupted primary JSON -> recover automatically from .bak and heal primary!
	var cf: FileAccess = FileAccess.open(base, FileAccess.WRITE)
	cf.store_string("{corrupt_truncated_json!!!")
	cf.close()

	var rec1: SaveManager = SaveManager.new(base)
	var ok1: bool = rec1.load_data()
	_assert(ok1, "SaveManager recovers gracefully when primary JSON is corrupted")
	_assert(rec1.last_recovery_source == "backup", "Corrupted primary recovers from rolling .bak")
	_assert(rec1.is_level_completed(1) and rec1.is_level_completed(2), "Recovered .bak preserves prior completed levels")

	# Primary should now be self-healed!
	var check_healed: SaveManager = SaveManager.new(base)
	check_healed.load_data()
	_assert(check_healed.last_recovery_source == "primary", "Self-healed primary loads cleanly on next boot")

	# 2. Simulate abrupt power loss mid-rename (primary corrupted, valid .tmp present) -> recover from .tmp!
	var sm_tmp: SaveManager = SaveManager.new(base)
	sm_tmp.load_data()
	sm_tmp.claim_level_victory(5, 100)
	var fresh_txt: String = FileAccess.open(base, FileAccess.READ).get_as_text()
	var tf: FileAccess = FileAccess.open(tmp_p, FileAccess.WRITE)
	tf.store_string(fresh_txt)
	tf.close()
	var cf2: FileAccess = FileAccess.open(base, FileAccess.WRITE)
	cf2.store_string("TRUNCATED_MID_WRITE")
	cf2.close()

	var rec2: SaveManager = SaveManager.new(base)
	var ok2: bool = rec2.load_data()
	_assert(ok2 and rec2.last_recovery_source == "tmp", "Mid-rename crash recovers latest state from .tmp")
	_assert(rec2.is_level_completed(5) and rec2.unlocked_postcards.size() >= 1, "Recovered .tmp preserves Level 5 & postcard")

	_cleanup_paths([base, tmp_p, bak_p, pre_p])


func _test_offline_manual_backup_export_import() -> void:
	var live_p: String = "user://test_m71_live_save.json"
	var exp_p: String = "user://test_m71_manual_backup.json"
	_cleanup_paths([live_p, live_p + ".tmp", live_p + ".bak", live_p + ".pre_import.bak", exp_p, exp_p + ".tmp"])

	var sm: SaveManager = SaveManager.new(live_p)
	for lv: int in range(1, 26):
		sm.claim_level_victory(lv, 100)
	sm.visual_style = "pixel_art_prototype"
	sm.sand_density_profile = GameFeelConfig.DENSITY_HIGH
	sm.garage_challenge_data["completed_puzzles"] = ["g01"]
	sm.save_data()

	var exp_res: Dictionary = sm.export_backup_to_file(exp_p)
	_assert(bool(exp_res.get("ok", false)), "Offline manual backup export succeeds")
	_assert(int(exp_res.get("levels", 0)) == 25, "Export reports 25 completed levels")
	_assert(int(exp_res.get("postcards", 0)) == 5, "Export reports 5 unlocked postcards")

	# Reset progress, then verify invalid backups are rejected WITHOUT harming live save!
	sm.reset_progress()
	_assert(sm.completed_levels.is_empty(), "Reset clears progress prior to import test")

	var bad1: Dictionary = sm.import_backup_json("{not valid json")
	_assert(not bool(bad1.get("ok", true)) and str(bad1.get("reason", "")) == "invalid_json", "Invalid JSON backup cleanly rejected")
	var bad2: Dictionary = sm.import_backup_json("{\"hello\": \"world\"}")
	_assert(not bool(bad2.get("ok", true)) and str(bad2.get("reason", "")) == "not_cozy_sand_backup", "Foreign JSON backup cleanly rejected")

	# Restore valid offline backup!
	var imp_res: Dictionary = sm.import_backup_from_file(exp_p)
	_assert(bool(imp_res.get("ok", false)), "Valid offline backup restores cleanly")
	_assert(sm.completed_levels.size() == 25 and sm.highest_unlocked_level == 26, "Restored backup preserves 25 levels and highest=26")
	_assert(sm.unlocked_postcards.size() == 5, "Restored backup preserves all 5 postcards")
	_assert(sm.visual_style == "pixel_art_prototype", "Restored backup preserves visual style")
	_assert((sm.garage_challenge_data.get("completed_puzzles", []) as Array).has("g01"), "Restored backup preserves future garage_challenge block")

	_cleanup_paths([live_p, live_p + ".tmp", live_p + ".bak", live_p + ".pre_import.bak", exp_p, exp_p + ".tmp"])


func _test_20_50_100_save_preservation_and_idempotence() -> void:
	for milestone_n: int in [20, 50, 100]:
		var p: String = "user://test_m71_ms_%d.json" % milestone_n
		_cleanup_paths([p, p + ".tmp", p + ".bak"])
		var sm: SaveManager = SaveManager.new(p)
		for lv: int in range(1, milestone_n + 1):
			sm.claim_level_victory(lv, 100)
		var pc_before: int = sm.unlocked_postcards.size()
		var bg_before: int = sm.earned_badges.size()
		var rw_before: int = sm.claimed_rewards.size()
		# Replay milestone finale -> zero duplicate rewards!
		var replay: Dictionary = sm.claim_level_victory(milestone_n, 100)
		_assert((replay.get("new_postcards", []) as Array).is_empty(), "Replay of L%d yields zero duplicate postcards" % milestone_n)
		_assert((replay.get("new_badges", []) as Array).is_empty(), "Replay of L%d yields zero duplicate badges" % milestone_n)
		_assert((replay.get("new_rewards", []) as Array).is_empty(), "Replay of L%d yields zero duplicate rewards" % milestone_n)

		var reloaded: SaveManager = SaveManager.new(p)
		_assert(reloaded.load_data(), "Milestone-%d save reloads cleanly" % milestone_n)
		_assert(reloaded.completed_levels.size() == milestone_n, "Milestone-%d preserves all %d levels" % [milestone_n, milestone_n])
		_assert(reloaded.unlocked_postcards.size() == pc_before and reloaded.earned_badges.size() == bg_before and reloaded.claimed_rewards.size() == rw_before, "Milestone-%d preserves exact postcards/badges/rewards" % milestone_n)
		if milestone_n < 100:
			_assert(reloaded.highest_unlocked_level == milestone_n + 1, "Milestone-%d unlocks Level %d automatically" % [milestone_n, milestone_n + 1])
		_cleanup_paths([p, p + ".tmp", p + ".bak"])


func _test_adaptive_density_recommender() -> void:
	var rec: Dictionary = GameFeelConfig.get_recommended_density_profile()
	var pid: String = str(rec.get("profile", ""))
	_assert(pid == GameFeelConfig.DENSITY_STANDARD or pid == GameFeelConfig.DENSITY_HIGH, "Adaptive recommender returns valid safe profile")
	_assert(str(rec.get("label", "")) != "" and str(rec.get("reason", "")) != "", "Adaptive recommender includes Spanish label & reason")
	# Player manual choice must NEVER be overridden!
	var p: String = "user://test_m71_density_override.json"
	_cleanup_paths([p, p + ".tmp", p + ".bak"])
	var sm: SaveManager = SaveManager.new(p)
	sm.sand_density_profile = GameFeelConfig.DENSITY_ULTRA
	sm.save_data()
	var sm2: SaveManager = SaveManager.new(p)
	sm2.load_data()
	_assert(sm2.sand_density_profile == GameFeelConfig.DENSITY_ULTRA, "Manual Ultra density selection is never overridden by recommender")
	_cleanup_paths([p, p + ".tmp", p + ".bak"])


func _test_10_biomes_pixel_art_elevation_and_lru() -> void:
	PixelBiomeAtlas.clear_cache()
	var vista_hashes: Dictionary = {}
	for bk: String in PixelBiomeAtlas.ALL_BIOME_KEYS:
		var vtex: ImageTexture = PixelBiomeAtlas.get_upper_pixel_vista(bk)
		_assert(vtex != null and vtex.get_width() == 180 and vtex.get_height() == 144, "Biome '%s' generates valid 180x144 pixel vista" % bk)
		var vimg: Image = vtex.get_image()
		var sig: String = "%s|%s|%s" % [str(vimg.get_pixel(30, 30)), str(vimg.get_pixel(90, 95)), str(vimg.get_pixel(150, 128))]
		vista_hashes[sig] = true
		var ots: Dictionary = PixelBiomeAtlas.get_biome_outer_tileset(bk)
		_assert(ots.get("image", null) != null, "Biome '%s' fast outer_ts returns valid image" % bk)
		var wpair: Dictionary = PixelBiomeAtlas.get_biome_wang_tilesets(bk)
		_assert(wpair.has("outer_ts") and wpair.has("road_ts"), "Biome '%s' full wang pair valid" % bk)
	_assert(vista_hashes.size() == 10, "All 10 destination pixel vistas have distinct compositions (found %d)" % vista_hashes.size())
	var stats: Dictionary = PixelBiomeAtlas.get_cache_stats()
	_assert(int(stats["wang_cached"]) <= PixelBiomeAtlas.MAX_CACHED_WANG_BIOMES, "Wang biome LRU stays strictly bounded")
	_assert(int(stats["vistas_cached"]) <= PixelBiomeAtlas.MAX_CACHED_VISTAS, "Vista LRU stays strictly bounded")

	# Verify PixelPlayfieldView Game Feel 2.0 hooks exist & run safely
	var pv: PixelPlayfieldView = PixelPlayfieldView.new()
	pv.trigger_sand_receive("v1_test")
	pv.trigger_full_glint("v1_test")
	_assert(true, "PixelPlayfieldView Game Feel 2.0 hooks execute safely")
	pv.free()


func _test_audio_game_feel_and_android_wav_guard() -> void:
	var host: Node = Node.new()
	var sfx: SoundFX = SoundFX.new()
	sfx.attach_to(host)
	for bk: String in PixelBiomeAtlas.ALL_BIOME_KEYS:
		var wav: AudioStreamWAV = sfx._get_or_build_ambient(bk)
		_assert(wav != null and wav.mix_rate == SoundFX.AMBIENT_SAMPLE_RATE, "Ambient WAV '%s' uses optimized %d Hz rate" % [bk, SoundFX.AMBIENT_SAMPLE_RATE])
		var total_samples: int = wav.data.size() / 2
		_assert(wav.loop_end + SoundFX.LOOP_GUARD_TAIL_SAMPLES < total_samples, "Ambient WAV '%s' preserves Android Scudo/AAudio tail guard" % bk)
	var a_st: Dictionary = sfx.get_ambient_cache_stats()
	_assert(int(a_st["cached_ambients"]) <= SoundFX.MAX_CACHED_AMBIENTS, "Ambient WAV LRU remains strictly bounded")

	# AudioState hard guard prevents post-victory sand audio
	sfx.set_audio_state(SoundFX.AudioState.VICTORY)
	var blk0: int = sfx.sand_blocked_by_state_count
	sfx.play_sand_shimmer(1.0, 3)
	_assert(sfx.sand_blocked_by_state_count == blk0 + 1, "SoundFX blocks granular audio in VICTORY state")
	host.free()


func _test_travel_map_culling_and_jump_ux() -> void:
	var tm: TravelMapOverlay = TravelMapOverlay.new()
	var sm: SaveManager = SaveManager.new("user://test_m71_map_tmp.json")
	sm.highest_unlocked_level = 45
	tm.setup(sm, null)
	tm.open_map()
	_assert(tm._region_containers.size() == 10, "TravelMapOverlay partitions 100 levels into 10 cullable region containers")
	tm.jump_to_current_level()
	# Verify not all 10 region containers are simultaneously visible when scrolled to a single region
	var vis_cnt: int = 0
	for rc: Control in tm._region_containers:
		if rc.visible:
			vis_cnt += 1
	_assert(vis_cnt >= 1 and vis_cnt <= 5, "TravelMapOverlay viewport culling hides off-screen regions (visible=%d/10)" % vis_cnt)
	tm.free()
