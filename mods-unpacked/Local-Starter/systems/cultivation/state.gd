extends Reference

const REFINEMENT = preload("res://mods-unpacked/Local-Starter/systems/cultivation/refinement.gd")

const LIQUOR_ITEM_IDS = ["item_ri_liquor_worm_1", "item_ri_liquor_worm_2", "item_ri_liquor_worm_3", "item_ri_liquor_worm_4", "item_ri_liquor_worm_5"]
const LIQUOR_ITEM_PATHS = ["res://mods-unpacked/Local-Starter/content/items/liquor_worm_1.tres", "res://mods-unpacked/Local-Starter/content/items/liquor_worm_2.tres", "res://mods-unpacked/Local-Starter/content/items/liquor_worm_3.tres", "res://mods-unpacked/Local-Starter/content/items/liquor_worm_4.tres", "res://mods-unpacked/Local-Starter/content/items/liquor_worm_5.tres"]
const LIQUOR_REGEN_BONUSES = [0.0, 0.0, 0.04, 0.08, 0.12, 0.18]

const ZHUAN_NAMES = ["", "一转青铜", "二转赤铁", "三转白银", "四转黄金", "五转紫晶"]
const ZHUAN_NAMES_EN = ["", "Rank 1 Bronze", "Rank 2 Red Iron", "Rank 3 White Silver", "Rank 4 Gold", "Rank 5 Purple Crystal"]
const ZHUAN_COLORS = [
	Color(0.55, 0.6, 0.58), Color(0.247, 0.639, 0.478), Color(0.831, 0.290, 0.227),
	Color(0.863, 0.894, 0.933), Color(0.949, 0.757, 0.306), Color(0.659, 0.392, 0.961)
]
const JIEDUAN_NAMES = ["", "初阶", "中阶", "高阶", "巅峰"]
const JIEDUAN_NAMES_EN = ["", "Initial", "Middle", "Upper", "Peak"]
const ESSENCE_STAGE_NAMES = {
	1: ["", "翠绿", "苍绿", "深绿", "墨绿"],
	2: ["", "浅红", "绯红", "深红", "暗红"],
	3: ["", "淡银", "花银", "亮银", "雪银"],
	4: ["", "淡金", "亮金", "精金", "真金"],
	5: ["", "淡紫", "嫣紫", "深紫", "晶紫"]
}
const ESSENCE_STAGE_NAMES_EN = {
	1: ["", "Jade Green", "Verdant Green", "Deep Green", "Ink Green"],
	2: ["", "Light Red", "Crimson", "Deep Red", "Dark Red"],
	3: ["", "Pale Silver", "Dappled Silver", "Bright Silver", "Snow Silver"],
	4: ["", "Pale Gold", "Bright Gold", "Refined Gold", "True Gold"],
	5: ["", "Pale Purple", "Rosy Purple", "Deep Purple", "Crystal Purple"]
}
const ESSENCE_STAGE_COLORS = {
	1: [ZHUAN_COLORS[1], Color(0.631, 0.867, 0.714), Color(0.435, 0.780, 0.584), Color(0.271, 0.682, 0.490), Color(0.220, 0.588, 0.424)],
	2: [ZHUAN_COLORS[2], Color(0.976, 0.678, 0.678), Color(0.937, 0.522, 0.557), Color(0.890, 0.412, 0.475), Color(0.831, 0.337, 0.412)],
	3: [ZHUAN_COLORS[3], Color(0.875, 0.914, 0.949), Color(0.784, 0.839, 0.894), Color(0.686, 0.765, 0.835), Color(0.608, 0.682, 0.765)],
	4: [ZHUAN_COLORS[4], Color(0.976, 0.906, 0.682), Color(0.953, 0.812, 0.475), Color(0.906, 0.710, 0.294), Color(0.847, 0.639, 0.208)],
	5: [ZHUAN_COLORS[5], Color(0.875, 0.784, 0.969), Color(0.843, 0.647, 0.937), Color(0.702, 0.537, 0.929), Color(0.643, 0.447, 0.890)]
}
const GRADE_LABELS = {"extreme": "十绝体", "jia": "甲等", "yi": "乙等", "bing": "丙等", "ding": "丁等", "legacy": "传承（兼容）"}

