class_name ExperienceManager
extends RefCounted

## Cozy Sand — Camila's 50-Level Ethical Progression & XP Curve (M8 Phase B).
## 100% offline, zero pay-to-win, zero daily pressure, zero excessive grinding.
## Early levels unlock swiftly during Cherry Beach; completing the 100-level campaign +
## natural milestones reaches ~Level 37-41, and Mastery/Replay/Collection goals reach Level 50!

const MAX_LEVEL: int = 65  # Extended cleanly from 50 -> 65 in M9 while keeping L1..L50 100% identical!

# Balanced, transparent XP rewards — Arcade (M8, unchanged!)
const XP_LEVEL_FIRST_CLEAR: int = 120
const XP_LEVEL_HARD_BONUS: int = 25
const XP_LEVEL_EXPERT_BONUS: int = 55
const XP_LEVEL_REPLAY: int = 45
const XP_DESTINATION_COMPLETE: int = 350
const XP_POSTCARD_UNLOCK: int = 200
const XP_SKILL_CLEAN_CLEAR: int = 40      # Zero blocked taps
const XP_SKILL_FOUR_BAYS: int = 45        # Peak station usage <= 4 bays
const XP_SKILL_STREAK_BONUS: int = 30     # 3+ consecutive wins

# Balanced, transparent XP rewards — Garage Challenge (M9 Phase J.1, anti-farm capped!)
const XP_GARAGE_FIRST_CLEAR: int = 110
const XP_GARAGE_FIRST_SILVER: int = 40
const XP_GARAGE_FIRST_GOLD: int = 65
const XP_GARAGE_RECORD_BEAT: int = 25
const XP_GARAGE_CHAPTER_COMPLETE: int = 300

static var _cum_xp_table: PackedInt32Array = PackedInt32Array()


static func _ensure_table() -> void:
	if _cum_xp_table.size() == MAX_LEVEL + 1:
		return
	_cum_xp_table = PackedInt32Array()
	_cum_xp_table.resize(MAX_LEVEL + 1)
	_cum_xp_table[0] = 0
	_cum_xp_table[1] = 0
	var acc: int = 0
	for lvl: int in range(1, MAX_LEVEL):
		acc += get_xp_for_step(lvl)
		_cum_xp_table[lvl + 1] = acc


static func get_xp_for_step(from_level: int) -> int:
	## XP needed to advance from `from_level` to `from_level + 1`.
	## Gentle onboarding (L1->L2 = 160 XP) scaling smoothly to L49->L50 (~1,890 XP; total ~47,100 XP).
	## Completing the 100-level campaign reaches ~Level 46, leaving ~25-32 cozy replay/mastery matches for L50!
	var k: int = clampi(from_level, 1, MAX_LEVEL - 1) - 1
	var step_xp: int = int(round(160.0 + float(k) * 24.0 + pow(float(k), 1.46) * 2.0))
	return int(round(float(step_xp) / 10.0)) * 10


static func get_cumulative_xp_for_level(level: int) -> int:
	_ensure_table()
	return _cum_xp_table[clampi(level, 1, MAX_LEVEL)]


static func get_max_total_xp() -> int:
	return get_cumulative_xp_for_level(MAX_LEVEL)


static func compute_level_for_xp(total_xp: int) -> int:
	_ensure_table()
	var xp: int = maxi(0, total_xp)
	var lo: int = 1
	var hi: int = MAX_LEVEL
	while lo < hi:
		var mid: int = (lo + hi + 1) >> 1
		if _cum_xp_table[mid] <= xp:
			lo = mid
		else:
			hi = mid - 1
	return lo


static func get_progress_snapshot(total_xp: int) -> Dictionary:
	## Returns structured level progress for Profile UI & ceremonies.
	var xp: int = maxi(0, total_xp)
	var lvl: int = compute_level_for_xp(xp)
	var cur_floor: int = get_cumulative_xp_for_level(lvl)
	var is_max: bool = (lvl >= MAX_LEVEL)
	var next_floor: int = cur_floor if is_max else get_cumulative_xp_for_level(lvl + 1)
	var span: int = maxi(1, next_floor - cur_floor)
	var into: int = 0 if is_max else clampi(xp - cur_floor, 0, span)
	var ratio: float = 1.0 if is_max else clampf(float(into) / float(span), 0.0, 1.0)
	return {
		"total_xp": xp,
		"level": lvl,
		"max_level": MAX_LEVEL,
		"is_max": is_max,
		"xp_in_level": into,
		"xp_for_next": 0 if is_max else span,
		"progress_ratio": ratio,
		"rank_label": get_rank_label(lvl),
	}


static func get_rank_label(level: int) -> String:
	if level >= 65:
		return "La Gran Viajera de los Dos Mundos"
	if level >= 58:
		return "Maestra de los Dos Caminos"
	if level >= 50:
		return "Leyenda de los 10 Horizontes"
	if level >= 40:
		return "Maestra Viajera"
	if level >= 30:
		return "Artesana de la Arena"
	if level >= 20:
		return "Cronista de Recuerdos"
	if level >= 10:
		return "Exploradora Serena"
	if level >= 5:
		return "Viajera Entusiasta"
	return "Recién Llegada"


static func get_milestone_rewards() -> Dictionary:
	## Special cosmetic & title milestone unlocks granted at key XP levels!
	return {
		3:  ["trail_bubbles"],
		5:  ["title_beach_dreamer", "veh_picnic"],
		8:  ["cel_bubbles"],
		10: ["title_sand_artisan", "frame_camila_cherries"],
		12: ["trail_leaves"],
		15: ["veh_vintage", "cel_leaves"],
		18: ["trail_petals"],
		20: ["title_master_planner", "veh_garden"],
		22: ["cel_petals"],
		25: ["veh_bakery", "trail_snowflakes"],
		28: ["cel_snowflakes"],
		30: ["title_memory_collector", "veh_starlight"],
		33: ["trail_fireflies"],
		36: ["cel_fireflies"],
		40: ["veh_golden", "trail_stars"],
		44: ["cel_stars"],
		47: ["trail_gold_sparkles", "cel_gold_sparkles"],
		50: ["title_camila_legend", "veh_camila_edition"],
	}


static func get_level_table() -> Array[Dictionary]:
	_ensure_table()
	var milestones: Dictionary = get_milestone_rewards()
	var rows: Array[Dictionary] = []
	for lvl: int in range(1, MAX_LEVEL + 1):
		rows.append({
			"level": lvl,
			"cumulative_xp": _cum_xp_table[lvl],
			"step_xp": 0 if lvl == MAX_LEVEL else get_xp_for_step(lvl),
			"rank": get_rank_label(lvl),
			"milestone_rewards": milestones.get(lvl, []),
		})
	return rows
