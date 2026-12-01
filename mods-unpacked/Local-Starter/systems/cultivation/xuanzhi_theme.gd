extends Reference

const HUD = preload("res://mods-unpacked/Local-Starter/systems/cultivation/hud.gd")

const BG_PAPER = Color("f5f2e8")
const BG_CARD = Color("fcfbf7")
const BG_SUBTLE = Color("efeae0")
const BORDER_WARM = Color("dfd7c4")
const BORDER_GOLD = Color("d4bd8c")
const ACCENT_JADE = Color("2d8a7b")
const ACCENT_JADE_HOVER = Color("247266")
const ACCENT_JADE_PRESSED = Color("1b5a50")
const BADGE_JADE_BG = Color("e3f3ee")
const BADGE_JADE_TEXT = Color("1d695c")
const GOLD_BTN_BG = Color("f5ecd8")
const GOLD_BTN_HOVER = Color("ece0c2")
const GOLD_BTN_TEXT = Color("7d5b21")
const NOTICE_BG = Color("f9f0d8")
const INK_DARK = Color("262b28")
const INK_MUTED = Color("6b736e")
const INK_DISABLED = Color("a2a7a3")
const SEA_BG = Color("0f343a")
const HP_RED = Color("e05252")
const ESSENCE_BLUE = Color("3b8beb")
const PROGRESS_TRACK = Color("e7e1d3")


static func make_box(bg: Color, border: Color, radius: int = 10, pad_h: int = 12, pad_v: int = 8, border_w: int = 1) -> StyleBoxFlat:
	var box = StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_border_width_all(border_w)
	box.set_corner_radius_all(radius)
	box.content_margin_left = pad_h
	box.content_margin_right = pad_h
	box.content_margin_top = pad_v
	box.content_margin_bottom = pad_v
	return box


static func style_button(btn: Button, variant: String = "pill", radius: int = 16, pad_h: int = 12, pad_v: int = 6) -> void:
	var normal: StyleBoxFlat
	var hover: StyleBoxFlat
	var pressed: StyleBoxFlat
	var disabled = make_box(BG_SUBTLE, BORDER_WARM, radius, pad_h, pad_v, 1)
	var fg = INK_DARK
	var fg_hover = INK_DARK
	if variant == "primary":
		normal = make_box(ACCENT_JADE, ACCENT_JADE, radius, pad_h, pad_v, 1)
		hover = make_box(ACCENT_JADE_HOVER, ACCENT_JADE_HOVER, radius, pad_h, pad_v, 1)
		pressed = make_box(ACCENT_JADE_PRESSED, ACCENT_JADE_PRESSED, radius, pad_h, pad_v, 1)
		fg = Color.white
		fg_hover = Color.white
	elif variant == "gold":
		normal = make_box(GOLD_BTN_BG, BORDER_GOLD, radius, pad_h, pad_v, 1)
		hover = make_box(GOLD_BTN_HOVER, BORDER_GOLD, radius, pad_h, pad_v, 1)
		pressed = make_box(Color("e2d2ab"), BORDER_GOLD, radius, pad_h, pad_v, 1)
		fg = GOLD_BTN_TEXT
		fg_hover = GOLD_BTN_TEXT
	elif variant == "jade_soft":
		normal = make_box(BADGE_JADE_BG, Color("a9d6ca"), radius, pad_h, pad_v, 1)
		hover = make_box(Color("d3ece4"), ACCENT_JADE, radius, pad_h, pad_v, 1)
		pressed = make_box(Color("bfe4d9"), ACCENT_JADE, radius, pad_h, pad_v, 1)
		fg = BADGE_JADE_TEXT
		fg_hover = BADGE_JADE_TEXT
	else:
		normal = make_box(BG_CARD, BORDER_WARM, radius, pad_h, pad_v, 1)
		hover = make_box(BADGE_JADE_BG, Color("a9d6ca"), radius, pad_h, pad_v, 1)
		pressed = make_box(Color("d7ede6"), ACCENT_JADE, radius, pad_h, pad_v, 1)
		fg = INK_DARK
		fg_hover = BADGE_JADE_TEXT
	var focus = normal.duplicate()
	focus.border_color = ACCENT_JADE
	focus.set_border_width_all(2)
	btn.add_stylebox_override("normal", normal)
	btn.add_stylebox_override("hover", hover)
	btn.add_stylebox_override("pressed", pressed)
	btn.add_stylebox_override("focus", focus)
	btn.add_stylebox_override("disabled", disabled)
	btn.add_color_override("font_color", fg)
	btn.add_color_override("font_color_hover", fg_hover)
	btn.add_color_override("font_color_pressed", fg_hover)
	btn.add_color_override("font_color_focus", fg)
	btn.add_color_override("font_color_disabled", INK_DISABLED)


