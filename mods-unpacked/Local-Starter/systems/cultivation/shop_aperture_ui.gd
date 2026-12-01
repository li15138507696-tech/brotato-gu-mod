extends Node

const GU_STATE = preload("res://mods-unpacked/Local-Starter/systems/gu_master/state.gd")
const PATH_CATALOG = preload("res://mods-unpacked/Local-Starter/systems/gu_master/path_catalog.gd")
const CULTIVATION = preload("res://mods-unpacked/Local-Starter/systems/cultivation/state.gd")
const REFINEMENT = CULTIVATION.REFINEMENT
const REFINEMENT_SERVICE = preload("res://mods-unpacked/Local-Starter/systems/cultivation/refinement_service.gd")
const AWAKENING_UI = preload("res://mods-unpacked/Local-Starter/systems/cultivation/awakening_ui.gd")
const CHARACTER_DATA = preload("res://mods-unpacked/Local-Starter/content/characters/fang_yuan_character_data.gd")
const LOCALIZATION = preload("res://mods-unpacked/Local-Starter/systems/fang_yuan_localization.gd")
const XUANZHI = preload("res://mods-unpacked/Local-Starter/systems/cultivation/xuanzhi_theme.gd")
const BASE_THEME = preload("res://resources/themes/base_theme.tres")
const COOP_DIALOG_ACTIONS = ["ui_up", "ui_down", "ui_left", "ui_right", "ui_accept"]
const ENTRY_DURATION = 0.18

var player_index = 0
var button: Button
var dialog: CanvasLayer
var _dialog_shade: ColorRect
var _dialog_panel: PanelContainer
var _entry_elapsed = 0.0
var _sea_effects: Control
var _panel_pulse: Control
var _perk_dialog: CanvasLayer
var _previous_focus: Control
var _suspended_focus_emulators = []
var _close_button: Button
var _tabs: TabContainer
var _header_name: Label
var _header_rank_badge: Label
var _header_grade_badge: Label
var _header_gold_badge: Label
var _header_hp_bar = {}
var _header_essence_bar = {}
var _sea_orb_material: ShaderMaterial
var _xiulian_bar = {}
var _stat_chips = {}
var _refinement_bar = {}
var _rank_status: Label
var _essence_tiers: Label
var _notice_label: Label
var _auto_button: Button
var _meditate_button: Button
var _push_button: Button
var _rank_actions: VBoxContainer
var _chance_label: Label
var _stabilize_button: Button
var _breakthrough_button: Button
var _marks_label: Label
var _marks_milestones_label: Label
var _dao_detail_label: Label
var _dao_notice: Label
var _dao_tooltip = {}
var _dao_tooltip_path = ""
var _dao_grid_buttons = {}
var _dao_group_headers = {}
var _dao_lock_button: Button
var _dao_set_source_button: Button
var _dao_insight_header: Label
var _dao_insight_buttons = []
var _dao_target_button: Button
var _dao_source_button: Button
var _dao_engrave_button: Button
var _dao_converge_button: Button
var _dao_target_path = ""
var _dao_source_path = ""
var _proficiency_label: Label
var _refinement_status: Label
var _refinement_notice: Label
var _refinement_details: Label
var _refinement_actions: ScrollContainer
var _refinement_font: DynamicFont
var _refinement_attainment: Label
var _refinement_wallet: Label
var _furnace: Control
var _furnace_status: Label
var _refinement_segments = []
var _refinement_recipe_groups = []
var _liquor_status: Label
var _liquor_button: Button
var _relic_button: Button
var _aptitude_buttons = {}
var _weapon_rows: VBoxContainer
var _caravan_status: Label
var _caravan_buttons = {}
var _notice = ""


func _ready() -> void:
	pause_mode = PAUSE_MODE_PROCESS
	set_process(false)
	var shop = get_parent()
	var reroll_button: Control
	var header: Container
	if shop is CoopShop:
		reroll_button = shop._get_reroll_button(player_index)
		header = reroll_button.get_parent()
	else:
		header = shop.get_node_or_null("Content/MarginContainer/HBoxContainer/VBoxContainer/HBoxContainer")
	if header == null:
		return
	var state = GU_STATE.get_state(player_index)
	if state.empty() or state.cultivation.legacy:
		return
	button = Button.new()
	button.name = "ApertureCultivationButton"
	button.text = tr("空窍修行")
	button.rect_min_size = Vector2(0, 40) if shop is CoopShop else Vector2(148, 52)
	XUANZHI.style_button(button, "primary", 14, 14, 6)
	header.add_child(button)
	if reroll_button != null:
		reroll_button.focus_neighbour_right = reroll_button.get_path_to(button)
		button.focus_neighbour_left = button.get_path_to(reroll_button)
	button.connect("pressed", self, "_on_entry_pressed")


func _on_entry_pressed() -> void:
	var sender = FocusEmulatorSignal.get_player_index(button)
	if sender < 0 or sender == player_index:
		_open()


