extends Node

signal player_hit_enemy(player_index, enemy, real_damage, is_crit)
signal trait_crit(player_index, enemy, damage)

const GU_STATE = preload("res://mods-unpacked/Local-Starter/systems/gu_master/state.gd")
const FX = preload("res://mods-unpacked/Local-Starter/systems/dao_traits/fx.gd")
const LAWS = preload("res://mods-unpacked/Local-Starter/systems/dao_traits/group_laws.gd")
const ELEMENTS = preload("res://mods-unpacked/Local-Starter/systems/dao_traits/group_elements.gd")
const CRAFT = preload("res://mods-unpacked/Local-Starter/systems/dao_traits/group_craft.gd")
const PROTECTION_PRIORITY = ["luck", "shadow", "bone", "phantom"]
const DREAM_BLAST_RADIUS = 80.0

var fx
var _scene: Main
var _wave_ended = true
var _in_trait_proc: bool = false
var _in_trait_heal: bool = false
var _enemy_prev_hp = {}
var _enemies = {}
var _players = {}
var _protection_queue = {}
var _temp_stats = {}
var _fruit_pickups = []
var _stasis_entries = {}
var _player_states = {}
var _periods = {}
var _time_slow_applied = false
var _trait_killing_paths = {}


func _enter_tree() -> void:
	name = "DaoTraitsRuntime"


func _process(delta: float) -> void:
	var scene = get_tree().current_scene
	if not is_instance_valid(_scene) or scene != _scene:
		_leave_wave()
		if scene is Main:
			_enter_wave(scene)
	if not is_instance_valid(_scene) or _wave_ended:
		return
	if _scene._cleaning_up or _scene._wave_timer.time_left <= 0.0:
		_end_wave()
		return

	for enemy in _enemies.values():
		if is_live_enemy(enemy):
			_enemy_prev_hp[enemy.get_instance_id()] = enemy.current_stats.health
	_tick_stasis(delta)
	_flush_fruit_pickups()
	for player in _scene._players:
		if not is_instance_valid(player) or player.dead or player.cleaning_up:
			continue
		var index = player.player_index
		if not GU_STATE.is_gu_master(index):
			continue
		if not _players.has(index):
			_track_player(player)
		var state = _player_states[index]
		var step = delta * GU_STATE.get_runtime_cooldown_rate(index)
		for path in state.practice_cooldowns:
			state.practice_cooldowns[path] -= delta
		LAWS.tick(self, player, state, step, delta)
		ELEMENTS.tick(self, player, state, step, delta)
		CRAFT.tick(self, player, state, step, delta)


func _enter_wave(scene: Main) -> void:
	_scene = scene
	_wave_ended = false
	fx = FX.new()
	scene.add_child(fx)
	scene.connect("tree_exiting", self, "_leave_wave")
	scene.connect("end_of_the_wave", self, "_end_wave")
	scene._wave_timer.connect("timeout", self, "_end_wave")
	scene._entity_spawner.connect("enemy_spawned", self, "_track_enemy")
	scene._entity_spawner.connect("enemy_respawned", self, "_track_enemy")
	get_tree().connect("node_added", self, "_on_node_added")
	for enemy in scene._entity_spawner.get_all_enemies():
		_track_enemy(enemy)
	for item in scene._consumables:
		_on_node_added(item)


func _leave_wave() -> void:
	_end_wave()
	if is_instance_valid(_scene):
		_disconnect(_scene, "tree_exiting", "_leave_wave")
		_disconnect(_scene, "end_of_the_wave", "_end_wave")
		_disconnect(_scene._wave_timer, "timeout", "_end_wave")
		_disconnect(_scene._entity_spawner, "enemy_spawned", "_track_enemy")
		_disconnect(_scene._entity_spawner, "enemy_respawned", "_track_enemy")
	if is_instance_valid(fx):
		fx.queue_free()
	fx = null
	_scene = null


