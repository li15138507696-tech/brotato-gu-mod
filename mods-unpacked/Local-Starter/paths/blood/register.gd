extends Reference

const GU_CATALOG = preload("res://mods-unpacked/Local-Starter/systems/gu_master/catalog.gd")
const ROOT = "res://mods-unpacked/Local-Starter/"
const ADVENTURE = preload("res://mods-unpacked/Local-Starter/paths/adventure_gu/content.gd")

static func get_manifest() -> Dictionary:
	return {
		"path_id": "blood",
		"weapon_families": [{ "paths": _family("content/weapons/blood_moon"), "description_path": ROOT + "content/weapons/blood_moon_description.tres" }],
		"items": [ADVENTURE.item_manifest("blood_strength")],
		"translations": ADVENTURE.translations("blood_strength")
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
