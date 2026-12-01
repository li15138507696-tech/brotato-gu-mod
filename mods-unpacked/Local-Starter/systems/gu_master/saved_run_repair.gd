extends Reference

const MOD_ID = "Local-Starter"
const CONTENT_ROOT = "res://mods-unpacked/Local-Starter/content/"
const APPEARANCE_PATH = CONTENT_ROOT + "textures/fang_yuan_appearance.tres"
const PROJECTILE_PATH = "res://mods-unpacked/Local-Starter/scenes/moon_blade_projectile.tscn"
const ALL_OUT_ITEM_ID = "item_ri_all_out_effort_gu_proto"
const SOUL_ITEM_ID = "item_ri_soul_beast_command_gu_proto"
const FANG_STATE = preload("res://mods-unpacked/Local-Starter/systems/fang_yuan_state.gd")
const GU_CATALOG = preload("res://mods-unpacked/Local-Starter/systems/gu_master/catalog.gd")
const PROFILES = preload("res://mods-unpacked/Local-Starter/systems/gu_master/profiles.gd")
const AUXILIARY_GU = preload("res://mods-unpacked/Local-Starter/systems/auxiliary_gu_registry.gd")
const WHITE_BOAR_PATHS = [
    CONTENT_ROOT + "weapons/white_boar_1.tres",
    CONTENT_ROOT + "weapons/white_boar_2.tres",
    CONTENT_ROOT + "weapons/white_boar_3.tres",
    CONTENT_ROOT + "weapons/white_boar_4.tres"
]

static func repair_saved_run() -> void:
	var state = ProgressData.saved_run_state
	if not state.get("has_run_state", false):
		return

	var appearance = load(APPEARANCE_PATH)
	var projectile = load(PROJECTILE_PATH)
	if appearance == null or projectile == null:
		ModLoaderLog.error("Cannot load saved-run repair resources", MOD_ID)
		return

	var retired_count = _retire_myriad_from_state(state)
	var auxiliary_balance_changes = AUXILIARY_GU.migrate_saved_run(state)
	var repaired_appearances = 0
	var repaired_weapons = 0
	var repaired_growth = 0
	var repaired_descriptions = 0
	var repaired_myriad = 0
	var repaired_fang_stats = 0
	for player in state.players_data:
		if _repair_gu_description(player.current_character):
			repaired_descriptions += 1
		var profile = PROFILES.get_profile(str(player.current_character.my_id)) if is_instance_valid(player.current_character) else {}
		if not profile.empty():
			var state_key = Keys.generate_hash(FANG_STATE.STATE_KEY)
			if not player.effects.has(state_key):
				for stat in profile.get("legacy_stat_repair", {}):
					var stat_key = Keys.generate_hash(stat)
					player.effects[stat_key] = int(player.effects.get(stat_key, 0)) + int(profile.legacy_stat_repair[stat])
				player.effects[state_key] = FANG_STATE._new_state()
				repaired_fang_stats += 1
			if player.current_character.my_id == FANG_STATE.CHARACTER_ID:
				for item_appearance in player.appearances:
					if item_appearance.is_character_appearance and item_appearance.sprite == null:
						item_appearance.sprite = appearance
						repaired_appearances += 1
		for weapon in player.weapons:
			if _repair_moon_blade(weapon, projectile):
				repaired_weapons += 1
			if _repair_white_boar_growth(weapon):
				repaired_growth += 1
			if _repair_gu_description(weapon):
				repaired_descriptions += 1
			if _repair_myriad_cooldown(weapon):
				repaired_myriad += 1
		if _repair_moon_blade(player.selected_weapon, projectile):
			repaired_weapons += 1
		if _repair_white_boar_growth(player.selected_weapon):
			repaired_growth += 1
		if _repair_gu_description(player.selected_weapon):
			repaired_descriptions += 1
		if _repair_myriad_cooldown(player.selected_weapon):
			repaired_myriad += 1
		for weapon in player.extra_selected_weapons:
			if _repair_moon_blade(weapon, projectile):
				repaired_weapons += 1
			if _repair_white_boar_growth(weapon):
				repaired_growth += 1
			if _repair_gu_description(weapon):
				repaired_descriptions += 1
			if _repair_myriad_cooldown(weapon):
				repaired_myriad += 1
		for item in player.items:
			if _repair_gu_description(item):
				repaired_descriptions += 1
		if _repair_gu_description(player.selected_item):
			repaired_descriptions += 1

	for shop_group in state.get("shop_items", []):
		for shop_entry in shop_group:
			if _repair_moon_blade(shop_entry[0], projectile):
				repaired_weapons += 1
			if _repair_white_boar_growth(shop_entry[0]):
				repaired_growth += 1
			if _repair_gu_description(shop_entry[0]):
				repaired_descriptions += 1
			if _repair_myriad_cooldown(shop_entry[0]):
				repaired_myriad += 1
	for shop_group in state.get("locked_shop_items", []):
		for shop_entry in shop_group:
			if _repair_moon_blade(shop_entry[0], projectile):
				repaired_weapons += 1
			if _repair_white_boar_growth(shop_entry[0]):
				repaired_growth += 1
			if _repair_gu_description(shop_entry[0]):
				repaired_descriptions += 1
			if _repair_myriad_cooldown(shop_entry[0]):
				repaired_myriad += 1

	if auxiliary_balance_changes > 0 or retired_count > 0 or repaired_appearances > 0 or repaired_weapons > 0 or repaired_growth > 0 or repaired_descriptions > 0 or repaired_myriad > 0 or repaired_fang_stats > 0:
		ModLoaderLog.info("Repaired saved run: appearances=" + str(repaired_appearances) + " weapons=" + str(repaired_weapons) + " white_boar_growth=" + str(repaired_growth) + " descriptions=" + str(repaired_descriptions) + " myriad_cooldown=" + str(repaired_myriad) + " fang_stats=" + str(repaired_fang_stats), MOD_ID)
		ProgressData.save()


