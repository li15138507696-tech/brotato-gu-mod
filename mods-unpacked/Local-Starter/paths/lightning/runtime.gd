extends Node

const CAST = preload("res://mods-unpacked/Local-Starter/paths/lightning/cast.gd")
const FANG_STATE = preload("res://mods-unpacked/Local-Starter/systems/fang_yuan_state.gd")
const ITEM_ID = "item_ri_lightning_wing_gu"
const COOLDOWN = 12.0
const TRIGGER_RANGE = 350.0

var scene = null
var states = {}

func _ready() -> void:
	name = "LightningPolarityRuntime"

func has_components(player_index: int) -> bool:
	if player_index < 0 or player_index >= RunData.players_data.size():
		return false
	if RunData.get_nb_item(Keys.generate_hash(ITEM_ID), player_index) <= 0:
		return false
	var burst = false
	var shield = false
	for weapon in RunData.get_player_weapons_ref(player_index):
		if weapon == null:
			continue
		burst = burst or weapon.weapon_id == "weapon_ri_thunder_burst"
		shield = shield or weapon.weapon_id == "weapon_ri_thunder_shield"
	return burst and shield

func clear_state() -> void:
	for state in states.values():
		if is_instance_valid(state.cast):
			state.cast.queue_free()
	states.clear()

func _exit_tree() -> void:
	clear_state()

func _physics_process(delta: float) -> void:
	var current = get_tree().current_scene
	if current != scene:
		clear_state()
		scene = current
	if not scene is Main:
		return
	if scene._cleaning_up:
		clear_state()
		return
	if get_tree().paused:
		return
	var present = {}
	for player in scene._players:
		if not is_instance_valid(player):
			continue
		var player_index = player.player_index
		present[player_index] = true
		if player.dead or player._pending_die or player.cleaning_up or not has_components(player_index):
			if states.has(player_index):
				var old_cast = states[player_index].cast
				if is_instance_valid(old_cast):
					old_cast.queue_free()
				states.erase(player_index)
			continue
		if not states.has(player_index):
			states[player_index] = {"remaining": 0.0, "cast": null}
		var state = states[player_index]
		state.remaining = max(0.0, state.remaining - delta * FANG_STATE.get_runtime_cooldown_rate(player_index))
		if state.remaining > 0.0 or is_instance_valid(state.cast):
			continue
		for enemy in scene._entity_spawner.get_all_enemies(false):
			if CAST.eligible(enemy) and enemy.global_position.distance_squared_to(player.global_position) <= TRIGGER_RANGE * TRIGGER_RANGE:
				var cast = CAST.new()
				scene.add_child(cast)
				cast.setup(scene, player)
				state.cast = cast
				state.remaining = COOLDOWN
				break
	for player_index in states.keys():
		if not present.has(player_index):
			var old_cast = states[player_index].cast
			if is_instance_valid(old_cast):
				old_cast.queue_free()
			states.erase(player_index)
