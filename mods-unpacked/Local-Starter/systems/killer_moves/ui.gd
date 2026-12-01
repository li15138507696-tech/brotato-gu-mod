extends CanvasLayer

const BASE_THEME = preload("res://resources/themes/base_theme.tres")
const DETAILS_DIALOG = preload("res://mods-unpacked/Local-Starter/systems/killer_moves/details_dialog.gd")
const HUD_POSITION = preload("res://mods-unpacked/Local-Starter/systems/killer_moves/hud_position.gd")
const RANKS = ["Ⅰ", "Ⅱ", "Ⅲ", "Ⅳ"]
const PATH_NAMES = {"strength": "力道", "sword": "剑道", "flame": "炎道", "ice": "冰道", "lightning": "雷道", "poison": "毒道", "soul": "魂道", "formation": "阵道"}
var manager: Node
var _list: VBoxContainer
var _notice: Label
var _rows = {}
var _refresh = 0.0
var _notice_time = 0.0
var _notices = []
var _detail_dialog: Node
var _panel: PanelContainer
var _drag_handle: Label
var _position_reset: Button
var _position_lock: Button
var _position_preference = {"custom": false, "anchor": Vector2.ZERO, "locked": false}
var _dragging = false
var _drag_offset = Vector2.ZERO
var _swallow_cancel_release = false

func _ready() -> void:
	layer = 65
	pause_mode = Node.PAUSE_MODE_PROCESS
	var panel = PanelContainer.new()
	_panel = panel
	panel.visible = false
	panel.name = "IndependentKillerMoveBar"
	panel.rect_position = Vector2(16, 240)
	panel.rect_min_size = Vector2(390, 170)
	var theme = BASE_THEME.duplicate()
	var font = BASE_THEME.default_font.duplicate()
	font.size = 24
	font.outline_size = 0
	theme.default_font = font
	theme.set_font("font", "Label", font)
	panel.theme = theme
	panel.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(panel)
	var column = VBoxContainer.new()
	panel.add_child(column)
	var header = HBoxContainer.new()
	column.add_child(header)
	_drag_handle = Label.new()
	_drag_handle.text = "独立杀招 · 拖动"
	_drag_handle.clip_text = true
	_drag_handle.rect_min_size.x = 150
	_drag_handle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_drag_handle.mouse_filter = Control.MOUSE_FILTER_STOP
	_drag_handle.mouse_default_cursor_shape = Control.CURSOR_MOVE
	_drag_handle.hint_tooltip = "按住标题拖动位置，松手自动保存；Esc取消拖动。"
	_drag_handle.connect("gui_input", self, "_on_drag_input")
	header.add_child(_drag_handle)
	_position_lock = Button.new()
	_position_lock.text = "锁定"
	_position_lock.toggle_mode = true
	_position_lock.focus_mode = Control.FOCUS_NONE
	_position_lock.hint_tooltip = "锁定当前位置，避免误拖动；再次点击解锁。"
	_position_lock.connect("toggled", self, "_set_position_locked")
	header.add_child(_position_lock)
	_position_reset = Button.new()
	_position_reset.text = "复位"
	_position_reset.focus_mode = Control.FOCUS_NONE
	_position_reset.hint_tooltip = "恢复杀招栏的默认位置"
	_position_reset.connect("pressed", self, "_reset_position")
	header.add_child(_position_reset)
	var scroll = ScrollContainer.new()
	scroll.rect_min_size = Vector2(390, 150)
	scroll.scroll_horizontal_enabled = false
	column.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)
	_notice = Label.new()
	_notice.autowrap = true
	_notice.rect_min_size = Vector2(370, 30)
	column.add_child(_notice)
	_position_preference = HUD_POSITION.load_preference()
	_update_lock_controls()
	panel.connect("resized", self, "_apply_position")
	get_viewport().connect("size_changed", self, "_apply_position")
	call_deferred("_apply_position")

func _viewport_size() -> Vector2:
	return get_viewport().get_visible_rect().size

func _apply_position() -> void:
	if is_instance_valid(_panel) and not _dragging:
		_panel.rect_position = HUD_POSITION.resolve(_position_preference, _viewport_size(), _panel.rect_size)

