extends "res://weapons/weapon.gd"

const FANG_STATE = preload("res://mods-unpacked/Local-Starter/systems/fang_yuan_state.gd")
const POISON = preload("res://mods-unpacked/Local-Starter/paths/poison/poison.gd")
var poison_runtime

func init_stats(at_wave_begin: bool = true) -> void:
	.init_stats(at_wave_begin)
	FANG_STATE.apply_weapon_dao_scaling(self)


func shoot() -> void:
	var scene = Utils.get_scene_node()
	if scene is Main and not scene._cleaning_up and is_instance_valid(scene._entity_spawner) and is_instance_valid(_parent) and not _parent.dead and not _parent.cleaning_up:
		var target = null
		var nearest = float(current_stats.max_range)
		for enemy in scene._entity_spawner.get_all_enemies(false):
			if not POISON.eligible(enemy):
				continue
			var distance = enemy.global_position.distance_to(_parent.global_position)
			if distance < nearest:
				nearest = distance
				target = enemy
		if is_instance_valid(target):
			if not is_instance_valid(poison_runtime) or poison_runtime.is_queued_for_deletion():
				poison_runtime = POISON.new()
				add_child(poison_runtime)
				poison_runtime.setup(scene, self, _parent)
			poison_runtime.apply_hit(target)
			_nb_shots_taken += 1
	_current_cooldown = get_next_cooldown()
	_is_shooting = false
