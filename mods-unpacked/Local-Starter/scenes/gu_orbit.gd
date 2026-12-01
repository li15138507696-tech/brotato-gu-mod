extends Node2D

export(float) var radius = 52.0
export(float) var angular_speed = 1.2

onready var weapon = get_parent()


func _process(_delta: float) -> void:
	if not is_instance_valid(weapon) or not is_instance_valid(weapon._parent):
		return

	var equipped_weapons = weapon._parent.current_weapons
	var slot = equipped_weapons.find(weapon)
	if slot < 0:
		return

	var count = max(equipped_weapons.size(), 1)
	var angle = OS.get_ticks_msec() * 0.001 * angular_speed + (2.0 * PI * slot / count) - PI / 2.0
	weapon.position = Vector2(cos(angle), sin(angle)) * radius
