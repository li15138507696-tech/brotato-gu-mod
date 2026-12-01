extends Node2D

const GU_ICON = preload("res://mods-unpacked/Local-Starter/paths/water/armor_icon.tres")

var active = false
var active_left = 0.0
var max_duration = 3.5
var elapsed = 0.0


func _process(delta: float) -> void:
	elapsed += delta
	update()


func _draw() -> void:
	var orbit = Vector2(cos(elapsed * 1.2) * 76.0, sin(elapsed * 1.2) * 54.0)
	draw_texture_rect(GU_ICON, Rect2(orbit - Vector2(27, 27), Vector2(54, 54)), false)
	if active:
		var fade = clamp(min(0.45 + max(0.0, max_duration - active_left) / 0.12 * 0.55, max(active_left, 0.01) / 0.35), 0.0, 1.0)
		var r = 46.0 + sin(elapsed * 6.0) * 2.0
		draw_circle(Vector2.ZERO, r, Color(0.22, 0.72, 0.98, 0.22 * fade))
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 48, Color(0.10, 0.45, 0.85, 0.85 * fade), 4.5, true)
		draw_arc(Vector2.ZERO, r - 3.0, 0.0, TAU, 48, Color(0.62, 0.94, 1.0, 0.90 * fade), 3.0, true)
		var a1 = elapsed * 2.2
		var a2 = -elapsed * 1.8
		draw_arc(Vector2.ZERO, r - 6.0, a1, a1 + 1.9, 20, Color(0.90, 1.0, 1.0, 0.85 * fade), 2.8, true)
		draw_arc(Vector2.ZERO, r - 12.0, a2, a2 + 1.5, 16, Color(0.75, 0.97, 1.0, 0.70 * fade), 2.2, true)
		for i in range(5):
			var da = elapsed * 2.6 + i * (TAU / 5.0)
			var drop = Vector2(cos(da), sin(da)) * (r + 3.0)
			draw_circle(drop, 3.2, Color(0.78, 0.98, 1.0, 0.85 * fade))
