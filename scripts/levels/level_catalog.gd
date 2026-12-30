class_name LevelCatalog
extends RefCounted

## Five original, hand-crafted, solver-verified Cozy Sand Summer levels (M2).
## Each level features:
## - Original sand artwork (96x96 = ~8,100-8,500 fine simulated grains).
## - Irregular multi-orientation 3D parking layout (Small Cars, Minibuses, Long Buses; up to 8 orientations).
## - Exact capacity calibration matching artwork grain counts per color (0 leftover grains, 0 artificial deletion).
## - Recorded verified winning sequence + genuine strategic defeat sequence for auditability.

const SIM_GRID_SIZE: int = 96
const LEVEL_COUNT: int = 100


static func get_level_summaries() -> Array[Dictionary]:
	return [
		{
			"index": 1,
			"destination_id": "dest_01_cherry_beach",
			"id": "level_01_summer_strawberry",
			"name": "Fresa de Verano",
			"subtitle": "Introducción • 10 vehículos",
			"artwork_key": SandArtworkGenerator.ARTWORK_SUMMER_STRAWBERRY,
			"seed": 2026401,
		},
		{
			"index": 2,
			"destination_id": "dest_01_cherry_beach",
			"id": "level_02_rainbow_icecream",
			"name": "Helado Arcoíris",
			"subtitle": "Bloqueos básicos • 14 vehículos",
			"artwork_key": SandArtworkGenerator.ARTWORK_RAINBOW_ICECREAM,
			"seed": 2026402,
		},
		{
			"index": 3,
			"destination_id": "dest_01_cherry_beach",
			"id": "level_03_beach_kitty",
			"name": "Gatito Playero",
			"subtitle": "Rutas diagonales • 18 vehículos",
			"artwork_key": SandArtworkGenerator.ARTWORK_BEACH_KITTY,
			"seed": 2026403,
		},
		{
			"index": 4,
			"destination_id": "dest_01_cherry_beach",
			"id": "level_04_sandcastle",
			"name": "Castillo de Arena",
			"subtitle": "8 orientaciones • 24 vehículos",
			"artwork_key": SandArtworkGenerator.ARTWORK_SANDCASTLE,
			"seed": 2026404,
		},
		{
			"index": 5,
			"destination_id": "dest_01_cherry_beach",
			"id": "level_05_camilas_cherries",
			"name": "Cerezas de Camila",
			"subtitle": "Postal Nivel 5 • 30 vehículos",
			"artwork_key": SandArtworkGenerator.ARTWORK_CAMILAS_CHERRIES,
			"seed": 2026405,
		},
		{
			"index": 6,
			"destination_id": "dest_01_cherry_beach",
			"id": "level_06_sunny_palm",
			"name": "Palmera al Sol",
			"subtitle": "Cruces tácticos • 16 vehículos",
			"artwork_key": SandArtworkGenerator.ARTWORK_SUNNY_PALM,
			"seed": 2026406,
		},
		{
			"index": 7,
			"destination_id": "dest_01_cherry_beach",
			"id": "level_07_starfish_cove",
			"name": "Estrella de Mar",
			"subtitle": "Bloqueos diagonales • 18 vehículos",
			"artwork_key": SandArtworkGenerator.ARTWORK_STARFISH_COVE,
			"seed": 2026407,
		},
		{
			"index": 8,
			"destination_id": "dest_01_cherry_beach",
			"id": "level_08_tropical_sailboat",
			"name": "Velero Tropical",
			"subtitle": "Orden de colores • 20 vehículos",
			"artwork_key": SandArtworkGenerator.ARTWORK_TROPICAL_SAILBOAT,
			"seed": 2026408,
		},
		{
			"index": 9,
			"destination_id": "dest_01_cherry_beach",
			"id": "level_09_pineapple_juice",
			"name": "Piña Colada",
			"subtitle": "Doble cerrojo • 22 vehículos",
			"artwork_key": SandArtworkGenerator.ARTWORK_PINEAPPLE_JUICE,
			"seed": 2026409,
		},
		{
			"index": 10,
			"destination_id": "dest_01_cherry_beach",
			"id": "level_10_sunset_farewell",
			"name": "Atardecer de Despedida",
			"subtitle": "Final de Playa • 26 vehículos",
			"artwork_key": SandArtworkGenerator.ARTWORK_SUNSET_FAREWELL,
			"seed": 2026410,
		},
		# Destination 2: Bosque de las Luciérnagas (Levels 11-20 — Schema v2 JSON data-driven!)
		{
			"index": 11,
			"destination_id": "dest_02_firefly_forest",
			"id": "level_11_magic_mushroom",
			"name": "Hongo Mágico",
			"subtitle": "Bosque • 14 vehículos",
			"artwork_key": SandArtworkGenerator.ARTWORK_MAGIC_MUSHROOM,
			"seed": 2026411,
		},
		{
			"index": 12,
			"destination_id": "dest_02_firefly_forest",
			"id": "level_12_butterfly",
			"name": "Mariposa",
			"subtitle": "Bosque • 15 vehículos",
			"artwork_key": SandArtworkGenerator.ARTWORK_BUTTERFLY,
			"seed": 2026412,
		},
		{
			"index": 13,
			"destination_id": "dest_02_firefly_forest",
			"id": "level_13_owl",
			"name": "Búho",
			"subtitle": "Bosque • 15 vehículos",
			"artwork_key": SandArtworkGenerator.ARTWORK_OWL,
			"seed": 2026413,
		},
		{
			"index": 14,
			"destination_id": "dest_02_firefly_forest",
			"id": "level_14_wildflowers",
			"name": "Flores Silvestres",
			"subtitle": "Bosque • 16 vehículos",
			"artwork_key": SandArtworkGenerator.ARTWORK_WILDFLOWERS,
			"seed": 2026414,
		},
		{
			"index": 15,
			"destination_id": "dest_02_firefly_forest",
			"id": "level_15_autumn_leaves",
			"name": "Hojas Otoñales",
			"subtitle": "Postal Nivel 15 • 18 vehículos",
			"artwork_key": SandArtworkGenerator.ARTWORK_AUTUMN_LEAVES,
			"seed": 2026415,
		},
		{
			"index": 16,
			"destination_id": "dest_02_firefly_forest",
			"id": "level_16_forest_cabin",
			"name": "Cabaña del Bosque",
			"subtitle": "Bosque • 18 vehículos",
			"artwork_key": SandArtworkGenerator.ARTWORK_FOREST_CABIN,
			"seed": 2026416,
		},
		{
			"index": 17,
			"destination_id": "dest_02_firefly_forest",
			"id": "level_17_fireflies",
			"name": "Luciérnagas",
			"subtitle": "Bosque • 19 vehículos",
			"artwork_key": SandArtworkGenerator.ARTWORK_FIREFLIES,
			"seed": 2026417,
		},
		{
			"index": 18,
			"destination_id": "dest_02_firefly_forest",
			"id": "level_18_fox",
			"name": "Zorro",
			"subtitle": "Bosque • 20 vehículos",
			"artwork_key": SandArtworkGenerator.ARTWORK_FOX,
			"seed": 2026418,
		},
		{
			"index": 19,
			"destination_id": "dest_02_firefly_forest",
			"id": "level_19_forest_teapot",
			"name": "Tetera del Bosque",
			"subtitle": "Bosque • 20 vehículos",
			"artwork_key": SandArtworkGenerator.ARTWORK_FOREST_TEAPOT,
			"seed": 2026419,
		},
		{
			"index": 20,
			"destination_id": "dest_02_firefly_forest",
			"id": "level_20_moon_trees",
			"name": "Luna entre Árboles",
			"subtitle": "Final del Bosque • 22 vehículos",
			"artwork_key": SandArtworkGenerator.ARTWORK_MOON_TREES,
			"seed": 2026420,
		},
		# Destination 3: Jardín de Sakura (Levels 21-30)
		{"index": 21, "destination_id": "dest_03_sakura_garden", "id": "level_21_sakura_blossom", "name": "Flor de Cerezo", "subtitle": "Sakura • 15 vehículos", "artwork_key": SandArtworkExpansion.ART_SAKURA_BLOSSOM, "seed": 2026421},
		{"index": 22, "destination_id": "dest_03_sakura_garden", "id": "level_22_sakura_koi", "name": "Pez Koi", "subtitle": "Sakura • 17 vehículos", "artwork_key": SandArtworkExpansion.ART_SAKURA_KOI, "seed": 2026422},
		{"index": 23, "destination_id": "dest_03_sakura_garden", "id": "level_23_sakura_fan", "name": "Abanico de Seda", "subtitle": "Sakura • 18 vehículos", "artwork_key": SandArtworkExpansion.ART_SAKURA_FAN, "seed": 2026423},
		{"index": 24, "destination_id": "dest_03_sakura_garden", "id": "level_24_sakura_lantern", "name": "Farol de Piedra", "subtitle": "Sakura • 16 vehículos", "artwork_key": SandArtworkExpansion.ART_SAKURA_LANTERN, "seed": 2026424},
		{"index": 25, "destination_id": "dest_03_sakura_garden", "id": "level_25_sakura_bridge", "name": "Puente Japonés", "subtitle": "Postal Nivel 25 • 20 vehículos", "artwork_key": SandArtworkExpansion.ART_SAKURA_BRIDGE, "seed": 2026425},
		{"index": 26, "destination_id": "dest_03_sakura_garden", "id": "level_26_sakura_parasol", "name": "Sombrilla Wagasa", "subtitle": "Sakura • 18 vehículos", "artwork_key": SandArtworkExpansion.ART_SAKURA_PARASOL, "seed": 2026426},
		{"index": 27, "destination_id": "dest_03_sakura_garden", "id": "level_27_sakura_teacup", "name": "Taza de Té Matcha", "subtitle": "Sakura • 16 vehículos", "artwork_key": SandArtworkExpansion.ART_SAKURA_TEACUP, "seed": 2026427},
		{"index": 28, "destination_id": "dest_03_sakura_garden", "id": "level_28_sakura_bird", "name": "Pájaro de Primavera", "subtitle": "Sakura • 20 vehículos", "artwork_key": SandArtworkExpansion.ART_SAKURA_BIRD, "seed": 2026428},
		{"index": 29, "destination_id": "dest_03_sakura_garden", "id": "level_29_sakura_tree", "name": "Árbol de Sakura", "subtitle": "Sakura • 21 vehículos", "artwork_key": SandArtworkExpansion.ART_SAKURA_TREE, "seed": 2026429},
		{"index": 30, "destination_id": "dest_03_sakura_garden", "id": "level_30_sakura_sunset", "name": "Jardín al Atardecer", "subtitle": "Final Sakura • 22 vehículos", "artwork_key": SandArtworkExpansion.ART_SAKURA_SUNSET, "seed": 2026430},
		# Destination 4: Pueblo de los Dulces (Levels 31-40)
		{"index": 31, "destination_id": "dest_04_candy_village", "id": "level_31_candy_cupcake", "name": "Cupcake de Cereza", "subtitle": "Dulces • 17 vehículos", "artwork_key": SandArtworkExpansion.ART_CANDY_CUPCAKE, "seed": 2026431},
		{"index": 32, "destination_id": "dest_04_candy_village", "id": "level_32_candy_cookie", "name": "Galleta de Chispas", "subtitle": "Dulces • 19 vehículos", "artwork_key": SandArtworkExpansion.ART_CANDY_COOKIE, "seed": 2026432},
		{"index": 33, "destination_id": "dest_04_candy_village", "id": "level_33_candy_gelato", "name": "Copa de Helado", "subtitle": "Dulces • 20 vehículos", "artwork_key": SandArtworkExpansion.ART_CANDY_GELATO, "seed": 2026433},
		{"index": 34, "destination_id": "dest_04_candy_village", "id": "level_34_candy_donut", "name": "Dona Glaseada", "subtitle": "Dulces • 16 vehículos", "artwork_key": SandArtworkExpansion.ART_CANDY_DONUT, "seed": 2026434},
		{"index": 35, "destination_id": "dest_04_candy_village", "id": "level_35_candy_lollipop", "name": "Caramelo Espiral", "subtitle": "Postal Nivel 35 • 21 vehículos", "artwork_key": SandArtworkExpansion.ART_CANDY_LOLLIPOP, "seed": 2026435},
		{"index": 36, "destination_id": "dest_04_candy_village", "id": "level_36_candy_cocoa", "name": "Taza de Chocolate", "subtitle": "Dulces • 20 vehículos", "artwork_key": SandArtworkExpansion.ART_CANDY_COCOA, "seed": 2026436},
		{"index": 37, "destination_id": "dest_04_candy_village", "id": "level_37_candy_cake_slice", "name": "Porción de Pastel", "subtitle": "Dulces • 22 vehículos", "artwork_key": SandArtworkExpansion.ART_CANDY_CAKE_SLICE, "seed": 2026437},
		{"index": 38, "destination_id": "dest_04_candy_village", "id": "level_38_candy_macarons", "name": "Torre de Macarons", "subtitle": "Dulces • 17 vehículos", "artwork_key": SandArtworkExpansion.ART_CANDY_MACARONS, "seed": 2026438},
		{"index": 39, "destination_id": "dest_04_candy_village", "id": "level_39_candy_house", "name": "Casita de Dulces", "subtitle": "Dulces • 22 vehículos", "artwork_key": SandArtworkExpansion.ART_CANDY_HOUSE, "seed": 2026439},
		{"index": 40, "destination_id": "dest_04_candy_village", "id": "level_40_candy_grand_cake", "name": "Gran Pastel Festivo", "subtitle": "Final Dulces • 24 vehículos", "artwork_key": SandArtworkExpansion.ART_CANDY_GRAND_CAKE, "seed": 2026440},
		# Destination 5: Alpes Nevados (Levels 41-50)
		{"index": 41, "destination_id": "dest_05_snowy_alps", "id": "level_41_alps_snowflake", "name": "Copo de Nieve", "subtitle": "Alpes • 18 vehículos", "artwork_key": SandArtworkExpansion.ART_ALPS_SNOWFLAKE, "seed": 2026441},
		{"index": 42, "destination_id": "dest_05_snowy_alps", "id": "level_42_alps_snowman", "name": "Muñeco de Nieve", "subtitle": "Alpes • 20 vehículos", "artwork_key": SandArtworkExpansion.ART_ALPS_SNOWMAN, "seed": 2026442},
		{"index": 43, "destination_id": "dest_05_snowy_alps", "id": "level_43_alps_scarf", "name": "Bufanda Tejida", "subtitle": "Alpes • 22 vehículos", "artwork_key": SandArtworkExpansion.ART_ALPS_SCARF, "seed": 2026443},
		{"index": 44, "destination_id": "dest_05_snowy_alps", "id": "level_44_alps_penguin", "name": "Pingüino Invernal", "subtitle": "Alpes • 18 vehículos", "artwork_key": SandArtworkExpansion.ART_ALPS_PENGUIN, "seed": 2026444},
		{"index": 45, "destination_id": "dest_05_snowy_alps", "id": "level_45_alps_hot_choco", "name": "Chocolate Caliente", "subtitle": "Postal Nivel 45 • 22 vehículos", "artwork_key": SandArtworkExpansion.ART_ALPS_HOT_CHOCO, "seed": 2026445},
		{"index": 46, "destination_id": "dest_05_snowy_alps", "id": "level_46_alps_snow_pine", "name": "Pino Nevado", "subtitle": "Alpes • 21 vehículos", "artwork_key": SandArtworkExpansion.ART_ALPS_SNOW_PINE, "seed": 2026446},
		{"index": 47, "destination_id": "dest_05_snowy_alps", "id": "level_47_alps_chalet", "name": "Cabaña Alpina", "subtitle": "Alpes • 23 vehículos", "artwork_key": SandArtworkExpansion.ART_ALPS_CHALET, "seed": 2026447},
		{"index": 48, "destination_id": "dest_05_snowy_alps", "id": "level_48_alps_arctic_fox", "name": "Zorro Ártico", "subtitle": "Alpes • 19 vehículos", "artwork_key": SandArtworkExpansion.ART_ALPS_ARCTIC_FOX, "seed": 2026448},
		{"index": 49, "destination_id": "dest_05_snowy_alps", "id": "level_49_alps_mountain", "name": "Cumbre Nevada", "subtitle": "Alpes • 24 vehículos", "artwork_key": SandArtworkExpansion.ART_ALPS_MOUNTAIN, "seed": 2026449},
		{"index": 50, "destination_id": "dest_05_snowy_alps", "id": "level_50_alps_aurora", "name": "Aurora sobre los Alpes", "subtitle": "Final Alpes • 26 vehículos", "artwork_key": SandArtworkExpansion.ART_ALPS_AURORA, "seed": 2026450},
		# Destination 6: Valle de los Girasoles (Levels 51-60 — Block A)
		{"index": 51, "destination_id": "dest_06_sunflower_valley", "id": "level_51_sun_giant_flower", "name": "Girasol Gigante", "subtitle": "Girasoles • Bienvenida", "artwork_key": SandArtworkM7.ART_SUN_GIANT_FLOWER, "seed": 2026451},
		{"index": 52, "destination_id": "dest_06_sunflower_valley", "id": "level_52_sun_windmill", "name": "Molino de Viento", "subtitle": "Girasoles • Estratégico", "artwork_key": SandArtworkM7.ART_SUN_WINDMILL, "seed": 2026452},
		{"index": 53, "destination_id": "dest_06_sunflower_valley", "id": "level_53_sun_straw_hat", "name": "Sombrero de Paja", "subtitle": "Girasoles • Estratégico", "artwork_key": SandArtworkM7.ART_SUN_STRAW_HAT, "seed": 2026453},
		{"index": 54, "destination_id": "dest_06_sunflower_valley", "id": "level_54_sun_honey_bee", "name": "Abeja Melera", "subtitle": "Girasoles • Respiro", "artwork_key": SandArtworkM7.ART_SUN_HONEY_BEE, "seed": 2026454},
		{"index": 55, "destination_id": "dest_06_sunflower_valley", "id": "level_55_sun_picnic_basket", "name": "Canasta de Campo", "subtitle": "Postal Nivel 55", "artwork_key": SandArtworkM7.ART_SUN_PICNIC_BASKET, "seed": 2026455},
		{"index": 56, "destination_id": "dest_06_sunflower_valley", "id": "level_56_sun_tractor", "name": "Tractor Vintage", "subtitle": "Girasoles • Desafío", "artwork_key": SandArtworkM7.ART_SUN_TRACTOR, "seed": 2026456},
		{"index": 57, "destination_id": "dest_06_sunflower_valley", "id": "level_57_sun_scarecrow", "name": "Espantapájaros", "subtitle": "Girasoles • Estratégico", "artwork_key": SandArtworkM7.ART_SUN_SCARECROW, "seed": 2026457},
		{"index": 58, "destination_id": "dest_06_sunflower_valley", "id": "level_58_sun_honey_jar", "name": "Tarro de Miel", "subtitle": "Girasoles • Respiro", "artwork_key": SandArtworkM7.ART_SUN_HONEY_JAR, "seed": 2026458},
		{"index": 59, "destination_id": "dest_06_sunflower_valley", "id": "level_59_sun_flower_cart", "name": "Carreta de Flores", "subtitle": "Girasoles • Desafío", "artwork_key": SandArtworkM7.ART_SUN_FLOWER_CART, "seed": 2026459},
		{"index": 60, "destination_id": "dest_06_sunflower_valley", "id": "level_60_sun_valley_sunset", "name": "Valle al Atardecer", "subtitle": "Final Girasoles • Postal 60", "artwork_key": SandArtworkM7.ART_SUN_VALLEY_SUNSET, "seed": 2026460},
		# Destination 7: Oasis Dorado (Levels 61-70 — Block B)
		{"index": 61, "destination_id": "dest_07_golden_oasis", "id": "level_61_oasis_palm", "name": "Palmera del Oasis", "subtitle": "Oasis • Bienvenida", "artwork_key": SandArtworkM7.ART_OASIS_PALM, "seed": 2026461},
		{"index": 62, "destination_id": "dest_07_golden_oasis", "id": "level_62_oasis_camel", "name": "Dromedario Viajero", "subtitle": "Oasis • Estratégico", "artwork_key": SandArtworkM7.ART_OASIS_CAMEL, "seed": 2026462},
		{"index": 63, "destination_id": "dest_07_golden_oasis", "id": "level_63_oasis_lamp", "name": "Lámpara Mágica", "subtitle": "Oasis • Desafío", "artwork_key": SandArtworkM7.ART_OASIS_LAMP, "seed": 2026463},
		{"index": 64, "destination_id": "dest_07_golden_oasis", "id": "level_64_oasis_tent", "name": "Tienda del Desierto", "subtitle": "Oasis • Respiro", "artwork_key": SandArtworkM7.ART_OASIS_TENT, "seed": 2026464},
		{"index": 65, "destination_id": "dest_07_golden_oasis", "id": "level_65_oasis_spring", "name": "Manantial Turquesa", "subtitle": "Postal Nivel 65", "artwork_key": SandArtworkM7.ART_OASIS_SPRING, "seed": 2026465},
		{"index": 66, "destination_id": "dest_07_golden_oasis", "id": "level_66_oasis_cactus", "name": "Cactus en Flor", "subtitle": "Oasis • Estratégico", "artwork_key": SandArtworkM7.ART_OASIS_CACTUS, "seed": 2026466},
		{"index": 67, "destination_id": "dest_07_golden_oasis", "id": "level_67_oasis_compass", "name": "Brújula Dorada", "subtitle": "Oasis • Desafío", "artwork_key": SandArtworkM7.ART_OASIS_COMPASS, "seed": 2026467},
		{"index": 68, "destination_id": "dest_07_golden_oasis", "id": "level_68_oasis_pyramid", "name": "Pirámide Solar", "subtitle": "Oasis • Respiro", "artwork_key": SandArtworkM7.ART_OASIS_PYRAMID, "seed": 2026468},
		{"index": 69, "destination_id": "dest_07_golden_oasis", "id": "level_69_oasis_crescent", "name": "Duna Creciente", "subtitle": "Oasis • Desafío", "artwork_key": SandArtworkM7.ART_OASIS_CRESCENT, "seed": 2026469},
		{"index": 70, "destination_id": "dest_07_golden_oasis", "id": "level_70_oasis_starlight", "name": "Noche en el Oasis", "subtitle": "Final Oasis • Postal 70", "artwork_key": SandArtworkM7.ART_OASIS_STARLIGHT, "seed": 2026470},
		# Destination 8: Ciudad de los Faroles (Levels 71-80 — Block C)
		{"index": 71, "destination_id": "dest_08_lantern_city", "id": "level_71_lantern_paper", "name": "Farol de Papel", "subtitle": "Faroles • Bienvenida", "artwork_key": SandArtworkM7.ART_LANTERN_PAPER, "seed": 2026471},
		{"index": 72, "destination_id": "dest_08_lantern_city", "id": "level_72_lantern_tram", "name": "Tranvía Nocturno", "subtitle": "Faroles • Estratégico", "artwork_key": SandArtworkM7.ART_LANTERN_TRAM, "seed": 2026472},
		{"index": 73, "destination_id": "dest_08_lantern_city", "id": "level_73_lantern_roof_cat", "name": "Gato en el Tejado", "subtitle": "Faroles • Desafío", "artwork_key": SandArtworkM7.ART_LANTERN_ROOF_CAT, "seed": 2026473},
		{"index": 74, "destination_id": "dest_08_lantern_city", "id": "level_74_lantern_clock", "name": "Reloj de Torre", "subtitle": "Faroles • Respiro", "artwork_key": SandArtworkM7.ART_LANTERN_CLOCK, "seed": 2026474},
		{"index": 75, "destination_id": "dest_08_lantern_city", "id": "level_75_lantern_street", "name": "Calle Iluminada", "subtitle": "Postal Nivel 75", "artwork_key": SandArtworkM7.ART_LANTERN_STREET, "seed": 2026475},
		{"index": 76, "destination_id": "dest_08_lantern_city", "id": "level_76_lantern_umbrella", "name": "Paraguas bajo Lluvia", "subtitle": "Faroles • Estratégico", "artwork_key": SandArtworkM7.ART_LANTERN_UMBRELLA, "seed": 2026476},
		{"index": 77, "destination_id": "dest_08_lantern_city", "id": "level_77_lantern_ramen", "name": "Taza de Ramen", "subtitle": "Faroles • Desafío", "artwork_key": SandArtworkM7.ART_LANTERN_RAMEN, "seed": 2026477},
		{"index": 78, "destination_id": "dest_08_lantern_city", "id": "level_78_lantern_sky_float", "name": "Linterna Flotante", "subtitle": "Faroles • Respiro", "artwork_key": SandArtworkM7.ART_LANTERN_SKY_FLOAT, "seed": 2026478},
		{"index": 79, "destination_id": "dest_08_lantern_city", "id": "level_79_lantern_overlook", "name": "Mirador de la Ciudad", "subtitle": "Faroles • Desafío", "artwork_key": SandArtworkM7.ART_LANTERN_OVERLOOK, "seed": 2026479},
		{"index": 80, "destination_id": "dest_08_lantern_city", "id": "level_80_lantern_festival", "name": "Festival de Faroles", "subtitle": "Final Faroles • Postal 80", "artwork_key": SandArtworkM7.ART_LANTERN_FESTIVAL, "seed": 2026480},
		# Destination 9: Islas de las Nubes (Levels 81-90 — Block D)
		{"index": 81, "destination_id": "dest_09_cloud_islands", "id": "level_81_cloud_balloon", "name": "Globo Aerostático", "subtitle": "Nubes • Bienvenida", "artwork_key": SandArtworkM7.ART_CLOUD_BALLOON, "seed": 2026481},
		{"index": 82, "destination_id": "dest_09_cloud_islands", "id": "level_82_cloud_island", "name": "Isla Flotante", "subtitle": "Nubes • Estratégico", "artwork_key": SandArtworkM7.ART_CLOUD_ISLAND, "seed": 2026482},
		{"index": 83, "destination_id": "dest_09_cloud_islands", "id": "level_83_cloud_rainbow", "name": "Arcoíris Celeste", "subtitle": "Nubes • Desafío", "artwork_key": SandArtworkM7.ART_CLOUD_RAINBOW, "seed": 2026483},
		{"index": 84, "destination_id": "dest_09_cloud_islands", "id": "level_84_cloud_kite", "name": "Cometa de Papel", "subtitle": "Nubes • Respiro", "artwork_key": SandArtworkM7.ART_CLOUD_KITE, "seed": 2026484},
		{"index": 85, "destination_id": "dest_09_cloud_islands", "id": "level_85_cloud_harbor", "name": "Puerto de Nubes", "subtitle": "Postal Nivel 85", "artwork_key": SandArtworkM7.ART_CLOUD_HARBOR, "seed": 2026485},
		{"index": 86, "destination_id": "dest_09_cloud_islands", "id": "level_86_cloud_airship", "name": "Barco Volador", "subtitle": "Nubes • Estratégico", "artwork_key": SandArtworkM7.ART_CLOUD_AIRSHIP, "seed": 2026486},
		{"index": 87, "destination_id": "dest_09_cloud_islands", "id": "level_87_cloud_star", "name": "Estrella Fugaz", "subtitle": "Nubes • Desafío", "artwork_key": SandArtworkM7.ART_CLOUD_STAR, "seed": 2026487},
		{"index": 88, "destination_id": "dest_09_cloud_islands", "id": "level_88_cloud_sky_mill", "name": "Molino Aéreo", "subtitle": "Nubes • Respiro", "artwork_key": SandArtworkM7.ART_CLOUD_SKY_MILL, "seed": 2026488},
		{"index": 89, "destination_id": "dest_09_cloud_islands", "id": "level_89_cloud_bridge", "name": "Puente Colgante", "subtitle": "Nubes • Desafío", "artwork_key": SandArtworkM7.ART_CLOUD_BRIDGE, "seed": 2026489},
		{"index": 90, "destination_id": "dest_09_cloud_islands", "id": "level_90_cloud_lighthouse", "name": "Faro del Cielo", "subtitle": "Final Nubes • Postal 90", "artwork_key": SandArtworkM7.ART_CLOUD_LIGHTHOUSE, "seed": 2026490},
		# Destination 10: Hogar, dulce hogar (Levels 91-100 — Block E)
		{"index": 91, "destination_id": "dest_10_home_sweet_home", "id": "level_91_home_key", "name": "Llave de Casa", "subtitle": "Hogar • Bienvenida", "artwork_key": SandArtworkM7.ART_HOME_KEY, "seed": 2026491},
		{"index": 92, "destination_id": "dest_10_home_sweet_home", "id": "level_92_home_mailbox", "name": "Buzón de Postales", "subtitle": "Hogar • Estratégico", "artwork_key": SandArtworkM7.ART_HOME_MAILBOX, "seed": 2026492},
		{"index": 93, "destination_id": "dest_10_home_sweet_home", "id": "level_93_home_cherry_pot", "name": "Maceta de Cerezas", "subtitle": "Hogar • Desafío", "artwork_key": SandArtworkM7.ART_HOME_CHERRY_POT, "seed": 2026493},
		{"index": 94, "destination_id": "dest_10_home_sweet_home", "id": "level_94_home_teapot", "name": "Tetera Caliente", "subtitle": "Hogar • Respiro", "artwork_key": SandArtworkM7.ART_HOME_TEAPOT, "seed": 2026494},
		{"index": 95, "destination_id": "dest_10_home_sweet_home", "id": "level_95_home_garden", "name": "Jardín de Camila", "subtitle": "Postal Nivel 95", "artwork_key": SandArtworkM7.ART_HOME_GARDEN, "seed": 2026495},
		{"index": 96, "destination_id": "dest_10_home_sweet_home", "id": "level_96_home_window", "name": "Ventana Acogedora", "subtitle": "Hogar • Estratégico", "artwork_key": SandArtworkM7.ART_HOME_WINDOW, "seed": 2026496},
		{"index": 97, "destination_id": "dest_10_home_sweet_home", "id": "level_97_home_armchair_cat", "name": "Gato en el Sillón", "subtitle": "Hogar • Desafío", "artwork_key": SandArtworkM7.ART_HOME_ARMCHAIR_CAT, "seed": 2026497},
		{"index": 98, "destination_id": "dest_10_home_sweet_home", "id": "level_98_home_pie", "name": "Pastel de Cerezas", "subtitle": "Hogar • Respiro", "artwork_key": SandArtworkM7.ART_HOME_PIE, "seed": 2026498},
		{"index": 99, "destination_id": "dest_10_home_sweet_home", "id": "level_99_home_garland", "name": "Guirnalda de Viajes", "subtitle": "Hogar • Pre-Final", "artwork_key": SandArtworkM7.ART_HOME_GARLAND, "seed": 2026499},
		{"index": 100, "destination_id": "dest_10_home_sweet_home", "id": "level_100_home_full_album", "name": "Álbum de los 10 Viajes", "subtitle": "Gran Final • Nivel 100", "artwork_key": SandArtworkM7.ART_HOME_FULL_ALBUM, "seed": 2026500},
	]


