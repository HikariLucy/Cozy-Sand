class_name LevelCatalog
extends RefCounted

## Five original, hand-crafted, solver-verified Cozy Sand Summer levels (M2).
## Each level features:
## - Original sand artwork (96x96 = ~8,100-8,500 fine simulated grains).
## - Irregular multi-orientation 3D parking layout (Small Cars, Minibuses, Long Buses; up to 8 orientations).
## - Exact capacity calibration matching artwork grain counts per color (0 leftover grains, 0 artificial deletion).
## - Recorded verified winning sequence + genuine strategic defeat sequence for auditability.

const SIM_GRID_SIZE: int = 96
const LEVEL_COUNT: int = 5


static func get_level_summaries() -> Array[Dictionary]:
	return [
		{
			"index": 1,
			"id": "level_01_summer_strawberry",
			"name": "Fresa de Verano",
			"subtitle": "Introducción • 10 vehículos",
			"artwork_key": SandArtworkGenerator.ARTWORK_SUMMER_STRAWBERRY,
			"seed": 2026401,
		},
		{
			"index": 2,
			"id": "level_02_rainbow_icecream",
			"name": "Helado Arcoíris",
			"subtitle": "Bloqueos básicos • 14 vehículos",
			"artwork_key": SandArtworkGenerator.ARTWORK_RAINBOW_ICECREAM,
			"seed": 2026402,
		},
		{
			"index": 3,
			"id": "level_03_beach_kitty",
			"name": "Gatito Playero",
			"subtitle": "Rutas diagonales • 18 vehículos",
			"artwork_key": SandArtworkGenerator.ARTWORK_BEACH_KITTY,
			"seed": 2026403,
		},
		{
			"index": 4,
			"id": "level_04_sandcastle",
			"name": "Castillo de Arena",
			"subtitle": "8 orientaciones • 24 vehículos",
			"artwork_key": SandArtworkGenerator.ARTWORK_SANDCASTLE,
			"seed": 2026404,
		},
		{
			"index": 5,
			"id": "level_05_camilas_cherries",
			"name": "Cerezas de Camila",
			"subtitle": "Desafío estratégico • 30 vehículos",
			"artwork_key": SandArtworkGenerator.ARTWORK_CAMILAS_CHERRIES,
			"seed": 2026405,
		},
	]


static func build_level(level_number: int) -> Dictionary:
	var idx: int = clampi(level_number, 1, LEVEL_COUNT)
	var summaries: Array[Dictionary] = get_level_summaries()
	var meta: Dictionary = summaries[idx - 1]

	var raw_specs: Array[Dictionary] = []
	var solution: Array[String] = []
	var defeat_trap: Array[String] = []

	var built: Dictionary = {}
	match idx:
		1:
			built = _level_1_data()
		2:
			built = _level_2_data()
		3:
			built = _level_3_data()
		4:
			built = _level_4_data()
		5:
			built = _level_5_data()

	raw_specs.assign(built["vehicles"])
	solution.assign(built["solution"])
	defeat_trap.assign(built["defeat_trap"])

	# Measure exact artwork grain counts per color and calibrate vehicle capacities exactly!
	var temp_sim: SandSimulation = SandSimulation.new(SIM_GRID_SIZE, SIM_GRID_SIZE, int(meta["seed"]))
	SandArtworkGenerator.populate_by_key(temp_sim, str(meta["artwork_key"]), int(meta["seed"]))
	_calibrate_exact_capacities(raw_specs, temp_sim)

	return {
		"level_index": idx,
		"level_id": str(meta["id"]),
		"display_name": str(meta["name"]),
		"subtitle": str(meta["subtitle"]),
		"artwork_key": str(meta["artwork_key"]),
		"rng_seed": int(meta["seed"]),
		"sim_width": SIM_GRID_SIZE,
		"sim_height": SIM_GRID_SIZE,
		"vehicles": raw_specs,
		"solution_sequence": solution,
		"defeat_sequence": defeat_trap,
	}


