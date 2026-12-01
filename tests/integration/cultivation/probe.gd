extends Node

const ROOT = "res://mods-unpacked/Local-Starter/"
const STATE = preload("res://mods-unpacked/Local-Starter/systems/fang_yuan_state.gd")
const CULTIVATION = preload("res://mods-unpacked/Local-Starter/systems/cultivation/state.gd")
const SHOP_APERTURE_UI = preload("res://mods-unpacked/Local-Starter/systems/cultivation/shop_aperture_ui.gd")
const AWAKENING_UI = preload("res://mods-unpacked/Local-Starter/systems/cultivation/awakening_ui.gd")
const PARAMETERS = preload("res://mods-unpacked/Local-Starter/systems/killer_moves/parameters.gd")

var trace = File.new()
var failures = 0


func _enter_tree() -> void:
	AudioServer.set_bus_mute(0, true)


func _ready() -> void:
	pause_mode = Node.PAUSE_MODE_PROCESS
	trace.open("user://cultivation-integration.txt", File.WRITE)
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

	# 1. Verify purity formula & MC dao mark purity/conflict formula
	check(is_equal_approx(CULTIVATION.compute_purity(1, 1), 1.0), "purity_r1_initial")
	check(is_equal_approx(CULTIVATION.compute_purity(1, 4), 8.0), "purity_r1_peak")
	check(is_equal_approx(CULTIVATION.compute_purity(2, 1), 32.0), "purity_r2_initial")
	check(is_equal_approx(CULTIVATION.compute_purity(1, 4, 1), 16.0), "purity_liquor_worm_boost")

	var pure_marks = {"sword": 250}
	var pure_bd = STATE.compute_multiplier_from_marks(pure_marks, "sword")
	check(is_equal_approx(pure_bd.multiplier, 2.0), "mc_pure_dao_2x")

	var mixed_marks = {"sword": 100, "flame": 350}
	var mixed_no_mit = STATE.compute_multiplier_from_marks(mixed_marks, "sword", 0.0, false)
	check(is_equal_approx(mixed_no_mit.multiplier, 0.50), "mc_conflict_penalty_floor")
	var mixed_gm = STATE.compute_multiplier_from_marks(mixed_marks, "sword", 1.0, true)
	check(is_equal_approx(mixed_gm.multiplier, 1.0), "mc_grandmaster_mitigates_conflict")

	# 2. Verify all 5 aptitude rolls & extreme body opening grants
	var grade_cases = [
		[3, "extreme", 1000.0, 1000.0],
		[2, "jia", 800.0, 990.0],
		[1, "yi", 600.0, 790.0],
		[4, "yi", 600.0, 790.0],
		[5, "bing", 400.0, 590.0],
		[8, "ding", 200.0, 390.0]
	]
	for gc in grade_cases:
		var st = STATE._new_state()
		var cu = CULTIVATION.awaken_random(st, STATE.PATHS, gc[0], 5)
		var ok_cap = cu.grade == gc[1] and cu.zuida_zhenyuan >= gc[2] and cu.zuida_zhenyuan <= gc[3]
		check(ok_cap, "aptitude_roll_" + str(gc[0]) + "_" + str(gc[1]))
		if gc[0] == 3:
			check(cu.tizhi_path == "sword" and int(st.marks.sword) == 120 and is_equal_approx(cu.proficiency.sword, 120.0) and cu.main_path == "sword", "extreme_body_starting_bonuses")

	# 3. Verify proficiency caps per rank and complete 10-stage attainment & refinement ladders
	var cap_cult = CULTIVATION.new_cultivation(STATE.PATHS)
	cap_cult.zhuanshu = 1
	check(CULTIVATION.add_proficiency(cap_cult, "sword", 250.0) <= 100.0 and is_equal_approx(cap_cult.proficiency.sword, 100.0), "proficiency_cap_r1_100")
	cap_cult.zhuanshu = 2
	CULTIVATION.add_proficiency(cap_cult, "sword", 500.0)
	check(is_equal_approx(cap_cult.proficiency.sword, 300.0), "proficiency_cap_r2_300")
	cap_cult.zhuanshu = 5
	cap_cult.grade = "extreme"
	CULTIVATION.add_proficiency(cap_cult, "sword", 6000.0)
	check(is_equal_approx(cap_cult.proficiency.sword, 5000.0), "proficiency_cap_r5_extreme_5000")

	var expected_stages = [
		[0.0, "无"], [1.0, "普通"], [101.0, "准大师"], [301.0, "大师"], [701.0, "准宗师"],
		[1501.0, "宗师"], [2201.0, "准大宗师"], [3001.0, "大宗师"], [3801.0, "准无上大宗师"], [4501.0, "无上大宗师"]
	]
	var ref_state = CULTIVATION.REFINEMENT.new_refinement()
	var stages_ok = CULTIVATION.PROFICIENCY_STAGES.size() == 10 and CULTIVATION.REFINEMENT.PROFICIENCY_NAMES.size() == 10
	for pair in expected_stages:
		if CULTIVATION.get_proficiency_stage(pair[0]).name != pair[1]:
			stages_ok = false
		ref_state.proficiency = pair[0]
		if CULTIVATION.REFINEMENT.get_proficiency_info(ref_state).name != pair[1]:
			stages_ok = false
	check(stages_ok, "all_10_attainment_and_refinement_stages")

	# 3b. Verify 20-tier essence color concentration names and distinct rank-stage colors
	var expected_essence = {
		1: ["翠绿", "苍绿", "深绿", "墨绿"],
		2: ["浅红", "绯红", "深红", "暗红"],
		3: ["淡银", "花银", "亮银", "雪银"],
		4: ["淡金", "亮金", "精金", "真金"],
		5: ["淡紫", "嫣紫", "深紫", "晶紫"]
	}
	var essence_ok = true
	for rank_i in range(1, 6):
		var seen = []
		for stage_i in range(1, 5):
			if CULTIVATION.get_essence_color_name(rank_i, stage_i, false) != expected_essence[rank_i][stage_i - 1]:
				essence_ok = false
			var col = CULTIVATION.get_essence_color(rank_i, stage_i)
			if seen.has(col):
				essence_ok = false
			seen.append(col)
	check(essence_ok, "essence_20_tier_names_and_colors")

	# 4. Verify fresh Fang Yuan wave 1 awakening in real Main + retry snapshot lock + runtime essence loop
	var fang_yuan = load(ROOT + "content/characters/fang_yuan.tres")
	var moon_1 = load(ROOT + "content/weapons/moon_blade_1.tres")
	RunData.new_run(false)
	RunData.add_character(fang_yuan, 0)
	RunData.add_weapon(moon_1, 0)
	RunData.current_wave = 1
	RunData.add_gold(50, 0)
	get_tree().change_scene("res://main.tscn")
	yield(get_tree().create_timer(1.2), "timeout")

	var main = get_tree().current_scene
	check(main is Main, "entered_fresh_wave1_main")
	if not main is Main:
		finish()
		return

	var controller = get_parent().get_node_or_null("FangYuanController")
	# Ensure controller processed scene transition even if tree was paused
	var fy_state = STATE.get_state(0)
	var fy_cult = fy_state.cultivation
	check(fy_cult.awakened and not fy_cult.legacy and fy_cult.zhuanshu == 1 and fy_cult.zuida_zhenyuan >= 200.0, "wave1_auto_awakened")

	# Verify retry snapshot prevents rerolling aptitude on retry
	var retry_effects = RunData.start_wave_state.get("players_data", [])[0].get("effects", {})
	var retry_state = STATE._saved_dictionary(retry_effects, STATE.STATE_KEY)
	var retry_cult = STATE._saved_dictionary(retry_state, "cultivation")
	check(CULTIVATION._saved_bool(retry_cult, "awakened", false) and int(CULTIVATION._saved_number(retry_cult, "kongqiao", 0.0)) == int(fy_cult.kongqiao), "retry_snapshot_locks_aptitude")

	# Wait a moment for awakening dialog to mount, dismiss it cleanly, then verify live combat HUD
	yield(get_tree(), "idle_frame")
	yield(get_tree(), "idle_frame")
	if is_instance_valid(controller) and is_instance_valid(controller._dialog):
		controller._dialog._on_option_pressed("confirm")
		yield(get_tree(), "idle_frame")
		yield(get_tree(), "idle_frame")
	get_tree().paused = false
	yield(get_tree(), "idle_frame")
	yield(get_tree(), "idle_frame")

	# Verify HUD exists, fits above y=240, and displays stage essence color name & 3-bar orb layout
	var hud = get_parent().get_node_or_null("CultivationHud")
	var hud_ok = is_instance_valid(hud) and is_instance_valid(hud._panel) and hud._panel.visible and hud._panel.rect_position.y + hud._panel.rect_size.y <= 240.0
	if not hud_ok and is_instance_valid(hud) and is_instance_valid(hud._panel):
		trace.store_line("HUD_DEBUG visible=%s pos=%s size=%s" % [str(hud._panel.visible), str(hud._panel.rect_position), str(hud._panel.rect_size)])
	check(hud_ok, "cultivation_hud_visible_no_overlap")
	if hud_ok:
		var native_column = main.get_node("UI/HUD/LifeContainerP1")
		check(hud._panel.rect_size == Vector2(474, 171) and hud._panel.rect_scale == Vector2.ONE
			and is_equal_approx(native_column.margin_top, 191.0), "hud_uses_larger_geometry_and_moves_native_column")
		var has_backdrop = false
		for child in hud._panel.get_children():
			if child is ColorRect and child.rect_size.x >= hud._panel.rect_size.x:
				has_backdrop = true
		check(not has_backdrop, "hud_has_no_backdrop")
	var expected_r1_c = CULTIVATION.get_essence_color_name(1, 1, TranslationServer.get_locale().begins_with("en"))
	check(is_instance_valid(hud) and is_instance_valid(hud._title) and (expected_r1_c in hud._title.text), "hud_shows_essence_stage_color")
	check(is_instance_valid(hud) and hud._rows.size() == 3 and is_instance_valid(hud._orb_material) and ("压力" in hud._status.text or "Pressure" in hud._status.text), "hud_orb_three_bars_and_pressure_ready")

	# Verify Gu tooltip essence description & killer move cost + 45% combat xiulian cap + 60%/70% fullness boosts
	var weapon_tip = moon_1.get_effects_text(0)
	check(("催动耗元" in weapon_tip) or ("Essence cost:" in weapon_tip), "gu_weapon_tooltip_shows_essence_cost")
	var base_cost_r1 = CULTIVATION.compute_weapon_base_cost(1, 45.0)
	var active_cost_r1 = CULTIVATION.compute_weapon_essence_cost(fy_cult, 1, 45.0, "sword")
	check(base_cost_r1 >= 40.0 and active_cost_r1 > 0.0, "gu_weapon_cost_meaningful")
	var q_cult = {"zhuanshu": 1, "jieduan": 1, "temp_jieduan_bonus": 0, "zuida_zhenyuan": 500.0, "proficiency": {"sword": 0.0}, "perks": []}
	var c1 = CULTIVATION.compute_weapon_essence_cost(q_cult, 1, 45.0, "sword")
	q_cult.jieduan = 2
	var c2 = CULTIVATION.compute_weapon_essence_cost(q_cult, 1, 45.0, "sword")
	q_cult.jieduan = 3
	var c3 = CULTIVATION.compute_weapon_essence_cost(q_cult, 1, 45.0, "sword")
	q_cult.jieduan = 4
	var c4 = CULTIVATION.compute_weapon_essence_cost(q_cult, 1, 45.0, "sword")
	q_cult.temp_jieduan_bonus = 1
	var c5 = CULTIVATION.compute_weapon_essence_cost(q_cult, 1, 45.0, "sword")
	check(is_equal_approx(c1, 72.0) and is_equal_approx(c2, 36.0) and is_equal_approx(c3, 18.0) and is_equal_approx(c4, 9.0) and is_equal_approx(c5, 4.5), "gu_weapon_cost_halves_per_small_stage")
	var km_sys = get_parent().get_node_or_null("KillerMoveSystem")
	var km_cost_ok = true
	if is_instance_valid(km_sys) and not km_sys.database.recipes.empty():
		var first_id = km_sys.database.recipes.keys()[0]
		var first_recipe = km_sys.database.recipes[first_id]
		var km_details = km_sys.get_move_details(0, first_id)
		var km_text = km_sys._ui.build_details_text(km_details) if is_instance_valid(km_sys._ui) else ""
		km_cost_ok = float(km_details.get("essence_cost", 0.0)) >= 12.0 and ("催动耗元" in km_text or "Essence" in km_text)
	check(km_cost_ok, "killer_move_cost_and_details_description")

	# Verify runtime & reserved liquor worm / relic gu APIs while at Rank 1 Initial
	var runtime = get_parent().get_node_or_null("CultivationRuntime")
	check(is_instance_valid(runtime), "cultivation_runtime_mounted")
	var q_km_info = {"km_cost_save": 0.0}
	q_cult.temp_jieduan_bonus = 0
	q_cult.jieduan = 1
	var km1 = runtime._killer_move_cost(q_cult, q_km_info, 1)
	q_cult.jieduan = 2
	var km2 = runtime._killer_move_cost(q_cult, q_km_info, 1)
	q_cult.jieduan = 3
	var km3 = runtime._killer_move_cost(q_cult, q_km_info, 1)
	q_cult.jieduan = 4
	var km4 = runtime._killer_move_cost(q_cult, q_km_info, 1)
	q_cult.temp_jieduan_bonus = 1
	var km5 = runtime._killer_move_cost(q_cult, q_km_info, 1)
	check(is_equal_approx(km1, 120.0) and is_equal_approx(km2, 60.0) and is_equal_approx(km3, 30.0) and is_equal_approx(km4, 15.0) and is_equal_approx(km5, 12.0), "killer_move_cost_halves_per_small_stage")
	check(CULTIVATION.apply_liquor_worm(fy_cult, 1) and fy_cult.temp_jieduan_bonus == 1, "liquor_worm_api_works")
	var relic_res = CULTIVATION.apply_relic_gu(fy_cult, 1)
	check(relic_res.success and fy_cult.jieduan >= 2, "relic_gu_api_works")

	# Verify essence 60% fullness bonus, 70% houji bonus, 45% per-wave combat xiulian cap, and 0.50x depletion debuff
	fy_cult.auto_stone = false
	fy_cult.jieduan = 1
	fy_cult.xiulian_target = CULTIVATION.compute_xiulian_target(1, 1)
	fy_cult.xiulian_current = 0.0
	fy_cult.combat_xiulian_wave = 0.0
	var p_node = main._players[0]
	var wep_node = p_node.current_weapons[0]
	fy_cult.zhenyuan = fy_cult.zuida_zhenyuan * 0.40
	wep_node.init_stats(false)
	var dmg_low = int(wep_node.current_stats.damage)
	fy_cult.zhenyuan = fy_cult.zuida_zhenyuan * 0.65
	wep_node.init_stats(false)
	var dmg_60 = int(wep_node.current_stats.damage)
	fy_cult.perks.append("houji")
	fy_cult.zhenyuan = fy_cult.zuida_zhenyuan * 0.75
	wep_node.init_stats(false)
	var dmg_70 = int(wep_node.current_stats.damage)
	fy_cult.perks.erase("houji")
	check(dmg_60 > dmg_low and dmg_70 > dmg_60, "fullness_60_and_houji_70_damage_tiers")

	fy_cult.zhenyuan = fy_cult.zuida_zhenyuan
	runtime.spend_essence(0, 50000.0, "sword", 12.0, p_node)
	check(fy_cult.combat_xiulian_wave <= fy_cult.xiulian_target * 0.45 + 0.01 and fy_cult.jieduan == 1, "combat_xiulian_capped_at_45_percent_per_wave")
	check(fy_cult.zhenyuan <= 10.0 and is_equal_approx(fy_cult.depleted_timer, 2.5), "depletion_triggers_at_10_for_2_5s")
	var dmg_depleted = STATE.scale_damage(100, 0, "sword")
	fy_cult.depleted_timer = 0.0
	var dmg_restored = STATE.scale_damage(100, 0, "sword")
	check(dmg_depleted <= int(ceil(float(dmg_restored) * 0.51)), "depletion_reduces_damage_0.50x")
	check(fy_cult.xiulian_current > 0.0 and fy_cult.proficiency.sword >= 12.0, "essence_spend_builds_xiulian_and_proficiency")

	var gold_before = RunData.get_player_gold(0)
	fy_cult.zhenyuan = 5.0
	fy_cult.depleted_timer = 2.5
	check(runtime.try_stone_absorb(0, main._players[0]), "stone_absorb_succeeds")
	check(RunData.get_player_gold(0) == gold_before - 4 and fy_cult.depleted_timer == 0.0 and fy_cult.zhenyuan > 10.0, "stone_absorb_restores_essence_clears_depletion")

	# 5. Transition to Shop -> test meditate, stone_push, stabilize, rank breakthrough & perk dialog
	RunData.current_wave = 1
	get_tree().change_scene(RunData.get_shop_scene_path())
	yield(get_tree().create_timer(0.6), "timeout")
	var shop = get_tree().current_scene
	check(shop is Shop, "entered_shop_scene")
	var entry = shop.get_node_or_null("ApertureCultivationShopEntry")
	check(is_instance_valid(entry) and is_instance_valid(entry.button), "shop_aperture_button_mounted")
	entry._open()
	var shade = entry.dialog.get_child(0)
	var panel = shade.get_child(0)
	check(get_tree().paused and is_equal_approx(shade.self_modulate.a, 0.0)
		and is_equal_approx(panel.modulate.a, 0.0) and panel.rect_scale.x < 1.0, "aperture_starts_entry_animation_while_paused")
	yield(get_tree().create_timer(0.15), "timeout")
	check(shade.self_modulate.a > 0.0 and panel.modulate.a > 0.0, "aperture_animation_advances_while_paused")
	check(is_instance_valid(entry.dialog), "shop_aperture_dialog_opened")
	var tabs = entry.dialog.find_node("CultivationTabs", true, false)
	check(is_instance_valid(tabs) and tabs.get_tab_count() == 4, "shop_aperture_has_4_tabs")
	check(is_instance_valid(entry._essence_tiers) and entry._essence_tiers.visible and ("翠绿" in entry._essence_tiers.text or "Jade Green" in entry._essence_tiers.text), "shop_shows_rank_essence_ladder")
	if is_instance_valid(tabs):
		for tab_i in [1, 2, 3, 0]:
			tabs.current_tab = tab_i

	# First test meditate & stone push at Rank 1 Initial/Middle before pushing to Peak
	fy_cult.jieduan = 1
	fy_cult.xiulian_target = CULTIVATION.compute_xiulian_target(1, 1)
	fy_cult.xiulian_current = 0.0
	fy_cult.meditate_used_wave = false
	fy_cult.stone_push_uses_wave = 0
	check(entry.perform_meditate(), "shop_meditate_succeeds")
	check(not entry.perform_meditate(), "shop_meditate_once_per_wave")
	RunData.add_gold(200, 0)
	check(entry.perform_stone_push() and entry.perform_stone_push() and not entry.perform_stone_push(), "shop_stone_push_max_2_per_wave")

	# Test breakthrough failure + pity on an isolated Rank 3 Peak copy (Rank 1 with Jia/Extreme is >= 100%)
	var fail_cult = fy_cult.duplicate(true)
	fail_cult.zhuanshu = 3
	fail_cult.jieduan = 4
	fail_cult.pity = 0.0
	fail_cult.stabilize_bonus = 0.0
	fail_cult.xiulian_target = CULTIVATION.compute_xiulian_target(3, 4)
	fail_cult.xiulian_current = fail_cult.xiulian_target
	var fail_res = CULTIVATION.attempt_rank_breakthrough(fail_cult, 0, 0.999)
	check(fail_res.attempted and not fail_res.success and is_equal_approx(fail_cult.pity, 0.25), "breakthrough_fail_grants_pity")
	check(entry.perform_stabilize() and entry.perform_stabilize() and not entry.perform_stabilize(), "shop_stabilize_max_2_per_wave")

	# Guarantee Rank 1 -> Rank 2 breakthrough via Shop UI path
	fy_cult.zhuanshu = 1
	fy_cult.jieduan = 4
	fy_cult.xiulian_target = CULTIVATION.compute_xiulian_target(1, 4)
	fy_cult.xiulian_current = fy_cult.xiulian_target
	fy_cult.pity = 1.0
	var chosen_path = fy_cult.main_path if fy_cult.main_path != "" else "sword"
	var marks_before = int(fy_state.marks.get(chosen_path, 0))
	var bt_ok = entry.perform_breakthrough()
	check(bt_ok and fy_cult.zhuanshu == 2 and fy_cult.jieduan == 1, "shop_rank_breakthrough_rank2_red_iron")
	check(int(fy_state.marks.get(chosen_path, 0)) == marks_before + 25, "breakthrough_grants_25_main_dao_marks")
	var pending_list = AWAKENING_UI.pending_choices(0, fy_cult)
	var perk_choice = str(pending_list[0]) if not pending_list.empty() else "houji"
	if not pending_list.empty() and is_instance_valid(entry._perk_dialog):
		entry._perk_dialog._on_option_pressed(perk_choice)
		yield(get_tree().create_timer(0.1), "timeout")
	else:
		entry._on_perk_selected(perk_choice)
	check(fy_cult.perks.has(perk_choice), "breakthrough_perk_applied")
	var form_ok = true
	for ft in [25, 50, 75, 100]:
		if STATE.get_breakthrough_effect("formation", ft, false) == "":
			form_ok = false
	check(form_ok and is_instance_valid(entry._marks_milestones_label) and ("25" in entry._marks_milestones_label.text or "质变" in entry._marks_milestones_label.text), "dao_milestones_ui_and_formation_present")
	CULTIVATION.REFINEMENT.add_materials(fy_cult.refinement, {"mortal": 4})
	RunData.add_gold(80, 0)
	var sword_pre_engrave = int(fy_state.marks.get("sword", 0))
	var eng_res = entry.perform_engrave_dao_marks("sword")
	check(eng_res.success and int(fy_state.marks.get("sword", 0)) == sword_pre_engrave + 10 and not entry.perform_engrave_dao_marks("sword").attempted, "shop_dao_engrave_once_per_wave")
	fy_state.marks["flame"] = 30
	fy_state.breakthroughs["flame"] = [25]
	var sword_pre_conv = int(fy_state.marks.get("sword", 0))
	var conv_res = entry.perform_converge_dao_marks("flame", "sword")
	check(conv_res.success and int(fy_state.marks.get("flame", 0)) == 15 and not fy_state.breakthroughs["flame"].has(25) and int(fy_state.marks.get("sword", 0)) == sword_pre_conv + 12 and not entry.perform_converge_dao_marks("flame", "sword").attempted, "shop_dao_converge_once_per_wave_recalcs_breakthroughs")

	# Close Shop Aperture dialog & verify summary & character tracking text omit legacy cicada strings
	if is_instance_valid(entry.dialog):
		entry._close()
	var fang_data = load(ROOT + "content/characters/fang_yuan.tres")
	var track_txt = fang_data._get_tracking_text(0)
	var track_low = track_txt.to_lower()
	check(not ("春秋蝉" in track_txt) and ("流派" in track_txt or track_low.find("path") >= 0), "character_tracking_updated")
	var sum_node = null
	for child in get_parent().get_children():
		if child.has_method("build_summary"):
			sum_node = child
			break
	var sum_txt = sum_node.build_summary() if is_instance_valid(sum_node) else ""
	var sum_low = sum_txt.to_lower()
	var sum_ok = not ("春秋蝉" in sum_txt) and ("流派" in sum_txt or sum_low.find("path") >= 0 or sum_low.find("proficiency") >= 0)
	if not sum_ok:
		trace.store_line("SUMMARY_DEBUG " + sum_txt.replace("\n", " | "))
	check(sum_ok, "run_summary_updated")
	var cicada_node = get_parent().get_node_or_null("FangYuanCicada")
	check(cicada_node == null, "old_cicada_node_removed")

	# Save & deserialize roundtrip preserves Rank 2, perk & proficiency
	ProgressData.save_run_state(shop._shop_items, shop._reroll_count, shop._paid_reroll_count, shop._initial_free_rerolls, shop._free_rerolls, shop._item_steals)
	var restored = STATE._restore_saved_state(ProgressData.saved_run_state.players_data[0].effects[Keys.generate_hash(STATE.STATE_KEY)])
	check(restored.cultivation.zhuanshu == 2 and restored.cultivation.perks.has(perk_choice) and not restored.cultivation.legacy, "save_roundtrip_preserves_cultivation")

	finish()
