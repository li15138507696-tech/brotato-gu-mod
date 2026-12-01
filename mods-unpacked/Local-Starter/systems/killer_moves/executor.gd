extends Reference

const COMBAT = preload("res://mods-unpacked/Local-Starter/scenes/gu_combat.gd")
const PARAMETERS = preload("res://mods-unpacked/Local-Starter/systems/killer_moves/parameters.gd")
var active = {}

func prune() -> void:
	for token in active.keys():
		var living = []
		for effect in active[token]:
			if is_instance_valid(effect) and not effect.is_queued_for_deletion():
				living.append(effect)
		if living.empty():
			active.erase(token)
		else:
			active[token] = living

func key(player_index: int, id: String) -> String:
	return str(player_index) + ":" + id

func target_for(scene: Node, position: Vector2, radius: float, area: bool, include_neutrals: bool = false):
	var targets = []
	var possible_targets = scene._entity_spawner.get_all_enemies(false)
	if include_neutrals:
		possible_targets = possible_targets + scene._entity_spawner.neutrals
	for enemy in possible_targets:
		if is_instance_valid(enemy) and not enemy.dead and not enemy._pending_die and position.distance_squared_to(enemy.global_position) <= radius * radius:
			targets.append(enemy)
	if targets.empty():
		return null
	var best = targets[0]
	var score = -INF
	# Bounded density sample avoids a quadratic scan of the entire beast tide.
	for index in range(min(targets.size(), 32) if area else targets.size()):
		var candidate = targets[index]
		var value = -position.distance_squared_to(candidate.global_position)
		if area:
			value = 0.0
			for other_index in range(min(targets.size(), 96)):
				if candidate.global_position.distance_squared_to(targets[other_index].global_position) <= 120.0 * 120.0:
					value += 1.0
		if value > score:
			score = value
			best = candidate
	return best

func modifiers(recipe: Dictionary, marks: Dictionary) -> Dictionary:
	return PARAMETERS.modifiers(recipe, marks)

func execute(recipe: Dictionary, state: Dictionary, context: Dictionary) -> bool:
	var id = key(context.player_index, recipe.killer_move_id)
	prune()
	if recipe.killer_move_type in ["orbit", "defense"] and active.has(id):
		return false
	var player = context.player
	var attack = recipe.killer_move_type in ["single", "area"]
	var target = null
	if attack:
		target = target_for(context.scene, player.global_position, float(recipe.get("range", 500)) * context.modifiers.range, recipe.killer_move_type == "area", bool(recipe.get("targets_neutrals", false)))
		if target == null:
			return false
	context.target = target
	context.level = state.level
	context.aux = state.aux.duplicate()
	# Custom scenes own summoning / orbit / defense lifetimes. No guessed behavior.
	var effect: Node = null
	if str(recipe.effect_scene) != "":
		var packed = load(recipe.effect_scene)
		if packed is PackedScene:
			effect = packed.instance()
	elif str(recipe.effect_script) != "":
		var script = load(recipe.effect_script)
		if script != null:
			effect = script.new()
	if effect != null:
		if not effect.has_method("configure_killer_move"):
			effect.free()
			return false
		effect.configure_killer_move(context)
		context.scene.add_child(effect)
		if not active.has(id):
			active[id] = []
		active[id].append(effect)
		return true
	# Built-in damage path also used by isolated, explicitly non-canon tests.
	if not attack:
		return false
	var damage = max(1, int(context.get("native_damage", float(recipe.get("damage", 1))) * context.modifiers.damage * (1.0 + 0.15 * (state.level - 1))))
	if recipe.killer_move_type == "single":
		COMBAT.hit_enemy(target, damage, null, context.player_index)
	else:
		var center = target.global_position
		var radius = float(recipe.get("effect_radius", 120)) * context.modifiers.range
		for enemy in context.scene._entity_spawner.get_all_enemies(false):
			if is_instance_valid(enemy) and center.distance_squared_to(enemy.global_position) <= radius * radius:
				COMBAT.hit_enemy(enemy, damage, null, context.player_index)
	return true

func stop(player_index: int, id: String) -> void:
	var token = key(player_index, id)
	if active.has(token):
		for effect in active[token]:
			if is_instance_valid(effect):
				effect.queue_free()
		active.erase(token)

func clear() -> void:
	for token in active.keys():
		for effect in active[token]:
			if is_instance_valid(effect):
				effect.queue_free()
	active.clear()
