extends Node

const STATE = preload("res://mods-unpacked/Local-Starter/systems/fang_yuan_state.gd")
const PHANTOM_SCENE = preload("res://mods-unpacked/Local-Starter/scenes/fang_yuan_myriad_phantom.tscn")
const SPAWN_INTERVALS = [4.0, 3.0, 2.0, 1.5, 1.0]

var _current_scene: Node
var _phantoms = {}
var _timers = {}


func _process(delta: float) -> void:
	var scene = get_tree().current_scene
	if not scene is Main:
		_current_scene = null
		_phantoms.clear()
		_timers.clear()
		return
	if scene != _current_scene:
		_current_scene = scene
		_phantoms.clear()
		_timers.clear()
	for player_index in range(RunData.players_data.size()):
		if not STATE.is_fang_yuan(player_index):
			continue
		var rank = int(STATE.get_state(player_index).myriad_rank)
		if rank <= 0:
			continue
		var active = _phantoms.get(player_index, [])
		for i in range(active.size() - 1, -1, -1):
			if not is_instance_valid(active[i]) or active[i].is_queued_for_deletion():
				active.remove(i)
		_phantoms[player_index] = active
		var timer = max(0.0, float(_timers.get(player_index, 0.0)) - delta)
		_timers[player_index] = timer
		if timer <= 0.0:
			_spawn_phantom(scene, player_index, rank, active)
			timer = SPAWN_INTERVALS[int(clamp(rank - 1, 0, SPAWN_INTERVALS.size() - 1))]
		_timers[player_index] = timer


func _spawn_phantom(scene: Main, player_index: int, rank: int, active: Array) -> void:
	if player_index >= scene._players.size() or not is_instance_valid(scene._players[player_index]):
		return
	var player = scene._players[player_index]
	var total_damage = 0.0
	var weapon_count = 0
	for weapon in RunData.get_player_weapons_ref(player_index):
		if weapon == null:
			continue
		total_damage += weapon.get_current_stats(player_index).damage
		weapon_count += 1
	var average_damage = total_damage / weapon_count if weapon_count > 0 else 1.0
	var fraction = 0.7 if rank >= 2 else 0.6
	var strength_marks = STATE.get_marks(player_index, "strength")
	if strength_marks >= 50:
		fraction *= 1.15
	var attack_interval = 1.0 / 1.15 if strength_marks >= 75 else 1.0
	var phantom = PHANTOM_SCENE.instance()
	phantom.configure(player_index, max(1, int(round(average_damage * fraction))), 18.0 if rank >= 5 else 12.0, attack_interval, strength_marks >= 100)
	scene.add_child(phantom)
	phantom.global_position = player.global_position + Vector2.RIGHT.rotated(randf() * 2.0 * PI) * 45.0
	active.append(phantom)
