class_name SessionMetricsTracker
extends RefCounted

## Cozy Sand — Local Offline Experience & Telemetry Metrics Tracker (M10.0).
## Strict privacy & performance guarantees:
## - 100% local in-RAM accumulators during gameplay (ZERO disk writes per frame or per grain!).
## - Saves locally ONLY on attempt end/abandon/restart or explicit local export (zero network, zero PII).
## - Separates simulation clock (rules/determinism) from active wall/frame experience clock (excludes pauses).
## - Single-close guard guarantees each attempt is recorded exactly once.
## - Passive read-only observer: enabling/disabling metrics NEVER mutates PuzzleSession or SandSimulation.

const DEFAULT_LOG_PATH: String = "user://cozy_sand_m10_metrics.json"
const MAX_STORED_ATTEMPTS: int = 400
const MAX_PERF_SAMPLES: int = 600

var enabled: bool = true
var is_active: bool = false
var is_closed: bool = false

# Attempt metadata
var mode: String = "arcade"
var level_id: String = ""
var level_index: int = 0
var variant: String = "fixed"
var rules_version: String = "m9_fixed"
var density_profile: String = GameFeelConfig.DEFAULT_DENSITY_PROFILE
var density_scale: int = 1
var rng_seed: int = 0
var attempt_number: int = 1
var voluntary_replay: bool = false

# Separated clocks
var sim_elapsed_sec: float = 0.0
var active_elapsed_sec: float = 0.0
var paused_elapsed_sec: float = 0.0

# Player decision, pacing & station pressure metrics
var first_valid_tap_sec: float = -1.0
var dispatches_count: int = 0
var blocked_taps_by_cause: Dictionary = {
	"blocked": 0,
	"station_full": 0,
	"not_parked": 0,
	"other": 0,
}
var peak_occupancy: int = 0
var time_at_4_of_5_sec: float = 0.0
var time_at_5_of_5_sec: float = 0.0
var mandatory_wait_sec: float = 0.0
var thinking_with_moves_sec: float = 0.0
var no_extraction_interval_sec: float = 0.0
var max_no_extraction_streak_sec: float = 0.0
var _cur_no_extraction_streak_sec: float = 0.0

# 5/5 recovery tracking (with censored-case reporting on abandon/defeat)
var _in_five_of_five: bool = false
var _five_entered_at_sec: float = 0.0
var recovery_durations_sec: Array[float] = []
var censored_recovery_open: bool = false
var censored_recovery_sec: float = 0.0

# Waiting vehicles & color waits
var waiting_vehicles_peak: int = 0
var color_wait_sec: Dictionary = {}  # color_id (int) -> float seconds

# Per-vehicle lifecycle timestamps (reserve -> arrive -> first_grain -> last_grain -> slot_free)
var _veh_lifecycles: Dictionary = {}  # vehicle_id -> Dictionary
var reserve_to_arrive_ms_samples: Array[float] = []
var arrive_to_first_grain_ms_samples: Array[float] = []
var fill_duration_ms_samples: Array[float] = []
var release_duration_ms_samples: Array[float] = []

# Chains, hints, retries, outcome
var combo_count: int = 0
var max_combo_chain: int = 0
var hints_used: int = 0
var restarts_count: int = 0
var defeats_on_level: int = 0
var outcome: String = "in_progress"
var defeat_reason: String = ""

# Lightweight ring-sampled performance tracking (zero per-frame disk I/O)
var _sim_ms_samples: PackedFloat32Array = PackedFloat32Array()
var _frame_ms_samples: PackedFloat32Array = PackedFloat32Array()
var _perf_sample_count: int = 0
var _perf_write_idx: int = 0

# Session-memory per-level attempt counters (RAM only)
var _attempts_by_key: Dictionary = {}
var _restarts_by_key: Dictionary = {}
var _defeats_by_key: Dictionary = {}


