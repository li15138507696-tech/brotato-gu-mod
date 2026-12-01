extends Node2D
const COMBAT=preload("res://mods-unpacked/Local-Starter/scenes/gu_combat.gd")
const COMBO=preload("res://mods-unpacked/Local-Starter/sword/combo.gd")
var owner_cast
var index=0
var direction=Vector2.RIGHT
var age=0.0
var launched=false
var state="out"
var parked=0.0
var travel=0.0
var out_time=0.0
var target=null
var out_seen={}
var back_seen={}
var body
var shadow
var gather_offset=Vector2.ZERO
var pos setget set_pos,get_pos
func set_pos(value): global_position=value
func get_pos(): return global_position
func _ready():
    z_index=100
    var img=Image.new()
    if img.load("res://mods-unpacked/Local-Starter/sword-assets/flying_sword.png")==OK:
        var cropped=img.get_rect(img.get_used_rect())
        var texture=ImageTexture.new()
        texture.create_from_image(cropped,0)
        shadow=Sprite.new()
        shadow.texture=texture
        shadow.modulate=Color(0.09,0.08,0.07,0.65)
        shadow.position=Vector2(2,3)
        shadow.scale=Vector2(190.0/cropped.get_width(),190.0/cropped.get_width()*1.1)
        add_child(shadow)
        body=Sprite.new()
        body.texture=texture
        body.modulate=Color(0.88,0.90,0.93,1.0)
        body.scale=shadow.scale
        add_child(body)
    visible=false
func setup(c,i,start,heading,delay):
    owner_cast=c
    if owner_cast.empowered and is_instance_valid(body):
        body.modulate=Color(1.0,0.86,0.48,1.0)
        body.scale.y*=1.6
    index=i
    global_position=start
    direction=heading
    age=delay
    if owner_cast.empowered:
        gather_offset=start-owner_cast.caster.global_position
        visible=true
        rotation=direction.angle()
func eligible(e):
    if not is_instance_valid(e) or not e is Enemy or e.is_queued_for_deletion() or not e.is_inside_tree(): return false
    if e.dead or e._pending_die or e._is_charmed or e._prevent_targeting: return false
    if e.filename.to_lower().find("tree")>=0: return false
    if e.stats!=null and e.stats.resource_path.to_lower().find("tree")>=0: return false
    return true
func in_range(e):
    if not is_instance_valid(owner_cast) or not is_instance_valid(owner_cast.caster): return false
    var w=owner_cast.weapon
    var limit=w.current_stats.max_range if is_instance_valid(w) and not w.is_queued_for_deletion() else 360.0
    return eligible(e) and e.global_position.distance_to(owner_cast.caster.global_position)<=limit
func target_of():
    return target.get_ref() if target!=null else null
func acquire():
    var chosen=owner_cast.acquire(self)
    target=weakref(chosen) if chosen!=null else null
    if chosen!=null:
        var heading=(chosen.global_position-global_position).normalized()
        if heading.length_squared()>0: direction=heading
    var trace=owner_cast.trace
    if trace!=null and trace.is_open():
        trace.store_line("TARGET sword=%d node=%d id=%s direction=%s" % [index,get_instance_id(),str(chosen.get_instance_id()) if chosen!=null else "none",str(direction)])
        trace.flush()
    return chosen
func distance_segment(p,a,b):
    var d=b-a
    if d.length_squared()<0.001: return p.distance_to(a)
    return p.distance_to(a+d*clamp((p-a).dot(d)/d.length_squared(),0.0,1.0))
func strike(a,b,back):
    var seen=back_seen if back else out_seen
    for enemy in owner_cast.battle._entity_spawner.get_all_enemies(false):
        if eligible(enemy) and not seen.has(enemy.get_instance_id()) and distance_segment(enemy.global_position,a,b)<24:
            seen[enemy.get_instance_id()]=true
            var boosted=owner_cast.empowered and COMBO.complete(owner_cast.caster.player_index)
            var hit_damage=owner_cast.sword_damage(index)
            var dealt=COMBAT.hit_enemy(enemy,hit_damage,owner_cast.weapon,owner_cast.caster.player_index) if hit_damage>0 else 0
            if boosted and dealt>0:
                var slash=Node2D.new()
                slash.set_script(load("res://mods-unpacked/Local-Starter/sword/slash.gd"))
                owner_cast.battle.add_child(slash)
                slash.global_position=enemy.global_position
            var trace=owner_cast.trace
            if trace!=null and trace.is_open():
                trace.store_line("HIT sword=%d phase=%s id=%d damage=%d player=%d" % [index,"return" if back else "out",enemy.get_instance_id(),dealt,owner_cast.caster.player_index])
                trace.flush()
func _physics_process(delta):
    if not is_instance_valid(owner_cast) or owner_cast.is_queued_for_deletion() or not is_instance_valid(owner_cast.caster) or owner_cast.caster.is_queued_for_deletion() or owner_cast.caster.dead or owner_cast.caster.cleaning_up or not is_instance_valid(owner_cast.battle) or owner_cast.battle.is_queued_for_deletion() or owner_cast.battle._cleaning_up:
        queue_free()
        return
    age+=delta
    if age<0:
        if owner_cast.empowered:
            global_position=owner_cast.caster.global_position+gather_offset
        return
    if state=="done":
        queue_free()
        return
    visible=true
    if not launched:
        launched=true
        acquire()
    var old=global_position
    if state=="out":
        var enemy=target_of()
        if not in_range(enemy): enemy=acquire()
        out_time+=delta
        if enemy!=null and travel<360.0 and out_time<=0.5:
            var heading=(enemy.global_position-global_position).normalized()
            if heading.length_squared()>0: direction=heading
            var step=min(720*delta,360.0-travel)
            global_position+=direction*step
            travel+=step
            strike(old,global_position,false)
        if enemy==null or travel>=359.99 or out_time>=0.5: state="park"
    elif state=="park":
        parked+=delta
        if parked>=1.4:
            state="back"
            var trace=owner_cast.trace
            if trace!=null and trace.is_open():
                trace.store_line("AUTO_RECALL sword=%d parked=%s" % [index,str(parked)])
                trace.flush()
    elif state=="back":
        var speed=960 if COMBO.owned(COMBO.SHEATH,owner_cast.caster.player_index) else 800
        global_position=global_position.move_toward(owner_cast.caster.global_position,speed*delta)
        if global_position.distance_squared_to(old)>0.0001: direction=(global_position-old).normalized()
        strike(old,global_position,true)
        if global_position.distance_to(owner_cast.caster.global_position)<5:
            state="done"
            owner_cast.returned+=1
            visible=false
            queue_free()
    rotation=direction.angle()
    update()
func _draw():
    if launched and state!="park" and state!="done":
        draw_line(Vector2(-82,0),Vector2(-48,0),Color(0.75,0.79,0.8,0.16),3,false)
