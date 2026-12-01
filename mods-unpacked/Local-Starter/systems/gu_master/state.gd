extends Reference

const PROFILES = preload("res://mods-unpacked/Local-Starter/systems/gu_master/profiles.gd")
const CATALOG = preload("res://mods-unpacked/Local-Starter/systems/gu_master/catalog.gd")
const PATH_CATALOG = preload("res://mods-unpacked/Local-Starter/systems/gu_master/path_catalog.gd")
const DaoTraitsStateSync = preload("res://mods-unpacked/Local-Starter/systems/dao_traits/state_sync.gd")
const CULTIVATION = preload("res://mods-unpacked/Local-Starter/systems/cultivation/state.gd")
const STATE_KEY = "ri_fang_yuan_state_v1"
const STATE_VERSION = 3
const ATTRIBUTE_FORMULA_VERSION = 3
const CHARACTER_ID = "character_ri_fang_yuan_proto"
const PATHS = PATH_CATALOG.PATHS
const ELEMENT_PATHS = PATH_CATALOG.ELEMENT_PATHS
const PATH_GROUPS = PATH_CATALOG.PATH_GROUPS
const BREAKTHROUGHS = [25, 50, 75, 100]
const MAX_MARKS = 1000
const DAO_SCALE = 250.0
const MIN_PATH_MULTIPLIER = 0.50
const CULTIVATION_STAT_KEYS = [
	"stat_max_hp", "stat_percent_damage", "stat_melee_damage", "stat_ranged_damage",
	"stat_elemental_damage", "stat_engineering", "stat_attack_speed", "stat_crit_chance",
	"stat_range", "items_price"
]
const CICADA_CHARGES = 5
const REFINEMENT_OPTIONS = {
	"attack_speed": ["杀招推演", "攻击速度 +8%"],
	"range": ["攻域拓展", "所有武器攻击范围 +10%"],
	"price": ["资源优化", "商店商品价格 -10%"],
	"weapon_damage": ["蛊虫升炼", "随机一件已装备武器基础伤害 +15%"],
	"dao_repair": ["道痕补全", "当前最高道痕 +10"]
}
const MECHANISM_ORDER = ["cicada", "refinement", "food"]
const MECHANISMS = {
	"cicada": {"wave": 3, "name": "春秋蝉", "name_en": "Spring Autumn Cicada", "description": "整局最多保命5次，每波最多1次；恢复半血，演出后获得3秒无敌。", "description_en": "Up to 5 revivals per run, once per wave; recover half health and gain 3 seconds of invulnerability after the rebirth effect."},
	"refinement": {"wave": 6, "name": "炼道推演", "name_en": "Refinement", "description": "每3波从随机强化和符合条件的杀招升阶中选择1项，强化本局构筑。", "description_en": "Every 3 waves choose one random upgrade or an eligible killer move level for this run."},
	"food": {"wave": 9, "name": "食道成长", "name_en": "Food Path", "description": "击杀精英获得10点道痕，首领30点；选择流派，单道上限100点。", "description_en": "Elites award 10 Dao marks and bosses 30; choose a path, capped at 100 marks per path."},
}


static func is_gu_master(player_index: int) -> bool:
	return PROFILES.is_gu_master(player_index)


static func get_state(player_index: int) -> Dictionary:
	if not is_gu_master(player_index):
		return {}
	var effects = RunData.get_player_effects(player_index)
	var key = Keys.generate_hash(STATE_KEY)
	var saved = _saved_value(effects, STATE_KEY, null)
	if not saved is Dictionary:
		effects[key] = _new_state()
	elif not effects.has(key) or saved.get("version") != STATE_VERSION or not saved.has("marks") or not saved.has("last_wave_resonance") or not saved.get("cultivation") is Dictionary:
		effects[key] = _restore_saved_state(saved)
	effects.erase(STATE_KEY)
	var cult = effects[key].cultivation
	if not cult.get("refinement") is Dictionary:
		cult.refinement = CULTIVATION.REFINEMENT.restore_refinement(CULTIVATION._saved_dictionary(cult, "refinement"))
	sync_unlocks(effects[key], player_index)
	if not effects[key].has("cicada_uses"):
		effects[key].cicada_uses = 1 if effects[key].get("cicada_used", false) else 0
	if not effects[key].has("cicada_notice_seen"):
		effects[key].cicada_notice_seen = false
	if not effects[key].has("cicada_last_trigger_wave"):
		effects[key].cicada_last_trigger_wave = -1
	if not effects[key].has("unlock_notices_seen"):
		effects[key].unlock_notices_seen = {"cicada": bool(effects[key].cicada_notice_seen)}
	if not effects[key].has("next_reward_id"):
		effects[key].next_reward_id = 1
	for event in effects[key].pending_choices:
		if not event.has("event_id"):
			event.event_id = int(effects[key].next_reward_id)
			effects[key].next_reward_id = int(effects[key].next_reward_id) + 1
	if int(effects[key].get("attribute_formula_version", 1)) < ATTRIBUTE_FORMULA_VERSION:
		effects[key].attribute_formula_version = ATTRIBUTE_FORMULA_VERSION
		_sync_attributes(player_index, effects[key])
	return effects[key]


