extends Reference

const ROOT = "res://mods-unpacked/Local-Starter/paths/adventure_gu/"
const SOUL_LAMP = "item_ri_soul_lamp_gu"
const SHADOW_ORB = "item_ri_shadow_orb_gu"
const FLAME_ARMOR = "item_ri_flame_armor_gu"

const ITEMS = {
	"soul_lamp": [SOUL_LAMP, "Soul Lamp Gu", "Every second, heals each of your wounded charmed allies for 2 HP.\nSource: 《我的蛊界冒险物语》"],
	"shadow_orb": [SHADOW_ORB, "Shadow Orb Gu", "Two orbiting orbs damage enemies they touch and each fire a beam at a nearby enemy every 0.7s while a target is in range.\nSource: 《我的蛊界冒险物语》"],
	"flame_armor": [FLAME_ARMOR, "Flame Armor Gu", "When a hostile enemy damages you, set that attacker on fire.\nSource: 《我的蛊界冒险物语》"],
	"wood_armor": ["item_ri_wood_armor_gu", "Wood Armor Gu", "Raises Armor and Max HP at the cost of Speed.\nSource: 《我的蛊界冒险物语》"],
	"blood_strength": ["item_ri_blood_strength_gu", "Blood Strength Gu", "Raises Damage at the cost of Max HP.\nSource: 《我的蛊界冒险物语》"],
	"iron_skin": ["item_ri_iron_skin_gu", "Iron Skin Gu", "Raises Armor at the cost of Speed.\nSource: 《我的蛊界冒险物语》"],
	"snake_strength": ["item_ri_snake_strength_gu", "Snake Strength Gu", "Raises Speed and Attack Speed.\nSource: 《我的蛊界冒险物语》"]
}

const ORBIT_PHASES = {
	"soul_lamp": PI * 0.9,
	"flame_armor": PI * 1.7,
	"wood_armor": PI * 0.3,
	"blood_strength": PI * 1.3,
	"iron_skin": PI * 0.52,
	"snake_strength": PI * 1.46
}


static func item_manifest(key: String) -> Dictionary:
	var spec = {
		"id": ITEMS[key][0],
		"file_path": ROOT + key + ".tres",
		"description_path": ROOT + key + "_description.tres"
	}
	if ORBIT_PHASES.has(key):
		spec.orbit_icon = ROOT + key + "_icon.tres"
		spec.orbit_phase = ORBIT_PHASES[key]
		spec.orbit_scale = 0.67
	return spec


static func translations(key: String) -> Array:
	var spec = item_manifest(key)
	return [
		[load(spec.file_path).name, ITEMS[key][1]],
		[load(spec.description_path).text_key, ITEMS[key][2]]
	]
