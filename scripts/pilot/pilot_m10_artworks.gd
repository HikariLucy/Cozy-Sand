class_name PilotM10Artworks
extends RefCounted

## Cozy Sand — Four Original M10.5 Pilot Sand Artworks (96x96 granular illustrations).
## Each artwork is designed BOTH as an appealing kawaii pastel composition AND as a deliberate
## stratified sand puzzle matching the four M10.5 strategic families:
## 1. pilot_rain_garden      (Jardín de lluvia)
## 2. pilot_candy_lighthouse (Faro de caramelo)
## 3. pilot_tide_library     (Biblioteca de mareas)
## 4. pilot_star_orchard     (Huerto de estrellas)

const ART_RAIN_GARDEN: String = "pilot_rain_garden"
const ART_CANDY_LIGHTHOUSE: String = "pilot_candy_lighthouse"
const ART_TIDE_LIBRARY: String = "pilot_tide_library"
const ART_STAR_ORCHARD: String = "pilot_star_orchard"


static func populate_pilot_artwork(sim: SandSimulation, key: String, p_seed: int = 2027001) -> bool:
	match key:
		ART_RAIN_GARDEN:
			populate_rain_garden(sim, p_seed)
			return true
		ART_CANDY_LIGHTHOUSE:
			populate_candy_lighthouse(sim, p_seed)
			return true
		ART_TIDE_LIBRARY:
			populate_tide_library(sim, p_seed)
			return true
		ART_STAR_ORCHARD:
			populate_star_orchard(sim, p_seed)
			return true
		_:
			return false


static func populate_rain_garden(sim: SandSimulation, p_seed: int = 2027101) -> void:
	## Jardín de lluvia: Cozy strawberry umbrella, golden raindrops, mint garden lawn,
	## sky-blue rain puddles at the base, peach stepping stones, and lavender rainclouds above.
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
			if ny < 0.08 + 0.015 * sin(nx * PI * 4.0):
				continue

			# Background twilight rain sky & clouds
			var cid: int = AppConfig.COLOR_LAVENDER if ny < 0.42 else AppConfig.COLOR_SKY

			# Soft puffy lavender rain clouds near top
			var c1: float = Vector2((nx - 0.25) / 0.19, (ny - 0.19) / 0.085).length()
			var c2: float = Vector2((nx - 0.72) / 0.20, (ny - 0.21) / 0.085).length()
			if c1 < 1.0 or c2 < 1.0:
				cid = AppConfig.COLOR_LAVENDER

			# Falling golden lemon raindrops in mid-upper sky
			if ny >= 0.25 and ny <= 0.68:
				var drop_x: float = fposmod(nx * 10.0, 1.0)
				var drop_y: float = fposmod(ny * 7.0 + floor(nx * 10.0) * 0.37, 1.0)
				if absf(drop_x - 0.5) < 0.12 and absf(drop_y - 0.5) < 0.20:
					cid = AppConfig.COLOR_LEMON

			# Mid-lower peach garden terrace
			if ny >= 0.66 and ny < 0.80:
				cid = AppConfig.COLOR_PEACH

			# Mint garden lawn across left & right lower ground
			if ny >= 0.78:
				cid = AppConfig.COLOR_MINT
				# Central & side sky-blue rain puddles resting cleanly on the bottom floor!
				if ny >= 0.86 and (absf(nx - 0.50) < 0.24 or nx < 0.18 or nx > 0.82):
					cid = AppConfig.COLOR_SKY

			# Cozy kawaii cherry-strawberry umbrella dome sheltering center garden
			var udx: float = (nx - 0.50) / 0.30
			var udy: float = (ny - 0.54) / 0.20
			if udy <= 0.05 and (udx * udx + udy * udy) <= 1.0:
				# Scalloped golden lemon rim along bottom edge of umbrella
				if udy > -0.14 and int(floor((nx - 0.20) * 18.0)) % 2 == 0:
					cid = AppConfig.COLOR_LEMON
				else:
					cid = AppConfig.COLOR_STRAWBERRY
			# Umbrella handle stem
			if absf(nx - 0.50) < 0.022 and ny >= 0.54 and ny <= 0.75:
				cid = AppConfig.COLOR_LEMON
			# Cute tiny strawberry tulip buds along the mint lawn
			for fx: float in [0.18, 0.32, 0.68, 0.82]:
				if Vector2(nx - fx, ny - 0.76).length() < 0.042:
					cid = AppConfig.COLOR_STRAWBERRY

			sim.set_particle(x, y, cid, rng.randi_range(0, 255))