static func sync_unlocks(state: Dictionary, player_index: int = -1) -> void:
	for field in ["cicada_unlocked", "food_unlocked"]:
		if not state.has(field):
			state[field] = false
	if player_index >= 0:
		for mechanism in ["cicada", "food"]:
			if not PROFILES.has_mechanism(player_index, mechanism):
				state[mechanism + "_unlocked"] = false
	state.myriad_rank = 0 # Retired: mortal-only killer move library.


static func _saved_value(data: Dictionary, name: String, fallback):
	if data.has(name):
		return data[name]
	return data.get(Keys.generate_hash(name), fallback)


static func _saved_dictionary(data: Dictionary, name: String) -> Dictionary:
	var value = _saved_value(data, name, {})
	return value if value is Dictionary else {}


static func _restore_saved_state(saved: Dictionary) -> Dictionary:
	# PlayerRunData.deserialize recursively hashes every nested dictionary key.
	# Restore our own schema before any gameplay code reads it or adds more stats.
	var state = _new_state()
	var saved_marks = _saved_dictionary(saved, "marks")
	var saved_breakthroughs = _saved_dictionary(saved, "breakthroughs")
	var saved_resonance = _saved_dictionary(saved, "last_wave_resonance")
	var saved_gains = _saved_dictionary(saved_resonance, "gains")
	state.last_wave_resonance.wave = int(_saved_value(saved_resonance, "wave", 0))
	for path in PATHS:
		state.marks[path] = int(clamp(_saved_value(saved_marks, path, 0), 0, MAX_MARKS))
		var thresholds = _saved_value(saved_breakthroughs, path, [])
		if thresholds is Array:
			state.breakthroughs[path] = thresholds.duplicate()
		var gain = int(clamp(_saved_value(saved_gains, path, 0), 0, 2))
		if gain > 0:
			state.last_wave_resonance.gains[path] = gain
	var saved_stats = _saved_dictionary(saved, "applied_stats")
	for stat in PATH_CATALOG.ALL_STAT_KEYS:
		state.applied_stats[stat] = int(_saved_value(saved_stats, stat, 0))
	var saved_effects = _saved_dictionary(saved, "applied_effects")
	for effect in PATH_CATALOG.ALL_EFFECT_KEYS:
		state.applied_effects[effect] = int(_saved_value(saved_effects, effect, 0))
	var saved_offers = _saved_value(saved, "insight_offers", [])
	if saved_offers is Array:
		for entry in saved_offers:
			var path = CULTIVATION._known_id(entry, PATHS)
			if path != "" and not state.insight_offers.has(path):
				state.insight_offers.append(path)
	state.insight_used_wave = CULTIVATION._saved_bool(saved, "insight_used_wave", false)
	for field in ["completed_wave", "myriad_rank", "refinement_count", "range_percent",
			"theft_boss_stolen_wave", "food_kill_counter", "food_wave_marks"]:
		state[field] = int(_saved_value(saved, field, state[field]))
	state.cultivation = CULTIVATION.restore_cultivation(_saved_dictionary(saved, "cultivation"), PATHS)
	if not saved.has("cultivation") and not saved.has(Keys.generate_hash("cultivation")) and state.completed_wave > 0:
		state.cultivation.legacy = true
		state.cultivation.awakened = true
		state.cultivation.grade = "legacy"
	var saved_cultivation_stats = _saved_dictionary(saved, "cultivation_applied_stats")
	for stat in CULTIVATION_STAT_KEYS:
		var amount = _saved_value(saved_cultivation_stats, stat, 0)
		if (typeof(amount) == TYPE_INT or typeof(amount) == TYPE_REAL) and amount != 0:
			state.cultivation_applied_stats[stat] = int(amount)
	for field in ["food_unlocked", "cicada_unlocked", "cicada_used"]:
		state[field] = bool(_saved_value(saved, field, state[field]))
	state.cicada_uses = int(clamp(_saved_value(saved, "cicada_uses", 1 if state.cicada_used else 0), 0, CICADA_CHARGES))
	state.cicada_notice_seen = bool(_saved_value(saved, "cicada_notice_seen", false))
	state.cicada_last_trigger_wave = int(_saved_value(saved, "cicada_last_trigger_wave", -1))
	state.attribute_formula_version = int(_saved_value(saved, "attribute_formula_version", 1))
	state.next_reward_id = max(1, int(_saved_value(saved, "next_reward_id", 1)))
	var saved_notices = _saved_dictionary(saved, "unlock_notices_seen")
	for mechanism in MECHANISM_ORDER:
		state.unlock_notices_seen[mechanism] = bool(_saved_value(saved_notices, mechanism, state.cicada_notice_seen if mechanism == "cicada" else false))
	var saved_choices = _saved_value(saved, "pending_choices", [])
	if not saved_choices is Array:
		return state
	for event in saved_choices:
		if not event is Dictionary:
			continue
		var event_type = _saved_value(event, "type", "")
		var is_dao = (typeof(event_type) == TYPE_INT and event_type == Keys.generate_hash("dao")) or (typeof(event_type) == TYPE_STRING and event_type == "dao")
		var is_refinement = (typeof(event_type) == TYPE_INT and event_type == Keys.generate_hash("refinement")) or (typeof(event_type) == TYPE_STRING and event_type == "refinement")
		var restored_event = {}
		if is_dao:
			restored_event = {"type": "dao", "amount": int(_saved_value(event, "amount", 0))}
		elif is_refinement:
			restored_event = {"type": "refinement", "wave": int(_saved_value(event, "wave", 0))}
		if restored_event.empty():
			continue
		restored_event.event_id = int(_saved_value(event, "event_id", state.next_reward_id))
		state.next_reward_id = max(int(state.next_reward_id), int(restored_event.event_id) + 1)
		restored_event.source_wave = int(_saved_value(event, "source_wave", restored_event.get("wave", 0)))
		var saved_source = _saved_value(event, "source_kind", "")
		for source_kind in ["elite", "boss", "refinement"]:
			if saved_source == source_kind or saved_source == Keys.generate_hash(source_kind):
				restored_event.source_kind = source_kind
		var saved_options = _saved_value(event, "options", [])
		if saved_options is Array:
			var options = []
			for option in saved_options:
				if not option is Dictionary:
					continue
				var saved_id = _saved_value(option, "id", "")
				if typeof(saved_id) == TYPE_INT:
					var known_ids = REFINEMENT_OPTIONS.keys() if is_refinement else PATHS + ["gold_fallback"]
					for known_id in known_ids:
						if saved_id == Keys.generate_hash(known_id):
							saved_id = known_id
							break
					if typeof(saved_id) == TYPE_INT:
						continue # Dynamic killer options are rebuilt from current equipment.
				var restored_option = {
					"id": str(saved_id),
					"title": str(_saved_value(option, "title", "")),
					"description": str(_saved_value(option, "description", ""))
				}
				if is_refinement and REFINEMENT_OPTIONS.has(restored_option.id):
					restored_option.title = REFINEMENT_OPTIONS[restored_option.id][0]
					restored_option.description = REFINEMENT_OPTIONS[restored_option.id][1]
				var icon = _saved_value(option, "icon", "")
				if icon != "":
					restored_option.icon = str(icon)
				if restored_option.id != "":
					options.append(restored_option)
			if not options.empty():
				restored_event.options = options
		state.pending_choices.append(restored_event)
	return state


