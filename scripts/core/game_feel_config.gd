class_name GameFeelConfig
extends RefCounted

## Centralized Game Feel, Dash Motion & Granular Sand Density Configuration (Cozy Sand).
## All dash speeds, easing curves, sand subdivision profiles, avalanche feel, and haptic pacing
## are defined in one clean source of truth for easy tuning and objective A/B benchmarking.

# --- 1. Vehicle Dash Motion (Tuned -12.5% from v0.6.5-m5 per Android real-device feedback) ---
const BASE_VEHICLE_SPEED: float = 11.5
const DASH_VELOCITY_TUNING_FACTOR: float = 0.875 # Centralized -12.5% speed refinement (within 10%-15% target)
const DASH_SPEED_MULTIPLIER: float = 3.94        # ~3.94x baseline (snappy & readable, zero sluggishness)
const DASH_TARGET_MIN_SEC: float = 0.28          # 280 ms target for short/direct trips (+12% smoother)
const DASH_TARGET_MAX_SEC: float = 0.45          # 450 ms target for longer perimeter trips (+12.5% smoother)
const DASH_MIN_SPEED: float = 40.25              # Minimum snappy dash cruise speed (-12.5% from 46.0)
const DASH_MAX_SPEED: float = 73.5               # Upper cap (-12.5% from 84.0) preserving crisp readability & 0-collision substeps
const DASH_LAUNCH_SPEED: float = 21.5            # Immediate responsive departure kick (zero sluggish 0-start)
const DASH_ACCEL_RATE: float = 370.0             # Natural energetic ease-in acceleration to cruise speed
const DASH_DECEL_RATE: float = 285.0             # Smooth cushioned yield deceleration
const DASH_WAIT_PROBE_SPEED: float = 9.5         # Immediate re-entry speed when traffic clears
const BAY_BRAKE_DISTANCE: float = 2.35           # Silky cushioned deceleration envelope entering station bay
const BAY_ARRIVAL_SPEED: float = 9.0             # Gentle soft settle speed right before docking
const DASH_TRAIL_MIN_SPEED: float = 21.0         # Threshold speed for subtle wind streaks & dust puffs

# --- 1B. M10 Experimental Snappy Dash Profile (A/B testable vs M9 classic 280-450 ms) ---
const DASH_PROFILE_M9: String = "m9_classic"
const DASH_PROFILE_M10: String = "m10_snappy"
const M10_DASH_TARGET_MIN_SEC: float = 0.22      # 220 ms target for short/direct trips
const M10_DASH_TARGET_MAX_SEC: float = 0.38      # 380 ms target for longer perimeter trips
const M10_DASH_MIN_SPEED: float = 48.0           # Energetic minimum cruise speed
const M10_DASH_MAX_SPEED: float = 90.0           # Crisp upper cap preserving 0-collision substeps
const M10_DASH_LAUNCH_SPEED: float = 28.0        # Instant punchy launch after micro-anticipation
const M10_DASH_ACCEL_RATE: float = 480.0         # Snappy elastic acceleration
const M10_DASH_DECEL_RATE: float = 340.0         # Responsive yield deceleration

# --- 1C. M10 Unified Combo Window & Haptic Pulse Standards ---
const COMBO_WINDOW_MS: int = 3200                # Single source of truth for visuals, stats & achievements!
const COMBO_MAX_TIER: int = 5                    # 5 celebration intensities (1..5)
const HAPTIC_SELECT_MS: int = 12                 # 10-15 ms valid vehicle tap
const HAPTIC_BLOCKED_MS: int = 30                # 25-35 ms blocked tap / station full
const HAPTIC_VEHICLE_FULL_MS: int = 22           # 20-25 ms vehicle completed
const HAPTIC_CHAIN_PULSE_MS: int = 14            # Brief double pulse on triple+ chain

# --- 1D. M10 Dynamic Station ("Paseo de las Mareas") & Localized Extraction Ratios ---
const TIDE_LOOP_DEFAULT_SPEED: float = 8.2       # ~3.98 s per full 32.64u lap (within 3.5-5.0 s spec)
const TIDE_FAST_FORWARD_MULT: float = 1.75       # Optional x1.75 fast-forward during mandatory wait
const LOCAL_RADIUS_RATIO_CAR: float = 0.075      # 6-9% of inner artwork width
const LOCAL_RADIUS_RATIO_MINIBUS: float = 0.110  # 9-13% of inner artwork width
const LOCAL_RADIUS_RATIO_BUS: float = 0.150      # 13-17% of inner artwork width