static func _calibrate_exact_capacities(vehicles: Array[Dictionary], sim: SandSimulation) -> void:
	## Distributes exact grain counts per color across the level's vehicles of that color,
	## weighted by vehicle class (Small Car < Minibus < Long Bus), with zero leftover grains.
	for cid: int in range(1, 7):
		var target_grains: int = sim.count_color_exact(cid)
		var group: Array[Dictionary] = []
		var weight_sum: float = 0.0
		for v: Dictionary in vehicles:
			if int(v["color"]) == cid:
				group.append(v)
				var tmp: VehicleSpec = VehicleSpec.new("w", int(v["type"]) as VehicleSpec.VehicleType)
				weight_sum += tmp.get_capacity_weight()
		if group.is_empty():
			continue
		if target_grains <= 0:
			for v: Dictionary in group:
				v["capacity"] = 50
			continue

		var assigned_sum: int = 0
		for i: int in range(group.size()):
			var v: Dictionary = group[i]
			if i == group.size() - 1:
				v["capacity"] = maxi(1, target_grains - assigned_sum)
			else:
				var tmp: VehicleSpec = VehicleSpec.new("w", int(v["type"]) as VehicleSpec.VehicleType)
				var share: int = maxi(1, int(round(float(target_grains) * (tmp.get_capacity_weight() / weight_sum))))
				var max_allowed: int = target_grains - assigned_sum - (group.size() - 1 - i)
				share = clampi(share, 1, maxi(1, max_allowed))
				v["capacity"] = share
				assigned_sum += share


static func _v(id: String, t: VehicleSpec.VehicleType, c: int, x: float, z: float, d_key: String) -> Dictionary:
	return {
		"id": id,
		"type": int(t),
		"color": c,
		"pos": Vector2(x, z),
		"dir": VehicleSpec.dir_from_key(d_key),
		"dir_key": d_key,
	}


static func _level_1_data() -> Dictionary:
	## Level 1 — Fresa de Verano (10 vehicles): gentle introduction, cardinal blocks, bottom Lemon/Peach first.
	var C := VehicleSpec.VehicleType.SMALL_CAR
	var M := VehicleSpec.VehicleType.MINIBUS
	var B := VehicleSpec.VehicleType.LONG_BUS
	var vehicles: Array[Dictionary] = [
		# Band 0 (z = -2.2): horizontal buses/minibuses (z in [-2.8, -1.6])
		_v("v1_lem_bus", B, AppConfig.COLOR_LEMON, -2.18, -2.2, "W"),
		_v("v2_pch_mini", M, AppConfig.COLOR_PEACH, 2.2, -2.2, "E"),
		# Band 1 (z = 0.2): vertical & outer cars/minibuses (z in [-1.16, 1.56])
		_v("v3_sky_car", C, AppConfig.COLOR_SKY, -4.2, 0.2, "W"),               # Free West (buried!)
		_v("v4_str_mini", M, AppConfig.COLOR_STRAWBERRY, -1.8, 0.2, "N"),      # Blocked by v1_lem_bus!
		_v("v5_sky_mini", M, AppConfig.COLOR_SKY, 0.4, 0.2, "N"),              # Free North (buried!)
		_v("v6_str_bus", B, AppConfig.COLOR_STRAWBERRY, 2.9, 0.7, "S"),        # Free South (buried! z in [-1.16, 2.56])
		# Band 2 (z = 3.2): lower cars & horizontal bus (z >= 2.2)
		_v("v7_mnt_car", C, AppConfig.COLOR_MINT, -4.1, 3.0, "S"),             # Free South (buried!)
		_v("v8_mnt_car2", C, AppConfig.COLOR_MINT, -1.9, 3.0, "S"),            # Free South (buried!)
		_v("v9_lem_car", C, AppConfig.COLOR_LEMON, 0.4, 3.0, "N"),             # Blocked by v5_sky_mini!
		_v("v10_sky_bus", B, AppConfig.COLOR_SKY, -0.5, 4.9, "E"),             # Free East after v6 or bottom lane (z in [4.3, 5.5])
	]
	return {
		"vehicles": vehicles,
		"solution": [
			"v1_lem_bus", "v2_pch_mini", "v10_sky_bus", "v4_str_mini", "v7_mnt_car",
			"v6_str_bus", "v5_sky_mini", "v9_lem_car", "v8_mnt_car2", "v3_sky_car"
		],
		"defeat_trap": ["v2_pch_mini", "v3_sky_car", "v5_sky_mini", "v6_str_bus", "v7_mnt_car"],
	}


