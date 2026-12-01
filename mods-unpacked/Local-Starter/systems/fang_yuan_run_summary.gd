extends Node

const GU_STATE = preload("res://mods-unpacked/Local-Starter/systems/gu_master/state.gd")
const CHOICE_UI = preload("res://mods-unpacked/Local-Starter/systems/fang_yuan_choice_ui.gd")
const CHARACTER_DATA = preload("res://mods-unpacked/Local-Starter/content/characters/fang_yuan_character_data.gd")
const KILLER_LEVELS = ["Ⅰ", "Ⅱ", "Ⅲ", "Ⅳ"]
var _scene: Node
var _button: Button
var _dialog: Node


func _process(_delta: float) -> void:
	var scene = get_tree().current_scene
	if scene == _scene:
		return
	_scene = scene
	_button = null
	_dialog = null
	if scene is BaseEndRun:
		call_deferred("_attach", scene)


func _attach(scene: Node) -> void:
	if not is_instance_valid(scene) or scene != get_tree().current_scene:
		return
	var has_fang_yuan = false
	for index in range(RunData.players_data.size()):
		if GU_STATE.is_gu_master(index):
			has_fang_yuan = true
	if not has_fang_yuan:
		return
	var exit_button = scene.get_node_or_null("%ExitButton")
	if not is_instance_valid(exit_button) or exit_button.get_parent().has_node("FangYuanSummaryButton"):
		return
	_button = Button.new()
	_button.name = "FangYuanSummaryButton"
	_button.text = "Fang Yuan Summary" if _english() else "方源修行结算"
	var font = scene.get_font("font").duplicate()
	font.size = 26
	font.outline_size = 0
	_button.add_font_override("font", font)
	_button.add_color_override("font_color", Color(0.94, 0.84, 0.61))
	_button.rect_min_size = Vector2(240, 64)
	var normal = StyleBoxFlat.new()
	normal.bg_color = Color(0.055, 0.09, 0.078)
	normal.border_color = Color(0.65, 0.53, 0.30)
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(5)
	_button.add_stylebox_override("normal", normal)
	var hover = normal.duplicate()
	hover.bg_color = Color(0.12, 0.18, 0.13)
	hover.border_color = Color(0.92, 0.79, 0.47)
	for style in ["hover", "focus", "pressed"]:
		_button.add_stylebox_override(style, hover)
	_button.connect("pressed", self, "_open_summary")
	exit_button.get_parent().add_child(_button)
	# Do not move the original end-screen focus when the new button appears.


func _english() -> bool:
	return str(ProgressData.settings.get("language", "zh")).begins_with("en")


func build_summary() -> String:
	var english = _english()
	var sections = []
	for player_index in range(RunData.players_data.size()):
		var state = GU_STATE.get_status_snapshot(player_index)
		if state.empty():
			continue
		var lines = [
			(TranslationServer.translate("玩家 %d") % (player_index + 1)) + " · " + TranslationServer.translate("古月方源"),
			TranslationServer.translate("通关" if RunData.run_won else "本局结束"),
			TranslationServer.translate("结束波次 %d") % RunData.current_wave]
		lines.append_array(CHARACTER_DATA.cultivation_lines(state.cultivation))
		lines.append_array(CHARACTER_DATA.proficiency_lines(state.cultivation))
		lines.append_array(CHARACTER_DATA.refinement_lines(state.cultivation))
		if state.cultivation.awakened and not state.cultivation.legacy:
			lines.append(TranslationServer.translate("本局五转升炼蛊虫 %d") % CHARACTER_DATA.rank5_refinement_count(player_index))
		lines.append("")
		lines.append(TranslationServer.translate("本局杀招"))
		lines.append_array(_killer_move_summary(player_index, english))
		lines.append("")
		lines.append_array(CHARACTER_DATA.dao_lines(state, true, player_index))
		sections.append(PoolStringArray(lines).join("\n"))
	return PoolStringArray(sections).join("\n\n")


func _killer_move_summary(player_index: int, english: bool) -> Array:
	var lines = []
	var manager = get_parent().get_node_or_null("KillerMoveSystem")
	if not is_instance_valid(manager):
		return ["Killer move data unavailable" if english else "杀招记录暂不可用"]
	var saved = RunData.get_player_effects(player_index).get(Keys.generate_hash(manager.STATE_KEY), [])
	if saved is Array:
		var bag = manager.checker.inventory(player_index)
		var shown = []
		for row in saved:
			if not row is Dictionary:
				continue
			var saved_id = manager._value(row, "id", "")
			var id = str(saved_id)
			if typeof(saved_id) == TYPE_INT:
				for recipe_id in manager.database.recipes:
					if Keys.generate_hash(recipe_id) == saved_id:
						id = recipe_id
						break
			if not manager.database.recipes.has(id) or shown.has(id):
				continue
			shown.append(id)
			var recipe = manager.database.recipes[id]
			var level = int(clamp(manager._value(row, "level", 1), 1, 4))
			var sealed = not manager.checker.match_recipe(recipe, bag).complete
			var line = str(recipe.killer_move_name) + "  " + KILLER_LEVELS[level - 1]
			if sealed:
				line += " · " + ("Sealed" if english else "已封印")
			lines.append(line)
	if lines.empty():
		lines.append("No killer moves unlocked this run" if english else "本局尚未解锁杀招")
	return lines


func _open_summary() -> void:
	if not is_instance_valid(_scene) or _scene != get_tree().current_scene or not _scene is BaseEndRun or is_instance_valid(_dialog):
		return
	TranslationServer.set_locale(str(ProgressData.settings.get("language", "zh")))
	var english = _english()
	var text = build_summary()
	if text == "":
		return
	_dialog = CHOICE_UI.new()
	_dialog.configure("Fang Yuan · Run Summary" if english else "方源 · 修行结算", text, [{"id": "close", "title": "Return to results" if english else "返回结算", "description": "Review equipment or start a new run." if english else "查看原版战利品，或开始新的修行。", "pinned": true}], false)
	_dialog.connect("choice_selected", self, "_on_summary_closed")
	_scene.add_child(_dialog)


func _on_summary_closed(_choice_id: String) -> void:
	_dialog = null
