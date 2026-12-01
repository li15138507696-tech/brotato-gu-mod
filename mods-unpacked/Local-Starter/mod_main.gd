extends Node

const MOD_ID = "Local-Starter"
const CONTENT_ROOT = "res://mods-unpacked/Local-Starter/content/"
const CHARACTER_PATH = CONTENT_ROOT + "characters/fang_yuan.tres"
const PROJECTILE_PATH = "res://mods-unpacked/Local-Starter/scenes/moon_blade_projectile.tscn"
const SAVED_RUN_REPAIR = preload("res://mods-unpacked/Local-Starter/systems/gu_master/saved_run_repair.gd")
const FANG_CONTROLLER = preload("res://mods-unpacked/Local-Starter/systems/fang_yuan_controller.gd")
const KILLER_MOVES = preload("res://mods-unpacked/Local-Starter/systems/killer_moves/manager.gd")
const SWORD_PATH = preload("res://mods-unpacked/Local-Starter/paths/sword/register.gd")
const POISON_PATH = preload("res://mods-unpacked/Local-Starter/paths/poison/register.gd")
const LIGHTNING_PATH = preload("res://mods-unpacked/Local-Starter/paths/lightning/register.gd")
const WATER_PATH = preload("res://mods-unpacked/Local-Starter/paths/water/register.gd")
const EARTH_PATH = preload("res://mods-unpacked/Local-Starter/paths/earth/register.gd")
const WOOD_PATH = preload("res://mods-unpacked/Local-Starter/paths/wood/register.gd")
const SHADOW_PATH = preload("res://mods-unpacked/Local-Starter/paths/shadow/register.gd")
const AUXILIARY_ORBITS = preload("res://mods-unpacked/Local-Starter/systems/auxiliary_gu_orbits.gd")
const CULTIVATION_RUNTIME = preload("res://mods-unpacked/Local-Starter/systems/cultivation/runtime.gd")
const DAO_TRAITS_RUNTIME = preload("res://mods-unpacked/Local-Starter/systems/dao_traits/runtime.gd")
const CULTIVATION_HUD = preload("res://mods-unpacked/Local-Starter/systems/cultivation/hud.gd")
const FANG_LOCALIZATION = preload("res://mods-unpacked/Local-Starter/systems/fang_yuan_localization.gd")
const FANG_RUN_SUMMARY = preload("res://mods-unpacked/Local-Starter/systems/fang_yuan_run_summary.gd")

const MOON_PATH = preload("res://mods-unpacked/Local-Starter/paths/moon/register.gd")
const METAL_PATH = preload("res://mods-unpacked/Local-Starter/paths/metal/register.gd")
const STRENGTH_PATH = preload("res://mods-unpacked/Local-Starter/paths/strength/register.gd")
const FLAME_PATH = preload("res://mods-unpacked/Local-Starter/paths/flame/register.gd")
const ICE_PATH = preload("res://mods-unpacked/Local-Starter/paths/ice/register.gd")
const BLOOD_PATH = preload("res://mods-unpacked/Local-Starter/paths/blood/register.gd")
const SOUL_PATH = preload("res://mods-unpacked/Local-Starter/paths/soul/register.gd")
const FOOD_PATH = preload("res://mods-unpacked/Local-Starter/paths/food/register.gd")

func _init() -> void:
	ModLoaderMod.install_script_extension("res://mods-unpacked/Local-Starter/extensions/killer_move_inventory.gd")
	ModLoaderMod.install_script_extension("res://mods-unpacked/Local-Starter/extensions/run_data.gd")

