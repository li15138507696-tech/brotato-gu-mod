extends Reference

const GU_STATE = preload("res://mods-unpacked/Local-Starter/systems/gu_master/state.gd")


static func on_fruit_picked_up(runtime, player, state: Dictionary, was_full_hp: bool) -> void:
	var index = player.player_index
	var marks = GU_STATE.get_marks(index, "food")
	if marks <= 0:
		return
	runtime.record_practice(index, "food", 1.5, false)
	if marks >= 25 and Utils.get_chance_success(0.25):
		RunData.add_gold(2, index)
	var gained = int(state.craft.get("food_max_hp", 0))
	if marks >= 100 and was_full_hp and gained < 5:
		state.craft.food_max_hp = gained + 1
		RunData.add_stat(Keys.stat_max_hp_hash, 1, index)

const BRONZE = Color(0.82, 0.53, 0.32)
const BLUE = Color(0.39, 0.78, 1.0)
const GREEN = Color(0.48, 0.88, 0.53)
const FORM_STATS = ["stat_armor", "stat_attack_speed", "stat_dodge"]
const FORM_VALUES = [8, 15, 10]
const FORM_GLYPHS = ["bear", "leopard", "falcon"]
const ATTACK_STATS = ["stat_melee_damage", "stat_ranged_damage", "stat_elemental_damage"]


static func tick(runtime, player, state: Dictionary, step: float, delta: float) -> void:
	var index = player.player_index
	var data = state.craft
	var marks = GU_STATE.get_state(index).marks
	_tick_transformation(runtime, player, data, marks.transformation, delta)
	_tick_enslavement(runtime, player, state, marks.enslavement, step, delta)
	_tick_wisdom(runtime, player, data, marks.wisdom, step, delta)
	if marks.theft >= 75 and runtime.period_due(index, "theft", 4.0, step):
		var enemy = runtime.nearest(player.global_position, 280.0)
		if enemy != null:
			runtime.slow(enemy, 0.20, 2.0)
			data.theft_bonus = int(min(24, int(data.get("theft_bonus", 0)) + 4))
			runtime.temp_stats(index, "theft", {"stat_percent_damage": data.theft_bonus}, true)
			runtime.fx.spawn_beam(enemy.global_position, player.global_position, GREEN)
			runtime.record_practice(index, "theft", 1.2)


static func _tick_transformation(runtime, player, data: Dictionary, marks: int, delta: float) -> void:
	var index = player.player_index
	if marks < 75:
		return
	data.form_age = fposmod(float(data.get("form_age", 0.0)) + delta, 18.0)
	var phase = int(floor(data.form_age / 6.0))
	var active_form = 3 if marks >= 100 else phase
	if active_form != data.get("active_form", -1):
		data.active_form = active_form
		var forms = {}
		for i in range(3):
			forms[FORM_STATS[i]] = FORM_VALUES[i] if active_form == 3 or active_form == i else 0
			if forms[FORM_STATS[i]] > 0:
				runtime.fx.spawn_glyph(FORM_GLYPHS[i], player.global_position + Vector2((i - 1) * 31.0, -42), 14.0, BRONZE, 1.1)
		runtime.temp_stats(index, "transformation", forms, true)
		runtime.record_practice(index, "transformation", 1.2)
	if marks >= 100:
		var base_stats = {}
		var highest = 0.0
		for stat_name in ATTACK_STATS:
			var stat = Keys.generate_hash(stat_name)
			var gain = RunData.get_stat_gain(stat, index)
			var base = Utils.get_stat(stat, index) - runtime.current_trait_stat(index, "transformation", stat) * gain
			base_stats[stat] = base
			highest = max(highest, base)
		var bonuses = {}
		for stat_name in ATTACK_STATS:
			var stat = Keys.generate_hash(stat_name)
			var gain = RunData.get_stat_gain(stat, index)
			bonuses[stat] = int(max(0, ceil((highest * 0.45 - base_stats[stat]) / gain))) if highest > 0.0 and gain > 0.0 else 0
		runtime.temp_stats(index, "transformation", bonuses, true)


static func _tick_enslavement(runtime, player, state: Dictionary, marks: int, step: float, delta: float) -> void:
	var data = state.craft
	var index = player.player_index
	runtime.elapse(data, ["slave_rage", "ally_heal"], delta)
	if marks < 25:
		data.erase("slaves")
		return
	var slaves = data.get("slaves", [])
	data.slaves = slaves
	var count = 3 if marks >= 75 else 1
	while slaves.size() < count:
		slaves.append({"position": player.global_position, "target": null})
		runtime.record_practice(index, "enslavement", 0.8)
	if marks >= 100 and runtime.period_due(index, "slave_rage", 10.0, step):
		data.slave_rage = 3.0
		runtime.fx.spawn_aura(player.global_position, 64.0, BRONZE, 0.85, player)
		runtime.record_practice(index, "enslavement", 1.2)
	if marks >= 50:
		if runtime.period_due(index, "enslavement_allies", 0.2, delta, true):
			data.allies = runtime.active_allies(index)
		var active = slaves.size() + int(data.get("allies", 0))
		runtime.temp_stats(index, "enslavement", {"stat_armor": 5, "stat_percent_damage": int(min(30, active * 3)) if marks >= 100 else 0}, active > 0)
	var origin = player.global_position
	var raging = data.get("slave_rage", 0.0) > 0.0
	data.slave_angle = fposmod(float(data.get("slave_angle", 0.0)) + delta * 1.4, TAU)
	for i in range(slaves.size()):
		var soldier = slaves[i]
		var home = origin + Vector2.RIGHT.rotated(TAU * i / slaves.size() + data.slave_angle) * 54.0
		if not runtime.is_live_enemy(soldier.target) or soldier.target._pending_die:
			soldier.target = null
		if runtime.period_due(index, "slave_%d" % i, 0.7, step * (2.0 if raging else 1.0)):
			soldier.target = runtime.nearest(soldier.position, INF)
			if soldier.target != null:
				var target = soldier.target
				runtime.fx.spawn_beam(soldier.position, target.global_position, BRONZE)
				soldier.position = target.global_position
				var base = 15 + Utils.get_stat(Keys.stat_engineering_hash, index) * 0.85
				if runtime.deal_trait_damage(index, target, runtime.scaled_damage(index, "enslavement", base), true, "enslavement") > 0:
					runtime.record_practice(index, "enslavement", 0.8, false)
					on_ally_hit(runtime, player, state)
		soldier.position = soldier.position.move_toward(home, 175.0 * delta)
		runtime.fx.show_slave(index, i, soldier.position, raging)