const EXTREME_BODIES = {
	1: { "id": 1, "name": "北冥冰魄体", "name_en": "Northern Abyss Ice Soul Physique", "path": "ice", "desc": "本命冰道，开窍时获得冰道道痕与熟练度。", "desc_en": "Ice affinity grants ice dao marks and proficiency on awakening." },
	2: { "id": 2, "name": "炽焰焚天体", "name_en": "Heaven-Scorching Flame Physique", "path": "flame", "desc": "本命炎道，开窍时获得炎道道痕与熟练度。", "desc_en": "Flame affinity grants flame dao marks and proficiency on awakening." },
	3: { "id": 3, "name": "太古大力体", "name_en": "Primordial Strength Physique", "path": "strength", "desc": "本命力道，开窍时获得力道道痕与熟练度。", "desc_en": "Strength affinity grants strength dao marks and proficiency on awakening." },
	4: { "id": 4, "name": "幽冥血海体", "name_en": "Nether Blood Sea Physique", "path": "blood", "desc": "本命血道，开窍时获得血道道痕与熟练度。", "desc_en": "Blood affinity grants blood dao marks and proficiency on awakening." },
	5: { "id": 5, "name": "青莲剑骨体", "name_en": "Azure Lotus Swordbone Physique", "path": "sword", "desc": "本命剑道，开窍时获得剑道道痕与熟练度。", "desc_en": "Sword affinity grants sword dao marks and proficiency on awakening." },
	6: { "id": 6, "name": "九霄惊雷体", "name_en": "Nine Heavens Thunder Physique", "path": "lightning", "desc": "本命雷道，开窍时获得雷道道痕与熟练度。", "desc_en": "Lightning affinity grants lightning dao marks and proficiency on awakening." },
	7: { "id": 7, "name": "沧澜玄水体", "name_en": "Azure Tide Physique", "path": "water", "desc": "本命水道，开窍时获得水道道痕与熟练度。", "desc_en": "Water affinity grants water dao marks and proficiency on awakening." },
	8: { "id": 8, "name": "万象阵魂体", "name_en": "Myriad Formation Soul Physique", "path": "formation", "desc": "本命阵道，开窍时获得阵道道痕与熟练度。", "desc_en": "Formation affinity grants formation dao marks and proficiency on awakening." },
	9: { "id": 9, "name": "厚土镇岳体", "name_en": "Mountain-Anchoring Earth Physique", "path": "earth", "desc": "本命土道，开窍时获得土道道痕与熟练度。", "desc_en": "Earth affinity grants earth dao marks and proficiency on awakening." },
	10: { "id": 10, "name": "万魂幽府体", "name_en": "Nether Palace of Myriad Souls Physique", "path": "soul", "desc": "本命魂道，开窍时获得魂道道痕与熟练度。", "desc_en": "Soul affinity grants soul dao marks and proficiency on awakening." }
}

