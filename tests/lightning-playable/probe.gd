extends Node
const CAST=preload("res://mods-unpacked/Local-Starter/playable/cast.gd")
var trace=File.new()
var battle=null
var player=null
var cast=null
var mode="visible"
var failures=0
var clock=0.0
var record_clock=0.0
var frame=0
var started=false
var samples={}
var crosses=0
var origin=Vector2.ZERO
var last_enemy_positions={}
var cast_clock=-1.0
var lane_hits=0
var crossing_during_lane=0
var hit_ids={}
var conductive_cross_ids={}
func _enter_tree():
    AudioServer.set_bus_mute(0,true)
func _ready():
    pause_mode=Node.PAUSE_MODE_PROCESS
    mode=OS.get_environment("THUNDER_PLAY_MODE")
    if mode=="": mode="visible"
    trace.open("user://thunder-playable-"+mode+".txt",File.WRITE)
    trace.store_line("MASTER_MUTED "+str(AudioServer.is_bus_mute(0)))
    call_deferred("run")
func check(ok,label):
    trace.store_line(("PASS " if ok else "FAIL ")+label)
    trace.flush()
    if not ok: failures+=1
func new_cast():
    if not is_instance_valid(battle) or not is_instance_valid(player): return null
    var result=CAST.new()
    battle.add_child(result)
    result.setup(battle,player,trace)
    result.connect("landed",self,"on_landed")
    trace.store_line("CAST origin=%s player=%s" % [str(result.global_position),str(player.global_position)])
    trace.flush()
    return result
func on_landed(lane,id,amount,when):
    if mode=="natural" and lane<3 and amount>0:
        lane_hits+=1
        hit_ids[id]=true
func _input(event):
    if mode=="visible" and event is InputEventKey and event.pressed and not event.echo and event.scancode==KEY_F8:
        cast=new_cast()
func run():
    yield(get_tree().create_timer(3),"timeout")
    if not ProgressData.saved_run_state.get("has_run_state",false):
        check(false,"seed_exists")
        finish()
        return
    RunData.continue_current_run_in_shop()
    get_tree().change_scene(RunData.get_shop_scene_path())
    yield(get_tree().create_timer(1),"timeout")
    get_tree().paused=false
    get_tree().current_scene._on_GoButton_pressed(0)
    yield(get_tree().create_timer(2),"timeout")
    battle=get_tree().current_scene
    if not battle is Main:
        check(false,"native_battle")
        finish()
        return
    player=battle._players[0]
    if mode=="controlled":
        controlled()
    elif mode=="natural":
        trace.store_line("NATURAL normal_spawner=true scripted_button_movement=true no_enemy_teleport=true mouse_only="+str(ProgressData.settings.mouse_only))
        Directory.new().make_dir_recursive("user://thunder-playable-frames")
        started=true
    else:
        trace.store_line("VISIBLE press F8 during battle; isolated test save")
        if mode=="smoke":
            mode="visible"
            var key=InputEventKey.new()
            key.scancode=KEY_F8
            key.pressed=true
            _input(key)
            check(is_instance_valid(cast),"hidden_launcher_start_and_f8")
            mode="smoke"
            finish()
            return
        trace.flush()
func controlled():
    mode="visible"
    var key=InputEventKey.new()
    key.scancode=KEY_F8
    key.pressed=true
    _input(key)
    check(is_instance_valid(cast),"f8_test_trigger")
    if is_instance_valid(cast): cast.queue_free()
    cast=null
    mode="controlled"
    battle._entity_spawner.set_physics_process(false)
    for e in battle._entity_spawner.get_all_enemies(false).duplicate():
        if is_instance_valid(e) and not e.dead: e.despawn()
    var e=battle._entity_spawner.spawn_entity(load("res://entities/units/enemies/enemy.tscn"),EntitySpawner.SpawnEntityArgs.new(player.global_position+Vector2(220,-55),EntityType.ENEMY))
    if not is_instance_valid(e):
        check(false,"fixture_spawn")
        finish()
        return
    e.current_stats=e.current_stats.duplicate(false)
    e.current_stats.health=100000
    e.set_process(false)
    e.set_physics_process(false)
    cast=new_cast()
    cast.set_physics_process(false)
    var initial=cast.global_position
    var player_start=player.global_position
    player.global_position+=Vector2(55,35)
    check(cast.global_position==initial,"anchors_world_fixed_player_moved")
    player.global_position=player_start
    cast.apply_at(0.90)
    cast.apply_at(1.10)
    cast.apply_at(1.45)
    cast.apply_at(1.60)
    check(cast.seen[0].empty(),"prewarm_and_gap_no_hit")
    e._is_charmed=true
    cast.apply_at(1.38)
    check(cast.seen[0].empty(),"charmed_excluded")
    e._is_charmed=false
    cast.apply_at(1.38)
    var first=cast.seen[0].size()
    cast.apply_at(1.38)
    check(first==1 and cast.seen[0].size()==1,"rail_one_once")
    cast.apply_at(2.04)
    cast.apply_at(2.20)
    check(cast.seen[1].size()==1,"next_rail_rehit_shared_endpoint")
    e.global_position=initial
    cast.apply_at(4.50)
    cast.apply_at(4.53)
    check(cast.seen[3].size()==1,"finale_once")
    check(e.current_stats.health==99964,"native_damage_three_times_12")
    var tree=battle._entity_spawner.spawn_entity(load("res://entities/units/enemies/corrupted_tree/corrupted_tree.tscn"),EntitySpawner.SpawnEntityArgs.new(initial,EntityType.ENEMY))
    check(is_instance_valid(tree) and not cast.eligible(tree),"corrupted_tree_excluded")
    trace.store_line("FIXTURE remaining_hp="+str(e.current_stats.health))
    finish()
