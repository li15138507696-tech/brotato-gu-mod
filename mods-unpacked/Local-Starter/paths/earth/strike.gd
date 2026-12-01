extends Node2D

const COMBAT = preload("res://mods-unpacked/Local-Starter/scenes/gu_combat.gd")
const FANG_STATE = preload("res://mods-unpacked/Local-Starter/systems/fang_yuan_state.gd")
const FIELD = preload("res://mods-unpacked/Local-Starter/paths/earth/field.gd")
const SLOW = preload("res://mods-unpacked/Local-Starter/paths/water/slow.gd")
const DRAGON_TEXTURE = preload("res://mods-unpacked/Local-Starter/paths/earth/strike_texture.tres")
const DURATION = 0.42
const END_BURST_RADIUS = 95.0
var battle
var caster
var weapon
var elapsed = 0.0
var hit = {}
var tremor_count = 0

static func eligible(enemy) -> bool:
	return is_instance_valid(enemy) and enemy is Enemy and enemy.is_inside_tree() and not enemy.is_queued_for_deletion() and not enemy.dead and not enemy._pending_die and not enemy._is_charmed and not enemy._prevent_targeting

func setup(b, p, w, angle) -> void:
	battle = b
	caster = p
	weapon = w
	global_position = p.global_position
	rotation = angle
	z_as_relative = false
	z_index = 1

func _physics_process(delta: float) -> void:
	if not is_instance_valid(battle) or battle._cleaning_up or not is_instance_valid(caster) or caster.dead or caster.cleaning_up or not is_instance_valid(weapon) or not caster.current_weapons.has(weapon) or not is_instance_valid(battle._entity_spawner):
		queue_free()
		return
	var old = elapsed / DURATION * weapon.current_stats.max_range
	elapsed = min(DURATION, elapsed + delta)
	var front = elapsed / DURATION * weapon.current_stats.max_range
	var breakthrough = FANG_STATE.get_marks(caster.player_index, "earth") >= 75
	var half_width = 88.0 if breakthrough else 70.0
	var enemies = battle._entity_spawner.get_all_enemies(false)
	for enemy in enemies:
		if not eligible(enemy) or hit.has(enemy.get_instance_id()):
			continue
		var local = (enemy.global_position - global_position).rotated(-rotation)
		if local.x >= old - 26.0 and local.x <= front + 26.0 and abs(local.y) <= half_width:
			hit[enemy.get_instance_id()] = true
			var impact_position = enemy.global_position
			var dealt = COMBAT.hit_enemy(enemy, weapon.current_stats.damage, weapon, caster.player_index)
			if dealt > 0:
				SLOW.apply(enemy)
				RunData.manage_life_steal(weapon.current_stats, caster.player_index)
				if breakthrough and tremor_count < 2:
					tremor_count += 1
					_tremor(enemies, enemy, impact_position, dealt)
	update()
	if elapsed >= DURATION:
		_end_burst(enemies)
		queue_free()

func _tremor(enemies: Array, primary, impact_position: Vector2, dealt: int) -> void:
	var damage = int(max(1, round(dealt * 0.55)))
	var remaining = 6
	for enemy in enemies:
		if enemy == primary or not eligible(enemy) or impact_position.distance_squared_to(enemy.global_position) > 110.0 * 110.0:
			continue
		if COMBAT.hit_enemy(enemy, damage, weapon, caster.player_index) > 0:
			SLOW.apply(enemy)
		remaining -= 1
		if remaining == 0:
			break


func _end_burst(enemies: Array) -> void:
	var end_point = global_position + Vector2.RIGHT.rotated(rotation) * float(weapon.current_stats.max_range)
	var quake = FIELD.new()
	battle.add_child(quake)
	quake.setup_quake(battle, end_point, END_BURST_RADIUS)
	var burst_damage = int(max(1, round(weapon.current_stats.damage * 0.50)))
	for enemy in enemies:
		if not eligible(enemy) or end_point.distance_squared_to(enemy.global_position) > END_BURST_RADIUS * END_BURST_RADIUS:
			continue
		if COMBAT.hit_enemy(enemy, burst_damage, weapon, caster.player_index) > 0:
			SLOW.apply(enemy)

func _draw() -> void:
	if not is_instance_valid(weapon):
		return
	var progress = elapsed / DURATION
	var reach = float(weapon.current_stats.max_range)
	var x = progress * reach
	if x < 0.5:
		return
	var fade = clamp((1.0 - progress) * 3.0, 0.0, 1.0)
	_draw_trench(x, fade)
	_draw_dragon(x, fade)
	_draw_front(x, progress, fade)
	_draw_debris(x, reach, progress, fade)