static func _new_state() -> Dictionary:
	var marks = {}
	var breakthroughs = {}
	for path in PATHS:
		marks[path] = 0
		breakthroughs[path] = []
	var applied_stats = {}
	for stat in PATH_CATALOG.ALL_STAT_KEYS:
		applied_stats[stat] = 0
	var applied_effects = {}
	for effect in PATH_CATALOG.ALL_EFFECT_KEYS:
		applied_effects[effect] = 0
	return {
		"version": STATE_VERSION,
		"attribute_formula_version": ATTRIBUTE_FORMULA_VERSION,
		"cultivation": CULTIVATION.new_cultivation(PATHS),
		"cultivation_applied_stats": {},
		"marks": marks,
		"applied_stats": applied_stats,
		"applied_effects": applied_effects,
		"insight_offers": [],
		"insight_used_wave": false,
		"theft_boss_stolen_wave": -1,
		"food_kill_counter": 0,
		"food_wave_marks": 0,
		"breakthroughs": breakthroughs,
		"completed_wave": 0,
		"last_wave_resonance": {"wave": 0, "gains": {}},
		"myriad_rank": 0,
		"refinement_count": 0,
		"range_percent": 0,
		"food_unlocked": false,
		"cicada_unlocked": false,
		"cicada_used": false,
		"cicada_uses": 0,
		"cicada_notice_seen": false,
		"cicada_last_trigger_wave": -1,
		"unlock_notices_seen": {},
		"pending_choices": [],
		"next_reward_id": 1
	}


