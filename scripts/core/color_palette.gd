class_name SandColorPalette
extends RefCounted

## Single Source of Truth for all functional sand & vehicle colors in Cozy Sand (M3.2).
## Every logical color ID (1..6, 100% compatible with M0/M1/M2 levels and saves) defines:
## - sand_color: exact unlit 2D granular color rendered by SandRenderer / sand_render.gdshader.
## - vehicle_body_color: lighting-compensated 3D side/body albedo under gl_compatibility + FILMIC.
## - vehicle_roof_color: deeper lighting-compensated 3D roof albedo (counteracts direct top-down sun washout).
## - cargo_color: calibrated 3D sand cargo mound albedo matching the 2D sand frame.
## - stream_color: crisp 2D cascading sand droplet color.
## - ui_accent_color: station bay indicator & progress fill color.
## - display_name: readable Spanish name.
## Also caches reusable StandardMaterial3D instances per color/role to reduce GPU material switches.

const COLOR_EMPTY: int = 0
const COLOR_STRAWBERRY: int = 1
const COLOR_SKY: int = 2
const COLOR_LEMON: int = 3
const COLOR_MINT: int = 4
const COLOR_LAVENDER: int = 5
const COLOR_PEACH: int = 6
const CELL_SOLID: int = 255

# Legacy M2 palette preserved strictly for Before/After M3.2 calibration comparison
const LEGACY_M2_PALETTE: Dictionary = {
	1: Color("#F25C7D"),
	2: Color("#38BDF2"),
	3: Color("#FFD247"),
	4: Color("#32C79A"),
	5: Color("#B574EB"),
	6: Color("#FF8F5A"),
}

static var _specs: Dictionary = {}
static var _mat_cache: Dictionary = {}


static func _ensure_init() -> void:
	if not _specs.is_empty():
		return
	_specs = {
		COLOR_EMPTY: {
			"id": COLOR_EMPTY,
			"name": "Vacío",
			"sand": Color("#FFF9ED"),
			"body": Color("#FFF9ED"),
			"roof": Color("#FFF9ED"),
			"cargo": Color("#FFF9ED"),
			"stream": Color("#FFF9ED"),
			"ui": Color("#E3C28D"),
		},
		COLOR_STRAWBERRY: {
			"id": COLOR_STRAWBERRY,
			"name": "Fresa",
			"sand": Color("#EB4368"),
			"body": Color("#C22449"),
			"roof": Color("#AF1C3F"),
			"cargo": Color("#CF2D53"),
			"stream": Color("#EB4368"),
			"ui": Color("#EB4368"),
		},
		COLOR_SKY: {
			"id": COLOR_SKY,
			"name": "Azul Cielo",
			"sand": Color("#2297E6"),
			"body": Color("#116DBB"),
			"roof": Color("#0D5DA6"),
			"cargo": Color("#177BD0"),
			"stream": Color("#2297E6"),
			"ui": Color("#2297E6"),
		},
		COLOR_LEMON: {
			"id": COLOR_LEMON,
			"name": "Amarillo Limón",
			"sand": Color("#F7D417"),
			"body": Color("#D4AB02"),
			"roof": Color("#C29A00"),
			"cargo": Color("#DFB608"),
			"stream": Color("#F7D417"),
			"ui": Color("#F2C400"),
		},
		COLOR_MINT: {
			"id": COLOR_MINT,
			"name": "Verde Menta",
			"sand": Color("#1CB872"),
			"body": Color("#0E8A50"),
			"roof": Color("#0A7944"),
			"cargo": Color("#139B5C"),
			"stream": Color("#1CB872"),
			"ui": Color("#1CB872"),
		},
		COLOR_LAVENDER: {
			"id": COLOR_LAVENDER,
			"name": "Morado Lavanda",
			"sand": Color("#9A52E8"),
			"body": Color("#702DC2"),
			"roof": Color("#6022AE"),
			"cargo": Color("#7D3AD1"),
			"stream": Color("#9A52E8"),
			"ui": Color("#9A52E8"),
		},
		COLOR_PEACH: {
			"id": COLOR_PEACH,
			"name": "Naranja",
			"sand": Color("#F56C18"),
			"body": Color("#CC4705"),
			"roof": Color("#B83B02"),
			"cargo": Color("#DA510A"),
			"stream": Color("#F56C18"),
			"ui": Color("#F56C18"),
		},
		CELL_SOLID: {
			"id": CELL_SOLID,
			"name": "Sólido",
			"sand": Color("#B5804B"),
			"body": Color("#B5804B"),
			"roof": Color("#B5804B"),
			"cargo": Color("#B5804B"),
			"stream": Color("#B5804B"),
			"ui": Color("#B5804B"),
		},
	}


