extends "res://projectiles/player_projectile.gd"

const PLASMA = preload("res://mods-unpacked/Local-Starter/scenes/thunder_arc.gd")
const FANG_STATE = preload("res://mods-unpacked/Local-Starter/systems/fang_yuan_state.gd")
const COMBAT = preload("res://mods-unpacked/Local-Starter/scenes/gu_combat.gd")
var _lightning_marks = 0
var _visual_time = 0.0
var _wake = []

func shoot() -> void:
	_visual_time = 0.0
	_wake.clear()
	.shoot()
	_lightning_marks = FANG_STATE.get_marks(_get_player_index(), "lightning") if is_instance_valid(_hitbox.from) else 0
	update()

func _on_Hitbox_hit_something(thing_hit: Node, damage_dealt: int) -> void:
	if not is_instance_valid(thing_hit) or not is_instance_valid(_hitbox.from):
		return
	var source_weapon = _hitbox.from
	var source_index = _get_player_index()
	var shock = _lightning_marks >= 75 and damage_dealt > 0 and thing_hit is Enemy
	._on_Hitbox_hit_something(thing_hit, damage_dealt)
	if not shock or not is_instance_valid(thing_hit) or thing_hit.is_queued_for_deletion() or thing_hit.dead or thing_hit._pending_die:
		return
	var scene = Utils.get_scene_node()
	if not scene is Main or scene._cleaning_up:
		return
	if COMBAT.hit_enemy(thing_hit, int(max(1, round(damage_dealt * 0.20))), source_weapon, source_index) > 0 and is_instance_valid(thing_hit):
		var arc = PLASMA.new()
		arc.z_index = 4
		scene.add_child(arc)
		arc.global_position = thing_hit.global_position
		arc.add_point(Vector2(-14.0, -2.0))
		arc.add_point(Vector2(14.0, -23.0))

func _process(delta: float) -> void:
	_visual_time += delta
	if velocity.length_squared() <= 0.01 or _enable_stop_delay:
		_wake.clear()
	elif _wake.empty() or global_position.distance_squared_to(_wake.back()) >= 10.0 * 10.0:
		_wake.append(global_position)
		if _wake.size() > 6:
			_wake.pop_front()
	update()

func _draw() -> void:
	var pulse = 0.92 + 0.08 * sin(_visual_time * 22.0)
	var center = Vector2(19, 0)
	if _wake.size() > 1:
		var frame = int(_visual_time * 38.0)
		for index in range(1, _wake.size()):
			var intensity = float(index) / (_wake.size() - 1)
			var origin = to_local(_wake[index - 1])
			var endpoint = to_local(_wake[index])
			PLASMA.draw_plasma(self, PLASMA.jagged_path(origin, endpoint, 3, 6.0, frame + index), intensity * pulse, 3.0 + intensity * 6.0)
	for index in range(3):
		var side = index - 1
		var sway = sin(_visual_time * 27.0 + index * 2.0) * 4.0
		var points = [Vector2(8, side * 8), Vector2(-4, side * 5 + sway), Vector2(-13, side * 10 - sway), Vector2(-27, side * 8 + sway), Vector2(-42, side * 12)]
		for segment in range(points.size() - 1):
			draw_line(points[segment], points[segment + 1], Color(0.22, 0.43, 1.0, 0.55), 5.0 - segment, true)
			draw_line(points[segment], points[segment + 1], Color(0.68, 0.91, 1.0, 0.9 - segment * 0.18), 1.5, true)
	draw_circle(center, 25.0 * pulse, Color(0.20, 0.16, 0.75, 0.35))
	draw_circle(center, 19.0 * pulse, Color(0.12, 0.36, 0.95, 0.85))
	draw_circle(center, 13.0 * pulse, Color(0.24, 0.71, 1.0, 0.95))
	draw_circle(center + Vector2(3, -3), 7.0 * pulse, Color(0.85, 0.97, 1.0, 1.0))
	for index in range(6):
		var angle = TAU * index / 6.0 + _visual_time * 3.0
		var dir = Vector2.RIGHT.rotated(angle)
		var elbow = center + dir * 15.0 + dir.tangent() * 4.0
		draw_line(center + dir * 8.0, elbow, Color(0.78, 0.93, 1.0, 0.95), 2.0, true)
		draw_line(elbow, center + dir * 23.0, Color(0.46, 0.73, 1.0, 0.8), 1.5, true)
