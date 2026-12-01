extends Node

const ROOT = "res://mods-unpacked/Local-Starter/paths/poison/"
var trace = File.new()
var failures = 0
var events = []

func _enter_tree():
	AudioServer.set_bus_mute(0, true)

func _ready():
	trace.open("user://poison-integration.txt", File.WRITE)
	check(AudioServer.is_bus_mute(0), "master_muted")
	call_deferred("run")

func check(condition, label):
	trace.store_line(("PASS " if condition else "FAIL ") + label)
	trace.flush()
	if not condition:
		failures += 1

func on_event(event_name, data):
	events.append({"name": event_name, "data": data})
	trace.store_line("EVENT " + event_name + " " + str(data))
	trace.flush()

func run():
	yield(get_tree().create_timer(3), "timeout")
	var item_set = ItemService.base_game_item_set
	for quality in range(1, 5):
		var resource = load(ROOT + "weapon_" + str(quality) + ".tres")
		check(resource != null and item_set.weapons.has(resource), "registered_" + str(quality))
		if resource != null:
			var copy = resource.duplicate()
			copy.deserialize_and_merge(resource.serialize())
			check(copy.weapon_id == resource.weapon_id and copy.stats != null and copy.scene != null, "serialized_" + str(quality))
			check(ItemService._tiers_data[resource.tier][ItemService.TierData.WEAPONS].has(resource), "shop_pool_" + str(quality))
			if quality < 4:
				check(ItemService.get_combined_weapon(resource, resource, 0) == load(ROOT + "weapon_" + str(quality + 1) + ".tres"), "upgrade_" + str(quality))
	if not ProgressData.saved_run_state.get("has_run_state", false):
		check(false, "seed_save")
		finish()
		return
	RunData.continue_current_run_in_shop()
	RunData.remove_all_weapons(0)
	RunData.add_weapon(load(ROOT + "weapon_1.tres"), 0)
	get_tree().change_scene(RunData.get_shop_scene_path())
	yield(get_tree().create_timer(1), "timeout")
	get_tree().paused = false
	get_tree().current_scene._on_GoButton_pressed(0)
	yield(get_tree().create_timer(2), "timeout")
	var battle = get_tree().current_scene
	if not battle is Main:
		check(false, "native_battle")
		finish()
		return
	var player = battle._players[0]
	check(player.current_weapons.size() == 1 and player.current_weapons[0].weapon_id == "weapon_ri_poison", "equipped_native_weapon")
	if player.current_weapons.size() != 1:
		finish()
		return
	var source = player.current_weapons[0]
	if OS.get_environment("POISON_INTEGRATION_MODE") == "natural":
		var observed = false
		for attempt in range(240):
			yield(get_tree().create_timer(0.1), "timeout")
			if is_instance_valid(source.poison_runtime):
				observed = true
				break
		check(observed, "natural_auto_shoot")
		finish()
		return
	source.set_physics_process(false)
	battle._entity_spawner.set_physics_process(false)
	for enemy in battle._entity_spawner.get_all_enemies(false).duplicate():
		if is_instance_valid(enemy) and not enemy.dead:
			enemy.despawn()
	var targets = []
	for offset in [Vector2(80, 0), Vector2(155, 0), Vector2(230, 0), Vector2(420, 0)]:
		var enemy = battle._entity_spawner.spawn_entity(load("res://entities/units/enemies/enemy.tscn"), EntitySpawner.SpawnEntityArgs.new(player.global_position + offset, EntityType.ENEMY))
		enemy.current_stats = enemy.current_stats.duplicate(false)
		enemy.current_stats.health = 100000
		enemy.set_process(false)
		enemy.set_physics_process(false)
		targets.append(enemy)
	var health_before = targets[0].current_stats.health
	source.shoot()
	var poison = source.poison_runtime
	check(is_instance_valid(poison), "native_shoot_attaches")
	if not is_instance_valid(poison):
		finish()
		return
	poison.set_process(false)
	poison.connect("event", self, "on_event")
	var target_id = targets[0].get_instance_id()
	check(poison.infected.has(target_id), "nearest_target")
	check(targets[0].current_stats.health < health_before, "immediate_damage")
	poison.advance(0.5, battle)
	check(events.size() > 0 and events[0].name == "TICK" and events[0].data.actual > 0 and events[0].data.bonus == 0, "periodic_damage")
	source.shoot()
	source.shoot()
	poison.advance(0.5, battle)
	var last_bonus = false
	for record in events:
		if record.name == "TICK" and record.data.id == target_id and record.data.stacks == 3 and record.data.bonus > 0 and record.data.actual > 0:
			last_bonus = true
	check(last_bonus, "three_stack_bonus")
	check(poison.infected[target_id].stacks == 3, "stack_cap")
	check(poison.infected.has(targets[1].get_instance_id()), "nearby_transmission")
	check(not poison.infected.has(targets[3].get_instance_id()), "range_limit")
	poison.advance(8.1, battle)
	check(not poison.infected.has(target_id), "expiry")
	poison.apply_hit(targets[0])
	targets[0].despawn()
	check(not poison.infected.has(target_id), "death_clears_before_pool_reuse")
	var queued_target = targets[3]
	poison.apply_hit(queued_target)
	var queued_id = queued_target.get_instance_id()
	var queued_stacks = poison.infected[queued_id].stacks
	queued_target.queue_free()
	check(not poison.apply_hit(queued_target) and poison.infected[queued_id].stacks == queued_stacks, "queued_target_cannot_stack")
	var runtime_script = load(ROOT + "poison.gd")
	var delayed = runtime_script.new()
	source.add_child(delayed)
	delayed.setup(battle, source, player)
	delayed.set_process(false)
	targets[1].global_position = player.global_position + Vector2(500, 0)
	targets[2].global_position = player.global_position + Vector2(800, 0)
	delayed.apply_hit(targets[1])
	delayed.advance(0.7, battle)
	targets[2].global_position = targets[1].global_position + Vector2(70, 0)
	delayed.advance(0.2, battle)
	check(delayed.infected.has(targets[2].get_instance_id()), "late_nearby_transmission")
	targets[2]._prevent_targeting = true
	check(not delayed.apply_hit(targets[2]), "untargetable_enemy_rejected")
	targets[2]._prevent_targeting = false
	battle._entity_spawner.emit_signal("enemy_respawned", targets[2])
	check(not delayed.infected.has(targets[2].get_instance_id()), "respawn_signal_clears_stale_state")
	delayed.queue_free()
	var transition_poison = runtime_script.new()
	source.add_child(transition_poison)
	transition_poison.setup(battle, source, player)
	transition_poison.apply_hit(targets[1])
	var replacement_scene = Node.new()
	get_tree().root.add_child(replacement_scene)
	get_tree().current_scene = replacement_scene
	transition_poison._process(0.5)
	check(transition_poison.is_queued_for_deletion() and transition_poison.infected.empty(), "inactive_battle_stops_poison")
	get_tree().current_scene = battle
	replacement_scene.queue_free()
	var wave_poison = runtime_script.new()
	source.add_child(wave_poison)
	wave_poison.setup(battle, source, player)
	wave_poison.apply_hit(targets[1])
	battle._cleaning_up = true
	wave_poison._process(0.5)
	check(wave_poison.is_queued_for_deletion() and wave_poison.infected.empty(), "wave_cleanup_stops_poison")
	battle._cleaning_up = false
	player.on_weapon_wanted_to_break(source, 0)
	poison._process(0.5)
	check(poison.is_queued_for_deletion() and poison.infected.empty(), "native_unequip_stops_poison")
	var previous_battle = weakref(battle)
	get_tree().change_scene(RunData.get_shop_scene_path())
	yield(get_tree(), "idle_frame")
	yield(get_tree(), "idle_frame")
	check(not is_instance_valid(previous_battle.get_ref()), "native_scene_transition_clears_battle")
	finish()

func finish():
	trace.store_line("RESULT failures=" + str(failures))
	trace.close()
	get_tree().quit(0 if failures == 0 else 1)