static func _level_2_data() -> Dictionary:
	## Level 2 — Helado Arcoíris (14 vehicles): interlocking buses, minibuses & cars (Mint/Lemon/Peach at bottom).
	var C := VehicleSpec.VehicleType.SMALL_CAR
	var M := VehicleSpec.VehicleType.MINIBUS
	var B := VehicleSpec.VehicleType.LONG_BUS
	var vehicles: Array[Dictionary] = [
		# Band 0 (z = -2.2): horizontal top blockers (z in [-2.8, -1.6])
		_v("l2_mnt_bus", B, AppConfig.COLOR_MINT, -2.1, -2.2, "W"),
		_v("l2_lem_mini", M, AppConfig.COLOR_LEMON, 2.2, -2.2, "E"),
		# Band 1 (z = 0.2): mid-upper row (z in [-1.16, 1.56])
		_v("l2_pch_mini", M, AppConfig.COLOR_PEACH, -4.6, 0.2, "N"),           # Free North (x=-4.6 left of bus=-3.96)
		_v("l2_sky_bus", B, AppConfig.COLOR_SKY, -0.8, 0.0, "E"),              # Blocked by l2_str_car1! (x in [-2.66, 1.06], z in [-0.6, 0.6])
		_v("l2_str_car1", C, AppConfig.COLOR_STRAWBERRY, 3.0, 0.0, "E"),       # Free East (buried! x in [2.09, 3.91])
		# Band 2 (z = 2.1): mid-lower row (z in [0.9, 3.4])
		_v("l2_mnt_car", C, AppConfig.COLOR_MINT, -4.4, 2.5, "W"),             # Free West
		_v("l2_lem_car", C, AppConfig.COLOR_LEMON, -2.1, 2.1, "N"),            # Blocked by l2_sky_bus! (z in [1.19, 3.01])
		_v("l2_pch_bus", B, AppConfig.COLOR_PEACH, 1.0, 2.1, "W"),             # Blocked by l2_lem_car! (x in [-0.86, 2.86], z in [1.5, 2.7])
		_v("l2_str_mini2", M, AppConfig.COLOR_STRAWBERRY, 4.4, 2.2, "S"),      # Free South (buried! z in [0.84, 3.56])
		# Band 3 (z = 4.6): vertical & south cars (z in [3.24, 5.96])
		_v("l2_sky_car2", C, AppConfig.COLOR_SKY, -4.4, 4.7, "S"),             # Free South (buried!)
		_v("l2_sky_mini", M, AppConfig.COLOR_SKY, -2.1, 4.7, "N"),             # Blocked by l2_lem_car!
		_v("l2_str_mini", M, AppConfig.COLOR_STRAWBERRY, 0.2, 4.7, "S"),       # Free South (buried!)
		_v("l2_pch_car2", C, AppConfig.COLOR_PEACH, 2.4, 4.7, "S"),            # Free South (buried!)
		# Band 4 (z = 6.9): bottom horizontal bus (z in [6.3, 7.5])
		_v("l2_lem_bus2", B, AppConfig.COLOR_LEMON, -0.5, 6.9, "W"),           # Free West!
	]
	return {
		"vehicles": vehicles,
		"solution": [
			"l2_mnt_bus", "l2_lem_bus2", "l2_str_car1", "l2_sky_car2",
			"l2_pch_car2", "l2_pch_mini", "l2_mnt_car", "l2_sky_bus",
			"l2_lem_car", "l2_pch_bus", "l2_lem_mini", "l2_str_mini",
			"l2_sky_mini", "l2_str_mini2"
		],
		"defeat_trap": ["l2_lem_mini", "l2_pch_mini", "l2_str_car1", "l2_str_mini2", "l2_sky_car2"],
	}


