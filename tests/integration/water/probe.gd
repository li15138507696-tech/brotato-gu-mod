extends Node

const ROOT = "res://mods-unpacked/Local-Starter/paths/water/"
var trace = File.new()
var failures = 0

func _ready():
	pause_mode = Node.PAUSE_MODE_PROCESS
	AudioServer.set_bus_mute(0, true)
	trace.open("user://water-integration.txt", File.WRITE)
	trace.store_line("READY_ENEMY_SCENE_CACHED=" + str(ResourceLoader.has_cached("res://entities/units/enemies/enemy.tscn")))
	trace.flush()
	call_deferred("run")

func check(condition, label):
	trace.store_line(("PASS " if condition else "FAIL ") + label)
	trace.flush()
	if not condition:
		failures += 1

func run():
	yield(get_tree().create_timer(3), "timeout")
	if OS.get_environment("WATER_TIDE_DIAGNOSTIC") == "1":
		yield(capture_tide_diagnostic(), "completed")
		finish()
		return
	check(ResourceLoader.exists(ROOT + "tide_cast.gd"), "tide_cast_exists")
	for quality in range(1, 5):
		var resource = load(ROOT + "weapon_" + str(quality) + ".tres")
		check(resource != null and ItemService.base_game_item_set.weapons.has(resource), "registered_" + str(quality))
		if resource != null:
			check(ItemService._tiers_data[resource.tier][ItemService.TierData.WEAPONS].has(resource), "shop_pool_" + str(quality))
			var copy = resource.duplicate()
			copy.deserialize_and_merge(resource.serialize())
			check(copy.weapon_id == resource.weapon_id and copy.stats != null and copy.scene != null, "serialization_" + str(quality))
			if quality < 4:
				check(ItemService.get_combined_weapon(resource, resource, 0) == load(ROOT + "weapon_" + str(quality + 1) + ".tres"), "combine_" + str(quality))
	var saved_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("en")
	for desc in ["description.tres", "arrow_description.tres", "dragon_description.tres"]:
		var label = load(ROOT + desc).text_key
		check(TranslationServer.translate(label).find("20% slow") >= 0, "english_slow_description " + desc)
	TranslationServer.set_locale(saved_locale)
	var projectile = load(ROOT + "projectile.tscn").instance()
	check(projectile != null, "projectile_scene")
	check(projectile.get_node("Sprite").water_file == "water_projectile_v2.png", "water_projectile_asset_selected")
	var water_weapon = load(ROOT + "weapon.tscn").instance()
	check(water_weapon.get_node("Sprite").water_file == "water_gu_v2.png", "water_body_asset_selected")
	water_weapon.free()
	projectile.free()
	if not ProgressData.saved_run_state.get("has_run_state", false):
		check(false, "isolated_seed_save")
		finish()
		return
	RunData.continue_current_run_in_shop()
	RunData.remove_all_weapons(0)
	RunData.add_weapon(load(ROOT + "weapon_1.tres"), 0)
	RunData.add_weapon(load(ROOT + "arrow_1.tres"), 0)
	RunData.add_weapon(load(ROOT + "dragon_1.tres"), 0)
	if OS.get_environment("WATER_CAPTURE") == "1":
		RunData.add_item(load(ROOT + "armor.tres"), 0)
	get_tree().change_scene(RunData.get_shop_scene_path())
	yield(get_tree().create_timer(1), "timeout")
	get_tree().paused = false
	get_tree().current_scene._on_GoButton_pressed(0)
	yield(get_tree().create_timer(0.2 if OS.get_environment("WATER_CAPTURE") == "1" else 2.0), "timeout")
	var battle = get_tree().current_scene
	check(battle is Main, "native_battle")
	if not battle is Main:
		finish()
		return
	var player = battle._players[0]
	var source = null
	var dragon = null
	for weapon in player.current_weapons:
		if weapon.weapon_id == "weapon_ri_water_surge":
			source = weapon
		if weapon.weapon_id == "weapon_ri_three_claw_water_dragon":
			dragon = weapon
	check(is_instance_valid(source) and is_instance_valid(dragon) and player.current_weapons.size() == 3, "native_equipped")
	if not is_instance_valid(source) or not is_instance_valid(dragon):
		finish()
		return
	check(source.get_node("Sprite").texture != null, "water_body_texture_loaded")
	var effect = load(ROOT + "impact.gd").new()
	battle.add_child(effect)
	yield(get_tree().create_timer(0.4), "timeout")
	check(not is_instance_valid(effect), "impact_expires")
	if OS.get_environment("WATER_CAPTURE") == "1":
		yield(capture_battle(battle, player), "completed")
		RunData.remove_item(load(ROOT + "armor.tres"), 0)
	for weapon in player.current_weapons:
		weapon.set_physics_process(false)
	battle._entity_spawner.set_physics_process(false)
	for enemy in battle._entity_spawner.get_all_enemies(false).duplicate():
		if is_instance_valid(enemy) and not enemy.dead:
			enemy.despawn()
	var targets = []
	for offset in [Vector2(80, 0), Vector2(110, 0), Vector2(120, 15), Vector2(130, -15), Vector2(140, 0), Vector2(40, 0), Vector2(80, 90)]:
		var enemy = battle._entity_spawner.spawn_entity(load("res://entities/units/enemies/enemy.tscn"), EntitySpawner.SpawnEntityArgs.new(player.global_position + offset, EntityType.ENEMY))
		enemy.current_stats = enemy.current_stats.duplicate(false)
		enemy.current_stats.health = 100000
		enemy.decaying_bonus_speed = 0.0
		enemy._slow_hold_remaining = 0.0
		enemy.set_process(false)
		enemy.set_physics_process(false)
		targets.append(enemy)
	RunData.add_item(load(ROOT + "armor.tres"), 0)
	var tide = load(ROOT + "tide_cast.gd").new()
	battle.add_child(tide)
	tide.setup(battle, player, Vector2.RIGHT)
	tide.set_physics_process(false)
	var tide_health = targets[0].current_stats.health
	tide._physics_process(0.25)
	var tide_out = targets[0].current_stats.health
	check(tide_out < tide_health and targets[0].knockback_vector.x > 0, "tide_out_damage_push")
	tide._physics_process(0.01)
	check(targets[0].current_stats.health == tide_out, "tide_out_no_repeat")
	tide._physics_process(0.74)
	tide._physics_process(0.76)
	check(targets[0].current_stats.health < tide_out and targets[0].knockback_vector.x < 0, "tide_return_damage_pull")
	var tide_back = targets[0].current_stats.health
	tide._physics_process(0.01)
	check(targets[0].current_stats.health == tide_back, "tide_return_no_repeat")
	tide.queue_free()
	check(not tide.eligible(null), "tide_invalid_filter")
	targets[0]._is_charmed = true
	check(not tide.eligible(targets[0]), "tide_charmed_filter")
	targets[0]._is_charmed = false
	check(tide.has_components(player), "tide_same_player_components")
	var expired = load(ROOT + "tide_cast.gd").new()
	battle.add_child(expired)
	expired.setup(battle, player, Vector2.RIGHT)
	expired._physics_process(2.0)
	check(expired.is_queued_for_deletion(), "tide_expires")
	var missing = load(ROOT + "tide_cast.gd").new()
	battle.add_child(missing)
	missing.setup(battle, player, Vector2.RIGHT)
	player.current_weapons.erase(source)
	check(not missing.has_components(player), "tide_missing_weapon_filter")
	missing._physics_process(0.01)
	check(missing.is_queued_for_deletion(), "tide_missing_weapon_cleanup")
	player.current_weapons.append(source)
	var runtime = get_tree().root.find_node("WaterArmorRuntime", true, false)
	check(is_instance_valid(runtime), "tide_runtime_present")
	if is_instance_valid(runtime):
		runtime.clear_tides()
		runtime.update_tides(0.0)
		var automatic = runtime.tide_states.get(player.player_index, {}).get("cast", null)
		check(is_instance_valid(automatic), "tide_auto_activation")
		if is_instance_valid(automatic):
			var cooldown = runtime.tide_states[player.player_index].cooldown
			runtime.update_tides(0.1)
			check(runtime.tide_states[player.player_index].cast == automatic and cooldown > 11.9, "tide_cooldown_no_overlap")
			var paused_elapsed = automatic.elapsed
			get_tree().paused = true
			yield(get_tree().create_timer(0.2), "timeout")
			check(automatic.elapsed == paused_elapsed, "tide_pause_freezes")
			get_tree().paused = false
	RunData.remove_item(load(ROOT + "armor.tres"), 0)
	if is_instance_valid(runtime):
		runtime.update_tides(0.0)
		check(not runtime.tide_states.has(player.player_index), "tide_missing_armor_cleanup")
	for target in targets:
		target.current_stats.health = 100000
		target.decaying_bonus_speed = 0.0
		target._slow_hold_remaining = 0.0
	projectile = load(ROOT + "projectile.tscn").instance()
	battle.add_child(projectile)
	projectile.set_physics_process(false)
	var splash_speed_before = targets[1].get_move_speed()
	projectile.apply_splash(targets[0], 20, source, Vector2.RIGHT, battle)
	check(targets[1].get_move_speed() < splash_speed_before, "splash_success_reduces_speed")
	check(targets[1].current_stats.health < 100000 and targets[2].current_stats.health < 100000 and targets[3].current_stats.health < 100000, "nearest_three_splash")
	check(targets[4].current_stats.health == 100000 and targets[5].current_stats.health == 100000 and targets[6].current_stats.health == 100000, "cap_and_fan")
	var after = targets[1].current_stats.health
	projectile.apply_splash(targets[0], 20, source, Vector2.RIGHT, battle)
	check(targets[1].current_stats.health == after, "no_repeat_splash")
	var primary = load(ROOT + "projectile.tscn").instance()
	battle.add_child(primary)
	primary.shoot_ex(source, targets[5].global_position, Vector2.RIGHT * 100.0, 0.0, source.current_stats, Keys.empty_hash, [], Hitbox.HitboxArgs.new(), Vector2.ZERO)
	primary.set_physics_process(false)
	primary._piercing = 1
	var primary_speed = targets[5].get_move_speed()
	var primary_health = targets[5].current_stats.health
	targets[5].hurt_area_entered_deferred(primary._hitbox)
	check(targets[5].current_stats.health < primary_health and targets[5].get_move_speed() < primary_speed, "surge_primary_actual_damage_and_speed")
	var arrow = load(ROOT + "arrow_projectile.tscn").instance()
	battle.add_child(arrow)
	arrow.shoot_ex(source, targets[4].global_position, Vector2.RIGHT * 100.0, 0.0, source.current_stats, Keys.empty_hash, [], Hitbox.HitboxArgs.new(), Vector2.ZERO)
	arrow.set_physics_process(false)
	arrow._piercing = 1
	var arrow_speed = targets[4].get_move_speed()
	var arrow_health = targets[4].current_stats.health
	targets[4].hurt_area_entered_deferred(arrow._hitbox)
	check(targets[4].current_stats.health < arrow_health and targets[4].get_move_speed() < arrow_speed, "arrow_actual_damage_and_speed")
	var no_damage_before = targets[4].decaying_bonus_speed
	arrow._piercing = 1
	arrow._on_Hitbox_hit_something(targets[4], 0)
	check(targets[4].decaying_bonus_speed == no_damage_before, "arrow_zero_damage_does_not_slow")
	var dragon_target = targets[6]
	dragon_target.global_position = player.global_position + Vector2(10, -24)
	var dragon_speed = dragon_target.get_move_speed()
	var dragon_health = dragon_target.current_stats.health
	var cast = load(ROOT + "dragon_cast.gd").new()
	battle.add_child(cast)
	cast.setup(battle, player, dragon, 0.0)
	cast._physics_process(0.01)
	check(dragon_target.current_stats.health < dragon_health and dragon_target.get_move_speed() < dragon_speed, "dragon_sweep_actual_damage_and_speed")
	cast.queue_free()
	var slow_target = targets[6]
	slow_target.decaying_bonus_speed = 0.0
	slow_target._slow_hold_remaining = 0.0
	var baseline_speed = slow_target.get_move_speed()
	var slow_amount = max(1, int(slow_target.current_stats.speed * 0.2))
	slow_target.add_decaying_speed(-slow_amount, true, 2.0)
	var first_slow_speed = slow_target.get_move_speed()
	slow_target.add_decaying_speed(-slow_amount, true, 2.0)
	var second_slow_speed = slow_target.get_move_speed()
	check(first_slow_speed < baseline_speed, "native_slow_reduces_actual_move_speed")
	check(second_slow_speed < first_slow_speed, "native_repeated_slow_stacks")
	trace.store_line("NATIVE_SPEED baseline=" + str(baseline_speed) + " first=" + str(first_slow_speed) + " second=" + str(second_slow_speed))
	var native_before_water = targets[5].get_move_speed()
	load(ROOT + "slow.gd").apply(targets[5])
	check(targets[5].get_move_speed() < native_before_water, "water_stacks_with_existing_native_slow")
	var after_water = targets[4].get_move_speed()
	targets[4].add_decaying_speed(-int(targets[4].current_stats.speed * 0.15), true, 0.4)
	check(targets[4].get_move_speed() < after_water, "native_ice_slow_stacks_after_water")
	var before_charm = targets[4].decaying_bonus_speed
	targets[4]._is_charmed = true
	load(ROOT + "slow.gd").apply(targets[4])
	check(targets[4].decaying_bonus_speed == before_charm, "water_skips_charmed_target")
	targets[4]._is_charmed = false
	check(targets[3].decaying_bonus_speed < 0, "charm_fixture_has_water_slow")
	targets[3].add_decaying_speed(-int(targets[3].current_stats.speed * 0.15), true, 3.0)
	var before_charm_bonus = targets[3].decaying_bonus_speed
	var before_charm_hold = targets[3]._slow_hold_remaining
	var charm = load("res://effect_behaviors/enemies/charm_enemy_effect_behavior.tscn").instance().init(targets[3])
	targets[3].effect_behaviors.add_child(charm)
	targets[3].set_charmed(0)
	check(targets[3]._is_charmed and targets[3].decaying_bonus_speed == before_charm_bonus and targets[3]._slow_hold_remaining == before_charm_hold, "charm_preserves_existing_shared_native_slow")
	var paused_hold = targets[1]._slow_hold_remaining
	targets[1]._can_move = false
	targets[1].set_physics_process(true)
	get_tree().paused = true
	yield(get_tree().create_timer(0.4), "timeout")
	check(abs(targets[1]._slow_hold_remaining - paused_hold) < 0.001, "native_hold_pauses")
	get_tree().paused = false
	yield(get_tree().create_timer(2.8), "timeout")
	check(targets[1]._slow_hold_remaining <= 0 and targets[1].decaying_bonus_speed == 0.0, "native_slow_eventually_decays")
	var pooled_id = targets[4].get_instance_id()
	var pooled_bonus = targets[4].decaying_bonus_speed
	var pooled_hold = targets[4]._slow_hold_remaining
	targets[4].despawn()
	var reused = battle._entity_spawner.spawn_entity(load("res://entities/units/enemies/enemy.tscn"), EntitySpawner.SpawnEntityArgs.new(player.global_position + Vector2(250, 0), EntityType.ENEMY))
	trace.store_line("POOL reused=" + str(reused.get_instance_id() == pooled_id) + " native_bonus=" + str(reused.decaying_bonus_speed) + " native_hold=" + str(reused._slow_hold_remaining))
	check(reused.get_instance_id() == pooled_id and reused.decaying_bonus_speed == pooled_bonus and reused._slow_hold_remaining == pooled_hold, "water_pool_matches_native_preservation")
	var native_target = battle._entity_spawner.spawn_entity(load("res://entities/units/enemies/enemy.tscn"), EntitySpawner.SpawnEntityArgs.new(player.global_position + Vector2(280, 0), EntityType.ENEMY))
	native_target.set_physics_process(false)
	native_target.decaying_bonus_speed = 0.0
	native_target._slow_hold_remaining = 0.0
	native_target.add_decaying_speed(-int(native_target.current_stats.speed * 0.2), true, 2.0)
	var native_id = native_target.get_instance_id()
	var native_bonus = native_target.decaying_bonus_speed
	var native_hold = native_target._slow_hold_remaining
	native_target.despawn()
	var native_reused = battle._entity_spawner.spawn_entity(load("res://entities/units/enemies/enemy.tscn"), EntitySpawner.SpawnEntityArgs.new(player.global_position + Vector2(260, 0), EntityType.ENEMY))
	check(native_reused.get_instance_id() == native_id and native_reused.decaying_bonus_speed == native_bonus and native_reused._slow_hold_remaining == native_hold, "native_only_pool_preserves_shared_slow")
	targets[1]._is_charmed = true
	check(not projectile.eligible(targets[1]), "charmed_filter")
	targets[1]._is_charmed = false
	projectile.queue_free()
	primary.queue_free()
	arrow.queue_free()
	for enemy in battle._entity_spawner.get_all_enemies(false).duplicate():
		if is_instance_valid(enemy) and not enemy.dead:
			enemy.despawn()
	if is_instance_valid(runtime):
		runtime.set_physics_process(false)
	player.global_position = ZoneService.get_current_zone_rect().get_center()
	RunData.add_item(load(ROOT + "armor.tres"), 0)
	var moving = battle._entity_spawner.spawn_entity(load("res://entities/units/enemies/enemy.tscn"), EntitySpawner.SpawnEntityArgs.new(player.global_position + Vector2(140, 0), EntityType.ENEMY))
	moving.current_stats = moving.current_stats.duplicate(false)
	moving.current_stats.health = 100000
	moving._can_move = false
	moving.set_physics_process(true)
	var motion_tide = load(ROOT + "tide_cast.gd").new()
	battle.add_child(motion_tide)
	motion_tide.setup(battle, player, Vector2.RIGHT)
	motion_tide.set_physics_process(false)
	var start_x = moving.global_position.x
	motion_tide.hit_interval(0.0, 200.0, 0)
	yield(get_tree().create_timer(0.12), "timeout")
	var pushed_x = moving.global_position.x
	trace.store_line("TIDE_MOTION start=" + str(start_x) + " pushed=" + str(pushed_x) + " vector=" + str(moving.knockback_vector))
	check(pushed_x > start_x, "tide_actual_outward_displacement")
	var current_x = moving.global_position.x - motion_tide.global_position.x
	motion_tide.hit_interval(current_x - 10.0, current_x + 10.0, 1)
	yield(get_tree().create_timer(0.12), "timeout")
	trace.store_line("TIDE_MOTION returned=" + str(moving.global_position.x))
	check(moving.global_position.x < pushed_x, "tide_actual_return_displacement")
	motion_tide.queue_free()
	RunData.remove_item(load(ROOT + "armor.tres"), 0)
	if is_instance_valid(runtime):
		runtime.set_physics_process(true)
	finish()

