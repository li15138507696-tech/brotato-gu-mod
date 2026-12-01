extends Node2D
const SWORD=preload("res://mods-unpacked/Local-Starter/paths/sword/sword_entity.gd")
const FANG_STATE = preload("res://mods-unpacked/Local-Starter/systems/fang_yuan_state.gd")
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
var sword_marks = 0
func setup(battle_scene,caster_player,logfile,sword_weapon=null,aim=Vector2.RIGHT,fixture_count=1):
    battle=battle_scene
    caster=caster_player
    trace=logfile
    weapon=sword_weapon
    if not is_instance_valid(caster):
        queue_free()
        return
    if is_instance_valid(sword_weapon): damage=sword_weapon.current_stats.damage
    global_position=Vector2.ZERO
    var direction = aim.normalized() if aim.length_squared() > 0.0 else Vector2.ZERO
    var normal=Vector2(-direction.y,direction.x)
    base_count=int(clamp(sword_weapon.tier+1,1,4)) if is_instance_valid(sword_weapon) else int(clamp(fixture_count,1,4))
    sword_marks = FANG_STATE.get_marks(caster.player_index, "sword") if is_instance_valid(caster) else 0
    if sword_marks >= 75:
        base_count = int(clamp(base_count + 1, 1, 5))
    var count=base_count*3 if empowered else base_count
    budget=int(round(damage*base_count*1.5)) if empowered else damage*count
    var ids=[]
    for sword_index in range(count):
        var entity=SWORD.new()
        add_child(entity)
        var lateral=(sword_index-(count-1)/2.0)
        var offset=normal*lateral*24.0-direction*(85.0+abs(lateral)*8.0) if empowered else normal*lateral*25.0
        entity.setup(self,sword_index,caster_player.global_position+offset,direction,-0.25-sword_index*0.04 if empowered else -sword_index*0.15)
        swords.append(entity)
        ids.append(entity.get_instance_id())
    if is_instance_valid(caster) and is_instance_valid(battle):
        _show_array(caster.global_position, false)
func acquire(blade):
    if empowered:
        var locked=locked_target.get_ref() if locked_target!=null else null
        if blade.in_range(locked): return locked
        var nearest=null
        var nearest_distance=INF
        for enemy in battle._entity_spawner.get_all_enemies(false):
            if not blade.in_range(enemy): continue
            var distance_squared=caster.global_position.distance_squared_to(enemy.global_position)
            if distance_squared<nearest_distance:
                nearest=enemy
                nearest_distance=distance_squared
        locked_target=weakref(nearest) if nearest!=null else null
        return nearest
    var claimed={}
    for other in swords:
        if not is_instance_valid(other) or other.is_queued_for_deletion() or other==blade or other.state!="out": continue
        var tracked_target=other.target_of()
        if blade.in_range(tracked_target): claimed[tracked_target.get_instance_id()]=true
    var best=null
    var fallback=null
    var best_distance=INF
    var fallback_distance=INF
    for enemy in battle._entity_spawner.get_all_enemies(false):
        if not blade.in_range(enemy): continue
        var distance_squared=blade.global_position.distance_squared_to(enemy.global_position)
        if distance_squared<fallback_distance:
            fallback=enemy
            fallback_distance=distance_squared
        if not claimed.has(enemy.get_instance_id()) and distance_squared<best_distance:
            best=enemy
            best_distance=distance_squared
    return fallback if best==null else best
func sword_damage(index):
    if not empowered: return damage
    var count=swords.size()
    return int(budget/count)+(1 if index<budget%count else 0)
func _physics_process(delta):
    if not is_instance_valid(caster) or caster.is_queued_for_deletion() or caster.dead or caster.cleaning_up or not is_instance_valid(battle) or battle.is_queued_for_deletion() or battle._cleaning_up or (is_instance_valid(weapon) and (weapon.is_queued_for_deletion() or not caster.current_weapons.has(weapon))):
        queue_free()
        return
    elapsed+=delta
    var completed=true
    for blade in swords:
        if is_instance_valid(blade) and not blade.is_queued_for_deletion() and blade.state!="done": completed=false
    if completed:
        if returned > 0:
            _show_array(caster.global_position, true)
        if returned==swords.size() and is_instance_valid(weapon) and not weapon.is_queued_for_deletion(): weapon.combo_completed()
        queue_free()

func _show_array(origin: Vector2, converging: bool) -> void:
    # The pulse must finish even when the last sword frees this cast.
    var ring = CastingRing.new()
    ring.converging = converging
    ring.empowered = empowered
    battle.add_child(ring)
    ring.global_position = origin


class CastingRing:
    extends Node2D

    const DURATION = 0.32
    var age = 0.0
    var converging = false
    var empowered = false

    func _ready() -> void:
        z_index = 90

    func _process(delta: float) -> void:
        age += delta
        if age >= DURATION:
            queue_free()
        else:
            update()

    func _draw() -> void:
        var progress = clamp(age / DURATION, 0.0, 1.0)
        var fade = (1.0 - progress) * (1.0 - progress)
        var phase = age * (-4.0 if converging else 4.0)
        var rim = lerp(28.0, 64.0 if empowered else 51.0, progress)
        var cyan = Color(0.35, 0.91, 1.0, fade)
        var gold = Color(1.0, 0.88, 0.45, fade) if converging or empowered else Color(0.84, 0.99, 1.0, fade)
        draw_arc(Vector2.ZERO, rim - 9.0, 0.0, TAU, 40, Color(0.16, 0.72, 1.0, fade * 0.48), 1.2, true)
        for rune_index in range(4):
            var angle = phase + rune_index * PI * 0.5
            draw_arc(Vector2.ZERO, rim, angle - 0.45, angle + 0.45, 12, cyan, 2.2, true)
        for tick_index in range(8):
            var ray = Vector2.RIGHT.rotated(tick_index * PI * 0.25)
            var tip = ray * (rim + (11.0 if tick_index % 2 == 0 else 5.0))
            draw_line(ray * (rim - 5.0), tip, gold, 1.5, true)
        if converging:
            draw_arc(Vector2.ZERO, rim + 4.0, 0.0, TAU, 40, gold, 2.6, true)
            draw_circle(Vector2.ZERO, 13.0 * (1.0 - progress), Color(0.79, 0.97, 1.0, fade * 0.52))

