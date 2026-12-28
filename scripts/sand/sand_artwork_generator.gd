class_name SandArtworkGenerator
extends RefCounted

## Generates original cozy kawaii pastel sand illustrations (M0 + M1.3) and benchmark fills.
## Every pixel is an individual simulated sand particle (no static background art).

const ARTWORK_CUPCAKE: String = "cupcake_pastel"
const ARTWORK_FLOWER: String = "flower_leaves"
const ARTWORK_KITTY: String = "sleeping_kitty"
const ARTWORK_SUNDAE: String = "pastel_sundae"


static func get_m1_artwork_catalog() -> Array[Dictionary]:
	return [
		{"key": ARTWORK_CUPCAKE, "label": "Cupcake Pastel"},
		{"key": ARTWORK_FLOWER, "label": "Flor con Hojas"},
		{"key": ARTWORK_KITTY, "label": "Gatito Dormido"},
	]


static func populate_by_key(sim: SandSimulation, key: String, p_seed: int = 2026001) -> void:
	match key:
		ARTWORK_CUPCAKE:
			populate_cupcake_pastel(sim, p_seed)
		ARTWORK_FLOWER:
			populate_flower_with_leaves(sim, p_seed)
		ARTWORK_KITTY:
			populate_sleeping_kitty(sim, p_seed)
		_:
			populate_pastel_sundae(sim, p_seed)


static func populate_cupcake_pastel(sim: SandSimulation, p_seed: int = 2026101) -> void:
	## Original M1 illustration #1: Cozy pastel cupcake with fluted wrapper, swirled frosting,
	## colorful sprinkles, and cherry-star topper. Flat full-width bottom floor prevents dead corners.
	sim.clear()
	sim.reset_rng(p_seed)
	sim.build_solid_border(2)

	var w: int = sim.width
	var h: int = sim.height
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = p_seed

	for y: int in range(2, h - 2):
		var ny: float = float(y) / float(h)
		for x: int in range(2, w - 2):
			var nx: float = float(x) / float(w)
			# Gentle low-slope pastel sky line at top (<=20 deg slope, never collapses)
			var top_wave: float = 0.09 + 0.018 * sin(nx * PI * 3.0)
			if ny < top_wave:
				continue

			var dx: float = nx - 0.50
			var color_id: int = AppConfig.COLOR_SKY

			# 1. Pastel mint tablecloth band across bottom
			if ny >= 0.84:
				color_id = AppConfig.COLOR_MINT
			# 2. Fluted cupcake wrapper trapezoid (y: 0.56 .. 0.90)
			var wrap_t: float = clampf((ny - 0.56) / 0.34, 0.0, 1.0)
			var wrap_half_w: float = lerpf(0.28, 0.19, wrap_t)
			if ny >= 0.56 and ny <= 0.90 and absf(dx) <= wrap_half_w:
				var flute: int = int(floor((nx * 26.0))) % 2
				color_id = AppConfig.COLOR_PEACH if flute == 0 else AppConfig.COLOR_LEMON
			else:
				# 3. Fluffy swirled frosting tiers (3 layered rounded puffs)
				var puff_base: float = Vector2(dx * 1.05, (ny - 0.53) * 1.85).length()
				var puff_mid: float = Vector2(dx * 1.32, (ny - 0.42) * 1.95).length()
				var puff_top: float = Vector2(dx * 1.95, (ny - 0.32) * 2.15).length()
				var cherry_d: float = Vector2(dx, ny - 0.215).length()

				if cherry_d < 0.068:
					color_id = AppConfig.COLOR_STRAWBERRY
					if Vector2(dx + 0.02, ny - 0.195).length() < 0.022:
						color_id = AppConfig.COLOR_LEMON
				elif puff_top < 0.20:
					color_id = AppConfig.COLOR_STRAWBERRY
				elif puff_mid < 0.27:
					color_id = AppConfig.COLOR_LAVENDER
				elif puff_base < 0.32 and ny <= 0.59:
					color_id = AppConfig.COLOR_STRAWBERRY
				else:
					# Soft sky clouds on left & right
					var cloud_l: float = Vector2((nx - 0.18) * 1.2, (ny - 0.24) * 1.9).length()
					var cloud_r: float = Vector2((nx - 0.83) * 1.2, (ny - 0.28) * 1.9).length()
					if cloud_l < 0.12 or cloud_r < 0.12:
						color_id = AppConfig.COLOR_LAVENDER
					elif ny >= 0.72 and ny < 0.84:
						color_id = AppConfig.COLOR_LEMON

				# Cute sprinkles scattered inside frosting
				if (puff_mid < 0.25 or (puff_base < 0.30 and ny <= 0.57)) and cherry_d >= 0.068:
					var sp_hash: int = (x * 73856093 ^ y * 19349663 ^ p_seed) & 0x7FFFFFFF
					if (sp_hash % 47) == 0:
						color_id = AppConfig.COLOR_MINT if ((sp_hash >> 6) & 1) == 0 else AppConfig.COLOR_LEMON

			sim.set_particle(x, y, color_id, rng.randi_range(68, 214))

	_finalize_m1_artwork(sim)


