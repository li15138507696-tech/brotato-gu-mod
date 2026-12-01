extends Reference

const GU_STATE = preload("res://mods-unpacked/Local-Starter/systems/gu_master/state.gd")
const JADE = Color(0.35, 0.89, 0.72)
const GOLD = Color(1.0, 0.78, 0.31)
const FORMATION_RADIUS = 160.0
const SILVER = Color(0.72, 0.94, 0.92)
const VIOLET = Color(0.60, 0.55, 1.0)
const SCARLET = Color(1.0, 0.42, 0.21)


static func tick(runtime, player, state: Dictionary, step: float, delta: float) -> void:
	var index = player.player_index
	var data = state.laws
	var marks = GU_STATE.get_state(index).marks
	_tick_heaven(runtime, player, data, marks.heaven, step, delta)
	_tick_time(runtime, player, data, marks.time, step, delta)
	_tick_space(runtime, player, data, marks.space, step, delta)
	_tick_luck(runtime, player, data, marks.luck, delta)
	_tick_rule(runtime, player, data, marks.rule, delta)
	_tick_human(runtime, player, data, marks.human, delta)

	var formation = marks.formation
	if formation >= 25:
		if not data.has("aura"):
			runtime.record_practice(index, "formation", 0.8)
		data.aura = float(data.get("aura", 0.0)) - delta
		if data.aura <= 0.0:
			data.aura = 0.9
			runtime.fx.spawn_aura(player.global_position, 45.0, JADE, 0.9, player)

	if formation >= 50:
		var diversity = GU_STATE.get_diverse_path_count(index, GU_STATE.get_state(index))
		runtime.temp_stats(index, "formation", {"stat_percent_damage": int(min(18, diversity * 3))}, true)
		data.close_pulse = float(data.get("close_pulse", 2.5)) - step
		if data.close_pulse <= 0.0:
			data.close_pulse += 2.5
			_close_pulse(runtime, player)
	else:
		runtime.set_trait_temp_stat(index, "formation", Keys.stat_percent_damage_hash, 0)

	if formation >= 75:
		_tick_formation(runtime, player, data, formation, step, delta)
	else:
		data.erase("field")

	if marks.luck >= 100 and not data.get("luck_rewarded", false):
		data.luck_guard = float(data.get("luck_guard", 0.0)) - step
		if data.luck_guard <= 0.0:
			data.luck_guard = 5.0
			if runtime.protection_count(index, "luck") == 0 and Utils.get_chance_success(0.30) and runtime.grant_protection(index, player, "luck", 1):
				runtime.fx.spawn_ring(player.global_position, 44.0, GOLD)
				runtime.record_practice(index, "luck", 1.0)


static func _close_pulse(runtime, player) -> void:
	var index = player.player_index
	var center = player.global_position
	var targets = runtime.enemies_in_radius(center, 130.0)
	runtime.fx.spawn_ring(center, 130.0, JADE)
	for enemy in targets:
		runtime.push_away(enemy, center, 55.0)
	if not targets.empty():
		runtime.record_practice(index, "formation", 1.0)


static func _tick_formation(runtime, player, data: Dictionary, marks: int, step: float, delta: float) -> void:
	if data.has("field"):
		var field = data.field
		field.age = min(2.0, field.age + delta)
		while field.next_pulse <= field.age:
			formation_pulse(runtime, player.player_index, field.center, false)
			field.next_pulse += 0.5
		if marks >= 100:
			while field.next_lightning <= field.age:
				formation_pulse(runtime, player.player_index, field.center, true)
				field.next_lightning += 0.75
		if field.age >= 2.0:
			data.erase("field")

	data.field_cooldown = float(data.get("field_cooldown", 4.0)) - step
	if data.field_cooldown > 0.0 or data.has("field"):
		return
	var nearest = null
	var nearest_distance = INF
	for enemy in runtime.enemies_in_radius(player.global_position, INF):
		var distance = player.global_position.distance_squared_to(enemy.global_position)
		if distance < nearest_distance:
			nearest = enemy
			nearest_distance = distance
	if nearest == null:
		return
	data.field_cooldown = 4.0
	data.field = {"center": nearest.global_position, "age": 0.0, "next_pulse": 0.5, "next_lightning": 0.75}
	runtime.fx.spawn_aura(data.field.center, FORMATION_RADIUS, GOLD, 2.0)


