class_name CosmeticCatalog
extends RefCounted

## Cozy Sand — 100% Free, Ethical Cosmetic Personalization Catalog (M8 Phase D).
## Contains 55 original unlockable items across 5 categories:
## - 12 Sand Artwork Frames ("frame") — zero reduction of playable sand area!
## - 12 Vehicle Cosmetic Designs ("vehicle") — 100% preserves functional color, arrow, cargo & OBB!
## - 8 Vehicle Dash Trails ("trail") — lightweight zero-alloc visual flourishes
## - 8 Victory Celebrations ("celebration") — joyful, cozy particle bursts
## - 15 Profile Titles ("title") — expressive journey titles for Camila's album
## Grouped into 5 Thematic Collections for collection-completion achievements.

const CAT_FRAME: String = "frame"
const CAT_VEHICLE: String = "vehicle"
const CAT_GARAGE_CAR: String = "garage_car"
const CAT_TRAIL: String = "trail"
const CAT_CELEBRATION: String = "celebration"
const CAT_TITLE: String = "title"

const CATEGORIES: Array[String] = [CAT_FRAME, CAT_VEHICLE, CAT_GARAGE_CAR, CAT_TRAIL, CAT_CELEBRATION, CAT_TITLE]

const DEFAULT_EQUIPPED: Dictionary = {
	CAT_FRAME: "frame_classic_wood",
	CAT_VEHICLE: "veh_classic",
	CAT_GARAGE_CAR: "gcar_classic",
	CAT_TRAIL: "trail_classic_dust",
	CAT_CELEBRATION: "cel_classic_confetti",
	CAT_TITLE: "title_traveler_new",
}

static var _items_cache: Array[Dictionary] = []
static var _by_id_cache: Dictionary = {}
static var _collections_cache: Array[Dictionary] = []


static func get_category_label(cat: String) -> String:
	match cat:
		CAT_FRAME:
			return "Marcos de Arena"
		CAT_VEHICLE:
			return "Vehículos"
		CAT_GARAGE_CAR:
			return "Auto de Camila"
		CAT_TRAIL:
			return "Estelas"
		CAT_CELEBRATION:
			return "Celebraciones"
		CAT_TITLE:
			return "Títulos"
		_:
			return "Colección"


static func get_all_items() -> Array[Dictionary]:
	_ensure_catalog()
	return _items_cache


static func get_items_by_category(cat: String) -> Array[Dictionary]:
	_ensure_catalog()
	var out: Array[Dictionary] = []
	for item: Dictionary in _items_cache:
		if str(item["category"]) == cat:
			out.append(item)
	return out


static func get_item(item_id: String) -> Dictionary:
	_ensure_catalog()
	return _by_id_cache.get(item_id, {}) as Dictionary


static func has_item(item_id: String) -> bool:
	_ensure_catalog()
	return _by_id_cache.has(item_id)


static func get_default_for_category(cat: String) -> String:
	return str(DEFAULT_EQUIPPED.get(cat, ""))


static func get_collections() -> Array[Dictionary]:
	_ensure_catalog()
	return _collections_cache


