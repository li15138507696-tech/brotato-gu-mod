extends Sprite

signal expired(player_index)

const COMBAT = preload("res://mods-unpacked/Local-Starter/scenes/gu_combat.gd")
const IMAGE = preload("res://mods-unpacked/Local-Starter/content/textures/fang_yuan_spectral_phantom.tres")

var player_index = 0
var damage = 1
var health = 30
var lifetime = 12.0
var attack_interval = 1.0
var shockwave = false
var elapsed = 0.0
var attack_timer = 0.0
var contact_timer = 0.0
var target: Node2D
var velocity = Vector2.ZERO
var orbit_direction = 1.0
var _done = false
var _trail = []
var _bursts = []


func _ready() -> void:
	texture = IMAGE
	modulate = Color(0.88, 0.98, 1.0, 0.72)
	orbit_direction = -1.0 if randi() % 2 == 0 else 1.0


func configure(index: int, p_damage: int, p_lifetime: float, p_attack_interval: float, p_shockwave: bool) -> void:
	player_index = index
	damage = max(1, p_damage)
	lifetime = p_lifetime
	attack_interval = p_attack_interval
	shockwave = p_shockwave


func _process(delta: float) -> void:
	elapsed += delta
	if elapsed >= lifetime or health <= 0:
		_expire()
		return
	attack_timer = max(0.0, attack_timer - delta)
	contact_timer = max(0.0, contact_timer - delta)
	if not is_instance_valid(target) or target.dead or target._pending_die or target._is_charmed:
		target = _nearest_enemy()
	if is_instance_valid(target):
		flip_h = target.global_position.x < global_position.x
		var to_target = target.global_position - global_position
		var distance = to_target.length()
		var direction = to_target.normalized() if distance > 0.0 else Vector2.RIGHT
		var desired_velocity = direction * 480.0
		if attack_timer > 0.0 and distance < 110.0:
			var tangent = Vector2(-direction.y, direction.x) * orbit_direction
			desired_velocity = tangent * 285.0 - direction * clamp((75.0 - distance) * 7.5, -165.0, 165.0)
		velocity = velocity.linear_interpolate(desired_velocity, min(1.0, delta * 13.5))
		global_position += velocity * delta
		distance = global_position.distance_to(target.global_position)
		if distance <= 40.0:
			var contact_damage = max(1, int(target.current_stats.damage))
			if attack_timer <= 0.0:
				var hit_position = target.global_position
				var dealt = COMBAT.hit_enemy(target, damage, null, player_index)
				if dealt > 0 and shockwave:
					_shock_nearby_enemies(target, hit_position)
				attack_timer = attack_interval
			if contact_timer <= 0.0:
				health -= contact_damage
				contact_timer = 0.6
	else:
		var scene = Utils.get_scene_node()
		if scene is Main and player_index < scene._players.size() and is_instance_valid(scene._players[player_index]):
			var player = scene._players[player_index]
			var idle_goal = player.global_position + Vector2.RIGHT.rotated(elapsed * 1.8 * orbit_direction) * 70.0
			var to_goal = idle_goal - global_position
			var heading = to_goal.normalized() if to_goal.length_squared() > 0.0 else Vector2.ZERO
			velocity = velocity.linear_interpolate(heading * min(255.0, to_goal.length() * 6.0), min(1.0, delta * 7.5))
			global_position += velocity * delta
	rotation = lerp_angle(rotation, clamp(velocity.x / 950.0, -0.22, 0.22) + sin(elapsed * 7.0) * 0.035, min(1.0, delta * 8.0))
	scale = Vector2(1.0 + sin(elapsed * 8.0) * 0.025, 1.0 - sin(elapsed * 8.0) * 0.025)
	modulate.a = min(0.72, max(0.0, (lifetime - elapsed) * 1.4)) * (0.94 + 0.06 * sin(elapsed * 7.0))
	if _trail.empty() or global_position.distance_squared_to(_trail.back()) >= 12.0 * 12.0:
		_trail.append(global_position)
		if _trail.size() > 6:
			_trail.pop_front()
	while not _bursts.empty() and elapsed - _bursts[0].started >= 0.24:
		_bursts.pop_front()
	update()