static func _level_3_data() -> Dictionary:
	## Level 3 — Gatito Playero (18 vehicles): introduces diagonal orientations (NE/NW/SE/SW) & color layers!
	## Bottom colors: Peach (beach sand) -> Mint/Lemon (towel) -> Sky/Strawberry/Lavender.
	var C := VehicleSpec.VehicleType.SMALL_CAR
	var M := VehicleSpec.VehicleType.MINIBUS
	var B := VehicleSpec.VehicleType.LONG_BUS
	var vehicles: Array[Dictionary] = [
		# Band 0 (z = -2.2): top horizontal blockers (z in [-2.8, -1.6])
		_v("l3_pch_bus1", B, AppConfig.COLOR_PEACH, -2.4, -2.2, "W"),
		_v("l3_pch_mini2", M, AppConfig.COLOR_PEACH, 2.3, -2.2, "E"),
		# Band 1 (z = 0.2): diagonals + vertical minibuses (z in [-1.16, 1.56])
		_v("l3_mnt_car1", C, AppConfig.COLOR_MINT, -5.0, 0.2, "NW"),           # Diagonal NW (free!)
		_v("l3_sky_mini1", M, AppConfig.COLOR_SKY, -2.4, 0.2, "N"),            # Blocked by l3_pch_bus1!
		_v("l3_pch_car3", C, AppConfig.COLOR_PEACH, 0.0, 0.0, "N"),            # Free North!
		_v("l3_mnt_mini2", M, AppConfig.COLOR_MINT, 2.2, 0.2, "N"),            # Blocked by l3_pch_mini2!
		_v("l3_lem_car1", C, AppConfig.COLOR_LEMON, 4.9, 0.2, "NE"),           # Diagonal NE (free!)
		# Band 2 (z = 2.6): horizontal middle bus & flanked cars (z in [2.0, 3.2])
		_v("l3_str_car1", C, AppConfig.COLOR_STRAWBERRY, -4.6, 2.6, "W"),      # Free West (buried!)
		_v("l3_sky_bus2", B, AppConfig.COLOR_SKY, -0.4, 2.6, "W"),             # Blocked by l3_str_car1!
		_v("l3_sky_car1", C, AppConfig.COLOR_SKY, 4.4, 2.6, "E"),              # Free East (buried!)
		# Band 3 (z = 5.0): diagonal SE/SW & inner verticals (z in [3.63, 6.37])
		_v("l3_lem_mini2", M, AppConfig.COLOR_LEMON, -4.6, 5.1, "SW"),         # Diagonal SW (free!)
		_v("l3_pch_car4", C, AppConfig.COLOR_PEACH, -1.8, 4.9, "N"),           # Blocked by l3_sky_bus2!
		_v("l3_mnt_car3", C, AppConfig.COLOR_MINT, 0.4, 4.9, "N"),             # Blocked by l3_sky_bus2!
		_v("l3_str_mini2", M, AppConfig.COLOR_STRAWBERRY, 2.8, 5.1, "SE"),     # Diagonal SE (free, buried!)
		_v("l3_sky_mini3", M, AppConfig.COLOR_SKY, 5.3, 5.1, "S"),             # Free South (buried!)
		# Band 4 (z = 7.4): bottom south cars (z in [6.49, 8.31])
		_v("l3_sky_car3", C, AppConfig.COLOR_SKY, -2.0, 7.4, "S"),             # Free South (buried!)
		_v("l3_sky_car4", C, AppConfig.COLOR_SKY, 0.4, 7.4, "S"),              # Free South (buried!)
		_v("l3_str_car3", C, AppConfig.COLOR_STRAWBERRY, 2.8, 7.6, "S"),       # Free South (buried!)
	]
	return {
		"vehicles": vehicles,
		"solution": [
			"l3_pch_bus1", "l3_sky_mini3", "l3_str_car1", "l3_lem_mini2",
			"l3_mnt_car1", "l3_pch_mini2", "l3_mnt_mini2", "l3_sky_bus2",
			"l3_str_mini2", "l3_pch_car3", "l3_mnt_car3", "l3_lem_car1",
			"l3_sky_mini1", "l3_pch_car4", "l3_sky_car1", "l3_sky_car3",
			"l3_sky_car4", "l3_str_car3"
		],
		"defeat_trap": ["l3_mnt_car1", "l3_lem_car1", "l3_str_car1", "l3_sky_car1", "l3_lem_mini2"],
	}


