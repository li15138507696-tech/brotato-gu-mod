extends "res://items/global/item_data.gd"

const COMBO=preload("res://mods-unpacked/Local-Starter/sword/combo.gd")
const CHECKER=preload("res://mods-unpacked/Local-Starter/systems/killer_moves/combination_checker.gd")

func get_effects_text(player_index: int) -> String:
    var effect="远程伤害 +2。" if my_id==COMBO.SHARP else "剑蛊回剑速度 +20%。"
    var checker=CHECKER.new()
    var active=checker.match_recipe(COMBO.recipe(),checker.inventory(player_index)).complete
    var status="已激活" if active else "未集齐"
    return effect+"\n万剑归宗："+status+"。三轮完整归剑后，召出普通剑数三倍的扇形剑阵，集剑后齐射；去程总伤害约为普通一轮的1.5倍。"
