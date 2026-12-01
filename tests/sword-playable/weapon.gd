extends "res://weapons/weapon.gd"

const CAST = preload("res://mods-unpacked/Local-Starter/sword/cast.gd")
const COMBO = preload("res://mods-unpacked/Local-Starter/sword/combo.gd")
var active_cast = null
var combo_charge=0
var combo_primed=false

func combo_refresh(index=-1):
    if not is_instance_valid(_parent) or (index>=0 and index!=_parent.player_index): return
    if not _parent.current_weapons.has(self) or not COMBO.complete(_parent.player_index):
        combo_charge=0
        combo_primed=false
        if is_instance_valid(active_cast) and active_cast.empowered:
            active_cast.empowered=false
            active_cast.queue_free()

func combo_completed():
    combo_refresh()
    if not is_instance_valid(_parent) or not _parent.current_weapons.has(self) or not COMBO.complete(_parent.player_index): return
    combo_charge+=1
    if combo_charge>=3:
        combo_charge=0
        combo_primed=true
        var probe=get_tree().root.find_node("SwordProbe",true,false)
        if is_instance_valid(probe) and probe.trace.is_open():
            probe.trace.store_line("COMBO_PRIMED weapon=%d" % get_instance_id())
            probe.trace.flush()

func is_manual_aim() -> bool:
    return false

func valid_target(target) -> bool:
    if not is_instance_valid(target) or target.is_queued_for_deletion() or not target is Enemy:
        return false
    if target.dead or target._pending_die or target._is_charmed or target._prevent_targeting:
        return false
    if target.filename.to_lower().find("tree")>=0:
        return false
    return target.stats==null or target.stats.resource_path.to_lower().find("tree")<0

func get_direction_and_calculate_target() -> float:
    var candidates=[]
    for target in _targets_in_range:
        if valid_target(target): candidates.append(target)
    _current_target=Utils.get_nearest_no_max(candidates,global_position,current_stats.min_range)
    if _current_target[0]==null:
        return rotation if _is_shooting else _current_idle_angle
    return (Utils.get_target_position(_current_target[0],global_position)-global_position).angle()

func has_valid_target() -> bool:
    return _current_target.size()>1 and valid_target(_current_target[0]) and Utils.is_between(_current_target[1],current_stats.min_range,current_stats.max_range+50)

func should_shoot() -> bool:
    var scene = Utils.get_scene_node()
    return not is_instance_valid(active_cast) and is_instance_valid(_parent) and not _parent.dead and not _parent.cleaning_up and scene is Main and not scene._cleaning_up and has_valid_target() and .should_shoot()

func shoot() -> void:
    var scene = Utils.get_scene_node()
    if not is_instance_valid(_parent) or _parent.dead or _parent.cleaning_up or not scene is Main or scene._cleaning_up or get_tree().paused:
        _is_shooting = false
        return
    var aim=get_direction_and_calculate_target()
    if is_instance_valid(active_cast) or not has_valid_target():
        _is_shooting=false
        return
    rotation=aim
    active_cast = CAST.new()
    scene.add_child(active_cast)
    combo_refresh()
    active_cast.empowered=combo_primed
    combo_primed=false
    var probe = get_tree().root.find_node("SwordProbe", true, false)
    active_cast.setup(scene, _parent, probe.trace if is_instance_valid(probe) else null, self, Vector2.RIGHT.rotated(rotation))
    _nb_shots_taken += 1
    _current_cooldown = get_next_cooldown()
    _is_shooting = false

func _exit_tree() -> void:
    if is_instance_valid(active_cast): active_cast.queue_free()
