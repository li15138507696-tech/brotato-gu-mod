extends ImageTexture

const FRAMING = preload("res://mods-unpacked/Local-Starter/scenes/gu_sprite_framing.gd")

export(String) var source_path = "" setget _set_source_path
export(Vector2) var target_size = Vector2() setget _set_target_size


func _set_source_path(value: String) -> void:
	source_path = value
	_reload_image()


func _set_target_size(value: Vector2) -> void:
	target_size = value
	_reload_image()


func _reload_image() -> void:
	if source_path == "":
		return

	var image = Image.new()
	var error = image.load(source_path)
	if error != OK:
		ModLoaderLog.error("Cannot load image texture: " + source_path, "Local-Starter")
		return

	if target_size.x > 0 and target_size.y > 0:
		if source_path.get_file().find("_gu") >= 0:
			image = FRAMING.fit(image, target_size)
		else:
			image.resize(int(target_size.x), int(target_size.y), Image.INTERPOLATE_LANCZOS)

	create_from_image(image)