static func get_functional_ids() -> Array[int]:
	return [
		COLOR_STRAWBERRY,
		COLOR_SKY,
		COLOR_LEMON,
		COLOR_MINT,
		COLOR_LAVENDER,
		COLOR_PEACH,
	]


static func get_spec(color_id: int) -> Dictionary:
	_ensure_init()
	if _specs.has(color_id):
		return _specs[color_id]
	return _specs[COLOR_EMPTY]


static func get_sand_palette() -> Dictionary:
	_ensure_init()
	var out: Dictionary = {}
	for k: Variant in _specs.keys():
		out[int(k)] = _specs[k]["sand"]
	return out


static func get_sand_color(color_id: int) -> Color:
	return get_spec(color_id)["sand"]


static func get_vehicle_body_color(color_id: int) -> Color:
	return get_spec(color_id)["body"]


static func get_vehicle_roof_color(color_id: int) -> Color:
	return get_spec(color_id)["roof"]


static func get_cargo_color(color_id: int) -> Color:
	return get_spec(color_id)["cargo"]


static func get_stream_color(color_id: int) -> Color:
	return get_spec(color_id)["stream"]


static func get_ui_accent_color(color_id: int) -> Color:
	return get_spec(color_id)["ui"]


static func get_display_name(color_id: int) -> String:
	return str(get_spec(color_id)["name"])


static func get_cached_vehicle_material(color_id: int, role: String) -> StandardMaterial3D:
	## Returns shared StandardMaterial3D for vehicle body/roof/cargo to reuse materials across 30+ vehicles.
	var key: String = "%d_%s" % [color_id, role]
	if _mat_cache.has(key):
		return _mat_cache[key]

	var mat: StandardMaterial3D = StandardMaterial3D.new()
	match role:
		"body":
			mat.albedo_color = get_vehicle_body_color(color_id)
			mat.roughness = 0.56
			mat.metallic = 0.02
		"roof":
			mat.albedo_color = get_vehicle_roof_color(color_id)
			mat.roughness = 0.62
			mat.metallic = 0.0
		"cargo":
			mat.albedo_color = get_cargo_color(color_id)
			mat.roughness = 0.90
			mat.metallic = 0.0
			mat.emission_enabled = true
			mat.emission = get_cargo_color(color_id)
			mat.emission_energy_multiplier = 0.04
		_:
			mat.albedo_color = get_sand_color(color_id)
			mat.roughness = 0.55

	_mat_cache[key] = mat
	return mat


static func get_cached_shared_material(role: String) -> StandardMaterial3D:
	var key: String = "shared_%s" % role
	if _mat_cache.has(key):
		return _mat_cache[key]
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	match role:
		"trim":
			mat.albedo_color = Color("#EDE6D8")
			mat.roughness = 0.52
		"bumper":
			mat.albedo_color = Color("#DED4C2")
			mat.roughness = 0.58
			mat.metallic = 0.04
		"glass":
			mat.albedo_color = Color("#243E54")
			mat.roughness = 0.18
			mat.metallic = 0.16
		"wheel":
			mat.albedo_color = Color("#2B221D")
			mat.roughness = 0.85
		"hub":
			mat.albedo_color = Color("#EAE2D4")
			mat.roughness = 0.48
		"headlight":
			mat.albedo_color = Color("#FFF0A6")
			mat.roughness = 0.22
			mat.emission_enabled = true
			mat.emission = Color("#FFE073")
			mat.emission_energy_multiplier = 0.30
		"taillight":
			mat.albedo_color = Color("#D62839")
			mat.roughness = 0.28
		"arrow":
			mat.albedo_color = Color("#F5F5F5")
			mat.roughness = 0.45
		"arrow_outline":
			mat.albedo_color = Color("#2E1E14")
			mat.roughness = 0.72
		"tray":
			mat.albedo_color = Color("#6B4626")
			mat.roughness = 0.85
		_:
			mat.albedo_color = Color("#CCCCCC")
	_mat_cache[key] = mat
	return mat