static func formation_pulse(runtime, index: int, center: Vector2, lightning: bool) -> void:
	var marks = GU_STATE.get_marks(index, "formation")
	var engineering = Utils.get_stat(Keys.stat_engineering_hash, index)
	var raw = int(round((20.0 + engineering * 1.1 if lightning else 15.0 + engineering * 0.8) * GU_STATE.trait_power(marks)))
	var damage = GU_STATE.scale_damage(raw, index, "formation")
	var targets = runtime.enemies_in_radius(center, FORMATION_RADIUS)
	if not lightning:
		runtime.fx.spawn_ring(center, FORMATION_RADIUS, GOLD)
	for i in range(int(min(4, targets.size())) if lightning else targets.size()):
		var enemy = targets[i]
		if lightning:
			var pos = enemy.global_position
			runtime.fx.spawn_beam(pos - Vector2(0, 112), pos, GOLD)
		else:
			runtime.slow(enemy, 0.25, 0.5)
		runtime.deal_trait_damage(index, enemy, damage, true, "formation")
	if not targets.empty():
		runtime.record_practice(index, "formation", 1.2)


static func rule_damage(real_damage: int, power: float = 1.0) -> int:
	return int(round(real_damage * 0.35 * min(1.8, power)))


static func on_player_hit_enemy(runtime, index: int, enemy, real_damage: int, _crit: bool, before_hp: int) -> void:
	var data = runtime._player_states[index].laws
	var player = runtime._players[index]
	var space = GU_STATE.get_marks(index, "space")
	if space >= 50 and player.global_position.distance_squared_to(enemy.global_position) > 220.0 * 220.0:
		if runtime.ratio_damage(index, enemy, real_damage, 0.18, "space") > 0:
			runtime.fx.spawn_beam(player.global_position, enemy.global_position, VIOLET)
			runtime.record_practice(index, "space", 0.8)
	if space >= 100 and Utils.get_chance_success(0.25):
		var target = runtime.nearest(enemy.global_position, 135.0, enemy)
		if target != null and runtime.ratio_damage(index, target, real_damage, 0.50 * min(1.8, GU_STATE.trait_power(space)), "space") > 0:
			runtime.fx.spawn_beam(enemy.global_position, target.global_position, VIOLET)
			runtime.record_practice(index, "space", 1.2)

	var rule = GU_STATE.get_marks(index, "rule")
	if rule < 25:
		return
	var counts = data.get("rule_hits", {})
	data.rule_hits = counts
	var id = enemy.get_instance_id()
	var count = int(counts.get(id, 0)) + 1
	if count == 5:
		counts.erase(id)
		_rule_strike(runtime, index, enemy, rule_damage(real_damage, GU_STATE.trait_power(rule)))
	else:
		counts[id] = count
	if rule >= 100 and count_rule_replay(data):
		_rule_strike(runtime, index, enemy, int(round(real_damage * 0.80)))
	if rule >= 50 and before_hp > enemy.max_stats.health * 0.75:
		_rule_strike(runtime, index, enemy, int(round(real_damage * 0.20)))


static func count_rule_replay(data: Dictionary) -> bool:
	data.rule_replay = (int(data.get("rule_replay", 0)) + 1) % 10
	return data.rule_replay == 0


static func _rule_strike(runtime, index: int, enemy, amount: int) -> void:
	if runtime.deal_trait_damage(index, enemy, amount, false, "rule") > 0:
		runtime.fx.spawn_ring(enemy.global_position, 42.0, GOLD)
		runtime.record_practice(index, "rule", 1.0)


static func forget_enemy(state: Dictionary, id: int) -> void:
	state.laws.get("rule_hits", {}).erase(id)
	for ring in state.laws.get("time_rings", []):
		ring.targets.erase(id)


static func on_protection_consumed(runtime, player, state: Dictionary) -> void:
	var index = player.player_index
	if GU_STATE.get_marks(index, "luck") < 100 or state.laws.get("luck_rewarded", false):
		return
	state.laws.luck_rewarded = true
	RunData.add_gold(12, index)
	runtime.record_practice(index, "luck", 1.5)

