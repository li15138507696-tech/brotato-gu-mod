extends Reference

const GU_STATE = preload("res://mods-unpacked/Local-Starter/systems/gu_master/state.gd")
const BONE_LENGTH = 175.0
const BONE_WIDTH = 18.0
const BONE_COLOR = Color(0.97, 0.92, 0.77)
const DREAM_RADIUS = 260.0
const DREAM_COLOR = Color(0.72, 0.45, 0.95)


static func tick(runtime, player, state: Dictionary, step: float, delta: float) -> void:
	var index = player.player_index
	var data = state.elements
	var marks = GU_STATE.get_state(index).marks
	runtime.elapse(data, ["wood_guard", "qi_wall", "cloud_heal", "cloud_guard", "blade_decay", "phantom_guard"], step)
	runtime.elapse(data, ["wood_armor", "sound_song"], delta)
	for key in ["dream_marks", "star_marks", "blade_marks", "phantom_touches", "phantom_hits"]:
		if data.has(key):
			for id in data[key].keys():
				data[key][id] -= delta
				if data[key][id] <= 0.0:
					data[key].erase(id)

	_tick_metal(runtime, player, data, marks.metal, delta)
	_tick_wood(runtime, player, data, marks.wood, step)
	_tick_wind(runtime, player, data, marks.wind, step, delta)
	_tick_light(runtime, player, data, marks.light, step)
	_tick_dark(runtime, player, data, marks.dark, delta)
	_tick_qi(runtime, player, data, marks.qi, step, delta)
	_tick_cloud(runtime, player, data, marks.cloud, step, delta)
	_tick_star(runtime, player, data, marks.star, step)
	_tick_dream_shallow(runtime, player, data, marks.dream, step)
	_tick_bone(runtime, player, marks.bone, step)
	_tick_blade(runtime, index, data, marks.blade)
	_tick_shadow(runtime, player, data, marks.shadow, step, delta)
	_tick_phantom(runtime, player, data, marks.phantom, step, delta)
	_tick_moon(runtime, player, data, marks.moon, delta)
	runtime.temp_stats(index, "sound", {"stat_percent_damage": 12, "stat_speed": 8}, marks.sound >= 75 and data.get("sound_song", 0.0) > 0.0)

	var dream = GU_STATE.get_marks(index, "dream")
	if data.has("dream_domain"):
		var domain = data.dream_domain
		domain.remaining -= delta
		if domain.remaining <= 0.0:
			data.erase("dream_domain")
			runtime.fx.spawn_ring(domain.center, DREAM_RADIUS, DREAM_COLOR)
			for enemy in runtime.enemies_in_radius(domain.center, DREAM_RADIUS):
				runtime.deal_trait_damage(index, enemy, domain.damage, false, "dream")
	if dream >= 100:
		data.dream = float(data.get("dream", 9.0)) - step
		if data.dream <= 0.0:
			data.dream += 9.0
			_open_dream(runtime, player, data, dream)


static func on_enemy_killed(runtime, player, state: Dictionary, enemy, trait_path: String = "") -> void:
	var index = player.player_index
	var marks = GU_STATE.get_state(index).marks
	var data = state.elements
	var id = enemy.get_instance_id()
	if marks.bone >= 25:
		data.bone_kills = (int(data.get("bone_kills", 0)) + 1) % 15
		if data.bone_kills == 0:
			_grant_bone(runtime, player)
	if marks.dark >= 75:
		data.dark_kills = int(min(6, int(data.get("dark_kills", 0)) + 1))
	if marks.star >= 75 and data.get("star_marks", {}).has(id):
		runtime.advance_period(index, "star_beam", 1.0, 3.5)
		runtime.record_practice(index, "star", 0.8)
	if marks.blade >= 25 and not data.get("blade_lethal_hits", {}).erase(id):
		_add_blade(runtime, index, data, marks.blade)
	var shadow = data.get("shadow_decoy", {})
	if marks.shadow >= 75 and trait_path != "shadow" and not shadow.empty() and enemy.global_position.distance_squared_to(shadow.center) <= 100.0 * 100.0:
		_shadow_dash(runtime, player, enemy.global_position)


static func _grant_bone(runtime, player) -> void:
	var index = player.player_index
	if runtime.grant_protection(index, player, "bone", 4 if GU_STATE.get_marks(index, "bone") >= 100 else 2):
		runtime.fx.spawn_ring(player.global_position, 36.0, BONE_COLOR)
		runtime.record_practice(index, "bone", 1.0)


static func on_protection_consumed(runtime, player) -> void:
	var index = player.player_index
	var marks = GU_STATE.get_marks(index, "bone")
	if marks < 50:
		return
	var origin = player.global_position
	var targets = runtime.enemies_in_radius(origin, BONE_LENGTH)
	var raw = int(round((18.0 + Utils.get_stat(Keys.stat_armor_hash, index) * 2.0) * GU_STATE.trait_power(marks)))
	var damage = GU_STATE.scale_damage(raw, index, "bone")
	var struck = {}
	for i in range(6):
		var tip = origin + Vector2.RIGHT.rotated(TAU * i / 6.0) * BONE_LENGTH
		runtime.fx.spawn_beam(origin, tip, BONE_COLOR)
		for enemy in targets:
			var id = enemy.get_instance_id()
			if struck.has(id):
				continue
			var closest = Geometry.get_closest_point_to_segment_2d(enemy.global_position, origin, tip)
			if closest.distance_squared_to(enemy.global_position) <= BONE_WIDTH * BONE_WIDTH:
				struck[id] = true
				runtime.deal_trait_damage(index, enemy, damage, true, "bone")
	runtime.record_practice(index, "bone", 1.5)


