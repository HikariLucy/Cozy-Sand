extends Node

## M1 36-second real demonstration video script for Godot Movie Maker (--write-movie).
## Demonstrates:
## - All 3 original particle artworks (Cupcake Pastel, Flor con Hojas, Gatito Dormido)
## - Slow (0.45x), Normal (1.0x), and Fast (1.85x) speed presets
## - Selective color collection (waiting -> collecting -> full) with visible grain streams
## - Hideable HUD toggle showing live M1 GPU & dirty-chunk diagnostics.

var _gp: GranularPlayground = null
var _frame: int = 0


func _ready() -> void:
	var packed: PackedScene = load("res://scenes/playground/granular_playground.tscn")
	_gp = packed.instantiate()
	add_child(_gp)
	_gp.set_hud_visible(false)
	_gp.load_artwork(SandArtworkGenerator.ARTWORK_CUPCAKE)
	_gp.apply_speed_preset(1) # Normal


func _process(_delta: float) -> void:
	_frame += 1
	# 0..36s @ 20 FPS = 720 frames
	match _frame:
		20:
			# Start Cupcake selective collection: Mint + Peach (Normal speed)
			_gp.set_collector_active(0, true)
			_gp.set_collector_active(1, true)
		90:
			# Activate Strawberry (buried -> visibly WAITING_FOR_COLOR) & switch to Slow preset
			_gp.set_collector_active(3, true)
			_gp.apply_speed_preset(0) # Lenta (0.45x)
		180:
			# Return to Normal and activate Lemon
			_gp.apply_speed_preset(1) # Normal (1.0x)
			_gp.set_collector_active(2, true)
		260:
			# Switch to Fast preset & show HUD so live M1 GPU diagnostics are visible
			_gp.apply_speed_preset(2) # Rápida (1.85x)
			_gp.set_hud_visible(true)
		370:
			# Activate Lavender too as Cupcake drains rapidly
			_gp.set_collector_active(4, true)
		430:
			# Switch to Flor con Hojas (Normal speed, HUD hidden for clean view)
			_gp.set_hud_visible(false)
			_gp.load_artwork(SandArtworkGenerator.ARTWORK_FLOWER)
			_gp.apply_speed_preset(1)
		455:
			_gp.set_collector_active(0, true) # Peach
			_gp.set_collector_active(1, true) # Mint
		515:
			_gp.set_collector_active(2, true) # Sky
			_gp.set_collector_active(3, true) # Strawberry
		580:
			# Switch to Gatito Dormido with HUD visible
			_gp.load_artwork(SandArtworkGenerator.ARTWORK_KITTY)
			_gp.set_hud_visible(true)
			_gp.apply_speed_preset(1)
		605:
			_gp.set_collector_active(0, true) # Mint
			_gp.set_collector_active(1, true) # Sky
		655:
			_gp.set_collector_active(2, true) # Peach
			_gp.apply_speed_preset(2) # Rápida
