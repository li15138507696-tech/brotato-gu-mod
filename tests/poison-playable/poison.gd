extends Node2D
signal event(name,data)
const COMBAT=preload("res://mods-unpacked/Local-Starter/scenes/gu_combat.gd")
const MAX_DISTANCE=100.0
const TRANSFER_DELAY=0.7
const LIFETIME=8.0
const TICK_INTERVAL=0.5
var battle
var caster
var player_index=0
var texture=null
var infected={}
var visited={}
var links=[]
var elapsed=0.0
func setup(b,p):
    battle=b
    caster=p
    player_index=p.player_index
func _ready():
    z_index=100
    var img=Image.new()
    if img.load("res://mods-unpacked/Local-Starter/poison-assets/venom_cyst.png")==OK:
        texture=ImageTexture.new()
        texture.create_from_image(img,0)
func eligible(e):
    if not is_instance_valid(e) or not e is Enemy: return false
    if e.dead or e._pending_die or e._is_charmed: return false
    if e.filename.to_lower().find("tree")>=0: return false
    if e.stats!=null and e.stats.resource_path.to_lower().find("tree")>=0: return false
    return true
func seed():
    var best=null
    var nearest=300.0
    for e in battle._entity_spawner.get_all_enemies(false):
        if not eligible(e): continue
        var d=e.global_position.distance_to(caster.global_position)
        if d<nearest:
            nearest=d
            best=e
    if best==null:
        emit_signal("event","SEED_MISS",{})
        return false
    var id=best.get_instance_id()
    if infected.has(id):
        var s=infected[id]
        if s.stacks<3:
            s.stacks+=1
            s.base+=2
        s.age=0.0
        emit_signal("event","STACK",{"id":id,"stacks":s.stacks,"base":s.base,"refreshed":true})
    else:
        infect(best,0)
    return true
func infect(e,hop):
    if not eligible(e) or (hop>0 and visited.has(e.get_instance_id())): return false
    var id=e.get_instance_id()
    if infected.has(id): return false
    visited[id]=true
    infected[id]={"target":weakref(e),"age":0.0,"spread_age":0.0,"tick_clock":0.0,"hop":hop,"sent":false,"stacks":1,"base":2 if hop==0 else 1,"pulse":0.0}
    emit_signal("event","INFECT",{"id":id,"hop":hop,"stacks":1,"base":infected[id].base,"pos":e.global_position})
    do_tick(id,"attach")
    return true
func do_tick(id,reason):
    if not infected.has(id): return
    var s=infected[id]
    var e=s.target.get_ref()
    if not eligible(e): return
    var bonus=3 if s.stacks==3 else 0
    var amount=COMBAT.hit_enemy(e,s.base+bonus,null,player_index)
    if amount>0 and bonus>0: s.pulse=0.24
    emit_signal("event","TICK",{"id":id,"reason":reason,"stacks":s.stacks,"base":s.base,"bonus":bonus,"requested":s.base+bonus,"actual":amount,"player":player_index,"pos":e.global_position})
func _process(delta):
    advance(delta)
    update()
    if elapsed>LIFETIME and infected.empty(): queue_free()
func advance(delta):
    elapsed+=delta
    var remove=[]
    for id in infected.keys():
        var s=infected[id]
        var e=s.target.get_ref()
        if not eligible(e):
            remove.append(id)
            continue
        var valid_dt=min(delta,max(0.0,LIFETIME-s.age))
        s.age+=valid_dt
        s.spread_age+=valid_dt
        s.pulse=max(0.0,s.pulse-delta)
        s.tick_clock+=valid_dt
        while s.tick_clock>=TICK_INTERVAL and eligible(e):
            s.tick_clock-=TICK_INTERVAL
            do_tick(id,"periodic")
        if not eligible(e):
            remove.append(id)
            continue
        if s.hop<2 and not s.sent and s.spread_age>=TRANSFER_DELAY and s.age<LIFETIME:
            s.sent=true
            var best=null
            var nearest=MAX_DISTANCE
            for other in battle._entity_spawner.get_all_enemies(false):
                if not eligible(other) or visited.has(other.get_instance_id()) or infected.has(other.get_instance_id()): continue
                var d=e.global_position.distance_to(other.global_position)
                if d<nearest:
                    nearest=d
                    best=other
            if best!=null and infect(best,s.hop+1):
                links.append({"from":weakref(e),"to":weakref(best),"age":0.0})
                emit_signal("event","TRANSFER",{"from":id,"to":best.get_instance_id(),"distance":nearest,"hop":s.hop+1})
        if s.age>=LIFETIME: remove.append(id)
    for id in remove:
        infected.erase(id)
        emit_signal("event","CLEANUP",{"id":id})
    for link in links: link.age+=delta
    while not links.empty() and links[0].age>=0.30: links.pop_front()
func _draw():
    for link in links:
        var a=link.from.get_ref()
        var b=link.to.get_ref()
        if not is_instance_valid(a) or not is_instance_valid(b): continue
        var p=to_local(a.global_position)+Vector2(0,-24)
        var q=to_local(b.global_position)+Vector2(0,-24)
        var end=p.linear_interpolate(q,clamp(link.age/0.22,0,1))
        draw_line(p,end,Color(0.65,0.31,0.75,0.35),7,false)
        draw_line(p,end,Color(1.0,0.68,0.27,0.85),2,false)
        draw_circle(end,5,Color(1,0.75,0.35,0.8))
    for id in infected:
        var s=infected[id]
        var e=s.target.get_ref()
        if not is_instance_valid(e): continue
        var intensity=float(s.stacks-1)/2.0
        var size=30.0+intensity*20.0
        var p=to_local(e.global_position)+Vector2(0,-38-size*0.2)
        if texture!=null:
            draw_texture_rect(texture,Rect2(p-Vector2.ONE*size/2,Vector2.ONE*size),false,Color(0.55+0.45*intensity,0.42+0.58*intensity,0.65+0.35*intensity,0.9))
        for n in range(s.stacks):
            draw_circle(p+Vector2((n-1)*8,22),2.8,Color(1,0.72,0.25,0.9))
        if s.pulse>0:
            var alpha=s.pulse/0.24
            draw_circle(p,27,Color(1,0.58,0.20,alpha*0.22))
            for n in range(6):
                var dir=Vector2.RIGHT.rotated(n*TAU/6+elapsed)
                draw_line(p+dir*16,p+dir*(25+(1-alpha)*14),Color(1,0.76,0.35,alpha*0.8),2,false)
