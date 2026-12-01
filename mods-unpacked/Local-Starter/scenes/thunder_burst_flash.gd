extends Node2D

const PLASMA = preload("res://mods-unpacked/Local-Starter/scenes/thunder_arc.gd")

var radius = 120.0
var elapsed = 0.0
const DURATION = 0.32

func _ready() -> void:
	z_index = 3

func _process(delta: float) -> void:
	elapsed += delta
	if elapsed >= DURATION:
		queue_free()
		return
	update()

func _draw() -> void:
	var progress = clamp(elapsed / DURATION, 0.0, 1.0)
	var fade = 1.0 - progress
	var launch = 1.0 - pow(1.0 - min(1.0, progress * 2.6 + 0.20), 3.0)
	var shock_radius = radius * launch
	var flash = pow(fade, 4.0)
	draw_circle(Vector2.ZERO, radius * (0.27 + progress * 0.23), Color(0.23, 0.36, 1.0, 0.46 * fade))
	draw_circle(Vector2.ZERO, radius * 0.22 * fade, Color(0.37, 0.87, 1.0, 0.75 * flash))
	draw_circle(Vector2.ZERO, radius * 0.12 * fade, Color(0.94, 1.0, 1.0, flash))
	draw_arc(Vector2.ZERO, shock_radius, 0.0, TAU, 64, Color(0.30, 0.27, 1.0, 0.72 * fade), 8.0 * fade + 1.0, true)
	draw_arc(Vector2.ZERO, shock_radius, 0.0, TAU, 64, Color(0.58, 0.87, 1.0, 0.87 * fade), 1.9, true)
	draw_arc(Vector2.ZERO, shock_radius * 0.78, 0.0, TAU, 52, Color(0.28, 0.62, 1.0, 0.69 * fade), 4.0 * fade + 1.0, true)
	var frame = int(elapsed * 34.0)
	for index in range(8):
		var direction = Vector2.RIGHT.rotated(index * TAU / 8.0 + 0.12)
		var bolt = PLASMA.jagged_path(direction * radius * 0.09, direction * shock_radius, 6, radius * 0.12, frame + index * 1.8)
		PLASMA.draw_plasma(self, bolt, fade * fade, 8.0)
		if bolt.size() > 3:
			var branch_end = direction.rotated(0.25 if index % 2 == 0 else -0.25) * shock_radius * 0.92
			PLASMA.draw_plasma(self, PLASMA.jagged_path(bolt[3], branch_end, 3, radius * 0.044, frame + index), fade * 0.8, 4.0)
	for index in range(21):
		var direction = Vector2.RIGHT.rotated(index * 2.39996 + progress * 0.13)
		var point = direction * radius * (0.22 + progress * 0.32 + index % 7 * 0.066)
		var twinkle = (0.55 + 0.45 * sin(elapsed * 64.0 + index * 2.9)) * fade
		draw_line(point, point + direction * (3.0 + index % 4 * 2.0), Color(0.55, 0.80, 1.0, twinkle), 1.3, true)
		draw_circle(point, 1.4, Color(0.87, 0.98, 1.0, twinkle))
