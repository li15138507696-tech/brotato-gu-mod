extends Node

const CONTENT = preload("res://mods-unpacked/Local-Starter/paths/adventure_gu/content.gd")
const BEAM = preload("res://mods-unpacked/Local-Starter/paths/adventure_gu/beam.gd")
const SHADOW_ICON = preload("res://mods-unpacked/Local-Starter/paths/adventure_gu/shadow_orb_icon.tres")
const COMBAT = preload("res://mods-unpacked/Local-Starter/scenes/gu_combat.gd")
const FLAME_BURNING = preload("res://mods-unpacked/Local-Starter/scenes/flame_burning.gd")
const FANG_STATE = preload("res://mods-unpacked/Local-Starter/systems/fang_yuan_state.gd")

const SOUL_PERIOD = 1.0
const SOUL_HEAL = 2
const SHADOW_BEAM_PERIOD = 0.7
const SHADOW_BEAM_RANGE = 280.0
const SHADOW_CONTACT_RADIUS = 30.0
const SHADOW_CONTACT_PERIOD = 0.5
const FLAME_PERIOD = 0.45

var _scene = null
var _elapsed = 0.0
var states = {}
var _soul_hash = Keys.generate_hash(CONTENT.SOUL_LAMP)
var _shadow_hash = Keys.generate_hash(CONTENT.SHADOW_ORB)
var _flame_hash = Keys.generate_hash(CONTENT.FLAME_ARMOR)


func _ready() -> void:
	name = "AdventureGuRuntime"
	pause_mode = Node.PAUSE_MODE_PROCESS


func _exit_tree() -> void:
	_clear_all()


func _physics_process(delta: float) -> void:
	var current = get_tree().current_scene
	if current != _scene:
		_clear_all()
		_scene = current
		_elapsed = 0.0
	if not _scene is Main or _scene._cleaning_up or not is_instance_valid(_scene._entity_spawner):
		_clear_all()
		return
	if get_tree().paused:
		return
	_elapsed += delta
	var present = {}
	for player in _scene._players:
		if not _live_player(player):
			continue
		var index = player.player_index
		if index < 0 or index >= RunData.players_data.size():
			continue
		var lamp = RunData.get_nb_item(_soul_hash, index) > 0
		var shadow = RunData.get_nb_item(_shadow_hash, index) > 0
		var armor = RunData.get_nb_item(_flame_hash, index) > 0
		if not (lamp or shadow or armor):
			continue
		present[index] = true
		if states.has(index) and states[index].player != player:
			_clear_player(index)
		if not states.has(index):
			states[index] = {
				"player": player, "lamp_left": SOUL_PERIOD, "orbs": [], "angle": 0.0,
				"beam_left": [SHADOW_BEAM_PERIOD * 0.5, SHADOW_BEAM_PERIOD],
				"contact_until": {}, "flame_until": {}
			}
		var state = states[index]
		_update_flame_signal(player, armor)
		if armor:
			_prune_cooldowns(state.flame_until)
		else:
			state.flame_until.clear()
		if lamp:
			state.lamp_left -= delta
			if state.lamp_left <= 0.0:
				state.lamp_left += SOUL_PERIOD
				_tick_soul_lamp(index, player)
		else:
			state.lamp_left = SOUL_PERIOD
		if shadow:
			_update_shadow_orbs(index, player, delta)
		elif not state.orbs.empty():
			_clear_orbs(state)
	for index in states.keys():
		if not present.has(index):
			_clear_player(index)


func _tick_soul_lamp(player_index: int, player) -> void:
	var orbit = player.get_node_or_null(CONTENT.SOUL_LAMP + "_orbit")
	var origin = orbit.global_position if is_instance_valid(orbit) else player.global_position
	for ally in _scene._entity_spawner.charmed_enemies:
		if not _live_enemy(ally) or not ally._is_charmed or ally.get_charmed_by_player_index() != player_index:
			continue
		var health = ally.current_stats.health
		var maximum = ally.max_stats.health
		if health <= 0 or health >= maximum:
			continue
		ally.current_stats.health = min(health + SOUL_HEAL, maximum)
		ally.emit_signal("healed", ally)
		ally.emit_signal("health_updated", ally, ally.current_stats.health, maximum)
		_show_beam(origin, ally.global_position, true)


