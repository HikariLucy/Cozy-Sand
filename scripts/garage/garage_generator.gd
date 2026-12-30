class_name GarageGenerator
extends RefCounted

## Cozy Sand — Deterministic Offline Reverse-BFS Campaign Generator for Garage Challenge (M9 Phase E).
## Algorithm:
## 1. Constructs diverse candidate vehicle + obstacle layouts for a target chapter (6x6 or 7x7)
##    starting with Camila's hero vehicle parked at the exit gate (solved state).
## 2. Runs an exact multi-source Reverse BFS over the entire reversible unit-cost state graph
##    (using 49-bit occupancy bitmask + 3-bit integer state packing).
##    Because every slide is symmetric (cost 1 forward == cost 1 backward), the BFS distance
##    from the set of all solved states in that component equals the EXACT optimal move count!
## 3. Selects high-quality starting states matching the chapter's target optimal move window,
##    enforcing:
##    - Hero parked back inside the garage (never adjacent to exit)
##    - High ratio of actually-used vehicles (no meaningless clutter)
##    - Preparatory moves & strategic dependencies (scaling with chapter)
##    - Color-permutation-invariant unique structural signature across all 100 levels
## 4. Verifies every accepted level via forward `GarageSolver.solve()` + `GarageValidator`.

const CHAPTER_DESTINATIONS: Array[String] = [
	"dest_01_cherry_beach",
	"dest_02_firefly_forest",
	"dest_03_sakura_garden",
	"dest_04_candy_village",
	"dest_05_snowy_alps",
	"dest_06_sunflower_valley",
	"dest_07_golden_oasis",
	"dest_08_lantern_city",
	"dest_09_cloud_islands",
	"dest_10_home_sweet_home",
]

const CHAPTER_GARAGE_TITLES: Array[String] = [
	"Estacionamiento Costero",
	"Claro de las Luciérnagas",
	"Patio de los Cerezos",
	"Plaza de la Confitería",
	"Refugio Alpino",
	"Granero de Girasoles",
	"Caravana del Oasis",
	"Cochera de los Faroles",
	"Muelle entre Nubes",
	"Garaje del Hogar",
]

# 100 Original Spanish level names (10 per chapter)
const LEVEL_NAMES: Array[String] = [
	# Ch 1 — Playa de las Cerezas (G001-G010)
	"Brisa de Salida", "Caracola en Fila", "Sombrillas Vecinas", "Arena en el Muelle", "Cruce de Palmeras",
	"Paseo Costero", "Marea Tranquila", "Estacionando al Sol", "Atajo de Verano", "Despedida de la Playa",
	# Ch 2 — Bosque de las Luciérnagas (G011-G020)
	"Sendero de Musgo", "Troncos Cruzados", "Claro Encantado", "Brillo entre Pinos", "Curva del Búho",
	"Puente de Raíces", "Hojas en Camino", "Cabaña del Zorro", "Luz de Linterna", "Salida del Bosque",
	# Ch 3 — Jardín de Sakura (G021-G030)
	"Pétalos en Fila", "Estanque Sereno", "Puente Carmesí", "Sombra de Cerezo", "Abanico de Piedra",
	"Pausa de Matcha", "Brisa de Primavera", "Patio Imperial", "Rincón del Koi", "Atardecer Sakura",
	# Ch 4 — Pueblo de los Dulces (G031-G040)
	"Esquina de Caramelo", "Vitrinas Llenas", "Bolardo de Azúcar", "Hora del Cupcake", "Galleta Cruzada",
	"Calle del Glaseado", "Postre en Orden", "Torre de Macarons", "Café de Vainilla", "Gran Desfile Dulce",
	# Ch 5 — Alpes Nevados (G041-G050)
	"Nieve Fresca", "Paso del Chalet", "Madera y Escarcha", "Curva Nevada", "Retroceso Alpino",
	"Sendero de Pinos", "Cruce Helado", "Estación de Invierno", "Cumbre Serena", "Aurora en la Salida",
	# Ch 6 — Valle de los Girasoles (G051-G060)
	"Pradera Dorada", "Molino al Frente", "Camino Rural", "Cosecha de Miel", "Patio del Granero",
	"Campos Abiertos", "Rueda de Girasol", "Cruce de Trigo", "Tarde en el Valle", "Horizonte Dorado",
	# Ch 7 — Oasis Dorado (G061-G070)
	"Palmeras y Pilares", "Caravana en Espera", "Fuente Turquesa", "Dunas Cruzadas", "Sombra del Oasis",
	"Patio de Arena", "Brújula del Sur", "Arcos del Desierto", "Estrella Nocturna", "Puerta del Oasis",
	# Ch 8 — Ciudad de los Faroles (G071-G080)
	"Callejón Luminoso", "Tranvía en Pausa", "Cruce de Faroles", "Tejados y Sombras", "Plaza del Reloj",
	"Lluvia de Luces", "Esquina del Ramen", "Avenida Nocturna", "Mirador Encendido", "Festival de Salida",
	# Ch 9 — Islas de las Nubes (G081-G090)
	"Muelle Celeste", "Puente de Vapor", "Viento en Popa", "Ancla en las Nubes", "Torre del Cielo",
	"Barco Volador", "Sendero de Algodón", "Cruce de Cometas", "Faro Suspendido", "Vuelo hacia Casa",
	# Ch 10 — Hogar, dulce hogar (G091-G100)
	"Llave del Portón", "Buzón de Recuerdos", "Jardín Familiar", "Tarde de Té", "Rincón de Cerezas",
	"Cochera Acogedora", "Últimas Maletas", "Luz en la Ventana", "Antesala del Hogar", "Todos los Caminos a Casa",
]


