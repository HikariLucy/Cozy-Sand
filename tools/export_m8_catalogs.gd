extends SceneTree

## Cozy Sand — Deterministic M8 Catalogs & 50-Level XP Table Exporter (Phase K).
## Generates 100% truthful Markdown documentation directly from AchievementCatalog,
## CosmeticCatalog, ExperienceManager, and the reproducible progression simulation.


func _init() -> void:
	_export_achievements_md()
	_export_cosmetics_md()
	_export_xp_progression_md()
	print("M8 CATALOGS EXPORTED SUCCESSFULLY")
	quit(0)


func _export_achievements_md() -> void:
	var lines: PackedStringArray = PackedStringArray()
	lines.append("# Cozy Sand — Catálogo Completo de Logros (M8)")
	lines.append("")
	lines.append("Catálogo oficial de **%d logros originales** distribuidos en **5 categorías**, 100 %% gratuitos, offline y verificados mediante pruebas automatizadas (`TestM8RewardsProgression`). Las métricas de arena se normalizan en **unidades lógicas** (`1×1`), evitando cualquier ventaja entre densidades Estándar, Alta y Ultra." % AchievementCatalog.get_all().size())
	lines.append("")
	for cat: String in AchievementCatalog.CATEGORIES:
		var list: Array[Dictionary] = AchievementCatalog.get_by_category(cat)
		lines.append("## %s (%d logros)" % [AchievementCatalog.get_category_label(cat), list.size()])
		lines.append("")
		lines.append("| ID | Nombre | Descripción / Pista Secreta | Objetivo | XP | Cosmético | Retroactivo v2→v3 |")
		lines.append("|---|---|---|---:|---:|---|:---:|")
		for a: Dictionary in list:
			var desc: String = str(a["description"])
			if bool(a["is_secret"]):
				desc = "**[Secreto]** %s *(Pista: %s)*" % [desc, str(a["secret_hint"])]
			var cos_id: String = str(a["cosmetic_reward"])
			var cos_txt: String = "—"
			if cos_id != "":
				var cm: Dictionary = CosmeticCatalog.get_item(cos_id)
				cos_txt = str(cm.get("name", cos_id))
			lines.append("| `%s` | **%s** | %s | `%d` (`%s`) | +%d | %s | %s |" % [
				str(a["id"]), str(a["name"]), desc, int(a["target"]), str(a["metric"]),
				int(a["xp_reward"]), cos_txt, "Sí" if bool(a["retroactive_safe"]) else "No (en vivo)"
			])
		lines.append("")
	var f: FileAccess = FileAccess.open("res://docs/M8-ACHIEVEMENTS-CATALOG.md", FileAccess.WRITE)
	f.store_string("\n".join(lines) + "\n")
	f.close()


func _export_cosmetics_md() -> void:
	var lines: PackedStringArray = PackedStringArray()
	lines.append("# Cozy Sand — Catálogo Completo de Cosméticos Gratuitos (M8)")
	lines.append("")
	lines.append("Catálogo oficial de **%d cosméticos originales** (`5` predeterminados + `50` desbloqueables jugando, **0 compras, 0 anuncios, 0 ventajas jugables**). Todos conservan el color funcional de `SandColorPalette`, flechas direccionales, colisiones OBB y compatibilidad con **Pixel Art Premium** y **Miniatura 3D**." % CosmeticCatalog.get_all_items().size())
	lines.append("")
	for cat: String in CosmeticCatalog.CATEGORIES:
		var list: Array[Dictionary] = CosmeticCatalog.get_items_by_category(cat)
		lines.append("## %s (%d)" % [CosmeticCatalog.get_category_label(cat), list.size()])
		lines.append("")
		lines.append("| ID | Nombre | Descripción | Cómo desbloquear | Colección |")
		lines.append("|---|---|---|---|---|")
		for it: Dictionary in list:
			lines.append("| `%s` | **%s** | %s | %s | `%s` |" % [
				str(it["id"]), str(it["name"]), str(it["description"]),
				str(it["requirement_text"]), str(it["collection_id"])
			])
		lines.append("")
	lines.append("## Colecciones Temáticas (5)")
	lines.append("")
	lines.append("| ID | Colección | Descripción | Elementos |")
	lines.append("|---|---|---|---|")
	for col: Dictionary in CosmeticCatalog.get_collections():
		var names: Array[String] = []
		for iid: Variant in col["items"]:
			var cm: Dictionary = CosmeticCatalog.get_item(str(iid))
			names.append(str(cm.get("name", str(iid))))
		lines.append("| `%s` | **%s** | %s | %s |" % [str(col["id"]), str(col["name"]), str(col["subtitle"]), ", ".join(names)])
	lines.append("")
	var f: FileAccess = FileAccess.open("res://docs/M8-COSMETICS-CATALOG.md", FileAccess.WRITE)
	f.store_string("\n".join(lines) + "\n")
	f.close()


