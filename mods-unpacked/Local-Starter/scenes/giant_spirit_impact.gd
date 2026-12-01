extends Node2D

var age = 0.0
var direction = Vector2.RIGHT
var ground = false

func _process(delta: float) -> void:
	age += delta
	if age >= 0.42:
		queue_free()
	else:
		update()

func _draw() -> void:
	var progress = clamp(age / 0.30, 0.0, 1.0)
	var expansion = 1.0 - pow(1.0 - progress, 2.0)
	var fade = 1.0 - progress
	var limit = 70.0 if ground else 39.0
	var squash = 0.38 if ground else 0.65
	var fault_fade = 1.0 - clamp(age / 0.42, 0.0, 1.0)
	for crack_index in range(7):
		var ray = Vector2.RIGHT.rotated(crack_index * TAU / 7.0 + 0.16)
		var tangent = Vector2(-ray.y, ray.x)
		var reach = limit * (0.68 + 0.11 * (crack_index % 3)) * lerp(0.26, 1.0, expansion)
		var axes = Vector2(reach, reach * squash)
		var points = PoolVector2Array([(ray * 0.12) * axes, (ray * 0.36 + tangent * 0.17) * axes, (ray * 0.58 - tangent * 0.10) * axes, ray * axes])
		draw_polyline(points, Color(0.36, 0.16, 0.065, fault_fade * 0.94), 4.2, true)
		draw_polyline(points, Color(1.0, 0.66, 0.29, fault_fade * 0.82), 1.4, true)
	if progress >= 1.0:
		return
	var rim = lerp(9.0, limit, expansion)
	_draw_blast_ring(rim, squash, Color(0.84, 0.38, 0.11, fade * 0.78), 4.0 + 4.0 * fade)
	_draw_blast_ring(rim, squash, Color(1.0, 0.78, 0.37, fade), 2.1)
	_draw_blast_ring(rim * 0.72, squash, Color(1.0, 0.89, 0.56, fade * 0.83), 2.6)
	var flash = 1.0 - clamp(age / 0.085, 0.0, 1.0)
	if flash > 0.0:
		draw_circle(Vector2.ZERO, (14.0 if ground else 10.0) * flash, Color(1.0, 0.96, 0.81, flash))
	for fragment_index in range(10):
		var angle = TAU * fragment_index / 10.0 if ground else direction.angle() + (fragment_index - 4.5) * 0.29
		var ray = Vector2.RIGHT.rotated(angle)
		var point = ray * Vector2(1.0, squash) * (10.0 + progress * (limit * 0.7 + (fragment_index % 3) * 7.0))
		point.y -= sin(progress * PI) * (12.0 + (fragment_index % 4) * 5.0)
		var size = (3.0 + fragment_index % 3) * (1.0 - progress * 0.58)
		var axis = Vector2.RIGHT.rotated(angle + progress * 3.0)
		var tangent = Vector2(-axis.y, axis.x)
		draw_colored_polygon(PoolVector2Array([point + axis * size, point - axis * size + tangent * size * 0.8, point - tangent * size]), Color(0.64, 0.34, 0.13, fade))
		draw_line(point + axis * size, point - tangent * size, Color(1.0, 0.81, 0.44, fade), 1.3, true)


func _draw_blast_ring(rim: float, squash: float, tint: Color, width: float) -> void:
	var points = PoolVector2Array()
	for point_index in range(37):
		points.append(Vector2.RIGHT.rotated(point_index * TAU / 36.0) * Vector2(rim, rim * squash))
	draw_polyline(points, tint, width, true)
