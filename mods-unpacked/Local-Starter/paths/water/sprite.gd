extends Sprite

export(String) var water_file = ""
export(Vector2) var target_size = Vector2(64, 64)
var phase = 0.0

func _ready() -> void:
	var image = Image.new()
	var path = "res://mods-unpacked/Local-Starter/paths/water/" + water_file
	var file = File.new()
	if not file.file_exists(path):
		return
	if image.load(path) != OK:
		return
	image.resize(int(target_size.x), int(target_size.y), Image.INTERPOLATE_LANCZOS)
	var result = ImageTexture.new()
	result.create_from_image(image)
	texture = result
	set_process(water_file == "water_projectile_v2.png")

func _process(delta: float) -> void:
	phase += delta * 13.0
	update()

func _draw() -> void:
	if water_file != "water_projectile_v2.png":
		return
	var wake = PoolVector2Array()
	for i in range(9):
		var t = i / 8.0
		wake.append(Vector2(-58.0 + 42.0 * t, sin(t * 5.0 - phase) * 3.0 * (1.0 - t)))
	draw_polyline(wake, Color(0.25, 0.8, 0.95, 0.35), 4.0, true)
	for i in range(3):
		var x = -30.0 - i * 10.0
		var y = sin(phase - i * 1.7) * (3.0 + i * 1.5)
		draw_circle(Vector2(x, y), 2.5 - i * 0.5, Color(0.65, 0.95, 1.0, 0.65 - i * 0.15))

