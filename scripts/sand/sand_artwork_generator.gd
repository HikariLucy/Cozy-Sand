class_name SandArtworkGenerator
extends RefCounted

## Generates original cozy kawaii pastel sand illustrations and benchmark fills.


static func populate_pastel_sundae(sim: SandSimulation, p_seed: int = 2026001) -> void:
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

	# Subtle solid side funnel lips at bottom corners so sand channels gracefully toward outlet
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

	# Fill cozy original layered pastel sundae + sky + rainbow hills illustration
	for y: int in range(inner_min_y, inner_max_y + 1):
		var ny: float = float(y) / float(h)
		for x: int in range(inner_min_x, inner_max_x + 1):
			if sim.get_cell(x, y) == SandSimulation.CELL_SOLID:
				continue
			var nx: float = float(x) / float(w)
			var dx: float = (float(x) - cx) / float(w)

			# Leave soft sky gap at very top so silhouette reads cleanly and can settle
			var wave_top: float = top_margin / float(h) + 0.025 * sin(nx * PI * 4.0)
			if ny < wave_top:
				continue

			var color_id: int = AppConfig.COLOR_SKY

			# Sun circle top-right (Lemon)
			var sun_dist: float = Vector2(nx - 0.78, ny - 0.24).length()
			# Fluffy cloud top-left (Lavender)
			var cloud_a: float = Vector2((nx - 0.24) * 1.1, (ny - 0.27) * 1.6).length()
			var cloud_b: float = Vector2((nx - 0.34) * 1.0, (ny - 0.25) * 1.5).length()
			# Sundae scoops in the center
			var scoop_top_dist: float = Vector2(nx - 0.50, ny - 0.38).length()
			var scoop_left_dist: float = Vector2(nx - 0.38, ny - 0.50).length()
			var scoop_right_dist: float = Vector2(nx - 0.62, ny - 0.50).length()

			# Waffle cone / cup triangle in lower half
			var cone_half_w: float = lerpf(0.24, 0.06, clampf((ny - 0.54) / 0.38, 0.0, 1.0))
			var in_cone: bool = ny >= 0.54 and ny <= 0.92 and absf(dx) <= cone_half_w

			# Pastel rolling hills along bottom sides
			var hill_left_y: float = 0.76 + 0.06 * sin(nx * PI * 3.0)
			var hill_right_y: float = 0.80 + 0.05 * cos(nx * PI * 3.5)

			if in_cone:
				# Cozy waffle cone with diagonal lemon highlight bands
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

	# Configure centered bottom outlet gate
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
	## Populates a grid with approximately target_particles sand grains arranged in pastel bands,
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

	# Place particles starting from top rows so there is generous drop distance underneath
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
	return placed
