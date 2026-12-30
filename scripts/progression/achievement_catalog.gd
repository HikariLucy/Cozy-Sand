class_name AchievementCatalog
extends RefCounted

## Cozy Sand — 44 Original Ethical Achievements across 5 Categories (M8 Phase C).
## Categories:
## - exploration (10): journey progression across all 100 levels & 10 destinations
## - collection (8): postcards, cosmetics & thematic collections
## - mastery (9): skill goals (clean clears, <=4 bays, expert clears, streaks, comeback)
## - sand_vehicles (9): logical sand units (density-fair!) & vehicle collection milestones
## - special (8): Camila's cherry memories & 4 discrete secret achievements with gentle hints
##
## Every achievement has a stable ID, verifiable metric, target, XP reward, optional free
## cosmetic reward, and `retroactive_safe` flag so v2->v3 migration NEVER invents history.

const CAT_EXPLORATION: String = "exploration"
const CAT_COLLECTION: String = "collection"
const CAT_MASTERY: String = "mastery"
const CAT_SAND_VEHICLES: String = "sand_vehicles"
const CAT_SPECIAL: String = "special"
const CAT_GARAGE: String = "garage"

const CATEGORIES: Array[String] = [CAT_EXPLORATION, CAT_COLLECTION, CAT_MASTERY, CAT_SAND_VEHICLES, CAT_SPECIAL, CAT_GARAGE]

static var _catalog_cache: Array[Dictionary] = []
static var _by_id_cache: Dictionary = {}


static func get_category_label(cat: String) -> String:
	match cat:
		CAT_EXPLORATION:
			return "Exploración"
		CAT_COLLECTION:
			return "Colección"
		CAT_MASTERY:
			return "Maestría"
		CAT_SAND_VEHICLES:
			return "Arena y Vehículos"
		CAT_SPECIAL:
			return "Especiales de Camila"
		CAT_GARAGE:
			return "El Garaje de Camila"
		_:
			return "Logros"


static func get_all() -> Array[Dictionary]:
	_ensure_catalog()
	return _catalog_cache


static func get_by_category(cat: String) -> Array[Dictionary]:
	_ensure_catalog()
	var out: Array[Dictionary] = []
	for a: Dictionary in _catalog_cache:
		if str(a["category"]) == cat:
			out.append(a)
	return out


static func get_achievement(ach_id: String) -> Dictionary:
	_ensure_catalog()
	return _by_id_cache.get(ach_id, {}) as Dictionary


