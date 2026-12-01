extends Reference

const RANK5_MARKER = preload("res://mods-unpacked/Local-Starter/content/characters/rank5_refined_marker.tres")
const MATERIAL_KEYS = ["mortal", "spirit", "rare"]
const MATERIAL_NAMES = {"mortal": "凡材", "spirit": "灵材", "rare": "珍材"}
const PROFICIENCY_THRESHOLDS = [0, 1, 101, 301, 701, 1501, 2201, 3001, 3801, 4501]
const PROFICIENCY_NAMES = ["无", "普通", "准大师", "大师", "准宗师", "宗师", "准大宗师", "大宗师", "准无上大宗师", "无上大宗师"]
const PROFICIENCY_NAMES_EN = ["None", "Ordinary", "Quasi-Master", "Master", "Quasi-Grandmaster", "Grandmaster", "Quasi-Great Grandmaster", "Great Grandmaster", "Quasi-Supreme Grandmaster", "Supreme Grandmaster"]
const PROFICIENCY_BONUSES = [0.0, 0.05, 0.10, 0.16, 0.22, 0.27, 0.32, 0.37, 0.42, 0.48]
const PROFICIENCY_CAP = 5000.0
const MAX_APTITUDE_USES = 4
const MAX_APTITUDE_ZHUANYUAN = 990.0
const MAX_COUNT = 2147483647
const DAO_ENGRAVE_RECIPE = {"gold": 20, "materials": {"mortal": 2}, "gain": 10}
const DAO_CONVERGE_RECIPE = {"gold": 24, "materials": {"mortal": 1}, "extract_max": 15, "transfer_ratio": 0.80}
const DAO_INSIGHT_RECIPE = {"gold": 10, "materials": {"mortal": 1}, "gain": 12, "first_bonus": 8, "first_proficiency": 15.0}