func _update_shadow_orbs(player_index: int, player, delta: float) -> void:
	var state = states[player_index]
	if state.orbs.empty():
		for orb_index in range(2):
			var orb = Sprite.new()
			orb.name = "AdventureShadowOrb%d" % (orb_index + 1)
			orb.texture = SHADOW_ICON
			orb.scale = Vector2(0.82, 0.82)
			orb.modulate = Color(1.0, 0.83, 1.0) if orb_index == 0 else Color(0.68, 0.87, 1.0)
			orb.z_index = 5
			player.add_child(orb)
			state.orbs.append(orb)
	state.angle = fmod(state.angle + delta * 2.9, TAU)
	_prune_cooldowns(state.contact_until)
	var elemental = max(0.0, Utils.get_stat(Keys.stat_elemental_damage_hash, player_index))
	var contact_damage = _scaled_damage(6.0 + elemental * 0.35, player_index, "shadow")
	var beam_damage = _scaled_damage(5.0 + elemental * 0.30, player_index, "shadow")
	var enemies = _scene._entity_spawner.get_all_enemies(false)
	for orb_index in range(2):
		var orb = state.orbs[orb_index]
		var angle = state.angle + PI * orb_index
		orb.global_position = player.global_position + Vector2(cos(angle) * 72.0, sin(angle) * 56.0 - 20.0)
		var origin = orb.global_position
		state.beam_left[orb_index] = max(0.0, state.beam_left[orb_index] - delta)
		var beam_ready = state.beam_left[orb_index] <= 0.0
		var nearest = null
		var nearest_distance = SHADOW_BEAM_RANGE * SHADOW_BEAM_RANGE
		for enemy in enemies:
			if not _hostile(enemy):
				continue
			var distance = origin.distance_squared_to(enemy.global_position)
			if distance <= SHADOW_CONTACT_RADIUS * SHADOW_CONTACT_RADIUS:
				var enemy_id = enemy.get_instance_id()
				if not state.contact_until.has(enemy_id):
					state.contact_until[enemy_id] = _elapsed + SHADOW_CONTACT_PERIOD
					COMBAT.hit_enemy(enemy, contact_damage, null, player_index)
			if beam_ready and distance <= nearest_distance and _hostile(enemy):
				nearest = enemy
				nearest_distance = distance
		if _hostile(nearest):
			state.beam_left[orb_index] = SHADOW_BEAM_PERIOD
			_show_beam(origin, nearest.global_position, false)
			COMBAT.hit_enemy(nearest, beam_damage, null, player_index)


func _on_player_took_damage(player, value: int, _knockback, _crit, dodge: bool, protected: bool, _armor, args, _hit_type, _one_shot) -> void:
	if value <= 0 or dodge or protected or not _live_player(player) or args == null:
		return
	if _scene != get_tree().current_scene or not _scene is Main or _scene._cleaning_up or get_tree().paused:
		return
	if args.is_burning and not is_instance_valid(args.hitbox):
		return
	var index = player.player_index
	if not states.has(index) or states[index].player != player or RunData.get_nb_item(_flame_hash, index) <= 0:
		return
	var attacker = args.from
	if not is_instance_valid(attacker) and is_instance_valid(args.hitbox):
		attacker = args.hitbox.from
	if not _hostile(attacker):
		return
	var cooldowns = states[index].flame_until
	var attacker_id = attacker.get_instance_id()
	if cooldowns.get(attacker_id, 0.0) > _elapsed:
		return
	cooldowns[attacker_id] = _elapsed + FLAME_PERIOD
	var elemental = max(0.0, Utils.get_stat(Keys.stat_elemental_damage_hash, index))
	FLAME_BURNING.apply(attacker, player, index, _scaled_damage(24.0 + elemental * 1.5, index, "flame"))


func _scaled_damage(base: float, player_index: int, path: String) -> int:
	var damage = WeaponService.apply_damage_bonus(int(round(base)), player_index)
	return FANG_STATE.scale_damage(max(1, damage), player_index, path)


func _show_beam(origin: Vector2, target: Vector2, healing: bool) -> void:
	var beam = BEAM.new()
	_scene.add_child(beam)
	beam.setup(origin, target, healing)


func _live_player(player) -> bool:
	return is_instance_valid(player) and player.is_inside_tree() and not player.dead and not player._pending_die and not player.cleaning_up


func _live_enemy(enemy) -> bool:
	return is_instance_valid(enemy) and enemy is Enemy and enemy.is_inside_tree() and not enemy.dead and not enemy._pending_die


func _hostile(enemy) -> bool:
	return _live_enemy(enemy) and not enemy._is_charmed and not enemy._prevent_targeting


func _prune_cooldowns(cooldowns: Dictionary) -> void:
	for target_id in cooldowns.keys():
		if cooldowns[target_id] <= _elapsed:
			cooldowns.erase(target_id)


func _update_flame_signal(player, equipped: bool) -> void:
	var connected = player.is_connected("took_damage", self, "_on_player_took_damage")
	if equipped and not connected:
		player.connect("took_damage", self, "_on_player_took_damage")
	elif connected and not equipped:
		player.disconnect("took_damage", self, "_on_player_took_damage")


func _clear_orbs(state: Dictionary) -> void:
	for orb in state.orbs:
		if is_instance_valid(orb):
			orb.queue_free()
	state.orbs.clear()
	state.contact_until.clear()
	state.angle = 0.0
	state.beam_left = [SHADOW_BEAM_PERIOD * 0.5, SHADOW_BEAM_PERIOD]


func _clear_player(index: int) -> void:
	var state = states[index]
	if is_instance_valid(state.player):
		_update_flame_signal(state.player, false)
	_clear_orbs(state)
	states.erase(index)


func _clear_all() -> void:
	for index in states.keys():
		_clear_player(index)