static func _ensure_catalog() -> void:
	if not _catalog_cache.is_empty():
		return

	var list: Array[Dictionary] = [
		# --- 1. EXPLORACIÓN (10) ---
		_mk("ach_first_step", "Primer Viaje", "Completa tu primer nivel en Playa de las Cerezas.",
			CAT_EXPLORATION, "star_filled", "unique_levels_completed", 1, 150, "", false, "", true),
		_mk("ach_levels_10", "Diez Recuerdos", "Supera 10 niveles únicos de la campaña.",
			CAT_EXPLORATION, "map", "unique_levels_completed", 10, 200, "", false, "", true),
		_mk("ach_levels_25", "Un Cuarto del Camino", "Supera 25 niveles únicos del viaje.",
			CAT_EXPLORATION, "map", "unique_levels_completed", 25, 250, "", false, "", true),
		_mk("ach_levels_50", "Mitad del Horizonte", "Supera 50 niveles únicos a lo largo del mundo.",
			CAT_EXPLORATION, "map", "unique_levels_completed", 50, 350, "", false, "", true),
		_mk("ach_levels_75", "Casi en Casa", "Supera 75 niveles únicos de la campaña.",
			CAT_EXPLORATION, "map", "unique_levels_completed", 75, 400, "", false, "", true),
		_mk("ach_levels_100", "Los 100 Paisajes", "Completa los 100 niveles de la campaña Arcade.",
			CAT_EXPLORATION, "star_filled", "unique_levels_completed", 100, 600, "frame_memory_album", false, "", true),
		_mk("ach_dest_01", "Brisa de Playa", "Completa todos los niveles de Playa de las Cerezas.",
			CAT_EXPLORATION, "map", "destinations_completed", 1, 250, "veh_tropical", false, "", true),
		_mk("ach_dest_05", "Cinco Destinos", "Completa 5 destinos temáticos del viaje.",
			CAT_EXPLORATION, "map", "destinations_completed", 5, 400, "veh_winter", false, "", true),
		_mk("ach_dest_10", "Vuelta Completa al Mundo", "Completa los 10 destinos temáticos de Cozy Sand.",
			CAT_EXPLORATION, "star_filled", "destinations_completed", 10, 600, "", false, "", true),
		_mk("ach_all_landscapes", "Todos los Paisajes", "Descubre y desbloquea los 10 paisajes del mapa.",
			CAT_EXPLORATION, "map", "unlocked_destinations_count", 10, 350, "", false, "", true),

		# --- 2. COLECCIÓN (8) ---
		_mk("ach_postcard_01", "Primera Postal", "Desbloquea tu primera postal ilustrada de Camila.",
			CAT_COLLECTION, "diary", "postcards_unlocked", 1, 150, "", false, "", true),
		_mk("ach_postcard_05", "Sobre de Recuerdos", "Reúne 5 postales en el Álbum de Camila.",
			CAT_COLLECTION, "diary", "postcards_unlocked", 5, 250, "", false, "", true),
		_mk("ach_postcard_10", "Mitad del Álbum", "Reúne 10 postales ilustradas del viaje.",
			CAT_COLLECTION, "diary", "postcards_unlocked", 10, 350, "veh_traveler", false, "", true),
		_mk("ach_postcard_15", "Casi Completo", "Reúne 15 postales en el diario de viaje.",
			CAT_COLLECTION, "diary", "postcards_unlocked", 15, 400, "", false, "", true),
		_mk("ach_postcard_20", "Álbum Completo", "Reúne las 20 postales originales del viaje de Camila.",
			CAT_COLLECTION, "diary", "postcards_unlocked", 20, 550, "veh_camila_edition", false, "", true),
		_mk("ach_first_cosmetic", "Primer Detalle", "Desbloquea tu primer cosmético gratuito jugando.",
			CAT_COLLECTION, "star_filled", "cosmetics_unlocked_non_default", 1, 150, "", false, "", true),
		_mk("ach_cosmetics_15", "Guardarropa Creativo", "Desbloquea 15 cosméticos gratuitos de personalización.",
			CAT_COLLECTION, "star_filled", "cosmetics_unlocked_non_default", 15, 350, "", false, "", true),
		_mk("ach_first_collection", "Colección Completa", "Completa íntegramente tu primera colección temática.",
			CAT_COLLECTION, "star_filled", "collections_completed", 1, 450, "", false, "", true),

		# --- 3. MAESTRÍA (9) ---
		_mk("ach_clean_clear_01", "Camino Despejado", "Completa una partida sin tocar ningún vehículo bloqueado.",
			CAT_MASTERY, "play", "clean_clears", 1, 200, "", false, "", false),
		_mk("ach_clean_clear_10", "Mano Serena", "Completa 10 partidas sin tocar vehículos bloqueados.",
			CAT_MASTERY, "play", "clean_clears", 10, 400, "title_master_planner", false, "", false),
		_mk("ach_four_bays_01", "Estación Ordenada", "Gana una partida utilizando como máximo 4 bahías a la vez.",
			CAT_MASTERY, "play", "four_bay_clears", 1, 220, "", false, "", false),
		_mk("ach_four_bays_10", "Maestro de la Estación", "Consigue 10 victorias usando como máximo 4 bahías.",
			CAT_MASTERY, "play", "four_bay_clears", 10, 420, "", false, "", false),
		_mk("ach_expert_clear", "Mente Brillante", "Supera un nivel de dificultad Experto (Nivel 12 o Nivel 67).",
			CAT_MASTERY, "star_filled", "expert_levels_completed", 1, 350, "", false, "", true),
		_mk("ach_streak_03", "Buen Ritmo", "Gana 3 partidas consecutivas sin derrotas intermedias.",
			CAT_MASTERY, "star_filled", "best_win_streak", 3, 200, "", false, "", false),
		_mk("ach_streak_07", "Flujo Imparable", "Gana 7 partidas consecutivas con total calma.",
			CAT_MASTERY, "star_filled", "best_win_streak", 7, 380, "", false, "", false),
		_mk("ach_comeback_win", "Volver a Intentar", "Supera un nivel justo después de una derrota previa.",
			CAT_MASTERY, "restart", "comeback_wins", 1, 200, "", false, "", false),
		_mk("ach_replay_lover", "Volver a Disfrutar", "Rejuega y completa 5 veces niveles ya superados.",
			CAT_MASTERY, "restart", "replayed_victories", 5, 280, "", false, "", false),

		# --- 4. ARENA Y VEHÍCULOS (9 — normalizados en unidades lógicas de arena!) ---
		_mk("ach_sand_10k", "Primeros Montículos", "Recolecta 10.000 unidades lógicas de arena (equitativo en todas las densidades).",
			CAT_SAND_VEHICLES, "sand", "logical_sand_collected", 10000, 150, "", false, "", false),
		_mk("ach_sand_50k", "Dunas de Colores", "Recolecta 50.000 unidades lógicas de arena.",
			CAT_SAND_VEHICLES, "sand", "logical_sand_collected", 50000, 250, "", false, "", false),
		_mk("ach_sand_200k", "Océano de Arena", "Recolecta 200.000 unidades lógicas de arena.",
			CAT_SAND_VEHICLES, "sand", "logical_sand_collected", 200000, 350, "", false, "", false),
		_mk("ach_sand_500k", "Maestra Granular", "Recolecta 500.000 unidades lógicas de arena.",
			CAT_SAND_VEHICLES, "sand", "logical_sand_collected", 500000, 480, "", false, "", false),
		_mk("ach_veh_25", "Flota en Marcha", "Llena por completo 25 vehículos en la estación.",
			CAT_SAND_VEHICLES, "play", "vehicles_filled", 25, 150, "", false, "", false),
		_mk("ach_veh_150", "Estación Activa", "Llena por completo 150 vehículos.",
			CAT_SAND_VEHICLES, "play", "vehicles_filled", 150, 260, "", false, "", false),
		_mk("ach_veh_500", "Gran Convoy", "Llena por completo 500 vehículos de colores.",
			CAT_SAND_VEHICLES, "play", "vehicles_filled", 500, 400, "", false, "", false),
		_mk("ach_long_buses_30", "Expreso de Arena", "Llena por completo 30 buses largos.",
			CAT_SAND_VEHICLES, "play", "long_buses_filled", 30, 300, "", false, "", false),
		_mk("ach_simultaneous_combo", "Lluvia Sincronizada", "Consigue 5 combinaciones de llenado simultáneo o consecutivo.",
			CAT_SAND_VEHICLES, "star_filled", "simultaneous_fill_combos", 5, 280, "", false, "", false),

		# --- 5. ESPECIALES DE CAMILA (8 — incluye 4 secretos con pistas discretas!) ---
		_mk("ach_camila_cherries", "Cerezas de Camila", "Completa el Nivel 5: Cerezas de Camila.",
			CAT_SPECIAL, "star_filled", "completed_level_5", 1, 220, "frame_camila_cherries", false, "", true),
		_mk("ach_firefly_night", "Noche de Luciérnagas", "Completa el Nivel 20: Luna entre Árboles.",
			CAT_SPECIAL, "star_filled", "completed_level_20", 1, 260, "title_firefly_friend", false, "", true),
		_mk("ach_sakura_breeze", "Pétalos al Viento", "Completa el Nivel 30: Jardín al Atardecer.",
			CAT_SPECIAL, "star_filled", "completed_level_30", 1, 280, "veh_cherry_blossom", false, "", true),
		_mk("ach_home_sweet_home", "Regreso a Casa", "Completa el Nivel 100: Álbum de los 10 Viajes.",
			CAT_SPECIAL, "home", "completed_level_100", 1, 500, "title_home_heart", false, "", true),
		_mk("ach_secret_wardrobe", "Toque Personal", "Personalizaste tu viaje equipando un cosmético en el Vestidor.",
			CAT_SPECIAL, "star_filled", "equipped_cosmetic_actions", 1, 180, "", true,
			"Pista: A veces basta cambiar de estilo en el Vestidor antes de viajar.", false),
		_mk("ach_secret_memory_keeper", "Mirar con Calma", "Abriste una postal en tamaño grande para disfrutar cada detalle.",
			CAT_SPECIAL, "diary", "postcards_zoomed", 1, 150, "", true,
			"Pista: Un buen recuerdo merece observarse en grande desde el Álbum.", false),
		_mk("ach_secret_dual_worlds", "Dos Perspectivas", "Probaste ambos estilos visuales: Pixel Art Premium y Miniatura 3D.",
			CAT_SPECIAL, "settings", "visual_styles_tried_count", 2, 200, "", true,
			"Pista: Un mismo paisaje puede contemplarse en dos dimensiones distintas.", false),
		_mk("ach_secret_cherry_pie", "Aroma a Cereza", "Completaste el Nivel 98: Pastel de Cerezas en Hogar, dulce hogar.",
			CAT_SPECIAL, "star_filled", "completed_level_98", 1, 250, "", true,
			"Pista: Un aroma dulce a cerezas recién horneadas te espera casi al final del camino.", true),

		# --- 6. EL GARAJE DE CAMILA (20 nuevos logros originales — M9 Phase J!) ---
		_mk("ach_g_first_clear", "Mi primer estacionamiento", "Completa tu primer desafío en El Garaje de Camila.",
			CAT_GARAGE, "play", "garage_completed", 1, 150, "", false, "", false),
		_mk("ach_g_path_clear", "Camino despejado", "Supera 5 desafíos únicos en El Garaje de Camila.",
			CAT_GARAGE, "play", "garage_completed", 5, 180, "", false, "", false),
		_mk("ach_g_ten_clears", "Diez desafíos completados", "Supera 10 desafíos únicos del Garaje.",
			CAT_GARAGE, "map", "garage_completed", 10, 220, "", false, "", false),
		_mk("ach_g_twentyfive", "Un cuarto de garaje", "Supera 25 desafíos únicos del Garaje.",
			CAT_GARAGE, "map", "garage_completed", 25, 280, "", false, "", false),
		_mk("ach_g_fifty_clears", "Cincuenta desafíos completados", "Supera 50 desafíos únicos en El Garaje de Camila.",
			CAT_GARAGE, "map", "garage_completed", 50, 380, "", false, "", false),
		_mk("ach_g_seventyfive", "Experta en maniobras", "Supera 75 desafíos únicos del Garaje.",
			CAT_GARAGE, "map", "garage_completed", 75, 450, "", false, "", false),
		_mk("ach_g_master", "Maestra del Garaje", "Completa los 100 desafíos de El Garaje de Camila.",
			CAT_GARAGE, "star_filled", "garage_completed", 100, 650, "", false, "", false),
		_mk("ach_g_first_gold", "Primera medalla de Oro", "Consigue tu primera medalla de Oro con movimientos óptimos.",
			CAT_GARAGE, "star_filled", "garage_gold_medals", 1, 180, "", false, "", false),
		_mk("ach_g_gold_10", "Diez medallas de Oro", "Consigue 10 medallas de Oro en El Garaje de Camila.",
			CAT_GARAGE, "star_filled", "garage_gold_medals", 10, 260, "", false, "", false),
		_mk("ach_g_gold_25", "Brillo dorado", "Consigue 25 medallas de Oro en desafíos del Garaje.",
			CAT_GARAGE, "star_filled", "garage_gold_medals", 25, 360, "", false, "", false),
		_mk("ach_g_gold_50", "Cincuenta medallas de Oro", "Consigue 50 medallas de Oro en El Garaje de Camila.",
			CAT_GARAGE, "star_filled", "garage_gold_medals", 50, 480, "", false, "", false),
		_mk("ach_g_gold_100", "Cien medallas de Oro", "Consigue la medalla de Oro en los 100 desafíos del Garaje.",
			CAT_GARAGE, "star_filled", "garage_gold_medals", 100, 800, "", false, "", false),
		_mk("ach_g_no_hints_10", "Sin pedir ayuda", "Completa 10 desafíos del Garaje sin utilizar pistas.",
			CAT_GARAGE, "star_filled", "garage_no_hint_clears", 10, 250, "", false, "", false),
		_mk("ach_g_first_try", "A la primera", "Supera un desafío sin deshacer, reiniciar ni usar pistas.",
			CAT_GARAGE, "play", "garage_first_try_clears", 1, 200, "", false, "", false),
		_mk("ach_g_backup_art", "El arte de retroceder", "Resuelve un desafío haciendo retroceder el auto de Camila para abrir paso.",
			CAT_GARAGE, "restart", "garage_backup_clears", 1, 220, "", false, "", false),
		_mk("ach_g_perfect_exit", "Una salida perfecta", "Consigue Medalla de Oro en un desafío sin usar pistas ni deshacer.",
			CAT_GARAGE, "star_filled", "garage_perfect_gold_clears", 1, 260, "", false, "", false),
		_mk("ach_g_collector", "Coleccionista de vehículos", "Desbloquea 5 diseños especiales de la colección El Garaje de Camila.",
			CAT_GARAGE, "star_filled", "garage_cars_unlocked", 5, 320, "", false, "", false),
		_mk("ach_g_ten_garages", "Los diez garajes", "Completa los 10 capítulos temáticos de El Garaje de Camila.",
			CAT_GARAGE, "home", "garage_chapters_completed", 10, 600, "", false, "", false),
		_mk("ach_g_home_again", "De regreso a casa", "Completa el desafío final G100: Todos los caminos a casa.",
			CAT_GARAGE, "home", "garage_completed_100", 1, 550, "", false, "", false),
		_mk("ach_g_grand_200", "La gran viajera", "Completa los 200 niveles de Cozy Sand (100 Aventura de Arena + 100 Garaje).",
			CAT_GARAGE, "star_filled", "total_200_levels_completed", 200, 1000, "title_grand_traveler", false, "", false),
	]

	_catalog_cache = list
	_by_id_cache.clear()
	for a: Dictionary in list:
		_by_id_cache[str(a["id"])] = a


static func _mk(id: String, name: String, desc: String, cat: String, ico: String, metric: String,
		target: int, xp: int, cosmetic_id: String, is_secret: bool, hint: String, retro_safe: bool) -> Dictionary:
	return {
		"id": id,
		"name": name,
		"description": desc,
		"category": cat,
		"icon": ico,
		"metric": metric,
		"target": target,
		"xp_reward": xp,
		"cosmetic_reward": cosmetic_id,
		"is_secret": is_secret,
		"secret_hint": hint,
		"retroactive_safe": retro_safe,
	}
