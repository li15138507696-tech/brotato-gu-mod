extends Node

class LightningFX:
    extends Node2D
    var t = 0.0
    var head_texture = null
    var tide_texture = null
    func _ready():
        head_texture = read_texture("res://mods-unpacked/Local-Starter/preview-assets/thunder_jiao.png")
        tide_texture = read_texture("res://mods-unpacked/Local-Starter/preview-assets/thunder_tide.png")
    func read_texture(path):
        var img = Image.new()
        if img.load(path) != OK:
            push_error("Preview asset failed to load: " + path)
            return null
        var tex = ImageTexture.new()
        tex.create_from_image(img, 0)
        return tex
    func beast_position(index, time):
        var v = clamp(time,0.0,3.45)
        var side = 1.0 if index == 0 else -1.0
        var approach = smoothstep(2.40,3.36,v)
        var orbit = Vector2(cos(v*1.52+index*PI)*235.0, sin(v*1.52+index*PI)*112.0)
        var lunge = Vector2(side*(115.0-120.0*approach), side*(74.0-68.0*approach))
        return orbit.linear_interpolate(lunge,smoothstep(2.0,3.36,v)) + Vector2(0,12)
    func glow(points, width, alpha):
        draw_polyline(points,Color(0.23,0.20,1.0,alpha*0.10),width*4.5,true)
        draw_polyline(points,Color(0.36,0.41,1.0,alpha*0.24),width*2.2,true)
        draw_polyline(points,Color(0.63,0.76,1.0,alpha*0.8),width,true)
    func _draw():
        var fade=clamp((4.5-t)/0.75,0.0,1.0)
        var enter=clamp(t/0.5,0.0,1.0)
        # Two counter-flowing textured ground layers, below the figures.
        if tide_texture != null:
            for layer in range(2):
                var sc=1.0 if layer==0 else 0.72
                draw_set_transform(Vector2(0,24), t*(0.09 if layer==0 else -0.13), Vector2(1,0.58)*sc)
                draw_texture_rect(tide_texture,Rect2(-350,-260,700,520),false,Color(0.70,0.76,1.0,(0.44 if layer==0 else 0.22)*fade*enter))
            draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
        # Irregular animated paths on the tide, not fixed glyphs.
        for i in range(12):
            var phase=t*2.8+i*1.91
            var x=sin(phase*0.43+i)*250
            var y=cos(phase*0.37+i*1.2)*102+24
            var pulse=pow(max(0.0,sin(phase)),4)*fade*enter
            var p=PoolVector2Array([Vector2(x-25,y+3),Vector2(x-9,y-4),Vector2(x+2,y+2),Vector2(x+20,y-7)])
            if pulse>0.03: glow(p,1.5,pulse*0.7)
        if t < 3.65:
            for index in range(2):
                draw_beast(index,fade*enter)
        # Converged beasts release a branching overhead strike and a broken corona.
        var age=t-3.30
        if age>=0.0:
            var impact=clamp(1.0-age/1.0,0.0,1.0)
            draw_set_transform(Vector2(0,20),0,Vector2(1,0.48))
            for r in [210,145,75]: draw_circle(Vector2.ZERO,r,Color(0.37,0.40,1.0,impact*0.07))
            var radius=35+age*225
            for i in range(9):
                var a=i*0.74+0.17
                draw_arc(Vector2.ZERO,radius*(0.87+0.13*sin(i*5.0)),a,a+0.42+0.12*sin(i),12,Color(0.52,0.66,1.0,impact*0.68),3.0,true)
            draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
            if age<0.45:
                var flick=1.0 if age<0.14 else (0.45-age)*2.0
                var strike=PoolVector2Array([Vector2(-65,-320),Vector2(-35,-260),Vector2(-48,-205),Vector2(-6,-145),Vector2(-17,-92),Vector2(8,-42),Vector2(0,18)])
                # Dim, tapered filaments feather the upper endpoint into space.
                for k in range(3):
                    var tip=Vector2(-65+(k-1)*27,-320)
                    glow(PoolVector2Array([tip+Vector2((k-1)*13,-48),tip+Vector2((k-1)*5,-21),Vector2(-65,-320)]),2.0,flick*0.22)
                draw_circle(Vector2(-65,-322),23,Color(0.40,0.43,1.0,flick*0.05))
                glow(strike,17,flick)
                if age<0.16: draw_polyline(strike,Color(0.94,0.98,1.0,flick),3.0,true)
                for i in range(5):
                    var start=strike[2+i]
                    var side=1 if i%2==0 else -1
                    glow(PoolVector2Array([start,start+Vector2(side*49,17),start+Vector2(side*70,10),start+Vector2(side*108,49),start+Vector2(side*145,43)]),2.6,flick)
            for i in range(14):
                var a=i*2.399
                var p=Vector2(cos(a)*(40+age*145),sin(a)*(24+age*68))+Vector2(0,20)
                var rise=max(0.0,age*(1.15-age))*55
                draw_circle(p,3,Color(0.06,0.05,0.12,impact*0.5))
                draw_colored_polygon(PoolVector2Array([p+Vector2(-4,-rise),p+Vector2(0,-rise-9),p+Vector2(7,-rise-4),p+Vector2(3,-rise+2)]),Color(0.56,0.55,0.82,impact*0.8))
    func draw_beast(index,alpha):
        var head=beast_position(index,t)
        var previous=beast_position(index,max(0.0,t-0.035))
        var heading=(head-previous).angle()
        if head.distance_to(previous)<0.01: heading=PI/2 if index==0 else -PI/2
        # One continuous polyline per layer: per-point opacity tapers the tail
        # without the overlapping antialiased end caps of individual segments.
        var spine=PoolVector2Array()
        var outer=PoolColorArray()
        var middle=PoolColorArray()
        var core=PoolColorArray()
        for j in range(20,-1,-1):
            var taper=1.0-float(j)/21.0
            var p=beast_position(index,max(0.0,t-float(j)*0.038))
            p+=Vector2(0,sin(float(int(t*25)+j*19+index*71))*5.0*taper)
            spine.append(p)
            outer.append(Color(0.23,0.20,1.0,alpha*taper*0.08))
            middle.append(Color(0.36,0.41,1.0,alpha*taper*0.20))
            core.append(Color(0.63,0.76,1.0,alpha*taper*0.58))
        draw_polyline_colors(spine,outer,34.0,false)
        draw_polyline_colors(spine,middle,16.0,false)
        draw_polyline_colors(spine,core,4.0,false)
        for j in [4,8,12,16]:
            var a=spine[j]
            var tip=a+Vector2((-1 if index==0 else 1)*(20+j),-16-j)
            glow(PoolVector2Array([a,a.linear_interpolate(tip,0.6)+Vector2(4,4),tip]),1.3,alpha*float(j)/20.0*0.7)
        if head_texture != null:
            draw_set_transform(head,heading,Vector2.ONE)
            draw_texture_rect(head_texture,Rect2(-155,-83,240,166),false,Color(1,1,1,alpha))
            draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
        # Forks flash at each advancing snout.
        if int(t*8+index*3)%4==0:
            var forward=Vector2.RIGHT.rotated(heading)
            var normal=Vector2(-forward.y,forward.x)
            for k in [-1,1]:
                glow(PoolVector2Array([head+forward*35,head+forward*55+normal*k*12,head+forward*75+normal*k*22]),1.6,alpha*0.8)

