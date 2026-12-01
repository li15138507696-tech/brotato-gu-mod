extends Node

const ROOT = "res://mods-unpacked/Local-Starter/"
const STATE = preload("res://mods-unpacked/Local-Starter/systems/fang_yuan_state.gd")
const CULTIVATION = preload("res://mods-unpacked/Local-Starter/systems/cultivation/state.gd")
const REFINEMENT = preload("res://mods-unpacked/Local-Starter/systems/cultivation/refinement.gd")
const CHARACTER_DATA = preload("res://mods-unpacked/Local-Starter/content/characters/fang_yuan_character_data.gd")

var trace = File.new()
var failures = 0


func _enter_tree() -> void:
	AudioServer.set_bus_mute(0, true)


func _ready() -> void:
	pause_mode = Node.PAUSE_MODE_PROCESS
	trace.open("user://refinement-integration.txt", File.WRITE)
	trace.store_line("MASTER_MUTED " + str(AudioServer.is_bus_mute(0)))
	call_deferred("run")


func check(ok: bool, label: String) -> void:
	trace.store_line(("PASS " if ok else "FAIL ") + label)
	trace.flush()
	if not ok:
		failures += 1


func finish() -> void:
	trace.store_line("RESULT failures=" + str(failures))
	trace.close()
	get_tree().quit(0 if failures == 0 else 1)


