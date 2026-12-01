extends Node2D

const COMBAT = preload("res://mods-unpacked/Local-Starter/scenes/gu_combat.gd")
const TARGETS = preload("res://mods-unpacked/Local-Starter/paths/water/dragon_cast.gd")
const FAN_HALF_ANGLE = PI / 8.0
const SPIN_TIME = 1.5
const REHIT_TIME = 0.5
const HIT_RADIUS = 17.0
const MIN_RETURN_SPEED = 1100.0
const MAX_RETURN_TIME = 3.0
const BODY = PoolVector2Array([Vector2(-22, 0), Vector2(-8, -10), Vector2(7, -8), Vector2(24, 0), Vector2(7, 8), Vector2(-8, 10)])
const LIGHT_HALF = PoolVector2Array([Vector2(-17, 0), Vector2(-6, -7), Vector2(6, -6), Vector2(19, 0)])

enum {OUTBOUND, SPINNING, RETURNING}

var leaves = []
var phase = OUTBOUND
var battle: Node
var caster: Node
var weapon: Node
var damage = 0
var outbound_speed = 0.0
var age = 0.0
var phase_time = 0.0


func setup(scene: Node, player: Node, source: Node, origin: Vector2, aim: float) -> void:
	battle = scene
	caster = player
	weapon = source
	damage = int(source.current_stats.damage)
	outbound_speed = max(1.0, float(source.current_stats.projectile_speed))
	var leaf_count = max(1, int(source.current_stats.nb_projectiles))
	var flight_range = max(1.0, float(source.current_stats.max_range))
	for index in range(leaf_count):
		var offset = lerp(-FAN_HALF_ANGLE, FAN_HALF_ANGLE, float(index) / (leaf_count - 1)) if leaf_count > 1 else 0.0
		var direction = Vector2.RIGHT.rotated(aim + offset)
		leaves.append({
			"position": origin, "endpoint": origin + direction * flight_range,
			"angle": aim + offset, "hits": {}, "returned": false
		})
	z_index = 18
	update()


func _physics_process(delta: float) -> void:
	if not is_instance_valid(battle) or battle._cleaning_up or not is_instance_valid(battle._entity_spawner) or not is_instance_valid(caster) or caster.dead or caster.cleaning_up or not is_instance_valid(weapon) or not caster.current_weapons.has(weapon):
		queue_free()
		return
	age += delta
	phase_time += delta
	var owner_position = caster.global_position
	var settled = true
	var segments = []
	for leaf in leaves:
		if leaf.returned:
			continue
		var previous = leaf.position
		match phase:
			OUTBOUND:
				leaf.position = previous.move_toward(leaf.endpoint, outbound_speed * delta)
				settled = settled and leaf.position == leaf.endpoint
			SPINNING:
				leaf.angle += 17.0 * delta
			RETURNING:
				leaf.position = previous.move_toward(owner_position, max(MIN_RETURN_SPEED, outbound_speed * 1.5) * delta)
				if leaf.position != previous:
					leaf.angle = previous.direction_to(leaf.position).angle()
				leaf.returned = leaf.position == owner_position
				settled = settled and leaf.returned
		segments.append([leaf, previous])
	_hit_enemies(segments)
	match phase:
		OUTBOUND:
			if settled:
				phase = SPINNING
				phase_time = 0.0
		SPINNING:
			if phase_time >= SPIN_TIME:
				phase = RETURNING
				phase_time = 0.0
		RETURNING:
			if settled or phase_time >= MAX_RETURN_TIME:
				queue_free()
	update()


func _hit_enemies(segments: Array) -> void:
	for enemy in battle._entity_spawner.get_all_enemies(false):
		if not TARGETS.eligible(enemy):
			continue
		var point = enemy.global_position
		var radius = HIT_RADIUS + TARGETS.enemy_radius(enemy)
		var id = enemy.get_instance_id()
		for segment in segments:
			var leaf = segment[0]
			if float(leaf.hits.get(id, 0.0)) > age or not _touches(point, segment[1], leaf.position, radius):
				continue
			leaf.hits[id] = age + REHIT_TIME
			if COMBAT.hit_enemy(enemy, damage, weapon, caster.player_index) > 0:
				RunData.manage_life_steal(weapon.current_stats, caster.player_index)
			if enemy._pending_die:
				break


func _touches(point: Vector2, start: Vector2, finish: Vector2, radius: float) -> bool:
	if point.x < min(start.x, finish.x) - radius or point.x > max(start.x, finish.x) + radius or point.y < min(start.y, finish.y) - radius or point.y > max(start.y, finish.y) + radius:
		return false
	var closest = start if start == finish else Geometry.get_closest_point_to_segment_2d(point, start, finish)
	return point.distance_squared_to(closest) <= radius * radius


func _draw() -> void:
	for leaf in leaves:
		if leaf.returned:
			continue
		draw_set_transform(to_local(leaf.position), leaf.angle, Vector2.ONE)
		if phase != SPINNING:
			draw_line(Vector2(-34, 0), Vector2(-5, 0), Color(0.4, 0.8, 0.23, 0.5), 5.0, true)
		draw_colored_polygon(BODY, Color(0.16, 0.55, 0.31))
		draw_colored_polygon(LIGHT_HALF, Color(0.53, 0.78, 0.32))
		draw_line(Vector2(-20, 0), Vector2(20, 0), Color(0.88, 0.98, 0.58), 2.0, true)
