extends Reference

const ROOT = "res://mods-unpacked/Local-Starter/paths/adventure_gu/"
const SOUL_LAMP = "item_ri_soul_lamp_gu"
const SHADOW_ORB = "item_ri_shadow_orb_gu"
const FLAME_ARMOR = "item_ri_flame_armor_gu"

const ITEMS = {
	"soul_lamp": [SOUL_LAMP, "Soul Lamp Gu", "Every second, heals each of your wounded charmed allies for 2 HP.\nSource: 《我的蛊界冒险物语》"],
	"shadow_orb": [SHADOW_ORB, "Shadow Orb Gu", "Two orbiting orbs damage enemies they touch and each fire a beam at a nearby enemy every 0.7s while a target is in range.\nSource: 《我的蛊界冒险物语》"],
	"flame_armor": [FLAME_ARMOR, "Flame Armor Gu", "When a hostile enemy damages you, set that attacker on fire.\nSource: 《我的蛊界冒险物语》"]
}


static func item_manifest(key: String) -> Dictionary:
	var spec = {
		"id": ITEMS[key][0],
		"file_path": ROOT + key + ".tres",
		"description_path": ROOT + key + "_description.tres"
	}
	if key != "shadow_orb":
		spec.orbit_icon = ROOT + key + "_icon.tres"
		spec.orbit_phase = PI * 0.9 if key == "soul_lamp" else PI * 1.7
		spec.orbit_scale = 0.67
	return spec


static func translations(key: String) -> Array:
	var spec = item_manifest(key)
	return [
		[load(spec.file_path).name, ITEMS[key][1]],
		[load(spec.description_path).text_key, ITEMS[key][2]]
	]
