extends Node2D

const COMBAT = preload("res://mods-unpacked/Local-Starter/scenes/gu_combat.gd")
const FANG_STATE = preload("res://mods-unpacked/Local-Starter/systems/fang_yuan_state.gd")
const FREEZE_SCRIPT = preload("res://mods-unpacked/Local-Starter/scenes/ice_freeze.gd")

var player: Node2D
var source_weapon: Node
var player_index = 0
var damage = 1
var blade_count = 3
var radius = 82.0
var duration = 0.85
var elapsed = 0.0
var tick_elapsed = 0.2
var blades = []


func configure(p_player: Node2D, p_weapon: Node, p_player_index: int, p_damage: int, p_blades: int, p_radius: float) -> void:
	player = p_player
	source_weapon = p_weapon
	player_index = p_player_index
	damage = p_damage
	blade_count = p_blades
	radius = p_radius


func _ready() -> void:
	for _i in range(blade_count):
		var blade = Sprite.new()
		add_child(blade)
		blades.append(blade)


func _process(delta: float) -> void:
	if not is_instance_valid(player):
		queue_free()
		return
	global_position = player.global_position
	elapsed += delta
	if elapsed >= duration:
		queue_free()
		return
	for i in range(blades.size()):
		var angle = elapsed * 9.0 + 2.0 * PI * i / blades.size()
		blades[i].position = Vector2.RIGHT.rotated(angle) * radius
		blades[i].rotation = angle + PI / 2.0
	tick_elapsed += delta
	if tick_elapsed >= 0.2:
		tick_elapsed = 0.0
		_damage_ring()
	update()


func _damage_ring() -> void:
	var scene = Utils.get_scene_node()
	if not scene is Main or not is_instance_valid(scene._entity_spawner):
		return
	var targets = scene._entity_spawner.get_all_enemies(false) + scene._entity_spawner.neutrals
	var ice_marks = FANG_STATE.get_marks(player_index, "ice")
	for target in targets:
		if is_instance_valid(target) and target.global_position.distance_to(global_position) <= radius + 42.0:
			var dealt = COMBAT.hit_enemy(target, damage, source_weapon, player_index)
			if dealt > 0 and ice_marks >= 25 and target is Enemy and not target.dead and not target._pending_die:
				if ice_marks >= 75 and randf() < 0.12 and target.get_node_or_null("FangYuanIceFreeze") == null:
					var freeze = Node.new()
					freeze.name = "FangYuanIceFreeze"
					freeze.set_script(FREEZE_SCRIPT)
					freeze.configure(player_index, max(1, int(round(damage * 0.6))))
					target.add_child(freeze)
				elif target.get_node_or_null("FangYuanIceFreeze") == null:
					target.add_decaying_speed(-max(1, int(target.current_stats.speed * 0.2)), true, 1.0)


func _draw() -> void:
	var fade = min(1.0, min(elapsed * 16.0, (duration - elapsed) * 9.0))
	draw_circle(Vector2.ZERO, radius, Color(0.28, 0.72, 0.98, 0.13 * fade))
	draw_circle(Vector2.ZERO, radius * 0.63, Color(0.48, 0.84, 1.0, 0.08 * fade))
	draw_gales(self, radius, elapsed, fade, 4)
	for index in range(8):
		var angle = index * TAU / 8.0 - elapsed * 2.2
		var point = Vector2.RIGHT.rotated(angle) * radius * (0.44 + index % 3 * 0.17)
		draw_flake(self, point, angle, 4.0 + index % 3, fade * 0.76)
	for blade in blades:
		draw_dagger(self, blade.position, blade.rotation, 0.84, fade)


static func draw_gales(canvas: Node2D, extent: float, age: float, opacity: float, bands: int) -> void:
	for index in range(bands):
		var fraction = float(index + 1) / bands
		var phase = age * (4.8 - fraction * 2.2) + index * 2.39996
		var points = PoolVector2Array()
		for sample in range(24):
			var travel = sample / 23.0
			points.append(Vector2.RIGHT.rotated(phase + travel * 2.55) * extent * (0.24 + fraction * 0.67 + travel * 0.09))
		canvas.draw_polyline(points, Color(0.28, 0.72, 0.98, 0.32 * opacity), 7.0, true)
		canvas.draw_polyline(points, Color(0.86, 0.98, 1.0, 0.74 * opacity), 1.5, true)


static func draw_dagger(canvas: Node2D, center: Vector2, angle: float, size: float, opacity: float) -> void:
	var forward = Vector2.RIGHT.rotated(angle) * size
	var normal = forward.tangent()
	var tip = center + forward * 28.0
	var heel = center - forward * 19.0
	var shoulder = center - forward * 9.0
	var edge = shoulder + normal * 8.5
	var bevel = shoulder - normal * 5.5
	canvas.draw_colored_polygon(PoolVector2Array([tip, edge, heel]), Color(0.09, 0.50, 0.75, 0.92 * opacity))
	canvas.draw_colored_polygon(PoolVector2Array([tip, heel, bevel]), Color(0.62, 0.91, 1.0, 0.97 * opacity))
	canvas.draw_line(bevel, tip, Color(0.93, 0.99, 1.0, opacity), 1.5, true)
	canvas.draw_line(heel, tip, Color(0.37, 0.83, 0.99, opacity), 1.0, true)


static func draw_flake(canvas: Node2D, center: Vector2, angle: float, size: float, opacity: float) -> void:
	var tint = Color(0.86, 0.98, 1.0, opacity)
	for index in range(6):
		var spoke = Vector2.RIGHT.rotated(angle + index * TAU / 6.0) * size
		canvas.draw_line(center, center + spoke, tint, 1.1, true)
		for side in [-1, 1]:
			canvas.draw_line(center + spoke * 0.62, center + spoke * 0.37 + spoke.tangent() * side * 0.24, tint, 1.0, true)