static func build_level(level_number: int) -> Dictionary:
	var idx: int = clampi(level_number, 1, LEVEL_COUNT)
	var summaries: Array[Dictionary] = get_level_summaries()
	var meta: Dictionary = summaries[idx - 1]

	# Levels 11-20 (Destination 2: Bosque de las Luciérnagas) load directly from verified Schema v2 JSON resources!
	if idx >= 11:
		var json_path: String = "res://resources/levels/%s.json" % str(meta["id"])
		var loaded: Dictionary = LevelSchema.load_level_json(json_path)
		if not loaded.is_empty():
			loaded["level_index"] = idx
			loaded["destination_id"] = str(meta["destination_id"])
			return loaded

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
		6:
			built = _level_6_data()
		7:
			built = _level_7_data()
		8:
			built = _level_8_data()
		9:
			built = _level_9_data()
		10:
			built = _level_10_data()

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
			"l3_pch_bus1", "l3_lem_mini2", "l3_pch_mini2", "l3_mnt_mini2",
			"l3_sky_mini1", "l3_pch_car3", "l3_sky_mini3", "l3_mnt_car1",
			"l3_sky_car1", "l3_str_mini2", "l3_sky_car3", "l3_lem_car1",
			"l3_str_car1", "l3_sky_bus2", "l3_pch_car4", "l3_mnt_car3",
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
			"l4_sky_bus1", "l4_pch_bus1", "l4_lem_mini1", "l4_pch_mini3",
			"l4_lem_bus3", "l4_mnt_car1", "l4_sky_mini2", "l4_pch_car4",
			"l4_sky_car5", "l4_mnt_mini2", "l4_pch_car2", "l4_sky_car1",
			"l4_lem_mini5", "l4_str_car1", "l4_mnt_car2", "l4_sky_car3",
			"l4_str_mini1", "l4_pch_car3", "l4_str_car3", "l4_sky_mini4",
			"l4_lem_car2", "l4_mnt_car3", "l4_lem_car4", "l4_str_car2"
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
			"l5_pch_bus1", "l5_pch_car5", "l5_lav_car7", "l5_pch_mini2",
			"l5_pch_car1", "l5_lem_bus1", "l5_lem_car2", "l5_lem_car5",
			"l5_lem_bus2", "l5_str_car2", "l5_str_car1", "l5_str_car6",
			"l5_str_bus3", "l5_str_car4", "l5_pch_car3", "l5_lav_car3",
			"l5_lav_car2", "l5_lav_car4", "l5_lav_mini6", "l5_str_mini5",
			"l5_lem_car4", "l5_lav_car1", "l5_lav_car8", "l5_mnt_car2",
			"l5_mnt_car4", "l5_mnt_car3", "l5_lav_car5", "l5_lav_mini4",
			"l5_lem_mini3", "l5_mnt_car1"
		],
		"defeat_trap": ["l5_lem_bus1", "l5_lem_car5", "l5_str_car1", "l5_str_car2", "l5_lem_bus2"],
	}