# These perks apply through cultivation mechanics. Only flat stat bonuses belong in stat_bonuses.
const BREAKTHROUGH_PERKS = {
	"ningyuan": { "title": "凝元诀", "title_en": "Essence Condensation", "description": "武器与杀招真元消耗降低 20%。", "description_en": "Weapons and killer moves consume 20% less primeval essence.", "stat_bonuses": {} },
	"yongquan": { "title": "涌泉窍", "title_en": "Wellspring Aperture", "description": "真元自然恢复速度提高 35%。", "description_en": "Natural primeval essence recovery increases by 35%.", "stat_bonuses": {} },
	"jieshi": { "title": "借石还魂", "title_en": "Borrowed Stone Revival", "description": "碎石纳元消耗减半至 2 金，发动后临时提升攻速 2.5 秒。", "description_en": "Stone absorption costs 2 materials and boosts attack speed for 2.5 seconds.", "stat_bonuses": {} },
	"shazhao_yinyuan": { "title": "杀招引元", "title_en": "Killer Move Reclamation", "description": "催动杀招后返还 35% 所耗真元。", "description_en": "Recover 35% of the primeval essence spent on a killer move.", "stat_bonuses": {} },
	"houji": { "title": "厚积薄发", "title_en": "Stored Power", "description": "真元达到 70% 时，额外再提高 20% 武器威能（可与原生真元充盈叠加）。", "description_en": "Weapons deal 20% bonus damage at 70%+ essence (stacks with natural fullness bonus).", "stat_bonuses": {} },
	"yazhi": { "title": "真元压制", "title_en": "Essence Suppression", "description": "高转催动低转蛊时，每转威能加成由 6% 提高至 12%。", "description_en": "The damage bonus per rank above the Gu rises from 6% to 12%.", "stat_bonuses": {} },
	"yizhan": { "title": "以战养窍", "title_en": "Battle-Tempered Aperture", "description": "战斗耗元折算的窍壁磨砺提高至 19%，每波战斗磨砺上限提高至 55%。", "description_en": "Combat essence yields 19% cultivation progress and raises the per-wave combat cap to 55%.", "stat_bonuses": {} },
	"juejing": { "title": "绝境聚气", "title_en": "Desperate Recovery", "description": "真元枯竭缩短至 1.1 秒，解除时真元瞬回至 45%。", "description_en": "Depletion lasts 1.1 seconds and restores primeval essence to 45% on expiry.", "stat_bonuses": {} }
}

const PROFICIENCY_STAGES = [
	{ "threshold": 0, "name": "无", "name_en": "None", "cost_save": 0.00, "crit": 0.00, "km_cd_save": 0.00, "km_cost_save": 0.00, "mitigation": 0.00, "gm_boost": false },
	{ "threshold": 1, "name": "普通", "name_en": "Ordinary", "cost_save": 0.05, "crit": 0.00, "km_cd_save": 0.00, "km_cost_save": 0.00, "mitigation": 0.00, "gm_boost": false },
	{ "threshold": 101, "name": "准大师", "name_en": "Quasi-Master", "cost_save": 0.10, "crit": 0.05, "km_cd_save": 0.00, "km_cost_save": 0.00, "mitigation": 0.00, "gm_boost": false },
	{ "threshold": 301, "name": "大师", "name_en": "Master", "cost_save": 0.16, "crit": 0.07, "km_cd_save": 0.12, "km_cost_save": 0.16, "mitigation": 0.00, "gm_boost": false },
	{ "threshold": 701, "name": "准宗师", "name_en": "Quasi-Grandmaster", "cost_save": 0.22, "crit": 0.09, "km_cd_save": 0.18, "km_cost_save": 0.22, "mitigation": 0.30, "gm_boost": false },
	{ "threshold": 1501, "name": "宗师", "name_en": "Grandmaster", "cost_save": 0.27, "crit": 0.11, "km_cd_save": 0.24, "km_cost_save": 0.26, "mitigation": 0.65, "gm_boost": false },
	{ "threshold": 2201, "name": "准大宗师", "name_en": "Quasi-Great Grandmaster", "cost_save": 0.31, "crit": 0.13, "km_cd_save": 0.30, "km_cost_save": 0.30, "mitigation": 0.85, "gm_boost": false },
	{ "threshold": 3001, "name": "大宗师", "name_en": "Great Grandmaster", "cost_save": 0.35, "crit": 0.15, "km_cd_save": 0.35, "km_cost_save": 0.35, "mitigation": 1.00, "gm_boost": true },
	{ "threshold": 3801, "name": "准无上大宗师", "name_en": "Quasi-Supreme Grandmaster", "cost_save": 0.38, "crit": 0.18, "km_cd_save": 0.40, "km_cost_save": 0.38, "mitigation": 1.00, "gm_boost": true },
	{ "threshold": 4501, "name": "无上大宗师", "name_en": "Supreme Grandmaster", "cost_save": 0.42, "crit": 0.20, "km_cd_save": 0.45, "km_cost_save": 0.42, "mitigation": 1.00, "gm_boost": true }
]
const PROFICIENCY_CAPS = [100.0, 300.0, 700.0, 1500.0, 3000.0]
const EXTREME_STARTING_MARKS = 120
const EXTREME_STARTING_PROFICIENCY = 120.0


