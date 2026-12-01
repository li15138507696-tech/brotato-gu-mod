extends Node

const GU_STATE = preload("res://mods-unpacked/Local-Starter/systems/gu_master/state.gd")
const PROFILES = preload("res://mods-unpacked/Local-Starter/systems/gu_master/profiles.gd")
const CULTIVATION = preload("res://mods-unpacked/Local-Starter/systems/cultivation/state.gd")
const AWAKENING_UI = preload("res://mods-unpacked/Local-Starter/systems/cultivation/awakening_ui.gd")
const SHOP_APERTURE_UI = preload("res://mods-unpacked/Local-Starter/systems/cultivation/shop_aperture_ui.gd")
const RANGE_MARKER = preload("res://mods-unpacked/Local-Starter/content/characters/fang_yuan_range_marker.tres")

var _scene: Node
var _dialog: CanvasLayer
var _awakening_queue = []
var _perk_player_index = -1
var _range_poll = 0.0


func _process(delta: float) -> void:
	var scene = get_tree().current_scene
	if scene != _scene:
		_scene = scene
		_awakening_queue.clear()
		_perk_player_index = -1
		_range_poll = 0.0
		if scene is Main:
			_on_main_entered()
		elif scene is BaseShop:
			_on_shop_opened(scene)
	if not (scene is Main or scene is BaseShop):
		return
	_range_poll -= delta
	if _range_poll <= 0.0:
		_range_poll = 0.25
		for player_index in range(RunData.players_data.size()):
			if GU_STATE.is_gu_master(player_index):
				_sync_weapon_ranges(player_index)
	if scene is Main:
		_open_main_dialog(scene)


func _on_main_entered() -> void:
	if RunData.current_wave > 1:
		return
	for player_index in range(RunData.players_data.size()):
		if not GU_STATE.is_gu_master(player_index):
			continue
		var state = GU_STATE.get_state(player_index)
		var cult = state.cultivation
		if not cult.awakened and not cult.legacy:
			PROFILES.apply_awakening_profile(state, cult, PROFILES.get_player_profile(player_index), GU_STATE.PATHS)
			if not cult.awakened:
				continue
			GU_STATE._sync_attributes(player_index, state)
			GU_STATE.sync_cultivation_stats(player_index, state)
			_sync_weapon_ranges(player_index)
			_awakening_queue.append(player_index)
	if not _awakening_queue.empty():
		RunData.start_wave_state = RunData.get_state()


func _open_main_dialog(scene: Main) -> void:
	if is_instance_valid(_dialog) or get_tree().paused:
		return
	if not _awakening_queue.empty():
		var player_index = int(_awakening_queue.pop_front())
		_dialog = AWAKENING_UI.open_awakening_dialog(scene, player_index, GU_STATE.get_state(player_index), self, "_on_awakening_confirmed")
		return
	for player_index in range(RunData.players_data.size()):
		var state = GU_STATE.get_state(player_index)
		if state.empty() or not state.cultivation.awakened or state.cultivation.legacy:
			continue
		var offered = AWAKENING_UI.pending_choices(player_index, state.cultivation)
		if not offered.empty():
			_perk_player_index = player_index
			_dialog = AWAKENING_UI.open_breakthrough_perk_dialog(scene, player_index, state.cultivation, self, "_on_main_perk_chosen", offered)
			return


func _on_awakening_confirmed(_choice_id: String) -> void:
	_dialog = null


func _on_main_perk_chosen(choice_id: String) -> void:
	_dialog = null
	if SHOP_APERTURE_UI.claim_pending_perk(_perk_player_index, choice_id):
		_record_recovered_perk(RunData.start_wave_state, _perk_player_index, choice_id)
		if _record_recovered_perk(ProgressData.saved_run_state, _perk_player_index, choice_id):
			ProgressData.save()
	_perk_player_index = -1


