extends Node
const POISON=preload("res://mods-unpacked/Local-Starter/poison/poison.gd")
var mode="visible"
var battle=null
var player=null
var cast=null
var trace=File.new()
var failures=0
var clock=0.0
var cast_time=-1.0
var record_clock=0.0
var frame=0
var seeded=false
var second=false
var third=false
var targets=[]
var events=[]
func _enter_tree():
    AudioServer.set_bus_mute(0,true)
func _ready():
    pause_mode=Node.PAUSE_MODE_PROCESS
    mode=OS.get_environment("POISON_PLAY_MODE")
    if mode=="": mode="visible"
    trace.open("user://poison-playable-"+mode+".txt",File.WRITE)
    trace.store_line("MASTER_MUTED "+str(AudioServer.is_bus_mute(0)))
    call_deferred("run")
func check(ok,label):
    trace.store_line(("PASS " if ok else "FAIL ")+label)
    trace.flush()
    if not ok: failures+=1
func on_event(event_name,data):
    events.append({"name":event_name,"data":data})
    trace.store_line("EVENT "+event_name+" "+str(data))
    trace.flush()
func start_seed():
    if not is_instance_valid(battle) or not is_instance_valid(player): return false
    if not is_instance_valid(cast):
        cast=POISON.new()
        battle.add_child(cast)
        cast.setup(battle,player)
        cast.connect("event",self,"on_event")
        if cast.texture==null:
            check(false,"texture_loaded")
            cast.queue_free()
            return false
    return cast.seed()
func _input(e):
    if e is InputEventKey and e.pressed and not e.echo and e.scancode==KEY_F7: start_seed()
func key():
    var e=InputEventKey.new()
    e.scancode=KEY_F7
    e.pressed=true
    _input(e)
func run():
    yield(get_tree().create_timer(3),"timeout")
    if not ProgressData.saved_run_state.get("has_run_state",false):
        check(false,"seed_save_exists")
        finish()
        return
    RunData.continue_current_run_in_shop()
    if mode=="controlled" or mode=="natural": RunData.remove_all_weapons(0)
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
    if mode=="controlled" or mode=="natural":
        var manager=get_tree().root.find_node("KillerMoveSystem",true,false)
        if is_instance_valid(manager): manager.set_process(false)
        for node in battle.get_children():
            if str(node.name).begins_with("MortalFireSeaTwinDragons") or str(node.name).begins_with("MortalIceBladeStorm"): node.queue_free()
        trace.store_line("ISOLATION weapons_removed=true manager_paused="+str(is_instance_valid(manager) and not manager.is_processing()))
    if mode=="controlled":
        controlled()
        return
    if mode=="natural":
        trace.store_line("NATURAL normal_spawner=true no_fixed_targets=true no_enemy_teleport=true scripted_F7=true")
        Directory.new().make_dir_recursive("user://poison-playable-frames")
        return
    if mode=="smoke":
        trace.store_line("SMOKE F7 binding loaded")
        finish()
        return
    trace.store_line("VISIBLE F7 applies or stacks poison; no F8")
    trace.flush()
func count_ticks(id):
    var n=0
    for ev in events:
        if ev.name=="TICK" and ev.data.id==id: n+=1
    return n
func last_tick(id):
    for i in range(events.size()-1,-1,-1):
        if events[i].name=="TICK" and events[i].data.id==id: return events[i].data
    return {}