func _begin_drag(pointer: Vector2) -> void:
	if _position_preference.get("locked", false) or is_instance_valid(_detail_dialog):
		return
	_drag_offset = pointer - _panel.rect_position
	_dragging = true

func _move_drag(pointer: Vector2) -> void:
	if _dragging:
		_panel.rect_position = HUD_POSITION.constrain(pointer - _drag_offset, _viewport_size(), _panel.rect_size)

func _end_drag(pointer: Vector2) -> void:
	if not _dragging:
		return
	_move_drag(pointer)
	_dragging = false
	_position_preference = {"custom": true, "anchor": HUD_POSITION.anchor_for(_panel.rect_position, _viewport_size(), _panel.rect_size), "locked": false}
	_save_position()

func _save_position() -> void:
	if HUD_POSITION.save_preference(_position_preference) != OK:
		ModLoaderLog.warning("Could not save killer move HUD position", "Local-Starter")

func _reset_position() -> void:
	if _position_preference.get("locked", false):
		return
	_dragging = false
	_position_preference = {"custom": false, "anchor": Vector2.ZERO, "locked": false}
	_apply_position()
	_save_position()

func _set_position_locked(locked: bool) -> void:
	if _dragging:
		_position_preference.custom = true
		_position_preference.anchor = HUD_POSITION.anchor_for(_panel.rect_position, _viewport_size(), _panel.rect_size)
		_dragging = false
	_position_preference["locked"] = locked
	_update_lock_controls()
	_save_position()

func _update_lock_controls() -> void:
	var locked = bool(_position_preference.get("locked", false))
	_position_lock.set_pressed_no_signal(locked)
	_position_lock.text = "解锁" if locked else "锁定"
	_position_reset.disabled = locked
	_drag_handle.text = "杀招栏 · 锁定" if locked else "杀招栏 · 拖动"
	_drag_handle.mouse_default_cursor_shape = Control.CURSOR_ARROW if locked else Control.CURSOR_MOVE
	_drag_handle.hint_tooltip = "位置已锁定，点击解锁后可移动。" if locked else "按住标题拖动位置，松手自动保存；Esc取消拖动。"

func _on_drag_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == BUTTON_LEFT and event.pressed:
		_begin_drag(event.global_position)
		get_viewport().set_input_as_handled()
	elif _dragging and event is InputEventMouseMotion:
		_move_drag(event.global_position)
		get_viewport().set_input_as_handled()
	elif _dragging and event is InputEventMouseButton and event.button_index == BUTTON_LEFT and not event.pressed:
		_end_drag(event.global_position)
		get_viewport().set_input_as_handled()

func _input(event: InputEvent) -> void:
	if _swallow_cancel_release and event.is_action_released("ui_cancel"):
		_swallow_cancel_release = false
		var scene = get_tree().current_scene
		if scene is Main:
			scene._skip_pause_check = true
		get_viewport().set_input_as_handled()
		return
	if not _dragging:
		return
	if event.is_action_pressed("ui_cancel"):
		_dragging = false
		_swallow_cancel_release = true
		_apply_position()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion:
		# _input retains physical global_position during viewport scaling.
		# GUI callbacks rewrite it, so use viewport-local position here.
		_move_drag(event.position)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index == BUTTON_LEFT and not event.pressed:
		_end_drag(event.position)
		get_viewport().set_input_as_handled()

func notify_unlock(title: String) -> void:
	_enqueue_notice("杀招解锁：" + title)

func notify_upgrade(title: String, previous: int, current: int) -> void:
	_enqueue_notice("杀招突破：" + title + " " + RANKS[previous - 1] + " → " + RANKS[current - 1])

func _enqueue_notice(text: String) -> void:
	_notices.append(text)
	if _notice_time <= 0.0:
		_next_notice()

func _next_notice() -> void:
	if is_instance_valid(_notice) and not _notices.empty():
		_notice.text = _notices.pop_front()
		_notice.modulate.a = 1.0
		_notice_time = 4.0

