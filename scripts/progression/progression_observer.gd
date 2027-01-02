class_name ProgressionObserver
extends RefCounted

## Cozy Sand — Passive, Decoupled Gameplay Progression Observer (M8 Phase A).
## Observes events ALREADY consumed by GameLevel (NEVER calls session.consume_events() itself!)
## and NEVER mutates PuzzleSession, SandSimulation, VehicleBlocker, or match outcomes.

var stats: StatsRecorder = StatsRecorder.new()
var last_combo_result: Dictionary = {}
var last_attempt_summary: Dictionary = {}
var persist_metrics_log: bool = false
var metrics_log_path: String = SessionMetricsTracker.DEFAULT_LOG_PATH


func on_level_loaded(level_num: int, density_scale: int, save: SaveManager, metrics_cfg: Dictionary = {}) -> void:
	if stats.metrics != null and stats.metrics.is_active and not stats.metrics.is_closed:
		var prev_sum: Dictionary = stats.metrics.close_attempt("restarted")
		if not prev_sum.is_empty():
			last_attempt_summary = prev_sum
			if persist_metrics_log:
				SessionMetricsTracker.append_summary_to_local_log(prev_sum, metrics_log_path)
	last_combo_result.clear()
	stats.begin_match(level_num, density_scale, metrics_cfg)
	if save != null and save.visual_style != "" and not save.visited_visual_styles.has(save.visual_style):
		save.visited_visual_styles.append(save.visual_style)


func on_step(delta_active: float, sim_dt: float, is_paused: bool, session: PuzzleSession, extracted_now: int = 0, sim_ms: float = -1.0, frame_ms: float = -1.0) -> void:
	if stats.metrics != null:
		stats.metrics.record_step(delta_active, sim_dt, is_paused, session, extracted_now, sim_ms, frame_ms)


func on_tap_result(vehicle_id: String, res: Dictionary, session: PuzzleSession) -> void:
	var occ: int = session.get_reserved_slot_count() if session != null else 0
	if bool(res.get("ok", false)):
		stats.record_station_usage(occ)
	elif str(res.get("reason", "")) == "blocked":
		stats.record_blocked_tap()
	if stats.metrics != null:
		stats.metrics.record_tap_result(vehicle_id, res, occ)


func on_hint_used() -> void:
	if stats.metrics != null:
		stats.metrics.record_hint_used()


func on_attempt_abandoned(reason: String = "abandoned") -> Dictionary:
	if stats.metrics == null:
		return {}
	var summ: Dictionary = stats.metrics.close_attempt(reason)
	if not summ.is_empty():
		last_attempt_summary = summ
		if persist_metrics_log:
			SessionMetricsTracker.append_summary_to_local_log(summ, metrics_log_path)
	return summ


func observe_session_event(ev: Dictionary, session: PuzzleSession, now_ms: int = -1) -> Dictionary:
	## Passive read-only observer of already-dispatched PuzzleSession events.
	## Returns unified combo result when a vehicle_full event is observed.
	if stats.metrics != null:
		stats.metrics.record_session_event(ev)
	var etype: String = str(ev.get("type", ""))
	match etype:
		"vehicle_blocked":
			stats.record_blocked_tap()
		"vehicle_tapped", "dispatched", "vehicle_arrived", "arrived_station":
			if session != null:
				stats.record_station_usage(session.get_reserved_slot_count())
		"vehicle_full", "vehicle_full_departing":
			var vid: String = str(ev.get("vehicle_id", ""))
			var vtype: int = VehicleSpec.VehicleType.SMALL_CAR
			var raw_col: int = int(ev.get("collected", 0))
			if session != null and vid != "":
				var v: VehicleSpec = session.find_vehicle(vid)
				if v != null:
					vtype = v.vehicle_type
					if raw_col <= 0:
						raw_col = maxi(v.collected_sand, v.get_capacity())
			last_combo_result = stats.record_vehicle_filled(vtype, raw_col, now_ms)
			return last_combo_result
	return {}


func on_match_victory(save: SaveManager, grants: Dictionary, session: PuzzleSession, level_data: Dictionary) -> Dictionary:
	## Consolidates match stats, XP, achievements & cosmetics in ONE grouped reward pass!
	if stats.metrics != null:
		var summ: Dictionary = stats.metrics.close_attempt("victory")
		if not summ.is_empty():
			last_attempt_summary = summ
			if persist_metrics_log:
				SessionMetricsTracker.append_summary_to_local_log(summ, metrics_log_path)
	if save == null:
		return RewardManager._empty_bundle()
	var is_first: bool = bool(grants.get("first_clear", false))
	var tier: String = "Estratégico"
	if level_data.has("difficulty") and level_data["difficulty"] is Dictionary:
		tier = str((level_data["difficulty"] as Dictionary).get("tier", "Estratégico"))
	elif AchievementTracker.EXPERT_LEVEL_NUMBERS.has(stats.match_level_num):
		tier = "Experto"

	var init_raw: int = session.initial_total_particles if session != null else 0
	var match_summary: Dictionary = stats.commit_victory(save, is_first, init_raw, tier)

	var extra_xp: int = int(match_summary["total_match_xp"])
	var new_pcs: Array = grants.get("new_postcards", [])
	extra_xp += new_pcs.size() * ExperienceManager.XP_POSTCARD_UNLOCK
	var new_badges: Array = grants.get("new_badges", [])
	extra_xp += new_badges.size() * ExperienceManager.XP_DESTINATION_COMPLETE

	var bundle: Dictionary = RewardManager.evaluate_and_grant(save, extra_xp, false, true)
	bundle["match_summary"] = match_summary
	return bundle


func on_match_defeat(save: SaveManager, reason: String = "deadlock") -> void:
	if stats.metrics != null:
		var summ: Dictionary = stats.metrics.close_attempt("defeat", reason)
		if not summ.is_empty():
			last_attempt_summary = summ
			if persist_metrics_log:
				SessionMetricsTracker.append_summary_to_local_log(summ, metrics_log_path)
	stats.record_defeat_on_current_level(save)
	if save != null:
		save.save_data()


static func record_postcard_zoomed(save: SaveManager) -> Dictionary:
	if save == null:
		return RewardManager._empty_bundle()
	save.postcards_zoomed_total += 1
	return RewardManager.evaluate_and_grant(save, 0, false, true)


static func record_visual_style_used(save: SaveManager, style_id: String) -> Dictionary:
	if save == null or style_id == "":
		return RewardManager._empty_bundle()
	if not save.visited_visual_styles.has(style_id):
		save.visited_visual_styles.append(style_id)
	return RewardManager.evaluate_and_grant(save, 0, false, true)


static func record_cosmetic_equipped(save: SaveManager, item_id: String) -> Dictionary:
	var eq: Dictionary = CosmeticInventory.equip_cosmetic(save, item_id, false)
	if not bool(eq.get("ok", false)):
		return {"equip": eq, "rewards": RewardManager._empty_bundle()}
	var rewards: Dictionary = RewardManager.evaluate_and_grant(save, 0, false, true)
	return {"equip": eq, "rewards": rewards}
