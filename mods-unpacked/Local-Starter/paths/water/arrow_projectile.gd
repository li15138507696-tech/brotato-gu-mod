extends "res://projectiles/player_projectile.gd"

const SLOW = preload("res://mods-unpacked/Local-Starter/paths/water/slow.gd")
const IMPACT = preload("res://mods-unpacked/Local-Starter/paths/water/impact.gd")

var phase = 0.0
var _visual_life = 0.0

func _on_Hitbox_hit_something(thing_hit: Node, damage_dealt: int) -> void:
	if damage_dealt > 0:
		SLOW.apply(thing_hit, _get_player_index())
		var battle = Utils.get_scene_node()
		if battle is Main and not battle._cleaning_up:
			var splash = IMPACT.new()
			battle.add_child(splash)
			splash.global_position = global_position
			splash.rotation = velocity.angle()
	._on_Hitbox_hit_something(thing_hit, damage_dealt)


func shoot() -> void:
	phase = 0.0
	_visual_life = 0.0
	.shoot()


func _physics_process(delta: float) -> void:
	._physics_process(delta)
	phase += delta * 24.0
	_visual_life += delta
	if is_instance_valid(_sprite):
		_sprite.position.y = sin(phase) * 2.5
		_sprite.phase = phase
		_sprite.life = _visual_life
		_sprite.update()