static func new_cultivation(paths: Array) -> Dictionary:
	var proficiency = {}
	for path in paths:
		proficiency[path] = 0.0
	return {
		"awakened": false, "legacy": false,
		"kongqiao": 0, "grade": "", "tizhi_id": 0, "tizhi_path": "",
		"zhuanshu": 1, "jieduan": 1, "temp_jieduan_bonus": 0,
		"zuida_zhenyuan": 0.0, "zhenyuan": 0.0,
		"xiulian_current": 0.0, "xiulian_target": 120.0, "combat_xiulian_wave": 0.0,
		"yali": 0.0, "yali_hp_penalty": 0, "pity": 0.0,
		"stabilize_bonus": 0.0, "stabilize_uses_wave": 0, "meditate_used_wave": false,
		"stone_push_uses_wave": 0, "stone_cooldown": 0.0, "auto_stone": true,
		"depleted_timer": 0.0, "stone_haste_timer": 0.0,
		"main_path": "", "main_path_locked": false,
		"proficiency": proficiency, "perks": [], "rank_stat_steps": 0,
		"refinement": REFINEMENT.new_refinement()
	}


static func restore_cultivation(saved: Dictionary, paths: Array) -> Dictionary:
	var cult = new_cultivation(paths)
	cult.refinement = REFINEMENT.restore_refinement(_saved_dictionary(saved, "refinement"))
	for field in ["awakened", "legacy", "meditate_used_wave", "auto_stone", "main_path_locked"]:
		cult[field] = _saved_bool(saved, field, cult[field])

	cult.kongqiao = int(clamp(_saved_number(saved, "kongqiao", 0.0), 0.0, 10.0))
	cult.zhuanshu = int(clamp(_saved_number(saved, "zhuanshu", 1.0), 1.0, 5.0))
	cult.jieduan = int(clamp(_saved_number(saved, "jieduan", 1.0), 1.0, 4.0))
	for field in ["temp_jieduan_bonus", "yali_hp_penalty"]:
		cult[field] = int(max(0.0, _saved_number(saved, field, 0.0)))
	cult.rank_stat_steps = int(clamp(_saved_number(saved, "rank_stat_steps", 0.0), 0.0, 4.0))
	for field in ["stabilize_uses_wave", "stone_push_uses_wave"]:
		cult[field] = int(clamp(_saved_number(saved, field, 0.0), 0.0, 2.0))

	for field in ["zuida_zhenyuan", "yali", "pity", "combat_xiulian_wave"]:
		cult[field] = float(max(0.0, _saved_number(saved, field, 0.0)))
	cult.stabilize_bonus = float(clamp(_saved_number(saved, "stabilize_bonus", 0.0), 0.0, 0.30))
	cult.stone_cooldown = float(clamp(_saved_number(saved, "stone_cooldown", 0.0), 0.0, 4.0))
	cult.depleted_timer = float(clamp(_saved_number(saved, "depleted_timer", 0.0), 0.0, 2.5))
	cult.stone_haste_timer = float(clamp(_saved_number(saved, "stone_haste_timer", 0.0), 0.0, 2.5))
	cult.zhenyuan = float(clamp(_saved_number(saved, "zhenyuan", 0.0), 0.0, cult.zuida_zhenyuan))
	cult.xiulian_target = compute_xiulian_target(cult.zhuanshu, cult.jieduan)
	cult.xiulian_current = float(clamp(_saved_number(saved, "xiulian_current", 0.0), 0.0, cult.xiulian_target))

	cult.grade = _known_id(_saved_value(saved, "grade", ""), GRADE_LABELS.keys())
	if cult.legacy:
		cult.grade = "legacy"
	elif cult.zuida_zhenyuan > 0.0:
		refresh_aptitude_grade(cult)
	elif cult.grade == "" and cult.kongqiao > 0:
		cult.grade = grade_from_kongqiao(cult.kongqiao)

	cult.tizhi_path = _known_id(_saved_value(saved, "tizhi_path", ""), paths)
	var body_id = int(clamp(_saved_number(saved, "tizhi_id", 0.0), 0.0, 11.0))
	if EXTREME_BODIES.has(body_id) and paths.has(EXTREME_BODIES[body_id].path):
		cult.tizhi_id = body_id
		cult.tizhi_path = EXTREME_BODIES[body_id].path
	elif cult.tizhi_path != "":
		for known_body in EXTREME_BODIES.values():
			if known_body.path == cult.tizhi_path:
				cult.tizhi_id = known_body.id
				break
		if cult.tizhi_id == 0:
			cult.tizhi_path = ""

	cult.main_path = _known_id(_saved_value(saved, "main_path", ""), paths)
	var saved_proficiency = _saved_dictionary(saved, "proficiency")
	var cap = get_proficiency_cap(cult)
	for path in paths:
		# The innate 120 points can be above the first-rank growth cap.
		var path_cap = max(cap, EXTREME_STARTING_PROFICIENCY) if path == cult.tizhi_path else cap
		cult.proficiency[path] = float(clamp(_saved_number(saved_proficiency, path, 0.0), 0.0, path_cap))

	var saved_perks = _saved_value(saved, "perks", [])
	if saved_perks is Array:
		for perk in saved_perks:
			var perk_id = _known_id(perk, BREAKTHROUGH_PERKS.keys())
			if perk_id != "" and not cult.perks.has(perk_id):
				cult.perks.append(perk_id)
	return cult


