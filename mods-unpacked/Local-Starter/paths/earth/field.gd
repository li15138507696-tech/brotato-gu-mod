extends Node2D

const COMBAT = preload("res://mods-unpacked/Local-Starter/scenes/gu_combat.gd")
const SLOW = preload("res://mods-unpacked/Local-Starter/paths/water/slow.gd")
const FANG_STATE = preload("res://mods-unpacked/Local-Starter/systems/fang_yuan_state.gd")
const ARMOR_ID = "item_ri_earth_stone_armor"
const MUD_ID = "item_ri_earth_mud_gu"
const TORSO = Vector2(0, -24)
const BASE_MUD_RADIUS = 145.0
const ROOT_BASES = [
	Vector2(-21, -77), Vector2(37, -66), Vector2(-61, -55),
	Vector2(6, -38), Vector2(68, -31), Vector2(-78, -13),
	Vector2(-37, -4), Vector2(31, 6), Vector2(82, 18),
	Vector2(-63, 32), Vector2(-12, 44), Vector2(51, 55), Vector2(-29, 77)
]
var battle
var caster
var elapsed = 0.0
var lifetime = 3.0
var mud_radius = BASE_MUD_RADIUS
var quake_radius = 0.0
var pulse = 0.0
var is_roots = false
var is_armor = false
var active = false
var hit = {}
var armor_clock = 0.0
var armor_charge = 0.0

static func eligible(enemy) -> bool:
	return is_instance_valid(enemy) and enemy is Enemy and enemy.is_inside_tree() and not enemy.is_queued_for_deletion() and not enemy.dead and not enemy._pending_die and not enemy._is_charmed and not enemy._prevent_targeting and enemy.filename.to_lower().find("tree") < 0 and (enemy.stats == null or enemy.stats.resource_path.to_lower().find("tree") < 0)

func setup_armor(player) -> void:
	is_armor = true
	caster = player
	z_index = 1

func setup_field(b, p, position_world: Vector2, roots: bool) -> void:
	battle = b
	caster = p
	global_position = position_world
	is_roots = roots
	lifetime = 1.8 if roots else 4.5
	mud_radius = BASE_MUD_RADIUS
	if not is_roots and is_instance_valid(caster) and FANG_STATE.get_marks(caster.player_index, "earth") >= 50:
		lifetime = 5.5
		mud_radius = 185.0
	z_as_relative = false
	z_index = 1

func setup_quake(b, position_world: Vector2, radius: float) -> void:
	battle = b
	global_position = position_world
	quake_radius = radius
	lifetime = 0.42
	z_as_relative = false
	z_index = 1

func has_dragon() -> bool:
	for weapon in caster.current_weapons:
		if is_instance_valid(weapon) and weapon.weapon_id == "weapon_ri_earth_dragon":
			return true
	return false

func _physics_process(delta: float) -> void:
	if quake_radius > 0.0:
		elapsed += delta
		if not is_instance_valid(battle) or battle._cleaning_up or elapsed >= lifetime:
			queue_free()
		else:
			update()
		return
	if is_armor:
		if active:
			armor_clock += delta
			armor_charge = min(1.0, armor_charge + delta * 4.0)
		else:
			armor_charge = 0.0
		update()
		return
	if not is_instance_valid(battle) or battle._cleaning_up or not is_instance_valid(caster) or caster.dead or caster._pending_die or caster.cleaning_up or not is_instance_valid(battle._entity_spawner) or RunData.get_nb_item(Keys.generate_hash(MUD_ID), caster.player_index) <= 0:
		queue_free()
		return
	if is_roots and (RunData.get_nb_item(Keys.generate_hash(ARMOR_ID), caster.player_index) <= 0 or not has_dragon()):
		queue_free()
		return
	elapsed += delta
	pulse -= delta
	if pulse <= 0.0:
		pulse = 0.6 if is_roots else 0.85
		var elemental = max(0, Utils.get_stat(Keys.stat_elemental_damage_hash, caster.player_index))
		var armor_stat = max(0, Utils.get_stat(Keys.stat_armor_hash, caster.player_index))
		var percent = Utils.get_stat(Keys.stat_percent_damage_hash, caster.player_index)
		for enemy in battle._entity_spawner.get_all_enemies(false):
			if not eligible(enemy) or enemy.global_position.distance_squared_to(global_position) > mud_radius * mud_radius:
				continue
			if is_roots:
				var damage = int(max(1, int(round(max(1.0, 42.0 + elemental * 1.35 + armor_stat * 1.2) * max(0.0, 1.0 + percent / 100.0)))))
				damage = FANG_STATE.scale_damage(damage, caster.player_index, "earth")
				if COMBAT.hit_enemy(enemy, damage, null, caster.player_index) > 0:
					SLOW.apply(enemy)
			else:
				SLOW.apply(enemy)
				var mud_damage = int(max(1, int(round(max(1.0, 8.0 + elemental * 0.45) * max(0.0, 1.0 + percent / 100.0)))))
				mud_damage = FANG_STATE.scale_damage(mud_damage, caster.player_index, "earth")
				COMBAT.hit_enemy(enemy, mud_damage, null, caster.player_index)
	update()
	if elapsed >= lifetime:
		queue_free()

