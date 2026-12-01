extends "res://mods-unpacked/Local-Starter/scenes/moon_blade_sprite.gd"

const PLASMA = preload("res://mods-unpacked/Local-Starter/scenes/thunder_arc.gd")
var player: Node2D
var elapsed = 0.0
var duration = 3.0


func _process(delta: float) -> void:
	if not is_instance_valid(player):
		queue_free()
		return
	global_position = player.global_position
	elapsed += delta
	modulate.a = min(1.0, max(0.0, (duration - elapsed) / 0.45))
	if elapsed >= duration:
		queue_free()
		return
	update()


func _draw() -> void:
	var bounds = target_size * 0.49
	var frame = int(elapsed * 29.0)
	var perimeter = PoolVector2Array()
	for index in range(49):
		var angle = (index % 48) * TAU / 48.0
		var crackle = 1.0 + sin(index % 48 * 4.23 + frame * 1.71) * 0.041
		perimeter.append(Vector2(cos(angle), sin(angle)) * bounds * crackle)
	PLASMA.draw_plasma(self, perimeter, 0.7, 6.0)
	for index in range(8):
		var angle = index * TAU / 8.0 + elapsed * 0.56
		var radial = Vector2.RIGHT.rotated(angle)
		var point = radial * bounds
		var flare = 0.55 + 0.45 * sin(elapsed * 18.0 + index * 2.4)
		draw_circle(point, 3.5 + flare * 3.0, Color(0.38, 0.53, 1.0, flare * 0.42))
		draw_circle(point, 1.5 + flare, Color(0.85, 0.98, 1.0, flare))
		var endpoint = point - radial * (17.0 + flare * 12.0) + radial.tangent() * 9.0
		PLASMA.draw_plasma(self, PLASMA.jagged_path(point, endpoint, 4, 7.0, frame + index), flare * 0.74, 4.0)
	for index in range(3):
		var arc = PoolVector2Array()
		var phase = index * TAU / 3.0 + elapsed * 1.7
		for sample in range(17):
			var angle = phase + sample * 0.105
			var jitter = sin(frame * 2.3 + sample * 5.79) * 0.055
			arc.append(Vector2(cos(angle), sin(angle)) * bounds * (0.84 + jitter))
		PLASMA.draw_plasma(self, arc, 0.71, 5.0)
