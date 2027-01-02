class_name SandArtworkGenerator
extends RefCounted

## Generates original cozy kawaii pastel sand illustrations (M0 + M1.3) and benchmark fills.
## Every pixel is an individual simulated sand particle (no static background art).

const ARTWORK_CUPCAKE: String = "cupcake_pastel"
const ARTWORK_FLOWER: String = "flower_leaves"
const ARTWORK_KITTY: String = "sleeping_kitty"
const ARTWORK_SUNDAE: String = "pastel_sundae"

# M2/M3 Playable Campaign Artworks — Destination 1: Playa de las Cerezas (Levels 1-10)
const ARTWORK_SUMMER_STRAWBERRY: String = "summer_strawberry"
const ARTWORK_RAINBOW_ICECREAM: String = "rainbow_icecream"
const ARTWORK_BEACH_KITTY: String = "beach_kitty"
const ARTWORK_SANDCASTLE: String = "sandcastle"
const ARTWORK_CAMILAS_CHERRIES: String = "camilas_cherries"
const ARTWORK_SUNNY_PALM: String = "sunny_palm"
const ARTWORK_STARFISH_COVE: String = "starfish_cove"
const ARTWORK_TROPICAL_SAILBOAT: String = "tropical_sailboat"
const ARTWORK_PINEAPPLE_JUICE: String = "pineapple_juice"
const ARTWORK_SUNSET_FAREWELL: String = "sunset_farewell"

# M4 Playable Campaign Artworks — Destination 2: Bosque de las Luciérnagas (Levels 11-20)
const ARTWORK_MAGIC_MUSHROOM: String = "forest_magic_mushroom"
const ARTWORK_BUTTERFLY: String = "forest_butterfly"
const ARTWORK_OWL: String = "forest_owl"
const ARTWORK_WILDFLOWERS: String = "forest_wildflowers"
const ARTWORK_AUTUMN_LEAVES: String = "forest_autumn_leaves"
const ARTWORK_FOREST_CABIN: String = "forest_cabin"
const ARTWORK_FIREFLIES: String = "forest_fireflies"
const ARTWORK_FOX: String = "forest_fox"
const ARTWORK_FOREST_TEAPOT: String = "forest_teapot"
const ARTWORK_MOON_TREES: String = "forest_moon_trees"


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
		ARTWORK_SUMMER_STRAWBERRY:
			populate_summer_strawberry(sim, p_seed)
		ARTWORK_RAINBOW_ICECREAM:
			populate_rainbow_icecream(sim, p_seed)
		ARTWORK_BEACH_KITTY:
			populate_beach_kitty(sim, p_seed)
		ARTWORK_SANDCASTLE:
			populate_sandcastle(sim, p_seed)
		ARTWORK_CAMILAS_CHERRIES:
			populate_camilas_cherries(sim, p_seed)
		ARTWORK_SUNNY_PALM:
			populate_sunny_palm(sim, p_seed)
		ARTWORK_STARFISH_COVE:
			populate_starfish_cove(sim, p_seed)
		ARTWORK_TROPICAL_SAILBOAT:
			populate_tropical_sailboat(sim, p_seed)
		ARTWORK_PINEAPPLE_JUICE:
			populate_pineapple_juice(sim, p_seed)
		ARTWORK_SUNSET_FAREWELL:
			populate_sunset_farewell(sim, p_seed)
		ARTWORK_MAGIC_MUSHROOM:
			populate_magic_mushroom(sim, p_seed)
		ARTWORK_BUTTERFLY:
			populate_butterfly(sim, p_seed)
		ARTWORK_OWL:
			populate_owl(sim, p_seed)
		ARTWORK_WILDFLOWERS:
			populate_wildflowers(sim, p_seed)
		ARTWORK_AUTUMN_LEAVES:
			populate_autumn_leaves(sim, p_seed)
		ARTWORK_FOREST_CABIN:
			populate_forest_cabin(sim, p_seed)
		ARTWORK_FIREFLIES:
			populate_fireflies(sim, p_seed)
		ARTWORK_FOX:
			populate_fox(sim, p_seed)
		ARTWORK_FOREST_TEAPOT:
			populate_forest_teapot(sim, p_seed)
		ARTWORK_MOON_TREES:
			populate_moon_trees(sim, p_seed)
		_:
			if not SandArtworkExpansion.populate_expansion_artwork(sim, key, p_seed):
				if not SandArtworkM7.populate_m7_artwork(sim, key, p_seed):
					if not PilotM10Artworks.populate_pilot_artwork(sim, key, p_seed):
						populate_pastel_sundae(sim, p_seed)


static func populate_summer_strawberry(sim: SandSimulation, p_seed: int = 2026401) -> void:
	## Level 1 — Fresa de Verano: plump summer strawberry with leafy crown over sunlit beach & sky.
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
			if ny < 0.08 + 0.015 * sin(nx * PI * 3.0):
				continue

			var cid: int = AppConfig.COLOR_SKY
			# Golden beach sand bottom band (accessible first!)
			if ny >= 0.80:
				cid = AppConfig.COLOR_LEMON if ny >= 0.88 else AppConfig.COLOR_PEACH
			# Sunny golden sun in upper right
			elif Vector2(nx - 0.82, ny - 0.21).length() < 0.085:
				cid = AppConfig.COLOR_LEMON

			# Plump strawberry heart/berry silhouette centered at (0.50, 0.56)
			var dx: float = nx - 0.50
			var berry_t: float = clampf((ny - 0.30) / 0.50, 0.0, 1.0)
			var berry_w: float = sin(pow(berry_t, 0.72) * PI) * 0.30
			if ny >= 0.30 and ny <= 0.80 and absf(dx) <= berry_w:
				cid = AppConfig.COLOR_STRAWBERRY
				# Cute golden seeds in diamond pattern
				var sx: int = int(round((nx * 14.0)))
				var sy: int = int(round((ny * 14.0)))
				if ((sx + sy) % 2 == 0) and absf(nx * 14.0 - float(sx)) < 0.18 and absf(ny * 14.0 - float(sy)) < 0.18 and ny > 0.38:
					cid = AppConfig.COLOR_LEMON

			# Lush mint leafy crown at top of strawberry (y: 0.22..0.36)
			var crown_wave: float = 0.35 + 0.045 * sin((nx - 0.50) * PI * 9.0)
			if ny >= 0.24 and ny <= crown_wave and absf(dx) <= 0.23 * (1.0 - maxf(0.0, (0.30 - ny) * 3.0)):
				cid = AppConfig.COLOR_MINT
			if ny >= 0.18 and ny <= 0.28 and absf(dx) <= 0.03:
				cid = AppConfig.COLOR_MINT

			sim.set_particle(x, y, cid, rng.randi_range(68, 214))
	_finalize_m1_artwork(sim)