func _process(delta: float) -> void:
	if get_tree().paused:
		delta = 0.0
	_notice_time = max(0.0, _notice_time - delta)
	if _notice_time < 1.0:
		_notice.modulate.a = _notice_time
	if _notice_time <= 0.0:
		_next_notice()
	_refresh -= delta
	if _refresh > 0.0:
		return
	_refresh = 0.1
	var visible_tokens = {}
	for index in manager.combinations:
		for id in manager.database.recipes:
			var recipe = manager.database.recipes[id]
			var token = str(index) + ":" + id
			var active_state = manager.get_move(index, id)
			if active_state.empty() or active_state.sealed:
				if _rows.has(token):
					_rows[token].button.visible = false
				continue
			visible_tokens[token] = true
			if not _rows.has(token):
				var button = Button.new()
				button.rect_min_size = Vector2(390, 118)
				button.hint_tooltip = "点击查看参数、蛊虫配方和成长条件"
				button.connect("pressed", self, "_open_details", [index, id])
				_list.add_child(button)
				var box = VBoxContainer.new()
				box.mouse_filter = Control.MOUSE_FILTER_IGNORE
				button.add_child(box)
				box.set_anchors_and_margins_preset(Control.PRESET_WIDE)
				box.margin_left = 8
				box.margin_right = -8
				box.margin_top = 8
				box.margin_bottom = -8
				var row = HBoxContainer.new()
				row.mouse_filter = Control.MOUSE_FILTER_IGNORE
				box.add_child(row)
				var icon = TextureRect.new()
				icon.rect_min_size = Vector2(28, 28)
				icon.expand = true
				icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
				icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				if str(recipe.get("icon", "")) != "":
					icon.texture = load(recipe.icon)
				row.add_child(icon)
				var mask = ColorRect.new()
				mask.color = Color(0.0, 0.0, 0.0, 0.65)
				mask.mouse_filter = Control.MOUSE_FILTER_IGNORE
				icon.add_child(mask)
				var label = Label.new()
				label.autowrap = true
				label.rect_min_size = Vector2(330, 54)
				label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				row.add_child(label)
				var progress = ProgressBar.new()
				progress.rect_min_size = Vector2(370, 9)
				progress.percent_visible = false
				progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
				box.add_child(progress)
				_rows[token] = {"button": button, "box": box, "label": label, "progress": progress, "icon": icon, "mask": mask}
			var widgets = _rows[token]
			widgets.button.visible = true
			var state = manager.get_move(index, id)
			var combo = manager.combinations[index].get(id, {})
			var status = "未解锁"
			var remaining = 0.0
			var level = 1
			if not state.empty():
				remaining = float(state.remaining)
				level = state.level
				status = "封印" if state.sealed else ("就绪" if remaining <= 0.0 else "%.1f秒" % remaining)
			var growth = manager.get_growth_progress(index, id)
			var growth_text = ""
			if growth.get("max_level", false):
				growth_text = " · 已满级"
			elif int(growth.get("threshold", 0)) > 0:
				growth_text = " · " + str(PATH_NAMES.get(growth.path, growth.path)) + " %s/%s" % [growth.marks, growth.threshold]
			widgets.label.text = recipe.killer_move_name + " " + RANKS[level - 1] + " · " + status + "\n组件 %s/%s" % [combo.get("present", 0), combo.get("total", 0)] + growth_text + "\n点击查看成长详情"
			widgets.progress.value = 100.0 * (1.0 - remaining / max(0.01, float(recipe.cooldown)))
			widgets.mask.rect_size = Vector2(28, 28 * clamp(remaining / max(0.01, float(recipe.cooldown)), 0.0, 1.0))
			widgets.icon.modulate = Color(0.4, 0.4, 0.4) if state.empty() or state.sealed else Color.white
			var names = {}
			var required_names = []
			for gu in recipe.required_gu + recipe.optional_gu:
				names[gu.gu_id] = gu.get("gu_name", gu.gu_id)
			for gu in recipe.required_gu:
				required_names.append(str(names[gu.gu_id]))
			var missing_core = []
			for id_missing in combo.get("missing_core", []):
				missing_core.append(str(names.get(id_missing, id_missing)))
			var missing_aux = []
			for id_missing in combo.get("missing_aux", []):
				missing_aux.append(str(names.get(id_missing, id_missing)))
			widgets.box.hint_tooltip = str(recipe.get("description", "")) + "\n必需组件：" + PoolStringArray(required_names).join("、") + "\n缺少必需组件：" + PoolStringArray(missing_core).join("、") + "\n缺少可选辅助：" + PoolStringArray(missing_aux).join("、")
	for token in _rows:
		if not visible_tokens.has(token):
			_rows[token].button.visible = false
	_panel.visible = not visible_tokens.empty()
	if not _panel.visible:
		_dragging = false

