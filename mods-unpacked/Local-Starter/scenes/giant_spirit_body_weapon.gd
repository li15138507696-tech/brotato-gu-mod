extends "res://weapons/melee/melee_weapon.gd"

const FANG_STATE = preload("res://mods-unpacked/Local-Starter/systems/fang_yuan_state.gd")
const IMPACT = preload("res://mods-unpacked/Local-Starter/scenes/giant_spirit_impact.gd")

func init_stats(at_wave_begin: bool = true) -> void:
	.init_stats(at_wave_begin)
	FANG_STATE.apply_weapon_dao_scaling(self)


func _process(delta: float) -> void:
	._process(delta)
	sprite.visible = _is_shooting

func on_weapon_hit_something(thing_hit, damage, args) -> void:
	.on_weapon_hit_something(thing_hit, damage, args)
	if is_instance_valid(thing_hit) and thing_hit is Node2D:
		_spawn_giant_impact(thing_hit.global_position)

func _spawn_giant_impact(contact: Vector2) -> void:
	var effect = IMPACT.new()
	effect.name = "GiantSpiritHitImpact"
	var origin = _parent.global_position if is_instance_valid(_parent) else global_position
	var direction = contact - origin
	effect.direction = direction.normalized() if direction.length_squared() > 0.01 else Vector2.RIGHT
	get_tree().current_scene.add_child(effect)
	effect.global_position = contact
