extends Reference

const SHARP = "item_ri_sword_sharpener"
const SHEATH = "item_ri_sword_scabbard"
const ROOT = "res://mods-unpacked/Local-Starter/paths/sword/assets/"

static func owned(item_id, player_index):
    return RunData.get_nb_item(Keys.generate_hash(item_id), player_index) > 0

static func complete(player_index):
    return owned(SHARP, player_index) and owned(SHEATH, player_index)

static func texture(file_name):
    var image = Image.new()
    if image.load(ROOT + file_name) != OK:
        return null
    var cropped = image.get_rect(image.get_used_rect())
    var texture = ImageTexture.new()
    texture.create_from_image(cropped, 0)
    return texture

