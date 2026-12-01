extends Sprite

export(float) var radius = 76.0
export(float) var angular_speed = 1.2


func _process(_delta: float) -> void:
	var angle = OS.get_ticks_msec() * 0.001 * angular_speed + PI / 3.0
	position = Vector2(cos(angle), sin(angle)) * radius
