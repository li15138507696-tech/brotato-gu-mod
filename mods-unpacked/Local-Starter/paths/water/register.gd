extends Reference

const GU_CATALOG = preload("res://mods-unpacked/Local-Starter/systems/gu_master/catalog.gd")
const ROOT = "res://mods-unpacked/Local-Starter/"

static func get_manifest() -> Dictionary:
	return {
		"path_id": "water",
		"weapon_families": [{ "paths": _family("paths/water/weapon") }, { "paths": _family("paths/water/arrow"), "description_path": ROOT + "paths/water/arrow_description.tres" }, { "paths": _family("paths/water/dragon"), "description_path": ROOT + "paths/water/dragon_description.tres" }],
		"items": [{ "file_path": ROOT + "paths/water/armor.tres", "id": "item_ri_water_armor", "description_path": ROOT + "paths/water/armor_description.tres" }],
		"translations": [
			["催动水流向前溅射，波及至多 3 名近敌（造成 50% 溅射伤害），命中附带 20% 缓速并可叠加。", "Splashes forward, hitting up to 3 nearby enemies for half damage and applying a stackable 20% slow."],
			["自动发射高速螺旋水箭，贯穿直线上多名敌人，命中附带 20% 缓速并可叠加。", "Fires fast piercing spiral water arrows, applying a stackable 20% slow on hit."],
			["唤出三爪水龙大范围横扫近处敌群，击退并重创敌人，命中附带 20% 缓速并可叠加。", "Sweeps nearby enemies with a three-clawed water dragon, knocking them back and applying a stackable 20% slow."],
			["每 9 秒自动凝结水甲（护甲 +10，持续 3.5 秒）。与水涌蛊、螺旋水箭蛊同持自动施展杀招「怒涛回澜」，往返击退并拉回敌群。", "Forms water armor every 9s (+10 armor for 3.5s). With Water Surge and Spiral Water Arrow, automatically casts Raging Tide's Return to push and pull enemies."]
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
	return load(ROOT + "paths/water/armor_runtime.gd").new()
