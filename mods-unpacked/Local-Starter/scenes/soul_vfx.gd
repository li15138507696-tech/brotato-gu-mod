extends Node2D

const AURA_NAME = "CharmedSoulAura"


static func caster_position(battle_parent: Node, ally: Node2D, player_index: int) -> Vector2:
	if is_instance_valid(battle_parent) and battle_parent is Main:
		var players = battle_parent._players
		if player_index >= 0 and player_index < players.size() and is_instance_valid(players[player_index]):
			return players[player_index].global_position
	return ally.global_position if is_instance_valid(ally) else Vector2.ZERO


static func spawn_conversion(ally: Node2D, caster_pos: Vector2) -> void:
	if not is_instance_valid(ally) or not ally.is_inside_tree() or ally.is_queued_for_deletion():
		return
	var battle_parent = ally.get_parent()
	if not is_instance_valid(battle_parent) or battle_parent.is_queued_for_deletion():
		return
	if not ally.has_node(AURA_NAME):
		var aura = SoulEffect.new()
		aura.name = AURA_NAME
		aura.mode = SoulEffect.AURA
		aura.show_behind_parent = true
		aura.ally = weakref(ally)
		ally.add_child(aura)
	var effect = SoulEffect.new()
	effect.mode = SoulEffect.CONVERSION
	effect.caster_pos = caster_pos
	effect.z_index = 12
	effect.ally = weakref(ally)
	battle_parent.add_child(effect)
	effect.global_position = ally.global_position


static func spawn_detonation(battle_parent: Node, pos: Vector2, radius: float = 100.0) -> void:
	if not is_instance_valid(battle_parent) or not battle_parent.is_inside_tree() or battle_parent.is_queued_for_deletion() or radius <= 0.0:
		return
	var effect = SoulEffect.new()
	effect.mode = SoulEffect.DETONATION
	effect.radius = radius
	effect.z_index = 13
	battle_parent.add_child(effect)
	effect.global_position = pos