static func populate_rainbow_icecream(sim: SandSimulation, p_seed: int = 2026402) -> void:
	## Level 2 — Helado Arcoíris: waffle cone with 4 rainbow summer scoops & tropical sky.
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
			if ny < 0.08 + 0.015 * cos(nx * PI * 3.0):
				continue

			var dx: float = nx - 0.50
			var cid: int = AppConfig.COLOR_SKY
			if ny >= 0.85:
				cid = AppConfig.COLOR_MINT
			elif ny >= 0.72:
				cid = AppConfig.COLOR_LEMON

			# Crisp waffle cone (y: 0.54..0.93)
			var cone_t: float = clampf((ny - 0.54) / 0.39, 0.0, 1.0)
			var cone_w: float = lerpf(0.24, 0.03, cone_t)
			if ny >= 0.54 and ny <= 0.93 and absf(dx) <= cone_w:
				var grid_line: bool = (int(floor((nx + ny) * 26.0)) % 4 == 0) or (int(floor((nx - ny + 1.0) * 26.0)) % 4 == 0)
				cid = AppConfig.COLOR_LEMON if grid_line else AppConfig.COLOR_PEACH
			else:
				# 4 colorful scoops stacked in cozy pyramid
				var s_top: float = Vector2(dx, ny - 0.27).length()
				var s_mid_l: float = Vector2(nx - 0.38, ny - 0.41).length()
				var s_mid_r: float = Vector2(nx - 0.62, ny - 0.41).length()
				var s_center: float = Vector2(dx, ny - 0.48).length()
				if s_top < 0.135:
					cid = AppConfig.COLOR_STRAWBERRY
				elif s_center < 0.15:
					cid = AppConfig.COLOR_LEMON
				elif s_mid_l < 0.145:
					cid = AppConfig.COLOR_MINT
				elif s_mid_r < 0.145:
					cid = AppConfig.COLOR_PEACH
				elif Vector2(nx - 0.82, ny - 0.21).length() < 0.08:
					cid = AppConfig.COLOR_LEMON

			sim.set_particle(x, y, cid, rng.randi_range(68, 214))
	_finalize_m1_artwork(sim)


static func populate_beach_kitty(sim: SandSimulation, p_seed: int = 2026403) -> void:
	## Level 3 — Gatito Playero: sunny beach cat with sunglasses on a striped beach towel.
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
			if ny < 0.08 + 0.014 * sin(nx * PI * 2.5):
				continue

			var cid: int = AppConfig.COLOR_SKY
			# Ocean & beach bands
			if ny >= 0.82:
				cid = AppConfig.COLOR_PEACH
			elif ny >= 0.68:
				# Striped pastel beach towel across middle-bottom
				if nx >= 0.12 and nx <= 0.88:
					var stripe: int = int(floor(nx * 14.0)) % 2
					cid = AppConfig.COLOR_MINT if stripe == 0 else AppConfig.COLOR_LEMON
				else:
					cid = AppConfig.COLOR_PEACH
			elif ny < 0.30:
				cid = AppConfig.COLOR_SKY

			# Sun top right
			if Vector2(nx - 0.84, ny - 0.20).length() < 0.085:
				cid = AppConfig.COLOR_LEMON

			# Sitting kitty body + head (Peach)
			var dx: float = nx - 0.50
			var body_d: float = (dx * dx) / (0.20 * 0.20) + ((ny - 0.65) * (ny - 0.65)) / (0.16 * 0.16)
			var head_d: float = Vector2(dx, ny - 0.44).length()
			var ear_l: bool = ny >= 0.24 and ny <= 0.36 and absf(nx - 0.37) <= lerpf(0.01, 0.07, (ny - 0.24) / 0.12)
			var ear_r: bool = ny >= 0.24 and ny <= 0.36 and absf(nx - 0.63) <= lerpf(0.01, 0.07, (ny - 0.24) / 0.12)

			if body_d <= 1.0:
				cid = AppConfig.COLOR_PEACH
				if Vector2(dx, ny - 0.66).length() < 0.095:
					cid = AppConfig.COLOR_LEMON
			if ear_l or ear_r:
				cid = AppConfig.COLOR_PEACH
				if ny >= 0.28 and (absf(nx - 0.37) < 0.032 or absf(nx - 0.63) < 0.032):
					cid = AppConfig.COLOR_STRAWBERRY
			if head_d < 0.175:
				cid = AppConfig.COLOR_PEACH
				# Stylish tropical strawberry sunglasses!
				var glass_l: bool = absf(nx - 0.425) < 0.055 and absf(ny - 0.43) < 0.035
				var glass_r: bool = absf(nx - 0.575) < 0.055 and absf(ny - 0.43) < 0.035
				var bridge: bool = absf(dx) < 0.03 and absf(ny - 0.425) < 0.012
				if glass_l or glass_r or bridge:
					cid = AppConfig.COLOR_STRAWBERRY
					if (absf(nx - 0.425) < 0.035 or absf(nx - 0.575) < 0.035) and absf(ny - 0.43) < 0.02:
						cid = AppConfig.COLOR_SKY
				elif Vector2(dx, ny - 0.49).length() < 0.018:
					cid = AppConfig.COLOR_STRAWBERRY

			sim.set_particle(x, y, cid, rng.randi_range(68, 214))
	_finalize_m1_artwork(sim)