func begin_attempt(config: Dictionary) -> void:
	var key: String = "%s:%s:%s" % [
		str(config.get("mode", "arcade")),
		str(config.get("level_id", "")),
		str(config.get("variant", "fixed")),
	]
	var prev_att: int = int(_attempts_by_key.get(key, 0))
	attempt_number = prev_att + 1
	_attempts_by_key[key] = attempt_number

	mode = str(config.get("mode", "arcade"))
	level_id = str(config.get("level_id", ""))
	level_index = int(config.get("level_index", 0))
	variant = str(config.get("variant", "fixed"))
	rules_version = str(config.get("rules_version", "m9_fixed"))
	density_profile = str(config.get("density_profile", GameFeelConfig.DEFAULT_DENSITY_PROFILE))
	density_scale = maxi(1, int(config.get("density_scale", 1)))
	rng_seed = int(config.get("rng_seed", 0))
	voluntary_replay = bool(config.get("voluntary_replay", false))

	is_active = true
	is_closed = false
	sim_elapsed_sec = 0.0
	active_elapsed_sec = 0.0
	paused_elapsed_sec = 0.0

	first_valid_tap_sec = -1.0
	dispatches_count = 0
	blocked_taps_by_cause = {
		"blocked": 0,
		"station_full": 0,
		"not_parked": 0,
		"other": 0,
	}
	peak_occupancy = 0
	time_at_4_of_5_sec = 0.0
	time_at_5_of_5_sec = 0.0
	mandatory_wait_sec = 0.0
	thinking_with_moves_sec = 0.0
	no_extraction_interval_sec = 0.0
	max_no_extraction_streak_sec = 0.0
	_cur_no_extraction_streak_sec = 0.0

	_in_five_of_five = false
	_five_entered_at_sec = 0.0
	recovery_durations_sec.clear()
	censored_recovery_open = false
	censored_recovery_sec = 0.0

	waiting_vehicles_peak = 0
	color_wait_sec.clear()
	_veh_lifecycles.clear()
	reserve_to_arrive_ms_samples.clear()
	arrive_to_first_grain_ms_samples.clear()
	fill_duration_ms_samples.clear()
	release_duration_ms_samples.clear()

	combo_count = 0
	max_combo_chain = 0
	hints_used = 0
	restarts_count = int(_restarts_by_key.get(key, 0))
	defeats_on_level = int(_defeats_by_key.get(key, 0))
	outcome = "in_progress"
	defeat_reason = ""

	_sim_ms_samples = PackedFloat32Array()
	_frame_ms_samples = PackedFloat32Array()
	_perf_sample_count = 0
	_perf_write_idx = 0


func record_step(
	delta_active: float,
	sim_dt: float,
	is_paused: bool,
	session: PuzzleSession,
	extracted_count_this_step: int = 0,
	sim_ms: float = -1.0,
	frame_ms: float = -1.0
) -> void:
	if not enabled or not is_active or is_closed:
		return
	if is_paused:
		paused_elapsed_sec += maxf(0.0, delta_active)
		return

	var da: float = maxf(0.0, delta_active)
	active_elapsed_sec += da
	sim_elapsed_sec += maxf(0.0, sim_dt)

	if sim_ms >= 0.0 or frame_ms >= 0.0:
		_push_perf_sample(maxf(0.0, sim_ms), maxf(0.0, frame_ms))

	if session == null or session.state != PuzzleSession.SessionState.PLAYING:
		return

	var occ: int = session.get_reserved_slot_count()
	if occ > peak_occupancy:
		peak_occupancy = occ

	if occ == 4:
		time_at_4_of_5_sec += da
	elif occ >= 5:
		time_at_5_of_5_sec += da

	# 5/5 recovery window tracking
	if occ >= 5 and not _in_five_of_five:
		_in_five_of_five = true
		_five_entered_at_sec = active_elapsed_sec
	elif occ < 5 and _in_five_of_five:
		_in_five_of_five = false
		recovery_durations_sec.append(maxf(0.0, active_elapsed_sec - _five_entered_at_sec))

	# Separate mandatory wait (0 legal taps available) vs thinking with moves available
	var has_legal: bool = (occ < PuzzleSession.STATION_SLOT_COUNT) and session._has_any_unblocked_parked_vehicle()
	if has_legal:
		thinking_with_moves_sec += da
	else:
		mandatory_wait_sec += da

	# Waiting vehicles, color waits, and no-extraction intervals
	var waiting_now: int = 0
	var active_in_station: int = 0
	var collecting_now: bool = extracted_count_this_step > 0
	for sl: Dictionary in session.slots:
		var st: int = int(sl["state"])
		if st == PuzzleSession.SlotState.OCCUPIED:
			active_in_station += 1
			var col: SandCollector = sl["collector"]
			var vid: String = str(sl["occupant_id"])
			if col != null:
				if col.last_extracted_count > 0 or col.state == SandCollector.CollectorState.COLLECTING:
					collecting_now = true
					_mark_vehicle_grain_activity(vid)
				elif col.state == SandCollector.CollectorState.WAITING_FOR_COLOR or not col.active:
					waiting_now += 1
					var cid: int = col.color_id
					color_wait_sec[cid] = float(color_wait_sec.get(cid, 0.0)) + da

	if waiting_now > waiting_vehicles_peak:
		waiting_vehicles_peak = waiting_now

	if active_in_station > 0 and not collecting_now:
		no_extraction_interval_sec += da
		_cur_no_extraction_streak_sec += da
		if _cur_no_extraction_streak_sec > max_no_extraction_streak_sec:
			max_no_extraction_streak_sec = _cur_no_extraction_streak_sec
	else:
		_cur_no_extraction_streak_sec = 0.0


