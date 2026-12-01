extends Node

signal notice_emitted(player_index, text)
signal stage_upgraded(player_index, zhuanshu, jieduan)

const GU_STATE = preload("res://mods-unpacked/Local-Starter/systems/gu_master/state.gd")
const CULTIVATION = preload("res://mods-unpacked/Local-Starter/systems/cultivation/state.gd")
const LOCALIZATION = preload("res://mods-unpacked/Local-Starter/systems/fang_yuan_localization.gd")
const STONE_HASTE = 30

var _shot_counts = {}
var _last_fullness_state = {}
var _active_stone_haste = {}
var _r_was_pressed = false
var _scene: Main
var _spawner: Node
var _wave_ended = false
var _rewarded_bosses = {}
var _started_players = {}
var _trait_proficiency_wave = {}


func _ready() -> void:
	name = "CultivationRuntime"
	pause_mode = Node.PAUSE_MODE_PROCESS
	_r_was_pressed = Input.is_key_pressed(KEY_R)
	if RunData.has_signal("ri_gu_equipment_changed") and not RunData.is_connected("ri_gu_equipment_changed", self, "_on_equipment_changed"):
		RunData.connect("ri_gu_equipment_changed", self, "_on_equipment_changed")


func _on_equipment_changed(player_index: int) -> void:
	var cult = _active_cultivation(player_index)
	if cult.empty():
		return
	var previous = int(cult.get("temp_jieduan_bonus", 0))
	var current = CULTIVATION.sync_liquor_worm_bonus(player_index, cult)
	var player = _live_player(player_index)
	if player != null:
		_refresh_player_weapons(player)
	if previous != current:
		emit_signal("notice_emitted", player_index, TranslationServer.translate("酒虫精炼生效" if current > 0 else "酒虫精炼失效"))


func _process(delta: float) -> void:
	var r_pressed = Input.is_key_pressed(KEY_R)
	var manual_stone = r_pressed and not _r_was_pressed
	_r_was_pressed = r_pressed
	var scene = get_tree().current_scene
	if not scene is Main:
		_end_wave()
		_scene = null
		return
	_enter_wave(scene)
	if scene._cleaning_up:
		_end_wave()
	if _wave_ended or get_tree().paused:
		return
	_track_spawner(scene._entity_spawner)

	for player in scene._players:
		if not _is_live(player):
			continue
		var index = player.player_index
		var cult = _active_cultivation(index)
		if cult.empty():
			var needs_refresh = _last_fullness_state.has(index) and not _active_stone_haste.has(index)
			_remove_stone_haste(index, true)
			_last_fullness_state.erase(index)
			if needs_refresh:
				_refresh_player_weapons(player)
		else:
			_apply_opening_backlash(index, cult)
			_tick_stone(index, cult, delta)
		_read_weapon_shots(player, cult)
		if cult.empty():
			continue
		_recover_essence(player, cult, delta)
		if manual_stone or (cult.auto_stone and cult.zhenyuan < cult.zuida_zhenyuan * 0.15):
			try_stone_absorb(index, player)
		_refresh_on_change(index, player, cult)


func _is_live(player) -> bool:
	return is_instance_valid(player) and not player.dead and not player.cleaning_up


func _active_cultivation(index: int) -> Dictionary:
	var cult = GU_STATE.get_state(index).get("cultivation", {})
	if not cult.get("awakened", false) or cult.get("legacy", false):
		return {}
	return cult


func _live_player(index: int):
	var scene = get_tree().current_scene if is_inside_tree() else null
	if scene is Main and not scene._cleaning_up:
		for player in scene._players:
			if _is_live(player) and player.player_index == index:
				return player
	return null


func _read_weapon_shots(player, cult: Dictionary) -> void:
	for weapon in player.current_weapons:
		if not is_instance_valid(weapon):
			continue
		var id = weapon.get_instance_id()
		var shots = int(weapon._nb_shots_taken)
		var delta_shots = shots - int(_shot_counts.get(id, 0))
		_shot_counts[id] = shots
		if delta_shots <= 0 or cult.empty():
			continue
		var tier = int(weapon.tier)
		var gu_rank = CULTIVATION.get_weapon_gu_rank(weapon, player.player_index)
		var base_cd = float(weapon.stats.cooldown) if is_instance_valid(weapon.stats) else 60.0
		var path = GU_STATE.get_weapon_path(weapon.weapon_id)
		# The legacy path table omits the weapon variant of Myriad Self.
		if path == "" and weapon.weapon_id == "weapon_ri_myriad_self":
			path = "strength"
		var single_cost = CULTIVATION.compute_weapon_essence_cost(cult, gu_rank, base_cd, path)
		spend_essence(player.player_index, single_cost * float(delta_shots), path, (0.8 + 0.6 * float(tier)) * float(delta_shots), player)


