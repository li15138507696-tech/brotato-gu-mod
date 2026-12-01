extends Reference

const GuMasterState = preload("res://mods-unpacked/Local-Starter/systems/gu_master/state.gd")
const GuMasterProfiles = preload("res://mods-unpacked/Local-Starter/systems/gu_master/profiles.gd")
const GuCatalog = preload("res://mods-unpacked/Local-Starter/systems/gu_master/catalog.gd")
const CULTIVATION = GuMasterState.CULTIVATION
const STATE_KEY = GuMasterState.STATE_KEY
const STATE_VERSION = GuMasterState.STATE_VERSION
const CHARACTER_ID = GuMasterState.CHARACTER_ID
const PATH_CATALOG = GuMasterState.PATH_CATALOG
const PATHS = GuMasterState.PATHS
const ELEMENT_PATHS = GuMasterState.ELEMENT_PATHS
const PATH_GROUPS = GuMasterState.PATH_GROUPS
const BREAKTHROUGHS = GuMasterState.BREAKTHROUGHS
const MAX_MARKS = GuMasterState.MAX_MARKS
const DAO_SCALE = GuMasterState.DAO_SCALE
const MIN_PATH_MULTIPLIER = GuMasterState.MIN_PATH_MULTIPLIER
const CULTIVATION_STAT_KEYS = GuMasterState.CULTIVATION_STAT_KEYS
const WEAPON_PATH_MAP = GuCatalog.WEAPON_PATH_MAP
const ITEM_PATH_MAP = GuCatalog.ITEM_PATH_MAP
const CICADA_CHARGES = GuMasterState.CICADA_CHARGES
const REFINEMENT_OPTIONS = GuMasterState.REFINEMENT_OPTIONS
const MECHANISM_ORDER = GuMasterState.MECHANISM_ORDER
const MECHANISMS = GuMasterState.MECHANISMS
const BREAKTHROUGH_EFFECTS = GuCatalog.BREAKTHROUGH_EFFECTS

static func is_gu_master(player_index: int) -> bool:
	return GuMasterProfiles.is_gu_master(player_index)

static func is_fang_yuan(player_index: int) -> bool:
	return GuMasterProfiles.get_player_character_id(player_index) == CHARACTER_ID

static func get_state(player_index: int) -> Dictionary:
	return GuMasterState.get_state(player_index)

static func sync_unlocks(state: Dictionary) -> void:
	GuMasterState.sync_unlocks(state)

static func _saved_value(data: Dictionary, name: String, fallback):
	return GuMasterState._saved_value(data, name, fallback)

static func _saved_dictionary(data: Dictionary, name: String) -> Dictionary:
	return GuMasterState._saved_dictionary(data, name)

static func _restore_saved_state(saved: Dictionary) -> Dictionary:
	return GuMasterState._restore_saved_state(saved)

static func _new_state() -> Dictionary:
	return GuMasterState._new_state()

static func get_marks(player_index: int, path: String) -> int:
	return GuMasterState.get_marks(player_index, path)

static func get_status_snapshot(player_index: int) -> Dictionary:
	return GuMasterState.get_status_snapshot(player_index)

static func get_equipped_path_weights(player_index: int) -> Dictionary:
	return GuMasterState.get_equipped_path_weights(player_index)

static func grant_wave_resonance(_player_index: int, _completed_wave: int) -> Dictionary:
	return GuMasterState.grant_wave_resonance(_player_index, _completed_wave)

static func trait_power(marks: int) -> float:
	return GuMasterState.trait_power(marks)

static func get_runtime_cooldown_rate(player_index: int) -> float:
	return GuMasterState.get_runtime_cooldown_rate(player_index)

static func get_diverse_path_count(player_index: int, state: Dictionary) -> int:
	return GuMasterState.get_diverse_path_count(player_index, state)

static func get_path_harmony_info(player_index: int, path: String, state: Dictionary = {}) -> Dictionary:
	return GuMasterState.get_path_harmony_info(player_index, path, state)

static func compute_multiplier_from_marks(marks: Dictionary, path: String, conflict_mitigation: float = 0.0, grandmaster_boost: bool = false, harmony_info: Dictionary = {}) -> Dictionary:
	return GuMasterState.compute_multiplier_from_marks(marks, path, conflict_mitigation, grandmaster_boost, harmony_info)

static func get_path_multiplier_breakdown(player_index: int, path: String) -> Dictionary:
	return GuMasterState.get_path_multiplier_breakdown(player_index, path)

static func set_main_path(player_index: int, path: String, locked: bool = true) -> bool:
	return GuMasterState.set_main_path(player_index, path, locked)

static func generate_insight_offers(player_index: int, state: Dictionary) -> Array:
	return GuMasterState.generate_insight_offers(player_index, state)

static func get_path_damage_multiplier(player_index: int, path: String) -> float:
	return GuMasterState.get_path_damage_multiplier(player_index, path)

static func scale_damage(damage: int, player_index: int, path: String) -> int:
	return GuMasterState.scale_damage(damage, player_index, path)

static func apply_weapon_dao_scaling(weapon) -> void:
	GuMasterState.apply_weapon_dao_scaling(weapon)

static func get_weapon_path(weapon_id: String) -> String:
	return GuMasterState.get_weapon_path(weapon_id)

static func add_marks(player_index: int, path: String, amount: int) -> Dictionary:
	return GuMasterState.add_marks(player_index, path, amount)

static func transfer_marks(player_index: int, from_path: String, to_path: String, extract_amount: int, ratio: float = 0.80) -> Dictionary:
	return GuMasterState.transfer_marks(player_index, from_path, to_path, extract_amount, ratio)

static func format_unlocked_breakthroughs(path: String, thresholds: Array, english: bool = false) -> String:
	return GuMasterState.format_unlocked_breakthroughs(path, thresholds, english)

static func get_breakthrough_stage(player_index: int, path: String) -> int:
	return GuMasterState.get_breakthrough_stage(player_index, path)

static func get_next_breakthrough(player_index: int, path: String) -> int:
	return GuMasterState.get_next_breakthrough(player_index, path)

static func get_available_paths(player_index: int) -> Array:
	return GuMasterState.get_available_paths(player_index)

static func get_highest_available_path(player_index: int) -> String:
	return GuMasterState.get_highest_available_path(player_index)

static func _sync_attributes(player_index: int, state: Dictionary) -> void:
	GuMasterState._sync_attributes(player_index, state)

static func sync_cultivation_stats(player_index: int, state: Dictionary) -> void:
	GuMasterState.sync_cultivation_stats(player_index, state)

static func marks_to_attribute(amount: int) -> int:
	return GuMasterState.marks_to_attribute(amount)

static func get_pending_unlock_notices(_state: Dictionary) -> Array:
	return GuMasterState.get_pending_unlock_notices(_state)

static func enqueue_reward(state: Dictionary, event: Dictionary) -> void:
	GuMasterState.enqueue_reward(state, event)

static func get_breakthrough_effect(path: String, threshold: int, english: bool = false) -> String:
	return GuMasterState.get_breakthrough_effect(path, threshold, english)
