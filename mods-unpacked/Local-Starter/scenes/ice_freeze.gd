extends Node

const COMBAT = preload("res://mods-unpacked/Local-Starter/scenes/gu_combat.gd")
const FANG_STATE = preload("res://mods-unpacked/Local-Starter/systems/fang_yuan_state.gd")

var player_index = 0
var blast_damage = 1
var remaining = 1.0
var _enemy: Enemy
var _was_processing = true
var _previous_modulate = Color.white
var _prison: Node2D


func configure(index: int, damage: int) -> void:
	player_index = index
	blast_damage = max(1, damage)


func _ready() -> void:
	_enemy = get_parent()
	_was_processing = _enemy.is_physics_processing()
	_previous_modulate = _enemy.modulate
	_enemy.modulate = _enemy.modulate.linear_interpolate(Color(0.5, 0.85, 1.0), 0.7)
	_enemy.set_physics_process(false)
	_enemy.connect("died", self, "_on_enemy_died")
	call_deferred("_attach_prison")


func _attach_prison() -> void:
	if not is_inside_tree() or not is_instance_valid(_enemy) or _enemy.is_queued_for_deletion():
		return
	_prison = FreezeVisual.new()
	_prison.name = "IcePrisonVisual"
	_enemy.add_child(_prison)


func _process(delta: float) -> void:
	remaining -= delta
	if remaining <= 0.0:
		queue_free()


func _exit_tree() -> void:
	if is_instance_valid(_prison):
		_prison.hide()
		_prison.queue_free()
	if is_instance_valid(_enemy) and not _enemy.is_queued_for_deletion():
		_enemy.set_physics_process(_was_processing)
		_enemy.modulate = _previous_modulate


func _on_enemy_died(enemy: Enemy, args: Entity.DieArgs) -> void:
	if args.cleaning_up or FANG_STATE.get_marks(player_index, "ice") < 100:
		return
	var scene = Utils.get_scene_node()
	if not scene is Main or not is_instance_valid(scene._entity_spawner):
		return
	var nova = FreezeVisual.new()
	nova.shattering = true
	nova.z_index = 4
	scene.add_child(nova)
	nova.global_position = enemy.global_position
	for target in scene._entity_spawner.get_all_enemies(false):
		if target == enemy or not is_instance_valid(target) or target.dead or target._pending_die or target._is_charmed:
			continue
		if target.global_position.distance_squared_to(enemy.global_position) <= 85.0 * 85.0:
			COMBAT.hit_enemy(target, blast_damage, null, player_index)


class FreezeVisual extends Node2D:
	const SHATTER_SECONDS = 0.36
	const SHATTER_RADIUS = 85.0

	var age = 0.0
	var shattering = false

	func _process(delta: float) -> void:
		age += delta
		if shattering and age >= SHATTER_SECONDS:
			queue_free()
			return
		update()

	func _draw() -> void:
		if shattering:
			_draw_shatter()
		else:
			_draw_prison()

	func _draw_prison() -> void:
		var opacity = min(1.0, 0.35 + age * 9.0)
		draw_arc(Vector2(0, 8), 24.0, 0.0, TAU, 26, Color(0.55, 0.90, 1.0, 0.72 * opacity), 2.0, true)
		for index in range(7):
			var angle = index * TAU / 7.0 + 0.15
			var foot = Vector2(cos(angle) * 24.0, sin(angle) * 14.0 + 6.0)
			var tip = foot + Vector2(foot.x * 0.38, -24.0 - index % 3 * 9.0)
			var ridge = foot + Vector2(1.0, -4.0)
			var left = foot + Vector2(-8.0, -7.0)
			var right = foot + Vector2(7.0, -6.0)
			draw_colored_polygon(PoolVector2Array([tip, left, ridge]), Color(0.37, 0.79, 1.0, 0.52 * opacity))
			draw_colored_polygon(PoolVector2Array([tip, ridge, right]), Color(0.08, 0.44, 0.74, 0.65 * opacity))
			draw_line(left, tip, Color(0.85, 0.98, 1.0, 0.76 * opacity), 1.2, true)
		for index in range(8):
			var life = fmod(age * 1.25 + index * 0.293, 1.0)
			var point = Vector2(sin(index * 2.4 + life * 2.0) * 29.0, 12.0 - life * 53.0)
			draw_circle(point, 2.0 + life * 2.4, Color(0.75, 0.95, 1.0, sin(life * PI) * 0.40 * opacity))

	func _draw_shatter() -> void:
		var progress = age / SHATTER_SECONDS
		var fade = 1.0 - progress
		var edge = SHATTER_RADIUS * (1.0 - pow(1.0 - min(1.0, progress * 1.8), 3.0))
		if edge > 0.0:
			draw_arc(Vector2.ZERO, edge, 0.0, TAU, 44, Color(0.28, 0.72, 0.98, 0.52 * fade), 8.0 * fade + 1.0, true)
			draw_arc(Vector2.ZERO, edge, 0.0, TAU, 44, Color(0.88, 0.99, 1.0, fade), 2.0, true)
		draw_circle(Vector2.ZERO, 25.0 * fade, Color(0.83, 0.97, 1.0, 0.65 * fade * fade))
		for index in range(18):
			var outward = Vector2.RIGHT.rotated(index * 2.39996 + progress * 0.20)
			var point = outward * edge * (0.46 + (index % 6) * 0.105)
			var length = (5.0 + index % 4 * 2.0) * fade
			draw_colored_polygon(PoolVector2Array([point + outward * length, point - outward.tangent() * length * 0.4, point - outward * length * 0.65]), Color(0.68, 0.94, 1.0, fade))
