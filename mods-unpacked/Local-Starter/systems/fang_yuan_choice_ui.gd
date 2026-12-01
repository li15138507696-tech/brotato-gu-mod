extends CanvasLayer

signal choice_selected(choice_id)

const BASE_THEME = preload("res://resources/themes/base_theme.tres")

var title = ""
var details = ""
var options = []
var pause_game = false
var _was_paused = false
var _selection_pending = false
var _previous_focus: Control
var _root_control: Control
var _pause_restored = false


func configure(p_title: String, p_details: String, p_options: Array, p_pause_game: bool) -> void:
	title = p_title
	details = p_details
	options = p_options
	pause_game = p_pause_game


func _ready() -> void:
	layer = 100
	pause_mode = Node.PAUSE_MODE_PROCESS
	if pause_game:
		_was_paused = get_tree().paused
		get_tree().paused = true
	var viewport = get_tree().root.size
	var density = clamp(viewport.y / 900.0, 0.72, 1.0)
	var width = min(900.0, viewport.x - 48.0)
	var inset = 24.0 * density
	var content_width = width - inset * 2.0 - 20.0
	var font = BASE_THEME.default_font.duplicate()
	font.size = int(24 * density)
	font.outline_size = 0
	var title_font = font.duplicate()
	title_font.size = int(34 * density)
	var english = TranslationServer.get_locale().begins_with("en")
	var root = Control.new()
	_root_control = root
	root.theme = BASE_THEME
	root.set_anchors_and_margins_preset(Control.PRESET_WIDE)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)
	_previous_focus = root.get_focus_owner()
	var dim = ColorRect.new()
	dim.color = Color(0.015, 0.025, 0.025, 0.88)
	dim.set_anchors_and_margins_preset(Control.PRESET_WIDE)
	root.add_child(dim)
	var center = CenterContainer.new()
	center.set_anchors_and_margins_preset(Control.PRESET_WIDE)
	root.add_child(center)
	var panel = PanelContainer.new()
	panel.rect_min_size.x = width
	panel.add_stylebox_override("panel", _style(Color(0.045, 0.070, 0.068, 1), Color(0.64, 0.51, 0.28), 2))
	center.add_child(panel)
	var margin = MarginContainer.new()
	for edge in ["left", "right", "top", "bottom"]:
		margin.add_constant_override("margin_" + edge, int(inset))
	panel.add_child(margin)
	var layout = VBoxContainer.new()
	layout.add_constant_override("separation", int(14 * density))
	margin.add_child(layout)
	var header = HBoxContainer.new()
	header.add_constant_override("separation", 16)
	layout.add_child(header)
	var seal = PanelContainer.new()
	seal.add_stylebox_override("panel", _style(Color(0.18, 0.24, 0.20), Color(0.72, 0.61, 0.38), 1))
	seal.rect_min_size = Vector2(62, 62) * density
	var seal_text = Label.new()
	seal_text.text = "蛊" if not english else "Gu"
	seal_text.align = Label.ALIGN_CENTER
	seal_text.add_font_override("font", title_font)
	seal_text.add_color_override("font_color", Color(0.90, 0.78, 0.49))
	seal.add_child(seal_text)
	header.add_child(seal)
	var headings = VBoxContainer.new()
	header.add_child(headings)
	headings.add_child(_wrapped_label("Gu Yue Fang Yuan" if english else "古月方源 · 蛊道修行", font, content_width - 84 * density, Color(0.50, 0.73, 0.65)))
	headings.add_child(_wrapped_label(tr(title), title_font, content_width - 84 * density, Color(0.94, 0.84, 0.61)))
	var divider = ColorRect.new()
	divider.rect_min_size.y = 1
	divider.color = Color(0.53, 0.43, 0.25)
	layout.add_child(divider)
	var scroll = ScrollContainer.new()
	scroll.follow_focus = true
	scroll.scroll_horizontal_enabled = false
	layout.add_child(scroll)
	var column = VBoxContainer.new()
	column.rect_min_size.x = content_width
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_constant_override("separation", int(12 * density))
	scroll.add_child(column)
	var info = _wrapped_label(tr(details), font, content_width, Color(0.70, 0.77, 0.72))
	column.add_child(info)
	var total_height = info.rect_min_size.y + 12 * density
	var first_button: Button
	for option in options:
		var button = Button.new()
		button.rect_min_size.x = content_width
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.add_stylebox_override("normal", _style(Color(0.075, 0.11, 0.10), Color(0.26, 0.36, 0.30), 1))
		button.add_stylebox_override("hover", _style(Color(0.11, 0.17, 0.14), Color(0.75, 0.64, 0.38), 2))
		button.add_stylebox_override("pressed", _style(Color(0.17, 0.22, 0.16), Color(0.91, 0.78, 0.47), 2))
		var focus_style = _style(Color(0, 0, 0, 0), Color(0.88, 0.75, 0.43), 2)
		focus_style.draw_center = false
		button.add_stylebox_override("focus", focus_style)
		if option.get("pinned", false):
			layout.add_child(button)
		else:
			column.add_child(button)
		var card = HBoxContainer.new()
		card.set_anchors_and_margins_preset(Control.PRESET_WIDE)
		card.margin_left = 18 * density
		card.margin_right = -18 * density
		card.margin_top = 12 * density
		card.margin_bottom = -12 * density
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_constant_override("separation", int(14 * density))
		button.add_child(card)
		var text_width = content_width - 36 * density
		if option.has("icon"):
			var icon = TextureRect.new()
			icon.texture = load(option.icon)
			icon.rect_min_size = Vector2(46, 46) * density
			icon.expand = true
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
			card.add_child(icon)
			text_width -= 60 * density
		var text_column = VBoxContainer.new()
		text_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
		text_column.add_constant_override("separation", int(6 * density))
		card.add_child(text_column)
		var option_title = _wrapped_label(tr(option.title), font, text_width, Color(0.95, 0.84, 0.58))
		var description = _wrapped_label(tr(option.description), font, text_width, Color(0.85, 0.89, 0.83))
		text_column.add_child(option_title)
		text_column.add_child(description)
		button.rect_min_size.y = max(82 * density, option_title.rect_min_size.y + description.rect_min_size.y + 30 * density)
		if not option.get("pinned", false):
			total_height += button.rect_min_size.y + 12 * density
		button.connect("pressed", self, "_on_option_pressed", [option.id])
		if first_button == null:
			first_button = button
	scroll.rect_min_size = Vector2(content_width + 16, min(total_height, viewport.y * 0.63))
	var footer = _wrapped_label("Select a card to confirm · Scroll for more" if english else "点击卡片确认 · 滚轮查看长说明", font, content_width, Color(0.49, 0.65, 0.57))
	layout.add_child(footer)
	if is_instance_valid(first_button):
		first_button.call_deferred("grab_focus")