static func style_tabs(tabs: TabContainer) -> void:
	tabs.add_stylebox_override("panel", make_box(BG_PAPER, Color(0, 0, 0, 0), 8, 2, 6, 0))
	tabs.add_stylebox_override("tab_fg", make_box(ACCENT_JADE, ACCENT_JADE, 14, 16, 6, 1))
	tabs.add_stylebox_override("tab_bg", make_box(BG_CARD, BORDER_WARM, 14, 14, 6, 1))
	tabs.add_stylebox_override("tab_disabled", make_box(BG_SUBTLE, BORDER_WARM, 14, 14, 6, 1))
	tabs.add_color_override("font_color_fg", Color.white)
	tabs.add_color_override("font_color_bg", INK_MUTED)
	tabs.add_color_override("font_color_disabled", INK_DISABLED)
	tabs.add_constant_override("side_margin", 4)


static func make_card(parent: Control, pad_h: int = 12, pad_v: int = 10, bg: Color = BG_CARD, border: Color = BORDER_WARM, radius: int = 10) -> VBoxContainer:
	var panel = PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_stylebox_override("panel", make_box(bg, border, radius, pad_h, pad_v, 1))
	parent.add_child(panel)
	var box = VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_constant_override("separation", 6)
	panel.add_child(box)
	return box


static func make_badge(parent: Control, font: DynamicFont, bg: Color = BADGE_JADE_BG, fg: Color = BADGE_JADE_TEXT, border: Color = Color("b7ded3")) -> Label:
	var panel = PanelContainer.new()
	panel.add_stylebox_override("panel", make_box(bg, border, 12, 10, 3, 1))
	parent.add_child(panel)
	var label = Label.new()
	label.add_font_override("font", font)
	label.add_color_override("font_color", fg)
	panel.add_child(label)
	return label


static func make_bar_row(parent: Control, bar_color: Color, font: DynamicFont) -> Dictionary:
	var wrapper = VBoxContainer.new()
	wrapper.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wrapper.add_constant_override("separation", 3)
	parent.add_child(wrapper)
	var top = HBoxContainer.new()
	top.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wrapper.add_child(top)
	var title = Label.new()
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_font_override("font", font)
	title.add_color_override("font_color", INK_DARK)
	top.add_child(title)
	var value = Label.new()
	value.add_font_override("font", font)
	value.add_color_override("font_color", INK_MUTED)
	top.add_child(value)
	var bar = ProgressBar.new()
	bar.rect_min_size.y = 9
	bar.percent_visible = false
	bar.max_value = 100.0
	bar.add_stylebox_override("bg", make_box(PROGRESS_TRACK, Color(0, 0, 0, 0), 5, 0, 0, 0))
	bar.add_stylebox_override("fg", make_box(bar_color, Color(0, 0, 0, 0), 5, 0, 0, 0))
	wrapper.add_child(bar)
	return {"root": wrapper, "title": title, "value": value, "bar": bar}