static func _saved_value(data: Dictionary, field: String, fallback):
	if data.has(field):
		return data[field]
	return data.get(Keys.generate_hash(field), fallback)


static func _saved_dictionary(data: Dictionary, field: String) -> Dictionary:
	var value = _saved_value(data, field, {})
	return value if value is Dictionary else {}


static func _saved_number(data: Dictionary, field: String, fallback: float) -> float:
	var value = _saved_value(data, field, fallback)
	if value is String and value.is_valid_float():
		value = float(value)
	if typeof(value) != TYPE_INT and typeof(value) != TYPE_REAL:
		return fallback
	var number = float(value)
	return fallback if is_nan(number) or is_inf(number) else number


static func _saved_bool(data: Dictionary, field: String, fallback: bool) -> bool:
	var value = _saved_value(data, field, fallback)
	if typeof(value) == TYPE_BOOL:
		return value
	if typeof(value) == TYPE_INT or typeof(value) == TYPE_REAL:
		if value == 1 or value == 0:
			return value == 1
	if value is String:
		match value.to_lower():
			"true", "1": return true
			"false", "0": return false
	return fallback


static func _known_id(value, ids: Array) -> String:
	if typeof(value) == TYPE_STRING and ids.has(value):
		return value
	if typeof(value) == TYPE_INT:
		for item in ids:
			if value == Keys.generate_hash(item):
				return item
	return ""


static func is_weapon_rank5(weapon_or_data, player_index: int = -1) -> bool:
	if weapon_or_data is WeaponData:
		return REFINEMENT.is_weapon_data_rank5(weapon_or_data)
	if not weapon_or_data is Weapon:
		return false
	var owner_index = weapon_or_data.player_index if player_index < 0 else player_index
	var slot = weapon_or_data.weapon_pos
	if slot >= 0 and owner_index >= 0 and owner_index < RunData.players_data.size():
		var weapons = RunData.get_player_weapons_ref(owner_index)
		if slot < weapons.size() and weapons[slot] is WeaponData:
			if weapons[slot].weapon_id == weapon_or_data.weapon_id and REFINEMENT.is_weapon_data_rank5(weapons[slot]):
				return true
	# The native player copies the effects onto the combat instance on spawn.
	return REFINEMENT.is_weapon_data_rank5(weapon_or_data)


static func get_weapon_gu_rank(weapon_or_data, player_index: int = -1) -> int:
	if is_weapon_rank5(weapon_or_data, player_index):
		return 5
	if not (weapon_or_data is WeaponData or weapon_or_data is Weapon):
		return 1
	return int(clamp(int(weapon_or_data.tier) + 1, 1, 4))


static func compute_purity(zhuanshu: int, jieduan: int, temp_bonus: int = 0) -> float:
	var eff_z = clamp(float(zhuanshu), 1.0, 5.0)
	var eff_j = clamp(float(jieduan + temp_bonus), 1.0, 5.0)
	return pow(2.0, eff_j + eff_z * 4.0) * eff_z * 3.0 / 96.0


