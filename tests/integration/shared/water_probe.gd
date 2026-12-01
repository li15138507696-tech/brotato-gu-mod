extends Node

const ROOT = "res://mods-unpacked/Local-Starter/paths/water/"
const EQUIPPED = ["arrow_2", "dragon_3"]
var trace = File.new()
var failures = 0

func _ready():
	pause_mode = Node.PAUSE_MODE_PROCESS
	AudioServer.set_bus_mute(0, true)
	trace.open("user://water-path-" + OS.get_environment("THREE_PATHS_PHASE") + ".txt", File.WRITE)
	call_deferred("run")

func check(ok, label):
	trace.store_line(("PASS " if ok else "FAIL ") + label)
	trace.flush()
	if not ok:
		failures += 1

func run():
	yield(get_tree().create_timer(3), "timeout")
	for kind in ["arrow", "dragon"]:
		var previous = null
		for tier in range(4):
			var path = ROOT + kind + "_" + str(tier + 1) + ".tres"
			var weapon = load(path) if ResourceLoader.exists(path) else null
			var valid = weapon != null and weapon.tier == tier and weapon.scene != null and weapon.stats != null
			check(valid and ItemService.base_game_item_set.weapons.has(weapon) and ItemService._tiers_data[tier][ItemService.TierData.WEAPONS].has(weapon), "weapon_pool " + kind + " " + str(tier + 1))
			if previous != null:
				check(valid and previous.upgrades_into == weapon and weapon.previous_upgrade == previous, "upgrade " + kind + " " + str(tier + 1))
			previous = weapon
	var armor_path = ROOT + "armor.tres"
	var armor = load(armor_path) if ResourceLoader.exists(armor_path) else null
	check(armor != null and ItemService.base_game_item_set.items.has(armor) and ItemService._tiers_data[armor.tier][ItemService.TierData.ITEMS].has(armor), "armor_item_pool")
	var arrow_tex = load(ROOT + "arrow_icon.tres")
	var dragon_tex = load(ROOT + "dragon_icon.tres")
	var armor_tex = load(ROOT + "armor_icon.tres")
	var icons_ok = arrow_tex != null and dragon_tex != null and armor_tex != null
	if icons_ok:
		var a_b64 = Marshalls.raw_to_base64(arrow_tex.get_data().get_data())
		var d_b64 = Marshalls.raw_to_base64(dragon_tex.get_data().get_data())
		var s_b64 = Marshalls.raw_to_base64(armor_tex.get_data().get_data())
		icons_ok = a_b64.length() > 0 and d_b64.length() > 0 and s_b64.length() > 0 and a_b64 != d_b64 and a_b64 != s_b64 and d_b64 != s_b64
	check(icons_ok, "distinct_water_gu_icons")
	check(ProgressData.saved_run_state.get("has_run_state", false), "seed_save")
	if failures > 0:
		finish()
		return
	var restoring = OS.get_environment("THREE_PATHS_PHASE") == "restore"
	RunData.continue_current_run_in_shop()
	if not restoring:
		RunData.remove_all_weapons(0)
		for name in EQUIPPED:
			RunData.add_weapon(load(ROOT + name + ".tres"), 0)
		RunData.add_item(armor, 0)
	for name in EQUIPPED:
		var template = load(ROOT + name + ".tres")
		var found = false
		for weapon in RunData.players_data[0].weapons:
			if weapon.my_id == template.my_id and weapon.tier == template.tier and weapon.scene != null and weapon.stats != null:
				found = true
		check(found, "equipped_or_restored " + name)
	check(RunData.get_nb_item(armor.my_id_hash, 0) > 0, "armor_owned_or_restored")
	get_tree().change_scene(RunData.get_shop_scene_path())
	yield(get_tree().create_timer(1), "timeout")
	var shop = get_tree().current_scene
	if not restoring:
		ProgressData.save_run_state(shop._shop_items, shop._reroll_count, shop._paid_reroll_count, shop._initial_free_rerolls, shop._free_rerolls, shop._item_steals)
		check(ProgressData.saved_run_state.has_run_state, "native_shop_save")
	get_tree().paused = false
	shop._on_GoButton_pressed(0)
	if OS.get_environment("WATER_CAPTURE") == "1":
		call_deferred("capture")
	yield(get_tree().create_timer(2), "timeout")
	var battle = get_tree().current_scene
	check(battle is Main, "native_battle")
	if battle is Main:
		yield(check_battle(battle, armor), "completed")
	finish()