const LIQUOR_UPGRADE_RECIPES = {
	1: {"from_rank": 0, "to_rank": 1, "name": "炼制·酒虫", "gold": 18, "materials": {"mortal": 2}, "base_rate": 0.85, "prof_win": 16.0, "prof_fail": 8.0},
	2: {"from_rank": 1, "to_rank": 2, "name": "升炼·四味酒虫", "gold": 28, "materials": {"mortal": 2, "spirit": 1}, "base_rate": 0.78, "prof_win": 22.0, "prof_fail": 11.0},
	3: {"from_rank": 2, "to_rank": 3, "name": "升炼·七香酒虫", "gold": 52, "materials": {"spirit": 2, "rare": 1}, "base_rate": 0.68, "prof_win": 30.0, "prof_fail": 15.0},
	4: {"from_rank": 3, "to_rank": 4, "name": "升炼·九眼酒虫", "gold": 88, "materials": {"spirit": 1, "rare": 2}, "base_rate": 0.58, "prof_win": 42.0, "prof_fail": 20.0},
	5: {"from_rank": 4, "to_rank": 5, "name": "推演·五转酒魂虫", "gold": 140, "materials": {"rare": 4}, "base_rate": 0.50, "prof_win": 56.0, "prof_fail": 26.0}
}
const RELIC_RECIPES = {
	1: {"name": "青铜舍利蛊", "gold": 22, "materials": {"mortal": 2}, "base_rate": 0.80, "prof_win": 18.0, "prof_fail": 9.0},
	2: {"name": "赤铁舍利蛊", "gold": 38, "materials": {"mortal": 2, "spirit": 1}, "base_rate": 0.72, "prof_win": 24.0, "prof_fail": 12.0},
	3: {"name": "白银舍利蛊", "gold": 60, "materials": {"spirit": 2, "rare": 1}, "base_rate": 0.64, "prof_win": 32.0, "prof_fail": 16.0},
	4: {"name": "黄金舍利蛊", "gold": 90, "materials": {"rare": 3}, "base_rate": 0.56, "prof_win": 42.0, "prof_fail": 20.0},
	5: {"name": "紫晶舍利蛊", "gold": 130, "materials": {"rare": 4}, "base_rate": 0.50, "prof_win": 55.0, "prof_fail": 25.0}
}
const APTITUDE_RECIPES = {
	"essence": {"id": "essence", "name": "资质蕴华蛊", "gold": 35, "materials": {"mortal": 2, "spirit": 1}, "base_rate": 0.72, "cap_gain": 60.0, "blood_marks": 0, "prof_win": 26.0, "prof_fail": 13.0},
	"blood_skull": {"id": "blood_skull", "name": "血颅夺资术", "gold": 55, "materials": {"spirit": 1, "rare": 2}, "base_rate": 0.65, "cap_gain": 120.0, "blood_marks": 15, "prof_win": 36.0, "prof_fail": 18.0}
}
const WEAPON_UPGRADE_RECIPES = {
	1: {"from_rank": 1, "to_rank": 2, "name": "二转赤铁升炼", "gold": 20, "materials": {"mortal": 2}, "base_rate": 0.82, "prof_win": 20.0, "prof_fail": 10.0},
	2: {"from_rank": 2, "to_rank": 3, "name": "三转白银升炼", "gold": 42, "materials": {"mortal": 1, "spirit": 2}, "base_rate": 0.70, "prof_win": 30.0, "prof_fail": 15.0},
	3: {"from_rank": 3, "to_rank": 4, "name": "四转黄金升炼", "gold": 75, "materials": {"spirit": 1, "rare": 2}, "base_rate": 0.58, "prof_win": 42.0, "prof_fail": 20.0},
	4: {"from_rank": 4, "to_rank": 5, "name": "五转紫晶升炼", "gold": 120, "materials": {"spirit": 1, "rare": 3}, "base_rate": 0.48, "prof_win": 60.0, "prof_fail": 28.0}
}
const DISMANTLE_YIELDS = {
	1: {"mortal": 1}, 2: {"mortal": 1, "spirit": 1}, 3: {"spirit": 2}, 4: {"rare": 2}, 5: {"rare": 4}
}
const CARAVAN_OFFERS = {
	"mortal": {"gold": 10, "min_wave": 1},
	"spirit": {"gold": 22, "min_wave": 8},
	"rare": {"gold": 45, "min_wave": 13}
}


static func new_refinement() -> Dictionary:
	return {
		"materials": {"mortal": 0, "spirit": 0, "rare": 0},
		"proficiency": 0.0, "pity": 0.0, "aptitude_uses": 0,
		"caravan_buys_wave": 0, "liquor_refined_wave": false,
		"dao_engrave_wave": false, "dao_converge_wave": false, "pending_combine_refund": 0,
		"next_wave_essence_ratio": 1.0, "success_count": 0, "fail_count": 0
	}


static func restore_refinement(saved: Dictionary) -> Dictionary:
	var ref = new_refinement()
	var materials = _saved_value(saved, "materials", {})
	if materials is Dictionary:
		for mat_key in MATERIAL_KEYS:
			ref.materials[mat_key] = int(clamp(_saved_number(materials, mat_key, 0.0), 0, MAX_COUNT))
	ref.proficiency = float(clamp(_saved_number(saved, "proficiency", 0.0), 0.0, PROFICIENCY_CAP))
	ref.pity = float(clamp(_saved_number(saved, "pity", 0.0), 0.0, 0.60))
	ref.aptitude_uses = int(clamp(_saved_number(saved, "aptitude_uses", 0.0), 0, MAX_APTITUDE_USES))
	ref.caravan_buys_wave = int(clamp(_saved_number(saved, "caravan_buys_wave", 0.0), 0, 2))
	var liquor_used = _saved_value(saved, "liquor_refined_wave", false)
	if liquor_used is String:
		ref.liquor_refined_wave = liquor_used.to_lower() in ["1", "true"]
	elif typeof(liquor_used) in [TYPE_BOOL, TYPE_INT, TYPE_REAL]:
		ref.liquor_refined_wave = liquor_used == true or liquor_used == 1
	for field in ["dao_engrave_wave", "dao_converge_wave"]:
		var used = _saved_value(saved, field, false)
		if used is String:
			ref[field] = used.to_lower() in ["1", "true"]
		elif typeof(used) in [TYPE_BOOL, TYPE_INT, TYPE_REAL]:
			ref[field] = used == true or used == 1
	ref.next_wave_essence_ratio = float(clamp(_saved_number(saved, "next_wave_essence_ratio", 1.0), 0.0, 1.0))
	for field in ["success_count", "fail_count", "pending_combine_refund"]:
		ref[field] = int(clamp(_saved_number(saved, field, 0.0), 0, MAX_COUNT))
	return ref