func _record_recovered_perk(snapshot: Dictionary, player_index: int, choice_id: String) -> bool:
	var saved_players = snapshot.get("players_data", [])
	if player_index >= saved_players.size():
		return false
	var effects = saved_players[player_index].effects
	var pending_key = Keys.generate_hash(AWAKENING_UI.PENDING_KEY)
	if not effects.has(pending_key):
		return false
	var saved_state = GU_STATE._saved_dictionary(effects, GU_STATE.STATE_KEY)
	var cult = GU_STATE._saved_dictionary(saved_state, "cultivation")
	if cult.empty():
		return false
	var perks = CULTIVATION._saved_value(cult, "perks", [])
	if not perks is Array:
		return false
	if not perks.has(choice_id) and not perks.has(Keys.generate_hash(choice_id)):
		perks.append(choice_id)
	cult.perks = perks
	effects.erase(pending_key)
	return true


func _on_shop_opened(shop: BaseShop) -> void:
	var changed = false
	var wave = RunData.current_wave
	for player_index in range(RunData.players_data.size()):
		if not GU_STATE.is_gu_master(player_index):
			continue
		var state = GU_STATE.get_state(player_index)
		var cult = state.cultivation
		if not cult.legacy:
			_add_shop_entry(shop, player_index)
		if wave <= int(state.completed_wave):
			continue
		state.completed_wave = wave
		cult.refinement.dao_engrave_wave = false
		cult.refinement.dao_converge_wave = false
		state.insight_offers = GU_STATE.generate_insight_offers(player_index, state)
		state.insight_used_wave = false
		if cult.awakened and not cult.legacy:
			var wave_mats = {"mortal": 1}
			if wave >= 12:
				wave_mats = {"spirit": 1, "rare": 1}
			elif wave >= 6:
				wave_mats.spirit = 1
			var harvest_stat = Utils.get_stat(Keys.stat_harvesting_hash, player_index)
			var harvest_bonus = int(min(2, int(max(0, harvest_stat) / 30)))
			wave_mats.mortal = int(wave_mats.get("mortal", 0)) + harvest_bonus
			CULTIVATION.REFINEMENT.add_materials(cult.refinement, wave_mats)
			cult.refinement.caravan_buys_wave = 0
			cult.refinement.liquor_refined_wave = false
			cult.combat_xiulian_wave = 0.0
			cult.meditate_used_wave = false
			cult.stone_push_uses_wave = 0
			cult.stabilize_uses_wave = 0
			CULTIVATION.sync_liquor_worm_bonus(player_index, cult)
			cult.stone_cooldown = 0.0
			cult.depleted_timer = 0.0
			cult.stone_haste_timer = 0.0
			var xiulian_gain = cult.xiulian_target * (0.08 + 0.07 * clamp(float(cult.zuida_zhenyuan) / 1000.0, 0.2, 1.0))
			if int(state.marks.get("food", 0)) >= 100:
				xiulian_gain *= 1.10
			CULTIVATION.add_xiulian(cult, xiulian_gain)
			cult.zhenyuan = cult.zuida_zhenyuan
			if cult.grade == "extreme":
				cult.yali += 8.0
			for path_id in GU_STATE.PATHS:
				if int(state.marks.get(path_id, 0)) >= 1:
					CULTIVATION.add_proficiency(cult, path_id, 4.0, false)
			if CULTIVATION.get_equipped_liquor_worm_rank(player_index) > 0:
				CULTIVATION.add_proficiency(cult, "food", 8.0, false)
			var pending_refund = int(cult.refinement.get("pending_combine_refund", 0))
			if pending_refund > 0:
				RunData.add_gold(pending_refund, player_index)
				cult.refinement.pending_combine_refund = 0
			var food_marks = int(state.get("food_wave_marks", 0))
			if food_marks > 0:
				var food_target = _resolve_shop_mark_target(state, "food", "")
				if food_target != "":
					GU_STATE.add_marks(player_index, food_target, food_marks)
			state.food_wave_marks = 0
			state.food_kill_counter = 0
			if int(state.marks.get("heaven", 0)) >= 100:
				var weakest = _weakest_nonzero_path(state, "heaven")
				if weakest != "":
					GU_STATE.add_marks(player_index, weakest, 2)
			var dream_marks = int(state.marks.get("dream", 0))
			if dream_marks >= 50:
				var dream_gain = 2 if dream_marks >= 100 else 1
				var dream_target = _resolve_shop_mark_target(state, "dream", "dream")
				if dream_target != "":
					GU_STATE.add_marks(player_index, dream_target, dream_gain)
			if int(state.marks.get("human", 0)) >= 50:
				RunData.add_gold(12, player_index)
				RunData.add_stat(Keys.stat_max_hp_hash, 1, player_index)
			if int(state.marks.get("refinement", 0)) >= 100:
				var interest = int(min(45, int(floor(float(RunData.get_player_gold(player_index)) * 0.08))))
				if interest > 0:
					RunData.add_gold(interest, player_index)
			GU_STATE._sync_attributes(player_index, state)
			GU_STATE.sync_cultivation_stats(player_index, state)
			_sync_shop_free_rerolls(shop, player_index)
			shop._update_stats_ui(player_index)
		changed = true
	if changed:
		SHOP_APERTURE_UI.save_shop_state(shop)


