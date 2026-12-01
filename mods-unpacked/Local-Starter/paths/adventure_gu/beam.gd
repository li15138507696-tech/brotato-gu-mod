extends Node2D

const LIFETIME = 0.18

var _elapsed = 0.0
var _target = Vector2.ZERO
var _healing = false


func setup(origin: Vector2, target: Vector2, healing: bool) -> void:
	global_position = origin
	_target = to_local(target)
	_healing = healing
	z_index = 10


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= LIFETIME:
		queue_free()
		return
	update()


func _draw() -> void:
	var alpha = clamp(1.0 - _elapsed / LIFETIME, 0.0, 1.0)
	var tint = Color(0.39, 0.91, 0.72, alpha) if _healing else Color(0.65, 0.46, 0.98, alpha)
	var glow = tint
	glow.a *= 0.32
	draw_line(Vector2.ZERO, _target, glow, 10.0, true)
	draw_line(Vector2.ZERO, _target, tint, 3.0, true)
	draw_circle(_target, 6.0 + 5.0 * (1.0 - alpha), glow)
	if _healing:
		var point = _target * (0.15 + 0.85 * (1.0 - alpha))
		draw_circle(point, 4.0, Color(0.83, 1.0, 0.93, alpha))