static func _open_dream(runtime, player, data: Dictionary, marks: int) -> void:
	var index = player.player_index
	var center = player.global_position
	var damage = int(round((42.0 + Utils.get_stat(Keys.stat_percent_damage_hash, index)) * GU_STATE.trait_power(marks)))
	data.dream_domain = {"center": center, "damage": damage, "remaining": 1.3}
	runtime.fx.spawn_aura(center, DREAM_RADIUS, DREAM_COLOR, 1.3)
	runtime.clear_enemy_projectiles(runtime._scene, center, DREAM_RADIUS)
	for enemy in runtime.enemies_in_radius(center, DREAM_RADIUS):
		var elite = enemy is Boss or ("is_elite" in enemy and enemy.is_elite)
		var duration = 0.65 if elite else 1.3
		runtime.apply_dream_stasis(enemy, duration, 0, index)
	runtime.record_practice(index, "dream", 1.5)

const METAL = Color(0.98, 0.87, 0.42)
const WOOD = Color(0.38, 0.91, 0.41)
const WIND = Color(0.41, 0.96, 0.83)
const LIGHT = Color(1.0, 0.97, 0.74)
const DARK = Color(0.48, 0.28, 0.66)
const QI = Color(0.85, 0.95, 1.0)
const SOUND = Color(0.56, 0.89, 0.59)
const STAR = Color(0.62, 0.81, 1.0)
const CLOUD = Color(0.75, 0.92, 0.90)
const BLADE = Color(1.0, 0.34, 0.42)
const SHADOW = Color(0.34, 0.22, 0.54)
const PHANTOM = Color(0.58, 0.74, 0.99)
const MOON = Color(0.38, 0.79, 1.0)


static func _tick_metal(runtime, player, data: Dictionary, marks: int, delta: float) -> void:
	var index = player.player_index
	data.metal_still = float(data.get("metal_still", 0.0)) + delta if player._current_movement == Vector2.ZERO else 0.0
	var forged = marks >= 75 and data.metal_still >= 0.8
	var armor = (6 if forged else 0) + (4 if marks >= 100 else 0)
	runtime.temp_stats(index, "metal", {"stat_armor": armor, "stat_crit_chance": 6 if forged else 0}, marks >= 75)
	if forged and not data.get("metal_forged", false):
		runtime.fx.spawn_aura(player.global_position, 32.0, METAL, 0.8, player)
	data.metal_forged = forged


static func _tick_wood(runtime, player, data: Dictionary, marks: int, step: float) -> void:
	var index = player.player_index
	runtime.temp_stats(index, "wood", {"stat_armor": 6}, marks >= 100 and data.get("wood_armor", 0.0) > 0.0)
	if marks >= 50 and runtime.period_due(index, "wood", 5.0, step):
		var base = 10 + Utils.get_stat(Keys.stat_hp_regeneration_hash, index) * 3.0
		_wave(runtime, index, "wood", player.global_position, 150.0, WOOD, base, 0.2, 1.5)
	if marks >= 100 and runtime.period_due(index, "wood_heal", 1.0, step) and runtime.heal_player_trait(player, 1) > 0:
		runtime.record_practice(index, "wood", 0.8)


static func _tick_wind(runtime, player, data: Dictionary, marks: int, step: float, delta: float) -> void:
	var index = player.player_index
	var moving = player._current_movement != Vector2.ZERO
	data.wind_moving = float(data.get("wind_moving", 0.0)) + delta if moving else 0.0
	runtime.temp_stats(index, "wind", {"stat_attack_speed": 10}, marks >= 25 and data.wind_moving >= 0.4)
	var speed = Utils.get_stat(Keys.stat_speed_hash, index)
	runtime.temp_stats(index, "wind", {"stat_percent_damage": int(clamp(floor(speed / 10.0) * 4, 0, 28))}, marks >= 75)
	if marks >= 100 and moving and runtime.period_due(index, "wind_blade", 1.1, step):
		var enemy = runtime.nearest(player.global_position, INF)
		if enemy != null:
			_project_slash(runtime, index, "wind", player.global_position, player.global_position.direction_to(enemy.global_position), max(240.0, player.global_position.distance_to(enemy.global_position)), 24 + speed * 1.15, WIND, 4)


static func _tick_light(runtime, player, data: Dictionary, marks: int, step: float) -> void:
	var index = player.player_index
	if marks < 25 or not runtime.period_due(index, "light", 3.5 if marks >= 100 else 5.0, step):
		return
	var advanced = marks >= 75
	var base = 18 + Utils.get_stat(Keys.stat_elemental_damage_hash, index) * 0.75 if advanced else 0.0
	_wave(runtime, index, "light", player.global_position, 240.0 if advanced else 170.0, LIGHT, base, 0.8 if advanced else 0.2, 0.6 if advanced else 1.5)
	if marks >= 100 and int(data.get("light_heals", 0)) < 10 and runtime.heal_player_trait(player, 1) > 0:
		data.light_heals = int(data.get("light_heals", 0)) + 1
		runtime.record_practice(index, "light", 0.8)