func _end_wave() -> void:
	if _wave_ended:
		return
	_wave_ended = true
	_disconnect(get_tree(), "node_added", "_on_node_added")
	for index in _players.keys():
		_release_player(index)
	for id in _stasis_entries.keys():
		_release_dream_stasis(id, false)
	for id in _enemies.keys():
		_untrack_enemy(id)
	_fruit_pickups.clear()
	if _time_slow_applied and is_equal_approx(EntityService.enemy_time_factor, 0.55):
		EntityService.stop_enemy_time_slow()
	_time_slow_applied = false
	if is_instance_valid(fx):
		fx.clear()


func _exit_tree() -> void:
	_leave_wave()


func _disconnect(node, event: String, method: String) -> void:
	if is_instance_valid(node) and node.is_connected(event, self, method):
		node.disconnect(event, self, method)


func _track_player(player) -> void:
	var index = player.player_index
	_players[index] = player
	var player_data = RunData.players_data[index]
	_player_states[index] = {
		"practice_cooldowns": {},
		"laws": {},
		"elements": {},
		"craft": {"level": player_data.current_level},
		"pickup_count": player_data.consumables_picked_up_this_run
	}
	player.connect("took_damage", self, "_on_player_took_damage")
	player.connect("died", self, "_on_player_died")
	player.connect("healed", self, "_on_native_heal")


func _release_player(index: int) -> void:
	var player = _players.get(index)
	var queue = _protection_queue.get(index, [])
	if is_instance_valid(player):
		player._hit_protection = int(max(0, player._hit_protection - queue.size()))
	_disconnect(player, "took_damage", "_on_player_took_damage")
	_disconnect(player, "died", "_on_player_died")
	_disconnect(player, "healed", "_on_native_heal")
	for source in _temp_stats.get(index, {}).values():
		for stat in source:
			var entry = source[stat]
			if TempStats.player_stats[index] == entry.stats:
				TempStats.remove_stat(stat, entry.amount, index)
	_temp_stats.erase(index)
	_protection_queue.erase(index)
	_players.erase(index)
	if is_instance_valid(fx):
		fx.clear_slaves(index)
	_player_states.erase(index)
	_periods.erase(index)
	for id in _stasis_entries.keys():
		if _stasis_entries[id].player_index == index:
			_release_dream_stasis(id, false)


func _on_player_died(player, _args) -> void:
	_release_player(player.player_index)


func set_trait_temp_stat(index: int, path: String, stat: int, amount: int) -> void:
	if _wave_ended or not _players.has(index):
		return
	var sources = _temp_stats.get(index, {})
	if amount == 0 and not sources.has(path):
		return
	var changes = sources.get(path, {})
	var current = TempStats.player_stats[index]
	var entry = changes.get(stat, {})
	var previous = int(entry.amount) if not entry.empty() and entry.stats == current else 0
	if amount != previous:
		TempStats.add_stat(stat, amount - previous, index)
	if amount == 0:
		changes.erase(stat)
	else:
		changes[stat] = {"stats": current, "amount": amount}
	if changes.empty():
		sources.erase(path)
	else:
		sources[path] = changes
	_temp_stats[index] = sources


func grant_protection(player_index: int, player, source_path: String, max_for_source: int) -> bool:
	if _wave_ended or not is_instance_valid(player) or player.dead or player.cleaning_up or player.player_index != player_index or not PROTECTION_PRIORITY.has(source_path):
		return false
	if not _players.has(player_index):
		if not GU_STATE.is_gu_master(player_index):
			return false
		_track_player(player)
	if _players[player_index] != player:
		return false
	var queue = _protection_queue.get(player_index, [])
	if queue.count(source_path) >= max_for_source:
		return false
	queue.append(source_path)
	_protection_queue[player_index] = queue
	player._hit_protection += 1
	return true


func consume_protection(player_index: int) -> String:
	var queue = _protection_queue.get(player_index, [])
	for path in PROTECTION_PRIORITY:
		if queue.has(path):
			queue.erase(path)
			return path
	return ""


