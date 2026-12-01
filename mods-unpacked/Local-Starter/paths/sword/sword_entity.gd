extends Node2D
const COMBAT=preload("res://mods-unpacked/Local-Starter/scenes/gu_combat.gd")
const COMBO=preload("res://mods-unpacked/Local-Starter/paths/sword/combo.gd")
const HILT_OFFSET = Vector2(-56.0, 0.0)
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
var _trail = []
var _sword_qi_spent = false
var _return_sparks
var pos setget set_pos,get_pos
func set_pos(value): global_position=value
func get_pos(): return global_position
func _ready():
    z_index=100
    var img=Image.new()
    if img.load("res://mods-unpacked/Local-Starter/paths/sword/assets/flying_sword.png")==OK:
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
func setup(sword_cast,sword_index,start,heading,delay):
    owner_cast=sword_cast
    if is_instance_valid(owner_cast) and owner_cast.empowered and is_instance_valid(body):
        body.modulate=Color(1.0,0.86,0.48,1.0)
        body.scale.y*=1.6
    index=sword_index
    global_position=start
    direction=heading
    age=delay
    if is_instance_valid(owner_cast) and owner_cast.empowered and is_instance_valid(owner_cast.caster):
        gather_offset=start-owner_cast.caster.global_position
        visible=true
        rotation=direction.angle()
func eligible(enemy):
    if not is_instance_valid(enemy) or not enemy is Enemy or enemy.is_queued_for_deletion() or not enemy.is_inside_tree(): return false
    if enemy.dead or enemy._pending_die or enemy._is_charmed or enemy._prevent_targeting: return false
    if enemy.filename.to_lower().find("tree")>=0: return false
    if enemy.stats!=null and enemy.stats.resource_path.to_lower().find("tree")>=0: return false
    return true
func in_range(enemy):
    if not is_instance_valid(owner_cast) or not is_instance_valid(owner_cast.caster): return false
    var sword_weapon=owner_cast.weapon
    var limit=sword_weapon.current_stats.max_range if is_instance_valid(sword_weapon) and not sword_weapon.is_queued_for_deletion() else 360.0
    return eligible(enemy) and enemy.global_position.distance_to(owner_cast.caster.global_position)<=limit
func target_of():
    return target.get_ref() if target!=null else null
func watch_enemy(enemy):
    if is_instance_valid(enemy) and not enemy.is_connected("died",self,"on_enemy_died"):
        enemy.connect("died",self,"on_enemy_died")
func on_enemy_died(enemy, args):
    if not is_instance_valid(enemy):
        return
    out_seen.erase(enemy.get_instance_id())
    back_seen.erase(enemy.get_instance_id())
    if args.cleaning_up:
        return
    if target_of()==enemy:
        target=null
    if is_instance_valid(owner_cast) and owner_cast.locked_target!=null and owner_cast.locked_target.get_ref()==enemy:
        owner_cast.locked_target=null
func acquire():
    var chosen=owner_cast.acquire(self)
    target=weakref(chosen) if chosen!=null else null
    if is_instance_valid(chosen):
        watch_enemy(chosen)
        var offset = chosen.global_position - global_position
        if offset.length_squared() > 0.0: direction = offset.normalized()
    return chosen
func distance_segment(point,segment_start,segment_end):
    var segment_delta=segment_end-segment_start
    if segment_delta.length_squared()<0.001: return point.distance_to(segment_start)
    return point.distance_to(segment_start+segment_delta*clamp((point-segment_start).dot(segment_delta)/segment_delta.length_squared(),0.0,1.0))
