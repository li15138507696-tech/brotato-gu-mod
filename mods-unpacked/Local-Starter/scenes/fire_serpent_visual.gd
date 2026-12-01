extends Reference

const DRAGON = preload("res://mods-unpacked/Local-Starter/content/textures/fire_dragon_v2.tres")
const SNAKE = preload("res://mods-unpacked/Local-Starter/content/textures/fire_snake_attack_v2.tres")

# Spatial history is bounded and follows the head through turns.
static func seed_spine(head: Vector2, heading: float) -> Array:
	var history = []
	for index in range(35, -1, -1):
		history.append(head - Vector2.RIGHT.rotated(heading) * index * 6.0)
	return history

static func advance_spine(history: Array, head: Vector2, heading: float) -> void:
	if history.empty() or history.back().distance_to(head) > 120.0:
		history.clear()
		history.append_array(seed_spine(head, heading))
		return
	var count = 0
	while history.back().distance_to(head) >= 6.0 and count < 16:
		history.append(history.back().move_toward(head, 6.0))
		count += 1
		if history.size() > 36:
			history.pop_front()

static func _backbone(history: Array, head: Vector2, heading: float, distance: float) -> Array:
	var point = head
	for index in range(history.size() - 1, -1, -1):
		var next = history[index]
		var length = point.distance_to(next)
		if length < 0.01:
			continue
		var tangent = (point - next).angle()
		if distance <= length:
			return [point.move_toward(next, distance), tangent]
		distance -= length
		point = next
		heading = tangent
	return [point - Vector2.RIGHT.rotated(heading) * distance, heading]

static func _section(u: float, head: Vector2, heading: float, time: float, width: float, height: float, history: Array) -> Array:
	var distance = (0.87 - u) * width
	var center = head - Vector2.RIGHT.rotated(heading) * distance
	var angle = heading
	if distance > 0.0 and not history.empty():
		var sampled = _backbone(history, head, heading, distance)
		var blend = (1.0 - smoothstep(0.28, 0.75, u)) * 0.88
		var relative = (sampled[0] - head).rotated(-heading)
		relative.x = -max(distance * 0.65, abs(relative.x))
		relative.y = clamp(relative.y, -width * 0.24, width * 0.24)
		center = center.linear_interpolate(head + relative.rotated(heading), blend)
		var bend = clamp(wrapf(sampled[1] - heading, -PI, PI), -0.40, 0.40)
		angle = heading + bend * blend
	var normal = Vector2.UP.rotated(angle)
	center += normal * sin(time * 13.0 - u * 11.0) * pow(1.0 - u, 1.5) * 11.0
	var breath = 1.0 + sin(time * 7.0 - u * 5.0) * 0.055
	return [center + normal * height * 0.47 * breath, center - normal * height * 0.53 * breath]

static func draw_serpent(canvas: Node2D, head: Vector2, heading: float, time: float, size: float, claws: bool, flash: float = 0.0, history: Array = [], stretch: float = 1.0, golden: bool = true) -> void:
	var texture = DRAGON if claws else SNAKE
	var width = 204.0 * size * stretch
	var height = 136.0 * size / sqrt(stretch)
	var previous = _section(0.0, head, heading, time, width, height, history)
	var tint = Color(1.0, 0.98, 0.83, 0.96) if golden else Color(1.0, 0.59, 0.41, 0.97)
	var colors = PoolColorArray([tint.lightened(flash * 0.28)])
	var spine_points = PoolVector2Array()
	var aura = Color(1.0, 0.39, 0.055, 0.41) if golden else Color(0.98, 0.095, 0.035, 0.54)
	var inner = Color(1.0, 0.83, 0.30, 0.86) if golden else Color(1.0, 0.53, 0.19, 0.86)
	for index in range(15):
		var fraction = index / 14.0 * 0.94
		var section = _section(fraction, head, heading, time, width, height, history)
		spine_points.append(section[0].linear_interpolate(section[1], 0.47))
	for index in range(1, spine_points.size()):
		var thickness = (5.0 + index * 2.9) * size
		canvas.draw_line(spine_points[index - 1], spine_points[index], aura, thickness + 16.0 * size, true)
	for strip in range(18):
		var u0 = strip / 18.0
		var u1 = (strip + 1) / 18.0
		var next = _section(u1, head, heading, time, width, height, history)
		var points = PoolVector2Array([previous[0], next[0], next[1], previous[1]])
		var uv = PoolVector2Array([Vector2(u0, 0), Vector2(u1, 0), Vector2(u1, 1), Vector2(u0, 1)])
		# Explicit triangles tolerate tight bends; arbitrary quads can cross and
		# fail the engine's polygon triangulation when the head turns quickly.
		canvas.draw_primitive(PoolVector2Array([points[0], points[1], points[2]]), colors, PoolVector2Array([uv[0], uv[1], uv[2]]), texture)
		canvas.draw_primitive(PoolVector2Array([points[0], points[2], points[3]]), colors, PoolVector2Array([uv[0], uv[2], uv[3]]), texture)
		previous = next

	for index in range(1, 12):
		var strength = index / 12.0
		canvas.draw_line(spine_points[index - 1], spine_points[index], Color(inner.r, inner.g, inner.b, strength * 0.76), (1.0 + strength * 5.0) * size, true)
	for index in range(16):
		var life = fmod(time * 2.3 + index * 0.361, 1.0)
		var joint = spine_points[index % 11]
		var side = -1.0 if index % 2 == 0 else 1.0
		var offset = Vector2(-life * 22.0, side * (5.0 + life * 17.0)).rotated(heading) * size
		var ember = joint + offset
		var opacity = sin(life * PI) * 0.87
		canvas.draw_line(ember, ember + Vector2.RIGHT.rotated(heading) * (3.0 + life * 6.0), Color(inner.r, inner.g, inner.b, opacity), 1.6 * size, true)
	var forward = Vector2.RIGHT.rotated(heading) * size
	var normal = forward.tangent()
	for side in [-1, 1]:
		var crest = head - forward * 4.0 + normal * side * 9.0
		var tip = crest - forward * 24.0 + normal * side * (8.0 + sin(time * 16.0 + side) * 3.0)
		canvas.draw_colored_polygon(PoolVector2Array([crest + forward * 10.0, tip, crest - normal * side * 4.0]), aura)
		canvas.draw_line(tip, crest + forward * 10.0, inner, 1.5 * size, true)
	if flash > 0.0:
		var jaw = head + forward * 22.0
		for side in [-1, 1]:
			var endpoint = jaw + forward * (19.0 + flash * 16.0) + normal * side * flash * 10.0
			canvas.draw_line(jaw, endpoint, Color(aura.r, aura.g, aura.b, flash * 0.65), 8.0 * size, true)
			canvas.draw_line(jaw, endpoint, Color(1.0, 0.89, 0.54, flash), 2.3 * size, true)
