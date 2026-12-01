extends Reference

const GU_CATALOG = preload("res://mods-unpacked/Local-Starter/systems/gu_master/catalog.gd")
const ROOT = "res://mods-unpacked/Local-Starter/"

static func get_manifest() -> Dictionary:
	var items = []
	for rank in range(1, 6):
		items.append({"file_path": ROOT + "content/items/liquor_worm_%d.tres" % rank, "lineage_group": "liquor_worm", "orbit_icon": ROOT + "content/textures/liquor_worm_%d_icon.tres" % rank, "orbit_phase": PI * 0.75, "orbit_scale": 0.48})
	return {
		"path_id": "food",
		"items": items
	}

static func register_content(item_set) -> void:
	GU_CATALOG.register_path_manifest(get_manifest(), item_set)

static func create_runtime():
	return null
