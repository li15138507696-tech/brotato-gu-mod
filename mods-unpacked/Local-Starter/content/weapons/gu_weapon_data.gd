extends "res://items/global/weapon_data.gd"

export(String) var ability_text = ""


func get_effects_text(player_index: int, with_tracking_text: bool = true) -> String:
	var base_text = .get_effects_text(player_index, with_tracking_text)
	if ability_text == "":
		return base_text
	return base_text + ("\n" if base_text != "" else "") + ability_text
