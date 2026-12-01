extends Reference

const GU_CATALOG = preload("res://mods-unpacked/Local-Starter/systems/gu_master/catalog.gd")
const ROOT = "res://mods-unpacked/Local-Starter/"

static func get_manifest() -> Dictionary:
	return {
		"path_id": "lightning",
		"weapon_families": [{ "paths": _family("content/weapons/thunder_burst"), "description_path": ROOT + "content/weapons/thunder_burst_description.tres" }, { "paths": _family("content/weapons/thunder_shield"), "description_path": ROOT + "content/weapons/thunder_shield_description.tres" }],
		"items": [{ "file_path": ROOT + "content/items/lightning_wing.tres", "description_path": ROOT + "content/items/lightning_wing_description.tres", "orbit_icon": ROOT + "content/textures/lightning_wing_icon.tres", "orbit_phase": PI * 1.75, "lightning_wing": true }]
	}

static func _family(prefix: String) -> Array:
	var paths = []
	for tier in range(1, 5):
		paths.append(ROOT + prefix + "_%d.tres" % tier)
	return paths

static func register_content(item_set) -> void:
	GU_CATALOG.register_path_manifest(get_manifest(), item_set)

static func create_runtime():
	return load(ROOT + "paths/lightning/runtime.gd").new()
