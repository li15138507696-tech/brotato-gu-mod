extends Node2D

const COMBAT = preload("res://mods-unpacked/Local-Starter/scenes/gu_combat.gd")
const BURN = preload("res://mods-unpacked/Local-Starter/scenes/flame_burning.gd")
const VISUAL = preload("res://mods-unpacked/Local-Starter/scenes/fire_serpent_visual.gd")
const FLOOR_VFX = preload("res://mods-unpacked/Local-Starter/scenes/fire_sea_floor.gd")
const BURST_TEXTURE = preload("res://mods-unpacked/Local-Starter/content/textures/fire_sea_v2.tres")
var player: Node2D
var player_index = 0
var damage = 1
var radius = 260.0
var duration = 6.0
var elapsed = 0.0
var hit_interval = 0.15
var tick_elapsed = 0.15
var hit_count = 0
var dragon_hits = 0
var damage_pulses = 0
var dragons = []
var _retarget = 0.0
var _targets = []
var bursts = []
var _trail_clock = 0.0
var floor_vfx: Node2D

func configure_killer_move(context: Dictionary) -> void:
	player = context.player
	player_index = context.player_index
	damage = max(1, int(round(context.native_damage * context.modifiers.damage)))
	radius = float(context.recipe.get("effect_radius", 260.0)) * context.modifiers.range
	duration = float(context.recipe.get("duration", 6.0)) * context.modifiers.duration
	hit_interval = max(0.05, float(context.recipe.get("hit_interval", 0.15)))
	tick_elapsed = hit_interval
	position = context.target.global_position if is_instance_valid(context.get("target")) else player.global_position
	name = "MortalFireSeaTwinDragons"
	z_index = 2
	for index in range(2):
		dragons.append({"position": Vector2(-90 if index == 0 else 90, 0), "heading": PI * index, "target": null, "flash": 0.0, "trail": [], "golden": index == 1})
		dragons[index].spine = VISUAL.seed_spine(dragons[index].position, dragons[index].heading)
		dragons[index].stretch = 1.0

func _ready() -> void:
	floor_vfx = FLOOR_VFX.new()
	floor_vfx.radius = radius
	# Native ground-effects container sits above the arena and below units.
	var ground = get_tree().current_scene.get_node_or_null("FirePuddles")
	if ground == null:
		ground = self
	ground.add_child(floor_vfx)
	floor_vfx.global_position = global_position

func _process(delta: float) -> void:
	if not is_instance_valid(player) or player.dead or player.cleaning_up:
		queue_free()
		return
	elapsed += delta
	if elapsed >= duration:
		queue_free()
		return
	modulate.a = min(1.0, min(elapsed * 5.0, (duration - elapsed) * 3.0))
	if is_instance_valid(floor_vfx):
		floor_vfx.modulate.a = modulate.a
	for burst in bursts:
		burst.age += delta
	while not bursts.empty() and bursts[0].age >= 0.24:
		bursts.pop_front()
	_trail_clock += delta
	var record_trail = _trail_clock >= 0.04
	if record_trail:
		_trail_clock = 0.0
	_retarget -= delta
	if _retarget <= 0.0:
		_retarget = 0.2
		_refresh_targets()
	for index in range(dragons.size()):
		var dragon = dragons[index]
		dragon.flash = max(0.0, dragon.flash - delta * 6.0)
		if record_trail:
			dragon.trail.append(dragon.position)
			if dragon.trail.size() > 8:
				dragon.trail.pop_front()
		var goal = Vector2.RIGHT.rotated(elapsed * 1.8 + PI * index) * radius * 0.6
		var target = dragon.target
		if is_instance_valid(target) and not target.dead and not target._pending_die:
			# Pass around the target, rather than sticking to its center after a hit.
			goal = to_local(target.global_position) + Vector2.RIGHT.rotated(elapsed * 5 + PI * index) * 32.0
		goal = goal.limit_length(radius * 0.95)
		var direction = dragon.position.direction_to(goal)
		var phase = fmod(elapsed + index * 0.53, 1.15)
		var speed = 330.0
		if phase < 0.18:
			speed = 170.0
			dragon.stretch = lerp(0.87, 0.95, phase / 0.18)
		elif phase < 0.43:
			speed = 740.0
			dragon.stretch = lerp(1.18, 1.04, (phase - 0.18) / 0.25)
		else:
			dragon.stretch = 1.0 + sin(phase * TAU) * 0.04
		if direction.length_squared() > 0.01:
			var turn = wrapf(direction.angle() - dragon.heading, -PI, PI)
			dragon.heading += clamp(turn, -6.0 * delta, 6.0 * delta)
			var forward = Vector2.RIGHT.rotated(dragon.heading)
			var alignment = max(0.25, forward.dot(direction))
			var travel = min(speed * delta, dragon.position.distance_to(goal)) * alignment
			dragon.position = (dragon.position + forward * travel).limit_length(radius * 0.95)
		VISUAL.advance_spine(dragon.spine, dragon.position, dragon.heading)
	tick_elapsed += delta
	if tick_elapsed >= hit_interval:
		tick_elapsed = fmod(tick_elapsed, hit_interval)
		_damage_area()
	update()