static func populate_flower_with_leaves(sim: SandSimulation, p_seed: int = 2026202) -> void:
	## Original M1 illustration #2: Cozy kawaii blooming flower with stem, two plump leaves,
	## soft sun, and pastel meadow. Flat full-width bottom floor prevents dead corners.
	sim.clear()
	sim.reset_rng(p_seed)
	sim.build_solid_border(2)

	var w: int = sim.width
	var h: int = sim.height
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = p_seed

	for y: int in range(2, h - 2):
		var ny: float = float(y) / float(h)
		for x: int in range(2, w - 2):
			var nx: float = float(x) / float(w)
			var top_wave: float = 0.09 + 0.016 * cos(nx * PI * 2.5)
			if ny < top_wave:
				continue

			var color_id: int = AppConfig.COLOR_SKY

			# Meadow hills at bottom
			var meadow_y: float = 0.80 + 0.03 * sin(nx * PI * 3.0)
			if ny >= meadow_y:
				color_id = AppConfig.COLOR_PEACH if ny >= 0.90 else AppConfig.COLOR_MINT

			# Warm lemon sun in upper right
			if Vector2(nx - 0.82, ny - 0.21).length() < 0.095:
				color_id = AppConfig.COLOR_LEMON

			# Curved stem (y: 0.48 .. 0.88)
			var stem_cx: float = 0.50 + 0.025 * sin((ny - 0.48) * PI * 2.0)
			if ny >= 0.46 and ny <= 0.89 and absf(nx - stem_cx) <= 0.036:
				color_id = AppConfig.COLOR_MINT

			# Left leaf & right leaf (tilted ellipses)
			var lx: float = nx - 0.35
			var ly: float = ny - 0.68
			var l_rot_x: float = lx * 0.82 + ly * 0.57
			var l_rot_y: float = -lx * 0.57 + ly * 0.82
			if (l_rot_x * l_rot_x) / (0.145 * 0.145) + (l_rot_y * l_rot_y) / (0.068 * 0.068) <= 1.0:
				color_id = AppConfig.COLOR_MINT

			var rx: float = nx - 0.65
			var ry: float = ny - 0.64
			var r_rot_x: float = rx * 0.82 - ry * 0.57
			var r_rot_y: float = rx * 0.57 + ry * 0.82
			if (r_rot_x * r_rot_x) / (0.145 * 0.145) + (r_rot_y * r_rot_y) / (0.068 * 0.068) <= 1.0:
				color_id = AppConfig.COLOR_MINT

			# 6 rounded flower petals around (0.50, 0.38)
			var fx: float = nx - 0.50
			var fy: float = ny - 0.38
			var f_dist: float = Vector2(fx, fy).length()
			var in_petal: bool = false
			var petal_idx_hit: int = 0
			for p: int in range(6):
				var ang: float = float(p) * (TAU / 6.0)
				var px: float = 0.50 + cos(ang) * 0.155
				var py: float = 0.38 + sin(ang) * 0.155
				if Vector2(nx - px, ny - py).length() < 0.105:
					in_petal = true
					petal_idx_hit = p
					break

			if f_dist < 0.095:
				color_id = AppConfig.COLOR_LEMON
			elif f_dist < 0.118:
				color_id = AppConfig.COLOR_PEACH
			elif in_petal:
				color_id = AppConfig.COLOR_STRAWBERRY if (petal_idx_hit % 2 == 0) else AppConfig.COLOR_LAVENDER

			sim.set_particle(x, y, color_id, rng.randi_range(68, 214))

	_finalize_m1_artwork(sim)


