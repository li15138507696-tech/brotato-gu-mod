extends Node2D

const COMBAT = preload("res://mods-unpacked/Local-Starter/scenes/gu_combat.gd")
const TARGETS = preload("res://mods-unpacked/Local-Starter/paths/water/dragon_cast.gd")
const IMPACT_FADE = 0.24

var _player
var _weapon
var _radius: float
var _windup: float
var _combined: bool
var _time = 0.0


func setup(player, weapon, aim: float, combined: bool) -> void:
	_player = player
	_weapon = weapon
	_radius = weapon.current_stats.max_range
	_windup = weapon.current_stats.attack_duration
	_combined = combined
	global_position = player.global_position
	rotation = aim
	z_index = 2


func _physics_process(delta: float) -> void:
	var battle = get_parent()
	if battle._cleaning_up or not is_instance_valid(_player) or _player.dead or _player.cleaning_up or not is_instance_valid(_weapon) or not _player.current_weapons.has(_weapon):
		queue_free()
		return
	var before = _time
	_time += delta
	if before < _windup and _time >= _windup:
		remove_meta("ri_earth_blade_windup")
		_sweep(battle._entity_spawner.get_all_enemies(false))
		_weapon.finish_swing()
	if _time >= _windup + IMPACT_FADE:
		queue_free()
	update()


func _sweep(enemies: Array) -> void:
	var stats = _weapon.current_stats
	var damage = int(round(stats.damage * 1.5)) if _combined else stats.damage
	_weapon._hitbox.set_knockback(Vector2.RIGHT.rotated(rotation), stats.knockback, stats.knockback_piercing)
	for enemy in enemies:
		if not TARGETS.eligible(enemy):
			continue
		var position = to_local(enemy.global_position)
		if position.x < 0.0 or position.length_squared() > _radius * _radius:
			continue
		if COMBAT.hit_enemy(enemy, damage, _weapon, _player.player_index) > 0:
			RunData.manage_life_steal(stats, _player.player_index)


func _draw() -> void:
	if _radius <= 0.0:
		return
	var impact = _time >= _windup
	var fade = max(0.0, 1.0 - (_time - _windup) / IMPACT_FADE) if impact else clamp(_time / _windup, 0.0, 1.0)
	var edge_color = Color(1.0, 0.78, 0.35) if _combined else Color(0.9, 0.59, 0.29)
	var shade = edge_color
	shade.a = (0.24 if impact else 0.06) + 0.10 * fade
	var fan = PoolVector2Array([Vector2.ZERO])
	for index in range(33):
		fan.append(Vector2.RIGHT.rotated(lerp(-PI * 0.5, PI * 0.5, index / 32.0)) * _radius)
	draw_colored_polygon(fan, shade)
	edge_color.a = 0.30 + fade * 0.55 if not impact else fade
	draw_arc(Vector2.ZERO, _radius, -PI * 0.5, PI * 0.5, 36, edge_color, 7.0 if _combined else 3.0, true)
	if impact:
		for index in range(9):
			var direction = Vector2.RIGHT.rotated(lerp(-1.42, 1.42, index / 8.0))
			var tip = direction * (_radius * (0.70 + index % 3 * 0.11))
			var heel = tip - direction * (35.0 if _combined else 23.0)
			draw_colored_polygon(PoolVector2Array([tip, heel + direction.tangent() * 5.0, heel - direction.tangent() * 5.0]), edge_color)
