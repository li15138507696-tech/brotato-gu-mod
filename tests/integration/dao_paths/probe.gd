extends Node

const STATE = preload("res://mods-unpacked/Local-Starter/systems/fang_yuan_state.gd")
const CULTIVATION = STATE.CULTIVATION
const LEGACY_PATHS = ["strength", "sword", "flame", "ice", "lightning", "poison", "soul", "water", "earth", "blood", "formation"]
const STATE_SYNC_PATH = "res://mods-unpacked/Local-Starter/systems/dao_traits/state_sync.gd"
const KILLER_MOVES = preload("res://mods-unpacked/Local-Starter/systems/killer_moves/manager.gd")
const PARAMETERS = preload("res://mods-unpacked/Local-Starter/systems/killer_moves/parameters.gd")
const REFINEMENT = CULTIVATION.REFINEMENT
const REFINEMENT_SERVICE = preload("res://mods-unpacked/Local-Starter/systems/cultivation/refinement_service.gd")

var trace = File.new()
var failures = 0
var _task4a_hits = []
var _task4a_trait_hits = []
var _task4a_weapon_kills = 0
var _task4a_observed_enemy
var _task4a_pooled_projectile: WeakRef
var _adventure_leaf_hits = 0
var _adventure_leaf_return_hits = 0
var _adventure_shadow_hits = 0
var _adventure_flame_ticks = 0
var _earth_blade_damage = {}


func _enter_tree() -> void:
	AudioServer.set_bus_mute(0, true)


func _ready() -> void:
	pause_mode = Node.PAUSE_MODE_PROCESS
	trace.open("user://dao-paths-integration.txt", File.WRITE)
	trace.store_line("MASTER_MUTED " + str(AudioServer.is_bus_mute(0)))
	call_deferred("run")


func check(ok: bool, label: String) -> void:
	trace.store_line(("PASS " if ok else "FAIL ") + label)
	trace.flush()
	if not ok:
		failures += 1


func same_baseline(actual: Dictionary, expected: Dictionary) -> bool:
	if actual.size() != expected.size():
		return false
	for key in expected:
		if actual.get(key) != expected[key]:
			return false
	return true


func run() -> void:
	yield(get_tree().create_timer(2.5), "timeout")
	check_catalog()
	check_gu_path_labels()
	check_legacy_weapon_resource_paths()
	check_formula()
	check_player_state()
	if ResourceLoader.exists(STATE_SYNC_PATH):
		check_wanted_attributes(load(STATE_SYNC_PATH))
	else:
		check(false, "dao_traits_state_sync_exists")
	check_attribute_sync()
	check_killer_moves()
	yield(check_live_cooldowns(), "completed")
	yield(check_task3_cultivation_coupling(), "completed")
	check_task5_shop_ui_and_localization()
	check_shop_discount_updates_current_stock()
	yield(check_coop_shop_settlement(), "completed")
	yield(check_adventure_gu(), "completed")
	yield(check_adventure_cold_and_earth_blade(), "completed")
	trace.store_line("RESULT failures=" + str(failures))
	trace.close()
	get_tree().quit(0 if failures == 0 else 1)


func check_gu_path_labels() -> void:
	var catalog = preload("res://mods-unpacked/Local-Starter/systems/gu_master/catalog.gd")
	var localization = preload("res://mods-unpacked/Local-Starter/systems/fang_yuan_localization.gd")
	var previous_locale = TranslationServer.get_locale()
	var set_data = ItemService.base_game_item_set
	var moonlight_tiers = 0
	for data in set_data.weapons + set_data.items:
		var is_weapon = data is WeaponData
		var prefix = "weapon_ri_" if is_weapon else "item_ri_"
		if not data.my_id.begins_with(prefix):
			continue
		var path = catalog.get_weapon_path(data.weapon_id) if is_weapon else catalog.get_item_path(data.my_id)
		if is_weapon and data.weapon_id == "weapon_ri_moon_blade":
			moonlight_tiers += 1
			check(path == "moon", "moonlight_gu_moon_path_" + data.my_id)
		check(not path.empty(), "gu_tag_catalog_" + data.my_id)
		if path.empty():
			continue
		for locale in ["zh", "en"]:
			TranslationServer.set_locale(locale)
			var label = "【%s%s】" % [localization.path_name(path, locale == "en"), " Path" if locale == "en" else ""]
			var description = data.get_effects_text(RunData.DUMMY_PLAYER_INDEX)
			check(description.begins_with(label) and description.count(label) == 1, "gu_tag_%s_%s" % [locale, data.my_id])
		TranslationServer.set_locale("zh")
		trace.store_line("GU_INDEX|%s|%s|%s|%s|%s" % [path, data.weapon_id if is_weapon else data.my_id, tr(data.name), "weapon" if is_weapon else "item", data.can_be_looted])
	check(moonlight_tiers == 4, "moonlight_gu_all_tiers_registered")
	TranslationServer.set_locale(previous_locale)


func check_legacy_weapon_resource_paths() -> void:
	var root = "res://mods-unpacked/Local-Starter/content/weapons/"
	var moonlight = load(root + "moon_blade_1.tres")
	var serialized_moonlight = moonlight.serialize()
	serialized_moonlight.stats.projectile_scene = ""
	var restored_moonlight = moonlight.duplicate()
	restored_moonlight.deserialize_and_merge(serialized_moonlight)
	check(restored_moonlight.stats.projectile_scene == moonlight.stats.projectile_scene, "legacy_moonlight_projectile_path_restored")
	check(serialized_moonlight.stats.projectile_scene == "", "legacy_moonlight_serialized_input_preserved")

	var thunder = load(root + "thunder_burst_1.tres")
	var serialized_thunder = thunder.serialize()
	serialized_thunder.effects[0].explosion_scene = ""
	var restored_thunder = thunder.duplicate()
	restored_thunder.deserialize_and_merge(serialized_thunder)
	check(restored_thunder.effects[0].explosion_scene == thunder.effects[0].explosion_scene, "legacy_thunder_explosion_path_restored")
	check(serialized_thunder.effects[0].explosion_scene == "", "legacy_thunder_serialized_input_preserved")


func check_catalog() -> void:
	var added = ["heaven", "time", "space", "luck", "rule", "human", "metal", "wood", "wind", "light", "dark", "qi", "sound", "star", "cloud", "dream", "bone", "blade", "shadow", "phantom", "moon", "transformation", "enslavement", "refinement", "wisdom", "food", "theft"]
	check(STATE.PATHS == LEGACY_PATHS + added, "38_paths_in_order")
	check(STATE.ELEMENT_PATHS == ["flame", "ice", "lightning", "poison", "soul", "water", "earth", "blood", "star", "light", "moon"], "11_element_paths")
	var groups = STATE.PATH_GROUPS
	var sizes = {"combat_weapons": 12, "supreme_laws": 7, "nature_mystic": 13, "craft_command": 6}
	var seen = {}
	check(groups.size() == sizes.size(), "four_path_groups")
	for group in sizes:
		var members = groups.get(group, [])
		check(members.size() == sizes[group], group + "_size")
		for path in members:
			check(STATE.PATHS.has(path) and not seen.has(path), "group_membership_" + path)
			seen[path] = true
	check(seen.size() == 38, "groups_cover_all_paths")
	for path in STATE.PATHS:
		for threshold in [25, 50, 75, 100]:
			check(not STATE.get_breakthrough_effect(path, threshold).empty() and not STATE.get_breakthrough_effect(path, threshold, true).empty(), "bilingual_" + path + "_" + str(threshold))
	var native_stats = PlayerRunData.init_stats()
	check(STATE.PATH_CATALOG.ALL_STAT_KEYS.size() == 21, "21_stat_keys")
	for stat in STATE.PATH_CATALOG.ALL_STAT_KEYS:
		check(native_stats.has(Keys.generate_hash(stat)), "native_stat_" + stat)


func check_formula() -> void:
	var pure = STATE.compute_multiplier_from_marks({"sword": 250}, "sword")
	check(is_equal_approx(pure.multiplier, 2.0), "legacy_pure_2x")
	var mixed = {"sword": 100, "flame": 350}
	var conflict = STATE.compute_multiplier_from_marks(mixed, "sword", 0.0, false)
	check(is_equal_approx(conflict.multiplier, 0.50), "legacy_conflict_floor")
	var pure_gm = STATE.compute_multiplier_from_marks({"sword": 250}, "sword", 0.5, true)
	check(is_equal_approx(pure_gm.multiplier, 2.25), "legacy_grandmaster")

	var context = {"main_path": "", "diverse_count": 3}
	var marks = {"sword": 100, "flame": 150, "transformation": 80}
	var sim = STATE.compute_multiplier_from_marks(marks, "sword", 0.0, false, context)
	check(sim.net_same == 0 and sim.same_bonus == 0.0 and sim.other_excess == 50, "simulation_reduces_conflict")
	marks.flame = 170
	sim = STATE.compute_multiplier_from_marks(marks, "sword", 0.0, false, context)
	check(sim.other_excess == 70, "simulation_conflict_70")
	sim = STATE.compute_multiplier_from_marks({"sword": 400, "transformation": 80}, "sword", 0.0, false, context)
	check(sim.net_same == 320, "simulation_leaves_existing_purity_unchanged")
	sim = STATE.compute_multiplier_from_marks({"transformation": 500}, "sword", 0.0, false, context)
	check(sim.other_excess == 200, "simulation_cap_scales_over_100")

	marks = {"sword": 200, "flame": 300, "transformation": 100}
	for main_path in ["sword", "", "transformation"]:
		context.main_path = main_path
		var borrowed = STATE.compute_multiplier_from_marks(marks, "transformation", 0.0, false, context)
		var expected = 340 if main_path == "sword" else 310
		check(borrowed.target_marks == 100 and borrowed.net_same == 0 and borrowed.other_excess == expected, "transformation_borrow_" + main_path)
	var pure_transformation = STATE.compute_multiplier_from_marks({"transformation": 200, "sword": 100}, "transformation", 0.0, false, context)
	check(pure_transformation.net_same == 100, "borrowing_leaves_existing_purity_unchanged")

	marks = {"sword": 100, "flame": 250, "heaven": 50, "formation": 75}
	check_mitigation(marks, 2, 0.0, 0.10)
	check_mitigation(marks, 3, 0.0, 0.20)
	marks.heaven = 100
	marks.formation = 100
	check_mitigation(marks, 3, 0.0, 0.32)
	check_mitigation(marks, 4, 0.0, 0.40)
	check_mitigation(marks, 4, 0.8, 1.0)
	var no_harmony = STATE.compute_multiplier_from_marks(marks, "sword", 0.0, false)
	check(is_equal_approx(no_harmony.conflict_penalty, float(no_harmony.other_excess) / 250.0), "legacy_call_skips_harmony")
	for pair in [[25, 1.0], [100, 1.0], [500, 1.6], [1000, 2.35]]:
		check(is_equal_approx(STATE.trait_power(pair[0]), pair[1]), "trait_power_" + str(pair[0]))


func check_mitigation(marks: Dictionary, count: int, proficiency: float, expected: float) -> void:
	var result = STATE.compute_multiplier_from_marks(marks, "sword", proficiency, false, {"diverse_count": count})
	var penalty = float(result.other_excess) / 250.0 * (1.0 - expected)
	check(is_equal_approx(result.conflict_penalty, penalty), "harmony_mitigation_" + str(expected))


func check_player_state() -> void:
	RunData.new_run(false)
	check(is_equal_approx(STATE.get_runtime_cooldown_rate(-1), 1.0), "non_gu_master_cooldown")
	check(not STATE.set_main_path(-1, "sword"), "non_gu_master_main_path")
	RunData.add_character(load("res://mods-unpacked/Local-Starter/content/characters/fang_yuan.tres"), 0)
	RunData.add_weapon(load("res://mods-unpacked/Local-Starter/content/weapons/moon_blade_1.tres"), 0)
	var state = STATE.get_state(0)
	var cult = state.cultivation
	var zero_stats = {}
	for stat in STATE.PATH_CATALOG.ALL_STAT_KEYS:
		zero_stats[stat] = 0
	check(same_baseline(state.applied_stats, zero_stats) and same_baseline(state.applied_effects, {"bonus_crit_damage": 0, "free_rerolls": 0}), "fresh_baselines")
	check(not cult.main_path_locked and CULTIVATION.sync_auto_main_path(cult) == "", "fresh_main_path")
	check(STATE.set_main_path(0, "moon") and STATE.set_main_path(0, "moon", false) and cult.main_path == "moon", "unlock_keeps_main_when_all_proficiency_is_zero")
	state.marks.time = 49
	state.marks.wisdom = 74
	check(is_equal_approx(STATE.get_runtime_cooldown_rate(0), 1.0), "below_cooldown_thresholds")
	state.marks.time = 50
	check(is_equal_approx(STATE.get_runtime_cooldown_rate(0), 1.12), "time_cooldown_threshold")
	state.marks.wisdom = 75
	check(is_equal_approx(STATE.get_runtime_cooldown_rate(0), 1.27), "stacked_cooldown_thresholds")
	state.marks.time = 0
	check(is_equal_approx(STATE.get_runtime_cooldown_rate(0), 1.15), "wisdom_cooldown_threshold")
	state.marks.wisdom = 0

	check(STATE.set_main_path(0, "dream"), "lock_main_path")
	CULTIVATION.add_proficiency(cult, "sword", 25.0)
	check(cult.main_path_locked and cult.main_path == "dream", "locked_path_preserved")
	check(not STATE.set_main_path(0, "unknown"), "reject_unknown_main_path")
	check(STATE.set_main_path(0, "dream", false) and cult.main_path == "sword" and not cult.main_path_locked, "unlock_selects_highest_immediately")
	CULTIVATION.add_proficiency(cult, "flame", 50.0, false)
	check(cult.main_path == "sword", "proficiency_without_auto_main")
	CULTIVATION.add_proficiency(cult, "flame", 1.0)
	check(cult.main_path == "flame", "proficiency_auto_main")

	state.marks.formation = 75
	state.marks.flame = 40
	check(STATE.get_diverse_path_count(0, state) == 3, "diverse_union_includes_formation_and_equipment")
	state.marks.moon = 80
	check(STATE.get_diverse_path_count(0, state) == 3, "diverse_union_deduplicates_equipment")
	state.marks.moon = 0
	state.marks.sword = 80
	check(STATE.get_diverse_path_count(0, state) == 4, "diverse_union_counts_moonlight_separately_from_sword")
	var marks_info = STATE.get_path_multiplier_breakdown(0, "sword")
	check(marks_info.conflict_penalty < STATE.compute_multiplier_from_marks(state.marks, "sword").conflict_penalty, "breakdown_uses_harmony")
	var offers = STATE.generate_insight_offers(0, state)
	check(offers.size() == 3 and offers[0] == "flame" and offers[1] == "sword" and state.marks[offers[2]] == 0 and offers[2] != offers[0] and offers[2] != offers[1], "insight_main_secondary_new")
	var sparse = STATE._new_state()
	sparse.cultivation.main_path = "time"
	offers = STATE.generate_insight_offers(0, sparse)
	check(offers.size() == 3 and offers[0] == "time" and STATE.PATH_GROUPS.supreme_laws.has(offers[1]) and offers[0] != offers[1] and offers[1] != offers[2] and offers[0] != offers[2], "insight_same_group_and_unique")
	sparse.marks.time = STATE.MAX_MARKS
	sparse.marks.sword = 10
	offers = STATE.generate_insight_offers(0, sparse)
	check(offers.size() == 3 and offers[0] == "sword" and STATE.PATH_GROUPS.supreme_laws.has(offers[1]) and not offers.has("time"), "insight_capped_main_uses_same_group_for_secondary")
	for path in STATE.PATHS:
		sparse.marks[path] = STATE.MAX_MARKS
	sparse.marks.sword = 80
	sparse.marks.flame = 60
	sparse.marks.water = 30
	offers = STATE.generate_insight_offers(0, sparse)
	check(offers.size() == 3 and offers[0] == "sword" and offers[1] == "flame" and offers[2] == "water", "insight_fallback_when_all_paths_started")
	sparse.marks.water = STATE.MAX_MARKS
	check(STATE.generate_insight_offers(0, sparse) == ["sword", "flame"], "insight_returns_only_available_paths")
	check_save_restore()


