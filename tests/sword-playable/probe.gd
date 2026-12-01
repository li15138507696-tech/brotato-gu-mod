extends Node
const CAST=preload("res://mods-unpacked/Local-Starter/sword/cast.gd")
const COMBO=preload("res://mods-unpacked/Local-Starter/sword/combo.gd")
const DATABASE=preload("res://mods-unpacked/Local-Starter/systems/killer_moves/database.gd")
const CHECKER=preload("res://mods-unpacked/Local-Starter/systems/killer_moves/combination_checker.gd")
var mode="visible"
var trace=File.new()
var battle
var player
var sword
var failures=0
var clock=0.0
var frame=0
var capture=0.0
var started=false
var fixture_tier=0
var sharp_item
var sheath_item
var apex_saved=false
var ordinary_saved=false
func _enter_tree():
    name="SwordProbe"
    AudioServer.set_bus_mute(0,true)
func _ready():
    pause_mode=Node.PAUSE_MODE_PROCESS
    mode=OS.get_environment("SWORD_MODE")
    if mode=="": mode="visible"
    trace.open("user://sword-"+mode+".txt",File.WRITE)
    trace.store_line("MASTER_MUTED "+str(AudioServer.is_bus_mute(0)))
    call_deferred("run")
func check(ok,label):
    trace.store_line(("PASS " if ok else "FAIL ")+label)
    trace.flush()
    if not ok: failures+=1
