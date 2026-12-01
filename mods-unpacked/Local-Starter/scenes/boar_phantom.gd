extends "res://projectiles/player_projectile.gd"

const FANG_STATE = preload("res://mods-unpacked/Local-Starter/systems/fang_yuan_state.gd")
const RESIDUE_TICK_SECONDS = 0.2
const RESIDUE_DAMAGE_RATIO = 0.25
const RESIDUE_MAX_TICKS = 3
const RESIDUE_LEFT = -66.0
const RESIDUE_RIGHT = 114.0
const RESIDUE_HALF_HEIGHT = 45.0

var _base_stop_delay = 0.0
var _max_residue_ticks = RESIDUE_MAX_TICKS
var _residue_elapsed = 0.0
var _residue_ticks = 0
var _residue_enabled = false
var _dash_trail = []
var _seal_age = 0.0
var _pulse_age = 0.0
var _show_residue = false


func _ready() -> void:
	._ready()
	_base_stop_delay = stop_delay


func shoot() -> void:
	var extra_tick = is_instance_valid(_hitbox.from) and FANG_STATE.get_marks(_get_player_index(), "strength") >= 75
	_max_residue_ticks = 4 if extra_tick else RESIDUE_MAX_TICKS
	# The base projectile measures its stop delay in frames at 60 FPS.
	stop_delay = _base_stop_delay + RESIDUE_TICK_SECONDS * 60.0 if extra_tick else _base_stop_delay
	_residue_elapsed = 0.0
	_residue_ticks = 0
	_residue_enabled = false
	_dash_trail.clear()
	_show_residue = false
	_seal_age = 0.0
	_pulse_age = 0.0
	.shoot()


func _process(delta: float) -> void:
	if not _enable_stop_delay:
		if velocity.length_squared() > 0.0:
			if _dash_trail.empty() or global_position.distance_squared_to(_dash_trail.back()) >= 18.0 * 18.0:
				_dash_trail.append(global_position)
				if _dash_trail.size() > 3:
					_dash_trail.pop_front()
	elif _show_residue:
		_seal_age += delta
		_pulse_age += delta
	update()
	if not _enable_stop_delay or not _residue_enabled or _residue_ticks >= _max_residue_ticks:
		return
	_residue_elapsed += delta
	while _residue_elapsed >= RESIDUE_TICK_SECONDS and _residue_ticks < _max_residue_ticks:
		_residue_elapsed -= RESIDUE_TICK_SECONDS
		_residue_ticks += 1
		_pulse_age = 0.0
		_deal_residue_damage()


func _deal_residue_damage() -> void:
	var main = Utils.get_scene_node()
	if not main is Main or not is_instance_valid(main._entity_spawner):
		return
	var damage = max(1, int(round(_weapon_stats.damage * RESIDUE_DAMAGE_RATIO)))
	var source_weapon = _hitbox.from
	var args = TakeDamageArgs.new(_get_player_index())
	args.from = source_weapon
	for enemy in main._entity_spawner.get_all_enemies(false):
		if not is_instance_valid(enemy) or enemy.dead or enemy._pending_die or enemy._is_charmed:
			continue
		var local_pos = to_local(enemy.global_position)
		if local_pos.x < RESIDUE_LEFT or local_pos.x > RESIDUE_RIGHT or abs(local_pos.y) > RESIDUE_HALF_HEIGHT:
			continue
		var taken = enemy.take_damage(damage, args)
		if is_instance_valid(source_weapon) and taken[1] > 0:
			source_weapon.on_weapon_hit_something(enemy, taken[1], null)
			if enemy._pending_die:
				source_weapon.on_killed_something(enemy, _hitbox)


func _set_time_until_max_range() -> void:
	_time_until_max_range = float(_max_range) / max(float(_weapon_stats.projectile_speed), 1.0)


func stop(from_screen_border: bool = false) -> void:
	if not _enable_stop_delay:
		velocity = Vector2.ZERO
		_residue_elapsed = 0.0
		_residue_ticks = 0
		_residue_enabled = not from_screen_border
		_dash_trail.clear()
		_show_residue = _residue_enabled
		_seal_age = 0.0
		_pulse_age = 0.0
		update()
	.stop(from_screen_border)