func _on_player_took_damage(player, value, _direction, _crit, dodged, protected, _armor, args, _hit_type, _one_shot) -> void:
	var index = player.player_index
	if _wave_ended or _scene._cleaning_up or not _player_states.has(index):
		return
	var state = _player_states[index]
	if protected:
		var source = consume_protection(index)
		if source != "":
			record_practice(index, source, 0.8)
		match source:
			"luck":
				LAWS.on_protection_consumed(self, player, state)
			"bone":
				ELEMENTS.on_protection_consumed(self, player)
			"shadow":
				ELEMENTS.shadow_retaliation(self, player)
		ELEMENTS.on_qi_contact(self, player, state.elements, GU_STATE.get_marks(index, "qi"))
		return
	if dodged:
		LAWS.on_dodge(self, player, state)
		ELEMENTS.on_dodge(self, player, state)
	elif value > 0 and not player.dead and player.current_stats.health > 0 and not player.uses_materials_as_health():
		var before = player.current_stats.health + value
		LAWS.on_hurt(self, player, state, value, before)
		ELEMENTS.on_hurt(self, player, state, value, before, args)
		CRAFT.on_hurt(self, player, state, value)


func _on_native_heal(value: int, index: int) -> void:
	if value <= 0 or _wave_ended or _scene._cleaning_up or _in_trait_heal or not _player_states.has(index):
		return
	var state = _player_states[index]
	var count = RunData.players_data[index].consumables_picked_up_this_run
	if state.get("fruit_heal_count", -1) == count:
		state.erase("fruit_heal_count")
		return
	if count > state.pickup_count:
		# When Main's listener runs first, hold its heal until the pickup identifies the item.
		if not state.has("pickup_heal"):
			var player = _players[index]
			state.pickup_heal = {"count": count, "was_full": player.current_stats.health - value >= player.max_stats.health}
		return
	ELEMENTS.on_native_heal(self, index, state)


func _track_enemy(enemy) -> void:
	if _wave_ended or not is_live_enemy(enemy):
		return
	var id = enemy.get_instance_id()
	_enemy_prev_hp[id] = enemy.current_stats.health
	if _enemies.has(id):
		return
	_enemies[id] = enemy
	enemy.connect("took_damage", self, "_on_enemy_took_damage")
	enemy.connect("healed", self, "_on_enemy_healed")
	enemy.connect("died", self, "_on_enemy_died")
	enemy.connect("tree_exiting", self, "_untrack_enemy", [id])


func _untrack_enemy(id: int) -> void:
	var enemy = _enemies.get(id)
	_disconnect(enemy, "took_damage", "_on_enemy_took_damage")
	_disconnect(enemy, "healed", "_on_enemy_healed")
	_disconnect(enemy, "died", "_on_enemy_died")
	_disconnect(enemy, "tree_exiting", "_untrack_enemy")
	_enemies.erase(id)
	_enemy_prev_hp.erase(id)
	_trait_killing_paths.erase(id)
	for state in _player_states.values():
		LAWS.forget_enemy(state, id)
		ELEMENTS.forget_enemy(state, id)
		CRAFT.forget_enemy(state, id)


func _on_enemy_died(enemy, args) -> void:
	var index = args.killed_by_player_index
	if not _wave_ended and not _scene._cleaning_up and not args.cleaning_up and args.enemy_killed_by_player and _player_states.has(index):
		var player = _players[index]
		var state = _player_states[index]
		LAWS.on_enemy_killed(self, index, state)
		ELEMENTS.on_enemy_killed(self, player, state, enemy, _trait_killing_paths.get(enemy.get_instance_id(), ""))
		CRAFT.on_enemy_killed(self, index)
	_untrack_enemy(enemy.get_instance_id())


func _on_enemy_healed(enemy) -> void:
	_enemy_prev_hp[enemy.get_instance_id()] = enemy.current_stats.health