func _process(delta):
    if not started or mode!="natural": return
    clock+=delta
    if cast_clock<0:
        var candidate=null
        for e in battle._entity_spawner.get_all_enemies(false):
            if not is_instance_valid(e) or e.dead or e._is_charmed: continue
            var id=e.get_instance_id()
            var relative=e.global_position-player.global_position
            if last_enemy_positions.has(id) and delta>0:
                var velocity=(e.global_position-last_enemy_positions[id])/delta
                # Predict arrival at the top rail while its bright head travels.
                var projected=relative+velocity*1.20
                if relative.y < -105 and relative.y > -400 and velocity.y>10 and abs(projected.y+80)<55 and abs(projected.x)<190:
                    candidate=e
                    trace.store_line("CANDIDATE id=%d relative=%s velocity=%s projected=%s" % [id,str(relative),str(velocity),str(projected)])
                    break
            last_enemy_positions[id]=e.global_position
        if (candidate!=null and clock>=2.0) or clock>=25.0:
            cast=new_cast()
            cast_clock=clock
            origin=player.global_position
            trace.store_line("NATURAL_CAST spawner_count=%d candidate=%s" % [battle._entity_spawner.get_all_enemies(false).size(),str(candidate!=null)])
            trace.flush()
    if cast_clock>=0:
        var since=clock-cast_clock
        # Small downward movement keeps the player inside the enclosure and lures a northern chaser.
        if since>=0.12 and since<0.32: Input.action_press("button_move_down")
        else: Input.action_release("button_move_down")
        record_clock+=delta
        if record_clock>=0.05 and frame<105:
            record_clock=0
            var img=get_viewport().get_texture().get_data()
            img.flip_y()
            img.save_png("user://thunder-playable-frames/frame-%04d.png" % frame)
            frame+=1
        for e in battle._entity_spawner.get_all_enemies(false):
            if not is_instance_valid(e) or e.dead: continue
            var id=e.get_instance_id()
            var a=origin+Vector2(-220,-90)
            var b=origin+Vector2(220,-55)
            var d=b-a
            var now=e.global_position
            var side=d.cross(now-a)
            if samples.has(id) and d.cross(samples[id]-a)*side<0 and samples[id].distance_to(now)<80 and (now-a).dot(d)>0 and (now-a).dot(d)<d.length_squared():
                crosses+=1
                if since>=1.05 and since<1.39:
                    crossing_during_lane+=1
                    conductive_cross_ids[id]=true
                trace.store_line("NATURAL_CROSS enemy=%d cast_age=%.3f pos=%s" % [id,since,str(now)])
            samples[id]=now
        if since>6.0:
            Input.action_release("button_move_down")
            trace.store_line("NATURAL player_displacement=%.1f crossings=%d conductive_crossings=%d lane_hits=%d frames=%d" % [player.global_position.distance_to(origin),crosses,crossing_during_lane,lane_hits,frame])
            var matched=false
            for id in conductive_cross_ids:
                if hit_ids.has(id): matched=true
            var status="NOT_PROVEN_NO_LANE_HIT" if lane_hits==0 else "NOT_PROVEN_NO_MATCHED_CROSSING"
            if matched and player.global_position.distance_to(origin)>10: status="MATCHED_CROSS_AND_HIT_OBSERVED"
            trace.store_line("DEMONSTRATION "+status)
            finish()
func finish():
    trace.store_line("RESULT failures=%d" % failures)
    trace.close()
    get_tree().quit(0 if failures==0 else 1)
