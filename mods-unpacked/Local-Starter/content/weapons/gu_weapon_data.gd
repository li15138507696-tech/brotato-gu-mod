extends "res://items/global/weapon_data.gd"

const GU_STATE = preload("res://mods-unpacked/Local-Starter/systems/gu_master/state.gd")
const CULTIVATION = preload("res://mods-unpacked/Local-Starter/systems/cultivation/state.gd")
const PATH_LABEL = preload("res://mods-unpacked/Local-Starter/systems/gu_master/equipment_path_label.gd")

export(String) var ability_text = ""


func get_effects_text(player_index: int, with_tracking_text: bool = true) -> String:
	var text = .get_effects_text(player_index, with_tracking_text)
	if ability_text != "":
		text += ("\n" if text != "" else "") + ability_text
	var path = GU_STATE.get_weapon_path(weapon_id)
	if path == "" and weapon_id == "weapon_ri_myriad_self":
		path = "strength"
	text = PATH_LABEL.prepend(path, text)
	if path == "" or _is_locked_in_codex():
		return text
	var gu_rank = CULTIVATION.get_weapon_gu_rank(self, player_index)
	var cooldown_val = float(stats.cooldown) if is_instance_valid(stats) else 60.0
	var base_cost = CULTIVATION.compute_weapon_base_cost(gu_rank, cooldown_val)
	var base_str = "%.0f" % base_cost if base_cost >= 10.0 else "%.1f" % base_cost
	var rank_name = CULTIVATION.ZHUAN_NAMES[gu_rank]
	if player_index != RunData.DUMMY_PLAYER_INDEX and GU_STATE.is_gu_master(player_index):
		var cult = GU_STATE.get_status_snapshot(player_index).get("cultivation", {})
		if cult.get("awakened", false) and not cult.get("legacy", false):
			var actual = CULTIVATION.compute_weapon_essence_cost(cult, gu_rank, cooldown_val, path)
			var actual_str = "%.0f" % actual if actual >= 10.0 else "%.1f" % actual
			var warn = " [color=#FCA5A5]跨转重耗[/color]" if gu_rank > int(cult.get("zhuanshu", 1)) else ""
			return text + ("\n[color=#6EE7B7]催动耗元：%s 真元/次（%s · 基准 %s）[/color]" % [actual_str, rank_name, base_str]) + warn
	return text + ("\n[color=#8BCBB0]催动耗元：基准 %s 真元/次（%s蛊）[/color]" % [base_str, rank_name])


func deserialize_and_merge(serialized: Dictionary) -> void:
	# Deep copies made by older refinement code lost external resource paths.
	# Repair the serialized references before the base game tries to load them.
	var repaired = serialized
	if stats != null and serialized.get("stats") is Dictionary:
		var defaults = stats.serialize()
		for field in ["projectile_scene", "custom_on_cooldown_sprite"]:
			if serialized.stats.has(field) and str(serialized.stats[field]) == "":
				if repaired == serialized:
					repaired = serialized.duplicate(true)
				var path = str(defaults.get(field, ""))
				if path != "":
					repaired.stats[field] = path
				else:
					repaired.stats.erase(field)
	# A deep-copied explosion resource can likewise lose its scene path.
	# Restore only the missing path on this weapon's own explosion effect.
	if str(serialized.get("weapon_id", "")) == "weapon_ri_thunder_burst":
		for index in range(serialized.get("effects", []).size()):
			var effect = serialized.effects[index]
			if effect is Dictionary and effect.get("effect_id", "") == "weapon_exploding" and str(effect.get("explosion_scene", "")) == "":
				if repaired == serialized:
					repaired = serialized.duplicate(true)
				repaired.effects[index].explosion_scene = "res://mods-unpacked/Local-Starter/scenes/thunder_burst_explosion.tscn"
	.deserialize_and_merge(repaired)
