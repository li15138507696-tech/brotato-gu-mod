extends Node

const REGISTER = preload("res://mods-unpacked/Local-Starter/paths/lightning/register.gd")
var trace = File.new()
var failures = 0
var runtime = null

func _enter_tree() -> void:
	AudioServer.set_bus_mute(0, true)

func _ready() -> void:
	pause_mode = Node.PAUSE_MODE_PROCESS
	trace.open("user://lightning-integration.txt", File.WRITE)
	trace.store_line("MASTER_MUTED " + str(AudioServer.is_bus_mute(0)))
	call_deferred("run")

func check(value: bool, label: String) -> void:
	trace.store_line(("PASS " if value else "FAIL ") + label)
	trace.flush()
	if not value:
		failures += 1

func run() -> void:
	yield(get_tree().create_timer(3), "timeout")
	if not ProgressData.saved_run_state.get("has_run_state", false):
		check(false, "seed_exists")
		finish()
		return
	RunData.continue_current_run_in_shop()
	RunData.remove_all_weapons(0)
	var wing = load("res://mods-unpacked/Local-Starter/content/items/lightning_wing.tres")
	var burst = load("res://mods-unpacked/Local-Starter/content/weapons/thunder_burst_1.tres")
	var shield = load("res://mods-unpacked/Local-Starter/content/weapons/thunder_shield_1.tres")
	runtime = get_parent().get_node_or_null("LightningPolarityRuntime")
	if runtime == null:
		runtime = REGISTER.create_runtime()
		get_parent().add_child(runtime)
	check(not runtime.has_components(0), "incomplete_empty")
	RunData.add_weapon(burst, 0)
	check(not runtime.has_components(0), "incomplete_burst")
	RunData.add_weapon(shield, 0)
	check(not runtime.has_components(0), "incomplete_weapons")
	RunData.add_item(wing, 0)
	check(runtime.has_components(0), "exact_components")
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
	battle._entity_spawner.set_physics_process(false)
	for enemy in battle._entity_spawner.get_all_enemies(false).duplicate():
		if is_instance_valid(enemy) and not enemy.dead:
			enemy.despawn()
	var enemy = battle._entity_spawner.spawn_entity(load("res://entities/units/enemies/enemy.tscn"), EntitySpawner.SpawnEntityArgs.new(player.global_position + Vector2(220, -55), EntityType.ENEMY))
	if not is_instance_valid(enemy):
		check(false, "enemy_spawn")
		finish()
		return
	enemy.current_stats = enemy.current_stats.duplicate(false)
	enemy.current_stats.health = 100000
	enemy.set_process(false)
	enemy.set_physics_process(false)
	runtime.clear_state()
	yield(get_tree(), "physics_frame")
	yield(get_tree(), "physics_frame")
	check(runtime.states.has(0) and is_instance_valid(runtime.states[0].cast), "automatic_trigger")
	if not runtime.states.has(0) or not is_instance_valid(runtime.states[0].cast):
		finish()
		return
	var cast = runtime.states[0].cast
	cast.set_physics_process(false)
	var detached = load("res://entities/units/enemies/enemy.tscn").instance()
	check(not cast.eligible(detached), "detached_enemy_excluded")
	detached.free()
	var queued = battle._entity_spawner.spawn_entity(load("res://entities/units/enemies/enemy.tscn"), EntitySpawner.SpawnEntityArgs.new(player.global_position, EntityType.ENEMY))
	queued.queue_free()
	check(not cast.eligible(queued), "queued_enemy_excluded")
	check(cast.visual.rail_texture != null and cast.visual.stake_texture != null, "v6_textures_loaded")
	var origin = cast.global_position
	player.global_position += Vector2(55, 35)
	check(cast.global_position == origin, "world_fixed_anchors")
	cast.apply_at(0.90)
	cast.apply_at(1.10)
	check(cast.seen[0].empty(), "unenergized_segment_misses")
	var previous_elemental = Utils.get_stat(Keys.stat_elemental_damage_hash, 0)
	var previous_percent = Utils.get_stat(Keys.stat_percent_damage_hash, 0)
	TempStats.add_stat(Keys.stat_elemental_damage_hash, 10, 0)
	TempStats.add_stat(Keys.stat_percent_damage_hash, 50, 0)
	check(Utils.get_stat(Keys.stat_elemental_damage_hash, 0) > previous_elemental and Utils.get_stat(Keys.stat_percent_damage_hash, 0) > previous_percent, "native_stats_increased")
	enemy._is_charmed = true
	cast.apply_at(1.38)
	check(cast.seen[0].empty(), "friendly_excluded")
	enemy._is_charmed = false
	enemy._prevent_targeting = true
	cast.apply_at(1.38)
	check(cast.seen[0].empty(), "untargetable_enemy_excluded")
	enemy._prevent_targeting = false
	cast.apply_at(1.38)
	cast.apply_at(1.38)
	check(cast.seen[0].size() == 1, "lane_once")
	cast.apply_at(2.20)
	check(cast.seen[1].size() == 1, "next_lane_rehit")
	enemy.global_position = origin
	cast.apply_at(4.50)
	cast.apply_at(4.53)
	check(cast.seen[3].size() == 1, "center_once")
	var elemental = Utils.get_stat(Keys.stat_elemental_damage_hash, player.player_index)
	var percent = Utils.get_stat(Keys.stat_percent_damage_hash, player.player_index)
	var base_expected = int(max(1, int(round(max(1.0, 12.0 + elemental) * max(0.0, 1.0 + percent / 100.0)))))
	var expected = load("res://mods-unpacked/Local-Starter/systems/fang_yuan_state.gd").scale_damage(base_expected, player.player_index, "lightning")
	check(enemy.current_stats.health == 100000 - expected * 3, "native_scaled_damage")
	check(cast.caster_index == player.player_index, "damage_player_index")
	runtime._physics_process(0.1)
	check(runtime.states[0].cast == cast, "no_overlapping_casts")
	var remaining = runtime.states[0].remaining
	get_tree().paused = true
	yield(get_tree().create_timer(0.2), "timeout")
	check(runtime.states[0].remaining == remaining, "pause_freezes_cooldown")
	get_tree().paused = false
	RunData.remove_item(wing, 0)
	yield(get_tree(), "physics_frame")
	yield(get_tree(), "physics_frame")
	check(not runtime.states.has(0) and not is_instance_valid(cast), "sell_cancels_cast")
	RunData.add_item(wing, 0)
	yield(get_tree(), "physics_frame")
	yield(get_tree(), "physics_frame")
	check(runtime.states.has(0) and is_instance_valid(runtime.states[0].cast), "reequip_triggers")
	var cleanup_cast = runtime.states[0].cast
	player.cleaning_up = true
	runtime._physics_process(0.01)
	check(not runtime.states.has(0) and cleanup_cast.is_queued_for_deletion(), "player_cleanup_cancels")
	player.cleaning_up = false
	runtime._physics_process(0.01)
	cleanup_cast = runtime.states[0].cast
	battle._cleaning_up = true
	cleanup_cast._physics_process(0.01)
	check(cleanup_cast.is_queued_for_deletion(), "cast_stops_during_battle_cleanup")
	runtime._physics_process(0.01)
	check(runtime.states.empty(), "battle_cleanup_cancels")
	runtime._physics_process(0.01)
	check(runtime.states.empty(), "battle_cleanup_blocks_trigger")
	battle._cleaning_up = false
	runtime._physics_process(0.01)
	player.dead = true
	runtime._physics_process(0.01)
	check(not runtime.states.has(0), "death_clears")
	player.dead = false
	runtime._physics_process(0.01)
	check(runtime.states.has(0), "revive_rechecks")
	var wave_cast = runtime.states[0].cast
	get_tree().change_scene(RunData.get_shop_scene_path())
	yield(get_tree(), "idle_frame")
	yield(get_tree(), "physics_frame")
	yield(get_tree(), "physics_frame")
	yield(get_tree(), "idle_frame")
	check(runtime.states.empty() and not is_instance_valid(wave_cast), "wave_scene_clears")
	finish()

func finish() -> void:
	trace.store_line("RESULT failures=" + str(failures))
	trace.close()
	get_tree().quit(0 if failures == 0 else 1)
