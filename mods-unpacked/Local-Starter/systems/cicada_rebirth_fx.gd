extends Control

signal finished

const PORTRAIT = preload("res://mods-unpacked/Local-Starter/content/textures/fang_yuan_appearance.tres")
const THEME = preload("res://resources/themes/base_theme.tres")
var player: Node2D
var remaining = 0
var elapsed = 0.0
var _was_paused = false
var _done = false
var _screen: ColorRect
var _caption: Label


func _ready() -> void:
	pause_mode = Node.PAUSE_MODE_PROCESS
	set_anchors_and_margins_preset(Control.PRESET_WIDE)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_screen = ColorRect.new()
	_screen.set_anchors_and_margins_preset(Control.PRESET_WIDE)
	_screen.show_behind_parent = true
	var shader = Shader.new()
	shader.code = "shader_type canvas_item; uniform float phase=0.0; void fragment(){vec2 uv=SCREEN_UV; float strength=sin(clamp((phase-0.35)/0.55,0.0,1.0)*3.14159); uv.x+=sin(uv.y*90.0-phase*35.0)*0.004*strength; vec3 c=textureLod(SCREEN_TEXTURE,uv,0.0).rgb; c=mix(c,vec3(1.0)-c,strength*0.85); COLOR=vec4(c,1.0);}"
	_screen.material = ShaderMaterial.new()
	_screen.material.shader = shader
	add_child(_screen)
	_caption = Label.new()
	_caption.theme = THEME
	_caption.align = Label.ALIGN_CENTER
	_caption.set_anchors_and_margins_preset(Control.PRESET_WIDE)
	_caption.margin_top = get_viewport_rect().size.y * 0.76
	_caption.text = "春秋蝉 · 时光逆流\n本局剩余 " + str(remaining) + "/5 次"
	add_child(_caption)
	_was_paused = get_tree().paused
	get_tree().paused = true


func _process(delta: float) -> void:
	elapsed += delta
	_screen.material.set_shader_param("phase", elapsed)
	update()
	if elapsed >= 1.2 and not _done:
		_done = true
		get_tree().paused = _was_paused
		emit_signal("finished")
		get_parent().queue_free()


func _draw() -> void:
	var center = get_viewport_rect().size * 0.5
	if is_instance_valid(player):
		center = get_viewport().get_canvas_transform().xform(player.global_position)
	var progress = clamp(elapsed / 1.2, 0.0, 1.0)
	var light = min(1.0, elapsed * 9.0) * (1.0 - smoothstep(0.81, 1.0, progress))
	_draw_time_seal(center, progress, light)
	_draw_time_river(center, progress, light)
	_draw_cicada(center + Vector2(0.0, -76.0), progress, light)
	if elapsed >= 0.9:
		var size = Vector2(150, 150) * (1.0 + (1.2 - elapsed) * 2.0)
		draw_texture_rect(PORTRAIT, Rect2(center - size * 0.5, size), false, Color(0.55, 1.0, 0.9, min(1.0, (elapsed - 0.9) * 5.0)))


func _draw_time_seal(center: Vector2, progress: float, light: float) -> void:
	var bronze = Color(0.74, 0.38, 0.12, light * 0.70)
	var gold = Color(1.0, 0.80, 0.36, light * 0.91)
	var closure = 1.0 - progress * 0.33
	for index in range(3):
		var edge = (72.0 + index * 45.0) * closure
		var spin = -elapsed * (2.1 + index * 1.3) * (1 if index % 2 == 0 else -1)
		draw_arc(center, edge, 0.0, TAU, 64, bronze, 5.0, true)
		for sector in range(12):
			var angle = sector * TAU / 12.0 + spin
			var spoke = Vector2.RIGHT.rotated(angle)
			draw_arc(center, edge, angle + 0.045, angle + 0.45, 10, gold, 1.4, true)
			draw_line(center + spoke * (edge - 4.0), center + spoke * (edge + 5.0), gold, 1.8, true)
			if sector % 3 == 0:
				_draw_hourglass(center + spoke * (edge - 13.0), angle + PI * 0.5, 5.4, gold)
	var hand = Vector2.UP.rotated(-elapsed * 13.0)
	draw_line(center, center + hand * (49.0 * closure), gold, 2.2, true)
	draw_line(center, center + hand.rotated(2.2) * (30.0 * closure), bronze, 2.8, true)
	_draw_hourglass(center, 0.0, 11.0, gold)