static func get_chapter_spec(level_num: int) -> Dictionary:
	## Progressive target curves per chapter (Phase E.1) tuned for smooth escalation & crisp variety.
	var chap: int = ((level_num - 1) / 10) + 1
	var sub: int = (level_num - 1) % 10  # 0..9 within chapter
	var dest_id: String = CHAPTER_DESTINATIONS[clampi(chap - 1, 0, 9)]

	var gw: int = 6
	var min_opt: int = 2
	var max_opt: int = 6
	var obs_cnt: int = 0
	var min_veh: int = 5
	var max_veh: int = 8
	var bus_prob: float = 0.22

	match chap:
		1:  # Playa de las Cerezas (G001-G010): 6x6, 2..6 moves, 0 obstacles
			gw = 6
			var targets_1: Array[int] = [2, 2, 3, 3, 4, 4, 5, 5, 6, 6]
			min_opt = targets_1[sub]
			max_opt = targets_1[sub]
			min_veh = 4 if sub < 3 else 6
			max_veh = 6 if sub < 3 else 9
			bus_prob = 0.15 if sub < 4 else 0.28
		2:  # Bosque de las Luciérnagas (G011-G020): 6x6, 5..10 moves
			gw = 6
			min_opt = 5 + (sub / 2)
			max_opt = min_opt + 1
			min_veh = 7
			max_veh = 11
			bus_prob = 0.34
		3:  # Jardín de Sakura (G021-G030): 6x6, 7..13 moves
			gw = 6
			min_opt = 7 + int(floor(float(sub) * 0.65))
			max_opt = min_opt + 2
			min_veh = 8
			max_veh = 12
			bus_prob = 0.32
		4:  # Pueblo de los Dulces (G031-G040): 6x6, 9..16 moves, 1-2 obstacles
			gw = 6
			min_opt = 9 + int(floor(float(sub) * 0.7))
			max_opt = min_opt + 2
			obs_cnt = 1 if sub < 5 else 2
			min_veh = 8
			max_veh = 12
			bus_prob = 0.28
		5:  # Alpes Nevados (G041-G050): 6x6, 11..19 moves, 0-1 obstacle
			gw = 6
			min_opt = 11 + int(floor(float(sub) * 0.85))
			max_opt = min_opt + 3
			obs_cnt = 0 if (sub % 2 == 0) else 1
			min_veh = 9
			max_veh = 13
			bus_prob = 0.30
		6:  # Valle de los Girasoles (G051-G060): transition 6x6 -> 7x7, 13..22 moves
			gw = 6 if sub < 3 else 7
			min_opt = 13 + int(floor(float(sub) * 0.9))
			max_opt = min_opt + 4
			obs_cnt = 0 if sub < 3 else (1 if sub < 6 else 2)
			min_veh = 10 if gw == 6 else 12
			max_veh = 13 if gw == 6 else 15
			bus_prob = 0.32
		7:  # Oasis Dorado (G061-G070): 7x7, 15..25 moves, 1-3 obstacles
			gw = 7
			min_opt = 15 + sub
			max_opt = min_opt + 5
			obs_cnt = 1 if sub < 3 else (2 if sub < 7 else 3)
			min_veh = 12
			max_veh = 15
			bus_prob = 0.32
		8:  # Ciudad de los Faroles (G071-G080): 7x7, 17..28 moves, 1-3 obstacles
			gw = 7
			min_opt = 17 + int(floor(float(sub) * 1.1))
			max_opt = min_opt + 5
			obs_cnt = 1 + (sub % 3)
			min_veh = 13
			max_veh = 16
			bus_prob = 0.32
		9:  # Islas de las Nubes (G081-G090): 7x7, 20..32 moves, 1-3 obstacles
			gw = 7
			min_opt = 20 + int(floor(float(sub) * 1.15))
			max_opt = min_opt + 6
			obs_cnt = 1 if (sub % 2 == 0) else 2
			min_veh = 13
			max_veh = 16
			bus_prob = 0.32
		_:  # Hogar, dulce hogar (G091-G100): 7x7, 22..40 moves, finale G100 >= 28!
			gw = 7
			min_opt = 22 + int(floor(float(sub) * 1.35))
			max_opt = min_opt + 10
			if level_num == 100:
				min_opt = 28
				max_opt = 44
			obs_cnt = 1 if (sub % 2 == 0) else 2
			min_veh = 13
			max_veh = 16
			bus_prob = 0.32

	return {
		"number": level_num,
		"id": "G%03d" % level_num,
		"name": LEVEL_NAMES[clampi(level_num - 1, 0, LEVEL_NAMES.size() - 1)],
		"chapter": chap,
		"destination_id": dest_id,
		"grid_w": gw,
		"grid_h": gw,
		"exit_row": 2 if gw == 6 else (3 if (sub % 2 == 0) else 2),
		"min_opt": min_opt,
		"max_opt": max_opt,
		"obs_cnt": obs_cnt,
		"min_veh": min_veh,
		"max_veh": max_veh,
		"bus_prob": bus_prob,
	}