static func _level_6_data() -> Dictionary:
	## Level 6 — Palmera al Sol (16 vehicles): tactical cross-locking buses & diagonal corners.
	## Bottom colors: Lemon (beach) -> Peach (dune/trunk) -> Sky / Mint / Strawberry.
	var C := VehicleSpec.VehicleType.SMALL_CAR
	var M := VehicleSpec.VehicleType.MINIBUS
	var B := VehicleSpec.VehicleType.LONG_BUS
	var vehicles: Array[Dictionary] = [
		# Band 0 (z = -2.2): top horizontal blockers (z in [-2.8, -1.6])
		_v("l6_lem_bus1", B, AppConfig.COLOR_LEMON, -2.5, -2.2, "W"),
		_v("l6_sky_mini1", M, AppConfig.COLOR_SKY, 2.2, -2.2, "E"),
		# Band 1 (z = 0.2): diagonals + central verticals
		_v("l6_str_car1", C, AppConfig.COLOR_STRAWBERRY, -5.0, 0.2, "NW"),     # Buried trap!
		_v("l6_pch_mini1", M, AppConfig.COLOR_PEACH, -2.3, 0.2, "N"),          # Blocked by l6_lem_bus1!
		_v("l6_lem_car2", C, AppConfig.COLOR_LEMON, 0.0, 0.0, "N"),            # Free North!
		_v("l6_mnt_mini1", M, AppConfig.COLOR_MINT, 2.2, 0.2, "N"),            # Blocked by l6_sky_mini1!
		_v("l6_str_car2", C, AppConfig.COLOR_STRAWBERRY, 4.9, 0.2, "NE"),      # Buried trap!
		# Band 2 (z = 2.6): interlocking horizontal bus & flanking cars
		_v("l6_sky_car2", C, AppConfig.COLOR_SKY, -4.6, 2.6, "W"),             # Buried!
		_v("l6_sky_bus3", B, AppConfig.COLOR_SKY, -0.3, 2.6, "E"),             # Blocked by l6_mnt_car2!
		_v("l6_mnt_car2", C, AppConfig.COLOR_MINT, 4.4, 2.6, "E"),             # Buried trap!
		# Band 3 (z = 5.1): lower diagonals & verticals
		_v("l6_pch_car2", C, AppConfig.COLOR_PEACH, -4.6, 5.1, "SW"),
		_v("l6_lem_mini3", M, AppConfig.COLOR_LEMON, -1.9, 5.1, "N"),          # Blocked by l6_sky_bus3!
		_v("l6_sky_mini4", M, AppConfig.COLOR_SKY, 0.4, 5.1, "N"),             # Blocked by l6_sky_bus3!
		_v("l6_mnt_car3", C, AppConfig.COLOR_MINT, 3.25, 5.1, "SE"),           # Buried trap!
		# Band 4 (z = 7.4): bottom anchor buses
		_v("l6_pch_bus3", B, AppConfig.COLOR_PEACH, -2.2, 7.5, "W"),
		_v("l6_sky_mini5", M, AppConfig.COLOR_SKY, 2.6, 7.5, "E"),
	]
	return {
		"vehicles": vehicles,
		"solution": [
			"l6_lem_bus1", "l6_sky_mini1", "l6_mnt_car2", "l6_pch_bus3",
			"l6_str_car1", "l6_lem_car2", "l6_pch_mini1", "l6_sky_bus3",
			"l6_lem_mini3", "l6_mnt_mini1", "l6_sky_mini5", "l6_str_car2",
			"l6_pch_car2", "l6_sky_mini4", "l6_mnt_car3", "l6_sky_car2"
		],
		"defeat_trap": ["l6_str_car1", "l6_str_car2", "l6_sky_car2", "l6_mnt_car2", "l6_mnt_car3"],
	}


