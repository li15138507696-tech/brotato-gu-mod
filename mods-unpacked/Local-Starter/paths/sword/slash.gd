extends Node2D

var life=0.18
func _ready():
    z_index=120
func _process(delta):
    life-=delta
    if life<=0: queue_free()
    else: update()
func _draw():
    var alpha = clamp(life / 0.18, 0.0, 1.0)
    var progress = 1.0 - alpha
    var sweep = -0.38 + progress * 0.64
    var center = Vector2(-30.0 + progress * 18.0, 0)
    var rim = 53.0 + progress * 21.0
    _draw_crescent(center, sweep, rim, 17.0, Color(0.16, 0.72, 1.0, alpha * 0.54))
    _draw_crescent(center, sweep, rim - 3.0, 6.0, Color(0.84, 0.99, 1.0, alpha))
    draw_arc(center, rim + 1.0, sweep + 0.1, sweep + 0.56, 9, Color(1.0, 0.88, 0.45, alpha), 1.8, true)
    for shard_index in range(5):
        var heading = sweep - 0.88 + shard_index * 0.43
        var ray = Vector2.RIGHT.rotated(heading)
        var tangent = Vector2(-ray.y, ray.x)
        var point = center + ray * (rim + 5.0 + progress * (11.0 + shard_index * 2.0)) + tangent * progress * 10.0
        draw_colored_polygon(PoolVector2Array([point + ray * 4.0, point - ray * 3.0 + tangent * 2.0, point - ray * 5.0 - tangent * 4.0]), Color(0.22, 0.69, 0.83, alpha * 0.85))

func _draw_crescent(center: Vector2, sweep: float, rim: float, width: float, tint: Color) -> void:
    for segment_index in range(18):
        var start = float(segment_index) / 18.0
        var finish = float(segment_index + 1) / 18.0
        var start_ray = Vector2.RIGHT.rotated(sweep - 1.22 + start * 2.44)
        var end_ray = Vector2.RIGHT.rotated(sweep - 1.22 + finish * 2.44)
        var outer_start = center + start_ray * rim
        var outer_end = center + end_ray * rim
        var inner_start = center + start_ray * (rim - width * sin(PI * start))
        var inner_end = center + end_ray * (rim - width * sin(PI * finish))
        if segment_index > 0:
            draw_colored_polygon(PoolVector2Array([outer_start, outer_end, inner_start]), tint)
        if segment_index < 17:
            draw_colored_polygon(PoolVector2Array([inner_start, outer_end, inner_end]), tint)

