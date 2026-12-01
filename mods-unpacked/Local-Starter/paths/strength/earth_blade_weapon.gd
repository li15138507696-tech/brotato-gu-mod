extends "res://weapons/weapon.gd"

const STATE = preload("res://mods-unpacked/Local-Starter/systems/fang_yuan_state.gd")
const TARGETS = preload("res://mods-unpacked/Local-Starter/paths/water/dragon_cast.gd")
const SWING = preload("res://mods-unpacked/Local-Starter/paths/strength/earth_blade_swing.gd")


func init_stats(at_wave_begin: bool = true) -> void:
	.init_stats(at_wave_begin)
	STATE.apply_weapon_dao_scaling(self)


func is_manual_aim() -> bool:
	return false


func should_shoot() -> bool:
	if _is_shooting or _current_cooldown > 0.0 or not _can_swing():
		return false
	return is_instance_valid(_find_target(get_tree().current_scene))


func shoot() -> void:
	if not _can_swing():
		_is_shooting = false
		return
	var battle = get_tree().current_scene
	var target = _find_target(battle)
	if not is_instance_valid(target):
		_is_shooting = false
		return
	var aim = _parent.global_position.direction_to(target.global_position).angle()
	var swing = SWING.new()
	swing.set_meta("ri_earth_blade_windup", true)
	battle.add_child(swing)
	swing.setup(_parent, self, aim, (_nb_shots_taken + 1) % 3 == 0)


func finish_swing() -> void:
	if not current_stats.shooting_sounds.empty():
		SoundManager.play(Utils.get_rand_element(current_stats.shooting_sounds), current_stats.sound_db_mod, 0.2)
	_nb_shots_taken += 1
	_current_cooldown = get_next_cooldown()
	_is_shooting = false


func _can_swing() -> bool:
	if not is_instance_valid(_parent) or _parent.dead or _parent._pending_die or _parent.cleaning_up or get_tree().paused:
		return false
	if _parent._current_movement != Vector2.ZERO and not RunData.get_player_effect(Keys.can_attack_while_moving_hash, player_index):
		return false
	var battle = get_tree().current_scene
	return battle is Main and not battle._cleaning_up and is_instance_valid(battle._entity_spawner)


func _find_target(battle):
	var nearest = null
	var distance = float(current_stats.max_range)
	for enemy in battle._entity_spawner.get_all_enemies(false):
		if not TARGETS.eligible(enemy):
			continue
		var candidate_distance = _parent.global_position.distance_to(enemy.global_position)
		if candidate_distance <= distance:
			nearest = enemy
			distance = candidate_distance
	return nearest