static func compute_xiulian_target(zhuanshu: int, jieduan: int) -> float:
	return float(round((240.0 + 100.0 * float(jieduan)) * pow(1.65, float(max(0, zhuanshu - 1)))))


static func compute_weapon_cooldown_seconds(cooldown_value: float) -> float:
	var seconds = cooldown_value if cooldown_value <= 8.0 else cooldown_value / 60.0
	return float(clamp(seconds, 0.25, 3.0))


static func compute_weapon_base_cost(gu_rank: int, cooldown_value: float) -> float:
	return 96.0 * compute_weapon_cooldown_seconds(cooldown_value)


static func compute_weapon_essence_cost(cult: Dictionary, gu_rank: int, cooldown_value: float, path: String = "") -> float:
	var clamped_gu_rank = int(clamp(gu_rank, 1, 5))
	var gu_purity = compute_purity(clamped_gu_rank, 1, 0)
	var player_purity = compute_purity(int(cult.get("zhuanshu", 1)), int(cult.get("jieduan", 1)), int(cult.get("temp_jieduan_bonus", 0)))
	var base = compute_weapon_base_cost(clamped_gu_rank, cooldown_value)
	var prof_save = float(get_path_proficiency_info(cult, path).cost_save) if path != "" else 0.0
	var perk_factor = 0.80 if cult.get("perks", []).has("ningyuan") else 1.0
	var raw = (base * gu_purity / max(0.01, player_purity)) * (1.0 - prof_save) * perk_factor
	var cap = max(0.5, float(cult.get("zuida_zhenyuan", 0.0)) * 0.50)
	return float(clamp(raw, 0.5, cap))

static func grade_from_kongqiao(kongqiao: int) -> String:
	match kongqiao:
		3: return "extreme"
		2: return "jia"
		1, 4: return "yi"
		5, 6, 7: return "bing"
		8, 9, 10: return "ding"
	return ""


static func refresh_aptitude_grade(cult: Dictionary) -> void:
	if cult.legacy:
		return
	var capacity = float(cult.zuida_zhenyuan)
	var apt = 0
	if capacity >= 1000.0:
		apt = 3
	elif capacity >= 800.0:
		apt = 2
	elif capacity >= 600.0:
		apt = 1
	elif capacity >= 400.0:
		apt = 5
	elif capacity >= 200.0:
		apt = 8
	var grade = grade_from_kongqiao(apt)
	# Preserve the opening roll when the capacity remains in the same grade.
	if grade_from_kongqiao(int(cult.kongqiao)) != grade:
		cult.kongqiao = apt
	cult.grade = grade


static func awaken_random(state: Dictionary, paths: Array, forced_kongqiao: int = 0, forced_tizhi: int = 0) -> Dictionary:
	if not state.get("cultivation") is Dictionary:
		state.cultivation = new_cultivation(paths)
	var cult = state.cultivation
	if cult.awakened:
		return cult

	cult.kongqiao = forced_kongqiao if forced_kongqiao >= 1 and forced_kongqiao <= 10 else (randi() % 10) + 1
	cult.grade = grade_from_kongqiao(cult.kongqiao)
	var capacity_by_grade = {"extreme": 1000.0, "jia": 800.0, "yi": 600.0, "bing": 400.0, "ding": 200.0}
	cult.zuida_zhenyuan = capacity_by_grade[cult.grade]
	if cult.grade == "extreme":
		cult.tizhi_id = forced_tizhi if EXTREME_BODIES.has(forced_tizhi) else (randi() % 10) + 1
		cult.tizhi_path = EXTREME_BODIES[cult.tizhi_id].path
		var path = cult.tizhi_path
		if paths.has(path):
			var marks = state.get("marks", {})
			marks[path] = int(marks.get(path, 0)) + EXTREME_STARTING_MARKS
			state.marks = marks
			var breakthroughs = state.get("breakthroughs", {})
			var crossed = breakthroughs.get(path, [])
			for threshold in [25, 50, 75, 100]:
				if marks[path] >= threshold and not crossed.has(threshold):
					crossed.append(threshold)
			breakthroughs[path] = crossed
			state.breakthroughs = breakthroughs
			cult.proficiency[path] = EXTREME_STARTING_PROFICIENCY
			cult.main_path = path
	else:
		cult.zuida_zhenyuan += float((randi() % 20) * 10)

	cult.awakened = true
	cult.zhuanshu = 1
	cult.jieduan = 1
	cult.zhenyuan = cult.zuida_zhenyuan
	cult.xiulian_current = 0.0
	cult.xiulian_target = compute_xiulian_target(1, 1)
	return cult