func _style(background: Color, border: Color, thickness: int) -> StyleBoxFlat:
	var style = StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(thickness)
	style.set_corner_radius_all(5)
	return style


func _wrapped_label(text: String, font: DynamicFont, width: float, color: Color) -> Label:
	var label = Label.new()
	label.text = text
	label.autowrap = true
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_font_override("font", font)
	label.add_color_override("font_color", color)
	var lines = 1
	var line_width = 0.0
	for index in range(text.length()):
		var character = text.substr(index, 1)
		if character == "\n":
			lines += 1
			line_width = 0.0
			continue
		var character_width = font.get_string_size(character).x
		if line_width + character_width > width and line_width > 0:
			lines += 1
			line_width = 0.0
		line_width += character_width
	label.rect_min_size = Vector2(width, (lines + 0.2) * (font.get_height() + 3))
	return label


func _on_option_pressed(choice_id: String) -> void:
	if _selection_pending:
		return
	_selection_pending = true
	call_deferred("_complete_selection", choice_id)


func _complete_selection(choice_id: String) -> void:
	# Release focus before deleting a button remembered by the shop pause menu.
	var scene = get_tree().current_scene
	var next_focus = _previous_focus
	if not is_instance_valid(next_focus) or not next_focus.is_inside_tree() or not next_focus.is_visible_in_tree():
		next_focus = scene._go_button if scene is Shop else null
	var focused = _root_control.get_focus_owner()
	if is_instance_valid(focused) and _root_control.is_a_parent_of(focused):
		focused.release_focus()
	if scene is Shop:
		var paused_focus = scene.focus_before_pause
		if not is_instance_valid(paused_focus) or _root_control.is_a_parent_of(paused_focus):
			scene.focus_before_pause = next_focus
	_root_control.hide()
	if is_instance_valid(next_focus):
		next_focus.grab_focus()
	if pause_game:
		get_tree().paused = _was_paused
		_pause_restored = true
	emit_signal("choice_selected", choice_id)
	queue_free()


func _exit_tree() -> void:
	if pause_game and not _pause_restored:
		get_tree().paused = _was_paused
