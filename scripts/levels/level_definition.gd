class_name LevelDefinition
extends Resource

## Data-driven level resource contract (decoupled from engine logic).
## Populated with full campaign & solver metadata in M4/M7.

@export var level_id: String = "m0_sample"
@export var display_name: String = "M0 Pastel Sundae"
@export var sim_width: int = 128
@export var sim_height: int = 128
@export var station_slots: int = 5
@export var rng_seed: int = 2026001
@export var artwork_key: String = "pastel_sundae"
@export var vehicle_entries: Array[Dictionary] = []
