extends Reference

const GU_CATALOG = preload("res://mods-unpacked/Local-Starter/systems/gu_master/catalog.gd")
const ROOT = "res://mods-unpacked/Local-Starter/"
const COLD_MARROW = ROOT + "paths/ice/cold_marrow"
const COLD_DESCRIPTION = preload("res://mods-unpacked/Local-Starter/paths/ice/cold_marrow_description.tres")

static func get_manifest() -> Dictionary:
	return {
		"path_id": "ice",
		"weapon_families": [{ "paths": _family("content/weapons/ice_blade"), "description_path": ROOT + "content/weapons/ice_blade_description.tres" }],
		"items": [
			{ "file_path": ROOT + "content/items/fierce_wind.tres", "description_path": ROOT + "content/items/fierce_wind_description.tres", "orbit_icon": ROOT + "content/textures/fierce_wind_icon.tres", "orbit_phase": 0.0 },
			{ "file_path": ROOT + "content/items/revolving_heel.tres", "description_path": ROOT + "content/items/revolving_heel_description.tres", "orbit_icon": ROOT + "content/textures/revolving_heel_icon.tres", "orbit_phase": PI },
			{ "file_path": COLD_MARROW + ".tres", "description_path": COLD_MARROW + "_description.tres", "orbit_icon": COLD_MARROW + "_icon.tres", "orbit_phase": PI * 0.5, "orbit_scale": 0.64 }
		],
		"translations": [
			["寒髓蛊", "Cold Marrow Gu"],
			[COLD_DESCRIPTION.text_key, "Fires a cold dart at the closest enemy every 10s. The target takes 50% more damage and is rooted for 3s. Elites and bosses are briefly slowed by 80% instead.\nSource: 《我的蛊界冒险物语》"]
		]
	}

static func _family(prefix: String) -> Array:
	var paths = []
	for tier in range(1, 5):
		paths.append(ROOT + prefix + "_%d.tres" % tier)
	return paths

static func register_content(item_set) -> void:
	GU_CATALOG.register_path_manifest(get_manifest(), item_set)

static func create_runtime():
	return load(COLD_MARROW + "_runtime.gd").new()