func _draw() -> void:
	if is_armor:
		if active:
			_draw_armor()
		return
	var fade = clamp((lifetime - elapsed) * 3.0, 0.0, 1.0)
	if quake_radius > 0.0:
		_draw_quake(fade)
	elif is_roots:
		_draw_roots(fade)
	else:
		_draw_mud(fade)


func _draw_armor() -> void:
	var charge_t = 1.0 - pow(1.0 - armor_charge, 3.0)
	var radius = lerp(51.0, 36.0, charge_t)
	var strength = lerp(0.34, 1.0, charge_t)
	for i in range(3):
		var angle = i * TAU / 3.0 + armor_clock * 0.45
		draw_arc(TORSO, radius + 3.0, angle, angle + 0.94, 14, Color(0.79, 0.49, 0.19, 0.16 * strength), 5.0, true)
		draw_arc(TORSO, radius + 3.0, angle + 0.19, angle + 0.81, 10, Color(1.0, 0.71, 0.36, 0.32 * strength), 1.5, true)
	for i in range(6):
		var angle = i * TAU / 6.0 + armor_clock * 0.72
		var center = TORSO + Vector2(cos(angle) * radius, sin(angle) * radius * 0.83)
		var size = 0.89 + sin(angle) * 0.11
		_draw_shield(center, angle, size, strength)


func _draw_shield(center: Vector2, angle: float, size: float, strength: float) -> void:
	var tilt = sin(angle) * 0.38
	var left = center + Vector2(-10, -2).rotated(tilt) * size
	var upper_left = center + Vector2(-5, -11).rotated(tilt) * size
	var upper_right = center + Vector2(6, -9).rotated(tilt) * size
	var right = center + Vector2(10, 0).rotated(tilt) * size
	var bottom = center + Vector2(2, 11).rotated(tilt) * size
	var lower_left = center + Vector2(-6, 7).rotated(tilt) * size
	var ridge = center + Vector2(0, -2).rotated(tilt) * size
	var outline = PoolVector2Array([left, upper_left, upper_right, right, bottom, lower_left])
	draw_colored_polygon(outline, Color(0.13, 0.076, 0.047, 0.94 * strength))
	draw_colored_polygon(PoolVector2Array([left, upper_left, ridge, lower_left]), Color(0.59, 0.34, 0.15, 0.95 * strength))
	draw_colored_polygon(PoolVector2Array([upper_left, upper_right, ridge]), Color(0.84, 0.57, 0.30, 0.95 * strength))
	draw_colored_polygon(PoolVector2Array([upper_right, right, bottom, ridge]), Color(0.36, 0.20, 0.10, 0.95 * strength))
	draw_colored_polygon(PoolVector2Array([ridge, bottom, lower_left]), Color(0.45, 0.25, 0.12, 0.95 * strength))
	outline.append(left)
	draw_polyline(outline, Color(0.16, 0.089, 0.05, 0.93 * strength), 2.0, true)
	var cleft = center + Vector2(2, 2).rotated(tilt) * size
	var vein = PoolVector2Array([upper_left.linear_interpolate(upper_right, 0.58), ridge, cleft, bottom.linear_interpolate(ridge, 0.22)])
	var pulse = 0.68 + sin(armor_clock * 4.3 + angle) * 0.22
	draw_polyline(vein, Color(0.91, 0.42, 0.07, 0.42 * strength * pulse), 3.5, true)
	draw_polyline(vein, Color(1.0, 0.75, 0.25, 0.88 * strength * pulse), 1.35, true)