static func _tick_dark(runtime, player, data: Dictionary, marks: int, delta: float) -> void:
	data.dark_age = float(data.get("dark_age", 0.0)) + delta
	runtime.elapse(data, ["dark_veil"], delta)
	var veil = marks >= 100 and (data.dark_age < 6.0 or data.get("dark_veil", 0.0) > 0.0)
	runtime.temp_stats(player.player_index, "dark", {"stat_crit_chance": 40, "stat_dodge": 15}, veil)
	if veil and not data.get("dark_veiled", false):
		runtime.fx.spawn_aura(player.global_position, 42.0, DARK, 2.0, player)
	data.dark_veiled = veil


static func _tick_qi(runtime, player, data: Dictionary, marks: int, step: float, delta: float) -> void:
	var index = player.player_index
	runtime.temp_stats(index, "qi", {"stat_armor": 12}, marks >= 50 and data.get("qi_wall", 0.0) <= 0.0)
	var haste = data.get("qi_haste", [])
	for i in range(haste.size() - 1, -1, -1):
		haste[i] -= delta
		if haste[i] <= 0.0:
			haste.remove(i)
	runtime.temp_stats(index, "qi", {"stat_attack_speed": haste.size() * 2}, marks >= 75)
	if marks >= 25 and runtime.period_due(index, "qi", 4.0, step):
		_qi_wave(runtime, player, data, marks, true)


static func _qi_wave(runtime, player, data: Dictionary, marks: int, damage: bool) -> void:
	var index = player.player_index
	var center = player.global_position
	var radius = 215.0 if marks >= 100 else 140.0
	var base = 12 + Utils.get_stat(Keys.stat_armor_hash, index) * 1.2 if damage else 0.0
	var contacts = _wave(runtime, index, "qi", center, radius, QI, base, 0.0, 0.0, 95.0)
	if marks >= 75 and contacts > 0:
		var haste = data.get("qi_haste", [])
		data.qi_haste = haste
		for _i in range(int(min(10, contacts))):
			if haste.size() >= 10:
				haste.pop_front()
			haste.append(3.0)
		runtime.temp_stats(index, "qi", {"stat_attack_speed": haste.size() * 2}, true)
	if marks >= 100 and runtime.clear_enemy_projectiles(runtime._scene, center, radius) > 0:
		runtime.record_practice(index, "qi", 1.2)


static func _tick_cloud(runtime, player, data: Dictionary, marks: int, step: float, delta: float) -> void:
	var index = player.player_index
	data.cloud_unhurt = float(data.get("cloud_unhurt", 0.0)) + delta
	runtime.temp_stats(index, "cloud", {"stat_armor": 4}, marks >= 50)
	runtime.temp_stats(index, "cloud", {"stat_speed": 15, "stat_percent_damage": 12}, marks >= 75 and data.cloud_unhurt >= 3.0)
	if marks < 25:
		return
	var fields = data.get("cloud_fields", [])
	data.cloud_fields = fields
	for field in fields.duplicate():
		field.remaining -= delta
		if field.remaining <= 0.0:
			fields.erase(field)
	if player._current_movement != Vector2.ZERO and runtime.period_due(index, "cloud", 3.0, step):
		fields.append({"center": player.global_position, "remaining": 3.5, "seen": {}})
		runtime.fx.spawn_aura(player.global_position, 115.0, CLOUD, 3.5)
		runtime.record_practice(index, "cloud", 0.8)
	if not fields.empty() and runtime.period_due(index, "cloud_scan", 0.2, delta, true):
		for field in fields:
			for enemy in runtime.enemies_in_radius(field.center, 115.0):
				var id = enemy.get_instance_id()
				if not field.seen.has(id):
					field.seen[id] = true
					runtime.slow(enemy, 0.22, field.remaining)


static func _tick_star(runtime, player, data: Dictionary, marks: int, step: float) -> void:
	var index = player.player_index
	var center = player.global_position
	if marks >= 25 and runtime.period_due(index, "star_beam", 3.5, step):
		var targets = runtime.enemies_in_radius(center, 380.0)
		targets.shuffle()
		var amount = runtime.scaled_damage(index, "star", 15 + Utils.get_stat(Keys.stat_elemental_damage_hash, index) * 0.65)
		for i in range(int(min(targets.size(), 3 if marks >= 75 else 1))):
			var enemy = targets[i]
			if marks >= 50:
				_mark(data, "star_marks", enemy, 4.0)
			var position = enemy.global_position
			runtime.fx.spawn_beam(position - Vector2(25, 155), position, STAR)
			runtime.deal_trait_damage(index, enemy, amount, true, "star")
			runtime.record_practice(index, "star", 0.8)
	if marks >= 100 and runtime.period_due(index, "star_fall", 9.0, step):
		var spot = _densest(runtime.enemies_in_radius(center, INF), 165.0)
		if spot != null:
			runtime.fx.spawn_beam(spot.global_position - Vector2(0, 215), spot.global_position, STAR, 0.4)
			_wave(runtime, index, "star", spot.global_position, 165.0, STAR, 48 + Utils.get_stat(Keys.stat_elemental_damage_hash, index) * 1.35)