func _draw_hourglass(center: Vector2, angle: float, size: float, tint: Color) -> void:
	var up = Vector2.UP.rotated(angle) * size
	var sideways = up.tangent() * 0.66
	var top_left = center + up - sideways
	var top_right = center + up + sideways
	var bottom_left = center - up - sideways
	var bottom_right = center - up + sideways
	draw_polyline(PoolVector2Array([top_left, top_right, bottom_left, bottom_right, top_left]), tint, 1.25, true)
	draw_colored_polygon(PoolVector2Array([center - up * 0.18, bottom_left, bottom_right]), Color(tint.r, tint.g, tint.b, tint.a * 0.43))


func _draw_time_river(center: Vector2, progress: float, light: float) -> void:
	for index in range(5):
		var current = PoolVector2Array()
		for sample in range(28):
			var fraction = sample / 27.0
			var angle = index * TAU / 5.0 + fraction * 2.6 - elapsed * 3.6
			var distance = (20.0 + fraction * 240.0) * (1.0 - progress * 0.53)
			current.append(center + Vector2.RIGHT.rotated(angle) * distance)
		draw_polyline(current, Color(0.56, 0.34, 0.14, light * 0.35), 8.0, true)
		draw_polyline(current, Color(0.91, 0.73, 0.36, light * 0.64), 1.45, true)
	for index in range(46):
		var distance = (34.0 + index % 11 * 23.0) * pow(1.0 - progress, 1.20)
		var angle = index * 2.39996 - elapsed * (3.4 + index % 4 * 0.25)
		var spoke = Vector2.RIGHT.rotated(angle)
		var point = center + spoke * distance
		var glint = (0.56 + 0.44 * sin(elapsed * 27.0 + index * 1.87)) * light
		draw_line(point + spoke.rotated(0.15) * (6.0 + index % 4 * 4.0), point, Color(0.85, 0.56, 0.22, glint * 0.7), 1.6, true)
		draw_circle(point, 1.15 + index % 3 * 0.55, Color(1.0, 0.91, 0.57, glint))


func _draw_cicada(center: Vector2, progress: float, light: float) -> void:
	var opening = 0.23 + 0.77 * sin(clamp(progress * 1.23, 0.0, 1.0) * PI)
	var gold = Color(1.0, 0.85, 0.46, light * 0.94)
	for side in [-1, 1]:
		for layer in range(2):
			var root = center + Vector2(side * 5.0, -7.0 + layer * 7.0)
			var tip = root + Vector2(side * (74.0 - layer * 13.0) * opening, -45.0 + layer * 56.0)
			var ridge = root + Vector2(side * 38.0 * opening, -8.0 + layer * 22.0)
			var upper = root + Vector2(side * (33.0 + layer * 4.0) * opening, -36.0 + layer * 27.0)
			var lower = root + Vector2(side * 39.0 * opening, 13.0 + layer * 25.0)
			var iridescence = 0.5 + 0.5 * sin(elapsed * 13.0 + layer * 2.1 + side)
			draw_colored_polygon(PoolVector2Array([root, upper, ridge]), Color(0.12, 0.68, 0.48, light * 0.68))
			draw_colored_polygon(PoolVector2Array([upper, tip, ridge]), Color(0.28 + iridescence * 0.40, 0.93, 0.61, light * 0.65))
			draw_colored_polygon(PoolVector2Array([ridge, tip, lower]), Color(0.77, 0.96, 0.43, light * 0.60))
			draw_colored_polygon(PoolVector2Array([ridge, lower, root]), Color(0.17, 0.51, 0.40, light * 0.58))
			draw_polyline(PoolVector2Array([root, upper, tip, lower, root, ridge, tip]), gold, 1.45, true)
	var head = center + Vector2(0.0, -21.0)
	var tail = center + Vector2(0.0, 29.0)
	draw_line(head, tail, Color(0.35, 0.19, 0.08, light), 13.0, true)
	draw_line(head, tail, gold, 3.5, true)
	draw_circle(head, 7.0, gold)
	for index in range(5):
		var joint = center + Vector2(0.0, index * 5.5)
		draw_line(joint + Vector2(-5.0, 0.0), joint + Vector2(5.0, 0.0), gold, 1.2, true)


func _exit_tree() -> void:
	if not _done:
		get_tree().paused = _was_paused