func _draw() -> void:
	var head = Vector2.ZERO
	for point_index in range(_trail.size() - 1, -1, -1):
		# The sprite flip is texture-only. The world trail needs the full inverse transform.
		var tail = to_local(_trail[point_index])
		var segment = head - tail
		if segment.length_squared() <= 0.01:
			continue
		var strength = float(point_index + 1) / _trail.size()
		var edge = Vector2(-segment.y, segment.x).normalized() * (2.0 + strength * 10.0)
		var tail_edge = edge * 0.55
		draw_colored_polygon(PoolVector2Array([head + edge, head - edge, tail - tail_edge, tail + tail_edge]), Color(0.45, 0.94, 1.0, strength * 0.38))
		draw_line(head, tail, Color(0.71, 1.0, 0.97, strength * 0.62), 1.3, true)
		head = tail
	for mote_index in range(2):
		var ray = Vector2.RIGHT.rotated(elapsed * 3.5 + mote_index * PI)
		var point = ray * Vector2(27.0, 14.0) + Vector2(0, -5)
		draw_circle(point, 4.8, Color(0.39, 0.88, 1.0, 0.38))
		draw_circle(point, 2.0, Color(0.81, 0.99, 1.0, 0.9))
	for burst in _bursts:
		_draw_shockwave(burst.pos, clamp((elapsed - burst.started) / 0.24, 0.0, 1.0))


func _draw_shockwave(center: Vector2, progress: float) -> void:
	var expansion = clamp(progress / 0.75, 0.0, 1.0)
	var rim = lerp(10.0, 55.0, 1.0 - pow(1.0 - expansion, 2.0))
	var alpha = 1.0 - progress
	var ring = PoolVector2Array()
	for point_index in range(41):
		var ray = Vector2.RIGHT.rotated(point_index * TAU / 40.0)
		ring.append(to_local(center + ray * rim))
	draw_polyline(ring, Color(0.17, 0.65, 1.0, alpha * 0.81), 6.0, true)
	draw_polyline(ring, Color(1.0, 0.88, 0.49, alpha), 1.8, true)
	for needle_index in range(12):
		var ray = Vector2.RIGHT.rotated(needle_index * TAU / 12.0)
		draw_line(to_local(center + ray * (rim * 0.64)), to_local(center + ray * rim), Color(0.75, 0.98, 1.0, alpha), 1.8, true)


func _exit_tree() -> void:
	_trail.clear()
	_bursts.clear()


func _nearest_enemy() -> Node2D:
	var scene = Utils.get_scene_node()
	if not scene is Main or not is_instance_valid(scene._entity_spawner):
		return null
	var nearest = null
	var distance = 600.0 * 600.0
	for enemy in scene._entity_spawner.get_all_enemies(false):
		if not is_instance_valid(enemy) or enemy.dead or enemy._pending_die or enemy._is_charmed:
			continue
		var candidate = global_position.distance_squared_to(enemy.global_position)
		if candidate < distance:
			distance = candidate
			nearest = enemy
	return nearest


func _shock_nearby_enemies(primary: Node2D, hit_position: Vector2) -> void:
	var scene = Utils.get_scene_node()
	if not scene is Main or not is_instance_valid(scene._entity_spawner):
		return
	if _bursts.size() >= 4:
		_bursts.pop_front()
	_bursts.append({"pos": hit_position, "started": elapsed})
	for enemy in scene._entity_spawner.get_all_enemies(false):
		if enemy == primary or not is_instance_valid(enemy) or enemy.dead or enemy._pending_die or enemy._is_charmed:
			continue
		if enemy.global_position.distance_squared_to(hit_position) <= 55.0 * 55.0:
			COMBAT.hit_enemy(enemy, max(1, int(round(damage * 0.3))), null, player_index)


func _expire() -> void:
	if _done:
		return
	_done = true
	emit_signal("expired", player_index)
	queue_free()