static func _repair_myriad_cooldown(element) -> bool:
	if not element is WeaponData or not element.my_id.begins_with("weapon_ri_myriad_self_proto") or element.stats == null:
		return false
	if element.stats.cooldown == 15:
		return false
	element.stats.cooldown = 15
	return true


static func _repair_gu_description(element) -> bool:
	if element == null:
		return false
	var description_path = GU_CATALOG.get_description_path(element)
	if element.my_id == FANG_STATE.CHARACTER_ID:
		description_path = CONTENT_ROOT + "characters/fang_yuan_traits_description.tres"
	if description_path == "":
		return false
	var template = load(description_path)
	if template == null:
		ModLoaderLog.error("Missing Gu card description: " + description_path, MOD_ID)
		return false
	var repaired = false
	var found = false
	for effect in element.effects:
		if effect != null and effect.custom_key == template.custom_key:
			found = true
			if effect.text_key != template.text_key:
				effect.text_key = template.text_key
				repaired = true
		elif element.my_id == SOUL_ITEM_ID and effect != null and effect.custom_key == "charm_on_hit" and effect.text_key != "[EMPTY]":
			effect.text_key = "[EMPTY]"
			repaired = true
	if not found:
		element.effects.append(template.duplicate())
		repaired = true
	return repaired


static func _repair_moon_blade(weapon, projectile: PackedScene) -> bool:
	if not weapon is WeaponData or not weapon.my_id.begins_with("weapon_ri_moon_blade_proto"):
		return false
	if weapon.stats == null:
		return false
	var repaired = false
	if weapon.stats.projectile_scene != projectile:
		weapon.stats.projectile_scene = projectile
		weapon.stats.projectile_pool_id = Keys.generate_hash(PROJECTILE_PATH)
		repaired = true
	if weapon.stats.piercing < 99:
		weapon.stats.piercing = 99
		repaired = true
	if weapon.stats.piercing_dmg_reduction > 0.0:
		weapon.stats.piercing_dmg_reduction = 0.0
		repaired = true
	return repaired


static func _repair_white_boar_growth(weapon) -> bool:
	if not weapon is WeaponData or not weapon.my_id.begins_with("weapon_ri_white_boar_gu_proto"):
		return false
	var index = int(clamp(weapon.tier, 0, WHITE_BOAR_PATHS.size() - 1))
	var template = load(WHITE_BOAR_PATHS[index])
	if template == null or template.my_id != weapon.my_id or not weapon.has_method("record_beast_strength_kill"):
		ModLoaderLog.error("Cannot migrate White Boar Gu growth data", MOD_ID)
		return false
	var repaired = false
	for effect_index in range(weapon.effects.size() - 1, -1, -1):
		var effect = weapon.effects[effect_index]
		if effect is GainStatEveryKilledEnemiesEffect and effect.stat == "stat_melee_damage":
			weapon.effects.remove(effect_index)
			repaired = true
	if weapon.growth_kill_threshold != template.growth_kill_threshold:
		weapon.growth_kill_threshold = template.growth_kill_threshold
		repaired = true
	if weapon.tracking_text != template.tracking_text:
		weapon.tracking_text = template.tracking_text
		repaired = true
	return repaired


static func _is_retired_myriad(item) -> bool:
	return item is WeaponData and item.weapon_id == "weapon_ri_myriad_self"


static func _retire_myriad_from_state(state: Dictionary) -> int:
	var removed = 0
	for player in state.get("players_data", []):
		for collection in [player.weapons, player.extra_selected_weapons]:
			for index in range(collection.size() - 1, -1, -1):
				if _is_retired_myriad(collection[index]):
					collection.remove(index)
					removed += 1
		if _is_retired_myriad(player.selected_weapon):
			player.selected_weapon = null
			removed += 1
	for field in ["shop_items", "locked_shop_items"]:
		for group in state.get(field, []):
			for index in range(group.size() - 1, -1, -1):
				if group[index] is Array and not group[index].empty() and _is_retired_myriad(group[index][0]):
					group.remove(index)
					removed += 1
	if removed > 0:
		ModLoaderLog.info("Retired legacy Myriad Self entries: " + str(removed), MOD_ID)
	return removed
