extends Reference


static func hit_enemy(enemy: Unit, damage: int, source_weapon: Node, player_index: int) -> int:
	if not is_instance_valid(enemy) or enemy.dead or enemy._pending_die:
		return 0
	if enemy is Enemy and enemy._is_charmed:
		return 0
	var hitbox = source_weapon._hitbox if is_instance_valid(source_weapon) else null
	var args = TakeDamageArgs.new(player_index, hitbox)
	args.from = source_weapon if is_instance_valid(source_weapon) else null
	var taken = enemy.take_damage(max(1, damage), args)
	if taken[1] <= 0:
		return 0
	if is_instance_valid(source_weapon):
		source_weapon.on_weapon_hit_something(enemy, taken[1], null)
		if enemy._pending_die and not hitbox.is_connected("killed_something", source_weapon, "on_killed_something"):
			source_weapon.on_killed_something(enemy, hitbox)
	return taken[1]
