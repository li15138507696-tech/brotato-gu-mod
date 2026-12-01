extends Reference

const GU_STATE = preload("res://mods-unpacked/Local-Starter/systems/gu_master/state.gd")
const CULTIVATION = preload("res://mods-unpacked/Local-Starter/systems/cultivation/state.gd")
const REFINEMENT = CULTIVATION.REFINEMENT
const CHARACTER_DATA = preload("res://mods-unpacked/Local-Starter/content/characters/fang_yuan_character_data.gd")


static func perform_engrave_dao_marks(player_index: int, state: Dictionary, target_path: String) -> Dictionary:
	var failure = {"attempted": false, "success": false}
	if state.empty() or not GU_STATE.PATHS.has(target_path):
		return failure
	var ref = state.cultivation.refinement
	var recipe = REFINEMENT.DAO_ENGRAVE_RECIPE
	var gold_cost = REFINEMENT.get_dao_action_gold(int(recipe.gold), int(state.marks.get("refinement", 0)))
	if ref.get("dao_engrave_wave", false) or int(state.marks[target_path]) >= GU_STATE.MAX_MARKS or RunData.get_player_gold(player_index) < gold_cost or not REFINEMENT.has_materials(ref, recipe.materials):
		return failure
	RunData.remove_gold(gold_cost, player_index)
	REFINEMENT.spend_materials(ref, recipe.materials)
	ref.dao_engrave_wave = true
	var reward = GU_STATE.add_marks(player_index, target_path, recipe.gain)
	_add_dao_action_proficiency(state.cultivation, target_path, int(reward.gained))
	GU_STATE.sync_cultivation_stats(player_index, state)
	return {"attempted": true, "success": true, "path": target_path, "gained": reward.gained, "breakthroughs": reward.breakthroughs, "gold_spent": gold_cost}


static func perform_converge_dao_marks(player_index: int, state: Dictionary, source_path: String, target_path: String) -> Dictionary:
	var failure = {"attempted": false, "success": false}
	if state.empty() or source_path == target_path or not GU_STATE.PATHS.has(source_path) or not GU_STATE.PATHS.has(target_path):
		return failure
	var ref = state.cultivation.refinement
	var recipe = REFINEMENT.DAO_CONVERGE_RECIPE
	var gold_cost = REFINEMENT.get_dao_action_gold(int(recipe.gold), int(state.marks.get("refinement", 0)))
	if ref.get("dao_converge_wave", false) or int(state.marks[source_path]) <= 0 or int(state.marks[target_path]) >= GU_STATE.MAX_MARKS or RunData.get_player_gold(player_index) < gold_cost or not REFINEMENT.has_materials(ref, recipe.materials):
		return failure
	RunData.remove_gold(gold_cost, player_index)
	REFINEMENT.spend_materials(ref, recipe.materials)
	ref.dao_converge_wave = true
	var res = GU_STATE.transfer_marks(player_index, source_path, target_path, recipe.extract_max, recipe.transfer_ratio)
	_add_dao_action_proficiency(state.cultivation, target_path, int(res.gained))
	GU_STATE.sync_cultivation_stats(player_index, state)
	return {"attempted": true, "success": true, "source_path": source_path, "target_path": target_path, "removed": res.removed, "gained": res.gained, "breakthroughs": res.breakthroughs, "gold_spent": gold_cost}


static func perform_insight_offer(player_index: int, state: Dictionary, slot_index: int) -> Dictionary:
	var failure = {"attempted": false, "success": false}
	var offers = state.get("insight_offers", [])
	if state.empty() or not GU_STATE.is_gu_master(player_index) or state.get("insight_used_wave", false) or not offers is Array or slot_index < 0 or slot_index >= offers.size():
		return failure
	var target_path = str(offers[slot_index])
	if not GU_STATE.PATHS.has(target_path) or int(state.marks[target_path]) >= GU_STATE.MAX_MARKS:
		return failure
	var cult = state.cultivation
	var recipe = REFINEMENT.DAO_INSIGHT_RECIPE
	var gold_cost = REFINEMENT.get_dao_action_gold(int(recipe.gold), int(state.marks.get("refinement", 0)))
	if RunData.get_player_gold(player_index) < gold_cost or not REFINEMENT.has_materials(cult.refinement, recipe.materials):
		return failure
	var first_insight = int(state.marks[target_path]) == 0
	var gain = int(recipe.gain) + (int(recipe.first_bonus) if first_insight else 0)
	state.insight_used_wave = true
	RunData.remove_gold(gold_cost, player_index)
	REFINEMENT.spend_materials(cult.refinement, recipe.materials)
	var reward = GU_STATE.add_marks(player_index, target_path, gain)
	if first_insight and reward.gained > 0:
		CULTIVATION.add_proficiency(cult, target_path, float(recipe.first_proficiency), false)
	_add_dao_action_proficiency(cult, target_path, int(reward.gained))
	GU_STATE.sync_cultivation_stats(player_index, state)
	return {"attempted": true, "success": true, "path": target_path, "gained": reward.gained, "breakthroughs": reward.breakthroughs, "gold_spent": gold_cost}


