class_name GarageRules
extends RefCounted

## Cozy Sand — Garage Challenge Official Rules, Medal Thresholds & Constants (M9 Phase A/F).
## Single source of truth shared by GarageSession, GarageSolver, GarageLevelCatalog,
## GarageProgression, HUD and Victory Modal so move counting & medals are 100% identical everywhere.
##
## EXPLICIT MOVEMENT & EXIT CONVENTION (Phase A.2):
## 1. Each continuous slide of >= 1 grid cell along a vehicle's longitudinal axis counts as 1 move.
## 2. Touching without moving, hitting a blocker with 0 displacement, or returning to the origin
##    cell before releasing counts as 0 moves.
## 3. EXIT CONVENTION: No puzzle ever starts with Camila's vehicle already at the exit edge.
##    Victory is reached the instant Camila's hero vehicle slides to the right exit gate
##    (hero.col + hero.length == grid_w on exit_row) with a clear path. That single slide
##    triggers the celebratory drive-out through the gate and counts as the final move (+1).
##    Both the exact BFS solver and live gameplay use this identical goal predicate.

const MEDAL_NONE: String = "none"
const MEDAL_BRONZE: String = "bronze"
const MEDAL_SILVER: String = "silver"
const MEDAL_GOLD: String = "gold"

const MAX_BOARD_SIZE: int = 7
const MIN_BOARD_SIZE: int = 6
const MAX_PACKED_VEHICLES: int = 20  # 20 * 3 bits = 60 bits < signed 63-bit int!


static func compute_silver_threshold(optimal_moves: int) -> int:
	## Phase F official formula: optimal + max(2, ceil(optimal * 0.25))
	var opt: int = maxi(1, optimal_moves)
	var margin: int = maxi(2, int(ceil(float(opt) * 0.25)))
	return opt + margin


static func compute_medal(moves_used: int, optimal_moves: int, custom_silver: int = -1) -> String:
	## Pure deterministic medal evaluation for a completed puzzle.
	var opt: int = maxi(1, optimal_moves)
	var silver_max: int = custom_silver if custom_silver >= opt else compute_silver_threshold(opt)
	if moves_used <= opt:
		return MEDAL_GOLD
	if moves_used <= silver_max:
		return MEDAL_SILVER
	return MEDAL_BRONZE


static func medal_rank(medal: String) -> int:
	match medal:
		MEDAL_GOLD:
			return 3
		MEDAL_SILVER:
			return 2
		MEDAL_BRONZE:
			return 1
		_:
			return 0


static func best_medal(a: String, b: String) -> String:
	## Guarantees a lower medal on replay NEVER overwrites a superior earned medal.
	return a if medal_rank(a) >= medal_rank(b) else b


static func medal_label_es(medal: String) -> String:
	match medal:
		MEDAL_GOLD:
			return "Medalla de Oro"
		MEDAL_SILVER:
			return "Medalla de Plata"
		MEDAL_BRONZE:
			return "Medalla de Bronce"
		_:
			return "Sin medalla"


static func medal_color(medal: String) -> Color:
	match medal:
		MEDAL_GOLD:
			return Color("#FFD54A")
		MEDAL_SILVER:
			return Color("#DCE6F2")
		MEDAL_BRONZE:
			return Color("#E09458")
		_:
			return Color("#8B7E74")


static func classify_difficulty_tier(optimal_moves: int, chapter: int, grid_size: int) -> String:
	if optimal_moves <= 5 and chapter <= 1:
		return "Introductorio"
	if optimal_moves <= 9:
		return "Relajante"
	if optimal_moves <= 15:
		return "Estratégico"
	if optimal_moves <= 22 or (grid_size <= 6 and optimal_moves <= 24):
		return "Desafiante"
	return "Maestro"