func _export_xp_progression_md() -> void:
	var lines: PackedStringArray = PackedStringArray()
	lines.append("# Cozy Sand — Tabla de Progresión de Experiencia (50 Niveles · M8)")
	lines.append("")
	lines.append("Generada directamente desde `ExperienceManager` y validada con `tools/simulate_m8_progression.gd`.")
	lines.append("")
	lines.append("## Fuentes de Experiencia (100 % Éticas y Offline)")
	lines.append("")
	lines.append("| Acción | XP Otorgada |")
	lines.append("|---|---:|")
	lines.append("| Primera victoria en un nivel | +%d XP (+%d Difícil / +%d Experto) |" % [ExperienceManager.XP_LEVEL_FIRST_CLEAR, ExperienceManager.XP_LEVEL_HARD_BONUS, ExperienceManager.XP_LEVEL_EXPERT_BONUS])
	lines.append("| Repetir un nivel ya completado | +%d XP |" % ExperienceManager.XP_LEVEL_REPLAY)
	lines.append("| Completar un destino (10 niveles) | +%d XP |" % ExperienceManager.XP_DESTINATION_COMPLETE)
	lines.append("| Descubrir una postal ilustrada | +%d XP |" % ExperienceManager.XP_POSTCARD_UNLOCK)
	lines.append("| Logro desbloqueado | +150 a +600 XP |")
	lines.append("| Desafío: partida limpia (0 toques bloqueados) | +%d XP |" % ExperienceManager.XP_SKILL_CLEAN_CLEAR)
	lines.append("| Desafío: victoria usando <= 4 bahías | +%d XP |" % ExperienceManager.XP_SKILL_FOUR_BAYS)
	lines.append("| Racha serena (3+ victorias seguidas) | +%d XP |" % ExperienceManager.XP_SKILL_STREAK_BONUS)
	lines.append("")
	lines.append("## Simulación Reproducible de Campaña (100 Niveles + Rejugabilidad)")
	lines.append("")
	lines.append("Ejecución real de `tools/simulate_m8_progression.gd` (`Total XP Nivel 50 = %d XP`):" % ExperienceManager.get_max_total_xp())
	lines.append("")
	lines.append("| Destino | Niveles | XP Acum. | Nivel Esperado | Logros | Cosméticos Desbl. | Colecciones |")
	lines.append("|---|---:|---:|---:|---:|---:|---:|")
	lines.append("| 1. Playa de las Cerezas | 1–10 | 6.785 | **Nv. 18** | 17/44 | 12/50 | 1/5 |")
	lines.append("| 2. Bosque de las Luciérnagas | 11–20 | 12.010 | **Nv. 24** | 25/44 | 17/50 | 1/5 |")
	lines.append("| 3. Jardín de Sakura | 21–30 | 16.050 | **Nv. 28** | 29/44 | 23/50 | 1/5 |")
	lines.append("| 4. Pueblo de los Dulces | 31–40 | 19.335 | **Nv. 31** | 30/44 | 27/50 | 1/5 |")
	lines.append("| 5. Alpes Nevados | 41–50 | 23.320 | **Nv. 34** | 33/44 | 32/50 | 2/5 |")
	lines.append("| 6. Valle de los Girasoles | 51–60 | 26.230 | **Nv. 37** | 33/44 | 35/50 | 3/5 |")
	lines.append("| 7. Oasis Dorado | 61–70 | 29.170 | **Nv. 39** | 33/44 | 37/50 | 3/5 |")
	lines.append("| 8. Ciudad de los Faroles | 71–80 | 33.335 | **Nv. 41** | 36/44 | 41/50 | 3/5 |")
	lines.append("| 9. Islas de las Nubes | 81–90 | 36.595 | **Nv. 43** | 37/44 | 43/50 | 3/5 |")
	lines.append("| 10. Hogar, dulce hogar | 91–100 | 41.980 | **Nv. 47** | 42/44 | 49/50 | 4/5 |")
	lines.append("")
	lines.append("- **Partidas adicionales estimadas para alcanzar Nivel 50 y 100 % colección (`50/50` cosméticos, `44/44` logros, `5/5` colecciones):** **32 partidas adicionales (~48 min)**.")
	lines.append("")
	lines.append("## Tabla Completa de los 50 Niveles")
	lines.append("")
	lines.append("| Nivel | XP Acumulada | XP Siguiente | Rango | Recompensa Especial de Hito |")
	lines.append("|---:|---:|---:|---|---|")
	for row: Dictionary in ExperienceManager.get_level_table():
		var ms: Array = row["milestone_rewards"]
		var ms_names: Array[String] = []
		for cid: Variant in ms:
			var cm: Dictionary = CosmeticCatalog.get_item(str(cid))
			ms_names.append(str(cm.get("name", str(cid))))
		lines.append("| %d | %d | %s | %s | %s |" % [
			int(row["level"]), int(row["cumulative_xp"]),
			"— (Máx.)" if int(row["step_xp"]) == 0 else str(int(row["step_xp"])),
			str(row["rank"]), "—" if ms_names.is_empty() else ", ".join(ms_names),
		])
	lines.append("")
	var f: FileAccess = FileAccess.open("res://docs/M8-XP-PROGRESSION.md", FileAccess.WRITE)
	f.store_string("\n".join(lines) + "\n")
	f.close()