static func populate_sandcastle(sim: SandSimulation, p_seed: int = 2026404) -> void:
	## Level 4 — Castillo de Arena: golden sandcastle with 3 towers, flags, turquoise ocean & palms.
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
			if ny < 0.08 + 0.014 * sin(nx * PI * 3.0):
				continue

			var cid: int = AppConfig.COLOR_SKY
			# Tropical ocean wave band & golden beach shore
			if ny >= 0.86:
				cid = AppConfig.COLOR_SKY
			elif ny >= 0.74:
				cid = AppConfig.COLOR_PEACH
			elif ny >= 0.62:
				cid = AppConfig.COLOR_MINT if (ny >= 0.68 + 0.02 * sin(nx * PI * 5.0)) else AppConfig.COLOR_SKY

			# Main castle wall + 3 crenelated towers (Lemon & Peach sandstone)
			var in_wall: bool = nx >= 0.22 and nx <= 0.78 and ny >= 0.50 and ny <= 0.84
			var in_left_t: bool = nx >= 0.16 and nx <= 0.34 and ny >= 0.34 and ny <= 0.84
			var in_right_t: bool = nx >= 0.66 and nx <= 0.84 and ny >= 0.34 and ny <= 0.84
			var in_center_t: bool = nx >= 0.38 and nx <= 0.62 and ny >= 0.26 and ny <= 0.84

			if in_wall or in_left_t or in_right_t or in_center_t:
				cid = AppConfig.COLOR_LEMON
				if in_left_t or in_right_t:
					cid = AppConfig.COLOR_PEACH if (int(floor(ny * 20.0)) % 3 == 0) else AppConfig.COLOR_LEMON
				# Archway door in center (Peach shadow)
				var arch_d: float = Vector2((nx - 0.50) * 1.1, (ny - 0.73) * 0.9).length()
				if (ny >= 0.72 and ny <= 0.84 and absf(nx - 0.50) <= 0.08) or (ny <= 0.73 and arch_d < 0.085):
					cid = AppConfig.COLOR_STRAWBERRY
				# Tower windows
				if absf(nx - 0.50) < 0.032 and ny >= 0.38 and ny <= 0.46:
					cid = AppConfig.COLOR_SKY
				if (absf(nx - 0.25) < 0.025 or absf(nx - 0.75) < 0.025) and ny >= 0.45 and ny <= 0.53:
					cid = AppConfig.COLOR_SKY

			# Cheerful flags atop towers (Strawberry & Mint)
			if ny >= 0.15 and ny <= 0.26 and nx >= 0.50 and nx <= 0.61 and (ny - 0.15) <= (0.61 - nx):
				cid = AppConfig.COLOR_STRAWBERRY
			if ny >= 0.24 and ny <= 0.34 and nx >= 0.25 and nx <= 0.34 and (ny - 0.24) <= (0.34 - nx):
				cid = AppConfig.COLOR_STRAWBERRY
			if ny >= 0.24 and ny <= 0.34 and nx >= 0.75 and nx <= 0.84 and (ny - 0.24) <= (0.84 - nx):
				cid = AppConfig.COLOR_STRAWBERRY

			# Palm leaves peeking from upper corners
			if Vector2((nx - 0.06) * 0.9, (ny - 0.18) * 1.5).length() < 0.16 or Vector2((nx - 0.94) * 0.9, (ny - 0.18) * 1.5).length() < 0.16:
				cid = AppConfig.COLOR_MINT

			sim.set_particle(x, y, cid, rng.randi_range(68, 214))
	_finalize_m1_artwork(sim)


static func populate_camilas_cherries(sim: SandSimulation, p_seed: int = 2026405) -> void:
	## Level 5 — Cerezas de Camila: signature twin glossy cherries with mint leaves & tropical sunset.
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
			if ny < 0.08 + 0.015 * sin(nx * PI * 3.0):
				continue

			# Vibrant tropical summer sunset gradient layers (5 signature colors: Peach, Lemon, Strawberry, Mint, Lavender)
			var cid: int = AppConfig.COLOR_LAVENDER
			if ny >= 0.82:
				cid = AppConfig.COLOR_PEACH
			elif ny >= 0.58:
				cid = AppConfig.COLOR_LEMON

			# Subtle golden sparkles in upper sky
			for sp: Vector2 in [Vector2(0.16, 0.22), Vector2(0.84, 0.24), Vector2(0.20, 0.48), Vector2(0.82, 0.50)]:
				if Vector2(nx - sp.x, ny - sp.y).length() < 0.025:
					cid = AppConfig.COLOR_LEMON

			# Curved twin cherry stems joining at (0.50, 0.20)
			if ny >= 0.20 and ny <= 0.58:
				var stem_t: float = (ny - 0.20) / 0.38
				var left_sx: float = lerpf(0.50, 0.33, pow(stem_t, 0.85))
				var right_sx: float = lerpf(0.50, 0.68, pow(stem_t, 0.85))
				if absf(nx - left_sx) <= 0.022 or absf(nx - right_sx) <= 0.022:
					cid = AppConfig.COLOR_MINT

			# Lush mint leaf sprouting from stem junction
			var lx: float = nx - 0.63
			var ly: float = ny - 0.26
			var lrx: float = lx * 0.86 - ly * 0.51
			var lry: float = lx * 0.51 + ly * 0.86
			if (lrx * lrx) / (0.14 * 0.14) + (lry * lry) / (0.065 * 0.065) <= 1.0:
				cid = AppConfig.COLOR_MINT

			# Twin plump glossy red cherries (Strawberry) with sunny highlights
			var c1: float = Vector2(nx - 0.33, ny - 0.65).length()
			var c2: float = Vector2(nx - 0.67, ny - 0.68).length()
			if c1 < 0.165 or c2 < 0.165:
				cid = AppConfig.COLOR_STRAWBERRY
				if Vector2(nx - 0.28, ny - 0.60).length() < 0.036 or Vector2(nx - 0.62, ny - 0.63).length() < 0.036:
					cid = AppConfig.COLOR_PEACH

			sim.set_particle(x, y, cid, rng.randi_range(68, 214))
	_finalize_m1_artwork(sim)