func _open() -> void:
	if get_tree().paused or is_instance_valid(dialog):
		return
	var state = GU_STATE.get_state(player_index)
	if state.empty() or state.cultivation.legacy:
		return
	CULTIVATION.sync_liquor_worm_bonus(player_index, state.cultivation)
	_previous_focus = Utils.get_player_focused_control(button, player_index)
	dialog = CanvasLayer.new()
	dialog.name = "ApertureCultivationDialog"
	dialog.layer = 100
	dialog.pause_mode = PAUSE_MODE_PROCESS
	add_child(dialog)
	get_tree().paused = true
	if get_parent() is CoopShop:
		for index in range(RunData.get_player_count()):
			var emulator = Utils.get_focus_emulator(index, get_parent())
			if is_instance_valid(emulator) and emulator.is_processing_input():
				emulator.set_process_input(false)
				_suspended_focus_emulators.append(emulator)
	_notice = ""

	var shade = ColorRect.new()
	shade.color = Color(0.08, 0.11, 0.10, 0.72)
	_dialog_shade = shade
	dialog.add_child(shade)
	shade.set_anchors_and_margins_preset(Control.PRESET_WIDE)

	var panel = PanelContainer.new()
	_dialog_panel = panel
	panel.theme = BASE_THEME
	var panel_font = BASE_THEME.default_font.duplicate()
	panel_font.size = 16
	panel_font.outline_size = 0
	var title_font = panel_font.duplicate()
	title_font.size = 22
	var small_font = panel_font.duplicate()
	small_font.size = 14
	panel.add_font_override("font", panel_font)
	panel.add_stylebox_override("panel", XUANZHI.make_box(XUANZHI.BG_PAPER, XUANZHI.BORDER_WARM, 12, 14, 12, 2))
	shade.add_child(panel)
	panel.anchor_left = 0.12
	panel.anchor_right = 0.88
	panel.anchor_top = 0.05
	panel.anchor_bottom = 0.95
	panel.margin_left = 0
	panel.margin_right = 0
	panel.margin_top = 0
	panel.margin_bottom = 0
	_entry_elapsed = 0.0
	_update_entry_animation(0.0)
	set_process(true)

	var layout = VBoxContainer.new()
	layout.add_constant_override("separation", 8)
	panel.add_child(layout)

	# 顶部宣纸人物状态头栏（对应参考图顶部卡片）
	var top_card = XUANZHI.make_card(layout, 12, 8)
	var top_row = HBoxContainer.new()
	top_row.add_constant_override("separation", 8)
	top_card.add_child(top_row)
	_header_name = Label.new()
	_header_name.add_font_override("font", title_font)
	_header_name.add_color_override("font_color", XUANZHI.INK_DARK)
	_header_name.text = tr("古月方源")
	top_row.add_child(_header_name)
	_header_rank_badge = XUANZHI.make_badge(top_row, small_font)
	_header_grade_badge = XUANZHI.make_badge(top_row, small_font, XUANZHI.GOLD_BTN_BG, XUANZHI.GOLD_BTN_TEXT, XUANZHI.BORDER_GOLD)
	var top_spacer = Control.new()
	top_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(top_spacer)
	_header_gold_badge = XUANZHI.make_badge(top_row, small_font, XUANZHI.GOLD_BTN_BG, XUANZHI.GOLD_BTN_TEXT, XUANZHI.BORDER_GOLD)
	_auto_button = Button.new()
	_auto_button.toggle_mode = true
	_auto_button.add_font_override("font", small_font)
	_auto_button.rect_min_size = Vector2(96, 32)
	XUANZHI.style_button(_auto_button, "pill", 14, 10, 4)
	_auto_button.connect("pressed", self, "toggle_auto_stone")
	top_row.add_child(_auto_button)
	_close_button = Button.new()
	_close_button.add_font_override("font", small_font)
	_close_button.text = tr("返回商店")
	_close_button.rect_min_size = Vector2(92, 32)
	XUANZHI.style_button(_close_button, "pill", 14, 10, 4)
	_close_button.connect("pressed", self, "_close")
	top_row.add_child(_close_button)
	var vitals_row = HBoxContainer.new()
	vitals_row.add_constant_override("separation", 14)
	top_card.add_child(vitals_row)
	_header_hp_bar = XUANZHI.make_bar_row(vitals_row, XUANZHI.HP_RED, small_font)
	_header_essence_bar = XUANZHI.make_bar_row(vitals_row, XUANZHI.ESSENCE_BLUE, small_font)

	var tabs = TabContainer.new()
	_tabs = tabs
	tabs.name = "CultivationTabs"
	tabs.add_font_override("font", panel_font)
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	XUANZHI.style_tabs(tabs)
	layout.add_child(tabs)

	# 页签 1：空窍破境（深青真元海 + 当前修炼白卡 + 战斗属性胶囊）
	var aperture_page = _add_page(tabs, tr("空窍破境"))
	var sea = XUANZHI.make_aperture_sea(aperture_page)
	_sea_orb_material = sea.material
	_sea_effects = sea.effects
	var cult_card = XUANZHI.make_card(aperture_page, 12, 10)
	_rank_status = _add_label(cult_card, panel_font)
	_essence_tiers = _add_label(cult_card, small_font)
	_xiulian_bar = XUANZHI.make_bar_row(cult_card, XUANZHI.ACCENT_JADE, small_font)
	var growth_actions = HBoxContainer.new()
	growth_actions.add_constant_override("separation", 8)
	cult_card.add_child(growth_actions)
	_meditate_button = _add_styled_button(growth_actions, "perform_meditate", panel_font, "primary")
	_push_button = _add_styled_button(growth_actions, "perform_stone_push", panel_font, "gold")

	_rank_actions = VBoxContainer.new()
	_rank_actions.add_constant_override("separation", 6)
	cult_card.add_child(_rank_actions)
	_chance_label = _add_label(_rank_actions, small_font)
	_chance_label.add_color_override("font_color", XUANZHI.INK_MUTED)
	var rank_buttons = HBoxContainer.new()
	rank_buttons.add_constant_override("separation", 8)
	_rank_actions.add_child(rank_buttons)
	_stabilize_button = _add_styled_button(rank_buttons, "perform_stabilize", panel_font, "gold")
	_breakthrough_button = _add_styled_button(rank_buttons, "perform_breakthrough", panel_font, "primary")
	_breakthrough_button.text = tr("冲壁破转")

	var stats_card = XUANZHI.make_card(aperture_page, 12, 8)
	var stats_title = _add_label(stats_card, small_font)
	stats_title.text = "Combat Stats" if LOCALIZATION.is_english() else "战斗属性"
	stats_title.add_color_override("font_color", XUANZHI.INK_MUTED)
	var stats_grid = GridContainer.new()
	stats_grid.columns = 3
	stats_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats_grid.add_constant_override("hseparation", 8)
	stats_grid.add_constant_override("vseparation", 6)
	stats_card.add_child(stats_grid)
	_stat_chips.clear()
	for stat_id in ["hp", "armor", "dmg", "aspd", "crit", "speed"]:
		var chip = XUANZHI.make_badge(stats_grid, small_font, XUANZHI.BG_PAPER, XUANZHI.INK_DARK, XUANZHI.BORDER_WARM)
		chip.get_parent().size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_stat_chips[stat_id] = chip

	# 页签 2：道痕脉络（4 组白卡 6 列胶囊网格 + 详览白卡 + 参悟白卡）
	var dao_page = _add_page(tabs, tr("道痕脉络"))
	_dao_grid_buttons.clear()
	_dao_group_headers.clear()
	_dao_insight_buttons.clear()
	for group_id in PATH_CATALOG.GROUP_ORDER:
		var group_card = XUANZHI.make_card(dao_page, 10, 8)
		var group_header = _add_label(group_card, small_font)
		group_header.add_color_override("font_color", XUANZHI.BADGE_JADE_TEXT)
		_dao_group_headers[group_id] = group_header
		var grid = GridContainer.new()
		grid.columns = 6
		grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_constant_override("hseparation", 5)
		grid.add_constant_override("vseparation", 5)
		group_card.add_child(grid)
		for path_id in PATH_CATALOG.PATH_GROUPS[group_id]:
			var path_button = Button.new()
			path_button.add_font_override("font", small_font)
			path_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			path_button.rect_min_size.y = 30
			XUANZHI.style_button(path_button, "pill", 12, 6, 3)
			path_button.connect("pressed", self, "select_dao_path", [path_id])
			path_button.connect("mouse_entered", self, "_show_dao_tooltip", [path_id, path_button])
			path_button.connect("mouse_exited", self, "_hide_dao_tooltip", [path_id])
			path_button.connect("focus_entered", self, "_show_dao_tooltip", [path_id, path_button])
			path_button.connect("focus_exited", self, "_hide_dao_tooltip", [path_id])
			grid.add_child(path_button)
			_dao_grid_buttons[path_id] = path_button
	var dao_ctrl_card = XUANZHI.make_card(dao_page, 12, 8)
	_dao_detail_label = _add_label(dao_ctrl_card, panel_font)
	_dao_notice = _add_label(dao_ctrl_card, small_font)
	_dao_notice.add_color_override("font_color", XUANZHI.GOLD_BTN_TEXT)
	var dao_action_row = HBoxContainer.new()
	dao_action_row.add_constant_override("separation", 6)
	dao_ctrl_card.add_child(dao_action_row)
	_dao_target_button = _add_button(dao_action_row, "cycle_dao_target_path", small_font)
	_dao_target_button.visible = false
	_dao_source_button = _add_button(dao_action_row, "cycle_dao_source_path", small_font)
	_dao_source_button.visible = false
	_dao_lock_button = _add_styled_button(dao_action_row, "toggle_main_path_lock", small_font, "primary")
	_dao_engrave_button = _add_styled_button(dao_action_row, "perform_engrave_dao_marks", small_font, "gold")
	_dao_converge_button = _add_styled_button(dao_action_row, "perform_converge_dao_marks", small_font, "gold")
	_dao_set_source_button = _add_styled_button(dao_action_row, "set_selected_as_dao_source", small_font, "pill")
	var insight_card = XUANZHI.make_card(dao_page, 12, 8)
	_dao_insight_header = _add_label(insight_card, small_font)
	_dao_insight_header.add_color_override("font_color", XUANZHI.GOLD_BTN_TEXT)
	var insight_row = HBoxContainer.new()
	insight_row.add_constant_override("separation", 6)
	insight_card.add_child(insight_row)
	for slot_index in range(3):
		var insight_button = Button.new()
		insight_button.add_font_override("font", small_font)
		insight_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		insight_button.rect_min_size.y = 34
		XUANZHI.style_button(insight_button, "gold", 14, 8, 4)
		insight_button.connect("pressed", self, "perform_insight_offer", [slot_index])
		insight_row.add_child(insight_button)
		_dao_insight_buttons.append(insight_button)
	var marks_card = XUANZHI.make_card(dao_page, 12, 8)
	marks_card.get_parent().visible = false
	_marks_label = _add_label(marks_card, small_font)
	_marks_milestones_label = _add_label(marks_card, small_font)

	# 页签 3：流派境界
	var prof_page = _add_page(tabs, tr("流派境界"))
	var prof_card = XUANZHI.make_card(prof_page, 12, 10)
	_proficiency_label = _add_label(prof_card, panel_font)

	# 页签 4：炼蛊台
	_add_refinement_page(tabs, panel_font)

	# 底部暖黄提示栏（对应参考图底部目标/回馈条）
	var notice_card = XUANZHI.make_card(layout, 12, 6, XUANZHI.NOTICE_BG, XUANZHI.BORDER_GOLD, 10)
	_notice_label = _add_label(notice_card, small_font)
	_notice_label.add_color_override("font_color", XUANZHI.GOLD_BTN_TEXT)
	_refinement_notice = _add_label(notice_card, small_font)
	_refinement_notice.add_color_override("font_color", XUANZHI.GOLD_BTN_TEXT)
	tabs.connect("tab_changed", self, "_on_tab_changed")
	_dao_tooltip = XUANZHI.make_dao_tooltip(shade, small_font)
	_on_tab_changed(tabs.current_tab)
	_panel_pulse = XUANZHI.make_panel_pulse(panel)
	_refresh()
	_close_button.grab_focus()
	_show_pending_perks(state.cultivation)