static func _ensure_catalog() -> void:
	if not _items_cache.is_empty():
		return

	var items: Array[Dictionary] = []

	# ==========================================================================
	# D.1 — 12 SAND ARTWORK FRAMES (preserve 100% of sand viewport dimensions!)
	# ==========================================================================
	items.append(_mk_frame("frame_classic_wood", "Madera Clásica", "El cálido marco artesanal original de Cozy Sand.",
		Color("#B5743E"), Color("#5C3116"), Color("#E6B87A"), "default", "Desbloqueado desde el inicio", "col_summer_cherries", true, "wood"))
	items.append(_mk_frame("frame_camila_cherries", "Cerezas de Camila", "Laca rojo cereza con ribete crema inspirado en el vestido favorito de Camila.",
		Color("#B82542"), Color("#4A0E1C"), Color("#FFF0F4"), "xp_level_10", "Alcanza el Nivel 10 de experiencia o completa el Nivel 5", "col_summer_cherries", false, "cherries"))
	items.append(_mk_frame("frame_seashells", "Conchas Marinas", "Madera costera turquesa con perlas y reflejos de playa.",
		Color("#2A9EB8"), Color("#124D5E"), Color("#FFE9C2"), "dest_01_cherry_beach", "Completa el Destino 1: Playa de las Cerezas", "col_summer_cherries", false, "shells"))
	items.append(_mk_frame("frame_enchanted_forest", "Bosque Encantado", "Roble musgoso con destellos cálidos de luciérnaga.",
		Color("#2F6D48"), Color("#13301F"), Color("#FFE66D"), "dest_02_firefly_forest", "Completa el Destino 2: Bosque de las Luciérnagas", "col_living_nature", false, "moss"))
	items.append(_mk_frame("frame_sakura", "Sakura", "Laca japonesa rosa cerezo con esquinas doradas.",
		Color("#C94A6A"), Color("#541628"), Color("#FFDCE8"), "dest_03_sakura_garden", "Completa el Destino 3: Jardín de Sakura", "col_living_nature", false, "sakura"))
	items.append(_mk_frame("frame_candy", "Caramelo", "Marco pastel fresa-vainilla con brillo de confitería.",
		Color("#E07A8E"), Color("#6E2D3B"), Color("#FFF3D6"), "dest_04_candy_village", "Completa el Destino 4: Pueblo de los Dulces", "col_sweet_winter", false, "candy"))
	items.append(_mk_frame("frame_ice_crystal", "Cristal de Hielo", "Borde azul cristalino tallado con escarcha alpina.",
		Color("#5CA8DC"), Color("#1F4B6E"), Color("#E8F8FF"), "dest_05_snowy_alps", "Completa el Destino 5: Alpes Nevados", "col_sweet_winter", false, "ice"))
	items.append(_mk_frame("frame_sunflowers", "Girasoles", "Cedro bañado por el sol con ribete dorado de verano.",
		Color("#D69628"), Color("#63400B"), Color("#FFF0A6"), "dest_06_sunflower_valley", "Completa el Destino 6: Valle de los Girasoles", "col_living_nature", false, "sunflower"))
	items.append(_mk_frame("frame_golden_oasis", "Oasis Dorado", "Oro suave del desierto con incrustación turquesa.",
		Color("#C98230"), Color("#59320C"), Color("#4CE0D2"), "dest_07_golden_oasis", "Completa el Destino 7: Oasis Dorado", "col_magic_horizons", false, "oasis"))
	items.append(_mk_frame("frame_night_lanterns", "Faroles Nocturnos", "Madera índigo crepuscular iluminada con bordes ámbar.",
		Color("#3A2E5C"), Color("#17102E"), Color("#FFBE42"), "dest_08_lantern_city", "Completa el Destino 8: Ciudad de los Faroles", "col_magic_horizons", false, "lantern"))
	items.append(_mk_frame("frame_sky_clouds", "Nubes Celestes", "Marco celeste nacarado coronado por nubes suaves.",
		Color("#74BBE8"), Color("#2E648F"), Color("#FFFFFF"), "dest_09_cloud_islands", "Completa el Destino 9: Islas de las Nubes", "col_magic_horizons", false, "clouds"))
	items.append(_mk_frame("frame_memory_album", "Álbum de los Recuerdos", "Encuadernación artesanal de cuero miel y broche dorado del gran final.",
		Color("#8A4E28"), Color("#3D1E0C"), Color("#FFD54A"), "dest_10_home_sweet_home", "Completa el Destino 10: Hogar, dulce hogar", "col_camila_mastery", false, "album"))

	# ==========================================================================
	# D.2 — 12 VEHICLE COSMETIC DESIGNS (preserve functional color, arrow & OBB!)
	# ==========================================================================
	items.append(_mk_veh("veh_classic", "Clásico", "Acabado brillante de miniatura original de Cozy Sand.",
		"classic", Color("#FFFFFF"), Color("#FFD54A"), "default", "Desbloqueado desde el inicio", "col_summer_cherries", true))
	items.append(_mk_veh("veh_cherry_blossom", "Flor de Cerezo", "Delicados pétalos rosados pintados sobre el techo y capó.",
		"cherry_blossom", Color("#FFB8D0"), Color("#FFF0F5"), "ach_sakura_breeze", "Completa el logro «Pétalos al Viento» (Nivel 30)", "col_living_nature", false))
	items.append(_mk_veh("veh_tropical", "Tropical", "Franja costera crema y detalle de tabla de surf en el techo.",
		"tropical", Color("#FFF3D1"), Color("#38D6C8"), "ach_dest_01", "Completa el Destino 1: Playa de las Cerezas", "col_summer_cherries", false))
	items.append(_mk_veh("veh_vintage", "Vintage", "Doble franja clásica crema con faros ámbar retro.",
		"vintage", Color("#FFF4DC"), Color("#E6B86A"), "xp_level_15", "Alcanza el Nivel 15 de experiencia", "col_summer_cherries", false))
	items.append(_mk_veh("veh_picnic", "Picnic", "Toldo ligero con cuadrito pastel en el techo, siempre listo para la playa.",
		"picnic", Color("#FFFFFF"), Color("#FF94A8"), "xp_level_05", "Alcanza el Nivel 5 de experiencia", "col_summer_cherries", false))
	items.append(_mk_veh("veh_winter", "Invernal", "Suave ribete de escarcha blanca y detalles celestes alpinos.",
		"winter", Color("#E8F8FF"), Color("#8ED6FA"), "ach_dest_05", "Completa 5 destinos de la campaña", "col_sweet_winter", false))
	items.append(_mk_veh("veh_starlight", "Estelar", "Pequeña constelación dorada brillando sobre la carrocería.",
		"starlight", Color("#FFF4A3"), Color("#B8A4FF"), "xp_level_30", "Alcanza el Nivel 30 de experiencia", "col_magic_horizons", false))
	items.append(_mk_veh("veh_golden", "Dorado", "Molduras doradas de gala manteniendo el color funcional intacto.",
		"golden", Color("#FFD54A"), Color("#FFF4B8"), "xp_level_40", "Alcanza el Nivel 40 de experiencia", "col_camila_mastery", false))
	items.append(_mk_veh("veh_bakery", "Pastelería", "Glaseado crema ondulado y chispitas de colores en el techo.",
		"bakery", Color("#FFF7E8"), Color("#FF88B4"), "xp_level_25", "Alcanza el Nivel 25 de experiencia", "col_sweet_winter", false))
	items.append(_mk_veh("veh_garden", "Jardín", "Hojitas frescas y florecitas botánicas en los bordes del techo.",
		"garden", Color("#A4F0A0"), Color("#FFE878"), "xp_level_20", "Alcanza el Nivel 20 de experiencia", "col_living_nature", false))
	items.append(_mk_veh("veh_traveler", "Viajero", "Portaequipajes artesanal con maleta de recuerdos sobre el techo.",
		"traveler", Color("#C98A4E"), Color("#FFF0D2"), "ach_postcard_10", "Reúne 10 postales del viaje de Camila", "col_magic_horizons", false))
	items.append(_mk_veh("veh_camila_edition", "Edición Especial de Camila", "Cerezas rojas brillantes y ribete elegante en homenaje a Camila.",
		"camila_edition", Color("#E82246"), Color("#2E1820"), "xp_level_50_or_l100", "Alcanza el Nivel 50 o completa el álbum de 20 postales", "col_camila_mastery", false))

	# ==========================================================================
	# D.3 — 8 VEHICLE DASH TRAILS (lightweight, discrete, zero-alloc pool!)
	# ==========================================================================
	items.append(_mk_fx(CAT_TRAIL, "trail_classic_dust", "Polvo Suave", "Nubecitas cálidas y ligeras al arrancar cada vehículo.",
		"dust", [Color("#FFF4DC"), Color("#EAD4B0")], "default", "Desbloqueado desde el inicio", "col_summer_cherries", true))
	items.append(_mk_fx(CAT_TRAIL, "trail_petals", "Pétalos", "Suave rastro de pétalos rosados flotando al paso del vehículo.",
		"petals", [Color("#FF9CC0"), Color("#FFD6E6"), Color("#FFF5F8")], "xp_level_18", "Alcanza el Nivel 18 de experiencia", "col_living_nature", false))
	items.append(_mk_fx(CAT_TRAIL, "trail_stars", "Estrellas", "Pequeñas estrellitas brillantes tras cada maniobra.",
		"stars", [Color("#FFE259"), Color("#FFF5B8"), Color("#9CE0FF")], "xp_level_40", "Alcanza el Nivel 40 de experiencia", "col_magic_horizons", false))
	items.append(_mk_fx(CAT_TRAIL, "trail_leaves", "Hojas", "Hojitas verdes y otoñales bailando en el aire.",
		"leaves", [Color("#5CD67A"), Color("#A6E868"), Color("#FFB85C")], "xp_level_12", "Alcanza el Nivel 12 de experiencia", "col_living_nature", false))
	items.append(_mk_fx(CAT_TRAIL, "trail_snowflakes", "Copos de Nieve", "Cristales helados ligeros y silenciosos.",
		"snowflakes", [Color("#FFFFFF"), Color("#C8EEFF"), Color("#8FD4FA")], "xp_level_25", "Alcanza el Nivel 25 de experiencia", "col_sweet_winter", false))
	items.append(_mk_fx(CAT_TRAIL, "trail_bubbles", "Burbujas", "Burbujas marinas iridiscentes con brillo turquesa.",
		"bubbles", [Color("#8EF2FF"), Color("#E6FCFF"), Color("#74C8FF")], "xp_level_03", "Alcanza el Nivel 3 de experiencia", "col_summer_cherries", false))
	items.append(_mk_fx(CAT_TRAIL, "trail_fireflies", "Luciérnagas", "Chispas cálidas de luciérnaga siguiendo tu recorrido.",
		"fireflies", [Color("#FFEE66"), Color("#C8FF70"), Color("#FFB84D")], "xp_level_33", "Alcanza el Nivel 33 de experiencia", "col_magic_horizons", false))
	items.append(_mk_fx(CAT_TRAIL, "trail_gold_sparkles", "Destellos Dorados", "Estela dorada serena digna de una viajera experta.",
		"gold_sparkles", [Color("#FFD236"), Color("#FFF3A6"), Color("#FFAA2B")], "xp_level_47", "Alcanza el Nivel 47 de experiencia", "col_camila_mastery", false))

	# ==========================================================================
	# D.3b — 8 VICTORY CELEBRATION EFFECTS
	# ==========================================================================
	items.append(_mk_fx(CAT_CELEBRATION, "cel_classic_confetti", "Confeti Pastel", "Alegre lluvia de confeti de los 6 colores de Cozy Sand.",
		"confetti", [Color("#FF4F79"), Color("#38B6FF"), Color("#FFD236"), Color("#2DD881"), Color("#A66CFF"), Color("#FF9248")], "default", "Desbloqueado desde el inicio", "col_summer_cherries", true))
	items.append(_mk_fx(CAT_CELEBRATION, "cel_petals", "Lluvia de Pétalos", "Brisa primaveral de cerezos celebrando cada victoria.",
		"petals", [Color("#FF8EB6"), Color("#FFC4DA"), Color("#FFF0F5")], "xp_level_22", "Alcanza el Nivel 22 de experiencia", "col_living_nature", false))
	items.append(_mk_fx(CAT_CELEBRATION, "cel_stars", "Lluvia de Estrellas", "Constelaciones brillantes iluminando el tablero completado.",
		"stars", [Color("#FFE259"), Color("#A4D8FF"), Color("#FFFFFF")], "xp_level_44", "Alcanza el Nivel 44 de experiencia", "col_magic_horizons", false))
	items.append(_mk_fx(CAT_CELEBRATION, "cel_leaves", "Brisa de Hojas", "Remolino suave de hojas del bosque al terminar el cuadro.",
		"leaves", [Color("#3CC46E"), Color("#9CE05A"), Color("#F5A642")], "xp_level_15", "Alcanza el Nivel 15 de experiencia", "col_living_nature", false))
	items.append(_mk_fx(CAT_CELEBRATION, "cel_snowflakes", "Torbellino de Nieve", "Copos centelleantes de los Alpes Nevados.",
		"snowflakes", [Color("#FFFFFF"), Color("#CBEFFF"), Color("#82CEFA")], "xp_level_28", "Alcanza el Nivel 28 de experiencia", "col_sweet_winter", false))
	items.append(_mk_fx(CAT_CELEBRATION, "cel_bubbles", "Burbujas Festivas", "Burbujas soleadas de playa elevándose suavemente.",
		"bubbles", [Color("#72ECFF"), Color("#D6FAFF"), Color("#FFBAD2")], "xp_level_08", "Alcanza el Nivel 8 de experiencia", "col_summer_cherries", false))
	items.append(_mk_fx(CAT_CELEBRATION, "cel_fireflies", "Danza de Luciérnagas", "Linternas doradas danzando alrededor del recuerdo.",
		"fireflies", [Color("#FFF066"), Color("#B8FF78"), Color("#FFA838")], "xp_level_36", "Alcanza el Nivel 36 de experiencia", "col_magic_horizons", false))
	items.append(_mk_fx(CAT_CELEBRATION, "cel_gold_sparkles", "Destellos Dorados", "Brillos dorados cálidos para las grandes victorias.",
		"gold_sparkles", [Color("#FFD236"), Color("#FFF7C2"), Color("#FFA41B")], "xp_level_47", "Alcanza el Nivel 47 de experiencia", "col_camila_mastery", false))

	# ==========================================================================
	# D.4 — 15 PROFILE TITLES
	# ==========================================================================
	items.append(_mk_title("title_traveler_new", "Viajera Curiosa", "El comienzo de una gran colección de recuerdos.", "default", "Desbloqueado desde el inicio", "col_summer_cherries", true))
	items.append(_mk_title("title_beach_dreamer", "Soñadora de la Playa", "Lleva siempre arena dorada en los recuerdos.", "xp_level_05", "Alcanza el Nivel 5 de experiencia", "col_summer_cherries", false))
	items.append(_mk_title("title_firefly_friend", "Amiga de las Luciérnagas", "Conoce cada sendero iluminado del bosque.", "ach_firefly_night", "Completa el Nivel 20: Luna entre Árboles", "col_living_nature", false))
	items.append(_mk_title("title_sakura_keeper", "Guardiana del Cerezo", "Camina sin prisa bajo la lluvia de pétalos.", "dest_03_sakura_garden", "Completa el Destino 3: Jardín de Sakura", "col_living_nature", false))
	items.append(_mk_title("title_sweet_baker", "Repostera de Arena", "Convierte cada dibujo en un recuerdo dulce.", "dest_04_candy_village", "Completa el Destino 4: Pueblo de los Dulces", "col_sweet_winter", false))
	items.append(_mk_title("title_alpine_explorer", "Exploradora Alpina", "Encuentra calma incluso en la cima nevada.", "dest_05_snowy_alps", "Completa el Destino 5: Alpes Nevados", "col_sweet_winter", false))
	items.append(_mk_title("title_sunflower_walker", "Caminante del Sol", "Sigue la luz tibia de los girasoles.", "dest_06_sunflower_valley", "Completa el Destino 6: Valle de los Girasoles", "col_living_nature", false))
	items.append(_mk_title("title_oasis_navigator", "Navegante del Oasis", "Guía cada vehículo entre dunas y estrellas.", "dest_07_golden_oasis", "Completa el Destino 7: Oasis Dorado", "col_magic_horizons", false))
	items.append(_mk_title("title_lantern_watcher", "Vigía de los Faroles", "Contempla la ciudad cálida al anochecer.", "dest_08_lantern_city", "Completa el Destino 8: Ciudad de los Faroles", "col_magic_horizons", false))
	items.append(_mk_title("title_cloud_captain", "Capitana de las Nubes", "Navega serena entre faros celestes.", "dest_09_cloud_islands", "Completa el Destino 9: Islas de las Nubes", "col_magic_horizons", false))
	items.append(_mk_title("title_home_heart", "Corazón del Hogar", "Regresó a casa con el álbum lleno de cariño.", "ach_home_sweet_home", "Completa el Nivel 100: Álbum de los 10 Viajes", "col_camila_mastery", false))
	items.append(_mk_title("title_master_planner", "Estratega Serena", "Encuentra siempre la salida perfecta sin prisa.", "xp_level_20", "Alcanza el Nivel 20 o completa 10 partidas sin bloqueos", "col_camila_mastery", false))
	items.append(_mk_title("title_sand_artisan", "Artesana de la Arena", "Cada grano encuentra su lugar con paciencia.", "xp_level_10", "Alcanza el Nivel 10 de experiencia", "col_summer_cherries", false))
	items.append(_mk_title("title_memory_collector", "Coleccionista de Recuerdos", "Atesora cada postal y paisaje del viaje.", "xp_level_30", "Alcanza el Nivel 30 de experiencia", "col_camila_mastery", false))
	items.append(_mk_title("title_camila_legend", "Viajera de los 10 Horizontes", "Máxima distinción del viaje completo de Camila.", "xp_level_50", "Alcanza el Nivel 50 de experiencia", "col_camila_mastery", false))
	items.append(_mk_title("title_grand_traveler", "La gran viajera", "Reconocimiento absoluto por completar los 200 niveles de Cozy Sand (100 Arena + 100 Garaje).", "ach_g_grand_200", "Completa los 100 niveles de Aventura de Arena y los 100 de El Garaje de Camila", "col_camila_garage", false))

	# ==========================================================================
	# M9 PHASE I — 11 CAMILA PROTAGONIST CARS ("El Garaje de Camila" Collection)
	# Default Classic + 10 distinct destination-crafted chapter cars (NEVER plain recolors!)
	# ==========================================================================
	items.append(_mk_gcar("gcar_classic", "Cerecita Clásica", "El convertible rojo cereza original de Camila con insignia de cerezas y doble ribete crema.",
		Color("#E52B50"), Color("#FFF4E6"), Color("#2E8B57"), "cherry_stripes", "cherry_emblem", "convertible_bow", Color("#FF6B8B"), 0, "default", "Desbloqueado desde el inicio", true))
	items.append(_mk_gcar("gcar_ch01", "Cerecita del Mar", "Carrocería coral costera con rayas turquesa, tabla de surf mini y detalles de conchas marinas.",
		Color("#FF5768"), Color("#38D6C8"), Color("#FFE596"), "wave_stripes", "seashell_crest", "mini_surfboard", Color("#5EF0E4"), 1, "garage_ch01", "Completa el Capítulo 1 del Garaje: Playa de las Cerezas", false))
	items.append(_mk_gcar("gcar_ch02", "Luciérnaga Nocturna", "Rojo baya profundo con moldura verde bosque, farol cálido en el techo y chispas doradas.",
		Color("#B52B5C"), Color("#FFEE66"), Color("#3B8F5E"), "firefly_trails", "lantern_crest", "glow_lantern", Color("#FFE85E"), 2, "garage_ch02", "Completa el Capítulo 2 del Garaje: Bosque de las Luciérnagas", false))
	items.append(_mk_gcar("gcar_ch03", "Sakura de Primavera", "Laca cerezo pastel con pétalos pintados a mano, ribete dorado japonés y abanico en el capó.",
		Color("#F26D9A"), Color("#FFDCE8"), Color("#FFD54A"), "sakura_petals", "sakura_fan", "petal_ribbon", Color("#FFB5D0"), 3, "garage_ch03", "Completa el Capítulo 3 del Garaje: Jardín de Sakura", false))
	items.append(_mk_gcar("gcar_ch04", "Caramelo de Fresa", "Acabado fresa glaseado con ondas crema de confitería, chispas dulces y sombrilla pastel.",
		Color("#FF4D7E"), Color("#FFF5DC"), Color("#7EE0FF"), "candy_swirl", "sprinkle_badge", "waffle_canopy", Color("#FFA8C8"), 4, "garage_ch04", "Completa el Capítulo 4 del Garaje: Pueblo de los Dulces", false))
	items.append(_mk_gcar("gcar_ch05", "Copito de Nieve", "Carmín alpino con escarcha cristalina, porta-esquís de madera en el techo y brillo celeste.",
		Color("#D9325A"), Color("#E6F8FF"), Color("#7AC8FA"), "frost_chevron", "snowflake_crest", "alpine_skis", Color("#B8ECFF"), 5, "garage_ch05", "Completa el Capítulo 5 del Garaje: Alpes Nevados", false))
	items.append(_mk_gcar("gcar_ch06", "Girasol Viajero", "Coral cálido solar con franjas doradas de pradera, canasta campestre y pétalos de girasol.",
		Color("#E84B3C"), Color("#FFD94A"), Color("#56B84C"), "sunflower_bands", "sunflower_crest", "picnic_basket", Color("#FFE066"), 6, "garage_ch06", "Completa el Capítulo 6 del Garaje: Valle de los Girasoles", false))
	items.append(_mk_gcar("gcar_ch07", "Estrella del Oasis", "Rubí del desierto con incrustación turquesa, tapiz artesanal en el techo y estrella dorada.",
		Color("#D6304E"), Color("#FFD24C"), Color("#3CD8CC"), "oasis_mosaic", "compass_star", "desert_canopy", Color("#FFE278"), 7, "garage_ch07", "Completa el Capítulo 7 del Garaje: Oasis Dorado", false))
	items.append(_mk_gcar("gcar_ch08", "Farol de Medianoche", "Granate crepuscular con filigranas ámbar luminosas y pequeños farolillos colgantes.",
		Color("#9E244E"), Color("#FFB938"), Color("#FFF0B8"), "lantern_filigree", "paper_lantern", "twin_lanterns", Color("#FFC854"), 8, "garage_ch08", "Completa el Capítulo 8 del Garaje: Ciudad de los Faroles", false))
	items.append(_mk_gcar("gcar_ch09", "Algodón de Nube", "Rosa amanecer nacarado con alitas laterales celestes, estela de vapor y escudo de nube.",
		Color("#F25C84"), Color("#FFFFFF"), Color("#86D2FF"), "cloud_wings", "sky_crest", "aero_wings", Color("#C4ECFF"), 9, "garage_ch09", "Completa el Capítulo 9 del Garaje: Islas de las Nubes", false))
	items.append(_mk_gcar("gcar_ch10", "Camino a Casa", "Edición conmemorativa rojo cereza y oro miel con maleta de recuerdos y corona de los 10 viajes.",
		Color("#C91E42"), Color("#FFD54A"), Color("#FFF4D2"), "royal_cherries", "home_crown", "memory_luggage", Color("#FFE26A"), 10, "garage_ch10", "Completa el Capítulo 10 del Garaje: Hogar, dulce hogar", false))

	_items_cache = items
	_by_id_cache.clear()
	for it: Dictionary in items:
		_by_id_cache[str(it["id"])] = it

	_collections_cache = [
		{
			"id": "col_summer_cherries",
			"name": "Verano y Cerezas",
			"subtitle": "Sol costero, conchas marinas y el estilo clásico de Camila",
			"accent": Color("#F23B6A"),
			"items": ["frame_classic_wood", "frame_camila_cherries", "frame_seashells", "veh_classic", "veh_tropical", "veh_picnic", "trail_bubbles", "cel_bubbles"],
		},
		{
			"id": "col_living_nature",
			"name": "Naturaleza Viva",
			"subtitle": "Bosques iluminados, cerezos en flor y campos dorados",
			"accent": Color("#2DB86A"),
			"items": ["frame_enchanted_forest", "frame_sakura", "frame_sunflowers", "veh_cherry_blossom", "veh_garden", "trail_leaves", "trail_petals", "cel_leaves", "cel_petals"],
		},
		{
			"id": "col_sweet_winter",
			"name": "Dulce Invierno",
			"subtitle": "Confiterías pastel y cabañas cálidas en los Alpes",
			"accent": Color("#4AAAE8"),
			"items": ["frame_candy", "frame_ice_crystal", "veh_winter", "veh_bakery", "trail_snowflakes", "cel_snowflakes"],
		},
		{
			"id": "col_magic_horizons",
			"name": "Horizontes Mágicos",
			"subtitle": "Oasis bajo estrellas, faroles nocturnos y puertos de nubes",
			"accent": Color("#9856E8"),
			"items": ["frame_golden_oasis", "frame_night_lanterns", "frame_sky_clouds", "veh_starlight", "veh_traveler", "trail_fireflies", "trail_stars", "cel_fireflies", "cel_stars"],
		},
		{
			"id": "col_camila_mastery",
			"name": "Maestría de Camila",
			"subtitle": "Los recuerdos más especiales del viaje completo",
			"accent": Color("#FFAE2B"),
			"items": ["frame_memory_album", "veh_golden", "veh_camila_edition", "trail_gold_sparkles", "cel_gold_sparkles", "title_home_heart", "title_camila_legend"],
		},
		{
			"id": "col_camila_garage",
			"name": "El Garaje de Camila",
			"subtitle": "Los 10 diseños exclusivos del auto de Camila por cada destino del viaje",
			"accent": Color("#E52B50"),
			"items": ["gcar_classic", "gcar_ch01", "gcar_ch02", "gcar_ch03", "gcar_ch04", "gcar_ch05", "gcar_ch06", "gcar_ch07", "gcar_ch08", "gcar_ch09", "gcar_ch10"],
		},
	]


