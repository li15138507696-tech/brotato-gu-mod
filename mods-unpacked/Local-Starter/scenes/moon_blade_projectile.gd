
extends "res://projectiles/player_projectile.gd"

const FANG_STATE = preload("res://mods-unpacked/Local-Starter/systems/fang_yuan_state.gd")
const COMBAT = preload("res://mods-unpacked/Local-Starter/scenes/gu_combat.gd")
const WAKE_POINTS = 7
var _wake = []
var _wake_time = 0.0
var _sword_marks = 0

func shoot() -> void:
	_wake.clear()
	_wake_time = 0.0
	.shoot()
	_sword_marks = FANG_STATE.get_marks(_get_player_index(), "sword") if is_instance_valid(_hitbox.from) else 0
	if _sword_marks >= 25:
		velocity *= 1.15
	if _sword_marks >= 50:
		# shoot_ex resets the remaining pierce count every time this node is reused.
		_piercing += 1
	_wake.append(global_position)
	update()

func _process(delta: float) -> void:
	if _enable_stop_delay or velocity.length_squared() <= 0.01:
		if not _wake.empty():
			_wake.clear()
			update()
		return
	_wake_time += delta
	if _wake.empty() or global_position.distance_squared_to(_wake.back()) >= 9.0 * 9.0:
		_wake.append(global_position)
		if _wake.size() > WAKE_POINTS:
			_wake.pop_front()
	update()

func _draw() -> void:
	if _wake.size() < 2 or not is_instance_valid(_sprite):
		return
	var opacity = _sprite.modulate.a
	for index in range(1, _wake.size()):
		var strength = float(index) / _wake.size()
		var start = to_local(_wake[index - 1])
		var endpoint = to_local(_wake[index])
		var tangent = endpoint - start
		if tangent.length_squared() < 0.01:
			continue
		var normal = tangent.tangent().normalized()
		var bend = normal * (2.0 + strength * 3.0)
		var span = PoolVector2Array([start, start.linear_interpolate(endpoint, 0.5) + bend, endpoint])
		draw_polyline(span, Color(0.21, 0.27, 0.79, strength * opacity * 0.74), 3.0 + strength * 14.0, true)
		draw_polyline(span, Color(0.38, 0.79, 1.0, strength * opacity * 0.78), 1.5 + strength * 6.0, true)
		draw_polyline(span, Color(0.90, 0.98, 1.0, strength * opacity), 1.4, true)
		var side = -1.0 if index % 2 == 0 else 1.0
		var dust = start + normal * side * (6.0 + index * 1.8)
		var twinkle = (0.58 + 0.42 * sin(_wake_time * 28.0 + index * 2.71)) * strength * opacity
		draw_arc(dust, 2.1 + strength, tangent.angle() - 1.3, tangent.angle() + 1.3, 8, Color(0.79, 0.96, 1.0, twinkle), 1.1, true)

func _on_Hitbox_hit_something(thing_hit: Node, damage_dealt: int) -> void:
	if damage_dealt > 0 and is_instance_valid(thing_hit) and thing_hit is Node2D:
		var battle = Utils.get_scene_node()
		if is_instance_valid(battle) and not battle.is_queued_for_deletion():
			var slash = CrescentFlash.new()
			battle.add_child(slash)
			slash.global_position = thing_hit.global_position
			slash.global_rotation = global_rotation
			if is_instance_valid(_sprite):
				slash.modulate.a = _sprite.modulate.a
			if _sword_marks >= 100 and thing_hit is Enemy and battle is Main and not battle._cleaning_up and is_instance_valid(battle._entity_spawner) and is_instance_valid(_hitbox.from):
				var source_weapon = _hitbox.from
				var source_index = _get_player_index()
				var splash_damage = int(max(1, round(damage_dealt * 0.35)))
				for enemy in battle._entity_spawner.get_all_enemies(false):
					if not is_instance_valid(enemy) or enemy == thing_hit or enemy.is_queued_for_deletion() or enemy._prevent_targeting:
						continue
					if slash.global_position.distance_squared_to(enemy.global_position) <= 65.0 * 65.0:
						COMBAT.hit_enemy(enemy, splash_damage, source_weapon, source_index)
	if is_instance_valid(thing_hit) and is_instance_valid(_hitbox.from):
		._on_Hitbox_hit_something(thing_hit, damage_dealt)


class CrescentFlash extends Node2D:
	const DURATION = 0.18

	var age = 0.0

	func _ready() -> void:
		z_index = 4

	func _process(delta: float) -> void:
		age += delta
		if age >= DURATION:
			queue_free()
			return
		update()

	func _draw() -> void:
		var phase = age / DURATION
		var opacity = 1.0 - phase
		var edge = 22.0 + phase * 23.0
		var center = Vector2(-13.0, 0.0)
		draw_arc(center, edge, -1.28, 1.28, 24, Color(0.24, 0.41, 1.0, opacity * 0.67), 10.0 * opacity + 1.0, true)
		draw_arc(center, edge, -1.18, 1.18, 24, Color(0.88, 0.98, 1.0, opacity), 3.5 * opacity + 1.0, true)
		draw_arc(center - Vector2(5.0, 0.0), edge, -0.94, 0.94, 20, Color(0.42, 0.79, 1.0, opacity * 0.69), 1.2, true)
		for index in range(5):
			var spoke = Vector2.RIGHT.rotated((index - 2) * 0.5)
			var point = center + spoke * (edge + 4.0 + phase * (8.0 + index * 1.4))
			draw_circle(point, 1.6, Color(0.84, 0.97, 1.0, opacity))