func spend_essence(player_index: int, cost: float, path: String, practice: float, player) -> void:
	var cult = _active_cultivation(player_index)
	if cult.empty() or cost <= 0.0:
		return
	var spent = min(float(cult.zhenyuan), cost)
	cult.zhenyuan = max(0.0, cult.zhenyuan - cost)
	var depleted = cult.zhenyuan <= 10.0 and cult.depleted_timer <= 0.0
	if depleted:
		cult.depleted_timer = 1.1 if cult.perks.has("juejing") else 2.5
		emit_signal("notice_emitted", player_index, "真元枯竭")
	var combat_cap = float(cult.xiulian_target) * (0.55 if cult.perks.has("yizhan") else 0.45)
	var stage_scale = 1.0 + 0.45 * float(max(0, int(cult.jieduan) - 1))
	var cultivation_gain = min(spent * stage_scale * (0.19 if cult.perks.has("yizhan") else 0.14), max(0.0, combat_cap - float(cult.get("combat_xiulian_wave", 0.0))))
	cult.combat_xiulian_wave = float(cult.get("combat_xiulian_wave", 0.0)) + cultivation_gain
	var result = CULTIVATION.add_xiulian(cult, cultivation_gain)
	var proficiency_before = float(cult.proficiency.get(path, 0.0))
	CULTIVATION.add_proficiency(cult, path, practice)
	var proficiency_changed = CULTIVATION.get_proficiency_stage_index(proficiency_before) != CULTIVATION.get_proficiency_stage_index(float(cult.proficiency.get(path, 0.0)))
	if result.jieduan_ups > 0:
		emit_signal("stage_upgraded", player_index, cult.zhuanshu, cult.jieduan)
		emit_signal("notice_emitted", player_index, "晋升%s·%s" % [CULTIVATION.ZHUAN_NAMES[cult.zhuanshu], CULTIVATION.JIEDUAN_NAMES[cult.jieduan]])
	_refresh_on_change(player_index, player, cult, depleted or result.jieduan_ups > 0 or proficiency_changed)


func _player_purity(cult: Dictionary) -> float:
	return CULTIVATION.compute_purity(int(cult.zhuanshu), int(cult.jieduan), int(cult.temp_jieduan_bonus))


func _perk_cost_factor(cult: Dictionary) -> float:
	return 0.80 if cult.perks.has("ningyuan") else 1.0


func record_trait_proficiency(player_index: int, path: String, amount: float, bypass_wave_cap: bool = false) -> float:
	if amount <= 0.0 or is_nan(amount) or is_inf(amount) or not GU_STATE.is_gu_master(player_index) or not GU_STATE.PATHS.has(path):
		return 0.0
	var actual = amount
	if not bypass_wave_cap:
		var player_totals = _trait_proficiency_wave.get(player_index, {})
		var used = float(player_totals.get(path, 0.0))
		actual = min(amount, max(0.0, 45.0 - used))
		if actual <= 0.0:
			return 0.0
		player_totals[path] = used + actual
		_trait_proficiency_wave[player_index] = player_totals
	CULTIVATION.add_proficiency(GU_STATE.get_state(player_index).cultivation, path, actual, false)
	return actual


func _recover_essence(player, cult: Dictionary, delta: float) -> void:
	var capacity = float(cult.zuida_zhenyuan)
	var regen = 20.0
	if capacity >= 1000.0:
		regen = 88.0
	elif capacity >= 800.0:
		regen = 64.0
	elif capacity >= 600.0:
		regen = 46.0
	elif capacity >= 400.0:
		regen = 32.0
	regen *= 1.0 + 0.08 * float(int(cult.jieduan) - 1)
	if cult.perks.has("yongquan"):
		regen *= 1.35
	var index = player.player_index
	regen *= CULTIVATION.get_liquor_regen_multiplier(index)
	if GU_STATE.get_marks(index, "food") >= 25 and CULTIVATION.get_equipped_liquor_worm_rank(index) > 0:
		regen *= 1.15
	var was_depleted = cult.depleted_timer > 0.0
	if was_depleted:
		regen *= 1.25
	cult.zhenyuan = min(capacity, cult.zhenyuan + regen * delta)
	if was_depleted:
		var depletion_rate = 1.20 if GU_STATE.get_marks(index, "time") >= 50 else 1.0
		cult.depleted_timer = max(0.0, cult.depleted_timer - delta * depletion_rate)
		if cult.depleted_timer == 0.0:
			if cult.perks.has("juejing"):
				cult.zhenyuan = max(cult.zhenyuan, capacity * 0.45)
			_refresh_on_change(player.player_index, player, cult, true)
			emit_signal("notice_emitted", player.player_index, "真元已恢复")