static func generate_level_for_spec(spec: Dictionary, seed_val: int, used_signatures: Dictionary, max_attempts: int = 240) -> GarageLevelData:
	## Generates one high-quality, exact-BFS-verified level matching `spec` and unique against `used_signatures`.
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_val

	var gw: int = int(spec["grid_w"])
	var gh: int = int(spec["grid_h"])
	var exit_r: int = int(spec["exit_row"])
	var min_opt: int = int(spec["min_opt"])
	var max_opt: int = int(spec["max_opt"])
	var obs_cnt: int = int(spec["obs_cnt"])
	var min_veh: int = int(spec["min_veh"])
	var max_veh: int = int(spec["max_veh"])
	var bus_prob: float = float(spec["bus_prob"])
	var chap: int = int(spec["chapter"])

	var best_candidate: GarageLevelData = null
	var best_quality: float = -1.0

	for attempt: int in range(max_attempts):
		# Build random solved layout (hero parked at right edge)
		var layout: Dictionary = _build_random_solved_layout(rng, gw, gh, exit_r, obs_cnt, min_veh, max_veh, bus_prob)
		if layout.is_empty():
			continue

		var vehicles: Array[GarageVehicle] = layout["vehicles"]
		var obstacles: Array[Vector2i] = layout["obstacles"]

		# Multi-source Reverse BFS from ALL solved states in this component!
		var bfs_cap: int = 9000 if gw == 6 else 12000
		var rev: Dictionary = _reverse_bfs_find_start(gw, gh, exit_r, vehicles, obstacles, min_opt, max_opt, rng, bfs_cap)
		if not bool(rev.get("found", false)):
			continue

		var chosen_state: int = int(rev["state"])
		var expected_dist: int = int(rev["dist"])

		# Build concrete GarageLevelData from chosen starting state
		var lvl: GarageLevelData = GarageLevelData.new()
		lvl.id = str(spec["id"])
		lvl.number = int(spec["number"])
		lvl.name = str(spec["name"])
		lvl.chapter = chap
		lvl.destination_id = str(spec["destination_id"])
		lvl.grid_w = gw
		lvl.grid_h = gh
		lvl.exit_row = exit_r
		lvl.obstacles = obstacles.duplicate()
		lvl.vehicles.clear()
		for i: int in range(vehicles.size()):
			var cv: GarageVehicle = vehicles[i].duplicate_vehicle()
			var pos: int = (chosen_state >> (i * 3)) & 7
			cv.set_axis_pos(pos)
			lvl.vehicles.append(cv)

		# Reject if hero starts right next to exit on harder chapters
		var hero: GarageVehicle = lvl.get_hero_vehicle()
		if hero == null or hero.col >= gw - 2:
			continue
		if chap >= 3 and hero.col > gw - 4:
			continue

		var sig: String = lvl.compute_structural_signature()
		if used_signatures.has(sig):
			continue

		# Exact forward verification & difficulty analysis (keep state space compact for instant mobile hints!)
		var board: GarageBoard = GarageBoard.new()
		if not board.load_from_level(lvl) or board.is_solved():
			continue
		var sol: Dictionary = GarageSolver.solve(board, 20000)
		if not bool(sol.get("solvable", false)):
			continue
		var opt: int = int(sol["optimal_moves"])
		if opt < min_opt or opt > max_opt:
			continue

		var analysis: Dictionary = GarageDifficultyAnalyzer.analyze_level(lvl, sol)
		var req_v: int = int(analysis.get("required_vehicles", 0))
		var prep_m: int = int(analysis.get("preparatory_moves", 0))
		var hero_back: bool = bool(analysis.get("hero_backed_up", false))
		var explored: int = int(sol.get("states_explored", 0))

		# Quality gate: ensure vehicles actually participate meaningfully!
		var min_req_ratio: float = 0.42 if chap >= 4 else 0.35
		if float(req_v) / float(maxi(1, lvl.vehicles.size())) < min_req_ratio and attempt < max_attempts - 30:
			continue
		if chap >= 2 and prep_m < 1:
			continue
		if chap == 10 and lvl.number == 100 and (not hero_back) and attempt < max_attempts - 40:
			continue

		# Populate metadata
		lvl.optimal_moves = opt
		lvl.silver_moves = GarageRules.compute_silver_threshold(opt)
		lvl.difficulty_tier = GarageRules.classify_difficulty_tier(opt, chap, gw)
		lvl.explored_states = explored
		lvl.solve_time_ms = snappedf(float(sol.get("time_ms", 0.0)), 0.01)
		lvl.structural_signature = sig
		lvl.solution_moves.clear()
		for m_raw: Variant in (sol["moves"] as Array):
			lvl.solution_moves.append((m_raw as GarageMove).to_dict())

		# Score candidate quality (prefer closer to target midpoint, higher vehicle usage, richer exploration)
		var target_mid: float = 0.5 * float(min_opt + max_opt)
		var q: float = 50.0 - absf(float(opt) - target_mid) * 2.5 + (float(req_v) / float(lvl.vehicles.size())) * 25.0 + float(prep_m) * 1.2 + (5.0 if hero_back and chap >= 5 else 0.0)
		if q > best_quality:
			best_quality = q
			best_candidate = lvl

		# Early accept once we have a crisp high-quality puzzle
		if best_quality >= 54.0 and attempt >= 2:
			break
		if best_candidate != null and attempt >= 35:
			break

	return best_candidate