func record_tap_result(vehicle_id: String, res: Dictionary, current_reserved: int) -> void:
	if not enabled or not is_active or is_closed:
		return
	if bool(res.get("ok", false)):
		dispatches_count += 1
		if first_valid_tap_sec < 0.0:
			first_valid_tap_sec = active_elapsed_sec
		if current_reserved > peak_occupancy:
			peak_occupancy = current_reserved
		if vehicle_id != "":
			_veh_lifecycles[vehicle_id] = {
				"reserve_sec": active_elapsed_sec,
				"arrive_sec": -1.0,
				"first_grain_sec": -1.0,
				"last_grain_sec": -1.0,
				"slot_free_sec": -1.0,
			}
	else:
		var reason: String = str(res.get("reason", "other"))
		if blocked_taps_by_cause.has(reason):
			blocked_taps_by_cause[reason] = int(blocked_taps_by_cause[reason]) + 1
		else:
			blocked_taps_by_cause["other"] = int(blocked_taps_by_cause["other"]) + 1


func record_session_event(ev: Dictionary) -> void:
	if not enabled or not is_active or is_closed:
		return
	var etype: String = str(ev.get("type", ""))
	var vid: String = str(ev.get("vehicle_id", ""))
	match etype:
		"dispatched", "vehicle_tapped":
			if not _veh_lifecycles.has(vid) and vid != "":
				dispatches_count += 1
				if first_valid_tap_sec < 0.0:
					first_valid_tap_sec = active_elapsed_sec
				_veh_lifecycles[vid] = {
					"reserve_sec": active_elapsed_sec,
					"arrive_sec": -1.0,
					"first_grain_sec": -1.0,
					"last_grain_sec": -1.0,
					"slot_free_sec": -1.0,
				}
		"arrived_station", "vehicle_arrived":
			if vid != "" and _veh_lifecycles.has(vid):
				var lc: Dictionary = _veh_lifecycles[vid]
				if float(lc["arrive_sec"]) < 0.0:
					lc["arrive_sec"] = active_elapsed_sec
					reserve_to_arrive_ms_samples.append(maxf(0.0, (active_elapsed_sec - float(lc["reserve_sec"])) * 1000.0))
		"vehicle_full_departing", "vehicle_full":
			if vid != "" and _veh_lifecycles.has(vid):
				var lc2: Dictionary = _veh_lifecycles[vid]
				lc2["last_grain_sec"] = active_elapsed_sec
				if float(lc2["first_grain_sec"]) < 0.0:
					lc2["first_grain_sec"] = active_elapsed_sec
				fill_duration_ms_samples.append(maxf(0.0, (active_elapsed_sec - float(lc2["first_grain_sec"])) * 1000.0))
		"slot_released":
			if vid != "" and _veh_lifecycles.has(vid):
				var lc3: Dictionary = _veh_lifecycles[vid]
				if float(lc3["slot_free_sec"]) < 0.0:
					lc3["slot_free_sec"] = active_elapsed_sec
					var ref_last: float = float(lc3["last_grain_sec"])
					if ref_last >= 0.0:
						release_duration_ms_samples.append(maxf(0.0, (active_elapsed_sec - ref_last) * 1000.0))
		"defeat":
			defeat_reason = str(ev.get("reason", "deadlock"))