func _refresh_on_change(index: int, player, cult: Dictionary, force: bool = false) -> void:
	var fullness = 0
	if cult.depleted_timer <= 0.0 and cult.zuida_zhenyuan > 0.0:
		if cult.zhenyuan >= cult.zuida_zhenyuan * 0.60:
			fullness = 1
		if cult.perks.has("houji") and cult.zhenyuan >= cult.zuida_zhenyuan * 0.70:
			fullness = 2
	var previous = _last_fullness_state.get(index, 0)
	_last_fullness_state[index] = fullness
	if force or fullness != previous:
		_refresh_player_weapons(player)


func _refresh_player_weapons(player) -> void:
	if not _is_live(player):
		return
	for weapon in player.current_weapons:
		if is_instance_valid(weapon) and not weapon.has_meta("ri_giant_spirit"):
			weapon.init_stats(false)


func try_stone_absorb(player_index: int, player = null) -> bool:
	var cult = _active_cultivation(player_index)
	if cult.empty() or cult.stone_cooldown > 0.0:
		return false
	var scene = get_tree().current_scene if is_inside_tree() else null
	if scene is Main:
		_enter_wave(scene)
		if scene._cleaning_up or get_tree().paused or _wave_ended:
			return false
		if player == null:
			player = _live_player(player_index)
		if not _is_live(player) or player.player_index != player_index:
			return false
	var has_haste = cult.perks.has("jieshi")
	var price = 2 if has_haste else 4
	if RunData.get_player_gold(player_index) < price:
		return false
	var was_depleted = cult.depleted_timer > 0.0
	cult.zhenyuan = min(cult.zuida_zhenyuan, cult.zhenyuan + cult.zuida_zhenyuan * 0.40)
	cult.depleted_timer = 0.0
	cult.stone_cooldown = 4.0
	RunData.remove_gold(price, player_index)
	if has_haste and scene is Main:
		_start_stone_haste(player, cult)
	_refresh_on_change(player_index, player, cult, was_depleted or (has_haste and scene is Main))
	emit_signal("notice_emitted", player_index, "碎石纳元")
	return true


func _start_stone_haste(player, cult: Dictionary) -> void:
	var index = player.player_index
	_remove_stone_haste(index)
	var temp_stats = TempStats.player_stats[index]
	TempStats.add_stat(Keys.stat_attack_speed_hash, STONE_HASTE, index)
	_active_stone_haste[index] = {"player": player, "cult": cult, "stats": temp_stats}
	cult.stone_haste_timer = 2.5
	if not player.is_connected("died", self, "_on_player_died"):
		player.connect("died", self, "_on_player_died")
		player.connect("tree_exiting", self, "_remove_stone_haste", [index], CONNECT_ONESHOT)
	player.update_player_stats()


func _tick_stone(index: int, cult: Dictionary, delta: float) -> void:
	cult.stone_cooldown = max(0.0, cult.stone_cooldown - delta)
	if not _active_stone_haste.has(index):
		cult.stone_haste_timer = 0.0
		return
	cult.stone_haste_timer = max(0.0, cult.stone_haste_timer - delta)
	if cult.stone_haste_timer == 0.0:
		_remove_stone_haste(index, true)


func _remove_stone_haste(index: int, update_player: bool = false) -> void:
	if not _active_stone_haste.has(index):
		return
	var entry = _active_stone_haste[index]
	_active_stone_haste.erase(index)
	entry.cult.stone_haste_timer = 0.0
	# Native resets replace the dictionary, removing our bonus along with other temporary stats.
	if TempStats.player_stats[index] == entry.stats:
		TempStats.remove_stat(Keys.stat_attack_speed_hash, STONE_HASTE, index)
	if update_player and _is_live(entry.player) and entry.player.is_inside_tree():
		entry.player.update_player_stats()
		_refresh_player_weapons(entry.player)


func _on_player_died(player, _args) -> void:
	_remove_stone_haste(player.player_index)