func _on_enemy_took_damage(enemy, raw, _direction, crit, _dodge, _protected, _armor, args, _hit_type, _one_shot) -> void:
	var id = enemy.get_instance_id()
	var current = int(max(0, enemy.current_stats.health))
	var previous = int(_enemy_prev_hp.get(id, current + int(max(0, raw))))
	_enemy_prev_hp[id] = current
	if _in_trait_proc or _wave_ended or _scene._cleaning_up or not is_live_enemy(enemy):
		return
	var real_damage = int(min(max(0, raw), max(0, previous - current)))
	if real_damage <= 0:
		return
	var attacker = args.hitbox.from if args.hitbox != null and is_instance_valid(args.hitbox.from) else args.from
	var index = args.from_player_index
	if is_instance_valid(attacker) and attacker is Enemy and attacker._is_charmed:
		index = attacker.get_charmed_by_player_index()
	if not _player_states.has(index):
		return
	if is_attack_ally(attacker, index):
		CRAFT.on_ally_hit(self, _players[index], _player_states[index])
		return
	if args.hitbox == null or (is_instance_valid(attacker) and (attacker is Structure or attacker is Enemy)):
		return
	emit_signal("player_hit_enemy", index, enemy, real_damage, crit)
	LAWS.on_player_hit_enemy(self, index, enemy, real_damage, crit, previous)
	CRAFT.on_player_hit_enemy(self, index, enemy, real_damage, crit, current == 0)
	if current > 0:
		ELEMENTS.on_player_hit_enemy(self, index, enemy, real_damage, crit, previous)
	else:
		ELEMENTS.on_lethal_hit(self, index, enemy, real_damage, crit)
	if crit:
		notify_trait_crit(index, enemy, real_damage)


func is_live_enemy(enemy) -> bool:
	return is_instance_valid(enemy) and enemy is Enemy and not enemy.dead and not enemy._is_charmed


func enemies_in_radius(center: Vector2, radius: float) -> Array:
	var targets = []
	if not is_instance_valid(_scene):
		return targets
	for enemy in _scene._entity_spawner.get_all_enemies():
		if is_live_enemy(enemy) and not enemy.is_queued_for_deletion() and not enemy._pending_die and not enemy._prevent_targeting and enemy.current_stats.health > 0 and center.distance_squared_to(enemy.global_position) <= radius * radius:
			targets.append(enemy)
	return targets


func deal_trait_damage(player_index: int, enemy, amount: int, armor_applied: bool, path: String) -> int:
	if not is_live_enemy(enemy) or enemy._pending_die or enemy.current_stats.health <= 0 or amount <= 0:
		return 0
	var args = TakeDamageArgs.new(player_index, null)
	args.armor_applied = armor_applied
	args.dodgeable = false
	var was_in_proc = _in_trait_proc
	_in_trait_proc = true
	var before_hp = int(enemy.current_stats.health)
	enemy.take_damage(amount, args)
	var current = int(max(0, enemy.current_stats.health))
	if _enemies.has(enemy.get_instance_id()):
		_enemy_prev_hp[enemy.get_instance_id()] = current
		if current == 0:
			_trait_killing_paths[enemy.get_instance_id()] = path
	_in_trait_proc = was_in_proc
	return int(max(0, before_hp - current))


func notify_trait_crit(player_index: int, enemy, damage: int) -> void:
	if not _wave_ended and _player_states.has(player_index) and is_live_enemy(enemy) and damage > 0:
		emit_signal("trait_crit", player_index, enemy, damage)
		LAWS.on_crit(self, _players[player_index], _player_states[player_index], enemy)
		CRAFT.on_crit(self, player_index, _player_states[player_index])


func heal_player_trait(player, amount: int) -> int:
	if not is_instance_valid(player) or player.dead or amount <= 0:
		return 0
	var missing = int(max(0, player.max_stats.health - player.current_stats.health))
	if missing == 0:
		return 0
	var was_healing = _in_trait_heal
	_in_trait_heal = true
	var before_hp = player.current_stats.health
	player.heal(int(min(amount, missing)))
	if player.current_stats.health > before_hp:
		player.emit_signal("health_updated", player, player.current_stats.health, player.max_stats.health)
	_in_trait_heal = was_healing
	return int(max(0, player.current_stats.health - before_hp))


