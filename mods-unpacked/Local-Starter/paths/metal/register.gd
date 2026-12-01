extends Reference

const CATALOG = preload("res://mods-unpacked/Local-Starter/systems/gu_master/catalog.gd")
const ADVENTURE = preload("res://mods-unpacked/Local-Starter/paths/adventure_gu/content.gd")


static func get_manifest() -> Dictionary:
	return {
		"path_id": "metal",
		"items": [ADVENTURE.item_manifest("iron_skin")],
		"translations": ADVENTURE.translations("iron_skin")
	}


static func register_content(item_set) -> void:
	CATALOG.register_path_manifest(get_manifest(), item_set)


static func create_runtime():
	return null