static func _add_dao_action_proficiency(cult: Dictionary, target_path: String, gained: int) -> void:
	if gained > 0:
		CULTIVATION.add_proficiency(cult, target_path, float(gained) * 0.8, false)
		CULTIVATION.add_proficiency(cult, "refinement", float(gained) * 0.4, false)


static func _attempt_refinement(player_index: int, cult: Dictionary, recipe: Dictionary, forced_roll: float) -> Dictionary:
	if recipe.empty() or RunData.get_player_gold(player_index) < int(recipe.gold) or not REFINEMENT.has_materials(cult.refinement, recipe.materials):
		return {"attempted": false, "success": false, "recipe": {}, "message": ""}
	RunData.remove_gold(recipe.gold, player_index)
	REFINEMENT.spend_materials(cult.refinement, recipe.materials)
	var luck_stat = Utils.get_stat(Keys.stat_luck_hash, player_index)
	var ref_marks = GU_STATE.get_marks(player_index, "refinement")
	var result = REFINEMENT.resolve_attempt(cult, recipe.base_rate, luck_stat, recipe.prof_win, recipe.prof_fail, forced_roll, ref_marks)
	var state = GU_STATE.get_state(player_index)
	if not state.empty():
		var marks_gained = (3 if ref_marks >= 50 else 2) if result.success else 1
		GU_STATE.add_marks(player_index, "refinement", marks_gained)
		CULTIVATION.add_proficiency(cult, "refinement", float(result.prof_gain) * 0.4, false)
		GU_STATE.sync_cultivation_stats(player_index, state)
	result.attempted = true
	return result


static func perform_refine_liquor(shop, player_index: int, cult: Dictionary, state: Dictionary, forced_roll: float = -1.0) -> Dictionary:
	if state.empty():
		return {"attempted": false, "success": false, "recipe": {}, "message": ""}
	var recipe = REFINEMENT.get_liquor_upgrade_recipe(CULTIVATION.get_equipped_liquor_worm_rank(player_index))
	if recipe.empty():
		return {"attempted": false, "success": false, "recipe": {}, "message": ""}
	var new_item = load(CULTIVATION.LIQUOR_ITEM_PATHS[int(recipe.to_rank) - 1])
	if new_item == null:
		return {"attempted": false, "success": false, "recipe": {}, "message": ""}
	var result = _attempt_refinement(player_index, cult, recipe, forced_roll)
	if result.attempted:
		if result.success:
			var old_item = CULTIVATION.get_equipped_liquor_worm_item(player_index)
			var gear = shop._get_gear_container(player_index) if is_instance_valid(shop) and shop.has_method("_get_gear_container") else null
			var elements = gear.items_container._elements if is_instance_valid(gear) and is_instance_valid(gear.items_container) else null
			if old_item != null:
				if is_instance_valid(elements) and elements.has_method("remove_element"):
					elements.remove_element(old_item, 1, true)
				RunData.remove_item(old_item, player_index, false, false)
			RunData.add_item(new_item, player_index)
			if is_instance_valid(elements) and elements.has_method("add_element"):
				elements.add_element(new_item, true)
			CULTIVATION.sync_liquor_worm_bonus(player_index, cult)
			GU_STATE.add_marks(player_index, "food", 3)
			GU_STATE.sync_cultivation_stats(player_index, state)
			if is_instance_valid(shop) and shop.has_method("_get_shop_items_container"):
				var items_container = shop._get_shop_items_container(player_index)
				if is_instance_valid(items_container) and items_container.has_method("reload_shop_items"):
					items_container.reload_shop_items()
	result["recipe"] = recipe
	result["message"] = ""
	return result


static func perform_refine_relic(player_index: int, cult: Dictionary, state: Dictionary, forced_roll: float = -1.0) -> Dictionary:
	if state.empty() or int(state.cultivation.jieduan) >= 4:
		return {"attempted": false, "success": false, "recipe": {}, "message": ""}
	var recipe = REFINEMENT.get_relic_recipe(cult.zhuanshu)
	var result = _attempt_refinement(player_index, cult, recipe, forced_roll)
	if result.attempted:
		if result.success:
			CULTIVATION.apply_relic_gu(cult, cult.zhuanshu)
	result["recipe"] = recipe
	result["message"] = ""
	return result


