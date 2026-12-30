class_name SandArtworkM7
extends RefCounted

## Original Granular Sand Artworks for Cozy Sand Complete Arcade Campaign (Levels 51–100):
## - Destination 6: Valle de los Girasoles (Levels 51–60)
## - Destination 7: Oasis Dorado (Levels 61–70)
## - Destination 8: Ciudad de los Faroles (Levels 71–80)
## - Destination 9: Islas de las Nubes (Levels 81–90)
## - Destination 10: Hogar, dulce hogar (Levels 91–100)
##
## Every single pixel is an individual simulated sand particle using the 6 calibrated SandColorPalette
## colors with distinct silhouettes, varied bottom accessibility layers, and rich strategic color
## balance (no vanishing micro-accents) so all 50 puzzles support genuine multi-step planning!

# Destination 6: Valle de los Girasoles (51–60)
const ART_SUN_GIANT_FLOWER: String = "sun_giant_flower"
const ART_SUN_WINDMILL: String = "sun_windmill"
const ART_SUN_STRAW_HAT: String = "sun_straw_hat"
const ART_SUN_HONEY_BEE: String = "sun_honey_bee"
const ART_SUN_PICNIC_BASKET: String = "sun_picnic_basket"
const ART_SUN_TRACTOR: String = "sun_tractor"
const ART_SUN_SCARECROW: String = "sun_scarecrow"
const ART_SUN_HONEY_JAR: String = "sun_honey_jar"
const ART_SUN_FLOWER_CART: String = "sun_flower_cart"
const ART_SUN_VALLEY_SUNSET: String = "sun_valley_sunset"

# Destination 7: Oasis Dorado (61–70)
const ART_OASIS_PALM: String = "oasis_palm"
const ART_OASIS_CAMEL: String = "oasis_camel"
const ART_OASIS_LAMP: String = "oasis_lamp"
const ART_OASIS_TENT: String = "oasis_tent"
const ART_OASIS_SPRING: String = "oasis_spring"
const ART_OASIS_CACTUS: String = "oasis_cactus"
const ART_OASIS_COMPASS: String = "oasis_compass"
const ART_OASIS_PYRAMID: String = "oasis_pyramid"
const ART_OASIS_CRESCENT: String = "oasis_crescent"
const ART_OASIS_STARLIGHT: String = "oasis_starlight"

# Destination 8: Ciudad de los Faroles (71–80)
const ART_LANTERN_PAPER: String = "lantern_paper"
const ART_LANTERN_TRAM: String = "lantern_tram"
const ART_LANTERN_ROOF_CAT: String = "lantern_roof_cat"
const ART_LANTERN_CLOCK: String = "lantern_clock"
const ART_LANTERN_STREET: String = "lantern_street"
const ART_LANTERN_UMBRELLA: String = "lantern_umbrella"
const ART_LANTERN_RAMEN: String = "lantern_ramen"
const ART_LANTERN_SKY_FLOAT: String = "lantern_sky_float"
const ART_LANTERN_OVERLOOK: String = "lantern_overlook"
const ART_LANTERN_FESTIVAL: String = "lantern_festival"

# Destination 9: Islas de las Nubes (81–90)
const ART_CLOUD_BALLOON: String = "cloud_balloon"
const ART_CLOUD_ISLAND: String = "cloud_island"
const ART_CLOUD_RAINBOW: String = "cloud_rainbow"
const ART_CLOUD_KITE: String = "cloud_kite"
const ART_CLOUD_HARBOR: String = "cloud_harbor"
const ART_CLOUD_AIRSHIP: String = "cloud_airship"
const ART_CLOUD_STAR: String = "cloud_star"
const ART_CLOUD_SKY_MILL: String = "cloud_sky_mill"
const ART_CLOUD_BRIDGE: String = "cloud_bridge"
const ART_CLOUD_LIGHTHOUSE: String = "cloud_lighthouse"

# Destination 10: Hogar, dulce hogar (91–100)
const ART_HOME_KEY: String = "home_key"
const ART_HOME_MAILBOX: String = "home_mailbox"
const ART_HOME_CHERRY_POT: String = "home_cherry_pot"
const ART_HOME_TEAPOT: String = "home_teapot"
const ART_HOME_GARDEN: String = "home_garden"
const ART_HOME_WINDOW: String = "home_window"
const ART_HOME_ARMCHAIR_CAT: String = "home_armchair_cat"
const ART_HOME_PIE: String = "home_pie"
const ART_HOME_GARLAND: String = "home_garland"
const ART_HOME_FULL_ALBUM: String = "home_full_album"


static func has_key(key: String) -> bool:
	return key in [
		ART_SUN_GIANT_FLOWER, ART_SUN_WINDMILL, ART_SUN_STRAW_HAT, ART_SUN_HONEY_BEE, ART_SUN_PICNIC_BASKET,
		ART_SUN_TRACTOR, ART_SUN_SCARECROW, ART_SUN_HONEY_JAR, ART_SUN_FLOWER_CART, ART_SUN_VALLEY_SUNSET,
		ART_OASIS_PALM, ART_OASIS_CAMEL, ART_OASIS_LAMP, ART_OASIS_TENT, ART_OASIS_SPRING,
		ART_OASIS_CACTUS, ART_OASIS_COMPASS, ART_OASIS_PYRAMID, ART_OASIS_CRESCENT, ART_OASIS_STARLIGHT,
		ART_LANTERN_PAPER, ART_LANTERN_TRAM, ART_LANTERN_ROOF_CAT, ART_LANTERN_CLOCK, ART_LANTERN_STREET,
		ART_LANTERN_UMBRELLA, ART_LANTERN_RAMEN, ART_LANTERN_SKY_FLOAT, ART_LANTERN_OVERLOOK, ART_LANTERN_FESTIVAL,
		ART_CLOUD_BALLOON, ART_CLOUD_ISLAND, ART_CLOUD_RAINBOW, ART_CLOUD_KITE, ART_CLOUD_HARBOR,
		ART_CLOUD_AIRSHIP, ART_CLOUD_STAR, ART_CLOUD_SKY_MILL, ART_CLOUD_BRIDGE, ART_CLOUD_LIGHTHOUSE,
		ART_HOME_KEY, ART_HOME_MAILBOX, ART_HOME_CHERRY_POT, ART_HOME_TEAPOT, ART_HOME_GARDEN,
		ART_HOME_WINDOW, ART_HOME_ARMCHAIR_CAT, ART_HOME_PIE, ART_HOME_GARLAND, ART_HOME_FULL_ALBUM,
	]