static func make_dao_tooltip(parent: Control, font: DynamicFont) -> Dictionary:
	var panel = PanelContainer.new()
	panel.name = "DaoHoverTooltip"
	panel.visible = false
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.rect_min_size = Vector2(420, 0)
	var bg = Color("14292b")
	bg.a = 0.96
	panel.add_stylebox_override("panel", make_box(bg, Color("b89f6e"), 10, 16, 14, 2))
	parent.add_child(panel)
	var box = VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_constant_override("separation", 10)
	panel.add_child(box)
	var effect = RichTextLabel.new()
	effect.bbcode_enabled = true
	effect.fit_content_height = true
	effect.scroll_active = false
	effect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	effect.rect_min_size.x = 388
	effect.add_font_override("normal_font", font)
	effect.add_color_override("default_color", Color("f2efe6"))
	box.add_child(effect)
	var desc = RichTextLabel.new()
	desc.bbcode_enabled = true
	desc.fit_content_height = true
	desc.scroll_active = false
	desc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	desc.rect_min_size.x = 388
	desc.add_font_override("normal_font", font)
	desc.add_color_override("default_color", Color("e4e8e4"))
	box.add_child(desc)
	return {"panel": panel, "effect": effect, "desc": desc}


static func make_aperture_sea(parent: Control) -> Dictionary:
	var frame = PanelContainer.new()
	frame.rect_clip_content = true
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frame.rect_min_size.y = 122
	frame.add_stylebox_override("panel", make_box(SEA_BG, Color("205058"), 10, 8, 8, 1))
	parent.add_child(frame)
	var center = CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.add_child(center)
	var holder = Control.new()
	holder.rect_min_size = Vector2(104, 104)
	center.add_child(holder)
	var orb = ColorRect.new()
	orb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	orb.rect_position = Vector2(4, 4)
	orb.rect_size = Vector2(96, 96)
	var shader = Shader.new()
	shader.code = HUD.ORB_SHADER
	var mat = ShaderMaterial.new()
	mat.shader = shader
	orb.material = mat
	holder.add_child(orb)
	var image = Image.new()
	if image.load(HUD.ASSET_ROOT + "orb_frame.png") == OK:
		var tex = ImageTexture.new()
		tex.create_from_image(image, 0)
		var ring = TextureRect.new()
		ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ring.texture = tex
		ring.expand = true
		ring.rect_position = Vector2(4, 4)
		ring.rect_size = Vector2(96, 96)
		holder.add_child(ring)
	var effects = SpiritEffects.new()
	effects.name = "ApertureSeaEffects"
	effects.ambient = true
	frame.add_child(effects)
	return {"frame": frame, "material": mat, "effects": effects}


static func make_panel_pulse(parent: Control) -> Control:
	var effects = SpiritEffects.new()
	parent.add_child(effects)
	return effects


static func make_refinery_furnace(parent: Control, font: DynamicFont) -> Dictionary:
	var frame = PanelContainer.new()
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frame.rect_clip_content = true
	frame.add_stylebox_override("panel", make_box(Color("eee5d0"), BORDER_GOLD, 10, 2, 2))
	parent.add_child(frame)
	var furnace = RefineryFurnace.new()
	furnace.name = "RefineryFurnace"
	frame.add_child(furnace)

	var header = VBoxContainer.new()
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	furnace.add_child(header)
	header.set_anchors_and_margins_preset(Control.PRESET_TOP_WIDE)
	header.margin_top = 8
	var center = CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(center)
	var status = make_badge(center, font, Color(1, 1, 1, 0.80), GOLD_BTN_TEXT, BORDER_GOLD)
	status.get_parent().mouse_filter = Control.MOUSE_FILTER_IGNORE
	return {"frame": frame, "furnace": furnace, "status": status}


