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
	var t: float = clampf((path_length - 8.0) / 20.0, 0.0, 1.0)
	var target_dur: float = lerpf(DASH_TARGET_MIN_SEC, DASH_TARGET_MAX_SEC, t)
	# Compensate slightly for ease-in launch & cushioned bay braking (~15% overhead)
	var effective_dur: float = maxf(0.18, target_dur * 0.85)
	var desired: float = path_length / effective_dur
	return clampf(desired, DASH_MIN_SPEED, DASH_MAX_SPEED)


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