static func _densest(targets: Array, radius: float):
	var densest = null
	var best = 0
	var squared = radius * radius
	for enemy in targets:
		var count = 0
		for candidate in targets:
			if enemy.global_position.distance_squared_to(candidate.global_position) <= squared:
				count += 1
		if count > best:
			best = count
			densest = enemy
	return densest


static func _tick_dream_shallow(runtime, player, data: Dictionary, marks: int, step: float) -> void:
	var index = player.player_index
	if marks < 25 or not runtime.period_due(index, "dream_shallow", 4.0, step):
		return
	var targets = runtime.enemies_in_radius(player.global_position, DREAM_RADIUS)
	targets.shuffle()
	for i in range(int(min(2, targets.size()))):
		var enemy = targets[i]
		_mark(data, "dream_marks", enemy, 1.5)
		runtime.slow(enemy, 0.5, 1.5)
		runtime.fx.spawn_aura(enemy.global_position, 26.0, DREAM_COLOR, 1.5, enemy)
		runtime.record_practice(index, "dream", 0.8)


static func _tick_bone(runtime, player, marks: int, step: float) -> void:
	var index = player.player_index
	runtime.temp_stats(index, "bone", {"stat_crit_chance": 10, "stat_lifesteal": 3}, marks >= 100 and runtime.protection_count(index, "bone") > 0)
	if marks >= 75 and runtime.period_due(index, "bone_spears", 5.0, step):
		var facing = _facing(player)
		var origin = player.global_position
		var base = 26 + Utils.get_stat(Keys.stat_melee_damage_hash, index) * 1.1
		var struck = {}
		var amount = runtime.scaled_damage(index, "bone", base)
		for direction in [facing, -facing]:
			var tip = origin + direction * 235.0
			runtime.fx.spawn_beam(origin, tip, BONE_COLOR)
			for enemy in runtime.line_targets(origin, tip, 20.0):
				if not struck.has(enemy):
					struck[enemy] = true
					runtime.deal_trait_damage(index, enemy, amount, true, "bone")
		if not struck.empty():
			runtime.record_practice(index, "bone", 1.0)


static func _tick_blade(runtime, index: int, data: Dictionary, marks: int) -> void:
	if data.get("blade_decay", 0.0) <= 0.0:
		data.blade_stacks = 0
	_blade_stats(runtime, index, data, marks)


static func _blade_stats(runtime, index: int, data: Dictionary, marks: int) -> void:
	var stacks = int(data.get("blade_stacks", 0))
	runtime.temp_stats(index, "blade", {"stat_melee_damage": stacks, "stat_attack_speed": stacks * 2}, marks >= 25)


static func _add_blade(runtime, index: int, data: Dictionary, marks: int) -> void:
	data.blade_stacks = int(min(18 if marks >= 100 else 10, int(data.get("blade_stacks", 0)) + 1))
	data.blade_decay = 3.5
	_blade_stats(runtime, index, data, marks)


static func _tick_shadow(runtime, player, data: Dictionary, marks: int, step: float, delta: float) -> void:
	var index = player.player_index
	var center = player.global_position
	if marks >= 25 and runtime.period_due(index, "shadow_decoy", 4.5, step):
		var origin = center - _facing(player) * 38.0
		data.shadow_decoy = {"center": origin, "remaining": 2.5, "seen": {}}
		runtime.fx.spawn_glyph("shadow", origin, 28.0, SHADOW, 2.5)
		runtime.record_practice(index, "shadow", 0.8)
	if data.has("shadow_decoy"):
		var decoy = data.shadow_decoy
		decoy.remaining -= delta
		if decoy.remaining <= 0.0:
			data.erase("shadow_decoy")
		elif runtime.period_due(index, "shadow_scan", 0.12, delta, true):
			for enemy in runtime.enemies_in_radius(decoy.center, 64.0):
				var id = enemy.get_instance_id()
				if not decoy.seen.has(id):
					decoy.seen[id] = true
					runtime.slow(enemy, 0.20, 1.0)
					runtime.fx.spawn_beam(decoy.center, enemy.global_position, SHADOW)
					runtime.deal_trait_damage(index, enemy, runtime.scaled_damage(index, "shadow", 14 + Utils.get_stat(Keys.stat_speed_hash, index) * 0.5), true, "shadow")
	if marks >= 100:
		if not data.get("shadow_opened", false):
			data.shadow_opened = true
			_grant_shadow(runtime, player)
		if runtime.period_due(index, "shadow_guard", 18.0, step):
			_refresh_shadow(runtime, player, data)


static func _refresh_shadow(runtime, player, data: Dictionary) -> void:
	if int(data.get("shadow_refreshes", 0)) < 2 and _grant_shadow(runtime, player):
		data.shadow_refreshes = int(data.get("shadow_refreshes", 0)) + 1