static func get_marks(player_index: int, path: String) -> int:
	var state = get_state(player_index)
	if state.empty() or not PATHS.has(path):
		return 0
	return int(state.marks.get(path, 0))


static func get_status_snapshot(player_index: int) -> Dictionary:
	# Tooltips only read a normalized copy; opening a card must not grant stats.
	if not is_gu_master(player_index):
		return {}
	var saved = _saved_value(RunData.get_player_effects(player_index), STATE_KEY, {})
	var snapshot = _restore_saved_state(saved) if saved is Dictionary else _new_state()
	sync_unlocks(snapshot, player_index)
	return snapshot


static func get_equipped_path_weights(player_index: int) -> Dictionary:
	var weights = {}
	if player_index < 0 or player_index >= RunData.players_data.size():
		return weights
	if not is_instance_valid(RunData.players_data[player_index]):
		return weights
	for weapon in RunData.get_player_weapons_ref(player_index):
		if is_instance_valid(weapon):
			var path = get_weapon_path(weapon.weapon_id)
			if path != "":
				weights[path] = int(weights.get(path, 0)) + 1
	for item in RunData.get_player_items_ref(player_index):
		if is_instance_valid(item):
			var path = CATALOG.get_item_path(item.my_id)
			if path != "":
				weights[path] = int(weights.get(path, 0)) + 1
	return weights


static func grant_wave_resonance(_player_index: int, _completed_wave: int) -> Dictionary:
	return {}


static func trait_power(marks: int) -> float:
	return 1.0 + max(0.0, float(marks - 100)) * 0.0015


static func get_runtime_cooldown_rate(player_index: int) -> float:
	var marks = get_state(player_index).get("marks", {})
	var rate = 1.0
	if int(marks.get("time", 0)) >= 50:
		rate += 0.12
	if int(marks.get("wisdom", 0)) >= 75:
		rate += 0.15
	return rate


static func get_diverse_path_count(player_index: int, state: Dictionary) -> int:
	var paths = get_equipped_path_weights(player_index)
	var marks = state.get("marks", {})
	for path in PATHS:
		if int(marks.get(path, 0)) > 0:
			paths[path] = true
	return paths.size()


static func get_path_harmony_info(player_index: int, _path: String, state: Dictionary = {}) -> Dictionary:
	var current = get_state(player_index) if state.empty() else state
	if current.empty():
		return {}
	return {
		"main_path": current.get("cultivation", {}).get("main_path", ""),
		"diverse_count": get_diverse_path_count(player_index, current)
	}