func _on_node_added(node: Node) -> void:
	if node is Consumable and node.get_parent() == _scene._consumables_container and not node.is_connected("picked_up", self, "_on_consumable_picked_up"):
		node.connect("picked_up", self, "_on_consumable_picked_up")


func _on_consumable_picked_up(item, index: int) -> void:
	# The native pickup signal carries the exact item and eater even with shared co-op loot.
	if _wave_ended or _scene._cleaning_up or _in_trait_heal or not _players.has(index):
		return
	var state = _player_states[index]
	var player = _players[index]
	var count = RunData.players_data[index].consumables_picked_up_this_run
	var is_fruit = item.consumable_data.my_id_hash == Keys.consumable_fruit_hash
	var full = player.current_stats.health >= player.max_stats.health
	if not item.already_picked_up:
		# The mod's listener can also run before Main. Capture HP now and match the
		# imminent heal against the pickup counter Main increments before healing.
		state.pickup_count = count + 1
		if is_fruit and not full:
			state.fruit_heal_count = count + 1
	else:
		var pickup_heal = state.get("pickup_heal", {})
		var has_pickup_heal = pickup_heal.get("count", -1) == count
		if count <= state.pickup_count and not has_pickup_heal:
			return
		state.pickup_count = count
		state.erase("pickup_heal")
		if has_pickup_heal:
			full = pickup_heal.was_full
			if not is_fruit:
				ELEMENTS.on_native_heal(self, index, state)
	if is_fruit:
		_fruit_pickups.append([index, player, full])


func _flush_fruit_pickups() -> void:
	for state in _player_states.values():
		state.erase("fruit_heal_count")
	var pickups = _fruit_pickups
	_fruit_pickups = []
	for pickup in pickups:
		_handle_fruit_picked_up(pickup[0], pickup[1], pickup[2])


func _handle_fruit_picked_up(index: int, player, was_full_hp: bool) -> void:
	if _wave_ended or _scene._cleaning_up or _in_trait_heal or not is_instance_valid(player) or player.dead or not _player_states.has(index):
		return
	var state = _player_states[index]
	ELEMENTS.on_fruit(self, index, state, was_full_hp)
	CRAFT.on_fruit_picked_up(self, player, state, was_full_hp)


func record_practice(index: int, path: String, amount: float, throttle: bool = true) -> void:
	if not _player_states.has(index):
		return
	var cooldowns = _player_states[index].practice_cooldowns
	if throttle and float(cooldowns.get(path, 0.0)) > 0.0:
		return
	var cultivation = get_parent().get_node_or_null("CultivationRuntime")
	if cultivation != null:
		cultivation.record_trait_proficiency(index, path, amount)
	if throttle:
		cooldowns[path] = 0.35


func apply_dream_stasis(enemy, duration: float, blast_damage: int, player_index: int, show_mark: bool = true) -> void:
	if _wave_ended or not is_live_enemy(enemy) or enemy.current_stats.health <= 0 or duration <= 0.0:
		return
	var id = enemy.get_instance_id()
	if _stasis_entries.has(id):
		return
	var prior_physics = enemy.is_physics_processing()
	var prior_hitbox_disabled = enemy._hitbox.is_disabled()
	var prior_prevent_contact = enemy._prevent_contact_damage
	enemy.set_physics_process(false)
	enemy._hitbox.disable()
	enemy._prevent_contact_damage = true
	enemy._integrate_forces_velocity = Vector2.ZERO
	enemy.linear_velocity = Vector2.ZERO
	enemy.sleeping = true
	var animation = ""
	var animation_position = 0.0
	if is_instance_valid(enemy._animation_player) and enemy._animation_player.is_playing():
		animation = enemy._animation_player.current_animation
		animation_position = enemy._animation_player.current_animation_position
		enemy._animation_player.stop(false)
	_stasis_entries[id] = {
		"enemy": enemy, "remaining": duration, "damage": blast_damage,
		"player_index": player_index, "animation": animation, "animation_position": animation_position,
		"physics": prior_physics, "hitbox_disabled": prior_hitbox_disabled, "prevent_contact": prior_prevent_contact
	}
	enemy.connect("died", self, "_on_stasis_enemy_died", [id], CONNECT_ONESHOT)
	enemy.connect("tree_exiting", self, "_on_stasis_enemy_exiting", [id], CONNECT_ONESHOT)
	if show_mark:
		fx.spawn_stasis_mark(enemy.global_position, duration)