func check_battle(battle, armor):
	var player = battle._players[0]
	var arrow_id = load(ROOT + EQUIPPED[0] + ".tres").weapon_id
	var dragon_id = load(ROOT + EQUIPPED[1] + ".tres").weapon_id
	var saw_enemy = false
	var saw_arrow = false
	var saw_dragon = false
	var arrow_damage = false
	var dragon_damage = false
	var armor_runtime = get_parent().get_node_or_null("WaterArmorRuntime")
	var armor_damage = -1
	var unarmored_damage = -1
	var armor_centered = false
	var dragon_weapon = null
	for weapon in player.current_weapons:
		if weapon.weapon_id == dragon_id:
			dragon_weapon = weapon
			break
	for _step in range(220):
		yield(get_tree().create_timer(0.1), "timeout")
		if not is_instance_valid(player) or not is_instance_valid(battle):
			break
		if armor_runtime != null and armor_runtime.states.has(0):
			var armor_visual = player.get_node_or_null("WaterArmorVisual")
			if is_instance_valid(armor_visual) and armor_visual.position == Vector2(0, -24):
				armor_centered = true
			player._hit_protection = 0
			var sample = player.get_damage_value(100, -1, true, false).value
			if armor_runtime.states[0].visual.active:
				armor_damage = sample
			else:
				unarmored_damage = sample
		if battle._entity_spawner.get_all_enemies(false).size() > 0:
			saw_enemy = true
		for weapon in player.current_weapons:
			if weapon._nb_shots_taken > 0:
				saw_arrow = saw_arrow or weapon.weapon_id == arrow_id
				saw_dragon = saw_dragon or weapon.weapon_id == dragon_id
		for weapon in RunData.get_player_weapons_ref(0):
			if weapon.dmg_dealt_last_wave > 0:
				arrow_damage = arrow_damage or weapon.weapon_id == arrow_id
				dragon_damage = dragon_damage or weapon.weapon_id == dragon_id
		if saw_enemy and saw_arrow and saw_dragon and arrow_damage and dragon_damage and armor_damage >= 0 and unarmored_damage >= 0:
			break
	var dragon_no_misfire = false
	if is_instance_valid(dragon_weapon):
		var saved_range = dragon_weapon.current_stats.max_range
		var saved_cd = dragon_weapon._current_cooldown
		var saved_shots = dragon_weapon._nb_shots_taken
		dragon_weapon.current_stats.max_range = 1
		dragon_weapon._current_cooldown = 0
		var should_idle = dragon_weapon.should_shoot()
		dragon_weapon.shoot()
		dragon_no_misfire = (not should_idle) and dragon_weapon._current_cooldown <= 0 and dragon_weapon._nb_shots_taken == saved_shots
		dragon_weapon.current_stats.max_range = saved_range
		dragon_weapon._current_cooldown = saved_cd
	check(saw_enemy, "natural_enemies")
	check(saw_arrow, "spiral_arrow_auto_cast")
	check(saw_dragon, "water_dragon_auto_cast")
	check(arrow_damage, "spiral_arrow_real_damage")
	check(dragon_damage, "water_dragon_real_damage")
	check(dragon_no_misfire, "dragon_no_out_of_range_cooldown_waste")
	check(armor_centered, "armor_visual_torso_centered")
	check(armor_damage > 0 and unarmored_damage > armor_damage, "armor_reduces_damage_and_expires (%s < %s)" % [armor_damage, unarmored_damage])
	if armor_runtime == null or not is_instance_valid(player):
		check(false, "armor_removed_without_leaving_bonus")
		return
	for _step in range(120):
		if not is_instance_valid(player) or not armor_runtime.states.has(0) or armor_runtime.states[0].visual.active:
			break
		yield(get_tree().create_timer(0.1), "timeout")
	check(armor_runtime.states.has(0) and armor_runtime.states[0].visual.active, "armor_reactivates_after_cooldown")
	RunData.remove_item(armor, 0)
	yield(get_tree(), "physics_frame")
	yield(get_tree(), "physics_frame")
	check(not armor_runtime.states.has(0) and not TempStats.player_stats[0].has("ri_water_armor_active"), "armor_removed_without_leaving_bonus")
	RunData.add_item(armor, 0)
	yield(get_tree(), "physics_frame")
	yield(get_tree(), "physics_frame")
	check(armor_runtime.states.has(0) and armor_runtime.states[0].visual.active, "armor_restored_after_reacquire")
	get_tree().paused = true
	check(get_tree().change_scene(RunData.get_shop_scene_path()) == OK, "return_to_shop_while_paused")
	for _step in range(20):
		yield(get_tree(), "physics_frame")
		if not get_tree().current_scene is Main and not armor_runtime.states.has(0):
			break
	check(not get_tree().current_scene is Main, "battle_scene_exited")
	check(not armor_runtime.states.has(0) and not TempStats.player_stats[0].has("ri_water_armor_active"), "armor_cleared_on_scene_exit")