func check_save_restore() -> void:
	var old_save = {
		"version": 2, "attribute_formula_version": 2,
		"marks": {}, "breakthroughs": {"sword": [25, 50]}, "last_wave_resonance": {},
		"cultivation": {"main_path": "sword", "proficiency": {"sword": 42.5}},
		"applied_stats": {"stat_ranged_damage": 14, "stat_engineering": 5}
	}
	for path in LEGACY_PATHS:
		old_save.marks[path] = 70 if path == "sword" else 0
	old_save.marks.formation = 25
	var state_key = Keys.generate_hash(STATE.STATE_KEY)
	var player_effects = RunData.get_player_effects(0)
	var ranged_key = Keys.generate_hash("stat_ranged_damage")
	var attack_speed_before = int(player_effects[Keys.stat_attack_speed_hash])
	var engineering_before = int(player_effects[Keys.stat_engineering_hash])
	player_effects[ranged_key] = 14
	player_effects[Keys.stat_engineering_hash] += 5
	player_effects[state_key] = Utils.convert_dictionary_to_hash(old_save, true)
	var restored = STATE.get_state(0)
	check(restored.marks.size() == 38 and restored.marks.sword == 70 and restored.marks.dream == 0 and restored.breakthroughs.dream == [] and restored.breakthroughs.sword == [25, 50], "legacy_marks_and_breakthroughs")
	check(restored.cultivation.proficiency.size() == 38 and restored.cultivation.proficiency.sword == 42.5 and restored.cultivation.proficiency.dream == 0.0 and not restored.cultivation.main_path_locked, "legacy_proficiency_and_lock_defaults")
	check(restored.applied_stats.size() == 21 and restored.applied_stats.stat_ranged_damage == 14 and restored.applied_stats.stat_armor == 0 and restored.applied_effects.free_rerolls == 0 and player_effects[ranged_key] == 14, "legacy_baselines_without_reapplying")
	check(restored.applied_stats.stat_attack_speed == 12 and player_effects[Keys.stat_attack_speed_hash] == attack_speed_before + 12 and player_effects[Keys.stat_engineering_hash] == engineering_before + 5, "legacy_formation_bonus_applies_on_load")
	check(restored.insight_offers.empty() and not restored.insight_used_wave and restored.theft_boss_stolen_wave == -1 and restored.food_kill_counter == 0 and restored.food_wave_marks == 0, "legacy_wave_defaults")

	restored.insight_offers = ["time", "sword", "dream"]
	restored.insight_used_wave = true
	restored.theft_boss_stolen_wave = 7
	restored.food_kill_counter = 15
	restored.food_wave_marks = 2
	restored.applied_effects = {"bonus_crit_damage": 25, "free_rerolls": 1}
	restored.applied_stats.stat_armor = 8
	var armor_key = Keys.generate_hash("stat_armor")
	var crit_damage_key = Keys.generate_hash("bonus_crit_damage")
	var rerolls_key = Keys.generate_hash("free_rerolls")
	player_effects[armor_key] = 8
	player_effects[crit_damage_key] = 25
	player_effects[rerolls_key] = 1
	check(STATE.set_main_path(0, "dream"), "set_saved_lock")
	var hashed = Utils.convert_dictionary_to_hash(restored, true)
	var hashed_offers = hashed[Keys.generate_hash("insight_offers")]
	check(hashed_offers == Utils.convert_to_hash_array(restored.insight_offers) and typeof(hashed_offers[0]) == TYPE_INT, "insight_offers_serialized_as_hashes")
	player_effects[state_key] = hashed
	var reloaded = STATE.get_state(0)
	check(reloaded.insight_offers == ["time", "sword", "dream"] and reloaded.insight_used_wave, "insight_offers_recovered_from_hashes")
	check(reloaded.theft_boss_stolen_wave == 7 and reloaded.food_kill_counter == 15 and reloaded.food_wave_marks == 2, "wave_fields_restored")
	check(same_baseline(reloaded.applied_stats, restored.applied_stats) and same_baseline(reloaded.applied_effects, restored.applied_effects), "full_baselines_restored")
	check(player_effects[ranged_key] == 14 and player_effects[armor_key] == 8 and player_effects[crit_damage_key] == 25 and player_effects[rerolls_key] == 1, "reload_does_not_reapply_stat_or_effect_bonuses")
	check(player_effects[Keys.stat_attack_speed_hash] == attack_speed_before + 12 and player_effects[Keys.stat_engineering_hash] == engineering_before + 5, "legacy_formation_bonus_applies_once")
	check(reloaded.cultivation.main_path_locked and reloaded.cultivation.main_path == "dream", "saved_main_path_lock")
	check(STATE.set_main_path(0, "dream", false) and reloaded.cultivation.main_path == "sword", "saved_lock_clears_immediately")


func check_stats(actual: Dictionary, expected: Dictionary, label: String) -> void:
	check(actual.size() == STATE.PATH_CATALOG.ALL_STAT_KEYS.size() and not actual.has("weapons_price"), label + "_keys")
	for stat in STATE.PATH_CATALOG.ALL_STAT_KEYS:
		check(actual.get(stat) == expected.get(stat, 0), label + "_" + stat)


func check_wanted_attributes(sync_script: Script) -> void:
	var expected_at_100 = {
		"strength": {"stat_melee_damage": 20},
		"sword": {"stat_ranged_damage": 20},
		"flame": {"stat_elemental_damage": 20},
		"ice": {"stat_elemental_damage": 20},
		"lightning": {"stat_elemental_damage": 20},
		"poison": {"stat_elemental_damage": 20},
		"soul": {"stat_elemental_damage": 20},
		"water": {"stat_elemental_damage": 20},
		"earth": {"stat_elemental_damage": 20},
		"blood": {"stat_elemental_damage": 20},
		"formation": {"stat_engineering": 20, "stat_attack_speed": 12},
		"heaven": {"stat_max_hp": 10, "stat_luck": 8, "stat_armor": 2, "stat_dodge": 4},
		"time": {"stat_attack_speed": 24},
		"space": {"stat_range": 58, "pickup_range": 50},
		"luck": {"stat_luck": 40},
		"rule": {"stat_percent_damage": 14},
		"human": {"stat_max_hp": 25, "stat_harvesting": 15},
		"metal": {"stat_armor": 16, "stat_melee_damage": 5},
		"wood": {"stat_max_hp": 25, "stat_hp_regeneration": 14, "consumable_heal": 2},
		"wind": {"stat_speed": 31, "stat_dodge": 25},
		"light": {"stat_elemental_damage": 20, "stat_attack_speed": 15, "stat_crit_chance": 8},
		"dark": {"stat_crit_chance": 25},
		"qi": {"stat_armor": 12, "stat_max_hp": 15},
		"sound": {"stat_attack_speed": 24, "stat_range": 25},
		"star": {"stat_elemental_damage": 20, "stat_crit_chance": 8},
		"cloud": {"stat_dodge": 31},
		"dream": {"stat_percent_damage": 15, "stat_luck": 20},
		"bone": {"stat_armor": 14, "stat_melee_damage": 5},
		"blade": {"stat_melee_damage": 18, "stat_percent_damage": 10},
		"shadow": {"stat_dodge": 16, "stat_speed": 12},
		"phantom": {"stat_dodge": 18, "stat_range": 20},
		"moon": {"stat_elemental_damage": 20, "stat_ranged_damage": 10},
		"transformation": {"stat_percent_damage": 12, "stat_max_hp": 1, "stat_speed": 1},
		"enslavement": {"stat_engineering": 25, "structure_attack_speed": 15},
		"refinement": {"items_price": -12},
		"wisdom": {"stat_crit_chance": 15, "xp_gain": 55},
		"food": {"stat_max_hp": 25, "consumable_heal": 6},
		"theft": {"stat_harvesting": 43, "pickup_range": 80, "items_price": -8}
	}
	check(expected_at_100.size() == STATE.PATHS.size(), "attribute_fixtures_cover_38_paths")
	for path in STATE.PATHS:
		check_stats(sync_script.compute_wanted_stats({"marks": {path: 100}}), expected_at_100[path], "attributes_100_" + path)
	check_stats(sync_script.compute_wanted_stats({"marks": {"formation": 24, "space": 24}}), {"stat_engineering": 4, "stat_range": 9, "pickup_range": 6}, "below_25")
	check_stats(sync_script.compute_wanted_stats({"marks": {"formation": 25, "space": 25}}), {"stat_engineering": 5, "stat_attack_speed": 12, "stat_range": 28, "pickup_range": 31}, "at_25")
	check_stats(sync_script.compute_wanted_stats({"marks": {"heaven": 49, "metal": 49}}), {"stat_max_hp": 4, "stat_luck": 3, "stat_armor": 6, "stat_melee_damage": 2}, "below_50")
	check_stats(sync_script.compute_wanted_stats({"marks": {"heaven": 50, "metal": 50}}), {"stat_max_hp": 5, "stat_luck": 4, "stat_armor": 11, "stat_dodge": 4, "stat_melee_damage": 2}, "at_50")
	check_stats(sync_script.compute_wanted_stats({"marks": {"metal": 75}}), {"stat_armor": 12, "stat_melee_damage": 3}, "at_75_excludes_temp_stats")
	check_stats(sync_script.compute_wanted_stats({"marks": {"light": 99}}), {"stat_elemental_damage": 19, "stat_attack_speed": 14}, "below_100")
	check_stats(sync_script.compute_wanted_stats({"marks": {"flame": 3, "star": 1, "moon": 1}}), {"stat_elemental_damage": 1}, "shared_element_pool")
	var forms = {"transformation": 24, "time": 10, "luck": 10, "dream": 10, "space": 9, "unknown": 100}
	var base = {"stat_percent_damage": 3, "stat_attack_speed": 1, "stat_luck": 6, "stat_range": 3, "pickup_range": 2}
	check_stats(sync_script.compute_wanted_stats({"marks": forms}), base, "transformation_below_25")
	forms.transformation = 25
	base.stat_percent_damage = 4
	base.stat_max_hp = 4
	base.stat_speed = 4
	check_stats(sync_script.compute_wanted_stats({"marks": forms}), base, "transformation_four_forms_at_25")
	forms.transformation = 50
	base.stat_percent_damage = 7
	base.stat_melee_damage = 2
	base.stat_ranged_damage = 2
	base.stat_elemental_damage = 2
	check_stats(sync_script.compute_wanted_stats({"marks": forms}), base, "transformation_four_forms_at_50")
	for row in [
		[{}, 0, 0],
		[{"dark": 49, "wisdom": 24, "refinement": 24, "theft": 49}, 0, 0],
		[{"dark": 50, "theft": 50}, 25, 1],
		[{"wisdom": 25, "refinement": 25}, 15, 1],
		[{"dark": 50, "wisdom": 25, "refinement": 25, "theft": 50}, 40, 2]
	]:
		check(same_baseline(sync_script.compute_wanted_effects({"marks": row[0]}), {"bonus_crit_damage": row[1], "free_rerolls": row[2]}), "wanted_effects_" + str(row[0]))


func check_attribute_sync() -> void:
	RunData.reset(false)
	RunData.new_run(false)
	RunData.add_character(load("res://mods-unpacked/Local-Starter/content/characters/fang_yuan.tres"), 0)
	var state = STATE.get_state(0)
	var effects = RunData.get_player_effects(0)
	RunData.add_stat(Keys.stat_range_hash, 7, 0)
	effects[Keys.generate_hash("bonus_crit_damage")] += 10
	effects[Keys.generate_hash("free_rerolls")] += 1
	var native_baseline = effects.duplicate()
	state.marks.space = 100
	state.marks.dark = 50
	state.marks.wisdom = 25
	state.marks.theft = 100
	state.marks.refinement = 90
	for row in [[90, -20], [99, -20], [100, -20], [239, -29], [240, -30], [389, -39], [390, -40], [1000, -40], [99, -20]]:
		state.marks.refinement = row[0]
		STATE._sync_attributes(0, state)
		check(state.applied_stats.items_price == row[1] and effects[Keys.items_price_hash] == native_baseline[Keys.items_price_hash] + row[1], "items_price_at_refinement_" + str(row[0]))
		check(effects[Keys.weapons_price_hash] == 0, "weapons_price_at_refinement_" + str(row[0]))
	# The lower cap cannot bind with valid path-only inputs below refinement 100.
	check(state.applied_stats.stat_range == 58 and state.applied_stats.pickup_range == 130, "native_range_and_pickup_baselines")
	check(state.applied_effects.bonus_crit_damage == 40 and state.applied_effects.free_rerolls == 2, "native_effect_baselines")
	check_synced_values(effects, native_baseline, state, "first_sync")
	STATE._sync_attributes(0, state)
	check_synced_values(effects, native_baseline, state, "repeated_sync")
	effects[Keys.generate_hash(STATE.STATE_KEY)] = Utils.convert_dictionary_to_hash(state, true)
	var restored = STATE.get_state(0)
	STATE._sync_attributes(0, restored)
	check(same_baseline(restored.applied_stats, state.applied_stats) and same_baseline(restored.applied_effects, state.applied_effects), "task2_restores_applied_baselines")
	check_synced_values(effects, native_baseline, state, "sync_after_reload")
	for path in STATE.PATHS:
		restored.marks[path] = 0
	STATE._sync_attributes(0, restored)
	check_stats(restored.applied_stats, {}, "cleared_stats")
	check(same_baseline(restored.applied_effects, {"bonus_crit_damage": 0, "free_rerolls": 0}), "cleared_effects")
	check_synced_values(effects, native_baseline, restored, "sync_after_marks_removed")


func check_synced_values(effects: Dictionary, baseline: Dictionary, state: Dictionary, label: String) -> void:
	for key in STATE.PATH_CATALOG.ALL_STAT_KEYS + STATE.PATH_CATALOG.ALL_EFFECT_KEYS:
		var native_key = Keys.generate_hash(key)
		var applied = state.applied_stats.get(key, state.applied_effects.get(key, 0))
		check(effects[native_key] == baseline[native_key] + applied, label + "_" + key)


class CastPlayer extends Node:
	var player_index = 0


class RecordingExecutor extends Reference:
	var succeed = true
	var damage = []

	func execute(_recipe: Dictionary, _state: Dictionary, context: Dictionary) -> bool:
		damage.append(context.native_damage * context.modifiers.damage)
		return succeed

	func clear() -> void:
		pass


func check_killer_moves() -> void:
	var manager = KILLER_MOVES.new()
	var recipe = {
		"killer_move_id": "dao_probe", "killer_move_name": "Dao Probe", "required_gu": [{"gu_id": "probe", "count": 1}],
		"optional_gu": [], "path": "sword", "killer_move_type": "single", "unlock_condition": {},
		"cooldown": 5.0, "effect_scene": "", "effect_script": "", "dao_mark_bonus": {},
		"canon_status": "", "source_chapters": [], "damage": 100
	}
	for path in STATE.PATHS:
		recipe.path = path
		recipe.dao_mark_bonus = {path: {"damage": 0.01}}
		check(manager.database.validate(recipe, true).empty(), "killer_move_path_" + path)
	recipe.path = "sword"
	recipe.dao_mark_bonus = {}
	var state = STATE.get_state(0)
	state.marks.sword = 150
	state.marks.flame = 100
	state.marks.heaven = 50
	state.marks.transformation = 50
	var plain = PARAMETERS.calculate(recipe, 1, state.marks, {}, {}, 0.0, false)
	var harmony_info = STATE.get_path_harmony_info(0, recipe.path)
	var harmonized = PARAMETERS.calculate(recipe, 1, state.marks, {}, {}, 0.0, false, harmony_info)
	check(harmonized.damage > plain.damage, "killer_move_harmony_increases_damage")
	check(is_equal_approx(manager._parameters(0, recipe, 1, state.marks, {}).modifiers.damage, harmonized.modifiers.damage), "manager_passes_harmony_info")
	state.marks.wisdom = 100
	var params = manager._parameters(0, recipe, 1, state.marks, {})
	var normal_damage = params.native_damage * params.modifiers.damage
	var recorder = RecordingExecutor.new()
	manager.executor = recorder
	add_child(manager)
	manager.set_process(false)
	var player = CastPlayer.new()
	var move = {"level": 1, "remaining": 0.0}
	recorder.succeed = false
	check(not manager._attempt(player, recipe, move, state.marks, {}), "failed_cast")
	recorder.succeed = true
	for index in range(4):
		check(manager._attempt(player, recipe, move, state.marks, {}), "successful_cast_" + str(index + 1))
		var multiplier = 1.25 if index < 3 else 1.0
		check(is_equal_approx(recorder.damage.back(), normal_damage * multiplier), "wisdom_cast_multiplier_" + str(index + 1))
	manager._reset()
	check(manager._attempt(player, recipe, move, state.marks, {}) and is_equal_approx(recorder.damage.back(), normal_damage * 1.25), "reset_restores_wisdom_charges")
	player.free()
	manager.free()


