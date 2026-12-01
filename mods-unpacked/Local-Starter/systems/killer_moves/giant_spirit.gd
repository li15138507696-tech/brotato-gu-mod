extends Node2D

const IMPACT = preload("res://mods-unpacked/Local-Starter/scenes/giant_spirit_impact.gd")

var _player: Node
var _animation: Node2D
var _weapons = {}
var _original_scale: Vector2
var _applied_scale: Vector2
var _bonus: Dictionary
var _duration: float
var _elapsed = 0.0
var _burst = false

func configure_killer_move(context: Dictionary) -> void:
	_player = context.player
	_bonus = {
		"damage": 1.0 + float(context.recipe.melee_damage_bonus) * context.modifiers.damage,
		"speed": float(context.recipe.melee_speed_bonus)
	}
	_duration = float(context.recipe.duration) * context.modifiers.duration

func _ready() -> void:
	if not is_instance_valid(_player):
		queue_free()
		return
	_animation = _player.get_node_or_null("Animation")
	if is_instance_valid(_animation):
		_original_scale = _animation.scale
		_apply_visual_scale(0.0)
	global_position = _player.global_position

func _process(delta: float) -> void:
	if not is_instance_valid(_player) or _player.dead:
		queue_free()
		return
	_elapsed += delta
	if _elapsed >= _duration:
		queue_free()
		return
	global_position = _player.global_position
	if not _burst and _elapsed >= 0.20:
		_burst = true
		var shock = IMPACT.new()
		shock.ground = true
		get_tree().current_scene.add_child(shock)
		shock.global_position = global_position + Vector2(0, 18)
	for weapon in _player.current_weapons:
		if is_instance_valid(weapon) and weapon is MeleeWeapon and _weapons.get(weapon) != weapon.current_stats:
			_weapons[weapon] = weapon.current_stats
			weapon.set_meta("ri_giant_spirit", _bonus)
			weapon.current_stats.damage = int(round(weapon.current_stats.damage * _bonus.damage))
			weapon.current_stats.cooldown = WeaponService.apply_attack_speed_mod_to_cooldown(weapon.current_stats.cooldown, _bonus.speed)
			weapon._hitbox.damage = weapon.current_stats.damage
			weapon.reset_cooldown()
	for weapon in _weapons.keys():
		if not is_instance_valid(weapon) or not _player.current_weapons.has(weapon):
			_restore_weapon(weapon)
			_weapons.erase(weapon)
	var swell = min(clamp((_elapsed - 0.12) / 0.18, 0.0, 1.0), clamp((_duration - _elapsed) / 0.22, 0.0, 1.0))
	_apply_visual_scale(swell)
	update()

func _apply_visual_scale(swell: float) -> void:
	if is_instance_valid(_animation):
		if _applied_scale != Vector2.ZERO and not _animation.scale.is_equal_approx(_applied_scale):
			_original_scale = _animation.scale
		var contraction = (1.0 - clamp(_elapsed / 0.12, 0.0, 1.0)) * 0.10
		_applied_scale = _original_scale * Vector2(1.0 + 0.55 * swell + contraction, 1.0 + 0.55 * swell - contraction)
		_animation.scale = _applied_scale

func _draw() -> void:
	var fade = min(clamp((_duration - _elapsed) / 0.22, 0.0, 1.0), clamp(_elapsed / 0.15, 0.0, 1.0))
	var foot = Vector2(0, 18)
	var breath = 0.9 + 0.1 * sin(_elapsed * 4.0)
	var halo = Vector2(0, -12)
	draw_arc(halo, 43.0 * breath, PI * 0.88, PI * 2.12, 34, Color(0.68, 0.34, 0.105, fade * 0.65), 6.0, true)
	draw_arc(halo, 43.0 * breath, PI * 0.88, PI * 2.12, 34, Color(1.0, 0.7, 0.31, fade * 0.9), 1.8, true)
	draw_arc(halo, 50.0 * breath, PI * 1.13, PI * 1.87, 26, Color(1.0, 0.85, 0.51, fade * 0.68), 1.2, true)
	for ripple_index in range(3):
		var phase = fposmod(_elapsed * 1.65 + ripple_index / 3.0, 1.0)
		var points = PoolVector2Array()
		var axes = Vector2(23.0, 7.0).linear_interpolate(Vector2(62.0, 19.0), phase)
		for point_index in range(33):
			points.append(foot + Vector2.RIGHT.rotated(point_index * TAU / 32.0) * axes)
		draw_polyline(points, Color(0.71, 0.35, 0.11, fade * (1.0 - phase) * 0.68), 4.2, true)
		draw_polyline(points, Color(1.0, 0.7, 0.29, fade * (1.0 - phase) * 0.86), 1.3, true)
	for pillar_index in range(6):
		var side = -1.0 if pillar_index < 3 else 1.0
		var phase = fposmod(_elapsed * 1.5 + pillar_index * 0.27, 1.0)
		var alpha = fade * sin(PI * phase)
		var origin = foot + Vector2(side * (25.0 + (pillar_index % 3) * 8.0), -phase * 39.0)
		var tip = origin + Vector2(side * (3.0 + phase * 4.0), -16.0 - phase * 24.0)
		draw_colored_polygon(PoolVector2Array([origin + Vector2(-4.2, 1), origin + Vector2(4.2, 1), tip]), Color(0.97, 0.52, 0.18, alpha * 0.7))
		draw_line(origin, tip, Color(1.0, 0.89, 0.55, alpha), 1.8, true)

func _restore_weapon(weapon) -> void:
	if is_instance_valid(weapon) and weapon.is_inside_tree() and not weapon.is_queued_for_deletion() and weapon.has_meta("ri_giant_spirit"):
		weapon.remove_meta("ri_giant_spirit")
		weapon.init_stats(false)

func _exit_tree() -> void:
	for weapon in _weapons:
		_restore_weapon(weapon)
	if is_instance_valid(_animation) and _animation.scale.is_equal_approx(_applied_scale):
		_animation.scale = _original_scale