static func _level_7_data() -> Dictionary:
	## Level 7 — Estrella de Mar (18 vehicles): diagonal blockers & buried starfish colors.
	## Bottom colors: Lemon (sand) -> Mint (seaweed) -> Sky / Peach / Strawberry.
	var C := VehicleSpec.VehicleType.SMALL_CAR
	var M := VehicleSpec.VehicleType.MINIBUS
	var B := VehicleSpec.VehicleType.LONG_BUS
	var vehicles: Array[Dictionary] = [
		# Band 0 (z = -2.2)
		_v("l7_lem_bus1", B, AppConfig.COLOR_LEMON, -2.6, -2.2, "W"),
		_v("l7_mnt_bus1", B, AppConfig.COLOR_MINT, 2.6, -2.2, "E"),
		# Band 1 (z = 0.2): 5 cars/minibuses including diagonals
		_v("l7_str_car1", C, AppConfig.COLOR_STRAWBERRY, -5.2, 0.2, "NW"),
		_v("l7_sky_mini1", M, AppConfig.COLOR_SKY, -2.5, 0.2, "N"),            # Blocked by l7_lem_bus1
		_v("l7_lem_car2", C, AppConfig.COLOR_LEMON, 0.0, 0.0, "N"),
		_v("l7_pch_mini1", M, AppConfig.COLOR_PEACH, 2.5, 0.2, "N"),           # Blocked by l7_mnt_bus1
		_v("l7_pch_car2", C, AppConfig.COLOR_PEACH, 5.2, 0.2, "NE"),
		# Band 2 (z = 2.6): double cross-buses
		_v("l7_sky_bus2", B, AppConfig.COLOR_SKY, -2.4, 2.6, "W"),
		_v("l7_str_mini2", M, AppConfig.COLOR_STRAWBERRY, 2.4, 2.6, "E"),
		# Band 3 (z = 5.1): 5 vehicles
		_v("l7_mnt_car2", C, AppConfig.COLOR_MINT, -5.2, 5.1, "SW"),
		_v("l7_lem_mini3", M, AppConfig.COLOR_LEMON, -2.5, 5.1, "N"),          # Blocked by l7_sky_bus2
		_v("l7_sky_car3", C, AppConfig.COLOR_SKY, 0.0, 4.9, "N"),
		_v("l7_str_mini3", M, AppConfig.COLOR_STRAWBERRY, 2.5, 5.1, "N"),      # Blocked by l7_str_mini2
		_v("l7_sky_car4", C, AppConfig.COLOR_SKY, 5.2, 5.1, "SE"),
		# Band 4 (z = 8.05): 4 south exits (clean clearance below Band 3 minibuses)
		_v("l7_pch_car3", C, AppConfig.COLOR_PEACH, -4.0, 8.05, "S"),
		_v("l7_mnt_mini3", M, AppConfig.COLOR_MINT, -1.4, 8.05, "S"),
		_v("l7_sky_mini5", M, AppConfig.COLOR_SKY, 1.4, 8.05, "S"),
		_v("l7_str_car4", C, AppConfig.COLOR_STRAWBERRY, 4.0, 8.05, "S"),
	]
	return {
		"vehicles": vehicles,
		"solution": [
			"l7_lem_bus1", "l7_mnt_bus1", "l7_sky_bus2", "l7_str_mini2",
			"l7_pch_car2", "l7_lem_car2", "l7_sky_mini1", "l7_lem_mini3",
			"l7_pch_mini1", "l7_str_car4", "l7_mnt_mini3", "l7_str_mini3",
			"l7_sky_mini5", "l7_mnt_car2", "l7_pch_car3", "l7_str_car1",
			"l7_sky_car3", "l7_sky_car4"
		],
		"defeat_trap": ["l7_str_car1", "l7_pch_car2", "l7_str_mini2", "l7_sky_car4", "l7_pch_car3"],
	}