static func populate_candy_lighthouse(sim: SandSimulation, p_seed: int = 2027202) -> void:
	## Faro de caramelo: Striped strawberry-and-lemon candy lighthouse on a peach caramel cliff
	## over turquoise sugar waves (split pockets for car-vs-bus capacity decisions!), lavender sky & mint stars.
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
			if ny < 0.08:
				continue

			# Cotton-candy lavender upper sky with mint sparkles
			var cid: int = AppConfig.COLOR_LAVENDER
			if ny >= 0.48:
				cid = AppConfig.COLOR_PEACH

			# Mint sugar stars twinkling in upper sky
			for st: Vector2 in [Vector2(0.18, 0.22), Vector2(0.80, 0.20), Vector2(0.24, 0.42), Vector2(0.82, 0.40)]:
				var d_st: Vector2 = Vector2(absf(nx - st.x), absf(ny - st.y))
				if (d_st.x < 0.045 and d_st.y < 0.015) or (d_st.y < 0.045 and d_st.x < 0.015):
					cid = AppConfig.COLOR_MINT

			# Turquoise & mint sugar sea waves at bottom (left sky bay, central peach rock, right mint tide!)
			if ny >= 0.78:
				if nx < 0.36:
					cid = AppConfig.COLOR_SKY
				elif nx > 0.64:
					cid = AppConfig.COLOR_MINT
				else:
					cid = AppConfig.COLOR_PEACH
			if ny >= 0.90:
				# Crisp shallow sea strip: left SKY, center PEACH, right SKY
				if nx < 0.34 or nx > 0.66:
					cid = AppConfig.COLOR_SKY
				else:
					cid = AppConfig.COLOR_PEACH

			# Caramel candy lighthouse tower centered at nx = 0.50 (ny = 0.24..0.78)
			var half_w: float = lerpf(0.085, 0.165, clampf((ny - 0.24) / 0.54, 0.0, 1.0))
			if ny >= 0.24 and ny <= 0.79 and absf(nx - 0.50) <= half_w:
				var stripe_band: int = int(floor((ny - 0.24) / 0.095))
				cid = AppConfig.COLOR_STRAWBERRY if (stripe_band % 2 == 0) else AppConfig.COLOR_LEMON
				# Little sky-blue lighthouse window
				if ny >= 0.46 and ny <= 0.55 and absf(nx - 0.50) <= 0.038:
					cid = AppConfig.COLOR_SKY
			# Golden glowing lantern dome & beam at lighthouse crown
			if ny >= 0.15 and ny < 0.25 and absf(nx - 0.50) <= 0.10:
				cid = AppConfig.COLOR_LEMON
			if ny >= 0.11 and ny < 0.17 and absf(nx - 0.50) <= (ny - 0.10) * 1.4:
				cid = AppConfig.COLOR_STRAWBERRY
			# Soft warm light beam sweeping right
			if nx > 0.59 and ny >= 0.15 and ny <= 0.28 and absf(ny - 0.21) < (nx - 0.56) * 0.28:
				cid = AppConfig.COLOR_LEMON

			sim.set_particle(x, y, cid, rng.randi_range(0, 255))


