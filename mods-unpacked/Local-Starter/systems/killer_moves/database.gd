extends Reference

const TYPES = ["single", "area", "summon", "orbit", "defense", "counter"]
const GU_STATE = preload("res://mods-unpacked/Local-Starter/systems/gu_master/state.gd")
const PATHS = GU_STATE.PATHS
const FIELDS = ["killer_move_id", "killer_move_name", "required_gu", "optional_gu", "path", "killer_move_type", "unlock_condition", "cooldown", "effect_scene", "effect_script", "dao_mark_bonus", "canon_status", "source_chapters"]
var recipes = {}

func _init() -> void:
	var file = File.new()
	if file.open("res://mods-unpacked/Local-Starter/data/killer_moves.json", File.READ) != OK:
		ModLoaderLog.error("Cannot read killer move database", "Local-Starter")
		return
	var parsed = JSON.parse(file.get_as_text())
	file.close()
	if parsed.error != OK or not parsed.result is Dictionary or not parsed.result.get("recipes", null) is Array:
		ModLoaderLog.error("Invalid killer move database", "Local-Starter")
		return
	for recipe in parsed.result.recipes:
		if not recipe is Dictionary:
			continue
		var errors = register(recipe)
		if not errors.empty():
			ModLoaderLog.error("Killer move admission rejected: " + str(errors), "Local-Starter")

func validate(data: Dictionary, test_only: bool = false) -> Array:
	var errors = []
	for field in FIELDS:
		if not data.has(field):
			errors.append("缺少字段：" + field)
	if not errors.empty():
		return errors
	for field in ["killer_move_id", "killer_move_name", "path", "killer_move_type", "effect_scene", "effect_script", "canon_status"]:
		if not data[field] is String:
			errors.append("字段必须是文本：" + field)
	for field in ["unlock_condition", "dao_mark_bonus"]:
		if not data[field] is Dictionary:
			errors.append("字段必须是字典：" + field)
	if not (typeof(data.cooldown) in [TYPE_INT, TYPE_REAL]):
		errors.append("冷却必须是数值")
	if not errors.empty():
		return errors
	if str(data.killer_move_id).empty() or recipes.has(data.killer_move_id):
		errors.append("标识为空或重复")
	if not TYPES.has(data.killer_move_type) or not PATHS.has(data.path):
		errors.append("类型或流派无效")
	if not data.required_gu is Array or data.required_gu.empty() or not data.optional_gu is Array:
		errors.append("配方必须明确列出核心蛊和辅助蛊")
	else:
		var seen = []
		for group in [data.required_gu, data.optional_gu]:
			for gu in group:
				if not gu is Dictionary or str(gu.get("gu_id", "")).empty() or int(gu.get("count", 0)) < 1 or seen.has(gu.get("gu_id")):
					errors.append("蛊虫条目无效或重复")
				else:
					seen.append(gu.gu_id)
					if group == data.optional_gu and str(gu.get("effect_id", "")).empty():
						errors.append("辅助蛊必须声明附加效果标识")
	if float(data.cooldown) < 0 or (data.killer_move_type != "orbit" and float(data.cooldown) <= 0):
		errors.append("冷却无效")
	if not ["reset", "preserve", "ready"].has(data.get("wave_cooldown", "reset")):
		errors.append("波次冷却策略无效")
	if not data.dao_mark_bonus is Dictionary:
		errors.append("道痕关系无效")
	else:
		for path in data.dao_mark_bonus:
			if not PATHS.has(path) or not data.dao_mark_bonus[path] is Dictionary:
				errors.append("道痕关系必须明确指定合法流派")
			else:
				for stat in data.dao_mark_bonus[path]:
					if not ["damage", "range", "duration"].has(stat) or not (typeof(data.dao_mark_bonus[path][stat]) in [TYPE_INT, TYPE_REAL]):
						errors.append("无效的道痕强化参数")
	if not test_only:
		if data.canon_status != "A" or data.get("realm", "") != "mortal" or not data.get("recipe_verified", false) or not data.get("evidence_reviewed", false):
			errors.append("只准入已审核的A级凡道完整配方")
		if int(data.get("path_completeness", 0)) < 70 or not data.source_chapters is Array or data.source_chapters.empty():
			errors.append("资料完整度或章节证据不足")
		else:
			for source in data.source_chapters:
				if not source is Dictionary or str(source.get("chapter", "")).empty() or str(source.get("url", "")).empty() or str(source.get("evidence", "")).empty():
					errors.append("章节需有出处及配方核对记录")
	return errors

func register(data: Dictionary, test_only: bool = false) -> Array:
	var errors = validate(data, test_only)
	if errors.empty():
		recipes[data.killer_move_id] = data.duplicate(true)
	return errors
