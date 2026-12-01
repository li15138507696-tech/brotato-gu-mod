extends Reference

const GU_CATALOG = preload("res://mods-unpacked/Local-Starter/systems/gu_master/catalog.gd")
const ROOT = "res://mods-unpacked/Local-Starter/"

static func get_manifest() -> Dictionary:
	return {
		"path_id": "sword",
		"weapon_families": [{ "paths": _family("paths/sword/weapon") }],
		"items": [{ "file_path": ROOT + "paths/sword/sharp_item.tres" }, { "file_path": ROOT + "paths/sword/sheath_item.tres" }]
	}

static func _family(prefix: String) -> Array:
	var paths = []
	for tier in range(1, 5):
		paths.append(ROOT + prefix + "_%d.tres" % tier)
	return paths

static func register_content(item_set) -> void:
	GU_CATALOG.register_path_manifest(get_manifest(), item_set)

static func create_runtime():
	return load(ROOT + "paths/sword/item_orbits.gd").new()
