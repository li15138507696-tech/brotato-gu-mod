extends Node2D

var life=0.18
func _ready():
    z_index=120
func _process(delta):
    life-=delta
    if life<=0: queue_free()
    else: update()
func _draw():
    var color=Color(1.0,0.86,0.5,life/0.18)
    draw_line(Vector2(-30,-22),Vector2(30,22),color,4.0,true)
    draw_line(Vector2(-30,22),Vector2(30,-22),color,4.0,true)
