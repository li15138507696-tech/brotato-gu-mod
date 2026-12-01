extends Node2D

signal event(name, data)

const COMBAT = preload("res://mods-unpacked/Local-Starter/scenes/gu_combat.gd")
const FANG_STATE = preload("res://mods-unpacked/Local-Starter/systems/fang_yuan_state.gd")
const LIFETIME = 8.0
const INTERVAL = 0.5
const TRANSFER_DELAY = 0.7
const TRANSFER_POLL = 0.2
const TRANSFER_RANGE = 100.0
const MAX_HOPS = 2
const BREAKTHROUGH_TRANSFER_RANGE = 135.0

const SPREAD_DURATION = 0.24
const BURST_DURATION = 0.28
const SPREAD_LIMIT = 8
const BURST_LIMIT = 8
const VENOM_COLORS = [Color(0.45, 0.83, 0.45), Color(0.67, 0.93, 0.24), Color(0.71, 1.0, 0.24), Color(0.85, 1.0, 0.32)]
const VIOLET = Color(0.44, 0.16, 0.65)

var battle
var weapon
var caster
var infected = {}
var visited = {}
var texture
var visual_age = 0.0
var spread_arcs = []
var bursts = []

func _ready() -> void:
	# World-aligned effects still follow the weapon node's lifetime.
	set_as_toplevel(true)
	global_transform = Transform2D.IDENTITY
	z_as_relative = false
	z_index = 0

static func eligible(enemy) -> bool:
	if not is_instance_valid(enemy) or not enemy is Enemy:
		return false
	if enemy.is_queued_for_deletion() or not enemy.is_inside_tree():
		return false
	if enemy.dead or enemy._pending_die or enemy._is_charmed or enemy._prevent_targeting:
		return false
	if enemy.filename.to_lower().find("tree") >= 0:
		return false
	return enemy.stats == null or enemy.stats.resource_path.to_lower().find("tree") < 0

func setup(new_battle, new_weapon, new_caster) -> void:
	battle = weakref(new_battle)
	weapon = weakref(new_weapon)
	caster = weakref(new_caster)
	if not new_battle._entity_spawner.is_connected("enemy_respawned", self, "_on_target_respawned"):
		new_battle._entity_spawner.connect("enemy_respawned", self, "_on_target_respawned")
	var image = Image.new()
	if image.load("res://mods-unpacked/Local-Starter/paths/poison/venom_cyst.png") == OK:
		texture = ImageTexture.new()
		texture.create_from_image(image)

func apply_hit(enemy) -> bool:
	if not active() or not eligible(enemy):
		return false
	var target_id = enemy.get_instance_id()
	if infected.has(target_id):
		var state = infected[target_id]
		if state.target.get_ref() != enemy:
			infected.erase(target_id)
			visited.erase(target_id)
			return infect(enemy, 0)
		var stack_cap = 4 if _poison_marks() >= 100 else 3
		state.stacks = int(min(stack_cap, state.stacks + 1))
		state.age = 0.0
		emit_signal("event", "STACK", {"id": target_id, "stacks": state.stacks})
		return true
	return infect(enemy, 0)

func infect(enemy, hop: int, from_death: bool = false) -> bool:
	if not eligible(enemy):
		return false
	var target_id = enemy.get_instance_id()
	if infected.has(target_id) or (hop > 0 and not from_death and visited.has(target_id)):
		return false
	visited[target_id] = true
	infected[target_id] = {"target": weakref(enemy), "age": 0.0, "spread_age": 0.0, "next_spread": TRANSFER_DELAY, "tick_clock": 0.0, "hop": hop, "sent": false, "stacks": 1}
	if not enemy.is_connected("died", self, "_on_target_died"):
		enemy.connect("died", self, "_on_target_died", [], CONNECT_ONESHOT)
	emit_signal("event", "INFECT", {"id": target_id, "hop": hop})
	do_tick(target_id, "attach")
	return true

