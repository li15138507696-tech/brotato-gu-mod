extends CanvasLayer

const GU_STATE = preload("res://mods-unpacked/Local-Starter/systems/gu_master/state.gd")
const CULTIVATION = preload("res://mods-unpacked/Local-Starter/systems/cultivation/state.gd")
const BASE_THEME = preload("res://resources/themes/base_theme.tres")
const HUD_POSITION = Vector2(14, 12)
const HUD_SIZE = Vector2(474, 171)
const TITLE_FONT_SIZE = 21
const NOTICE_DURATION = 2.2

var _panel: Control
var _title: Label
var _track: ColorRect
var _fill: ColorRect
var _status: Label
var _notice: Label
var _notice_left = 0.0
var _player_index = -1
var _scene: Main
var _orb_material: ShaderMaterial
var _rows = []
var _hp_bar = {}
var _xp_bar = {}
var _native_margin_saved = {}
const ASSET_ROOT = "res://mods-unpacked/Local-Starter/assets/hud/"
const ORB_SHADER = """shader_type canvas_item;
uniform float fill_ratio = 0.0;
uniform vec4 essence_color : hint_color = vec4(0.2, 0.7, 0.4, 1.0);
uniform float dimmed = 0.0;
void fragment() {
    vec2 p = UV - vec2(0.5);
    float mask = 1.0 - smoothstep(0.425, 0.44, length(p));
    float wave = sin(UV.x * 13.0 + TIME * 2.0) * 0.012;
    float surface = 1.0 - fill_ratio + wave;
    float liquid = smoothstep(surface - 0.012, surface + 0.012, UV.y) * step(0.001, fill_ratio);
    vec3 glass = vec3(0.035, 0.045, 0.05);
    float luminance = dot(essence_color.rgb, vec3(0.2126, 0.7152, 0.0722));
    vec3 vivid = clamp(mix(vec3(luminance), essence_color.rgb, 1.35), vec3(0.0), vec3(1.0));
    vec3 depth = vivid * mix(1.28, 0.72, UV.y);
    float arc_outer = exp(-pow((length((UV - vec2(0.50, 0.50)) * vec2(1.0, 1.12)) - 0.32) * 48.0, 2.0));
    float arc_inner = exp(-pow((length((UV - vec2(0.50, 0.50)) * vec2(1.0, 1.12)) - 0.255) * 55.0, 2.0));
    float upper_left = (1.0 - smoothstep(0.40, 0.56, UV.x)) * (1.0 - smoothstep(0.43, 0.58, UV.y));
    vec3 highlight_tint = clamp(mix(vivid * 1.35, vec3(1.0), 0.25), vec3(0.0), vec3(1.0));
    vec3 highlights = highlight_tint * (arc_outer * 0.70 + arc_inner * 0.42) * upper_left * liquid;
    vec3 color = mix(glass, depth, liquid) + highlights;
    color *= mix(1.0, 0.38 + 0.10 * sin(TIME * 5.0), dimmed);
    COLOR = vec4(color, mask);
}"""


func _ready() -> void:
	name = "CultivationHud"
	layer = 60


func _process(delta: float) -> void:
	var scene = get_tree().current_scene
	var index = _displayed_player(scene)
	if scene != _scene or index != _player_index:
		_notice_left = 0.0
		_scene = scene if scene is Main else null
		_player_index = index
	if index < 0:
		if is_instance_valid(_panel):
			_panel.hide()
		return
	if not is_instance_valid(_panel):
		_build()
	var runtime = get_parent().get_node_or_null("CultivationRuntime")
	if is_instance_valid(runtime) and not runtime.is_connected("notice_emitted", self, "_on_notice"):
		runtime.connect("notice_emitted", self, "_on_notice")
	_panel.show()
	_integrate_native_hud(scene, index)
	_panel.rect_position = _panel_position(scene)
	var cult = GU_STATE.get_state(index).cultivation
	var active = cult.awakened and not cult.legacy
	_update_vitals(scene, index)
	for row in _rows:
		row.container.visible = active
	_status.visible = active
	_orb_material.set_shader_param("dimmed", 0.0 if active else 1.0)
	var english = TranslationServer.get_locale().begins_with("en")
	if cult.legacy:
		_title.text = "Fang Yuan · Legacy" if english else "方源 · 传承模式"
		_notice_left = 0.0
	elif not cult.awakened:
		_title.text = "Fang Yuan · Unawakened" if english else "方源 · 尚未开窍"
	else:
		_update_essence(cult)
	_notice_left = max(0.0, _notice_left - delta)
	_notice.visible = _notice_left > 0.0
	if _notice.visible:
		_notice.modulate.a = min(1.0, _notice_left / 0.35)