static func _level_8_data() -> Dictionary:
	## Level 8 — Velero Tropical (20 vehicles): key Sky ocean buses locked behind mixed-color blockers!
	## Bottom colors: Sky (waves) -> Mint (island) -> Strawberry/Lemon (boat) -> Lavender (twilight).
	var C := VehicleSpec.VehicleType.SMALL_CAR
	var M := VehicleSpec.VehicleType.MINIBUS
	var B := VehicleSpec.VehicleType.LONG_BUS
	var vehicles: Array[Dictionary] = [
		# Band 0 (z = -2.2)
		_v("l8_sky_bus1", B, AppConfig.COLOR_SKY, -2.6, -2.2, "W"),
		_v("l8_lav_bus1", B, AppConfig.COLOR_LAVENDER, 2.6, -2.2, "E"),        # Buried trap!
		# Band 1 (z = 0.2): 5 vehicles
		_v("l8_lem_car1", C, AppConfig.COLOR_LEMON, -5.4, 0.2, "NW"),
		_v("l8_mnt_mini1", M, AppConfig.COLOR_MINT, -2.6, 0.2, "N"),           # Blocked by l8_sky_bus1
		_v("l8_sky_mini2", M, AppConfig.COLOR_SKY, 0.0, 0.2, "N"),
		_v("l8_str_mini1", M, AppConfig.COLOR_STRAWBERRY, 2.6, 0.2, "N"),      # Blocked by l8_lav_bus1
		_v("l8_str_car2", C, AppConfig.COLOR_STRAWBERRY, 5.4, 0.2, "NE"),
		# Band 2 (z = 2.6): 3 horizontal cross-blockers
		_v("l8_lav_car2", C, AppConfig.COLOR_LAVENDER, -5.2, 2.6, "W"),
		_v("l8_mnt_bus2", B, AppConfig.COLOR_MINT, -0.6, 2.6, "W"),            # Blocked by l8_lav_car2!
		_v("l8_lem_mini2", M, AppConfig.COLOR_LEMON, 4.2, 2.6, "E"),
		# Band 3 (z = 5.1): 6 vehicles
		_v("l8_sky_car3", C, AppConfig.COLOR_SKY, -5.4, 5.1, "SW"),
		_v("l8_str_car3", C, AppConfig.COLOR_STRAWBERRY, -2.8, 4.9, "N"),      # Blocked by l8_mnt_bus2
		_v("l8_lav_mini3", M, AppConfig.COLOR_LAVENDER, -0.6, 5.1, "N"),       # Blocked by l8_mnt_bus2
		_v("l8_lem_car3", C, AppConfig.COLOR_LEMON, 1.6, 4.9, "N"),
		_v("l8_lav_car4", C, AppConfig.COLOR_LAVENDER, 3.8, 5.1, "SE"),
		_v("l8_str_car4", C, AppConfig.COLOR_STRAWBERRY, 6.2, 5.1, "E"),
		# Band 4 (z = 7.8): 4 vehicles
		_v("l8_lav_mini5", M, AppConfig.COLOR_LAVENDER, -4.2, 7.8, "S"),
		_v("l8_sky_bus4", B, AppConfig.COLOR_SKY, -0.6, 7.8, "W"),             # Blocked by l8_lav_mini5!
		_v("l8_mnt_car3", C, AppConfig.COLOR_MINT, 3.0, 7.8, "S"),
		_v("l8_lem_car4", C, AppConfig.COLOR_LEMON, 5.4, 7.8, "S"),
	]
	return {
		"vehicles": vehicles,
		"solution": [
			"l8_sky_car3", "l8_sky_mini2", "l8_sky_bus1", "l8_str_car2",
			"l8_str_car4", "l8_mnt_car3", "l8_mnt_mini1", "l8_lem_mini2",
			"l8_lav_bus1", "l8_lav_mini5", "l8_lav_car2", "l8_sky_bus4",
			"l8_str_mini1", "l8_lem_car1", "l8_mnt_bus2", "l8_lav_mini3",
			"l8_lem_car4", "l8_str_car3", "l8_lem_car3", "l8_lav_car4"
		],
		"defeat_trap": ["l8_lav_bus1", "l8_lem_car1", "l8_str_car2", "l8_lav_car2", "l8_lem_mini2"],
	}