func _open_details(index: int, id: String) -> void:
	if is_instance_valid(_detail_dialog) or get_tree().paused:
		return
	var data = manager.get_move_details(index, id)
	if data.empty():
		return
	TranslationServer.set_locale(str(ProgressData.settings.get("language", "zh")))
	_detail_dialog = DETAILS_DIALOG.new()
	_detail_dialog.configure(data.name + " · 成长详情", build_details_text(data), [{"id": "close", "title": "返回战斗", "description": "关闭详情后恢复战斗 · 也可按 Esc", "pinned": true}], true)
	_detail_dialog.connect("choice_selected", self, "_on_details_closed")
	add_child(_detail_dialog)

func build_details_text(data: Dictionary) -> String:
	var p = data.parameters
	var growth = data.growth
	var status = "未解锁 · 以下为Ⅰ级预览"
	if data.unlocked:
		status = "已封印 · 补齐必需组件后恢复" if data.sealed else "已解锁 · 自动发动"
	var lines = ["当前等级：" + RANKS[data.level - 1] + "  |  " + status, ""]
	if data.recipe.has("melee_damage_bonus"):
		lines.append("近战伤害 +%.0f%%  |  近战攻击频率 +%.0f%%" % [100.0 * float(data.recipe.melee_damage_bonus) * p.modifiers.damage, 100.0 * float(data.recipe.melee_speed_bonus)])
		lines.append("变身持续 %.2f 秒" % p.duration)
	else:
		lines.append("单次面板伤害：" + str(p.damage) + "（敌方护甲等会影响最终伤害）")
		lines.append("伤害范围：半径 %.0f  |  持续 %.2f 秒" % [p.radius, p.duration])
	lines.append("发动冷却：%.2f 秒  |  当前剩余 %.2f 秒" % [p.cooldown, data.remaining])
	var essence_cost = float(data.get("essence_cost", 0.0))
	lines.append(tr("催动耗元：%.0f 真元") % essence_cost if essence_cost > 0.0 else tr("催动耗元：0 真元（未开窍或非方源）"))
	lines.insert(1, "参数按当前属性计算，已生成的杀招保留发动时数值。")
	if p.hit_interval > 0:
		lines.append("命中间隔：%.2f 秒  |  每秒约 %.2f 次" % [p.hit_interval, 1.0 / p.hit_interval])
	lines.append("")
	if growth.max_level:
		lines.append("已达Ⅳ级 · 不再需要升阶道痕")
	elif growth.threshold > 0:
		var path_name = str(PATH_NAMES.get(growth.path, growth.path))
		lines.append("升至" + RANKS[data.level] + "级：" + path_name + " %s/%s，还差%s点" % [growth.marks, growth.threshold, growth.needed])
		var bonuses = data.recipe.get("level_bonuses", [])
		if data.level - 1 < bonuses.size():
			var words = {"damage": "伤害系数", "range": "范围", "duration": "持续时间"}
			for property in bonuses[data.level - 1]:
				lines.append("下阶效果：" + str(words.get(property, property)) + " +%.0f%%" % [100.0 * float(bonuses[data.level - 1][property])])
		var note = str(data.recipe.get("level_notes", {}).get(str(data.level + 1), ""))
		if note != "":
			lines.append("下阶特性：" + note)
	else:
		lines.append("当前没有配置自动升阶条件")
	lines.append("武器品质不会直接提升杀招等级。")
	lines.append("")
	lines.append("必需蛊虫（辅助道具同样可以是必需组件）：")
	for gu in data.recipe.required_gu:
		var present = not data.combination.missing_core.has(gu.gu_id)
		lines.append(("已持有 · " if present else "缺少 · ") + str(gu.get("gu_name", gu.gu_id)) + " ×" + str(gu.count))
	lines.append("只读取配方明确配置的道痕。数值为本局游戏参数。")
	var combat_note = str(data.recipe.get("combat_note", ""))
	if combat_note != "":
		lines.append(combat_note)
	return PoolStringArray(lines).join("\n")

func _on_details_closed(_id: String) -> void:
	_detail_dialog = null
