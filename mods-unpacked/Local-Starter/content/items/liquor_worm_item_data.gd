extends "res://items/global/item_data.gd"

const CULTIVATION = preload("res://mods-unpacked/Local-Starter/systems/cultivation/state.gd")
const GU_STATE = preload("res://mods-unpacked/Local-Starter/systems/gu_master/state.gd")
const PATH_LABEL = preload("res://mods-unpacked/Local-Starter/systems/gu_master/equipment_path_label.gd")
export(int) var liquor_rank = 1

func _get_tracking_text(player_index: int) -> String:
	if player_index != RunData.DUMMY_PLAYER_INDEX and GU_STATE.is_gu_master(player_index):
		var cult = GU_STATE.get_status_snapshot(player_index).get("cultivation", {})
		if cult.get("awakened", false) and not cult.get("legacy", false):
			var rank = int(clamp(liquor_rank, 1, 5))
			var current = int(clamp(int(cult.get("zhuanshu", 1)), 1, 5))
			if current <= rank:
				return "\n[color=#6EE7B7]真元精炼生效：当前小境界视作 +1，真元精纯度翻倍、催蛊耗元减半。[/color]"
			var rank_name = CULTIVATION.ZHUAN_NAMES[current]
			return "\n[color=#FCD34D]当前已达%s，需在炼蛊台升炼酒虫后方可继续精炼。[/color]" % rank_name
	return ""


func get_effects_text(player_index: int) -> String:
	var lore_zh = [
		"",
		"一转食道名蛊，形如蚕宝宝、通体雪白，喜饮美酒而吐清香，可将一转青铜真元精炼提纯一阶。",
		"二转酒虫，由两只酒虫与酸甜苦辣四味烈酒合炼而成，可精炼一至二转赤铁真元。",
		"三转酒虫，聚七种奇香酒气孕育而生，吞吐之间化浊为清，可精炼一至三转白银真元。",
		"四转酒虫，背生九眼如珠、灵性自生，饮酒吐元如泉涌，可精炼一至四转黄金真元。",
		"五转酒虫（同人延伸），酿酒之道臻至极境、化酒为魂，可精炼一至五转紫晶真元，催蛊损耗大减。"
	]
	var rank = int(clamp(liquor_rank, 1, 5))
	var regen_pct = int(CULTIVATION.LIQUOR_REGEN_BONUSES[rank] * 100.0)
	var text = "【%d转食道辅助蛊】精炼 1~%d 转真元 · 真元自然恢复 +%d%% · 过波养育食道熟练度 +8\n%s" % [rank, rank, regen_pct, lore_zh[rank]]
	if player_index != RunData.DUMMY_PLAYER_INDEX and GU_STATE.is_gu_master(player_index):
		var cult = GU_STATE.get_status_snapshot(player_index).get("cultivation", {})
		if cult.get("awakened", false) and not cult.get("legacy", false):
			var current = int(clamp(int(cult.get("zhuanshu", 1)), 1, 5))
			if current <= rank:
				text += "\n[color=#6EE7B7]真元精炼生效：当前小境界视作 +1，真元精纯度翻倍、催蛊耗元减半。[/color]"
			else:
				var rank_name = CULTIVATION.ZHUAN_NAMES[current]
				text += "\n[color=#FCD34D]当前已达%s，需在炼蛊台升炼酒虫后方可继续精炼。[/color]" % rank_name
	return PATH_LABEL.for_item(my_id, text)
