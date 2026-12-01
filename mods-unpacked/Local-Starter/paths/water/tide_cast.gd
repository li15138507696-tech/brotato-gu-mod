extends Node2D

const COMBAT = preload("res://mods-unpacked/Local-Starter/scenes/gu_combat.gd")
const SLOW = preload("res://mods-unpacked/Local-Starter/paths/water/slow.gd")
const FANG_STATE = preload("res://mods-unpacked/Local-Starter/systems/fang_yuan_state.gd")
const BODY_TEX = preload("res://mods-unpacked/Local-Starter/paths/water/tide_body_tex.tres")
const TRAVEL = 400.0
const HALF_WIDTH = 90.0
const DURATION = 2.0
var battle
var caster
var direction = Vector2.RIGHT
var elapsed = 0.0
var seen = [{}, {}]


static func has_components(player) -> bool:
	var surge = false
	var arrow = false
	for weapon in player.current_weapons:
		if is_instance_valid(weapon):
			surge = surge or weapon.weapon_id == "weapon_ri_water_surge"
			arrow = arrow or weapon.weapon_id == "weapon_ri_spiral_water_arrow"
	return surge and arrow


static func eligible(enemy) -> bool:
	if not is_instance_valid(enemy) or not enemy is Enemy or not enemy.is_inside_tree() or enemy.is_queued_for_deletion() or enemy.dead or enemy._pending_die or enemy._is_charmed or enemy._prevent_targeting:
		return false
	return enemy.filename.to_lower().find("tree") < 0 and (enemy.stats == null or enemy.stats.resource_path.to_lower().find("tree") < 0)


func setup(b, p, aim: Vector2) -> void:
	battle = b
	caster = p
	direction = aim.normalized() if aim.length_squared() > 0.001 else Vector2.RIGHT
	global_position = p.global_position
	rotation = direction.angle()
	z_index = 30


func _physics_process(delta: float) -> void:
	if not is_instance_valid(battle) or battle._cleaning_up or not is_instance_valid(caster) or caster.dead or caster._pending_die or caster.cleaning_up or not has_components(caster) or RunData.get_nb_item(Keys.generate_hash("item_ri_water_armor"), caster.player_index) <= 0:
		queue_free()
		return
	var old = elapsed
	elapsed = min(DURATION, elapsed + delta)
	if old < 1.0:
		hit_interval(old * TRAVEL, min(elapsed, 1.0) * TRAVEL, 0)
	if elapsed > 1.0:
		hit_interval((DURATION - elapsed) * TRAVEL, (DURATION - max(old, 1.0)) * TRAVEL, 1)
	update()
	if elapsed >= DURATION:
		queue_free()


func hit_interval(low: float, high: float, phase: int) -> void:
	for enemy in battle._entity_spawner.get_all_enemies(false):
		if not eligible(enemy) or seen[phase].has(enemy.get_instance_id()):
			continue
		var offset = (enemy.global_position - global_position).rotated(-rotation)
		if offset.x < low - 16.0 or offset.x > high + 16.0 or abs(offset.y) > HALF_WIDTH + 16.0:
			continue
		seen[phase][enemy.get_instance_id()] = true
		var elemental = Utils.get_stat(Keys.stat_elemental_damage_hash, caster.player_index)
		var percent = Utils.get_stat(Keys.stat_percent_damage_hash, caster.player_index)
		var damage = max(1, int(round(max(1.0, 20.0 + elemental) * max(0.0, 1.0 + percent / 100.0))))
		damage = FANG_STATE.scale_damage(damage, caster.player_index, "water")
		var dealt = COMBAT.hit_enemy(enemy, damage, null, caster.player_index)
		if dealt > 0:
			SLOW.apply(enemy, caster.player_index)
			if not enemy._pending_die:
				enemy.knockback_vector = direction * (8.0 if phase == 0 else -8.0)


func _draw() -> void:
	var progress = elapsed if elapsed <= 1.0 else DURATION - elapsed
	var x = TRAVEL * clamp(progress, 0.0, 1.0)
	var alpha = clamp(min(elapsed / 0.12, (DURATION - elapsed) / 0.2), 0.0, 1.0)
	if elapsed <= 1.0:
		draw_crest(x, alpha)
	else:
		draw_return(x, alpha)


func crest_edge(y: float) -> float:
	var v = y / HALF_WIDTH
	return -20.0 * abs(v) + 8.0 * sin(y * 0.075 - elapsed * 9.0) + 4.0 * sin(y * 0.16 + elapsed * 13.0) + 7.0 * sin(v * 2.5 + 0.6)


