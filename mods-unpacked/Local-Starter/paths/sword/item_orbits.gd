extends Node

const COMBO=preload("res://mods-unpacked/Local-Starter/paths/sword/combo.gd")
var sprites={}
var elapsed=0.0
func _process(delta):
    var scene=get_tree().current_scene
    if not scene is Main: return
    elapsed+=delta
    for player in scene._players:
        if not is_instance_valid(player): continue
        for entry in [[COMBO.SHARP,"whetstone_gu.png"],[COMBO.SHEATH,"scabbard_gu.png"]]:
            var key=str(player.player_index)+entry[0]
            if COMBO.owned(entry[0],player.player_index):
                if not sprites.has(key) or not is_instance_valid(sprites[key]):
                    var sprite=Sprite.new()
                    sprite.name=entry[0]+"_orbit"
                    sprite.texture=COMBO.texture(entry[1])
                    if sprite.texture!=null:
                        var factor=70.0/max(sprite.texture.get_width(),sprite.texture.get_height())
                        sprite.scale=Vector2(factor,factor)
                    sprite.z_index=100
                    player.add_child(sprite)
                    sprites[key]=sprite
                var angle=elapsed*0.8+(PI if entry[0]==COMBO.SHEATH else 0.0)
                sprites[key].position=Vector2(cos(angle)*120,sin(angle)*80)
            elif sprites.has(key):
                if is_instance_valid(sprites[key]): sprites[key].queue_free()
                sprites.erase(key)