func controlled():
    battle._entity_spawner.set_physics_process(false)
    for e in battle._entity_spawner.get_all_enemies(false).duplicate():
        if is_instance_valid(e) and not e.dead: e.despawn()
    for offset in [Vector2(80,0),Vector2(155,0),Vector2(230,0),Vector2(420,0)]:
        var e=battle._entity_spawner.spawn_entity(load("res://entities/units/enemies/enemy.tscn"),EntitySpawner.SpawnEntityArgs.new(player.global_position+offset,EntityType.ENEMY))
        if is_instance_valid(e):
            e.current_stats=e.current_stats.duplicate(false)
            e.current_stats.health=100000
            e.set_process(false)
            e.set_physics_process(false)
            targets.append(e)
    check(targets.size()==4,"fixture_spawn")
    if targets.size()!=4:
        finish()
        return
    var tree=battle._entity_spawner.spawn_entity(load("res://entities/units/enemies/corrupted_tree/corrupted_tree.tscn"),EntitySpawner.SpawnEntityArgs.new(player.global_position+Vector2(20,0),EntityType.ENEMY))
    if is_instance_valid(tree):
        tree.set_process(false)
        tree.set_physics_process(false)
    key()
    if not is_instance_valid(cast):
        check(false,"f7_seed")
        finish()
        return
    cast.set_process(false)
    var id=targets[0].get_instance_id()
    check(cast.visited.has(id) and last_tick(id).reason=="attach" and last_tick(id).actual>0 and last_tick(id).bonus==0,"immediate_first_tick")
    check(not cast.eligible(tree),"tree_excluded")
    targets[3]._is_charmed=true
    check(not cast.eligible(targets[3]),"charm_excluded")
    targets[3]._is_charmed=false
    cast.advance(0.5)
    check(count_ticks(id)==2 and last_tick(id).actual>0 and last_tick(id).bonus==0,"second_tick_no_bonus")
    key()
    cast.advance(0.5)
    check(last_tick(id).stacks==2 and last_tick(id).base==4 and last_tick(id).bonus==0 and last_tick(id).actual>0,"two_stacks_no_bonus")
    key()
    cast.advance(0.5)
    check(last_tick(id).stacks==3 and last_tick(id).base==6 and last_tick(id).bonus==3 and last_tick(id).actual>0,"third_stack_bonus")
    var before=count_ticks(id)
    key()
    key()
    check(cast.infected[id].stacks==3 and count_ticks(id)==before and cast.infected[id].age==0.0,"cap_refresh_without_free_tick")
    check(cast.visited.has(targets[1].get_instance_id()) and cast.infected[targets[1].get_instance_id()].base==1,"nearby_weaker_transfer")
    check(not cast.visited.has(targets[3].get_instance_id()),"distant_uninfected")
    cast.advance(8.01)
    var after=count_ticks(id)
    cast.advance(1.0)
    check(not cast.infected.has(id) and count_ticks(id)==after,"expiration_stops_ticks")
    check(event_count("TRANSFER")<=2,"no_relay_refresh_loop")
    var lethal=POISON.new()
    battle.add_child(lethal)
    lethal.setup(battle,player)
    lethal.set_process(false)
    lethal.infect(targets[1],0)
    targets[1].current_stats.health=1
    lethal.advance(0.8)
    check((targets[1].dead or targets[1]._pending_die) and not lethal.visited.has(targets[2].get_instance_id()),"dead_tick_host_cannot_transfer")
    finish()
func event_count(event_name):
    var n=0
    for ev in events:
        if ev.name==event_name: n+=1
    return n
func _process(delta):
    if not is_instance_valid(battle) or mode!="natural": return
    clock+=delta
    if not seeded and clock>2.0:
        var nearest=null
        var distance=300.0
        for e in battle._entity_spawner.get_all_enemies(false):
            if not is_instance_valid(e) or not e is Enemy or e.dead or e._pending_die or e._is_charmed: continue
            if e.filename.to_lower().find("tree")>=0 or (e.stats!=null and e.stats.resource_path.to_lower().find("tree")>=0): continue
            var d=e.global_position.distance_to(player.global_position)
            if d<distance:
                nearest=e
                distance=d
        if nearest!=null:
            key()
            seeded=is_instance_valid(cast) and not cast.infected.empty()
            if seeded:
                cast_time=clock
                trace.store_line("NATURAL_INITIAL id="+str(nearest.get_instance_id()))
        elif clock>20:
            trace.store_line("NATURAL NOT_PROVEN_NO_HOST")
            finish()
            return
    if seeded:
        var age=clock-cast_time
        record_clock+=delta
        if record_clock>=0.05 and frame<110:
            record_clock=0
            var img=get_viewport().get_texture().get_data()
            img.flip_y()
            img.save_png("user://poison-playable-frames/frame-%04d.png" % frame)
            frame+=1
        if age>=0.20 and not second:
            second=true
            key()
        if age>=0.40 and not third:
            third=true
            key()
        if age>=5.6:
            var count=0
            var bonus=0
            for ev in events:
                if ev.name=="TICK" and ev.data.actual>0:
                    count+=1
                    if ev.data.bonus>0: bonus+=1
            trace.store_line("NATURAL positive_ticks=%d positive_bonus_ticks=%d %s" % [count,bonus,"THREE_STACK_DAMAGE_OBSERVED" if bonus>0 else "THREE_STACK_NOT_PROVEN"])
            trace.store_line("FRAMES "+str(frame))
            finish()
func finish():
    trace.store_line("RESULT failures="+str(failures))
    trace.close()
    get_tree().quit(0 if failures==0 else 1)
