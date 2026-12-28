class_name DestinationCatalog
extends RefCounted

## Modular Arcade Campaign Catalog (M3.4 / M3.5 / M4.7).
## Prepared for exactly 100 main Arcade levels distributed across 10 themed destinations (10 levels each),
## 20 narrative postcards (every 5 levels), and idempotent chapter/milestone badges.
## In M4, Destination 1 (Playa de las Cerezas, levels 1-10) and Destination 2 (Bosque de las Luciérnagas,
## levels 11-20) plus Postcards 1-4 (levels 5, 10, 15, 20) are live & verified;
## Destinations 3-10 (levels 21-100) are honestly marked "Próximamente".

const TOTAL_PLANNED_LEVELS: int = 100
const PLAYABLE_LEVELS_COUNT: int = 20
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
			"id": "dest_03_candy_village",
			"index": 3,
			"name": "Pueblo de los Dulces",
			"subtitle": "Pastelerías pastel y plazas aromáticas",
			"level_start": 21,
			"level_end": 30,
			"available": false,
			"theme_key": "candy_village",
			"accent_color": Color("#EB4368"),
			"cover_path": "",
			"ambient_audio_hint": "Campanillas dulces de cafetería (M6)",
			"postcards": ["pc_05_bakery", "pc_06_sweet_plaza"],
			"chapter_badge_id": "badge_dest_03",
			"chapter_badge_name": "Sello del Pueblo Dulce",
		},
		{
			"id": "dest_04_lantern_forest",
			"index": 4,
			"name": "Bosque de los Faroles",
			"subtitle": "Luces cálidas entre árboles antiguos",
			"level_start": 31,
			"level_end": 40,
			"available": false,
			"theme_key": "lantern_forest",
			"accent_color": Color("#F56C18"),
			"cover_path": "",
			"ambient_audio_hint": "Hojas y luciérnagas nocturnas (M6)",
			"postcards": ["pc_07_lantern_bridge", "pc_08_forest_glow"],
			"chapter_badge_id": "badge_dest_04",
			"chapter_badge_name": "Farol del Bosque",
		},
		{
			"id": "dest_05_snowy_mountains",
			"index": 5,
			"name": "Montañas Nevadas",
			"subtitle": "Cabañas acogedoras y nieve crujiente",
			"level_start": 41,
			"level_end": 50,
			"available": false,
			"theme_key": "snowy_mountains",
			"accent_color": Color("#48A8E8"),
			"cover_path": "",
			"ambient_audio_hint": "Chimenea cálida y nieve suave (M6)",
			"postcards": ["pc_09_chalet", "pc_10_summit_view"],
			"chapter_badge_id": "badge_dest_05",
			"chapter_badge_name": "Estrella de Nieve",
		},
		{
			"id": "dest_06_dream_desert",
			"index": 6,
			"name": "Desierto de los Sueños",
			"subtitle": "Dunas doradas y oasis bajo constelaciones",
			"level_start": 51,
			"level_end": 60,
			"available": false,
			"theme_key": "dream_desert",
			"accent_color": Color("#F7D417"),
			"cover_path": "",
			"ambient_audio_hint": "Viento tibio sobre dunas (M6)",
			"postcards": ["pc_11_oasis", "pc_12_starlight_dunes"],
			"chapter_badge_id": "badge_dest_06",
			"chapter_badge_name": "Brújula de las Dunas",
		},
		{
			"id": "dest_07_spring_festival",
			"index": 7,
			"name": "Festival de Primavera",
			"subtitle": "Cerezos en flor y guirnaldas alegres",
			"level_start": 61,
			"level_end": 70,
			"available": false,
			"theme_key": "spring_festival",
			"accent_color": Color("#EB4368"),
			"cover_path": "",
			"ambient_audio_hint": "Melodía festiva ligera (M6)",
			"postcards": ["pc_13_sakura_picnic", "pc_14_lantern_parade"],
			"chapter_badge_id": "badge_dest_07",
			"chapter_badge_name": "Flor del Festival",
		},
		{
			"id": "dest_08_star_city",
			"index": 8,
			"name": "Ciudad de las Estrellas",
			"subtitle": "Miradores brillantes y tranvías cozy",
			"level_start": 71,
			"level_end": 80,
			"available": false,
			"theme_key": "star_city",
			"accent_color": Color("#9A52E8"),
			"cover_path": "",
			"ambient_audio_hint": "Lluvia cálida y piano nocturno (M6)",
			"postcards": ["pc_15_observatory", "pc_16_rooftop_tea"],
			"chapter_badge_id": "badge_dest_08",
			"chapter_badge_name": "Insignia Estelar",
		},
		{
			"id": "dest_09_floating_islands",
			"index": 9,
			"name": "Islas Flotantes",
			"subtitle": "Nubes suaves y puentes colgantes",
			"level_start": 81,
			"level_end": 90,
			"available": false,
			"theme_key": "floating_islands",
			"accent_color": Color("#2297E6"),
			"cover_path": "",
			"ambient_audio_hint": "Brisa de altura y arpa suave (M6)",
			"postcards": ["pc_17_cloud_harbor", "pc_18_sky_lighthouse"],
			"chapter_badge_id": "badge_dest_09",
			"chapter_badge_name": "Ala de las Nubes",
		},
		{
			"id": "dest_10_homecoming",
			"index": 10,
			"name": "El Regreso a Casa",
			"subtitle": "Todos los recuerdos reunidos en un álbum",
			"level_start": 91,
			"level_end": 100,
			"available": false,
			"theme_key": "homecoming",
			"accent_color": Color("#F56C18"),
			"cover_path": "",
			"ambient_audio_hint": "Tema final de Camila (M6)",
			"postcards": ["pc_19_home_path", "pc_20_full_album"],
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
	]
	var dests: Array[Dictionary] = get_destinations()
	for d_idx: int in range(2, dests.size()):
		var d: Dictionary = dests[d_idx]
		var pcs: Array = d["postcards"]
		var lvl_a: int = int(d["level_start"]) + 4
		var lvl_b: int = int(d["level_end"])
		list.append({
			"id": str(pcs[0]),
			"index": d_idx * 2 + 1,
			"unlock_level": lvl_a,
			"destination_id": str(d["id"]),
			"title": "Postal secreta • Nivel %d" % lvl_a,
			"caption": "Disponible próximamente en %s." % str(d["name"]),
			"image_path": "",
			"implemented": false,
		})
		list.append({
			"id": str(pcs[1]),
			"index": d_idx * 2 + 2,
			"unlock_level": lvl_b,
			"destination_id": str(d["id"]),
			"title": "Postal final • %s" % str(d["name"]),
			"caption": "Disponible próximamente al completar %s." % str(d["name"]),
			"image_path": "",
			"implemented": false,
		})
	return list


static func get_postcard_for_level(level_number: int) -> Dictionary:
	for pc: Dictionary in get_postcards():
		if int(pc["unlock_level"]) == level_number and bool(pc["implemented"]):
			return pc
	return {}
