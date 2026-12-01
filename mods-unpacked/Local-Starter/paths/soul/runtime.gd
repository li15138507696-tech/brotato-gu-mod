extends Node

const MOD_ID = "Local-Starter"
const SOUL_ITEM_ID = "item_ri_soul_beast_command_gu_proto"
const CHARM_BEHAVIOR_SCENE = preload("res://effect_behaviors/enemies/charm_enemy_effect_behavior.tscn")
const SOUL_VFX = preload("res://mods-unpacked/Local-Starter/scenes/soul_vfx.gd")
const FANG_STATE = preload("res://mods-unpacked/Local-Starter/systems/gu_master/state.gd")
const GU_COMBAT = preload("res://mods-unpacked/Local-Starter/scenes/gu_combat.gd")
var _soul_conversions_logged = 0

var _growth_spawner: Node
var _poll = 0.0

func _process(delta: float) -> void:
	_poll -= delta
	if _poll > 0.0:
		return
	_poll = 0.25
	var scene = get_tree().current_scene
	if not scene is Main:
		return
	var spawner = scene._entity_spawner
	if not is_instance_valid(spawner) or _growth_spawner == spawner:
		return
	_growth_spawner = spawner
	spawner.connect("enemy_spawned", self, "_on_gu_enemy_spawned")
	spawner.connect("enemy_respawned", self, "_on_gu_enemy_spawned")
	for enemy in spawner.get_all_enemies(false):
		_on_gu_enemy_spawned(enemy)

func _on_gu_enemy_spawned(enemy: Enemy) -> void:
	if is_instance_valid(enemy) and not enemy.is_connected("died", self, "_on_gu_enemy_died"):
		enemy.connect("died", self, "_on_gu_enemy_died")

func _on_gu_enemy_died(enemy: Enemy, args: Entity.DieArgs) -> void:
	if args.cleaning_up or not args.enemy_killed_by_player:
		return
	var player_index = args.killed_by_player_index
	if player_index < 0 or player_index >= RunData.players_data.size():
		return
	if RunData.get_nb_item(Keys.generate_hash(SOUL_ITEM_ID), player_index) > 0:
		_spawn_charmed_soul(enemy, player_index)

func _spawn_charmed_soul(enemy: Enemy, player_index: int) -> void:
	if enemy is Boss or enemy.is_loot or not enemy.can_be_charmed or enemy._is_charmed:
		return
	var scene_path = enemy.filename
	if scene_path == "":
		ModLoaderLog.error("Killed enemy has no scene path for soul conversion: " + enemy.enemy_id, MOD_ID)
		return
	var enemy_scene = load(scene_path)
	if enemy_scene == null or not is_instance_valid(_growth_spawner):
		ModLoaderLog.error("Cannot load enemy soul scene: " + scene_path, MOD_ID)
		return
	var args = EntitySpawner.SpawnEntityArgs.new(enemy.global_position, EntityType.ENEMY)
	var ally = _growth_spawner.spawn_entity(enemy_scene, args, null, null, player_index)
	if not is_instance_valid(ally):
		return
	var behavior = null
	if not ally._is_charmed:
		behavior = CHARM_BEHAVIOR_SCENE.instance().init(ally)
		ally.effect_behaviors.add_child(behavior)
		ally.set_charmed(player_index)
	if not ally._is_charmed:
		ModLoaderLog.error("Soul conversion did not charm: " + enemy.enemy_id, MOD_ID)
		return
	if not is_instance_valid(behavior):
		for candidate in ally.effect_behaviors.get_children():
			if candidate is CharmEnemyEffectBehavior and candidate.charmed:
				behavior = candidate
				break
	ally.reset_health_stat(-60)
	ally.max_stats.health = max(1, ally.max_stats.health)
	ally.current_stats.health = ally.max_stats.health
	var soul_marks = FANG_STATE.get_marks(player_index, "soul")
	if soul_marks >= 25:
		var charm_bonus = int(behavior.damage_increase) if is_instance_valid(behavior) else 50
		ally.reset_damage_stat(int(round((1.0 + charm_bonus / 100.0) * 1.1 * 100.0 - 100.0)))
	if soul_marks >= 50 and is_instance_valid(behavior):
		behavior._charm_timer.start(Utils.CHARM_DURATION * 1.2)
	if soul_marks >= 75:
		for attack_behavior in ally._all_attack_behaviors:
			if attack_behavior is ShootingAttackBehavior or attack_behavior is ChargingAttackBehavior or attack_behavior is SpawningAttackBehavior:
				attack_behavior.cooldown /= 1.15
	if soul_marks >= 100 and not ally.is_connected("died", self, "_on_soul_ally_died"):
		ally.connect("died", self, "_on_soul_ally_died", [player_index])
	if _soul_conversions_logged < 3:
		_soul_conversions_logged += 1
		ModLoaderLog.info("Soul converted enemy " + enemy.enemy_id + " for player " + str(player_index), MOD_ID)
	SOUL_VFX.spawn_conversion(ally, SOUL_VFX.caster_position(_growth_spawner.get_parent() if is_instance_valid(_growth_spawner) else null, ally, player_index))


func _on_soul_ally_died(ally: Enemy, args: Entity.DieArgs, player_index: int) -> void:
	if args.cleaning_up or not is_instance_valid(_growth_spawner) or not is_instance_valid(ally):
		return
	SOUL_VFX.spawn_detonation(_growth_spawner.get_parent(), ally.global_position, 100.0)
	var blast_damage = max(1, int(round(ally.max_stats.damage * 1.5)))
	blast_damage = FANG_STATE.scale_damage(blast_damage, player_index, "soul")
	for target in _growth_spawner.get_all_enemies(false):
		if target == ally or not is_instance_valid(target) or target.dead or target._pending_die or target._is_charmed:
			continue
		if target.global_position.distance_squared_to(ally.global_position) <= 100.0 * 100.0:
			GU_COMBAT.hit_enemy(target, blast_damage, null, player_index)