func run():
    yield(get_tree().create_timer(3),"timeout")
    if not ProgressData.saved_run_state.get("has_run_state",false):
        check(false,"seed")
        finish()
        return
    RunData.continue_current_run_in_shop()
    if mode=="controlled":
        ProgressData.settings.manual_aim=true
        ProgressData.settings.manual_aim_on_mouse_press=false
        Utils._manual_aim_cache=[null,null,null,null]
    RunData.remove_all_weapons(0)
    var data=WeaponData.new()
    data.my_id="weapon_sword_diagnostic"
    data.weapon_id="weapon_sword_diagnostic"
    data.name="Sword Diagnostic"
    fixture_tier=2 if mode=="controlled" else (3 if mode=="natural" else 0)
    var tier_setting=OS.get_environment("SWORD_TIER")
    if tier_setting!="" and int(tier_setting)>=0: fixture_tier=int(tier_setting)
    data.tier=fixture_tier
    data.type=WeaponData.Type.RANGED
    data.scene=load("res://mods-unpacked/Local-Starter/sword/weapon.tscn")
    data.stats=load("res://weapons/ranged/base_ranged_weapon_stats.tres").duplicate()
    data.stats.damage=12
    data.stats.cooldown=60
    data.stats.max_range=360
    var icon_image=Image.new()
    if icon_image.load("res://mods-unpacked/Local-Starter/sword-assets/flying_sword.png")==OK:
        var icon_texture=ImageTexture.new()
        icon_texture.create_from_image(icon_image.get_rect(icon_image.get_used_rect()),0)
        data.icon=icon_texture
    data.can_be_looted=false
    data._generate_hashes()
    ItemService.base_game_item_set.weapons.append(data)
    sharp_item=COMBO.make_item(COMBO.SHARP,"砺锋蛊（原创试作）","whetstone_gu.png","远程伤害 +2。",true)
    sheath_item=COMBO.make_item(COMBO.SHEATH,"归鞘蛊（原创试作）","scabbard_gu.png","剑蛊回剑速度 +20%。",false)
    check(COMBO.texture("whetstone_gu.png")!=null and COMBO.texture("scabbard_gu.png")!=null,"original_item_assets_loaded")
    ItemService.base_game_item_set.items.append(sharp_item)
    ItemService.base_game_item_set.items.append(sheath_item)
    for item in [sharp_item,sheath_item]:
        if not ProgressData.items_unlocked.has(item.my_id_hash): ProgressData.items_unlocked.append(item.my_id_hash)
    ItemService.invalidate_items_cache()
    ItemService.init_unlocked_pool()
    var db=DATABASE.new()
    check(db.register(COMBO.recipe(),true).empty(),"diagnostic_recipe_test_only_admission")
    RunData.add_weapon(data,0)
    get_tree().change_scene(RunData.get_shop_scene_path())
    yield(get_tree().create_timer(1),"timeout")
    get_tree().paused=false
    var shop=get_tree().current_scene
    var before_slots=RunData.players_data[0].weapons.size()
    if mode=="controlled":
        check(ItemService._tiers_data[1][ItemService.TierData.ITEMS].has(sharp_item) and ItemService._tiers_data[1][ItemService.TierData.ITEMS].has(sheath_item),"both_items_native_blue_pool")
        trace.store_line("SHOP_STEP add_gold"); trace.flush()
        RunData.add_gold(10000,0)
        var ranged_before=RunData.get_stat(Keys.stat_ranged_damage_hash,0)
        for item in [sharp_item,sheath_item]:
            trace.store_line("SHOP_STEP offer "+item.my_id); trace.flush()
            var container=shop._get_shop_items_container(0)
            shop._shop_items[0]=[[item,RunData.current_wave]]
            container.set_shop_items(shop._shop_items[0])
            trace.store_line("SHOP_STEP card_ready"); trace.flush()
            var card=container._shop_items[0]
            var gold=RunData.get_player_currency(0)
            var price=card.value
            trace.store_line("SHOP_STEP buy"); trace.flush()
            card._on_BuyButton_pressed()
            yield(get_tree().create_timer(0.2),"timeout")
            check(RunData.get_player_currency(0)==gold-price and not card.active and RunData.get_nb_item(item.my_id_hash,0)==1,"native_shop_purchase_"+item.my_id)
        check(RunData.get_stat(Keys.stat_ranged_damage_hash,0)==ranged_before+2,"sharpener_native_ranged_plus_two")
        check(RunData.players_data[0].weapons.size()==before_slots,"items_do_not_use_weapon_slot")
        var limits=ItemService.get_limited_items(RunData.players_data[0].items)
        check(sharp_item.tier==1 and sheath_item.tier==1 and sharp_item.max_nb==1 and sheath_item.max_nb==1 and limits.has(sharp_item.my_id_hash) and limits.has(sheath_item.my_id_hash),"blue_items_native_single_limit")
    else:
        RunData.add_item(sharp_item,0)
        RunData.add_item(sheath_item,0)
    var matcher=CHECKER.new()
    check(matcher.match_recipe(COMBO.recipe(),matcher.inventory(0)).complete,"diagnostic_recipe_all_three")
    check(sharp_item.get_effects_text(0).find("已激活")>=0 and sheath_item.get_effects_text(0).find("+20%")>=0,"native_tooltip_active_and_effect")
    add_child(load("res://mods-unpacked/Local-Starter/sword/item_orbits.gd").new())
    get_tree().current_scene._on_GoButton_pressed(0)
    yield(get_tree().create_timer(2),"timeout")
    battle=get_tree().current_scene
    if not battle is Main:
        check(false,"battle")
        finish()
        return
    player=battle._players[0]
    if mode!="visible":
        var manager=get_tree().root.find_node("KillerMoveSystem",true,false)
        if is_instance_valid(manager): manager.set_process(false)
        for node in battle.get_children():
            if str(node.name).begins_with("MortalFireSeaTwinDragons") or str(node.name).begins_with("MortalIceBladeStorm"): node.queue_free()
    if mode=="controlled":
        controlled()
        return
    if mode=="natural":
        Directory.new().make_dir_recursive("user://sword-frames")
        var natural_weapon=player.find_node("SwordDiagnostic",true,false)
        check(is_instance_valid(natural_weapon) and natural_weapon.tier==fixture_tier,"natural_native_tier_from_data")
        trace.store_line("NATURAL normal_spawner=true native_weapon=true")
        started=true
        return
    trace.store_line("VISIBLE native weapon auto attack")
    trace.flush()
