extends Node2D
signal landed(lane,enemy_id,amount,when)
const VISUAL=preload("res://mods-unpacked/Local-Starter/playable/visual.gd")
const COMBAT=preload("res://mods-unpacked/Local-Starter/scenes/gu_combat.gd")
const DAMAGE=12
const RAIL_WIDTH=22.0
const FINAL_RADIUS=85.0
var visual
var battle
var caster
var elapsed=0.0
var seen=[{}, {}, {}, {}]
var trace=null
var caster_index=0
var done=false
func setup(b,p,trace_file):
    battle=b
    caster=p
    caster_index=p.player_index
    trace=trace_file
    global_position=p.global_position
func _ready():
    visual=VISUAL.new()
    add_child(visual)
    z_index=100
func _physics_process(delta):
    if done: return
    elapsed+=delta
    visual.t=elapsed
    visual.update()
    apply_at(elapsed)
    if elapsed>=5.2:
        done=true
        queue_free()
func apply_at(now):
    if not is_instance_valid(battle): return
    var targets=battle._entity_spawner.get_all_enemies(false)
    for i in range(3):
        var age=now-visual.starts[i]
        # Only the growing bright portion conducts. Retiring glow begins at 0.64.
        if age<0.30 or age>=0.64: continue
        var fraction=clamp((age-0.30)/0.34,0,1)
        var a=global_position+visual.anchors[visual.pairs[i][0]]
        var b=global_position+visual.anchors[visual.pairs[i][1]]
        var end=a.linear_interpolate(b,fraction)
        for enemy in targets:
            if eligible(enemy) and not seen[i].has(enemy.get_instance_id()) and distance_segment(enemy.global_position,a,end)<=RAIL_WIDTH:
                hit(enemy,i,now)
    if now>=4.45 and now<4.57:
        for enemy in targets:
            if eligible(enemy) and not seen[3].has(enemy.get_instance_id()) and enemy.global_position.distance_to(global_position)<=FINAL_RADIUS:
                hit(enemy,3,now)
func eligible(enemy):
    if not is_instance_valid(enemy) or not enemy is Enemy: return false
    if enemy.dead or enemy._pending_die or enemy._is_charmed: return false
    # Corrupted trees are Enemy instances, while ordinary trees are Neutral.
    if enemy.filename.to_lower().find("tree")>=0: return false
    if enemy.stats != null and enemy.stats.resource_path.to_lower().find("tree")>=0: return false
    return true
func distance_segment(p,a,b):
    var d=b-a
    if d.length_squared()<0.001: return p.distance_to(a)
    return p.distance_to(a+d*clamp((p-a).dot(d)/d.length_squared(),0.0,1.0))
func hit(enemy,lane,now):
    seen[lane][enemy.get_instance_id()]=true
    var amount=COMBAT.hit_enemy(enemy,DAMAGE,null,caster_index)
    emit_signal("landed",lane,enemy.get_instance_id(),amount,now)
    if trace!=null and trace.is_open():
        trace.store_line("HIT lane=%d time=%.3f id=%d damage=%d enemy=%s player=%d pos=%s" % [lane,now,enemy.get_instance_id(),amount,enemy.name,caster_index,str(enemy.global_position)])
        trace.flush()
