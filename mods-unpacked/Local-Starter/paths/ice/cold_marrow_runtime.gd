extends Node

const DART = preload("res://mods-unpacked/Local-Starter/paths/ice/cold_marrow_dart.gd")
const TARGETS = preload("res://mods-unpacked/Local-Starter/paths/water/dragon_cast.gd")
const ITEM_ID = "item_ri_cold_marrow_gu"
const CAST_PERIOD = 10.0

var _item_hash = Keys.generate_hash(ITEM_ID)
var _battle = null
var _cooldowns = {}
onready var _traits = get_parent().get_node("DaoTraitsRuntime")


func _physics_process(delta: float) -> void:
	var scene = get_tree().current_scene
	if scene != _battle:
		_battle = scene
		_cooldowns.clear()
	if not scene is Main or scene._cleaning_up or not is_instance_valid(scene._entity_spawner) or scene._wave_timer.time_left <= 0.0:
		return
	for player in scene._players:
		if not is_instance_valid(player) or player.dead or player._pending_die or player.cleaning_up:
			continue
		var index = player.player_index
		if RunData.get_nb_item(_item_hash, index) <= 0:
			_cooldowns.erase(index)
			continue
		var left = max(0.0, _cooldowns.get(index, 0.0) - delta)
		_cooldowns[index] = left
		if left > 0.0:
			continue
		var nearest = _find_target(player.global_position, scene._entity_spawner.get_all_enemies(false))
		if not is_instance_valid(nearest):
			continue
		_cooldowns[index] = CAST_PERIOD
		var orbit = player.get_node_or_null(ITEM_ID + "_orbit")
		var origin = orbit.global_position if is_instance_valid(orbit) else player.global_position
		var dart = DART.new()
		scene.add_child(dart)
		dart.setup(origin, nearest, _traits, index, _item_hash)


func _find_target(origin: Vector2, enemies: Array):
	var nearest = null
	var nearest_distance = DART.FLIGHT_RANGE * DART.FLIGHT_RANGE
	for enemy in enemies:
		if not TARGETS.eligible(enemy):
			continue
		var distance = origin.distance_squared_to(enemy.global_position)
		if distance <= nearest_distance:
			nearest_distance = distance
			nearest = enemy
	return nearest