static func populate_sleeping_kitty(sim: SandSimulation, p_seed: int = 2026303) -> void:
	## Original M1 illustration #3: Cozy curled-up sleeping pastel kitty on a soft cushion
	## beneath a starry lavender night sky. Flat full-width bottom floor prevents dead corners.
	sim.clear()
	sim.reset_rng(p_seed)
	sim.build_solid_border(2)

	var w: int = sim.width
	var h: int = sim.height
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = p_seed

	for y: int in range(2, h - 2):
		var ny: float = float(y) / float(h)
		for x: int in range(2, w - 2):
			var nx: float = float(x) / float(w)
			var top_wave: float = 0.09 + 0.015 * sin(nx * PI * 2.0)
			if ny < top_wave:
				continue

			# Twilight lavender sky backdrop
			var color_id: int = AppConfig.COLOR_LAVENDER

			# Crescent moon top-left (Lemon)
			var moon_outer: float = Vector2(nx - 0.21, ny - 0.22).length()
			var moon_cut: float = Vector2(nx - 0.255, ny - 0.20).length()
			if moon_outer < 0.082 and moon_cut >= 0.068:
				color_id = AppConfig.COLOR_LEMON

			# Small pastel stars in sky
			for star: Vector2 in [Vector2(0.75, 0.20), Vector2(0.84, 0.30), Vector2(0.45, 0.17), Vector2(0.15, 0.38)]:
				if Vector2(nx - star.x, ny - star.y).length() < 0.022:
					color_id = AppConfig.COLOR_LEMON

			# Soft sky-blue & mint cozy cushion at bottom
			if ny >= 0.78:
				color_id = AppConfig.COLOR_MINT
			elif ny >= 0.67:
				var cushion_ellipse: float = ((nx - 0.50) * (nx - 0.50)) / (0.44 * 0.44) + ((ny - 0.78) * (ny - 0.78)) / (0.14 * 0.14)
				if cushion_ellipse <= 1.0:
					color_id = AppConfig.COLOR_SKY

			# Curled-up kitty body ellipse (Peach)
			var body_d: float = ((nx - 0.56) * (nx - 0.56)) / (0.25 * 0.25) + ((ny - 0.62) * (ny - 0.62)) / (0.16 * 0.16)
			if body_d <= 1.0:
				color_id = AppConfig.COLOR_PEACH
				# Cute subtle tabby stripes on kitty's back
				if ny < 0.60 and (absf(nx - 0.54) < 0.022 or absf(nx - 0.63) < 0.022 or absf(nx - 0.71) < 0.020):
					color_id = AppConfig.COLOR_LEMON

			# Curled tail wrapping around front-right
			var tail_d: float = ((nx - 0.69) * (nx - 0.69)) / (0.17 * 0.17) + ((ny - 0.72) * (ny - 0.72)) / (0.065 * 0.065)
			if tail_d <= 1.0 and ny >= 0.67:
				color_id = AppConfig.COLOR_PEACH

			# Kitty head circle resting left-center (0.37, 0.55)
			var head_d: float = Vector2(nx - 0.37, ny - 0.55).length()

			# Left & right pointy kitty ears
			var ear_l: bool = ny >= 0.35 and ny <= 0.48 and absf(nx - 0.27) <= lerpf(0.008, 0.070, (ny - 0.35) / 0.13)
			var ear_r: bool = ny >= 0.35 and ny <= 0.48 and absf(nx - 0.47) <= lerpf(0.008, 0.070, (ny - 0.35) / 0.13)
			if ear_l or ear_r:
				color_id = AppConfig.COLOR_PEACH
				var inner_l: bool = ny >= 0.39 and ny <= 0.47 and absf(nx - 0.27) <= lerpf(0.004, 0.036, (ny - 0.39) / 0.08)
				var inner_r: bool = ny >= 0.39 and ny <= 0.47 and absf(nx - 0.47) <= lerpf(0.004, 0.036, (ny - 0.39) / 0.08)
				if inner_l or inner_r:
					color_id = AppConfig.COLOR_STRAWBERRY

			if head_d < 0.145:
				color_id = AppConfig.COLOR_PEACH
				# Cute rosy cheeks
				if Vector2(nx - 0.295, ny - 0.58).length() < 0.028 or Vector2(nx - 0.445, ny - 0.58).length() < 0.028:
					color_id = AppConfig.COLOR_STRAWBERRY
				# Tiny strawberry nose
				if Vector2(nx - 0.37, ny - 0.575).length() < 0.016:
					color_id = AppConfig.COLOR_STRAWBERRY
				# Peaceful sleeping closed-eye arcs (soft lavender/sky contrast)
				var eye_l_arc: float = absf(ny - (0.545 + 0.015 * cos((nx - 0.315) * PI / 0.045)))
				var eye_r_arc: float = absf(ny - (0.545 + 0.015 * cos((nx - 0.425) * PI / 0.045)))
				if (absf(nx - 0.315) < 0.032 and eye_l_arc < 0.009) or (absf(nx - 0.425) < 0.032 and eye_r_arc < 0.009):
					color_id = AppConfig.COLOR_LAVENDER

			sim.set_particle(x, y, color_id, rng.randi_range(68, 214))

	_finalize_m1_artwork(sim)


