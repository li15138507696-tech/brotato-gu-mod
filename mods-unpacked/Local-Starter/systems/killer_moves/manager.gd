extends Node

const DATABASE = preload("res://mods-unpacked/Local-Starter/systems/killer_moves/database.gd")
const CHECKER = preload("res://mods-unpacked/Local-Starter/systems/killer_moves/combination_checker.gd")
const COOLDOWN = preload("res://mods-unpacked/Local-Starter/systems/killer_moves/cooldown.gd")
const EXECUTOR = preload("res://mods-unpacked/Local-Starter/systems/killer_moves/executor.gd")
const UI = preload("res://mods-unpacked/Local-Starter/systems/killer_moves/ui.gd")
const SHOP_UI = preload("res://mods-unpacked/Local-Starter/systems/killer_moves/shop_recipe_ui.gd")
const GU_STATE = preload("res://mods-unpacked/Local-Starter/systems/gu_master/state.gd")
const CULTIVATION = preload("res://mods-unpacked/Local-Starter/systems/cultivation/state.gd")
const PARAMETERS = preload("res://mods-unpacked/Local-Starter/systems/killer_moves/parameters.gd")
const STATE_KEY = "ri_killer_moves_v1"
signal move_unlocked(player_index, move_id)
signal move_fired(player_index, move_id)
signal move_level_changed(player_index, move_id, previous_level, current_level)
var database = DATABASE.new()
var checker = CHECKER.new()
var cooldown = COOLDOWN.new()
var executor = EXECUTOR.new()
var dirty = {}
var states = {}
var combinations = {}
var _scene: Node
var _ui: Node
var _pulse = 0.0
var _elapsed = 0.0
var _entering_wave = false
var _wave_casts = {}

func _ready() -> void:
	name = "KillerMoveSystem"
	RunData.connect("ri_gu_equipment_changed", self, "mark_dirty")
	RunData.connect("ri_killer_run_reset", self, "_reset")

func register_recipe(recipe: Dictionary) -> Array:
	var errors = database.register(recipe)
	if errors.empty():
		for index in range(RunData.players_data.size()):
			mark_dirty(index)
	return errors

func mark_dirty(index: int) -> void:
	dirty[index] = true

func _value(data: Dictionary, field: String, fallback):
	return data.get(field, data.get(Keys.generate_hash(field), fallback))

func _restore(index: int) -> void:
	var effects = RunData.get_player_effects(index)
	var key = Keys.generate_hash(STATE_KEY)
	var saved = effects.get(key, [])
	var restored = []
	if saved is Array:
		for row in saved:
			if not row is Dictionary:
				continue
			var id = str(_value(row, "id", ""))
			if not database.recipes.has(id):
				continue
			var exists = false
			for previous in restored:
				if previous.id == id:
					exists = true
			if not exists:
				restored.append({"id": id, "level": int(clamp(_value(row, "level", 1), 1, 4)), "remaining": clamp(float(_value(row, "remaining", 0)), 0.0, float(database.recipes[id].cooldown)), "sealed": true, "aux": []})
	states[index] = restored
	effects[key] = restored

func recheck(index: int) -> void:
	if index < 0 or index >= RunData.players_data.size():
		return
	if not states.has(index):
		_restore(index)
	var bag = checker.inventory(index)
	combinations[index] = {}
	for id in database.recipes:
		var recipe = database.recipes[id]
		var combination = checker.match_recipe(recipe, bag)
		combinations[index][id] = combination
		var state = get_move(index, id)
		if state.empty() and combination.complete and _unlock_allowed(recipe, index):
			state = {"id": id, "level": 1, "remaining": float(recipe.cooldown), "sealed": false, "aux": []}
			states[index].append(state)
			emit_signal("move_unlocked", index, id)
			if is_instance_valid(_ui) and _ui.has_method("notify_unlock"):
				_ui.notify_unlock(recipe.killer_move_name)
		if state.empty():
			continue
		var new_sealed = not combination.complete
		if new_sealed or state.aux != combination.aux:
			executor.stop(index, id)
		state.sealed = new_sealed
		state.aux = combination.aux
		for rule in recipe.get("level_rules", {}).get("combinations", []):
			if checker.match_recipe({"required_gu": rule.required_gu, "optional_gu": []}, bag).complete:
				_set_level(index, state, int(clamp(rule.level, 1, 4)))
	dirty.erase(index)

