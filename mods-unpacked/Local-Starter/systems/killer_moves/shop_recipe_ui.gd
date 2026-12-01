extends Node

const DIALOG = preload("res://mods-unpacked/Local-Starter/systems/killer_moves/details_dialog.gd")
var manager: Node
var button: Button
var dialog: Node

func _ready() -> void:
	name = "KillerRecipeShopEntry"
	var shop = get_parent()
	var header = shop.get_node_or_null("Content/MarginContainer/HBoxContainer/VBoxContainer/HBoxContainer")
	if header == null:
		return
	button = Button.new()
	button.name = "KillerRecipeButton"
	button.text = "杀招配方"
	button.hint_tooltip = "查看已持有和缺少的杀招蛊虫"
	button.rect_min_size = Vector2(160, 58)
	button.focus_mode = Control.FOCUS_ALL
	header.add_child(button)
	button.connect("pressed", self, "_open")

func build_text(index: int) -> String:
	if index < 0 or index >= RunData.players_data.size():
		return "当前没有可查看的玩家。"
	manager.recheck(index)
	var bag = manager.checker.inventory(index)
	var lines = []
	for id in manager.database.recipes:
		var recipe = manager.database.recipes[id]
		var state = manager.get_move(index, id)
		var combo = manager.checker.match_recipe(recipe, bag)
		var status = "未解锁"
		if not state.empty():
			status = "已封印 · 补齐后恢复" if state.sealed else "已解锁"
		elif combo.complete:
			status = "组合齐备 · 等待解锁条件"
		lines.append(recipe.killer_move_name + "  ·  " + status)
		for gu in recipe.required_gu:
			var count = int(bag.get(gu.gu_id, 0))
			var needed = int(gu.count)
			var missing = max(0, needed - count)
			var suffix = "已齐" if missing == 0 else "还缺 " + str(missing)
			lines.append("  " + str(gu.get("gu_name", gu.gu_id)) + "：持有 " + str(count) + "/" + str(needed) + " · " + suffix)
		for gu in recipe.optional_gu:
			var count = int(bag.get(gu.gu_id, 0))
			lines.append("  可选 " + str(gu.get("gu_name", gu.gu_id)) + "：持有 " + str(count) + "/" + str(gu.count))
		lines.append("")
	lines.append("集齐必需蛊虫后自动解锁；缺少必需蛊虫时暂时封印。")
	return PoolStringArray(lines).join("\n")

func _open() -> void:
	if get_tree().paused or is_instance_valid(dialog):
		return
	dialog = DIALOG.new()
	dialog.configure("杀招配方", build_text(0), [{"id":"close", "title":"返回商店", "description":"继续购买蛊虫", "pinned":true}], true)
	dialog.connect("choice_selected", self, "_closed")
	add_child(dialog)

func _closed(_id: String) -> void:
	dialog = null

func _exit_tree() -> void:
	if is_instance_valid(button):
		button.queue_free()