func _tick_stasis(delta: float) -> void:
	for id in _stasis_entries.keys():
		var entry = _stasis_entries[id]
		entry.remaining -= delta
		if entry.remaining <= 0.0:
			_release_dream_stasis(id, true)
		elif is_instance_valid(entry.enemy) and not entry.enemy.sleeping:
			entry.enemy._integrate_forces_velocity = Vector2.ZERO
			entry.enemy.linear_velocity = Vector2.ZERO
			entry.enemy.sleeping = true


func _on_stasis_enemy_died(_enemy, _args, id: int) -> void:
	_release_dream_stasis(id, false, "died")


func _on_stasis_enemy_exiting(id: int) -> void:
	_release_dream_stasis(id, false, "tree_exiting")


func _release_dream_stasis(id: int, trigger_blast: bool, emitting_signal: String = "") -> void:
	if not _stasis_entries.has(id):
		return
	var entry = _stasis_entries[id]
	_stasis_entries.erase(id)
	var enemy = entry.enemy
	if not is_instance_valid(enemy):
		return
	if emitting_signal != "died":
		_disconnect(enemy, "died", "_on_stasis_enemy_died")
	if emitting_signal != "tree_exiting":
		_disconnect(enemy, "tree_exiting", "_on_stasis_enemy_exiting")
	enemy.set_physics_process(entry.physics)
	if entry.hitbox_disabled:
		enemy._hitbox.disable()
	else:
		enemy._hitbox.enable()
	enemy._prevent_contact_damage = entry.prevent_contact
	enemy.sleeping = false
	# Entity.die() already switches to the death animation before emitting died.
	if not enemy.dead and not entry.animation.empty() and is_instance_valid(enemy._animation_player):
		enemy._animation_player.play(entry.animation)
		enemy._animation_player.seek(entry.animation_position)
	if trigger_blast and entry.damage > 0 and is_live_enemy(enemy) and enemy.current_stats.health > 0:
		var center = enemy.global_position
		fx.spawn_ring(center, DREAM_BLAST_RADIUS, Color(0.79, 0.57, 1.0))
		for target in enemies_in_radius(center, DREAM_BLAST_RADIUS):
			deal_trait_damage(entry.player_index, target, entry.damage, false, "dream")


func clear_enemy_projectiles(scene: Main, center: Vector2, radius: float) -> int:
	if not is_instance_valid(scene) or not is_instance_valid(scene._enemy_projectiles) or radius < 0.0:
		return 0
	var removed = 0
	for projectile in scene._enemy_projectiles.get_children():
		if not is_instance_valid(projectile) or not projectile is Node2D or not projectile.has_method("stop"):
			continue
		if projectile is Projectile:
			if not projectile._hitbox.active or projectile._enable_stop_delay:
				continue
			var origin = projectile._hitbox.from
			if is_instance_valid(origin) and origin is Enemy and origin._is_charmed:
				continue
		if center.distance_squared_to(projectile.global_position) <= radius * radius:
			projectile.stop(true)
			removed += 1
	return removed


# The period clock is separate from effect lifetimes and reactive cooldowns.
func period_due(index: int, key: String, interval: float, step: float, immediate: bool = false) -> bool:
	var timers = _periods.get(index, {})
	_periods[index] = timers
	var remaining = float(timers.get(key, 0.0 if immediate else interval)) - step
	timers[key] = remaining
	if remaining > 0.00001:
		return false
	timers[key] = max(0.0, remaining + interval)
	return true


