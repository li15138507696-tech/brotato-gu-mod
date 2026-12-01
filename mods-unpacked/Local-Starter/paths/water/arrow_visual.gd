extends Sprite

const TEX = preload("res://mods-unpacked/Local-Starter/paths/water/arrow_proj_tex.tres")

var phase = 0.0
var life = 0.0


func _ready() -> void:
	texture = null


func _draw() -> void:
	# Soft aqua flight glow & wake streak
	var streak = PoolVector2Array([Vector2(-52, 0), Vector2(18, 0)])
	draw_polyline(streak, Color(0.18, 0.80, 1.0, 0.24), 20.0, true)
	draw_circle(Vector2(10, 0), 14.0, Color(0.45, 0.92, 1.0, 0.22))
	for index in range(3):
		var wake = PoolVector2Array()
		for step in range(13):
			var progress = step / 12.0
			var x = lerp(-86.0, -12.0, progress)
			var y = sin(progress * 7.0 - phase * 0.65 + index * 2.1) * (3.0 + 11.0 * progress)
			wake.append(Vector2(x, y))
		draw_polyline(wake, Color(0.32, 0.87, 1.0, 0.16 + index * 0.04), 3.5 - index * 0.6, true)

	# Dual braided spiraling water ribbons along the shaft
	var strand_a = PoolVector2Array()
	var strand_b = PoolVector2Array()
	var steps = 14
	for i in range(steps + 1):
		var t = i / float(steps)
		var x = lerp(-48.0, 22.0, t)
		var env = sin(t * PI) * 0.4 + 0.6
		var y = sin(t * 9.0 - phase) * 8.5 * env
		strand_a.append(Vector2(x, y))
		strand_b.append(Vector2(x, -y))
	draw_polyline(strand_a, Color(0.20, 0.82, 1.0, 0.55), 5.0, true)
	draw_polyline(strand_a, Color(0.86, 0.99, 1.0, 0.86), 2.0, true)
	draw_polyline(strand_b, Color(0.14, 0.70, 0.98, 0.45), 4.5, true)
	draw_polyline(strand_b, Color(0.75, 0.97, 1.0, 0.72), 1.8, true)

	# Crisp spiral water arrow sprite centered along flight axis
	draw_texture_rect(TEX, Rect2(Vector2(-38, -19), Vector2(76, 38)), false, Color(1, 1, 1, 0.98))

	# Trailing foam droplets
	for index in range(7):
		var travel = fposmod(life * 2.2 + index * 0.173, 1.0)
		var dx = -35.0 - travel * 52.0
		var dy = sin(phase * 0.5 + index * 2.4) * (3.0 + travel * 12.0)
		var rad = 1.2 + (1.0 - travel) * 2.4
		draw_circle(Vector2(dx, dy), rad, Color(0.72, 0.96, 1.0, (1.0 - travel) * 0.8))