func strike(segment_start,segment_end,back):
    var seen=back_seen if back else out_seen
    if not is_instance_valid(owner_cast.battle._entity_spawner):
        return
    var enemies = owner_cast.battle._entity_spawner.get_all_enemies(false)
    var sword_marks = owner_cast.sword_marks
    for enemy in enemies:
        if eligible(enemy) and not seen.has(enemy.get_instance_id()) and distance_segment(enemy.global_position,segment_start,segment_end)<24:
            watch_enemy(enemy)
            seen[enemy.get_instance_id()]=true
            var boosted=owner_cast.empowered and COMBO.complete(owner_cast.caster.player_index)
            var hit_damage=owner_cast.sword_damage(index)
            var contact = enemy.global_position
            var dealt=COMBAT.hit_enemy(enemy,hit_damage,owner_cast.weapon,owner_cast.caster.player_index) if hit_damage>0 else 0
            if dealt <= 0:
                continue
            if back:
                _add_return_spark(contact, boosted)
            var release_sword_qi = sword_marks >= 100 and not _sword_qi_spent
            if boosted or (back and sword_marks >= 50) or release_sword_qi:
                var slash=Node2D.new()
                slash.set_script(load("res://mods-unpacked/Local-Starter/paths/sword/slash.gd"))
                owner_cast.battle.add_child(slash)
                slash.global_position=enemy.global_position if is_instance_valid(enemy) else contact
                slash.rotation = direction.angle()
            if release_sword_qi:
                _sword_qi_spent = true
                var splash_damage = int(max(1, round(dealt * 0.45)))
                var remaining = 3
                for candidate in enemies:
                    if candidate == enemy or not eligible(candidate) or contact.distance_squared_to(candidate.global_position) > 65.0 * 65.0:
                        continue
                    COMBAT.hit_enemy(candidate, splash_damage, owner_cast.weapon, owner_cast.caster.player_index)
                    remaining -= 1
                    if remaining == 0:
                        break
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
    var old_hilt = to_global(HILT_OFFSET)
    if not launched:
        launched=true
        acquire()
        old_hilt = global_position + HILT_OFFSET.rotated(direction.angle())
    var old=global_position
    var speed_multiplier = 1.15 if owner_cast.sword_marks >= 25 else 1.0
    if state=="out":
        var travel_limit = 360.0 * speed_multiplier
        var enemy=target_of()
        if not in_range(enemy): enemy=acquire()
        out_time+=delta
        if is_instance_valid(enemy) and travel < travel_limit and out_time<=0.5:
            var offset = enemy.global_position - global_position
            if offset.length_squared() > 0.0: direction = offset.normalized()
            var step=min(720 * speed_multiplier * delta,travel_limit - travel)
            global_position+=direction*step
            travel+=step
            strike(old,global_position,false)
        if enemy==null or travel >= travel_limit - 0.01 or out_time>=0.5: state="park"
    elif state=="park":
        parked+=delta
        if parked>=1.4:
            state="back"
    elif state=="back":
        var speed=960 if COMBO.owned(COMBO.SHEATH,owner_cast.caster.player_index) else 800
        global_position=global_position.move_toward(owner_cast.caster.global_position,speed * speed_multiplier * delta)
        if global_position.distance_squared_to(old)>0.0001: direction=(global_position-old).normalized()
        strike(old,global_position,true)
        if global_position.distance_to(owner_cast.caster.global_position)<5:
            state="done"
            owner_cast.returned+=1
            visible=false
            queue_free()
    rotation=direction.angle()
    if global_position.distance_squared_to(old) > 0.01:
        _trail.append(old_hilt)
        if _trail.size() > 8: _trail.pop_front()
    if state == "park":
        _trail.clear()
    update()