func check_task3_cultivation_coupling() -> void:
	var battle = get_tree().current_scene
	if not battle is Main or battle._players.empty():
		check(false, "task3_battle_fixture")
		yield(get_tree(), "idle_frame")
		return
	var state = STATE.get_state(0)
	var cult = state.cultivation
	var runtime = get_parent().get_node("CultivationRuntime")
	cult.legacy = false
	cult.main_path = "sword"
	cult.main_path_locked = false
	cult.proficiency.sword = 1.0
	cult.perks = []
	var base_ref = REFINEMENT.new_refinement()
	check(base_ref.has("pending_combine_refund"), "task3_refund_default")
	check_task3_refinement_rules(base_ref)

	state.marks.refinement = 50
	var gold = RunData.get_player_gold(0)
	var equipped = RunData.get_player_weapons_ref(0)[0]
	var upgraded = RunData.combine_weapon(equipped, null, 0)
	check(upgraded != null and RunData.get_player_gold(0) == gold and cult.refinement.get("pending_combine_refund", 0) == 15, "task3_battle_combine_defers_refund")
	check_task3_battle_effects(battle, runtime, state)
	yield(check_task4a(), "completed")

	get_tree().change_scene(RunData.get_shop_scene_path())
	yield(get_tree().create_timer(0.6), "timeout")
	var shop = get_tree().current_scene
	check(shop is Shop, "task3_shop_fixture")
	if _task4a_pooled_projectile != null:
		check(_task4a_pooled_projectile.get_ref() == null, "task4a_pooled_projectile_freed_on_scene_exit")
	if shop is Shop:
		check_task3_shop_effects(shop, state)


func check_task3_refinement_rules(ref: Dictionary) -> void:
	var refinement = REFINEMENT
	var base = refinement.compute_success_chance(ref, 0.5)
	check(is_equal_approx(refinement.compute_success_chance(ref, 0.5, 0, 100) - base, 0.08), "task3_refinement_mark_chance")
	ref.proficiency = 1501.0
	base = refinement.compute_success_chance(ref, 0.5)
	check(is_equal_approx(refinement.compute_success_chance(ref, 0.5, 0, 75) - base, 0.06 + 0.05), "task3_refinement_grandmaster_bonus")
	check(is_equal_approx(refinement.compute_success_chance(ref, 0.0, -100, 75), 0.30) and is_equal_approx(refinement.compute_success_chance(ref, 0.0, -100, 74), 0.25), "task3_refinement_grandmaster_floor")
	check(is_equal_approx(refinement.compute_success_chance(ref, 2.0, 0, 100), 0.98), "task3_refinement_original_ceiling")
	for row in [[1, 74, {"mortal": 1}], [1, 75, {"mortal": 2}], [3, 75, {"spirit": 3}], [4, 75, {"rare": 3}]]:
		check(same_baseline(refinement.get_dismantle_yield(row[0], row[1]), row[2]), "task3_dismantle_%d_%d" % [row[0], row[1]])
	for row in [[20, 20, 16, 13], [24, 24, 20, 16], [10, 10, 8, 7], [0, 1, 1, 1]]:
		check(refinement.get_dao_action_gold(row[0], 0) == row[1] and refinement.get_dao_action_gold(row[0], 50) == row[2] and refinement.get_dao_action_gold(row[0], 100) == row[3], "task3_dao_price_%d" % row[0])
	var saved = {Keys.generate_hash("pending_combine_refund"): 15}
	check(refinement.restore_refinement(saved).pending_combine_refund == 15 and refinement.restore_refinement({"pending_combine_refund": -1}).pending_combine_refund == 0, "task3_refund_save_restore")


func check_task3_battle_effects(battle: Main, runtime: Node, state: Dictionary) -> void:
	var cult = state.cultivation
	var player = battle._players[0]
	cult.zuida_zhenyuan = 200.0
	cult.jieduan = 1
	state.marks.food = 25
	state.marks.time = 49
	cult.zhenyuan = 0.0
	cult.depleted_timer = 0.0
	runtime._recover_essence(player, cult, 1.0)
	check(is_equal_approx(cult.zhenyuan, 20.0), "task3_food_requires_liquor")
	var liquor = load(CULTIVATION.LIQUOR_ITEM_PATHS[0])
	RunData.add_item(liquor, 0)
	cult.zhenyuan = 0.0
	runtime._recover_essence(player, cult, 1.0)
	check(is_equal_approx(cult.zhenyuan, 23.0), "task3_food_liquor_regen")
	for row in [[49, 1.0], [50, 0.8]]:
		state.marks.time = row[0]
		cult.depleted_timer = 2.0
		runtime._recover_essence(player, cult, 1.0)
		check(is_equal_approx(cult.depleted_timer, row[1]), "task3_time_depletion_%d" % row[0])
	RunData.remove_item(liquor, 0)

	state.marks.food = 50
	state.marks.theft = 100
	state.marks.sword = 0
	var mats = cult.refinement.materials
	var mortal = mats.mortal
	var spirit = mats.spirit
	var gold = RunData.get_player_gold(0)
	kill_task3_boss(battle, true)
	check(mats.mortal == mortal + 1 and mats.spirit == spirit + 1, "task3_food_elite_material")
	check(RunData.get_player_gold(0) == gold + 18 and state.marks.sword == 12, "task3_theft_elite_first_kill")
	kill_task3_boss(battle, false)
	check(mats.mortal == mortal + 1 and mats.spirit == spirit + 3, "task3_food_boss_material")
	check(RunData.get_player_gold(0) == gold + 63 and state.marks.sword == 37, "task3_theft_boss_no_second_steal")
	RunData.current_wave += 1
	cult.main_path = ""
	kill_task3_boss(battle, false)
	check(RunData.get_player_gold(0) == gold + 108 and state.marks.theft == 104, "task3_theft_next_wave_boss_fallback")
	cult.main_path = "sword"

	check(runtime.has_method("record_trait_proficiency"), "task3_trait_proficiency_api")
	if runtime.has_method("record_trait_proficiency"):
		cult.proficiency.dream = 0.0
		cult.proficiency.wind = 0.0
		check(runtime.record_trait_proficiency(0, "dream", 30.0) == 30.0 and runtime.record_trait_proficiency(0, "dream", 30.0) == 15.0 and runtime.record_trait_proficiency(0, "dream", 1.0) == 0.0, "task3_trait_wave_cap")
		check(runtime.record_trait_proficiency(0, "dream", 5.0, true) == 5.0 and runtime.record_trait_proficiency(0, "wind", 4.0) == 4.0, "task3_trait_bypass_and_independent_path")
		check(runtime.record_trait_proficiency(-1, "dream", 1.0) == 0.0 and runtime.record_trait_proficiency(0, "unknown", 1.0) == 0.0 and runtime.record_trait_proficiency(0, "dream", -1.0) == 0.0, "task3_trait_invalid_inputs")
		check(cult.proficiency.dream == 50.0 and cult.main_path == "sword", "task3_trait_preserves_main_path")
		runtime._end_wave()
		check(runtime.record_trait_proficiency(0, "dream", 2.0) == 2.0, "task3_trait_wave_cap_resets")


func kill_task3_boss(battle: Main, elite: bool) -> void:
	var boss = battle._entity_spawner.spawn_entity(load("res://entities/units/enemies/bosses/boss.tscn"), EntitySpawner.SpawnEntityArgs.new(battle._players[0].global_position + Vector2(260, 0), EntityType.ENEMY))
	if not is_instance_valid(boss):
		check(false, "task3_spawn_boss")
		return
	var args = Entity.DieArgs.new()
	args.enemy_killed_by_player = true
	args.killed_by_player_index = 0
	boss.is_elite = elite
	boss.die(args)


func check_task3_shop_effects(shop: Shop, state: Dictionary) -> void:
	var cult = state.cultivation
	var ref = cult.refinement
	# Leave room under the cultivation rank cap for all practice awards in this fixture.
	cult.zhuanshu = 2
	cult.proficiency.refinement = 0.0
	REFINEMENT.add_materials(ref, {"mortal": 50, "spirit": 20, "rare": 20})
	RunData.add_gold(1000, 0)
	state.marks.refinement = 50
	var gold = RunData.get_player_gold(0)
	var weapons = RunData.get_player_weapons_ref(0)
	var tier = weapons[0].tier
	shop._combine_weapon(weapons[0], 0, true)
	check(weapons.back().tier == tier + 1 and RunData.get_player_gold(0) == gold + 15, "task3_shop_combine_refund")

	var moon = RunData.add_weapon(load("res://mods-unpacked/Local-Starter/content/weapons/moon_blade_1.tres"), 0)
	shop._get_gear_container(0).weapons_container._elements.add_element(moon)
	for rank in [1, 2, 3, 4]:
		var recipe = REFINEMENT.get_weapon_upgrade_recipe(rank)
		gold = RunData.get_player_gold(0)
		var result = REFINEMENT_SERVICE.perform_refine_weapon(shop, 0, cult, state, weapons.find(moon), recipe, 0.0)
		check(result.success and RunData.get_player_gold(0) == gold - recipe.gold + 15 and result.get("combine_refund", 0) == (15 if rank == 4 else 0), "task3_weapon_refine_single_refund_%d" % rank)
		moon = weapons.back()
	check(REFINEMENT.is_weapon_data_rank5(moon), "task3_weapon_reached_rank5")
	state.marks.refinement = 75
	var rare = ref.materials.rare
	var dismantled = REFINEMENT_SERVICE.perform_dismantle_weapon(shop, 0, state, weapons.find(moon))
	check(dismantled.success and ref.materials.rare == rare + 5, "task3_dismantle_service_uses_refinement_marks")

	for row in [[0, 0.0, 2], [50, 0.0, 3], [50, 1.0, 1]]:
		state.marks.refinement = row[0]
		var before = cult.proficiency.refinement
		var food = state.marks.food
		var recipe = REFINEMENT.get_liquor_upgrade_recipe(CULTIVATION.get_equipped_liquor_worm_rank(0))
		var chance = REFINEMENT.compute_success_chance(ref, recipe.base_rate, Utils.get_stat(Keys.stat_luck_hash, 0), row[0])
		var result = REFINEMENT_SERVICE.perform_refine_liquor(shop, 0, cult, state, row[1])
		var won = row[1] == 0.0
		var practice = result.recipe.prof_win if won else result.recipe.prof_fail
		check(result.attempted and result.success == won and is_equal_approx(result.chance, chance) and state.marks.refinement == row[0] + row[2] and is_equal_approx(cult.proficiency.refinement - before, practice * 0.4), "task3_attempt_refinement_%d_%s" % [row[0], str(won)])
		check(state.marks.food == food + (3 if won else 0), "task3_liquor_food_%d_%s" % [row[0], str(won)])
	check(cult.main_path == "sword", "task3_refinement_preserves_main_path")

	state.marks.refinement = 50
	var before = cult.proficiency.refinement
	gold = RunData.get_player_gold(0)
	var engraved = REFINEMENT_SERVICE.perform_engrave_dao_marks(0, state, "rule")
	check(engraved.get("gold_spent", 0) == 16 and gold - RunData.get_player_gold(0) == 16 and state.marks.rule == 10 and is_equal_approx(cult.proficiency.rule, 8.0) and is_equal_approx(cult.proficiency.refinement - before, 4.0), "task3_engrave_discount_and_practice")
	state.marks.refinement = 100
	state.marks.water = 15
	before = cult.proficiency.refinement
	gold = RunData.get_player_gold(0)
	var converged = REFINEMENT_SERVICE.perform_converge_dao_marks(0, state, "water", "human")
	check(converged.get("gold_spent", 0) == 16 and gold - RunData.get_player_gold(0) == 16 and state.marks.human == 12 and is_equal_approx(cult.proficiency.human, 9.6) and is_equal_approx(cult.proficiency.refinement - before, 4.8), "task3_converge_discount_and_practice")
	check_task3_insight(state)


func check_task3_insight(state: Dictionary) -> void:
	var service = REFINEMENT_SERVICE
	var cult = state.cultivation
	state.insight_offers = ["space", "wind"]
	state.insight_used_wave = false
	state.marks.space = 0
	cult.proficiency.space = 0.0
	var gold = RunData.get_player_gold(0)
	var mortal = cult.refinement.materials.mortal
	var before = cult.proficiency.refinement
	check(not service.perform_insight_offer(0, state, -1).attempted, "task3_insight_invalid_slot")
	var first = service.perform_insight_offer(0, state, 0)
	check(first.success and first.gained == 20 and state.marks.space == 20 and first.gold_spent == 7 and RunData.get_player_gold(0) == gold - 7 and cult.refinement.materials.mortal == mortal - 1 and is_equal_approx(cult.proficiency.space, 31.0) and is_equal_approx(cult.proficiency.refinement - before, 8.0), "task3_first_insight")
	check(state.insight_used_wave and not service.perform_insight_offer(0, state, 1).attempted, "task3_insight_once_per_wave")
	state.insight_used_wave = false
	before = cult.proficiency.refinement
	var repeat = service.perform_insight_offer(0, state, 0)
	check(repeat.success and repeat.gained == 12 and state.marks.space == 32 and is_equal_approx(cult.proficiency.space, 40.6) and is_equal_approx(cult.proficiency.refinement - before, 4.8) and cult.main_path == "sword", "task3_repeat_insight")


func check_live_cooldowns() -> void:
	var mod_root = "res://mods-unpacked/Local-Starter/"
	for path in ["paths/water/armor.tres", "paths/earth/armor.tres", "paths/earth/mud.tres", "content/items/lightning_wing.tres"]:
		RunData.add_item(load(mod_root + path), 0)
	for path in ["paths/water/weapon_1.tres", "paths/water/arrow_1.tres", "paths/earth/dragon_1.tres", "content/weapons/thunder_burst_1.tres", "content/weapons/thunder_shield_1.tres"]:
		RunData.add_weapon(load(mod_root + path), 0)
	var state = STATE.get_state(0)
	state.cultivation.legacy = true
	var live_manager = get_parent().get_node("KillerMoveSystem")
	live_manager._wave_casts[0] = 4
	RunData.current_wave = 1
	get_tree().paused = false
	check(get_tree().change_scene("res://main.tscn") == OK, "enter_battle_for_cooldowns")
	yield(get_tree().create_timer(2.0), "timeout")
	var battle = get_tree().current_scene
	if not battle is Main or battle._players.empty():
		check(false, "live_battle_for_cooldowns")
		return
	check(live_manager._wave_casts.get(0, 0) == 0, "new_wave_resets_wisdom_casts")
	var mod = get_parent()
	var water = mod.get_node("WaterArmorRuntime")
	var earth = mod.get_node("EarthPathRuntime")
	var lightning = mod.get_node("LightningPolarityRuntime")
	if not water.states.has(0) or not water.tide_states.has(0) or not earth.states.has(0) or not lightning.states.has(0):
		check(false, "live_cooldown_states_initialized")
		return
	var manager = KILLER_MOVES.new()
	add_child(manager)
	manager.set_process(false)
	manager._scene = battle
	manager._pulse = 10.0
	manager.states[0] = [{"sealed": false, "remaining": 10.0}]
	state = STATE.get_state(0)
	for row in [[49, 74, 1.0], [50, 74, 1.12], [50, 75, 1.27]]:
		state.marks.time = row[0]
		state.marks.wisdom = row[1]
		water.states[0].remaining = 10.0
		water.tide_states[0].cooldown = 10.0
		for key in ["armor_cd", "mud_cd", "roots_cd"]:
			earth.states[0][key] = 10.0
		lightning.states[0].remaining = 10.0
		manager.states[0][0].remaining = 10.0
		water._physics_process(1.0)
		earth._physics_process(1.0)
		lightning._physics_process(1.0)
		manager._process(1.0)
		var expected = 10.0 - row[2]
		check(is_equal_approx(water.states[0].remaining, expected), "water_armor_cooldown_" + str(row[2]))
		check(is_equal_approx(water.tide_states[0].cooldown, expected), "water_tide_cooldown_" + str(row[2]))
		for key in ["armor_cd", "mud_cd", "roots_cd"]:
			check(is_equal_approx(earth.states[0][key], expected), "earth_" + key + "_" + str(row[2]))
		check(is_equal_approx(lightning.states[0].remaining, expected), "lightning_cooldown_" + str(row[2]))
		check(is_equal_approx(manager.states[0][0].remaining, expected), "killer_move_cooldown_" + str(row[2]))
	var player = battle._players[0]
	var shape = player._item_attract_area.get_node("CollisionShape2D").shape
	state.marks.space = 100
	STATE._sync_attributes(0, state)
	var pickup_range = Utils.get_stat(Keys.pickup_range_hash, 0)
	check(is_equal_approx(shape.radius, max(30.0, 150.0 * (1.0 + pickup_range / 100.0))), "live_pickup_range_refreshed")
	manager.free()