static func populate_m7_artwork(sim: SandSimulation, key: String, p_seed: int) -> bool:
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
			sim.set_particle(x, y, cid, rng.randi_range(64, 218))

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
		# DESTINATION 6: VALLE DE LOS GIRASOLES (Levels 51–60)
		# ======================================================================
		ART_SUN_GIANT_FLOWER:
			# L51: Radiant giant sunflower with golden petals, warm seed heart & lush leaves over meadow
			var cid: int = C_SKY
			if ny >= 0.80:
				cid = C_MINT
			elif ny >= 0.72:
				cid = C_LEMON
			# Stem & side leaves
			if absf(nx - 0.50) < 0.045 and ny >= 0.54 and ny <= 0.88:
				cid = C_MINT
			if Vector2((nx - 0.34) * 1.1, (ny - 0.70) * 1.8).length() < 0.14 or Vector2((nx - 0.66) * 1.1, (ny - 0.67) * 1.8).length() < 0.14:
				cid = C_MINT
			# Radial petals + warm peach-lavender seed center
			var dx: float = nx - 0.50
			var dy: float = ny - 0.42
			var r: float = Vector2(dx, dy).length()
			var ang: float = atan2(dy, dx)
			var pr: float = 0.23 + 0.075 * cos(ang * 12.0)
			if r <= pr and r > 0.125:
				cid = C_LEMON if cos(ang * 12.0) > -0.2 else C_PEACH
			elif r <= 0.125:
				cid = C_PEACH if ((int(nx * 40.0) + int(ny * 40.0)) % 2 == 0) else C_LAV
			return cid

		ART_SUN_WINDMILL:
			# L52: Golden hilltop windmill with 4 sweeping timber sails over sunflower meadow
			var cid: int = C_SKY
			var hill_y: float = 0.76 - 0.08 * sin(nx * PI)
			if ny >= 0.86:
				cid = C_LEMON
			elif ny >= hill_y:
				cid = C_MINT
			# Tapered windmill tower
			var half_w: float = lerpf(0.09, 0.17, clampf((ny - 0.34) / 0.46, 0.0, 1.0))
			if ny >= 0.34 and ny <= 0.80 and absf(nx - 0.50) <= half_w:
				cid = C_PEACH
				if absf(nx - 0.50) < 0.055 and ny >= 0.64:
					cid = C_LAV
				elif absf(nx - 0.50) < 0.04 and ny >= 0.46 and ny <= 0.55:
					cid = C_SKY
			# Dome roof
			if Vector2((nx - 0.50) * 1.15, (ny - 0.34) * 1.25).length() <= 0.12 and ny <= 0.36:
				cid = C_PINK
			# 4 diagonal windmill sails around hub (0.50, 0.38)
			var sx: float = nx - 0.50
			var sy: float = ny - 0.38
			var sr: float = Vector2(sx, sy).length()
			if sr <= 0.31:
				var d1: float = absf(sx - sy) * 0.707
				var d2: float = absf(sx + sy) * 0.707
				if d1 < 0.038 or d2 < 0.038:
					cid = C_LEMON if sr > 0.07 else C_PINK
			return cid

		ART_SUN_STRAW_HAT:
			# L53: Summer woven straw sunhat with cherry ribbon & daisy flowers
			var cid: int = C_SKY
			if ny >= 0.78:
				cid = C_MINT
			# Wide curved brim
			if Vector2((nx - 0.50) * 0.92, (ny - 0.60) * 2.4).length() <= 0.38:
				cid = C_LEMON if ((int(nx * 28.0) + int(ny * 28.0)) % 3 != 0) else C_PEACH
			# Rounded crown
			if Vector2((nx - 0.50) * 1.15, (ny - 0.46) * 1.35).length() <= 0.25 and ny <= 0.58:
				cid = C_LEMON if ny < 0.48 else C_PEACH
			# Berry-pink ribbon band & flowing bow tails
			if ny >= 0.50 and ny <= 0.57 and absf(nx - 0.50) <= 0.22:
				cid = C_PINK
			if Vector2(nx - 0.68, ny - 0.54).length() <= 0.075 or Vector2(nx - 0.76, ny - 0.64).length() <= 0.065:
				cid = C_PINK
			if Vector2(nx - 0.32, ny - 0.52).length() <= 0.06:
				cid = C_LAV
			return cid

		ART_SUN_HONEY_BEE:
			# L54: Cheerful chubby golden honeybee with sparkling sky wings over flower patch
			var cid: int = C_SKY
			if ny >= 0.80:
				cid = C_MINT
			elif ny >= 0.70 and sin(nx * PI * 5.0) > 0.0:
				cid = C_PINK
			# Translucent sky-lavender wings
			if Vector2((nx - 0.43) * 1.3, (ny - 0.34) * 1.1).length() <= 0.14 or Vector2((nx - 0.59) * 1.3, (ny - 0.34) * 1.1).length() <= 0.14:
				cid = C_LAV
			# Plump striped honeybee oval body
			if Vector2((nx - 0.50) * 0.95, (ny - 0.54) * 1.35).length() <= 0.24:
				var stripe: int = int(floor((nx - 0.26) * 14.0))
				cid = C_LEMON if (stripe % 2 == 0) else C_PEACH
				if nx < 0.34:
					cid = C_LEMON
				if Vector2(nx - 0.33, ny - 0.51).length() < 0.032:
					cid = C_LAV
			return cid

		ART_SUN_PICNIC_BASKET:
			# L55 (Postcard #11): Woven meadow picnic basket overflowing with cherries, bread & sunflowers
			var cid: int = C_SKY
			if ny >= 0.80:
				cid = C_MINT
			elif ny >= 0.72:
				cid = C_LEMON
			# Arched basket handle
			var hr: float = Vector2(nx - 0.50, (ny - 0.46) * 1.05).length()
			if hr >= 0.21 and hr <= 0.27 and ny <= 0.48:
				cid = C_PEACH
			# Goodies peeking out of basket top (cherries + baguette + sunflower)
			if Vector2(nx - 0.36, ny - 0.46).length() <= 0.085 or Vector2(nx - 0.48, ny - 0.44).length() <= 0.09:
				cid = C_PINK
			if Vector2(nx - 0.63, ny - 0.45).length() <= 0.09:
				cid = C_LEMON
			# Woven trapezoid basket body
			var bw: float = lerpf(0.28, 0.21, clampf((ny - 0.48) / 0.34, 0.0, 1.0))
			if ny >= 0.48 and ny <= 0.82 and absf(nx - 0.50) <= bw:
				var weave: bool = ((int(nx * 24.0) + int(ny * 24.0)) % 2 == 0)
				cid = C_PEACH if weave else C_LEMON
				if ny <= 0.55:
					cid = C_PINK if (int(nx * 18.0) % 2 == 0) else C_LAV
			return cid

		ART_SUN_TRACTOR:
			# L56: Charming vintage countryside tractor rolling across sunny golden fields
			var cid: int = C_SKY
			if ny >= 0.82:
				cid = C_PEACH
			elif ny >= 0.70:
				cid = C_MINT
			# Tractor hood & cab
			if nx >= 0.22 and nx <= 0.56 and ny >= 0.48 and ny <= 0.72:
				cid = C_PINK
			if nx >= 0.50 and nx <= 0.76 and ny >= 0.30 and ny <= 0.72:
				cid = C_PINK
				if nx >= 0.55 and nx <= 0.71 and ny >= 0.35 and ny <= 0.51:
					cid = C_SKY
			if nx >= 0.46 and nx <= 0.80 and ny >= 0.26 and ny <= 0.31:
				cid = C_LEMON
			# Exhaust pipe
			if nx >= 0.30 and nx <= 0.35 and ny >= 0.32 and ny <= 0.49:
				cid = C_LAV
			# Big rear wheel & small front wheel
			var r_rear: float = Vector2(nx - 0.65, ny - 0.72).length()
			if r_rear <= 0.145:
				cid = C_LAV if r_rear > 0.075 else C_LEMON
			var r_front: float = Vector2(nx - 0.30, ny - 0.76).length()
			if r_front <= 0.095:
				cid = C_LAV if r_front > 0.048 else C_LEMON
			return cid

		ART_SUN_SCARECROW:
			# L57: Friendly pastel scarecrow with patched tunic & sunflower hat guarding fields
			var cid: int = C_SKY
			if ny >= 0.80:
				cid = C_LEMON
			elif ny >= 0.72:
				cid = C_MINT
			# Wooden post & outstretched arms
			if absf(nx - 0.50) < 0.045 and ny >= 0.38 and ny <= 0.90:
				cid = C_PEACH
			if ny >= 0.46 and ny <= 0.54 and nx >= 0.18 and nx <= 0.82:
				cid = C_MINT
			# Cozy patched tunic
			if ny >= 0.46 and ny <= 0.74 and absf(nx - 0.50) <= 0.15:
				cid = C_LAV if (nx < 0.50 and ny > 0.58) else C_PINK
			# Smiling head & pointed straw hat
			if Vector2(nx - 0.50, ny - 0.36).length() <= 0.10:
				cid = C_PEACH
			if ny >= 0.25 and ny <= 0.30 and absf(nx - 0.50) <= 0.22:
				cid = C_LEMON
			if ny >= 0.14 and ny <= 0.26 and absf(nx - 0.50) <= (ny - 0.14) * 1.25:
				cid = C_LEMON
			return cid

		ART_SUN_HONEY_JAR:
			# L58: Cozy golden glass jar of wildflower honey with gingham cloth lid & dipper
			var cid: int = C_SKY
			if ny >= 0.82:
				cid = C_MINT
			elif ny >= 0.74:
				cid = C_LAV
			# Rounded honey jar body
			if Vector2((nx - 0.50) * 1.05, (ny - 0.60) * 1.0).length() <= 0.26:
				cid = C_LEMON if ny < 0.58 else C_PEACH
				if ny >= 0.54 and ny <= 0.66 and absf(nx - 0.50) <= 0.17:
					cid = C_PINK
			# Cloth ruffled lid & ribbon
			if ny >= 0.28 and ny <= 0.39 and absf(nx - 0.50) <= 0.19:
				cid = C_PINK if ((int(nx * 24.0) + int(ny * 24.0)) % 2 == 0) else C_LAV
			if ny >= 0.38 and ny <= 0.43 and absf(nx - 0.50) <= 0.16:
				cid = C_MINT
			# Golden sun halo top-right
			if Vector2(nx - 0.80, ny - 0.22).length() <= 0.08:
				cid = C_LEMON
			return cid

		ART_SUN_FLOWER_CART:
			# L59: Wooden valley wagon overflowing with sunflowers, lavender & pink blossoms
			var cid: int = C_SKY
			if ny >= 0.82:
				cid = C_MINT
			# Overflowing flower mound
			for fl: Array in [[0.32, 0.46, 0.11, C_LEMON], [0.50, 0.40, 0.13, C_PINK], [0.68, 0.46, 0.11, C_LAV], [0.42, 0.48, 0.10, C_MINT], [0.58, 0.48, 0.10, C_LEMON]]:
				if Vector2(nx - float(fl[0]), ny - float(fl[1])).length() <= float(fl[2]):
					cid = int(fl[3])
			# Wooden cart box
			if nx >= 0.22 and nx <= 0.78 and ny >= 0.52 and ny <= 0.74:
				cid = C_PEACH
				if ny >= 0.61 and ny <= 0.64:
					cid = C_LEMON
			# Twin spoked wagon wheels
			for wx: float in [0.34, 0.66]:
				var wr: float = Vector2(nx - wx, ny - 0.76).length()
				if wr <= 0.105:
					cid = C_LAV if wr > 0.055 else C_LEMON
			return cid

		ART_SUN_VALLEY_SUNSET:
			# L60 (Postcard #12): Golden sunset over rolling sunflower valley hills & radiant sun
			var cid: int = C_LAV if ny < 0.26 else (C_PINK if ny < 0.44 else C_PEACH)
			if Vector2(nx - 0.50, ny - 0.46).length() <= 0.17:
				cid = C_LEMON
			# Layered rolling golden & mint hills
			var h1: float = 0.60 + 0.07 * sin(nx * PI * 2.2)
			var h2: float = 0.74 + 0.06 * cos(nx * PI * 2.5 + 0.8)
			if ny >= h2:
				cid = C_LEMON if ((int(nx * 16.0) + int(ny * 16.0)) % 3 == 0) else C_MINT
			elif ny >= h1:
				cid = C_MINT
			if ny >= 0.86:
				cid = C_SKY
			return cid

		# ======================================================================
		# DESTINATION 7: OASIS DORADO (Levels 61–70)
		# ======================================================================
		ART_OASIS_PALM:
			# L61: Graceful oasis date palms framing a shimmering turquoise spring & golden dunes
			var cid: int = C_SKY
			if ny >= 0.82:
				cid = C_LEMON
			elif ny >= 0.68:
				cid = C_PEACH
			# Turquoise oasis spring pool at bottom center
			if Vector2((nx - 0.50) * 0.9, (ny - 0.82) * 2.6).length() <= 0.26:
				cid = C_SKY
			# Curved trunk
			var trunk_x: float = 0.44 + 0.10 * sin((ny - 0.34) * PI)
			if ny >= 0.34 and ny <= 0.78 and absf(nx - trunk_x) <= 0.045:
				cid = C_PEACH
			# Lush palm frond canopy
			for ang_d: float in [-2.6, -1.9, -1.2, -0.5, 0.2, 0.8]:
				var fx: float = 0.47 + cos(ang_d) * 0.18
				var fy: float = 0.34 + sin(ang_d) * 0.12
				if Vector2((nx - fx) * 1.1, (ny - fy) * 1.5).length() <= 0.11:
					cid = C_MINT
			if Vector2(nx - 0.80, ny - 0.22).length() <= 0.095:
				cid = C_LEMON
			if Vector2(nx - 0.47, ny - 0.38).length() <= 0.055:
				cid = C_PINK
			return cid

		ART_OASIS_CAMEL:
			# L62: Friendly desert dromedary with colorful woven saddle walking across golden dunes
			var cid: int = C_SKY
			if ny >= 0.82:
				cid = C_PEACH
			elif ny >= 0.74:
				cid = C_LEMON
			# Legs
			for lx: float in [0.34, 0.44, 0.58, 0.68]:
				if absf(nx - lx) <= 0.032 and ny >= 0.58 and ny <= 0.82:
					cid = C_PEACH
			# Body + hump + curved neck & head
			if Vector2((nx - 0.52) * 0.9, (ny - 0.56) * 1.45).length() <= 0.20:
				cid = C_PEACH
			if Vector2(nx - 0.52, ny - 0.42).length() <= 0.13:
				cid = C_PEACH
			if Vector2((nx - 0.52) * 1.1, (ny - 0.46) * 1.4).length() <= 0.12:
				cid = C_PINK if (int(ny * 26.0) % 2 == 0) else C_LAV
			if nx >= 0.22 and nx <= 0.36 and ny >= 0.34 and ny <= 0.58:
				if absf(nx - (0.32 - (0.58 - ny) * 0.3)) <= 0.048:
					cid = C_PEACH
			if Vector2((nx - 0.23) * 1.0, (ny - 0.34) * 1.4).length() <= 0.075:
				cid = C_PEACH
			if Vector2(nx - 0.80, ny - 0.22).length() <= 0.085:
				cid = C_LEMON
			if ny >= 0.88:
				cid = C_MINT
			return cid

		ART_OASIS_LAMP:
			# L63: Ornate golden genie lamp glowing with lavender-sky stardust swirl
			var cid: int = C_LAV if ny < 0.52 else C_SKY
			if ny >= 0.80:
				cid = C_PEACH
			# Magical swirling mist above spout
			var mist_x: float = 0.56 + 0.10 * sin((ny - 0.16) * PI * 3.0)
			if ny >= 0.16 and ny <= 0.50 and absf(nx - mist_x) <= 0.095:
				cid = C_MINT if (ny < 0.33) else C_PINK
			# Golden lamp vessel, spout, handle & pedestal
			if Vector2((nx - 0.48) * 0.92, (ny - 0.65) * 1.55).length() <= 0.21:
				cid = C_LEMON if ny < 0.65 else C_PEACH
			if nx >= 0.62 and nx <= 0.82 and absf(ny - (0.62 - (nx - 0.62) * 0.55)) <= 0.045:
				cid = C_LEMON
			if Vector2(nx - 0.26, ny - 0.62).length() <= 0.085 and Vector2(nx - 0.26, ny - 0.62).length() >= 0.045:
				cid = C_LEMON
			if ny >= 0.74 and ny <= 0.82 and absf(nx - 0.48) <= 0.12:
				cid = C_LEMON
			return cid

		ART_OASIS_TENT:
			# L64: Striped desert nomad pavilion with cozy lantern entrance & starry sky
			var cid: int = C_LAV if ny < 0.42 else C_SKY
			if ny >= 0.78:
				cid = C_PEACH
			elif ny >= 0.70:
				cid = C_LEMON
			# Pointed pavilion roof & striped canopy
			if ny >= 0.26 and ny <= 0.52 and absf(nx - 0.50) <= (ny - 0.24) * 1.35:
				cid = C_PINK if (int(floor(nx * 14.0)) % 2 == 0) else C_LEMON
			if ny >= 0.52 and ny <= 0.78 and absf(nx - 0.50) <= 0.32:
				cid = C_PINK if (int(floor(nx * 12.0)) % 2 == 0) else C_MINT
				if absf(nx - 0.50) <= 0.11 and ny >= 0.56:
					cid = C_LAV
					if Vector2(nx - 0.50, ny - 0.66).length() <= 0.055:
						cid = C_LEMON
			return cid

		ART_OASIS_SPRING:
			# L65 (Postcard #13): Crystal oasis spring lagoon surrounded by green palms & golden sand
			var cid: int = C_SKY
			if ny >= 0.46:
				cid = C_LEMON if ny < 0.66 else C_PEACH
			# Shimmering oasis water basin
			if Vector2((nx - 0.50) * 0.85, (ny - 0.68) * 1.85).length() <= 0.30:
				cid = C_SKY if ny < 0.68 else C_MINT
			# Lush palm clusters flanking left & right banks
			if Vector2(nx - 0.22, ny - 0.44).length() <= 0.13 or Vector2(nx - 0.78, ny - 0.44).length() <= 0.13:
				cid = C_MINT
			if Vector2(nx - 0.50, ny - 0.24).length() <= 0.10:
				cid = C_LEMON
			if Vector2(nx - 0.32, ny - 0.58).length() <= 0.065 or Vector2(nx - 0.68, ny - 0.58).length() <= 0.065:
				cid = C_PINK
			if ny >= 0.88:
				cid = C_LAV
			return cid

		ART_OASIS_CACTUS:
			# L66: Blooming desert saguaro cactus topped with bright pink blossoms
			var cid: int = C_SKY if ny < 0.48 else C_LEMON
			if ny >= 0.78:
				cid = C_PEACH
			# Main vertical cactus trunk
			if absf(nx - 0.50) <= 0.095 and ny >= 0.26 and ny <= 0.82:
				cid = C_MINT
			# Left & right raised cactus arms
			if nx >= 0.24 and nx <= 0.42 and ny >= 0.50 and ny <= 0.60:
				cid = C_MINT
			if absf(nx - 0.28) <= 0.065 and ny >= 0.34 and ny <= 0.56:
				cid = C_MINT
			if nx >= 0.58 and nx <= 0.76 and ny >= 0.44 and ny <= 0.54:
				cid = C_MINT
			if absf(nx - 0.72) <= 0.065 and ny >= 0.30 and ny <= 0.50:
				cid = C_MINT
			# Pink desert blossoms on tips
			for bl: Array in [[0.50, 0.24, 0.07], [0.28, 0.32, 0.055], [0.72, 0.28, 0.055]]:
				if Vector2(nx - float(bl[0]), ny - float(bl[1])).length() <= float(bl[2]):
					cid = C_PINK
			if ny >= 0.88:
				cid = C_LAV
			return cid

		ART_OASIS_COMPASS:
			# L67: Golden traveler's compass rose pointing across desert skies
			var cid: int = C_SKY if ny < 0.55 else C_PEACH
			var dx: float = nx - 0.50
			var dy: float = ny - 0.52
			var r: float = Vector2(dx, dy).length()
			if r <= 0.33:
				cid = C_LEMON if r >= 0.27 else C_LAV
				# 4-point compass star needle
				var star_d: float = minf(absf(dx) * 2.2 + absf(dy) * 0.55, absf(dy) * 2.2 + absf(dx) * 0.55)
				if star_d <= 0.16 and r <= 0.25:
					cid = C_PINK if (dy < 0.0) else C_MINT
				if r <= 0.065:
					cid = C_LEMON
			if ny >= 0.86:
				cid = C_MINT
			return cid

		ART_OASIS_PYRAMID:
			# L68: Twin sunlit golden desert pyramids under bright azure sky & crescent oasis
			var cid: int = C_SKY
			if ny >= 0.78:
				cid = C_PEACH
			# Back secondary pyramid
			if ny >= 0.38 and ny <= 0.78 and absf(nx - 0.70) <= (ny - 0.38) * 0.75:
				cid = C_PEACH if nx > 0.70 else C_LEMON
			# Main foreground golden pyramid
			if ny >= 0.24 and ny <= 0.78 and absf(nx - 0.42) <= (ny - 0.24) * 0.80:
				cid = C_LEMON if nx < 0.42 else C_PEACH
			if Vector2(nx - 0.80, ny - 0.22).length() <= 0.085:
				cid = C_PINK
			if ny >= 0.87:
				cid = C_MINT if nx < 0.55 else C_LAV
			return cid

		ART_OASIS_CRESCENT:
			# L69: Golden crescent moon floating above smooth desert dunes & glowing stars
			var cid: int = C_LAV if ny < 0.56 else C_SKY
			# Crescent moon
			if Vector2(nx - 0.46, ny - 0.34).length() <= 0.18 and Vector2(nx - 0.54, ny - 0.30).length() > 0.14:
				cid = C_LEMON
			# Sweeping layered dunes
			var d1: float = 0.60 + 0.08 * sin(nx * PI * 2.0)
			var d2: float = 0.76 + 0.06 * cos(nx * PI * 2.2)
			if ny >= d2:
				cid = C_PEACH
			elif ny >= d1:
				cid = C_LEMON
			if Vector2(nx - 0.74, ny - 0.26).length() <= 0.055 or Vector2(nx - 0.24, ny - 0.28).length() <= 0.045:
				cid = C_PINK
			if ny >= 0.88:
				cid = C_MINT
			return cid

		ART_OASIS_STARLIGHT:
			# L70 (Postcard #14): Starlit desert oasis reflection with lantern glow & twin dunes
			var cid: int = C_LAV
			if ny >= 0.54:
				cid = C_PEACH
			# Mirror oasis water reflecting starry moon
			if ny >= 0.68 and ny <= 0.86 and absf(nx - 0.50) <= 0.32:
				cid = C_SKY
				if absf(nx - 0.50) <= 0.09 and ny <= 0.80:
					cid = C_LEMON
			if Vector2(nx - 0.50, ny - 0.32).length() <= 0.13:
				cid = C_LEMON
			if Vector2(nx - 0.22, ny - 0.54).length() <= 0.12 or Vector2(nx - 0.78, ny - 0.54).length() <= 0.12:
				cid = C_MINT
			if Vector2(nx - 0.26, ny - 0.24).length() <= 0.05 or Vector2(nx - 0.76, ny - 0.26).length() <= 0.05:
				cid = C_PINK
			if ny >= 0.86:
				cid = C_PINK if nx < 0.5 else C_MINT
			return cid

		# ======================================================================
		# DESTINATION 8: CIUDAD DE LOS FAROLES (Levels 71–80)
		# ======================================================================
		ART_LANTERN_PAPER:
			# L71: Warm glowing red-gold festival paper lantern hanging in twilight sky
			var cid: int = C_LAV if ny < 0.62 else C_SKY
			if ny >= 0.84:
				cid = C_MINT
			# Hanging cord & top/bottom lacquer caps
			if absf(nx - 0.50) <= 0.025 and ny <= 0.24:
				cid = C_LEMON
			if ny >= 0.22 and ny <= 0.28 and absf(nx - 0.50) <= 0.14:
				cid = C_LEMON
			if ny >= 0.68 and ny <= 0.74 and absf(nx - 0.50) <= 0.14:
				cid = C_LEMON
			# Plump ribbed paper lantern body with warm inner glow
			if Vector2((nx - 0.50) * 0.92, (ny - 0.48) * 1.1).length() <= 0.25:
				cid = C_PINK
				if Vector2(nx - 0.50, ny - 0.48).length() <= 0.13:
					cid = C_LEMON
				elif absf(ny - 0.38) < 0.018 or absf(ny - 0.58) < 0.018:
					cid = C_PEACH
			# Hanging tassel
			if absf(nx - 0.50) <= 0.04 and ny >= 0.74 and ny <= 0.86:
				cid = C_PEACH
			return cid

		ART_LANTERN_TRAM:
			# L72: Cozy hillside twilight streetcar with warm lit windows & glowing overhead wire
			var cid: int = C_LAV if ny < 0.56 else C_SKY
			if ny >= 0.80:
				cid = C_PEACH
			# Tram body
			if nx >= 0.18 and nx <= 0.82 and ny >= 0.34 and ny <= 0.76:
				cid = C_PINK if ny < 0.58 else C_MINT
				# Warm lit passenger windows
				for wx: float in [0.28, 0.43, 0.57, 0.72]:
					if absf(nx - wx) <= 0.055 and ny >= 0.40 and ny <= 0.54:
						cid = C_LEMON
			# Roof pantograph
			if ny >= 0.24 and ny <= 0.34 and absf(nx - 0.50) <= 0.14:
				cid = C_LEMON
			if ny >= 0.75 and ny <= 0.82 and (absf(nx - 0.30) <= 0.06 or absf(nx - 0.70) <= 0.06):
				cid = C_LAV
			return cid

		ART_LANTERN_ROOF_CAT:
			# L73: Silhouette of a cozy rooftop kitty watching floating sky lanterns beside the moon
			var cid: int = C_LAV
			# Big glowing twilight moon
			if Vector2(nx - 0.72, ny - 0.28).length() <= 0.15:
				cid = C_LEMON
			# Sloped tiled roof across bottom
			if ny >= 0.70 + (nx - 0.50) * 0.20:
				cid = C_PEACH if ny < 0.84 else C_MINT
			# Cute seated kitty on roof
			if Vector2((nx - 0.42) * 1.1, (ny - 0.60) * 0.95).length() <= 0.14:
				cid = C_PINK
			if Vector2(nx - 0.42, ny - 0.42).length() <= 0.10:
				cid = C_PINK
			# Pointy cat ears
			if ny >= 0.28 and ny <= 0.38 and (absf(nx - 0.35) <= (ny - 0.28) * 0.6 or absf(nx - 0.49) <= (ny - 0.28) * 0.6):
				cid = C_PINK
			# Floating paper lantern glow
			if Vector2(nx - 0.22, ny - 0.30).length() <= 0.065:
				cid = C_SKY
			if ny >= 0.88:
				cid = C_SKY
			return cid

		ART_LANTERN_CLOCK:
			# L74: Enchanted twilight clock tower with glowing golden clockface & spires
			var cid: int = C_LAV if ny < 0.54 else C_SKY
			if ny >= 0.82:
				cid = C_MINT
			# Tower masonry & pitched roof
			if absf(nx - 0.50) <= 0.18 and ny >= 0.34 and ny <= 0.84:
				cid = C_PEACH
			if ny >= 0.16 and ny <= 0.35 and absf(nx - 0.50) <= (ny - 0.15) * 1.1:
				cid = C_PINK
			# Illuminated round clock face
			var cr: float = Vector2(nx - 0.50, ny - 0.52).length()
			if cr <= 0.135:
				cid = C_LEMON
				if (absf(nx - 0.50) < 0.018 and ny <= 0.52 and ny >= 0.42) or (absf(ny - 0.52) < 0.018 and nx >= 0.50 and nx <= 0.59):
					cid = C_LAV
			return cid

		ART_LANTERN_STREET:
			# L75 (Postcard #15): Perspective alleyway draped with warm festival lanterns & glowing shops
			var cid: int = C_LAV
			# Perspective shop fronts flanking left & right
			if nx < 0.28 and ny >= 0.34:
				cid = C_PEACH if (ny < 0.58 or ny > 0.72) else C_LEMON
			elif nx > 0.72 and ny >= 0.34:
				cid = C_PEACH if (ny < 0.58 or ny > 0.72) else C_LEMON
			# Cobblestone lane receding to center horizon
			if ny >= 0.64 and nx >= 0.24 and nx <= 0.76:
				cid = C_SKY if ny < 0.82 else C_MINT
			# Glowing festive string lanterns draped overhead
			for lx: float in [0.26, 0.42, 0.58, 0.74]:
				var ly: float = 0.28 + 0.08 * sin(lx * PI)
				if Vector2(nx - lx, ny - ly).length() <= 0.075:
					cid = C_PINK if (int(lx * 10.0) % 2 == 0) else C_LEMON
			return cid

		ART_LANTERN_UMBRELLA:
			# L76: Rainy evening pastel umbrella reflecting warm lantern light on wet cobblestones
			var cid: int = C_SKY if ny < 0.66 else C_LAV
			if ny >= 0.82:
				cid = C_MINT
			# Umbrella handle
			if absf(nx - 0.50) <= 0.025 and ny >= 0.46 and ny <= 0.80:
				cid = C_PEACH
			# Domed colorful umbrella canopy
			if Vector2((nx - 0.50) * 0.88, (ny - 0.54) * 1.25).length() <= 0.34 and ny <= 0.56:
				var seg: int = int(floor((nx - 0.16) * 7.5))
				cid = C_PINK if (seg % 2 == 0) else C_LEMON
			# Warm puddle glow below
			if Vector2((nx - 0.50) * 0.9, (ny - 0.86) * 3.0).length() <= 0.28:
				cid = C_PEACH
			return cid

		ART_LANTERN_RAMEN:
			# L77: Steaming cozy midnight bowl of lantern-alley ramen with golden broth & chopsticks
			var cid: int = C_LAV if ny < 0.58 else C_SKY
			if ny >= 0.82:
				cid = C_PEACH
			# Rising steam curls
			for sx: float in [0.36, 0.50, 0.64]:
				if ny >= 0.18 and ny <= 0.44 and absf(nx - (sx + 0.03 * sin(ny * 22.0))) <= 0.032:
					cid = C_SKY
			# Golden broth & toppings (egg + naruto + greens)
			if Vector2((nx - 0.50) * 0.9, (ny - 0.52) * 2.2).length() <= 0.27:
				cid = C_LEMON
				if Vector2(nx - 0.38, ny - 0.50).length() <= 0.065:
					cid = C_MINT
				if Vector2(nx - 0.60, ny - 0.50).length() <= 0.065:
					cid = C_PEACH
			# Ceramic ramen bowl
			if Vector2((nx - 0.50) * 0.92, (ny - 0.56) * 1.05).length() <= 0.30 and ny >= 0.52:
				cid = C_PINK
				if ny >= 0.60 and ny <= 0.65:
					cid = C_LEMON
			return cid

		ART_LANTERN_SKY_FLOAT:
			# L78: Three glowing sky lanterns drifting upward over twilight rooftops
			var cid: int = C_LAV
			if ny >= 0.78:
				cid = C_MINT if nx < 0.5 else C_SKY
			for sl: Array in [[0.50, 0.36, 0.14, C_PEACH], [0.24, 0.54, 0.10, C_PINK], [0.76, 0.50, 0.10, C_LEMON]]:
				var cx: float = float(sl[0])
				var cy: float = float(sl[1])
				var rad: float = float(sl[2])
				if absf(nx - cx) <= rad and ny >= cy - rad * 1.15 and ny <= cy + rad * 0.95:
					cid = int(sl[3])
					if Vector2(nx - cx, ny - (cy + rad * 0.3)).length() <= rad * 0.55:
						cid = C_LEMON
			return cid

		ART_LANTERN_OVERLOOK:
			# L79: Rooftop balcony railing overlooking twinkling hillside town & starry bay
			var cid: int = C_LAV
			if ny >= 0.44 and ny <= 0.68:
				cid = C_SKY
			# Hillside lit houses
			if ny >= 0.56 and ny <= 0.74:
				cid = C_PEACH if (int(nx * 10.0) % 2 == 0) else C_PINK
				if (int(nx * 24.0) % 3 == 0) and ny >= 0.61 and ny <= 0.68:
					cid = C_LEMON
			# Foreground wooden veranda railing & lantern posts
			if ny >= 0.74:
				cid = C_MINT if ny >= 0.84 else C_PEACH
			if Vector2(nx - 0.22, ny - 0.34).length() <= 0.08 or Vector2(nx - 0.78, ny - 0.34).length() <= 0.08:
				cid = C_LEMON
			return cid

		ART_LANTERN_FESTIVAL:
			# L80 (Postcard #16): Grand Lantern City Night Festival — radiant archway & fireworks!
			var cid: int = C_LAV
			if ny >= 0.78:
				cid = C_SKY if nx < 0.5 else C_MINT
			# Golden fireworks burst top center
			var fdx: float = nx - 0.50
			var fdy: float = ny - 0.32
			var fr: float = Vector2(fdx, fdy).length()
			if fr <= 0.22 and sin(atan2(fdy, fdx) * 10.0) > 0.15:
				cid = C_LEMON if fr < 0.13 else C_PINK
			# Glowing festival pavilion archway below
			if ny >= 0.54 and ny <= 0.78 and (absf(nx - 0.26) <= 0.07 or absf(nx - 0.74) <= 0.07):
				cid = C_PEACH
			if ny >= 0.48 and ny <= 0.56 and nx >= 0.16 and nx <= 0.84:
				cid = C_PINK
			if Vector2(nx - 0.50, ny - 0.66).length() <= 0.10:
				cid = C_LEMON
			return cid

		# ======================================================================
		# DESTINATION 9: ISLAS DE LAS NUBES (Levels 81–90)
		# ======================================================================
		ART_CLOUD_BALLOON:
			# L81: Striped pastel hot air balloon floating above fluffy white clouds
			var cid: int = C_SKY
			# Fluffy lower cloud deck
			for cl: Array in [[0.20, 0.84, 0.15], [0.42, 0.86, 0.17], [0.64, 0.85, 0.16], [0.84, 0.84, 0.14]]:
				if Vector2(nx - float(cl[0]), ny - float(cl[1])).length() <= float(cl[2]):
					cid = C_LAV if ny > 0.86 else C_LEMON
			# Striped balloon envelope
			var br: float = Vector2((nx - 0.50) * 1.05, (ny - 0.42) * 0.92).length()
			if br <= 0.26:
				var band: int = int(floor((nx - 0.24) * 10.0)) % 3
				cid = C_PINK if band == 0 else (C_LEMON if band == 1 else C_MINT)
			# Wicker basket below
			if ny >= 0.68 and ny <= 0.77 and absf(nx - 0.50) <= 0.075:
				cid = C_PEACH
			return cid

		ART_CLOUD_ISLAND:
			# L82: Lush green floating sky island with cascading waterfall & tiny cottage
			var cid: int = C_SKY
			if ny >= 0.84:
				cid = C_LAV
			# Hanging earthen island cone
			if ny >= 0.54 and ny <= 0.84 and absf(nx - 0.50) <= (0.85 - ny) * 1.15:
				cid = C_PEACH
				if absf(nx - 0.58) <= 0.055:
					cid = C_SKY
			# Lush emerald hilltop cap
			if Vector2((nx - 0.50) * 0.82, (ny - 0.50) * 2.2).length() <= 0.30:
				cid = C_MINT
			# Tiny pastel roof cottage & golden sun
			if absf(nx - 0.42) <= 0.09 and ny >= 0.34 and ny <= 0.46:
				cid = C_LEMON if ny > 0.39 else C_PINK
			if Vector2(nx - 0.78, ny - 0.22).length() <= 0.09:
				cid = C_LEMON
			return cid

		ART_CLOUD_RAINBOW:
			# L83: Radiant pastel rainbow arching between twin fluffy sky clouds
			var cid: int = C_SKY
			var rr: float = Vector2(nx - 0.50, ny - 0.72).length()
			if ny <= 0.72:
				if rr >= 0.34 and rr < 0.41:
					cid = C_PINK
				elif rr >= 0.27 and rr < 0.34:
					cid = C_PEACH
				elif rr >= 0.20 and rr < 0.27:
					cid = C_LEMON
				elif rr >= 0.13 and rr < 0.20:
					cid = C_MINT
				elif rr >= 0.07 and rr < 0.13:
					cid = C_LAV
			# Twin billowy clouds at base of rainbow
			for cl: Array in [[0.22, 0.76, 0.15], [0.34, 0.78, 0.13], [0.78, 0.76, 0.15], [0.66, 0.78, 0.13]]:
				if Vector2(nx - float(cl[0]), ny - float(cl[1])).length() <= float(cl[2]):
					cid = C_LAV if ny > 0.80 else C_LEMON
			return cid

		ART_CLOUD_KITE:
			# L84: Joyful diamond sky-kite with ribbon bows soaring through bright clouds
			var cid: int = C_SKY
			if ny >= 0.80:
				cid = C_MINT if nx < 0.5 else C_LAV
			# Flowing curved tail
			var tail_x: float = 0.50 + 0.12 * sin((ny - 0.52) * PI * 3.0)
			if ny >= 0.52 and ny <= 0.84 and absf(nx - tail_x) <= 0.03:
				cid = C_PEACH
			# 4-quadrant diamond kite
			var kd: float = absf(nx - 0.50) * 1.15 + absf(ny - 0.36) * 0.95
			if kd <= 0.24:
				if nx < 0.50 and ny < 0.36:
					cid = C_PINK
				elif nx >= 0.50 and ny < 0.36:
					cid = C_LEMON
				elif nx < 0.50 and ny >= 0.36:
					cid = C_MINT
				else:
					cid = C_PEACH
			return cid

		ART_CLOUD_HARBOR:
			# L85 (Postcard #17): Floating sky harbor pier, moored sail-skiff & sea of clouds
			var cid: int = C_SKY
			if ny >= 0.76:
				cid = C_LAV if ny >= 0.85 else C_LEMON
			# Wooden sky pier deck
			if nx >= 0.14 and nx <= 0.62 and ny >= 0.62 and ny <= 0.76:
				cid = C_PEACH
			# Moored cloud skiff & pastel sail
			if nx >= 0.56 and nx <= 0.86 and ny >= 0.64 and ny <= 0.74:
				cid = C_MINT
			if ny >= 0.30 and ny <= 0.62 and nx >= 0.68 and nx <= 0.68 + (ny - 0.30) * 0.55:
				cid = C_PINK
			if Vector2(nx - 0.26, ny - 0.30).length() <= 0.11:
				cid = C_LEMON
			return cid

		ART_CLOUD_AIRSHIP:
			# L86: Charming cozy zeppelin sky-cruiser gliding past sunset cloud banks
			var cid: int = C_SKY if ny < 0.60 else C_LAV
			if ny >= 0.82:
				cid = C_MINT
			# Rounded airship hull with cheerful stripes
			if Vector2((nx - 0.50) * 0.78, (ny - 0.44) * 1.45).length() <= 0.26:
				cid = C_PINK if absf(ny - 0.44) < 0.06 else C_LEMON
			# Tail fins
			if nx >= 0.74 and nx <= 0.86 and absf(ny - 0.44) <= 0.14:
				cid = C_PEACH
			# Passenger gondola
			if nx >= 0.38 and nx <= 0.62 and ny >= 0.62 and ny <= 0.72:
				cid = C_PEACH
				if absf(nx - 0.50) <= 0.08 and ny >= 0.65 and ny <= 0.69:
					cid = C_SKY
			return cid

		ART_CLOUD_STAR:
			# L87: Golden wishing shooting star sweeping a pastel comet tail across twilight clouds
			var cid: int = C_LAV if ny < 0.55 else C_SKY
			if ny >= 0.80:
				cid = C_MINT
			# Sweeping rainbow comet trail
			var tr_y: float = 0.46 + (0.66 - nx) * 0.34
			if nx <= 0.64 and absf(ny - tr_y) <= 0.11:
				cid = C_PINK if ny < tr_y - 0.03 else (C_PEACH if ny < tr_y + 0.03 else C_LEMON)
			# 5-pointed star head at (0.66, 0.42)
			var sdx: float = nx - 0.66
			var sdy: float = ny - 0.42
			var sr: float = Vector2(sdx, sdy).length()
			var sang: float = atan2(sdy, sdx) - PI * 0.5
			if sr <= 0.14 + 0.08 * cos(sang * 5.0):
				cid = C_LEMON
			return cid

		ART_CLOUD_SKY_MILL:
			# L88: Floating sky windmill turning gently in the cloud breeze
			var cid: int = C_SKY
			if ny >= 0.78:
				cid = C_MINT if ny < 0.86 else C_PEACH
			# Tower
			if absf(nx - 0.50) <= 0.11 and ny >= 0.40 and ny <= 0.78:
				cid = C_LAV
			if Vector2(nx - 0.50, ny - 0.40).length() <= 0.11:
				cid = C_PINK
			# Vertical + horizontal sails
			var dx: float = nx - 0.50
			var dy: float = ny - 0.42
			if (absf(dx) <= 0.04 and absf(dy) <= 0.28) or (absf(dy) <= 0.04 and absf(dx) <= 0.28):
				cid = C_LEMON
			return cid

		ART_CLOUD_BRIDGE:
			# L89: Hanging wooden cloud-bridge connecting two floating green islands
			var cid: int = C_SKY
			if ny >= 0.82:
				cid = C_LAV
			# Twin left & right floating islands
			if Vector2((nx - 0.16) * 1.1, (ny - 0.62) * 1.4).length() <= 0.18:
				cid = C_MINT if ny < 0.64 else C_PEACH
			if Vector2((nx - 0.84) * 1.1, (ny - 0.62) * 1.4).length() <= 0.18:
				cid = C_MINT if ny < 0.64 else C_PEACH
			# Catenary hanging bridge planks & pink guide ropes
			var br_y: float = 0.58 + 0.12 * (1.0 - pow((nx - 0.50) * 2.6, 2.0))
			if nx >= 0.22 and nx <= 0.78:
				if absf(ny - br_y) <= 0.045:
					cid = C_PEACH
				elif absf(ny - (br_y - 0.11)) <= 0.025:
					cid = C_PINK
			if Vector2(nx - 0.50, ny - 0.24).length() <= 0.11:
				cid = C_LEMON
			return cid

		ART_CLOUD_LIGHTHOUSE:
			# L90 (Postcard #18): Pastel Sky Lighthouse beaming golden light over sunset clouds!
			var cid: int = C_SKY if ny < 0.48 else C_LAV
			# Twin sweeping golden beacon beams
			if ny >= 0.22 and ny <= 0.42 and absf(ny - 0.32) <= absf(nx - 0.50) * 0.32:
				cid = C_LEMON
			# Striped lighthouse tower
			var tw: float = lerpf(0.08, 0.14, clampf((ny - 0.34) / 0.44, 0.0, 1.0))
			if ny >= 0.34 and ny <= 0.78 and absf(nx - 0.50) <= tw:
				cid = C_PINK if (int(floor(ny * 11.0)) % 2 == 0) else C_PEACH
			if ny >= 0.24 and ny <= 0.34 and absf(nx - 0.50) <= 0.09:
				cid = C_LEMON
			if Vector2(nx - 0.50, ny - 0.24).length() <= 0.09 and ny <= 0.25:
				cid = C_PINK
			# Green cloud island base
			if ny >= 0.76:
				cid = C_MINT if ny < 0.85 else C_PEACH
			return cid

		# ======================================================================
		# DESTINATION 10: HOGAR, DULCE HOGAR (Levels 91–100)
		# ======================================================================
		ART_HOME_KEY:
			# L91: Ornate golden heart-bow cottage key on a cozy welcome mat
			var cid: int = C_SKY if ny < 0.56 else C_MINT
			if ny >= 0.80:
				cid = C_LAV
			# Heart-shaped key bow on left
			var hx: float = nx - 0.34
			var hy: float = ny - 0.48
			if Vector2(hx - 0.05, hy + 0.04).length() <= 0.10 or Vector2(hx + 0.05, hy + 0.04).length() <= 0.10 or (absf(hx) <= 0.14 - maxf(0.0, hy) * 0.85 and hy >= -0.02 and hy <= 0.15):
				cid = C_LEMON
				if Vector2(hx, hy).length() <= 0.055:
					cid = C_PINK
			# Key shaft & teeth
			if nx >= 0.44 and nx <= 0.80 and absf(ny - 0.48) <= 0.045:
				cid = C_LEMON
			if (nx >= 0.64 and nx <= 0.70 or nx >= 0.74 and nx <= 0.80) and ny >= 0.50 and ny <= 0.64:
				cid = C_PEACH
			return cid

		ART_HOME_MAILBOX:
			# L92: Charming pastel garden mailbox overflowing with Camila's travel postcards!
			var cid: int = C_SKY
			if ny >= 0.78:
				cid = C_MINT
			# Wooden mailbox post
			if absf(nx - 0.50) <= 0.055 and ny >= 0.56 and ny <= 0.88:
				cid = C_PEACH
			# Rounded mailbox body
			if nx >= 0.24 and nx <= 0.76 and ny >= 0.34 and ny <= 0.60:
				cid = C_PINK
			if Vector2(nx - 0.36, ny - 0.44).length() <= 0.14:
				cid = C_LAV
			# Postcards peeking out the open front door + raised flag
			if nx >= 0.66 and nx <= 0.84 and ny >= 0.38 and ny <= 0.52:
				cid = C_LEMON
			if nx >= 0.52 and nx <= 0.58 and ny >= 0.20 and ny <= 0.38:
				cid = C_LEMON
			return cid

		ART_HOME_CHERRY_POT:
			# L93: Potted cherry-blossom bonsai with plump red cherries (Camila's signature motif!)
			var cid: int = C_SKY if ny < 0.68 else C_LEMON
			if ny >= 0.82:
				cid = C_LAV
			# Terracotta flower pot
			var pw: float = lerpf(0.20, 0.14, clampf((ny - 0.62) / 0.22, 0.0, 1.0))
			if ny >= 0.62 and ny <= 0.84 and absf(nx - 0.50) <= pw:
				cid = C_PEACH
			# Cozy leafy shrub & bright red cherries
			if Vector2((nx - 0.50) * 0.95, (ny - 0.42) * 1.05).length() <= 0.24:
				cid = C_MINT
			for ch: Array in [[0.38, 0.42], [0.50, 0.32], [0.62, 0.44], [0.46, 0.48], [0.56, 0.38]]:
				if Vector2(nx - float(ch[0]), ny - float(ch[1])).length() <= 0.055:
					cid = C_PINK
			return cid

		ART_HOME_TEAPOT:
			# L94: Warm ceramic home teapot pouring cozy aroma with painted cherries
			var cid: int = C_SKY if ny < 0.62 else C_LAV
			if ny >= 0.80:
				cid = C_PEACH
			# Teapot body
			if Vector2((nx - 0.50) * 0.95, (ny - 0.58) * 1.05).length() <= 0.23:
				cid = C_LEMON
				if Vector2(nx - 0.50, ny - 0.58).length() <= 0.085:
					cid = C_PINK
			# Lid knob, spout & curved handle
			if Vector2(nx - 0.50, ny - 0.34).length() <= 0.075:
				cid = C_PINK
			if nx >= 0.68 and nx <= 0.86 and absf(ny - (0.56 - (nx - 0.68) * 0.65)) <= 0.042:
				cid = C_MINT
			var hr: float = Vector2(nx - 0.26, ny - 0.56).length()
			if hr <= 0.11 and hr >= 0.06:
				cid = C_MINT
			return cid

		ART_HOME_GARDEN:
			# L95 (Postcard #19): Camila's welcoming cozy cottage with glowing windows & cherry tree!
			var cid: int = C_SKY
			if ny >= 0.78:
				cid = C_MINT
			# Cottage walls & pitched cherry roof
			if nx >= 0.28 and nx <= 0.74 and ny >= 0.48 and ny <= 0.80:
				cid = C_PEACH
				# Warm lit windows & door
				if absf(nx - 0.51) <= 0.065 and ny >= 0.62:
					cid = C_LAV
				if (absf(nx - 0.37) <= 0.055 or absf(nx - 0.65) <= 0.055) and ny >= 0.56 and ny <= 0.68:
					cid = C_LEMON
			if ny >= 0.26 and ny <= 0.49 and absf(nx - 0.51) <= (ny - 0.24) * 1.25:
				cid = C_PINK
			# Blooming garden tree beside cottage
			if Vector2(nx - 0.18, ny - 0.54).length() <= 0.13:
				cid = C_MINT
			if Vector2(nx - 0.84, ny - 0.54).length() <= 0.12:
				cid = C_PINK
			return cid

		ART_HOME_WINDOW:
			# L96: Cozy cottage window framed with curtains looking out to sunset & potted flowers
			var cid: int = C_PEACH
			# Window sky view inside frame
			if nx >= 0.22 and nx <= 0.78 and ny >= 0.22 and ny <= 0.74:
				cid = C_SKY if ny < 0.46 else C_LEMON
				if Vector2(nx - 0.50, ny - 0.52).length() <= 0.12:
					cid = C_PINK
				# Cross muntins
				if absf(nx - 0.50) <= 0.025 or absf(ny - 0.48) <= 0.025:
					cid = C_PEACH
			# Side curtains
			if (nx <= 0.28 or nx >= 0.72) and ny >= 0.20 and ny <= 0.76:
				cid = C_LAV
			# Flowerbox sill
			if ny >= 0.74 and ny <= 0.86 and nx >= 0.18 and nx <= 0.82:
				cid = C_MINT
			return cid

		ART_HOME_ARMCHAIR_CAT:
			# L97: Sleepy ginger kitty curled happily on a plush lavender living-room armchair
			var cid: int = C_SKY if ny < 0.52 else C_LEMON
			if ny >= 0.82:
				cid = C_MINT
			# Plush armchair backrest & seat
			if nx >= 0.20 and nx <= 0.80 and ny >= 0.34 and ny <= 0.82:
				cid = C_LAV
				if ny >= 0.58 and ny <= 0.74 and nx >= 0.26 and nx <= 0.74:
					cid = C_PINK
			# Curled ginger kitty napping on cushion
			if Vector2((nx - 0.50) * 0.95, (ny - 0.58) * 1.45).length() <= 0.18:
				cid = C_PEACH
			if Vector2(nx - 0.40, ny - 0.52).length() <= 0.085:
				cid = C_PEACH
			return cid

		ART_HOME_PIE:
			# L98: Freshly baked homemade cherry pie with golden lattice crust & sweet steam
			var cid: int = C_SKY if ny < 0.56 else C_LAV
			if ny >= 0.78:
				cid = C_MINT
			# Pie dish
			if Vector2((nx - 0.50) * 0.85, (ny - 0.64) * 1.8).length() <= 0.32 and ny >= 0.58:
				cid = C_SKY
			# Golden lattice pie top with cherry filling peeking through
			if Vector2((nx - 0.50) * 0.88, (ny - 0.56) * 1.9).length() <= 0.30:
				var lat: bool = ((int(floor((nx + ny) * 18.0)) % 2 == 0) or (int(floor((nx - ny + 1.0) * 18.0)) % 2 == 0))
				cid = C_PEACH if lat else C_PINK
			# Warm aroma swirls
			for sx: float in [0.36, 0.50, 0.64]:
				if ny >= 0.20 and ny <= 0.40 and absf(nx - (sx + 0.03 * sin(ny * 20.0))) <= 0.03:
					cid = C_LEMON
			return cid

		ART_HOME_GARLAND:
			# L99: Festive garland of all 10 destination pennant flags & glowing fairy lights
			var cid: int = C_LAV if ny < 0.52 else C_SKY
			if ny >= 0.82:
				cid = C_MINT
			# Two cheerful draped pennant garlands
			for row_i: int in range(2):
				var y_base: float = 0.28 if row_i == 0 else 0.54
				for f_i: int in range(5):
					var fx: float = 0.16 + float(f_i) * 0.17
					var fy: float = y_base + 0.07 * sin((fx) * PI)
					if ny >= fy and ny <= fy + 0.16 and absf(nx - fx) <= (fy + 0.16 - ny) * 0.52:
						var fcols: Array[int] = [C_PINK, C_LEMON, C_MINT, C_PEACH, C_SKY]
						cid = fcols[(f_i + row_i * 2) % fcols.size()]
			# Glowing heart emblem at bottom center
			if Vector2(nx - 0.50, ny - 0.78).length() <= 0.09:
				cid = C_LEMON
			return cid

		ART_HOME_FULL_ALBUM:
			# L100 (GRAND FINALE — Postcard #20!): Camila's Open Travel Album radiating all 6 colors!
			var cid: int = C_SKY if ny < 0.52 else C_LAV
			if ny >= 0.82:
				cid = C_MINT
			# Radiant golden starlight halo behind open book
			var hr: float = Vector2(nx - 0.50, ny - 0.48).length()
			if hr <= 0.42 and hr > 0.28 and sin(atan2(ny - 0.48, nx - 0.50) * 12.0) > 0.2:
				cid = C_LEMON
			# Open scrapbook pages (left & right spreads with miniature colorful travel photos!)
			if nx >= 0.14 and nx <= 0.86 and ny >= 0.34 and ny <= 0.78:
				cid = C_PEACH if (ny >= 0.73 or nx <= 0.18 or nx >= 0.82) else C_LEMON
				if absf(nx - 0.50) <= 0.025:
					cid = C_PEACH
				# 4 colorful travel snapshots mounted inside the open album!
				if nx >= 0.22 and nx <= 0.44 and ny >= 0.40 and ny <= 0.54:
					cid = C_SKY
				elif nx >= 0.22 and nx <= 0.44 and ny >= 0.58 and ny <= 0.70:
					cid = C_MINT
				elif nx >= 0.56 and nx <= 0.78 and ny >= 0.40 and ny <= 0.54:
					cid = C_PINK
				elif nx >= 0.56 and nx <= 0.78 and ny >= 0.58 and ny <= 0.70:
					cid = C_LAV
			# Crown heart above the completed album
			if Vector2(nx - 0.46, ny - 0.22).length() <= 0.075 or Vector2(nx - 0.54, ny - 0.22).length() <= 0.075:
				cid = C_PINK
			return cid

	return C_SKY
