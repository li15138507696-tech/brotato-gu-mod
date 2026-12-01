extends Reference

func inventory(player_index: int) -> Dictionary:
	var result = {}
	var player = RunData.players_data[player_index]
	for weapon in player.weapons:
		_add(result, weapon.weapon_id)
	for item in player.items:
		_add(result, item.my_id)
	return result

func _add(bag: Dictionary, id: String) -> void:
	bag[id] = int(bag.get(id, 0)) + 1

func match_recipe(recipe: Dictionary, bag: Dictionary) -> Dictionary:
	var result = {"complete": true, "present": 0, "total": 0, "missing_core": [], "missing_aux": [], "aux": []}
	for gu in recipe.required_gu:
		result.total += int(gu.count)
		result.present += min(int(gu.count), int(bag.get(gu.gu_id, 0)))
		if int(bag.get(gu.gu_id, 0)) < int(gu.count):
			result.complete = false
			result.missing_core.append(gu.gu_id)
	for gu in recipe.optional_gu:
		if int(bag.get(gu.gu_id, 0)) >= int(gu.count):
			result.aux.append(gu.effect_id)
		else:
			result.missing_aux.append(gu.gu_id)
	return result