static func _mk_frame(id: String, name: String, desc: String, outer_c: Color, border_c: Color, accent_c: Color,
		src: String, req_txt: String, col_id: String, is_def: bool, motif: String) -> Dictionary:
	return {
		"id": id,
		"category": CAT_FRAME,
		"name": name,
		"description": desc,
		"outer_color": outer_c,
		"border_color": border_c,
		"accent_color": accent_c,
		"motif": motif,
		"unlock_source": src,
		"requirement_text": req_txt,
		"collection_id": col_id,
		"is_default": is_def,
	}


static func _mk_veh(id: String, name: String, desc: String, pattern: String, accent_a: Color, accent_b: Color,
		src: String, req_txt: String, col_id: String, is_def: bool) -> Dictionary:
	return {
		"id": id,
		"category": CAT_VEHICLE,
		"name": name,
		"description": desc,
		"pattern": pattern,
		"accent_color": accent_a,
		"secondary_color": accent_b,
		"unlock_source": src,
		"requirement_text": req_txt,
		"collection_id": col_id,
		"is_default": is_def,
	}


static func _mk_fx(cat: String, id: String, name: String, desc: String, shape: String, colors: Array[Color],
		src: String, req_txt: String, col_id: String, is_def: bool) -> Dictionary:
	return {
		"id": id,
		"category": cat,
		"name": name,
		"description": desc,
		"shape": shape,
		"colors": colors,
		"accent_color": colors[0],
		"unlock_source": src,
		"requirement_text": req_txt,
		"collection_id": col_id,
		"is_default": is_def,
	}


static func _mk_title(id: String, name: String, desc: String, src: String, req_txt: String, col_id: String, is_def: bool) -> Dictionary:
	return {
		"id": id,
		"category": CAT_TITLE,
		"name": name,
		"description": desc,
		"accent_color": Color("#FFAE2B"),
		"unlock_source": src,
		"requirement_text": req_txt,
		"collection_id": col_id,
		"is_default": is_def,
	}


static func _mk_gcar(id: String, name: String, desc: String, body_c: Color, stripe_c: Color, acc_c: Color,
		pattern: String, decal: String, accessory: String, glow_c: Color, chapter: int,
		src: String, req_txt: String, is_def: bool) -> Dictionary:
	return {
		"id": id,
		"category": CAT_GARAGE_CAR,
		"name": name,
		"description": desc,
		"body_color": body_c,
		"stripe_color": stripe_c,
		"accent_color": acc_c,
		"secondary_color": stripe_c,
		"pattern": pattern,
		"decal": decal,
		"roof_accessory": accessory,
		"glow_color": glow_c,
		"chapter": chapter,
		"unlock_source": src,
		"requirement_text": req_txt,
		"collection_id": "col_camila_garage",
		"is_default": is_def,
	}
