extends Reference

const GU_STATE = preload("res://mods-unpacked/Local-Starter/systems/gu_master/state.gd")

static func modifiers(recipe: Dictionary, marks: Dictionary) -> Dictionary:
	var result = {"damage": 1.0, "range": 1.0, "duration": 1.0}
	for path in recipe.dao_mark_bonus:
		for stat in recipe.dao_mark_bonus[path]:
			if result.has(stat):
				result[stat] += float(marks.get(path, 0)) * float(recipe.dao_mark_bonus[path][stat])
	return result

static func calculate(recipe: Dictionary, level: int, marks: Dictionary, stats: Dictionary, dao_attributes: Dictionary, conflict_mitigation: float = 0.0, grandmaster_boost: bool = false, harmony_info: Dictionary = {}) -> Dictionary:
	var bonuses = modifiers(recipe, marks)
	# The net marks formula replaces the recipe's old dao damage bonus.
	bonuses.damage = 1.0
	var damage = float(recipe.get("damage", 1))
	for stat in recipe.get("stat_scaling", {}):
		damage += (float(stats.get(stat, 0)) - float(dao_attributes.get(stat, 0))) * float(recipe.stat_scaling[stat])
	var native_damage = max(1.0, damage * max(0.0, 1.0 + float(stats.get("stat_percent_damage", 0)) / 100.0))
	var level_bonuses = recipe.get("level_bonuses", [])
	for index in range(min(level - 1, level_bonuses.size())):
		for property in level_bonuses[index]:
			if bonuses.has(property):
				bonuses[property] += float(level_bonuses[index][property])
	if not marks.empty():
		var path = str(recipe.get("path", ""))
		var breakdown = GU_STATE.compute_multiplier_from_marks(marks, path, conflict_mitigation, grandmaster_boost, harmony_info)
		bonuses.damage = max(1.0, bonuses.damage) * breakdown.multiplier
	var displayed_damage = max(1, int(round(native_damage * bonuses.damage)))
	if str(recipe.effect_scene) == "" and str(recipe.effect_script) == "":
		displayed_damage = max(1, int(native_damage * bonuses.damage * (1.0 + 0.15 * (level - 1))))
	return {"native_damage": native_damage, "modifiers": bonuses, "damage": displayed_damage, "radius": float(recipe.get("effect_radius", recipe.get("range", 0))) * bonuses.range, "duration": float(recipe.get("duration", 0)) * bonuses.duration, "cooldown": float(recipe.cooldown), "hit_interval": float(recipe.get("hit_interval", 0))}

static func progress(recipe: Dictionary, level: int, marks: Dictionary) -> Dictionary:
	var rule = recipe.get("level_rules", {})
	var path = str(rule.get("dao_path", ""))
	var thresholds = rule.get("thresholds", [])
	var target_index = level - 1
	var threshold = int(thresholds[target_index]) if target_index >= 0 and target_index < min(3, thresholds.size()) else 0
	var current = int(marks.get(path, 0))
	return {"path": path, "marks": current, "threshold": threshold, "needed": max(0, threshold - current), "max_level": level >= 4}