func _enter_wave(scene: Main) -> void:
	if scene == _scene:
		return
	_end_wave()
	_scene = scene
	_wave_ended = false
	scene.connect("end_of_the_wave", self, "_end_wave")
	scene.connect("tree_exiting", self, "_end_wave", [], CONNECT_ONESHOT)


func _apply_opening_backlash(player_index: int, cult: Dictionary) -> void:
	if _started_players.has(player_index):
		return
	_started_players[player_index] = true
	var ratio = float(cult.refinement.next_wave_essence_ratio)
	if ratio < 1.0:
		cult.zhenyuan = min(float(cult.zhenyuan), float(cult.zuida_zhenyuan) * ratio)
		cult.refinement.next_wave_essence_ratio = 1.0
		emit_signal("notice_emitted", player_index, "炼蛊反噬：开局真元受损")


func _end_wave() -> void:
	for index in _active_stone_haste.keys():
		_remove_stone_haste(index)
	_shot_counts.clear()
	_last_fullness_state.clear()
	_rewarded_bosses.clear()
	_started_players.clear()
	_trait_proficiency_wave.clear()
	_spawner = null
	_wave_ended = true


func _exit_tree() -> void:
	for index in _active_stone_haste.keys():
		_remove_stone_haste(index, true)
	_end_wave()


func _track_spawner(spawner) -> void:
	if not is_instance_valid(spawner) or spawner == _spawner:
		return
	_spawner = spawner
	spawner.connect("enemy_spawned", self, "_on_enemy_spawned")
	spawner.connect("enemy_respawned", self, "_on_enemy_spawned")
	spawner.connect("neutral_spawned", self, "_on_neutral_spawned")
	spawner.connect("neutral_respawned", self, "_on_neutral_spawned")
	for enemy in spawner.get_all_enemies(false):
		_on_enemy_spawned(enemy)
	for neutral in spawner.neutrals:
		_on_neutral_spawned(neutral)


func _on_neutral_spawned(neutral) -> void:
	if neutral is Neutral and not neutral.is_connected("died", self, "_on_tree_died"):
		neutral.connect("died", self, "_on_tree_died", [_spawner])


func _on_tree_died(neutral, args, spawner) -> void:
	# The native spawner removes the tree from neutrals before this callback.
	if _wave_ended or not is_instance_valid(_scene) or _scene._cleaning_up or spawner != _spawner or spawner._cleaning_up or neutral.cleaning_up or args.cleaning_up:
		return
	for player in _scene._players:
		if not _is_live(player):
			continue
		var index = player.player_index
		var cult = _active_cultivation(index)
		if cult.empty():
			continue
		var luck_stat = float(Utils.get_stat(Keys.stat_luck_hash, index))
		if randf() >= clamp(0.45 + luck_stat * 0.004, 0.25, 0.90):
			continue
		var mat_key = "mortal"
		if RunData.current_wave >= 6 and randf() < clamp(0.18 + luck_stat * 0.002, 0.10, 0.45):
			mat_key = "spirit"
		if RunData.current_wave >= 12 and randf() < clamp(0.10 + luck_stat * 0.0015, 0.05, 0.30):
			mat_key = "rare"
		var material_notice = _add_materials_notice(cult, {mat_key: 1})
		if material_notice != "":
			emit_signal("notice_emitted", index, material_notice)


func _add_materials_notice(cult: Dictionary, gains: Dictionary) -> String:
	var added = CULTIVATION.REFINEMENT.add_materials(cult.refinement, gains)
	var details = PoolStringArray()
	for mat_key in added:
		details.append("%s +%d" % [CULTIVATION.REFINEMENT.MATERIAL_NAMES[mat_key], added[mat_key]])
	return details.join("，")


func _on_enemy_spawned(enemy) -> void:
	if enemy is Boss:
		_rewarded_bosses.erase(enemy.get_instance_id())
		if not enemy.is_connected("died", self, "_on_boss_died"):
			enemy.connect("died", self, "_on_boss_died")