func _process(delta: float) -> void:
	_entry_elapsed = min(_entry_elapsed + delta, ENTRY_DURATION)
	var progress = _entry_elapsed / ENTRY_DURATION
	_update_entry_animation(1.0 - pow(1.0 - progress, 3.0))
	if _entry_elapsed >= ENTRY_DURATION:
		set_process(false)


func _update_entry_animation(weight: float) -> void:
	_dialog_shade.self_modulate.a = weight
	_dialog_panel.modulate.a = weight
	_dialog_panel.rect_pivot_offset = _dialog_panel.rect_size * 0.5
	_dialog_panel.rect_scale = Vector2.ONE * lerp(0.95, 1.0, weight)


func _on_tab_changed(index: int) -> void:
	var refinement_selected = _tabs.get_child(index) == _refinement_actions.get_parent()
	_notice_label.visible = not refinement_selected
	_refinement_notice.visible = refinement_selected
	_hide_dao_tooltip("")


func _show_dao_tooltip(path_id: String, anchor: Control) -> void:
	if _dao_tooltip.empty() or not is_instance_valid(_dao_tooltip.panel) or not is_instance_valid(anchor):
		return
	var state = GU_STATE.get_state(player_index)
	if state.empty():
		return
	var cult = state.cultivation
	var english = LOCALIZATION.is_english()
	var amount = int(state.marks.get(path_id, 0))
	var prof = CULTIVATION.get_path_proficiency_info(cult, path_id)
	var stage = prof.name_en if english else prof.name
	var breakdown = GU_STATE.get_path_multiplier_breakdown(player_index, path_id)
	var effect_head = "[color=#68b8e8]Effect: [/color]" if english else "[color=#68b8e8]效果：[/color]"
	var desc_head = "[color=#e5b85c]Details: [/color]" if english else "[color=#e5b85c]说明：[/color]"
	_dao_tooltip.effect.bbcode_text = "%s%s · %d/1000 · ×%.2f (特性×%.2f)\n%s %.1f · +%d%% / -%d%%" % [
		effect_head, LOCALIZATION.path_name(path_id, english), amount,
		breakdown.multiplier, GU_STATE.trait_power(amount),
		stage, prof.value, int(round(breakdown.same_bonus * 100.0)), int(round(breakdown.conflict_penalty * 100.0))
	]
	var lines = PoolStringArray()
	for threshold in GU_STATE.BREAKTHROUGHS:
		var unlocked = amount >= threshold
		var tag = "[color=#7be0c3][%d已激活][/color]" % threshold if unlocked else "[color=#9aa8a4][%d需+%d][/color]" % [threshold, threshold - amount]
		if english:
			tag = "[color=#7be0c3][%d Active][/color]" % threshold if unlocked else "[color=#9aa8a4][%d Need %d][/color]" % [threshold, threshold - amount]
		lines.append("%s %s" % [tag, GU_STATE.get_breakthrough_text(path_id, threshold, english)])
	_dao_tooltip.desc.bbcode_text = desc_head + "\n" + lines.join("\n")
	_dao_tooltip_path = path_id
	var tip = _dao_tooltip.panel
	tip.visible = true
	tip.rect_size = Vector2(420, 0)
	var view_size = anchor.get_viewport_rect().size
	var btn_rect = anchor.get_global_rect()
	var tip_h = max(180.0, tip.get_combined_minimum_size().y)
	var pos_x = btn_rect.end.x + 12.0
	if pos_x + 420.0 > view_size.x - 16.0:
		pos_x = max(16.0, btn_rect.position.x - 432.0)
	var pos_y = clamp(btn_rect.position.y - 16.0, 16.0, max(16.0, view_size.y - tip_h - 16.0))
	tip.rect_position = Vector2(pos_x, pos_y)


func _hide_dao_tooltip(path_id: String = "") -> void:
	if _dao_tooltip.empty() or not is_instance_valid(_dao_tooltip.panel):
		return
	if path_id != "" and _dao_tooltip_path != path_id:
		return
	_dao_tooltip_path = ""
	_dao_tooltip.panel.visible = false


func _pulse_cultivation(gold: bool = false) -> void:
	if not is_instance_valid(dialog):
		return
	if _sea_effects.is_visible_in_tree():
		_sea_effects.pulse(gold)
	else:
		_panel_pulse.pulse(gold)


func _add_page(tabs: TabContainer, title: String) -> VBoxContainer:
	var scroll = ScrollContainer.new()
	tabs.add_child(scroll)
	tabs.set_tab_title(tabs.get_tab_count() - 1, title)
	return _add_scrolling_content(scroll)


func _add_scrolling_content(scroll: ScrollContainer) -> VBoxContainer:
	scroll.scroll_horizontal_enabled = false
	scroll.follow_focus = true
	var page = VBoxContainer.new()
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.add_constant_override("separation", 10)
	scroll.add_child(page)
	return page


func _add_label(parent_node: Control, panel_font: DynamicFont) -> Label:
	var row_label = Label.new()
	row_label.autowrap = true
	row_label.add_font_override("font", panel_font)
	row_label.add_color_override("font_color", XUANZHI.INK_DARK)
	parent_node.add_child(row_label)
	return row_label


func _add_button(parent_node: Control, callback: String, panel_font: DynamicFont, args: Array = []) -> Button:
	var action_button = Button.new()
	action_button.add_font_override("font", panel_font)
	action_button.rect_min_size.y = 36
	action_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	XUANZHI.style_button(action_button, "pill", 14, 10, 5)
	parent_node.add_child(action_button)
	action_button.connect("pressed", self, callback, args)
	return action_button


func _add_styled_button(parent_node: Control, callback: String, panel_font: DynamicFont, variant: String, args: Array = []) -> Button:
	var action_button = _add_button(parent_node, callback, panel_font, args)
	XUANZHI.style_button(action_button, variant, 16, 12, 5)
	return action_button


func _add_refinement_button(parent_node: Control, callback: String, args: Array = [], variant: String = "gold") -> Button:
	var action_button = _add_styled_button(parent_node, callback, _refinement_font, variant, args)
	action_button.rect_min_size.y = 42
	return action_button


