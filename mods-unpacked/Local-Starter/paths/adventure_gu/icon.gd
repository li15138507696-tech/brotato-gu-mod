extends ImageTexture

const SIZE = 64
const EMPTY = Color(0, 0, 0, 0)

export(int, "Soul lamp", "Shadow orb", "Flame armor", "Cold marrow", "Earth blade", "Wood armor", "Blood strength", "Iron skin", "Snake strength") var kind = -1 setget _set_kind


func _set_kind(value: int) -> void:
	kind = value
	var image = Image.new()
	image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	image.lock()
	for y in range(SIZE):
		for x in range(SIZE):
			var point = (Vector2(x, y) + Vector2(0.5, 0.5)) * (2.0 / SIZE) - Vector2.ONE
			image.set_pixel(x, y, _pixel(point))
	image.unlock()
	create_from_image(image)


func _pixel(point: Vector2) -> Color:
	match kind:
		0: return _lamp_pixel(point)
		1: return _orb_pixel(point)
		2: return _armor_pixel(point)
		3: return _cold_pixel(point)
		4: return _blade_pixel(point)
		5: return _wood_armor_pixel(point)
		6: return _blood_strength_pixel(point)
		7: return _iron_skin_pixel(point)
		8: return _snake_strength_pixel(point)
	return EMPTY


func _lamp_pixel(point: Vector2) -> Color:
	var x = abs(point.x)
	var y = point.y
	if (abs(x - 0.25) < 0.04 and abs(y - 0.06) < 0.34) or (x < 0.35 and abs(abs(y - 0.06) - 0.33) < 0.05):
		return Color(0.54, 0.31, 0.19).linear_interpolate(Color(1, 0.77, 0.44), 0.5 - y * 0.55)
	if x < 0.12 and (abs(y + 0.44) < 0.14 or abs(y - 0.48) < 0.08):
		return Color(0.85, 0.63, 0.33)
	if abs(y + 0.69) < 0.04 and x < 0.17:
		return Color(1, 0.78, 0.45)
	var light = Vector2(x * 1.4, y - 0.07).length()
	if light < 0.15:
		return Color(0.91, 1, 0.9)
	if x < 0.22 and abs(y - 0.06) < 0.30:
		return Color(0.32, 0.61, 0.54).linear_interpolate(Color(0.70, 0.97, 0.74), 1.0 - light * 2.5)
	return Color(0.53, 0.9, 0.72, max(0.0, 0.23 - light * 0.29))


func _orb_pixel(point: Vector2) -> Color:
	var center = point - Vector2(0, 0.04)
	var radius = center.length()
	var ring = (center.rotated(-0.42) / Vector2(0.73, 0.20)).length()
	if abs(ring - 1.0) < 0.13 and (radius > 0.43 or center.y > 0.0):
		return Color(0.66, 0.61, 0.97, 0.92)
	if radius < 0.45:
		var edge = smoothstep(0.27, 0.45, radius)
		var hot = Vector2(center.x + 0.14, center.y + 0.15).length()
		return Color(0.16, 0.09, 0.30).linear_interpolate(Color(0.72, 0.57, 1.0), max(edge * 0.72, 0.9 - hot * 4.0))
	return Color(0.55, 0.36, 0.96, max(0.0, 0.58 - radius * 0.76))


func _armor_pixel(point: Vector2) -> Color:
	var x = abs(point.x)
	var y = point.y
	var shield = max(x + max(0.0, y) * 0.84, abs(y + 0.07) * 0.90)
	if shield >= 0.57:
		return Color(1.0, 0.36, 0.13, max(0.0, 0.34 - shield * 0.48))
	if shield >= 0.50:
		return Color(1.0, 0.73, 0.37)
	var ember = Vector2((point.x - y * 0.20) * 1.8, y + 0.04).length()
	if ember < 0.25:
		return Color(1, 0.42, 0.10).linear_interpolate(Color(1.0, 0.90, 0.54), 1.0 - ember * 4.0)
	if abs(y + 0.19 - x * 0.31) < 0.03:
		return Color(0.87, 0.36, 0.18)
	return Color(0.35, 0.12, 0.13).linear_interpolate(Color(0.70, 0.25, 0.15), 0.5 - y)


