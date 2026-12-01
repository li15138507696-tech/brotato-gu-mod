extends Reference

const FANG_STATE = preload("res://mods-unpacked/Local-Starter/systems/fang_yuan_state.gd")

# Native burning uses half-second ticks by default, and its own stacking rules.
static func apply(target, player: Node, player_index: int, hit_damage: int) -> void:
	if not is_instance_valid(target) or not target is Enemy or target.dead or target._pending_die or target._is_charmed:
		return
	if not is_instance_valid(player) or RunData.get_player_effect(Keys.can_burn_enemies_hash, player_index) <= 0:
		return
	var oil = RunData.get_nb_item(Keys.generate_hash("item_ri_fuel_oil_gu"), player_index)
	var claw = RunData.get_nb_item(Keys.generate_hash("item_ri_fire_claw_gu"), player_index)
	var data = BurningData.new()
	data.chance = 1.0
	data.damage = max(1, int(round(hit_damage * 0.25))) + oil * 2 + claw
	data.duration = 4
	if FANG_STATE.get_marks(player_index, "flame") >= 25:
		data.damage = int(max(1, round(data.damage * 1.25)))
		data.duration = 5
	data.from = player
	target.apply_burning(data)