func _draw_mud(fade: float) -> void:
	var size_multiplier = mud_radius / BASE_MUD_RADIUS
	var boundary = PoolVector2Array()
	for i in range(49):
		var angle = i * TAU / 48.0
		var radius = 97.0 + sin(angle * 5.0 + elapsed * 1.05) * 7.0 + cos(angle * 8.0 - elapsed * 0.72) * 5.0
		boundary.append(Vector2.RIGHT.rotated(angle) * radius * size_multiplier)
	_draw_ground(boundary, Color(0.28, 0.16, 0.076, 0.32 * fade))
	draw_polyline(boundary, Color(0.57, 0.35, 0.15, 0.35 * fade), 2.4, true)
	for i in range(2):
		var spiral = PoolVector2Array()
		for j in range(31):
			var t = float(j) / 30.0
			var angle = elapsed * 0.51 + i * PI + t * TAU * 0.80
			spiral.append(Vector2.RIGHT.rotated(angle) * (13.0 + t * 68.0) * size_multiplier)
		draw_polyline(spiral, Color(0.15, 0.088, 0.042, 0.31 * fade), 10.0, true)
		draw_polyline(spiral, Color(0.57, 0.34, 0.16, 0.24 * fade), 3.4, true)
	for i in range(6):
		var phase = fposmod(elapsed * 0.96 + i * 0.37, 1.0)
		var angle = i * TAU / 6.0 + 0.36 + elapsed * 0.20
		var center = Vector2.RIGHT.rotated(angle) * (31.0 + (i % 3) * 20.0) * size_multiplier
		var pop = clamp((phase - 0.66) / 0.34, 0.0, 1.0)
		var radius = (2.1 + phase * 5.0 + pop * 4.0) * size_multiplier
		var bubble_alpha = fade * min(1.0, phase * 5.0) * (1.0 - pop)
		var gap = pop * 1.45
		draw_arc(center, radius, angle + gap, angle + PI - gap, 12, Color(0.71, 0.47, 0.22, 0.64 * bubble_alpha), 1.8, true)
		draw_arc(center, radius, angle + PI + gap, angle + TAU - gap, 12, Color(0.28, 0.16, 0.076, 0.63 * bubble_alpha), 1.8, true)


func _draw_ground(boundary: PoolVector2Array, color: Color) -> void:
	# A radial fan keeps every filled piece convex even where the rim bends inward.
	for i in range(1, boundary.size()):
		draw_colored_polygon(PoolVector2Array([Vector2.ZERO, boundary[i - 1], boundary[i]]), color)


func _draw_quake(fade: float) -> void:
	var progress = clamp(elapsed / 0.30, 0.0, 1.0)
	var wave_radius = quake_radius * lerp(0.18, 1.0, progress)
	draw_arc(Vector2.ZERO, wave_radius, 0.0, TAU, 48, Color(0.57, 0.29, 0.09, 0.7 * fade), 12.0 * fade, true)
	draw_arc(Vector2.ZERO, wave_radius, 0.0, TAU, 48, Color(1.0, 0.72, 0.32, 0.9 * fade), 2.5, true)
	for i in range(10):
		var heading = Vector2.RIGHT.rotated(i * TAU / 10.0)
		var points = PoolVector2Array([heading * wave_radius * 0.26, heading.rotated(0.08) * wave_radius * 0.62, heading * wave_radius])
		draw_polyline(points, Color(0.48, 0.24, 0.09, 0.68 * fade), 3.0, true)


func _draw_roots(fade: float) -> void:
	var rim = PoolVector2Array()
	var wave = clamp(elapsed / 0.30, 0.0, 1.0)
	var shock = PoolVector2Array()
	for i in range(41):
		var angle = i * TAU / 40.0
		var radius = 99.0 + sin(angle * 7.0) * 6.0 + cos(angle * 13.0) * 3.0
		var point = Vector2.RIGHT.rotated(angle) * radius
		rim.append(point)
		shock.append(point * (0.12 + wave * 0.88))
	_draw_ground(rim, Color(0.15, 0.084, 0.043, 0.39 * fade))
	draw_polyline(rim, Color(0.31, 0.17, 0.08, 0.44 * fade), 2.0, true)
	for i in range(10):
		var angle = i * TAU / 10.0 + sin(i * 2.0) * 0.16
		var start = Vector2.RIGHT.rotated(angle - 0.13) * (9.0 + (i % 3) * 11.0)
		var joint = Vector2.RIGHT.rotated(angle + 0.13) * (36.0 + (i % 4) * 8.0)
		var elbow = Vector2.RIGHT.rotated(angle - 0.09) * (60.0 + (i % 4) * 6.0)
		var end = Vector2.RIGHT.rotated(angle) * (84.0 + (i % 3) * 7.0)
		var fork = Vector2.RIGHT.rotated(angle + 0.29) * (58.0 + (i % 3) * 8.0)
		draw_polyline(PoolVector2Array([start, joint, elbow, end]), Color(0.10, 0.053, 0.03, 0.73 * fade), 3.5, true)
		draw_line(joint, fork, Color(0.11, 0.059, 0.03, 0.58 * fade), 2.3, true)
		draw_line(elbow + Vector2(1, -1), end + Vector2(1, -1), Color(0.72, 0.42, 0.14, 0.37 * fade), 1.2, true)
	if wave < 1.0:
		draw_polyline(shock, Color(0.72, 0.31, 0.05, (1.0 - wave) * 0.38 * fade), 7.0, true)
		draw_polyline(shock, Color(1.0, 0.69, 0.28, (1.0 - wave) * 0.76 * fade), 2.0, true)
	for i in range(13):
		var base: Vector2 = ROOT_BASES[i]
		var delay = (base.y + 80.0) * 0.0011 + (i % 3) * 0.013
		var growth = clamp((elapsed - delay) / 0.20, 0.0, 1.0)
		if growth > 0.01:
			_draw_spike(base, i, 1.0 - pow(1.0 - growth, 2.0), fade)
	_draw_root_debris(fade)