func capture_tide_diagnostic():
	var layer = CanvasLayer.new()
	layer.layer = 100
	get_tree().root.add_child(layer)
	var background = ColorRect.new()
	background.color = Color(0.17, 0.16, 0.14, 1.0)
	background.rect_size = Vector2(10000, 10000)
	layer.add_child(background)
	var tide = load(ROOT + "tide_cast.gd").new()
	layer.add_child(tide)
	tide.set_physics_process(false)
	tide.position = Vector2(get_viewport().size.x * 0.27, get_viewport().size.y * 0.5)
	tide.scale = Vector2(1.5, 1.5)
	Directory.new().make_dir_recursive("user://tide-diagnostic")
	for frame in range(40):
		tide.elapsed = frame * 0.05
		tide.update()
		yield(VisualServer, "frame_post_draw")
		var screenshot = get_viewport().get_texture().get_data()
		screenshot.flip_y()
		screenshot.save_png("user://tide-diagnostic/frame-%02d.png" % frame)
	trace.store_line("DIAGNOSTIC actual tide_cast draw frames=40 step=0.05")
	layer.queue_free()

func capture_battle(battle, player):
	Directory.new().make_dir_recursive("user://water-surge-preview")
	var saw_projectile = false
	var saw_impact = false
	var saw_tide = false
	for frame in range(180):
		yield(get_tree().create_timer(0.067), "timeout")
		if not is_instance_valid(battle) or not is_instance_valid(player):
			break
		for projectile in battle._player_projectiles.get_children():
			if projectile.visible and projectile.get_script() != null and projectile.get_script().resource_path == ROOT + "projectile.gd":
				saw_projectile = true
		for child in battle.get_children():
			if child.get_script() != null and child.get_script().resource_path == ROOT + "impact.gd":
				saw_impact = true
			if child.get_script() != null and child.get_script().resource_path == ROOT + "tide_cast.gd":
				saw_tide = true
				trace.store_line("TIDE_FRAME " + str(frame) + " elapsed=" + str(child.elapsed))
		yield(VisualServer, "frame_post_draw")
		var screenshot = get_viewport().get_texture().get_data()
		screenshot.flip_y()
		if screenshot.get_width() > 960:
			screenshot.resize(960, int(round(screenshot.get_height() * 960.0 / screenshot.get_width())), Image.INTERPOLATE_BILINEAR)
		screenshot.save_png("user://water-surge-preview/frame-%04d.png" % frame)
	check(saw_projectile, "capture_natural_projectile")
	check(saw_impact, "capture_natural_impact")
	check(saw_tide, "capture_natural_tide")

func finish():
	trace.store_line("RESULT failures=" + str(failures))
	trace.close()
	call_deferred("finish_after_scene_cleanup")

func finish_after_scene_cleanup():
	var scene = get_tree().current_scene
	if is_instance_valid(scene):
		scene.queue_free()
		yield(get_tree(), "idle_frame")
		yield(get_tree(), "idle_frame")
	get_tree().quit(0 if failures == 0 else 1)
