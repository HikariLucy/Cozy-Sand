class_name StatsRecorder
extends RefCounted

## Cozy Sand — Pure Local Match & Lifetime Statistics Recorder (M8 Phase I).
## Tracks per-match observations in RAM (zero disk writes per frame or per grain!)
## and normalizes granular sand into logical 1x1 units so Ultra (3x3) NEVER grants
## unfair stat or achievement advantages over Standard (1x1) or High (2x2).

var match_level_num: int = 1
var match_density_scale: int = 1
var match_blocked_taps: int = 0
var match_peak_bays: int = 0
var match_vehicles_filled: int = 0
var match_long_buses_filled: int = 0
var match_raw_grains_collected: int = 0
var match_simultaneous_combos: int = 0
var match_combo_chain: int = 0
var match_best_combo_chain: int = 0
var _last_full_ms: int = -1
var _had_defeat_on_level: Dictionary = {}  # level_num -> bool (session memory for comeback!)
var metrics: SessionMetricsTracker = SessionMetricsTracker.new()


static func normalize_sand_grains(raw_grains: int, density_scale: int) -> int:
	## Converts raw rendered grains into density-independent logical units!
	## Standard (1x1): /1, High (2x2): /4, Ultra (3x3): /9.
	var sc: int = maxi(1, density_scale)
	var area: int = sc * sc
	return maxi(0, int(round(float(maxi(0, raw_grains)) / float(area))))


func begin_match(level_num: int, density_scale: int, metrics_cfg: Dictionary = {}) -> void:
	match_level_num = level_num
	match_density_scale = maxi(1, density_scale)
	match_blocked_taps = 0
	match_peak_bays = 0
	match_vehicles_filled = 0
	match_long_buses_filled = 0
	match_raw_grains_collected = 0
	match_simultaneous_combos = 0
	match_combo_chain = 0
	match_best_combo_chain = 0
	_last_full_ms = -1
	var cfg: Dictionary = metrics_cfg.duplicate()
	if not cfg.has("level_index"):
		cfg["level_index"] = level_num
	if not cfg.has("density_scale"):
		cfg["density_scale"] = match_density_scale
	metrics.begin_attempt(cfg)


func record_blocked_tap() -> void:
	match_blocked_taps += 1


func record_station_usage(occupied_or_reserved_bays: int) -> void:
	if occupied_or_reserved_bays > match_peak_bays:
		match_peak_bays = occupied_or_reserved_bays


func record_vehicle_filled(vehicle_type: int, raw_collected: int, now_ms: int = -1) -> Dictionary:
	match_vehicles_filled += 1
	if vehicle_type == VehicleSpec.VehicleType.LONG_BUS:
		match_long_buses_filled += 1
	match_raw_grains_collected += maxi(0, raw_collected)
	# Default clock uses active (non-paused) experience milliseconds when metrics are active,
	# or falls back to Time.get_ticks_msec() for direct unit calls.
	var t_ms: int = now_ms
	if t_ms < 0:
		if metrics != null and metrics.is_active and metrics.active_elapsed_sec > 0.0:
			t_ms = int(round(metrics.active_elapsed_sec * 1000.0))
		else:
			t_ms = Time.get_ticks_msec()
	var combo_res: Dictionary = GameFeelConfig.evaluate_combo_step(t_ms, _last_full_ms, match_combo_chain)
	match_combo_chain = int(combo_res["chain_count"])
	if match_combo_chain > match_best_combo_chain:
		match_best_combo_chain = match_combo_chain
	if bool(combo_res["is_combo"]):
		match_simultaneous_combos += 1
	_last_full_ms = int(combo_res["last_full_ms"])
	if metrics != null:
		metrics.record_combo_chain(match_combo_chain)
	return combo_res


func record_defeat_on_current_level(save_manager: SaveManager) -> void:
	_had_defeat_on_level[match_level_num] = true
	if save_manager == null:
		return
	save_manager.games_played += 1
	save_manager.current_win_streak = 0


func commit_victory(save_manager: SaveManager, is_first_clear: bool, fallback_initial_raw_grains: int, level_tier: String) -> Dictionary:
	## Flushes in-RAM match stats into SaveManager cleanly on victory (single save write!).
	var logical_grains: int = normalize_sand_grains(
		maxi(match_raw_grains_collected, fallback_initial_raw_grains),
		match_density_scale
	)
	var was_clean: bool = (match_blocked_taps == 0)
	var was_four_bays: bool = (match_peak_bays > 0 and match_peak_bays <= 4)
	var was_comeback: bool = bool(_had_defeat_on_level.get(match_level_num, false))
	_had_defeat_on_level.erase(match_level_num)

	if save_manager != null:
		save_manager.games_played += 1
		save_manager.vehicles_filled_total += match_vehicles_filled
		save_manager.long_buses_filled_total += match_long_buses_filled
		save_manager.logical_sand_collected_total += logical_grains
		save_manager.simultaneous_fill_combos_total += match_simultaneous_combos
		save_manager.current_win_streak += 1
		if save_manager.current_win_streak > save_manager.best_win_streak:
			save_manager.best_win_streak = save_manager.current_win_streak
		if was_clean:
			save_manager.clean_clears_total += 1
		if was_four_bays:
			save_manager.four_bay_clears_total += 1
		if was_comeback:
			save_manager.comeback_wins_total += 1
		if not is_first_clear:
			save_manager.replayed_victories_total += 1

	var skill_xp: int = 0
	if was_clean:
		skill_xp += ExperienceManager.XP_SKILL_CLEAN_CLEAR
	if was_four_bays:
		skill_xp += ExperienceManager.XP_SKILL_FOUR_BAYS
	if save_manager != null and save_manager.current_win_streak >= 3:
		skill_xp += ExperienceManager.XP_SKILL_STREAK_BONUS

	var base_xp: int = ExperienceManager.XP_LEVEL_FIRST_CLEAR if is_first_clear else ExperienceManager.XP_LEVEL_REPLAY
	if is_first_clear:
		if level_tier == "Experto":
			base_xp += ExperienceManager.XP_LEVEL_EXPERT_BONUS
		elif level_tier == "Difícil":
			base_xp += ExperienceManager.XP_LEVEL_HARD_BONUS

	return {
		"logical_grains": logical_grains,
		"was_clean": was_clean,
		"was_four_bays": was_four_bays,
		"was_comeback": was_comeback,
		"base_xp": base_xp,
		"skill_xp": skill_xp,
		"total_match_xp": base_xp + skill_xp,
	}