func _add_refinement_page(tabs: TabContainer, panel_font: DynamicFont) -> void:
	var page = VBoxContainer.new()
	page.add_constant_override("separation", 8)
	tabs.add_child(page)
	tabs.set_tab_title(tabs.get_tab_count() - 1, tr("炼蛊台"))
	_refinement_font = panel_font.duplicate()
	_refinement_font.size = 18
	var small_font = panel_font.duplicate()
	small_font.size = 16
	var english = LOCALIZATION.is_english()
	var status_card = XUANZHI.make_card(page, 16, 10)
	var header = HBoxContainer.new()
	header.add_constant_override("separation", 24)
	status_card.add_child(header)
	var title_font = panel_font.duplicate()
	title_font.size = 26
	title_font.outline_size = 1
	title_font.outline_color = XUANZHI.INK_DARK
	var title = Label.new()
	title.add_font_override("font", title_font)
	title.add_color_override("font_color", XUANZHI.INK_DARK)
	title.text = "Refine Gu" if english else "炼蛊"
	header.add_child(title)
	var spacer = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)
	var summary = VBoxContainer.new()
	summary.rect_min_size.x = 330
	summary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	summary.size_flags_stretch_ratio = 2.5
	header.add_child(summary)
	var badges = HBoxContainer.new()
	badges.add_constant_override("separation", 8)
	summary.add_child(badges)
	_refinement_attainment = XUANZHI.make_badge(badges, small_font, Color("e2dfcf"), Color("4e5744"), Color("b7ab87"))
	_refinement_wallet = XUANZHI.make_badge(badges, small_font, XUANZHI.BG_PAPER, XUANZHI.INK_DARK, XUANZHI.BORDER_WARM)
	_refinement_bar = XUANZHI.make_bar_row(summary, Color("caa45e"), small_font)
	_refinement_bar.title.hide()
	_refinement_status = _add_label(status_card, small_font)
	_refinement_status.hide()

	var furnace = XUANZHI.make_refinery_furnace(page, small_font)
	_furnace = furnace.furnace
	_furnace_status = furnace.status

	var segments = HBoxContainer.new()
	segments.add_constant_override("separation", 6)
	page.add_child(segments)
	var button_group = ButtonGroup.new()
	var equipped = _add_refinement_button(segments, "_select_refinement_recipes", [0])
	equipped.name = "RefineryEquippedRecipes"
	equipped.text = "Upgrade Equipped Gu" if english else "蛊虫升炼"
	var auxiliary = _add_refinement_button(segments, "_select_refinement_recipes", [1])
	auxiliary.name = "RefineryAuxiliaryRecipes"
	auxiliary.text = "Liquor Worm · Relic · Aptitude" if english else "酒虫·舍利·资质"
	_refinement_segments = [equipped, auxiliary]
	for segment in _refinement_segments:
		segment.toggle_mode = true
		segment.group = button_group

	_refinement_actions = ScrollContainer.new()
	_refinement_actions.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(_refinement_actions)
	var actions = _add_scrolling_content(_refinement_actions)
	_refinement_details = _add_label(actions, small_font)
	_refinement_details.add_color_override("font_color", XUANZHI.INK_MUTED)
	_refinement_details.hide()

	var weapon_card = XUANZHI.make_card(actions, 12, 8)
	_weapon_rows = VBoxContainer.new()
	_weapon_rows.add_constant_override("separation", 6)
	weapon_card.add_child(_weapon_rows)

	var auxiliary_card = XUANZHI.make_card(actions, 12, 8)
	_liquor_status = _add_label(auxiliary_card, small_font)
	_liquor_status.add_color_override("font_color", XUANZHI.INK_MUTED)
	_liquor_button = _add_refinement_button(auxiliary_card, "perform_refine_liquor", [], "primary")
	_relic_button = _add_refinement_button(auxiliary_card, "perform_refine_relic")
	for kind in ["essence", "blood_skull"]:
		_aptitude_buttons[kind] = _add_refinement_button(auxiliary_card, "perform_refine_aptitude", [kind])
	_refinement_recipe_groups = [weapon_card.get_parent(), auxiliary_card.get_parent()]
	_select_refinement_recipes(0)

	var caravan_card = XUANZHI.make_card(actions, 12, 8)
	caravan_card.get_parent().hide()
	_caravan_status = _add_label(caravan_card, small_font)
	_caravan_status.add_color_override("font_color", XUANZHI.BADGE_JADE_TEXT)
	var caravan_row = HBoxContainer.new()
	caravan_row.add_constant_override("separation", 6)
	caravan_card.add_child(caravan_row)
	for mat_key in REFINEMENT.MATERIAL_KEYS:
		_caravan_buttons[mat_key] = _add_refinement_button(caravan_row, "perform_buy_material", [mat_key], "pill")


func _select_refinement_recipes(selected: int) -> void:
	for index in range(_refinement_segments.size()):
		var active = index == selected
		var segment = _refinement_segments[index]
		segment.set_pressed_no_signal(active)
		XUANZHI.style_button(segment, "primary" if active else "pill", 16, 12, 5)
		_refinement_recipe_groups[index].visible = active
	_refinement_actions.scroll_vertical = 0


func _input(event: InputEvent) -> void:
	if not is_instance_valid(dialog) and not is_instance_valid(_perk_dialog):
		return
	if get_parent() is CoopShop:
		var native_control = event is InputEventKey or event is InputEventJoypadButton or event is InputEventJoypadMotion
		var remapped_action = event is InputEventAction and not COOP_DIALOG_ACTIONS.has(event.action)
		if native_control or remapped_action:
			_handle_coop_dialog_input(event)
			return
	if event.is_action("ui_cancel") or event.is_action("ui_pause"):
		get_tree().set_input_as_handled()
		if event.is_action_released("ui_cancel") and not is_instance_valid(_perk_dialog):
			_close()


func _handle_coop_dialog_input(event: InputEvent) -> void:
	get_tree().set_input_as_handled()
	if Utils.is_player_cancel_released(event, player_index) and not is_instance_valid(_perk_dialog):
		_close()
		return
	if not is_instance_valid(_perk_dialog):
		var previous_tab = Utils.is_player_action_pressed(event, player_index, "ltrigger")
		var next_tab = Utils.is_player_action_pressed(event, player_index, "rtrigger")
		if previous_tab or next_tab:
			_tabs.current_tab = posmod(_tabs.current_tab + (1 if next_tab else -1), _tabs.get_tab_count())
			_close_button.grab_focus()
			return
	# The dialog uses native GUI focus. Forward only the active player's controls.
	for action in COOP_DIALOG_ACTIONS:
		var pressed = Utils.is_player_action_pressed(event, player_index, action)
		if pressed or Utils.is_player_action_released(event, player_index, action):
			var gui_event = InputEventAction.new()
			gui_event.action = action
			gui_event.pressed = pressed
			Input.call_deferred("parse_input_event", gui_event)


func _close() -> void:
	if not is_instance_valid(dialog) or is_instance_valid(_perk_dialog):
		return
	var shop = get_parent()
	var focused = button.get_focus_owner()
	if is_instance_valid(focused) and dialog.is_a_parent_of(focused):
		focused.release_focus()
	if dialog.get_child_count() > 0:
		dialog.get_child(0).hide()
	set_process(false)
	var next_focus = _previous_focus if is_instance_valid(_previous_focus) else button
	if is_instance_valid(next_focus):
		if shop is Shop:
			shop.focus_before_pause = next_focus
			next_focus.grab_focus()
		else:
			Utils.focus_player_control(next_focus, player_index)
	dialog.queue_free()
	dialog = null
	_resume_coop_focus()
	get_tree().paused = false


func _resume_coop_focus() -> void:
	for emulator in _suspended_focus_emulators:
		if is_instance_valid(emulator):
			emulator.set_process_input(true)
	_suspended_focus_emulators.clear()


func _exit_tree() -> void:
	if is_instance_valid(button):
		button.queue_free()
	if is_instance_valid(dialog) and get_tree() != null:
		_resume_coop_focus()
		get_tree().paused = false


func _active_state() -> Dictionary:
	var state = GU_STATE.get_state(player_index)
	if state.empty() or not state.cultivation.awakened or state.cultivation.legacy:
		return {}
	return state


func _can_grow(cult: Dictionary) -> bool:
	return cult.jieduan < 4 or cult.xiulian_current < cult.xiulian_target


func _can_push(cult: Dictionary, wallet: int) -> bool:
	return _can_grow(cult) and cult.stone_push_uses_wave < 2 and wallet >= _push_cost(cult)


func _can_stabilize(cult: Dictionary, wallet: int) -> bool:
	return cult.zhuanshu < 5 and cult.stabilize_uses_wave < 2 and cult.stabilize_bonus < 0.30 and wallet >= _stabilize_cost(cult)


func _can_breakthrough(cult: Dictionary) -> bool:
	return cult.zhuanshu < 5 and cult.jieduan >= 4 and cult.xiulian_current >= cult.xiulian_target - 0.01


func _push_cost(cult: Dictionary) -> int:
	return int(max(12, 12 * int(cult.zhuanshu)))


func _stabilize_cost(cult: Dictionary) -> int:
	return int(max(14, 14 * int(cult.zhuanshu)))


func perform_meditate() -> bool:
	var state = _active_state()
	if state.empty() or state.cultivation.meditate_used_wave:
		return false
	var cult = state.cultivation
	cult.meditate_used_wave = true
	CULTIVATION.add_xiulian(cult, cult.xiulian_target * 0.15)
	_finish_operation()
	_pulse_cultivation()
	return true


func perform_stone_push() -> bool:
	var state = _active_state()
	if state.empty() or not _can_push(state.cultivation, RunData.get_player_gold(player_index)):
		return false
	var cult = state.cultivation
	cult.stone_push_uses_wave += 1
	CULTIVATION.add_xiulian(cult, cult.xiulian_target * 0.20)
	RunData.remove_gold(_push_cost(cult), player_index)
	_finish_operation()
	_pulse_cultivation()
	return true


func perform_stabilize() -> bool:
	var state = _active_state()
	if state.empty() or not _can_stabilize(state.cultivation, RunData.get_player_gold(player_index)):
		return false
	var cult = state.cultivation
	cult.stabilize_uses_wave += 1
	cult.stabilize_bonus = min(0.30, cult.stabilize_bonus + 0.15)
	RunData.remove_gold(_stabilize_cost(cult), player_index)
	_finish_operation()
	_pulse_cultivation()
	return true


