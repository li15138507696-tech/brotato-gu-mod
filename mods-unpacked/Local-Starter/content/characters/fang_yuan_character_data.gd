extends "res://items/characters/character_data.gd"

const GU_STATE = preload("res://mods-unpacked/Local-Starter/systems/gu_master/state.gd")
const CULTIVATION = preload("res://mods-unpacked/Local-Starter/systems/cultivation/state.gd")
const LOCALIZATION = preload("res://mods-unpacked/Local-Starter/systems/fang_yuan_localization.gd")
const RANK5_REFINEMENTS_KEY = "ri_rank5_refinement_count"


func deserialize_and_merge(serialized: Dictionary) -> void:
	.deserialize_and_merge(serialized)
	tracking_text = "ri_fang_yuan_status"


func _get_tracking_text(player_index: int) -> String:
	if player_index == RunData.DUMMY_PLAYER_INDEX:
		return ""
	var state = GU_STATE.get_status_snapshot(player_index)
	if state.empty():
		return ""
	var lines = cultivation_lines(state.cultivation)
	lines.append_array(proficiency_lines(state.cultivation))
	lines.append_array(refinement_lines(state.cultivation))
	lines.append_array(dao_lines(state))
	return "\n" + PoolStringArray(lines).join("\n")


static func cultivation_lines(cult: Dictionary) -> Array:
	if cult.legacy:
		return [TranslationServer.translate("传承模式 · 保留旧档道痕及其倍率。")]
	if not cult.awakened:
		return [TranslationServer.translate("尚未开窍")]
	var english = LOCALIZATION.is_english()
	var aptitude = LOCALIZATION.aptitude_name(cult.grade)
	if cult.grade == "extreme":
		var body = CULTIVATION.EXTREME_BODIES.get(cult.tizhi_id, {})
		if not body.empty():
			aptitude += " · " + body["name_en" if english else "name"]
		aptitude += " · " + (TranslationServer.translate("空窍压力 %.0f") % cult.yali)
	var ranks = CULTIVATION.ZHUAN_NAMES_EN if english else CULTIVATION.ZHUAN_NAMES
	var stages = CULTIVATION.JIEDUAN_NAMES_EN if english else CULTIVATION.JIEDUAN_NAMES
	var essence_name = CULTIVATION.get_essence_color_name(cult.zhuanshu, cult.jieduan, english)
	var purity = CULTIVATION.compute_purity(cult.zhuanshu, cult.jieduan, cult.temp_jieduan_bonus)
	var perk_names = []
	for perk_id in cult.perks:
		var perk = CULTIVATION.BREAKTHROUGH_PERKS[perk_id]
		perk_names.append(perk.title_en if english else perk.title)
	var none = TranslationServer.translate("无")
	return [
		TranslationServer.translate("资质 · %s") % aptitude,
		TranslationServer.translate("%s · %s · %s真元") % [ranks[cult.zhuanshu], stages[cult.jieduan], essence_name],
		TranslationServer.translate("真元 %.0f / %.0f · 精纯度 ×%.2f") % [cult.zhenyuan, cult.zuida_zhenyuan, purity],
		TranslationServer.translate("破境悟道 · %s") % (none if perk_names.empty() else PoolStringArray(perk_names).join(" / "))]


static func proficiency_lines(cult: Dictionary, show_all: bool = false) -> Array:
	if not show_all and (cult.legacy or not cult.awakened):
		return []
	var english = LOCALIZATION.is_english()
	var main_path = str(cult.get("main_path", ""))
	var lines = [TranslationServer.translate("主修流派 · %s") % _main_path_name(cult),
		TranslationServer.translate("当前转数熟练度上限 %.0f") % CULTIVATION.get_proficiency_cap(cult)]
	var hidden = 0
	for path_id in GU_STATE.PATHS:
		var info = CULTIVATION.get_path_proficiency_info(cult, path_id)
		if info.value <= 0.0 and path_id != main_path:
			hidden += 1
			continue
		var stage = info.name_en if english else info.name
		lines.append("%s · %.1f · %s" % [LOCALIZATION.path_name(path_id, english), info.value, stage])
		if show_all:
			lines.append(TranslationServer.translate("省元 %.0f%% · 暴击 +%.0f%% · 杀招冷却缩减 %.0f%% · 互斥化解 %.0f%%") % [
				info.cost_save * 100.0, info.crit * 100.0, info.km_cd_save * 100.0, info.mitigation * 100.0])
	if hidden > 0:
		lines.append(TranslationServer.translate("其余 %d 道：未入门") % hidden)
	return lines