func _unlock_allowed(recipe: Dictionary, index: int) -> bool:
	var condition = recipe.unlock_condition
	if not condition is Dictionary:
		return false
	if bool(condition.get("fang_yuan_only", false)) and not GU_STATE.is_gu_master(index):
		return false
	return RunData.current_wave >= int(condition.get("min_wave", 1))

func get_move(index: int, id: String) -> Dictionary:
	for state in states.get(index, []):
		if state.id == id:
			return state
	return {}

func grant_level(index: int, id: String, level: int) -> bool:
	# Only explicit special refinement calls may grant levels here.
	var state = get_move(index, id)
	if state.empty() or level <= int(state.level) or level > 4:
		return false
	_set_level(index, state, level)
	return true

func _set_level(index: int, state: Dictionary, level: int) -> void:
	var previous = int(state.level)
	if level <= previous:
		return
	state.level = min(4, level)
	emit_signal("move_level_changed", index, state.id, previous, state.level)
	if is_instance_valid(_ui) and _ui.has_method("notify_upgrade"):
		_ui.notify_upgrade(database.recipes[state.id].killer_move_name, previous, int(state.level))

func _update_levels(index: int, marks: Dictionary) -> void:
	for state in states.get(index, []):
		var recipe = database.recipes[state.id]
		var upgrade = recipe.get("level_rules", {})
		var path = str(upgrade.get("dao_path", ""))
		var thresholds = upgrade.get("thresholds", [])
		var level = 1
		if DATABASE.PATHS.has(path):
			for threshold_index in range(min(3, thresholds.size())):
				var threshold = thresholds[threshold_index]
				if int(marks.get(path, 0)) >= int(threshold):
					level += 1
		_set_level(index, state, min(4, level))

func _process(delta: float) -> void:
	var scene = get_tree().current_scene
	if scene != _scene:
		executor.clear()
		if is_instance_valid(_ui):
			_ui.queue_free()
		_ui = null
		_scene = scene
		states.clear()
		combinations.clear()
		_wave_casts.clear()
		_elapsed = 0.0
		_pulse = 0.0
		if scene is Main or scene is Shop:
			for index in range(RunData.players_data.size()):
				mark_dirty(index)
		if scene is Shop:
			_ui = SHOP_UI.new()
			_ui.manager = self
			scene.add_child(_ui)
		if scene is Main:
			_entering_wave = true
			var show_bar = not database.recipes.empty()
			for index in range(RunData.players_data.size()):
				show_bar = show_bar or GU_STATE.is_gu_master(index)
			if show_bar:
				_ui = UI.new()
				_ui.manager = self
				scene.add_child(_ui)
			for player in scene._players:
				if is_instance_valid(player) and not player.is_connected("took_damage", self, "_on_damage"):
					player.connect("took_damage", self, "_on_damage", [player.player_index])
	for index in dirty.keys():
		if scene is Main or scene is Shop:
			recheck(index)
	if _entering_wave and scene is Main:
		for index in states:
			for state in states[index]:
				cooldown.enter_wave(state, database.recipes[state.id])
		_entering_wave = false
	if not scene is Main or get_tree().paused:
		return
	for index in states:
		cooldown.tick(states[index], delta * GU_STATE.get_runtime_cooldown_rate(index))
	_elapsed += delta
	_pulse -= delta
	if _pulse > 0.0:
		return
	_pulse = 0.1
	executor.prune()
	for player in scene._players:
		if not is_instance_valid(player) or player.dead:
			continue
		var index = player.player_index
		var marks = GU_STATE.get_state(index).get("marks", {})
		_update_levels(index, marks)
		for state in states.get(index, []):
			var recipe = database.recipes[state.id]
			if state.sealed or state.remaining > 0.0 or recipe.killer_move_type == "counter":
				continue
			if recipe.killer_move_type == "defense" and recipe.get("trigger", "automatic") == "on_damage":
				continue
			_attempt(player, recipe, state, marks, {})