func capture():
	var directory = Directory.new()
	directory.make_dir_recursive("user://water-preview")
	for pair in [["arrow_icon.tres", "arrow-gu-icon.png"], ["dragon_icon.tres", "dragon-gu-icon.png"], ["armor_icon.tres", "armor-gu-icon.png"]]:
		var tex = load(ROOT + pair[0])
		if tex != null and tex.get_data() != null:
			var icon = tex.get_data().duplicate()
			icon.resize(240, 240, Image.INTERPOLATE_NEAREST)
			icon.save_png("user://water-preview/" + pair[1])
	var saved = {}
	for frame in range(200):
		yield(get_tree().create_timer(0.067), "timeout")
		var battle = get_tree().current_scene
		if not battle is Main or battle._players.empty():
			continue
		var player = battle._players[0]
		var tags = []
		var armor = player.get_node_or_null("WaterArmorVisual")
		if is_instance_valid(armor) and armor.active and not saved.has("water-armor"):
			tags.append("water-armor")
		if not saved.has("spiral-arrow"):
			for projectile in battle._player_projectiles.get_children():
				var script = projectile.get_script()
				if projectile.visible and script != null and script.resource_path == ROOT + "arrow_projectile.gd" and projectile.global_position.distance_to(player.global_position) > 95:
					tags.append("spiral-arrow")
					break
		if not saved.has("water-dragon"):
			for child in battle.get_children():
				var script = child.get_script()
				if script != null and script.resource_path == ROOT + "dragon_cast.gd" and child.elapsed >= 0.18:
					tags.append("water-dragon")
					break
		yield(VisualServer, "frame_post_draw")
		var screenshot = get_viewport().get_texture().get_data()
		screenshot.flip_y()
		if screenshot.get_width() > 960:
			screenshot.resize(960, int(round(screenshot.get_height() * 960.0 / screenshot.get_width())), Image.INTERPOLATE_BILINEAR)
		for tag in tags:
			if screenshot.save_png("user://water-preview/" + tag + ".png") == OK:
				saved[tag] = true
		screenshot.save_png("user://water-preview/frame-%04d.png" % frame)

func finish():
	trace.store_line("RESULT failures=" + str(failures))
	trace.close()
	get_tree().quit()
