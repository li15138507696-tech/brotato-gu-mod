extends Node

const FIELD = preload("res://mods-unpacked/Local-Starter/paths/earth/field.gd")
const FANG_STATE = preload("res://mods-unpacked/Local-Starter/systems/fang_yuan_state.gd")
const COMBAT = preload("res://mods-unpacked/Local-Starter/scenes/gu_combat.gd")
const SLOW = preload("res://mods-unpacked/Local-Starter/paths/water/slow.gd")
const ARMOR = "item_ri_earth_stone_armor"
const MUD = "item_ri_earth_mud_gu"
const MARKER = "ri_earth_armor_active"
const BONUS = 16
const PULSE_RADIUS = 135.0
const SHATTER_RADIUS = 175.0
var scene = null
var states = {}

func _ready() -> void:
	name = "EarthPathRuntime"
	pause_mode = Node.PAUSE_MODE_PROCESS

func clear_player(index) -> void:
	if not states.has(index):
		return
	var state = states[index]
	_remove_armor(index, state)
	for node in [state.field, state.roots, state.visual]:
		if is_instance_valid(node):
			node.queue_free()
	states.erase(index)

func _remove_armor(index: int, state: Dictionary) -> void:
	var granted = int(state.armor_bonus)
	state.armor_bonus = 0
	state.armor_left = 0.0
	if granted <= 0 or index < 0 or index >= TempStats.player_stats.size():
		return
	# A TempStats reset clears the marker and the bonus together.
	if not TempStats.player_stats[index].has(MARKER):
		return
	TempStats.player_stats[index].erase(MARKER)
	TempStats.remove_stat(Keys.stat_armor_hash, granted, index)
	if is_instance_valid(state.player) and not state.player.dead and not state.player.cleaning_up:
		state.player.update_player_stats()

func clear_all() -> void:
	for index in states.keys():
		clear_player(index)

func _exit_tree() -> void:
	clear_all()

func has_dragon(player) -> bool:
	for weapon in player.current_weapons:
		if is_instance_valid(weapon) and weapon.weapon_id == "weapon_ri_earth_dragon":
			return true
	return false

func _physics_process(delta: float) -> void:
	var current = get_tree().current_scene
	if current != scene:
		clear_all()
		scene = current
	if not scene is Main or scene._cleaning_up or not is_instance_valid(scene._entity_spawner):
		clear_all()
		return
	if get_tree().paused:
		return
	var present = {}
	var enemies = scene._entity_spawner.get_all_enemies(false)
	for player in scene._players:
		if not is_instance_valid(player):
			continue
		var index = player.player_index
		if index < 0 or index >= RunData.players_data.size() or index >= TempStats.player_stats.size():
			continue
		var armor = RunData.get_nb_item(Keys.generate_hash(ARMOR), index) > 0
		var mud = RunData.get_nb_item(Keys.generate_hash(MUD), index) > 0
		if player.dead or player._pending_die or player.cleaning_up or not (armor or mud):
			clear_player(index)
			continue
		present[index] = true
		if states.has(index) and states[index].player != player:
			clear_player(index)
		if not states.has(index):
			var visual = FIELD.new()
			player.add_child(visual)
			visual.setup_armor(player)
			states[index] = {"player": player, "armor_cd": 0.0, "armor_left": 0.0, "armor_bonus": 0, "mud_cd": 0.0, "roots_cd": 0.0, "field": null, "roots": null, "visual": visual}
		var state = states[index]
		var earth_marks = FANG_STATE.get_marks(index, "earth")
		var cooldown_delta = delta * FANG_STATE.get_runtime_cooldown_rate(index)
		state.armor_cd = max(0.0, state.armor_cd - cooldown_delta)
		state.mud_cd = max(0.0, state.mud_cd - cooldown_delta)
		state.roots_cd = max(0.0, state.roots_cd - cooldown_delta)
		if state.armor_bonus > 0:
			state.armor_left = max(0.0, state.armor_left - delta)
			var has_bonus = TempStats.player_stats[index].has(MARKER)
			if not armor or not has_bonus or state.armor_left <= 0.0:
				var natural_expiry = armor and has_bonus and state.armor_left <= 0.0
				_remove_armor(index, state)
				if natural_expiry and earth_marks >= 100 and not enemies.empty():
					_shatter(player, index, enemies)
		state.visual.active = state.armor_bonus > 0
		if not mud and is_instance_valid(state.field):
			state.field.queue_free()
		var combo = armor and mud and has_dragon(player)
		if not combo and is_instance_valid(state.roots):
			state.roots.queue_free()
		var nearest = null
		var best = 420.0 * 420.0
		for enemy in enemies:
			if FIELD.eligible(enemy):
				var d = player.global_position.distance_squared_to(enemy.global_position)
				if d <= best:
					best = d
					nearest = enemy
		if not is_instance_valid(nearest):
			continue
		if armor and state.armor_cd <= 0.0:
			state.armor_bonus = 22 if earth_marks >= 25 else BONUS
			TempStats.add_stat(Keys.stat_armor_hash, state.armor_bonus, index)
			TempStats.player_stats[index][MARKER] = true
			player.update_player_stats()
			state.armor_left = 6.0 if earth_marks >= 25 else 5.0
			state.armor_cd = 7.5
			_armor_pulse(player, index, enemies)
		if mud and state.mud_cd <= 0.0 and not is_instance_valid(state.field):
			var field = FIELD.new()
			scene.add_child(field)
			field.setup_field(scene, player, nearest.global_position, false)
			state.field = field
			state.mud_cd = 8.5
		if combo and state.roots_cd <= 0.0 and not is_instance_valid(state.roots):
			var roots = FIELD.new()
			scene.add_child(roots)
			roots.setup_field(scene, player, nearest.global_position, true)
			state.roots = roots
			state.roots_cd = 7.5 if earth_marks >= 75 else 10.0
	for index in states.keys():
		if not present.has(index):
			clear_player(index)


