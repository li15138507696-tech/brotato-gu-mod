extends Reference

const GU_CATALOG = preload("res://mods-unpacked/Local-Starter/systems/gu_master/catalog.gd")
const ROOT = "res://mods-unpacked/Local-Starter/"
const EARTH_BLADE_DESCRIPTION = preload("res://mods-unpacked/Local-Starter/paths/strength/earth_blade_description.tres")
const ADVENTURE = preload("res://mods-unpacked/Local-Starter/paths/adventure_gu/content.gd")

static func get_manifest() -> Dictionary:
	return {
		"path_id": "strength",
		"weapon_families": [
			{ "paths": _family("content/weapons/white_boar") },
			{ "paths": _family("content/weapons/giant_spirit_body"), "description_path": ROOT + "content/weapons/giant_spirit_body_description.tres" },
			{ "paths": _family("paths/strength/earth_blade"), "description_path": ROOT + "paths/strength/earth_blade_description.tres" }
		],
		"items": [
			{ "file_path": ROOT + "content/items/all_out_effort.tres", "id": "item_ri_all_out_effort_gu_proto", "description_path": ROOT + "content/items/all_out_effort_description.tres", "orbit_scene": ROOT + "scenes/all_out_orbit.tscn", "orbit_node_name": "AllOutEffortGuOrbit", "orbit_holder": "weapons_container" },
			{ "file_path": ROOT + "content/items/giant_spirit_heart.tres", "description_path": ROOT + "content/items/giant_spirit_heart_description.tres", "orbit_icon": ROOT + "content/textures/giant_spirit_heart_icon.tres", "orbit_phase": PI * 0.25 },
			{ "file_path": ROOT + "content/items/giant_spirit_will.tres", "description_path": ROOT + "content/items/giant_spirit_will_description.tres", "orbit_icon": ROOT + "content/textures/giant_spirit_will_icon.tres", "orbit_phase": PI * 1.25 },
			ADVENTURE.item_manifest("snake_strength")
		],
		"legacy_weapons": [{ "file_path": ROOT + "content/weapons/myriad_self_4.tres", "description_path": ROOT + "content/weapons/myriad_self_description.tres" }],
		"translations": [
			["土刃蛊", "Earth Blade Gu"],
			[EARTH_BLADE_DESCRIPTION.text_key, "Aims at the closest enemy and telegraphs a half-circle sweep for 0.55s. Every third sweep combines the blades for 1.5x base damage.\nSource: 《我的蛊界冒险物语》"]
		] + ADVENTURE.translations("snake_strength")
	}

static func _family(prefix: String) -> Array:
	var paths = []
	for tier in range(1, 5):
		paths.append(ROOT + prefix + "_%d.tres" % tier)
	return paths

static func register_content(item_set) -> void:
	GU_CATALOG.register_path_manifest(get_manifest(), item_set)

static func create_runtime():
	return load(ROOT + "paths/strength/runtime.gd").new()
