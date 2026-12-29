class_name SandArtworkExpansion
extends RefCounted

## Original Granular Sand Artworks for Cozy Sand World Expansion (Levels 21–50):
## - Destination 3: Jardín de Sakura (Levels 21–30)
## - Destination 4: Pueblo de los Dulces (Levels 31–40)
## - Destination 5: Alpes Nevados (Levels 41–50)
## Every single pixel is an individual simulated sand particle using the 6 calibrated SandColorPalette
## colors with distinct accessible bottom layers, varied silhouettes, and rich color distributions
## so every puzzle requires genuine strategic planning across the 5-bay station!

# Destination 3: Jardín de Sakura (21–30)
const ART_SAKURA_BLOSSOM: String = "sakura_blossom"
const ART_SAKURA_KOI: String = "sakura_koi"
const ART_SAKURA_FAN: String = "sakura_fan"
const ART_SAKURA_LANTERN: String = "sakura_lantern"
const ART_SAKURA_BRIDGE: String = "sakura_bridge"
const ART_SAKURA_PARASOL: String = "sakura_parasol"
const ART_SAKURA_TEACUP: String = "sakura_teacup"
const ART_SAKURA_BIRD: String = "sakura_bird"
const ART_SAKURA_TREE: String = "sakura_tree"
const ART_SAKURA_SUNSET: String = "sakura_sunset"

# Destination 4: Pueblo de los Dulces (31–40)
const ART_CANDY_CUPCAKE: String = "candy_cupcake"
const ART_CANDY_COOKIE: String = "candy_cookie"
const ART_CANDY_GELATO: String = "candy_gelato"
const ART_CANDY_DONUT: String = "candy_donut"
const ART_CANDY_LOLLIPOP: String = "candy_lollipop"
const ART_CANDY_COCOA: String = "candy_cocoa"
const ART_CANDY_CAKE_SLICE: String = "candy_cake_slice"
const ART_CANDY_MACARONS: String = "candy_macarons"
const ART_CANDY_HOUSE: String = "candy_house"
const ART_CANDY_GRAND_CAKE: String = "candy_grand_cake"

# Destination 5: Alpes Nevados (41–50)
const ART_ALPS_SNOWFLAKE: String = "alps_snowflake"
const ART_ALPS_SNOWMAN: String = "alps_snowman"
const ART_ALPS_SCARF: String = "alps_scarf"
const ART_ALPS_PENGUIN: String = "alps_penguin"
const ART_ALPS_HOT_CHOCO: String = "alps_hot_choco"
const ART_ALPS_SNOW_PINE: String = "alps_snow_pine"
const ART_ALPS_CHALET: String = "alps_chalet"
const ART_ALPS_ARCTIC_FOX: String = "alps_arctic_fox"
const ART_ALPS_MOUNTAIN: String = "alps_mountain"
const ART_ALPS_AURORA: String = "alps_aurora"


static func has_key(key: String) -> bool:
	return key in [
		ART_SAKURA_BLOSSOM, ART_SAKURA_KOI, ART_SAKURA_FAN, ART_SAKURA_LANTERN, ART_SAKURA_BRIDGE,
		ART_SAKURA_PARASOL, ART_SAKURA_TEACUP, ART_SAKURA_BIRD, ART_SAKURA_TREE, ART_SAKURA_SUNSET,
		ART_CANDY_CUPCAKE, ART_CANDY_COOKIE, ART_CANDY_GELATO, ART_CANDY_DONUT, ART_CANDY_LOLLIPOP,
		ART_CANDY_COCOA, ART_CANDY_CAKE_SLICE, ART_CANDY_MACARONS, ART_CANDY_HOUSE, ART_CANDY_GRAND_CAKE,
		ART_ALPS_SNOWFLAKE, ART_ALPS_SNOWMAN, ART_ALPS_SCARF, ART_ALPS_PENGUIN, ART_ALPS_HOT_CHOCO,
		ART_ALPS_SNOW_PINE, ART_ALPS_CHALET, ART_ALPS_ARCTIC_FOX, ART_ALPS_MOUNTAIN, ART_ALPS_AURORA,
	]


static func populate_expansion_artwork(sim: SandSimulation, key: String, p_seed: int) -> bool:
	if not has_key(key):
		return false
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
			var cid: int = _eval_pixel(key, nx, ny)
			sim.set_particle(x, y, cid, rng.randi_range(66, 216))

	SandArtworkGenerator._finalize_m1_artwork(sim)
	return true


