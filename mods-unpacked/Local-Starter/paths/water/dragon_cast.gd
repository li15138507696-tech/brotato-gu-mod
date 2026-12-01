extends Node2D

const COMBAT = preload("res://mods-unpacked/Local-Starter/scenes/gu_combat.gd")
const SLOW = preload("res://mods-unpacked/Local-Starter/paths/water/slow.gd")
const FANG_STATE = preload("res://mods-unpacked/Local-Starter/systems/fang_yuan_state.gd")
const DRAGON_TEX = preload("res://mods-unpacked/Local-Starter/paths/water/dragon_sweep_tex.tres")
const DURATION = 0.50
const SWEEP_HALF_ARC = 1.05
const TORSO_OFFSET = Vector2(0, -24)

var battle
var caster
var weapon
var aim = 0.0
var elapsed = 0.0
var sweep_dir = 1.0
var orient_sign = 1.0
var expanded_sweep = false
var hit = {}
var bursts = []
var claw_texture = null


static func eligible(enemy) -> bool:
	return is_instance_valid(enemy) and enemy is Enemy and enemy.is_inside_tree() and not enemy.is_queued_for_deletion() and not enemy.dead and not enemy._pending_die and not enemy._is_charmed and not enemy._prevent_targeting


static func enemy_radius(enemy) -> float:
	if is_instance_valid(enemy) and "_hurtbox" in enemy and is_instance_valid(enemy._hurtbox):
		var col = enemy._hurtbox._collision if "_collision" in enemy._hurtbox else enemy._hurtbox.get_node_or_null("Collision")
		if is_instance_valid(col) and col.shape != null:
			var s = col.shape
			if s is CircleShape2D:
				return clamp(s.radius, 8.0, 96.0)
			if s is CapsuleShape2D:
				return clamp(s.radius, 8.0, 96.0)
			if s is RectangleShape2D:
				return clamp(max(s.extents.x, s.extents.y), 8.0, 96.0)
	return 16.0


func setup(b, p, w, angle) -> void:
	battle = b
	caster = p
	weapon = w
	aim = angle
	sweep_dir = -1.0 if (is_instance_valid(w) and (w._nb_shots_taken % 2) == 1) else 1.0
	orient_sign = 1.0 if cos(aim) >= 0.0 else -1.0
	expanded_sweep = FANG_STATE.get_marks(caster.player_index, "water") >= 75
	z_index = 20
	global_position = caster.global_position + TORSO_OFFSET
	bursts = []


func _sweep_angle() -> float:
	var p = clamp(elapsed / DURATION, 0.0, 1.0)
	var eased = 1.0 - pow(1.0 - p, 2.2)
	return aim + lerp(-SWEEP_HALF_ARC * sweep_dir, SWEEP_HALF_ARC * sweep_dir, eased)


func _physics_process(delta: float) -> void:
	if not is_instance_valid(battle) or battle._cleaning_up or not is_instance_valid(caster) or caster.dead or caster.cleaning_up or not is_instance_valid(weapon) or not caster.current_weapons.has(weapon):
		queue_free()
		return
	elapsed += delta
	global_position = caster.global_position + TORSO_OFFSET
	for burst in bursts:
		burst.age += delta
	while not bursts.empty() and bursts[0].age >= 0.24:
		bursts.pop_front()

	var sweep_angle = _sweep_angle()
	var max_r = float(weapon.current_stats.max_range)
	if expanded_sweep:
		max_r *= 1.15
	for enemy in battle._entity_spawner.get_all_enemies(false):
		if not eligible(enemy) or hit.has(enemy.get_instance_id()):
			continue
		var r = enemy_radius(enemy)
		var offset = enemy.global_position - global_position
		var dist = offset.length()
		var angular_tol = 0.34 + atan2(r, max(dist, 24.0))
		if expanded_sweep:
			angular_tol += 0.14
		if dist <= max_r + r and (dist <= r + 36.0 or abs(wrapf(offset.angle() - sweep_angle, -PI, PI)) <= angular_tol):
			hit[enemy.get_instance_id()] = true
			var dealt = COMBAT.hit_enemy(enemy, weapon.current_stats.damage, weapon, caster.player_index)
			if dealt > 0:
				SLOW.apply(enemy, caster.player_index)
				RunData.manage_life_steal(weapon.current_stats, caster.player_index)
				if bursts.size() < 14:
					bursts.append({"pos": to_local(enemy.global_position), "age": 0.0})

	update()
	if elapsed >= DURATION:
		queue_free()