class SoulEffect:
	extends Node2D

	const AURA = 0
	const CONVERSION = 1
	const DETONATION = 2
	const JADE = Color(0.32, 0.94, 0.80)
	const VIOLET = Color(0.58, 0.28, 0.95)
	const PALE = Color(0.82, 1.0, 0.96)

	var mode = CONVERSION
	var age = 0.0
	var radius = 100.0
	var caster_pos = Vector2.ZERO
	var ally: WeakRef

	func _process(delta: float) -> void:
		age += delta
		if mode == AURA:
			var host = ally.get_ref()
			if not is_instance_valid(host) or host.dead or not host._is_charmed:
				hide()
				queue_free()
				return
		elif age >= (0.38 if mode == CONVERSION else 0.42):
			queue_free()
			return
		elif mode == CONVERSION:
			var host = ally.get_ref() if ally != null else null
			if is_instance_valid(host) and host.is_inside_tree() and not host.dead and host._is_charmed:
				global_position = host.global_position
			else:
				ally = null
				caster_pos = Vector2.ZERO
		update()

	func _exit_tree() -> void:
		# Enemy nodes can leave the tree for pooling without being freed.
		if mode == AURA and not is_queued_for_deletion():
			queue_free()

	func _draw() -> void:
		if mode == AURA:
			_draw_aura()
		elif mode == CONVERSION:
			_draw_conversion()
		else:
			_draw_detonation()

	func _draw_aura() -> void:
		var pulse = 0.75 + 0.25 * sin(age * 5.0)
		var foot = Vector2(0, 13)
		var oval = PoolVector2Array()
		for point_index in range(33):
			var ray = Vector2.RIGHT.rotated(point_index * TAU / 32.0)
			oval.append(foot + ray * Vector2(23.0, 9.0))
		draw_polyline(oval, _tint(VIOLET, pulse * 0.62), 3.8, true)
		draw_polyline(oval, _tint(JADE, pulse * 0.76), 1.2, true)
		for flame_index in range(2):
			var ray = Vector2.RIGHT.rotated(age * 2.8 + flame_index * PI)
			var point = foot + ray * Vector2(26.0, 11.0) + Vector2(0, -6)
			_draw_flame(point, 3.3, pulse * 0.78)

	func _draw_conversion() -> void:
		var progress = clamp(age / 0.38, 0.0, 1.0)
		var fade = 1.0 - progress
		var start = to_local(caster_pos) if caster_pos != Vector2.ZERO else Vector2.ZERO
		if start.length_squared() > 0.01:
			var bend = start * 0.5 + Vector2(0, -min(58.0, start.length() * 0.22))
			var tether = PoolVector2Array()
			for point_index in range(19):
				var weight = float(point_index) / 18.0
				tether.append(start.linear_interpolate(bend, weight).linear_interpolate(bend.linear_interpolate(Vector2.ZERO, weight), weight))
			draw_polyline(tether, _tint(VIOLET, fade * 0.68), 5.2, true)
			draw_polyline(tether, _tint(JADE, fade * 0.92), 1.7, true)
		var rim = lerp(12.0, 43.0, progress)
		draw_arc(Vector2.ZERO, rim, 0.0, TAU, 36, _tint(VIOLET, fade), 2.6, true)
		for wisp_index in range(8):
			var angle = wisp_index * TAU / 8.0 + progress * 0.7
			var ray = Vector2.RIGHT.rotated(angle)
			draw_arc(Vector2.ZERO, rim - 5.0, angle - 0.18, angle + 0.18, 5, _tint(JADE, fade), 1.5, true)
			var point = ray * (rim * 0.68) + Vector2(0, -progress * (22.0 + 6.0 * (wisp_index % 3)))
			_draw_flame(point, 3.8 - progress * 1.6, fade)

	func _draw_detonation() -> void:
		var progress = clamp(age / 0.42, 0.0, 1.0)
		var collapse = clamp(progress / 0.22, 0.0, 1.0)
		if collapse < 1.0:
			draw_circle(Vector2.ZERO, radius * lerp(0.27, 0.035, collapse), Color(0.16, 0.05, 0.3, 0.88 - collapse * 0.25))
			draw_arc(Vector2.ZERO, radius * lerp(0.36, 0.06, collapse), 0.0, TAU, 36, _tint(VIOLET, 0.86), 3.0, true)
			return
		var expansion = clamp((progress - 0.22) / 0.53, 0.0, 1.0)
		var fade = 1.0 - clamp((progress - 0.22) / 0.78, 0.0, 1.0)
		var rim = radius * lerp(0.13, 1.0, 1.0 - pow(1.0 - expansion, 2.0))
		draw_arc(Vector2.ZERO, rim, 0.0, TAU, 48, Color(0.44, 0.27, 0.96, fade * 0.71), 7.0 * fade + 1.0, true)
		draw_arc(Vector2.ZERO, rim, 0.0, TAU, 48, _tint(VIOLET, fade), 1.8, true)
		draw_circle(Vector2.ZERO, radius * 0.17 * fade, _tint(PALE, fade * fade * 0.65))
		for petal_index in range(8):
			var ray = Vector2.RIGHT.rotated(petal_index * TAU / 8.0)
			var tangent = Vector2(-ray.y, ray.x)
			var root = ray * (rim * 0.43)
			var shoulder = ray * (rim * 0.68)
			var width = radius * (0.025 + 0.035 * fade)
			var tip = ray * (rim * 0.9)
			draw_colored_polygon(PoolVector2Array([root, shoulder + tangent * width, tip, shoulder - tangent * width]), _tint(JADE, fade * 0.77))
			draw_line(root, tip, _tint(PALE, fade), 1.5, true)
			var ember = ray * (rim * (0.78 + 0.035 * (petal_index % 4))) + Vector2(0, -radius * expansion * 0.16)
			draw_circle(ember, 1.2 + fade * 1.7, _tint(PALE, sqrt(fade)))

	func _draw_flame(point: Vector2, size: float, alpha: float) -> void:
		draw_colored_polygon(PoolVector2Array([point + Vector2(0, size), point + Vector2(-size, 0), point + Vector2(size * 0.35, -size * 2.7), point + Vector2(size, -size * 0.16)]), _tint(VIOLET, alpha * 0.72))
		draw_circle(point, size * 0.57, _tint(JADE, alpha))
		draw_circle(point + Vector2(0, -size * 0.2), size * 0.27, _tint(PALE, alpha))

	func _tint(color: Color, alpha: float) -> Color:
		return Color(color.r, color.g, color.b, alpha)