func _refresh_targets() -> void:
	_targets.clear()
	var scene = get_tree().current_scene
	if not scene is Main:
		return
	for target in scene._entity_spawner.get_all_enemies(false) + scene._entity_spawner.neutrals:
		if is_instance_valid(target) and not target.dead and not target._pending_die and target.global_position.distance_squared_to(global_position) <= radius * radius:
			_targets.append(target)
	var assigned = []
	for dragon in dragons:
		dragon.target = null
		var nearest = INF
		for target in _targets:
			if _targets.size() > 1 and assigned.has(target):
				continue
			var distance = dragon.position.distance_squared_to(to_local(target.global_position))
			if distance < nearest:
				nearest = distance
				dragon.target = target
		if is_instance_valid(dragon.target):
			assigned.append(dragon.target)

func _damage_area() -> void:
	damage_pulses += 1
	# Refresh once per pulse too: new spawns are not delayed by the AI cache.
	_refresh_targets()
	for target in _targets:
		if COMBAT.hit_enemy(target, damage, null, player_index) > 0:
			hit_count += 1
			BURN.apply(target, player, player_index, damage)
		if not is_instance_valid(target) or target.dead or target._pending_die:
			continue
		for dragon in dragons:
			if to_local(target.global_position).distance_squared_to(dragon.position) <= 60.0 * 60.0:
				if COMBAT.hit_enemy(target, damage * 2, null, player_index) > 0:
					dragon_hits += 1
					BURN.apply(target, player, player_index, damage * 2)
					dragon.flash = 1.0
					if bursts.size() < 18:
						bursts.append({"position": to_local(target.global_position), "age": 0.0, "angle": float(dragon_hits) * 2.4})
				break

func _draw() -> void:
	# Fixed budget of drifting embers; no per-enemy particle scenes.
	for index in range(48):
		var angle = index * 2.39996
		var life = fmod(elapsed * 0.8 + index * 0.371, 1.0)
		var point = Vector2.RIGHT.rotated(angle + elapsed * 0.15) * sqrt((index + 0.5) / 48.0) * radius * 0.90
		point.y -= life * 24.0
		var alpha = sin(life * PI) * 0.8
		draw_line(point, point + Vector2(2, -5.0 - life * 4), Color(1, 0.72, 0.22, alpha), 2.0, true)
	for index in range(3):
		var wave = fmod(elapsed * 0.77 + index / 3.0, 1.0)
		var edge = radius * (0.28 + wave * 0.70)
		var angle = elapsed * (1.7 if index % 2 == 0 else -1.7) + index * 2.39996
		var opacity = sin(wave * PI)
		draw_arc(Vector2.ZERO, edge, angle, angle + 2.6, 32, Color(0.91, 0.13, 0.027, opacity * 0.58), 10.0, true)
		draw_arc(Vector2.ZERO, edge, angle + 0.19, angle + 2.44, 30, Color(1.0, 0.63, 0.16, opacity * 0.71), 2.0, true)
	for burst in bursts:
		var progress = burst.age / 0.24
		var extent = 24.0 + progress * 34.0
		draw_set_transform(burst.position, burst.angle + progress, Vector2.ONE)
		draw_texture_rect(BURST_TEXTURE, Rect2(Vector2.ONE * -extent, Vector2.ONE * extent * 2.0), false, Color(1, 0.85, 0.55, (1.0 - progress) * 0.8))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for dragon in dragons:
		if dragon.trail.size() > 1:
			var trail = PoolVector2Array(dragon.trail)
			var wake = Color(1.0, 0.58, 0.10, 0.49) if dragon.golden else Color(1.0, 0.22, 0.095, 0.54)
			draw_polyline(trail, Color(1.0, 0.15, 0.025, 0.28), 24.0, true)
			draw_polyline(trail, wake, 8.0, true)
			for index in range(trail.size()):
				var ember = trail[index] + Vector2(sin(elapsed * 15.0 + index * 2.7) * 11.0, -13.0 - index * 1.7)
				draw_circle(ember, 1.5 + index % 3, Color(wake.r, wake.g, wake.b, 0.18 + index * 0.09))
		VISUAL.draw_serpent(self, dragon.position, dragon.heading, elapsed, 1.12, true, dragon.flash, dragon.spine, dragon.stretch, dragon.golden)

func _exit_tree() -> void:
	if is_instance_valid(floor_vfx):
		floor_vfx.queue_free()