static func get_essence_color_name(zhuanshu: int, jieduan: int, english: bool = false) -> String:
	var names = ESSENCE_STAGE_NAMES_EN if english else ESSENCE_STAGE_NAMES
	if not names.has(zhuanshu):
		return ""
	return names[zhuanshu][int(clamp(jieduan, 0, 4))]


static func get_essence_color(zhuanshu: int, jieduan: int) -> Color:
	if not ESSENCE_STAGE_COLORS.has(zhuanshu):
		return ZHUAN_COLORS[0]
	return ESSENCE_STAGE_COLORS[zhuanshu][int(clamp(jieduan, 0, 4))]


static func get_proficiency_cap(cult: Dictionary) -> float:
	var rank = int(clamp(int(cult.get("zhuanshu", 1)), 1, 5))
	if rank == 5 and (cult.get("grade", "") == "extreme" or int(cult.get("jieduan", 1)) >= 4):
		return 5000.0
	return PROFICIENCY_CAPS[rank - 1]


static func get_proficiency_stage_index(val: float) -> int:
	for index in range(PROFICIENCY_STAGES.size() - 1, 0, -1):
		if val >= float(PROFICIENCY_STAGES[index].threshold):
			return index
	return 0


static func get_proficiency_stage(val: float) -> Dictionary:
	return PROFICIENCY_STAGES[get_proficiency_stage_index(val)].duplicate()


static func get_path_proficiency_info(cult: Dictionary, path: String) -> Dictionary:
	var proficiency = cult.get("proficiency", {})
	var value = float(proficiency.get(path, 0.0))
	var stage_index = get_proficiency_stage_index(value)
	var info = PROFICIENCY_STAGES[stage_index].duplicate()
	info.path = path
	info.value = value
	info.stage_index = stage_index
	info.cap = get_proficiency_cap(cult)
	return info


static func add_proficiency(cult: Dictionary, path: String, amount: float, allow_auto_main: bool = true) -> float:
	var proficiency = cult.get("proficiency", {})
	if amount <= 0.0 or is_nan(amount) or is_inf(amount) or not proficiency.has(path):
		return 0.0
	var previous = float(proficiency[path])
	var updated = float(max(previous, min(get_proficiency_cap(cult), previous + amount)))
	proficiency[path] = updated
	if not allow_auto_main or bool(cult.get("main_path_locked", false)):
		return updated - previous
	var main_path = str(cult.get("main_path", ""))
	if updated > 0.0 and (main_path == "" or updated > float(proficiency.get(main_path, 0.0))):
		for other_path in proficiency:
			if float(proficiency[other_path]) > updated:
				return updated - previous
		cult.main_path = path
	return updated - previous


static func sync_auto_main_path(cult: Dictionary) -> String:
	var proficiency = cult.get("proficiency", {})
	var main_path = str(cult.get("main_path", ""))
	var highest = float(proficiency.get(main_path, 0.0))
	for path in proficiency:
		var value = float(proficiency[path])
		if value > 0.0 and value > highest:
			highest = value
			main_path = path
	cult.main_path = main_path
	return main_path


static func add_xiulian(cult: Dictionary, amount: float) -> Dictionary:
	var upgrades = 0
	if amount <= 0.0 or is_nan(amount) or is_inf(amount):
		return {"jieduan_ups": upgrades}
	cult.xiulian_current += amount
	while cult.jieduan < 4 and cult.xiulian_current >= cult.xiulian_target:
		var overflow_fraction = (cult.xiulian_current - cult.xiulian_target) / cult.xiulian_target
		cult.jieduan += 1
		upgrades += 1
		cult.xiulian_target = compute_xiulian_target(cult.zhuanshu, cult.jieduan)
		cult.xiulian_current = overflow_fraction * cult.xiulian_target
	cult.xiulian_current = float(min(cult.xiulian_current, cult.xiulian_target))
	return {"jieduan_ups": upgrades}