func check_task4a() -> void:
	var battle = get_tree().current_scene
	var runtime = get_parent().get_node_or_null("DaoTraitsRuntime")
	check(battle is Main and runtime != null, "task4a_live_runtime")
	if not battle is Main or runtime == null or battle._players.empty():
		yield(get_tree(), "idle_frame")
		return

	var player = battle._players[0]
	var state = STATE.get_state(0)
	var saved_marks = state.marks.duplicate()
	var saved_legacy = state.cultivation.legacy
	var saved_proficiency = state.cultivation.proficiency.duplicate()
	state.cultivation.legacy = true
	for path in state.marks:
		state.marks[path] = 0

	var enemy_scene = load("res://entities/units/enemies/crash_zone/basic/chaser/chaser.tscn")
	var center = player.global_position + Vector2(290, 0)
	var spawn = EntitySpawner.SpawnEntityArgs.new(center, EntityType.ENEMY)
	var enemy = battle._entity_spawner.spawn_entity(enemy_scene, spawn)
	enemy.can_drop_loot = false
	enemy._hurtbox.disable()
	enemy.current_stats.health = 30
	state.marks.rule = 25
	yield(get_tree(), "idle_frame")
	yield(get_tree(), "idle_frame")
	runtime.connect("player_hit_enemy", self, "_observe_task4a_hit")
	enemy.connect("took_damage", self, "_observe_task4a_trait", [runtime])
	var hitbox = Hitbox.new()
	hitbox.crit_chance = 0.0
	hitbox.connect("killed_something", self, "_observe_task4a_weapon_kill")
	var hit = TakeDamageArgs.new(0, hitbox)
	hit.armor_applied = false
	_task4a_hits.clear()
	_task4a_trait_hits.clear()
	_task4a_weapon_kills = 0
	_task4a_observed_enemy = enemy
	for _i in range(4):
		enemy.take_damage(5, hit)
	enemy.take_damage(100, hit)
	check(_task4a_hits == [5, 5, 5, 5, 10] and runtime.LAWS.rule_damage(_task4a_hits.back()) == 4, "task4a_rule_overkill_uses_10_effective_hp " + str(_task4a_hits))
	check(_task4a_trait_hits.empty() and _task4a_weapon_kills == 1 and enemy.current_stats.health == 0, "task4a_rule_lethal_hit_has_no_second_kill")

	var target = battle._entity_spawner.spawn_entity(enemy_scene, spawn)
	target.can_drop_loot = false
	target._hurtbox.disable()
	target.current_stats.health = 500
	target.connect("took_damage", self, "_observe_task4a_trait", [runtime])
	yield(get_tree(), "idle_frame")
	yield(get_tree(), "idle_frame")
	_task4a_hits.clear()
	_task4a_observed_enemy = target
	for _i in range(4):
		target.take_damage(1, hit)
	target.take_damage(10, hit)
	check(_task4a_hits == [1, 1, 1, 1, 10] and _task4a_trait_hits == [[4, true]] and target.current_stats.health == 482, "task4a_rule_no_hitbox_or_recursive_hit %s %s hp=%d" % [str(_task4a_hits), str(_task4a_trait_hits), target.current_stats.health])
	hitbox.free()
	_task4a_observed_enemy = null
	runtime.disconnect("player_hit_enemy", self, "_observe_task4a_hit")

	state.marks.formation = 75
	var raw = int(round(15.0 + Utils.get_stat(Keys.stat_engineering_hash, 0) * 0.8))
	var scaled = STATE.scale_damage(raw, 0, "formation")
	var before_hp = target.current_stats.health
	_task4a_trait_hits.clear()
	runtime.LAWS.formation_pulse(runtime, 0, target.global_position, false)
	check(raw != scaled and target.current_stats.health == before_hp - scaled and _task4a_trait_hits == [[scaled, true]], "task4a_formation_scales_once")
	state.marks.formation = 0
	state.marks.rule = 0

	state.marks.luck = 100
	state.marks.bone = 50
	player._hit_protection = 1
	check(runtime.grant_protection(0, player, "bone", 1) and runtime.grant_protection(0, player, "luck", 1) and not runtime.grant_protection(0, player, "bone", 1), "task4a_protection_source_cap")
	var incoming = TakeDamageArgs.new(RunData.DUMMY_PLAYER_INDEX)
	incoming.dodgeable = false
	incoming.bypass_invincibility = true
	var gold = RunData.get_player_gold(0)
	var fx_count = runtime.fx.get_child_count()
	target.global_position = player.global_position + Vector2(80, 0)
	before_hp = target.current_stats.health
	player.take_damage(1, incoming)
	check(player._hit_protection == 2 and RunData.get_player_gold(0) == gold + 12 and target.current_stats.health == before_hp, "task4a_luck_consumed_first")
	player.take_damage(1, incoming)
	check(player._hit_protection == 1 and runtime.fx.get_child_count() == fx_count + 6 and target.current_stats.health < before_hp, "task4a_bone_consumed_second_with_six_spines")
	player.take_damage(1, incoming)
	check(player._hit_protection == 0 and runtime.consume_protection(0) == "" and RunData.get_player_gold(0) == gold + 12, "task4a_native_protection_consumed_last")
	state.marks.luck = 0
	state.marks.bone = 0

	state.marks.food = 100
	state.cultivation.proficiency.food = 0.0
	var max_hp = RunData.get_player_effect(Keys.stat_max_hp_hash, 0)
	for item in ["item_box", "mutation_fruit", "meca_parts"]:
		player.current_stats.health = player.max_stats.health
		yield(get_tree(), "idle_frame")
		yield(_task4a_pickup(battle, item, center), "completed")
		check(RunData.get_player_effect(Keys.stat_max_hp_hash, 0) == max_hp, "task4a_food_ignores_" + item)
	player.current_stats.health = int(max(1, player.max_stats.health - 1))
	yield(get_tree(), "idle_frame")
	yield(get_tree(), "idle_frame")
	yield(_task4a_pickup(battle, "fruit", center), "completed")
	check(player.current_stats.health == player.max_stats.health and RunData.get_player_effect(Keys.stat_max_hp_hash, 0) == max_hp, "task4a_food_ignores_fruit_that_heals_to_full")
	yield(_task4a_pickup(battle, "fruit", center), "completed")
	check(RunData.get_player_effect(Keys.stat_max_hp_hash, 0) == max_hp + 1 and is_equal_approx(state.cultivation.proficiency.food, 3.0), "task4a_food_full_fruit_and_proficiency")
	player.current_stats.health = player.max_stats.health - 1
	check(runtime.heal_player_trait(player, 99) == 1 and player.current_stats.health == player.max_stats.health, "task4a_trait_heal_clamped")
	yield(get_tree(), "idle_frame")
	yield(get_tree(), "idle_frame")
	check(RunData.get_player_effect(Keys.stat_max_hp_hash, 0) == max_hp + 1 and is_equal_approx(state.cultivation.proficiency.food, 3.0), "task4a_healing_is_not_fruit")
	for _i in range(5):
		player.current_stats.health = player.max_stats.health
		yield(get_tree(), "idle_frame")
		yield(get_tree(), "idle_frame")
		yield(_task4a_pickup(battle, "fruit", center), "completed")
	check(RunData.get_player_effect(Keys.stat_max_hp_hash, 0) == max_hp + 5, "task4a_food_caps_permanent_hp_at_five")

	var stasis = battle._entity_spawner.spawn_entity(enemy_scene, EntitySpawner.SpawnEntityArgs.new(player.global_position + Vector2(-260, -180), EntityType.ENEMY))
	stasis.can_drop_loot = false
	stasis._integrate_forces_velocity = Vector2(100, 10)
	stasis.linear_velocity = Vector2(100, 10)
	runtime.apply_dream_stasis(stasis, 5.0, 50, 0)
	for _frame in range(6):
		yield(get_tree(), "idle_frame")
		if stasis._hitbox.is_disabled() and stasis.sleeping:
			break
	check(stasis._integrate_forces_velocity == Vector2.ZERO and stasis.sleeping and stasis._hitbox.is_disabled() and not stasis.is_physics_processing() and stasis._prevent_contact_damage, "task4a_dream_freezes_contact_and_physics")
	stasis.die()
	check(stasis.is_physics_processing() and not stasis._prevent_contact_damage and not runtime._stasis_entries.has(stasis.get_instance_id()), "task4a_dream_releases_on_death")
	stasis.death_animation_finished()
	check(battle.is_in_pool(stasis), "task4a_dream_dead_enemy_returns_to_pool")
	var reused = battle._entity_spawner.spawn_entity(enemy_scene, spawn)
	# Protect the fixture during the respawn frame while the live weapons are firing.
	reused._hurtbox.disable()
	reused._prevent_targeting = true
	reused.current_stats.health = 500
	yield(get_tree(), "idle_frame")
	check(reused == stasis and not reused.dead and not reused.sleeping and reused.is_physics_processing() and not reused._hitbox.is_disabled() and not reused._prevent_contact_damage, "task4a_dream_same_instance_respawns_cleanly")
	reused._prevent_targeting = false
	reused.current_stats.health = 500
	reused.global_position = player.global_position + Vector2(80, 0)
	target.global_position = player.global_position + Vector2(110, 0)
	state.marks.dream = 100
	var live_state = runtime._player_states[0]
	live_state.elements.dream = 0.0
	var dream_damage = int(round(42.0 + Utils.get_stat(Keys.stat_percent_damage_hash, 0)))
	before_hp = target.current_stats.health
	runtime.ELEMENTS.tick(runtime, player, live_state, 0.0, 0.0)
	check(runtime._stasis_entries.has(reused.get_instance_id()) and runtime._stasis_entries.has(target.get_instance_id()), "task4a_dream_100_freezes_domain")
	runtime._tick_stasis(1.31)
	runtime.ELEMENTS.tick(runtime, player, live_state, 0.0, 1.31)
	check(not runtime._stasis_entries.has(reused.get_instance_id()) and reused.current_stats.health == 500 - dream_damage and target.current_stats.health == before_hp - dream_damage, "task4a_dream_100_domain_blast_applies_once")
	state.marks.dream = 0

	check_task4b_core(runtime, player, target, reused, state)
	state.marks.wood = 75
	player.current_stats.health = player.max_stats.health - 1
	var wood_max = RunData.get_player_effect(Keys.stat_max_hp_hash, 0)
	yield(_task4a_pickup(battle, "fruit", center), "completed")
	check(player.current_stats.health == player.max_stats.health and runtime.current_trait_stat(0, "wood", Keys.stat_percent_damage_hash) == 2 and RunData.get_player_effect(Keys.stat_max_hp_hash, 0) == wood_max, "task4b_wood_75_real_healing_fruit_counts_once_and_is_not_full")
	state.marks.wood = 0
	runtime.set_trait_temp_stat(0, "wood", Keys.stat_percent_damage_hash, 0)

	var projectile_scene = load("res://projectiles/bullet_enemy/enemy_projectile.tscn")
	var pool_id = projectile_scene.get_instance_id()
	var projectile = battle.get_node_from_pool(pool_id, battle._enemy_projectiles)
	if projectile == null:
		projectile = projectile_scene.instance()
		battle.add_enemy_projectile(projectile)
		projectile.set_meta("pool_id", pool_id)
	else:
		projectile.shoot()
	projectile.global_position = center
	check(runtime.clear_enemy_projectiles(battle, center, 5.0) >= 1 and battle.is_in_pool(projectile) and projectile.get_parent() == null, "task4a_enemy_projectile_returns_to_pool")
	_task4a_pooled_projectile = weakref(projectile)

	player._hit_protection = 1
	runtime.grant_protection(0, player, "bone", 1)
	var stat = Keys.stat_percent_damage_hash
	TempStats.add_stat(stat, 2, 0)
	var baseline = TempStats.player_stats[0][stat]
	runtime.set_trait_temp_stat(0, "formation", stat, 9)
	runtime.apply_dream_stasis(reused, 5.0, 50, 0)
	for _i in range(48):
		runtime.fx.spawn_ring(center, 20.0, Color.white)
	var oldest = runtime.fx._active.front()
	runtime.fx.spawn_ring(center, 22.0, Color.white)
	check(runtime.fx.get_child_count() == 48 and runtime.fx._active.back() == oldest and oldest.radius == 22.0, "task4a_fx_pool_recycles_oldest_at_48")
	battle.emit_signal("end_of_the_wave")
	check(player._hit_protection == 1 and runtime.consume_protection(0) == "" and TempStats.player_stats[0][stat] == baseline, "task4a_wave_end_preserves_native_shield_and_temp_stat")
	check(runtime._stasis_entries.empty() and runtime.fx.get_child_count() == 0, "task4a_wave_end_clears_stasis_and_fx")
	check(runtime._player_states.empty() and runtime._periods.empty() and runtime.fx._slaves.empty(), "task4b_wave_end_clears_periods_soldiers_and_player_state")
	TempStats.remove_stat(stat, 2, 0)
	player._hit_protection = 0
	RunData.remove_stat(Keys.stat_max_hp_hash, 5, 0)
	state.marks = saved_marks
	state.cultivation.legacy = saved_legacy
	state.cultivation.proficiency = saved_proficiency


func _observe_task4a_hit(_player_index, enemy, damage, _is_crit) -> void:
	if enemy == _task4a_observed_enemy:
		_task4a_hits.append(damage)


func _observe_task4a_trait(_unit, value, _direction, _crit, _dodge, _protected, _armor, args, _hit_type, _one_shot, runtime) -> void:
	if runtime._in_trait_proc:
		_task4a_trait_hits.append([value, args.hitbox == null])


func _observe_task4a_weapon_kill(_enemy) -> void:
	_task4a_weapon_kills += 1


func _task4a_pickup(battle: Main, item: String, pos: Vector2) -> void:
	var data = load("res://items/consumables/%s/%s_data.tres" % [item, item])
	var spawning = battle.spawn_consumable(data, pos, pos)
	if spawning is GDScriptFunctionState:
		yield(spawning, "completed")
	var drop = battle._consumables.back()
	drop.pickup(0)
	yield(get_tree(), "idle_frame")
	yield(get_tree(), "idle_frame")

func check_task4b_core(runtime, player, target, nearby, state: Dictionary) -> void:
	var saved_marks = state.marks.duplicate()
	var saved_practice = state.cultivation.proficiency.duplicate()
	var max_hp = player.max_stats.health
	var hp = player.current_stats.health
	var target_health = [target.current_stats.health, target.max_stats.health]
	var nearby_health = [nearby.current_stats.health, nearby.max_stats.health]
	var movement = player._current_movement
	var hitbox = Hitbox.new()
	var hit = TakeDamageArgs.new(0, hitbox)
	hit.armor_applied = false
	player.max_stats.health = 120
	var scene = runtime._scene
	var data = runtime._player_states[0]
	seed(581904)
	_check_task4b_laws(runtime, player, target, nearby, state, data, hit)
	_check_task4b_elements(runtime, player, target, nearby, state, data, hit)
	_check_task4b_craft(runtime, player, target, nearby, state, data, hit)
	for path in ["heaven", "time", "space", "luck", "rule", "human", "metal", "wood", "wind", "light", "dark", "qi", "sound", "star", "cloud", "dream", "bone", "blade", "shadow", "phantom", "moon", "transformation", "enslavement", "wisdom", "food", "theft"]:
		check(state.cultivation.proficiency[path] > saved_practice[path], "task4b_proficiency_" + path)
	_task4b_reset(runtime, player, target, nearby, state, "")
	state.marks = saved_marks
	state.cultivation.proficiency = saved_practice
	player.max_stats.health = max_hp
	player.current_stats.health = hp
	player._current_movement = movement
	target.current_stats.health = target_health[0]
	target.max_stats.health = target_health[1]
	nearby.current_stats.health = nearby_health[0]
	nearby.max_stats.health = nearby_health[1]
	check(scene == get_tree().current_scene and runtime._players.has(0), "task4b_fixture_keeps_wave_active")
	hitbox.free()


func _task4b_reset(runtime, player, target, nearby, state: Dictionary, path: String, marks: int = 100) -> void:
	for previous in state.marks:
		state.marks[previous] = 0
	if path != "":
		state.marks[path] = marks
	for source in runtime._temp_stats.get(0, {}).keys():
		for stat in runtime._temp_stats[0][source].keys():
			runtime.set_trait_temp_stat(0, source, stat, 0)
	runtime._periods.erase(0)
	var data = runtime._player_states[0]
	for section in [data.laws, data.elements, data.craft, data.practice_cooldowns]:
		section.clear()
	var queue = runtime._protection_queue.get(0, [])
	player._hit_protection -= queue.size()
	queue.clear()
	player.current_stats.health = player.max_stats.health
	player._current_movement = Vector2.ZERO
	player._invincibility_timer.stop()
	for enemy in [target, nearby]:
		enemy.max_stats.health = 2000
		_task4b_set_hp(runtime, enemy, 2000)
		enemy.decaying_bonus_speed = 0.0
		enemy.knockback_vector = Vector2.ZERO
	target.global_position = player.global_position + Vector2(78, 0)
	nearby.global_position = player.global_position + Vector2(0, 162)


func _task4b_set_hp(runtime, unit, value: int) -> void:
	unit.current_stats.health = value
	runtime._on_enemy_healed(unit)


func _task4b_take_hit(player, amount: int, attacker = null) -> void:
	var args = TakeDamageArgs.new(RunData.DUMMY_PLAYER_INDEX)
	args.dodgeable = false
	args.bypass_invincibility = true
	args.armor_applied = false
	args.from = attacker
	player.take_damage(amount, args)


func _task4b_dodge(player) -> void:
	var args = TakeDamageArgs.new(RunData.DUMMY_PLAYER_INDEX)
	player.emit_signal("took_damage", player, 0, Vector2.ZERO, false, true, false, false, args, HitType.NORMAL, false)


