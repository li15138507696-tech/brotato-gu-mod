extends Node2D
const SWORD=preload("res://mods-unpacked/Local-Starter/sword/sword_entity.gd")
var battle
var caster
var weapon
var damage=12
var swords=[]
var elapsed=0.0
var trace=null
var empowered=false
var returned=0
var locked_target=null
var budget=0
var base_count=1
func setup(b,p,logfile,w=null,aim=Vector2.RIGHT,fixture_count=1):
    battle=b
    caster=p
    trace=logfile
    weapon=w
    if is_instance_valid(w): damage=w.current_stats.damage
    global_position=Vector2.ZERO
    var direction=aim.normalized()
    var normal=Vector2(-direction.y,direction.x)
    base_count=int(clamp(w.tier+1,1,4)) if is_instance_valid(w) else int(clamp(fixture_count,1,4))
    var count=base_count*3 if empowered else base_count
    budget=int(round(damage*base_count*1.5)) if empowered else damage*count
    var ids=[]
    for i in range(count):
        var entity=SWORD.new()
        add_child(entity)
        var lateral=(i-(count-1)/2.0)
        var offset=normal*lateral*24.0-direction*(85.0+abs(lateral)*8.0) if empowered else normal*lateral*25.0
        entity.setup(self,i,p.global_position+offset,direction,-0.25-i*0.04 if empowered else -i*0.15)
        swords.append(entity)
        ids.append(entity.get_instance_id())
    if trace!=null and trace.is_open():
        trace.store_line("LAUNCH damage=%d cooldown=%s tier=%s count=%d empowered=%s nodes=%s" % [damage,str(w._current_cooldown) if is_instance_valid(w) else "fixture",str(w.tier) if is_instance_valid(w) else "fixture",count,str(empowered),str(ids)])
        if empowered: trace.store_line("ULTIMATE budget=%d base=%d gather=0.25 stagger=0.04" % [budget,base_count])
        trace.flush()
func acquire(s):
    if empowered:
        var locked=locked_target.get_ref() if locked_target!=null else null
        if s.in_range(locked): return locked
        var nearest=null
        var nearest_distance=INF
        for e in battle._entity_spawner.get_all_enemies(false):
            if not s.in_range(e): continue
            var d=caster.global_position.distance_squared_to(e.global_position)
            if d<nearest_distance:
                nearest=e
                nearest_distance=d
        locked_target=weakref(nearest) if nearest!=null else null
        return nearest
    var claimed={}
    for other in swords:
        if not is_instance_valid(other) or other.is_queued_for_deletion() or other==s or other.state!="out": continue
        var t=other.target_of()
        if s.in_range(t): claimed[t.get_instance_id()]=true
    var best=null
    var fallback=null
    var best_distance=INF
    var fallback_distance=INF
    for e in battle._entity_spawner.get_all_enemies(false):
        if not s.in_range(e): continue
        var d=s.global_position.distance_squared_to(e.global_position)
        if d<fallback_distance:
            fallback=e
            fallback_distance=d
        if not claimed.has(e.get_instance_id()) and d<best_distance:
            best=e
            best_distance=d
    return fallback if best==null else best
func sword_damage(index):
    if not empowered: return damage
    var count=swords.size()
    return int(budget/count)+(1 if index<budget%count else 0)
func _physics_process(delta):
    if not is_instance_valid(caster) or caster.is_queued_for_deletion() or caster.dead or caster.cleaning_up or not is_instance_valid(battle) or battle.is_queued_for_deletion() or battle._cleaning_up:
        queue_free()
        return
    elapsed+=delta
    var completed=true
    for s in swords:
        if is_instance_valid(s) and not s.is_queued_for_deletion() and s.state!="done": completed=false
    if completed:
        if returned==swords.size() and is_instance_valid(weapon) and not weapon.is_queued_for_deletion(): weapon.combo_completed()
        queue_free()