func _armor_pulse(player, index: int, enemies: Array) -> void:
	if scene._cleaning_up or get_tree().paused:
		return
	var origin = player.global_position
	var quake = FIELD.new()
	scene.add_child(quake)
	quake.setup_quake(scene, origin, PULSE_RADIUS)
	var armor_stat = max(0, Utils.get_stat(Keys.stat_armor_hash, index))
	var elemental = max(0, Utils.get_stat(Keys.stat_elemental_damage_hash, index))
	var damage = FANG_STATE.scale_damage(int(max(1, round(14.0 + armor_stat * 1.2 + elemental * 0.5))), index, "earth")
	for enemy in enemies:
		if not FIELD.eligible(enemy) or origin.distance_squared_to(enemy.global_position) > PULSE_RADIUS * PULSE_RADIUS:
			continue
		var direction = origin.direction_to(enemy.global_position)
		if COMBAT.hit_enemy(enemy, damage, null, index) > 0 and is_instance_valid(enemy) and not enemy._pending_die:
			SLOW.apply(enemy)
			enemy.knockback_vector = (Vector2.RIGHT if direction == Vector2.ZERO else direction) * 7.0


func _shatter(player, index: int, enemies: Array) -> void:
	if scene._cleaning_up or get_tree().paused:
		return
	var origin = player.global_position
	var quake = FIELD.new()
	scene.add_child(quake)
	quake.setup_quake(scene, origin, SHATTER_RADIUS)

	var elemental = max(0, Utils.get_stat(Keys.stat_elemental_damage_hash, index))
	var armor_stat = max(0, Utils.get_stat(Keys.stat_armor_hash, index))
	var damage = FANG_STATE.scale_damage(int(max(1, round(36.0 + elemental * 1.2 + armor_stat * 1.5))), index, "earth")
	for enemy in enemies:
		if not FIELD.eligible(enemy) or origin.distance_squared_to(enemy.global_position) > SHATTER_RADIUS * SHATTER_RADIUS:
			continue
		var direction = origin.direction_to(enemy.global_position)
		if COMBAT.hit_enemy(enemy, damage, null, index) > 0 and is_instance_valid(enemy) and not enemy._pending_die:
			SLOW.apply(enemy)
			enemy.knockback_vector = (Vector2.RIGHT if direction == Vector2.ZERO else direction) * 10.0

