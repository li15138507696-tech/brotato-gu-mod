extends Sprite

const COMBAT = preload("res://mods-unpacked/Local-Starter/scenes/gu_combat.gd")
const IMAGE = preload("res://mods-unpacked/Local-Starter/content/textures/myriad_phantom_effect.tres")

var target: Node2D
var source_weapon: Node
var player_index = 0
var damage = 1
var elapsed = 0.0
var velocity = Vector2.ZERO
var attack_cooldown = 0.0
var attack_interval = 1.5
var shockwave = false


func _ready() -> void:
	texture = IMAGE


func configure(p_target: Node2D, p_weapon: Node, p_player_index: int, p_damage: int, p_velocity: Vector2) -> void:
	target = p_target
	source_weapon = p_weapon
	player_index = p_player_index
	damage = max(1, int(round(p_damage * 0.5)))
	velocity = p_velocity


func _process(delta: float) -> void:
	elapsed += delta
	if elapsed > 3.0:
		queue_free()
		return
	attack_cooldown = max(0.0, attack_cooldown - delta)
	if not is_instance_valid(target) or target.dead or target._pending_die or (target is Enemy and target._is_charmed):
		target = _nearest_target()
	if is_instance_valid(target) and not target.dead and not target._pending_die:
		var goal = target.global_position
		if attack_cooldown > 0.0:
			var outward = global_position - target.global_position
			if outward.length_squared() < 1.0:
				outward = Vector2.RIGHT.rotated(randf() * 2.0 * PI)
			goal += outward.normalized().rotated(delta * 3.0) * 80.0
		var to_goal = goal - global_position
		velocity = to_goal.normalized() * 750.0
		global_position += to_goal.normalized() * min(to_goal.length(), 750.0 * delta)
	else:
		global_position += velocity * delta
	modulate.a = min(1.0, (3.0 - elapsed) * 2.5)
	if attack_cooldown > 0.0:
		return
	var scene = Utils.get_scene_node()
	if not scene is Main or not is_instance_valid(scene._entity_spawner):
		return
	for enemy in scene._entity_spawner.get_all_enemies(false) + scene._entity_spawner.neutrals:
		if is_instance_valid(enemy) and not enemy.dead and not enemy._pending_die and not (enemy is Enemy and enemy._is_charmed) and global_position.distance_squared_to(enemy.global_position) < 36.0 * 36.0:
			var hit_position = enemy.global_position
			var dealt = COMBAT.hit_enemy(enemy, damage, source_weapon, player_index)
			if dealt > 0 and shockwave:
				for nearby in scene._entity_spawner.get_all_enemies(false):
					if nearby != enemy and is_instance_valid(nearby) and nearby.global_position.distance_squared_to(hit_position) <= 55.0 * 55.0:
						COMBAT.hit_enemy(nearby, max(1, int(round(damage * 0.3))), source_weapon, player_index)
			attack_cooldown = attack_interval
			break


func _nearest_target():
	var scene = Utils.get_scene_node()
	if not scene is Main or not is_instance_valid(scene._entity_spawner):
		return null
	var best = null
	var best_distance = 500.0 * 500.0
	for enemy in scene._entity_spawner.get_all_enemies(false) + scene._entity_spawner.neutrals:
		if not is_instance_valid(enemy) or enemy.dead or enemy._pending_die or (enemy is Enemy and enemy._is_charmed):
			continue
		var distance = global_position.distance_squared_to(enemy.global_position)
		if distance < best_distance:
			best = enemy
			best_distance = distance
	return best
