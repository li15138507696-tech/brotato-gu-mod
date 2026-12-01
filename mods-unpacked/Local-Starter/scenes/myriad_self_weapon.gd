extends "res://weapons/weapon.gd"

const PHANTOM_SCENE = preload("res://mods-unpacked/Local-Starter/scenes/myriad_phantom.tscn")
const MAX_ACTIVE_PHANTOMS = 12
const FANG_STATE = preload("res://mods-unpacked/Local-Starter/systems/fang_yuan_state.gd")

var _active_phantoms = []


func init_stats(at_wave_begin: bool = true) -> void:
	.init_stats(at_wave_begin)
	FANG_STATE.apply_weapon_dao_scaling(self)


func shoot() -> void:
	var scene = Utils.get_scene_node()
	if not scene is Main or not is_instance_valid(scene._entity_spawner):
		_is_shooting = false
		return
	for i in range(_active_phantoms.size() - 1, -1, -1):
		if not is_instance_valid(_active_phantoms[i]) or _active_phantoms[i].is_queued_for_deletion():
			_active_phantoms.remove(i)
	if _active_phantoms.size() >= MAX_ACTIVE_PHANTOMS:
		_current_cooldown = get_next_cooldown()
		_is_shooting = false
		return
	var target = null
	var best_distance = float(current_stats.max_range) * current_stats.max_range
	for enemy in scene._entity_spawner.get_all_enemies(false) + scene._entity_spawner.neutrals:
		if not is_instance_valid(enemy) or enemy.dead or enemy._pending_die or (enemy is Enemy and enemy._is_charmed):
			continue
		var distance = enemy.global_position.distance_squared_to(_parent.global_position)
		if distance < best_distance:
			best_distance = distance
			target = enemy
	var direction = (target.global_position - _parent.global_position).normalized() if target != null else Vector2.RIGHT.rotated(randf() * 2.0 * PI)
	var phantom = PHANTOM_SCENE.instance()
	phantom.configure(target, self, player_index, current_stats.damage, direction * 750.0)
	var strength_marks = FANG_STATE.get_marks(player_index, "strength")
	if strength_marks >= 50:
		phantom.damage = max(1, int(round(phantom.damage * 1.15)))
	if strength_marks >= 75:
		phantom.attack_interval /= 1.15
	phantom.shockwave = strength_marks >= 100
	scene.add_child(phantom)
	phantom.global_position = _parent.global_position + direction * 24.0
	_active_phantoms.append(phantom)
	_nb_shots_taken += 1
	_current_cooldown = get_next_cooldown()
	_is_shooting = false