static func populate_sunny_palm(sim: SandSimulation, p_seed: int = 2026406) -> void:
	## Level 6 — Palmera al Sol (5 colors: Lemon, Peach, Sky, Mint, Strawberry).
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
			if ny < 0.08 + 0.014 * sin(nx * PI * 3.0):
				continue
			var cid: int = AppConfig.COLOR_SKY
			if ny >= 0.80:
				cid = AppConfig.COLOR_LEMON
			elif ny >= 0.66:
				cid = AppConfig.COLOR_PEACH
			if Vector2(nx - 0.22, ny - 0.24).length() < 0.105:
				cid = AppConfig.COLOR_LEMON
			var trunk_cx: float = 0.56 - 0.14 * sin((ny - 0.34) * 2.5)
			if ny >= 0.34 and ny <= 0.84 and absf(nx - trunk_cx) < lerpf(0.036, 0.058, (ny - 0.34) / 0.50):
				cid = AppConfig.COLOR_PEACH
			var dx: float = nx - 0.56
			var dy: float = ny - 0.34
			var rad: float = Vector2(dx, dy).length()
			if rad < 0.30 and ny < 0.54:
				var ang: float = atan2(dy, dx)
				var frond_wave: float = absf(sin(ang * 3.0 + 0.35))
				if rad < 0.10 + 0.20 * frond_wave:
					cid = AppConfig.COLOR_MINT
			if Vector2(nx - 0.53, ny - 0.38).length() < 0.042 or Vector2(nx - 0.61, ny - 0.39).length() < 0.042:
				cid = AppConfig.COLOR_STRAWBERRY
			if Vector2(nx - 0.28, ny - 0.78).length() < 0.065 or Vector2(nx - 0.78, ny - 0.76).length() < 0.058:
				cid = AppConfig.COLOR_STRAWBERRY
			sim.set_particle(x, y, cid, rng.randi_range(68, 214))
	_finalize_m1_artwork(sim)


static func populate_starfish_cove(sim: SandSimulation, p_seed: int = 2026407) -> void:
	## Level 7 — Estrella de Mar (5 colors: Sky, Lemon, Mint, Peach, Strawberry).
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
			if ny < 0.08 + 0.014 * sin(nx * PI * 3.0):
				continue
			var cid: int = AppConfig.COLOR_SKY
			if ny >= 0.74:
				cid = AppConfig.COLOR_LEMON
			elif ny >= 0.62:
				cid = AppConfig.COLOR_MINT
			if ny >= 0.36 and (absf(nx - (0.14 + 0.025 * sin(ny * 16.0))) < 0.032 or absf(nx - (0.86 + 0.025 * cos(ny * 16.0))) < 0.032):
				cid = AppConfig.COLOR_MINT
			var dx: float = nx - 0.50
			var dy: float = ny - 0.50
			var r: float = Vector2(dx, dy).length()
			var ang: float = atan2(dy, dx) + PI * 0.5
			var star_r: float = 0.20 + 0.14 * cos(ang * 5.0)
			if r <= star_r:
				cid = AppConfig.COLOR_PEACH if r <= star_r * 0.62 else AppConfig.COLOR_STRAWBERRY
				if r > 0.16 and r < 0.24 and cos(ang * 5.0) > 0.80:
					cid = AppConfig.COLOR_LEMON
			sim.set_particle(x, y, cid, rng.randi_range(68, 214))
	_finalize_m1_artwork(sim)


static func populate_tropical_sailboat(sim: SandSimulation, p_seed: int = 2026408) -> void:
	## Level 8 — Velero Tropical (5 colors: Sky, Mint, Strawberry, Lemon, Lavender).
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
			if ny < 0.08 + 0.014 * sin(nx * PI * 3.0):
				continue
			var cid: int = AppConfig.COLOR_LAVENDER
			if ny >= 0.72 + 0.02 * sin(nx * PI * 6.0):
				cid = AppConfig.COLOR_SKY
			elif ny >= 0.62:
				cid = AppConfig.COLOR_MINT
			if Vector2(nx - 0.78, ny - 0.24).length() < 0.095:
				cid = AppConfig.COLOR_LEMON
			if ny >= 0.64 and ny <= 0.79:
				var ht: float = (ny - 0.64) / 0.15
				var hw: float = lerpf(0.28, 0.19, ht)
				if absf(nx - 0.50) <= hw:
					cid = AppConfig.COLOR_LEMON if ny < 0.68 else AppConfig.COLOR_STRAWBERRY
			if ny >= 0.20 and ny <= 0.64 and absf(nx - 0.49) <= 0.018:
				cid = AppConfig.COLOR_LEMON
			if ny >= 0.22 and ny <= 0.61:
				var st: float = (ny - 0.22) / 0.39
				if nx > 0.51 and nx <= 0.51 + 0.27 * st:
					cid = AppConfig.COLOR_STRAWBERRY
				if nx < 0.47 and nx >= 0.47 - 0.20 * st and ny >= 0.30:
					cid = AppConfig.COLOR_LEMON
			sim.set_particle(x, y, cid, rng.randi_range(68, 214))
	_finalize_m1_artwork(sim)


