extends "res://projectiles/player_projectile.gd"

const COMBAT = preload("res://mods-unpacked/Local-Starter/scenes/gu_combat.gd")
const IMPACT = preload("res://mods-unpacked/Local-Starter/paths/water/impact.gd")
const SLOW = preload("res://mods-unpacked/Local-Starter/paths/water/slow.gd")
const FANG_STATE = preload("res://mods-unpacked/Local-Starter/systems/fang_yuan_state.gd")
const MAX_SPLASH = 3
const SPLASH_RADIUS = 100.0
var splashed = false
var _wake = []
var _wake_time = 0.0

func shoot() -> void:
	splashed = false
	_wake.clear()
	_wake_time = 0.0
	.shoot()
	_wake.append(global_position)
	update()

func _process(delta: float) -> void:
	if _enable_stop_delay or velocity.length_squared() <= 0.01:
		if not _wake.empty():
			_wake.clear()
			update()
		return
	_wake_time += delta
	if _wake.empty() or global_position.distance_squared_to(_wake.back()) >= 11.0 * 11.0:
		_wake.append(global_position)
		if _wake.size() > 7:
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
		var axis = endpoint - start
		if axis.length_squared() < 0.01:
			continue
		var normal = axis.tangent().normalized()
		var bend = start.linear_interpolate(endpoint, 0.5) + normal * sin(_wake_time * 15.0 + index * 1.6) * 4.0
		var stroke = PoolVector2Array([start, bend, endpoint])
		draw_polyline(stroke, Color(0.04, 0.25, 0.67, strength * opacity * 0.85), 5.0 + strength * 19.0, true)
		draw_polyline(stroke, Color(0.20, 0.85, 0.98, strength * opacity * 0.90), 1.8 + strength * 8.0, true)
		draw_polyline(stroke, Color(0.72, 1.0, 1.0, strength * opacity * 0.75), 1.25, true)
		for side in [-1, 1]:
			var phase = fmod(_wake_time * 3.0 + index * 0.37 + side * 0.12 + 1.0, 1.0)
			var foam = bend + normal * side * (5.0 + phase * 12.0) - axis * phase * 0.36
			draw_circle(foam, 1.1 + strength * 1.6, Color(0.74, 1.0, 1.0, sin(phase * PI) * strength * opacity))

func _on_Hitbox_hit_something(thing_hit: Node, damage_dealt: int) -> void:
	var source = _hitbox.from
	var player_index = source.player_index if is_instance_valid(source) else -1
	var direction = velocity.normalized() if velocity.length_squared() > 0.0 else Vector2.ZERO
	var battle = Utils.get_scene_node()
	if damage_dealt > 0 and is_instance_valid(thing_hit) and battle is Main:
		SLOW.apply(thing_hit, player_index)
		var effect = IMPACT.new()
		effect.direction = direction
		battle.add_child(effect)
		effect.global_position = thing_hit.global_position
	apply_splash(thing_hit, damage_dealt, source, direction, battle)
	._on_Hitbox_hit_something(thing_hit, damage_dealt)

func apply_splash(thing_hit, damage_dealt, source, direction, battle) -> void:
	if not splashed and damage_dealt > 0 and eligible(thing_hit) and battle is Main and is_instance_valid(source):
		splashed = true
		sort_origin = thing_hit.global_position
		var player_index = source.player_index
		var breakthrough = FANG_STATE.get_marks(player_index, "water") >= 50
		var max_splash = 5 if breakthrough else MAX_SPLASH
		var splash_radius = 130.0 if breakthrough else SPLASH_RADIUS
		var candidates = []
		for enemy in battle._entity_spawner.get_all_enemies(false):
			if enemy == thing_hit or not eligible(enemy):
				continue
			var offset = enemy.global_position - thing_hit.global_position
			if offset.length_squared() <= splash_radius * splash_radius and offset.dot(direction) > 0.0 and abs(direction.cross(offset)) <= offset.dot(direction):
				candidates.append(enemy)
		candidates.sort_custom(self, "_closer_to_hit")
		for i in range(min(max_splash, candidates.size())):
			if COMBAT.hit_enemy(candidates[i], max(1, int(round(damage_dealt * 0.5))), source, player_index) > 0:
				SLOW.apply(candidates[i], player_index)
				_hitbox.ignored_objects.append(candidates[i])

var sort_origin = Vector2.ZERO
func _closer_to_hit(a, b) -> bool:
	return a.global_position.distance_squared_to(sort_origin) < b.global_position.distance_squared_to(sort_origin)

static func eligible(enemy) -> bool:
	if not is_instance_valid(enemy) or not enemy is Enemy or enemy.is_queued_for_deletion() or not enemy.is_inside_tree():
		return false
	if enemy.dead or enemy._pending_die or enemy._is_charmed or enemy._prevent_targeting:
		return false
	if enemy.filename.to_lower().find("tree") >= 0:
		return false
	return enemy.stats == null or enemy.stats.resource_path.to_lower().find("tree") < 0