static func populate_tide_library(sim: SandSimulation, p_seed: int = 2027303) -> void:
	## Biblioteca de mareas: Seaside wooden shelf (PEACH + LEMON base) holding THREE tall distinct
	## book stacks (STRAWBERRY left, SKY center-left, MINT right) plus a glowing golden hourglass,
	## crowned by LAVENDER starlight scrolls so draining the base triggers a massive 3-color cascade!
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
			if ny < 0.09:
				continue

			var cid: int = AppConfig.COLOR_LAVENDER
			# Upper coastal scroll shelf (LAVENDER + LEMON accents)
			if ny >= 0.10 and ny < 0.34:
				cid = AppConfig.COLOR_LAVENDER
				if ny >= 0.20 and ny <= 0.26 and (absf(nx - 0.25) < 0.14 or absf(nx - 0.75) < 0.14):
					cid = AppConfig.COLOR_LEMON

			# Three vibrant tall book columns resting directly on the bottom wooden shelf!
			elif ny >= 0.34 and ny < 0.80:
				if nx < 0.34:
					cid = AppConfig.COLOR_STRAWBERRY
					# Cream/lemon book spine bands
					if int(floor(ny * 18.0)) % 4 == 0 and nx > 0.10 and nx < 0.26:
						cid = AppConfig.COLOR_LEMON
				elif nx < 0.66:
					cid = AppConfig.COLOR_SKY
					# Central golden hourglass motif inside the middle alcove!
					var hx: float = absf(nx - 0.50)
					var hy: float = absf(ny - 0.57)
					if hy < 0.16 and hx < maxf(0.022, hy * 0.72):
						cid = AppConfig.COLOR_LEMON
				else:
					cid = AppConfig.COLOR_MINT
					if int(floor(ny * 18.0)) % 4 == 1 and nx > 0.74 and nx < 0.90:
						cid = AppConfig.COLOR_LEMON

			# Sturdy horizontal wooden base shelf (PEACH planks with golden LEMON center clasp)
			else:
				cid = AppConfig.COLOR_PEACH
				if ny >= 0.86 and absf(nx - 0.50) < 0.22:
					cid = AppConfig.COLOR_LEMON

			sim.set_particle(x, y, cid, rng.randi_range(0, 255))


static func populate_star_orchard(sim: SandSimulation, p_seed: int = 2027404) -> void:
	## Huerto de estrellas: Starlit orchard tree with lush MINT canopy, glowing LEMON star-fruits,
	## PEACH tree trunk & blossoms, SKY twilight crescent above, rooted in symmetric STRAWBERRY (left)
	## and LAVENDER (right) hillocks supporting two balanced winning approaches!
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
			if ny < 0.08:
				continue

			# Twilight sky backdrop
			var cid: int = AppConfig.COLOR_SKY

			# Crescent moon in upper right sky
			var m_outer: float = Vector2(nx - 0.80, ny - 0.20).length()
			var m_inner: float = Vector2(nx - 0.84, ny - 0.18).length()
			if m_outer < 0.095 and m_inner > 0.075:
				cid = AppConfig.COLOR_LEMON

			# Warm peach tree trunk & branches
			if ny >= 0.54 and ny <= 0.82 and absf(nx - 0.50) < lerpf(0.06, 0.11, (ny - 0.54) / 0.28):
				cid = AppConfig.COLOR_PEACH

			# Lush mint orchard canopy (3 overlapping cozy circles)
			var in_canopy: bool = (
				Vector2((nx - 0.50) / 0.28, (ny - 0.42) / 0.22).length() < 1.0
				or Vector2((nx - 0.30) / 0.18, (ny - 0.48) / 0.16).length() < 1.0
				or Vector2((nx - 0.70) / 0.18, (ny - 0.48) / 0.16).length() < 1.0
			)
			if in_canopy:
				cid = AppConfig.COLOR_MINT
				# Glowing golden star-fruits hanging inside the canopy!
				for sf: Vector2 in [
					Vector2(0.32, 0.45), Vector2(0.50, 0.33), Vector2(0.68, 0.45),
					Vector2(0.42, 0.52), Vector2(0.58, 0.52)
				]:
					if Vector2(nx - sf.x, ny - sf.y).length() < 0.048:
						cid = AppConfig.COLOR_LEMON
				# Peach orchard blossoms
				for bl: Vector2 in [Vector2(0.38, 0.37), Vector2(0.62, 0.37), Vector2(0.50, 0.45)]:
					if Vector2(nx - bl.x, ny - bl.y).length() < 0.032:
						cid = AppConfig.COLOR_PEACH

			# Symmetric lower orchard terraces: STRAWBERRY left flowerbed, LAVENDER right hillock, PEACH path center
			var hill_y: float = 0.77 + 0.03 * cos((nx - 0.50) * PI * 3.0)
			if ny >= hill_y:
				if nx < 0.42:
					cid = AppConfig.COLOR_STRAWBERRY
				elif nx > 0.58:
					cid = AppConfig.COLOR_LAVENDER
				else:
					cid = AppConfig.COLOR_PEACH

			sim.set_particle(x, y, cid, rng.randi_range(0, 255))