func _check_task4b_laws(runtime, player, target, nearby, state, data, hit) -> void:
	_task4b_reset(runtime, player, target, nearby, state, "heaven", 75)
	runtime.LAWS.tick(runtime, player, data, 6.5, 0.0)
	check(runtime.current_trait_stat(0, "heaven", Keys.stat_percent_damage_hash) == 10 and runtime.current_trait_stat(0, "heaven", Keys.stat_speed_hash) == 8, "task4b_heaven_25_wave_open")
	check(target.current_stats.health + nearby.current_stats.health <= 3918, "task4b_heaven_75_lightning")
	runtime.LAWS.tick(runtime, player, data, 0.0, 6.0)
	check(runtime.current_trait_stat(0, "heaven", Keys.stat_percent_damage_hash) == 0, "task4b_heaven_opening_expires")
	for row in [[500, 131], [1000, 193]]:
		_task4b_reset(runtime, player, target, nearby, state, "heaven", row[0])
		_task4b_set_hp(runtime, target, 4000)
		runtime.LAWS.tick(runtime, player, data, 6.5, 0.0)
		check(target.current_stats.health == 4000 - row[1], "task4b_long_line_damage_%d" % row[0])

	_task4b_reset(runtime, player, target, nearby, state, "time", 25)
	runtime.LAWS.tick(runtime, player, data, 8.0, 0.0)
	check(runtime.current_trait_stat(0, "time", Keys.stat_attack_speed_hash) == 15, "task4b_time_25_acceleration")
	state.marks.time = 100
	runtime.advance_period(0, "time_haste", 2.5, 5.5)
	runtime.period_due(0, "fixture", 4.0, 0.0)
	var water = get_parent().get_node("WaterArmorRuntime")
	var remaining = water.states[0].remaining
	water.states[0].remaining = 4.0
	runtime.LAWS.tick(runtime, player, data, 5.5, 0.0)
	check(is_equal_approx(runtime._periods[0].fixture, 3.0) and is_equal_approx(water.states[0].remaining, 3.0) and is_equal_approx(runtime._periods[0].time_haste, 5.5), "task4b_time_100_advances_periods")
	water.states[0].remaining = remaining
	runtime.LAWS.tick(runtime, player, data, 0.0, 3.0)
	check(target.current_stats.health == 1850 and target.decaying_bonus_speed < 0, "task4b_time_75_three_true_damage_ticks")
	_task4b_take_hit(player, 91)
	check(is_equal_approx(EntityService.enemy_time_factor, 0.55), "task4b_time_100_first_low_hp_stasis")
	EntityService.stop_enemy_time_slow()
	_task4b_take_hit(player, 1)
	check(is_equal_approx(EntityService.enemy_time_factor, 1.0), "task4b_time_100_once_per_wave")

	_task4b_reset(runtime, player, target, nearby, state, "space", 50)
	target.global_position = player.global_position + Vector2(230, 0)
	nearby.global_position = player.global_position + Vector2(260, 0)
	target.take_damage(100, hit)
	check(target.current_stats.health == 1882, "task4b_space_50_18_percent_beyond_220")
	state.marks.space = 75
	_task4b_dodge(player)
	check(runtime.current_trait_stat(0, "space", Keys.stat_dodge_hash) == 10 and runtime.current_trait_stat(0, "space", Keys.stat_speed_hash) == 15, "task4b_space_75_dodge_step")
	state.marks.space = 100
	for _i in range(60):
		var previous = nearby.current_stats.health
		target.take_damage(10, hit)
		if nearby.current_stats.health < previous:
			break
	check(nearby.current_stats.health == 1995, "task4b_space_100_half_damage_to_neighbor")

	_task4b_reset(runtime, player, target, nearby, state, "luck", 75)
	RunData.add_stat(Keys.stat_luck_hash, 200, 0)
	runtime.LAWS.tick(runtime, player, data, 0.0, 0.0)
	check(runtime.current_trait_stat(0, "luck", Keys.stat_crit_chance_hash) == 12, "task4b_luck_25_crit_cap")
	var gold = RunData.get_player_gold(0)
	for _i in range(900):
		runtime.LAWS.on_enemy_killed(runtime, 0, data)
	check(RunData.get_player_gold(0) == gold + 20 + RunData.current_wave, "task4b_luck_50_wave_gold_cap")
	var before = target.current_stats.health
	for _i in range(60):
		runtime.notify_trait_crit(0, target, 10)
		if target.current_stats.health < before:
			break
	check(target.current_stats.health < before and data.laws.get("luck_crit", 0.0) == 0.8, "task4b_luck_75_crit_burst")
	RunData.remove_stat(Keys.stat_luck_hash, 200, 0)

	_task4b_reset(runtime, player, target, nearby, state, "rule", 50)
	target.take_damage(100, hit)
	check(target.current_stats.health == 1880, "task4b_rule_50_high_hp_bonus")
	state.marks.rule = 100
	_task4b_set_hp(runtime, target, 1400)
	# Clear the earlier strike so the tenth non-derived hit starts from zero.
	data.laws.clear()
	for _i in range(9):
		target.take_damage(20, hit)
	var before_tenth = target.current_stats.health
	target.take_damage(20, hit)
	check(before_tenth - target.current_stats.health == 43, "task4b_rule_100_tenth_080_plus_fifth_035")
	_task4b_take_hit(player, 72)
	check(player.current_stats.health == 66, "task4b_rule_75_caps_nonlethal_loss_at_45_percent")
	runtime.set_trait_temp_stat(0, "human", Keys.stat_range_hash, 20)
	TempStats.add_stat(Keys.stat_range_hash, -10, 0)
	runtime.LAWS.tick(runtime, player, data, 0.0, 0.0)
	check(runtime.current_trait_stat(0, "rule", Keys.stat_range_hash) == 5, "task4b_rule_75_halves_temp_penalty_even_with_other_positive_source")
	TempStats.remove_stat(Keys.stat_range_hash, -10, 0)
	runtime.set_trait_temp_stat(0, "human", Keys.stat_range_hash, 0)

	_task4b_reset(runtime, player, target, nearby, state, "human")
	_task4b_take_hit(player, 83)
	runtime.LAWS.tick(runtime, player, data, 0.0, 0.0)
	check(runtime.current_trait_stat(0, "human", Keys.stat_attack_speed_hash) == 12, "task4b_human_25_low_hp")
	check(runtime.current_trait_stat(0, "human", Keys.stat_lifesteal_hash) == 8 and target.current_stats.health < 2000 and nearby.current_stats.health == 2000, "task4b_human_75_hurt_pulse")
	check(player.current_stats.health == 38 and runtime.current_trait_stat(0, "human", Keys.stat_dodge_hash) == 12, "task4b_human_100_defiance_and_safe_heal")



func _check_task4b_elements(runtime, player, target, nearby, state, data, hit) -> void:
	_task4b_reset(runtime, player, target, nearby, state, "metal")
	runtime.ELEMENTS.tick(runtime, player, data, 0.0, 0.81)
	check(runtime.current_trait_stat(0, "metal", Keys.stat_armor_hash) == 10 and runtime.current_trait_stat(0, "metal", Keys.stat_crit_chance_hash) == 6, "task4b_metal_75_stationary_and_100_armor")
	nearby.global_position = player.global_position + Vector2(0, 90)
	_task4b_take_hit(player, 20, target)
	check(target.current_stats.health < 2000 and nearby.current_stats.health < 2000, "task4b_metal_25_reflect_and_75_splash")
	check(player.current_stats.health == 103, "task4b_metal_100_refunds_three_hp")
	var before = target.current_stats.health
	target.take_damage(100, hit)
	check(before - target.current_stats.health == 125, "task4b_metal_100_main_hit_25_percent")
	state.marks.metal = 50
	var elite = _task4b_spawn_elite(runtime, target.global_position)
	before = elite.current_stats.health
	elite.take_damage(100, hit)
	check(before - elite.current_stats.health == 118, "task4b_metal_50_elite_18_percent")
	elite.global_position += Vector2(1000, 0)

	_task4b_reset(runtime, player, target, nearby, state, "wood")
	player.current_stats.health = 110
	runtime.ELEMENTS.tick(runtime, player, data, 5.0, 0.0)
	check(target.current_stats.health < 2000 and target.decaying_bonus_speed < 0.0 and nearby.current_stats.health == 2000, "task4b_wood_50_150px_bramble_wave")
	check(player.current_stats.health == 111 and not data.elements.has("wood_heal_bonus"), "task4b_wood_100_regen_excludes_wood_75")
	player.on_healing_effect(1)
	check(runtime.current_trait_stat(0, "wood", Keys.stat_percent_damage_hash) == 2, "task4b_wood_75_native_heal")
	var max_effect = RunData.get_player_effect(Keys.stat_max_hp_hash, 0)
	for _i in range(75):
		runtime._handle_fruit_picked_up(0, player, true)
	check(RunData.get_player_effect(Keys.stat_max_hp_hash, 0) == max_effect + 3 and runtime.current_trait_stat(0, "wood", Keys.stat_percent_damage_hash) == 24, "task4b_wood_75_full_hp_fruit_caps")
	RunData.remove_stat(Keys.stat_max_hp_hash, 3, 0)
	player.current_stats.health = 120
	_task4b_take_hit(player, 40)
	check(player.current_stats.health == 94 and runtime.current_trait_stat(0, "wood", Keys.stat_armor_hash) == 6, "task4b_wood_100_heavy_hit_refund")

	_task4b_reset(runtime, player, target, nearby, state, "wind")
	RunData.add_stat(Keys.stat_speed_hash, 100, 0)
	player._current_movement = Vector2.RIGHT
	runtime.ELEMENTS.tick(runtime, player, data, 1.1, 0.41)
	check(runtime.current_trait_stat(0, "wind", Keys.stat_attack_speed_hash) == 10, "task4b_wind_25_moving_attack_speed")
	check(runtime.current_trait_stat(0, "wind", Keys.stat_percent_damage_hash) == 28, "task4b_wind_75_speed_damage_cap")
	check(target.current_stats.health < 2000 and nearby.current_stats.health == 2000, "task4b_wind_100_aimed_blade")
	before = target.current_stats.health
	_task4b_dodge(player)
	check(target.current_stats.health < before and target.knockback_vector.length() > 0 and nearby.current_stats.health == 2000, "task4b_wind_50_dodge_gale")
	RunData.remove_stat(Keys.stat_speed_hash, 100, 0)

	_task4b_reset(runtime, player, target, nearby, state, "light", 25)
	runtime.ELEMENTS.tick(runtime, player, data, 5.0, 0.0)
	check(target.decaying_bonus_speed < 0.0 and target.current_stats.health == 2000, "task4b_light_25_aura_slows")
	state.marks.light = 50
	target.take_damage(100, hit)
	check(target.current_stats.health == 1885, "task4b_light_50_bonus_on_slowed_enemy")
	state.marks.light = 75
	nearby.global_position = player.global_position + Vector2(0, 210)
	runtime.ELEMENTS.tick(runtime, player, data, 5.0, 0.0)
	check(nearby.current_stats.health < 2000 and nearby.decaying_bonus_speed < -nearby.current_stats.speed * 0.75, "task4b_light_75_240px_blind")
	_task4b_reset(runtime, player, target, nearby, state, "light")
	player.current_stats.health = 100
	for _i in range(12):
		runtime.ELEMENTS.tick(runtime, player, data, 3.5, 0.0)
	check(player.current_stats.health == 110, "task4b_light_100_35_second_aura_heal_cap")

	_task4b_reset(runtime, player, target, nearby, state, "dark", 25)
	_task4b_set_hp(runtime, target, 750)
	target.take_damage(100, hit)
	check(target.current_stats.health == 628, "task4b_dark_25_execution_bonus")
	state.marks.dark = 75
	for _i in range(6):
		runtime.ELEMENTS.on_enemy_killed(runtime, player, data, nearby)
	_task4b_set_hp(runtime, target, 1100)
	target.take_damage(100, hit)
	check(target.current_stats.health == 880, "task4b_dark_75_consumes_six_kill_mark")
	state.marks.dark = 100
	runtime.ELEMENTS.tick(runtime, player, data, 0.0, 0.0)
	check(runtime.current_trait_stat(0, "dark", Keys.stat_crit_chance_hash) == 40, "task4b_dark_100_wave_opening_veil")
	runtime.ELEMENTS.tick(runtime, player, data, 0.0, 6.0)
	_task4b_dodge(player)
	check(runtime.current_trait_stat(0, "dark", Keys.stat_dodge_hash) == 15, "task4b_dark_100_dodge_refreshes_veil")

	_task4b_reset(runtime, player, target, nearby, state, "qi")
	var projectile = _task4b_projectile(runtime, player.global_position + Vector2(180, 0))
	runtime.ELEMENTS.tick(runtime, player, data, 4.0, 0.0)
	check(target.current_stats.health < 2000 and target.knockback_vector.length() > 0, "task4b_qi_25_damage_and_push")
	check(runtime.current_trait_stat(0, "qi", Keys.stat_armor_hash) == 12, "task4b_qi_50_ready_armor")
	check(runtime.current_trait_stat(0, "qi", Keys.stat_attack_speed_hash) >= 4, "task4b_qi_75_per_target_haste")
	check(runtime._scene.is_in_pool(projectile) and projectile.get_parent() == null, "task4b_qi_100_clears_215px_projectile")
	_task4b_take_hit(player, 5)
	check(runtime.current_trait_stat(0, "qi", Keys.stat_armor_hash) == 0, "task4b_qi_50_wall_enters_cooldown")

	_task4b_reset(runtime, player, target, nearby, state, "sound", 25)
	for _i in range(8):
		target.take_damage(1, hit)
	check(target.current_stats.health < 1992 and nearby.current_stats.health == 2000, "task4b_sound_25_eighth_hit")
	state.marks.sound = 75
	nearby.global_position = player.global_position + Vector2(160, 0)
	for _i in range(8):
		target.take_damage(1, hit)
	check(nearby.current_stats.health < 2000 and nearby.decaying_bonus_speed < 0.0, "task4b_sound_50_pierce_and_slow")
	check(runtime.current_trait_stat(0, "sound", Keys.stat_percent_damage_hash) == 12, "task4b_sound_75_war_song")
	state.marks.sound = 100
	nearby.global_position = player.global_position + Vector2(0, 270)
	before = nearby.current_stats.health
	for _i in range(8):
		target.take_damage(1, hit)
	check(nearby.current_stats.health < before, "task4b_sound_100_third_wave_285px")

	_task4b_reset(runtime, player, target, nearby, state, "star", 25)
	for extra in runtime.enemies_in_radius(player.global_position, 420.0):
		if extra != target and extra != nearby:
			extra.global_position = player.global_position + Vector2(1000, 0)
	runtime.ELEMENTS.tick(runtime, player, data, 3.5, 0.0)
	check((target.current_stats.health < 2000 or nearby.current_stats.health < 2000) and not (target.current_stats.health < 2000 and nearby.current_stats.health < 2000), "task4b_star_25_single_strike")
	state.marks.star = 75
	before = target.current_stats.health
	runtime.ELEMENTS.tick(runtime, player, data, 3.5, 0.0)
	check(target.current_stats.health < before and data.elements.star_marks.has(nearby.get_instance_id()), "task4b_star_75_targets_distinct_enemies")
	before = target.current_stats.health
	target.take_damage(10, hit)
	check(before - target.current_stats.health > 10, "task4b_star_50_mark_explodes_on_weapon_hit")
	runtime.ELEMENTS.on_enemy_killed(runtime, player, data, target)
	check(is_equal_approx(runtime._periods[0].star_beam, 2.5), "task4b_star_75_marked_kill_refunds_one_second")
	state.marks.star = 100
	before = target.current_stats.health
	runtime.ELEMENTS.tick(runtime, player, data, 9.0, 0.0)
	check(target.current_stats.health < before - 40 and nearby.current_stats.health < 2000, "task4b_star_100_starfall_area")
	
	_check_task4b_element_states(runtime, player, target, nearby, state, data, hit)
	elite.queue_free()


func _task4b_projectile(runtime, point: Vector2):
	var scene = load("res://projectiles/bullet_enemy/enemy_projectile.tscn")
	var id = scene.get_instance_id()
	var projectile = runtime._scene.get_node_from_pool(id, runtime._scene._enemy_projectiles)
	if projectile == null:
		projectile = scene.instance()
		runtime._scene.add_enemy_projectile(projectile)
		projectile.set_meta("pool_id", id)
	else:
		projectile.shoot()
	projectile.global_position = point
	return projectile


func _task4b_spawn_elite(runtime, point: Vector2):
	var scene = load("res://entities/units/enemies/bosses/boss.tscn")
	var elite = runtime._scene._entity_spawner.spawn_entity(scene, EntitySpawner.SpawnEntityArgs.new(point, EntityType.ENEMY))
	elite.is_elite = true
	elite.can_drop_loot = false
	elite._hurtbox.disable()
	elite.max_stats.health = 3000
	_task4b_set_hp(runtime, elite, 3000)
	# Damage tests use this elite only during the path that needed it.
	return elite