func perform_breakthrough() -> bool:
	var state = _active_state()
	if state.empty():
		return false
	var cult = state.cultivation
	var offered = AWAKENING_UI.pending_choices(player_index, cult)
	if not offered.empty() or not _can_breakthrough(cult):
		return false
	var result = CULTIVATION.attempt_rank_breakthrough(cult, Utils.get_stat(Keys.stat_luck_hash, player_index))
	if not result.attempted:
		return false
	var milestone_notice = ""
	if result.success:
		CULTIVATION.sync_liquor_worm_bonus(player_index, cult)
		if result.dao_marks > 0:
			var reward_path = result.main_path
			if reward_path == "":
				reward_path = _best_equipped_path()
			var reward = GU_STATE.add_marks(player_index, reward_path, result.dao_marks)
			if not reward.breakthroughs.empty():
				milestone_notice = "\n" + tr("质变解锁：%s") % GU_STATE.format_unlocked_breakthroughs(reward_path, reward.breakthroughs, LOCALIZATION.is_english())
		if result.choose_perk:
			offered = AWAKENING_UI.roll_perk_choices(cult)
			if not offered.empty():
				RunData.get_player_effects(player_index)[Keys.generate_hash(AWAKENING_UI.PENDING_KEY)] = offered
	GU_STATE.sync_cultivation_stats(player_index, state)
	var feedback = tr("破转成功。") if result.success else tr("破转失败，本次保底 +25%。")
	feedback += milestone_notice
	_finish_operation(feedback)
	if result.success:
		_pulse_cultivation(true)
	if not offered.empty():
		_show_pending_perks(cult)
	return result.success


func _best_equipped_path() -> String:
	var weights = GU_STATE.get_equipped_path_weights(player_index)
	var best_path = "sword"
	var best_weight = int(weights.get(best_path, 0))
	for path_id in GU_STATE.PATHS:
		var weight = int(weights.get(path_id, 0))
		if weight > best_weight:
			best_path = path_id
			best_weight = weight
	return best_path


func _resolve_dao_target(state: Dictionary) -> String:
	if GU_STATE.PATHS.has(_dao_target_path):
		return _dao_target_path
	var main_path = str(state.cultivation.main_path)
	return main_path if GU_STATE.PATHS.has(main_path) else _best_equipped_path()


func _resolve_dao_source(state: Dictionary, target: String) -> String:
	if GU_STATE.PATHS.has(_dao_source_path) and _dao_source_path != target:
		return _dao_source_path
	for path in GU_STATE.PATHS:
		if path != target and int(state.marks.get(path, 0)) > 0:
			return path
	for path in GU_STATE.PATHS:
		if path != target:
			return path
	return ""


func select_dao_path(path: String) -> void:
	if not GU_STATE.PATHS.has(path):
		return
	_dao_target_path = path
	_refresh()


func set_selected_as_dao_source() -> void:
	var state = GU_STATE.get_state(player_index)
	if state.empty():
		return
	_dao_source_path = _resolve_dao_target(state)
	_refresh()


func toggle_main_path_lock(path: String = "") -> bool:
	var state = _active_state()
	if state.empty():
		return false
	var target = path if GU_STATE.PATHS.has(path) else _resolve_dao_target(state)
	var cult = state.cultivation
	var should_lock = not (bool(cult.get("main_path_locked", false)) and str(cult.get("main_path", "")) == target)
	if not GU_STATE.set_main_path(player_index, target, should_lock):
		return false
	var english = LOCALIZATION.is_english()
	var message = (tr("已锁定主修：%s") % LOCALIZATION.path_name(target, english)) if should_lock else tr("已解除主修锁定。")
	_finish_operation(message)
	return should_lock


func perform_insight_offer(slot_index: int) -> Dictionary:
	var state = _active_state()
	if state.empty():
		return {"attempted": false, "success": false}
	var result = REFINEMENT_SERVICE.perform_insight_offer(player_index, state, slot_index)
	if result.attempted:
		var english = LOCALIZATION.is_english()
		var message = tr("机缘参悟：%s +%d 道痕。") % [LOCALIZATION.path_name(result.path, english), result.gained]
		if not result.breakthroughs.empty():
			message += "\n" + tr("质变解锁：%s") % GU_STATE.format_unlocked_breakthroughs(result.path, result.breakthroughs, english)
		_finish_operation(message)
		_pulse_cultivation(true)
	return result


func get_dao_grid_buttons() -> Dictionary:
	return _dao_grid_buttons


func cycle_dao_target_path() -> void:
	var state = GU_STATE.get_state(player_index)
	if state.empty():
		return
	_dao_target_path = GU_STATE.PATHS[(GU_STATE.PATHS.find(_resolve_dao_target(state)) + 1) % GU_STATE.PATHS.size()]
	_refresh()


func cycle_dao_source_path() -> void:
	var state = GU_STATE.get_state(player_index)
	if state.empty():
		return
	var target = _resolve_dao_target(state)
	var index = GU_STATE.PATHS.find(_resolve_dao_source(state, target))
	for offset in range(1, GU_STATE.PATHS.size() + 1):
		var path = GU_STATE.PATHS[(index + offset) % GU_STATE.PATHS.size()]
		if path != target:
			_dao_source_path = path
			break
	_refresh()


func perform_engrave_dao_marks(target_path: String = "") -> Dictionary:
	var state = _active_state()
	if state.empty():
		return {"attempted": false, "success": false}
	if target_path == "":
		target_path = _resolve_dao_target(state)
	var result = REFINEMENT_SERVICE.perform_engrave_dao_marks(player_index, state, target_path)
	if result.attempted:
		var message = tr("定向刻痕：%s +%d 道痕。") % [LOCALIZATION.path_name(target_path, LOCALIZATION.is_english()), result.gained]
		if not result.breakthroughs.empty():
			message += "\n" + tr("质变解锁：%s") % GU_STATE.format_unlocked_breakthroughs(target_path, result.breakthroughs, LOCALIZATION.is_english())
		_finish_operation(message)
		_pulse_cultivation(true)
	return result


func perform_converge_dao_marks(source_path: String = "", target_path: String = "") -> Dictionary:
	var state = _active_state()
	if state.empty():
		return {"attempted": false, "success": false}
	if target_path == "":
		target_path = _resolve_dao_target(state)
	if source_path == "":
		source_path = _resolve_dao_source(state, target_path)
	var result = REFINEMENT_SERVICE.perform_converge_dao_marks(player_index, state, source_path, target_path)
	if result.attempted:
		var english = LOCALIZATION.is_english()
		var message = tr("异道归流：%s -%d，%s +%d 道痕。") % [LOCALIZATION.path_name(source_path, english), result.removed, LOCALIZATION.path_name(target_path, english), result.gained]
		if not result.breakthroughs.empty():
			message += "\n" + tr("质变解锁：%s") % GU_STATE.format_unlocked_breakthroughs(target_path, result.breakthroughs, english)
		_finish_operation(message)
		_pulse_cultivation(true)
	return result


func _show_pending_perks(cult: Dictionary) -> void:
	if is_instance_valid(_perk_dialog):
		return
	var offered = AWAKENING_UI.pending_choices(player_index, cult)
	if offered.empty():
		return
	if is_instance_valid(_close_button):
		_close_button.grab_focus()
	_perk_dialog = AWAKENING_UI.open_breakthrough_perk_dialog(get_parent(), player_index, cult, self, "_on_perk_selected", offered)
	_perk_dialog.layer = 101


static func claim_pending_perk(index: int, perk_id: String) -> bool:
	var state = GU_STATE.get_state(index)
	if state.empty():
		return false
	var cult = state.cultivation
	if not cult.awakened or cult.legacy or not AWAKENING_UI.pending_choices(index, cult).has(perk_id):
		return false
	cult.perks.append(perk_id)
	RunData.get_player_effects(index).erase(Keys.generate_hash(AWAKENING_UI.PENDING_KEY))
	GU_STATE.sync_cultivation_stats(index, state)
	return true


func apply_perk_choice(perk_id: String) -> bool:
	if not claim_pending_perk(player_index, perk_id):
		return false
	if is_instance_valid(_perk_dialog):
		_perk_dialog.disconnect("choice_selected", self, "_on_perk_selected")
		_perk_dialog._complete_selection(perk_id)
		_perk_dialog = null
	_finish_operation()
	return true


func _on_perk_selected(perk_id: String) -> void:
	_perk_dialog = null
	apply_perk_choice(perk_id)


func toggle_auto_stone() -> bool:
	var state = _active_state()
	if state.empty():
		return false
	var cult = state.cultivation
	cult.auto_stone = not cult.auto_stone
	_finish_operation()
	return true