static func _grant_shadow(runtime, player) -> bool:
	if not runtime.grant_protection(player.player_index, player, "shadow", 1):
		return false
	runtime.fx.spawn_aura(player.global_position, 36.0, SHADOW, 0.85, player)
	runtime.record_practice(player.player_index, "shadow", 1.0)
	return true


static func shadow_retaliation(runtime, player) -> void:
	var index = player.player_index
	var base = 32 + Utils.get_stat(Keys.stat_speed_hash, index) * 0.9
	_wave(runtime, index, "shadow", player.global_position, 150.0, SHADOW, base, 0.0, 0.0, 100.0)


static func _shadow_dash(runtime, player, origin: Vector2) -> void:
	var index = player.player_index
	var enemy = runtime.nearest(origin, DREAM_RADIUS)
	if enemy != null:
		runtime.fx.spawn_beam(origin, enemy.global_position, SHADOW)
		runtime.deal_trait_damage(index, enemy, runtime.scaled_damage(index, "shadow", 24 + Utils.get_stat(Keys.stat_percent_damage_hash, index)), true, "shadow")
		runtime.record_practice(index, "shadow", 1.2)


static func _tick_phantom(runtime, player, data: Dictionary, marks: int, step: float, delta: float) -> void:
	var index = player.player_index
	if marks < 25:
		return
	var was_phased = data.get("phantom_window", 0.0) > 2.0
	runtime.elapse(data, ["phantom_window"], delta)
	if runtime.period_due(index, "phantom", 8.0, step):
		data.phantom_window = 4.0
		runtime.fx.spawn_glyph("phase", player.global_position, 30.0, PHANTOM, 2.0, player)
	var phased = data.get("phantom_window", 0.0) > 2.0
	runtime.temp_stats(index, "phantom", {"stat_dodge": 15, "stat_speed": 12}, phased)
	if marks >= 75 and phased and runtime.period_due(index, "phantom_scan", 0.08, delta, true):
		for enemy in runtime.enemies_in_radius(player.global_position, 34.0):
			if not _marked(data, "phantom_touches", enemy):
				_mark(data, "phantom_touches", enemy, 0.8)
				_phantom_shock(runtime, player, data, enemy.global_position)
	if marks >= 100 and ((was_phased and not phased) or runtime.hp_ratio(player) < 0.4):
		if runtime.protection_count(index, "phantom") == 0 and runtime.ready_after(data, "phantom_guard", 12.0) and Utils.get_chance_success(0.4):
			if runtime.grant_protection(index, player, "phantom", 1):
				runtime.fx.spawn_aura(player.global_position, 38.0, PHANTOM, 0.9, player)
				runtime.record_practice(index, "phantom", 1.2)


static func _phantom_shock(runtime, player, data: Dictionary, center: Vector2) -> void:
	var index = player.player_index
	var amount = runtime.scaled_damage(index, "phantom", 18 + player.max_stats.health * 0.4)
	runtime.fx.spawn_ring(center, 85.0, PHANTOM)
	for enemy in runtime.enemies_in_radius(center, 85.0):
		if not _marked(data, "phantom_hits", enemy):
			_mark(data, "phantom_hits", enemy, 0.8)
			if runtime.deal_trait_damage(index, enemy, amount, true, "phantom") > 0:
				runtime.record_practice(index, "phantom", 1.0)


static func _tick_moon(runtime, player, data: Dictionary, marks: int, delta: float) -> void:
	var index = player.player_index
	if marks < 25:
		return
	data.moon_age = fposmod(float(data.get("moon_age", 0.0)) + delta, 12.0)
	var phase = int(floor(data.moon_age / 4.0))
	runtime.temp_stats(index, "moon", {"stat_speed": 10 if phase == 0 else 0, "stat_crit_chance": 8 if phase == 1 else 0, "stat_percent_damage": 15 if phase == 2 else 0}, true)
	if phase == data.get("moon_phase", -1):
		return
	data.moon_phase = phase
	runtime.fx.spawn_glyph("crescent", player.global_position, 38.0, MOON, 0.65)
	if marks >= 50 and phase == 2:
		_wave(runtime, index, "moon", player.global_position, 220.0, MOON, 20 + Utils.get_stat(Keys.stat_elemental_damage_hash, index) * 0.8, 0.0, 0.0, 65.0)
		if marks >= 100:
			_full_moon_salvo(runtime, player, marks)


static func _full_moon_salvo(runtime, player, marks: int) -> void:
	var index = player.player_index
	for weapon in RunData.get_player_weapons_ref(index):
		if weapon.weapon_id == "weapon_ri_moon_blade":
			var base = _moon_slash_base(index) * (1.0 + floor(marks / 10.0) * 0.01)
			for i in range(4):
				_project_slash(runtime, index, "moon", player.global_position, Vector2.RIGHT.rotated(i * PI / 2), 245.0, base, MOON, 0)
			runtime.record_practice(index, "moon", 1.2)
			break


static func _moon_slash_base(index: int) -> float:
	return 22.0 + Utils.get_stat(Keys.stat_elemental_damage_hash, index) * 0.9 + Utils.get_stat(Keys.stat_ranged_damage_hash, index) * 0.6