static func _level_4_data() -> Dictionary:
	## Level 4 — Castillo de Arena (24 vehicles): combines all 8 orientations & multi-lane buses.
	## Bottom colors: Sky (waves) -> Peach (shore) -> Lemon/Lavender (castle) -> Mint/Strawberry (palms/flags).
	var C := VehicleSpec.VehicleType.SMALL_CAR
	var M := VehicleSpec.VehicleType.MINIBUS
	var B := VehicleSpec.VehicleType.LONG_BUS
	var vehicles: Array[Dictionary] = [
		# Band 0 (z = -2.2): top horizontal buses (z in [-2.8, -1.6])
		_v("l4_sky_bus1", B, AppConfig.COLOR_SKY, -2.6, -2.2, "W"),
		_v("l4_pch_bus1", B, AppConfig.COLOR_PEACH, 2.6, -2.2, "E"),
		# Band 1 (z = 0.2): 6 vehicles including NW & NE diagonals (z in [-1.16, 1.56])
		_v("l4_sky_car1", C, AppConfig.COLOR_SKY, -5.6, 0.2, "NW"),
		_v("l4_lem_mini1", M, AppConfig.COLOR_LEMON, -3.2, 0.2, "N"),
		_v("l4_sky_mini2", M, AppConfig.COLOR_SKY, -1.1, 0.2, "N"),
		_v("l4_pch_car2", C, AppConfig.COLOR_PEACH, 1.1, 0.0, "N"),
		_v("l4_lem_car2", C, AppConfig.COLOR_LEMON, 3.4, 0.2, "NE"),
		_v("l4_mnt_car1", C, AppConfig.COLOR_MINT, 5.8, 0.2, "E"),
		# Band 2 (z = 2.6): horizontal cross-blockers (z in [2.0, 3.2])
		_v("l4_pch_mini3", M, AppConfig.COLOR_PEACH, -5.2, 2.6, "W"),
		_v("l4_lem_bus3", B, AppConfig.COLOR_LEMON, -1.0, 2.6, "W"),
		_v("l4_str_mini1", M, AppConfig.COLOR_STRAWBERRY, 3.0, 2.6, "E"),
		_v("l4_str_car1", C, AppConfig.COLOR_STRAWBERRY, 6.0, 2.6, "E"),
		# Band 3 (z = 5.1): 6 vehicles including SW & SE diagonals (z in [3.73, 6.47])
		_v("l4_mnt_car2", C, AppConfig.COLOR_MINT, -5.6, 5.1, "SW"),
		_v("l4_sky_car3", C, AppConfig.COLOR_SKY, -3.1, 4.9, "N"),
		_v("l4_mnt_mini2", M, AppConfig.COLOR_MINT, -1.0, 5.1, "N"),
		_v("l4_lem_car4", C, AppConfig.COLOR_LEMON, 1.2, 4.9, "N"),
		_v("l4_sky_mini4", M, AppConfig.COLOR_SKY, 3.6, 5.1, "SE"),
		_v("l4_str_car2", C, AppConfig.COLOR_STRAWBERRY, 6.0, 5.1, "S"),
		# Band 4 (z = 7.9): 6 south/east vehicles (z in [6.54, 9.26])
		_v("l4_mnt_car3", C, AppConfig.COLOR_MINT, -5.4, 7.9, "S"),
		_v("l4_lem_mini5", M, AppConfig.COLOR_LEMON, -3.1, 7.9, "S"),
		_v("l4_sky_car5", C, AppConfig.COLOR_SKY, -1.0, 7.9, "S"),
		_v("l4_pch_car3", C, AppConfig.COLOR_PEACH, 1.2, 7.9, "S"),
		_v("l4_pch_car4", C, AppConfig.COLOR_PEACH, 3.4, 7.9, "S"),
		_v("l4_str_car3", C, AppConfig.COLOR_STRAWBERRY, 5.8, 7.9, "E"),
	]
	return {
		"vehicles": vehicles,
		"solution": [
			"l4_sky_bus1", "l4_pch_bus1", "l4_lem_mini1", "l4_str_car1",
			"l4_mnt_car1", "l4_pch_mini3", "l4_str_mini1", "l4_sky_mini2",
			"l4_lem_bus3", "l4_pch_car4", "l4_mnt_mini2", "l4_sky_car5",
			"l4_str_car3", "l4_pch_car2", "l4_lem_mini5", "l4_sky_mini4",
			"l4_mnt_car2", "l4_pch_car3", "l4_lem_car2", "l4_str_car2",
			"l4_sky_car1", "l4_lem_car4", "l4_mnt_car3", "l4_sky_car3"
		],
		"defeat_trap": ["l4_pch_bus1", "l4_mnt_car1", "l4_pch_mini3", "l4_pch_car2", "l4_str_car1"],
	}