func _draw():
    var empowered = is_instance_valid(owner_cast) and owner_cast.empowered
    var azure = Color(0.45, 0.96, 1.0, 0.85) if empowered else Color(0.16, 0.72, 1.0, 0.8)
    var ice = Color(0.84, 0.99, 1.0, 0.95)
    var highlight = Color(1.0, 0.88, 0.45, 0.95) if empowered else ice
    if state == "park":
        var phase = parked * 2.5
        var halo = PoolVector2Array()
        for point_index in range(9):
            halo.append(Vector2.RIGHT.rotated(phase + point_index * TAU / 8.0) * 40.0)
        draw_polyline(halo, Color(azure.r, azure.g, azure.b, 0.44), 1.5, true)
        for side in range(2):
            var arc_start = -phase + side * PI
            draw_arc(Vector2.ZERO, 48.0, arc_start, arc_start + 1.7, 14, highlight, 1.5, true)
    elif state != "done":
        _draw_trail(azure, ice)
        var returning = state == "back"
        for side in [-1, 1]:
            var wind = PoolVector2Array([Vector2(65, side * 7), Vector2(39, side * 14), Vector2(-57 if returning else 11, side * 22)])
            draw_polyline(wind, Color(azure.r, azure.g, azure.b, 0.52), 1.5, true)
            if returning:
                draw_line(Vector2(-45, side * 10), Vector2(-116, side * 27), azure, 1.0, true)
        var tip = Vector2(89.0, 0.0)
        var flare_length = 22.0 if empowered else 13.0
        draw_colored_polygon(PoolVector2Array([tip + Vector2(-12, 0), tip + Vector2(0, -4), tip + Vector2(flare_length, 0), tip + Vector2(0, 4)]), highlight)
        draw_line(tip - Vector2(0, 8), tip + Vector2(0, 8), ice, 1.0, true)

func _draw_trail(azure: Color, ice: Color) -> void:
    var head = HILT_OFFSET
    for point_index in range(_trail.size() - 1, -1, -1):
        var tail = to_local(_trail[point_index])
        var segment = head - tail
        if segment.length_squared() <= 0.01:
            continue
        var strength = float(point_index + 1) / _trail.size()
        var normal = Vector2(-segment.y, segment.x).normalized()
        var head_edge = normal * (2.0 + strength * 10.0)
        var tail_edge = head_edge * (0.25 if point_index == 0 else 0.85)
        var mist = Color(azure.r, azure.g, azure.b, strength * 0.36)
        draw_colored_polygon(PoolVector2Array([head + head_edge, head - head_edge, tail - tail_edge, tail + tail_edge]), mist)
        draw_line(head, tail, Color(ice.r, ice.g, ice.b, strength * 0.84), 0.8 + strength * 2.4, true)
        head = tail

func _add_return_spark(contact: Vector2, gold: bool) -> void:
    if not is_instance_valid(owner_cast) or not is_instance_valid(owner_cast.battle):
        return
    if not is_instance_valid(_return_sparks) or _return_sparks.is_queued_for_deletion():
        _return_sparks = ReturnSparks.new()
        owner_cast.battle.add_child(_return_sparks)
    _return_sparks.add_hit(contact, direction.angle(), gold)


class ReturnSparks:
    extends Node2D

    var _hits = []

    func _ready() -> void:
        z_index = 119

    func add_hit(contact: Vector2, heading: float, gold: bool) -> void:
        if _hits.size() >= 8:
            _hits.pop_front()
        _hits.append({"pos": contact, "angle": heading, "gold": gold, "life": 0.18})
        update()

    func _process(delta: float) -> void:
        for hit_index in range(_hits.size() - 1, -1, -1):
            _hits[hit_index].life -= delta
            if _hits[hit_index].life <= 0.0:
                _hits.remove(hit_index)
        if _hits.empty():
            queue_free()
        else:
            update()

    func _draw() -> void:
        for hit in _hits:
            var center = to_local(hit.pos)
            var alpha = hit.life / 0.18
            var tint = Color(1.0, 0.88, 0.45, alpha) if hit.gold else Color(0.62, 0.96, 1.0, alpha)
            for ray_index in range(4):
                var ray = Vector2.RIGHT.rotated(hit.angle + PI * 0.25 + ray_index * PI * 0.5)
                draw_line(center + ray * (1.0 - alpha) * 8.0, center + ray * (17.0 - 5.0 * alpha), tint, 1.5, true)