static func _transformation_conflict_discount(marks: Dictionary, path: String, main_path: String) -> int:
	var transformation_marks = int(marks.get("transformation", 0))
	if path == "transformation":
		if transformation_marks < 100:
			return 0
		if main_path != "transformation" and PATHS.has(main_path):
			return int(floor(max(0, int(marks.get(main_path, 0))) * 0.30))
		var highest = 0
		for other_path in PATHS:
			if other_path != "transformation":
				highest = int(max(highest, int(marks.get(other_path, 0))))
		return int(floor(highest * 0.30))
	if transformation_marks < 25:
		return 0
	var sim_cap = 35
	if transformation_marks >= 100:
		sim_cap = 200 + int(floor((transformation_marks - 100) * 0.25))
	elif transformation_marks >= 75:
		sim_cap = 120
	elif transformation_marks >= 50:
		sim_cap = 70
	return int(min(transformation_marks, sim_cap))


static func _harmony_mitigation(marks: Dictionary, diverse_count: int) -> float:
	var mitigation = 0.0
	var heaven_marks = int(marks.get("heaven", 0))
	if heaven_marks >= 100:
		mitigation += 0.22
	elif heaven_marks >= 50:
		mitigation += 0.10
	var formation_marks = int(marks.get("formation", 0))
	if formation_marks >= 100 and diverse_count >= 4:
		mitigation += 0.18
	elif formation_marks >= 75 and diverse_count >= 3:
		mitigation += 0.10
	return mitigation


static func compute_multiplier_from_marks(marks: Dictionary, path: String, conflict_mitigation: float = 0.0, grandmaster_boost: bool = false, harmony_info: Dictionary = {}) -> Dictionary:
	var target = int(marks.get(path, 0))
	var total = 0
	for dao_path in PATHS:
		total += int(max(0, int(marks.get(dao_path, 0))))
	var raw_other = int(max(0, total - target))
	var net_same = int(max(0, target - raw_other))
	var effective_other = raw_other
	if not harmony_info.empty():
		var discount = _transformation_conflict_discount(marks, path, str(harmony_info.get("main_path", "")))
		effective_other = int(max(0, raw_other - discount))
		conflict_mitigation += _harmony_mitigation(marks, int(harmony_info.get("diverse_count", 0)))
	var net_other = int(max(0, effective_other - target))
	var same_bonus = (float(net_same) / DAO_SCALE) * (1.25 if grandmaster_boost else 1.0)
	var conflict_raw = float(net_other) / DAO_SCALE
	var conflict_penalty = conflict_raw * (1.0 - clamp(conflict_mitigation, 0.0, 1.0))
	var multiplier = max(MIN_PATH_MULTIPLIER, (1.0 + same_bonus) / (1.0 + conflict_penalty))
	var breakdown = {
		"target_marks": target, "total_marks": total, "other_marks": raw_other,
		"same_bonus": same_bonus, "conflict_penalty": conflict_penalty,
		"multiplier": multiplier, "other_excess": net_other
	}
	if not harmony_info.empty():
		breakdown.net_same = net_same
		breakdown.effective_other = effective_other
	return breakdown


static func get_path_multiplier_breakdown(player_index: int, path: String) -> Dictionary:
	var state = get_state(player_index)
	var proficiency = CULTIVATION.get_path_proficiency_info(state.get("cultivation", {}), path)
	var harmony = get_path_harmony_info(player_index, path, state) if not state.empty() else {}
	return compute_multiplier_from_marks(state.get("marks", {}), path, proficiency.mitigation, proficiency.gm_boost, harmony)


static func set_main_path(player_index: int, path: String, locked: bool = true) -> bool:
	if not PATHS.has(path):
		return false
	var state = get_state(player_index)
	if state.empty():
		return false
	var cult = state.cultivation
	cult.main_path_locked = locked
	if locked:
		cult.main_path = path
	else:
		CULTIVATION.sync_auto_main_path(cult)
	return true


static func _highest_uncapped_path(marks: Dictionary, excluded: String = "") -> String:
	var best_path = ""
	var best_marks = 0
	for path in PATHS:
		var amount = int(marks.get(path, 0))
		if path != excluded and amount > best_marks and amount < MAX_MARKS:
			best_path = path
			best_marks = amount
	return best_path


