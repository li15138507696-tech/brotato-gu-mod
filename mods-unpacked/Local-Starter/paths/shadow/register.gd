extends Reference

const GU_CATALOG = preload("res://mods-unpacked/Local-Starter/systems/gu_master/catalog.gd")
const ADVENTURE_GU = preload("res://mods-unpacked/Local-Starter/paths/adventure_gu/content.gd")
const ADVENTURE_RUNTIME = preload("res://mods-unpacked/Local-Starter/paths/adventure_gu/runtime.gd")


static func get_manifest() -> Dictionary:
	return {
		"path_id": "shadow",
		"items": [ADVENTURE_GU.item_manifest("shadow_orb")],
		"translations": ADVENTURE_GU.translations("shadow_orb")
	}


static func register_content(item_set) -> void:
	GU_CATALOG.register_path_manifest(get_manifest(), item_set)


static func create_runtime():
	return ADVENTURE_RUNTIME.new()