static func populate_pineapple_juice(sim: SandSimulation, p_seed: int = 2026409) -> void:
	## Level 9 — Piña Colada (5 colors: Peach, Lemon, Sky, Mint, Lavender).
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
			if ny < 0.08 + 0.014 * sin(nx * PI * 3.0):
				continue
			var cid: int = AppConfig.COLOR_SKY
			if ny >= 0.80:
				cid = AppConfig.COLOR_PEACH
			elif ny >= 0.68:
				cid = AppConfig.COLOR_LAVENDER
			var pdx: float = (nx - 0.50) / 0.23
			var pdy: float = (ny - 0.62) / 0.24
			if pdx * pdx + pdy * pdy <= 1.0:
				var d1: int = int(floor((nx + ny) * 18.0)) % 3
				var d2: int = int(floor((nx - ny + 2.0) * 18.0)) % 3
				cid = AppConfig.COLOR_PEACH if (d1 == 0 or d2 == 0) else AppConfig.COLOR_LEMON
			if ny >= 0.18 and ny <= 0.42:
				var ct: float = (ny - 0.18) / 0.24
				if absf(nx - 0.50) <= 0.07 * ct + 0.025:
					cid = AppConfig.COLOR_MINT
				elif ny >= 0.25 and (absf(nx - (0.50 - 0.14 * (1.0 - ct))) <= 0.045 or absf(nx - (0.50 + 0.14 * (1.0 - ct))) <= 0.045):
					cid = AppConfig.COLOR_MINT
			if Vector2((nx - 0.76) * 1.1, (ny - 0.28) * 1.6).length() < 0.13 and ny <= 0.30:
				cid = AppConfig.COLOR_LAVENDER
			sim.set_particle(x, y, cid, rng.randi_range(68, 214))
	_finalize_m1_artwork(sim)


static func populate_sunset_farewell(sim: SandSimulation, p_seed: int = 2026410) -> void:
	## Level 10 — Atardecer de Despedida (Destination 1 Finale — 5 colors: Peach, Strawberry, Lemon, Lavender, Mint).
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
			if ny < 0.08 + 0.014 * sin(nx * PI * 3.0):
				continue
			var cid: int = AppConfig.COLOR_LAVENDER
			if ny >= 0.80:
				cid = AppConfig.COLOR_PEACH
			elif ny >= 0.64:
				cid = AppConfig.COLOR_STRAWBERRY
			elif ny >= 0.44:
				cid = AppConfig.COLOR_PEACH
			var sun_d: float = Vector2(nx - 0.50, ny - 0.52).length()
			if sun_d < 0.19 and ny <= 0.64:
				cid = AppConfig.COLOR_LEMON
			if ny > 0.64 and ny < 0.88:
				var ref_w: float = lerpf(0.18, 0.06, (ny - 0.64) / 0.24)
				if absf(nx - 0.50) <= ref_w and (int(y / 3) % 2 == 0):
					cid = AppConfig.COLOR_LEMON
			if (nx < 0.22 and ny > 0.24 and ny < 0.44) or (nx > 0.78 and ny > 0.26 and ny < 0.46):
				if Vector2((nx - (0.10 if nx < 0.5 else 0.90)) * 1.1, (ny - 0.34) * 1.4).length() < 0.17:
					cid = AppConfig.COLOR_MINT
			if ny >= 0.42 and ny <= 0.84 and (absf(nx - 0.10) < 0.032 or absf(nx - 0.90) < 0.032):
				cid = AppConfig.COLOR_MINT
			sim.set_particle(x, y, cid, rng.randi_range(68, 214))
	_finalize_m1_artwork(sim)


static func populate_magic_mushroom(sim: SandSimulation, p_seed: int = 2026411) -> void:
	## Level 11 — Hongo Mágico (5 colors: Mint, Peach, Strawberry, Lemon, Lavender).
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
			if ny < 0.08 + 0.014 * sin(nx * PI * 3.0):
				continue
			var cid: int = AppConfig.COLOR_LAVENDER
			if ny >= 0.78 + 0.02 * sin(nx * PI * 4.0):
				cid = AppConfig.COLOR_MINT
			elif ny >= 0.68:
				cid = AppConfig.COLOR_PEACH
			# Glowing fireflies in dusk sky
			for ff: Vector2 in [Vector2(0.18, 0.24), Vector2(0.82, 0.22), Vector2(0.16, 0.50), Vector2(0.84, 0.48)]:
				if Vector2(nx - ff.x, ny - ff.y).length() < 0.028:
					cid = AppConfig.COLOR_LEMON
			# Plump mushroom stem (Peach/Lemon)
			if ny >= 0.48 and ny <= 0.84:
				var st_w: float = lerpf(0.10, 0.145, (ny - 0.48) / 0.36)
				if absf(nx - 0.50) <= st_w:
					cid = AppConfig.COLOR_LEMON if absf(nx - 0.50) <= st_w * 0.60 else AppConfig.COLOR_PEACH
			# Classic rounded red mushroom cap with golden spots
			var cap_dx: float = (nx - 0.50) / 0.34
			var cap_dy: float = (ny - 0.50) / 0.25
			if ny <= 0.52 and (cap_dx * cap_dx + cap_dy * cap_dy <= 1.0):
				cid = AppConfig.COLOR_STRAWBERRY
				for sp: Vector2 in [Vector2(0.36, 0.40), Vector2(0.50, 0.32), Vector2(0.64, 0.41), Vector2(0.45, 0.46), Vector2(0.57, 0.46)]:
					if Vector2(nx - sp.x, ny - sp.y).length() < 0.042:
						cid = AppConfig.COLOR_LEMON
			sim.set_particle(x, y, cid, rng.randi_range(68, 214))
	_finalize_m1_artwork(sim)


static func populate_butterfly(sim: SandSimulation, p_seed: int = 2026412) -> void:
	## Level 12 — Mariposa (5 colors: Mint, Sky, Lavender, Strawberry, Lemon).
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
			if ny < 0.08 + 0.014 * sin(nx * PI * 3.0):
				continue
			var cid: int = AppConfig.COLOR_SKY
			if ny >= 0.78:
				cid = AppConfig.COLOR_MINT
			var mx: float = absf(nx - 0.50)
			# Upper & lower symmetrical wings
			var uw: float = ((mx - 0.20) * (mx - 0.20)) / (0.20 * 0.20) + ((ny - 0.38) * (ny - 0.38)) / (0.17 * 0.17)
			var lw: float = ((mx - 0.16) * (mx - 0.16)) / (0.15 * 0.15) + ((ny - 0.60) * (ny - 0.60)) / (0.14 * 0.14)
			if uw <= 1.0:
				cid = AppConfig.COLOR_STRAWBERRY
				if Vector2(mx - 0.23, ny - 0.37).length() < 0.075:
					cid = AppConfig.COLOR_LEMON
			elif lw <= 1.0:
				cid = AppConfig.COLOR_LAVENDER
				if Vector2(mx - 0.17, ny - 0.61).length() < 0.055:
					cid = AppConfig.COLOR_LEMON
			# Body & antennae
			if mx < 0.036 and ny >= 0.30 and ny <= 0.68:
				cid = AppConfig.COLOR_LAVENDER
			if ny >= 0.20 and ny <= 0.31 and absf(mx - (0.03 + (0.31 - ny) * 0.55)) < 0.016:
				cid = AppConfig.COLOR_LEMON
			sim.set_particle(x, y, cid, rng.randi_range(68, 214))
	_finalize_m1_artwork(sim)


