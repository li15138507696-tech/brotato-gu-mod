extends Node2D

const CAPACITY = 48

class Stroke extends Node2D:
	var kind: String
	var tint: Color
	var span: Vector2
	var radius: float
	var duration: float
	var remaining: float
	var anchor: Node2D
	var slave_slot = ""

	func _draw() -> void:
		var fraction = clamp(remaining / duration, 0.0, 1.0)
		var ink = tint
		ink.a *= fraction
		match kind:
			"beam":
				draw_line(Vector2.ZERO, span, ink, 3.0, true)
			"ring":
				draw_arc(Vector2.ZERO, radius * (1.0 - 0.85 * fraction), 0.0, TAU, 40, ink, 2.0, true)
			"aura":
				draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, ink, 2.0, true)
				var angle = fraction * TAU
				for i in range(4):
					var start = angle + i * PI / 2.0
					draw_arc(Vector2.ZERO, radius * 0.88, start, start + PI / 3.0, 10, ink, 2.0, true)
			"slash", "crescent_slash":
				var sideways = span.normalized().tangent()
				var bend = min(span.length() * 0.16, 44.0)
				var points = PoolVector2Array()
				for i in range(13):
					var t = i / 12.0
					points.append(span * t + sideways * sin(PI * t) * bend)
				draw_polyline(points, ink, 4.0, true)
				if kind == "crescent_slash":
					draw_line(span * 0.16, span * 0.84, ink, 1.0, true)
			"crescent":
				draw_arc(Vector2.ZERO, radius, -1.15, 1.15, 24, ink, 3.0, true)
				draw_arc(Vector2(-radius * 0.22, 0), radius * 1.09, -0.90, 0.90, 20, ink, 1.0, true)
			"slave", "slave_rage":
				draw_circle(Vector2(0, -11), 5.0, ink)
				draw_polyline(PoolVector2Array([Vector2(-10, 0), Vector2(-6, -5), Vector2(6, -5), Vector2(10, 0), Vector2(5, 8), Vector2(-5, 8), Vector2(-10, 0)]), ink, 2.0, true)
				draw_line(Vector2(-5, 7), Vector2(-8, 15), ink, 2.0, true)
				draw_line(Vector2(5, 7), Vector2(8, 15), ink, 2.0, true)
				draw_line(Vector2(9, 3), Vector2(17, -14), ink, 2.0, true)
				if kind == "slave_rage":
					draw_arc(Vector2.ZERO, 21.0, fraction * TAU, fraction * TAU + PI, 16, ink, 2.0, true)
			"shadow", "phase":
				var ghost = ink
				ghost.a *= 0.35
				draw_circle(Vector2(0, -radius * 0.4), radius * 0.28, ghost)
				draw_arc(Vector2(0, radius * 0.21), radius * 0.53, PI, TAU, 20, ink, 2.0, true)
				draw_arc(Vector2(0, -radius * 0.4), radius * 0.28, 0.0, TAU, 20, ink, 1.5, true)
			"bear", "leopard", "falcon":
				_draw_form(ink)
			"stasis":
				draw_arc(Vector2.ZERO, radius, 0.0, TAU, 24, ink, 2.0, true)
				for i in range(6):
					var tip = Vector2.RIGHT.rotated(i * TAU / 6.0) * radius
					draw_line(tip * 0.25, tip, ink, 2.0, true)


	func _draw_form(ink: Color) -> void:
		match kind:
			"bear":
				draw_circle(Vector2(0, 4), radius * 0.46, ink)
				for i in range(4):
					draw_circle(Vector2.RIGHT.rotated(PI + i * PI / 3.0) * radius * 0.72, radius * 0.20, ink)
			"leopard":
				for i in range(3):
					var offset = Vector2((i - 1) * radius * 0.42, 0)
					draw_line(offset + Vector2(5, -radius * 0.7), offset + Vector2(-4, radius * 0.7), ink, 2.0, true)
			"falcon":
				draw_polyline(PoolVector2Array([Vector2(-radius, -radius * 0.5), Vector2.ZERO, Vector2(radius, -radius * 0.5)]), ink, 3.0, true)
				draw_line(Vector2.ZERO, Vector2(0, radius * 0.7), ink, 2.0, true)


