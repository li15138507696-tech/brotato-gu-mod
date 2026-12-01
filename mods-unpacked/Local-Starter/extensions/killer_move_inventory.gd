extends "res://singletons/run_data.gd"

signal ri_gu_equipment_changed(player_index)
signal ri_killer_run_reset

func add_weapon(weapon: WeaponData, player_index: int, is_selection: bool = false) -> WeaponData:
	var result = .add_weapon(weapon, player_index, is_selection)
	emit_signal("ri_gu_equipment_changed", player_index)
	return result

func after_weapon_removed(weapon: WeaponData, player_index: int) -> void:
	.after_weapon_removed(weapon, player_index)
	emit_signal("ri_gu_equipment_changed", player_index)

func remove_all_weapons(player_index: int) -> void:
	.remove_all_weapons(player_index)
	emit_signal("ri_gu_equipment_changed", player_index)

func add_item(item: ItemData, player_index: int, is_selection: bool = false) -> void:
	.add_item(item, player_index, is_selection)
	emit_signal("ri_gu_equipment_changed", player_index)

func remove_item(item: ItemData, player_index: int, by_id: bool = false, apply_replacement: bool = true) -> void:
	.remove_item(item, player_index, by_id, apply_replacement)
	emit_signal("ri_gu_equipment_changed", player_index)

func reset(restart: bool = false) -> void:
	.reset(restart)
	emit_signal("ri_killer_run_reset")