func _displayed_player(scene) -> int:
	if scene is Main:
		for player in scene._players:
			if is_instance_valid(player) and not player.dead and GU_STATE.is_gu_master(player.player_index):
				return player.player_index
	return -1


func _integrate_native_hud(scene: Main, index: int) -> void:
	if not is_instance_valid(scene) or index < 0:
		return
	if "_players_ui" in scene and index < scene._players_ui.size():
		var player_ui = scene._players_ui[index]
		if player_ui != null:
			if is_instance_valid(player_ui.life_bar) and player_ui.life_bar.visible:
				player_ui.life_bar.visible = false
			if is_instance_valid(player_ui.xp_bar) and player_ui.xp_bar.visible:
				player_ui.xp_bar.visible = false
	var native_column = scene.get_node_or_null("UI/HUD/LifeContainerP%d" % (index + 1))
	if is_instance_valid(native_column):
		var col_id = native_column.get_instance_id()
		if not _native_margin_saved.has(col_id):
			_native_margin_saved[col_id] = native_column.margin_top
		var wanted_top = HUD_POSITION.y + HUD_SIZE.y + 8.0
		if not is_equal_approx(native_column.margin_top, wanted_top):
			native_column.margin_top = wanted_top
		_notice.rect_position.x = max(6.0, native_column.margin_right - HUD_POSITION.x + 8.0)


func _panel_position(_scene: Main) -> Vector2:
	return HUD_POSITION


func _update_vitals(scene: Main, index: int) -> void:
	if _hp_bar.empty() or _xp_bar.empty():
		return
	var player = null
	for candidate in scene._players:
		if is_instance_valid(candidate) and candidate.player_index == index:
			player = candidate
			break
	if is_instance_valid(player):
		var cur_hp = int(max(0, player.current_stats.health))
		var max_hp = int(max(1, player.max_stats.health))
		_set_bar(_hp_bar, float(cur_hp), float(max_hp))
		var shield = int(player._hit_protection) if "_hit_protection" in player else 0
		_hp_bar.number.text = ("%d/%d +%d" % [cur_hp, max_hp, shield]) if shield > 0 else ("%d/%d" % [cur_hp, max_hp])
	var level = 0
	if index < RunData.players_data.size():
		level = int(RunData.players_data[index].current_level)
	var xp_ratio = 0.0
	if "_players_ui" in scene and index < scene._players_ui.size() and scene._players_ui[index] != null and is_instance_valid(scene._players_ui[index].xp_bar):
		xp_ratio = clamp(float(scene._players_ui[index].xp_bar.value) / 100.0, 0.0, 1.0)
	_xp_bar.fill.rect_size = Vector2(_xp_bar.track.rect_size.x * xp_ratio, _xp_bar.track.rect_size.y)
	_xp_bar.number.text = "LV.%d" % level