func _check_task4b_element_states(runtime, player, target, nearby, state, data, hit) -> void:
	_task4b_reset(runtime, player, target, nearby, state, "cloud")
	player._current_movement = Vector2.RIGHT
	runtime.ELEMENTS.tick(runtime, player, data, 3.0, 3.0)
	check(target.decaying_bonus_speed < 0.0 and nearby.decaying_bonus_speed == 0.0, "task4b_cloud_25_115px_trail")
	check(runtime.current_trait_stat(0, "cloud", Keys.stat_armor_hash) == 4, "task4b_cloud_50_armor")
	check(runtime.current_trait_stat(0, "cloud", Keys.stat_percent_damage_hash) == 12, "task4b_cloud_75_unhurt_buff")
	var projectile = _task4b_projectile(runtime, player.global_position + Vector2(180, 0))
	_task4b_take_hit(player, 50)
	check(player.current_stats.health == 74 and runtime.current_trait_stat(0, "cloud", Keys.stat_percent_damage_hash) == 0, "task4b_cloud_50_refund_and_75_buff_lost")
	check(runtime._scene.is_in_pool(projectile) and nearby.decaying_bonus_speed < 0.0, "task4b_cloud_100_185px_barrier_returns_projectile")
	_task4b_dodge(player)
	check(player.current_stats.health == 75, "task4b_cloud_50_dodge_safe_heal")

	_task4b_reset(runtime, player, target, nearby, state, "dream", 75)
	runtime.ELEMENTS.tick(runtime, player, data, 4.0, 0.0)
	check(target.decaying_bonus_speed < 0.0 and nearby.decaying_bonus_speed < 0.0, "task4b_dream_25_two_targets")
	target.take_damage(100, hit)
	check(target.current_stats.health == 1882, "task4b_dream_75_dream_pierce")

	_task4b_reset(runtime, player, target, nearby, state, "bone")
	player._current_movement = Vector2.RIGHT
	nearby.global_position = player.global_position + Vector2(-130, 0)
	for _i in range(75):
		runtime.ELEMENTS.on_enemy_killed(runtime, player, data, target)
	check(runtime.protection_count(0, "bone") == 4, "task4b_bone_100_four_layers")
	runtime.ELEMENTS.tick(runtime, player, data, 5.0, 0.0)
	check(target.current_stats.health < 2000 and nearby.current_stats.health < 2000, "task4b_bone_75_forward_and_backward_spears")
	check(runtime.current_trait_stat(0, "bone", Keys.stat_crit_chance_hash) == 10 and runtime.current_trait_stat(0, "bone", Keys.stat_lifesteal_hash) == 3, "task4b_bone_100_held_shield_stats")

	_task4b_reset(runtime, player, target, nearby, state, "blade", 25)
	target.take_damage(10, hit)
	check(runtime.current_trait_stat(0, "blade", Keys.stat_melee_damage_hash) == 1 and runtime.current_trait_stat(0, "blade", Keys.stat_attack_speed_hash) == 2, "task4b_blade_25_stack_stats")
	state.marks.blade = 50
	hit.hitbox.crit_chance = 1.0
	hit.hitbox.crit_damage = 1.0
	var before = target.current_stats.health
	target.take_damage(100, hit)
	check(before - target.current_stats.health == 125, "task4b_blade_50_crit_bonus")
	hit.hitbox.crit_chance = 0.0
	_task4b_reset(runtime, player, target, nearby, state, "blade", 75)
	nearby.global_position = player.global_position + Vector2(0, 90)
	for _i in range(6):
		target.take_damage(1, hit)
	check(target.current_stats.health < 1994 and nearby.current_stats.health == 2000, "task4b_blade_75_sixth_hit_front_cone")
	state.marks.blade = 100
	for _i in range(14):
		target.take_damage(1, hit)
	check(runtime.current_trait_stat(0, "blade", Keys.stat_melee_damage_hash) == 18, "task4b_blade_100_stack_cap")
	hit.hitbox.crit_chance = 1.0
	target.take_damage(1, hit)
	hit.hitbox.crit_chance = 0.0
	check(nearby.current_stats.health < 2000 and data.elements.blade_hits == 0, "task4b_blade_100_full_stack_crit_burst")
	runtime.ELEMENTS.tick(runtime, player, data, 3.6, 3.6)
	check(runtime.current_trait_stat(0, "blade", Keys.stat_melee_damage_hash) == 0, "task4b_blade_stack_expires")

	_task4b_reset(runtime, player, target, nearby, state, "shadow", 75)
	player._current_movement = Vector2.RIGHT
	target.global_position = player.global_position + Vector2(-40, 0)
	runtime.ELEMENTS.tick(runtime, player, data, 4.5, 0.0)
	check(target.current_stats.health < 2000 and target.decaying_bonus_speed < 0.0, "task4b_shadow_25_decoy_hit")
	before = target.current_stats.health
	target.take_damage(100, hit)
	check(before - target.current_stats.health == 120, "task4b_shadow_50_slowed_target_bonus")
	before = target.current_stats.health
	_task4b_dodge(player)
	check(target.current_stats.health < before, "task4b_shadow_75_dodge_strike")
	state.marks.shadow = 100
	runtime.ELEMENTS.tick(runtime, player, data, 0.0, 0.0)
	check(runtime.protection_count(0, "shadow") == 1, "task4b_shadow_100_entry_guard")
	target.global_position = player.global_position + Vector2(149, 0)
	nearby.global_position = player.global_position + Vector2(0, 151)
	before = target.current_stats.health
	_task4b_take_hit(player, 10)
	check(player.current_stats.health == 120 and runtime.protection_count(0, "shadow") == 0 and target.current_stats.health < before and nearby.current_stats.health == 2000, "task4b_shadow_100_consumption_150px")
	_task4b_take_hit(player, 61)
	runtime.ELEMENTS.tick(runtime, player, data, 0.0, 0.0)
	check(runtime.protection_count(0, "shadow") == 1, "task4b_shadow_100_refresh_at_half_hp")
	_task4b_take_hit(player, 1)
	runtime.ELEMENTS.tick(runtime, player, data, 18.0, 0.0)
	check(runtime.protection_count(0, "shadow") == 1, "task4b_shadow_100_18_second_refresh")
	_task4b_take_hit(player, 1)
	runtime.ELEMENTS.tick(runtime, player, data, 18.0, 0.0)
	check(runtime.protection_count(0, "shadow") == 0, "task4b_shadow_100_two_refresh_cap")

	_task4b_reset(runtime, player, target, nearby, state, "phantom")
	target.global_position = player.global_position + Vector2(24, 0)
	runtime.ELEMENTS.tick(runtime, player, data, 8.0, 0.0)
	check(runtime.current_trait_stat(0, "phantom", Keys.stat_dodge_hash) == 15, "task4b_phantom_25_phase")
	check(target.current_stats.health < 2000 and nearby.current_stats.health == 2000, "task4b_phantom_75_contact_pulse")
	runtime.ELEMENTS.tick(runtime, player, data, 0.0, 2.1)
	before = target.current_stats.health
	target.take_damage(100, hit)
	check(before - target.current_stats.health == 120, "task4b_phantom_50_pierces_after_phase")
	player.current_stats.health = 45
	for _i in range(30):
		if runtime.protection_count(0, "phantom") > 0:
			break
		runtime.ELEMENTS.tick(runtime, player, data, 12.0, 0.0)
	check(runtime.protection_count(0, "phantom") == 1, "task4b_phantom_100_guard_in_queue")
	_task4b_take_hit(player, 10)
	check(player.current_stats.health == 45 and runtime.protection_count(0, "phantom") == 0, "task4b_phantom_100_guard_consumed")

	_task4b_reset(runtime, player, target, nearby, state, "moon")
	runtime.ELEMENTS.tick(runtime, player, data, 0.0, 0.0)
	check(runtime.current_trait_stat(0, "moon", Keys.stat_speed_hash) == 10, "task4b_moon_25_new_moon")
	runtime.ELEMENTS.tick(runtime, player, data, 0.0, 4.0)
	check(runtime.current_trait_stat(0, "moon", Keys.stat_crit_chance_hash) == 8 and runtime.current_trait_stat(0, "moon", Keys.stat_speed_hash) == 0, "task4b_moon_25_half_moon")
	before = target.current_stats.health
	for _i in range(4):
		target.take_damage(1, hit)
	check(before - target.current_stats.health > 4, "task4b_moon_75_fourth_hit_crescent")
	runtime.ELEMENTS.tick(runtime, player, data, 0.0, 4.0)
	check(runtime.current_trait_stat(0, "moon", Keys.stat_percent_damage_hash) == 15 and nearby.current_stats.health < 2000, "task4b_moon_50_full_moon_pulse")
	check(runtime.fx._active.back().kind == "ring", "task4b_moon_100_unequipped_no_salvo")
	var moon_blade = load("res://mods-unpacked/Local-Starter/content/weapons/moon_blade_2.tres")
	var weapons = RunData.get_player_weapons_ref(0)
	weapons.append(moon_blade)
	runtime.ELEMENTS.tick(runtime, player, data, 0.0, 4.0)
	runtime.ELEMENTS.tick(runtime, player, data, 0.0, 8.0)
	var salvo = 0
	for i in range(4):
		if runtime.fx._active[-1 - i].kind == "crescent_slash":
			salvo += 1
	check(salvo == 4, "task4b_moon_100_equipped_moon_blade_four_crescents")
	weapons.pop_back()



func _check_task4b_craft(runtime, player, target, nearby, state, data, hit) -> void:
	_task4b_reset(runtime, player, target, nearby, state, "transformation", 75)
	runtime._process(0.0)
	check(runtime.current_trait_stat(0, "transformation", Keys.stat_armor_hash) == 8, "task4b_transformation_75_bear")
	runtime.CRAFT.tick(runtime, player, data, 0.0, 6.0)
	check(runtime.current_trait_stat(0, "transformation", Keys.stat_armor_hash) == 0 and runtime.current_trait_stat(0, "transformation", Keys.stat_attack_speed_hash) == 15, "task4b_transformation_75_leopard")
	runtime.CRAFT.tick(runtime, player, data, 0.0, 6.0)
	check(runtime.current_trait_stat(0, "transformation", Keys.stat_dodge_hash) == 10 and runtime.current_trait_stat(0, "transformation", Keys.stat_attack_speed_hash) == 0, "task4b_transformation_75_falcon")
	state.marks.transformation = 100
	RunData.add_stat(Keys.stat_melee_damage_hash, 100, 0)
	runtime.CRAFT.tick(runtime, player, data, 0.0, 0.0)
	check(runtime.current_trait_stat(0, "transformation", Keys.stat_armor_hash) == 8 and runtime.current_trait_stat(0, "transformation", Keys.stat_attack_speed_hash) == 15 and runtime.current_trait_stat(0, "transformation", Keys.stat_dodge_hash) == 10, "task4b_transformation_100_all_forms")
	var floor_amount = Utils.get_stat(Keys.stat_melee_damage_hash, 0) * 0.45
	for stat in [Keys.stat_ranged_damage_hash, Keys.stat_elemental_damage_hash]:
		var value = Utils.get_stat(stat, 0)
		check(value >= floor_amount and value < floor_amount + RunData.get_stat_gain(stat, 0), "task4b_transformation_100_45_percent_floor_" + str(stat))
	RunData.remove_stat(Keys.stat_melee_damage_hash, 100, 0)
	runtime.CRAFT.tick(runtime, player, data, 0.0, 0.0)
	check(Utils.get_stat(Keys.stat_ranged_damage_hash, 0) < floor_amount, "task4b_transformation_floor_adjusts_down")

	_task4b_reset(runtime, player, target, nearby, state, "enslavement", 25)
	runtime.CRAFT.tick(runtime, player, data, 0.7, 0.0)
	check(data.craft.slaves.size() == 1 and target.current_stats.health < 2000, "task4b_enslavement_25_bronze_soldier_charge")
	state.marks.enslavement = 50
	runtime.CRAFT.tick(runtime, player, data, 0.0, 0.0)
	check(runtime.current_trait_stat(0, "enslavement", Keys.stat_armor_hash) == 5, "task4b_enslavement_50_ally_armor")
	_task4b_take_hit(player, 50)
	check(player.current_stats.health == 76, "task4b_enslavement_50_12_percent_refund")
	state.marks.enslavement = 75
	runtime.CRAFT.tick(runtime, player, data, 0.0, 0.0)
	check(data.craft.slaves.size() == 3, "task4b_enslavement_75_three_soldiers")
	var scene = runtime._scene
	var spawner = scene._entity_spawner
	var garden = _task4b_structure(scene, "garden/garden", "garden/garden_stats")
	var turret = _task4b_structure(scene, "turret", "turret_stats")
	var healing = _task4b_structure(scene, "healing/healing_turret", "healing/healing_turret_stats")
	var ally_scene = load("res://entities/units/enemies/crash_zone/basic/chaser/chaser.tscn")
	var ally = spawner.spawn_entity(ally_scene, EntitySpawner.SpawnEntityArgs.new(player.global_position + Vector2(600, 0), EntityType.ENEMY))
	var charm = load("res://effect_behaviors/enemies/charm_enemy_effect_behavior.tscn").instance().init(ally)
	ally.effect_behaviors.add_child(charm)
	ally.set_charmed(0)
	var hp = player.current_stats.health
	hit.hitbox.from = turret
	for _i in range(60):
		target.take_damage(1, hit)
		if player.current_stats.health > hp:
			break
	check(player.current_stats.health == hp + 1, "task4b_enslavement_75_attacking_turret_hit_heals")
	target.take_damage(1, hit)
	check(player.current_stats.health == hp + 1, "task4b_enslavement_75_heal_throttled")
	data.craft.ally_heal = 0.0
	hp = player.current_stats.health
	hit.hitbox.from = ally
	var soul_hit = TakeDamageArgs.new(RunData.DUMMY_PLAYER_INDEX, hit.hitbox)
	soul_hit.armor_applied = false
	for _i in range(90):
		target.take_damage(1, soul_hit)
		if player.current_stats.health > hp:
			break
	check(player.current_stats.health == hp + 1, "task4b_enslavement_75_charmed_hit_uses_charm_owner")
	hit.hitbox.from = null
	var allied_projectile = _task4b_projectile(runtime, player.global_position)
	allied_projectile.set_from(ally)
	runtime.clear_enemy_projectiles(scene, player.global_position, 1.0)
	check(allied_projectile.get_parent() == scene._enemy_projectiles, "task4b_clear_projectiles_preserves_charmed_shots")
	allied_projectile.stop(true)
	state.marks.enslavement = 100
	runtime.CRAFT.tick(runtime, player, data, 10.0, 0.21)
	check(runtime.active_allies(0) == 2 and runtime.current_trait_stat(0, "enslavement", Keys.stat_percent_damage_hash) == 15, "task4b_enslavement_100_counts_soldiers_turret_and_soul_only")
	check(data.craft.slave_rage == 3.0, "task4b_enslavement_100_frenzy")
	for structure in [garden, turret, healing]:
		spawner.structures.erase(structure)
		structure.queue_free()
	charm.uncharm()
	ally.queue_free()

	_task4b_reset(runtime, player, target, nearby, state, "wisdom")
	data.craft.level = RunData.players_data[0].current_level - 1
	var gold = RunData.get_player_gold(0)
	runtime.CRAFT.tick(runtime, player, data, 0.0, 0.0)
	check(RunData.get_player_gold(0) == gold + 8 and target.current_stats.health < 2000 and nearby.current_stats.health < 2000, "task4b_wisdom_50_level_up_gold_and_pulse")
	runtime.period_due(0, "fixture", 10.0, 0.0)
	runtime.notify_trait_crit(0, target, 10)
	runtime.notify_trait_crit(0, target, 10)
	check(is_equal_approx(runtime._periods[0].fixture, 9.6), "task4b_wisdom_75_crit_advances_periods_once")
	_task4b_set_hp(runtime, target, 2000)
	runtime.CRAFT.tick(runtime, player, data, 4.0, 0.0)
	target.take_damage(100, hit)
	check(target.current_stats.health == 1875, "task4b_wisdom_100_foreseen_weakness")

	_task4b_reset(runtime, player, target, nearby, state, "theft", 25)
	var elite = _task4b_spawn_elite(runtime, target.global_position)
	gold = RunData.get_player_gold(0)
	for _i in range(90):
		elite.take_damage(1, hit)
		if RunData.get_player_gold(0) > gold:
			break
	check(RunData.get_player_gold(0) == gold + 1, "task4b_theft_25_steals_on_elite_hit")
	elite.queue_free()
	state.marks.theft = 75
	for _i in range(8):
		runtime.CRAFT.tick(runtime, player, data, 4.0, 0.0)
	check(runtime.current_trait_stat(0, "theft", Keys.stat_percent_damage_hash) == 24 and target.decaying_bonus_speed < 0.0, "task4b_theft_75_nearest_enemy_and_capped_damage")

	_task4b_reset(runtime, player, target, nearby, state, "food", 75)
	var saved_food = [state.food_kill_counter, state.food_wave_marks]
	state.food_kill_counter = 39
	state.food_wave_marks = 0
	var victim = runtime._scene._entity_spawner.spawn_entity(ally_scene, EntitySpawner.SpawnEntityArgs.new(player.global_position + Vector2(450, 0), EntityType.ENEMY))
	var death = Entity.DieArgs.new()
	death.enemy_killed_by_player = true
	death.killed_by_player_index = 0
	victim.can_drop_loot = false
	victim.die(death)
	check(state.food_wave_marks == 2 and state.food_kill_counter == 0, "task4b_food_75_live_kill_enqueues_marks")
	for _i in range(45):
		runtime.CRAFT.on_enemy_killed(runtime, 0)
	check(state.food_wave_marks == 4 and state.food_kill_counter == 0, "task4b_food_75_two_marks_every_40_kills_capped")
	state.food_kill_counter = saved_food[0]
	state.food_wave_marks = saved_food[1]