static func _saved_value(data: Dictionary, field: String, fallback):
	if data.has(field):
		return data[field]
	return data.get(Keys.generate_hash(field), fallback)


static func _saved_number(data: Dictionary, field: String, fallback: float) -> float:
	var value = _saved_value(data, field, fallback)
	if value is String and value.is_valid_float():
		value = float(value)
	if typeof(value) != TYPE_INT and typeof(value) != TYPE_REAL:
		return fallback
	var number = float(value)
	return fallback if is_nan(number) or is_inf(number) else number


static func get_proficiency_info(ref: Dictionary) -> Dictionary:
	var value = float(clamp(float(ref.get("proficiency", 0.0)), 0.0, PROFICIENCY_CAP))
	var stage_index = 0
	for next_stage in range(1, PROFICIENCY_THRESHOLDS.size()):
		if value < PROFICIENCY_THRESHOLDS[next_stage]:
			break
		stage_index = next_stage
	return {
		"value": value, "stage_index": stage_index, "name": PROFICIENCY_NAMES[stage_index],
		"name_en": PROFICIENCY_NAMES_EN[stage_index], "bonus": PROFICIENCY_BONUSES[stage_index],
		"cap": PROFICIENCY_CAP
	}


static func get_dao_action_gold(base_gold: int, refinement_marks: int) -> int:
	if refinement_marks >= 100:
		return int(max(1, ceil(float(base_gold) * 0.65)))
	if refinement_marks >= 50:
		return int(max(1, ceil(float(base_gold) * 0.80)))
	return int(max(1, base_gold))


static func compute_success_chance(ref: Dictionary, base_rate: float, luck_stat: int = 0, extra_dao_marks: int = 0) -> float:
	var bonus = get_proficiency_info(ref).bonus
	var dao_bonus = min(0.08, float(max(0, extra_dao_marks)) * 0.0008)
	var grandmaster = extra_dao_marks >= 75 and int(ref.get("proficiency", 0)) >= 1501
	if grandmaster:
		dao_bonus += 0.05
	var floor_rate = 0.30 if grandmaster else 0.25
	return float(clamp(base_rate + bonus + float(luck_stat) * 0.004 + float(ref.get("pity", 0.0)) + dao_bonus, floor_rate, 0.98))


static func has_materials(ref: Dictionary, req: Dictionary) -> bool:
	var materials = ref.get("materials", {})
	for mat_key in req:
		if not MATERIAL_KEYS.has(mat_key) or typeof(req[mat_key]) != TYPE_INT or req[mat_key] < 0:
			return false
		if int(materials.get(mat_key, 0)) < req[mat_key]:
			return false
	return true


static func spend_materials(ref: Dictionary, req: Dictionary) -> bool:
	if not has_materials(ref, req):
		return false
	for mat_key in req:
		ref.materials[mat_key] -= req[mat_key]
	return true


static func add_materials(ref: Dictionary, gains: Dictionary) -> Dictionary:
	var added = {}
	for mat_key in MATERIAL_KEYS:
		var amount = gains.get(mat_key, 0)
		if typeof(amount) != TYPE_INT or amount <= 0:
			continue
		var available = int(ref.materials[mat_key])
		var actual = int(min(amount, MAX_COUNT - available))
		if actual > 0:
			ref.materials[mat_key] = available + actual
			added[mat_key] = actual
	return added