static func _facing(unit) -> Vector2:
	if unit._current_movement != Vector2.ZERO:
		return unit._current_movement.normalized()
	return Vector2.LEFT if unit.sprite.scale.x < 0.0 else Vector2.RIGHT


static func _marked(data: Dictionary, key: String, enemy) -> bool:
	return data.get(key, {}).has(enemy.get_instance_id())


static func _mark(data: Dictionary, key: String, enemy, duration: float) -> void:
	var entries = data.get(key, {})
	entries[enemy.get_instance_id()] = duration
	data[key] = entries


static func forget_enemy(state: Dictionary, id: int) -> void:
	var data = state.elements
	for key in ["dream_marks", "star_marks", "blade_marks", "phantom_touches", "phantom_hits", "blade_lethal_hits"]:
		if data.has(key):
			data[key].erase(id)
	for field in data.get("cloud_fields", []):
		field.seen.erase(id)
	if data.has("shadow_decoy"):
		data.shadow_decoy.seen.erase(id)


static func _wave(runtime, index: int, path: String, center: Vector2, radius: float, tint: Color, base: float, slow: float = 0.0, duration: float = 0.0, push: float = 0.0, limit: int = 0) -> int:
	var targets = runtime.enemies_in_radius(center, radius)
	var size = int(min(targets.size(), limit)) if limit > 0 else targets.size()
	var amount = runtime.scaled_damage(index, path, base) if base != 0.0 else 0
	runtime.fx.spawn_ring(center, radius, tint)
	for i in range(size):
		var enemy = targets[i]
		if slow > 0.0:
			runtime.slow(enemy, slow, duration)
		if amount > 0:
			runtime.deal_trait_damage(index, enemy, amount, true, path)
		if push > 0.0:
			runtime.push_away(enemy, center, push)
	if size > 0:
		runtime.record_practice(index, path, 1.0)
	return size


static func _project_slash(runtime, index: int, path: String, origin: Vector2, direction: Vector2, length: float, base: float, tint: Color, limit: int) -> void:
	var tip = origin + direction * length
	runtime.fx.spawn_slash(origin, tip, tint, path == "moon")
	var targets = runtime.line_targets(origin, tip, 25.0)
	var amount = runtime.scaled_damage(index, path, base)
	for i in range(int(min(limit, targets.size())) if limit > 0 else targets.size()):
		runtime.deal_trait_damage(index, targets[i], amount, true, path)
	if not targets.empty():
		runtime.record_practice(index, path, 1.0)



static func on_player_hit_enemy(runtime, index: int, enemy, real_damage: int, crit: bool, before_hp: int) -> void:
	var player = runtime._players[index]
	var data = runtime._player_states[index].elements
	var marks = GU_STATE.get_state(index).marks
	if marks.metal >= 50 and runtime.is_elite(enemy):
		_ratio(runtime, index, "metal", enemy, real_damage, 0.18, METAL)
	if marks.metal >= 100:
		_ratio(runtime, index, "metal", enemy, real_damage, 0.25, METAL)
	var slowed = enemy.decaying_bonus_speed < 0.0 or runtime._stasis_entries.has(enemy.get_instance_id())
	if marks.light >= 50 and (slowed or enemy._is_burning):
		_ratio(runtime, index, "light", enemy, real_damage, 0.15, LIGHT)
	if marks.dark >= 25 and before_hp < enemy.max_stats.health * 0.4:
		_ratio(runtime, index, "dark", enemy, real_damage, 0.22, DARK)
	if marks.dark >= 75 and int(data.get("dark_kills", 0)) >= 6:
		data.dark_kills = 0
		var loss = max(0, enemy.max_stats.health - enemy.current_stats.health)
		var amount = int(clamp(round(loss * 0.12), 15, round(160 * GU_STATE.trait_power(marks.dark))))
		if runtime.deal_trait_damage(index, enemy, amount, false, "dark") > 0:
			runtime.fx.spawn_ring(enemy.global_position, 54.0, DARK)
			runtime.record_practice(index, "dark", 1.2)
	if marks.star >= 50 and _marked(data, "star_marks", enemy):
		if runtime.deal_trait_damage(index, enemy, runtime.scaled_damage(index, "star", 12), true, "star") > 0:
			runtime.fx.spawn_ring(enemy.global_position, 30.0, STAR)
			runtime.record_practice(index, "star", 0.8)
	if marks.dream >= 75 and (_marked(data, "dream_marks", enemy) or runtime._stasis_entries.has(enemy.get_instance_id())):
		_ratio(runtime, index, "dream", enemy, real_damage, 0.18, DREAM_COLOR)
	var facing_away = _facing(enemy).dot(enemy.global_position.direction_to(player.global_position)) < 0.0
	if marks.shadow >= 50 and (slowed or facing_away):
		_ratio(runtime, index, "shadow", enemy, real_damage, 0.20, SHADOW)
	if marks.phantom >= 50 and data.get("phantom_window", 0.0) > 0.0:
		_ratio(runtime, index, "phantom", enemy, real_damage, 0.20, PHANTOM)
	_count_weapon_hit(runtime, player, data, marks, enemy, real_damage, crit, false)


