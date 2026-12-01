extends "res://weapons/weapon.gd"

const FANG_STATE = preload("res://mods-unpacked/Local-Starter/systems/fang_yuan_state.gd")
const CAST = preload("res://mods-unpacked/Local-Starter/paths/water/dragon_cast.gd")


func init_stats(at_wave_begin: bool = true) -> void:
	.init_stats(at_wave_begin)
	FANG_STATE.apply_weapon_dao_scaling(self)


func is_manual_aim() -> bool:
	return false


func _find_target(battle):
	var origin = _parent.global_position + CAST.TORSO_OFFSET
	var best = null
	var best_dist = INF
	var max_range = float(current_stats.max_range)
	for enemy in battle._entity_spawner.get_all_enemies(false):
		if not CAST.eligible(enemy):
			continue
		var effective_dist = max(0.0, enemy.global_position.distance_to(origin) - CAST.enemy_radius(enemy))
		if effective_dist <= max_range and effective_dist < best_dist:
			best_dist = effective_dist
			best = enemy
	return best


func should_shoot() -> bool:
	if _is_shooting or _current_cooldown > 0 or not is_instance_valid(_parent) or _parent.dead or _parent.cleaning_up:
		return false
	if _parent._current_movement != Vector2.ZERO and not RunData.get_player_effect(Keys.can_attack_while_moving_hash, player_index):
		return false
	var battle = Utils.get_scene_node()
	if not (battle is Main) or battle._cleaning_up or not is_instance_valid(battle._entity_spawner):
		return false
	return is_instance_valid(_find_target(battle))


func shoot() -> void:
	var battle = Utils.get_scene_node()
	if not (battle is Main) or battle._cleaning_up or get_tree().paused or not is_instance_valid(_parent) or _parent.dead or _parent.cleaning_up or not is_instance_valid(battle._entity_spawner):
		_is_shooting = false
		return
	var target = _find_target(battle)
	if not is_instance_valid(target):
		_is_shooting = false
		return
	var aim = (target.global_position - (_parent.global_position + CAST.TORSO_OFFSET)).angle()
	rotation = aim
	update_knockback()
	if current_stats.shooting_sounds.size() > 0:
		SoundManager.play(Utils.get_rand_element(current_stats.shooting_sounds), current_stats.sound_db_mod, 0.2)
	var cast = CAST.new()
	battle.add_child(cast)
	cast.setup(battle, _parent, self, aim)
	_nb_shots_taken += 1
	_current_cooldown = get_next_cooldown()
	_is_shooting = false