func _can_raise_aptitude(cult: Dictionary) -> bool:
	return cult.grade != "extreme" and int(cult.refinement.aptitude_uses) < REFINEMENT.MAX_APTITUDE_USES and float(cult.zuida_zhenyuan) < REFINEMENT.MAX_APTITUDE_ZHUANYUAN


func _weapon_recipe(weapon_data: WeaponData) -> Dictionary:
	var gu_rank = CULTIVATION.get_weapon_gu_rank(weapon_data, player_index)
	if gu_rank <= 3 and weapon_data.upgrades_into == null:
		return {}
	if gu_rank == 4 and (weapon_data.tier != 3 or not weapon_data.stats is WeaponStats):
		return {}
	return REFINEMENT.get_weapon_upgrade_recipe(gu_rank)


func _can_pay_recipe(cult: Dictionary, recipe: Dictionary, wallet: int) -> bool:
	return not recipe.empty() and wallet >= int(recipe.gold) and REFINEMENT.has_materials(cult.refinement, recipe.materials)


func _finish_refinement(state: Dictionary, recipe: Dictionary, result: Dictionary) -> void:
	GU_STATE.sync_cultivation_stats(player_index, state)
	var message = tr("%s：成功。") if result.success else tr("%s：失败。炉火保底提高，下波开局真元受损。")
	_finish_operation(message % tr(recipe.name))
	if is_instance_valid(dialog):
		_furnace.trigger_furnace_fx(result.success)


func perform_refine_liquor(_enhanced: bool = false, forced_roll: float = -1.0) -> Dictionary:
	var state = _active_state()
	if state.empty():
		return {"attempted": false, "success": false}
	var result = REFINEMENT_SERVICE.perform_refine_liquor(get_parent(), player_index, state.cultivation, state, forced_roll)
	if result.attempted:
		_finish_refinement(state, result.recipe, result)
	return result


func perform_refine_relic(forced_roll: float = -1.0) -> Dictionary:
	var state = _active_state()
	if state.empty():
		return {"attempted": false, "success": false}
	var result = REFINEMENT_SERVICE.perform_refine_relic(player_index, state.cultivation, state, forced_roll)
	if result.attempted:
		_finish_refinement(state, result.recipe, result)
	return result


func perform_refine_aptitude(kind: String, forced_roll: float = -1.0) -> Dictionary:
	var state = _active_state()
	if state.empty():
		return {"attempted": false, "success": false}
	var result = REFINEMENT_SERVICE.perform_refine_aptitude(player_index, state.cultivation, state, kind, _can_raise_aptitude(state.cultivation), forced_roll)
	if result.attempted:
		_finish_refinement(state, result.recipe, result)
	return result


func perform_refine_weapon(weapon_index: int, forced_roll: float = -1.0) -> Dictionary:
	var state = _active_state()
	if state.empty():
		return {"attempted": false, "success": false}
	var weapons = RunData.get_player_weapons_ref(player_index)
	if weapon_index < 0 or weapon_index >= weapons.size():
		return {"attempted": false, "success": false}
	var recipe = _weapon_recipe(weapons[weapon_index])
	var result = REFINEMENT_SERVICE.perform_refine_weapon(get_parent(), player_index, state.cultivation, state, weapon_index, recipe, forced_roll)
	if result.attempted:
		_finish_refinement(state, result.recipe, result)
	return result


func _first_matching_weapon_index(weapons: Array, weapon_index: int) -> int:
	return REFINEMENT_SERVICE._first_matching_weapon_index(weapons, weapon_index)


func perform_dismantle_weapon(weapon_index: int) -> bool:
	var state = _active_state()
	if state.empty():
		return false
	var result = REFINEMENT_SERVICE.perform_dismantle_weapon(get_parent(), player_index, state, weapon_index)
	if result.success:
		_finish_operation(tr("拆蛊所得：%s") % _material_text(result.materials))
	return result.success


func perform_buy_material(mat_key: String) -> bool:
	var state = _active_state()
	if state.empty():
		return false
	var result = REFINEMENT_SERVICE.perform_buy_material(player_index, state, mat_key)
	if result.success:
		_finish_operation(tr("商队购得：%s") % _material_text(result.materials))
	return result.success


static func save_shop_state(shop: BaseShop) -> void:
	if is_instance_valid(shop) and shop.is_inside_tree() and not shop.is_queued_for_deletion():
		ProgressData.save_run_state(shop._shop_items, shop._reroll_count, shop._paid_reroll_count, shop._initial_free_rerolls, shop._free_rerolls, shop._item_steals)


func _finish_operation(message: String = "") -> void:
	_notice = message
	var shop = get_parent()
	# RunData.gold_changed independently refreshes the gold label and currency buttons.
	shop._update_stats(player_index)
	save_shop_state(shop)
	_refresh()
	if is_instance_valid(dialog):
		call_deferred("_restore_dialog_focus", button.get_focus_owner())


func _restore_dialog_focus(focused: Control) -> void:
	if not is_instance_valid(dialog) or is_instance_valid(_perk_dialog):
		return
	if is_instance_valid(focused) and dialog.is_a_parent_of(focused) and focused.is_visible_in_tree():
		if not (focused is BaseButton and focused.disabled):
			focused.grab_focus()
			return
	_close_button.grab_focus()