func _on_boss_died(enemy, args) -> void:
	if _wave_ended or not is_instance_valid(_scene) or _scene._cleaning_up or args.cleaning_up or not args.enemy_killed_by_player:
		return
	var index = args.killed_by_player_index
	var state = GU_STATE.get_state(index)
	var cult = state.get("cultivation", {})
	var id = enemy.get_instance_id()
	if cult.empty() or cult.legacy or _rewarded_bosses.has(id):
		return
	_rewarded_bosses[id] = true
	var main_path = str(cult.main_path)
	var path = main_path
	if path == "":
		var weights = GU_STATE.get_equipped_path_weights(index)
		var best_weight = 0
		path = "sword"
		for equipped_path in weights:
			if weights[equipped_path] > best_weight:
				best_weight = weights[equipped_path]
				path = equipped_path
	var reward = GU_STATE.add_marks(index, path, 10 if enemy.is_elite else 25)
	var gains = {"spirit": 1}
	if not enemy.is_elite:
		gains.rare = 2
	elif RunData.current_wave >= 12:
		gains.rare = 1
	if int(state.marks.get("food", 0)) >= 50:
		if enemy.is_elite:
			gains.mortal = 1
		else:
			gains.spirit += 1
	var material_notice = _add_materials_notice(cult, gains)
	var notice = PoolStringArray()
	if reward.gained > 0:
		notice.append("%s道痕 +%d" % [LOCALIZATION.PATH_NAMES[path], reward.gained])
	if not reward.breakthroughs.empty():
		notice.append(TranslationServer.translate("质变解锁：%s") % GU_STATE.format_unlocked_breakthroughs(path, reward.breakthroughs, LOCALIZATION.is_english()))
	if material_notice != "":
		notice.append(material_notice)
	if int(state.marks.get("theft", 0)) >= 100:
		var gold = 18 if enemy.is_elite else 45
		RunData.add_gold(gold, index)
		if int(state.theft_boss_stolen_wave) != RunData.current_wave:
			state.theft_boss_stolen_wave = RunData.current_wave
			var stolen_path = main_path if GU_STATE.PATHS.has(main_path) else "theft"
			GU_STATE.add_marks(index, stolen_path, 2 if enemy.is_elite else 4)
			GU_STATE.sync_cultivation_stats(index, state)
	if not notice.empty():
		emit_signal("notice_emitted", index, notice.join("，"))


func get_killer_move_cost(player_index: int, recipe: Dictionary, level: int) -> float:
	var cult = _active_cultivation(player_index)
	if cult.empty():
		return 0.0
	var prof_info = CULTIVATION.get_path_proficiency_info(cult, str(recipe.get("path", "")))
	return _killer_move_cost(cult, prof_info, level)


func _killer_move_cost(cult: Dictionary, prof_info: Dictionary, level: int) -> float:
	var z = int(clamp(int(cult.get("zhuanshu", 1)), 1, 5))
	var eff_j = int(clamp(int(cult.get("jieduan", 1)) + int(cult.get("temp_jieduan_bonus", 0)), 1, 5))
	var stage_purity_ratio = CULTIVATION.compute_purity(z, 1, 0) / max(0.01, CULTIVATION.compute_purity(z, eff_j, 0))
	var cost = 120.0 * (1.0 + 0.25 * float(max(0, level - 1))) * stage_purity_ratio
	cost *= (1.0 - float(prof_info.km_cost_save)) * _perk_cost_factor(cult)
	return float(clamp(cost, 12.0, float(cult.zuida_zhenyuan) * 0.75))

func can_afford_killer_move(player_index: int, recipe: Dictionary, level: int) -> bool:
	var cult = _active_cultivation(player_index)
	return cult.empty() or (cult.depleted_timer <= 0.0 and cult.zhenyuan >= get_killer_move_cost(player_index, recipe, level))


func consume_killer_move_essence(player_index: int, recipe: Dictionary, level: int) -> Dictionary:
	var result = {"spent": 0.0, "refunded": 0.0, "cd_multiplier": 1.0}
	var cult = _active_cultivation(player_index)
	if cult.empty() or cult.depleted_timer > 0.0:
		return result
	var path = str(recipe.get("path", ""))
	var prof_info = CULTIVATION.get_path_proficiency_info(cult, path)
	var cost = _killer_move_cost(cult, prof_info, level)
	if cult.zhenyuan < cost:
		return result
	var player = _live_player(player_index)
	result.spent = cost
	result.cd_multiplier = 1.0 - float(prof_info.km_cd_save)
	spend_essence(player_index, cost, path, 18.0, player)
	if cult.perks.has("shazhao_yinyuan"):
		result.refunded = cost * 0.35
		cult.zhenyuan = min(cult.zuida_zhenyuan, cult.zhenyuan + result.refunded)
		_refresh_on_change(player_index, player, cult)
	return result


func get_killer_move_cd_multiplier(player_index: int, recipe: Dictionary) -> float:
	var cult = _active_cultivation(player_index)
	var prof_info = CULTIVATION.get_path_proficiency_info(cult, str(recipe.get("path", "")))
	return 1.0 - float(prof_info.km_cd_save)
