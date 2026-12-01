extends ImageTexture

func _init() -> void:
	var path = "res://mods-unpacked/Local-Starter/paths/water/water_gu_v2.png"
	if not File.new().file_exists(path):
		path = "res://mods-unpacked/Local-Starter/assets/ice_blade_gu_v2.png"
	var image = Image.new()
	if image.load(path) == OK:
		image.resize(80, 80, Image.INTERPOLATE_LANCZOS)
		create_from_image(image)