static func _finalize_m1_artwork(sim: SandSimulation) -> void:
	# Full-width extraction surface row at y = height - 3 (no side funnel lips => zero trapped corners)
	var gate_half: int = maxi(4, int(float(sim.width) * 0.09))
	var mid_x: int = sim.width >> 1
	var recommended_drain: int = maxi(8, int(round(float(sim.width) * 0.09)))
	sim.configure_outlet(mid_x - gate_half, mid_x + gate_half, recommended_drain, sim.height - 3)
	sim.set_outlet_open(false)
	# Keep artwork completely intact until player activates a collector or opens extraction
	sim.set_hold_until_extraction(true)
	sim.sleep_all_chunks()


static func populate_pastel_sundae(sim: SandSimulation, p_seed: int = 2026001) -> void:
	## Original M0 illustration (retained for M0 regression tests & compatibility).
	sim.clear()
	sim.reset_rng(p_seed)
	sim.build_solid_border(2)

	var w: int = sim.width
	var h: int = sim.height
	var inner_min_x: int = 2
	var inner_max_x: int = w - 3
	var inner_min_y: int = 2
	var inner_max_y: int = h - 3

	var cx: float = float(w) * 0.5
	var top_margin: float = float(h) * 0.14
	var funnel_y: float = float(h) * 0.62

	var lip_h: int = maxi(4, int(float(h) * 0.08))
	var lip_w: int = maxi(8, int(float(w) * 0.24))
	for y: int in range(inner_max_y - lip_h, inner_max_y + 1):
		var t: float = float(y - (inner_max_y - lip_h)) / float(maxi(1, lip_h))
		var cur_lip: int = int(round(float(lip_w) * t))
		for x: int in range(inner_min_x, inner_min_x + cur_lip):
			sim.set_solid(x, y)
		for x: int in range(inner_max_x - cur_lip + 1, inner_max_x + 1):
			sim.set_solid(x, y)

	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = p_seed

	for y: int in range(inner_min_y, inner_max_y + 1):
		var ny: float = float(y) / float(h)
		for x: int in range(inner_min_x, inner_max_x + 1):
			if sim.get_cell(x, y) == SandSimulation.CELL_SOLID:
				continue
			var nx: float = float(x) / float(w)
			var dx: float = (float(x) - cx) / float(w)

			var wave_top: float = top_margin / float(h) + 0.025 * sin(nx * PI * 4.0)
			if ny < wave_top:
				continue

			var color_id: int = AppConfig.COLOR_SKY

			var sun_dist: float = Vector2(nx - 0.78, ny - 0.24).length()
			var cloud_a: float = Vector2((nx - 0.24) * 1.1, (ny - 0.27) * 1.6).length()
			var cloud_b: float = Vector2((nx - 0.34) * 1.0, (ny - 0.25) * 1.5).length()
			var scoop_top_dist: float = Vector2(nx - 0.50, ny - 0.38).length()
			var scoop_left_dist: float = Vector2(nx - 0.38, ny - 0.50).length()
			var scoop_right_dist: float = Vector2(nx - 0.62, ny - 0.50).length()

			var cone_half_w: float = lerpf(0.24, 0.06, clampf((ny - 0.54) / 0.38, 0.0, 1.0))
			var in_cone: bool = ny >= 0.54 and ny <= 0.92 and absf(dx) <= cone_half_w

			var hill_left_y: float = 0.76 + 0.06 * sin(nx * PI * 3.0)
			var hill_right_y: float = 0.80 + 0.05 * cos(nx * PI * 3.5)

			if in_cone:
				var stripe: int = int(floor((nx * 24.0 + ny * 24.0))) % 4
				color_id = AppConfig.COLOR_LEMON if stripe == 0 else AppConfig.COLOR_PEACH
			elif scoop_top_dist < 0.14:
				color_id = AppConfig.COLOR_STRAWBERRY
			elif scoop_left_dist < 0.145:
				color_id = AppConfig.COLOR_MINT
			elif scoop_right_dist < 0.145:
				color_id = AppConfig.COLOR_LAVENDER
			elif sun_dist < 0.085:
				color_id = AppConfig.COLOR_LEMON
			elif cloud_a < 0.10 or cloud_b < 0.11:
				color_id = AppConfig.COLOR_LAVENDER
			elif ny >= hill_right_y:
				color_id = AppConfig.COLOR_MINT
			elif ny >= hill_left_y:
				color_id = AppConfig.COLOR_STRAWBERRY
			elif float(y) > funnel_y:
				color_id = AppConfig.COLOR_LEMON
			else:
				color_id = AppConfig.COLOR_SKY

			var shade: int = rng.randi_range(64, 215)
			sim.set_particle(x, y, color_id, shade)

	var gate_half: int = maxi(4, int(float(w) * 0.075))
	var mid_x: int = w >> 1
	var recommended_drain: int = maxi(6, int(round(float(w) * 0.10)))
	sim.configure_outlet(mid_x - gate_half, mid_x + gate_half, recommended_drain, h - 3)
	sim.set_outlet_open(false)


