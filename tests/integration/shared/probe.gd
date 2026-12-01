extends Node

const ROOT = "res://mods-unpacked/Local-Starter/"
const WEAPONS = ["paths/sword/weapon_2.tres", "paths/poison/weapon_2.tres", "content/weapons/thunder_burst_2.tres", "content/weapons/thunder_shield_2.tres"]
const ITEMS = ["paths/sword/sharp_item.tres", "paths/sword/sheath_item.tres", "content/items/lightning_wing.tres"]
var trace = File.new()
var failures = 0

func _enter_tree():
	AudioServer.set_bus_mute(0, true)

func _ready():
	pause_mode = Node.PAUSE_MODE_PROCESS
	trace.open("user://three-paths-" + OS.get_environment("THREE_PATHS_PHASE") + ".txt", File.WRITE)
	check(AudioServer.is_bus_mute(0), "master_muted")
	call_deferred("run")

func check(ok, label):
	trace.store_line(("PASS " if ok else "FAIL ") + label)
	trace.flush()
	if not ok: failures += 1

func run():
	yield(get_tree().create_timer(3), "timeout")
	var set = ItemService.base_game_item_set
	for path in WEAPONS:
		var weapon = load(ROOT + path)
		var ready = weapon != null and set.weapons.has(weapon) and weapon.scene != null and weapon.stats != null
		check(ready, "registered " + path)
		if ready:
			check(ItemService._tiers_data[weapon.tier][ItemService.TierData.WEAPONS].has(weapon), "shop_pool " + path)
	for path in ITEMS:
		var item = load(ROOT + path)
		var ready = item != null and set.items.has(item)
		check(ready, "registered " + path)
		if ready:
			check(ItemService._tiers_data[item.tier][ItemService.TierData.ITEMS].has(item), "shop_pool " + path)
	if not ProgressData.saved_run_state.get("has_run_state", false):
		check(false, "seed_save")
		finish()
		return
	RunData.continue_current_run_in_shop()
	var restoring = OS.get_environment("THREE_PATHS_PHASE") == "restore"
	if not restoring:
		RunData.remove_all_weapons(0)
		for path in WEAPONS: RunData.add_weapon(load(ROOT + path), 0)
		for path in ITEMS: RunData.add_item(load(ROOT + path), 0)
	for path in WEAPONS:
		var template = load(ROOT + path)
		var found = false
		for weapon in RunData.players_data[0].weapons:
			if weapon.my_id == template.my_id and weapon.tier == template.tier and weapon.scene != null and weapon.stats != null: found = true
		check(found, "equipped_or_restored " + path)
	for path in ITEMS:
		var item = load(ROOT + path)
		check(RunData.get_nb_item(item.my_id_hash, 0) > 0, "owned_or_restored " + path)
	get_tree().change_scene(RunData.get_shop_scene_path())
	yield(get_tree().create_timer(1), "timeout")
	var shop = get_tree().current_scene
	if not restoring:
		var poison = null
		for weapon in RunData.players_data[0].weapons:
			if weapon.weapon_id == "weapon_ri_poison": poison = weapon
		if poison != null:
			var gold_before = RunData.get_player_currency(0)
			shop._on_item_discard_button_pressed(poison, 0)
			check(not RunData.players_data[0].weapons.has(poison) and RunData.get_player_currency(0) > gold_before, "poison_native_shop_recycle")
			RunData.add_gold(10000, 0)
			var container = shop._get_shop_items_container(0)
			shop._shop_items[0] = [[load(ROOT + WEAPONS[1]), RunData.current_wave]]
			container.set_shop_items(shop._shop_items[0])
			var card = container._shop_items[0]
			gold_before = RunData.get_player_currency(0)
			var price = card.value
			card._on_BuyButton_pressed()
			yield(get_tree().create_timer(0.2), "timeout")
			var purchased = false
			for weapon in RunData.players_data[0].weapons:
				if weapon.weapon_id == "weapon_ri_poison" and weapon.tier == 1: purchased = true
			check(purchased and not card.active and RunData.get_player_currency(0) == gold_before - price, "poison_native_shop_purchase")
		else:
			check(false, "poison_shop_inventory")
		ProgressData.save_run_state(shop._shop_items, shop._reroll_count, shop._paid_reroll_count, shop._initial_free_rerolls, shop._free_rerolls, shop._item_steals)
		check(ProgressData.saved_run_state.has_run_state, "native_shop_save")
	get_tree().paused = false
	shop._on_GoButton_pressed(0)
	yield(get_tree().create_timer(2), "timeout")
	var battle = get_tree().current_scene
	if not battle is Main:
		check(false, "native_battle")
		finish()
		return
	check(true, "native_battle")
	var runtime = get_parent().get_node_or_null("LightningPolarityRuntime")
	check(runtime != null and runtime.has_components(0), "lightning_components")
	var sword_seen = false
	var poison_seen = false
	var lightning_seen = false
	var natural_seen = false
	for step in range(250):
		yield(get_tree().create_timer(0.1), "timeout")
		if not is_instance_valid(battle) or not battle is Main: break
		if battle._entity_spawner.get_all_enemies(false).size() > 0: natural_seen = true
		for weapon in battle._players[0].current_weapons:
			if weapon.weapon_id == "weapon_ri_sword_gu" and is_instance_valid(weapon.active_cast): sword_seen = true
			if weapon.weapon_id == "weapon_ri_poison" and is_instance_valid(weapon.poison_runtime): poison_seen = true
		if runtime != null and runtime.states.has(0) and is_instance_valid(runtime.states[0].cast): lightning_seen = true
		if natural_seen and sword_seen and poison_seen and lightning_seen: break
	check(natural_seen, "natural_enemies")
	check(sword_seen, "sword_auto_cast")
	check(poison_seen, "poison_auto_cast")
	check(lightning_seen, "lightning_auto_cast")
	if runtime != null:
		RunData.remove_item(load(ROOT + ITEMS[2]), 0)
		yield(get_tree(), "physics_frame")
		yield(get_tree(), "physics_frame")
		check(not runtime.states.has(0), "sale_cancels_lightning")
		RunData.add_item(load(ROOT + ITEMS[2]), 0)
	var poison_runtime = null
	for weapon in battle._players[0].current_weapons:
		if weapon.weapon_id == "weapon_ri_poison": poison_runtime = weapon.poison_runtime
	get_tree().change_scene(RunData.get_shop_scene_path())
	yield(get_tree(), "idle_frame")
	yield(get_tree(), "idle_frame")
	check(not is_instance_valid(poison_runtime), "poison_runtime_cleared_on_wave_scene_change")
	finish()

func finish():
	trace.store_line("RESULT failures=" + str(failures))
	trace.close()
	get_tree().quit()
