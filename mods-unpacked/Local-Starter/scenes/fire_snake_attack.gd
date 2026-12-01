extends Node2D

const COMBAT = preload("res://mods-unpacked/Local-Starter/scenes/gu_combat.gd")
const VISUAL = preload("res://mods-unpacked/Local-Starter/scenes/fire_serpent_visual.gd")
const BURN = preload("res://mods-unpacked/Local-Starter/scenes/flame_burning.gd")
const FANG_STATE = preload("res://mods-unpacked/Local-Starter/systems/fang_yuan_state.gd")
var direction = Vector2.RIGHT
var damage = 1
var distance_left = 420.0
var hit_radius = 42.0
var flame_marks = 0
var source: Node
var player_index = 0
var elapsed = 0.0
var tick = 0.0
var hit_ids = {}
var hit_count = 0
var spine = []
var _scorch_flash = 0.0

func configure(origin: Vector2, target: Vector2, amount: int, reach: float, weapon: Node, index: int) -> void:
	position = origin
	direction = origin.direction_to(target)
	_scorch_flash = 0.0
	spine = VISUAL.seed_spine(position, direction.angle())
	damage = amount
	source = weapon
	player_index = index
	flame_marks = FANG_STATE.get_marks(player_index, "flame")
	distance_left = reach * 1.2 if flame_marks >= 50 else reach
	hit_radius = 56.0 if flame_marks >= 50 else 42.0
	name = "FireSnakeAttack"
	z_index = 1

func _process(delta: float) -> void:
	if not is_instance_valid(source) or not is_instance_valid(source._parent) or source._parent.dead or source._parent.cleaning_up:
		queue_free()
		return
	var step = 520.0 * delta
	position += direction * step
	distance_left -= step
	elapsed += delta
	_scorch_flash = max(0.0, _scorch_flash - delta * 8.0)
	VISUAL.advance_spine(spine, position, direction.angle())
	tick -= delta
	if tick <= 0.0:
		tick = 0.03
		var scene = get_tree().current_scene
		if scene is Main and not scene._cleaning_up and is_instance_valid(scene._entity_spawner):
			for target in scene._entity_spawner.get_all_enemies(false) + scene._entity_spawner.neutrals:
				if not is_instance_valid(target) or hit_ids.has(target.get_instance_id()):
					continue
				if target.global_position.distance_squared_to(global_position) <= hit_radius * hit_radius:
					var impact_position = target.global_position
					hit_ids[target.get_instance_id()] = true
					if COMBAT.hit_enemy(target, damage, source, player_index) > 0 and is_instance_valid(source) and is_instance_valid(source._parent):
						hit_count += 1
						_scorch_flash = 1.0
						BURN.apply(target, source._parent, player_index, damage)
						var scorch = ScorchFlare.new()
						scorch.heading = direction.angle()
						scorch.is_nova = flame_marks >= 100 and target is Enemy
						scene.add_child(scorch)
						scorch.global_position = impact_position
						if scorch.is_nova:
							_blazing_nova(scene, target, impact_position)
	if distance_left <= 0.0:
		queue_free()
	update()

func _blazing_nova(scene: Main, primary: Enemy, impact_position: Vector2) -> void:
	var nova_damage = int(max(1, round(damage * 0.5)))
	var remaining = 4
	for enemy in scene._entity_spawner.get_all_enemies(false):
		if not is_instance_valid(enemy) or enemy == primary or enemy.is_queued_for_deletion() or enemy.dead or enemy._pending_die or enemy._is_charmed or enemy._prevent_targeting:
			continue
		if impact_position.distance_squared_to(enemy.global_position) <= 75.0 * 75.0:
			COMBAT.hit_enemy(enemy, nova_damage, source, player_index)
			remaining -= 1
			if remaining == 0:
				break

func _draw() -> void:
	var local_spine = []
	for point in spine:
		local_spine.append(point - position)
	var launch = 0.82 + min(1.0, elapsed * 10.0) * 0.26
	var bob = direction.tangent() * sin(elapsed * 19.0) * 4.0
	VISUAL.draw_serpent(self, bob, direction.angle(), elapsed, 0.7, false, _scorch_flash, local_spine, launch)


class ScorchFlare extends Node2D:
	const DURATION = 0.19

	var age = 0.0
	var heading = 0.0
	var is_nova = false

	func _ready() -> void:
		z_index = 3

	func _process(delta: float) -> void:
		age += delta
		if age >= DURATION:
			queue_free()
			return
		update()

	func _draw() -> void:
		var progress = age / DURATION
		var opacity = 1.0 - progress
		if is_nova:
			var radius = lerp(16.0, 75.0, 1.0 - opacity * opacity)
			draw_circle(Vector2.ZERO, radius, Color(0.92, 0.17, 0.025, opacity * 0.24))
			draw_arc(Vector2.ZERO, radius, 0.0, TAU, 40, Color(1.0, 0.40, 0.08, opacity), 5.0, true)
			draw_arc(Vector2.ZERO, radius * 0.88, 0.0, TAU, 40, Color(1.0, 0.82, 0.26, opacity), 2.0, true)
		draw_circle(Vector2.ZERO, 6.0 + progress * 14.0, Color(1.0, 0.32, 0.055, opacity * 0.53))
		draw_circle(Vector2.ZERO, 7.0 * opacity, Color(1.0, 0.88, 0.46, opacity))
		for index in range(7):
			var direction = Vector2.RIGHT.rotated(heading + (index - 3) * 0.43)
			var origin = direction * progress * (12.0 + index * 3.0)
			draw_line(origin, origin + direction * (4.0 + 7.0 * opacity), Color(1.0, 0.61, 0.16, opacity), 1.5, true)
