extends "res://items/global/item_data.gd"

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
	return "\n兽力成长：%d/%d（每满 %d 次击杀，近战伤害 +1）。" % [growth_kill_progress, growth_kill_threshold, growth_kill_threshold]


func serialize() -> Dictionary:
	var serialized = .serialize()
	serialized.growth_kill_progress = str(growth_kill_progress)
	return serialized


func deserialize_and_merge(serialized: Dictionary) -> void:
	.deserialize_and_merge(serialized)
	growth_kill_progress = max(0, int(serialized.get("growth_kill_progress", 0)))
