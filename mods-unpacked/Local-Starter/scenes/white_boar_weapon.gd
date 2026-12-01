extends "res://weapons/melee/melee_weapon.gd"

const ALL_OUT_ITEM_ID = "item_ri_all_out_effort_gu_proto"
const PHANTOM_SCENE_PATH = "res://mods-unpacked/Local-Starter/scenes/boar_phantom.tscn"
const PHANTOM_CHANCES = [0.15, 0.25, 0.35, 0.45]
const FANG_STATE = preload("res://mods-unpacked/Local-Starter/systems/fang_yuan_state.gd")

var _next_phantom_offset = 0.22


func init_stats(at_wave_begin: bool = true) -> void:
	.init_stats(at_wave_begin)
	FANG_STATE.apply_weapon_dao_scaling(self)
	if FANG_STATE.get_marks(player_index, "strength") >= 25:
		current_stats.knockback += 1
		update_knockback()


func _process(delta: float) -> void:
	._process(delta)
	sprite.visible = _is_shooting


func shoot() -> void:
	var has_all_out = RunData.get_nb_item(Keys.generate_hash(ALL_OUT_ITEM_ID), player_index) > 0
	var chance = PHANTOM_CHANCES[int(clamp(tier, 0, PHANTOM_CHANCES.size() - 1))]
	var strength_marks = FANG_STATE.get_marks(player_index, "strength")
	if strength_marks >= 50:
		chance += 0.15
	if has_all_out or randf() < chance:
		_spawn_boar_phantom(has_all_out, strength_marks)
	.shoot()


func on_killed_something(thing_killed: Node, hitbox: Hitbox) -> void:
	.on_killed_something(thing_killed, hitbox)
	var weapons = RunData.get_player_weapons_ref(player_index)
	if weapon_pos < 0 or weapon_pos >= weapons.size():
		return
	var weapon_data = weapons[weapon_pos]
	if weapon_data.has_method("record_beast_strength_kill") and weapon_data.record_beast_strength_kill(player_index):
		emit_signal("tracked_value_updated", 1)


func _spawn_boar_phantom(has_all_out: bool, strength_marks: int) -> void:
	var phantom_scene = load(PHANTOM_SCENE_PATH)
	if phantom_scene == null:
		ModLoaderLog.error("Cannot load boar phantom", "Local-Starter")
		return

	var phantom_stats = RangedWeaponStats.new()
	phantom_stats.projectile_scene = phantom_scene
	phantom_stats.damage = max(1, int(round(current_stats.damage * 2.0)))
	phantom_stats.accuracy = current_stats.accuracy
	phantom_stats.crit_chance = current_stats.crit_chance
	phantom_stats.crit_damage = current_stats.crit_damage
	phantom_stats.knockback = current_stats.knockback
	phantom_stats.max_range = int(round(current_stats.max_range * 2.0))
	phantom_stats.projectile_speed = 700
	phantom_stats.scaling_stats = current_stats.scaling_stats.duplicate(true)

	if strength_marks >= 50 and has_all_out:
		phantom_stats.max_range = int(round(phantom_stats.max_range * 1.15))
		phantom_stats.projectile_speed = int(round(phantom_stats.projectile_speed * 1.15))

	_launch_phantom(phantom_stats, rotation, 18.0)
	if strength_marks >= 100 and randf() < 0.35:
		_launch_phantom(phantom_stats, rotation + _next_phantom_offset, 6.0)
		_next_phantom_offset = -_next_phantom_offset


func _launch_phantom(phantom_stats: RangedWeaponStats, heading: float, lead: float) -> void:
	var args = WeaponServiceSpawnProjectileArgs.new()
	args.from_player_index = player_index
	args.knockback_direction = Vector2.RIGHT.rotated(heading)
	args.damage_tracking_key_hash = damage_tracking_key_hash
	var start_pos = global_position + args.knockback_direction * lead
	var phantom = WeaponService.spawn_projectile(start_pos, phantom_stats, heading, self, args)
	if is_instance_valid(phantom) and not phantom._hitbox.is_connected("killed_something", self, "on_killed_something"):
		phantom._hitbox.connect("killed_something", self, "on_killed_something", [phantom._hitbox])
