extends "res://projectiles/player_projectile.gd"

const BLEED_SCRIPT = preload("res://mods-unpacked/Local-Starter/scenes/blood_bleed.gd")
const BLOOD_VFX = preload("res://mods-unpacked/Local-Starter/scenes/blood_vfx.gd")
const FANG_STATE = preload("res://mods-unpacked/Local-Starter/systems/fang_yuan_state.gd")
const TRAIL_LIMIT = 7

var trail_points = []
var _blood_marks = 0
var _is_twin = false
var _slash_width = 1.0

onready var _base_hitbox_scale = _hitbox.scale
onready var _base_sprite_scale = _sprite.scale


func shoot() -> void:
	trail_points.clear()
	.shoot()
	var source_weapon = _hitbox.from
	_is_twin = is_instance_valid(source_weapon) and source_weapon.has_meta("ri_blood_twin")
	_blood_marks = FANG_STATE.get_marks(_get_player_index(), "blood") if is_instance_valid(source_weapon) else 0
	_slash_width = 1.25 if _blood_marks >= 50 else 1.0
	_hitbox.scale = Vector2(_base_hitbox_scale.x, _base_hitbox_scale.y * _slash_width)
	_sprite.scale = Vector2(_base_sprite_scale.x, _base_sprite_scale.y * _slash_width)
	trail_points.append(global_position)
	update()
	if _blood_marks >= 100 and not _is_twin and is_instance_valid(source_weapon):
		var shot_count = int(source_weapon.get_meta("ri_blood_shot_count")) if source_weapon.has_meta("ri_blood_shot_count") else 0
		shot_count = (shot_count + 1) % 3
		source_weapon.set_meta("ri_blood_shot_count", shot_count)
		if shot_count == 0:
			var heading = rotation + 0.16
			var start = global_position - Vector2.RIGHT.rotated(rotation) * 16.0
			call_deferred("_spawn_twin", source_weapon, _weapon_stats, start, heading)

func _spawn_twin(source_weapon: Node, shot_stats: RangedWeaponStats, origin: Vector2, heading: float) -> void:
	if not is_instance_valid(source_weapon) or source_weapon.is_queued_for_deletion() or not source_weapon.is_inside_tree():
		return
	var battle = Utils.get_scene_node()
	if not battle is Main or battle._cleaning_up or not is_instance_valid(source_weapon._parent) or source_weapon._parent.dead or source_weapon._parent.cleaning_up:
		return
	var args = WeaponServiceSpawnProjectileArgs.new()
	args.from_player_index = source_weapon.player_index
	args.knockback_direction = Vector2.RIGHT.rotated(heading)
	args.damage_tracking_key_hash = source_weapon.damage_tracking_key_hash
	args.effects = source_weapon.effects
	# WeaponService calls shoot_ex synchronously when deferred is false.
	source_weapon.set_meta("ri_blood_twin", true)
	var twin = WeaponService.spawn_projectile(origin, shot_stats, heading, source_weapon, args)
	source_weapon.remove_meta("ri_blood_twin")
	if is_instance_valid(twin):
		source_weapon.on_projectile_shot(twin)


func _physics_process(delta: float) -> void:
	._physics_process(delta)
	if not is_inside_tree():
		return
	if not _hitbox.active:
		if not trail_points.empty():
			trail_points.clear()
			update()
		return
	if trail_points.empty() or trail_points.back().distance_squared_to(global_position) >= 1.0:
		trail_points.append(global_position)
		if trail_points.size() > TRAIL_LIMIT:
			trail_points.pop_front()
	update()


func _draw() -> void:
	if trail_points.size() < 2 or not is_instance_valid(_hitbox) or not _hitbox.active:
		return
	var opacity = _sprite.modulate.a
	if opacity <= 0.0:
		return
	for i in range(1, trail_points.size()):
		var back = to_local(trail_points[i - 1])
		var front = to_local(trail_points[i])
		var segment = front - back
		if segment.length_squared() <= 0.0:
			continue
		var tangent = segment.normalized()
		var normal = Vector2(-tangent.y, tangent.x)
		var along = float(i) / float(trail_points.size() - 1)
		var previous = float(i - 1) / float(trail_points.size() - 1)
		var back_width = 19.0 * previous * _slash_width
		var front_width = 19.0 * along * _slash_width
		for side in [-1.0, 1.0]:
			# Sweep both wings back from the red core to form a crescent.
			var wing = normal * side
			var back_tip = back + (wing - tangent * 0.48) * back_width
			var front_tip = front + (wing - tangent * 0.48) * front_width
			var haze = Color(0.37, 0.015, 0.08, 0.32 * along * opacity)
			if i > 1:
				draw_colored_polygon(PoolVector2Array([back, back_tip, front_tip]), haze)
			draw_colored_polygon(PoolVector2Array([back, front_tip, front]), haze)
			var back_core = back.linear_interpolate(back_tip, 0.48)
			var front_core = front.linear_interpolate(front_tip, 0.48)
			var scarlet = Color(0.97, 0.07, 0.19, 0.51 * along * opacity)
			if i > 1:
				draw_colored_polygon(PoolVector2Array([back, back_core, front_core]), scarlet)
			draw_colored_polygon(PoolVector2Array([back, front_core, front]), scarlet)


func _on_Hitbox_hit_something(thing_hit: Node, damage_dealt: int) -> void:
	if not is_instance_valid(thing_hit) or not is_instance_valid(_hitbox.from):
		return
	var blood_marks = _blood_marks
	var source_weapon = _hitbox.from
	var source_index = _get_player_index()
	var impact_angle = velocity.angle()
	var show_impact = damage_dealt > 0 and thing_hit is Enemy
	var impact_position = thing_hit.global_position + Vector2(0, -19) if show_impact else Vector2.ZERO
	._on_Hitbox_hit_something(thing_hit, damage_dealt)
	if show_impact:
		BLOOD_VFX.spawn(impact_position, impact_angle, true)
	if damage_dealt <= 0 or not is_instance_valid(thing_hit) or not thing_hit is Enemy or thing_hit.dead or thing_hit.is_queued_for_deletion():
		return
	var bleed = Node2D.new()
	bleed.set_script(BLEED_SCRIPT)
	var tick_ratio = 0.65 if blood_marks >= 25 else 0.35
	bleed.configure(source_weapon, source_index, int(max(2, round(damage_dealt * tick_ratio))))
	if blood_marks >= 25:
		bleed.ticks_left = 5
	thing_hit.add_child(bleed)