static func populate_owl(sim: SandSimulation, p_seed: int = 2026413) -> void:
	## Level 13 — Búho (5 colors: Mint, Peach, Lavender, Lemon, Sky).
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
			if ny < 0.08 + 0.014 * sin(nx * PI * 3.0):
				continue
			var cid: int = AppConfig.COLOR_SKY
			if ny >= 0.80:
				cid = AppConfig.COLOR_MINT
			elif ny >= 0.72 and ny <= 0.80:
				cid = AppConfig.COLOR_PEACH  # Woodland branch
			# Crescent moon top left
			if Vector2(nx - 0.18, ny - 0.22).length() < 0.08 and Vector2(nx - 0.22, ny - 0.20).length() >= 0.068:
				cid = AppConfig.COLOR_LEMON
			var dx: float = nx - 0.50
			# Plump owl body (Lavender) + Peach belly + ear tufts
			var body: float = (dx * dx) / (0.24 * 0.24) + ((ny - 0.50) * (ny - 0.50)) / (0.25 * 0.25)
			if body <= 1.0:
				cid = AppConfig.COLOR_LAVENDER
				if (dx * dx) / (0.14 * 0.14) + ((ny - 0.58) * (ny - 0.58)) / (0.14 * 0.14) <= 1.0:
					cid = AppConfig.COLOR_PEACH
					if (int(y / 4) + int(x / 6)) % 2 == 0 and ny > 0.52:
						cid = AppConfig.COLOR_LEMON
			# Ear tufts
			if ny >= 0.22 and ny <= 0.34 and (absf(nx - 0.34) < (ny - 0.22) * 0.55 or absf(nx - 0.66) < (ny - 0.22) * 0.55):
				cid = AppConfig.COLOR_LAVENDER
			# Big expressive golden owl eyes & beak
			var el: float = Vector2(nx - 0.41, ny - 0.40).length()
			var er: float = Vector2(nx - 0.59, ny - 0.40).length()
			if el < 0.078 or er < 0.078:
				cid = AppConfig.COLOR_LEMON
				if el < 0.032 or er < 0.032:
					cid = AppConfig.COLOR_SKY
			if ny >= 0.44 and ny <= 0.51 and absf(dx) <= (0.51 - ny) * 0.65:
				cid = AppConfig.COLOR_PEACH
			sim.set_particle(x, y, cid, rng.randi_range(68, 214))
	_finalize_m1_artwork(sim)


static func populate_wildflowers(sim: SandSimulation, p_seed: int = 2026414) -> void:
	## Level 14 — Flores Silvestres (5 colors: Peach, Mint, Sky, Lavender, Lemon).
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
			if ny < 0.08 + 0.014 * sin(nx * PI * 3.0):
				continue
			var cid: int = AppConfig.COLOR_SKY
			if ny >= 0.80:
				cid = AppConfig.COLOR_PEACH
			elif ny >= 0.68 + 0.025 * sin(nx * PI * 5.0):
				cid = AppConfig.COLOR_MINT
			# Three slender stems + leaves
			if ny >= 0.36 and ny <= 0.80 and absf(nx - 0.50) < 0.024:
				cid = AppConfig.COLOR_MINT
			if ny >= 0.48 and ny <= 0.80 and (absf(nx - 0.28) < 0.022 or absf(nx - 0.72) < 0.022):
				cid = AppConfig.COLOR_MINT
			# Three colorful blossoms (Center Lavender, Left Peach, Right Lavender with sunny Lemon centers)
			var flowers: Array[Dictionary] = [
				{"cx": 0.50, "cy": 0.34, "col": AppConfig.COLOR_LAVENDER, "r": 0.14},
				{"cx": 0.28, "cy": 0.48, "col": AppConfig.COLOR_PEACH, "r": 0.115},
				{"cx": 0.72, "cy": 0.46, "col": AppConfig.COLOR_LAVENDER, "r": 0.115},
			]
			for fl: Dictionary in flowers:
				var fcx: float = float(fl["cx"])
				var fcy: float = float(fl["cy"])
				var fr: float = float(fl["r"])
				var fd: float = Vector2(nx - fcx, ny - fcy).length()
				if fd < fr * 0.44:
					cid = AppConfig.COLOR_LEMON
				elif fd < fr:
					var ang: float = atan2(ny - fcy, nx - fcx)
					if fd < fr * (0.72 + 0.28 * cos(ang * 5.0)):
						cid = int(fl["col"])
			# Sunny upper corner glow
			if Vector2(nx - 0.84, ny - 0.20).length() < 0.085:
				cid = AppConfig.COLOR_LEMON
			sim.set_particle(x, y, cid, rng.randi_range(68, 214))
	_finalize_m1_artwork(sim)


