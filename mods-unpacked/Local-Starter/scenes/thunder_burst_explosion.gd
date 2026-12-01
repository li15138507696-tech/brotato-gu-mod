extends "res://projectiles/player_explosion.gd"

const FLASH = preload("res://mods-unpacked/Local-Starter/scenes/thunder_burst_flash.gd")
const FANG_STATE = preload("res://mods-unpacked/Local-Starter/systems/fang_yuan_state.gd")
const COMBAT = preload("res://mods-unpacked/Local-Starter/scenes/gu_combat.gd")
const ARC = preload("res://mods-unpacked/Local-Starter/scenes/thunder_arc.gd")

var _smoke_enabled = false

func set_smoke_amount(value: int) -> void:
	_smoke_enabled = value > 0
	if _smoke_enabled:
		.set_smoke_amount(value)

func emit_smoke() -> void:
	if _smoke_enabled:
		.emit_smoke()

func set_area(area: float) -> void:
	.set_area(area)
	# The parent recomputes scale from the explosion effect on every spawn.
	if is_inside_tree() and FANG_STATE.get_marks(player_index, "lightning") >= 25:
		scale *= 1.15

func start_explosion() -> void:
	.start_explosion()
	var flash = FLASH.new()
	flash.radius = 147.34 * scale.x
	var scene = Utils.get_scene_node()
	if not is_instance_valid(scene) or scene.is_queued_for_deletion():
		flash.free()
		return
	scene.add_child(flash)
	flash.global_position = global_position
	if FANG_STATE.get_marks(player_index, "lightning") >= 100 and scene is Main and not scene._cleaning_up and is_instance_valid(scene._entity_spawner) and randf() < 0.30:
		_zap_nearby(scene, global_position, player_index)

func _zap_nearby(scene: Main, origin: Vector2, source_index: int) -> void:
	var elemental = Utils.get_stat(Keys.stat_elemental_damage_hash, source_index)
	var damage = FANG_STATE.scale_damage(int(max(1, round(12.0 + elemental * 0.5))), source_index, "lightning")
	var enemies = scene._entity_spawner.get_all_enemies(false)
	var previous = null
	for _zap_index in range(2):
		var nearest = null
		var nearest_distance = 220.0 * 220.0
		for enemy in enemies:
			if not is_instance_valid(enemy) or enemy == previous or enemy.is_queued_for_deletion() or enemy.dead or enemy._pending_die or enemy._is_charmed or enemy._prevent_targeting:
				continue
			var distance = origin.distance_squared_to(enemy.global_position)
			if distance < nearest_distance or (nearest == null and distance == nearest_distance):
				nearest = enemy
				nearest_distance = distance
		if not is_instance_valid(nearest):
			break
		var arc = ARC.new()
		arc.z_index = 4
		scene.add_child(arc)
		arc.global_position = origin
		arc.add_point(Vector2.ZERO)
		arc.add_point(arc.to_local(nearest.global_position))
		COMBAT.hit_enemy(nearest, damage, null, source_index)
		previous = nearest
