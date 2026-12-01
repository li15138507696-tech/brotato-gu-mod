extends Node2D

const DURATION = 0.18

var age = 0.0
var impact_angle = 0.0
var is_slash = false


static func spawn(world_position: Vector2, angle: float, slash: bool) -> void:
	var battle = Utils.get_scene_node()
	if not is_instance_valid(battle) or not battle is Main or not battle.is_inside_tree() or battle.is_queued_for_deletion() or battle._cleaning_up:
		return
	var burst = load("res://mods-unpacked/Local-Starter/scenes/blood_vfx.gd").new()
	burst.z_as_relative = false
	burst.z_index = 1
	burst.impact_angle = angle
	burst.is_slash = slash
	battle.add_child(burst)
	burst.global_position = world_position


func _process(delta: float) -> void:
	age += delta
	if age >= DURATION or get_parent()._cleaning_up:
		queue_free()
		return
	update()


func _draw() -> void:
	draw_burst(self, Vector2.ZERO, impact_angle, age / DURATION, is_slash)


static func draw_drop(canvas: Node2D, center: Vector2, direction: Vector2, size: float, alpha: float) -> void:
	var normal = Vector2(-direction.y, direction.x) * size
	var body = direction * size
	canvas.draw_colored_polygon(PoolVector2Array([center - body * 1.8, center + normal, center + body, center - normal]), Color(0.24, 0.01, 0.055, alpha))
	canvas.draw_circle(center + body * 0.23, size * 0.65, Color(0.76, 0.035, 0.12, alpha))
	canvas.draw_circle(center - normal * 0.22, size * 0.26, Color(1.0, 0.29, 0.36, alpha))


static func draw_burst(canvas: Node2D, center: Vector2, angle: float, progress: float, slash: bool) -> void:
	var fade = (1.0 - progress) * (1.0 - progress)
	var forward = Vector2.RIGHT.rotated(angle)
	var normal = Vector2(-forward.y, forward.x)
	var arc = PoolVector2Array()
	var extent = (24.0 if slash else 13.0) + 15.0 * progress
	for i in range(9):
		var t = float(i) / 4.0 - 1.0
		arc.append(center + normal * (t * extent) + forward * ((1.0 - t * t) * 10.0 + progress * 9.0))
	canvas.draw_polyline(arc, Color(0.46, 0.016, 0.095, 0.55 * fade), 7.0, true)
	canvas.draw_polyline(arc, Color(1.0, 0.12, 0.26, 0.88 * fade), 2.8, true)
	for i in range(6):
		var heading = angle + (float(i) - 2.5) * 0.68 if slash else angle + TAU * i / 6.0
		var direction = Vector2.RIGHT.rotated(heading)
		var distance = 5.0 + progress * (23.0 + (i % 3) * 7.0)
		var drop = center + direction * distance + Vector2.DOWN * (progress * progress * 10.0)
		draw_drop(canvas, drop, direction, 2.8 - progress * 1.2, fade)