func _attempt(player: Node, recipe: Dictionary, state: Dictionary, marks: Dictionary, event: Dictionary) -> bool:
	var index = player.player_index
	var cult_rt = get_parent().get_node_or_null("CultivationRuntime")
	if is_instance_valid(cult_rt) and not cult_rt.can_afford_killer_move(index, recipe, int(state.level)):
		return false
	var attributes = GU_STATE.get_state(index).get("applied_stats", {})
	var parameters = _parameters(index, recipe, int(state.level), marks, attributes)
	var cast_count = int(_wave_casts.get(index, 0))
	var damage_multiplier = 1.25 if cast_count < 3 and GU_STATE.get_marks(index, "wisdom") >= 100 else 1.0
	var context = {"player_index": index, "player": player, "scene": _scene, "recipe": recipe, "modifiers": parameters.modifiers, "native_damage": parameters.native_damage * damage_multiplier, "event": event}
	if executor.execute(recipe, state, context):
		_wave_casts[index] = cast_count + 1
		var cd_multiplier = 1.0
		if is_instance_valid(cult_rt):
			var payment = cult_rt.consume_killer_move_essence(index, recipe, int(state.level))
			cd_multiplier = payment.cd_multiplier
		cooldown.start(state, recipe, cd_multiplier)
		emit_signal("move_fired", index, recipe.killer_move_id)
		return true
	return false

func _parameters(index: int, recipe: Dictionary, level: int, marks: Dictionary, attributes: Dictionary) -> Dictionary:
	var stats = {"stat_percent_damage": Utils.get_stat(Keys.stat_percent_damage_hash, index)}
	for stat in recipe.get("stat_scaling", {}):
		stats[stat] = Utils.get_stat(Keys.generate_hash(stat), index)
	var path = str(recipe.get("path", ""))
	var cult = GU_STATE.get_state(index).get("cultivation", {})
	var mitigation = 0.0
	var gm_boost = false
	if cult.get("awakened", false) and not cult.get("legacy", false):
		var prof_info = CULTIVATION.get_path_proficiency_info(cult, path)
		mitigation = float(prof_info.mitigation)
		gm_boost = bool(prof_info.gm_boost)
	var harmony_info = GU_STATE.get_path_harmony_info(index, path)
	return PARAMETERS.calculate(recipe, level, marks, stats, attributes, mitigation, gm_boost, harmony_info)

func get_growth_progress(index: int, id: String) -> Dictionary:
	if not database.recipes.has(id) or index < 0 or index >= RunData.players_data.size():
		return {}
	var state = get_move(index, id)
	var snapshot = GU_STATE.get_status_snapshot(index)
	return PARAMETERS.progress(database.recipes[id], int(state.get("level", 1)), snapshot.get("marks", {}))

func get_move_details(index: int, id: String) -> Dictionary:
	if not database.recipes.has(id) or index < 0 or index >= RunData.players_data.size():
		return {}
	var recipe = database.recipes[id]
	var state = get_move(index, id)
	var level = int(state.get("level", 1))
	var snapshot = GU_STATE.get_status_snapshot(index)
	var marks = snapshot.get("marks", {})
	var parameters = _parameters(index, recipe, level, marks, snapshot.get("applied_stats", {}))
	var combination = checker.match_recipe(recipe, checker.inventory(index))
	var cult_rt = get_parent().get_node_or_null("CultivationRuntime")
	var essence_cost = cult_rt.get_killer_move_cost(index, recipe, level) if is_instance_valid(cult_rt) else 0.0
	return {"essence_cost": essence_cost, "name": recipe.killer_move_name, "level": level, "unlocked": not state.empty(), "sealed": bool(state.get("sealed", false)), "remaining": float(state.get("remaining", 0)), "parameters": parameters, "growth": PARAMETERS.progress(recipe, level, marks), "combination": combination, "recipe": recipe.duplicate(true)}

func _on_damage(player, value, _direction, _crit, dodge, protected, _armor, args, _hit_type, _one_shot, index: int) -> void:
	if dodge or protected or value <= 0 or get_tree().paused:
		return
	var marks = GU_STATE.get_state(index).get("marks", {})
	for state in states.get(index, []):
		var recipe = database.recipes[state.id]
		var event_triggered = recipe.killer_move_type == "counter" or (recipe.killer_move_type == "defense" and recipe.get("trigger", "automatic") == "on_damage")
		if not state.sealed and state.remaining <= 0.0 and event_triggered:
			_attempt(player, recipe, state, marks, {"damage": value, "args": args})

func _reset() -> void:
	executor.clear()
	states.clear()
	combinations.clear()
	dirty.clear()
	_wave_casts.clear()
	if is_instance_valid(_ui):
		_ui.queue_free()
	_ui = null
	_scene = null

func _exit_tree() -> void:
	executor.clear()