func _draw_spike(base: Vector2, index: int, growth: float, fade: float) -> void:
	var height = (27.0 + (index % 4) * 8.0) * growth
	var width = (7.0 + (index % 3) * 2.4) * growth
	var lean = (float(index % 5) - 2.0) * 3.0 * growth
	var left = base + Vector2(-width, 0)
	var front = base + Vector2(0, width * 0.46)
	var right = base + Vector2(width, -width * 0.12)
	var left_shoulder = base + Vector2(lean * 0.5 - width * 0.68, -height * 0.53)
	var right_shoulder = base + Vector2(lean * 0.5 + width * 0.66, -height * 0.52)
	var tip = base + Vector2(lean, -height)
	var ridge = base + Vector2(lean * 0.38 - width * 0.10, -height * 0.44)
	draw_circle(base, width * 1.31, Color(0.12, 0.066, 0.035, 0.29 * fade))
	draw_colored_polygon(PoolVector2Array([left, left_shoulder, ridge, front]), Color(0.66, 0.43, 0.21, 0.85 * fade))
	draw_colored_polygon(PoolVector2Array([left_shoulder, tip, ridge]), Color(0.86, 0.60, 0.32, 0.91 * fade))
	draw_colored_polygon(PoolVector2Array([front, ridge, right_shoulder, right]), Color(0.29, 0.16, 0.078, 0.87 * fade))
	draw_colored_polygon(PoolVector2Array([ridge, tip, right_shoulder]), Color(0.47, 0.28, 0.12, 0.89 * fade))
	var outline = PoolVector2Array([left, left_shoulder, tip, right_shoulder, right, front, left])
	draw_polyline(outline, Color(0.12, 0.063, 0.039, 0.80 * fade), 1.8, true)
	var glint = fade * (0.42 + 0.58 * clamp(1.0 - elapsed * 1.7, 0.0, 1.0))
	var vein = PoolVector2Array([tip.linear_interpolate(ridge, 0.13), ridge + Vector2(-width * 0.16, -height * 0.10), ridge, ridge.linear_interpolate(front, 0.44)])
	draw_polyline(vein, Color(1.0, 0.68, 0.27, 0.78 * glint), 1.55, true)


func _draw_root_debris(fade: float) -> void:
	for i in range(8):
		var air = clamp((elapsed - (i % 4) * 0.034) / 0.42, 0.0, 1.0)
		if air <= 0.0 or air >= 1.0:
			continue
		var direction = Vector2.RIGHT.rotated(i * TAU / 8.0 + 0.21)
		var start: Vector2 = ROOT_BASES[i + 3]
		var dust = start + direction * air * (24.0 + (i % 3) * 6.0)
		var opacity = (1.0 - air) * fade
		draw_circle(dust + Vector2.UP * (air * 9.0), 3.0 + air * 16.0, Color(0.65, 0.41, 0.21, 0.31 * opacity))
		draw_circle(dust - direction * 5.0, 2.0 + air * 10.0, Color(0.40, 0.24, 0.124, 0.23 * opacity))
		var chip = dust + Vector2.UP * (sin(air * PI) * 23.0)
		draw_colored_polygon(PoolVector2Array([chip + Vector2(-4, 1), chip + Vector2(0, -5), chip + Vector2(4, 2)]), Color(0.73, 0.46, 0.22, 0.77 * opacity))
