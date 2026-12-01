extends "res://weapons/weapon.gd"

const ATTACK = preload("res://mods-unpacked/Local-Starter/scenes/fire_snake_attack.gd")
const TARGETS = preload("res://mods-unpacked/Local-Starter/systems/killer_moves/executor.gd")
const FANG_STATE = preload("res://mods-unpacked/Local-Starter/systems/fang_yuan_state.gd")
var _cast_counter = 0

func init_stats(at_wave_begin: bool = true) -> void:
	.init_stats(at_wave_begin)
	FANG_STATE.apply_weapon_dao_scaling(self)


func shoot() -> void:
	var scene = Utils.get_scene_node()
	if scene is Main and not scene._cleaning_up and is_instance_valid(scene._entity_spawner) and is_instance_valid(_parent):
		var finder = TARGETS.new()
		var target = finder.target_for(scene, _parent.global_position, current_stats.max_range, false, true)
		if is_instance_valid(target):
			var origin = _parent.global_position
			var destination = target.global_position
			_cast_counter += 1
			_spawn_snake(scene, origin, destination, current_stats.damage)
			_nb_shots_taken += 1
			if FANG_STATE.get_marks(player_index, "flame") >= 75 and _cast_counter % 2 == 0:
				var fork_damage = int(max(1, round(current_stats.damage * 0.75)))
				for offset in [-0.24, 0.24]:
					_spawn_snake(scene, origin, origin + (destination - origin).rotated(offset), fork_damage)
	_current_cooldown = get_next_cooldown()
	_is_shooting = false

func _spawn_snake(scene: Main, origin: Vector2, destination: Vector2, damage: int) -> void:
	var attack = ATTACK.new()
	attack.configure(origin, destination, damage, current_stats.max_range, self, player_index)
	scene.add_child(attack)