func _refresh() -> void:
	if not is_instance_valid(dialog):
		return
	var state = GU_STATE.get_state(player_index)
	var cult = state.cultivation
	var wallet = RunData.get_player_gold(player_index)
	var active = cult.awakened and not cult.legacy
	var english = LOCALIZATION.is_english()
	var rank = int(clamp(cult.zhuanshu, 1, 5))
	var stage = int(clamp(cult.jieduan, 1, 4))
	var effective = int(clamp(stage + int(cult.temp_jieduan_bonus), 1, 4))
	var ranks_zh = ["", "一转", "二转", "三转", "四转", "五转"]
	var rank_text = ("R%d %s" % [rank, CULTIVATION.JIEDUAN_NAMES_EN[stage]]) if english else ("%s%s" % [ranks_zh[rank], CULTIVATION.JIEDUAN_NAMES[stage]])
	_header_rank_badge.text = rank_text if active else (tr("尚未开窍"))
	_header_grade_badge.text = LOCALIZATION.aptitude_name(cult.grade)
	var mats_top = cult.refinement.materials
	_header_gold_badge.text = ("Stones %d · M%d S%d R%d" if english else "元石 %d · 凡%d 灵%d 珍%d") % [wallet, mats_top.mortal, mats_top.spirit, mats_top.rare]
	var max_hp = int(max(1, Utils.get_stat(Keys.stat_max_hp_hash, player_index)))
	_header_hp_bar.title.text = "HP" if english else "气血"
	_header_hp_bar.value.text = "%d / %d" % [max_hp, max_hp]
	_header_hp_bar.bar.value = 100.0
	var max_zy = max(1.0, float(cult.zuida_zhenyuan))
	var cur_zy = float(cult.zhenyuan)
	_header_essence_bar.title.text = "Essence" if english else "真元"
	_header_essence_bar.value.text = "%.0f / %.0f" % [cur_zy, max_zy]
	_header_essence_bar.bar.value = clamp(cur_zy / max_zy * 100.0, 0.0, 100.0)
	if is_instance_valid(_sea_orb_material):
		_sea_orb_material.set_shader_param("fill_ratio", clamp(cur_zy / max_zy, 0.0, 1.0))
		_sea_orb_material.set_shader_param("essence_color", CULTIVATION.get_essence_color(rank, effective))
		_sea_orb_material.set_shader_param("dimmed", 0.0 if active else 1.0)
	_xiulian_bar.title.text = "Cultivation" if english else "修为"
	_xiulian_bar.value.text = "%.1f / %.0f" % [float(cult.xiulian_current), max(1.0, float(cult.xiulian_target))]
	_xiulian_bar.bar.value = clamp(float(cult.xiulian_current) / max(1.0, float(cult.xiulian_target)) * 100.0, 0.0, 100.0)
	if not _stat_chips.empty():
		_stat_chips.hp.text = ("Max HP %d" if english else "气血上限 %d") % max_hp
		_stat_chips.armor.text = ("Armor %d" if english else "护甲 %d") % Utils.get_stat(Keys.stat_armor_hash, player_index)
		_stat_chips.dmg.text = ("Damage %d%%" if english else "伤害 %d%%") % Utils.get_stat(Keys.stat_percent_damage_hash, player_index)
		_stat_chips.aspd.text = ("Atk Spd %d%%" if english else "攻速 %d%%") % Utils.get_stat(Keys.stat_attack_speed_hash, player_index)
		_stat_chips.crit.text = ("Crit %d%%" if english else "暴击 %d%%") % Utils.get_stat(Keys.stat_crit_chance_hash, player_index)
		_stat_chips.speed.text = ("Speed %d%%" if english else "速度 %d%%") % Utils.get_stat(Keys.stat_speed_hash, player_index)
	_rank_status.text = PoolStringArray(CHARACTER_DATA.cultivation_lines(cult)).join("\n")
	_essence_tiers.visible = active
	if active:
		_rank_status.text += "\n" + tr("修为 %.1f / %.0f · 当前金币 %d") % [cult.xiulian_current, cult.xiulian_target, wallet]
		var tiers = []
		for s in range(1, 5):
			tiers.append(CULTIVATION.get_essence_color_name(cult.zhuanshu, s, english))
		_essence_tiers.text = tr("本转真元色阶：初阶%s → 中阶%s → 高阶%s → 巅峰%s") % tiers
		_essence_tiers.add_color_override("font_color", XUANZHI.BADGE_JADE_TEXT)
	_auto_button.set_pressed_no_signal(cult.auto_stone)
	_auto_button.disabled = not active
	_auto_button.text = (("● Auto" if english else "● 自动碎石") if cult.auto_stone else ("○ Auto" if english else "○ 自动碎石"))
	XUANZHI.style_button(_auto_button, "jade_soft" if cult.auto_stone else "pill", 14, 10, 4)
	_meditate_button.text = ("Meditate (%d/1)" if english else "吐纳 (%d/1)") % (0 if cult.meditate_used_wave else 1)
	_meditate_button.disabled = not active or cult.meditate_used_wave
	_push_button.text = ("Push %dg (%d/2)" if english else "冲壁 %d金 (%d/2)") % [_push_cost(cult), 2 - cult.stone_push_uses_wave]
	_push_button.disabled = not active or not _can_push(cult, wallet)
	_rank_actions.visible = active and cult.zhuanshu < 5
	_chance_label.text = tr("破转成功率 %.1f%% · 保底 +%.0f%% · 稳壁 +%.0f%%") % [
		CULTIVATION.compute_breakthrough_chance(cult, Utils.get_stat(Keys.stat_luck_hash, player_index)) * 100.0,
		cult.pity * 100.0, cult.stabilize_bonus * 100.0]
	_stabilize_button.text = ("Stabilize %dg (%d/2)" if english else "稳壁 %d金 (%d/2)") % [_stabilize_cost(cult), 2 - cult.stabilize_uses_wave]
	_stabilize_button.disabled = not _can_stabilize(cult, wallet)
	_breakthrough_button.disabled = not _can_breakthrough(cult) or not AWAKENING_UI.pending_choices(player_index, cult).empty()
	_notice_label.text = _notice if _notice != "" else ("Wave %d · Select a tab to cultivate, engrave Dao marks, or refine Gu." % RunData.current_wave if english else "第 %d 波 · 择页修行、刻痕参悟或开炉炼蛊。" % RunData.current_wave)
	_marks_label.text = PoolStringArray(CHARACTER_DATA.dao_lines(state, true, player_index)).join("\n")
	_marks_milestones_label.text = PoolStringArray(CHARACTER_DATA.dao_milestone_lines(state, player_index)).join("\n")
	_dao_notice.text = _notice
	var target = _resolve_dao_target(state)
	var source = _resolve_dao_source(state, target)
	var main_path = str(cult.get("main_path", ""))
	var main_locked = bool(cult.get("main_path_locked", false))
	var ref_marks = int(state.marks.get("refinement", 0))
	for group_id in PATH_CATALOG.GROUP_ORDER:
		if _dao_group_headers.has(group_id):
			_dao_group_headers[group_id].text = LOCALIZATION.group_name(group_id, english)
		for path_id in PATH_CATALOG.PATH_GROUPS[group_id]:
			if _dao_grid_buttons.has(path_id):
				var btn = _dao_grid_buttons[path_id]
				var label_text = "%s %d" % [LOCALIZATION.path_name(path_id, english), int(state.marks.get(path_id, 0))]
				if path_id == main_path:
					label_text = "★" + label_text
				btn.text = label_text
				btn.disabled = not active
				if path_id == target:
					XUANZHI.style_button(btn, "primary", 12, 6, 3)
				elif path_id == main_path:
					XUANZHI.style_button(btn, "jade_soft", 12, 6, 3)
				else:
					XUANZHI.style_button(btn, "pill", 12, 6, 3)
	var target_marks = int(state.marks.get(target, 0))
	var target_prof = CULTIVATION.get_path_proficiency_info(cult, target)
	var target_stage = target_prof.name_en if english else target_prof.name
	var target_breakdown = GU_STATE.get_path_multiplier_breakdown(player_index, target)
	_dao_detail_label.text = ("%s %d/1000 · ×%.2f (特性×%.2f) · %s %.0f" if not english else "%s %d/1000 · ×%.2f (Trait×%.2f) · %s %.0f") % [
		LOCALIZATION.path_name(target, english), target_marks, target_breakdown.multiplier, GU_STATE.trait_power(target_marks), target_stage, target_prof.value
	]
	_dao_target_button.text = tr("目标流派：%s") % LOCALIZATION.path_name(target, english)
	_dao_lock_button.text = ("Unlock Main" if english else "解主修") if (main_locked and main_path == target) else ("Lock Main" if english else "锁主修")
	_dao_set_source_button.text = ("Set Src" if english else "设为源")
	_dao_source_button.text = tr("来源流派：%s") % LOCALIZATION.path_name(source, english)
	var engrave_gold = REFINEMENT.get_dao_action_gold(int(REFINEMENT.DAO_ENGRAVE_RECIPE.gold), ref_marks)
	var converge_gold = REFINEMENT.get_dao_action_gold(int(REFINEMENT.DAO_CONVERGE_RECIPE.gold), ref_marks)
	_dao_engrave_button.text = ("Engrave %dg" if english else "刻痕 %d金") % engrave_gold
	_dao_converge_button.text = ("Converge %dg (%s→%s)" if english else "归流 %d金 (%s→%s)") % [converge_gold, LOCALIZATION.path_name(source, english), LOCALIZATION.path_name(target, english)]
	_dao_target_button.disabled = not active
	_dao_lock_button.disabled = not active
	_dao_set_source_button.disabled = not active
	_dao_source_button.disabled = not active
	_dao_engrave_button.disabled = not active or cult.refinement.get("dao_engrave_wave", false) or target_marks >= GU_STATE.MAX_MARKS or wallet < engrave_gold or not REFINEMENT.has_materials(cult.refinement, REFINEMENT.DAO_ENGRAVE_RECIPE.materials)
	_dao_converge_button.disabled = not active or cult.refinement.get("dao_converge_wave", false) or source == "" or int(state.marks.get(source, 0)) <= 0 or target_marks >= GU_STATE.MAX_MARKS or wallet < converge_gold or not REFINEMENT.has_materials(cult.refinement, REFINEMENT.DAO_CONVERGE_RECIPE.materials)
	_dao_insight_header.text = "Dao Insight (1/wave)" if english else "机缘参悟 (每波3选1)"
	var offers = state.get("insight_offers", [])
	var insight_used = bool(state.get("insight_used_wave", false))
	var insight_gold = REFINEMENT.get_dao_action_gold(int(REFINEMENT.DAO_INSIGHT_RECIPE.gold), ref_marks)
	var has_insight_mat = REFINEMENT.has_materials(cult.refinement, REFINEMENT.DAO_INSIGHT_RECIPE.materials)
	for slot_index in range(_dao_insight_buttons.size()):
		var insight_button = _dao_insight_buttons[slot_index]
		if slot_index >= offers.size():
			insight_button.visible = false
			continue
		insight_button.visible = true
		var offer_path = str(offers[slot_index])
		var first_insight = int(state.marks.get(offer_path, 0)) == 0
		var offer_gain = int(REFINEMENT.DAO_INSIGHT_RECIPE.gain) + (int(REFINEMENT.DAO_INSIGHT_RECIPE.first_bonus) if first_insight else 0)
		if insight_used:
			insight_button.text = ("Done · %s" if english else "已悟 · %s") % LOCALIZATION.path_name(offer_path, english)
		elif first_insight:
			insight_button.text = ("%s +%d (%dg)" if english else "首悟·%s +%d (%d金)") % [LOCALIZATION.path_name(offer_path, english), offer_gain, insight_gold]
		else:
			insight_button.text = ("%s +%d (%dg)" if english else "%s +%d (%d金)") % [LOCALIZATION.path_name(offer_path, english), offer_gain, insight_gold]
		insight_button.disabled = not active or insight_used or int(state.marks.get(offer_path, 0)) >= GU_STATE.MAX_MARKS or wallet < insight_gold or not has_insight_mat
	_proficiency_label.text = PoolStringArray(CHARACTER_DATA.proficiency_lines(cult, true)).join("\n")
	_refresh_refinement(cult, wallet, active)