static func _eval_pixel(key: String, nx: float, ny: float) -> int:
	var C_PINK: int = AppConfig.COLOR_STRAWBERRY
	var C_SKY: int = AppConfig.COLOR_SKY
	var C_LEMON: int = AppConfig.COLOR_LEMON
	var C_MINT: int = AppConfig.COLOR_MINT
	var C_LAV: int = AppConfig.COLOR_LAVENDER
	var C_PEACH: int = AppConfig.COLOR_PEACH

	match key:
		# ======================================================================
		# DESTINATION 3: JARDÍN DE SAKURA (Levels 21–30)
		# ======================================================================
		ART_SAKURA_BLOSSOM:
			# L21: 5-petal pink Sakura flower with golden stamens over spring garden & sky
			var cid: int = C_SKY
			if ny >= 0.78:
				cid = C_MINT
			var dx: float = nx - 0.50
			var dy: float = ny - 0.48
			var r: float = Vector2(dx, dy).length()
			var ang: float = atan2(dy, dx) - PI * 0.5
			var petal_r: float = 0.21 + 0.11 * cos(ang * 5.0)
			# Petal notch on outer tips
			if r <= petal_r and r > 0.08:
				cid = C_PINK
				if r > petal_r - 0.035 and absf(sin(ang * 2.5)) < 0.25:
					cid = C_LAV
			elif r <= 0.08:
				cid = C_LEMON
			# Spring leaves peeking behind blossom
			if Vector2((nx - 0.24) * 1.2, (ny - 0.68) * 1.6).length() < 0.13 or Vector2((nx - 0.76) * 1.2, (ny - 0.68) * 1.6).length() < 0.13:
				if r > petal_r:
					cid = C_MINT
			if Vector2(nx - 0.20, ny - 0.22).length() < 0.04 or Vector2(nx - 0.80, ny - 0.26).length() < 0.04:
				cid = C_PEACH
			return cid

		ART_SAKURA_KOI:
			# L22: Graceful orange-and-gold Koi fish swimming in turquoise koi pond with pink lotus petals
			var cid: int = C_SKY
			if ny >= 0.82:
				cid = C_MINT
			elif ny >= 0.72 and sin(nx * PI * 6.0) > 0.35:
				cid = C_LAV
			# S-curved koi fish body
			var spine_x: float = 0.50 + 0.11 * sin((ny - 0.25) * PI * 2.2)
			var body_d: float = absf(nx - spine_x)
			var body_w: float = 0.14 * sin(clampf((ny - 0.18) / 0.56, 0.0, 1.0) * PI)
			if ny >= 0.18 and ny <= 0.74 and body_d <= body_w:
				cid = C_PEACH
				if ((ny >= 0.30 and ny <= 0.44 and nx < spine_x + 0.04) or (ny >= 0.54 and ny <= 0.64)):
					cid = C_PINK
				if ny < 0.25 and absf(nx - spine_x) < 0.05:
					cid = C_LEMON
			# Flowing tail & pectoral fins
			if ny > 0.72 and ny <= 0.84 and absf(nx - (spine_x + 0.02)) <= (ny - 0.70) * 1.1:
				cid = C_LEMON
			if ny >= 0.34 and ny <= 0.48 and absf(nx - spine_x) > body_w and absf(nx - spine_x) < body_w + 0.10:
				cid = C_LEMON
			# Floating lily pad & lotus bloom in corners
			if Vector2(nx - 0.18, ny - 0.28).length() < 0.11:
				cid = C_MINT
			if Vector2(nx - 0.82, ny - 0.62).length() < 0.09:
				cid = C_PINK
			return cid

		ART_SAKURA_FAN:
			# L23: Traditional folding Japanese fan (sensu) decorated with golden sun & pink sakura
			var cid: int = C_LAV
			if ny >= 0.80:
				cid = C_PEACH
			elif ny >= 0.70:
				cid = C_MINT
			var dx: float = nx - 0.50
			var dy: float = 0.74 - ny
			var r: float = Vector2(dx, dy).length()
			var ang: float = atan2(dx, dy)
			if dy >= 0.0 and absf(ang) <= 1.08 and r >= 0.13 and r <= 0.52:
				cid = C_PINK
				if r < 0.23:
					cid = C_PEACH
				elif Vector2(nx - 0.50, ny - 0.40).length() < 0.10:
					cid = C_LEMON
				elif absf(fmod(ang + 2.0, 0.27) - 0.135) < 0.015:
					cid = C_LEMON
				elif r > 0.46:
					cid = C_SKY
			elif dy >= 0.0 and absf(ang) <= 1.08 and r < 0.13:
				cid = C_PEACH
			return cid

		ART_SAKURA_LANTERN:
			# L24: Warm stone Toro garden lantern glowing at twilight beside sakura petals
			var cid: int = C_LAV
			if ny >= 0.79:
				cid = C_MINT
			var dx: float = absf(nx - 0.50)
			# Pedestal base & column
			if ny >= 0.70 and ny <= 0.82 and dx <= 0.18:
				cid = C_SKY
			elif ny >= 0.54 and ny <= 0.70 and dx <= 0.09:
				cid = C_SKY
			# Glowing golden firebox chamber
			elif ny >= 0.36 and ny <= 0.54 and dx <= 0.15:
				cid = C_LEMON if dx <= 0.10 else C_PEACH
			# Curved pagoda cap roof + top finial
			elif ny >= 0.22 and ny <= 0.36:
				var rw: float = lerpf(0.04, 0.29, (ny - 0.22) / 0.14)
				if dx <= rw:
					cid = C_PINK if ny > 0.31 else C_SKY
			if Vector2(nx - 0.50, ny - 0.19).length() < 0.045:
				cid = C_LEMON
			# Drifting blossoms
			if Vector2(nx - 0.20, ny - 0.32).length() < 0.06 or Vector2(nx - 0.80, ny - 0.44).length() < 0.065:
				cid = C_PINK
			return cid

		ART_SAKURA_BRIDGE:
			# L25 (Postcard #5 Milestone): Arched vermilion Japanese bridge over koi stream & sakura
			var cid: int = C_LEMON if ny < 0.38 else C_PEACH
			if ny < 0.24:
				cid = C_PINK
			# Pond water at bottom
			if ny >= 0.72:
				cid = C_SKY
				if absf(nx - 0.50) < 0.14 and ny > 0.82:
					cid = C_PEACH
			# Green banks left & right
			if ny >= 0.56 and ny < 0.74 and (nx < 0.24 or nx > 0.76):
				cid = C_MINT
			# Arched vermilion-pink bridge deck + handrail
			var arch_y: float = 0.52 + pow((nx - 0.50) * 2.0, 2.0) * 0.18
			if ny >= arch_y and ny <= arch_y + 0.11 and nx >= 0.10 and nx <= 0.90:
				cid = C_PINK
				if ny >= arch_y + 0.07:
					cid = C_LAV
			# Bridge vertical railing posts
			if ny >= arch_y - 0.08 and ny < arch_y and nx >= 0.14 and nx <= 0.86:
				if fmod(nx * 10.0, 1.4) < 0.26 or absf(ny - (arch_y - 0.065)) < 0.018:
					cid = C_PINK
			# Blossoming corner canopies
			if Vector2(nx - 0.12, ny - 0.22).length() < 0.18 or Vector2(nx - 0.88, ny - 0.20).length() < 0.18:
				cid = C_PINK
			return cid

		ART_SAKURA_PARASOL:
			# L26: Classic Japanese oil-paper Wagasa parasol under gentle spring rain
			var cid: int = C_SKY
			if ny >= 0.80:
				cid = C_MINT
			elif ny >= 0.72:
				cid = C_LAV
			var dx: float = nx - 0.50
			# Bamboo handle
			if ny >= 0.44 and ny <= 0.82 and absf(dx) <= 0.025:
				cid = C_PEACH
			# Dome canopy with alternating stripes
			if ny >= 0.20 and ny <= 0.50:
				var dome_w: float = sqrt(maxf(0.0, 1.0 - pow((ny - 0.50) / 0.30, 2.0))) * 0.38
				if absf(dx) <= dome_w:
					var stripe: int = int(floor((dx + 0.5) * 9.0)) % 3
					cid = C_PINK if stripe == 0 else (C_LEMON if stripe == 1 else C_LAV)
					if ny > 0.45:
						cid = C_PEACH
			return cid

		ART_SAKURA_TEACUP:
			# L27: Steaming matcha teacup on wooden tray with pink sakura petals
			var cid: int = C_LAV
			if ny >= 0.78:
				cid = C_PEACH
			elif ny >= 0.70:
				cid = C_PINK
			var dx: float = nx - 0.50
			# Wide ceramic tea bowl
			if ny >= 0.42 and ny <= 0.74:
				var bowl_w: float = lerpf(0.28, 0.17, clampf((ny - 0.42) / 0.32, 0.0, 1.0))
				if absf(dx) <= bowl_w:
					cid = C_SKY
					if ny <= 0.49:
						cid = C_MINT
					elif absf(ny - 0.59) < 0.045:
						cid = C_PINK
			# Curling golden steam ribbons
			if ny >= 0.16 and ny <= 0.39:
				if absf(nx - (0.42 + 0.04 * sin(ny * 26.0))) < 0.025 or absf(nx - (0.58 + 0.04 * cos(ny * 26.0))) < 0.025:
					cid = C_LEMON
			return cid

		ART_SAKURA_BIRD:
			# L28: Plump Japanese spring bush-warbler (Uguisu) perched on sakura branch
			var cid: int = C_SKY
			if ny >= 0.80:
				cid = C_PINK
			elif ny >= 0.72:
				cid = C_LEMON
			# Branch across middle-lower frame
			if absf(ny - (0.68 - (nx - 0.5) * 0.18)) < 0.032:
				cid = C_PEACH
			# Plump mint-green bird body & head
			if ((nx - 0.48) * (nx - 0.48)) / (0.19 * 0.19) + ((ny - 0.50) * (ny - 0.50)) / (0.15 * 0.15) <= 1.0:
				cid = C_MINT
				if ny > 0.52 and nx < 0.52:
					cid = C_LEMON
				if nx > 0.54 and ny > 0.46:
					cid = C_LAV
			if Vector2(nx - 0.37, ny - 0.36).length() < 0.11:
				cid = C_MINT
				if Vector2(nx - 0.34, ny - 0.34).length() < 0.025:
					cid = C_LAV
			# Little yellow beak
			if nx >= 0.21 and nx <= 0.28 and absf(ny - 0.36) < (nx - 0.20) * 0.45:
				cid = C_LEMON
			# Sakura blossoms along branch
			if Vector2(nx - 0.76, ny - 0.56).length() < 0.085 or Vector2(nx - 0.20, ny - 0.68).length() < 0.08:
				cid = C_PINK
			return cid

		ART_SAKURA_TREE:
			# L29: Grand gnarled Sakura tree in full bloom on grassy garden hill
			var cid: int = C_SKY
			if ny >= 0.78:
				cid = C_MINT
			elif ny >= 0.68 + 0.04 * sin(nx * PI * 2.0):
				cid = C_MINT
			# Gnarled trunk & roots
			if ny >= 0.46 and ny <= 0.78:
				var trunk_x: float = 0.50 + 0.03 * sin(ny * 18.0)
				var trunk_w: float = lerpf(0.055, 0.105, (ny - 0.46) / 0.32)
				if absf(nx - trunk_x) <= trunk_w:
					cid = C_PEACH
			# Layered pink & lavender sakura canopy clouds
			var clouds: Array[Vector3] = [
				Vector3(0.50, 0.32, 0.21), Vector3(0.30, 0.38, 0.16), Vector3(0.70, 0.38, 0.16),
				Vector3(0.38, 0.24, 0.14), Vector3(0.62, 0.24, 0.14),
			]
			for cl: Vector3 in clouds:
				var d: float = Vector2(nx - cl.x, ny - cl.y).length()
				if d < cl.z:
					cid = C_PINK if d < cl.z * 0.74 else C_LAV
			# Golden sun behind canopy
			if Vector2(nx - 0.82, ny - 0.20).length() < 0.08 and cid == C_SKY:
				cid = C_LEMON
			return cid

		ART_SAKURA_SUNSET:
			# L30 (Dest 3 Finale & Postcard #6): Sakura garden temple gate at sunset over reflection pond
			var cid: int = C_LAV if ny < 0.34 else (C_PEACH if ny < 0.58 else C_LEMON)
			if ny >= 0.70:
				cid = C_SKY
				if absf(nx - 0.50) < 0.16 and ny < 0.84:
					cid = C_LEMON
			# Sunset sun disk
			if Vector2(nx - 0.50, ny - 0.54).length() < 0.17 and ny < 0.70:
				cid = C_LEMON
			# Silhouette torii shrine gate in rich strawberry/pink lacquer
			if ny >= 0.34 and ny <= 0.72 and (absf(nx - 0.34) < 0.036 or absf(nx - 0.66) < 0.036):
				cid = C_PINK
			if ny >= 0.30 and ny <= 0.36 and nx >= 0.22 and nx <= 0.78:
				cid = C_PINK
			if ny >= 0.41 and ny <= 0.45 and nx >= 0.28 and nx <= 0.72:
				cid = C_PINK
			# Garden foliage framing bottom sides
			if ny >= 0.64 and (nx < 0.22 or nx > 0.78):
				cid = C_MINT
			if ny >= 0.84:
				cid = C_MINT
			return cid

		# ======================================================================
		# DESTINATION 4: PUEBLO DE LOS DULCES (Levels 31–40)
		# ======================================================================
		ART_CANDY_CUPCAKE:
			# L31: Swirled berry-frosting bakery cupcake with cherry on top & polka-dot wrapper
			var cid: int = C_SKY
			if ny >= 0.80:
				cid = C_LEMON
			var dx: float = nx - 0.50
			# Pleated wrapper cup
			if ny >= 0.56 and ny <= 0.82:
				var cw: float = lerpf(0.24, 0.17, (ny - 0.56) / 0.26)
				if absf(dx) <= cw:
					cid = C_PEACH if int(floor((dx + 0.3) * 16.0)) % 2 == 0 else C_LAV
			# Swirled fluffy pink & mint frosting dome
			if ((dx * dx) / (0.28 * 0.28) + ((ny - 0.49) * (ny - 0.49)) / (0.14 * 0.14)) <= 1.0:
				cid = C_PINK
			if ((dx * dx) / (0.20 * 0.20) + ((ny - 0.37) * (ny - 0.37)) / (0.11 * 0.11)) <= 1.0:
				cid = C_MINT
			if Vector2(dx, ny - 0.23).length() < 0.068:
				cid = C_PINK
			return cid

		ART_CANDY_COOKIE:
			# L32: Warm chocolate-chip & colorful candy-drop bakery cookie on pastel plate
			var cid: int = C_LAV
			if ny >= 0.80:
				cid = C_SKY
			var r: float = Vector2(nx - 0.50, ny - 0.50).length()
			if r <= 0.34:
				cid = C_PEACH
				if r > 0.30:
					cid = C_LEMON
				var chips: Array[Vector3] = [
					Vector3(0.38, 0.40, 0.048), Vector3(0.60, 0.38, 0.045), Vector3(0.49, 0.52, 0.052),
					Vector3(0.36, 0.58, 0.046), Vector3(0.63, 0.58, 0.048), Vector3(0.50, 0.68, 0.045),
				]
				for i: int in range(chips.size()):
					var ch: Vector3 = chips[i]
					if Vector2(nx - ch.x, ny - ch.y).length() < ch.z:
						cid = C_PINK if i % 3 == 0 else (C_MINT if i % 3 == 1 else C_SKY)
			return cid

		ART_CANDY_GELATO:
			# L33: Triple-scoop pastel gelato sundae in glass goblet with wafer stick
			var cid: int = C_LEMON if ny < 0.45 else C_SKY
			if ny >= 0.80:
				cid = C_PEACH
			var dx: float = nx - 0.50
			# Glass goblet base & bowl
			if ny >= 0.72 and ny <= 0.82 and absf(dx) <= 0.16:
				cid = C_LAV
			elif ny >= 0.50 and ny <= 0.73 and absf(dx) <= lerpf(0.24, 0.06, (ny - 0.50) / 0.23):
				cid = C_LAV
			# Wafer roll sticking out right
			if nx >= 0.58 and nx <= 0.76 and absf(ny - (0.38 - (nx - 0.58) * 1.1)) < 0.032:
				cid = C_PEACH
			# Three vibrant gelato scoops
			if Vector2(nx - 0.38, ny - 0.46).length() < 0.125:
				cid = C_MINT
			if Vector2(nx - 0.62, ny - 0.46).length() < 0.125:
				cid = C_PEACH
			if Vector2(nx - 0.50, ny - 0.33).length() < 0.13:
				cid = C_PINK
			return cid

		ART_CANDY_DONUT:
			# L34: Classic glazed ring donut with wavy frosting & rainbow sprinkles
			var cid: int = C_MINT if ny >= 0.76 else C_SKY
			var r: float = Vector2(nx - 0.50, ny - 0.48).length()
			if r >= 0.11 and r <= 0.34:
				cid = C_PEACH
				var drip: float = 0.27 + 0.035 * sin(atan2(ny - 0.48, nx - 0.50) * 7.0)
				if r <= drip and r >= 0.13:
					cid = C_PINK
					if (int(nx * 24.0) + int(ny * 24.0)) % 7 == 0:
						cid = C_LEMON
					elif (int(nx * 19.0) + int(ny * 29.0)) % 11 == 0:
						cid = C_LAV
			return cid

		ART_CANDY_LOLLIPOP:
			# L35 (Postcard #7 Milestone): Giant rainbow spiral swirl lollipop on candy stick
			var cid: int = C_LAV
			if ny >= 0.80:
				cid = C_MINT
			elif ny >= 0.72:
				cid = C_PEACH
			var dx: float = nx - 0.50
			var dy: float = ny - 0.42
			if ny >= 0.64 and ny <= 0.84 and absf(dx) <= 0.035:
				cid = C_LEMON
			var r: float = Vector2(dx, dy).length()
			if r <= 0.27:
				var ang: float = atan2(dy, dx)
				var spiral: float = fposmod(ang + r * 24.0, TAU)
				if spiral < TAU * 0.25:
					cid = C_PINK
				elif spiral < TAU * 0.50:
					cid = C_LEMON
				elif spiral < TAU * 0.75:
					cid = C_SKY
				else:
					cid = C_MINT
			return cid

		ART_CANDY_COCOA:
			# L36: Cozy café mug of sweet cocoa topped with whipped cream & peppermint candy cane
			var cid: int = C_LEMON if ny < 0.52 else C_MINT
			if ny >= 0.80:
				cid = C_PEACH
			var dx: float = nx - 0.48
			# Handle loop right
			var hd: float = Vector2(nx - 0.72, ny - 0.58).length()
			if hd <= 0.11 and hd >= 0.055 and nx >= 0.64:
				cid = C_SKY
			# Mug body
			if nx >= 0.26 and nx <= 0.70 and ny >= 0.44 and ny <= 0.80:
				cid = C_SKY
				if absf(ny - 0.62) < 0.06:
					cid = C_PINK
			# Whipped cream dome & candy sprinkles
			if ((dx * dx) / (0.21 * 0.21) + ((ny - 0.42) * (ny - 0.42)) / (0.12 * 0.12)) <= 1.0 and ny <= 0.45:
				cid = C_LAV
			if Vector2(nx - 0.48, ny - 0.28).length() < 0.065:
				cid = C_PINK
			return cid

		ART_CANDY_CAKE_SLICE:
			# L37: Layered strawberry shortcake slice with cream layers & golden sponge
			var cid: int = C_SKY
			if ny >= 0.78:
				cid = C_LAV
			# Triangular cake slice perspective
			if nx >= 0.20 and nx <= 0.80 and ny >= 0.36 and ny <= 0.78:
				var top_edge: float = lerpf(0.50, 0.36, (nx - 0.20) / 0.60)
				if ny >= top_edge:
					if ny < top_edge + 0.07:
						cid = C_PINK
					elif ny < 0.56:
						cid = C_LEMON
					elif ny < 0.64:
						cid = C_PINK
					elif ny < 0.72:
						cid = C_PEACH
					else:
						cid = C_MINT
			if Vector2(nx - 0.58, ny - 0.32).length() < 0.07:
				cid = C_PINK
			return cid

		ART_CANDY_MACARONS:
			# L38: Stack of 3 colorful French macarons (Mint, Pink, Lavender) on golden pedestal
			var cid: int = C_SKY
			if ny >= 0.80:
				cid = C_PEACH
			var layers: Array[Array] = [
				[0.68, C_MINT, C_LEMON],
				[0.50, C_PINK, C_PEACH],
				[0.32, C_LAV, C_LEMON],
			]
			for ly: Array in layers:
				var cy: float = float(ly[0])
				var shell_c: int = int(ly[1])
				var cream_c: int = int(ly[2])
				var dx: float = nx - 0.50
				if ((dx * dx) / (0.25 * 0.25) + ((ny - cy) * (ny - cy)) / (0.085 * 0.085)) <= 1.0:
					cid = cream_c if absf(ny - cy) < 0.025 else shell_c
			return cid

		ART_CANDY_HOUSE:
			# L39: Enchanted gingerbread & frosting bakery cottage with striped roof
			var cid: int = C_SKY
			if ny >= 0.78:
				cid = C_MINT
			# Biscuit walls + pink door + lemon windows
			if nx >= 0.24 and nx <= 0.76 and ny >= 0.48 and ny <= 0.80:
				cid = C_PEACH
				if ny >= 0.60 and absf(nx - 0.50) <= 0.07:
					cid = C_PINK
				if ny >= 0.54 and ny <= 0.66 and (absf(nx - 0.34) < 0.05 or absf(nx - 0.66) < 0.05):
					cid = C_LEMON
			# Striped pink & lavender frosting roof
			if ny >= 0.22 and ny <= 0.50:
				var rw: float = lerpf(0.03, 0.32, (ny - 0.22) / 0.28)
				if absf(nx - 0.50) <= rw:
					cid = C_PINK if int(floor(nx * 14.0)) % 2 == 0 else C_LAV
			return cid

		ART_CANDY_GRAND_CAKE:
			# L40 (Dest 4 Finale & Postcard #8): Grand 3-tier celebration pastry cake with glowing candles!
			var cid: int = C_LAV
			if ny >= 0.82:
				cid = C_SKY
			var dx: float = absf(nx - 0.50)
			if ny >= 0.64 and ny <= 0.82 and dx <= 0.34:
				cid = C_PEACH if ny > 0.70 else C_PINK
			elif ny >= 0.46 and ny <= 0.64 and dx <= 0.25:
				cid = C_MINT if ny > 0.52 else C_LEMON
			elif ny >= 0.30 and ny <= 0.46 and dx <= 0.16:
				cid = C_PINK if ny > 0.36 else C_SKY
			# 3 celebration candles & golden flames
			if ny >= 0.20 and ny <= 0.30 and (absf(nx - 0.42) < 0.02 or absf(nx - 0.50) < 0.02 or absf(nx - 0.58) < 0.02):
				cid = C_SKY
			if Vector2(nx - 0.42, ny - 0.17).length() < 0.032 or Vector2(nx - 0.50, ny - 0.16).length() < 0.035 or Vector2(nx - 0.58, ny - 0.17).length() < 0.032:
				cid = C_LEMON
			return cid

		# ======================================================================
		# DESTINATION 5: ALPES NEVADOS (Levels 41–50)
		# ======================================================================
		ART_ALPS_SNOWFLAKE:
			# L41: Crystalline 6-pointed Alpine snowflake over twilight starry sky
			var cid: int = C_LAV
			if ny >= 0.80:
				cid = C_SKY
			var dx: float = nx - 0.50
			var dy: float = ny - 0.48
			var r: float = Vector2(dx, dy).length()
			var ang: float = atan2(dy, dx)
			var sector: float = absf(fposmod(ang + PI / 6.0, PI / 3.0) - PI / 6.0)
			var perp: float = r * sin(sector)
			if r <= 0.34 and (perp < 0.028 or (r > 0.14 and r < 0.24 and absf(perp - (r - 0.14) * 0.65) < 0.022)):
				cid = C_SKY if r > 0.12 else C_LEMON
			if r < 0.07:
				cid = C_MINT
			if Vector2(nx - 0.18, ny - 0.22).length() < 0.04 or Vector2(nx - 0.82, ny - 0.26).length() < 0.04:
				cid = C_PEACH
			return cid

		ART_ALPS_SNOWMAN:
			# L42: Cheerful alpine snowman with cherry scarf, cozy hat & carrot nose
			var cid: int = C_LAV
			if ny >= 0.78:
				cid = C_SKY
			elif ny >= 0.70:
				cid = C_MINT
			# Snowman spheres
			if Vector2(nx - 0.50, ny - 0.66).length() < 0.19:
				cid = C_SKY
			if Vector2(nx - 0.50, ny - 0.44).length() < 0.14:
				cid = C_SKY
			# Cozy cherry scarf & tail
			if ny >= 0.50 and ny <= 0.57 and absf(nx - 0.50) <= 0.14:
				cid = C_PINK
			if nx >= 0.56 and nx <= 0.64 and ny >= 0.56 and ny <= 0.69:
				cid = C_PINK
			# Top hat & carrot nose
			if ny >= 0.22 and ny <= 0.33 and absf(nx - 0.50) <= 0.11:
				cid = C_MINT
			if ny >= 0.31 and ny <= 0.34 and absf(nx - 0.50) <= 0.16:
				cid = C_PINK
			if nx >= 0.50 and nx <= 0.60 and absf(ny - 0.44) < 0.024:
				cid = C_PEACH
			if Vector2(nx - 0.45, ny - 0.41).length() < 0.022 or Vector2(nx - 0.55, ny - 0.41).length() < 0.022:
				cid = C_LEMON
			return cid

		ART_ALPS_SCARF:
			# L43: Cozy knitted alpine scarf with festive winter stripes & golden tassels
			var cid: int = C_SKY
			if ny >= 0.80:
				cid = C_LAV
			# Draped scarf loop + hanging ends
			if ny >= 0.26 and ny <= 0.46 and nx >= 0.20 and nx <= 0.80:
				cid = C_PINK if int(nx * 10.0) % 2 == 0 else C_PEACH
			if ny >= 0.44 and ny <= 0.78 and (absf(nx - 0.34) <= 0.11 or absf(nx - 0.66) <= 0.11):
				var band: int = int(ny * 16.0) % 3
				cid = C_PINK if band == 0 else (C_MINT if band == 1 else C_LEMON)
				if ny > 0.73:
					cid = C_LEMON
			return cid

		ART_ALPS_PENGUIN:
			# L44: Adorable chubby winter penguin wearing cozy scarf on snow hill
			var cid: int = C_SKY
			if ny >= 0.78:
				cid = C_MINT
			var dx: float = nx - 0.50
			# Dark lavender penguin coat + bright lemon belly
			if ((dx * dx) / (0.24 * 0.24) + ((ny - 0.56) * (ny - 0.56)) / (0.24 * 0.24)) <= 1.0:
				cid = C_LAV
				if ((dx * dx) / (0.15 * 0.15) + ((ny - 0.60) * (ny - 0.60)) / (0.18 * 0.18)) <= 1.0:
					cid = C_LEMON
			if Vector2(dx, ny - 0.34).length() < 0.15:
				cid = C_LAV
				if Vector2(nx - 0.44, ny - 0.33).length() < 0.032 or Vector2(nx - 0.56, ny - 0.33).length() < 0.032:
					cid = C_SKY
			# Orange beak & little webbed feet + pink scarf
			if absf(dx) <= 0.05 and ny >= 0.36 and ny <= 0.42:
				cid = C_PEACH
			if ny >= 0.44 and ny <= 0.50 and absf(dx) <= 0.16:
				cid = C_PINK
			if ny >= 0.76 and ny <= 0.83 and (absf(nx - 0.40) < 0.065 or absf(nx - 0.60) < 0.065):
				cid = C_PEACH
			return cid

		ART_ALPS_HOT_CHOCO:
			# L45 (Postcard #9 Milestone): Steaming winter chalet mug of hot chocolate with marshmallows
			var cid: int = C_LAV
			if ny >= 0.80:
				cid = C_PEACH
			elif ny >= 0.72:
				cid = C_SKY
			# Handle & cozy red-knit winter mug
			var hd: float = Vector2(nx - 0.72, ny - 0.58).length()
			if hd <= 0.11 and hd >= 0.055 and nx >= 0.64:
				cid = C_PINK
			if nx >= 0.26 and nx <= 0.70 and ny >= 0.44 and ny <= 0.80:
				cid = C_PINK
				if absf(ny - 0.62) < 0.065:
					cid = C_MINT if int(nx * 18.0) % 2 == 0 else C_LEMON
			# Marshmallows floating on top + warm steam
			for mx: float in [0.38, 0.48, 0.58]:
				if Vector2(nx - mx, ny - 0.42).length() < 0.065:
					cid = C_SKY
			if ny >= 0.18 and ny <= 0.35 and (absf(nx - (0.43 + 0.03 * sin(ny * 26.0))) < 0.025 or absf(nx - (0.56 + 0.03 * cos(ny * 26.0))) < 0.025):
				cid = C_LEMON
			return cid

		ART_ALPS_SNOW_PINE:
			# L46: Festive snow-laden alpine pine tree with radiant golden star & pink festive garlands (5 balanced colors!)
			var cid: int = C_LAV
			if ny >= 0.78:
				cid = C_SKY
			var dx: float = absf(nx - 0.50)
			if ny >= 0.66 and ny <= 0.80 and dx <= 0.08:
				cid = C_PEACH
			# Three layered pine tiers with bright snow bands & festive pink garlands
			for tier: Array in [[0.24, 0.44, 0.19], [0.38, 0.58, 0.27], [0.52, 0.72, 0.35]]:
				var y0: float = float(tier[0])
				var y1: float = float(tier[1])
				var mw: float = float(tier[2])
				if ny >= y0 and ny <= y1:
					var w_cur: float = lerpf(0.02, mw, (ny - y0) / (y1 - y0))
					if dx <= w_cur:
						if ny > y1 - 0.045:
							cid = C_SKY
						elif absf(ny - (y0 + (y1 - y0) * 0.55)) < 0.032:
							cid = C_PINK
						else:
							cid = C_MINT
			# Radiant golden star & warm winter moon glow
			if Vector2(nx - 0.50, ny - 0.19).length() < 0.095 or Vector2(nx - 0.82, ny - 0.20).length() < 0.085:
				cid = C_LEMON
			# Cozy wooden cabin gift boxes under the pine tree
			if ny >= 0.70 and ny <= 0.80 and ((nx >= 0.24 and nx <= 0.38) or (nx >= 0.62 and nx <= 0.76)):
				cid = C_PEACH if ny > 0.74 else C_PINK
			return cid

		ART_ALPS_CHALET:
			# L47: Warm glowing alpine timber chalet with snow-covered roof & chimney smoke
			var cid: int = C_LAV
			if ny >= 0.76:
				cid = C_SKY
			# Cozy timber walls + glowing hearth windows
			if nx >= 0.24 and nx <= 0.76 and ny >= 0.50 and ny <= 0.78:
				cid = C_PEACH
				if ny >= 0.62 and absf(nx - 0.50) <= 0.065:
					cid = C_PINK
				if ny >= 0.55 and ny <= 0.67 and (absf(nx - 0.34) < 0.05 or absf(nx - 0.66) < 0.05):
					cid = C_LEMON
			# Thick snowy gable roof + chimney
			if ny >= 0.26 and ny <= 0.52:
				var rw: float = lerpf(0.03, 0.34, (ny - 0.26) / 0.26)
				if absf(nx - 0.50) <= rw:
					cid = C_SKY if ny < 0.36 else C_MINT
			if nx >= 0.62 and nx <= 0.69 and ny >= 0.22 and ny <= 0.36:
				cid = C_PINK
			return cid

		ART_ALPS_ARCTIC_FOX:
			# L48: Cozy fluffy arctic snow fox curled under northern stars
			var cid: int = C_LAV
			if ny >= 0.78:
				cid = C_MINT
			# Fluffy sky-ice body & curled tail
			if ((nx - 0.56) * (nx - 0.56)) / (0.25 * 0.25) + ((ny - 0.62) * (ny - 0.62)) / (0.16 * 0.16) <= 1.0:
				cid = C_SKY
				if nx >= 0.68 and ny >= 0.60:
					cid = C_LEMON
			# Pointed ears & face
			if ny >= 0.22 and ny <= 0.38:
				var ew: float = lerpf(0.01, 0.08, (ny - 0.22) / 0.16)
				if absf(nx - 0.34) <= ew or absf(nx - 0.60) <= ew:
					cid = C_SKY
					if ny >= 0.27 and (absf(nx - 0.34) < ew * 0.45 or absf(nx - 0.60) < ew * 0.45):
						cid = C_PINK
			if ((nx - 0.47) * (nx - 0.47)) / (0.18 * 0.18) + ((ny - 0.46) * (ny - 0.46)) / (0.13 * 0.13) <= 1.0:
				cid = C_SKY
				if ny >= 0.50:
					cid = C_PEACH
				if Vector2(nx - 0.47, ny - 0.54).length() < 0.028:
					cid = C_PINK
			return cid

		ART_ALPS_MOUNTAIN:
			# L49: Towering alpine twin peaks over snowy pine valley & golden sun
			var cid: int = C_LAV if ny < 0.38 else C_PEACH
			if Vector2(nx - 0.76, ny - 0.24).length() < 0.095:
				cid = C_LEMON
			var peak_l: float = 0.26 + absf(nx - 0.34) * 1.15
			var peak_r: float = 0.20 + absf(nx - 0.64) * 1.05
			var m_y: float = minf(peak_l, peak_r)
			if ny >= m_y:
				cid = C_SKY if ny < m_y + 0.16 else C_PINK
			if ny >= 0.68:
				cid = C_MINT
			if ny >= 0.80:
				cid = C_SKY
			return cid

		ART_ALPS_AURORA:
			# L50 (Dest 5 Grand Finale & Postcard #10): Emerald, Gold & Rose Aurora Borealis over Snowy Alps!
			var cid: int = C_LAV
			# Wide lush Aurora ribbons sweeping across upper night sky (balanced across all 6 puzzle colors!)
			var a1: float = 0.22 + 0.07 * sin(nx * PI * 3.0)
			var a2: float = 0.35 + 0.06 * cos(nx * PI * 2.5)
			if absf(ny - a1) < 0.075:
				cid = C_MINT
			elif absf(ny - a2) < 0.075:
				cid = C_LEMON if nx < 0.52 else C_PINK
			# Snow-capped grand Alpine mountain range below aurora
			var peak_m: float = minf(0.47 + absf(nx - 0.26) * 1.05, minf(0.42 + absf(nx - 0.56) * 0.92, 0.49 + absf(nx - 0.84) * 1.05))
			if ny >= peak_m:
				cid = C_SKY if ny < peak_m + 0.14 else (C_PEACH if nx < 0.55 else C_PINK)
			if ny >= 0.74:
				cid = C_MINT if nx < 0.34 or nx > 0.66 else C_SKY
			if ny >= 0.82:
				cid = C_PEACH if nx < 0.50 else C_LEMON
			return cid

		_:
			return C_SKY