static func populate_autumn_leaves(sim: SandSimulation, p_seed: int = 2026415) -> void:
	## Level 15 — Hojas Otoñales (Postcard #3 milestone — 5 colors: Peach, Lemon, Strawberry, Mint, Lavender).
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
			if ny < 0.08 + 0.014 * sin(nx * PI * 3.0):
				continue
			var cid: int = AppConfig.COLOR_LAVENDER
			if ny >= 0.80:
				cid = AppConfig.COLOR_PEACH
			elif ny >= 0.68:
				cid = AppConfig.COLOR_MINT
			# Large golden-red maple leaf center
			var dx: float = nx - 0.50
			var dy: float = ny - 0.48
			var r: float = Vector2(dx, dy).length()
			var ang: float = atan2(dy, dx) + PI * 0.5
			var leaf_r: float = 0.21 + 0.095 * cos(ang * 5.0)
			if r <= leaf_r and ny <= 0.72:
				cid = AppConfig.COLOR_STRAWBERRY if r > leaf_r * 0.58 else AppConfig.COLOR_PEACH
				if absf(dx) < 0.015 or absf(absf(dx) - (0.56 - ny) * 0.85) < 0.012:
					cid = AppConfig.COLOR_LEMON
			if ny >= 0.66 and ny <= 0.82 and absf(dx) < 0.020:
				cid = AppConfig.COLOR_LEMON
			# Side drifting golden leaves
			if Vector2((nx - 0.20) * 1.1, (ny - 0.30) * 1.5).length() < 0.11:
				cid = AppConfig.COLOR_LEMON
			if Vector2((nx - 0.82) * 1.1, (ny - 0.34) * 1.5).length() < 0.11:
				cid = AppConfig.COLOR_PEACH
			sim.set_particle(x, y, cid, rng.randi_range(68, 214))
	_finalize_m1_artwork(sim)


static func populate_forest_cabin(sim: SandSimulation, p_seed: int = 2026416) -> void:
	## Level 16 — Cabaña del Bosque (5 colors: Mint, Peach, Strawberry, Lemon, Lavender).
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
			if ny < 0.08 + 0.014 * sin(nx * PI * 3.0):
				continue
			var cid: int = AppConfig.COLOR_LAVENDER
			if ny >= 0.78:
				cid = AppConfig.COLOR_MINT
			# Flanking pine trees
			if ny >= 0.34 and ny <= 0.78:
				var pine_w: float = lerpf(0.01, 0.14, (ny - 0.34) / 0.44)
				if absf(nx - 0.16) <= pine_w or absf(nx - 0.84) <= pine_w:
					cid = AppConfig.COLOR_MINT
			# Cabin body (Peach timber) + warm glowing Lemon windows + door
			if nx >= 0.28 and nx <= 0.72 and ny >= 0.50 and ny <= 0.80:
				cid = AppConfig.COLOR_PEACH
				if ny >= 0.62 and absf(nx - 0.50) <= 0.065:
					cid = AppConfig.COLOR_STRAWBERRY
				if ny >= 0.56 and ny <= 0.68 and (absf(nx - 0.36) < 0.045 or absf(nx - 0.64) < 0.045):
					cid = AppConfig.COLOR_LEMON
			# Steep triangular Strawberry roof + chimney
			if ny >= 0.28 and ny <= 0.52:
				var roof_w: float = lerpf(0.02, 0.28, (ny - 0.28) / 0.24)
				if absf(nx - 0.50) <= roof_w:
					cid = AppConfig.COLOR_STRAWBERRY
			if nx >= 0.62 and nx <= 0.68 and ny >= 0.25 and ny <= 0.39:
				cid = AppConfig.COLOR_PEACH
			# Stars / fireflies
			if Vector2(nx - 0.22, ny - 0.20).length() < 0.045:
				cid = AppConfig.COLOR_LEMON
			sim.set_particle(x, y, cid, rng.randi_range(68, 214))
	_finalize_m1_artwork(sim)


static func populate_fireflies(sim: SandSimulation, p_seed: int = 2026417) -> void:
	## Level 17 — Luciérnagas (5 colors: Mint, Sky, Lavender, Lemon, Peach).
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
			if ny < 0.08 + 0.014 * sin(nx * PI * 3.0):
				continue
			var cid: int = AppConfig.COLOR_LAVENDER
			if ny >= 0.80:
				cid = AppConfig.COLOR_MINT
			# Glass lantern jar body (Sky) + Peach lid & base
			if nx >= 0.30 and nx <= 0.70 and ny >= 0.34 and ny <= 0.78:
				var corner_d: float = Vector2(maxf(0.0, absf(nx - 0.50) - 0.14), maxf(0.0, absf(ny - 0.56) - 0.16)).length()
				if corner_d <= 0.06:
					cid = AppConfig.COLOR_SKY
			if nx >= 0.35 and nx <= 0.65 and ((ny >= 0.27 and ny <= 0.35) or (ny >= 0.76 and ny <= 0.82)):
				cid = AppConfig.COLOR_PEACH
			# Glowing golden fireflies inside jar and floating outside!
			var bugs: Array[Vector2] = [
				Vector2(0.44, 0.48), Vector2(0.57, 0.52), Vector2(0.49, 0.64),
				Vector2(0.39, 0.61), Vector2(0.58, 0.66), Vector2(0.18, 0.32),
				Vector2(0.83, 0.36), Vector2(0.22, 0.62), Vector2(0.80, 0.64),
			]
			for b: Vector2 in bugs:
				var bd: float = Vector2(nx - b.x, ny - b.y).length()
				if bd < 0.042:
					cid = AppConfig.COLOR_LEMON
				elif bd < 0.060 and ny >= 0.36 and ny <= 0.74 and nx >= 0.32 and nx <= 0.68:
					cid = AppConfig.COLOR_PEACH
			sim.set_particle(x, y, cid, rng.randi_range(68, 214))
	_finalize_m1_artwork(sim)


