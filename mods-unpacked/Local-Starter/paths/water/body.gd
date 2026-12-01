extends Sprite
const ICON = preload("res://mods-unpacked/Local-Starter/paths/water/gu_icon.tres")
func _ready() -> void:
	texture = ICON
	scale = Vector2(1.1, 1.1)
	z_index = 100