func tick_flight(c,delta):
    for entity in c.swords:
        if is_instance_valid(entity) and not entity.is_queued_for_deletion(): entity._physics_process(delta)
    c._physics_process(delta)
func controlled():
    battle._entity_spawner.set_physics_process(false)
    var native=player.find_node("SwordDiagnostic",true,false)
    check(is_instance_valid(native) and native is Weapon,"native_weapon_equipped")
    if is_instance_valid(native):
        check(native.has_method("combo_refresh") and native.has_method("combo_completed"),"combo_weapon_state_available")
        native.set_physics_process(false)
        native.set_process(false)
        check(native.tier==fixture_tier,"equipped_weapon_native_tier_from_data")
        for tier in range(4):
            native.tier=tier
            var tier_cast=CAST.new()
            battle.add_child(tier_cast)
            tier_cast.setup(battle,player,trace,native,Vector2.RIGHT)
            tier_cast.set_physics_process(false)
            var nodes={}
            var offset_sum=0.0
            for entry in tier_cast.swords:
                entry.set_physics_process(false)
                nodes[entry.get_instance_id()]=true
                offset_sum+=entry.global_position.y-player.global_position.y
            check(tier_cast.swords.size()==tier+1,"tier_%d_sword_count" % tier)
            check(nodes.size()==tier_cast.swords.size(),"tier_%d_unique_nodes" % tier)
            check(abs(offset_sum)<0.01,"tier_%d_centered_offsets" % tier)
            var bodies=0
            for child in native.get_children():
                if child.name=="GuBody": bodies+=1
            check(bodies==1,"tier_%d_single_orbit_body" % tier)
            var children=tier_cast.swords.duplicate()
            tier_cast.queue_free()
            yield(get_tree(),"idle_frame")
            var all_freed=true
            for entry in children:
                if is_instance_valid(entry): all_freed=false
            check(all_freed,"tier_%d_cleanup" % tier)
        native.tier=2
        var gu_body=native.get_node_or_null("GuBody")
        check(gu_body is Sprite and gu_body.get_parent()==native and gu_body.texture!=null and gu_body.visible,"equipped_gu_body_loaded_attached")
        if gu_body is Sprite:
            var before_body=gu_body.global_position
            gu_body._process(0.4)
            check(player.current_weapons.find(native)>=0 and gu_body.global_position.distance_to(player.global_position)>70 and gu_body.global_position.distance_to(before_body)>1,"equipped_gu_body_orbits_caster")
        native.set_physics_process(false)
        var base_damage=native.current_stats.damage
        var base_cooldown=native.current_stats.cooldown
        RunData.add_stat(Keys.stat_ranged_damage_hash,10,0)
        RunData.add_stat(Keys.stat_attack_speed_hash,50,0)
        native.init_stats(false)
        check(native.current_stats.damage>base_damage,"native_ranged_damage_scaling")
        check(native.current_stats.cooldown<base_cooldown,"native_attack_speed_cooldown")
        trace.store_line("STATS damage=%d->%d cooldown=%s->%s" % [base_damage,native.current_stats.damage,str(base_cooldown),str(native.current_stats.cooldown)])
        if is_instance_valid(native.active_cast):
            check(not native.should_shoot(),"no_overlapping_cast")
            native.active_cast.queue_free()
        yield(get_tree(),"idle_frame")
    for e in battle._entity_spawner.get_all_enemies(false).duplicate():
        if is_instance_valid(e) and not e.dead: e.despawn()
    var target=battle._entity_spawner.spawn_entity(load("res://entities/units/enemies/enemy.tscn"),EntitySpawner.SpawnEntityArgs.new(player.global_position+Vector2(140,0),EntityType.ENEMY))
    if not is_instance_valid(target):
        check(false,"fixture")
        finish()
        return
    target.current_stats=target.current_stats.duplicate(false)
    target.current_stats.health=100000
    target.set_process(false)
    target.set_physics_process(false)
    check(COMBO.complete(0),"combo_both_items_active")
    var sharp_orbit=player.find_node(COMBO.SHARP+"_orbit",true,false)
    var sheath_orbit=player.find_node(COMBO.SHEATH+"_orbit",true,false)
    check(sharp_orbit is Sprite and sharp_orbit.texture!=null and sheath_orbit is Sprite and sheath_orbit.texture!=null,"both_owned_item_orbits_visible")
    native.combo_charge=2
    RunData.remove_item(sheath_item,0)
    check(not COMBO.complete(0) and native.combo_charge==0 and not native.combo_primed,"removal_immediately_clears_charge")
    check(sharp_item.get_effects_text(0).find("未集齐")>=0,"native_tooltip_missing_status")
    check(not CHECKER.new().match_recipe(COMBO.recipe(),CHECKER.new().inventory(0)).complete,"missing_one_no_recipe")
    RunData.add_item(sheath_item,0)
    var baseline_damage=native.current_stats.damage
    for tier in range(4):
        native.tier=tier
        var array_cast=CAST.new()
        battle.add_child(array_cast)
        array_cast.empowered=true
        array_cast.setup(battle,player,trace,native)
        array_cast.set_physics_process(false)
        var total=0
        for entry in array_cast.swords:
            entry.set_physics_process(false)
            total+=array_cast.sword_damage(entry.index)
        check(array_cast.swords.size()==3*(tier+1) and array_cast.swords.size()<=12,"ultimate_tier_%d_count" % tier)
        check(total==int(round(baseline_damage*(tier+1)*1.5)),"ultimate_tier_%d_budget" % tier)
        array_cast.queue_free()
        yield(get_tree(),"idle_frame")
    native.tier=2
    var focus_alt=battle._entity_spawner.spawn_entity(load("res://entities/units/enemies/enemy.tscn"),EntitySpawner.SpawnEntityArgs.new(player.global_position+Vector2(0,230),EntityType.ENEMY))
    focus_alt.set_process(false)
    focus_alt.set_physics_process(false)
    native._targets_in_range=[target]
    for volley in range(4):
        native._current_cooldown=0
        native.get_direction_and_calculate_target()
        native.shoot()
        var trial=native.active_cast
        check(is_instance_valid(trial),"combo_volley_%d_created" % volley)
        if not is_instance_valid(trial): break
        trial.set_physics_process(false)
        for entry in trial.swords: entry.set_physics_process(false)
        if volley==3: check(trial.swords.size()==9,"ultimate_tier_2_nine_physical_swords")
        check(trial.empowered==(volley==3) and trial.swords.size()==(9 if volley==3 else 3),"combo_volley_%d_empowered_and_count" % volley)
        if volley==0:
            var speed_sword=trial.swords[0]
            speed_sword.age=1.0
            speed_sword.state="back"
            speed_sword.pos=player.global_position+Vector2(200,0)
            var start_pos=speed_sword.pos
            speed_sword._physics_process(0.05)
            check(abs(speed_sword.pos.distance_to(start_pos)-48.0)<0.1,"scabbard_return_speed_plus_20_percent")
        if volley==3:
            var enemy_hp=target.current_stats.health
            tick_flight(trial,0.20)
            check(target.current_stats.health==enemy_hp and not trial.swords[0].launched and trial.swords[0].visible,"ultimate_gather_visible_harmless")
            tick_flight(trial,0.12)
            check(trial.swords[0].target_of()==target and trial.swords[1].target_of()==target,"ultimate_focus_nearest_target")
            check(trial.swords[0].launched and trial.swords[1].launched and not trial.swords[2].launched,"ultimate_staggered_fire")
            target.dead=true
            tick_flight(trial,0.01)
            check(trial.swords[0].target_of()==focus_alt,"ultimate_reacquire_dead_focus")
            target.dead=false
            enemy_hp=target.current_stats.health
            var attacker=trial.swords[0]
            attacker.out_seen.clear()
            attacker.strike(target.global_position-Vector2(40,0),target.global_position+Vector2(40,0),false)
            attacker.strike(target.global_position-Vector2(40,0),target.global_position+Vector2(40,0),false)
            check(target.current_stats.health==enemy_hp-trial.sword_damage(0),"ultimate_outbound_dedupe_normalized_damage")
            attacker.strike(target.global_position+Vector2(40,0),target.global_position-Vector2(40,0),true)
            attacker.strike(target.global_position+Vector2(40,0),target.global_position-Vector2(40,0),true)
            check(target.current_stats.health==enemy_hp-2*trial.sword_damage(0),"ultimate_return_dedupe_normalized_damage")
            check(native.current_stats.damage==baseline_damage and not native.combo_primed,"empowerment_consumed_no_stat_mutation")
        for entry in trial.swords:
            entry.age=1.0
            entry.state="back"
            entry.pos=player.global_position+Vector2(20,0)
        tick_flight(trial,0.1)
        yield(get_tree(),"idle_frame")
    check(native.combo_charge==1 and not native.combo_primed,"empowered_volley_consumed_once")
    native.combo_primed=true
    native._current_cooldown=0
    native.get_direction_and_calculate_target()
    native.shoot()
    var interrupted=native.active_cast
    check(is_instance_valid(interrupted) and interrupted.empowered,"pending_volley_launched")
    var stat_with_sharp=RunData.get_stat(Keys.stat_ranged_damage_hash,0)
    RunData.remove_item(sharp_item,0)
    check(not native.combo_primed and native.combo_charge==0 and not COMBO.complete(0),"removal_clears_pending_empowerment")
    check(interrupted.is_queued_for_deletion(),"removal_cancels_entire_ultimate")
    check(RunData.get_stat(Keys.stat_ranged_damage_hash,0)==stat_with_sharp-2,"sharpener_removal_reverts_native_stat")
    RunData.add_item(sharp_item,0)
    check(is_instance_valid(interrupted) and not interrupted.empowered,"removal_invalidates_inflight_boost_after_repurchase")
    yield(get_tree(),"idle_frame")
    check(not is_instance_valid(interrupted),"cancelled_ultimate_freed")
    RunData.remove_item(sharp_item,0)
    RunData.remove_item(sheath_item,0)
    focus_alt.despawn()
    native.init_stats(false)
    target.current_stats.health=100000
    var far=battle._entity_spawner.spawn_entity(load("res://entities/units/enemies/enemy.tscn"),EntitySpawner.SpawnEntityArgs.new(player.global_position+Vector2(0,240),EntityType.ENEMY))
    far.set_process(false)
    far.set_physics_process(false)
    var third=battle._entity_spawner.spawn_entity(load("res://entities/units/enemies/enemy.tscn"),EntitySpawner.SpawnEntityArgs.new(player.global_position+Vector2(-180,-100),EntityType.ENEMY))
    third.set_process(false)
    third.set_physics_process(false)
    var fourth=battle._entity_spawner.spawn_entity(load("res://entities/units/enemies/enemy.tscn"),EntitySpawner.SpawnEntityArgs.new(player.global_position+Vector2(0,-220),EntityType.ENEMY))
    fourth.set_process(false)
    fourth.set_physics_process(false)
    native.tier=3
    var four=CAST.new()
    battle.add_child(four)
    four.setup(battle,player,trace,native)
    four.set_physics_process(false)
    for entry in four.swords:
        entry.set_physics_process(false)
        entry.age=0.0
    tick_flight(four,0.0)
    var four_ids={}
    for entry in four.swords:
        if is_instance_valid(entry.target_of()): four_ids[entry.target_of().get_instance_id()]=true
    check(four.swords.size()==4 and four_ids.size()==4,"four_swords_four_distinct_targets")
    far._prevent_targeting=true
    third._prevent_targeting=true
    fourth._prevent_targeting=true
    for entry in four.swords: entry.target=null
    tick_flight(four,0.0)
    var shared=true
    for entry in four.swords:
        if entry.target_of()!=target: shared=false
    check(shared,"four_swords_share_one_target")
    trace.store_line("FOUR_TARGETS ids=%s" % str(four_ids.keys()))
    four.queue_free()
    far._prevent_targeting=false
    third._prevent_targeting=false
    fourth.despawn()
    native.tier=2
    check(ProgressData.settings.manual_aim and Utils.is_manual_aim(0),"copied_manual_aim_preference_enabled")
    check(not native.is_manual_aim(),"sword_ignores_manual_preference")
    native._current_cooldown=0
    native._is_shooting=false
    native._targets_in_range=[far,target]
    native.rotation=PI/2
    var angle=native.get_direction_and_calculate_target()
    check(native._current_target[0]==target and abs(angle)<0.25,"nearest_enemy_direction_not_manual_rotation")
    target._is_charmed=true
    angle=native.get_direction_and_calculate_target()
    check(native._current_target[0]==far,"charmed_target_not_selected")
    target._is_charmed=false
    target.dead=true
    angle=native.get_direction_and_calculate_target()
    check(native._current_target[0]==far,"dead_target_not_selected")
    target.dead=false
    native._targets_in_range=[]
    native.get_direction_and_calculate_target()
    check(not native.should_shoot(),"no_target_no_cast")
    var saved_far=far.global_position
    far.global_position=player.global_position+Vector2(2000,0)
    native._targets_in_range=[far]
    native.get_direction_and_calculate_target()
    check(not native.should_shoot(),"out_of_range_no_cast")
    far.global_position=saved_far
    native._targets_in_range=[target]
    native.get_direction_and_calculate_target()
    target._is_charmed=true
    native._is_shooting=true
    native.deferred_shoot()
    check(not is_instance_valid(native.active_cast),"deferred_invalid_target_no_cast")
    target._is_charmed=false
    native._targets_in_range=[far,target]
    native._current_cooldown=0
    native._process(0)
    native.rotation=native.get_direction_and_calculate_target()
    check(native.should_shoot(),"native_should_shoot_with_target")
    native._is_shooting=true
    native.deferred_shoot()
    if is_instance_valid(native.active_cast):
        var flight=native.active_cast
        flight.set_physics_process(false)
        for entity in flight.swords: entity.set_physics_process(false)
        check(flight.swords[0] is Node2D and flight.swords[1] is Node2D and flight.swords[2] is Node2D and flight.swords[0].get_instance_id()!=flight.swords[1].get_instance_id() and flight.swords[1].get_instance_id()!=flight.swords[2].get_instance_id() and flight.swords[0].get_instance_id()!=flight.swords[2].get_instance_id(),"three_sword_entities_are_nodes")
        check(flight.swords[0].body is Sprite and flight.swords[0].body.texture!=null,"sword_body_sprite_loaded")
        for entry in flight.swords: entry.age=0.0
        tick_flight(flight,0.0)
        var dirs=[]
        var ids=[]
        for entry in flight.swords:
            dirs.append(entry.direction)
            var chosen=entry.target_of()
            ids.append(chosen.get_instance_id() if is_instance_valid(chosen) else 0)
        check(dirs[0].distance_to(dirs[1])>0.1 and dirs[1].distance_to(dirs[2])>0.1 and dirs[0].distance_to(dirs[2])>0.1,"three_swords_independent_directions")
        check(ids[0]!=0 and ids[0]!=ids[1] and ids[1]!=ids[2] and ids[0]!=ids[2],"three_swords_distinct_targets")
        trace.store_line("INDEPENDENT ids=%s directions=%s" % [str(ids),str(dirs)])
        var first=flight.swords[0]
        var chosen=first.target_of()
        chosen.global_position+=Vector2(0,90)
        var before=first.pos
        tick_flight(flight,0.02)
        var movement=(first.pos-before).normalized()
        check(movement.dot((chosen.global_position-before).normalized())>0.999 and movement.dot(first.direction)>0.999,"moving_target_steering_and_heading")
        chosen._is_charmed=true
        tick_flight(flight,0.02)
        check(first.target_of()!=chosen and flight.swords[1].target_of().get_instance_id()==ids[1] and flight.swords[2].target_of().get_instance_id()==ids[2],"invalid_one_reacquires_without_changing_others")
        check(first.target_of()!=null,"few_targets_share_safely")
        chosen._is_charmed=false
        target._prevent_targeting=true
        far._prevent_targeting=true
        third._prevent_targeting=true
        for entry in flight.swords: entry.age=1.0
        tick_flight(flight,0.02)
        var all_parked=true
        for entry in flight.swords:
            if entry.state!="park": all_parked=false
        check(all_parked,"no_targets_safe_stop")
        tick_flight(flight,1.41)
        var all_return=true
        for entry in flight.swords:
            if entry.state!="back": all_return=false
        check(all_return,"no_targets_auto_return")
        target._prevent_targeting=false
        far._prevent_targeting=false
        third._prevent_targeting=false
    check(is_instance_valid(native.active_cast),"native_cast_created")
    check(not native.should_shoot(),"no_overlapping_cast")
    if is_instance_valid(native.active_cast):
        var cleanup_cast=native.active_cast
        var removed=cleanup_cast.swords[0]
        var survivor=cleanup_cast.swords[1]
        removed.queue_free()
        tick_flight(cleanup_cast,0.0)
        check(not cleanup_cast.is_queued_for_deletion() and is_instance_valid(survivor) and not survivor.is_queued_for_deletion(),"one_entity_cleanup_preserves_other_swords")
        cleanup_cast.queue_free()
        yield(get_tree(),"idle_frame")
        check(not is_instance_valid(removed) and not is_instance_valid(survivor),"cast_cleanup_frees_sword_nodes")
    far.despawn()
    third.despawn()
    sword=CAST.new()
    battle.add_child(sword)
    sword.setup(battle,player,trace,null,Vector2.RIGHT,3)
    sword.set_physics_process(false)
    for entity in sword.swords: entity.set_physics_process(false)
    for entry in sword.swords: entry.age=0.0
    tick_flight(sword,0.0)
    check(sword.swords[0].target_of()==target and sword.swords[1].target_of()==target and sword.swords[2].target_of()==target,"one_target_shared_by_three")
    target.dead=true
    check(not sword.swords[0].in_range(target),"dead_invalid")
    target.dead=false
    target._pending_die=true
    check(not sword.swords[0].in_range(target),"pending_death_invalid")
    target._pending_die=false
    target._prevent_targeting=true
    check(not sword.swords[0].in_range(target),"prevent_targeting_invalid")
    target._prevent_targeting=false
    var saved_target_pos=target.global_position
    target.global_position=player.global_position+Vector2(1000,0)
    check(not sword.swords[0].in_range(target),"cast_range_invalid")
    target.global_position=saved_target_pos
    var queued=battle._entity_spawner.spawn_entity(load("res://entities/units/enemies/enemy.tscn"),EntitySpawner.SpawnEntityArgs.new(player.global_position+Vector2(100,0),EntityType.ENEMY))
    queued.queue_free()
    check(not sword.swords[0].in_range(queued),"queued_invalid")
    yield(get_tree(),"idle_frame")
    check(not sword.swords[0].in_range(queued),"freed_invalid")
    for entry in sword.swords: entry.age=1.0
    for tick in range(40): tick_flight(sword,0.02)
    var bounded=true
    for entry in sword.swords:
        if entry.travel>360.01 or entry.state!="park": bounded=false
    check(bounded,"outbound_distance_and_time_bounded")
    target.current_stats.health=100000
    for entry in sword.swords: entry.out_seen.clear()
    var s=sword.swords[1]
    var at=target.global_position
    s.strike(at-Vector2(40,0),at+Vector2(40,0),false)
    s.strike(at-Vector2(40,0),at+Vector2(40,0),false)
    check(s.out_seen.size()==1 and target.current_stats.health==99988,"outward_dedupe_native_damage")
    s.state="park"
    var hp=target.current_stats.health
    tick_flight(sword,0.1)
    check(target.current_stats.health==hp,"park_no_damage")
    var oldplayer=player.global_position
    player.global_position+=Vector2(0,80)
    check(player.global_position!=oldplayer,"player_moved_before_recall")
    s.strike(at+Vector2(40,0),at-Vector2(40,0),true)
    s.strike(at+Vector2(40,0),at-Vector2(40,0),true)
    check(s.back_seen.size()==1 and target.current_stats.health==hp-12,"return_rehit_dedupe")
    s.age=1.0
    s.pos=oldplayer+Vector2(200,0)
    s.state="park"
    s.parked=1.4
    tick_flight(sword,0.01)
    var before=s.pos
    tick_flight(sword,0.05)
    var actual=(s.pos-before).normalized()
    var live=(player.global_position-before).normalized()
    var original=(oldplayer-before).normalized()
    check(actual.dot(live)>0.999 and actual.distance_to(original)>0.1,"recall_tracks_moved_player")
    trace.store_line("RECALL from=%s old=%s live=%s movement=%s" % [str(before),str(oldplayer),str(player.global_position),str(actual)])
    target._is_charmed=true
    check(not sword.swords[0].eligible(target),"charm_excluded")
    var tree=battle._entity_spawner.spawn_entity(load("res://entities/units/enemies/corrupted_tree/corrupted_tree.tscn"),EntitySpawner.SpawnEntityArgs.new(player.global_position,EntityType.ENEMY))
    check(is_instance_valid(tree) and not sword.swords[0].eligible(tree),"tree_excluded")
    trace.store_line("COUNTS outward=%d return=%d" % [s.out_seen.size(),s.back_seen.size()])
    for entry in sword.swords:
        entry.age=1.0
        entry.state="done"
    tick_flight(sword,0.01)
    var all_queued=sword.is_queued_for_deletion()
    for entry in sword.swords:
        if not entry.is_queued_for_deletion(): all_queued=false
    check(all_queued,"effects_cleanup")
    var paused_cast=CAST.new()
    battle.add_child(paused_cast)
    paused_cast.setup(battle,player,trace)
    get_tree().paused=true
    var paused_elapsed=paused_cast.elapsed
    yield(get_tree().create_timer(0.25),"timeout")
    check(paused_cast.elapsed==paused_elapsed,"paused_cast_stops")
    get_tree().paused=false
    paused_cast.queue_free()
    var death_cast=CAST.new()
    battle.add_child(death_cast)
    death_cast.setup(battle,player,trace)
    player.dead=true
    death_cast._physics_process(0.01)
    check(death_cast.is_queued_for_deletion(),"death_cleanup")
    player.dead=false
    finish()
func _process(delta):
    if not started: return
    clock+=delta
    if clock>=0.0:
        capture+=delta
        if capture>=0.05 and frame<320:
            capture=0
            var img=get_viewport().get_texture().get_data()
            img.flip_y()
            img.save_png("user://sword-frames/frame-%04d.png" % frame)
            var native=player.find_node("SwordDiagnostic",true,false) if is_instance_valid(player) else null
            if is_instance_valid(native) and is_instance_valid(native.active_cast):
                var current=native.active_cast
                if current.empowered and current.elapsed>=0.10 and current.elapsed<0.25 and not apex_saved:
                    img.save_png("user://sword-frames/ultimate-apex.png")
                    apex_saved=true
                    trace.store_line("ULTIMATE_APEX frame=%d" % frame)
                elif not current.empowered and not ordinary_saved:
                    img.save_png("user://sword-frames/ordinary.png")
                    ordinary_saved=true
            frame+=1
    if clock>=18.0:
        trace.store_line("FRAMES "+str(frame))
        check(apex_saved and ordinary_saved,"natural_ultimate_and_ordinary_stills")
        finish()
func finish():
    trace.store_line("RESULT failures="+str(failures))
    trace.close()
    get_tree().quit(0 if failures==0 else 1)
