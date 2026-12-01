extends Node

var trace = File.new()
var failures = 0

func _enter_tree():
    AudioServer.set_bus_mute(0, true)

func _ready():
    pause_mode = Node.PAUSE_MODE_PROCESS
    trace.open("user://sword-lifecycle-" + OS.get_environment("SWORD_PHASE") + ".txt", File.WRITE)
    trace.store_line("MASTER_MUTED " + str(AudioServer.is_bus_mute(0)))
    call_deferred("run")

func check(condition, label):
    trace.store_line(("PASS " if condition else "FAIL ") + label)
    trace.flush()
    if not condition:
        failures += 1

func run():
    yield(get_tree().create_timer(3), "timeout")
    RunData.continue_current_run_in_shop()
    if OS.get_environment("SWORD_PHASE") == "restore":
        var restored = null
        for weapon in RunData.players_data[0].weapons:
            if weapon.weapon_id == "weapon_ri_sword_gu":
                restored = weapon
        check(restored != null and restored.tier == 1, "restart_restores_combined_weapon")
        if restored != null:
            check(restored.scene != null and restored.scene.resource_path.ends_with("/paths/sword/weapon.tscn"), "restart_restores_scene")
            check(restored.stats.projectile_scene != null and restored.stats.custom_on_cooldown_sprite != null, "restart_restores_stats_resources")
            check(restored.upgrades_into != null and restored.upgrades_into.tier == 2, "restart_preserves_next_upgrade")
        check(RunData.get_nb_item(Keys.generate_hash("item_ri_sword_sharpener"), 0) == 1 and RunData.get_nb_item(Keys.generate_hash("item_ri_sword_scabbard"), 0) == 1, "restart_restores_items")
        finish()
        return
    RunData.remove_all_weapons(0)
    get_tree().change_scene(RunData.get_shop_scene_path())
    yield(get_tree().create_timer(1), "timeout")
    var shop = get_tree().current_scene
    RunData.add_gold(10000, 0)
    var sword = load("res://mods-unpacked/Local-Starter/paths/sword/weapon_1.tres")
    for purchase in range(2):
        var container = shop._get_shop_items_container(0)
        shop._shop_items[0] = [[sword, RunData.current_wave]]
        container.set_shop_items(shop._shop_items[0])
        var card = container._shop_items[0]
        var gold = RunData.get_player_currency(0)
        var price = card.value
        card._on_BuyButton_pressed()
        yield(get_tree().create_timer(0.2), "timeout")
        check(RunData.get_player_currency(0) == gold - price and not card.active, "weapon_shop_purchase_%d" % purchase)
    check(RunData.players_data[0].weapons.size() == 2, "two_weapons_occupy_slots")
    var first = RunData.players_data[0].weapons[0]
    check(RunData.can_combine(first, 0), "native_combine_available")
    shop._on_item_combine_button_pressed(first, 0)
    yield(get_tree().create_timer(0.2), "timeout")
    var combined = RunData.players_data[0].weapons[0]
    check(RunData.players_data[0].weapons.size() == 1 and combined.tier == 1 and combined.upgrades_into != null, "shop_combines_to_blue")
    for item_name in ["sharp_item.tres", "sheath_item.tres"]:
        var item = load("res://mods-unpacked/Local-Starter/paths/sword/" + item_name)
        RunData.add_item(item, 0)
    ProgressData.save_run_state(shop._shop_items, shop._reroll_count, shop._paid_reroll_count, shop._initial_free_rerolls, shop._free_rerolls, shop._item_steals)
    check(ProgressData.saved_run_state.has_run_state, "native_run_saved")
    finish()

func finish():
    trace.store_line("RESULT failures=" + str(failures))
    trace.close()
    get_tree().quit()