func _material_text(materials: Dictionary) -> String:
	var parts = PoolStringArray()
	for mat_key in REFINEMENT.MATERIAL_KEYS:
		if int(materials.get(mat_key, 0)) > 0:
			parts.append("%s %d" % [tr(REFINEMENT.MATERIAL_NAMES[mat_key]), materials[mat_key]])
	return tr("无") if parts.empty() else parts.join(" · ")


func _refresh_recipe_button(action_button: Button, recipe: Dictionary, cult: Dictionary, wallet: int, luck_stat: int, blocked: String = "") -> void:
	action_button.disabled = blocked != "" or not _can_pay_recipe(cult, recipe, wallet)
	if recipe.empty():
		action_button.text = blocked
		return
	if blocked != "":
		action_button.text = "%s · %s" % [tr(recipe.name), blocked]
		return
	var chance = REFINEMENT.compute_success_chance(cult.refinement, recipe.base_rate, luck_stat)
	action_button.text = tr("%s · %d 元石 · %s · 成功率 %.1f%%") % [
		tr(recipe.name), recipe.gold, _material_text(recipe.materials), chance * 100.0]


func _refresh_refinement(cult: Dictionary, wallet: int, active: bool) -> void:
	var ref_data = cult.refinement
	var mats = ref_data.materials
	var info = REFINEMENT.get_proficiency_info(ref_data)
	var english = LOCALIZATION.is_english()
	var stage = info.name_en if english else info.name
	_refinement_status.text = tr("元石 %d | 凡材 %d | 灵材 %d | 珍材 %d | 炼道境界（%s） · 成功率 +%.0f%% | 炉火保底 +%.0f%%") % [
		wallet, mats.mortal, mats.spirit, mats.rare, stage, info.bonus * 100.0, ref_data.pity * 100.0]
	_refinement_attainment.text = ("◆  Refinement: %s" if english else "◆  炼道：%s") % stage
	_refinement_wallet.text = ("Stones %d · M%d S%d R%d" if english else "元石 %d · 凡 %d  灵 %d  珍 %d") % [
		wallet, mats.mortal, mats.spirit, mats.rare]
	_furnace_status.text = ("Cloud-pattern Bronze Furnace · Success +%.0f%% · Pity +%.0f%%" if english else "炉：云纹铜炉 · 成功率 +%.0f%% · 保底 +%.0f%%") % [
		info.bonus * 100.0, ref_data.pity * 100.0]
	var next_stage = int(info.stage_index) + 1
	var next_cap = REFINEMENT.PROFICIENCY_THRESHOLDS[next_stage] if next_stage < REFINEMENT.PROFICIENCY_THRESHOLDS.size() else info.cap
	_refinement_bar.value.text = "%.0f / %.0f" % [info.value, next_cap]
	_refinement_bar.bar.value = clamp(float(info.value) / float(next_cap) * 100.0, 0.0, 100.0)
	_refinement_notice.text = tr("尚未开窍") if not active else _notice
	if active and _refinement_notice.text == "":
		_refinement_notice.text = tr("炼蛊失败将提高炉火保底，并损伤下波开局真元。")
	_refinement_details.text = PoolStringArray(CHARACTER_DATA.refinement_lines(cult, true)).join("\n")
	_refinement_actions.visible = active
	for segment in _refinement_segments:
		segment.disabled = not active
	if not active:
		return

	var luck_stat = Utils.get_stat(Keys.stat_luck_hash, player_index)
	var liquor_rank = CULTIVATION.get_equipped_liquor_worm_rank(player_index)
	var liquor_item = CULTIVATION.get_equipped_liquor_worm_item(player_index)
	_liquor_status.text = tr("当前酒虫：%s") % (tr(liquor_item.name) if liquor_item != null else tr("无"))
	var liquor_recipe = REFINEMENT.get_liquor_upgrade_recipe(liquor_rank)
	_refresh_recipe_button(_liquor_button, liquor_recipe, cult, wallet, luck_stat, tr("酒虫已达五转") if liquor_recipe.empty() else "")

	var relic = REFINEMENT.get_relic_recipe(cult.zhuanshu)
	var relic_block = tr("巅峰无法使用舍利蛊") if cult.jieduan >= 4 else ""
	_refresh_recipe_button(_relic_button, relic, cult, wallet, luck_stat, relic_block)

	var aptitude_block = ""
	if cult.grade == "extreme":
		aptitude_block = tr("十绝体无法提升资质")
	elif not _can_raise_aptitude(cult):
		aptitude_block = tr("已达资质升炼上限")
	for kind in _aptitude_buttons:
		_refresh_recipe_button(_aptitude_buttons[kind], REFINEMENT.get_aptitude_recipe(kind), cult, wallet, luck_stat, aptitude_block)

	_refresh_weapon_rows(cult, wallet, luck_stat)
	_caravan_status.text = tr("商队采买 · 剩余 %d/2") % (2 - int(ref_data.caravan_buys_wave))
	for mat_key in REFINEMENT.MATERIAL_KEYS:
		var offer = REFINEMENT.get_caravan_offer(mat_key, RunData.current_wave)
		var material_name = tr(REFINEMENT.MATERIAL_NAMES[mat_key])
		var action_button = _caravan_buttons[mat_key]
		if offer.empty():
			action_button.text = tr("%s · 第 %d 波解锁") % [material_name, REFINEMENT.CARAVAN_OFFERS[mat_key].min_wave]
			action_button.disabled = true
		else:
			action_button.text = tr("%s ×1 · %d 元石") % [material_name, offer.gold]
			action_button.disabled = int(ref_data.caravan_buys_wave) >= 2 or wallet < int(offer.gold)


func _refresh_weapon_rows(cult: Dictionary, wallet: int, luck_stat: int) -> void:
	var weapons = RunData.get_player_weapons_ref(player_index)
	while _weapon_rows.get_child_count() > weapons.size():
		var obsolete_row = _weapon_rows.get_child(_weapon_rows.get_child_count() - 1)
		_weapon_rows.remove_child(obsolete_row)
		obsolete_row.queue_free()
	for weapon_index in range(weapons.size()):
		if weapon_index == _weapon_rows.get_child_count():
			var weapon_row = VBoxContainer.new()
			weapon_row.add_constant_override("separation", 4)
			_weapon_rows.add_child(weapon_row)
			_add_label(weapon_row, _refinement_font)
			var btn_row = HBoxContainer.new()
			btn_row.add_constant_override("separation", 6)
			weapon_row.add_child(btn_row)
			_add_refinement_button(btn_row, "perform_refine_weapon", [weapon_index], "gold")
			_add_refinement_button(btn_row, "perform_dismantle_weapon", [weapon_index], "pill").hide()
		var row = _weapon_rows.get_child(weapon_index)
		var btn_box = row.get_child(1)
		var weapon_data: WeaponData = weapons[weapon_index]
		var gu_rank = CULTIVATION.get_weapon_gu_rank(weapon_data, player_index)
		var title = row.get_child(0)
		title.text = "%s · %s" % [tr(weapon_data.name), tr(CULTIVATION.ZHUAN_NAMES[gu_rank])]
		title.add_color_override("font_color", XUANZHI.INK_DARK)
		var recipe = _weapon_recipe(weapon_data)
		var blocked = ""
		if recipe.empty():
			blocked = tr("已完成五转紫晶升炼") if gu_rank == 5 else tr("此蛊无法继续升炼")
		_refresh_recipe_button(btn_box.get_child(0), recipe, cult, wallet, luck_stat, blocked)
		var dismantle_button = btn_box.get_child(1)
		dismantle_button.disabled = weapons.size() <= 1
		dismantle_button.text = tr("至少保留一只蛊虫") if dismantle_button.disabled else tr("拆蛊化材：%s") % _material_text(REFINEMENT.get_dismantle_yield(gu_rank))