static func _tick_heaven(runtime, player, data: Dictionary, marks: int, step: float, delta: float) -> void:
	var index = player.player_index
	data.wave_age = float(data.get("wave_age", 0.0)) + delta
	var blessed = marks >= 25 and data.wave_age < 6.0
	runtime.temp_stats(index, "heaven", {"stat_percent_damage": 10, "stat_speed": 8}, blessed)
	if blessed and not data.get("heaven_aura", false):
		data.heaven_aura = true
		runtime.fx.spawn_aura(player.global_position, 44.0, SILVER, 6.0, player)
	if marks >= 75 and runtime.period_due(index, "heaven", 6.5, step):
		var enemy = runtime.highest_hp(player.global_position, INF, false, true)
		if enemy != null:
			var amount = int(round((28 + player.max_stats.health * 0.45) * GU_STATE.trait_power(marks)))
			runtime.fx.spawn_beam(enemy.global_position - Vector2(34, 175), enemy.global_position, SILVER)
			runtime.deal_trait_damage(index, enemy, amount, false, "heaven")
			runtime.record_practice(index, "heaven", 1.5)


static func _tick_time(runtime, player, data: Dictionary, marks: int, step: float, delta: float) -> void:
	var index = player.player_index
	runtime.elapse(data, ["time_haste"], delta)
	if marks >= 25 and runtime.period_due(index, "time_haste", 5.5 if marks >= 100 else 8.0, step):
		data.time_haste = 2.0
		runtime.fx.spawn_aura(player.global_position, 48.0, GOLD, 2.0, player)
		if marks >= 100:
			runtime.advance_timers(index, 1.0, "time_haste")
			runtime.advance_linked_cooldowns(index, 1.0)
	runtime.temp_stats(index, "time", {"stat_attack_speed": 15, "stat_speed": 15}, marks >= 25 and data.get("time_haste", 0.0) > 0.0)
	if marks < 75:
		return
	var rings = data.get("time_rings", [])
	data.time_rings = rings
	for ring in rings.duplicate():
		ring.age += delta
		while ring.pulse <= min(3.0, ring.age):
			for enemy in ring.targets.values():
				if runtime.is_live_enemy(enemy) and not enemy._pending_die:
					var amount = int(clamp(round(enemy.max_stats.health * 0.025 * ring.power), 8, 140))
					runtime.deal_trait_damage(index, enemy, amount, false, "time")
			ring.pulse += 1.0
		if ring.age >= 3.0 or ring.targets.empty():
			rings.erase(ring)
	if runtime.period_due(index, "time_ring", 5.0, step):
		var targets = {}
		for enemy in runtime.enemies_in_radius(player.global_position, 210.0):
			targets[enemy.get_instance_id()] = enemy
			runtime.slow(enemy, 0.25, 3.0)
		if not targets.empty():
			rings.append({"targets": targets, "age": 0.0, "pulse": 1.0, "power": GU_STATE.trait_power(marks)})
		runtime.fx.spawn_ring(player.global_position, 210.0, GOLD)
		runtime.record_practice(index, "time", 1.2)


static func _tick_space(runtime, player, data: Dictionary, marks: int, step: float, delta: float) -> void:
	var index = player.player_index
	runtime.elapse(data, ["space_step"], delta)
	if marks >= 75 and runtime.period_due(index, "space", 10.0, step):
		_space_step(runtime, player, data)
	runtime.temp_stats(index, "space", {"stat_speed": 15, "stat_dodge": 10}, marks >= 75 and data.get("space_step", 0.0) > 0.0)


static func _space_step(runtime, player, data: Dictionary) -> void:
	data.space_step = 1.2
	var center = player.global_position
	runtime.fx.spawn_ring(center, 150.0, VIOLET)
	for enemy in runtime.enemies_in_radius(center, 150.0):
		runtime.push_away(enemy, center, 80.0)
	runtime.temp_stats(player.player_index, "space", {"stat_speed": 15, "stat_dodge": 10}, true)
	runtime.record_practice(player.player_index, "space", 1.0)


static func _tick_luck(runtime, player, data: Dictionary, marks: int, delta: float) -> void:
	var index = player.player_index
	var luck = Utils.get_stat(Keys.stat_luck_hash, index) if marks >= 25 else 0.0
	runtime.elapse(data, ["luck_crit"], delta)
	runtime.temp_stats(index, "luck", {"stat_crit_chance": int(clamp(floor(luck / 15.0) * 2, 0, 12))}, marks >= 25)


