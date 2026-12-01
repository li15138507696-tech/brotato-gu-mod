extends Reference

const GU_CATALOG = preload("res://mods-unpacked/Local-Starter/systems/gu_master/catalog.gd")
const ADVENTURE_GU = preload("res://mods-unpacked/Local-Starter/paths/adventure_gu/content.gd")
const ROOT = "res://mods-unpacked/Local-Starter/"

static func get_manifest() -> Dictionary:
	return {
		"path_id": "soul",
		"items": [
			{ "file_path": ROOT + "content/items/soul_beast_command.tres", "id": "item_ri_soul_beast_command_gu_proto", "description_path": ROOT + "content/items/soul_beast_description.tres", "orbit_scene": ROOT + "scenes/soul_beast_orbit.tscn", "orbit_node_name": "SoulBeastCommandOrbit", "orbit_holder": "weapons_container" },
			ADVENTURE_GU.item_manifest("soul_lamp")
		],
		"translations": ADVENTURE_GU.translations("soul_lamp")
	}

static func register_content(item_set) -> void:
	GU_CATALOG.register_path_manifest(get_manifest(), item_set)

static func create_runtime():
	return load(ROOT + "paths/soul/runtime.gd").new()