func _draw_trench(x: float, fade: float) -> void:
	var segment_count = int(clamp(ceil(x / 18.0), 1.0, 24.0))
	for side in [-1.0, 1.0]:
		var ridge = PoolVector2Array()
		var old_core = Vector2.ZERO
		var old_ridge = Vector2.ZERO
		var old_edge = Vector2.ZERO
		for i in range(segment_count + 1):
			var px = x * float(i) / segment_count
			var verge = min(1.0, px / 18.0) * min(1.0, (x - px + 4.0) / 20.0)
			var variation = sin(i * 5.1 + side * 1.4)
			var core = Vector2(px, side * (3.5 + variation * 1.7) * verge)
			var lip = Vector2(px, side * (13.0 + variation * 6.0) * verge)
			var edge = Vector2(px, side * (23.0 + variation * 6.0 + (i % 2) * 3.0) * verge)
			if i == 1:
				draw_colored_polygon(PoolVector2Array([old_core, Vector2(px, 0), core]), Color(0.075, 0.042, 0.027, 0.70 * fade))
				draw_colored_polygon(PoolVector2Array([old_core, core, lip]), Color(0.29, 0.15, 0.07, 0.64 * fade))
				draw_colored_polygon(PoolVector2Array([old_ridge, lip, edge]), Color(0.48, 0.30, 0.13, 0.42 * fade))
			elif i > 1:
				draw_colored_polygon(PoolVector2Array([Vector2(old_core.x, 0), Vector2(px, 0), core, old_core]), Color(0.075, 0.042, 0.027, 0.70 * fade))
				draw_colored_polygon(PoolVector2Array([old_core, core, lip, old_ridge]), Color(0.24 + (i % 3) * 0.045, 0.14, 0.065, 0.64 * fade))
				draw_colored_polygon(PoolVector2Array([old_ridge, lip, edge, old_edge]), Color(0.42 + (i % 2) * 0.12, 0.27, 0.11, 0.46 * fade))
			ridge.append(lip)
			old_core = core
			old_ridge = lip
			old_edge = edge
		draw_polyline(ridge, Color(0.82, 0.54, 0.24, (0.42 if side < 0.0 else 0.27) * fade), 1.8, true)


func _draw_dragon(x: float, fade: float) -> void:
	var texture_size = DRAGON_TEXTURE.get_size()
	if texture_size.x <= 0.0 or texture_size.y <= 0.0:
		return
	var scale_factor = clamp(0.28 + x / 1250.0, 0.28, 0.39)
	var displayed_width = texture_size.x * scale_factor
	var reveal_width = min(displayed_width, x + 30.0)
	var source_width = reveal_width / scale_factor
	var displayed_height = texture_size.y * scale_factor
	var opening = clamp(x / 33.0, 0.0, 1.0)
	var leading_edge = x + 12.0
	var region = Rect2(texture_size.x - source_width, 0, source_width, texture_size.y)
	var destination = Rect2(leading_edge - reveal_width, -displayed_height * 0.58, reveal_width, displayed_height)
	draw_texture_rect_region(DRAGON_TEXTURE, destination, region, Color(1, 1, 1, fade * opening * 0.78))


func _draw_front(x: float, progress: float, fade: float) -> void:
	for ring in range(2):
		var points = PoolVector2Array()
		var spread = 23.0 + progress * 14.0 + ring * 9.0
		for i in range(13):
			var angle = lerp(-1.28, 1.28, float(i) / 12.0)
			points.append(Vector2(x - 7.0 + cos(angle) * (13.0 + ring * 6.0), sin(angle) * spread))
		var energy = (0.55 if ring == 0 else 0.25) * fade
		draw_polyline(points, Color(0.94, 0.65, 0.28, energy), 2.6 - ring, true)


func _draw_debris(x: float, reach: float, progress: float, fade: float) -> void:
	for i in range(16):
		var at_front = i >= 12
		var birth = float(i) / 29.0 if not at_front else 0.0
		var flight = (progress - birth) / 0.66
		if not at_front and (flight <= 0.0 or flight >= 1.0):
			continue
		if at_front:
			flight = fposmod(progress * 2.0 + (i - 12) * 0.23, 1.0)
		var side = -1.0 if i % 2 == 0 else 1.0
		var arc = sin(flight * PI)
		var origin_x = x - (i - 12) * 6.0 if at_front else birth * reach
		var ground = Vector2(clamp(origin_x + flight * (18.0 if at_front else 9.0), 0.0, x + 20.0), side * (12.0 + flight * (16.0 + (i % 3) * 6.0)))
		var alpha = fade * (1.0 - flight)
		draw_circle(ground, 2.0 + flight * 8.0, Color(0.73, 0.49, 0.24, 0.21 * alpha))
		var center = ground + Vector2.UP * (arc * (12.0 + (i % 4) * 5.0))
		var size = (3.0 + (i % 3)) * (1.0 - flight * 0.45)
		var axis = Vector2.RIGHT.rotated(i * 1.9 + flight * 3.0) * size
		var normal = Vector2(-axis.y, axis.x)
		var peak = center - normal * 0.82
		draw_colored_polygon(PoolVector2Array([center - axis, peak, center + axis * 0.77, center + normal * 0.63]), Color(0.30, 0.18, 0.08, 0.82 * alpha))
		draw_colored_polygon(PoolVector2Array([center - axis, peak, center + axis * 0.2]), Color(0.80, 0.56, 0.27, 0.86 * alpha))
