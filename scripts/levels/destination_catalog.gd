class_name DestinationCatalog
extends RefCounted

## Modular Arcade Campaign Catalog (M3.4 / M3.5 / M4.7).
## Prepared for exactly 100 main Arcade levels distributed across 10 themed destinations (10 levels each),
## 20 narrative postcards (every 5 levels), and idempotent chapter/milestone badges.
## In M4, Destination 1 (Playa de las Cerezas, levels 1-10) and Destination 2 (Bosque de las Luciérnagas,
## levels 11-20) plus Postcards 1-4 (levels 5, 10, 15, 20) are live & verified;
## Destinations 3-10 (levels 21-100) are honestly marked "Próximamente".

const TOTAL_PLANNED_LEVELS: int = 100
const PLAYABLE_LEVELS_COUNT: int = 100
const TOTAL_PLANNED_POSTCARDS: int = 20


static func get_destinations() -> Array[Dictionary]:
	return [
		{
			"id": "dest_01_cherry_beach",
			"index": 1,
			"name": "Playa de las Cerezas",
			"subtitle": "Sol, castillos de arena y brisa turquesa",
			"level_start": 1,
			"level_end": 10,
			"available": true,
			"theme_key": "tropical_beach",
			"accent_color": Color("#2297E6"),
			"cover_path": "res://assets/textures/camila/camila_beach_hero.jpg",
			"ambient_audio_hint": "Olas suaves y brisa costera (planificado en M6)",
			"postcards": ["pc_01_sunset", "pc_02_farewell_beach"],
			"chapter_badge_id": "badge_dest_01",
			"chapter_badge_name": "Recuerdo de Playa de las Cerezas",
		},
		{
			"id": "dest_02_firefly_forest",
			"index": 2,
			"name": "Bosque de las Luciérnagas",
			"subtitle": "Hongos mágicos, luciérnagas y senderos bajo la luna",
			"level_start": 11,
			"level_end": 20,
			"available": true,
			"theme_key": "firefly_forest",
			"accent_color": Color("#1CB872"),
			"cover_path": "res://assets/textures/camila/postcard_03_fireflies_trail.jpg",
			"ambient_audio_hint": "Brisa suave, hojas y luciérnagas nocturnas (M6)",
			"postcards": ["pc_03_fireflies_trail", "pc_04_forest_moon"],
			"chapter_badge_id": "badge_dest_02",
			"chapter_badge_name": "Farol del Bosque de las Luciérnagas",
		},
		{
			"id": "dest_03_sakura_garden",
			"index": 3,
			"name": "Jardín de Sakura",
			"subtitle": "Cerezos en flor, puentes de madera y pétalos al viento",
			"level_start": 21,
			"level_end": 30,
			"available": true,
			"theme_key": "sakura_garden",
			"accent_color": Color("#F07EA8"),
			"cover_path": "res://assets/textures/camila/postcard_05_sakura_walk.jpg",
			"ambient_audio_hint": "Brisa primaveral y campanillas suaves de jardín",
			"postcards": ["pc_05_sakura_bridge", "pc_06_sakura_picnic"],
			"chapter_badge_id": "badge_dest_03",
			"chapter_badge_name": "Pétalo del Jardín de Sakura",
		},
		{
			"id": "dest_04_candy_village",
			"index": 4,
			"name": "Pueblo de los Dulces",
			"subtitle": "Pastelerías pastel, toldos rayados y plazas aromáticas",
			"level_start": 31,
			"level_end": 40,
			"available": true,
			"theme_key": "candy_village",
			"accent_color": Color("#EB5E85"),
			"cover_path": "res://assets/textures/camila/postcard_07_candy_cafe.jpg",
			"ambient_audio_hint": "Ambiente acogedor de pastelería y brisa dulce",
			"postcards": ["pc_07_bakery", "pc_08_sweet_plaza"],
			"chapter_badge_id": "badge_dest_04",
			"chapter_badge_name": "Sello del Pueblo Dulce",
		},
		{
			"id": "dest_05_snowy_alps",
			"index": 5,
			"name": "Alpes Nevados",
			"subtitle": "Cabañas acogedoras, pinos blancos y nieve crujiente",
			"level_start": 41,
			"level_end": 50,
			"available": true,
			"theme_key": "snowy_alps",
			"accent_color": Color("#4AA6E5"),
			"cover_path": "res://assets/textures/camila/postcard_09_alps_cocoa.jpg",
			"ambient_audio_hint": "Viento sereno de montaña y chimenea cálida",
			"postcards": ["pc_09_chalet", "pc_10_summit_view"],
			"chapter_badge_id": "badge_dest_05",
			"chapter_badge_name": "Estrella de los Alpes",
		},
		{
			"id": "dest_06_sunflower_valley",
			"index": 6,
			"name": "Valle de los Girasoles",
			"subtitle": "Colinas doradas, molinos tranquilos y tardes soleadas",
			"level_start": 51,
			"level_end": 60,
			"available": true,
			"theme_key": "sunflower_valley",
			"accent_color": Color("#F2B818"),
			"cover_path": "res://assets/textures/camila/postcard_11_sunflower_path.jpg",
			"ambient_audio_hint": "Brisa cálida sobre campos de verano y girasoles",
			"postcards": ["pc_11_sunflower_path", "pc_12_golden_hill"],
			"chapter_badge_id": "badge_dest_06",
			"chapter_badge_name": "Sol del Valle",
		},
		{
			"id": "dest_07_golden_oasis",
			"index": 7,
			"name": "Oasis Dorado",
			"subtitle": "Dunas suaves, palmeras frescas y manantiales bajo estrellas",
			"level_start": 61,
			"level_end": 70,
			"available": true,
			"theme_key": "golden_oasis",
			"accent_color": Color("#F28A30"),
			"cover_path": "res://assets/textures/camila/postcard_13_oasis_spring.jpg",
			"ambient_audio_hint": "Viento tibio sobre dunas y murmullo de manantial",
			"postcards": ["pc_13_oasis_spring", "pc_14_starlight_dunes"],
			"chapter_badge_id": "badge_dest_07",
			"chapter_badge_name": "Brújula del Oasis",
		},
		{
			"id": "dest_08_lantern_city",
			"index": 8,
			"name": "Ciudad de los Faroles",
			"subtitle": "Miradores cálidos, tranvías cozy y faroles de papel",
			"level_start": 71,
			"level_end": 80,
			"available": true,
			"theme_key": "lantern_city",
			"accent_color": Color("#9A52E8"),
			"cover_path": "res://assets/textures/camila/postcard_15_lantern_street.jpg",
			"ambient_audio_hint": "Lluvia cálida y armonía nocturna bajo faroles",
			"postcards": ["pc_15_lantern_street", "pc_16_rooftop_tea"],
			"chapter_badge_id": "badge_dest_08",
			"chapter_badge_name": "Farol de la Ciudad",
		},
		{
			"id": "dest_09_cloud_islands",
			"index": 9,
			"name": "Islas de las Nubes",
			"subtitle": "Nubes esponjosas, faros celestes y puentes colgantes",
			"level_start": 81,
			"level_end": 90,
			"available": true,
			"theme_key": "cloud_islands",
			"accent_color": Color("#3FB6E8"),
			"cover_path": "res://assets/textures/camila/postcard_17_cloud_harbor.jpg",
			"ambient_audio_hint": "Brisa de altura y arpa celeste suave",
			"postcards": ["pc_17_cloud_harbor", "pc_18_sky_lighthouse"],
			"chapter_badge_id": "badge_dest_09",
			"chapter_badge_name": "Ala de las Nubes",
		},
		{
			"id": "dest_10_home_sweet_home",
			"index": 10,
			"name": "Hogar, dulce hogar",
			"subtitle": "Todos los recuerdos reunidos en el álbum de Camila",
			"level_start": 91,
			"level_end": 100,
			"available": true,
			"theme_key": "home_sweet_home",
			"accent_color": Color("#E85A6B"),
			"cover_path": "res://assets/textures/camila/postcard_19_home_garden.jpg",
			"ambient_audio_hint": "Brisa tibia del jardín y hogar acogedor de Camila",
			"postcards": ["pc_19_home_garden", "pc_20_full_album"],
			"chapter_badge_id": "badge_dest_10",
			"chapter_badge_name": "Álbum Completo de Camila",
		},
	]