func record_combo_chain(chain_len: int) -> void:
	if not enabled or not is_active or is_closed:
		return
	if chain_len >= 2:
		combo_count += 1
	if chain_len > max_combo_chain:
		max_combo_chain = chain_len


func record_hint_used() -> void:
	if not enabled or not is_active or is_closed:
		return
	hints_used += 1


func _mark_vehicle_grain_activity(vid: String) -> void:
	if vid == "" or not _veh_lifecycles.has(vid):
		return
	var lc: Dictionary = _veh_lifecycles[vid]
	if float(lc["first_grain_sec"]) < 0.0:
		lc["first_grain_sec"] = active_elapsed_sec
		var arr: float = float(lc["arrive_sec"])
		if arr >= 0.0:
			arrive_to_first_grain_ms_samples.append(maxf(0.0, (active_elapsed_sec - arr) * 1000.0))
	lc["last_grain_sec"] = active_elapsed_sec


func _push_perf_sample(sim_ms: float, frame_ms: float) -> void:
	if _sim_ms_samples.size() < MAX_PERF_SAMPLES:
		_sim_ms_samples.append(sim_ms)
		_frame_ms_samples.append(frame_ms)
	else:
		_sim_ms_samples[_perf_write_idx] = sim_ms
		_frame_ms_samples[_perf_write_idx] = frame_ms
		_perf_write_idx = (_perf_write_idx + 1) % MAX_PERF_SAMPLES
	_perf_sample_count += 1


func close_attempt(final_outcome: String, reason: String = "") -> Dictionary:
	## Single-close guard: finalizes attempt ONCE and returns a complete JSON-safe summary Dictionary.
	if is_closed:
		return {}
	is_closed = true
	is_active = false
	outcome = final_outcome
	if reason != "":
		defeat_reason = reason

	var key: String = "%s:%s:%s" % [mode, level_id, variant]
	if final_outcome == "restarted":
		_restarts_by_key[key] = int(_restarts_by_key.get(key, 0)) + 1
		restarts_count = int(_restarts_by_key[key])
	elif final_outcome == "defeat":
		_defeats_by_key[key] = int(_defeats_by_key.get(key, 0)) + 1
		defeats_on_level = int(_defeats_by_key[key])

	if _in_five_of_five:
		censored_recovery_open = true
		censored_recovery_sec = maxf(0.0, active_elapsed_sec - _five_entered_at_sec)
		_in_five_of_five = false

	return build_summary()


