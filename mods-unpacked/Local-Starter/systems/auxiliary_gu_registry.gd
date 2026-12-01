extends Reference

# Auxiliary Gu are always native items. Recipe necessity is independent of
# equipment kind: a required auxiliary item still seals a move when absent.
const ITEMS = [
	{"id": "item_ri_fierce_wind_gu", "file": "fierce_wind", "phase": 0.0},
	{"id": "item_ri_revolving_heel_gu", "file": "revolving_heel", "phase": PI},
	{"id": "item_ri_fuel_oil_gu", "file": "fuel_oil", "phase": PI * 0.5},
	{"id": "item_ri_fire_claw_gu", "file": "fire_claw", "phase": PI * 1.5},
	{"id": "item_ri_giant_spirit_heart_gu", "file": "giant_spirit_heart", "phase": PI * 0.25},
	{"id": "item_ri_giant_spirit_will_gu", "file": "giant_spirit_will", "phase": PI * 1.25},
	{"id": "item_ri_lightning_wing_gu", "file": "lightning_wing", "phase": PI * 1.75}
]
const LIQUOR_ITEMS = [
	{"id": "item_ri_liquor_worm_1", "file": "liquor_worm_1_icon", "rank": 1, "phase": PI * 0.75},
	{"id": "item_ri_liquor_worm_2", "file": "liquor_worm_2_icon", "rank": 2, "phase": PI * 0.75},
	{"id": "item_ri_liquor_worm_3", "file": "liquor_worm_3_icon", "rank": 3, "phase": PI * 0.75},
	{"id": "item_ri_liquor_worm_4", "file": "liquor_worm_4_icon", "rank": 4, "phase": PI * 0.75},
	{"id": "item_ri_liquor_worm_5", "file": "liquor_worm_5_icon", "rank": 5, "phase": PI * 0.75}
]
const BALANCE_CHANGES = {
	"item_ri_fierce_wind_gu": {"stat": "stat_range", "old": 30, "current": 60},
	"item_ri_revolving_heel_gu": {"stat": "stat_attack_speed", "old": 8, "current": 16}
}

static func migrate_item(item, owner = null) -> bool:
	if not item is ItemData or not BALANCE_CHANGES.has(item.my_id) or item.is_cursed:
		return false
	var change = BALANCE_CHANGES[item.my_id]
	var stat_hash = Keys.generate_hash(change.stat)
	for index in range(item.effects.size()):
		var effect = item.effects[index]
		# Only migrate the previous known baseline. Never overwrite mutation or
		# another mod's custom value, and never apply the same delta twice.
		if effect != null and effect.key == change.stat and effect.value == change.old:
			var updated = effect.duplicate(false)
			updated.value = change.current
			item.effects = item.effects.duplicate()
			item.effects[index] = updated
			if owner != null:
				owner.effects[stat_hash] = int(owner.effects.get(stat_hash, 0)) + int(change.current) - int(change.old)
			return true
	return false

static func migrate_saved_run(state: Dictionary) -> int:
	var changes = 0
	for player in state.get("players_data", []):
		for item in player.items:
			if migrate_item(item, player):
				changes += 1
		if migrate_item(player.selected_item):
			changes += 1
	for field in ["shop_items", "locked_shop_items"]:
		for group in state.get(field, []):
			for entry in group:
				if entry is Array and not entry.empty() and migrate_item(entry[0]):
					changes += 1
	return changes

static func register(item_set) -> void:
	for entry in ITEMS:
		var item = load("res://mods-unpacked/Local-Starter/content/items/" + entry.file + ".tres")
		if item == null:
			ModLoaderLog.error("Cannot load auxiliary Gu: " + entry.id, "Local-Starter")
			continue
		item._generate_hashes()
		if not item_set.items.has(item):
			item_set.items.append(item)
		if not ProgressData.items_unlocked.has(item.my_id_hash):
			ProgressData.items_unlocked.append(item.my_id_hash)

	var previous_liquor = null
	for entry in LIQUOR_ITEMS:
		var item = load("res://mods-unpacked/Local-Starter/content/items/liquor_worm_%d.tres" % entry.rank)
		if item == null:
			ModLoaderLog.error("Cannot load auxiliary Gu: " + entry.id, "Local-Starter")
			previous_liquor = null
			continue
		item.replaced_by = null
		if previous_liquor != null:
			previous_liquor.replaced_by = item
		previous_liquor = item
		item._generate_hashes()
		if not item_set.items.has(item):
			item_set.items.append(item)
		if not ProgressData.items_unlocked.has(item.my_id_hash):
			ProgressData.items_unlocked.append(item.my_id_hash)

	if ItemService.get("_limited_item_origins_dirty") != null:
		ItemService.set("_limited_item_origins_dirty", true)