func advance_timers(index: int, seconds: float, except: String = "") -> void:
	var timers = _periods.get(index, {})
	for key in timers:
		if key != except:
			timers[key] = max(0.0, float(timers[key]) - seconds)
	# Formation and dream retain their verified field clocks.
	var state = _player_states.get(index, {})
	if state.empty():
		return
	for pair in [[state.laws, "close_pulse"], [state.laws, "field_cooldown"], [state.laws, "luck_guard"], [state.elements, "dream"]]:
		if pair[0].has(pair[1]):
			pair[0][pair[1]] = max(0.0, float(pair[0][pair[1]]) - seconds)


func advance_linked_cooldowns(index: int, seconds: float) -> void:
	var water = get_parent().get_node_or_null("WaterArmorRuntime")
	if water != null:
		_reduce_cooldowns(water.states.get(index, {}), ["remaining"], seconds)
		_reduce_cooldowns(water.tide_states.get(index, {}), ["cooldown"], seconds)
	var earth = get_parent().get_node_or_null("EarthPathRuntime")
	if earth != null:
		_reduce_cooldowns(earth.states.get(index, {}), ["armor_cd", "mud_cd", "roots_cd"], seconds)
	var lightning = get_parent().get_node_or_null("LightningPolarityRuntime")
	if lightning != null:
		_reduce_cooldowns(lightning.states.get(index, {}), ["remaining"], seconds)
	var killer_moves = get_parent().get_node_or_null("KillerMoveSystem")
	if killer_moves != null:
		for move in killer_moves.states.get(index, []):
			_reduce_cooldowns(move, ["remaining"], seconds)


func _reduce_cooldowns(data: Dictionary, keys: Array, seconds: float) -> void:
	for key in keys:
		if data.has(key):
			data[key] = max(0.0, float(data[key]) - seconds)


func advance_period(index: int, key: String, seconds: float, interval: float) -> void:
	var timers = _periods.get(index, {})
	timers[key] = max(0.0, float(timers.get(key, interval)) - seconds)
	_periods[index] = timers


func ready_after(data: Dictionary, key: String, seconds: float) -> bool:
	if float(data.get(key, 0.0)) > 0.00001:
		return false
	data[key] = seconds
	return true


func elapse(data: Dictionary, keys: Array, delta: float) -> void:
	_reduce_cooldowns(data, keys, delta)


func temp_stats(index: int, source: String, amounts: Dictionary, active: bool) -> void:
	var mods = _temp_stats.get(index, {}).get(source, {})
	if not active and mods.empty():
		return
	for stat in amounts:
		var stat_key = Keys.generate_hash(stat) if stat is String else stat
		var old = int(mods.get(stat_key, {}).get("amount", 0))
		var next = int(amounts[stat]) if active else 0
		set_trait_temp_stat(index, source, stat_key, next)
		if next > old and GU_STATE.get_marks(index, source) > 0:
			record_practice(index, source, 0.8)


func current_trait_stat(index: int, source: String, stat_key: int) -> int:
	var entry = _temp_stats.get(index, {}).get(source, {}).get(stat_key, {})
	return int(entry.get("amount", 0)) if entry.get("stats") == TempStats.player_stats[index] else 0


func negative_temp_stats(player, excluded_source: String) -> Dictionary:
	var index = player.player_index
	var known_positive = {}
	var known_negative = {}
	for source in _temp_stats.get(index, {}):
		if source == excluded_source:
			continue
		for stat in _temp_stats[index][source]:
			_collect_temp_amount(known_positive, known_negative, stat, current_trait_stat(index, source, stat))
	for effect in player._decaying_stats_on_hit + player._decaying_stats_on_consumable:
		_collect_temp_amount(known_positive, known_negative, effect.id, effect.value)
	for stat in player._remove_temp_stats_on_hit:
		_collect_temp_amount(known_positive, known_negative, stat, player._remove_temp_stats_on_hit[stat])

	var result = {}
	for stat in TempStats.player_stats[index]:
		var total = TempStats.player_stats[index][stat] - current_trait_stat(index, excluded_source, stat)
		var negative = int(min(total - known_positive.get(stat, 0), known_negative.get(stat, 0)))
		if negative < 0:
			result[stat] = negative
	return result


