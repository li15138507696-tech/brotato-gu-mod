extends Reference

const GU_CATALOG = preload("res://mods-unpacked/Local-Starter/systems/gu_master/catalog.gd")
const ADVENTURE_GU = preload("res://mods-unpacked/Local-Starter/paths/adventure_gu/content.gd")
const ROOT = "res://mods-unpacked/Local-Starter/"

static func get_manifest() -> Dictionary:
	return {
		"path_id": "flame",
		"weapon_families": [{ "paths": _family("content/weapons/fire_snake"), "description_path": ROOT + "content/weapons/fire_snake_description.tres" }],
		"items": [
			{ "file_path": ROOT + "content/items/fuel_oil.tres", "description_path": ROOT + "content/items/fuel_oil_description.tres", "orbit_icon": ROOT + "content/textures/fuel_oil_icon.tres", "orbit_phase": PI * 0.5 },
			{ "file_path": ROOT + "content/items/fire_claw.tres", "description_path": ROOT + "content/items/fire_claw_description.tres", "orbit_icon": ROOT + "content/textures/fire_claw_icon.tres", "orbit_phase": PI * 1.5 },
			ADVENTURE_GU.item_manifest("flame_armor")
		],
		"translations": ADVENTURE_GU.translations("flame_armor")
	}

static func _family(prefix: String) -> Array:
	var paths = []
	for tier in range(1, 5):
		paths.append(ROOT + prefix + "_%d.tres" % tier)
	return paths

static func register_content(item_set) -> void:
	GU_CATALOG.register_path_manifest(get_manifest(), item_set)

static func create_runtime():
	return null
