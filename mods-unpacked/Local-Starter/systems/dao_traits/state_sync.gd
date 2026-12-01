extends Reference

const PATH_CATALOG = preload("res://mods-unpacked/Local-Starter/systems/gu_master/path_catalog.gd")
const ALL_STAT_KEYS = PATH_CATALOG.ALL_STAT_KEYS
const ALL_EFFECT_KEYS = PATH_CATALOG.ALL_EFFECT_KEYS

# Integer percentages give an exact floor for each path's base contribution.
const BASE_STAT_RATES = {
	"strength": {"stat_melee_damage": 20},
	"sword": {"stat_ranged_damage": 20},
	"formation": {"stat_engineering": 20},
	"heaven": {"stat_max_hp": 10, "stat_luck": 8},
	"time": {"stat_attack_speed": 16},
	"space": {"stat_range": 40, "pickup_range": 25},
	"luck": {"stat_luck": 40},
	"rule": {"stat_percent_damage": 14},
	"human": {"stat_max_hp": 25, "stat_harvesting": 15},
	"metal": {"stat_armor": 14, "stat_melee_damage": 5},
	"wood": {"stat_max_hp": 25, "stat_hp_regeneration": 12},
	"wind": {"stat_speed": 25, "stat_dodge": 20},
	"light": {"stat_attack_speed": 15},
	"dark": {"stat_crit_chance": 20},
	"qi": {"stat_armor": 12, "stat_max_hp": 15},
	"sound": {"stat_attack_speed": 16, "stat_range": 25},
	"star": {"stat_crit_chance": 8},
	"cloud": {"stat_dodge": 25},
	"dream": {"stat_percent_damage": 15, "stat_luck": 20},
	"bone": {"stat_armor": 14, "stat_melee_damage": 5},
	"blade": {"stat_melee_damage": 18, "stat_percent_damage": 10},
	"shadow": {"stat_dodge": 16, "stat_speed": 12},
	"phantom": {"stat_dodge": 18, "stat_range": 20},
	"moon": {"stat_ranged_damage": 10},
	"transformation": {"stat_percent_damage": 12},
	"enslavement": {"stat_engineering": 25},
	"wisdom": {"stat_crit_chance": 15, "xp_gain": 40},
	"food": {"stat_max_hp": 25},
	"theft": {"stat_harvesting": 35}
}

# Fixed breakthroughs applied directly to permanent stats.
const TIER_STAT_BONUSES = {
	"formation": {25: {"stat_attack_speed": 12}},
	"heaven": {50: {"stat_armor": 2, "stat_dodge": 4}},
	"time": {25: {"stat_attack_speed": 8}},
	"space": {25: {"stat_range": 18, "pickup_range": 25}},
	"metal": {50: {"stat_armor": 2}},
	"wood": {25: {"consumable_heal": 2, "stat_hp_regeneration": 2}},
	"wind": {25: {"stat_dodge": 5, "stat_speed": 6}},
	"light": {100: {"stat_crit_chance": 8}},
	"dark": {25: {"stat_crit_chance": 5}},
	"sound": {25: {"stat_attack_speed": 8}},
	"cloud": {25: {"stat_dodge": 6}},
	"enslavement": {25: {"structure_attack_speed": 15}},
	"wisdom": {25: {"xp_gain": 15}},
	"food": {25: {"consumable_heal": 2}},
	"theft": {50: {"stat_harvesting": 8}}
}


static func compute_wanted_stats(state: Dictionary) -> Dictionary:
	var marks = state.get("marks", {})
	var wanted = {}
	for stat in ALL_STAT_KEYS:
		wanted[stat] = 0

	for path in BASE_STAT_RATES:
		var amount = int(marks.get(path, 0))
		for stat in BASE_STAT_RATES[path]:
			wanted[stat] += amount * int(BASE_STAT_RATES[path][stat]) / 100

	var element_total = 0
	for path in PATH_CATALOG.ELEMENT_PATHS:
		element_total += int(marks.get(path, 0))
	wanted.stat_elemental_damage = element_total / 5

	for path in TIER_STAT_BONUSES:
		for threshold in TIER_STAT_BONUSES[path]:
			if int(marks.get(path, 0)) >= threshold:
				for stat in TIER_STAT_BONUSES[path][threshold]:
					wanted[stat] += TIER_STAT_BONUSES[path][threshold][stat]

	var transformation = int(marks.get("transformation", 0))
	if transformation >= 25:
		var forms = 0
		for path in PATH_CATALOG.PATHS:
			if int(marks.get(path, 0)) >= 10:
				forms += 1
		wanted.stat_max_hp += forms
		wanted.stat_speed += forms
		if transformation >= 50:
			var form_bonus = forms / 2
			wanted.stat_melee_damage += form_bonus
			wanted.stat_ranged_damage += form_bonus
			wanted.stat_elemental_damage += form_bonus

	var refinement = int(marks.get("refinement", 0))
	var theft = int(marks.get("theft", 0))
	wanted.consumable_heal += int(marks.get("food", 0)) / 25
	wanted.pickup_range += (theft / 25) * 20
	var discount = refinement / 15 + (6 if refinement >= 25 else 0) + (8 if theft >= 100 else 0)
	wanted.items_price = -int(min(discount, 40 if refinement >= 100 else 30))
	return wanted


static func compute_wanted_effects(state: Dictionary) -> Dictionary:
	var marks = state.get("marks", {})
	return {
		"bonus_crit_damage": (25 if int(marks.get("dark", 0)) >= 50 else 0) + (15 if int(marks.get("wisdom", 0)) >= 25 else 0),
		"free_rerolls": (1 if int(marks.get("refinement", 0)) >= 25 else 0) + (1 if int(marks.get("theft", 0)) >= 50 else 0)
	}


static func sync_all(player_index: int, state: Dictionary) -> void:
	var wanted_stats = compute_wanted_stats(state)
	var pickup_changed = false
	var prices_changed = false
	for stat in ALL_STAT_KEYS:
		var diff = wanted_stats[stat] - int(state.applied_stats.get(stat, 0))
		if diff != 0:
			RunData.add_stat(Keys.generate_hash(stat), diff, player_index)
			pickup_changed = pickup_changed or stat == "pickup_range"
			prices_changed = prices_changed or stat == "items_price"
		state.applied_stats[stat] = wanted_stats[stat]

	var wanted_effects = compute_wanted_effects(state)
	var player_effects = RunData.get_player_effects(player_index)
	for key in ALL_EFFECT_KEYS:
		var diff = wanted_effects[key] - int(state.applied_effects.get(key, 0))
		if diff != 0:
			player_effects[Keys.generate_hash(key)] += diff
		state.applied_effects[key] = wanted_effects[key]

	if pickup_changed:
		apply_live_pickup_range(player_index)
	if prices_changed:
		var scene = Engine.get_main_loop().current_scene
		if scene is BaseShop:
			var stock = scene._get_shop_items_container(player_index)
			if is_instance_valid(stock):
				stock.reload_shop_items()


static func apply_live_pickup_range(player_index: int) -> void:
	var scene = Engine.get_main_loop().current_scene
	if not scene is Main:
		return
	for player in scene._players:
		if is_instance_valid(player) and player.player_index == player_index and not player.dead and not player._pending_die and is_instance_valid(player._item_attract_area):
			player._item_attract_area.apply_pickup_range_effect(Utils.get_stat(Keys.pickup_range_hash, player_index))
