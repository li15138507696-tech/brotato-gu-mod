extends Reference

const CULTIVATION = preload("res://mods-unpacked/Local-Starter/systems/cultivation/state.gd")
const LOCALIZATION = preload("res://mods-unpacked/Local-Starter/systems/fang_yuan_localization.gd")
const CHOICE_UI = preload("res://mods-unpacked/Local-Starter/systems/fang_yuan_choice_ui.gd")
const PENDING_KEY = "pending_breakthrough_perks"


static func open_awakening_dialog(scene: Node, player_index: int, state: Dictionary, target_node: Object, callback: String) -> CanvasLayer:
	var cult = state.cultivation
	var heading = TranslationServer.translate("开窍大典 · %s") % LOCALIZATION.aptitude_name(cult.grade)
	var details = TranslationServer.translate("一转青铜真元上限 %.0f / 1000") % cult.zuida_zhenyuan
	if cult.grade == "extreme":
		heading = TranslationServer.translate("开窍大典 · 十绝觉醒")
		var body = CULTIVATION.EXTREME_BODIES.get(cult.tizhi_id, {})
		var body_name = body.get("name_en" if LOCALIZATION.is_english() else "name", "")
		details = "%s\n%s\n%s\n%s" % [
			body_name, TranslationServer.translate("一转青铜真元上限 1000（十成满盈）"),
			TranslationServer.translate("先天赐予%s道痕 +120、熟练度 +120（准大师）。") % LOCALIZATION.path_name(cult.tizhi_path, LOCALIZATION.is_english()),
			TranslationServer.translate("每波空窍压力 +8，尽快大破转可清零压力。")]
	else:
		var traits = {
			"jia": "真元海丰盈，可连续催蛊，破转亦较容易。",
			"yi": "真元海充足，兼顾催蛊频率与破转成功率。",
			"bing": "真元储量有限，持续催蛊时宜留意消耗。",
			"ding": "真元海较浅，可用碎石补元，稳壁辅助破转。"
		}
		details += "\n" + TranslationServer.translate(traits.get(cult.grade, ""))
	var cards = [{"id": "confirm", "title": "踏入仙途", "description": "催蛊消耗真元，战斗中按 R 碎石补元。进入商店后积蓄修为、冲壁破转。"}]
	return _open(scene, "FangYuanAwakeningDialog", player_index, heading, details, cards, target_node, callback)


static func roll_perk_choices(cult: Dictionary) -> Array:
	var available = []
	for perk_id in CULTIVATION.BREAKTHROUGH_PERKS:
		if not cult.perks.has(perk_id):
			available.append(perk_id)
	available.shuffle()
	while available.size() > 3:
		available.pop_back()
	return available


static func pending_choices(player_index: int, cult: Dictionary) -> Array:
	var offered = RunData.get_player_effects(player_index).get(Keys.generate_hash(PENDING_KEY), [])
	var available = []
	if offered is Array:
		for saved_id in offered:
			var perk_id = CULTIVATION._known_id(saved_id, CULTIVATION.BREAKTHROUGH_PERKS.keys())
			if perk_id != "" and not cult.perks.has(perk_id) and not available.has(perk_id):
				available.append(perk_id)
	return available


static func open_breakthrough_perk_dialog(scene: Node, player_index: int, cult: Dictionary, target_node: Object, callback: String, force_choices: Array = []) -> CanvasLayer:
	var cards = []
	var offered = roll_perk_choices(cult) if force_choices.empty() else force_choices
	var english = LOCALIZATION.is_english()
	var shown = []
	for perk_id in offered:
		if cards.size() == 3:
			break
		if not CULTIVATION.BREAKTHROUGH_PERKS.has(perk_id) or cult.perks.has(perk_id) or shown.has(perk_id):
			continue
		shown.append(perk_id)
		var perk = CULTIVATION.BREAKTHROUGH_PERKS[perk_id]
		cards.append({"id": perk_id, "title": perk.title_en if english else perk.title, "description": perk.description_en if english else perk.description})
	if cards.empty():
		cards.append({"id": "close", "title": "继续修行", "description": "已习得所有真元妙法。"})
	var heading = TranslationServer.translate("破境悟道 · 第%d转悟得真元妙法") % cult.zhuanshu
	return _open(scene, "FangYuanBreakthroughPerkDialog", player_index, heading, "", cards, target_node, callback)


static func _open(scene: Node, dialog_id: String, player_index: int, heading: String, details: String, cards: Array, target_node: Object, callback: String) -> CanvasLayer:
	var dialog = CHOICE_UI.new()
	dialog.name = dialog_id
	if RunData.players_data.size() > 1:
		heading = (TranslationServer.translate("玩家 %d") % (player_index + 1)) + " · " + heading
	dialog.configure(heading, details, cards, true)
	dialog.connect("choice_selected", target_node, callback)
	scene.add_child(dialog)
	return dialog