func _on_target_died(enemy, args) -> void:
	if not is_instance_valid(enemy):
		return
	var target_id = enemy.get_instance_id()
	var was_infected = infected.has(target_id)
	infected.erase(target_id)
	visited.erase(target_id)
	if args.cleaning_up or not was_infected or enemy._is_charmed or not active() or _poison_marks() < 100:
		return
	var scene = battle.get_ref()
	var origin = enemy.global_position
	for _hop_index in range(2):
		var candidate = _nearest_transfer(scene, origin, BREAKTHROUGH_TRANSFER_RANGE, true)
		if not is_instance_valid(candidate):
			break
		var destination = candidate.global_position
		if infect(candidate, 1, true):
			_show_spread(origin, destination)

func _on_target_respawned(enemy) -> void:
	var target_id = enemy.get_instance_id()
	infected.erase(target_id)
	visited.erase(target_id)

func do_tick(target_id, reason: String) -> void:
	if not active() or not infected.has(target_id):
		return
	var state = infected[target_id]
	var enemy = state.target.get_ref()
	var source = weapon.get_ref()
	if not eligible(enemy) or not is_instance_valid(source):
		return
	var poison_marks = _poison_marks()
	var ratio = 0.2 if state.hop == 0 else 0.1
	if poison_marks >= 25:
		ratio = 0.25 if state.hop == 0 else 0.14
	var base = int(max(1, ceil(source.current_stats.damage * ratio)))
	var bonus = int(ceil(float(base) * 1.5)) if state.stacks >= 3 else 0
	if poison_marks >= 75:
		enemy.add_decaying_speed(-int(max(1, int(enemy.current_stats.speed * 0.15))), true, 1.0)
	var damage = base * state.stacks + bonus
	var burst_position = enemy.global_position
	var actual = COMBAT.hit_enemy(enemy, damage, source, source.player_index)
	emit_signal("event", "TICK", {"id": target_id, "reason": reason, "stacks": state.stacks, "base": base, "bonus": bonus, "actual": actual, "player": source.player_index})
	if bonus > 0 and actual > 0:
		if bursts.size() >= BURST_LIMIT:
			bursts.pop_front()
		bursts.append({"position": burst_position, "age": 0.0})
		if poison_marks >= 75 and active():
			_splash_burst(enemy, burst_position, damage, source)

func _poison_marks() -> int:
	var player = caster.get_ref() if caster != null else null
	return FANG_STATE.get_marks(player.player_index, "poison") if is_instance_valid(player) else 0

func _splash_burst(primary, origin: Vector2, damage: int, source: Node) -> void:
	if not is_instance_valid(source):
		return
	var splash_damage = int(max(1, round(damage * 0.45)))
	var remaining = 4
	var scene = battle.get_ref()
	for candidate in scene._entity_spawner.get_all_enemies(false):
		if candidate == primary or not eligible(candidate) or origin.distance_squared_to(candidate.global_position) > 80.0 * 80.0:
			continue
		COMBAT.hit_enemy(candidate, splash_damage, source, source.player_index)
		remaining -= 1
		if remaining == 0:
			break

func active() -> bool:
	var source = weapon.get_ref() if weapon != null else null
	var player = caster.get_ref() if caster != null else null
	var scene = battle.get_ref() if battle != null else null
	if not is_instance_valid(source) or source.is_queued_for_deletion() or not source.is_inside_tree():
		return false
	if not is_instance_valid(player) or player.is_queued_for_deletion() or not player.is_inside_tree() or player.dead or player.cleaning_up:
		return false
	if not player.current_weapons.has(source):
		return false
	return is_instance_valid(scene) and scene is Main and scene.is_inside_tree() and not scene.is_queued_for_deletion() and not scene._cleaning_up and is_instance_valid(scene._entity_spawner) and get_tree().current_scene == scene

func _process(delta: float) -> void:
	if not active():
		infected.clear()
		visited.clear()
		queue_free()
		return
	visual_age += delta
	_age_effects(spread_arcs, delta, SPREAD_DURATION)
	_age_effects(bursts, delta, BURST_DURATION)
	var scene = battle.get_ref()
	advance(delta, scene)
	update()

