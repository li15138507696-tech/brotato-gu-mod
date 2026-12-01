extends "res://items/global/item_data.gd"

const PATH_LABEL = preload("res://mods-unpacked/Local-Starter/systems/gu_master/equipment_path_label.gd")


func get_effects_text(player_index: int) -> String:
	return PATH_LABEL.for_item(my_id, .get_effects_text(player_index))