var fx
var frame = 0
var active = false
func _enter_tree():
    AudioServer.set_bus_mute(0, true)
func _ready():
    pause_mode = Node.PAUSE_MODE_PROCESS
    call_deferred("run")
func _process(_delta):
    if not active: return
    var image = get_viewport().get_texture().get_data()
    image.flip_y()
    image.save_png("user://lightning-preview-v4/frame-%04d.png" % frame)
    frame += 1
    if frame >= 91:
        active = false
        var f = File.new()
        f.open("user://lightning-preview-v4-result.txt", File.WRITE)
        f.store_line("AUDIO_DRIVER_REQUESTED Dummy; command_line=" + str(OS.get_cmdline_args()))
        f.store_line("MASTER_MUTED " + str(AudioServer.is_bus_mute(0)))
        f.store_line("RESULT frames=%d duration=4.50 native_combat=true" % frame)
        f.close()
        get_tree().quit()
        return
    fx.t = frame * 0.05
    fx.update()
func run():
    yield(get_tree().create_timer(3), "timeout")
    if not ProgressData.saved_run_state.get("has_run_state", false):
        get_tree().quit(1)
        return
    RunData.continue_current_run_in_shop()
    RunData.remove_all_weapons(0)
    get_tree().change_scene(RunData.get_shop_scene_path())
    yield(get_tree().create_timer(1), "timeout")
    get_tree().paused = false
    get_tree().current_scene._on_GoButton_pressed(0)
    yield(get_tree().create_timer(2), "timeout")
    var battle = get_tree().current_scene
    if not battle is Main:
        get_tree().quit(2)
        return
    get_tree().paused = false
    battle._entity_spawner.set_physics_process(false)
    for enemy in battle._entity_spawner.get_all_enemies(false).duplicate():
        if is_instance_valid(enemy) and not enemy.dead: enemy.despawn()
    var player = battle._players[0]
    for offset in [Vector2(-125, 20), Vector2(130, 35), Vector2(35, 110)]:
        var enemy = battle._entity_spawner.spawn_entity(load("res://entities/units/enemies/enemy.tscn"), EntitySpawner.SpawnEntityArgs.new(player.global_position + offset, EntityType.ENEMY))
        if is_instance_valid(enemy):
            enemy.set_process(false)
            enemy.set_physics_process(false)
    fx = LightningFX.new()
    battle.add_child(fx)
    if fx.head_texture == null or fx.tide_texture == null:
        get_tree().quit(3)
        return
    fx.global_position = player.global_position
    fx.z_index = 100
    Directory.new().make_dir_recursive("user://lightning-preview-v4")
    fx.update()
    yield(get_tree(), "idle_frame")
    active = true