func _exit_tree() -> void:
	_dash_trail.clear()
	_show_residue = false


func _draw() -> void:
	if not _enable_stop_delay and velocity.length_squared() > 0.0:
		_draw_dash()
	elif _enable_stop_delay and _show_residue:
		_draw_residue()


func _draw_dash() -> void:
	for trail_index in range(_dash_trail.size()):
		var center = to_local(_dash_trail[trail_index])
		var alpha = 0.12 + trail_index * 0.07
		var echo = _oval(center, Vector2(34.0, 19.0))
		draw_polyline(echo, Color(1.0, 0.82, 0.48, alpha), 2.3, true)
		for side in [-1, 1]:
			draw_line(center + Vector2(-11, side * 21), center + Vector2(-48, side * 23), Color(1.0, 0.94, 0.75, alpha), 1.4, true)
	# The projectile rotates with its velocity. The child Sprite's flip does not affect this cone.
	var tusk = PoolVector2Array()
	for point_index in range(17):
		var y_factor = float(point_index) / 8.0 - 1.0
		tusk.append(Vector2(103.0 - 37.0 * y_factor * y_factor, y_factor * 35.0))
	draw_polyline(tusk, Color(0.92, 0.45, 0.12, 0.46), 11.0, true)
	draw_polyline(tusk, Color(1.0, 0.74, 0.35, 0.85), 5.4, true)
	draw_polyline(tusk, Color(1.0, 0.95, 0.76, 0.95), 2.1, true)
	for side in [-1, 1]:
		draw_line(Vector2(45, side * 34), Vector2(-39, side * 42), Color(0.96, 0.65, 0.31, 0.5), 2.6, true)
		draw_line(Vector2(22, side * 42), Vector2(-61, side * 46), Color(1.0, 0.86, 0.57, 0.64), 1.3, true)


func _draw_residue() -> void:
	var center = Vector2((RESIDUE_LEFT + RESIDUE_RIGHT) * 0.5, 0)
	var bounds = Vector2((RESIDUE_RIGHT - RESIDUE_LEFT) * 0.5, RESIDUE_HALF_HEIGHT)
	var fade = 1.0 - clamp(_seal_age / ((_max_residue_ticks + 0.25) * RESIDUE_TICK_SECONDS), 0.0, 1.0)
	var pulse_duration = 0.07 if _residue_ticks == _max_residue_ticks else RESIDUE_TICK_SECONDS
	var pulse = clamp(_pulse_age / pulse_duration, 0.0, 1.0)
	draw_polyline(_oval(center, bounds), Color(0.55, 0.29, 0.095, fade * 0.88), 4.0, true)
	draw_polyline(_oval(center, bounds * 0.96), Color(0.94, 0.63, 0.27, fade * 0.74), 1.5, true)
	for crack_index in range(7):
		var ray = Vector2.RIGHT.rotated(crack_index * TAU / 7.0)
		var tangent = Vector2(-ray.y, ray.x)
		var crack = PoolVector2Array([center + ray * bounds * 0.14, center + (ray * 0.36 + tangent * 0.09) * bounds, center + (ray * 0.56 - tangent * 0.08) * bounds, center + ray * bounds * 0.92])
		draw_polyline(crack, Color(0.43, 0.21, 0.065, fade), 3.5, true)
		draw_polyline(crack, Color(0.98, 0.66, 0.26, fade * 0.7), 1.0, true)
	if pulse < 1.0:
		var wave = _oval(center, bounds * lerp(0.23, 1.0, pulse))
		var alpha = (1.0 - pulse) * (0.65 + 0.1 * _residue_ticks)
		draw_polyline(wave, Color(1.0, 0.66, 0.25, alpha * 0.55), 6.0, true)
		draw_polyline(wave, Color(1.0, 0.91, 0.59, alpha), 1.8, true)


func _oval(center: Vector2, axes: Vector2) -> PoolVector2Array:
	var points = PoolVector2Array()
	for point_index in range(33):
		points.append(center + Vector2.RIGHT.rotated(point_index * TAU / 32.0) * axes)
	return points