static func perform_refine_aptitude(player_index: int, cult: Dictionary, state: Dictionary, kind: String, can_raise_aptitude: bool, forced_roll: float = -1.0) -> Dictionary:
	if state.empty() or not can_raise_aptitude:
		return {"attempted": false, "success": false, "recipe": {}, "message": ""}
	var recipe = REFINEMENT.get_aptitude_recipe(kind)
	var result = _attempt_refinement(player_index, cult, recipe, forced_roll)
	if result.attempted:
		if result.success:
			cult.refinement.aptitude_uses += 1
			cult.zuida_zhenyuan = min(REFINEMENT.MAX_APTITUDE_ZHUANYUAN, float(cult.zuida_zhenyuan) + float(recipe.cap_gain))
			cult.zhenyuan = min(cult.zuida_zhenyuan, float(cult.zhenyuan) + float(recipe.cap_gain))
			CULTIVATION.refresh_aptitude_grade(cult)
			if int(recipe.blood_marks) > 0:
				GU_STATE.add_marks(player_index, "blood", int(recipe.blood_marks))
	result["recipe"] = recipe
	result["message"] = ""
	return result


static func perform_refine_weapon(shop, player_index: int, cult: Dictionary, state: Dictionary, weapon_index: int, recipe: Dictionary, forced_roll: float = -1.0) -> Dictionary:
	if state.empty():
		return {"attempted": false, "success": false, "recipe": {}, "message": ""}
	var weapons = RunData.get_player_weapons_ref(player_index)
	if weapon_index < 0 or weapon_index >= weapons.size():
		return {"attempted": false, "success": false, "recipe": {}, "message": ""}
	var weapon_data: WeaponData = weapons[weapon_index]
	var result = _attempt_refinement(player_index, cult, recipe, forced_roll)
	if result.attempted:
		if result.success:
			if int(recipe.from_rank) <= 3:
				# Native combine removes the first equivalent weapon. Keep the selected copy's tracking.
				var first_match = _first_matching_weapon_index(weapons, weapon_index)
				if first_match != weapon_index:
					weapons.remove(weapon_index)
					weapons.insert(first_match, weapon_data)
				shop._combine_weapon(weapon_data, player_index, true)
			else:
				var total = CHARACTER_DATA.rank5_refinement_count(player_index)
				REFINEMENT.apply_rank5_upgrade_to_weapon_data(weapon_data)
				RunData.get_player_effects(player_index)[Keys.generate_hash(CHARACTER_DATA.RANK5_REFINEMENTS_KEY)] = total + 1
				var elements = shop._get_gear_container(player_index).weapons_container._elements
				var element = shop._get_weapon_element(elements, weapon_data)
				if is_instance_valid(element):
					element.set_element(weapon_data)
				shop._get_shop_items_container(player_index).reload_shop_items()
				if GU_STATE.get_marks(player_index, "refinement") >= 50:
					RunData.add_gold(15, player_index)
					result["combine_refund"] = 15
	result["recipe"] = recipe
	result["message"] = ""
	return result


static func _first_matching_weapon_index(weapons: Array, weapon_index: int) -> int:
	for other_index in range(weapon_index):
		if ItemService.is_same_weapon(weapons[other_index], weapons[weapon_index]):
			return other_index
	return weapon_index


static func perform_dismantle_weapon(shop, player_index: int, state: Dictionary, weapon_index: int) -> Dictionary:
	if state.empty():
		return {"success": false}
	var weapons = RunData.get_player_weapons_ref(player_index)
	if weapons.size() <= 1 or weapon_index < 0 or weapon_index >= weapons.size():
		return {"success": false}
	var weapon_data: WeaponData = weapons[weapon_index]
	var gains = REFINEMENT.get_dismantle_yield(CULTIVATION.get_weapon_gu_rank(weapon_data, player_index), GU_STATE.get_marks(player_index, "refinement"))
	shop._get_gear_container(player_index).weapons_container._elements.remove_element(weapon_data, 1, true)
	if _first_matching_weapon_index(weapons, weapon_index) == weapon_index:
		RunData.remove_weapon(weapon_data, player_index)
	else:
		RunData.remove_weapon_by_index(weapon_index, player_index)
	var added = REFINEMENT.add_materials(state.cultivation.refinement, gains)
	shop._get_shop_items_container(player_index).reload_shop_items()
	return {"success": true, "materials": added}


static func perform_buy_material(player_index: int, state: Dictionary, mat_key: String) -> Dictionary:
	if state.empty() or int(state.cultivation.refinement.caravan_buys_wave) >= 2:
		return {"success": false}
	var offer = REFINEMENT.get_caravan_offer(mat_key, RunData.current_wave)
	if offer.empty() or RunData.get_player_gold(player_index) < int(offer.gold):
		return {"success": false}
	RunData.remove_gold(offer.gold, player_index)
	var ref_data = state.cultivation.refinement
	ref_data.caravan_buys_wave += 1
	var added = REFINEMENT.add_materials(ref_data, {mat_key: 1})
	return {"success": true, "materials": added}


