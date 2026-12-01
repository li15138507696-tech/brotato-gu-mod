extends Node
const ROOT = "res://mods-unpacked/Local-Starter/content/"
var trace = File.new()
var failures = 0
var shots = 0
var projectile_hits = 0
var controlled_burst = null
var controlled_target_hits = 0
var fixture_targets = []
func on_projectile_hit(target, damage):
	projectile_hits += 1
	trace.store_line("PROJECTILE_HIT target=%s damage=%s fixture=%s" % [target.name, damage, fixture_targets.has(target)])
	if fixture_targets.has(target): controlled_target_hits += 1
func on_projectile(projectile):
	shots += 1
	if is_instance_valid(controlled_burst):
		controlled_burst.set_process(false)
		controlled_burst.set_physics_process(false)
	if shots <= 8:
		trace.store_line("SHOT pos=%s velocity=%s layer=%s" % [projectile.global_position, projectile.velocity, projectile._hitbox.collision_layer])
	if not projectile.is_connected("hit_something", self, "on_projectile_hit"):
		projectile.connect("hit_something", self, "on_projectile_hit")
func _ready():
	pause_mode = Node.PAUSE_MODE_PROCESS
	call_deferred("run")
func check(ok, label):
	trace.store_line(("PASS " if ok else "FAIL ") + label)
	trace.flush()
	if not ok: failures += 1
func finish():
	trace.store_line("RESULT failures=" + str(failures))
	trace.close()
	get_tree().quit(0 if failures == 0 else 1)
