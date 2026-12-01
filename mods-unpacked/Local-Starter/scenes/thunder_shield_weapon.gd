extends "res://weapons/weapon.gd"

const COMBAT = preload("res://mods-unpacked/Local-Starter/scenes/gu_combat.gd")
const DOME_SCENE = preload("res://mods-unpacked/Local-Starter/scenes/thunder_dome.tscn")
const ARC_SCRIPT = preload("res://mods-unpacked/Local-Starter/scenes/thunder_arc.gd")
const FANG_STATE = preload("res://mods-unpacked/Local-Starter/systems/fang_yuan_state.gd")
const SHIELD_SECONDS = [3.0, 3.3, 3.6, 4.0]
const DAMAGE_REDUCTION = [0.25, 0.30, 0.35, 0.40]

var _shield_left = 0.0
var _armor_bonus = 0
var _dome: Node


func _ready() -> void:
	_parent.connect("took_damage", self, "_on_player_took_damage")
	call_deferred("_activate_shield")


func _process(delta: float) -> void:
	._process(delta)
	if _shield_left <= 0.0:
		return
	_shield_left -= delta
	if _shield_left <= 0.0:
		_deactivate_shield()


func init_stats(at_wave_begin: bool = true) -> void:
	.init_stats(at_wave_begin)
	FANG_STATE.apply_weapon_dao_scaling(self)


func shoot() -> void:
	if _activate_shield():
		_nb_shots_taken += 1
	_current_cooldown = get_next_cooldown()
	if FANG_STATE.get_marks(player_index, "lightning") >= 25:
		_current_cooldown = max(1, int(round(_current_cooldown / 1.1)))
	_is_shooting = false


func _activate_shield() -> bool:
	if not is_instance_valid(_parent) or _parent.dead or _parent.cleaning_up:
		return false
	if _shield_left > 0.0:
		_deactivate_shield()
	var tier_index = int(clamp(tier, 0, 3))
	var base_armor = _parent.current_stats.armor
	var desired_coef = RunData.get_armor_coef(base_armor) * (1.0 - DAMAGE_REDUCTION[tier_index])
	var stat_gain = RunData.get_stat_gain(Keys.stat_armor_hash, player_index)
	_armor_bonus = 1
	for bonus in range(1, 101):
		_armor_bonus = bonus
		if RunData.get_armor_coef(int(base_armor + bonus * stat_gain)) <= desired_coef:
			break
	TempStats.add_stat(Keys.stat_armor_hash, _armor_bonus, player_index)
	_parent.update_player_stats()
	_shield_left = SHIELD_SECONDS[tier_index]
	_dome = DOME_SCENE.instance()
	_dome.player = _parent
	_dome.duration = _shield_left
	Utils.get_scene_node().add_child(_dome)
	_current_cooldown = get_next_cooldown()
	return true


func _deactivate_shield() -> void:
	_shield_left = 0.0
	if is_instance_valid(_dome):
		_dome.queue_free()
	if _armor_bonus > 0:
		if is_instance_valid(_parent) and not _parent.dead and not _parent.cleaning_up:
			TempStats.remove_stat(Keys.stat_armor_hash, _armor_bonus, player_index)
			_parent.update_player_stats()
		_armor_bonus = 0


func _exit_tree() -> void:
	if _shield_left > 0.0 and is_instance_valid(_parent) and not _parent.dead and not _parent.cleaning_up:
		_deactivate_shield()


func _on_player_took_damage(_unit, value, _knockback_direction, _is_crit, is_dodge, is_protected, _armor_did_something, args, _hit_type, _is_one_shot) -> void:
	if _shield_left <= 0.0 or value <= 0 or is_dodge or is_protected or not is_instance_valid(_parent) or _parent.cleaning_up:
		return
	var scene = Utils.get_scene_node()
	if not scene is Main or not is_instance_valid(scene._entity_spawner):
		return
	var enemies = scene._entity_spawner.get_all_enemies(false)
	var target = args.from if is_instance_valid(args.from) and args.from is Enemy and not args.from.dead and not args.from._is_charmed else null
	if target == null:
		target = _nearest_enemy(enemies, _parent.global_position, [])
	if target == null:
		return
	var reflected_damage = current_stats.damage
	var incoming_damage = value * 1.5
	if incoming_damage > reflected_damage:
		var reflected_incoming = FANG_STATE.scale_damage(int(round(incoming_damage)), player_index, "lightning")
		reflected_damage = int(max(reflected_damage, reflected_incoming))
	var lightning_marks = FANG_STATE.get_marks(player_index, "lightning")
	_fire_chain(scene, enemies, target, reflected_damage, lightning_marks)
	if lightning_marks >= 100 and randf() < 0.2:
		var extra_target = _nearest_enemy(enemies, _parent.global_position, [])
		if extra_target != null:
			_fire_chain(scene, enemies, extra_target, reflected_damage, lightning_marks)


func _fire_chain(scene: Main, enemies: Array, first_target: Enemy, reflected_damage: int, lightning_marks: int) -> void:
	var target = first_target
	var previous = _parent.global_position
	var used = []
	var chain_count = 1 + tier + (1 if lightning_marks >= 50 else 0)
	for _i in range(chain_count):
		if not is_instance_valid(target) or target.dead or target._pending_die or target._is_charmed:
			break
		var hit_position = target.global_position
		_spawn_arc(scene, previous, hit_position)
		var chain_damage = max(1, int(round(reflected_damage * pow(0.8, used.size()))))
		var crit_chance = current_stats.crit_chance + (0.1 if lightning_marks >= 75 else 0.0)
		if randf() < crit_chance:
			chain_damage = max(1, int(round(chain_damage * current_stats.crit_damage)))
		COMBAT.hit_enemy(target, chain_damage, self, player_index)
		previous = hit_position
		used.append(target)
		target = _nearest_enemy(enemies, previous, used)


func _nearest_enemy(enemies: Array, origin: Vector2, ignored: Array):
	var best = null
	var best_distance = float(current_stats.max_range) * current_stats.max_range
	for enemy in enemies:
		if not is_instance_valid(enemy) or enemy.dead or enemy._pending_die or enemy._is_charmed or ignored.has(enemy):
			continue
		var distance = origin.distance_squared_to(enemy.global_position)
		if distance < best_distance:
			best = enemy
			best_distance = distance
	return best


func _spawn_arc(scene: Main, from_position: Vector2, to_position: Vector2) -> void:
	var line = Line2D.new()
	line.set_script(ARC_SCRIPT)
	line.z_index = 4
	scene.add_child(line)
	line.global_position = from_position
	line.add_point(Vector2.ZERO)
	line.add_point(line.to_local(to_position))
