extends Node2D

const COMBAT = preload("res://mods-unpacked/Local-Starter/scenes/gu_combat.gd")
const BLOOD_VFX = preload("res://mods-unpacked/Local-Starter/scenes/blood_vfx.gd")
const FANG_STATE = preload("res://mods-unpacked/Local-Starter/systems/fang_yuan_state.gd")
const TORSO = Vector2(0, -24)

var source_weapon: Node
var player_index = 0
var damage = 1
var ticks_left = 4
var elapsed = 0.0
var visual_age = 0.0
var tick_burst = 0.0


func configure(p_weapon: Node, p_player_index: int, p_damage: int) -> void:
	source_weapon = p_weapon
	player_index = p_player_index
	damage = p_damage


func _ready() -> void:
	var enemy = get_parent()
	if is_instance_valid(enemy) and enemy is Enemy and FANG_STATE.get_marks(player_index, "blood") >= 75:
		enemy.connect("died", self, "_on_host_died", [], CONNECT_ONESHOT)


func _on_host_died(enemy, args) -> void:
	if args.cleaning_up or not is_instance_valid(enemy) or enemy._is_charmed or FANG_STATE.get_marks(player_index, "blood") < 75:
		return
	var scene = Utils.get_scene_node()
	if not scene is Main or scene._cleaning_up or not is_instance_valid(scene._entity_spawner):
		return
	var origin = enemy.global_position
	BLOOD_VFX.spawn(origin, 0.0, true)
	var splash_damage = int(max(1, round(damage * 1.25)))
	var remaining = 4
	for candidate in scene._entity_spawner.get_all_enemies(false):
		if not is_instance_valid(candidate) or candidate == enemy or candidate.is_queued_for_deletion() or candidate.dead or candidate._pending_die or candidate._is_charmed or candidate._prevent_targeting:
			continue
		if origin.distance_squared_to(candidate.global_position) <= 75.0 * 75.0:
			COMBAT.hit_enemy(candidate, splash_damage, source_weapon, player_index)
			remaining -= 1
			if remaining == 0:
				break


func _process(delta: float) -> void:
	var enemy = get_parent()
	if not is_instance_valid(enemy) or enemy.dead or enemy._pending_die or ticks_left <= 0:
		queue_free()
		return
	visual_age += delta
	tick_burst = max(0.0, tick_burst - delta)
	update()
	elapsed += delta
	if elapsed < 0.25:
		return
	elapsed -= 0.25
	ticks_left -= 1
	var burst_position = to_global(TORSO)
	if COMBAT.hit_enemy(enemy, damage, source_weapon, player_index) > 0:
		if FANG_STATE.get_marks(player_index, "blood") >= 50 and is_instance_valid(source_weapon) and is_instance_valid(source_weapon.current_stats):
			RunData.manage_life_steal(source_weapon.current_stats, player_index)
		if ticks_left <= 0 or enemy.dead or enemy._pending_die or enemy.is_queued_for_deletion():
			BLOOD_VFX.spawn(burst_position, -0.58, false)
		else:
			tick_burst = BLOOD_VFX.DURATION
	if ticks_left <= 0:
		queue_free()


func _draw() -> void:
	var pulse = 0.72 + sin(visual_age * 15.0) * 0.18
	var upper = TORSO + Vector2(16, -10)
	var middle = TORSO + Vector2(1, -2)
	var lower = TORSO + Vector2(-15, 9)
	draw_polyline(PoolVector2Array([lower, middle, upper]), Color(0.20, 0.01, 0.05, 0.52 * pulse), 7.0, true)
	draw_colored_polygon(PoolVector2Array([lower, middle + Vector2(-3, -4), upper]), Color(0.74, 0.05, 0.13, 0.82 * pulse))
	draw_line(middle + Vector2(-5, 3), upper - Vector2(4, -2), Color(1.0, 0.20, 0.28, 0.74 * pulse), 1.6, true)
	for i in range(4):
		var fall = fposmod(visual_age * 1.65 + float(i) / 4.0, 1.0)
		var drop = TORSO + Vector2(-11 + i * 6 + (i - 1.5) * fall * 2.0, 5 + fall * fall * 24.0)
		BLOOD_VFX.draw_drop(self, drop, Vector2.DOWN, 2.2 - fall * 0.6, (1.0 - fall) * 0.86)
	if tick_burst > 0.0:
		BLOOD_VFX.draw_burst(self, TORSO, -0.58, 1.0 - tick_burst / BLOOD_VFX.DURATION, false)