func run():
	yield(get_tree().create_timer(3), "timeout")
	var resume = OS.has_environment("LIGHTNING_RESUME")
	trace.open("user://lightning-" + ("resume" if resume else "shop") + ".txt", File.WRITE)
	check(ProgressData.saved_run_state.get("has_run_state", false), "wave_between_save_exists")
	if failures > 0:
		finish()
		return
	RunData.continue_current_run_in_shop()
	get_tree().change_scene(RunData.get_shop_scene_path())
	yield(get_tree().create_timer(2), "timeout")
	var shop = get_tree().current_scene
	check(shop is Shop, "native_shop")
	if not shop is Shop:
		finish()
		return
	var wing = load(ROOT + "items/lightning_wing.tres")
	if resume:
		var found = []
		for w in RunData.get_player_weapons_ref(0):
			if w.weapon_id == "weapon_ri_thunder_burst": found.append(w.tier)
		found.sort()
		check(found == [0, 1, 2, 3], "restart_burst_ids_and_tiers " + str(found))
		check(RunData.get_nb_item(wing.my_id_hash, 0) == 1, "restart_wing_count")
		check(RunData.get_stat(Keys.stat_speed_hash, 0) == int(OS.get_environment("LIGHTNING_EXPECT_SPEED")), "restart_speed_matches_saved")
		shop._on_GoButton_pressed(0)
		yield(get_tree().create_timer(2), "timeout")
		var battle = get_tree().current_scene
		check(battle is Main, "restart_enters_combat")
		if battle is Main:
			get_tree().paused = false
			ProgressData.settings.manual_aim = false
			ProgressData.settings.manual_aim_on_mouse_press = false
			ProgressData.settings.pause_on_focus_lost = false
			var weapons = battle._players[0].current_weapons
			var burst_scene = false
			for weapon in weapons:
				if weapon.name.find("ThunderBurstGu") >= 0:
					burst_scene = true
					weapon._shooting_behavior.connect("projectile_shot", self, "on_projectile")
			check(burst_scene, "restart_burst_weapon_instantiated")
			var burst = null
			for weapon in weapons:
				if weapon.name.find("ThunderBurstGu") >= 0: burst = weapon
			if is_instance_valid(burst):
				check(burst.get_node("Sprite").image_path.ends_with("thunder_burst_gu_heavy.png"), "combat_burst_uses_heavy_art")
				var old_damage = burst.current_stats.damage
				RunData.add_stat(Keys.stat_elemental_damage_hash, 12, 0)
				burst.init_stats(false)
				check(burst.current_stats.damage > old_damage, "elemental_scaling_test_fixture before=" + str(old_damage) + " after=" + str(burst.current_stats.damage))
				RunData.add_stat(Keys.stat_elemental_damage_hash, -12, 0)
				burst.init_stats(false)
			var shield = null
			for weapon in weapons:
				if weapon.has_method("_activate_shield"): shield = weapon
			check(is_instance_valid(shield) and shield._shield_left > 0 and shield._armor_bonus > 0, "restart_shield_activated")
			# Isolate native auto-targeting: stop new spawns and despawn pre-existing enemies.
			# Weapons are paused only while the positive control is measured.
			battle._entity_spawner.set_physics_process(false)
			for existing in battle._entity_spawner.get_all_enemies(false).duplicate():
				if is_instance_valid(existing) and not existing.dead: existing.despawn()
			for weapon in weapons:
				weapon.set_process(false)
				weapon.set_physics_process(false)
			var targets = []
			for offset in [Vector2(130, 0), Vector2(200, 0)]:
				var enemy = battle._entity_spawner.spawn_entity(load("res://entities/units/enemies/enemy.tscn"), EntitySpawner.SpawnEntityArgs.new(battle._players[0].global_position + offset, EntityType.ENEMY))
				if is_instance_valid(enemy):
					enemy.current_stats = enemy.current_stats.duplicate(false)
					enemy.current_stats.health = 100000
					enemy.set_process(false)
					enemy.set_physics_process(false)
					targets.append(enemy)
			fixture_targets = targets
			check(targets.size() == 2, "spawned_targets=" + str(targets.size()))
			for enemy in targets:
				trace.store_line("TARGET pos=%s hurt=%s layer=%s mask=%s disabled=%s" % [enemy.global_position, enemy._hurtbox.global_position, enemy._hurtbox.collision_layer, enemy._hurtbox.collision_mask, enemy._hurtbox.is_disabled()])
			if targets.size() == 2:
				yield(get_tree().create_timer(0.2), "timeout")
				var control = WeaponServiceExplodeArgs.new()
				control.pos = targets[0].global_position
				control.damage = 20
				control.accuracy = 1.0
				control.crit_chance = 0
				control.crit_damage = 1
				control.from_player_index = 0
				control.burning_data = BurningData.new()
				var explosion = WeaponService.explode(load(ROOT + "weapons/thunder_burst_effect.tres"), control)
				trace.store_line("CONTROL explosion_pos=%s scale=%s hitbox_layer=%s" % [explosion.global_position, explosion.scale, explosion._hitbox.collision_layer])
				yield(get_tree().create_timer(0.1), "timeout")
				check(not explosion._explosion_smoke.emitting, "zero_smoke_does_not_emit")
				yield(get_tree().create_timer(0.3), "timeout")
				var control_hits = 0
				for target in targets:
					trace.store_line("CONTROL target_hp=" + str(target.current_stats.health))
					if target.current_stats.health < 100000: control_hits += 1
					target.current_stats.health = 100000
				check(control_hits == 2, "native_explosion_positive_control_both_targets count=" + str(control_hits))
			if targets.size() == 2 and is_instance_valid(shield):
				shield._activate_shield()
				var before_retaliation = targets[0].current_stats.health
				var hit = TakeDamageArgs.new(-1)
				hit.from = targets[0]
				hit.dodgeable = false
				hit.bypass_invincibility = true
				battle._players[0].take_damage(10, hit)
				check(targets[0].current_stats.health < before_retaliation, "shield_retaliates_on_player_damage")
				targets[0].current_stats.health = 100000
			controlled_burst = burst
			burst.set_process(true)
			burst.set_physics_process(true)
			yield(get_tree().create_timer(4), "timeout")
			check(shots == 1, "one_native_autoaim_projectile shots=" + str(shots))
			check(controlled_target_hits == 1, "projectile_collides_with_fixture_target hits=" + str(controlled_target_hits))
			trace.store_line("TARGETS size=" + str(targets.size()) + " paused=" + str(get_tree().paused) + " projectile_hits=" + str(projectile_hits))
			var hit_count = 0
			for enemy in targets:
				if is_instance_valid(enemy) and enemy.current_stats.health < 100000: hit_count += 1
			check(hit_count == 2, "one_projectile_explosion_hits_both_targets count=" + str(hit_count))
			if is_instance_valid(shield):
				var shield_coef = RunData.get_armor_coef(battle._players[0].current_stats.armor)
				var expired = false
				var renewed = false
				var unshielded_coef = shield_coef
				shield.set_process(true)
				shield.set_physics_process(true)
				for attempt in range(50):
					yield(get_tree().create_timer(0.2), "timeout")
					if shield._shield_left <= 0:
						expired = true
						unshielded_coef = RunData.get_armor_coef(battle._players[0].current_stats.armor)
					elif expired:
						renewed = true
						break
				check(expired and renewed, "shield_natural_expiry_and_renewal")
				check(expired and shield_coef < unshielded_coef, "shield_armor_reduces_damage_coef active=%s inactive=%s" % [shield_coef, unshielded_coef])
		finish()
		return
	ItemService.init_unlocked_pool()
	for i in range(1, 5):
		var w = load(ROOT + "weapons/thunder_burst_" + str(i) + ".tres")
		check(ItemService.base_game_item_set.weapons.has(w), "registered_burst_tier_" + str(i))
		check(ItemService._tiers_data[w.tier][ItemService.TierData.WEAPONS].has(w), "unlocked_pool_burst_tier_" + str(i))
	check(ItemService.base_game_item_set.items.has(wing), "registered_wing")
	check(ItemService._tiers_data[wing.tier][ItemService.TierData.ITEMS].has(wing), "unlocked_pool_wing")
	check(wing.max_nb == 1 and wing.effects[0].value == 12, "wing_resource_cap_and_speed")
	RunData.remove_all_weapons(0)
	while RunData.get_nb_item(wing.my_id_hash, 0) > 0:
		RunData.remove_item(wing, 0)
	RunData.add_gold(10000, 0)
	trace.store_line("FIXTURE 10000 gold; offers injected; no production changes")
	var speed_before = RunData.get_stat(Keys.stat_speed_hash, 0)
	for name in ["weapons/thunder_burst_1", "weapons/thunder_burst_2", "weapons/thunder_burst_3", "weapons/thunder_burst_4", "weapons/thunder_shield_1", "items/lightning_wing"]:
		var item = load(ROOT + name + ".tres")
		var container = shop._get_shop_items_container(0)
		shop._shop_items[0] = [[item, RunData.current_wave]]
		container.set_shop_items(shop._shop_items[0])
		var card = container._shop_items[0]
		var gold = RunData.get_player_currency(0)
		var price = card.value
		card._on_BuyButton_pressed()
		yield(get_tree().create_timer(0.2), "timeout")
		check(RunData.get_player_currency(0) == gold - price and not card.active, "native_purchase_" + name + " price=" + str(price))
	check(RunData.get_nb_item(wing.my_id_hash, 0) == 1, "wing_purchased_count")
	var limits = ItemService.get_limited_items(RunData.players_data[0].items)
	check(limits.has(wing.my_id_hash) and limits[wing.my_id_hash][1] >= limits[wing.my_id_hash][0].max_nb, "wing_native_pool_cap_reached")
	var speed = RunData.get_stat(Keys.stat_speed_hash, 0)
	check(speed - speed_before == 12, "wing_speed_delta_12 before=" + str(speed_before) + " after=" + str(speed))
	trace.store_line("SAVED_SPEED " + str(speed))
	ProgressData.save_run_state(shop._shop_items, shop._reroll_count, shop._paid_reroll_count, shop._initial_free_rerolls, shop._free_rerolls, shop._item_steals)
	finish()
