extends Reference

const PATH_CATALOG = preload("res://mods-unpacked/Local-Starter/systems/gu_master/path_catalog.gd")
const META_KEY = "ri_gu_catalog_v1"

const WEAPON_PATH_MAP = {
	"weapon_ri_white_boar_gu": "strength",
	"weapon_ri_giant_spirit_body_gu": "strength",
	"weapon_ri_sword_gu": "sword",
	"weapon_ri_moon_blade": "sword",
	"weapon_ri_fire_snake": "flame",
	"weapon_ri_ice_blade": "ice",
	"weapon_ri_thunder_burst": "lightning",
	"weapon_ri_thunder_shield": "lightning",
	"weapon_ri_poison": "poison",
	"weapon_ri_water_surge": "water",
	"weapon_ri_spiral_water_arrow": "water",
	"weapon_ri_three_claw_water_dragon": "water",
	"weapon_ri_earth_dragon": "earth",
	"weapon_ri_blood_moon": "blood"
}
const ITEM_PATH_MAP = {
	"item_ri_all_out_effort_gu_proto": "strength",
	"item_ri_giant_spirit_heart_gu": "strength",
	"item_ri_giant_spirit_will_gu": "strength",
	"item_ri_sword_sharpener": "sword",
	"item_ri_sword_scabbard": "sword",
	"item_ri_fuel_oil_gu": "flame",
	"item_ri_fire_claw_gu": "flame",
	"item_ri_fierce_wind_gu": "ice",
	"item_ri_revolving_heel_gu": "ice",
	"item_ri_lightning_wing_gu": "lightning",
	"item_ri_soul_beast_command_gu_proto": "soul",
	"item_ri_water_armor": "water",
	"item_ri_earth_stone_armor": "earth",
	"item_ri_earth_mud_gu": "earth"
}
const BREAKTHROUGH_EFFECTS = PATH_CATALOG.BREAKTHROUGH_EFFECTS

static func _catalog() -> Dictionary:
	if not Engine.has_meta(META_KEY) or not Engine.get_meta(META_KEY) is Dictionary:
		var weapons = WEAPON_PATH_MAP.duplicate(true)
		var by_path = {}
		for id in weapons:
			var path = weapons[id]
			if not by_path.has(path):
				by_path[path] = []
			by_path[path].append(id)
		Engine.set_meta(META_KEY, {
			"weapons_by_path": by_path, "weapon_path_map": weapons,
			"item_path_map": ITEM_PATH_MAP.duplicate(true),
			"breakthrough_effects": BREAKTHROUGH_EFFECTS.duplicate(true),
			"description_repair": {}, "orbits": [], "registered_paths": [],
			"translations_added": {}
		})
	return Engine.get_meta(META_KEY)

static func register_path_manifest(manifest: Dictionary, item_set) -> Dictionary:
	var catalog = _catalog()
	var path_id = str(manifest.get("path_id", ""))
	if path_id == "":
		push_error("Gu path manifest is missing path_id")
		return catalog
	_register_translations(catalog, manifest.get("translations", []))
	for family in manifest.get("weapon_families", []):
		var paths = family.get("paths", []) if family is Dictionary else family
		var description = str(family.get("description_path", "")) if family is Dictionary else ""
		if not paths is Array:
			continue
		var previous = null
		for resource_path in paths:
			var weapon = load(str(resource_path))
			if weapon == null:
				push_error("Gu weapon resource missing: " + str(resource_path))
				previous = null
				continue
			weapon._generate_hashes()
			weapon.previous_upgrade = previous
			previous = weapon
			if not item_set.weapons.has(weapon):
				item_set.weapons.append(weapon)
			if not ProgressData.weapons_unlocked.has(weapon.weapon_id_hash):
				ProgressData.weapons_unlocked.append(weapon.weapon_id_hash)
			_register_weapon(catalog, weapon, path_id, description)
	for entry in manifest.get("legacy_weapons", []):
		var file_path = str(entry.get("file_path", entry.get("path", ""))) if entry is Dictionary else str(entry)
		var weapon = load(file_path)
		if weapon == null:
			push_error("Legacy Gu weapon resource missing: " + file_path)
			continue
		weapon._generate_hashes()
		weapon.can_be_looted = false
		weapon.unlocked_by_default = false
		if not item_set.weapons.has(weapon):
			item_set.weapons.append(weapon)
		var description = str(entry.get("description_path", "")) if entry is Dictionary else ""
		var legacy_path = str(entry.get("path_id", path_id)) if entry is Dictionary else path_id
		_register_weapon(catalog, weapon, legacy_path, description)
	var groups = {}
	for entry in manifest.get("items", []):
		if not entry is Dictionary:
			continue
		var file_path = str(entry.get("file_path", entry.get("path", "")))
		var item = load(file_path)
		if item == null:
			push_error("Gu item resource missing: " + file_path)
			continue
		item._generate_hashes()
		var group = str(entry.get("lineage_group", ""))
		if group != "":
			item.replaced_by = null
			if groups.has(group):
				groups[group].replaced_by = item
			groups[group] = item
		if not item_set.items.has(item):
			item_set.items.append(item)
		if not ProgressData.items_unlocked.has(item.my_id_hash):
			ProgressData.items_unlocked.append(item.my_id_hash)
		var id = str(entry.get("id", item.my_id))
		catalog.item_path_map[id] = str(entry.get("path_id", path_id))
		var description = str(entry.get("description_path", ""))
		if description != "":
			catalog.description_repair[id] = description
		if entry.has("orbit_icon") or entry.has("orbit_scene"):
			var spec = entry.duplicate(true)
			spec.id = id
			var found = false
			for index in range(catalog.orbits.size()):
				if str(catalog.orbits[index].get("id", "")) == id:
					catalog.orbits[index] = spec
					found = true
					break
			if not found:
				catalog.orbits.append(spec)
	if not groups.empty() and ItemService.get("_limited_item_origins_dirty") != null:
		ItemService.set("_limited_item_origins_dirty", true)
	var effects = manifest.get("breakthrough_effects", {})
	if effects is Dictionary and not effects.empty():
		if not catalog.breakthrough_effects.has(path_id):
			catalog.breakthrough_effects[path_id] = {}
		for threshold in effects:
			catalog.breakthrough_effects[path_id][int(threshold)] = effects[threshold]
	if not catalog.registered_paths.has(path_id):
		catalog.registered_paths.append(path_id)
	return catalog

