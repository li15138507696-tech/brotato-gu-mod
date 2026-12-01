extends "res://items/global/item_data.gd"

const COMBO = preload("res://mods-unpacked/Local-Starter/paths/sword/combo.gd")

func get_effects_text(player_index: int) -> String:
    var effect = "远程伤害 +2。" if my_id == COMBO.SHARP else "剑蛊回剑速度 +20%。"
    var has_sword = false
    for weapon in RunData.players_data[player_index].weapons:
        if weapon.weapon_id == "weapon_ri_sword_gu":
            has_sword = true
            break
    var status = "已激活" if has_sword and COMBO.complete(player_index) else "未集齐"
    return effect + "\n万剑归宗：" + status + "。剑蛊每三轮完整归剑后自动发出剑阵，去程总伤害为普通一轮的1.5倍。"