func _add_shop_entry(shop: BaseShop, player_index: int) -> void:
	var entry_name = "ApertureCultivationShopEntry"
	if player_index > 0:
		entry_name += str(player_index + 1)
	if shop.has_node(entry_name):
		return
	var entry = SHOP_APERTURE_UI.new()
	entry.name = entry_name
	entry.player_index = player_index
	shop.add_child(entry)


func _resolve_shop_mark_target(state: Dictionary, fallback_path: String, exclude_path: String) -> String:
	var main_path = str(state.cultivation.get("main_path", ""))
	if main_path != "" and main_path != exclude_path and GU_STATE.PATHS.has(main_path) and int(state.marks.get(main_path, 0)) < GU_STATE.MAX_MARKS:
		return main_path
	if fallback_path != "" and fallback_path != exclude_path and GU_STATE.PATHS.has(fallback_path) and int(state.marks.get(fallback_path, 0)) < GU_STATE.MAX_MARKS:
		return fallback_path
	for path_id in GU_STATE.PATHS:
		if path_id != exclude_path and int(state.marks.get(path_id, 0)) > 0 and int(state.marks.get(path_id, 0)) < GU_STATE.MAX_MARKS:
			return path_id
	for path_id in GU_STATE.PATHS:
		if path_id != exclude_path and int(state.marks.get(path_id, 0)) < GU_STATE.MAX_MARKS:
			return path_id
	return ""


func _weakest_nonzero_path(state: Dictionary, exclude_path: String) -> String:
	var best_path = ""
	var best_marks = GU_STATE.MAX_MARKS
	for path_id in GU_STATE.PATHS:
		if path_id == exclude_path:
			continue
		var amount = int(state.marks.get(path_id, 0))
		if amount > 0 and amount < best_marks:
			best_marks = amount
			best_path = path_id
	return best_path


func _sync_shop_free_rerolls(shop: BaseShop, player_index: int) -> void:
	var total_free = int(RunData.get_player_effect(Keys.free_rerolls_hash, player_index))
	if player_index < shop._initial_free_rerolls.size() and total_free > int(shop._initial_free_rerolls[player_index]):
		var delta = total_free - int(shop._initial_free_rerolls[player_index])
		shop._initial_free_rerolls[player_index] = total_free
		shop._free_rerolls[player_index] = int(shop._free_rerolls[player_index]) + delta
		shop.set_reroll_button_price(player_index)


func _sync_weapon_ranges(player_index: int) -> void:
	var wanted = int(GU_STATE.get_state(player_index).range_percent)
	if wanted <= 0:
		return
	for weapon in RunData.get_player_weapons_ref(player_index):
		if weapon == null or weapon.stats == null:
			continue
		var marker = null
		for effect in weapon.effects:
			if effect != null and effect.custom_key == "ri_fang_range_percent_applied":
				marker = effect
				break
		if marker == null:
			marker = RANGE_MARKER.duplicate()
			marker.key = str(weapon.stats.max_range)
			weapon.effects.append(marker)
		if int(marker.value) == wanted:
			continue
		var base_range = int(marker.key) if marker.key.is_valid_integer() else weapon.stats.max_range
		weapon.stats = weapon.stats.duplicate(false)
		weapon.stats.max_range = max(1, int(round(base_range * (1.0 + wanted / 100.0))))
		marker.value = wanted
