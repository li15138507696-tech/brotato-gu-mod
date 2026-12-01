extends Reference

const FANG_STATE = preload("res://mods-unpacked/Local-Starter/systems/fang_yuan_state.gd")


static func apply(enemy, player_index: int = -1) -> void:
	if not is_instance_valid(enemy) or not enemy is Enemy or enemy.is_queued_for_deletion() or not enemy.is_inside_tree():
		return
	if enemy.dead or enemy._pending_die or enemy._is_charmed or enemy._prevent_targeting:
		return
	if enemy.filename.to_lower().find("tree") >= 0 or (enemy.stats != null and enemy.stats.resource_path.to_lower().find("tree") >= 0):
		return
	var slow_ratio = 0.30 if player_index >= 0 and FANG_STATE.get_marks(player_index, "water") >= 25 else 0.2
	var amount = int(enemy.current_stats.speed * slow_ratio)
	if amount > 0:
		enemy.add_decaying_speed(-amount, true, 2.0)