static func populate_fox(sim: SandSimulation, p_seed: int = 2026418) -> void:
	## Level 18 — Zorro (5 colors: Mint, Peach, Lemon, Strawberry, Sky).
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
			if ny < 0.08 + 0.014 * sin(nx * PI * 3.0):
				continue
			var cid: int = AppConfig.COLOR_SKY
			if ny >= 0.78:
				cid = AppConfig.COLOR_MINT
			var dx: float = nx - 0.50
			# Curled woodland fox body + fluffy tail (Peach + Lemon tip)
			if ((nx - 0.56) * (nx - 0.56)) / (0.25 * 0.25) + ((ny - 0.64) * (ny - 0.64)) / (0.16 * 0.16) <= 1.0:
				cid = AppConfig.COLOR_PEACH
				if nx >= 0.68 and ny >= 0.64:
					cid = AppConfig.COLOR_LEMON
			# Pointed fox ears
			if ny >= 0.21 and ny <= 0.37:
				var ew: float = lerpf(0.01, 0.08, (ny - 0.21) / 0.16)
				if absf(nx - 0.34) <= ew or absf(nx - 0.60) <= ew:
					cid = AppConfig.COLOR_PEACH
					if ny >= 0.26 and (absf(nx - 0.34) < ew * 0.45 or absf(nx - 0.60) < ew * 0.45):
						cid = AppConfig.COLOR_STRAWBERRY
			# Fox face triangle-ellipse (centered at 0.47, 0.46)
			var fdx: float = nx - 0.47
			var fdy: float = ny - 0.46
			if (fdx * fdx) / (0.18 * 0.18) + (fdy * fdy) / (0.13 * 0.13) <= 1.0:
				cid = AppConfig.COLOR_PEACH
				if ny >= 0.49:
					cid = AppConfig.COLOR_LEMON
				if Vector2(nx - 0.47, ny - 0.54).length() < 0.025:
					cid = AppConfig.COLOR_STRAWBERRY
				if Vector2(nx - 0.39, ny - 0.45).length() < 0.022 or Vector2(nx - 0.55, ny - 0.45).length() < 0.022:
					cid = AppConfig.COLOR_SKY
			sim.set_particle(x, y, cid, rng.randi_range(68, 214))
	_finalize_m1_artwork(sim)


static func populate_forest_teapot(sim: SandSimulation, p_seed: int = 2026419) -> void:
	## Level 19 — Tetera del Bosque (5 colors: Peach, Mint, Strawberry, Lemon, Lavender).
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
			if ny < 0.08 + 0.014 * sin(nx * PI * 3.0):
				continue
			var cid: int = AppConfig.COLOR_LAVENDER
			if ny >= 0.80:
				cid = AppConfig.COLOR_PEACH
			elif ny >= 0.72:
				cid = AppConfig.COLOR_MINT
			# Cozy teapot body (Strawberry) + spout left + handle right + lid
			var dx: float = nx - 0.50
			var body_d: float = (dx * dx) / (0.24 * 0.24) + ((ny - 0.59) * (ny - 0.59)) / (0.19 * 0.19)
			if body_d <= 1.0:
				cid = AppConfig.COLOR_STRAWBERRY
				if absf(ny - 0.59) < 0.045:
					cid = AppConfig.COLOR_LEMON
				elif Vector2(dx, ny - 0.59).length() < 0.065:
					cid = AppConfig.COLOR_MINT
			# Handle ring on right
			var hd: float = Vector2(nx - 0.74, ny - 0.58).length()
			if hd < 0.11 and hd > 0.055 and nx >= 0.68:
				cid = AppConfig.COLOR_PEACH
			# Spout on left
			if nx >= 0.18 and nx <= 0.30 and absf(ny - (0.64 - (0.30 - nx) * 1.15)) < 0.042:
				cid = AppConfig.COLOR_PEACH
			# Lid & knob
			if ny >= 0.36 and ny <= 0.42 and absf(dx) <= 0.14:
				cid = AppConfig.COLOR_MINT
			if Vector2(dx, ny - 0.33).length() < 0.042:
				cid = AppConfig.COLOR_LEMON
			# Cozy curling steam puffs above spout
			if Vector2(nx - 0.20, ny - 0.34).length() < 0.055 or Vector2(nx - 0.26, ny - 0.24).length() < 0.055:
				cid = AppConfig.COLOR_LEMON
			sim.set_particle(x, y, cid, rng.randi_range(68, 214))
	_finalize_m1_artwork(sim)


static func populate_moon_trees(sim: SandSimulation, p_seed: int = 2026420) -> void:
	## Level 20 — Luna entre Árboles (Destination 2 Finale & Postcard #4 — 5 colors: Mint, Sky, Lavender, Lemon, Peach).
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
			if ny < 0.08 + 0.014 * sin(nx * PI * 3.0):
				continue
			var cid: int = AppConfig.COLOR_LAVENDER
			if ny >= 0.78:
				cid = AppConfig.COLOR_PEACH
			elif ny >= 0.64 + 0.025 * sin(nx * PI * 4.0):
				cid = AppConfig.COLOR_SKY
			# Luminous golden moon centered high between trees
			var md: float = Vector2(nx - 0.50, ny - 0.34).length()
			if md < 0.17:
				cid = AppConfig.COLOR_LEMON
				if Vector2(nx - 0.55, ny - 0.30).length() < 0.045:
					cid = AppConfig.COLOR_PEACH
			# Twin layered pine tree silhouettes framing left and right
			for tx: float in [0.18, 0.82]:
				if ny >= 0.26 and ny <= 0.80:
					var tier: float = fmod((ny - 0.26) * 5.0, 1.0)
					var pw: float = lerpf(0.04, 0.17, (ny - 0.26) / 0.54) * (0.65 + 0.35 * tier)
					if absf(nx - tx) <= pw:
						cid = AppConfig.COLOR_MINT
				if ny >= 0.76 and ny <= 0.86 and absf(nx - tx) <= 0.032:
					cid = AppConfig.COLOR_PEACH
			# Floating fireflies around moonlit clearing
			for ff: Vector2 in [Vector2(0.36, 0.60), Vector2(0.64, 0.58), Vector2(0.50, 0.68), Vector2(0.42, 0.72), Vector2(0.58, 0.71)]:
				if Vector2(nx - ff.x, ny - ff.y).length() < 0.025:
					cid = AppConfig.COLOR_LEMON
			sim.set_particle(x, y, cid, rng.randi_range(68, 214))
	_finalize_m1_artwork(sim)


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