class SpiritEffects extends Control:
	const PULSE_DURATION = 0.55
	const JADE_LIGHT = Color("a4f4df")
	const GOLD_LIGHT = Color("ffe0a0")

	var ambient = false
	var _time = 0.0
	var _pulse_left = 0.0
	var _tint = JADE_LIGHT
	var _rim = StyleBoxFlat.new()

	func _ready() -> void:
		pause_mode = Node.PAUSE_MODE_PROCESS
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_rim.draw_center = false
		_rim.set_border_width_all(2)
		_rim.set_corner_radius_all(12)
		connect("visibility_changed", self, "_update_processing")
		_update_processing()

	func pulse(gold: bool) -> void:
		_tint = GOLD_LIGHT if gold else JADE_LIGHT
		_pulse_left = PULSE_DURATION
		_update_processing()
		update()

	func _update_processing() -> void:
		set_process(is_visible_in_tree() and (ambient or _pulse_left > 0.0))

	func _process(delta: float) -> void:
		_time += delta
		_pulse_left = max(0.0, _pulse_left - delta)
		_update_processing()
		update()

	func _draw() -> void:
		var center = rect_size * 0.5
		if ambient:
			_draw_motes(center)
		if _pulse_left <= 0.0:
			return
		var progress = 1.0 - _pulse_left / PULSE_DURATION
		var spread = 1.0 - pow(1.0 - progress, 2.0)
		var tint = Color(_tint.r, _tint.g, _tint.b, 0.9 * pow(1.0 - progress, 1.5))
		if ambient:
			draw_arc(center, 44.0 + 96.0 * spread, 0.0, TAU, 64, tint, 2.0)
			draw_arc(center, 34.0 + 74.0 * spread, 0.0, TAU, 56, Color(tint.r, tint.g, tint.b, tint.a * 0.45), 5.0)
		else:
			var inset = 26.0 * (1.0 - spread)
			_rim.border_color = Color(0.52, 0.34, 0.08, tint.a * 0.72)
			draw_style_box(_rim, Rect2(Vector2.ZERO, rect_size).grow(-inset))
			_rim.border_color = tint
			draw_style_box(_rim, Rect2(Vector2.ZERO, rect_size).grow(-inset - 3.0))

	func _draw_motes(center: Vector2) -> void:
		var breath = 0.5 + 0.5 * sin(_time * 1.8)
		draw_arc(center, 49.0 + 6.0 * breath, 0.0, TAU, 56, Color(0.57, 0.93, 0.82, 0.08 + 0.2 * breath), 1.4)
		var width = min(rect_size.x * 0.4, 235.0)
		for i in range(22):
			var phase = fposmod(_time * (0.105 + (i % 4) * 0.015) + i * 0.41421, 1.0)
			var alpha = sin(phase * PI) * (0.28 + (i % 3) * 0.12)
			var x = (fposmod(i * 0.61803, 1.0) * 2.0 - 1.0) * width
			var point = center + Vector2(x + sin(_time * 1.3 + i) * 8.0, (0.5 - phase) * rect_size.y * 0.92)
			var radius = 1.1 + (i % 4) * 0.36
			draw_circle(point, radius * 2.7, Color(0.53, 0.98, 0.86, alpha * 0.16))
			draw_circle(point, radius, Color(0.82, 1.0, 0.95, alpha))