static func refinement_lines(cult: Dictionary, show_all: bool = false) -> Array:
	if not show_all and (cult.legacy or not cult.awakened):
		return []
	var ref_data = cult.refinement
	var mats = ref_data.materials
	var info = CULTIVATION.REFINEMENT.get_proficiency_info(ref_data)
	var stage = info.name_en if LOCALIZATION.is_english() else info.name
	return [
		TranslationServer.translate("蛊材：凡材 %d · 灵材 %d · 珍材 %d") % [mats.mortal, mats.spirit, mats.rare],
		TranslationServer.translate("炼道境界 · %.1f · %s（成功 %d / 失败 %d）") % [
			info.value, stage, ref_data.success_count, ref_data.fail_count]
	]


static func rank5_refinement_count(player_index: int) -> int:
	var effects = RunData.get_player_effects(player_index)
	var count_key = Keys.generate_hash(RANK5_REFINEMENTS_KEY)
	if effects.has(count_key):
		return int(effects[count_key])
	var equipped = 0
	for weapon_data in RunData.get_player_weapons_ref(player_index):
		if CULTIVATION.REFINEMENT.is_weapon_data_rank5(weapon_data):
			equipped += 1
	return equipped


static func dao_lines(state: Dictionary, show_details: bool = false, player_index: int = -1) -> Array:
	var english = LOCALIZATION.is_english()
	var cult = state.cultivation
	var main_path = str(cult.get("main_path", ""))
	var weights = GU_STATE.get_equipped_path_weights(player_index) if player_index >= 0 else {}
	var daohen_zong = 0
	for path_id in GU_STATE.PATHS:
		daohen_zong += int(state.marks.get(path_id, 0))
	var lines = [TranslationServer.translate("总道痕 %d") % daohen_zong]
	if show_details:
		lines.append(TranslationServer.translate("主修流派 · %s") % _main_path_name(cult))
	var hidden = 0
	for path_id in GU_STATE.PATHS:
		var amount = int(state.marks.get(path_id, 0))
		var info = CULTIVATION.get_path_proficiency_info(cult, path_id)
		if amount <= 0 and info.value <= 0.0 and path_id != main_path and not weights.has(path_id):
			hidden += 1
			continue
		var breakdown = GU_STATE.get_path_multiplier_breakdown(player_index, path_id) if player_index >= 0 else GU_STATE.compute_multiplier_from_marks(state.marks, path_id, info.mitigation, info.gm_boost, GU_STATE.get_path_harmony_info(-1, path_id, state))
		var row = "%s · %d · ×%.2f" % [LOCALIZATION.path_name(path_id, english), breakdown.target_marks, breakdown.multiplier]
		if show_details:
			row += "  " + (TranslationServer.translate("同道 +%.1f%% / 异道互斥 −%.1f%%") % [breakdown.same_bonus * 100.0, breakdown.conflict_penalty * 100.0])
		lines.append(row)
	if hidden > 0:
		lines.append(TranslationServer.translate("其余 %d 道：0 痕") % hidden)
	return lines


static func _main_path_name(cult: Dictionary) -> String:
	if cult.main_path == "":
		return TranslationServer.translate("无")
	return LOCALIZATION.path_name(cult.main_path, LOCALIZATION.is_english())


static func dao_milestone_lines(state: Dictionary, player_index: int = -1) -> Array:
	var english = LOCALIZATION.is_english()
	var marks = state.get("marks", {})
	var main_path = str(state.get("cultivation", {}).get("main_path", ""))
	var weights = GU_STATE.get_equipped_path_weights(player_index) if player_index >= 0 else {}
	var paths = []
	for path in GU_STATE.PATHS:
		if int(marks.get(path, 0)) > 0 or path == main_path or weights.has(path):
			paths.append(path)
	if paths.empty():
		paths = ["sword", "strength"]
	var lines = []
	for path in paths:
		var amount = int(marks.get(path, 0))
		var active = 0
		for threshold in GU_STATE.BREAKTHROUGHS:
			if amount >= threshold:
				active += 1
		lines.append(TranslationServer.translate("【%s · %d 道痕 · 质变 %d/4】") % [LOCALIZATION.path_name(path, english), amount, active])
		for threshold in GU_STATE.BREAKTHROUGHS:
			var status = TranslationServer.translate("[已激活]") if amount >= threshold else TranslationServer.translate("[需 %d]") % (threshold - amount)
			lines.append("%d %s %s" % [threshold, status, GU_STATE.get_breakthrough_text(path, threshold, english)])
	return lines