func _ready() -> void:
	FANG_LOCALIZATION.register()
	var item_set = ItemService.base_game_item_set
	var character = load(CHARACTER_PATH)
	if item_set == null or character == null:
		ModLoaderLog.error("Cannot load base item set or Fang Yuan", MOD_ID)
		return
	var registries = [SWORD_PATH, POISON_PATH, LIGHTNING_PATH, WATER_PATH, EARTH_PATH, MOON_PATH, STRENGTH_PATH, FLAME_PATH, ICE_PATH, BLOOD_PATH, SOUL_PATH, FOOD_PATH, WOOD_PATH, SHADOW_PATH, METAL_PATH]
	for registry in registries:
		registry.register_content(item_set)
	character._generate_hashes()
	if not item_set.characters.has(character):
		item_set.characters.append(character)
	if not ProgressData.characters_unlocked.has(character.my_id_hash):
		ProgressData.characters_unlocked.append(character.my_id_hash)
	ItemService.invalidate_weapons_cache()
	ItemService.invalidate_items_cache()
	ItemService.invalidate_characters_cache()
	ProgressData.add_unlocked_by_default()
	ItemService.init_unlocked_pool()

	var character_ready = ItemService.characters.has(character) and ProgressData.characters_unlocked.has(character.my_id_hash)
	var starting_weapon_ready = true
	for path in ["moon_blade", "white_boar", "ice_blade", "blood_moon", "thunder_shield"]:
		var starter = load(CONTENT_ROOT + "weapons/" + path + "_1.tres")
		if starter == null or not character.starting_weapons.has(starter):
			starting_weapon_ready = false
	var shop_tiers_ready = true
	for registry in registries:
		for family in registry.get_manifest().get("weapon_families", []):
			for path in family.get("paths", []):
				var weapon = load(path)
				if weapon == null or weapon.stats == null or weapon.scene == null:
					shop_tiers_ready = false
					continue
				if not ItemService._tiers_data[weapon.tier][ItemService.TierData.WEAPONS].has(weapon):
					shop_tiers_ready = false
				if weapon.weapon_id == "weapon_ri_moon_blade" and (weapon.stats.projectile_scene == null or weapon.stats.projectile_scene.resource_path != PROJECTILE_PATH):
					shop_tiers_ready = false
					ModLoaderLog.error("Moon Blade projectile is not bound: " + path, MOD_ID)
	var all_out = load(CONTENT_ROOT + "items/all_out_effort.tres")
	var soul = load(CONTENT_ROOT + "items/soul_beast_command.tres")
	var all_out_ready = all_out != null and ItemService._tiers_data[all_out.tier][ItemService.TierData.ITEMS].has(all_out)
	var soul_ready = soul != null and ItemService._tiers_data[soul.tier][ItemService.TierData.ITEMS].has(soul)
	if character_ready and starting_weapon_ready and shop_tiers_ready:
		ModLoaderLog.info("M1 registration ready: Fang Yuan, Moonlight Gu and White Boar Gu starting choices, four shop tiers", MOD_ID)
	else:
		ModLoaderLog.error("M1 registration incomplete: character=" + str(character_ready) + " starting_weapon=" + str(starting_weapon_ready) + " shop_tiers=" + str(shop_tiers_ready), MOD_ID)
	if shop_tiers_ready and all_out_ready:
		ModLoaderLog.info("M2 registration ready: White Boar Gu four tiers and legendary All-Out Effort Gu", MOD_ID)
	if starting_weapon_ready and shop_tiers_ready and soul_ready:
		ModLoaderLog.info("Five Gu registration ready: three four-tier starters, retired Myriad Self; Soul Beast Command item", MOD_ID)

	call_deferred("_repair_saved_run")
	add_child(FANG_CONTROLLER.new())
	add_child(KILLER_MOVES.new())
	add_child(AUXILIARY_ORBITS.new())
	add_child(CULTIVATION_RUNTIME.new())
	add_child(DAO_TRAITS_RUNTIME.new())
	add_child(CULTIVATION_HUD.new())
	add_child(FANG_RUN_SUMMARY.new())
	for registry in registries:
		var runtime = registry.create_runtime()
		if runtime != null:
			add_child(runtime)

func _repair_saved_run() -> void:
	SAVED_RUN_REPAIR.repair_saved_run()


func _exit_tree() -> void:
	if not is_instance_valid(ItemService) or ItemService.base_game_item_set == null:
		return
	for weapon in ItemService.base_game_item_set.weapons:
		if weapon.weapon_id.begins_with("weapon_ri_"):
			# The forward upgrade resource and its backlink form a reference cycle.
			weapon.previous_upgrade = null