func advance(delta: float, scene) -> void:
	if not active() or scene != battle.get_ref():
		infected.clear()
		visited.clear()
		return
	var poison_marks = _poison_marks()
	var transfer_range = BREAKTHROUGH_TRANSFER_RANGE if poison_marks >= 50 else TRANSFER_RANGE
	var max_hops = 3 if poison_marks >= 50 else MAX_HOPS
	for target_id in infected.keys():
		if not infected.has(target_id):
			continue
		var state = infected[target_id]
		var enemy = state.target.get_ref()
		if not eligible(enemy):
			_remove_inactive_infection(target_id, enemy, poison_marks)
			continue
		var elapsed = min(delta, max(0.0, LIFETIME - state.age))
		state.age += elapsed
		state.spread_age += elapsed
		state.tick_clock += elapsed
		while state.tick_clock >= INTERVAL and infected.has(target_id) and eligible(enemy):
			state.tick_clock -= INTERVAL
			do_tick(target_id, "periodic")
		if not infected.has(target_id) or not eligible(enemy):
			_remove_inactive_infection(target_id, enemy, poison_marks)
			continue
		if state.hop < max_hops and not state.sent and state.spread_age >= state.next_spread and state.age < LIFETIME:
			state.next_spread = state.spread_age + TRANSFER_POLL
			var target = _nearest_transfer(scene, enemy.global_position, transfer_range)
			if is_instance_valid(target):
				var origin = enemy.global_position
				var destination = target.global_position
				state.sent = infect(target, state.hop + 1)
				if state.sent:
					_show_spread(origin, destination)
		if state.age >= LIFETIME:
			infected.erase(target_id)
	if infected.empty():
		visited.clear()

func _remove_inactive_infection(target_id, enemy, poison_marks: int) -> void:
	# A lethal hit queues die(). Retain the infection until that signal arrives.
	if poison_marks < 100 or not is_instance_valid(enemy) or not enemy._pending_die or enemy.dead:
		infected.erase(target_id)

func _nearest_transfer(scene, origin: Vector2, radius: float, from_death: bool = false):
	var nearest = radius
	var target = null
	for candidate in scene._entity_spawner.get_all_enemies(false):
		if not eligible(candidate):
			continue
		var candidate_id = candidate.get_instance_id()
		if infected.has(candidate_id) or (not from_death and visited.has(candidate_id)):
			continue
		var distance = origin.distance_to(candidate.global_position)
		if distance < nearest or (from_death and target == null and distance == nearest):
			nearest = distance
			target = candidate
	return target

func _show_spread(origin: Vector2, destination: Vector2) -> void:
	if spread_arcs.size() >= SPREAD_LIMIT:
		spread_arcs.pop_front()
	spread_arcs.append({"origin": origin, "destination": destination, "age": 0.0})

func _age_effects(effects: Array, delta: float, duration: float) -> void:
	for i in range(effects.size() - 1, -1, -1):
		effects[i].age += delta
		if effects[i].age >= duration:
			effects.remove(i)

func _draw() -> void:
	for state in infected.values():
		var enemy = state.target.get_ref()
		if eligible(enemy):
			var feet = to_local(enemy.global_position)
			_draw_infection(feet, state.stacks, visual_age + float(enemy.get_instance_id() % 19) * 0.31)
	for arc in spread_arcs:
		_draw_spread(arc)
	for burst in bursts:
		_draw_burst(burst)

func _draw_infection(feet: Vector2, stacks: int, phase: float) -> void:
	var pulse = 0.5 + 0.5 * sin(phase * 4.0)
	var glow: Color = VENOM_COLORS[stacks - 1]
	var radius = 14.0 + stacks * 4.0 + pulse * 2.0
	var intensity = 0.10 + stacks * 0.045 + pulse * 0.05
	_draw_oval(feet, radius + 4.0, 0.52, Color(VIOLET.r, VIOLET.g, VIOLET.b, intensity), 5.0)
	_draw_oval(feet, radius, 0.50, Color(glow.r, glow.g, glow.b, intensity + 0.05), 2.5)
	for i in range(2 + int(stacks >= 3)):
		var lift = fposmod(phase * 0.78 + i * 0.37, 1.0)
		var center = feet + Vector2((i - 1) * radius * 0.57 + sin(phase * 2.0 + i) * 4.0, -3.0 - lift * 24.0)
		var bubble_alpha = (1.0 - lift) * (0.25 + stacks * 0.08)
		draw_arc(center, 2.7 + lift * 1.8, 0, TAU, 12, Color(glow.r, glow.g, glow.b, bubble_alpha), 1.3, true)
		draw_circle(center + Vector2(-1.0, -1.3), 0.8, Color(0.85, 1.0, 0.63, bubble_alpha))
	var head = feet + Vector2(0, -48)
	var size = (30.0 + 10.0 * (stacks - 1)) * (0.96 + pulse * 0.08)
	if stacks >= 3:
		draw_arc(head, size * 0.48, 0, TAU, 28, Color(VIOLET.r, VIOLET.g, VIOLET.b, 0.27 + pulse * 0.14), 5.0, true)
	draw_arc(head, size * 0.43, phase * 0.4, phase * 0.4 + TAU * 0.83, 24, Color(glow.r, glow.g, glow.b, intensity + 0.13), 2.0, true)
	if texture != null:
		draw_texture_rect(texture, Rect2(head - Vector2.ONE * size / 2.0, Vector2.ONE * size), false)