func build_summary() -> Dictionary:
	var rec_stats: Dictionary = _percentiles(recovery_durations_sec)
	var arr_stats: Dictionary = _percentiles(reserve_to_arrive_ms_samples)
	var fg_stats: Dictionary = _percentiles(arrive_to_first_grain_ms_samples)
	var fill_stats: Dictionary = _percentiles(fill_duration_ms_samples)
	var rel_stats: Dictionary = _percentiles(release_duration_ms_samples)

	var sim_arr: Array[float] = []
	for v: float in _sim_ms_samples:
		sim_arr.append(v)
	var frm_arr: Array[float] = []
	for v2: float in _frame_ms_samples:
		frm_arr.append(v2)
	var sim_stats: Dictionary = _percentiles(sim_arr)
	var frm_stats: Dictionary = _percentiles(frm_arr)

	var cw_str: Dictionary = {}
	for k: Variant in color_wait_sec.keys():
		cw_str[str(k)] = snappedf(float(color_wait_sec[k]), 0.001)

	return {
		"timestamp_unix": int(Time.get_unix_time_from_system()),
		"mode": mode,
		"level_id": level_id,
		"level_index": level_index,
		"variant": variant,
		"rules_version": rules_version,
		"density_profile": density_profile,
		"density_scale": density_scale,
		"rng_seed": rng_seed,
		"attempt_number": attempt_number,
		"voluntary_replay": voluntary_replay,
		"outcome": outcome,
		"defeat_reason": defeat_reason,
		"sim_elapsed_sec": snappedf(sim_elapsed_sec, 0.001),
		"active_elapsed_sec": snappedf(active_elapsed_sec, 0.001),
		"paused_elapsed_sec": snappedf(paused_elapsed_sec, 0.001),
		"first_valid_tap_sec": snappedf(first_valid_tap_sec, 0.001) if first_valid_tap_sec >= 0.0 else -1.0,
		"dispatches_count": dispatches_count,
		"blocked_taps_by_cause": blocked_taps_by_cause.duplicate(true),
		"peak_occupancy": peak_occupancy,
		"time_at_4_of_5_sec": snappedf(time_at_4_of_5_sec, 0.001),
		"time_at_5_of_5_sec": snappedf(time_at_5_of_5_sec, 0.001),
		"mandatory_wait_sec": snappedf(mandatory_wait_sec, 0.001),
		"thinking_with_moves_sec": snappedf(thinking_with_moves_sec, 0.001),
		"no_extraction_interval_sec": snappedf(no_extraction_interval_sec, 0.001),
		"max_no_extraction_streak_sec": snappedf(max_no_extraction_streak_sec, 0.001),
		"recovery_count": recovery_durations_sec.size(),
		"recovery_median_sec": snappedf(float(rec_stats["p50"]), 0.001),
		"recovery_p95_sec": snappedf(float(rec_stats["p95"]), 0.001),
		"censored_recovery_open": censored_recovery_open,
		"censored_recovery_sec": snappedf(censored_recovery_sec, 0.001),
		"waiting_vehicles_peak": waiting_vehicles_peak,
		"color_wait_sec": cw_str,
		"reserve_to_arrive_ms_p50": snappedf(float(arr_stats["p50"]), 0.1),
		"arrive_to_first_grain_ms_p50": snappedf(float(fg_stats["p50"]), 0.1),
		"fill_duration_ms_p50": snappedf(float(fill_stats["p50"]), 0.1),
		"release_duration_ms_p50": snappedf(float(rel_stats["p50"]), 0.1),
		"combo_count": combo_count,
		"max_combo_chain": max_combo_chain,
		"hints_used": hints_used,
		"restarts_count": restarts_count,
		"defeats_on_level": defeats_on_level,
		"perf": {
			"samples": _perf_sample_count,
			"sim_ms_avg": snappedf(float(sim_stats["avg"]), 0.01),
			"sim_ms_p95": snappedf(float(sim_stats["p95"]), 0.01),
			"frame_ms_avg": snappedf(float(frm_stats["avg"]), 0.01),
			"frame_ms_p95": snappedf(float(frm_stats["p95"]), 0.01),
		},
	}


static func _percentiles(vals: Array[float]) -> Dictionary:
	if vals.is_empty():
		return {"avg": 0.0, "p50": 0.0, "p95": 0.0, "max": 0.0}
	var sorted: Array[float] = vals.duplicate()
	sorted.sort()
	var sum_v: float = 0.0
	for v: float in sorted:
		sum_v += v
	var n: int = sorted.size()
	var p50_i: int = clampi(int(floor(float(n - 1) * 0.50)), 0, n - 1)
	var p95_i: int = clampi(int(floor(float(n - 1) * 0.95)), 0, n - 1)
	return {
		"avg": sum_v / float(n),
		"p50": sorted[p50_i],
		"p95": sorted[p95_i],
		"max": sorted[n - 1],
	}