func run() -> void:
	yield(get_tree().create_timer(2.5), "timeout")

	# 1. Start a fresh Fang Yuan run at Wave 1 (Moonlight Gu + White Boar Gu)
	var fang_yuan = load(ROOT + "content/characters/fang_yuan.tres")
	var moon_1 = load(ROOT + "content/weapons/moon_blade_1.tres")
	var boar_1 = load(ROOT + "content/weapons/white_boar_1.tres")
	RunData.new_run(false)
	RunData.add_character(fang_yuan, 0)
	RunData.add_weapon(moon_1, 0)
	RunData.add_weapon(boar_1, 0)
	RunData.current_wave = 1
	RunData.add_stat(Keys.stat_harvesting_hash, 35, 0) # +1 mortal harvesting wave bonus
	RunData.add_gold(800, 0)

	get_tree().change_scene("res://main.tscn")
	yield(get_tree().create_timer(1.0), "timeout")
	var main = get_tree().current_scene
	check(main is Main, "entered_main_wave1")
	if not main is Main:
		finish()
		return

	var controller = get_parent().get_node_or_null("FangYuanController")
	if is_instance_valid(controller) and is_instance_valid(controller._dialog):
		controller._dialog._on_option_pressed("confirm")
		yield(get_tree().create_timer(0.1), "timeout")
	get_tree().paused = false
	yield(get_tree(), "idle_frame")
	yield(get_tree(), "idle_frame")
	yield(get_tree(), "idle_frame")

	var fy_state = STATE.get_state(0)
	var fy_cult = fy_state.cultivation
	# Force non-extreme Ding grade (200) so aptitude upgrades & pressure can be cleanly tested
	fy_cult.kongqiao = 8
	fy_cult.grade = "ding"
	fy_cult.tizhi_id = 0
	fy_cult.tizhi_path = ""
	fy_cult.zuida_zhenyuan = 240.0
	fy_cult.zhenyuan = 240.0

	# 2. Verify tree chop & boss drop materials in combat
	var mortal_before = int(fy_cult.refinement.materials.mortal)
	RunData.add_stat(Keys.stat_luck_hash, 200, 0) # push tree drop rate to max 90%
	var tree_ok = false
	for _attempt in range(12):
		var tree_node = main._entity_spawner.spawn_entity(load("res://entities/units/neutral/tree.tscn"), EntitySpawner.SpawnEntityArgs.new(main._players[0].global_position + Vector2(180, 0), EntityType.NEUTRAL))
		if is_instance_valid(tree_node):
			tree_node.die(Entity.DieArgs.new())
			if int(fy_cult.refinement.materials.mortal) > mortal_before:
				tree_ok = true
				break
	check(tree_ok, "tree_chop_drops_materials")

	var spirit_before = int(fy_cult.refinement.materials.spirit)
	var rare_before = int(fy_cult.refinement.materials.rare)
	fy_cult.main_path = "sword"
	fy_state.marks["sword"] = 10
	fy_state.breakthroughs["sword"] = []
	var boss_node = main._entity_spawner.spawn_entity(load("res://entities/units/enemies/bosses/boss.tscn"), EntitySpawner.SpawnEntityArgs.new(main._players[0].global_position + Vector2(260, 0), EntityType.ENEMY))
	if is_instance_valid(boss_node):
		var dargs = Entity.DieArgs.new()
		dargs.enemy_killed_by_player = true
		dargs.killed_by_player_index = 0
		boss_node.is_elite = false
		boss_node.die(dargs)
	var hud_bt = get_parent().get_node_or_null("CultivationHud")
	var bt_notice = hud_bt._notice.text if is_instance_valid(hud_bt) and is_instance_valid(hud_bt._notice) else ""
	check(int(fy_state.marks.get("sword", 0)) == 35 and fy_state.breakthroughs["sword"].has(25) and ("质变" in bt_notice or "Breakthrough" in bt_notice), "boss_dao_breakthrough_notice_emitted")
	check(int(fy_cult.refinement.materials.spirit) == spirit_before + 1 and int(fy_cult.refinement.materials.rare) == rare_before + 2, "boss_drops_spirit_and_rare_materials")

	# 3. Enter Shop Wave 1 -> verify wave precipitation + harvesting bonus, 4th Tab UI, Caravan, Dismantle
	RunData.current_wave = 1
	var wave_mortal_pre = int(fy_cult.refinement.materials.mortal)
	get_tree().change_scene(RunData.get_shop_scene_path())
	yield(get_tree().create_timer(0.6), "timeout")
	var shop = get_tree().current_scene
	check(shop is Shop, "entered_shop_scene")
	# Wave 1 precipitation = 1 mortal + floor(35/30)=1 harvesting bonus = +2 mortal
	check(int(fy_cult.refinement.materials.mortal) >= wave_mortal_pre + 2, "wave_precipitation_and_harvesting_materials")

	var entry = shop.get_node_or_null("ApertureCultivationShopEntry")
	check(is_instance_valid(entry), "shop_entry_present")
	entry._open()
	yield(get_tree().create_timer(0.15), "timeout")
	var tabs = entry.dialog.find_node("CultivationTabs", true, false)
	check(is_instance_valid(tabs) and tabs.get_tab_count() == 4, "shop_has_4_tabs_including_refinement")
	tabs.current_tab = 3
	check(entry._weapon_rows.is_visible_in_tree() and not entry._liquor_button.is_visible_in_tree(),
		"refinery_defaults_to_equipped_gu_recipes")
	check(not entry._caravan_buttons["mortal"].is_visible_in_tree()
		and not entry._weapon_rows.get_child(0).get_child(1).get_child(1).visible, "refinery_hides_caravan_and_dismantle")
	var furnace = entry.dialog.find_node("RefineryFurnace", true, false)
	check(is_instance_valid(furnace) and furnace.is_visible_in_tree() and furnace.can_process(),
		"refinery_furnace_processes_while_shop_paused")
	var auxiliary_tab = entry.dialog.find_node("RefineryAuxiliaryRecipes", true, false)
	if is_instance_valid(auxiliary_tab):
		auxiliary_tab.emit_signal("pressed")
	check(entry._liquor_button.is_visible_in_tree() and not entry._weapon_rows.is_visible_in_tree(),
		"refinery_auxiliary_segment_shows_only_auxiliary_recipes")

	# Caravan buys (max 2 per wave, wave 1 allows mortal, locks spirit/rare)
	check(not entry.perform_buy_material("spirit"), "caravan_spirit_locked_wave1")
	check(entry.perform_buy_material("mortal") and entry.perform_buy_material("mortal") and not entry.perform_buy_material("mortal"), "caravan_buy_limit_2_per_wave")

	# Dismantle White Boar (index 1), verify weapon count drops to 1 and last weapon is protected
	var m_pre = int(fy_cult.refinement.materials.mortal)
	check(entry.perform_dismantle_weapon(1) and RunData.get_player_weapons_ref(0).size() == 1, "dismantle_removes_extra_weapon")
	check(int(fy_cult.refinement.materials.mortal) == m_pre + 1, "dismantle_grants_mortal_material")
	check(not entry.perform_dismantle_weapon(0), "dismantle_protects_last_weapon")

	# Grant rich materials to deterministically test all recipes & failure backlash
	REFINEMENT.add_materials(fy_cult.refinement, {"mortal": 45, "spirit": 45, "rare": 45})
	RunData.add_gold(2500, 0)

	# 4. 5-tier Liquor Worm auxiliary Gu progression (0->1->2->3->4->5) & cross-rank sync + 5-color Relic Gu
	var liq_1 = entry.perform_refine_liquor(false, 0.01)
	check(liq_1.success and CULTIVATION.get_equipped_liquor_worm_rank(0) == 1 and fy_cult.temp_jieduan_bonus == 1, "refine_liquor_worm_rank1_item")
	var fail_liq = entry.perform_refine_liquor(false, 0.999)
	check(fail_liq.attempted and not fail_liq.success and CULTIVATION.get_equipped_liquor_worm_rank(0) == 1, "liquor_upgrade_fail_preserves_item")
	var liq_2 = entry.perform_refine_liquor(false, 0.01)
	var liq_2_item = CULTIVATION.get_equipped_liquor_worm_item(0)
	var limited = ItemService.get_limited_items(RunData.get_player_items_ref(0))
	var liq_1_hash = Keys.generate_hash("item_ri_liquor_worm_1")
	check(liq_2.success and CULTIVATION.get_equipped_liquor_worm_rank(0) == 2 and liq_2_item != null and limited.has(liq_1_hash), "upgrade_four_flavors_blocks_dup_rank1")
	fy_cult.zhuanshu = 3
	CULTIVATION.sync_liquor_worm_bonus(0, fy_cult)
	var inactive_tip = liq_2_item.get_effects_text(0)
	check(fy_cult.temp_jieduan_bonus == 0 and ("炼蛊台" in inactive_tip or "upgrade" in inactive_tip.to_lower()), "liquor_cross_rank_deactivates_until_upgraded")
	var liq_3 = entry.perform_refine_liquor(false, 0.01)
	check(liq_3.success and CULTIVATION.get_equipped_liquor_worm_rank(0) == 3 and fy_cult.temp_jieduan_bonus == 1, "upgrade_seven_fragrances_reactivates")
	var liq_4 = entry.perform_refine_liquor(false, 0.01)
	var liq_5 = entry.perform_refine_liquor(false, 0.01)
	var liq_5_item = CULTIVATION.get_equipped_liquor_worm_item(0)
	check(liq_4.success and liq_5.success and CULTIVATION.get_equipped_liquor_worm_rank(0) == 5 and not entry.perform_refine_liquor(false, 0.01).attempted, "upgrade_nine_eyes_and_rank5_wine_soul_cap")
	check(liq_5_item != null and ("同人" in liq_5_item.get_effects_text(0) or "Fan extension" in liq_5_item.get_effects_text(0)), "liquor_rank5_tooltip_notes_extension")
	fy_cult.zhuanshu = 1
	CULTIVATION.sync_liquor_worm_bonus(0, fy_cult)
	# Reset pity after testing failure above so weapon failure assertion verifies clean 0.15 step
	fy_cult.refinement.pity = 0.0
	fy_cult.refinement.next_wave_essence_ratio = 1.0

	var j_pre = int(fy_cult.jieduan)
	var rel_res = entry.perform_refine_relic(0.01)
	check(rel_res.success and int(fy_cult.jieduan) == j_pre + 1, "refine_relic_gu_upgrades_stage")

	# 5. Aptitude refinement (Ding -> Bing via essence, + blood_skull +15 blood marks & grade Jia)
	var cap_pre = float(fy_cult.zuida_zhenyuan)
	var apt1 = entry.perform_refine_aptitude("essence", 0.01)
	check(apt1.success and float(fy_cult.zuida_zhenyuan) == cap_pre + 60.0 and fy_cult.grade == "ding", "aptitude_essence_increases_cap")
	var apt2 = entry.perform_refine_aptitude("blood_skull", 0.01)
	var blood_after = int(fy_state.marks.get("blood", 0))
	check(apt2.success and float(fy_cult.zuida_zhenyuan) == cap_pre + 180.0 and fy_cult.grade == "bing" and blood_after >= 15, "blood_skull_raises_grade_and_adds_blood_marks")

	# 6. Weapon single-upgrade 1 -> 2 -> 3 -> 4 -> Rank 5 + failure preserves weapon & adds pity & backlash
	var fail_wep = entry.perform_refine_weapon(0, 0.999)
	check(fail_wep.attempted and not fail_wep.success and RunData.get_player_weapons_ref(0).size() == 1, "weapon_refine_fail_preserves_weapon")
	check(is_equal_approx(float(fy_cult.refinement.pity), 0.15) and is_equal_approx(float(fy_cult.refinement.next_wave_essence_ratio), 0.70), "fail_sets_pity_and_backlash_ratio")
	check(float(fy_cult.refinement.proficiency) > 0.0, "fail_still_grants_refinement_proficiency")

	var w12 = entry.perform_refine_weapon(0, 0.01)
	check(w12.success and CULTIVATION.get_weapon_gu_rank(RunData.get_player_weapons_ref(0)[0], 0) == 2, "weapon_refined_to_rank2")
	var w23 = entry.perform_refine_weapon(0, 0.01)
	check(w23.success and CULTIVATION.get_weapon_gu_rank(RunData.get_player_weapons_ref(0)[0], 0) == 3, "weapon_refined_to_rank3")
	var w34 = entry.perform_refine_weapon(0, 0.01)
	check(w34.success and CULTIVATION.get_weapon_gu_rank(RunData.get_player_weapons_ref(0)[0], 0) == 4, "weapon_refined_to_rank4")

	var w4_data: WeaponData = RunData.get_player_weapons_ref(0)[0]
	var dmg_before_r5 = int(w4_data.stats.damage)
	var proj_before_r5 = str(w4_data.stats.projectile_scene.resource_path) if w4_data.stats.projectile_scene != null else ""
	var w45 = entry.perform_refine_weapon(0, 0.01)
	var w5_data: WeaponData = RunData.get_player_weapons_ref(0)[0]
	check(w45.success and w5_data.tier == 3 and CULTIVATION.get_weapon_gu_rank(w5_data, 0) == 5, "weapon_refined_to_rank5_safe_tier3")
	check(int(w5_data.stats.damage) > dmg_before_r5 and w5_data.stats.projectile_scene != null and w5_data.stats.projectile_scene.resource_path == proj_before_r5, "rank5_boosts_damage_and_keeps_projectile_scene")

	# Also test Rank 5 Relic Gu at Zhuanshu 5
	fy_cult.zhuanshu = 5
	fy_cult.jieduan = 2
	var rel5 = entry.perform_refine_relic(0.01)
	check(rel5.success and fy_cult.jieduan == 3, "rank5_purple_relic_gu_works")

	# 7. Save to disk, reload from JSON, & resume via RunData to verify true Rank 5 serialization roundtrip
	ProgressData.save_run_state(shop._shop_items, shop._reroll_count, shop._paid_reroll_count, shop._initial_free_rerolls, shop._free_rerolls, shop._item_steals)
	ProgressData.load_game_file()
	RunData.continue_current_run_in_shop()
	var reloaded_weapon = RunData.get_player_weapons_ref(0)[0]
	check(reloaded_weapon != null and CULTIVATION.get_weapon_gu_rank(reloaded_weapon, 0) == 5 and reloaded_weapon.stats != null and reloaded_weapon.stats.projectile_scene != null and reloaded_weapon.stats.projectile_scene.resource_path == proj_before_r5, "rank5_weapon_save_roundtrip_intact")

	entry._close()
	get_tree().paused = false
	fy_cult = STATE.get_state(0).cultivation
	fy_cult.zhenyuan = fy_cult.zuida_zhenyuan
	fy_cult.refinement.next_wave_essence_ratio = 0.70
	RunData.current_wave = 2
	shop._on_GoButton_pressed(0)
	var main2 = null
	for _wait_f in range(30):
		yield(get_tree(), "idle_frame")
		if get_tree().current_scene is Main:
			main2 = get_tree().current_scene
			break
	check(main2 is Main, "entered_main_wave2_after_refinement")
	if main2 is Main:
		get_tree().paused = false
		yield(get_tree(), "idle_frame")
		yield(get_tree(), "idle_frame")
		check(fy_cult.zhenyuan <= fy_cult.zuida_zhenyuan * 0.80 and is_equal_approx(float(fy_cult.refinement.next_wave_essence_ratio), 1.0), "wave2_applies_and_resets_backlash")
		check(CULTIVATION.get_equipped_liquor_worm_rank(0) == 5 and fy_cult.temp_jieduan_bonus == 1, "wave2_keeps_liquor_worm_boost")
		yield(get_tree().create_timer(0.35), "timeout")
		var orb_node = main2._players[0].get_node_or_null("item_ri_liquor_worm_5_orbit")
		check(is_instance_valid(orb_node), "wave2_renders_liquor_worm_orbit")
		var hud = get_parent().get_node_or_null("CultivationHud")
		check(is_instance_valid(hud) and is_instance_valid(hud._status) and ("酒虫" in hud._status.text or "Liquor" in hud._status.text), "hud_displays_liquor_worm_indicator")

	finish()