static func _register_weapon(catalog: Dictionary, weapon, path_id: String, description: String) -> void:
	var id = str(weapon.weapon_id)
	var previous_path = str(catalog.weapon_path_map.get(id, ""))
	if previous_path != path_id and catalog.weapons_by_path.has(previous_path):
		catalog.weapons_by_path[previous_path].erase(id)
	catalog.weapon_path_map[id] = path_id
	if not catalog.weapons_by_path.has(path_id):
		catalog.weapons_by_path[path_id] = []
	if not catalog.weapons_by_path[path_id].has(id):
		catalog.weapons_by_path[path_id].append(id)
	if description != "":
		catalog.description_repair[id] = description
		catalog.description_repair[str(weapon.my_id)] = description

static func _register_translations(catalog: Dictionary, messages) -> void:
	var pairs = []
	if messages is Dictionary:
		for key in messages:
			var value = messages[key]
			if value is Dictionary:
				pairs.append([str(value.get("zh", key)), str(value.get("en", ""))])
			else:
				pairs.append([str(key), str(value)])
	elif messages is Array:
		for value in messages:
			if value is Dictionary:
				pairs.append([str(value.get("zh", "")), str(value.get("en", ""))])
			elif value is Array and value.size() >= 2:
				pairs.append([str(value[0]), str(value[1])])
	var english = Translation.new()
	english.locale = "en"
	var chinese = Translation.new()
	chinese.locale = "zh"
	var added = false
	for pair in pairs:
		if pair[0] == "" or pair[1] == "" or catalog.translations_added.has(pair[0]):
			continue
		english.add_message(pair[0], pair[1])
		chinese.add_message(pair[0], pair[0])
		catalog.translations_added[pair[0]] = true
		added = true
	if added:
		TranslationServer.add_translation(english)
		TranslationServer.add_translation(chinese)

static func get_weapon_path(weapon_id: String) -> String:
	return str(_catalog().weapon_path_map.get(weapon_id, ""))

static func get_item_path(item_id: String) -> String:
	return str(_catalog().item_path_map.get(item_id, ""))

static func has_weapon_path(weapon_id: String) -> bool:
	return _catalog().weapon_path_map.has(weapon_id)

static func get_breakthrough_effects() -> Dictionary:
	return _catalog().breakthrough_effects

static func get_breakthrough_text(path: String, threshold: int, english: bool = false) -> String:
	var pair = _catalog().breakthrough_effects.get(path, {}).get(threshold, [])
	return str(pair[1 if english else 0]) if pair is Array and pair.size() >= 2 else ""

static func get_orbit_specs() -> Array:
	return _catalog().orbits

static func get_description_path(element) -> String:
	if not is_instance_valid(element):
		return ""
	var repairs = _catalog().description_repair
	var id = str(element.my_id)
	if repairs.has(id):
		return str(repairs[id])
	if element is WeaponData or element is Weapon:
		return str(repairs.get(str(element.weapon_id), ""))
	return ""