func _cold_pixel(point: Vector2) -> Color:
	var spine = point.rotated(-0.34)
	var width = min((spine.y + 0.83) * 0.68, (0.63 - spine.y) * 0.47)
	var facet = abs(spine.x)
	if facet <= width:
		var color = Color(0.17, 0.47, 0.71) if spine.x < -0.06 else Color(0.52, 0.84, 0.98)
		return color.linear_interpolate(Color(0.86, 0.99, 1.0), max(0.0, 0.52 - abs(spine.y + 0.25) - facet))
	if abs(spine.y) < 0.34 and abs(facet - width) < 0.11:
		return Color(0.36, 0.76, 0.98, 0.47)
	return EMPTY


func _blade_pixel(point: Vector2) -> Color:
	var blade = point.rotated(-0.68)
	var half_width = min((blade.x + 0.47) * 0.94, (0.82 - blade.x) * 0.55)
	if abs(blade.y) <= half_width:
		var chip = sin(blade.x * 26.0 + blade.y * 19.0) * 0.13
		return Color(0.40, 0.23, 0.13).linear_interpolate(Color(0.93, 0.69, 0.38), (0.72 if blade.y < 0.0 else 0.24) + chip)
	if blade.x > -0.78 and blade.x < -0.26 and abs(blade.y) < 0.11:
		return Color(0.69, 0.48, 0.27) if int((blade.x + 0.78) * 48.0) % 4 == 0 else Color(0.31, 0.17, 0.10)
	return EMPTY


func _wood_armor_pixel(point: Vector2) -> Color:
	var x = abs(point.x)
	var edge = max(x + max(0.0, point.y) * 0.7, abs(point.y) * 0.8)
	if edge > 0.56:
		return EMPTY
	if edge > 0.48:
		return Color(0.76, 0.67, 0.37)
	if x < 0.04 or abs(point.y + 0.32 - x * 0.8) < 0.035:
		return Color(0.58, 0.82, 0.35)
	return Color(0.14, 0.31, 0.17).linear_interpolate(Color(0.41, 0.52, 0.24), 0.5 + sin(x * 37.0) * 0.24)


func _blood_strength_pixel(point: Vector2) -> Color:
	var x = abs(point.x)
	var y = point.y + 0.08
	var width = min((y + 0.72) * 0.63, sqrt(max(0.0, 0.28 - pow(y - 0.22, 2))))
	if x > width or y < -0.72 or y > 0.72:
		return EMPTY
	if width - x < 0.055:
		return Color(0.95, 0.39, 0.35)
	var vein = abs(y + 0.04 - x * 0.87)
	if vein < 0.05:
		return Color(1.0, 0.69, 0.54)
	return Color(0.26, 0.06, 0.15).linear_interpolate(Color(0.81, 0.15, 0.23), 0.45 + y * 0.32)


func _iron_skin_pixel(point: Vector2) -> Color:
	var x = abs(point.x)
	var y = point.y
	var edge = max(x * 1.2, abs(y) * 0.82) + abs(x * y) * 0.7
	if edge > 0.59:
		return EMPTY
	if edge > 0.51:
		return Color(0.76, 0.84, 0.90)
	if abs(y + x * 0.55) < 0.04 or abs(y - 0.25 + x * 0.55) < 0.04:
		return Color(0.18, 0.24, 0.32)
	return Color(0.26, 0.33, 0.42).linear_interpolate(Color(0.78, 0.86, 0.92), 0.50 - y * 0.5)


func _snake_strength_pixel(point: Vector2) -> Color:
	var x = point.x
	var y = point.y
	var head = (point - Vector2(0.29, -0.59)) / Vector2(0.20, 0.14)
	if head.length_squared() < 1.0:
		return Color(0.99, 0.85, 0.34) if point.distance_to(Vector2(0.34, -0.61)) < 0.045 else Color(0.42, 0.78, 0.31)
	var width = (0.71 - y) * 0.11
	var offset = abs(x + sin(y * 5.5 + 0.22) * 0.34)
	if y < -0.62 or offset >= width:
		return EMPTY
	return Color(0.19, 0.43, 0.25).linear_interpolate(Color(0.68, 0.91, 0.36), 1.0 - offset / width)