static func on_lethal_hit(runtime, index: int, enemy, real_damage: int, crit: bool) -> void:
	var data = runtime._player_states[index].elements
	var marks = GU_STATE.get_state(index).marks
	if marks.blade >= 25:
		var hit_kills = data.get("blade_lethal_hits", {})
		hit_kills[enemy.get_instance_id()] = true
		data.blade_lethal_hits = hit_kills
	_count_weapon_hit(runtime, runtime._players[index], data, marks, enemy, real_damage, crit, true)


static func _count_weapon_hit(runtime, player, data: Dictionary, marks: Dictionary, enemy, real_damage: int, crit: bool, lethal: bool) -> void:
	var index = player.player_index
	if marks.sound >= 25:
		data.sound_hits = (int(data.get("sound_hits", 0)) + 1) % 8
		if data.sound_hits == 0:
			_sound_wave(runtime, player, data, marks.sound)
	if marks.blade >= 25:
		_blade_hit(runtime, player, data, marks.blade, enemy, real_damage, crit, lethal)
	if marks.moon >= 75 and int(data.get("moon_phase", 0)) > 0:
		data.moon_hits = (int(data.get("moon_hits", 0)) + 1) % 4
		if data.moon_hits == 0:
			var target = runtime.nearest(player.global_position, INF)
			if target != null:
				var origin = player.global_position
				_project_slash(runtime, index, "moon", origin, origin.direction_to(target.global_position), max(245.0, origin.distance_to(target.global_position)), _moon_slash_base(index), MOON, 0)


static func _sound_wave(runtime, player, data: Dictionary, marks: int) -> void:
	var index = player.player_index
	var origin = player.global_position
	var elemental = Utils.get_stat(Keys.stat_elemental_damage_hash, index)
	data.sound_waves = (int(data.get("sound_waves", 0)) + 1) % 3
	if marks >= 100 and data.sound_waves == 0:
		_wave(runtime, index, "sound", origin, 285.0, SOUND, 38 + elemental * 1.05, 0.0, 0.0, 0.0, 12)
	else:
		var target = runtime.nearest(origin, INF)
		if target != null:
			var tip = target.global_position + origin.direction_to(target.global_position) * 100.0
			var targets = runtime.line_targets(origin, tip, 30.0) if marks >= 50 else [target]
			var amount = runtime.scaled_damage(index, "sound", 16 + elemental * 0.55)
			runtime.fx.spawn_slash(origin, tip, SOUND, true)
			for i in range(int(min(targets.size(), 3))):
				if marks >= 50:
					runtime.slow(targets[i], 0.65, 0.35)
				runtime.deal_trait_damage(index, targets[i], amount, true, "sound")
	if marks >= 75:
		data.sound_song = 3.0
		runtime.temp_stats(index, "sound", {"stat_percent_damage": 12, "stat_speed": 8}, true)
	runtime.record_practice(index, "sound", 1.0)


static func _blade_hit(runtime, player, data: Dictionary, marks: int, enemy, real_damage: int, crit: bool, lethal: bool) -> void:
	var index = player.player_index
	var full = marks >= 100 and int(data.get("blade_stacks", 0)) >= 18
	_add_blade(runtime, index, data, marks)
	if marks >= 50 and not lethal:
		if crit:
			_ratio(runtime, index, "blade", enemy, real_damage, 0.25, BLADE)
		if _marked(data, "blade_marks", enemy):
			_ratio(runtime, index, "blade", enemy, real_damage, 0.12, BLADE)
		if runtime.is_elite(enemy):
			_mark(data, "blade_marks", enemy, 1.5)
	if marks < 75:
		return
	var base = 26 + Utils.get_stat(Keys.stat_melee_damage_hash, index) * 1.25
	var center = player.global_position
	if full and crit:
		data.blade_hits = 0
		_wave(runtime, index, "blade", center, 130.0, BLADE, base)
		return
	data.blade_hits = (int(data.get("blade_hits", 0)) + 1) % 6
	if data.blade_hits != 0:
		return
	var direction = center.direction_to(enemy.global_position)
	if direction == Vector2.ZERO:
		direction = _facing(player)
	runtime.fx.spawn_slash(center, center + direction * 165.0, BLADE)
	var amount = runtime.scaled_damage(index, "blade", base)
	var hit = 0
	var killed = false
	for target in runtime.enemies_in_radius(center, 165.0):
		if direction.dot(center.direction_to(target.global_position)) < 0.7071:
			continue
		hit += 1
		runtime.deal_trait_damage(index, target, amount, true, "blade")
		killed = killed or target.current_stats.health == 0
		if hit == 6:
			break
	if hit > 0:
		runtime.record_practice(index, "blade", 1.2)
	if marks >= 100 and data.blade_stacks >= 18 and killed:
		_wave(runtime, index, "blade", center, 130.0, BLADE, base)


static func _ratio(runtime, index: int, path: String, enemy, damage: int, ratio: float, tint: Color) -> void:
	if runtime.ratio_damage(index, enemy, damage, ratio, path) > 0:
		runtime.fx.spawn_ring(enemy.global_position, 30.0, tint, 0.22)
		runtime.record_practice(index, path, 0.8)