static func _level_9_data() -> Dictionary:
	## Level 9 — Piña Colada (22 vehicles): double-locked inner courtyard requiring deliberate sequencing.
	## Bottom colors: Peach (sand) -> Lavender (mat) -> Lemon/Peach (pineapple) -> Sky / Mint.
	var C := VehicleSpec.VehicleType.SMALL_CAR
	var M := VehicleSpec.VehicleType.MINIBUS
	var B := VehicleSpec.VehicleType.LONG_BUS
	var vehicles: Array[Dictionary] = [
		# Band 0 (z = -2.2)
		_v("l9_pch_bus1", B, AppConfig.COLOR_PEACH, -2.7, -2.2, "W"),
		_v("l9_sky_bus1", B, AppConfig.COLOR_SKY, 2.7, -2.2, "E"),
		# Band 1 (z = 0.2): 6 vehicles
		_v("l9_mnt_car1", C, AppConfig.COLOR_MINT, -5.8, 0.2, "NW"),
		_v("l9_lav_mini1", M, AppConfig.COLOR_LAVENDER, -3.2, 0.2, "N"),
		_v("l9_pch_car2", C, AppConfig.COLOR_PEACH, -1.0, 0.0, "N"),
		_v("l9_lem_mini1", M, AppConfig.COLOR_LEMON, 1.2, 0.2, "N"),
		_v("l9_sky_car2", C, AppConfig.COLOR_SKY, 3.5, 0.2, "NE"),
		_v("l9_mnt_car2", C, AppConfig.COLOR_MINT, 5.9, 0.2, "E"),
		# Band 2 (z = 2.6): 3 horizontal gatekeepers
		_v("l9_lav_car2", C, AppConfig.COLOR_LAVENDER, -5.4, 2.6, "W"),
		_v("l9_lem_bus2", B, AppConfig.COLOR_LEMON, -1.0, 2.6, "W"),           # Blocked by l9_lav_car2!
		_v("l9_sky_bus3", B, AppConfig.COLOR_SKY, 4.02, 2.6, "E"),
		# Band 3 (z = 5.1): 6 vehicles
		_v("l9_pch_car3", C, AppConfig.COLOR_PEACH, -5.6, 5.1, "SW"),
		_v("l9_sky_mini4", M, AppConfig.COLOR_SKY, -3.0, 5.1, "N"),            # Blocked by l9_lem_bus2
		_v("l9_mnt_mini3", M, AppConfig.COLOR_MINT, -0.8, 5.1, "N"),           # Blocked by l9_lem_bus2
		_v("l9_pch_mini4", M, AppConfig.COLOR_PEACH, 1.4, 5.1, "N"),           # Blocked by l9_sky_bus3
		_v("l9_lav_car3", C, AppConfig.COLOR_LAVENDER, 3.8, 5.1, "SE"),
		_v("l9_lem_car3", C, AppConfig.COLOR_LEMON, 6.2, 5.1, "E"),
		# Band 4 (z = 7.9): 5 south vehicles
		_v("l9_sky_car5", C, AppConfig.COLOR_SKY, -5.0, 7.9, "S"),
		_v("l9_lem_mini4", M, AppConfig.COLOR_LEMON, -2.5, 7.9, "S"),
		_v("l9_sky_mini6", M, AppConfig.COLOR_SKY, 0.0, 7.9, "S"),
		_v("l9_lav_mini4", M, AppConfig.COLOR_LAVENDER, 2.5, 7.9, "S"),
		_v("l9_mnt_car4", C, AppConfig.COLOR_MINT, 5.0, 7.9, "S"),
	]
	return {
		"vehicles": vehicles,
		"solution": [
			"l9_pch_bus1", "l9_pch_car2", "l9_pch_car3", "l9_lem_mini4",
			"l9_lem_car3", "l9_lav_mini1", "l9_lav_car2", "l9_lav_mini4",
			"l9_sky_bus1", "l9_lem_mini1", "l9_lem_bus2", "l9_pch_mini4",
			"l9_sky_car5", "l9_sky_bus3", "l9_sky_car2", "l9_sky_mini4",
			"l9_mnt_car2", "l9_mnt_car1", "l9_mnt_mini3", "l9_sky_mini6",
			"l9_mnt_car4", "l9_lav_car3"
		],
		"defeat_trap": ["l9_sky_bus1", "l9_mnt_car1", "l9_sky_car2", "l9_mnt_car2", "l9_sky_bus3"],
	}


