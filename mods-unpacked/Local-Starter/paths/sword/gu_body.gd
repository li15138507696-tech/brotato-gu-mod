extends Sprite

var elapsed = 0.0

func _ready():
    if not RunData.is_connected("ri_gu_equipment_changed",get_parent(),"combo_refresh"):
        RunData.connect("ri_gu_equipment_changed",get_parent(),"combo_refresh")
    var image = Image.new()
    if image.load("res://mods-unpacked/Local-Starter/paths/sword/assets/flying_sword.png") != OK:
        return
    var cropped = image.get_rect(image.get_used_rect())
    var sword_texture = ImageTexture.new()
    sword_texture.create_from_image(cropped, 0)
    texture = sword_texture
    scale = Vector2(120.0 / cropped.get_width(), 180.0 / cropped.get_width())
    z_index = 100

func _process(delta):
    elapsed += delta
    var weapon = get_parent()
    if not is_instance_valid(weapon._parent):
        return
    var weapons = weapon._parent.current_weapons
    var slot = weapons.find(weapon)
    if slot < 0:
        return
    var angle = elapsed * 0.8 + TAU * slot / max(weapons.size(), 1) - PI / 2.0
    global_position = weapon._parent.global_position + Vector2(cos(angle), sin(angle)) * (90.0 + sin(elapsed * 2.0) * 2.0)
    global_rotation = 0.0

