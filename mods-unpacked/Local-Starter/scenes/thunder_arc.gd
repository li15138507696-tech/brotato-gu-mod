
extends Line2D

var elapsed = 0.0

func _ready() -> void:
	# Keep the Line2D points available to callers. The layered bolt is drawn below.
	default_color = Color(0, 0, 0, 0)

func _process(delta: float) -> void:
	elapsed += delta
	modulate.a = max(0.0, 1.0 - elapsed / 0.35)
	if elapsed >= 0.35:
		queue_free()
		return
	update()

func _draw() -> void:
	if points.size() < 2:
		return
	var origin = points[0]
	var endpoint = points[points.size() - 1]
	var displacement = endpoint - origin
	if displacement.length_squared() < 0.01:
		return
	var frame = int(elapsed * 36.0)
	var normal = displacement.tangent().normalized()
	var bolt = jagged_path(origin, endpoint, 9, min(24.0, displacement.length() * 0.17), frame)
	draw_plasma(self, bolt, 1.0, 8.5)
	for index in [2, 4, 6]:
		var joint = bolt[index]
		var side = 1.0 if (int(index / 2) + frame) % 2 == 0 else -1.0
		var fork = joint + displacement * 0.14 + normal * side * min(31.0, displacement.length() * 0.23)
		draw_plasma(self, jagged_path(joint, fork, 3, 5.0, frame + index), 0.72, 4.0)
		draw_circle(joint, 3.4, Color(0.38, 0.78, 1.0, 0.65))
		draw_circle(joint, 1.6, Color(0.92, 1.0, 1.0, 0.96))

static func jagged_path(origin: Vector2, endpoint: Vector2, segments: int, amplitude: float, phase: float) -> PoolVector2Array:
	var path = PoolVector2Array([origin])
	var displacement = endpoint - origin
	if displacement.length_squared() < 0.01:
		return path
	var normal = displacement.tangent().normalized()
	for index in range(1, segments):
		var fraction = float(index) / segments
		var noise = sin(phase * 2.71 + index * 7.83) * 0.66 + cos(phase * 1.57 - index * 3.89) * 0.34
		path.append(origin.linear_interpolate(endpoint, fraction) + normal * noise * amplitude * sin(fraction * PI))
	path.append(endpoint)
	return path

static func draw_plasma(canvas: CanvasItem, path: PoolVector2Array, opacity: float, width: float) -> void:
	if path.size() < 2 or opacity <= 0.0:
		return
	canvas.draw_polyline(path, Color(0.23, 0.14, 0.87, 0.58 * opacity), width, true)
	canvas.draw_polyline(path, Color(0.22, 0.65, 1.0, 0.80 * opacity), width * 0.53, true)
	canvas.draw_polyline(path, Color(0.86, 0.99, 1.0, opacity), max(1.0, width * 0.18), true)