var _active = []
var _idle = []
var _slaves = {}


func _ready() -> void:
	z_index = 1
	set_process(false)


func spawn_ring(center: Vector2, radius: float, tint: Color, duration: float = 0.35) -> void:
	_spawn("ring", center, Vector2.ZERO, radius, tint, duration)


func spawn_beam(origin: Vector2, target: Vector2, tint: Color, duration: float = 0.2) -> void:
	_spawn("beam", origin, target - origin, 0.0, tint, duration)


func spawn_aura(center: Vector2, radius: float, tint: Color, duration: float, anchor: Node2D = null) -> void:
	var stroke = _spawn("aura", center, Vector2.ZERO, radius, tint, duration)
	stroke.anchor = anchor


func spawn_stasis_mark(center: Vector2, duration: float) -> void:
	_spawn("stasis", center, Vector2.ZERO, 24.0, Color(0.79, 0.57, 1.0), duration)


func spawn_slash(origin: Vector2, target: Vector2, tint: Color, crescent: bool = false) -> void:
	_spawn("crescent_slash" if crescent else "slash", origin, target - origin, 0.0, tint, 0.32)


func spawn_glyph(kind: String, center: Vector2, radius: float, tint: Color, duration: float, anchor: Node2D = null) -> void:
	var stroke = _spawn(kind, center, Vector2.ZERO, radius, tint, duration)
	stroke.anchor = anchor


func show_slave(index: int, slot: int, center: Vector2, raging: bool) -> void:
	var key = "%d:%d" % [index, slot]
	var tint = Color(1.0, 0.5, 0.26) if raging else Color(0.83, 0.60, 0.37)
	var kind = "slave_rage" if raging else "slave"
	var stroke = _slaves.get(key)
	if stroke == null:
		stroke = _spawn(kind, center, Vector2.ZERO, 0.0, tint, 0.22)
		stroke.slave_slot = key
		_slaves[key] = stroke
	stroke.kind = kind
	stroke.tint = tint
	stroke.global_position = center
	stroke.remaining = stroke.duration
	stroke.update()


func clear_slaves(index: int) -> void:
	var prefix = "%d:" % index
	for key in _slaves.keys():
		if key.begins_with(prefix):
			var stroke = _slaves[key]
			_slaves.erase(key)
			_active.erase(stroke)
			remove_child(stroke)
			stroke.slave_slot = ""
			_idle.append(stroke)


func _spawn(kind: String, center: Vector2, span: Vector2, radius: float, tint: Color, duration: float) -> Node2D:
	var stroke
	if _active.size() >= CAPACITY:
		stroke = _active.pop_front()
		_slaves.erase(stroke.slave_slot)
		stroke.slave_slot = ""
	else:
		stroke = Stroke.new() if _idle.empty() else _idle.pop_back()
		add_child(stroke)
	stroke.global_position = center
	stroke.kind = kind
	stroke.anchor = null
	stroke.span = span
	stroke.radius = radius
	stroke.tint = tint
	stroke.duration = max(0.01, duration)
	stroke.remaining = stroke.duration
	stroke.update()
	_active.append(stroke)
	set_process(true)
	return stroke


func _process(delta: float) -> void:
	for stroke in _active.duplicate():
		stroke.remaining -= delta
		if stroke.remaining <= 0.0:
			_active.erase(stroke)
			_slaves.erase(stroke.slave_slot)
			stroke.slave_slot = ""
			remove_child(stroke)
			_idle.append(stroke)
		else:
			if is_instance_valid(stroke.anchor):
				stroke.global_position = stroke.anchor.global_position
			stroke.update()
	set_process(not _active.empty())


func clear() -> void:
	for stroke in _active:
		remove_child(stroke)
		stroke.queue_free()
	for stroke in _idle:
		stroke.queue_free()
	_active.clear()
	_slaves.clear()
	_idle.clear()
	set_process(false)


func _exit_tree() -> void:
	for stroke in _idle:
		stroke.queue_free()
	_idle.clear()
	_slaves.clear()
