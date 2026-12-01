extends "res://weapons/weapon.gd"

const FANG_STATE = preload("res://mods-unpacked/Local-Starter/systems/fang_yuan_state.gd")
const TARGETS = preload("res://mods-unpacked/Local-Starter/paths/water/dragon_cast.gd")
const VOLLEY = preload("res://mods-unpacked/Local-Starter/paths/wood/flying_leaf_volley.gd")


func init_stats(at_wave_begin: bool = true) -> void:
	.init_stats(at_wave_begin)
	FANG_STATE.apply_weapon_dao_scaling(self)


func is_manual_aim() -> bool:
	return false


func should_shoot() -> bool:
	if _is_shooting or _current_cooldown > 0.0 or not _caster_can_attack():
		return false
	var battle = get_tree().current_scene
	return _battle_is_active(battle) and is_instance_valid(_find_target(battle))


func shoot() -> void:
	_is_shooting = false
	var battle = get_tree().current_scene
	if not _caster_can_attack() or not _battle_is_active(battle):
		return
	var target = _find_target(battle)
	if not is_instance_valid(target):
		return
	rotation = global_position.direction_to(target.global_position).angle()
	update_knockback()
	var volley = VOLLEY.new()
	volley.name = "FlyingLeafVolley"
	volley.set_meta("ri_flying_leaf_volley", true)
	battle.add_child(volley)
	volley.setup(battle, _parent, self, global_position, rotation)
	if not current_stats.shooting_sounds.empty():
		SoundManager.play(Utils.get_rand_element(current_stats.shooting_sounds), current_stats.sound_db_mod, 0.2)
	_nb_shots_taken += 1
	_current_cooldown = get_next_cooldown()


func _caster_can_attack() -> bool:
	return is_instance_valid(_parent) and not _parent.dead and not _parent.cleaning_up and not get_tree().paused and (
		_parent._current_movement == Vector2.ZERO or RunData.get_player_effect(Keys.can_attack_while_moving_hash, player_index)
	)


func _battle_is_active(battle) -> bool:
	return battle is Main and not battle._cleaning_up and is_instance_valid(battle._entity_spawner)


func _find_target(battle):
	var closest = null
	var distance = INF
	for enemy in battle._entity_spawner.get_all_enemies(false):
		if not TARGETS.eligible(enemy):
			continue
		var center_distance = enemy.global_position.distance_to(global_position)
		if center_distance < distance and center_distance <= current_stats.max_range + TARGETS.enemy_radius(enemy):
			closest = enemy
			distance = center_distance
	return closest
