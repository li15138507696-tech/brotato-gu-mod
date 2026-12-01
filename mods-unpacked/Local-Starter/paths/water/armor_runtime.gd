extends Node

const VISUAL = preload("res://mods-unpacked/Local-Starter/paths/water/armor_visual.gd")
const TIDE = preload("res://mods-unpacked/Local-Starter/paths/water/tide_cast.gd")
const FANG_STATE = preload("res://mods-unpacked/Local-Starter/systems/fang_yuan_state.gd")
const COMBAT = preload("res://mods-unpacked/Local-Starter/scenes/gu_combat.gd")
const SLOW = preload("res://mods-unpacked/Local-Starter/paths/water/slow.gd")
const IMPACT = preload("res://mods-unpacked/Local-Starter/paths/water/impact.gd")
const ITEM_ID = "item_ri_water_armor"
const BONUS = 10
const DURATION = 3.5
const COOLDOWN = 9.0
const SURGE_INTERVAL = 0.85
const SURGE_RADIUS = 340.0
const MARKER = "ri_water_armor_active"

var scene = null
var states = {}
var tide_states = {}


func _ready() -> void:
	name = "WaterArmorRuntime"
	pause_mode = Node.PAUSE_MODE_PROCESS


func clear_state(index) -> void:
	if not states.has(index):
		return
	var state = states[index]
	if index >= 0 and index < TempStats.player_stats.size() and TempStats.player_stats[index].has(MARKER):
		TempStats.player_stats[index].erase(MARKER)
		TempStats.remove_stat(Keys.stat_armor_hash, BONUS, index)
		if is_instance_valid(state.player) and not state.player.cleaning_up and not state.player.dead:
			state.player.update_player_stats()
	if is_instance_valid(state.visual):
		state.visual.queue_free()
	states.erase(index)


func _exit_tree() -> void:
	for index in states.keys():
		clear_state(index)
	clear_tides()


func clear_tides() -> void:
	for state in tide_states.values():
		if is_instance_valid(state.cast):
			state.cast.queue_free()
	tide_states.clear()


func _physics_process(delta: float) -> void:
	var current = get_tree().current_scene
	if current != scene:
		for index in states.keys():
			clear_state(index)
		scene = current
		clear_tides()
	if not scene is Main or scene._cleaning_up or not is_instance_valid(scene._entity_spawner):
		for index in states.keys():
			clear_state(index)
		clear_tides()
		return
	if get_tree().paused:
		return

	var has_enemies = not scene._entity_spawner.get_all_enemies(false).empty()
	var present = {}
	for player in scene._players:
		if not is_instance_valid(player):
			continue
		var index = player.player_index
		if index < 0 or index >= RunData.players_data.size():
			continue
		if player.dead or player._pending_die or player.cleaning_up or RunData.get_nb_item(Keys.generate_hash(ITEM_ID), index) <= 0:
			clear_state(index)
			continue
		present[index] = true
		if states.has(index) and states[index].player != player:
			clear_state(index)
		if not states.has(index):
			var visual = VISUAL.new()
			visual.name = "WaterArmorVisual"
			visual.position = Vector2(0, -24)
			visual.z_index = 100
			player.add_child(visual)
			states[index] = {"player": player, "visual": visual, "remaining": 0.0, "active_left": 0.0, "surge_timer": SURGE_INTERVAL}

		var state = states[index]
		var water_marks = FANG_STATE.get_marks(index, "water")
		if state.remaining > 0.0:
			state.remaining = max(0.0, state.remaining - delta * FANG_STATE.get_runtime_cooldown_rate(index))
		if state.active_left > 0.0:
			state.active_left -= delta
			if state.active_left <= 0.0 or not TempStats.player_stats[index].has(MARKER):
				if TempStats.player_stats[index].has(MARKER):
					TempStats.player_stats[index].erase(MARKER)
					TempStats.remove_stat(Keys.stat_armor_hash, BONUS, index)
					player.update_player_stats()
				state.visual.active = false
			elif water_marks >= 100:
				state.surge_timer -= delta
				if state.surge_timer <= 0.0:
					state.surge_timer += SURGE_INTERVAL
					_fire_surge(player, index)
		if state.remaining <= 0.0 and has_enemies:
			TempStats.add_stat(Keys.stat_armor_hash, BONUS, index)
			TempStats.player_stats[index][MARKER] = true
			player.update_player_stats()
			state.remaining = 7.5 if water_marks >= 75 else COOLDOWN
			state.surge_timer = SURGE_INTERVAL
			state.active_left = DURATION
			state.visual.active = true
		state.visual.active_left = state.active_left
		state.visual.max_duration = DURATION

	for index in states.keys():
		if not present.has(index):
			clear_state(index)
	update_tides(delta)


