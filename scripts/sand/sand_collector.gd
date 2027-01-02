class_name SandCollector
extends RefCounted

## Decoupled logical contract for selective color sand extraction (M1.4).
## Designed to be driven by vehicles in the 5-slot station in M3, and by test collectors in M1.5.

enum CollectorState {
	INACTIVE = 0,
	WAITING_FOR_COLOR = 1,
	COLLECTING = 2,
	FULL = 3,
}

var collector_id: String = "collector_0"
var color_id: int = AppConfig.COLOR_STRAWBERRY
var max_capacity: int = 1200
var collected_count: int = 0
var max_flow_per_tick: int = 10

# Physical extraction nozzle region in simulation grid coordinates
var region_x_start: int = 2
var region_x_end: int = 125
var region_y: int = 125
var preferred_x: int = 64

var active: bool = false
var state: CollectorState = CollectorState.INACTIVE
var tap_order: int = 0

# Per-tick extracted coordinates (strictly for visual stream particles; capacity already consumed once)
var last_extracted_positions: Array[Vector2i] = []
var last_extracted_count: int = 0


func _init(
	p_id: String = "collector_0",
	p_color_id: int = AppConfig.COLOR_STRAWBERRY,
	p_capacity: int = 1200,
	p_max_flow: int = 10,
	p_x_start: int = 2,
	p_x_end: int = 125,
	p_y: int = 125,
	p_preferred_x: int = -1
) -> void:
	collector_id = p_id
	color_id = p_color_id
	max_capacity = maxi(1, p_capacity)
	max_flow_per_tick = maxi(1, p_max_flow)
	set_region(p_x_start, p_x_end, p_y, p_preferred_x)


func set_region(p_x_start: int, p_x_end: int, p_y: int, p_preferred_x: int = -1) -> void:
	region_x_start = mini(p_x_start, p_x_end)
	region_x_end = maxi(p_x_start, p_x_end)
	region_y = maxi(0, p_y)
	if p_preferred_x >= 0:
		preferred_x = clampi(p_preferred_x, region_x_start, region_x_end)
	else:
		preferred_x = (region_x_start + region_x_end) >> 1


func get_remaining_capacity() -> int:
	return maxi(0, max_capacity - collected_count)


func is_full() -> bool:
	return collected_count >= max_capacity


func get_fill_ratio() -> float:
	if max_capacity <= 0:
		return 1.0
	return clampf(float(collected_count) / float(max_capacity), 0.0, 1.0)


func reset() -> void:
	collected_count = 0
	active = false
	state = CollectorState.INACTIVE
	last_extracted_positions.clear()
	last_extracted_count = 0


func get_state_label() -> String:
	match state:
		CollectorState.INACTIVE:
			return "Inactivo"
		CollectorState.WAITING_FOR_COLOR:
			return "Esperando"
		CollectorState.COLLECTING:
			return "Recolectando"
		CollectorState.FULL:
			return "Lleno"
		_:
			return "-"
