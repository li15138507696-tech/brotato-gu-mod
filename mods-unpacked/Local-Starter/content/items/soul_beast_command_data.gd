extends "res://items/global/item_data.gd"

const PATH_LABEL = preload("res://mods-unpacked/Local-Starter/systems/gu_master/equipment_path_label.gd")
const DESCRIPTION = preload("res://mods-unpacked/Local-Starter/content/items/soul_beast_description.tres")


func get_effects_text(_player_index: int) -> String:
	return PATH_LABEL.for_item(my_id, tr(DESCRIPTION.text_key))