static func compute_breakthrough_chance(cult: Dictionary, luck_stat: int = 0) -> float:
	var z = float(cult.zhuanshu)
	var chance = 0.92 - 0.08 * z - 0.025 * z * z + (float(cult.zuida_zhenyuan) / 1000.0) * 0.22
	chance += float(luck_stat) * 0.003 + float(cult.pity) + float(cult.stabilize_bonus)
	return float(clamp(chance, 0.35, 1.0))


static func attempt_rank_breakthrough(cult: Dictionary, luck_stat: int = 0, forced_roll: float = -1.0) -> Dictionary:
	var chance = compute_breakthrough_chance(cult, luck_stat)
	var result = {"attempted": false, "success": false, "chance": chance, "dao_marks": 0, "main_path": "", "choose_perk": false}
	if cult.zhuanshu >= 5 or cult.jieduan < 4 or cult.xiulian_current < cult.xiulian_target - 0.01:
		return result
	var roll = randf() if forced_roll < 0.0 else float(clamp(forced_roll, 0.0, 1.0))
	result.attempted = true
	result.roll = roll
	cult.stabilize_bonus = 0.0
	if chance >= 1.0 or roll < chance:
		cult.zhuanshu += 1
		cult.jieduan = 1
		cult.xiulian_current = 0.0
		cult.xiulian_target = compute_xiulian_target(cult.zhuanshu, 1)
		cult.pity = 0.0
		cult.yali = 0.0
		result.success = true
		result.dao_marks = 25
		result.main_path = cult.main_path
		result.choose_perk = true
	else:
		cult.xiulian_current = cult.xiulian_target * 0.60
		cult.pity += 0.25
		if cult.grade == "extreme":
			cult.yali += 10.0
	return result


static func apply_liquor_worm(cult: Dictionary, bonus: int = 1) -> bool:
	var previous = int(cult.temp_jieduan_bonus)
	cult.temp_jieduan_bonus = int(max(previous, bonus))
	return cult.temp_jieduan_bonus > previous


static func apply_relic_gu(cult: Dictionary, target_rank: int) -> Dictionary:
	if target_rank < 1 or target_rank > 5 or cult.zhuanshu != target_rank or cult.jieduan >= 4:
		return {"success": false, "jieduan_ups": 0}
	cult.jieduan += 1
	cult.xiulian_current = 0.0
	cult.xiulian_target = compute_xiulian_target(cult.zhuanshu, cult.jieduan)
	return {"success": true, "jieduan_ups": 1}


static func get_equipped_liquor_worm_item(player_index: int):
	if player_index < 0 or player_index == RunData.DUMMY_PLAYER_INDEX or player_index >= RunData.players_data.size():
		return null
	var items = RunData.get_player_items_ref(player_index)
	if not items is Array:
		return null
	var best = null
	var best_rank = 0
	for item in items:
		if item == null or not item is ItemData:
			continue
		var rank = LIQUOR_ITEM_IDS.find(item.my_id) + 1
		if rank > best_rank:
			best = item
			best_rank = rank
	return best

static func get_equipped_liquor_worm_rank(player_index: int) -> int:
	var item = get_equipped_liquor_worm_item(player_index)
	return LIQUOR_ITEM_IDS.find(item.my_id) + 1 if item != null else 0

static func get_liquor_regen_multiplier(player_index: int) -> float:
	return 1.0 + LIQUOR_REGEN_BONUSES[get_equipped_liquor_worm_rank(player_index)]

static func sync_liquor_worm_bonus(player_index: int, cult: Dictionary) -> int:
	var item_rank = get_equipped_liquor_worm_rank(player_index)
	cult.temp_jieduan_bonus = 1 if item_rank > 0 and int(cult.get("zhuanshu", 1)) <= item_rank else 0
	return int(cult.temp_jieduan_bonus)