func _spine_center(u: float, sweep_angle: float, radius: float) -> Vector2:
	var arc_span = 1.28
	var theta = sweep_angle - arc_span * sweep_dir * (1.0 - u)
	var rad = radius * lerp(0.42, 0.96, pow(u, 0.72))
	var base = Vector2(cos(theta), sin(theta)) * rad
	var normal = Vector2(-sin(theta), cos(theta))
	return base + normal * sin(u * 9.0 - elapsed * 16.0) * (1.0 - u * 0.65) * 9.0


func _draw() -> void:
	if not is_instance_valid(weapon):
		return
	var alpha = clamp(min(elapsed / 0.06, (DURATION - elapsed) / 0.14), 0.0, 1.0)
	var sweep_angle = _sweep_angle()
	var start_angle = aim - SWEEP_HALF_ARC * sweep_dir
	var radius = clamp(float(weapon.current_stats.max_range) * 0.88, 120.0, 220.0)
	if expanded_sweep:
		radius *= 1.15

	# Translucent sweeping water wake ribbon behind dragon head
	var wake_pts = PoolVector2Array()
	var wake_steps = 12
	for i in range(wake_steps + 1):
		var frac = i / float(wake_steps)
		var ang = lerp(start_angle, sweep_angle, frac)
		wake_pts.append(Vector2(cos(ang), sin(ang)) * (radius * lerp(0.55, 0.98, frac)))
	if wake_pts.size() >= 2:
		draw_polyline(wake_pts, Color(0.02, 0.22, 0.55, 0.28 * alpha), 55.0, true)
		draw_polyline(wake_pts, Color(0.05, 0.58, 0.92, 0.38 * alpha), 35.0, true)
		draw_polyline(wake_pts, Color(0.36, 0.86, 1.0, 0.48 * alpha), 16.0, true)
		draw_polyline(wake_pts, Color(0.86, 1.0, 1.0, 0.68 * alpha), 4.0, true)
	for i in range(24):
		var u = fposmod(i * 0.173 + elapsed * 1.5, 1.0)
		var theta = lerp(start_angle, sweep_angle, u)
		var side = -1.0 if i % 2 == 0 else 1.0
		var spread = (12.0 + fposmod(i * 19.0, 34.0)) * side
		var point = Vector2(cos(theta), sin(theta)) * (radius * lerp(0.55, 0.98, u))
		point += Vector2(-sin(theta), cos(theta)) * spread
		var sparkle = sin(u * PI) * alpha
		draw_circle(point, 1.5 + fposmod(i * 7.0, 3.0), Color(0.65, 0.96, 1.0, 0.75 * sparkle))
		draw_line(point, point - Vector2(cos(theta), sin(theta)) * (5.0 + sparkle * 9.0), Color(0.48, 0.9, 1.0, 0.55 * sparkle), 1.5, true)

	# 18-strip spine-deformed Three-Clawed Water Dragon sprite
	var strips = 18
	var centers = []
	for i in range(strips + 1):
		centers.append(_spine_center(i / float(strips), sweep_angle, radius))

	var top_pts = []
	var bot_pts = []
	for i in range(strips + 1):
		var u = i / float(strips)
		var prev_pt = centers[max(0, i - 1)]
		var next_pt = centers[min(strips, i + 1)]
		var tangent = (next_pt - prev_pt)
		if tangent.length_squared() < 0.001:
			tangent = Vector2.RIGHT.rotated(sweep_angle)
		else:
			tangent = tangent.normalized()
		var dorsal = Vector2(tangent.y, -tangent.x) * orient_sign
		var half_h = radius * 0.34 * (0.88 + 0.22 * u)
		top_pts.append(centers[i] + dorsal * half_h)
		bot_pts.append(centers[i] - dorsal * half_h)

	var tint = PoolColorArray([Color(1.0, 1.0, 1.0, 0.95 * alpha)])
	for i in range(strips):
		var u0 = i / float(strips)
		var u1 = (i + 1) / float(strips)
		var p0 = top_pts[i]
		var p1 = top_pts[i + 1]
		var p2 = bot_pts[i + 1]
		var p3 = bot_pts[i]
		var uv0 = Vector2(u0, 0.0)
		var uv1 = Vector2(u1, 0.0)
		var uv2 = Vector2(u1, 1.0)
		var uv3 = Vector2(u0, 1.0)
		draw_primitive(PoolVector2Array([p0, p1, p2]), tint, PoolVector2Array([uv0, uv1, uv2]), DRAGON_TEX)
		draw_primitive(PoolVector2Array([p0, p2, p3]), tint, PoolVector2Array([uv0, uv2, uv3]), DRAGON_TEX)

	var head_tangent = (centers[17] - centers[14]).normalized()
	draw_set_transform(centers[14], head_tangent.angle(), Vector2(1.0, orient_sign))
	draw_texture_rect_region(DRAGON_TEX, Rect2(-radius * 0.12, -radius * 0.34, radius * 0.51, radius * 0.68), Rect2(290, 35, 190, 255), Color(1.0, 1.0, 1.0, alpha))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	if claw_texture == null:
		claw_texture = load("res://mods-unpacked/Local-Starter/paths/water/dragon_claw_tex.tres")
	if claw_texture != null and claw_texture.get_width() > 0 and claw_texture.get_height() > 0:
		var progress = clamp(elapsed / DURATION, 0.0, 1.0)
		var lunge = sin(progress * PI)
		var claw_length = radius * (1.35 + 0.55 * lunge)
		var claw_height = claw_length * float(claw_texture.get_height()) / float(claw_texture.get_width())
		var claw_alpha = alpha * (0.65 + 0.35 * lunge)
		draw_set_transform(Vector2.ZERO, sweep_angle, Vector2.ONE)
		draw_texture_rect(claw_texture, Rect2(radius * 0.08, -claw_height * 0.5, claw_length, claw_height), false, Color(1.0, 1.0, 1.0, claw_alpha))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Hit water-splash impact rings
	for burst in bursts:
		var prog = clamp(burst.age / 0.24, 0.0, 1.0)
		var r_burst = 12.0 + prog * 28.0
		draw_circle(burst.pos, 18.0 * (1.0 - prog), Color(0.55, 0.93, 1.0, (1.0 - prog) * 0.45))
		draw_arc(burst.pos, r_burst * 0.7, 0.0, TAU, 20, Color(0.12, 0.67, 1.0, (1.0 - prog) * 0.55), 7.0, true)
		draw_arc(burst.pos, r_burst, 0.0, TAU, 16, Color(0.68, 0.95, 1.0, (1.0 - prog) * 0.85), 3.5 * (1.0 - prog * 0.5), true)
		for i in range(10):
			var angle = TAU * i / 10.0 + 0.2
			var direction = Vector2(cos(angle), sin(angle))
			var drop = burst.pos + direction * (9.0 + prog * (30.0 + (i % 3) * 7.0))
			draw_line(drop, drop - direction * (5.0 + 8.0 * (1.0 - prog)), Color(0.65, 0.96, 1.0, (1.0 - prog) * 0.9), 2.5, true)