func _fire_surge(player, index: int) -> void:
	var target = _nearest_enemy(player.global_position, SURGE_RADIUS)
	if not is_instance_valid(target):
		return
	var origin = player.global_position + Vector2(0, -24)
	var destination = target.global_position
	var elemental = Utils.get_stat(Keys.stat_elemental_damage_hash, index)
	var damage = FANG_STATE.scale_damage(int(max(1, round(12.0 + elemental * 0.8))), index, "water")
	COMBAT.hit_enemy(target, damage, null, index)
	SLOW.apply(target, index)

	var splash = IMPACT.new()
	splash.direction = origin.direction_to(destination)
	scene.add_child(splash)
	splash.global_position = destination
	var wave = SurgeWave.new()
	scene.add_child(wave)
	wave.global_position = origin
	wave.endpoint = wave.to_local(destination)


func _nearest_enemy(origin: Vector2, radius: float):
	var nearest = null
	var best = radius * radius
	for enemy in scene._entity_spawner.get_all_enemies(false):
		if not TIDE.eligible(enemy):
			continue
		var distance = origin.distance_squared_to(enemy.global_position)
		if distance <= best:
			nearest = enemy
			best = distance
	return nearest


func update_tides(delta: float) -> void:
	var present = {}
	for player in scene._players:
		if not is_instance_valid(player) or player.dead or player._pending_die or player.cleaning_up:
			continue
		var index = player.player_index
		if index < 0 or index >= RunData.players_data.size() or RunData.get_nb_item(Keys.generate_hash(ITEM_ID), index) <= 0 or not TIDE.has_components(player):
			continue
		present[index] = true
		if tide_states.has(index) and tide_states[index].player != player:
			if is_instance_valid(tide_states[index].cast):
				tide_states[index].cast.queue_free()
			tide_states.erase(index)
		if not tide_states.has(index):
			tide_states[index] = {"player": player, "cooldown": 0.0, "cast": null}
		var state = tide_states[index]
		state.cooldown = max(0.0, state.cooldown - delta * FANG_STATE.get_runtime_cooldown_rate(index))
		if state.cooldown > 0.0 or is_instance_valid(state.cast):
			continue
		var nearest = _nearest_enemy(player.global_position, TIDE.TRAVEL)
		if is_instance_valid(nearest):
			var cast = TIDE.new()
			scene.add_child(cast)
			cast.setup(scene, player, player.global_position.direction_to(nearest.global_position))
			state.cast = cast
			state.cooldown = 9.5 if FANG_STATE.get_marks(index, "water") >= 100 else 12.0
	for index in tide_states.keys():
		if not present.has(index):
			if is_instance_valid(tide_states[index].cast):
				tide_states[index].cast.queue_free()
			tide_states.erase(index)


class SurgeWave extends Node2D:
	const LIFETIME = 0.22
	var endpoint = Vector2.ZERO
	var age = 0.0

	func _ready() -> void:
		z_index = 20

	func _process(delta: float) -> void:
		age += delta
		if age >= LIFETIME:
			queue_free()
		else:
			update()

	func _draw() -> void:
		var progress = age / LIFETIME
		var opacity = 1.0 - progress
		var bend = endpoint.normalized().tangent() * min(40.0, endpoint.length() * 0.24)
		var points = PoolVector2Array()
		for step in range(13):
			var fraction = float(step) / 12.0
			points.append(endpoint * fraction + bend * sin(fraction * PI) * (0.4 + progress))
		draw_polyline(points, Color(0.06, 0.49, 0.96, 0.65 * opacity), 9.0, true)
		draw_polyline(points, Color(0.68, 0.97, 1.0, opacity), 3.0, true)