static func _level_10_data() -> Dictionary:
	## Level 10 — Atardecer de Despedida (26 vehicles, Destination 1 Finale — unlocks Postcard #2!).
	## Bottom colors: Peach (shore) -> Strawberry/Lemon (sea) -> Peach/Lemon (sun) -> Lavender / Mint.
	var C := VehicleSpec.VehicleType.SMALL_CAR
	var M := VehicleSpec.VehicleType.MINIBUS
	var B := VehicleSpec.VehicleType.LONG_BUS
	var vehicles: Array[Dictionary] = [
		# Band 0 (z = -2.2): twin long buses
		_v("l10_pch_bus1", B, AppConfig.COLOR_PEACH, -2.8, -2.2, "W"),
		_v("l10_str_bus1", B, AppConfig.COLOR_STRAWBERRY, 2.8, -2.2, "E"),
		# Band 1 (z = 0.2): 6 vehicles across 8 orientations
		_v("l10_lav_car1", C, AppConfig.COLOR_LAVENDER, -6.0, 0.2, "NW"),
		_v("l10_lem_mini1", M, AppConfig.COLOR_LEMON, -3.4, 0.2, "N"),
		_v("l10_pch_mini2", M, AppConfig.COLOR_PEACH, -1.1, 0.2, "N"),
		_v("l10_str_car2", C, AppConfig.COLOR_STRAWBERRY, 1.1, 0.0, "N"),
		_v("l10_mnt_mini1", M, AppConfig.COLOR_MINT, 3.4, 0.2, "N"),
		_v("l10_lav_car2", C, AppConfig.COLOR_LAVENDER, 6.0, 0.2, "NE"),
		# Band 2 (z = 2.6): 4 horizontal blockers
		_v("l10_mnt_car2", C, AppConfig.COLOR_MINT, -5.8, 2.6, "W"),
		_v("l10_pch_bus3", B, AppConfig.COLOR_PEACH, -1.6, 2.6, "W"),          # Blocked by l10_mnt_car2
		_v("l10_lav_bus3", B, AppConfig.COLOR_LAVENDER, 3.0, 2.6, "E"),        # Blocked by l10_lem_car2
		_v("l10_lem_car2", C, AppConfig.COLOR_LEMON, 6.4, 2.6, "E"),
		# Band 3 (z = 5.1): 7 vehicles
		_v("l10_str_car3", C, AppConfig.COLOR_STRAWBERRY, -6.2, 5.1, "W"),
		_v("l10_lem_car3", C, AppConfig.COLOR_LEMON, -4.0, 4.9, "N"),
		_v("l10_str_mini4", M, AppConfig.COLOR_STRAWBERRY, -1.9, 5.1, "N"),
		_v("l10_pch_car4", C, AppConfig.COLOR_PEACH, 0.2, 4.9, "N"),
		_v("l10_lav_mini4", M, AppConfig.COLOR_LAVENDER, 2.2, 5.1, "N"),
		_v("l10_mnt_car3", C, AppConfig.COLOR_MINT, 4.3, 4.9, "N"),
		_v("l10_lav_car5", C, AppConfig.COLOR_LAVENDER, 6.4, 5.1, "E"),
		# Band 4 (z = 8.05): 7 lower vehicles (SW/SE + S, clean clearance below Band 3 minibuses)
		_v("l10_pch_car5", C, AppConfig.COLOR_PEACH, -6.0, 8.05, "SW"),
		_v("l10_lav_mini6", M, AppConfig.COLOR_LAVENDER, -3.5, 8.05, "S"),
		_v("l10_lem_mini4", M, AppConfig.COLOR_LEMON, -1.2, 8.05, "S"),
		_v("l10_str_car5", C, AppConfig.COLOR_STRAWBERRY, 1.0, 8.05, "S"),
		_v("l10_lav_mini7", M, AppConfig.COLOR_LAVENDER, 3.2, 8.05, "S"),
		_v("l10_mnt_car4", C, AppConfig.COLOR_MINT, 5.4, 8.05, "SE"),
		_v("l10_lav_car8", C, AppConfig.COLOR_LAVENDER, 7.90, 8.05, "S"),
	]
	return {
		"vehicles": vehicles,
		"solution": [
			"l10_pch_bus1", "l10_str_bus1", "l10_mnt_car2", "l10_lem_car2",
			"l10_lav_mini6", "l10_pch_bus3", "l10_str_car2", "l10_lem_mini1",
			"l10_mnt_mini1", "l10_pch_mini2", "l10_lav_bus3", "l10_str_mini4",
			"l10_lem_mini4", "l10_str_car3", "l10_lav_mini4", "l10_pch_car5",
			"l10_str_car5", "l10_lav_mini7", "l10_lem_car3", "l10_mnt_car3",
			"l10_pch_car4", "l10_lav_car1", "l10_lav_car2", "l10_lav_car5",
			"l10_mnt_car4", "l10_lav_car8"
		],
		"defeat_trap": ["l10_lav_car1", "l10_lav_car2", "l10_mnt_car2", "l10_lav_car5", "l10_mnt_car4"],
	}