static func generate_insight_offers(player_index: int, state: Dictionary) -> Array:
	if not is_gu_master(player_index):
		return []
	var marks = state.get("marks", {})
	var main_path = str(state.get("cultivation", {}).get("main_path", ""))
	var primary = main_path
	if not PATHS.has(primary) or int(marks.get(primary, 0)) >= MAX_MARKS:
		primary = _highest_uncapped_path(marks)
	var secondary = _highest_uncapped_path(marks, primary)
	if secondary == "":
		var group_anchor = main_path if PATHS.has(main_path) else primary
		for group in PATH_CATALOG.GROUP_ORDER:
			var members = PATH_GROUPS[group]
			if members.has(group_anchor):
				for path in members:
					if path != primary and int(marks.get(path, 0)) < MAX_MARKS:
						secondary = path
						break
				break

	var slots = [primary, secondary, ""]
	var available = []
	var new_paths = []
	for path in PATHS:
		var amount = int(marks.get(path, 0))
		if amount >= MAX_MARKS or slots.has(path):
			continue
		available.append(path)
		if amount == 0:
			new_paths.append(path)
	if not new_paths.empty():
		slots[2] = new_paths[randi() % new_paths.size()]
		available.erase(slots[2])
	available.shuffle()
	var offers = []
	for path in slots:
		if path != "":
			offers.append(path)
		elif not available.empty():
			offers.append(available.pop_back())
	return offers


static func get_path_damage_multiplier(player_index: int, path: String) -> float:
	if not PATHS.has(path) or not is_gu_master(player_index):
		return 1.0
	return float(get_path_multiplier_breakdown(player_index, path).multiplier)


static func scale_damage(damage: int, player_index: int, path: String) -> int:
	if damage <= 0:
		return 0
	var state = get_state(player_index)
	if state.empty():
		return damage
	var scaled = float(damage) * get_path_damage_multiplier(player_index, path)
	var cult = state.cultivation
	if not cult.legacy and cult.depleted_timer > 0.0:
		scaled *= 0.50
	return int(max(1, round(scaled)))


static func apply_weapon_dao_scaling(weapon) -> void:
	if not is_instance_valid(weapon) or not is_gu_master(weapon.player_index):
		return
	var path = get_weapon_path(weapon.weapon_id)
	var current = weapon.current_stats
	if path == "" or not is_instance_valid(current):
		return
	# Base init_stats creates a fresh stats resource on each refresh.
	if current.has_meta("ri_dao_scaled_for") and current.get_meta("ri_dao_scaled_for") == weapon.get_instance_id():
		return
	current.set_meta("ri_dao_scaled_for", weapon.get_instance_id())
	current.damage = scale_damage(current.damage, weapon.player_index, path)
	var state = get_state(weapon.player_index)
	var cult = state.cultivation
	if cult.awakened and not cult.legacy:
		var gu_rank = CULTIVATION.get_weapon_gu_rank(weapon, weapon.player_index)
		var rank_gap = int(max(0, int(cult.zhuanshu) - gu_rank))
		var bonus_per_rank = 0.12 if cult.perks.has("yazhi") else 0.06
		var power = 1.0 + min(0.48, float(rank_gap) * bonus_per_rank)
		if cult.depleted_timer <= 0.0 and cult.zuida_zhenyuan > 0.0:
			if cult.zhenyuan >= cult.zuida_zhenyuan * 0.60:
				power *= 1.15
			if cult.perks.has("houji") and cult.zhenyuan >= cult.zuida_zhenyuan * 0.70:
				power *= 1.20
		# scale_damage already included depletion for this hit.
		if current.damage > 0:
			current.damage = int(max(1, round(float(current.damage) * power)))
		current.crit_chance += CULTIVATION.get_path_proficiency_info(cult, path).crit
	var marks = int(state.marks.get(path, 0))
	match weapon.weapon_id:
		"weapon_ri_moon_blade":
			if marks >= 50:
				if "piercing" in current:
					current.piercing += 1
				current.crit_chance += 0.06
		"weapon_ri_spiral_water_arrow":
			if marks >= 50 and "piercing" in current:
				current.piercing += 1
		"weapon_ri_earth_dragon":
			if marks >= 75:
				current.max_range = int(round(current.max_range * 1.15))
		"weapon_ri_thunder_burst":
			if marks >= 75:
				current.crit_chance += 0.08
		"weapon_ri_blood_moon":
			if marks >= 50:
				if "piercing" in current:
					current.piercing += 1
				current.crit_chance += 0.05
	var hitbox = weapon.get("_hitbox")
	if is_instance_valid(hitbox):
		hitbox.damage = current.damage


