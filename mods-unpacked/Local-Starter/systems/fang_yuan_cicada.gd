extends Node

const GU_STATE = preload("res://mods-unpacked/Local-Starter/systems/gu_master/state.gd")
const PROFILES = preload("res://mods-unpacked/Local-Starter/systems/gu_master/profiles.gd")
const MOD_ID = "Local-Starter"
const REBIRTH_FX = preload("res://mods-unpacked/Local-Starter/systems/cicada_rebirth_fx.gd")

var _scene: Node
var _reviving = {}


func _process(_delta: float) -> void:
	var scene = get_tree().current_scene
	if not scene is Main:
		_scene = null
		_reviving.clear()
		return
	if scene != _scene:
		_scene = scene
		_reviving.clear()
	for player in scene._players:
		if not is_instance_valid(player) or not PROFILES.has_mechanism(player.player_index, "cicada"):
			continue
		if not player.is_connected("health_updated", self, "_on_health_updated"):
			player.connect("health_updated", self, "_on_health_updated")


func _on_health_updated(player: Player, current_health: int, _max_health: int) -> void:
	if current_health > 0 or player.dead or not PROFILES.has_mechanism(player.player_index, "cicada"):
		return
	var state = GU_STATE.get_state(player.player_index)
	if not state.cicada_unlocked or (int(state.cicada_uses) >= GU_STATE.CICADA_CHARGES and not _reviving.get(player.player_index, false)):
		return
	if int(state.cicada_last_trigger_wave) == RunData.current_wave and not _reviving.get(player.player_index, false):
		return
	if not _reviving.get(player.player_index, false):
		state.cicada_uses = int(state.cicada_uses) + 1
		state.cicada_last_trigger_wave = RunData.current_wave
		state.cicada_used = int(state.cicada_uses) >= GU_STATE.CICADA_CHARGES
		_reviving[player.player_index] = true
		call_deferred("_finish_revival", player, player.player_index)
		ModLoaderLog.info("Fang Yuan Spring Autumn Cicada prevented lethal damage", MOD_ID)
	player.current_stats.health = max(1, int(ceil(player.max_stats.health * 0.5)))
	player.emit_signal("health_updated", player, player.current_stats.health, player.max_stats.health)
	player.set_burning(false)
	for stat in TempStats.player_stats[player.player_index].keys():
		var value = TempStats.player_stats[player.player_index][stat]
		if (typeof(value) == TYPE_INT or typeof(value) == TYPE_REAL) and value < 0:
			TempStats.set_stat(stat, 0, player.player_index)
	player.disable_hurtbox()
	player._invincibility_timer.start(3.0)


func _clear_reviving(player_index: int) -> void:
	_reviving.erase(player_index)


func _finish_revival(player: Player, player_index: int) -> void:
	# The base hit continues after health_updated and replaces the iframe timer.
	if is_instance_valid(player) and not player.dead:
		player.set_burning(false)
		for stat in TempStats.player_stats[player_index].keys():
			var value = TempStats.player_stats[player_index][stat]
			if (typeof(value) == TYPE_INT or typeof(value) == TYPE_REAL) and value < 0:
				TempStats.set_stat(stat, 0, player_index)
		player.disable_hurtbox()
		player._invincibility_timer.start(3.0)
		var layer = CanvasLayer.new()
		layer.layer = 110
		layer.pause_mode = Node.PAUSE_MODE_PROCESS
		var fx = REBIRTH_FX.new()
		fx.player = player
		fx.remaining = GU_STATE.CICADA_CHARGES - int(GU_STATE.get_state(player_index).cicada_uses)
		fx.connect("finished", self, "_on_rebirth_finished", [player, player_index])
		get_tree().current_scene.add_child(layer)
		layer.add_child(fx)
	else:
		_clear_reviving(player_index)


func _on_rebirth_finished(player: Player, player_index: int) -> void:
	if is_instance_valid(player) and not player.dead:
		player.disable_hurtbox()
		player._invincibility_timer.start(3.0)
	_clear_reviving(player_index)
