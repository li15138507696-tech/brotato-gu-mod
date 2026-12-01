extends Node2D

signal landed(lane, enemy_id, amount, when)

const VISUAL = preload("res://mods-unpacked/Local-Starter/paths/lightning/visual.gd")
const COMBAT = preload("res://mods-unpacked/Local-Starter/scenes/gu_combat.gd")
const FANG_STATE = preload("res://mods-unpacked/Local-Starter/systems/fang_yuan_state.gd")
const RAIL_WIDTH = 22.0
const FINAL_RADIUS = 85.0
const BASE_DAMAGE = 12.0

var visual = null
var battle = null
var caster = null
var caster_index = 0
var elapsed = 0.0
var seen = [{}, {}, {}, {}]

func setup(new_battle, player) -> void:
	battle = new_battle
	caster = player
	caster_index = player.player_index
	global_position = player.global_position

func _ready() -> void:
	visual = VISUAL.new()
	add_child(visual)
	z_index = 100

func _physics_process(delta: float) -> void:
	if not is_instance_valid(battle) or battle._cleaning_up or not is_instance_valid(caster) or caster.dead or caster._pending_die or caster.cleaning_up:
		queue_free()
		return
	elapsed += delta
	visual.elapsed_time = elapsed
	visual.update()
	apply_at(elapsed)
	if elapsed >= 5.2:
		queue_free()

func apply_at(now: float) -> void:
	if not is_instance_valid(battle) or battle._cleaning_up or not is_instance_valid(caster) or caster.dead or caster._pending_die or caster.cleaning_up or not is_instance_valid(battle._entity_spawner):
		return
	var targets = battle._entity_spawner.get_all_enemies(false)
	for lane_index in range(3):
		var age = now - visual.starts[lane_index]
		if age < 0.30 or age >= 0.64:
			continue
		var fraction = clamp((age - 0.30) / 0.34, 0.0, 1.0)
		var start = global_position + visual.anchors[visual.pairs[lane_index][0]]
		var finish = global_position + visual.anchors[visual.pairs[lane_index][1]]
		var energized_end = start.linear_interpolate(finish, fraction)
		for enemy in targets:
			if eligible(enemy) and not seen[lane_index].has(enemy.get_instance_id()) and distance_segment(enemy.global_position, start, energized_end) <= RAIL_WIDTH:
				hit(enemy, lane_index, now)
	if now >= 4.45 and now < 4.57:
		for enemy in targets:
			if eligible(enemy) and not seen[3].has(enemy.get_instance_id()) and enemy.global_position.distance_to(global_position) <= FINAL_RADIUS:
				hit(enemy, 3, now)

static func eligible(enemy) -> bool:
	if not is_instance_valid(enemy) or not enemy is Enemy:
		return false
	if enemy.is_queued_for_deletion() or not enemy.is_inside_tree() or enemy.dead or enemy._pending_die or enemy._is_charmed or enemy._prevent_targeting:
		return false
	if enemy.filename.to_lower().find("tree") >= 0:
		return false
	if enemy.stats != null and enemy.stats.resource_path.to_lower().find("tree") >= 0:
		return false
	return true

func distance_segment(point: Vector2, start: Vector2, finish: Vector2) -> float:
	var direction = finish - start
	if direction.length_squared() < 0.001:
		return point.distance_to(start)
	return point.distance_to(start + direction * clamp((point - start).dot(direction) / direction.length_squared(), 0.0, 1.0))

func hit(enemy, lane_index: int, now: float) -> void:
	seen[lane_index][enemy.get_instance_id()] = true
	var elemental = Utils.get_stat(Keys.stat_elemental_damage_hash, caster_index)
	var percent = Utils.get_stat(Keys.stat_percent_damage_hash, caster_index)
	var damage = max(1, int(round(max(1.0, BASE_DAMAGE + elemental) * max(0.0, 1.0 + percent / 100.0))))
	var amount = COMBAT.hit_enemy(enemy, FANG_STATE.scale_damage(damage, caster_index, "lightning"), null, caster_index)
	emit_signal("landed", lane_index, enemy.get_instance_id(), amount, now)
