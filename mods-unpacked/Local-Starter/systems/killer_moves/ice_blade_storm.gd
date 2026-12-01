extends Node2D

const COMBAT = preload("res://mods-unpacked/Local-Starter/scenes/gu_combat.gd")
const FROST = preload("res://mods-unpacked/Local-Starter/scenes/ice_storm.gd")
var player: Node2D
var player_index = 0
var level = 1
var damage = 1
var radius = 360.0
var duration = 4.0
var elapsed = 0.0
var hit_interval = 0.15
var tick_elapsed = 0.15
var hit_count = 0
var damage_pulses = 0
var blades = []
var _sparks = []

func configure_killer_move(context: Dictionary) -> void:
	player = context.player
	player_index = context.player_index
	level = context.level
	damage = max(1, int(round(context.native_damage * context.modifiers.damage)))
	radius = float(context.recipe.get("effect_radius", 360.0)) * context.modifiers.range
	duration = float(context.recipe.get("duration", 4.0)) * context.modifiers.duration
	hit_interval = max(0.05, float(context.recipe.get("hit_interval", 0.15)))
	tick_elapsed = hit_interval
	name = "MortalIceBladeStorm"
	z_index = 1

func _ready() -> void:
	global_position = player.global_position
	for index in range(10 + 2 * (level - 1)):
		var blade = Sprite.new()
		add_child(blade)
		blades.append(blade)

func _process(delta: float) -> void:
	if not is_instance_valid(player) or player.dead or player.cleaning_up:
		queue_free()
		return
	global_position = player.global_position
	elapsed += delta
	if elapsed >= duration:
		queue_free()
		return
	var edge_alpha = min(1.0, min(elapsed * 6.0, (duration - elapsed) * 4.0))
	modulate.a = edge_alpha
	for index in range(blades.size()):
		var angle = elapsed * 9.0 + TAU * index / blades.size()
		var distance = radius * (0.68 if index % 3 == 0 else 0.94)
		blades[index].position = Vector2.RIGHT.rotated(angle) * distance
		blades[index].rotation = angle + PI * 0.5
	for spark in _sparks:
		spark.age += delta
	while not _sparks.empty() and _sparks[0].age >= 0.22:
		_sparks.pop_front()
	tick_elapsed += delta
	if tick_elapsed >= hit_interval:
		tick_elapsed = fmod(tick_elapsed, hit_interval)
		_damage_area()
	update()

func _damage_area() -> void:
	damage_pulses += 1
	var scene = get_tree().current_scene
	if not scene is Main or not is_instance_valid(scene._entity_spawner):
		return
	var targets = scene._entity_spawner.get_all_enemies(false) + scene._entity_spawner.neutrals
	for target in targets:
		if not is_instance_valid(target) or target.global_position.distance_squared_to(global_position) > radius * radius:
			continue
		if COMBAT.hit_enemy(target, damage, null, player_index) <= 0:
			continue
		hit_count += 1
		if _sparks.size() < 24 and is_instance_valid(target):
			_sparks.append({"point": target.global_position, "age": 0.0, "phase": hit_count * 2.39996})
		if target is Enemy and not target.dead and not target._pending_die:
			var fraction = 0.30 if level >= 4 else 0.15
			target.add_decaying_speed(-max(1, int(target.current_stats.speed * fraction)), true, 0.4)

func _draw() -> void:
	draw_circle(Vector2.ZERO, radius, Color(0.24, 0.63, 0.95, 0.09))
	for ring in range(3):
		var edge = radius * (0.48 + ring * 0.25)
		var phase = elapsed * (2.0 + ring) * (-1.0 if ring % 2 == 0 else 1.0)
		draw_arc(Vector2.ZERO, edge, phase, phase + TAU, 64, Color(0.40, 0.82, 1.0, 0.24), 2.0, true)
		for sector in range(12):
			var angle = phase + sector * TAU / 12.0
			var spoke = Vector2.RIGHT.rotated(angle)
			draw_line(spoke * (edge - 6.0), spoke * edge, Color(0.72, 0.93, 1.0, 0.56), 2.0, true)
	FROST.draw_gales(self, radius, elapsed, 0.76, 9)
	for index in range(16):
		var angle = index * TAU / 16.0 - elapsed * 2.2
		FROST.draw_flake(self, Vector2.RIGHT.rotated(angle) * radius * (0.38 + index % 4 * 0.15), angle, 5.0, 0.63)
	for blade in blades:
		FROST.draw_dagger(self, blade.position, blade.rotation, 1.42, 1.0)
		FROST.draw_dagger(self, blade.position.rotated(-0.15) * 0.96, blade.rotation - 0.15, 0.71, 0.47)
	for spark in _sparks:
		var progress = spark.age / 0.22
		var point = to_local(spark.point)
		for index in range(5):
			var angle = spark.phase + index * TAU / 5.0
			var offset = Vector2.RIGHT.rotated(angle) * (3.0 + progress * (20.0 + index * 3.0))
			FROST.draw_dagger(self, point + offset, angle, 0.28 * (1.0 - progress), 1.0 - progress)