static func get_weapon_path(weapon_id: String) -> String:
	return CATALOG.get_weapon_path(weapon_id)


static func add_marks(player_index: int, path: String, amount: int) -> Dictionary:
	var state = get_state(player_index)
	if state.empty() or not PATHS.has(path) or amount <= 0:
		return {"gained": 0, "breakthroughs": []}
	var previous = int(state.marks[path])
	var current = min(MAX_MARKS, previous + amount)
	state.marks[path] = current
	var newly_unlocked = []
	for threshold in BREAKTHROUGHS:
		if previous < threshold and current >= threshold and not state.breakthroughs[path].has(threshold):
			state.breakthroughs[path].append(threshold)
			newly_unlocked.append(threshold)
	_sync_attributes(player_index, state)
	# Utils.get_scene_node() dereferences the current scene in the base game.
	if Utils.is_inside_tree() and is_instance_valid(Utils.get_tree().current_scene):
		var scene = Utils.get_scene_node()
		if is_instance_valid(scene) and scene is Main:
			for player in scene._players:
				if not is_instance_valid(player) or player.player_index != player_index:
					continue
				for weapon in player.current_weapons:
					if is_instance_valid(weapon) and CATALOG.has_weapon_path(weapon.weapon_id) and not weapon.has_meta("ri_giant_spirit"):
						weapon.init_stats(false)
	return {"gained": current - previous, "breakthroughs": newly_unlocked}


static func get_breakthrough_stage(player_index: int, path: String) -> int:
	var marks = get_marks(player_index, path)
	var stage = 0
	for threshold in BREAKTHROUGHS:
		if marks >= threshold:
			stage += 1
	return stage


static func transfer_marks(player_index: int, from_path: String, to_path: String, extract_amount: int, ratio: float = 0.80) -> Dictionary:
	var state = get_state(player_index)
	var empty = {"removed": 0, "gained": 0, "breakthroughs": []}
	if state.empty() or from_path == to_path or not PATHS.has(from_path) or not PATHS.has(to_path) or extract_amount <= 0:
		return empty
	if int(state.marks[from_path]) <= 0 or int(state.marks[to_path]) >= MAX_MARKS:
		return empty
	var removed = int(min(extract_amount, int(state.marks[from_path])))
	var previous = int(state.marks[to_path])
	var gained = int(min(MAX_MARKS - previous, int(max(1, round(float(removed) * ratio)))))
	state.marks[from_path] -= removed
	state.breakthroughs[from_path] = []
	for threshold in BREAKTHROUGHS:
		if threshold <= int(state.marks[from_path]):
			state.breakthroughs[from_path].append(threshold)
	state.marks[to_path] += gained
	var newly_unlocked = []
	for threshold in BREAKTHROUGHS:
		if previous < threshold and int(state.marks[to_path]) >= threshold and not state.breakthroughs[to_path].has(threshold):
			state.breakthroughs[to_path].append(threshold)
			newly_unlocked.append(threshold)
	_sync_attributes(player_index, state)
	if Utils.is_inside_tree() and is_instance_valid(Utils.get_tree().current_scene):
		var scene = Utils.get_scene_node()
		if is_instance_valid(scene) and scene is Main:
			for player in scene._players:
				if is_instance_valid(player) and player.player_index == player_index:
					for weapon in player.current_weapons:
						if is_instance_valid(weapon) and CATALOG.has_weapon_path(weapon.weapon_id):
							weapon.init_stats(false)
	return {"removed": removed, "gained": gained, "breakthroughs": newly_unlocked}


static func format_unlocked_breakthroughs(path: String, thresholds: Array, english: bool = false) -> String:
	var lines = []
	for threshold in thresholds:
		lines.append("%d: %s" % [int(threshold), CATALOG.get_breakthrough_text(path, int(threshold), english)])
	return PoolStringArray(lines).join(" / ")


static func get_next_breakthrough(player_index: int, path: String) -> int:
	var marks = get_marks(player_index, path)
	for threshold in BREAKTHROUGHS:
		if marks < threshold:
			return threshold
	return -1