class RefineryFurnace extends Control:
	const FX_DURATION = 1.05
	const BRONZE_DARK = Color("35433a")
	const BRONZE = Color("526d5b")
	const BRONZE_LIT = Color("79927a")
	const BRASS = Color("bc9c61")
	const RIM_LIGHT = Color("e3c988")

	var _time = 0.0
	var _fx_left = 0.0
	var _success = false

	func _ready() -> void:
		pause_mode = Node.PAUSE_MODE_PROCESS
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		rect_min_size.y = 290
		connect("visibility_changed", self, "_on_visibility_changed")
		_on_visibility_changed()

	func _on_visibility_changed() -> void:
		set_process(is_visible_in_tree())

	func trigger_furnace_fx(success: bool) -> void:
		_success = success
		_fx_left = FX_DURATION
		update()

	func _process(delta: float) -> void:
		_time += delta
		_fx_left = max(0.0, _fx_left - delta)
		update()

	func _draw() -> void:
		if rect_size.x <= 0.0 or rect_size.y <= 0.0:
			return
		var origin = Vector2(rect_size.x * 0.5, rect_size.y - 17.0)
		var scale_factor = min(rect_size.y / 207.0, rect_size.x / 310.0)
		var scene_scale = Vector2.ONE * scale_factor
		var intensity = _fx_left / FX_DURATION
		var shake = 0.0
		if not _success and intensity > 0.0:
			shake = sin(_fx_left * 90.0) * 5.0 * pow(intensity, 3.0)
		_draw_room(origin.y - 20.0)
		draw_set_transform(origin, 0.0, scene_scale)
		_draw_plinth()
		draw_set_transform(origin + Vector2(shake, 0.0), 0.0, scene_scale)
		_draw_furnace()
		_draw_smoke(intensity if not _success else 0.0)
		if _success and intensity > 0.0:
			_draw_success(1.0 - intensity)
		draw_set_transform(Vector2.ZERO)

	func _draw_room(floor_y: float) -> void:
		draw_rect(Rect2(Vector2.ZERO, rect_size), Color("f3ecda"))
		var center_x = rect_size.x * 0.5
		var lantern_center = Vector2(center_x, floor_y * 0.60)
		for i in range(4):
			var radius = min(rect_size.x * 0.28, 370.0) - i * 14.0
			if radius > 0.0:
				_ellipse(lantern_center, Vector2(radius, 90 - i * 8), Color(1.0, 0.95, 0.79, 0.14))
		var floor_size = Vector2(rect_size.x, rect_size.y - floor_y)
		draw_rect(Rect2(Vector2(0.0, floor_y), floor_size), Color("e4d9bf"))
		draw_line(Vector2(0, floor_y), Vector2(rect_size.x, floor_y), Color("d3c5a8"), 1.0)
		for seam in range(1, 8):
			var bottom_x = rect_size.x * seam / 8.0
			draw_line(Vector2(lerp(center_x, bottom_x, 0.76), floor_y), Vector2(bottom_x, rect_size.y), Color("d9cbae"), 1.0)
		var screen_width = min(rect_size.x * 0.15, 120.0)
		var screen_top = 19.0
		var screen_bottom = floor_y - 9.0
		for side in [-1, 1]:
			var x = center_x + side * (rect_size.x * 0.5 - screen_width * 0.5 - 18.0)
			var screen = Rect2(x - screen_width * 0.5, screen_top, screen_width, screen_bottom - screen_top)
			draw_rect(screen, Color("ebe0c7"))
			draw_rect(screen, Color("ccbb96"), false, 1.4)
			for rail in range(1, 5):
				var rail_x = screen.position.x + screen_width * rail / 5.0
				draw_line(Vector2(rail_x, screen_top), Vector2(rail_x, screen_bottom), Color("d9c9a5"), 1.0)
			for rail in [0.16, 0.27, 0.73, 0.84]:
				var y = lerp(screen_top, screen_bottom, rail)
				draw_line(Vector2(screen.position.x, y), Vector2(screen.end.x, y), Color("d9c9a5"), 1.0)
			for layer in range(2):
				var ridge = PoolVector2Array()
				for i in range(31):
					var distance = i / 30.0
					var slope = sin(distance * PI) * (0.64 + 0.16 * sin(i * 0.37 + layer) + 0.12 * cos(i * 0.7))
					ridge.append(Vector2(center_x + side * (35.0 + distance * rect_size.x * 0.39), floor_y - (67.0 - layer * 22.0) * slope))
				var tint = Color(0.43, 0.52, 0.44, 0.11 + layer * 0.05)
				draw_colored_polygon(ridge, tint)
		draw_rect(Rect2(Vector2(7, 7), rect_size - Vector2(14, 14)), Color(0.63, 0.52, 0.31, 0.28), false, 1.0)

	func _draw_plinth() -> void:
		_ellipse(Vector2(0, 4), Vector2(137, 12), Color(0.35, 0.29, 0.20, 0.14))
		_poly([Vector2(-116, -6), Vector2(116, -6), Vector2(116, 3), Vector2(-116, 3)], Color("a49b86"))
		_poly([Vector2(-96, -27), Vector2(96, -27), Vector2(116, -6), Vector2(-116, -6)], Color("ccc4af"))
		_poly([Vector2(-88, -11), Vector2(88, -11), Vector2(88, -4), Vector2(-88, -4)], Color("aaa18d"))
		_poly([Vector2(-76, -23), Vector2(76, -23), Vector2(88, -11), Vector2(-88, -11)], Color("e1dac6"))
		draw_line(Vector2(-113, -6), Vector2(113, -6), Color("e9e1ce"), 1.2)
		_ellipse(Vector2(1, -14), Vector2(63, 7), Color(0.3, 0.27, 0.2, 0.18))

	func _draw_furnace() -> void:
		_draw_fire()
		for side in [-1, 1]:
			_poly([Vector2(side * 50, -40), Vector2(side * 32, -36), Vector2(side * 44, -17), Vector2(side * 59, -16), Vector2(side * 55, -22)], BRONZE_DARK)
			draw_line(Vector2(side * 46, -36), Vector2(side * 52, -22), BRASS, 2.0)
			var ear = Vector2(side * 66, -91)
			draw_arc(ear, 15.0, 0.0, TAU, 32, BRONZE_DARK, 10.0, true)
			draw_arc(ear, 15.0, 0.0, TAU, 32, BRASS, 4.2, true)
			draw_arc(ear, 16.5, PI, TAU, 18, RIM_LIGHT, 1.15, true)
		_poly([Vector2(-9, -33), Vector2(10, -33), Vector2(8, -15), Vector2(16, -9), Vector2(-13, -9), Vector2(-9, -16)], BRONZE_DARK)
		draw_line(Vector2(-4, -28), Vector2(-4, -14), BRASS, 2.3)
		_ellipse(Vector2(0, -62), Vector2(65, 34), BRONZE_DARK)
		_ellipse(Vector2(-2, -65), Vector2(61, 30), BRONZE)
		_ellipse(Vector2(-12, -72), Vector2(46, 16), BRONZE_LIT)
		_ellipse(Vector2(0, -88), Vector2(64, 10), BRONZE_DARK)
		_ellipse(Vector2(0, -91), Vector2(66, 8), BRASS)
		_ellipse(Vector2(0, -93), Vector2(65, 7), BRONZE_DARK)

		_cloud_scroll(Vector2(-31, -61), 0.73)
		_cloud_scroll(Vector2(31, -61), -0.73)
		_ellipse(Vector2(0, -61), Vector2(11, 12), BRONZE_DARK)
		_ellipse(Vector2(0, -62), Vector2(8, 9), BRASS)
		_poly([Vector2(0, -68), Vector2(4, -62), Vector2(0, -56), Vector2(-4, -62)], BRONZE_DARK)
		for i in range(-3, 4):
			draw_circle(Vector2(i * 13, -44 - abs(i) * 0.8), 1.45, BRASS)

		_ellipse(Vector2(0, -96), Vector2(67, 9), BRONZE_DARK)
		_ellipse(Vector2(0, -98), Vector2(65, 7), RIM_LIGHT)
		_ellipse(Vector2(0, -101), Vector2(56, 13), BRONZE)
		_ellipse(Vector2(-3, -105), Vector2(45, 10), BRONZE_LIT)
		_ellipse(Vector2(0, -112), Vector2(27, 6), BRASS)
		_ellipse(Vector2(0, -114), Vector2(18, 6), BRONZE_DARK)
		_ellipse(Vector2(0, -117), Vector2(12, 4), BRASS)
		_ellipse(Vector2(0, -118), Vector2(7, 2.2), BRONZE_DARK)

	func _cloud_scroll(center: Vector2, direction: float) -> void:
		var points = PoolVector2Array([center + Vector2(-22 * direction, 7), center + Vector2(-13 * direction, 7)])
		for i in range(32):
			var phase = i / 31.0
			var angle = PI * (0.8 + 2.5 * phase)
			var radius = lerp(12.0, 1.8, phase)
			points.append(center + Vector2(cos(angle) * radius * direction, sin(angle) * radius))
		draw_polyline(points, BRONZE_DARK, 3.8, true)
		draw_polyline(points, RIM_LIGHT, 1.4, true)

	func _draw_fire() -> void:
		var flicker = 0.5 + 0.5 * sin(_time * 12.0 + sin(_time * 19.0))
		_ellipse(Vector2(0, -16), Vector2(38, 7), Color(0.95, 0.46, 0.12, 0.2 + flicker * 0.2))
		for i in range(-2, 3):
			var base = Vector2(i * 12.0, -17.0)
			var peak = base + Vector2(sin(_time * 13.0 + i) * 5.0, -12.0 - 7.0 * sin(_time * 9.0 + i))
			_poly([base + Vector2(-7, 0), base + Vector2(-5, -9), peak, base + Vector2(6, -8), base + Vector2(8, 0)], Color(0.91, 0.33, 0.09, 0.55 + flicker * 0.25))
			_poly([base + Vector2(-3, 1), peak.linear_interpolate(base, 0.48), base + Vector2(4, 1)], Color(1.0, 0.76, 0.36, 0.76))

	func _draw_smoke(intensity: float) -> void:
		var smoke = Color("5e7d6b").linear_interpolate(Color("374b42"), intensity)
		for i in range(17):
			var rise = fposmod(_time * (0.57 + intensity * 0.38) + i / 17.0, 1.0)
			var sway = sin(_time * 1.8 + rise * 6.0) * rise * (23.0 + intensity * 20.0)
			var center = Vector2(sway + sin(i * 2.6) * rise * 8.0, -118.0 - rise * (58.0 + intensity * 25.0))
			var radius = 2.5 + rise * (9.0 + intensity * 15.0)
			var alpha = sin(rise * PI) * (0.12 + intensity * 0.26)
			draw_circle(center, radius * 1.28, Color(smoke.r, smoke.g, smoke.b, alpha * 0.44))
			draw_circle(center, radius, Color(smoke.r, smoke.g, smoke.b, alpha))

	func _draw_success(progress: float) -> void:
		var opacity = 1.0 - progress
		var vent = Vector2(0, -118)
		var height = clamp(76.0 * progress * 9.0, 1.0, 76.0)
		_poly([vent + Vector2(-6, 0), vent + Vector2(-25, -height), vent + Vector2(25, -height), vent + Vector2(6, 0)], Color(1.0, 0.72, 0.25, opacity * 0.30))
		_poly([vent + Vector2(-3, 0), vent + Vector2(-8, -height), vent + Vector2(8, -height), vent + Vector2(3, 0)], Color(1.0, 0.89, 0.52, opacity * 0.88))
		_ellipse(vent, Vector2(18, 7), Color(1.0, 0.83, 0.29, opacity * 0.35))
		for i in range(22):
			var spread = fposmod(i * 0.61803, 1.0) * 2.0 - 1.0
			var lift = 100.0 + fposmod(i * 0.38197, 1.0) * 125.0
			var point = vent + Vector2(spread * (15.0 + progress * 140.0), -lift * progress + 170.0 * progress * progress)
			var size = 1.4 + i % 4 * 0.55
			var spark = Color(1.0, 0.83, 0.38, opacity)
			draw_circle(point, size * 2.4, Color(spark.r, spark.g, spark.b, opacity * 0.2))
			_poly([point + Vector2(0, -size * 1.6), point + Vector2(size, 0), point + Vector2(0, size * 1.6), point + Vector2(-size, 0)], spark)

	func _ellipse(center: Vector2, radius: Vector2, tint: Color) -> void:
		var outline = PoolVector2Array()
		for i in range(40):
			var angle = TAU * i / 40.0
			outline.append(center + Vector2(cos(angle), sin(angle)) * radius)
		draw_colored_polygon(outline, tint)

	func _poly(points: Array, tint: Color) -> void:
		draw_colored_polygon(PoolVector2Array(points), tint)