static func on_ally_hit(runtime, player, state: Dictionary) -> void:
	var index = player.player_index
	var data = state.craft
	if GU_STATE.get_marks(index, "enslavement") >= 75 and data.get("ally_heal", 0.0) <= 0.0 and Utils.get_chance_success(0.10):
		data.ally_heal = 1.0
		if runtime.heal_player_trait(player, 1) > 0:
			runtime.fx.spawn_ring(player.global_position, 36.0, BRONZE)
			runtime.record_practice(index, "enslavement", 0.8)


static func on_hurt(runtime, player, state: Dictionary, damage: int) -> void:
	var index = player.player_index
	if GU_STATE.get_marks(index, "enslavement") >= 50 and (not state.craft.get("slaves", []).empty() or runtime.active_allies(index) > 0):
		if runtime.heal_player_trait(player, int(round(damage * 0.12))) > 0:
			runtime.record_practice(index, "enslavement", 0.8)


static func _tick_wisdom(runtime, player, data: Dictionary, marks: int, step: float, delta: float) -> void:
	var index = player.player_index
	runtime.elapse(data, ["wisdom_crit", "wisdom_mark_time"], delta)
	var level = RunData.players_data[index].current_level
	var previous = int(data.get("level", level))
	data.level = level
	if marks >= 50:
		for _i in range(previous, level):
			var center = player.global_position
			var amount = runtime.scaled_damage(index, "wisdom", 25 + RunData.current_wave * 3)
			runtime.fx.spawn_ring(center, 200.0, BLUE)
			for enemy in runtime.enemies_in_radius(center, 200.0):
				runtime.deal_trait_damage(index, enemy, amount, true, "wisdom")
			RunData.add_gold(8, index)
			runtime.record_practice(index, "wisdom", 1.2)
	if marks >= 100 and runtime.period_due(index, "wisdom", 4.0, step):
		var enemy = runtime.highest_hp(player.global_position, INF, true)
		if enemy != null:
			data.wisdom_id = enemy.get_instance_id()
			data.wisdom_mark_time = 4.0
			runtime.fx.spawn_aura(enemy.global_position, 24.0, BLUE, 4.0, enemy)
			runtime.record_practice(index, "wisdom", 1.0)


static func on_crit(runtime, index: int, state: Dictionary) -> void:
	if GU_STATE.get_marks(index, "wisdom") >= 75 and runtime.ready_after(state.craft, "wisdom_crit", 0.25):
		runtime.advance_timers(index, 0.4)
		runtime.record_practice(index, "wisdom", 0.8)


static func on_player_hit_enemy(runtime, index: int, enemy, real_damage: int, crit: bool, lethal: bool) -> void:
	var data = runtime._player_states[index].craft
	var marks = GU_STATE.get_state(index).marks
	if marks.wisdom >= 100 and data.get("wisdom_mark_time", 0.0) > 0.0 and data.get("wisdom_id", -1) == enemy.get_instance_id():
		if runtime.ratio_damage(index, enemy, real_damage, 0.25, "wisdom") > 0:
			runtime.fx.spawn_ring(enemy.global_position, 34.0, BLUE)
			runtime.record_practice(index, "wisdom", 0.8)
	var stolen = int(data.get("theft_gold", 0))
	if marks.theft >= 25 and stolen < 20 + RunData.current_wave * 2 and ((crit and lethal) or (enemy is Boss and enemy.is_elite)) and Utils.get_chance_success(0.12):
		data.theft_gold = stolen + 1
		RunData.add_gold(1, index)
		runtime.fx.spawn_beam(enemy.global_position, runtime._players[index].global_position, GREEN)
		runtime.record_practice(index, "theft", 1.0)


static func forget_enemy(state: Dictionary, id: int) -> void:
	if state.craft.get("wisdom_id", -1) == id:
		state.craft.erase("wisdom_id")


static func on_enemy_killed(runtime, index: int) -> void:
	var state = GU_STATE.get_state(index)
	if state.marks.food < 75 or state.food_wave_marks >= 4:
		return
	state.food_kill_counter += 1
	if state.food_kill_counter >= 40:
		state.food_kill_counter -= 40
		state.food_wave_marks += 2
		runtime.record_practice(index, "food", 3.0, false)