static func on_dodge(runtime, player, state: Dictionary) -> void:
	var index = player.player_index
	var data = state.elements
	var marks = GU_STATE.get_state(index).marks
	var center = player.global_position
	if marks.wind >= 50:
		_wave(runtime, index, "wind", center, 145.0, WIND, 16 + Utils.get_stat(Keys.stat_speed_hash, index) * 0.9, 0.0, 0.0, 105.0)
	if marks.dark >= 100:
		data.dark_veil = 2.0
		runtime.temp_stats(index, "dark", {"stat_crit_chance": 40, "stat_dodge": 15}, true)
		runtime.fx.spawn_aura(center, 38.0, DARK, 2.0, player)
		runtime.record_practice(index, "dark", 0.8)
	if marks.cloud >= 50 and runtime.ready_after(data, "cloud_heal", 3.0) and runtime.heal_player_trait(player, 1) > 0:
		runtime.record_practice(index, "cloud", 0.8)
	if marks.shadow >= 75:
		_shadow_dash(runtime, player, center)


static func on_hurt(runtime, player, state: Dictionary, damage: int, before_hp: int, args) -> void:
	var index = player.player_index
	var data = state.elements
	var marks = GU_STATE.get_state(index).marks
	var center = player.global_position
	if marks.shadow >= 100 and not data.get("shadow_low", false):
		var half_hp = player.max_stats.health * 0.5
		if before_hp >= half_hp and before_hp - damage < half_hp:
			data.shadow_low = true
			_refresh_shadow(runtime, player, data)
	var attacker = args.from
	if not is_instance_valid(attacker) and args.hitbox != null:
		attacker = args.hitbox.from
	var contact = args.hitbox == null or not args.hitbox.get_parent() is Projectile
	if marks.metal >= 25 and contact and runtime.is_live_enemy(attacker) and not args.is_burning:
		var amount = runtime.scaled_damage(index, "metal", 12 + Utils.get_stat(Keys.stat_armor_hash, index) * 2.0)
		runtime.fx.spawn_beam(center, attacker.global_position, METAL)
		runtime.deal_trait_damage(index, attacker, amount, true, "metal")
		if data.get("metal_forged", false):
			var struck = 0
			for enemy in runtime.enemies_in_radius(center, 100.0):
				if enemy != attacker:
					runtime.deal_trait_damage(index, enemy, amount, true, "metal")
					struck += 1
					if struck >= 3:
						break
			runtime.fx.spawn_ring(center, 100.0, METAL)
		runtime.record_practice(index, "metal", 1.0)
	if marks.metal >= 100 and runtime.heal_player_trait(player, int(min(damage, 3))) > 0:
		runtime.record_practice(index, "metal", 0.8)
	if marks.wood >= 100 and damage > before_hp * 0.30 and runtime.ready_after(data, "wood_guard", 6.0):
		runtime.heal_player_trait(player, int(round(damage * 0.35)))
		data.wood_armor = 2.0
		runtime.temp_stats(index, "wood", {"stat_armor": 6}, true)
		runtime.fx.spawn_aura(center, 34.0, WOOD, 2.0, player)
		runtime.record_practice(index, "wood", 1.2)
	on_qi_contact(runtime, player, data, marks.qi)
	data.cloud_unhurt = 0.0
	if marks.cloud >= 50 and runtime.heal_player_trait(player, int(round(damage * 0.08))) > 0:
		runtime.record_practice(index, "cloud", 0.8)
	if marks.cloud >= 75:
		runtime.temp_stats(index, "cloud", {"stat_speed": 15, "stat_percent_damage": 12}, false)
	if marks.cloud >= 100 and damage > player.max_stats.health * 0.25 and runtime.ready_after(data, "cloud_guard", 8.0):
		runtime.clear_enemy_projectiles(runtime._scene, center, 185.0)
		_wave(runtime, index, "cloud", center, 185.0, CLOUD, 0.0, 0.45, 2.5)
		runtime.record_practice(index, "cloud", 1.2)


static func on_qi_contact(runtime, player, data: Dictionary, marks: int) -> void:
	if marks >= 50 and runtime.ready_after(data, "qi_wall", 5.0):
		var index = player.player_index
		runtime.temp_stats(index, "qi", {"stat_armor": 12}, false)
		_qi_wave(runtime, player, data, marks, false)
		runtime.record_practice(index, "qi", 1.0)


static func on_native_heal(runtime, index: int, state: Dictionary) -> void:
	if GU_STATE.get_marks(index, "wood") < 75:
		return
	var data = state.elements
	data.wood_heal_bonus = int(min(24, int(data.get("wood_heal_bonus", 0)) + 2))
	runtime.temp_stats(index, "wood", {"stat_percent_damage": data.wood_heal_bonus}, true)


static func on_fruit(runtime, index: int, state: Dictionary, was_full_hp: bool) -> void:
	if GU_STATE.get_marks(index, "wood") < 75:
		return
	on_native_heal(runtime, index, state)
	var gained = int(state.elements.get("wood_max_hp", 0))
	if was_full_hp and gained < 3 and Utils.get_chance_success(0.20):
		state.elements.wood_max_hp = gained + 1
		RunData.add_stat(Keys.stat_max_hp_hash, 1, index)
		runtime.record_practice(index, "wood", 1.2)

