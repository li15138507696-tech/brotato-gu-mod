extends Sprite

const FRAMING = preload("res://mods-unpacked/Local-Starter/scenes/gu_sprite_framing.gd")

export(String) var image_path = ""
export(Vector2) var target_size = Vector2()

func _ready() -> void:
	var image = Image.new()
	if image.load(image_path) != OK:
		ModLoaderLog.error("Cannot load Gu sprite: " + image_path, "Local-Starter")
		return
	if target_size.x > 0 and target_size.y > 0:
		if image_path.get_file().find("_gu") >= 0:
			image = FRAMING.fit(image, target_size)
		else:
			image.resize(int(target_size.x), int(target_size.y), Image.INTERPOLATE_LANCZOS)
	var loaded_texture = ImageTexture.new()
	loaded_texture.create_from_image(image)
	texture = loaded_texture