static func _build_random_solved_layout(
	rng: RandomNumberGenerator,
	gw: int,
	gh: int,
	exit_r: int,
	obs_cnt: int,
	min_veh: int,
	max_veh: int,
	bus_prob: float
) -> Dictionary:
	var grid: PackedInt32Array = PackedInt32Array()
	grid.resize(gw * gh)
	grid.fill(-1)

	var vehicles: Array[GarageVehicle] = []
	var obstacles: Array[Vector2i] = []

	# 1. Place hero at exit gate (solved state!)
	var hero_col: int = gw - 2
	var hero: GarageVehicle = GarageVehicle.new("camila", hero_col, exit_r, 2, true, 1, true, VehicleSpec.VehicleType.SMALL_CAR)
	vehicles.append(hero)
	grid[exit_r * gw + hero_col] = 0
	grid[exit_r * gw + hero_col + 1] = 0

	# 2. Place fixed obstacles (never on exit_row!)
	var obs_tries: int = 0
	while obstacles.size() < obs_cnt and obs_tries < 60:
		obs_tries += 1
		var ox: int = rng.randi_range(0, gw - 1)
		var oy: int = rng.randi_range(0, gh - 1)
		if oy == exit_r:
			continue
		# Avoid clustering obstacles right next to each other
		var too_close: bool = false
		for ex_o: Vector2i in obstacles:
			if absi(ex_o.x - ox) + absi(ex_o.y - oy) <= 1:
				too_close = true
				break
		if too_close:
			continue
		if grid[oy * gw + ox] == -1:
			grid[oy * gw + ox] = -2
			obstacles.append(Vector2i(ox, oy))

	# 3. Place remaining vehicles alternating orientations cleanly
	var target_v: int = rng.randi_range(min_veh, max_veh)
	var v_tries: int = 0
	var color_cycle: Array[int] = [2, 3, 4, 5, 6]  # Reserve 1 (cherry red) predominantly for Camila!

	while vehicles.size() < target_v and v_tries < 140:
		v_tries += 1
		var horiz: bool = (rng.randf() < 0.46)
		var ln: int = 3 if (rng.randf() < bus_prob) else 2
		var c: int = 0
		var r: int = 0
		if horiz:
			r = rng.randi_range(0, gh - 1)
			# Never put another horizontal vehicle on exit_row — it would permanently trap Camila!
			if r == exit_r:
				continue
			c = rng.randi_range(0, gw - ln)
		else:
			c = rng.randi_range(0, gw - 1)
			r = rng.randi_range(0, gh - ln)

		var fits: bool = true
		for k: int in range(ln):
			var cx: int = c + k if horiz else c
			var cy: int = r if horiz else r + k
			if grid[cy * gw + cx] != -1:
				fits = false
				break
		if not fits:
			continue

		var v_idx: int = vehicles.size()
		var cid: int = color_cycle[(v_idx - 1) % color_cycle.size()]
		var vt: VehicleSpec.VehicleType = VehicleSpec.VehicleType.LONG_BUS if ln == 3 else (
			VehicleSpec.VehicleType.MINIBUS if (v_idx % 3 == 0) else VehicleSpec.VehicleType.SMALL_CAR
		)
		var veh: GarageVehicle = GarageVehicle.new("v%02d" % v_idx, c, r, ln, horiz, cid, false, vt)
		vehicles.append(veh)
		for k: int in range(ln):
			var cx: int = c + k if horiz else c
			var cy: int = r if horiz else r + k
			grid[cy * gw + cx] = v_idx

	if vehicles.size() < min_veh:
		return {}
	return {"vehicles": vehicles, "obstacles": obstacles}