static func get_available_paths(player_index: int) -> Array:
	var available = []
	for path in PATHS:
		if get_marks(player_index, path) < MAX_MARKS:
			available.append(path)
	return available


static func get_highest_available_path(player_index: int) -> String:
	var best = ""
	var best_marks = -1
	for path in get_available_paths(player_index):
		var marks = get_marks(player_index, path)
		if marks > best_marks:
			best = path
			best_marks = marks
	return best


static func _sync_attributes(player_index: int, state: Dictionary) -> void:
	DaoTraitsStateSync.sync_all(player_index, state)


static func sync_cultivation_stats(player_index: int, state: Dictionary) -> void:
	if not is_gu_master(player_index) or not state.get("cultivation") is Dictionary:
		return
	var cult = state.cultivation
	var active = cult.awakened and not cult.legacy
	var wanted_perks = {}
	if active:
		for perk_id in cult.perks:
			if perk_id == "houji" or not CULTIVATION.BREAKTHROUGH_PERKS.has(perk_id):
				continue
			var bonuses = CULTIVATION.BREAKTHROUGH_PERKS[perk_id].stat_bonuses
			for stat in bonuses:
				if CULTIVATION_STAT_KEYS.has(stat):
					wanted_perks[stat] = int(wanted_perks.get(stat, 0)) + int(bonuses[stat])

	var previous_perks = state.get("cultivation_applied_stats", {})
	var rank_steps = int(clamp(int(cult.zhuanshu) - 1, 0, 4)) if active else 0
	var rank_diff = rank_steps - int(cult.rank_stat_steps)
	var hp_key = Keys.generate_hash("stat_max_hp")
	var hp_diff = rank_diff * 4 + int(wanted_perks.get("stat_max_hp", 0)) - int(previous_perks.get("stat_max_hp", 0))
	var previous_penalty = int(cult.yali_hp_penalty)
	var hp_without_pressure = int(RunData.get_player_effects(player_index)[hp_key]) + previous_penalty + hp_diff
	var penalty = 0
	if active and cult.grade == "extreme" and cult.yali >= 40.0:
		penalty = int(round(max(0, hp_without_pressure) * 0.08))
	hp_diff += previous_penalty - penalty

	cult.rank_stat_steps = rank_steps
	cult.yali_hp_penalty = penalty
	state.cultivation_applied_stats = wanted_perks
	if hp_diff != 0:
		RunData.add_stat(hp_key, hp_diff, player_index)
	for stat in CULTIVATION_STAT_KEYS:
		if stat == "stat_max_hp":
			continue
		var diff = int(wanted_perks.get(stat, 0)) - int(previous_perks.get(stat, 0))
		if stat == "stat_percent_damage":
			diff += rank_diff * 5
		if diff != 0:
			RunData.add_stat(Keys.generate_hash(stat), diff, player_index)


static func marks_to_attribute(amount: int) -> int:
	return int(floor(max(0, amount) * 0.2))


static func get_pending_unlock_notices(_state: Dictionary) -> Array:
	return []


static func enqueue_reward(state: Dictionary, event: Dictionary) -> void:
	event.event_id = int(state.next_reward_id)
	state.next_reward_id = int(state.next_reward_id) + 1
	state.pending_choices.append(event)


static func get_breakthrough_effect(path: String, threshold: int, english: bool = false) -> String:
	return CATALOG.get_breakthrough_text(path, threshold, english)


static func get_breakthrough_text(path: String, threshold: int, english: bool = false) -> String:
	return CATALOG.get_breakthrough_text(path, threshold, english)


static func apply_mark_stats(player_index: int, state: Dictionary) -> void:
	_sync_attributes(player_index, state)


static func apply_cultivation_stats(player_index: int, state: Dictionary) -> void:
	sync_cultivation_stats(player_index, state)


static func has_pending_choices(state: Dictionary) -> bool:
	var choices = state.get("pending_choices", [])
	return choices is Array and not choices.empty()


static func record_wave_dao_event(player_index: int, amount: int, source_kind: String, source_wave: int) -> void:
	if amount <= 0 or not PROFILES.has_mechanism(player_index, "food"):
		return
	var state = get_state(player_index)
	if not state.empty():
		enqueue_reward(state, {"type": "dao", "amount": amount, "source_kind": source_kind, "source_wave": source_wave})
