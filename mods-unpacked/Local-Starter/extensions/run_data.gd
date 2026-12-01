extends "res://singletons/run_data.gd"

const GU_STATE = preload("res://mods-unpacked/Local-Starter/systems/gu_master/state.gd")


func combine_weapon(weapon_data: WeaponData, other_weapon, player_index: int) -> WeaponData:
	var result = .combine_weapon(weapon_data, other_weapon, player_index)
	if result == null or not GU_STATE.is_gu_master(player_index) or GU_STATE.get_marks(player_index, "refinement") < 50:
		return result
	# The base helper dereferences the current scene before returning it.
	var scene = Utils.get_scene_node() if Utils.is_inside_tree() and is_instance_valid(Utils.get_tree().current_scene) else null
	if scene is BaseShop:
		add_gold(15, player_index)
		ModLoaderLog.info("Refinement combine refund: +15 materials for player %d" % player_index, "Local-Starter")
	else:
		var ref = GU_STATE.get_state(player_index).cultivation.refinement
		ref.pending_combine_refund = int(ref.get("pending_combine_refund", 0)) + 15
	return result
