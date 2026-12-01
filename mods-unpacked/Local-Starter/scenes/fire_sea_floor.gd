extends Node2D

const TEXTURE = preload("res://mods-unpacked/Local-Starter/content/textures/fire_sea_v2.tres")
var radius = 260.0
var elapsed = 0.0

func _ready() -> void:
	name = "FireSeaGroundVfx"
	z_index = 0

func _process(delta: float) -> void:
	elapsed += delta
	update()

func _draw() -> void:
	var emergence = lerp(0.75, 1.0, min(1.0, elapsed * 5.0))
	var pulse = 1.0 + sin(elapsed * 5.5) * 0.025
	var extent = radius * emergence
	var crust = PoolVector2Array()
	for index in range(49):
		var angle = index * TAU / 48.0
		var edge = extent * (0.90 + sin(angle * 5.0 + elapsed) * 0.045 + sin(angle * 11.0) * 0.021)
		crust.append(Vector2.RIGHT.rotated(angle) * edge)
	for index in range(48):
		draw_colored_polygon(PoolVector2Array([Vector2.ZERO, crust[index], crust[index + 1]]), Color(0.52, 0.11, 0.057, 0.17))
	# The texture layers flow across the darker, irregular crust.
	draw_set_transform(Vector2.ZERO, elapsed * 0.22, Vector2.ONE * pulse)
	_draw_flow(extent, 0.0, Color(1.0, 0.85, 0.65, 0.50))
	draw_set_transform(Vector2.ZERO, -elapsed * 0.34 + 1.9, Vector2.ONE)
	_draw_flow(extent * 0.67, 2.1, Color(1.0, 0.64, 0.36, 0.27))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for index in range(5):
		var phase = fmod(elapsed * 0.6 + index * 0.2, 1.0)
		var angle = index * 2.39996 + elapsed * 0.43
		var heat = sin(phase * PI) * 0.57
		draw_arc(Vector2.ZERO, extent * (0.28 + phase * 0.64), angle, angle + 1.60, 24, Color(1.0, 0.35, 0.05, heat * 0.58), 6.0, true)
		draw_arc(Vector2.ZERO, extent * (0.28 + phase * 0.64), angle + 0.26, angle + 1.39, 20, Color(1.0, 0.74, 0.23, heat), 1.7, true)
	for index in range(20):
		var angle = index * TAU / 20.0 + elapsed * 0.09
		var radial = Vector2.RIGHT.rotated(angle)
		var normal = radial.tangent()
		var flicker = 0.5 + 0.5 * sin(elapsed * 9.0 + index * 2.39996)
		var foot = radial * extent * (0.83 + sin(index * 1.31) * 0.035)
		var tip = foot + radial * (8.0 + flicker * 19.0) + normal * (4.0 + flicker * 7.0)
		draw_colored_polygon(PoolVector2Array([foot - normal * 8.0, foot + normal * 6.0, tip]), Color(1.0, 0.27, 0.035, 0.33 + flicker * 0.29))
		draw_line(foot, tip, Color(1.0, 0.80, 0.29, flicker * 0.65), 1.7, true)
	for index in range(25):
		var life = fmod(elapsed * 0.74 + index * 0.317, 1.0)
		var radial = Vector2.RIGHT.rotated(index * 2.39996 + elapsed * 0.13)
		var point = radial * extent * (0.34 + index % 8 * 0.07) + Vector2(4.0 * sin(life * TAU), -life * 27.0)
		draw_circle(point, 1.2 + index % 3 * 0.5, Color(1.0, 0.70, 0.28, sin(life * PI) * 0.71))

func _wave_point(u: float, v: float, extent: float, phase: float) -> Vector2:
	var offset = Vector2(sin(elapsed * 3.8 + v * 11.0 + u * 4.0 + phase), cos(elapsed * 4.6 + u * 13.0 - v * 5.0 + phase)) * extent * 0.035
	return Vector2(u * 2.0 - 1.0, v * 2.0 - 1.0) * extent + offset

func _draw_flow(extent: float, phase: float, tint: Color) -> void:
	for row in range(6):
		for column in range(6):
			var u = column / 6.0
			var v = row / 6.0
			var next_u = (column + 1) / 6.0
			var next_v = (row + 1) / 6.0
			var points = PoolVector2Array([_wave_point(u, v, extent, phase), _wave_point(next_u, v, extent, phase), _wave_point(next_u, next_v, extent, phase), _wave_point(u, next_v, extent, phase)])
			var uv = PoolVector2Array([Vector2(u, v), Vector2(next_u, v), Vector2(next_u, next_v), Vector2(u, next_v)])
			var shimmer = 0.94 + sin(elapsed * 8.0 + row * 1.2 + column * 0.9 + phase) * 0.06
			draw_polygon(points, PoolColorArray([Color(tint.r, tint.g * shimmer, tint.b, tint.a * shimmer)]), uv, TEXTURE, null, false)