static func _level_5_data() -> Dictionary:
	## Level 5 — Cerezas de Camila (30 vehicles): rich strategic finale across all 8 orientations!
	## Bottom colors: Peach -> Lemon -> Strawberry / Sky -> Mint -> Lavender.
	var C := VehicleSpec.VehicleType.SMALL_CAR
	var M := VehicleSpec.VehicleType.MINIBUS
	var B := VehicleSpec.VehicleType.LONG_BUS
	var vehicles: Array[Dictionary] = [
		# Band 0 (z = -2.2): 2 top horizontal long buses (z in [-2.8, -1.6])
		_v("l5_pch_bus1", B, AppConfig.COLOR_PEACH, -2.8, -2.2, "W"),
		_v("l5_lem_bus1", B, AppConfig.COLOR_LEMON, 2.8, -2.2, "E"),
		# Band 1 (z = 0.2): 6 vehicles including NW & NE diagonals (z in [-1.16, 1.56])
		_v("l5_pch_car1", C, AppConfig.COLOR_PEACH, -6.2, 0.2, "NW"),
		_v("l5_pch_mini2", M, AppConfig.COLOR_PEACH, -3.7, 0.2, "N"),
		_v("l5_lem_car2", C, AppConfig.COLOR_LEMON, -1.4, 0.0, "N"),
		_v("l5_str_car1", C, AppConfig.COLOR_STRAWBERRY, 0.9, 0.0, "N"),
		_v("l5_lem_mini3", M, AppConfig.COLOR_LEMON, 3.2, 0.2, "N"),
		_v("l5_lem_car5", C, AppConfig.COLOR_LEMON, 5.9, 0.2, "NE"),
		# Band 2 (z = 2.6): 3 horizontal cross-blockers (z in [2.0, 3.2])
		_v("l5_str_car2", C, AppConfig.COLOR_STRAWBERRY, -5.8, 2.6, "W"),
		_v("l5_str_bus3", B, AppConfig.COLOR_STRAWBERRY, -1.6, 2.6, "W"),
		_v("l5_lem_bus2", B, AppConfig.COLOR_LEMON, 3.2, 2.6, "E"),
		# Band 3 (z = 4.9): 7 vehicles across central lot (z in [3.99, 5.81])
		_v("l5_lav_car1", C, AppConfig.COLOR_LAVENDER, -6.2, 4.9, "W"),
		_v("l5_pch_car3", C, AppConfig.COLOR_PEACH, -4.0, 4.9, "N"),
		_v("l5_lem_car4", C, AppConfig.COLOR_LEMON, -2.0, 4.9, "N"),
		_v("l5_str_car4", C, AppConfig.COLOR_STRAWBERRY, 0.0, 4.9, "N"),
		_v("l5_lav_car8", C, AppConfig.COLOR_LAVENDER, 2.0, 4.9, "N"),
		_v("l5_mnt_car1", C, AppConfig.COLOR_MINT, 4.0, 4.9, "N"),
		_v("l5_lav_car2", C, AppConfig.COLOR_LAVENDER, 6.2, 4.9, "E"),
		# Band 4 (z = 7.3): 6 vehicles including SW & SE diagonals (z in [6.28, 8.32])
		_v("l5_mnt_car2", C, AppConfig.COLOR_MINT, -6.0, 7.3, "SW"),
		_v("l5_lav_mini4", M, AppConfig.COLOR_LAVENDER, -3.1, 7.3, "W"),
		_v("l5_mnt_car3", C, AppConfig.COLOR_MINT, -0.3, 7.3, "N"),
		_v("l5_str_mini5", M, AppConfig.COLOR_STRAWBERRY, 2.2, 7.3, "E"),
		_v("l5_lav_car3", C, AppConfig.COLOR_LAVENDER, 4.9, 7.3, "SE"),
		_v("l5_lav_car4", C, AppConfig.COLOR_LAVENDER, 7.3, 7.3, "E"),
		# Band 5 (z = 9.9): 6 south vehicles (z in [8.54, 11.26])
		_v("l5_lav_car5", C, AppConfig.COLOR_LAVENDER, -5.8, 9.9, "S"),
		_v("l5_pch_car5", C, AppConfig.COLOR_PEACH, -3.5, 9.9, "S"),
		_v("l5_str_car6", C, AppConfig.COLOR_STRAWBERRY, -1.2, 9.9, "S"),
		_v("l5_mnt_car4", C, AppConfig.COLOR_MINT, 1.1, 9.9, "S"),
		_v("l5_lav_mini6", M, AppConfig.COLOR_LAVENDER, 3.4, 9.9, "S"),
		_v("l5_lav_car7", C, AppConfig.COLOR_LAVENDER, 5.7, 9.9, "S"),
	]
	return {
		"vehicles": vehicles,
		"solution": [
			"l5_pch_bus1", "l5_lem_bus1", "l5_mnt_car2", "l5_str_car2",
			"l5_lav_car7", "l5_pch_mini2", "l5_str_bus3", "l5_lav_car3",
			"l5_lem_bus2", "l5_pch_car1", "l5_str_car1", "l5_pch_car3",
			"l5_lav_car4", "l5_pch_car5", "l5_str_car4", "l5_lem_car2",
			"l5_lav_car1", "l5_lav_car8", "l5_mnt_car3", "l5_str_car6",
			"l5_lem_mini3", "l5_str_mini5", "l5_lav_car2", "l5_mnt_car1",
			"l5_lem_car5", "l5_lav_car5", "l5_lem_car4", "l5_lav_mini4",
			"l5_mnt_car4", "l5_lav_mini6"
		],
		"defeat_trap": ["l5_lem_bus1", "l5_lem_car5", "l5_str_car1", "l5_str_car2", "l5_lem_bus2"],
	}