func _task4b_structure(scene, node_path: String, stats_path: String):
	var folder = "res://entities/structures/turret/"
	var unit = load(folder + node_path + ".tscn").instance()
	unit.player_index = 0
	unit.stats = load(folder + stats_path + ".tres")
	scene.add_entity(unit)
	unit.set_physics_process(false)
	scene._entity_spawner.structures.append(unit)
	return unit


func check_task5_shop_ui_and_localization() -> void:
	var localization = load("res://mods-unpacked/Local-Starter/systems/fang_yuan_localization.gd")
	var character_data = load("res://mods-unpacked/Local-Starter/content/characters/fang_yuan_character_data.gd")
	var shop = get_tree().current_scene
	check(shop is Shop, "task5_shop_scene_ready")
	if not (shop is Shop):
		return
	var controller = null
	var summary_node = null
	for child in get_parent().get_children():
		if child.has_method("_on_shop_opened"):
			controller = child
		if child.has_method("build_summary"):
			summary_node = child
	check(is_instance_valid(controller), "task5_controller_found")
	check(is_instance_valid(summary_node), "task5_summary_found")
	if not is_instance_valid(controller):
		return

	# 1. Shop wave settlement convergence and idempotency
	var state = STATE.get_state(0)
	var cult = state.cultivation
	cult.awakened = true
	cult.legacy = false
	for p in STATE.PATHS:
		state.marks[p] = 0
		cult.proficiency[p] = 0.0
	cult.main_path = "sword"
	cult.main_path_locked = true
	state.marks.sword = 10
	state.marks.refinement = 100
	state.marks.theft = 50
	state.marks.human = 50
	state.marks.dream = 100
	state.marks.heaven = 100
	state.marks.food = 100
	check(CULTIVATION.get_equipped_liquor_worm_rank(0) > 0, "shop_liquor_practice_fixture")
	state.food_wave_marks = 4
	state.food_kill_counter = 12
	cult.refinement.pending_combine_refund = 30
	cult.xiulian_current = 0.0
	cult.xiulian_target = 100.0
	cult.zuida_zhenyuan = 1000.0
	var base_free_rerolls = int(RunData.get_player_effect(Keys.free_rerolls_hash, 0)) - int(state.applied_effects.get("free_rerolls", 0))
	STATE._sync_attributes(0, state)
	STATE.sync_cultivation_stats(0, state)
	shop._initial_free_rerolls[0] = base_free_rerolls
	shop._free_rerolls[0] = base_free_rerolls
	var base_gold = 1000
	RunData.players_data[0].gold = base_gold
	var hp_before = RunData.get_stat(Keys.stat_max_hp_hash, 0)
	var sword_before = int(state.marks.sword)
	state.completed_wave = RunData.current_wave - 1

	controller._on_shop_opened(shop)

	# Expected gold: base 1000 + 30 pending_combine_refund + 12 human50 + 45 refinement100 interest (cap 45) = 1087
	check(RunData.get_player_gold(0) == base_gold + 30 + 12 + 45, "task5_shop_settlement_gold")
	check(int(cult.refinement.pending_combine_refund) == 0, "task5_pending_refund_cleared")
	check(int(state.food_wave_marks) == 0 and int(state.food_kill_counter) == 0, "task5_food_wave_marks_cleared")
	# Sword gained +4 (food 75 -> main_path) +2 (heaven 100 -> weakest nonzero path) +2 (dream 100 -> main_path) = +8
	check(int(state.marks.sword) == sword_before + 8, "task5_shop_settlement_marks")
	check(is_equal_approx(float(cult.proficiency.sword), 4.0) and is_equal_approx(float(cult.proficiency.refinement), 4.0), "task5_shop_settlement_warm_proficiency")
	check(is_equal_approx(float(cult.proficiency.food), 12.0), "shop_liquor_adds_eight_food_practice")
	check(is_equal_approx(float(cult.xiulian_current), 100.0 * 0.15 * 1.10), "task5_food_100_xiulian_boost")
	check(RunData.get_stat(Keys.stat_max_hp_hash, 0) >= hp_before + 1, "task5_human_50_max_hp")
	check(state.insight_offers.size() == 3 and not bool(state.insight_used_wave), "task5_insight_offers_refreshed")
	check(int(shop._free_rerolls[0]) == base_free_rerolls + 2 and int(shop._initial_free_rerolls[0]) == base_free_rerolls + 2, "task5_free_rerolls_synced")

	# Idempotency on reload / re-entry of same wave
	var gold_after = RunData.get_player_gold(0)
	var sword_after = int(state.marks.sword)
	var prof_after = float(cult.proficiency.sword)
	var food_prof_after = float(cult.proficiency.food)
	var hp_after = RunData.get_stat(Keys.stat_max_hp_hash, 0)
	var rerolls_after = int(shop._free_rerolls[0])
	controller._on_shop_opened(shop)
	check(RunData.get_player_gold(0) == gold_after and int(state.marks.sword) == sword_after and is_equal_approx(float(cult.proficiency.sword), prof_after) and RunData.get_stat(Keys.stat_max_hp_hash, 0) == hp_after and int(shop._free_rerolls[0]) == rerolls_after, "task5_shop_settlement_idempotent")
	check(is_equal_approx(float(cult.proficiency.food), food_prof_after), "shop_liquor_practice_applies_once")

	# 2. Grouped grid UI, main path lock, discount display, and insight offer
	var entry = shop.get_node_or_null("ApertureCultivationShopEntry")
	check(is_instance_valid(entry), "task5_shop_entry_present")
	if is_instance_valid(entry):
		entry._open()
		check(entry.get_dao_grid_buttons().size() == 38, "task5_ui_38_grid_buttons")
		check(entry._dao_group_headers.size() == 4, "task5_ui_4_group_headers")
		check(is_instance_valid(entry._marks_milestones_label), "task5_ui_preserves_milestones_label")
		entry.select_dao_path("rule")
		var locked = entry.toggle_main_path_lock("rule")
		check(locked and cult.main_path == "rule" and bool(cult.main_path_locked), "task5_ui_lock_main_path")
		var unlocked = entry.toggle_main_path_lock("rule")
		check(not unlocked and not bool(cult.main_path_locked), "task5_ui_unlock_main_path")
		check(entry._dao_engrave_button.text.find("13") >= 0, "task5_ui_engrave_discount_65pct")
		check(entry._dao_converge_button.text.find("16") >= 0, "task5_ui_converge_discount_65pct")
		state.insight_offers = ["space", "star", "cloud"]
		state.insight_used_wave = false
		state.marks.space = 0
		cult.proficiency.space = 0.0
		cult.refinement.materials.mortal = 5
		entry._refresh()
		var offer_res = entry.perform_insight_offer(0)
		check(offer_res.success and offer_res.path == "space" and int(offer_res.gained) == 20 and int(state.marks.space) == 20 and is_equal_approx(float(cult.proficiency.space), 31.0), "task5_ui_first_insight_offer")
		entry._close()

	# 3. Character data folding, run summary, and bilingual coverage
	var dao_text = PoolStringArray(character_data.dao_lines(state, true, 0)).join("\n")
	var prof_text = PoolStringArray(character_data.proficiency_lines(cult, true)).join("\n")
	check(dao_text.find("其余") >= 0 or dao_text.find("Other") >= 0, "task5_dao_lines_folded")
	check(prof_text.find("其余") >= 0 or prof_text.find("Other") >= 0, "task5_proficiency_lines_folded")
	if is_instance_valid(summary_node):
		var summary_text = summary_node.build_summary()
		check(summary_text.length() > 40 and summary_text.find("×") >= 0, "task5_run_summary_built")

	for path_id in STATE.PATHS:
		var zh = localization.path_name(path_id, false)
		var en = localization.path_name(path_id, true)
		check(zh != "" and zh != path_id and en != "" and en != path_id, "task5_bilingual_path_" + path_id)
	for group_id in STATE.PATH_CATALOG.GROUP_ORDER:
		var gzh = localization.group_name(group_id, false)
		var gen = localization.group_name(group_id, true)
		check(gzh != "" and gzh != group_id and gen != "" and gen != group_id, "task5_bilingual_group_" + group_id)


func check_shop_discount_updates_current_stock() -> void:
	var shop = get_tree().current_scene
	var entry = shop.get_node_or_null("ApertureCultivationShopEntry")
	check(shop is Shop and is_instance_valid(entry), "shop_discount_fixture")
	if not (shop is Shop and is_instance_valid(entry)):
		return
	var state = STATE.get_state(0)
	state.marks.refinement = 24
	STATE._sync_attributes(0, state)
	var stock = shop._get_shop_items_container(0)
	stock.reload_shop_items()
	var shop_item = stock.get_shop_item_node(0)
	var previous_price = shop_item.value
	var item = shop_item.item_data
	var offer_wave = shop_item.wave_value
	RunData.add_gold(1000, 0)
	state.cultivation.refinement.dao_engrave_wave = false
	REFINEMENT.add_materials(state.cultivation.refinement, {"mortal": 5})
	var operation = entry.perform_engrave_dao_marks("refinement")
	var expected = ItemService.get_value(offer_wave, item.value, 0, true, item is WeaponData, item.my_id_hash) + shop_item._get_meca_weapon_markup()
	check(operation.success and expected < previous_price and shop_item.value == expected, "shop_discount_reprices_current_stock")
	check(shop_item.item_data == item and shop_item.wave_value == offer_wave, "shop_discount_preserves_offers")
	state.cultivation.refinement.dao_converge_wave = false
	var convergence = entry.perform_converge_dao_marks("refinement", "sword")
	check(convergence.success and shop_item.value == previous_price, "shop_discount_reprices_after_losing_threshold")


func check_coop_shop_settlement() -> void:
	var fang = RunData.get_player_character(0)
	var moon = load("res://mods-unpacked/Local-Starter/content/weapons/moon_blade_1.tres")
	RunData.set_player_count(3)
	RunData.add_character(fang, 1)
	RunData.add_character(load("res://items/characters/well_rounded/well_rounded_data.tres"), 2)
	RunData.add_weapon(moon, 1)
	RunData.add_weapon(moon, 2)
	RunData.set_coop_run(true)
	CoopService.clear_coop_players()
	CoopService._add_player(CoopService.GAMEPAD_REMAPPED_DEVICE_ID, CoopService.PlayerType.GAMEPAD_XBOX)
	CoopService._add_player(1, CoopService.PlayerType.GAMEPAD_XBOX)
	CoopService._add_player(2, CoopService.PlayerType.GAMEPAD_XBOX)
	var previous_wave = RunData.current_wave - 1
	var wallets = []
	for index in range(3):
		wallets.append(RunData.get_player_gold(index))
		if index == 2:
			continue
		var state = STATE.get_state(index)
		state.completed_wave = previous_wave
		state.insight_offers = []
		for path in STATE.PATHS:
			state.marks[path] = 0
		state.marks.sword = 10
		state.marks.food = 1
		state.cultivation.awakened = true
		state.cultivation.legacy = false
		state.cultivation.proficiency.sword = 0.0
		state.cultivation.proficiency.food = CULTIVATION.get_proficiency_cap(state.cultivation) - 5.0 if index == 0 else 0.0
		state.cultivation.refinement.pending_combine_refund = (index + 1) * 15
		STATE._sync_attributes(index, state)

	get_tree().change_scene(RunData.get_shop_scene_path())
	yield(get_tree().create_timer(0.6), "timeout")
	var shop = get_tree().current_scene
	check(shop is CoopShop, "coop_shop_fixture")
	if not shop is CoopShop:
		return
	for index in range(2):
		var state = STATE.get_state(index)
		check(state.completed_wave == RunData.current_wave and state.insight_offers.size() == 3 and is_equal_approx(float(state.cultivation.proficiency.sword), 4.0), "coop_shop_settles_player_%d" % index)
		check(RunData.get_player_gold(index) == wallets[index] + (index + 1) * 15 and state.cultivation.refinement.pending_combine_refund == 0, "coop_shop_refunds_player_%d" % index)
		var expected_food = CULTIVATION.get_proficiency_cap(state.cultivation) if index == 0 else 4.0
		check(is_equal_approx(float(state.cultivation.proficiency.food), expected_food), "coop_shop_liquor_practice_for_player_%d" % index)
		var entry_name = "ApertureCultivationShopEntry" if index == 0 else "ApertureCultivationShopEntry2"
		var entry = shop.get_node_or_null(entry_name)
		var has_button = is_instance_valid(entry) and is_instance_valid(entry.button) and shop._get_coop_player_container(index).is_a_parent_of(entry.button)
		check(has_button, "coop_shop_entry_for_player_%d" % index)
		if has_button:
			FocusEmulatorSignal.emit(entry.button, "pressed", 1 - index)
			check(not is_instance_valid(entry.dialog), "coop_shop_ignores_other_player_%d" % index)
			var emulator = Utils.get_focus_emulator(index, shop)
			var reroll = shop._get_reroll_button(index)
			emulator.focused_control = reroll
			send_coop_shop_action(index, "ui_right", true)
			yield(get_tree().create_timer(0.05), "timeout")
			var focused = emulator.focused_control == entry.button
			send_coop_shop_action(index, "ui_right", false)
			check(focused, "coop_shop_pad_focus_for_player_%d" % index)
			if not focused:
				emulator.focused_control = entry.button
			send_coop_shop_action(index, "ui_accept", true)
			yield(get_tree().create_timer(0.05), "timeout")
			send_coop_shop_action(index, "ui_accept", false)
			check(is_instance_valid(entry.dialog) and entry.player_index == index, "coop_shop_opens_panel_for_player_%d" % index)
			if is_instance_valid(entry.dialog):
				send_coop_shop_action(1 - index, "rtrigger", true)
				yield(get_tree().create_timer(0.05), "timeout")
				send_coop_shop_action(1 - index, "rtrigger", false)
				check(entry._tabs.current_tab == 0, "coop_shop_ignores_other_player_tabs_%d" % index)
				send_coop_shop_action(index, "rtrigger", true)
				yield(get_tree().create_timer(0.05), "timeout")
				send_coop_shop_action(index, "rtrigger", false)
				check(entry._tabs.current_tab == 1, "coop_shop_pad_tabs_for_player_%d" % index)
				send_coop_shop_action(index, "ui_accept", true)
				yield(get_tree().create_timer(0.05), "timeout")
				send_coop_shop_action(index, "ui_accept", false)
				yield(get_tree().create_timer(0.05), "timeout")
				check(not is_instance_valid(entry.dialog), "coop_shop_pad_closes_panel_for_player_%d" % index)
				check(emulator.is_processing_input() and emulator.focused_control == entry.button, "coop_shop_restores_pad_focus_for_player_%d" % index)
				entry._close()

	check(STATE.get_state(2).empty() and RunData.get_player_gold(2) == wallets[2] and not shop.has_node("ApertureCultivationShopEntry3"), "coop_shop_leaves_vanilla_player_untouched")
	RunData.continue_current_run_in_shop()
	get_tree().change_scene(RunData.get_shop_scene_path())
	yield(get_tree().create_timer(0.6), "timeout")
	for index in range(2):
		var state = STATE.get_state(index)
		check(RunData.get_player_gold(index) == wallets[index] + (index + 1) * 15 and is_equal_approx(float(state.cultivation.proficiency.sword), 4.0), "coop_shop_reentry_does_not_pay_twice_%d" % index)


func send_coop_shop_action(player_index: int, action: String, pressed: bool) -> void:
	var event = InputEventAction.new()
	event.action = "%s_%d" % [action, CoopService.get_remapped_player_device(player_index)]
	event.pressed = pressed
	Input.parse_input_event(event)


