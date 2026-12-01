extends Reference

const CATALOG = preload("res://mods-unpacked/Local-Starter/systems/gu_master/catalog.gd")
const ROOT = "res://mods-unpacked/Local-Starter/paths/wood/"
const DESCRIPTION = preload("res://mods-unpacked/Local-Starter/paths/wood/description.tres")
const ADVENTURE = preload("res://mods-unpacked/Local-Starter/paths/adventure_gu/content.gd")


static func get_manifest() -> Dictionary:
	var paths = []
	for tier in range(1, 5):
		paths.append(ROOT + "weapon_%d.tres" % tier)
	return {
		"path_id": "wood",
		"weapon_families": [{"paths": paths, "description_path": ROOT + "description.tres"}],
		"items": [ADVENTURE.item_manifest("wood_armor")],
		"translations": [
			["飞叶蛊", "Flying Leaf Gu"],
			[DESCRIPTION.text_key, "Fires three piercing leaves in a fan. They spin for 1.5s at the end of their flight, then return, damaging enemies along the way.\nSource: 《我的蛊界冒险物语》"]
		] + ADVENTURE.translations("wood_armor")
	}


static func register_content(item_set) -> void:
	CATALOG.register_path_manifest(get_manifest(), item_set)


static func create_runtime():
	return null