func _build() -> void:
	_panel = Control.new()
	_panel.rect_position = HUD_POSITION
	_panel.rect_size = HUD_SIZE
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)
	var font = BASE_THEME.default_font.duplicate()
	font.size = 19
	font.outline_size = 2
	var title_font = font.duplicate()
	title_font.size = TITLE_FONT_SIZE
	_hp_bar = _make_wide_bar(3, Color("c92a2a"), Color("ff8787"), font)
	_xp_bar = _make_wide_bar(27, Color("2b8a3e"), Color("8ce99a"), font)
	var orb = ColorRect.new()
	orb.rect_position = Vector2(3, 54)
	orb.rect_size = Vector2(78, 78)
	orb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader = Shader.new()
	shader.code = ORB_SHADER
	_orb_material = ShaderMaterial.new()
	_orb_material.shader = shader
	orb.material = _orb_material
	_panel.add_child(orb)
	_add_texture(_panel, "orb_frame.png", orb.rect_position, orb.rect_size)
	for spec in [[54, Color("1c7ed6"), Color("4dabf7")], [75, Color("228b3b"), Color("69db7c")], [96, Color("7d22bf"), Color("cc5de8")]]:
		_rows.append(_make_bar(spec[0], spec[1], spec[2], font))
	_track = _rows[0].track
	_fill = _rows[0].fill
	_status = _make_label(_panel, Vector2(90, 117), 381, font)
	_status.add_color_override("font_color", Color("ff6b6b"))
	_add_texture(_panel, "ink_banner.png", Vector2(0, 138), Vector2(369, 33))
	_title = _make_label(_panel, Vector2(12, 140), 348, title_font)
	_notice = _make_label(_panel, Vector2(6, 177), 468, font)
	_notice.add_color_override("font_color", Color(1.0, 0.88, 0.62))
	_notice.hide()


func _make_wide_bar(y: float, color: Color, number_color: Color, font: DynamicFont) -> Dictionary:
	var container = Control.new()
	container.rect_position = Vector2(3, y)
	container.rect_size = Vector2(465, 21)
	container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(container)
	var track = ColorRect.new()
	track.rect_position = Vector2(9, 3)
	track.rect_size = Vector2(306, 15)
	track.color = Color(0.05, 0.04, 0.04, 0.95)
	track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	container.add_child(track)
	var fill = ColorRect.new()
	fill.color = color
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	track.add_child(fill)
	_add_texture(container, "bar_frame.png", Vector2.ZERO, Vector2(324, 21))
	var number = _make_label(container, Vector2(330, -2), 135, font)
	number.add_color_override("font_color", number_color)
	return {"container": container, "track": track, "fill": fill, "number": number}


func _add_texture(parent: Control, file: String, point: Vector2, size: Vector2) -> void:
	var image = Image.new()
	if image.load(ASSET_ROOT + file) != OK:
		return
	var texture = ImageTexture.new()
	texture.create_from_image(image, 0)
	var rect = TextureRect.new()
	rect.texture = texture
	rect.expand = true
	rect.rect_position = point
	rect.rect_size = size
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(rect)


func _make_bar(y: float, color: Color, number_color: Color, font: DynamicFont) -> Dictionary:
	var container = Control.new()
	container.rect_position = Vector2(90, y)
	container.rect_size = Vector2(381, 20)
	container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(container)
	var track = ColorRect.new()
	track.rect_position = Vector2(12, 5)
	track.rect_size = Vector2(207, 11)
	track.color = Color(0.035, 0.025, 0.02, 0.95)
	track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	container.add_child(track)
	var fill = ColorRect.new()
	fill.color = color
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	track.add_child(fill)
	_add_texture(container, "bar_frame.png", Vector2.ZERO, Vector2(231, 20))
	var number = _make_label(container, Vector2(237, -3), 144, font)
	number.add_color_override("font_color", number_color)
	return {"container": container, "track": track, "fill": fill, "number": number}


func _make_label(parent: Control, point: Vector2, width: float, font: DynamicFont) -> Label:
	var label = Label.new()
	label.rect_position = point
	label.rect_size.x = width
	label.clip_text = true
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_font_override("font", font)
	label.add_color_override("font_color_shadow", Color(0, 0, 0, 0.9))
	label.add_constant_override("shadow_offset_x", 2)
	label.add_constant_override("shadow_offset_y", 2)
	parent.add_child(label)
	return label


func _set_title(title: String) -> void:
	if _title.text == title:
		return
	var font = _title.get_font("font") as DynamicFont
	font.size = TITLE_FONT_SIZE
	while font.size > 12 and font.get_string_size(title).x > _title.rect_size.x:
		font.size -= 1
	_title.text = title


