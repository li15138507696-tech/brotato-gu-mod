extends Reference

const CULTIVATION = preload("res://mods-unpacked/Local-Starter/systems/cultivation/state.gd")
const META_KEY = "ri_gu_master_profiles"
const BUILTIN_PROFILES = {
	"character_ri_fang_yuan_proto": {
		"id": "character_ri_fang_yuan_proto", "awakening_mode": "random",
		"mechanisms": ["cicada", "refinement", "food"],
		"legacy_stat_repair": {"stat_max_hp": -1, "stat_percent_damage": -10, "stat_attack_speed": -5, "stat_luck": 10, "pickup_range": 20}
	}
}

static func _profiles() -> Dictionary:
	if not Engine.has_meta(META_KEY) or not Engine.get_meta(META_KEY) is Dictionary:
		Engine.set_meta(META_KEY, BUILTIN_PROFILES.duplicate(true))
	return Engine.get_meta(META_KEY)

static func register_profile(profile: Dictionary) -> void:
	var id = str(profile.get("id", ""))
	if id != "":
		var profiles = _profiles()
		profiles[id] = profile.duplicate(true)

static func get_profile(character_id: String) -> Dictionary:
	var profile = _profiles().get(character_id, {})
	return profile.duplicate(true) if profile is Dictionary else {}

static func get_player_character_id(player_index: int) -> String:
	if player_index < 0 or player_index >= RunData.players_data.size():
		return ""
	var player = RunData.players_data[player_index]
	if not is_instance_valid(player) or not is_instance_valid(player.current_character):
		return ""
	return str(player.current_character.my_id)

static func get_player_profile(player_index: int) -> Dictionary:
	return get_profile(get_player_character_id(player_index))

static func is_gu_master(player_index: int) -> bool:
	return not get_player_profile(player_index).empty()

static func has_mechanism(player_index: int, mechanism_id: String) -> bool:
	return get_player_profile(player_index).get("mechanisms", []).has(mechanism_id)

static func apply_awakening_profile(state: Dictionary, cult: Dictionary, profile: Dictionary, paths: Array) -> void:
	if bool(cult.get("awakened", false)):
		return
	state.cultivation = cult
	var mode = str(profile.get("awakening_mode", "random"))
	if mode == "random":
		CULTIVATION.awaken_random(state, paths)
		return
	if mode != "fixed_grade" and mode != "fixed_extreme":
		return
	var extreme = mode == "fixed_extreme"
	var grade_kongqiao = {"extreme": 3, "jia": 2, "yi": 1, "bing": 5, "ding": 8}
	var requested_grade = str(profile.get("grade", "jia"))
	cult.kongqiao = 3 if extreme else int(profile.get("kongqiao", grade_kongqiao.get(requested_grade, 2)))
	cult.grade = "extreme" if extreme else str(profile.get("grade", CULTIVATION.grade_from_kongqiao(cult.kongqiao)))
	var capacities = {"extreme": 1000.0, "jia": 800.0, "yi": 600.0, "bing": 400.0, "ding": 200.0}
	cult.zuida_zhenyuan = 1000.0 if extreme else float(profile.get("capacity", profile.get("zuida_zhenyuan", capacities.get(cult.grade, 0.0))))
	var path = str(profile.get("tizhi_path", "")) if extreme else str(profile.get("innate_path", ""))
	if extreme:
		cult.tizhi_id = int(profile.get("tizhi_id", 0))
		if path == "":
			path = str(CULTIVATION.EXTREME_BODIES.get(cult.tizhi_id, {}).get("path", ""))
		cult.tizhi_path = path
	if paths.has(path):
		var marks = state.get("marks", {})
		marks[path] = int(marks.get(path, 0)) + (120 if extreme else int(profile.get("innate_marks", 0)))
		state.marks = marks
		var breakthroughs = state.get("breakthroughs", {})
		var crossed = breakthroughs.get(path, [])
		for threshold in [25, 50, 75, 100]:
			if marks[path] >= threshold and not crossed.has(threshold):
				crossed.append(threshold)
		breakthroughs[path] = crossed
		state.breakthroughs = breakthroughs
		var proficiency = cult.get("proficiency", {})
		proficiency[path] = float(proficiency.get(path, 0.0)) + (120.0 if extreme else float(profile.get("innate_proficiency", 0.0)))
		cult.proficiency = proficiency
		cult.main_path = path
	cult.awakened = true
	cult.zhuanshu = 1
	cult.jieduan = 1
	cult.zhenyuan = cult.zuida_zhenyuan
	cult.xiulian_current = 0.0
	cult.xiulian_target = CULTIVATION.compute_xiulian_target(1, 1)
