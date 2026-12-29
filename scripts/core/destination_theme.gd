class_name DestinationTheme
extends RefCounted

## Reusable 10-Destination Visual Theme Architecture for Cozy Sand (M5 Section 7).
## Every destination defines:
## - 2D menu & gameplay backdrop gradient colors and ambient particle motifs.
## - Calibrated 3D environment palette (ground, shoreline/rim, road, parking pad, station deck, lighting)
##   engineered to preserve unmistakable SandColorPalette fidelity across daylight & twilight scenes.
## - Decorative prop style & travel journal stamp identity.
## In M5, Destination 1 (Playa de las Cerezas) and Destination 2 (Bosque de las Luciérnagas)
## are fully crafted & playable; Destinations 3-10 carry complete reusable visual profiles for M7.


static func get_theme(dest_id: String) -> Dictionary:
	match dest_id:
		"dest_01_cherry_beach":
			return {
				"id": "dest_01_cherry_beach",
				"name": "Playa de las Cerezas",
				"prop_style": "beach",
				"stamp_label": "PLAYA • CAPÍTULO 1",
				"badge_color": Color("#1EA7D9"),
				"backdrop_sky_top": Color("#46C6F4"),
				"backdrop_sky_mid": Color("#24B8CA"),
				"backdrop_horizon": Color("#DDF7F5"),
				"backdrop_ground": Color("#F5CE7E"),
				"backdrop_ground_deep": Color("#E4B35B"),
				"ambient_particle_kind": "coastal_glints",
				"ambient_particle_color": Color(1.0, 0.98, 0.84, 0.55),
				"world_bg_color": Color("#1BA8BE"),
				"ambient_light_color": Color("#F7FAFF"),
				"ambient_light_energy": 0.28,
				"sun_color": Color("#FFF8EC"),
				"sun_energy": 0.54,
				"fill_color": Color("#A0E8F6"),
				"fill_energy": 0.14,
				"outer_ground": Color("#14859A"),
				"rim_band": Color("#8DD6DE"),
				"island_ground": Color("#B8914E"),
				"road_surface": Color("#5E544C"),
				"road_dash": Color("#EDE3CA"),
				"lot_curb": Color("#8A5B32"),
				"lot_surface": Color("#9F8360"),
				"station_deck": Color("#945C2C"),
				"station_bay": Color("#C4AB84"),
				"station_post": Color("#75431B"),
				"station_rim_idle": Color("#DEC08E"),
				"frame_outer": Color("#BE7C3D"),
				"frame_border": Color("#7A451B"),
				"frame_inner_bg": Color("#FFF9ED"),
				"playfield_border": Color("#FFF8E8"),
				"hud_accent": Color("#1EB8C8"),
			}
		"dest_02_firefly_forest":
			return {
				"id": "dest_02_firefly_forest",
				"name": "Bosque de las Luciérnagas",
				"prop_style": "forest",
				"stamp_label": "BOSQUE • CAPÍTULO 2",
				"badge_color": Color("#1CB872"),
				"backdrop_sky_top": Color("#1D3E5E"),
				"backdrop_sky_mid": Color("#2A5E68"),
				"backdrop_horizon": Color("#54997C"),
				"backdrop_ground": Color("#386E56"),
				"backdrop_ground_deep": Color("#264F3E"),
				"ambient_particle_kind": "fireflies",
				"ambient_particle_color": Color(1.0, 0.92, 0.42, 0.85),
				"world_bg_color": Color("#235046"),
				"ambient_light_color": Color("#EBF5F0"),
				"ambient_light_energy": 0.30,
				"sun_color": Color("#FFF5DE"),
				"sun_energy": 0.50,
				"fill_color": Color("#8BD8BE"),
				"fill_energy": 0.16,
				"outer_ground": Color("#1D4339"),
				"rim_band": Color("#346A52"),
				"island_ground": Color("#3F784B"),
				"road_surface": Color("#4D4A46"),
				"road_dash": Color("#E4DCC2"),
				"lot_curb": Color("#5D432C"),
				"lot_surface": Color("#8F856F"),
				"station_deck": Color("#6B4426"),
				"station_bay": Color("#B7AB8D"),
				"station_post": Color("#51331A"),
				"station_rim_idle": Color("#D9C386"),
				"frame_outer": Color("#7F522E"),
				"frame_border": Color("#4A2C16"),
				"frame_inner_bg": Color("#FBF6E8"),
				"playfield_border": Color("#D9EED3"),
				"hud_accent": Color("#2AA870"),
			}
		"dest_03_sakura_garden":
			return _make_upcoming_theme(
				"dest_03_sakura_garden", "Jardín de Sakura", "sakura", "SAKURA • CAPÍTULO 3",
				Color("#F07EA8"), Color("#FFD6E6"), Color("#89C79B"), "sakura_petals", Color("#FFC4DB")
			)
		"dest_04_candy_village":
			return _make_upcoming_theme(
				"dest_04_candy_village", "Pueblo de los Dulces", "candy", "DULCES • CAPÍTULO 4",
				Color("#EB5E85"), Color("#FFE5C8"), Color("#F4B2B8"), "sugar_sparkles", Color("#FFF3B8")
			)
		"dest_05_snowy_alps":
			return _make_upcoming_theme(
				"dest_05_snowy_alps", "Alpes Nevados", "alps", "ALPES • CAPÍTULO 5",
				Color("#4AA6E5"), Color("#D7EFFA"), Color("#EEF7FC"), "snowflakes", Color("#FFFFFF")
			)
		"dest_06_sunflower_valley":
			return _make_upcoming_theme(
				"dest_06_sunflower_valley", "Valle de los Girasoles", "sunflower", "VALLE • CAPÍTULO 6",
				Color("#F2B818"), Color("#87D6F5"), Color("#B8D46B"), "sun_motes", Color("#FFE87A")
			)
		"dest_07_golden_oasis":
			return _make_upcoming_theme(
				"dest_07_golden_oasis", "Oasis Dorado", "oasis", "OASIS • CAPÍTULO 7",
				Color("#F28A30"), Color("#FFCF87"), Color("#E6B86E"), "sand_shimmer", Color("#FFF1B0")
			)
		"dest_08_lantern_city":
			return _make_upcoming_theme(
				"dest_08_lantern_city", "Ciudad de los Faroles", "lanterns", "FAROLES • CAPÍTULO 8",
				Color("#9A52E8"), Color("#3C2E6B"), Color("#6B4E8A"), "lantern_sparks", Color("#FFC76B")
			)
		"dest_09_cloud_islands":
			return _make_upcoming_theme(
				"dest_09_cloud_islands", "Islas de las Nubes", "clouds", "NUBES • CAPÍTULO 9",
				Color("#3FB6E8"), Color("#9CE0FA"), Color("#EBF8FF"), "cloud_wisps", Color("#FFFFFF")
			)
		"dest_10_home_sweet_home":
			return _make_upcoming_theme(
				"dest_10_home_sweet_home", "Hogar, dulce hogar", "home", "HOGAR • CAPÍTULO 10",
				Color("#E85A6B"), Color("#FFBE94"), Color("#98C984"), "warm_hearts", Color("#FFD5A8")
			)
		_:
			return get_theme("dest_01_cherry_beach")