static func get_liquor_upgrade_recipe(current_item_rank: int) -> Dictionary:
	return LIQUOR_UPGRADE_RECIPES.get(current_item_rank + 1, {}).duplicate(true) if current_item_rank >= 0 and current_item_rank < 5 else {}


static func get_relic_recipe(zhuanshu: int) -> Dictionary:
	return RELIC_RECIPES.get(zhuanshu, {}).duplicate(true)


static func get_aptitude_recipe(kind: String) -> Dictionary:
	return APTITUDE_RECIPES.get(kind, {}).duplicate(true)


static func get_weapon_upgrade_recipe(current_gu_rank: int) -> Dictionary:
	return WEAPON_UPGRADE_RECIPES.get(current_gu_rank, {}).duplicate(true)


static func get_dismantle_yield(gu_rank: int, refinement_marks: int = 0) -> Dictionary:
	var gains = DISMANTLE_YIELDS.get(gu_rank, {}).duplicate()
	if refinement_marks >= 75 and not gains.empty():
		var core_material = "mortal" if gu_rank <= 2 else ("spirit" if gu_rank == 3 else "rare")
		gains[core_material] += 1
	return gains


static func get_caravan_offer(mat_key: String, wave: int) -> Dictionary:
	var offer = CARAVAN_OFFERS.get(mat_key, {})
	return offer.duplicate() if not offer.empty() and wave >= offer.min_wave else {}


static func is_weapon_data_rank5(weapon_data) -> bool:
	if not (weapon_data is WeaponData or weapon_data is Weapon):
		return false
	for effect in weapon_data.effects:
		if effect is Effect and effect.custom_key == RANK5_MARKER.custom_key:
			return true
	return false


static func apply_rank5_upgrade_to_weapon_data(weapon_data) -> bool:
	if not weapon_data is WeaponData or weapon_data.tier != 3 or not weapon_data.stats is WeaponStats or is_weapon_data_rank5(weapon_data):
		return false
	# External resources must keep their paths for WeaponStats serialization.
	weapon_data.stats = weapon_data.stats.duplicate(false)
	var stats = weapon_data.stats
	stats.damage = int(max(1, round(stats.damage * 1.45)))
	stats.cooldown = int(max(WeaponService.MIN_COOLDOWN, round(stats.cooldown * 0.90)))
	stats.crit_chance += 0.08
	stats.max_range = int(round(stats.max_range * 1.12))
	weapon_data.effects = weapon_data.effects.duplicate()
	weapon_data.effects.append(RANK5_MARKER.duplicate())
	return true


static func resolve_attempt(cult: Dictionary, base_rate: float, luck_stat: int, prof_win: float, prof_fail: float, forced_roll: float = -1.0, extra_dao_marks: int = 0) -> Dictionary:
	var ref = cult.refinement
	var chance = compute_success_chance(ref, base_rate, luck_stat, extra_dao_marks)
	var roll = randf() if forced_roll < 0.0 else forced_roll
	var success = roll < chance
	if success:
		ref.pity = 0.0
		ref.success_count = int(min(MAX_COUNT, int(ref.success_count) + 1))
	else:
		ref.pity = min(0.60, float(ref.pity) + 0.15)
		ref.fail_count = int(min(MAX_COUNT, int(ref.fail_count) + 1))
		ref.next_wave_essence_ratio = min(float(ref.next_wave_essence_ratio), 0.70)
		if cult.grade == "extreme":
			cult.yali += 6.0
	var previous = float(ref.proficiency)
	ref.proficiency = clamp(previous + (prof_win if success else prof_fail), 0.0, PROFICIENCY_CAP)
	return {"success": success, "chance": chance, "roll": roll, "prof_gain": float(ref.proficiency) - previous}
