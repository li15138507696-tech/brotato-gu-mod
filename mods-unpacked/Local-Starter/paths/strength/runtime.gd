extends Node

var _growth_spawner: Node
var _poll = 0.0

func _process(delta: float) -> void:
	_poll -= delta
	if _poll > 0.0:
		return
	_poll = 0.25
	var scene = get_tree().current_scene
	if not scene is Main:
		return
	var spawner = scene._entity_spawner
	if not is_instance_valid(spawner) or _growth_spawner == spawner:
		return
	_growth_spawner = spawner
	spawner.connect("enemy_spawned", self, "_on_gu_enemy_spawned")
	spawner.connect("enemy_respawned", self, "_on_gu_enemy_spawned")
	for enemy in spawner.get_all_enemies(false):
		_on_gu_enemy_spawned(enemy)

func _on_gu_enemy_spawned(enemy: Enemy) -> void:
	if is_instance_valid(enemy) and not enemy.is_connected("died", self, "_on_gu_enemy_died"):
		enemy.connect("died", self, "_on_gu_enemy_died")

func _on_gu_enemy_died(enemy: Enemy, args: Entity.DieArgs) -> void:
	if args.cleaning_up or not args.enemy_killed_by_player:
		return
	var player_index = args.killed_by_player_index
	if player_index < 0 or player_index >= RunData.players_data.size():
		return
	for item in RunData.get_player_items_ref(player_index) + RunData.players_data[player_index].weapons:
		if item.has_method("record_beast_strength_kill"):
			item.record_beast_strength_kill(player_index)