func _collect_temp_amount(positives: Dictionary, negatives: Dictionary, stat: int, amount: int) -> void:
	if amount == 0:
		return
	var source = positives if amount > 0 else negatives
	source[stat] = int(source.get(stat, 0)) + amount


func protection_count(index: int, path: String) -> int:
	return _protection_queue.get(index, []).count(path)


func hp_ratio(unit) -> float:
	return float(unit.current_stats.health) / max(1, unit.max_stats.health)


func is_elite(enemy) -> bool:
	return enemy is Boss or ("is_elite" in enemy and enemy.is_elite)


func nearest(center: Vector2, radius: float, ignored = null):
	var result = null
	var distance = radius * radius
	for enemy in enemies_in_radius(center, radius):
		var squared = center.distance_squared_to(enemy.global_position)
		if enemy != ignored and (result == null or squared < distance):
			distance = squared
			result = enemy
	return result


func highest_hp(center: Vector2, radius: float, prefer_elite: bool = false, visible_only: bool = false):
	var result = null
	for enemy in enemies_in_radius(center, radius):
		if visible_only and not get_viewport().get_visible_rect().has_point(enemy.get_global_transform_with_canvas().origin):
			continue
		if result == null or (prefer_elite and is_elite(enemy) and not is_elite(result)):
			result = enemy
		elif (not prefer_elite or is_elite(result) == is_elite(enemy)) and enemy.current_stats.health > result.current_stats.health:
			result = enemy
	return result


func line_targets(origin: Vector2, tip: Vector2, width: float) -> Array:
	var result = []
	var axis = origin.direction_to(tip)
	for enemy in enemies_in_radius(origin, origin.distance_to(tip) + width):
		var offset = enemy.global_position - origin
		if offset.dot(axis) >= 0.0 and Geometry.get_closest_point_to_segment_2d(enemy.global_position, origin, tip).distance_squared_to(enemy.global_position) <= width * width:
			result.append({"enemy": enemy, "distance": offset.dot(axis)})
	result.sort_custom(self, "_by_distance")
	var targets = []
	for item in result:
		targets.append(item.enemy)
	return targets


func _by_distance(a: Dictionary, b: Dictionary) -> bool:
	return a.distance < b.distance


func scaled_damage(index: int, path: String, base: float) -> int:
	var raw = int(round(base * GU_STATE.trait_power(GU_STATE.get_marks(index, path))))
	return GU_STATE.scale_damage(raw, index, path)


func ratio_damage(index: int, enemy, real_damage: int, ratio: float, path: String) -> int:
	return deal_trait_damage(index, enemy, int(round(real_damage * ratio)), false, path)


func slow(enemy, fraction: float, duration: float) -> void:
	enemy.add_decaying_speed(-int(round(enemy.current_stats.speed * fraction)), true, duration)


func push_away(enemy, center: Vector2, strength: float) -> void:
	enemy.knockback_vector = center.direction_to(enemy.global_position) * strength


func is_attack_ally(ally, index: int) -> bool:
	if not is_instance_valid(ally) or not ally.is_inside_tree() or ally.is_queued_for_deletion():
		return false
	if ally is Turret and not ally is Garden and ally.stats != null and not ally.stats.is_healing:
		return not ally.dead and not ally._pending_die and ally.player_index == index
	return ally is Enemy and not ally.dead and not ally._pending_die and ally._is_charmed and ally.get_charmed_by_player_index() == index


func active_allies(index: int) -> int:
	var count = 0
	for structure in _scene._entity_spawner.structures:
		if structure is Turret and is_attack_ally(structure, index):
			count += 1
	for enemy in _scene._entity_spawner.get_all_enemies():
		if is_attack_ally(enemy, index):
			count += 1
	return count


func slow_enemy_time() -> void:
	_time_slow_applied = true
	EntityService.slow_enemy_time(0.55, 2.2)