func _draw_oval(center: Vector2, radius: float, flatten: float, color: Color, width: float) -> void:
	var points = PoolVector2Array()
	for i in range(25):
		var angle = TAU * i / 24.0
		points.append(center + Vector2(cos(angle), sin(angle) * flatten) * radius)
	draw_polyline(points, color, width, true)

func _spread_point(origin: Vector2, destination: Vector2, t: float) -> Vector2:
	var height = clamp(origin.distance_to(destination) * 0.40, 16.0, 39.0)
	return origin.linear_interpolate(destination, t) + Vector2.UP * (4.0 * height * t * (1.0 - t))

func _draw_spread(arc: Dictionary) -> void:
	var progress = arc.age / SPREAD_DURATION
	var fade = 1.0 - progress
	var head = min(1.0, progress / 0.82)
	var tail = max(0.0, head - 0.53)
	var origin = to_local(arc.origin) + Vector2(0, -14)
	var destination = to_local(arc.destination) + Vector2(0, -14)
	if head > tail:
		var line = PoolVector2Array()
		for i in range(9):
			line.append(_spread_point(origin, destination, lerp(tail, head, float(i) / 8.0)))
		draw_polyline(line, Color(0.32, 0.13, 0.52, 0.57 * fade), 6.0, true)
		draw_polyline(line, Color(0.69, 0.97, 0.27, 0.88 * fade), 2.1, true)
	for i in range(3):
		var t = head - i * 0.13
		if t < 0.0:
			break
		var bead = _spread_point(origin, destination, t) + Vector2(0, i * progress * 8.0)
		draw_circle(bead, 3.5 - i * 0.55, Color(0.30, 0.54, 0.09, 0.88 * fade))
		draw_circle(bead + Vector2(-0.7, -0.8), 1.5 - i * 0.2, Color(0.80, 1.0, 0.47, 0.91 * fade))

func _draw_burst(burst: Dictionary) -> void:
	var progress = burst.age / BURST_DURATION
	var fade = 1.0 - progress
	var center = to_local(burst.position) + Vector2(0, -11)
	var radius = 5.0 + 45.0 * (1.0 - fade * fade)
	_draw_oval(center, radius, 0.62, Color(0.65, 0.23, 0.85, 0.55 * fade), 5.0)
	_draw_oval(center, radius * 0.86, 0.60, Color(0.77, 1.0, 0.23, 0.81 * fade), 2.6)
	for i in range(8):
		var direction = Vector2.RIGHT.rotated(TAU * i / 8.0 + 0.19)
		var reach = 7.0 + radius * (0.65 + (i % 3) * 0.17)
		var drop = center + direction * reach * Vector2(1, 0.71) + Vector2.UP * (sin(progress * PI) * (8 + (i % 3) * 3))
		var normal = Vector2(-direction.y, direction.x)
		var size = 3.5 - progress * 1.6
		var shape = PoolVector2Array([drop - direction * size * 2.1, drop + normal * size, drop + direction * size, drop - normal * size])
		draw_colored_polygon(shape, Color(0.29, 0.10, 0.41, 0.80 * fade))
		draw_circle(drop, size * 0.68, Color(0.62, 0.88, 0.18, 0.89 * fade))
		draw_circle(drop - normal * size * 0.24, size * 0.25, Color(0.90, 1.0, 0.58, 0.92 * fade))