static func populate_benchmark_fill(
	sim: SandSimulation,
	target_particles: int,
	p_seed: int = 2026001
) -> int:
	## Populates a grid with target_particles sand grains arranged in pastel bands,
	## leaving empty space below so particles actively fall and slide diagonally during benchmarking.
	var inner_w: int = sim.width - 2
	var inner_h: int = sim.height - 2
	var max_capacity: int = inner_w * inner_h
	var goal: int = mini(target_particles, max_capacity)

	sim.clear()
	sim.reset_rng(p_seed)
	sim.build_solid_border(1)

	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = p_seed

	var placed: int = 0
	var colors: Array[int] = [
		AppConfig.COLOR_STRAWBERRY,
		AppConfig.COLOR_SKY,
		AppConfig.COLOR_LEMON,
		AppConfig.COLOR_MINT,
		AppConfig.COLOR_LAVENDER,
		AppConfig.COLOR_PEACH,
	]

	for y: int in range(1, sim.height - 1):
		if placed >= goal:
			break
		var band: int = (y / maxi(1, sim.height / 12)) % colors.size()
		var color_id: int = colors[band]
		for x: int in range(1, sim.width - 1):
			if placed >= goal:
				break
			sim.set_particle(x, y, color_id, rng.randi_range(80, 210))
			placed += 1

	sim.set_outlet_open(false)
	sim.set_hold_until_extraction(false)
	sim.wake_all_chunks()
	return placed
