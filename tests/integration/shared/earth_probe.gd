extends Node

const ROOT = "res://mods-unpacked/Local-Starter/paths/earth/"
var trace = File.new()
var failures = 0

func _ready():
	pause_mode = Node.PAUSE_MODE_PROCESS
	AudioServer.set_bus_mute(0, true)
	trace.open("user://earth-path-" + OS.get_environment("THREE_PATHS_PHASE") + ".txt", File.WRITE)
	call_deferred("run")

func check(condition, label):
	trace.store_line(("PASS " if condition else "FAIL ") + label)
	trace.flush()
	if not condition:
		failures += 1

func run():
	yield(get_tree().create_timer(3), "timeout")
	var previous = null
	for quality in range(1, 5):
		var weapon = load(ROOT + "dragon_" + str(quality) + ".tres")
		check(weapon != null and weapon.scene != null and weapon.stats != null and ItemService.base_game_item_set.weapons.has(weapon) and ItemService._tiers_data[weapon.tier][ItemService.TierData.WEAPONS].has(weapon), "weapon_pool_" + str(quality))
		if previous != null:
			check(previous.upgrades_into == weapon and weapon.previous_upgrade == previous, "upgrade_" + str(quality))
		previous = weapon
	var armor = load(ROOT + "armor.tres")
	var mud = load(ROOT + "mud.tres")
	for item in [armor, mud]:
		check(item != null and ItemService.base_game_item_set.items.has(item) and ItemService._tiers_data[item.tier][ItemService.TierData.ITEMS].has(item), "item_pool_" + item.my_id)
	if not ProgressData.saved_run_state.get("has_run_state", false):
		check(false, "seed_save")
		finish()
		return
	var restoring = OS.get_environment("THREE_PATHS_PHASE") == "restore"
	RunData.continue_current_run_in_shop()
	if not restoring:
		RunData.remove_all_weapons(0)
		RunData.add_weapon(load(ROOT + "dragon_2.tres"), 0)
		RunData.add_item(armor, 0)
		RunData.add_item(mud, 0)
	var found = false
	for weapon in RunData.players_data[0].weapons:
		if weapon.my_id == load(ROOT + "dragon_2.tres").my_id and weapon.scene != null and weapon.stats != null:
			found = true
	check(found, "weapon_equipped_or_restored")
	check(RunData.get_nb_item(armor.my_id_hash, 0) > 0 and RunData.get_nb_item(mud.my_id_hash, 0) > 0, "items_owned_or_restored")
	get_tree().change_scene(RunData.get_shop_scene_path())
	yield(get_tree().create_timer(1), "timeout")
	var shop = get_tree().current_scene
	if not restoring:
		ProgressData.save_run_state(shop._shop_items, shop._reroll_count, shop._paid_reroll_count, shop._initial_free_rerolls, shop._free_rerolls, shop._item_steals)
		check(ProgressData.saved_run_state.has_run_state, "native_shop_save")
	get_tree().paused = false
	shop._on_GoButton_pressed(0)
	yield(get_tree().create_timer(2), "timeout")
	var battle = get_tree().current_scene
	check(battle is Main, "native_battle")
	if battle is Main:
		yield(check_battle(battle, armor, mud), "completed")
	finish()

func check_battle(battle, armor, mud):
	var runtime = get_parent().get_node_or_null("EarthPathRuntime")
	var attack = false
	var damage = false
	var shield = false
	var field = false
	var roots = false
	var captured_dragon = false
	var captured_roots = false
	var directory = Directory.new()
	directory.make_dir_recursive("user://earth-preview")
	for step in range(250):
		yield(get_tree().create_timer(0.1), "timeout")
		if not is_instance_valid(battle) or not battle is Main:
			break
		for weapon in battle._players[0].current_weapons:
			if weapon.weapon_id == "weapon_ri_earth_dragon" and weapon._nb_shots_taken > 0:
				attack = true
		for weapon in RunData.get_player_weapons_ref(0):
			if weapon.weapon_id == "weapon_ri_earth_dragon" and weapon.dmg_dealt_last_wave > 0:
				damage = true
		if runtime != null and runtime.states.has(0):
			var state = runtime.states[0]
			shield = shield or state.armor_left > 0
			field = field or is_instance_valid(state.field)
			roots = roots or is_instance_valid(state.roots)
		var capture_dragon = false
		for child in battle.get_children():
			var script = child.get_script()
			if script != null and script.resource_path == ROOT + "strike.gd" and child.elapsed > 0.12:
				capture_dragon = true
		var capture_roots = runtime != null and runtime.states.has(0) and is_instance_valid(runtime.states[0].roots) and runtime.states[0].roots.elapsed > 0.1
		if (capture_dragon and not captured_dragon) or (capture_roots and not captured_roots):
			yield(VisualServer, "frame_post_draw")
			var screenshot = get_viewport().get_texture().get_data()
			screenshot.flip_y()
			if screenshot.get_width() > 960:
				screenshot.resize(960, int(round(screenshot.get_height() * 960.0 / screenshot.get_width())), Image.INTERPOLATE_BILINEAR)
			if capture_dragon and not captured_dragon:
				captured_dragon = screenshot.save_png("user://earth-preview/dragon.png") == OK
			if capture_roots and not captured_roots:
				captured_roots = screenshot.save_png("user://earth-preview/roots.png") == OK
		if attack and damage and shield and field and roots and captured_dragon and captured_roots:
			break
	check(attack, "dragon_auto_attack")
	check(damage, "dragon_real_damage")
	check(shield, "armor_active")
	check(field, "mud_active")
	check(roots, "roots_auto_cast")
	if runtime != null:
		RunData.remove_item(mud, 0)
		yield(get_tree(), "physics_frame")
		yield(get_tree(), "physics_frame")
		check(not runtime.states.has(0) or not is_instance_valid(runtime.states[0].roots) or runtime.states[0].roots.is_queued_for_deletion(), "missing_mud_cancels_roots")
		RunData.add_item(mud, 0)
		get_tree().paused = true
		get_tree().change_scene(RunData.get_shop_scene_path())
		for step in range(20):
			yield(get_tree(), "physics_frame")
			if not get_tree().current_scene is Main and runtime.states.empty():
				break
		check(runtime.states.empty() and not TempStats.player_stats[0].has("ri_earth_armor_active"), "scene_exit_cleanup")

func finish():
	trace.store_line("RESULT failures=" + str(failures))
	trace.close()
	get_tree().quit()