func check_adventure_gu() -> void:
	var root = "res://mods-unpacked/Local-Starter/"
	var catalog = load(root + "systems/gu_master/catalog.gd")
	var leaf = null
	var items = []
	var equipment = []
	var paths = ["soul", "shadow", "flame", "wood", "blood", "metal", "strength"]
	var locale = TranslationServer.get_locale()
	TranslationServer.set_locale("zh")
	for tier in range(4):
		var path = root + "paths/wood/weapon_%d.tres" % (tier + 1)
		var weapon = load(path) if ResourceLoader.exists(path) else null
		var registered = weapon != null and weapon.weapon_id == "weapon_ri_flying_leaf_gu" and catalog.get_weapon_path(weapon.weapon_id) == "wood"
		check(registered and ItemService._tiers_data[tier][ItemService.TierData.WEAPONS].has(weapon), "adventure_leaf_shop_quality_%d" % (tier + 1))
		check(weapon != null and weapon.get_effects_text(0).find("来源：《我的蛊界冒险物语》") != -1, "adventure_leaf_credit_%d" % (tier + 1))
		if weapon != null:
			equipment.append(weapon)
		if tier == 0:
			leaf = weapon
		elif weapon != null:
			check(weapon.previous_upgrade != null and weapon.previous_upgrade.upgrades_into == weapon, "adventure_leaf_upgrade_chain_%d" % (tier + 1))
	for key in ["soul_lamp", "shadow_orb", "flame_armor", "wood_armor", "blood_strength", "iron_skin", "snake_strength"]:
		var path = root + "paths/adventure_gu/" + key + ".tres"
		var item = load(path) if ResourceLoader.exists(path) else null
		var registered = item != null and catalog.get_item_path(item.my_id) == paths[items.size()]
		check(registered and ItemService._tiers_data[item.tier][ItemService.TierData.ITEMS].has(item) and item.max_nb == 1, "adventure_shop_" + key)
		check(item != null and item.get_effects_text(0).find("来源：《我的蛊界冒险物语》") != -1, "adventure_credit_" + key)
		if item != null:
			equipment.append(item)
		items.append(item)
	TranslationServer.set_locale("en")
	for data in equipment:
		check(data.get_effects_text(0).find("Source: 《我的蛊界冒险物语》") != -1, "adventure_english_credit_" + data.my_id)
	TranslationServer.set_locale(locale)
	var runtime = get_parent().get_node_or_null("AdventureGuRuntime")
	check(runtime != null, "adventure_support_runtime_registered")
	if leaf == null or items.has(null) or runtime == null:
		yield(get_tree(), "idle_frame")
		return

	RunData.reset(false)
	RunData.set_coop_run(false)
	RunData.set_player_count(1, true)
	RunData.new_run(false)
	RunData.add_character(load(root + "content/characters/fang_yuan.tres"), 0)
	RunData.add_weapon(leaf, 0)
	var armor_before = Utils.get_stat(Keys.stat_armor_hash, 0)
	var speed_before = Utils.get_stat(Keys.stat_speed_hash, 0)
	for index in range(3):
		RunData.add_item(items[index], 0)
	check(Utils.get_stat(Keys.stat_armor_hash, 0) == armor_before + 5 and Utils.get_stat(Keys.stat_speed_hash, 0) == speed_before - 8, "adventure_flame_armor_equip_stats")
	var hp_before = Utils.get_stat(Keys.stat_max_hp_hash, 0)
	RunData.add_item(items[3], 0)
	check(Utils.get_stat(Keys.stat_armor_hash, 0) == armor_before + 10 and Utils.get_stat(Keys.stat_speed_hash, 0) == speed_before - 18 and Utils.get_stat(Keys.stat_max_hp_hash, 0) == hp_before + 8, "adventure_wood_armor_equip_stats")
	var damage_before = Utils.get_stat(Keys.stat_percent_damage_hash, 0)
	RunData.add_item(items[4], 0)
	check(Utils.get_stat(Keys.stat_percent_damage_hash, 0) == damage_before + 18 and Utils.get_stat(Keys.stat_max_hp_hash, 0) == hp_before + 3, "adventure_blood_strength_equip_stats")
	RunData.add_item(items[5], 0)
	check(Utils.get_stat(Keys.stat_armor_hash, 0) == armor_before + 20 and Utils.get_stat(Keys.stat_speed_hash, 0) == speed_before - 36, "adventure_iron_skin_equip_stats")
	var attack_speed_before = Utils.get_stat(Keys.stat_attack_speed_hash, 0)
	RunData.add_item(items[6], 0)
	check(Utils.get_stat(Keys.stat_speed_hash, 0) == speed_before - 26 and Utils.get_stat(Keys.stat_attack_speed_hash, 0) == attack_speed_before + 14, "adventure_snake_strength_equip_stats")
	STATE.get_state(0).cultivation.legacy = true
	RunData.current_wave = 1
	get_tree().paused = false
	check(get_tree().change_scene("res://main.tscn") == OK, "adventure_enter_battle")
	yield(get_tree().create_timer(0.8), "timeout")
	var battle = get_tree().current_scene
	check(battle is Main and not battle._players.empty(), "adventure_battle_fixture")
	if not battle is Main or battle._players.empty():
		return
	var player = battle._players[0]
	var target = setup_adventure_enemy(battle, player.global_position + Vector2(210, 0))
	target.connect("took_damage", self, "observe_adventure_enemy_hit")
	var ally = setup_adventure_enemy(battle, player.global_position + Vector2(65, 30))
	var charm = load("res://effect_behaviors/enemies/charm_enemy_effect_behavior.tscn").instance().init(ally)
	ally.effect_behaviors.add_child(charm)
	ally.set_charmed(0)
	ally.current_stats.health = 10
	check(ally._is_charmed and ally.get_charmed_by_player_index() == 0, "adventure_owned_soul_fixture")
	var hit = TakeDamageArgs.new(RunData.DUMMY_PLAYER_INDEX, null)
	hit.from = target
	hit.armor_applied = false
	hit.dodgeable = false
	hit.bypass_invincibility = true
	var health_before = player.current_stats.health
	player.take_damage(2, hit)
	check(player.current_stats.health < health_before and target._is_burning, "adventure_flame_armor_burns_attacker")

	var volley = null
	var had_three_leaves = false
	var did_hover = false
	var did_return = false
	for _step in range(40):
		yield(get_tree().create_timer(0.10), "timeout")
		for child in battle.get_children():
			if child.has_meta("ri_flying_leaf_volley"):
				if not is_instance_valid(volley):
					volley = child
				had_three_leaves = had_three_leaves or child.leaves.size() == 3
				did_hover = did_hover or child.phase == 1
				did_return = did_return or child.phase == 2
		if had_three_leaves and did_hover and did_return and _adventure_leaf_return_hits > 0 and _adventure_flame_ticks > 0:
			break
	check(had_three_leaves, "adventure_leaf_autocasts_three")
	check(did_hover and did_return, "adventure_leaf_hovers_then_returns")
	check(_adventure_leaf_hits > 0, "adventure_leaf_hits_live_enemy")
	check(_adventure_leaf_return_hits > 0, "adventure_leaf_hits_on_return")
	check(_adventure_shadow_hits > 0, "adventure_shadow_hits_live_enemy")
	check(_adventure_flame_ticks > 0, "adventure_flame_armor_burn_damage_owned_by_player")
	check(ally.current_stats.health > 10 and ally.current_stats.health <= ally.max_stats.health, "adventure_soul_lamp_heals_owned_ally")
	var orb1 = player.get_node_or_null("AdventureShadowOrb1")
	var orb2 = player.get_node_or_null("AdventureShadowOrb2")
	check(orb1 != null and orb2 != null and orb1.global_position.distance_to(orb2.global_position) > 10.0, "adventure_shadow_two_distinct_orbs")
	check(player.get_node_or_null("item_ri_wood_armor_gu_orbit") is Sprite, "adventure_wood_armor_orbit")
	check(player.get_node_or_null("item_ri_blood_strength_gu_orbit") is Sprite, "adventure_blood_strength_orbit")
	check(player.get_node_or_null("item_ri_iron_skin_gu_orbit") is Sprite, "adventure_iron_skin_orbit")
	check(player.get_node_or_null("item_ri_snake_strength_gu_orbit") is Sprite, "adventure_snake_strength_orbit")
	var old_battle = weakref(battle)
	get_tree().change_scene(RunData.get_shop_scene_path())
	yield(get_tree().create_timer(0.6), "timeout")
	check(old_battle.get_ref() == null and not is_instance_valid(orb1) and not is_instance_valid(orb2) and not is_instance_valid(volley), "adventure_battle_objects_cleanup")
	check(get_tree().current_scene is Shop, "adventure_shop_saves_equipment")
	if get_tree().current_scene is Shop:
		RunData.continue_current_run_in_shop()
		var saved_weapons = RunData.get_player_weapons_ref(0)
		check(saved_weapons.size() == 1 and saved_weapons[0].weapon_id == leaf.weapon_id and saved_weapons[0].scene == leaf.scene, "adventure_leaf_restores_from_shop_save")
		for item in items:
			check(RunData.get_nb_item(item.my_id_hash, 0) == 1, "adventure_item_restores_" + item.my_id)


func setup_adventure_enemy(battle: Main, at: Vector2):
	var scene = load("res://entities/units/enemies/crash_zone/basic/chaser/chaser.tscn")
	var enemy = battle._entity_spawner.spawn_entity(scene, EntitySpawner.SpawnEntityArgs.new(at, EntityType.ENEMY))
	enemy.can_drop_loot = false
	enemy.set_physics_process(false)
	enemy.max_stats.health = 1000
	enemy.current_stats.health = 1000
	return enemy


func observe_adventure_enemy_hit(enemy, damage, _direction, _crit, _dodged, _protected, _armor, args, _hit_type, _one_shot) -> void:
	if damage <= 0 or args.from_player_index != 0:
		return
	if args.is_burning:
		_adventure_flame_ticks += 1
	elif is_instance_valid(args.from) and args.from is Weapon and args.from.weapon_id == "weapon_ri_flying_leaf_gu":
		_adventure_leaf_hits += 1
		for volley in get_tree().current_scene.get_children():
			if not volley.has_meta("ri_flying_leaf_volley") or volley.phase != volley.RETURNING or volley.weapon != args.from:
				continue
			for leaf in volley.leaves:
				if is_equal_approx(leaf.hits.get(enemy.get_instance_id(), 0.0), volley.age + volley.REHIT_TIME):
					_adventure_leaf_return_hits += 1
					return
	elif args.from == null and args.hitbox == null:
		_adventure_shadow_hits += 1


func check_adventure_cold_and_earth_blade() -> void:
	var root = "res://mods-unpacked/Local-Starter/"
	var catalog = load(root + "systems/gu_master/catalog.gd")
	var cold_path = root + "paths/ice/cold_marrow.tres"
	var cold = load(cold_path) if ResourceLoader.exists(cold_path) else null
	var blades = []
	var locale = TranslationServer.get_locale()
	TranslationServer.set_locale("zh")
	check(cold != null and cold.max_nb == 1 and catalog.get_item_path(cold.my_id) == "ice" and ItemService._tiers_data[cold.tier][ItemService.TierData.ITEMS].has(cold), "adventure2_cold_shop")
	check(cold != null and cold.get_effects_text(0).find("来源：《我的蛊界冒险物语》") >= 0, "adventure2_cold_credit_zh")
	for tier in range(4):
		var path = root + "paths/strength/earth_blade_%d.tres" % (tier + 1)
		var blade = load(path) if ResourceLoader.exists(path) else null
		check(blade != null and catalog.get_weapon_path(blade.weapon_id) == "strength" and ItemService._tiers_data[tier][ItemService.TierData.WEAPONS].has(blade), "adventure2_blade_shop_%d" % (tier + 1))
		check(blade != null and blade.get_effects_text(0).find("来源：《我的蛊界冒险物语》") >= 0, "adventure2_blade_credit_zh_%d" % (tier + 1))
		if tier > 0:
			var previous = blades[tier - 1]
			check(previous != null and blade != null and previous.upgrades_into == blade and blade.previous_upgrade == previous, "adventure2_blade_upgrade_%d" % (tier + 1))
		blades.append(blade)
	TranslationServer.set_locale("en")
	for data in [cold] + blades:
		check(data != null and data.get_effects_text(0).find("Source: 《我的蛊界冒险物语》") >= 0, "adventure2_credit_en_" + (data.my_id if data != null else "missing"))
	TranslationServer.set_locale(locale)
	if cold == null or blades.has(null):
		yield(get_tree(), "idle_frame")
		return

	RunData.reset(false)
	RunData.set_coop_run(false)
	RunData.set_player_count(1, true)
	RunData.new_run(false)
	RunData.add_character(load(root + "content/characters/fang_yuan.tres"), 0)
	var armor = Utils.get_stat(Keys.stat_armor_hash, 0)
	RunData.add_item(cold, 0)
	RunData.add_weapon(blades[0], 0)
	check(Utils.get_stat(Keys.stat_armor_hash, 0) == armor + 3, "adventure2_cold_armor")
	STATE.get_state(0).cultivation.legacy = true
	RunData.current_wave = 1
	get_tree().paused = false
	check(get_tree().change_scene("res://main.tscn") == OK, "adventure2_enter_battle")
	yield(get_tree().create_timer(0.7), "timeout")
	var battle = get_tree().current_scene
	check(battle is Main and not battle._players.empty(), "adventure2_battle_fixture")
	if not battle is Main or battle._players.empty():
		return
	battle._entity_spawner.set_physics_process(false)
	var player = battle._players[0]
	var weapon = player.current_weapons[0]
	weapon._hitbox.crit_chance = 0.0
	var front = setup_adventure_enemy(battle, player.global_position + Vector2(120, 0))
	var side = setup_adventure_enemy(battle, player.global_position + Vector2(150, 90))
	var back = setup_adventure_enemy(battle, player.global_position + Vector2(-158, 0))
	for enemy in [front, side, back]:
		enemy.connect("took_damage", self, "observe_earth_blade_hit")
	var blade_preview = false
	var source = cold.my_id_hash
	for _i in range(16):
		yield(get_tree().create_timer(0.05), "timeout")
		for child in battle.get_children():
			if child.has_meta("ri_earth_blade_windup") and _earth_blade_damage.empty():
				blade_preview = true
		if front.has_percent_damage_taken_from(source) and blade_preview:
			break
	check(blade_preview, "adventure2_blade_warns_before_hit")
	check(front._prevent_contact_damage and front.sleeping and front.has_percent_damage_taken_from(source), "adventure2_cold_roots_normal_target")
	check(front.get_damage_value(20, 0, false).value == 30 and back.get_damage_value(20, 0, false).value == 20, "adventure2_cold_amplifies_only_the_hit_target")
	for _i in range(40):
		if _earth_blade_damage.get(side.get_instance_id(), []).size() >= 3 and not front.has_percent_damage_taken_from(source):
			break
		yield(get_tree().create_timer(0.10), "timeout")
	var sweep = _earth_blade_damage.get(side.get_instance_id(), [])
	check(sweep.size() >= 3 and _earth_blade_damage.get(front.get_instance_id(), []).size() >= 3 and not _earth_blade_damage.has(back.get_instance_id()), "adventure2_blade_hits_only_forward_half")
	check(sweep.size() >= 3 and sweep[1] == sweep[0] and sweep[2] == int(round(sweep[0] * 1.5)), "adventure2_blade_third_hit_combines_blades")
	check(not front._prevent_contact_damage and not front.has_percent_damage_taken_from(source) and front.get_damage_value(20, 0, false).value == 20, "adventure2_cold_expires")

	for enemy in [front, side, back]:
		enemy._prevent_targeting = true
	var elite_scene = load("res://entities/units/enemies/crash_zone/elites/rhino/rhino.tscn")
	var elite = battle._entity_spawner.spawn_entity(elite_scene, EntitySpawner.SpawnEntityArgs.new(player.global_position + Vector2(410, 0), EntityType.BOSS))
	elite.set_physics_process(false)
	for _i in range(80):
		if elite.has_percent_damage_taken_from(source):
			break
		yield(get_tree().create_timer(0.10), "timeout")
	check(elite.has_percent_damage_taken_from(source) and elite.decaying_bonus_speed < 0 and not elite._prevent_contact_damage, "adventure2_cold_slows_elite_on_next_cast")

	get_tree().change_scene(RunData.get_shop_scene_path())
	yield(get_tree().create_timer(0.6), "timeout")
	check(get_tree().current_scene is Shop, "adventure2_shop_saves")
	if get_tree().current_scene is Shop:
		RunData.continue_current_run_in_shop()
		var saved = RunData.get_player_weapons_ref(0)
		check(saved.size() == 1 and saved[0].scene == blades[0].scene and RunData.get_nb_item(source, 0) == 1, "adventure2_equipment_restores")


func observe_earth_blade_hit(enemy, damage, _direction, _crit, _dodged, _protected, _armor, args, _hit_type, _one_shot) -> void:
	if damage <= 0 or not is_instance_valid(args.from) or not args.from is Weapon or args.from.weapon_id != "weapon_ri_earth_blade_gu":
		return
	var id = enemy.get_instance_id()
	if not _earth_blade_damage.has(id):
		_earth_blade_damage[id] = []
	_earth_blade_damage[id].append(damage)