static func append_summary_to_local_log(summary: Dictionary, log_path: String = DEFAULT_LOG_PATH) -> bool:
	## Persists one finalized attempt summary to local JSON log (single atomic write at attempt close).
	if summary.is_empty():
		return false
	var entries: Array = load_local_log(log_path)
	entries.append(summary)
	while entries.size() > MAX_STORED_ATTEMPTS:
		entries.remove_at(0)
	var payload: Dictionary = {
		"schema": "cozy_sand_m10_metrics_v1",
		"count": entries.size(),
		"attempts": entries,
	}
	var tmp_p: String = log_path + ".tmp"
	var f: FileAccess = FileAccess.open(tmp_p, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(payload, "\t"))
	f.flush()
	f.close()
	var abs_tmp: String = ProjectSettings.globalize_path(tmp_p)
	var abs_dst: String = ProjectSettings.globalize_path(log_path)
	var err: Error = DirAccess.rename_absolute(abs_tmp, abs_dst)
	if err != OK:
		if FileAccess.file_exists(log_path):
			DirAccess.remove_absolute(abs_dst)
			err = DirAccess.rename_absolute(abs_tmp, abs_dst)
		if err != OK:
			var df: FileAccess = FileAccess.open(log_path, FileAccess.WRITE)
			if df == null:
				return false
			df.store_string(JSON.stringify(payload, "\t"))
			df.close()
	return true


static func load_local_log(log_path: String = DEFAULT_LOG_PATH) -> Array:
	if not FileAccess.file_exists(log_path):
		return []
	var f: FileAccess = FileAccess.open(log_path, FileAccess.READ)
	if f == null:
		return []
	var raw: String = f.get_as_text()
	f.close()
	var j: JSON = JSON.new()
	if j.parse(raw) == OK and j.data is Dictionary:
		var arr: Variant = (j.data as Dictionary).get("attempts", [])
		if arr is Array:
			return (arr as Array).duplicate(true)
	return []


static func aggregate_summaries(summaries: Array) -> Dictionary:
	## Computes clean summary distributions across a list of attempt dicts (for level, world, variant, or profile).
	var total: int = summaries.size()
	if total == 0:
		return {"count": 0}
	var wins: int = 0
	var defeats: int = 0
	var abandons: int = 0
	var restarts: int = 0
	var active_durs: Array[float] = []
	var mand_waits: Array[float] = []
	var rec_p50s: Array[float] = []
	var censored_n: int = 0
	var combos_sum: int = 0
	for item: Variant in summaries:
		if not (item is Dictionary):
			continue
		var d: Dictionary = item as Dictionary
		match str(d.get("outcome", "")):
			"victory":
				wins += 1
			"defeat":
				defeats += 1
			"abandoned", "closed":
				abandons += 1
			"restarted":
				restarts += 1
		active_durs.append(float(d.get("active_elapsed_sec", 0.0)))
		mand_waits.append(float(d.get("mandatory_wait_sec", 0.0)))
		if int(d.get("recovery_count", 0)) > 0:
			rec_p50s.append(float(d.get("recovery_median_sec", 0.0)))
		if bool(d.get("censored_recovery_open", false)):
			censored_n += 1
		combos_sum += int(d.get("combo_count", 0))
	var d_st: Dictionary = _percentiles(active_durs)
	var w_st: Dictionary = _percentiles(mand_waits)
	var r_st: Dictionary = _percentiles(rec_p50s)
	return {
		"count": total,
		"wins": wins,
		"defeats": defeats,
		"abandons": abandons,
		"restarts": restarts,
		"win_rate": snappedf(float(wins) / float(total), 0.001),
		"active_sec_p50": snappedf(float(d_st["p50"]), 0.01),
		"active_sec_p95": snappedf(float(d_st["p95"]), 0.01),
		"mandatory_wait_sec_p50": snappedf(float(w_st["p50"]), 0.01),
		"mandatory_wait_sec_p95": snappedf(float(w_st["p95"]), 0.01),
		"recovery_sec_p50": snappedf(float(r_st["p50"]), 0.01),
		"censored_recoveries": censored_n,
		"avg_combos": snappedf(float(combos_sum) / float(total), 0.01),
	}
