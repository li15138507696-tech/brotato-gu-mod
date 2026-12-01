extends Node2D

const TARGETS = preload("res://mods-unpacked/Local-Starter/paths/water/dragon_cast.gd")
const VULNERABILITY = preload("res://effect_behaviors/enemies/percent_damage_taken_enemy_effect_behavior.tscn")
const FLIGHT_RANGE = 600.0
const FLIGHT_SPEED = 750.0
const ROOT_SECONDS = 3.0
const ELITE_SECONDS = 1.2
const ICE_OUTLINE = Color(0.34, 0.84, 1.0, 1.0)

var _target
var _traits
var _player_index: int
var _source_hash: int
var _distance_left = FLIGHT_RANGE


func setup(origin: Vector2, target, traits, index: int, source_hash: int) -> void:
	global_position = origin
	_target = target
	_traits = traits
	_player_index = index
	_source_hash = source_hash
	z_index = 16
	target.connect("died", self, "_cancel", [], CONNECT_ONESHOT)


func _physics_process(delta: float) -> void:
	if get_parent()._cleaning_up or get_parent()._wave_timer.time_left <= 0.0 or not TARGETS.eligible(_target):
		queue_free()
		return
	var distance = global_position.distance_to(_target.global_position)
	var step = min(_distance_left, FLIGHT_SPEED * delta)
	if distance <= step + TARGETS.enemy_radius(_target):
		_apply_effects()
		queue_free()
		return
	rotation = global_position.direction_to(_target.global_position).angle()
	global_position = global_position.move_toward(_target.global_position, step)
	_distance_left -= step
	if _distance_left <= 0.0:
		queue_free()
	update()


func _cancel(_unit, _args) -> void:
	set_physics_process(false)
	queue_free()


func _apply_effects() -> void:
	var duration = ELITE_SECONDS if _target is Boss else ROOT_SECONDS
	var behavior = _target.effect_behaviors.get_node_or_null("PercentDamageTakenEnemyEffectBehavior")
	if behavior == null:
		behavior = VULNERABILITY.instance().init(_target)
		_target.effect_behaviors.add_child(behavior)
		_target._percent_damage_taken_behaviors.append(behavior)
	behavior.add_active_effect([_source_hash, Keys.stat_all_hash, 50, duration, 1, -1, ICE_OUTLINE])
	if _target is Boss:
		var slow = int(round(_target.current_stats.speed * 0.8))
		if slow > 0:
			_target.add_decaying_speed(-slow, true, duration)
	else:
		_traits.apply_dream_stasis(_target, duration, 0, _player_index, false)


func _draw() -> void:
	draw_line(Vector2(-32, 0), Vector2(3, 0), Color(0.27, 0.76, 1.0, 0.55), 8.0, true)
	draw_colored_polygon(PoolVector2Array([Vector2(-13, 0), Vector2(-4, -7), Vector2(12, 0), Vector2(-4, 7)]), Color(0.54, 0.86, 1.0))
	draw_line(Vector2(-13, 0), Vector2(12, 0), Color(0.88, 0.98, 1.0), 2.0, true)