func draw_tapered(points: PoolVector2Array, color: Color, width: float) -> void:
	var polygon = PoolVector2Array()
	for i in range(points.size()):
		var tangent = points[min(i + 1, points.size() - 1)] - points[max(i - 1, 0)]
		var normal = Vector2(-tangent.y, tangent.x).normalized()
		var taper = sin(PI * i / float(points.size() - 1))
		polygon.append(points[i] + normal * width * taper * 0.5)
	for i in range(points.size() - 1, -1, -1):
		var tangent = points[min(i + 1, points.size() - 1)] - points[max(i - 1, 0)]
		var normal = Vector2(-tangent.y, tangent.x).normalized()
		var taper = sin(PI * i / float(points.size() - 1))
		polygon.append(points[i] - normal * width * taper * 0.5)
	draw_colored_polygon(polygon, color)


func draw_crest(x: float, alpha: float) -> void:
	var body = PoolVector2Array()
	for i in range(33):
		var y = lerp(-88.0, 88.0, i / 32.0)
		body.append(Vector2(x + crest_edge(y), y))
	for i in range(32, -1, -1):
		var y = lerp(-88.0, 88.0, i / 32.0)
		var taper = pow(max(0.0, 1.0 - abs(y) / 90.0), 0.55)
		body.append(Vector2(x + crest_edge(y) - 12.0 - taper * (82.0 + 9.0 * sin(y * 0.08 + elapsed * 8.0)), y))
	draw_colored_polygon(body, Color(0.03, 0.37, 0.49, 0.62 * alpha))
	draw_texture_rect(BODY_TEX, Rect2(Vector2(x - 194.0, -62.0), Vector2(248.0, 124.0)), false, Color(0.74, 1.0, 0.96, 0.68 * alpha))
	for band in range(8):
		var y = -68.0 + band * 19.0
		var pts = PoolVector2Array()
		for j in range(17):
			var u = j / 16.0
			var px = x - 75.0 + 67.0 * u + 5.0 * sin(elapsed * 9.0 + band * 2.0)
			var py = y + sin(u * 6.0 - elapsed * 8.0 + band * 1.7) * (3.0 + 4.0 * u)
			pts.append(Vector2(px, py))
		draw_tapered(pts, Color(0.12 + 0.03 * (band % 3), 0.72, 0.75, 0.35 * alpha), 5.0 + (band % 3) * 2.0)
	for band in range(5):
		var pts = PoolVector2Array()
		var y0 = -70.0 + band * 33.0
		for j in range(13):
			var y = y0 + j * 1.85
			pts.append(Vector2(x + crest_edge(y) - 3.0 - 2.0 * sin(j * 0.9 + band), y))
		draw_polyline(pts, Color(0.52, 0.94, 0.91, 0.7 * alpha), 6.0, true)
		draw_polyline(pts, Color(0.9, 1.0, 0.98, 0.85 * alpha), 2.0, true)
	for i in range(12):
		var cycle = fposmod(elapsed * (1.2 + (i % 3) * 0.15) + i * 0.173, 1.0)
		var y = -83.0 + fposmod(i * 47.0, 166.0)
		var px = x + crest_edge(y) + 6.0 + cycle * cycle * (18.0 + (i % 4) * 5.0)
		draw_circle(Vector2(px, y + sin(i * 8.0) * cycle * 9.0), 1.2 + (i % 3) * 0.65, Color(0.75, 1.0, 0.98, (1.0 - cycle) * 0.75 * alpha))


func draw_return(x: float, alpha: float) -> void:
	var turn = elapsed - 1.0
	var width = lerp(57.0, 22.0, turn)
	for band in range(9):
		var pts = PoolVector2Array()
		var side = (band - 4) / 4.0
		for j in range(25):
			var u = j / 24.0
			var px = x + u * 145.0
			var py = side * width * pow(u, 0.72) + sin(u * 7.0 - elapsed * 10.0 + band * 0.9) * (2.0 + 6.0 * u)
			pts.append(Vector2(px, py))
		var tint = Color(0.05, 0.57, 0.63, 0.3 * alpha) if band % 2 == 0 else Color(0.26, 0.84, 0.81, 0.38 * alpha)
		draw_tapered(pts, tint, 15.0 - abs(side) * 5.0)
	for i in range(3):
		var pts = PoolVector2Array()
		for j in range(20):
			var u = j / 19.0
			var theta = i * 2.05 + u * (2.4 + i * 0.27) - elapsed * (7.0 + i * 0.25)
			var radius = 5.0 + u * (17.0 + i * 3.0 + 9.0 * turn)
			pts.append(Vector2(x + cos(theta) * radius, sin(theta) * radius * 0.65))
		draw_polyline(pts, Color(0.73, 0.99, 0.96, 0.58 * alpha), 2.2, true)
