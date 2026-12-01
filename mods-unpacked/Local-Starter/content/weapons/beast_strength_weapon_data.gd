extends "res://mods-unpacked/Local-Starter/content/weapons/gu_weapon_data.gd"

export(int) var growth_kill_threshold = 20
export(int) var growth_kill_progress = 0


func record_beast_strength_kill(player_index: int) -> bool:
	if growth_kill_threshold <= 0:
		return false
	growth_kill_progress += 1
	if growth_kill_progress < growth_kill_threshold:
		return false
	growth_kill_progress -= growth_kill_threshold
	RunData.add_stat(Keys.stat_melee_damage_hash, 1, player_index)
	return true


func _get_tracking_text(player_index: int) -> String:
	var text = ._get_tracking_text(player_index)
	return text + "\n每击杀 %d 个敌人，永久获得 +1 近战伤害（当前 %d/%d）。" % [growth_kill_threshold, growth_kill_progress, growth_kill_threshold]


func serialize() -> Dictionary:
	var serialized = .serialize()
	serialized.growth_kill_progress = str(growth_kill_progress)
	return serialized


func deserialize_and_merge(serialized: Dictionary) -> void:
	.deserialize_and_merge(serialized)
	growth_kill_progress = max(0, int(serialized.get("growth_kill_progress", 0)))