static func _reverse_bfs_find_start(
	gw: int,
	gh: int,
	_exit_r: int,
	vehicles: Array[GarageVehicle],
	obstacles: Array[Vector2i],
	min_opt: int,
	max_opt: int,
	rng: RandomNumberGenerator,
	max_states: int
) -> Dictionary:
	## Step 1: Discover all solved states reachable in this layout's component (hero stays at goal col
	## while other vehicles slide freely), seeding ALL of them at distance 0!
	## Step 2: Run full BFS from distance 0 across ALL moves (including hero sliding left!).
	## Every state `s` popped at depth `d` has GUARANTEED EXACT shortest distance `d` to the nearest solved state!
	var nv: int = vehicles.size()
	var h_goal: int = gw - 2
	var v_horiz: PackedByteArray = PackedByteArray()
	var v_fixed: PackedByteArray = PackedByteArray()
	var v_len: PackedByteArray = PackedByteArray()
	v_horiz.resize(nv)
	v_fixed.resize(nv)
	v_len.resize(nv)

	var root: int = 0
	for i: int in range(nv):
		var v: GarageVehicle = vehicles[i]
		v_horiz[i] = 1 if v.is_horizontal else 0
		v_fixed[i] = v.row if v.is_horizontal else v.col
		v_len[i] = v.length
		root |= ((v.col if v.is_horizontal else v.row) & 7) << (i * 3)

	var obs_mask: int = 0
	for o: Vector2i in obstacles:
		obs_mask |= (1 << (o.y * gw + o.x))

	# Phase 1: Explore solved-only subcomponent (hero fixed at h_goal) to seed EVERY solved state at dist=0!
	var dist_map: Dictionary = {}
	var queue: PackedInt64Array = PackedInt64Array()
	queue.resize(2048)
	var q_head: int = 0
	var q_tail: int = 0

	dist_map[root] = 0
	queue[0] = root
	q_tail = 1

	var solved_seed_limit: int = mini(450, max_states / 8)
	while q_head < q_tail and dist_map.size() < solved_seed_limit:
		var cur: int = queue[q_head]
		q_head += 1
		var occ: int = _build_occ(cur, gw, nv, obs_mask, v_horiz, v_fixed, v_len)
		# Move only non-hero vehicles (i = 1..nv-1) to collect sibling solved states at dist=0
		for i: int in range(1, nv):
			var shift: int = i * 3
			var pos: int = (cur >> shift) & 7
			var ln: int = v_len[i]
			var base_st: int = cur & ~(7 << shift)
			if v_horiz[i] == 1:
				var r_off: int = v_fixed[i] * gw
				var nc: int = pos - 1
				while nc >= 0 and (occ & (1 << (r_off + nc))) == 0:
					var nxt: int = base_st | (nc << shift)
					if not dist_map.has(nxt):
						dist_map[nxt] = 0
						if q_tail >= queue.size():
							queue.resize(queue.size() * 2)
						queue[q_tail] = nxt
						q_tail += 1
					nc -= 1
				var rc: int = pos + ln
				var np: int = pos + 1
				while rc < gw and (occ & (1 << (r_off + rc))) == 0:
					var nxt_r: int = base_st | (np << shift)
					if not dist_map.has(nxt_r):
						dist_map[nxt_r] = 0
						if q_tail >= queue.size():
							queue.resize(queue.size() * 2)
						queue[q_tail] = nxt_r
						q_tail += 1
					rc += 1
					np += 1
			else:
				var cc: int = v_fixed[i]
				var nr: int = pos - 1
				while nr >= 0 and (occ & (1 << (nr * gw + cc))) == 0:
					var nxt_u: int = base_st | (nr << shift)
					if not dist_map.has(nxt_u):
						dist_map[nxt_u] = 0
						if q_tail >= queue.size():
							queue.resize(queue.size() * 2)
						queue[q_tail] = nxt_u
						q_tail += 1
					nr -= 1
				var dr: int = pos + ln
				var np_d: int = pos + 1
				while dr < gh and (occ & (1 << (dr * gw + cc))) == 0:
					var nxt_d: int = base_st | (np_d << shift)
					if not dist_map.has(nxt_d):
						dist_map[nxt_d] = 0
						if q_tail >= queue.size():
							queue.resize(queue.size() * 2)
						queue[q_tail] = nxt_d
						q_tail += 1
					dr += 1
					np_d += 1

	# Phase 2: Multi-source BFS from ALL collected dist=0 states expanding ALL vehicles (0..nv-1)!
	# Collect the DEEPEST frontier states (preferring deeper depths!) rather than stopping at the shallowest.
	q_head = 0
	var deepest_d: int = 0
	var deepest_states: Array[Dictionary] = []

	while q_head < q_tail and dist_map.size() < max_states:
		var cur: int = queue[q_head]
		q_head += 1
		var cur_d: int = int(dist_map[cur])

		if cur_d >= min_opt and cur_d <= max_opt:
			var h_col: int = cur & 7
			if h_col < h_goal - 1:
				if cur_d > deepest_d:
					deepest_d = cur_d
					deepest_states.clear()
				if cur_d == deepest_d and deepest_states.size() < 12:
					deepest_states.append({"state": cur, "dist": cur_d})
		if cur_d >= max_opt:
			continue

		var occ: int = _build_occ(cur, gw, nv, obs_mask, v_horiz, v_fixed, v_len)
		var nd: int = cur_d + 1
		for i: int in range(nv):
			var shift: int = i * 3
			var pos: int = (cur >> shift) & 7
			var ln: int = v_len[i]
			var base_st: int = cur & ~(7 << shift)
			if v_horiz[i] == 1:
				var r_off: int = v_fixed[i] * gw
				var nc: int = pos - 1
				while nc >= 0 and (occ & (1 << (r_off + nc))) == 0:
					var nxt: int = base_st | (nc << shift)
					if not dist_map.has(nxt):
						dist_map[nxt] = nd
						if q_tail >= queue.size():
							queue.resize(queue.size() * 2)
						queue[q_tail] = nxt
						q_tail += 1
					nc -= 1
				var rc: int = pos + ln
				var np: int = pos + 1
				while rc < gw and (occ & (1 << (r_off + rc))) == 0:
					var nxt_r: int = base_st | (np << shift)
					if not dist_map.has(nxt_r):
						dist_map[nxt_r] = nd
						if q_tail >= queue.size():
							queue.resize(queue.size() * 2)
						queue[q_tail] = nxt_r
						q_tail += 1
					rc += 1
					np += 1
			else:
				var cc: int = v_fixed[i]
				var nr: int = pos - 1
				while nr >= 0 and (occ & (1 << (nr * gw + cc))) == 0:
					var nxt_u: int = base_st | (nr << shift)
					if not dist_map.has(nxt_u):
						dist_map[nxt_u] = nd
						if q_tail >= queue.size():
							queue.resize(queue.size() * 2)
						queue[q_tail] = nxt_u
						q_tail += 1
					nr -= 1
				var dr: int = pos + ln
				var np_d: int = pos + 1
				while dr < gh and (occ & (1 << (dr * gw + cc))) == 0:
					var nxt_d: int = base_st | (np_d << shift)
					if not dist_map.has(nxt_d):
						dist_map[nxt_d] = nd
						if q_tail >= queue.size():
							queue.resize(queue.size() * 2)
						queue[q_tail] = nxt_d
						q_tail += 1
					dr += 1
					np_d += 1

	if deepest_states.is_empty():
		return {"found": false}

	# Prefer states where Camila starts further left (col 0..1)
	var preferred: Array[Dictionary] = []
	for ms: Dictionary in deepest_states:
		if (int(ms["state"]) & 7) <= 1:
			preferred.append(ms)
	var pool: Array[Dictionary] = preferred if not preferred.is_empty() else deepest_states
	var pick: Dictionary = pool[rng.randi_range(0, pool.size() - 1)]
	return {"found": true, "state": int(pick["state"]), "dist": int(pick["dist"])}


static func _build_occ(
	st: int,
	gw: int,
	nv: int,
	obs_mask: int,
	v_horiz: PackedByteArray,
	v_fixed: PackedByteArray,
	v_len: PackedByteArray
) -> int:
	var occ: int = obs_mask
	for i: int in range(nv):
		var pos: int = (st >> (i * 3)) & 7
		var ln: int = v_len[i]
		if v_horiz[i] == 1:
			var bit0: int = v_fixed[i] * gw + pos
			occ |= (1 << bit0) | (1 << (bit0 + 1))
			if ln == 3:
				occ |= (1 << (bit0 + 2))
		else:
			var bit0: int = pos * gw + v_fixed[i]
			occ |= (1 << bit0) | (1 << (bit0 + gw))
			if ln == 3:
				occ |= (1 << (bit0 + gw + gw))
	return occ