# --- 2. Granular Sand Density Profiles (Subdivision preserves exact silhouettes & level balance) ---
const DENSITY_STANDARD: String = "standard"    # 1x1 (96x96  = ~8,000 grains)  — legacy baseline / max battery
const DENSITY_HIGH: String = "high"            # 2x2 (192x192 = ~32,000 grains) — DEFAULT cozy mobile balance
const DENSITY_ULTRA: String = "ultra"          # 3x3 (288x288 = ~72,000 grains) — experimental ultra-fine sand
const DEFAULT_DENSITY_PROFILE: String = DENSITY_HIGH

# --- 3. Falling Sand Feel, Micro-Avalanches & Tactile Sync ---
const ENABLE_MICRO_AVALANCHES: bool = false    # Optional gentler 2-cell slope mode (1-cell 45 deg at 2x2/3x3 is 3.5x faster & naturally lush)
const MICRO_AVALANCHE_PROB_MASK: int = 3       # 1-in-4 deterministic organic horizontal cascade chance when enabled
const SAND_HAPTIC_INTERVAL_MS: int = 230       # Subtle micro-pulse cadence while sand pours (optional)
const SAND_HAPTIC_DURATION_MS: int = 9         # Ultra-light tactile tick on Android
const STREAM_MAX_PARTICLES: int = 360          # Pooled visual stream grains (zero per-grain Godot nodes)


static func get_density_profiles() -> Array[Dictionary]:
	return [
		{
			"id": DENSITY_STANDARD,
			"label": "Estándar (1×)",
			"short_label": "Estándar",
			"scale": 1,
			"grid_label": "96×96 (~8k granos)",
			"description": "Densidad clásica ligera para máximo ahorro de batería.",
			"gravity_multiplier": 1.0,
			"flow_multiplier": 1.0,
			"sim_hz": 60.0,
			"max_sim_steps": 2,
			"stream_cap_per_tick": 12,
		},
		{
			"id": DENSITY_HIGH,
			"label": "Alta (2×2 • Recomendada)",
			"short_label": "Alta 2×2",
			"scale": 2,
			"grid_label": "192×192 (~32k granos)",
			"description": "4× más granos finos con caída fluida y óptimo rendimiento móvil.",
			"gravity_multiplier": 1.0,
			"flow_multiplier": 2.6,
			"sim_hz": 45.0,
			"max_sim_steps": 1,
			"stream_cap_per_tick": 22,
		},
		{
			"id": DENSITY_ULTRA,
			"label": "Ultra (3×3 • Experimental)",
			"short_label": "Ultra 3×3",
			"scale": 3,
			"grid_label": "288×288 (~72k granos)",
			"description": "9× más granos ultrafinos para dispositivos de alto rendimiento.",
			"gravity_multiplier": 1.0,
			"flow_multiplier": 5.0,
			"sim_hz": 24.0,
			"max_sim_steps": 1,
			"stream_cap_per_tick": 28,
		},
	]


static func normalize_density_profile(profile_id: String) -> String:
	match profile_id.to_lower().strip_edges():
		DENSITY_STANDARD, "1", "1x":
			return DENSITY_STANDARD
		DENSITY_ULTRA, "3", "3x", "3x3":
			return DENSITY_ULTRA
		_:
			return DENSITY_HIGH


static func get_density_profile(profile_id: String) -> Dictionary:
	var norm: String = normalize_density_profile(profile_id)
	for p: Dictionary in get_density_profiles():
		if str(p["id"]) == norm:
			return p
	return get_density_profiles()[1]


static func get_density_scale(profile_id: String) -> int:
	return int(get_density_profile(profile_id)["scale"])


static func compute_dash_speed_for_distance(path_length: float) -> float:
	## Adapts cruise speed to path length so typical trips complete in ~250-400 ms
	## while clamping within safe, readable bounds for zero-collision traffic substeps.
	return compute_dash_speed_for_profile(path_length, DASH_PROFILE_M9)