static func get_destination_for_level(level_number: int) -> Dictionary:
	for d: Dictionary in get_destinations():
		if level_number >= int(d["level_start"]) and level_number <= int(d["level_end"]):
			return d
	return get_destinations()[0]


static func get_postcards() -> Array[Dictionary]:
	## Complete 20-postcard diary blueprint; Postcards 1-4 (Levels 5, 10, 15, 20) are live & illustrated in M4!
	var list: Array[Dictionary] = [
		{
			"id": "pc_01_sunset",
			"index": 1,
			"unlock_level": 5,
			"destination_id": "dest_01_cherry_beach",
			"title": "Nuestro primer atardecer",
			"caption": "Después de los primeros castillos y rompecabezas, Camila se detiene a mirar el cielo dorado sobre la playa.",
			"image_path": "res://assets/textures/camila/postcard_01_sunset.jpg",
			"implemented": true,
		},
		{
			"id": "pc_02_farewell_beach",
			"index": 2,
			"unlock_level": 10,
			"destination_id": "dest_01_cherry_beach",
			"title": "Hasta pronto, playa",
			"caption": "Con la arena en los recuerdos y una sonrisa enorme, Camila se despide del mar rumbo al Bosque de las Luciérnagas.",
			"image_path": "res://assets/textures/camila/postcard_02_farewell_beach.jpg",
			"implemented": true,
		},
		{
			"id": "pc_03_fireflies_trail",
			"index": 3,
			"unlock_level": 15,
			"destination_id": "dest_02_firefly_forest",
			"title": "Sendero de luciérnagas",
			"caption": "Entre hongos encantados y luces doradas, Camila camina feliz por el sendero del bosque al anochecer.",
			"image_path": "res://assets/textures/camila/postcard_03_fireflies_trail.jpg",
			"implemented": true,
		},
		{
			"id": "pc_04_forest_moon",
			"index": 4,
			"unlock_level": 20,
			"destination_id": "dest_02_firefly_forest",
			"title": "Té bajo la luna del bosque",
			"caption": "Tras resolver los diez misterios del bosque, Camila disfruta una taza tibia bajo la luna rodeada de luciérnagas.",
			"image_path": "res://assets/textures/camila/postcard_04_forest_moon.jpg",
			"implemented": true,
		},
		{
			"id": "pc_05_sakura_bridge",
			"index": 5,
			"unlock_level": 25,
			"destination_id": "dest_03_sakura_garden",
			"title": "Primer paseo entre cerezos",
			"caption": "Sobre el puente de madera del estanque koi, Camila respira la brisa rosada mientras caen los primeros pétalos de sakura.",
			"image_path": "res://assets/textures/camila/postcard_05_sakura_walk.jpg",
			"implemented": true,
		},
		{
			"id": "pc_06_sakura_picnic",
			"index": 6,
			"unlock_level": 30,
			"destination_id": "dest_03_sakura_garden",
			"title": "Recuerdo del Jardín de Sakura",
			"caption": "Con té tibio al atardecer y faroles encendidos frente a la pagoda, Camila guarda el aroma de la primavera en su diario.",
			"image_path": "res://assets/textures/camila/postcard_06_sakura_sunset.jpg",
			"implemented": true,
		},
		{
			"id": "pc_07_bakery",
			"index": 7,
			"unlock_level": 35,
			"destination_id": "dest_04_candy_village",
			"title": "Una tarde de café y dulces",
			"caption": "Bajo un toldo rayado frente a la pastelería artesanal, Camila disfruta macarons, cupcakes y café recién hecho.",
			"image_path": "res://assets/textures/camila/postcard_07_candy_cafe.jpg",
			"implemented": true,
		},
		{
			"id": "pc_08_sweet_plaza",
			"index": 8,
			"unlock_level": 40,
			"destination_id": "dest_04_candy_village",
			"title": "Despedida del Pueblo de los Dulces",
			"caption": "Con una caja de pastelitos en mano y luces cálidas sobre la plaza, Camila se despide del pueblo rumbo a las montañas.",
			"image_path": "res://assets/textures/camila/postcard_08_candy_farewell.jpg",
			"implemented": true,
		},
		{
			"id": "pc_09_chalet",
			"index": 9,
			"unlock_level": 45,
			"destination_id": "dest_05_snowy_alps",
			"title": "Chocolate caliente entre la nieve",
			"caption": "Abrigada con su bufanda roja en el porche de la cabaña, Camila disfruta chocolate con malvaviscos bajo copos suaves.",
			"image_path": "res://assets/textures/camila/postcard_09_alps_cocoa.jpg",
			"implemented": true,
		},
		{
			"id": "pc_10_summit_view",
			"index": 10,
			"unlock_level": 50,
			"destination_id": "dest_05_snowy_alps",
			"title": "Aurora sobre los Alpes",
			"caption": "Al completar los cincuenta rompecabezas, el cielo alpino regala a Camila una aurora verde y celeste inolvidable.",
			"image_path": "res://assets/textures/camila/postcard_10_alps_aurora.jpg",
			"implemented": true,
		},
		{
			"id": "pc_11_sunflower_path",
			"index": 11,
			"unlock_level": 55,
			"destination_id": "dest_06_sunflower_valley",
			"title": "Sendero entre girasoles",
			"caption": "Con el viento tibio del verano y un molino girando en la colina, Camila recorre el camino dorado entre girasoles.",
			"image_path": "res://assets/textures/camila/postcard_11_sunflower_path.jpg",
			"implemented": true,
		},
		{
			"id": "pc_12_golden_hill",
			"index": 12,
			"unlock_level": 60,
			"destination_id": "dest_06_sunflower_valley",
			"title": "Molino al atardecer dorado",
			"caption": "Con un ramo de girasoles y su canasta de picnic junto al molino, Camila contempla la caída del sol sobre el valle.",
			"image_path": "res://assets/textures/camila/postcard_12_golden_hill.jpg",
			"implemented": true,
		},
		{
			"id": "pc_13_oasis_spring",
			"index": 13,
			"unlock_level": 65,
			"destination_id": "dest_07_golden_oasis",
			"title": "Brisa junto al manantial",
			"caption": "A la sombra de una carpa tejida junto al agua turquesa, Camila descansa rodeada de palmeras y dunas tibias.",
			"image_path": "res://assets/textures/camila/postcard_13_oasis_spring.jpg",
			"implemented": true,
		},
		{
			"id": "pc_14_starlight_dunes",
			"index": 14,
			"unlock_level": 70,
			"destination_id": "dest_07_golden_oasis",
			"title": "Dunas bajo las estrellas",
			"caption": "Con un farol encendido frente al espejo de agua del oasis, Camila guarda el silencio estrellado del desierto.",
			"image_path": "res://assets/textures/camila/postcard_14_starlight_dunes.jpg",
			"implemented": true,
		},
		{
			"id": "pc_15_lantern_street",
			"index": 15,
			"unlock_level": 75,
			"destination_id": "dest_08_lantern_city",
			"title": "Paseo por la calle de los faroles",
			"caption": "Entre rieles antiguos de tranvía y cientos de faroles cálidos sobre las fachadas, Camila camina feliz al caer la tarde.",
			"image_path": "res://assets/textures/camila/postcard_15_lantern_street.jpg",
			"implemented": true,
		},
		{
			"id": "pc_16_rooftop_tea",
			"index": 16,
			"unlock_level": 80,
			"destination_id": "dest_08_lantern_city",
			"title": "Té en el mirador iluminado",
			"caption": "Desde lo alto del mirador de madera con té humeante, Camila mira elevarse los faroles hacia el cielo nocturno.",
			"image_path": "res://assets/textures/camila/postcard_16_rooftop_tea.jpg",
			"implemented": true,
		},
		{
			"id": "pc_17_cloud_harbor",
			"index": 17,
			"unlock_level": 85,
			"destination_id": "dest_09_cloud_islands",
			"title": "Puerto sobre las nubes",
			"caption": "Sobre el muelle celeste entre globos de colores y puentes colgantes, Camila descubre un mundo flotante lleno de luz.",
			"image_path": "res://assets/textures/camila/postcard_17_cloud_harbor.jpg",
			"implemented": true,
		},
		{
			"id": "pc_18_sky_lighthouse",
			"index": 18,
			"unlock_level": 90,
			"destination_id": "dest_09_cloud_islands",
			"title": "Faro del cielo celeste",
			"caption": "Desde el balcón del faro pastel sobre un mar de nubes doradas, Camila saluda al horizonte antes del viaje de vuelta.",
			"image_path": "res://assets/textures/camila/postcard_18_sky_lighthouse.jpg",
			"implemented": true,
		},
		{
			"id": "pc_19_home_garden",
			"index": 19,
			"unlock_level": 95,
			"destination_id": "dest_10_home_sweet_home",
			"title": "De vuelta en el jardín de casa",
			"caption": "Con su maleta cubierta de sellos de viaje y cerezos en flor frente a la puerta, Camila vuelve feliz a su hogar.",
			"image_path": "res://assets/textures/camila/postcard_19_home_garden.jpg",
			"implemented": true,
		},
		{
			"id": "pc_20_full_album",
			"index": 20,
			"unlock_level": 100,
			"destination_id": "dest_10_home_sweet_home",
			"title": "El álbum completo de Camila",
			"caption": "Cien rompecabezas, diez destinos y veinte recuerdos guardados con cariño: el gran viaje de Camila vive para siempre en su álbum.",
			"image_path": "res://assets/textures/camila/postcard_20_full_album.jpg",
			"implemented": true,
		},
	]
	return list


static func get_postcard_for_level(level_number: int) -> Dictionary:
	for pc: Dictionary in get_postcards():
		if int(pc["unlock_level"]) == level_number and bool(pc["implemented"]):
			return pc
	return {}


static func get_destination_by_id(dest_id: String) -> Dictionary:
	for d: Dictionary in get_destinations():
		if str(d["id"]) == dest_id:
			return d
	return get_destinations()[0]


static func get_implemented_postcard_count() -> int:
	var count: int = 0
	for pc: Dictionary in get_postcards():
		if bool(pc.get("implemented", false)):
			count += 1
	return count