static func _tick_rule(runtime, player, data: Dictionary, marks: int, delta: float) -> void:
	runtime.elapse(data, ["rule_hurt"], delta)
	var active = marks >= 75
	if not active and not data.has("rule_offsets"):
		return
	var index = player.player_index
	var offsets = {}
	if active:
		var penalties = runtime.negative_temp_stats(player, "rule")
		for stat in penalties:
			offsets[stat] = int(floor(-penalties[stat] * 0.5))
	for stat in data.get("rule_offsets", {}):
		if not offsets.has(stat):
			runtime.set_trait_temp_stat(index, "rule", stat, 0)
	data.rule_offsets = offsets
	runtime.temp_stats(index, "rule", offsets, active)


static func _tick_human(runtime, player, data: Dictionary, marks: int, delta: float) -> void:
	var index = player.player_index
	var ratio = runtime.hp_ratio(player)
	runtime.elapse(data, ["human_hurt", "human_heal"], delta)
	runtime.temp_stats(index, "human", {"stat_percent_damage": 15, "stat_attack_speed": 12}, marks >= 25 and ratio < 0.60)
	runtime.temp_stats(index, "human", {"stat_lifesteal": 8}, marks >= 75 and data.get("human_hurt", 0.0) > 0.0)
	var defiant = marks >= 100 and ratio < 0.35
	runtime.temp_stats(index, "human", {"stat_crit_chance": 18, "stat_dodge": 12}, defiant)
	if defiant and runtime.ready_after(data, "human_heal", 0.5) and runtime.heal_player_trait(player, 1) > 0:
		runtime.fx.spawn_ring(player.global_position, 35.0, SCARLET)
		runtime.record_practice(index, "human", 0.8)


static func on_dodge(runtime, player, state: Dictionary) -> void:
	if GU_STATE.get_marks(player.player_index, "space") >= 75:
		_space_step(runtime, player, state.laws)


static func on_hurt(runtime, player, state: Dictionary, damage: int, before_hp: int) -> void:
	var index = player.player_index
	var data = state.laws
	var max_hp = player.max_stats.health
	if GU_STATE.get_marks(index, "time") >= 100 and before_hp >= max_hp * 0.30 and runtime.hp_ratio(player) < 0.30 and not data.get("time_critical", false):
		data.time_critical = true
		runtime.slow_enemy_time()
		runtime.fx.spawn_ring(player.global_position, 210.0, SILVER, 2.2)
		runtime.record_practice(index, "time", 1.5)
	var excess = int(damage - floor(max_hp * 0.45))
	if GU_STATE.get_marks(index, "rule") >= 75 and excess > 0 and runtime.ready_after(data, "rule_hurt", 8.0):
		runtime.heal_player_trait(player, excess)
		runtime.fx.spawn_ring(player.global_position, 45.0, GOLD)
		runtime.record_practice(index, "rule", 1.2)
	if GU_STATE.get_marks(index, "human") >= 75:
		data.human_hurt = 2.0
		runtime.temp_stats(index, "human", {"stat_lifesteal": 8}, true)
		var center = player.global_position
		var amount = runtime.scaled_damage(index, "human", 14 + max_hp * 0.5)
		runtime.fx.spawn_ring(center, 120.0, SCARLET)
		for enemy in runtime.enemies_in_radius(center, 120.0):
			runtime.deal_trait_damage(index, enemy, amount, true, "human")
		runtime.record_practice(index, "human", 1.0)


static func on_enemy_killed(runtime, index: int, state: Dictionary) -> void:
	var data = state.laws
	var gold = int(data.get("luck_gold", 0))
	if GU_STATE.get_marks(index, "luck") >= 50 and gold < 20 + RunData.current_wave and Utils.get_chance_success(0.12):
		data.luck_gold = gold + 1
		RunData.add_gold(1, index)
		runtime.record_practice(index, "luck", 0.8)


static func on_crit(runtime, player, state: Dictionary, enemy) -> void:
	var index = player.player_index
	var data = state.laws
	if GU_STATE.get_marks(index, "luck") < 75 or data.get("luck_crit", 0.0) > 0.0 or not Utils.get_chance_success(0.25):
		return
	data.luck_crit = 0.8
	var amount = runtime.scaled_damage(index, "luck", 15 + Utils.get_stat(Keys.stat_luck_hash, index) * 0.7)
	runtime.deal_trait_damage(index, enemy, amount, true, "luck")
	runtime.fx.spawn_ring(enemy.global_position, 52.0, GOLD)
	if Utils.get_chance_success(0.15):
		runtime.heal_player_trait(player, 1)
	runtime.record_practice(index, "luck", 1.2)
