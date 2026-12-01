extends Node2D

var age = 0.0
const DURATION = 0.30
var direction = Vector2.RIGHT

func _ready() -> void:
	z_index = 20

func _process(delta: float) -> void:
	age += delta
	if age >= DURATION:
		queue_free()
		return
	update()

func _draw() -> void:
	var progress = age / DURATION
	var opacity = 1.0 - progress
	var expansion = 1.0 - opacity * opacity
	var radius = 8.0 + 33.0 * expansion
	var heading = direction.angle()
	draw_circle(Vector2.ZERO, 13.0 + progress * 9.0, Color(0.055, 0.36, 0.76, 0.58 * opacity))
	draw_circle(Vector2.ZERO, 11.0 * opacity + 3.0, Color(0.40, 0.94, 1.0, 0.69 * opacity))
	draw_circle(Vector2(-2, -2), 6.0 * opacity + 1.0, Color(0.90, 1.0, 1.0, opacity * opacity))
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 34, Color(0.12, 0.72, 0.99, 0.68 * opacity), 5.0 * opacity + 1.0, true)
	draw_arc(Vector2.ZERO, radius + 2.0, heading - 1.44, heading + 1.44, 24, Color(0.88, 1.0, 1.0, 0.93 * opacity), 1.8, true)
	draw_arc(Vector2.ZERO, radius * 0.64, heading + 0.5, heading + 5.4, 27, Color(0.30, 0.83, 1.0, 0.74 * opacity), 2.0, true)
	for index in range(13):
		var angle = heading + (index - 6) * 0.22
		var spoke = Vector2.RIGHT.rotated(angle)
		var distance = 6.0 + (27.0 + index % 5 * 6.0) * expansion
		var point = spoke * distance + Vector2(0.0, -sin(progress * PI) * (4.0 + index % 4 * 3.0))
		var size = (1.6 + index % 3 * 0.7) * opacity
		draw_line(point - spoke * (2.0 + 8.0 * opacity), point, Color(0.27, 0.83, 1.0, opacity * 0.92), max(1.0, size * 1.6), true)
		draw_circle(point, size, Color(0.85, 1.0, 1.0, opacity))
