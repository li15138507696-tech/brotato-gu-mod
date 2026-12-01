extends Reference

# Fit the visible insect, not its transparent canvas. Keep the original aspect
# ratio and a small margin; original image files are never changed.
static func fit(image: Image, target_size: Vector2) -> Image:
	var width = image.get_width()
	var height = image.get_height()
	if width <= 0 or height <= 0 or target_size.x <= 0 or target_size.y <= 0:
		return image
	var ratio = min(128.0 / width, 128.0 / height)
	image.resize(max(1, int(round(width * ratio))), max(1, int(round(height * ratio))), Image.INTERPOLATE_LANCZOS)
	image.lock()
	var left = image.get_width()
	var top = image.get_height()
	var right = -1
	var bottom = -1
	for y in range(image.get_height()):
		for x in range(image.get_width()):
			if image.get_pixel(x, y).a >= 0.18:
				left = min(left, x)
				top = min(top, y)
				right = max(right, x)
				bottom = max(bottom, y)
	image.unlock()
	if right < left or bottom < top:
		return image
	var margin = max(2, int(round(max(right - left, bottom - top) * 0.05)))
	left = max(0, left - margin)
	top = max(0, top - margin)
	right = min(image.get_width() - 1, right + margin)
	bottom = min(image.get_height() - 1, bottom + margin)
	var cut = image.get_rect(Rect2(left, top, right - left + 1, bottom - top + 1))
	var scale = min(target_size.x / cut.get_width(), target_size.y / cut.get_height())
	cut.resize(max(1, int(round(cut.get_width() * scale))), max(1, int(round(cut.get_height() * scale))), Image.INTERPOLATE_LANCZOS)
	var output = Image.new()
	output.create(int(target_size.x), int(target_size.y), false, Image.FORMAT_RGBA8)
	output.fill(Color(0, 0, 0, 0))
	var offset = Vector2(int((target_size.x - cut.get_width()) / 2), int((target_size.y - cut.get_height()) / 2))
	output.blit_rect(cut, Rect2(Vector2.ZERO, cut.get_size()), offset)
	return output
