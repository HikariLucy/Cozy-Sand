class_name CosmeticInventory
extends RefCounted

## Cozy Sand — Cosmetic Unlock, Equip & Thematic Collection Helper (M8 Phase D & G).
## Operates cleanly on SaveManager data, validates every ID against CosmeticCatalog,
## gracefully falls back on unknown/corrupted IDs, and guarantees ZERO gameplay advantages.


static func ensure_defaults(save: SaveManager) -> void:
	if save == null:
		return
	for cat: String in CosmeticCatalog.CATEGORIES:
		var def_id: String = CosmeticCatalog.get_default_for_category(cat)
		if def_id != "" and not save.unlocked_cosmetics.has(def_id):
			save.unlocked_cosmetics.append(def_id)
		var cur: String = str(save.equipped_cosmetics.get(cat, ""))
		if cur == "" or not CosmeticCatalog.has_item(cur) or not save.unlocked_cosmetics.has(cur):
			save.equipped_cosmetics[cat] = def_id
		else:
			var meta: Dictionary = CosmeticCatalog.get_item(cur)
			if str(meta.get("category", "")) != cat:
				save.equipped_cosmetics[cat] = def_id


static func is_unlocked(save: SaveManager, item_id: String) -> bool:
	if not CosmeticCatalog.has_item(item_id):
		return false
	var meta: Dictionary = CosmeticCatalog.get_item(item_id)
	if bool(meta.get("is_default", false)):
		return true
	return save != null and save.unlocked_cosmetics.has(item_id)


static func unlock_cosmetic(save: SaveManager, item_id: String, mark_unseen: bool = true) -> bool:
	## Idempotently unlocks a valid cosmetic ID. Returns true ONLY on first unlock!
	if save == null or not CosmeticCatalog.has_item(item_id):
		return false
	if save.unlocked_cosmetics.has(item_id):
		return false
	save.unlocked_cosmetics.append(item_id)
	var meta: Dictionary = CosmeticCatalog.get_item(item_id)
	if mark_unseen and not bool(meta.get("is_default", false)):
		if not save.unseen_cosmetics.has(item_id):
			save.unseen_cosmetics.append(item_id)
	return true


static func equip_cosmetic(save: SaveManager, item_id: String, persist: bool = true) -> Dictionary:
	if save == null:
		return {"ok": false, "reason": "no_save"}
	if not CosmeticCatalog.has_item(item_id):
		return {"ok": false, "reason": "unknown_cosmetic"}
	ensure_defaults(save)
	if not is_unlocked(save, item_id):
		return {"ok": false, "reason": "locked"}
	var meta: Dictionary = CosmeticCatalog.get_item(item_id)
	var cat: String = str(meta["category"])
	var prev_id: String = str(save.equipped_cosmetics.get(cat, CosmeticCatalog.get_default_for_category(cat)))
	save.equipped_cosmetics[cat] = item_id
	save.unseen_cosmetics.erase(item_id)
	if not bool(meta.get("is_default", false)):
		save.equipped_cosmetic_actions += 1
	if persist:
		save.save_data()
	return {"ok": true, "category": cat, "previous_id": prev_id, "equipped_id": item_id}


static func unequip_category(save: SaveManager, cat: String, persist: bool = true) -> Dictionary:
	var def_id: String = CosmeticCatalog.get_default_for_category(cat)
	if def_id == "":
		return {"ok": false, "reason": "unknown_category"}
	return equip_cosmetic(save, def_id, persist)


static func reset_all_to_defaults(save: SaveManager, persist: bool = true) -> void:
	if save == null:
		return
	for cat: String in CosmeticCatalog.CATEGORIES:
		save.equipped_cosmetics[cat] = CosmeticCatalog.get_default_for_category(cat)
	if persist:
		save.save_data()


static func get_equipped_id(save: SaveManager, cat: String) -> String:
	var def_id: String = CosmeticCatalog.get_default_for_category(cat)
	if save == null:
		return def_id
	var cur: String = str(save.equipped_cosmetics.get(cat, def_id))
	if CosmeticCatalog.has_item(cur) and is_unlocked(save, cur):
		var meta: Dictionary = CosmeticCatalog.get_item(cur)
		if str(meta.get("category", "")) == cat:
			return cur
	return def_id


static func get_equipped_item(save: SaveManager, cat: String) -> Dictionary:
	return CosmeticCatalog.get_item(get_equipped_id(save, cat))


static func mark_seen(save: SaveManager, item_id: String) -> void:
	if save != null and save.unseen_cosmetics.has(item_id):
		save.unseen_cosmetics.erase(item_id)


static func count_non_default_unlocked(save: SaveManager) -> int:
	if save == null:
		return 0
	var cnt: int = 0
	for cid: String in save.unlocked_cosmetics:
		var meta: Dictionary = CosmeticCatalog.get_item(cid)
		if not meta.is_empty() and not bool(meta.get("is_default", false)):
			cnt += 1
	return cnt


static func get_completed_collections(save: SaveManager) -> Array[String]:
	var done: Array[String] = []
	if save == null:
		return done
	for col: Dictionary in CosmeticCatalog.get_collections():
		var col_items: Array = col.get("items", [])
		var all_have: bool = not col_items.is_empty()
		for it_id: Variant in col_items:
			if not is_unlocked(save, str(it_id)):
				all_have = false
				break
		if all_have:
			done.append(str(col["id"]))
	return done


static func get_collection_progress(save: SaveManager, col_id: String) -> Dictionary:
	for col: Dictionary in CosmeticCatalog.get_collections():
		if str(col["id"]) == col_id:
			var col_items: Array = col.get("items", [])
			var owned: int = 0
			for it_id: Variant in col_items:
				if is_unlocked(save, str(it_id)):
					owned += 1
			return {
				"id": col_id,
				"name": str(col["name"]),
				"subtitle": str(col["subtitle"]),
				"accent": col["accent"],
				"owned": owned,
				"total": col_items.size(),
				"completed": owned >= col_items.size() and col_items.size() > 0,
			}
	return {}