static func get_dash_profile_params(dash_profile: String = DASH_PROFILE_M9) -> Dictionary:
	if dash_profile == DASH_PROFILE_M10:
		return {
			"id": DASH_PROFILE_M10,
			"target_min_sec": M10_DASH_TARGET_MIN_SEC,
			"target_max_sec": M10_DASH_TARGET_MAX_SEC,
			"min_speed": M10_DASH_MIN_SPEED,
			"max_speed": M10_DASH_MAX_SPEED,
			"launch_speed": M10_DASH_LAUNCH_SPEED,
			"accel_rate": M10_DASH_ACCEL_RATE,
			"decel_rate": M10_DASH_DECEL_RATE,
		}
	return {
		"id": DASH_PROFILE_M9,
		"target_min_sec": DASH_TARGET_MIN_SEC,
		"target_max_sec": DASH_TARGET_MAX_SEC,
		"min_speed": DASH_MIN_SPEED,
		"max_speed": DASH_MAX_SPEED,
		"launch_speed": DASH_LAUNCH_SPEED,
		"accel_rate": DASH_ACCEL_RATE,
		"decel_rate": DASH_DECEL_RATE,
	}


static func compute_dash_speed_for_profile(path_length: float, dash_profile: String = DASH_PROFILE_M9) -> float:
	var p: Dictionary = get_dash_profile_params(dash_profile)
	var t: float = clampf((path_length - 8.0) / 20.0, 0.0, 1.0)
	var target_dur: float = lerpf(float(p["target_min_sec"]), float(p["target_max_sec"]), t)
	var effective_dur: float = maxf(0.15, target_dur * 0.85)
	var desired: float = path_length / effective_dur
	return clampf(desired, float(p["min_speed"]), float(p["max_speed"]))


static func get_local_extraction_radius_ratio(vehicle_type: int) -> float:
	match vehicle_type:
		VehicleSpec.VehicleType.SMALL_CAR:
			return LOCAL_RADIUS_RATIO_CAR
		VehicleSpec.VehicleType.MINIBUS:
			return LOCAL_RADIUS_RATIO_MINIBUS
		VehicleSpec.VehicleType.LONG_BUS:
			return LOCAL_RADIUS_RATIO_BUS
		_:
			return LOCAL_RADIUS_RATIO_CAR


static func evaluate_combo_step(now_ms: int, last_full_ms: int, current_chain: int) -> Dictionary:
	## Single unified combo calculation shared by visuals, audio, stats, and achievements (M10.3).
	## Exact inclusive threshold: delta_ms <= COMBO_WINDOW_MS (3200 ms).
	## Handles first event (last_full_ms < 0), simultaneous events (delta_ms == 0), and threshold ±1 ms cleanly.
	var is_chained: bool = (last_full_ms >= 0) and (now_ms >= last_full_ms) and ((now_ms - last_full_ms) <= COMBO_WINDOW_MS)
	var next_chain: int = (current_chain + 1) if is_chained else 1
	var tier: int = clampi(next_chain, 1, COMBO_MAX_TIER)
	return {
		"is_combo": next_chain >= 2,
		"chain_count": next_chain,
		"tier": tier,
		"delta_ms": (now_ms - last_full_ms) if last_full_ms >= 0 else -1,
		"last_full_ms": now_ms,
	}


static func get_recommended_density_profile() -> Dictionary:
	## Adaptive offline device recommender (FASE F): suggests an optimal density profile
	## based on CPU core count and GPU adapter without ever overriding player manual choice.
	var cores: int = OS.get_processor_count()
	var adapter: String = RenderingServer.get_video_adapter_name().to_lower()
	var is_sw: bool = adapter.find("swiftshader") != -1 or adapter.find("llvmpipe") != -1 or adapter.find("basic render") != -1
	if is_sw or cores <= 4:
		return {
			"profile": DENSITY_STANDARD,
			"label": "Estándar (1×)",
			"reason": "Recomendado para máxima fluidez y ahorro de batería en este dispositivo (%d núcleos)." % cores,
		}
	return {
		"profile": DENSITY_HIGH,
		"label": "Alta (2×2)",
		"reason": "Recomendado para este dispositivo (%d núcleos): 4× más granos con rendimiento fluido." % cores,
	}
