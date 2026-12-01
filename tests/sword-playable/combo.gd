extends Reference

const SHARP="item_sword_diagnostic_sharpener"
const SHEATH="item_sword_diagnostic_scabbard"
const ROOT="res://mods-unpacked/Local-Starter/sword-assets/"

static func owned(id, index):
    return RunData.get_nb_item(Keys.generate_hash(id),index)>0

static func complete(index):
    return owned(SHARP,index) and owned(SHEATH,index)

static func texture(file):
    var img=Image.new()
    if img.load(ROOT+file)!=OK: return null
    var cropped=img.get_rect(img.get_used_rect())
    var tex=ImageTexture.new()
    tex.create_from_image(cropped,0)
    return tex

static func make_item(id, title, file, description, sharp):
    var item=load("res://mods-unpacked/Local-Starter/sword/"+("sharp_item.tres" if sharp else "sheath_item.tres"))
    item.my_id=id
    item.name=title
    item.tier=1
    item.max_nb=1
    var icon=texture(file)
    if icon!=null: item.icon=icon
    item.tags=[]
    var desc=load("res://mods-unpacked/Local-Starter/content/items/lightning_wing_description.tres").duplicate(true)
    desc.text_key=description+" 集齐剑蛊、砺锋蛊、归鞘蛊：万剑归宗，每三轮完整归剑后召出扇形剑阵齐射。"
    item.effects=[desc]
    if sharp: item.effects=[load("res://mods-unpacked/Local-Starter/sword/sharp_stat.tres"),desc]
    item._generate_hashes()
    return item

static func recipe():
    return {"killer_move_id":"sword_combo_diagnostic", "killer_move_name":"万剑归宗", "required_gu":[{"gu_id":"weapon_sword_diagnostic","count":1},{"gu_id":SHARP,"count":1},{"gu_id":SHEATH,"count":1}], "optional_gu":[], "path":"sword", "killer_move_type":"orbit", "unlock_condition":{}, "cooldown":0, "effect_scene":"", "effect_script":"", "dao_mark_bonus":{}, "canon_status":"diagnostic", "source_chapters":[]}