static func get_theme_for_level(level_number: int) -> Dictionary:
	var dest: Dictionary = DestinationCatalog.get_destination_for_level(level_number)
	return get_theme(str(dest.get("id", "dest_01_cherry_beach")))


static func _make_upcoming_theme(
	p_id: String,
	p_name: String,
	p_style: String,
	p_stamp: String,
	p_accent: Color,
	p_sky: Color,
	p_ground: Color,
	p_particle_kind: String,
	p_particle_col: Color
) -> Dictionary:
	return {
		"id": p_id,
		"name": p_name,
		"prop_style": p_style,
		"stamp_label": p_stamp,
		"badge_color": p_accent,
		"backdrop_sky_top": p_sky.darkened(0.08),
		"backdrop_sky_mid": p_sky,
		"backdrop_horizon": p_sky.lerp(Color("#FFF8EA"), 0.55),
		"backdrop_ground": p_ground,
		"backdrop_ground_deep": p_ground.darkened(0.16),
		"ambient_particle_kind": p_particle_kind,
		"ambient_particle_color": p_particle_col,
		"world_bg_color": p_ground.darkened(0.22),
		"ambient_light_color": Color("#F7FAFF"),
		"ambient_light_energy": 0.28,
		"sun_color": Color("#FFF8EC"),
		"sun_energy": 0.54,
		"fill_color": Color("#A0E8F6"),
		"fill_energy": 0.14,
		"outer_ground": p_ground.darkened(0.22),
		"rim_band": p_ground.lightened(0.14),
		"island_ground": p_ground,
		"road_surface": Color("#6B625B"),
		"road_dash": Color("#EFE5CE"),
		"lot_curb": Color("#8D613A"),
		"lot_surface": Color("#B69C7C"),
		"station_deck": Color("#9A6234"),
		"station_bay": Color("#D2BC99"),
		"station_post": Color("#6E411C"),
		"station_rim_idle": Color("#D9BC8A"),
		"frame_outer": Color("#B0733D"),
		"frame_border": Color("#6F411B"),
		"frame_inner_bg": Color("#FFF9ED"),
		"playfield_border": Color("#FFF8EA"),
		"hud_accent": p_accent,
	}
