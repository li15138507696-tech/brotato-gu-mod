extends ImageTexture
func _init() -> void:
	var img = Image.new()
	img.create(48, 48, false, Image.FORMAT_RGBA8)
	img.lock()
	for y in range(48):
		for x in range(48):
			var dx = (x - 24.0) / 10.0
			var dy = (y - 25.0) / 16.0
			if dx * dx + dy * dy < 1.0:
				img.set_pixel(x, y, Color(0.18 + 0.25 * (1.0 - abs(dx)), 0.65, 0.86, 1.0))
			elif ((x-13)*(x-13) + (y-18)*(y-18) < 80 or (x-35)*(x-35) + (y-18)*(y-18) < 80):
				img.set_pixel(x, y, Color(0.65, 0.92, 1.0, 0.55))
	img.unlock()
	create_from_image(img)

