extends "res://items/global/item_data.gd"

const COMBO = preload("res://mods-unpacked/Local-Starter/paths/sword/combo.gd")
const PATH_LABEL = preload("res://mods-unpacked/Local-Starter/systems/gu_master/equipment_path_label.gd")

func get_effects_text(player_index: int) -> String:
    var effect = "远程伤害 +2。" if my_id == COMBO.SHARP else "剑蛊回剑速度 +20%。"
    if player_index < 0 or player_index >= RunData.players_data.size():
        return PATH_LABEL.for_item(my_id, effect + "\n集齐剑蛊、砺锋蛊和归鞘蛊可触发万剑归宗。")
    var has_sword = false
    for weapon in RunData.players_data[player_index].weapons:
        if weapon.weapon_id == "weapon_ri_sword_gu":
            has_sword = true
            break
    var status = "已激活" if has_sword and COMBO.complete(player_index) else "未集齐"
    return PATH_LABEL.for_item(my_id, effect + "\n万剑归宗：" + status + "。剑蛊每三轮完整归剑后自动发出剑阵，去程总伤害为普通一轮的1.5倍。")