func _set_bar(row: Dictionary, value: float, target: float) -> void:
	row.fill.rect_size = Vector2(row.track.rect_size.x * clamp(value / max(1.0, target), 0.0, 1.0), row.track.rect_size.y)
	row.number.text = "%d/%d" % [int(value), int(target)]


func _update_essence(cult: Dictionary) -> void:
	var rank = int(clamp(cult.zhuanshu, 1, 5))
	var stage = int(clamp(cult.jieduan, 1, 4))
	var effective = int(clamp(stage + int(cult.temp_jieduan_bonus), 1, 4))
	var english = TranslationServer.get_locale().begins_with("en")
	var essence_name = CULTIVATION.get_essence_color_name(rank, effective, english)
	var ranks = ["", "一转", "二转", "三转", "四转", "五转"]
	var title = "R%d %s · %s" % [rank, CULTIVATION.JIEDUAN_NAMES_EN[stage], essence_name] if english else "%s%s · %s" % [ranks[rank], CULTIVATION.JIEDUAN_NAMES[stage], essence_name]
	_set_title(title)
	var ratio = clamp(cult.zhenyuan / max(1.0, cult.zuida_zhenyuan), 0.0, 1.0)
	_orb_material.set_shader_param("fill_ratio", ratio)
	_orb_material.set_shader_param("essence_color", CULTIVATION.get_essence_color(rank, effective))
	_orb_material.set_shader_param("dimmed", 1.0 if cult.depleted_timer > 0.0 else 0.0)
	_set_bar(_rows[0], cult.zhenyuan, cult.zuida_zhenyuan)
	_set_bar(_rows[1], cult.xiulian_current, cult.xiulian_target)
	var path_id = str(cult.main_path)
	if path_id == "":
		var best_proficiency = -1.0
		for weapon in RunData.get_player_weapons_ref(_player_index):
			if not is_instance_valid(weapon):
				continue
			var weapon_path = GU_STATE.get_weapon_path(weapon.weapon_id)
			if weapon_path == "" and weapon.weapon_id == "weapon_ri_myriad_self":
				weapon_path = "strength"
			if weapon_path != "" and float(cult.proficiency.get(weapon_path, 0.0)) > best_proficiency:
				path_id = weapon_path
				best_proficiency = float(cult.proficiency.get(weapon_path, 0.0))
		if path_id == "":
			path_id = "sword"
	var value = float(cult.proficiency.get(path_id, 0.0))
	var cap = max(CULTIVATION.get_proficiency_cap(cult), value)
	var target = cap
	for milestone in CULTIVATION.PROFICIENCY_STAGES:
		if float(milestone.threshold) > value and float(milestone.threshold) > 1.0:
			target = min(cap, float(milestone.threshold))
			break
	_set_bar(_rows[2], value, target)
	var pressure = int(clamp(float(cult.yali) / 40.0 * 100.0, 0.0, 100.0)) if int(cult.tizhi_id) > 0 else 0
	var pressure_label = "Pressure %d%% · " % pressure if english else "压力%d%% · " % pressure
	var stone_label = ("[R]%.1fs" % cult.stone_cooldown) if cult.stone_cooldown > 0.0 else ("[R]OK" if english else "[R]就绪")
	_status.text = pressure_label + stone_label
	if int(cult.temp_jieduan_bonus) > 0:
		_status.text += (" · Liquor+%d" if english else " · 酒虫+%d") % int(cult.temp_jieduan_bonus)
	elif CULTIVATION.get_equipped_liquor_worm_rank(_player_index) > 0:
		_status.text += " · Upgrade Liquor" if english else " · 酒虫待升"
	if cult.depleted_timer > 0.0:
		_status.text += " · Low" if english else " · 枯竭"


func _on_notice(player_index: int, message: String) -> void:
	if player_index == _player_index and is_instance_valid(_notice):
		_notice.text = tr(message)
		var breakthrough = "质变" in message or "Breakthrough" in message
		_notice_left = max(NOTICE_DURATION, 4.5) if breakthrough else NOTICE_DURATION
		_notice.add_color_override("font_color", Color(1.0, 0.88, 0.42) if breakthrough else Color(0.95, 0.96, 0.90))
