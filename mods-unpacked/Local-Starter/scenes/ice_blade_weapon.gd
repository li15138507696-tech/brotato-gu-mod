extends "res://weapons/weapon.gd"

const STORM_SCENE = preload("res://mods-unpacked/Local-Starter/scenes/ice_storm.tscn")
const FANG_STATE = preload("res://mods-unpacked/Local-Starter/systems/fang_yuan_state.gd")


func init_stats(at_wave_begin: bool = true) -> void:
	.init_stats(at_wave_begin)
	FANG_STATE.apply_weapon_dao_scaling(self)


func shoot() -> void:
	var storm = STORM_SCENE.instance()
	var state = FANG_STATE.get_state(player_index)
	var range_multiplier = 1.0 + int(state.range_percent) / 100.0 if not state.empty() else 1.0
	var ice_marks = FANG_STATE.get_marks(player_index, "ice")
	var extra_blade = 1 if ice_marks >= 50 else 0
	storm.configure(_parent, self, player_index, current_stats.damage, 3 + tier + extra_blade, (125.0 + tier * 12.0) * range_multiplier * float(current_stats.max_range) / max(1.0, float(stats.max_range)))
	Utils.get_scene_node().add_child(storm)
	_nb_shots_taken += 1
	_current_cooldown = get_next_cooldown()
	_is_shooting = false
