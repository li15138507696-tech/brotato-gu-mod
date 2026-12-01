extends Node

class LightningFX:
    extends Node2D
    var t=0.0
    var stake_texture=null
    var anchors=[Vector2(-220,-90),Vector2(220,-55),Vector2(-45,160)]
    var pairs=[[0,1],[1,2],[2,0]]
    var starts=[0.75,1.72,2.69]
    func _ready():
        var img=Image.new()
        if img.load("res://mods-unpacked/Local-Starter/preview-assets/thunder_stake.png")==OK:
            stake_texture=ImageTexture.new()
            stake_texture.create_from_image(img,0)
    func light_line(a,b,color,width):
        draw_line(a,b,Color(color.r,color.g,color.b,color.a*0.07),width*4.0,false)
        draw_line(a,b,Color(color.r,color.g,color.b,color.a*0.20),width*2.0,false)
        draw_line(a,b,color,width,false)
    func _draw():
        var fade=clamp((5.2-t)/0.45,0,1)
        var active=-1
        var phase=0.0
        for i in range(3):
            var age=t-starts[i]
            if age>=0.0 and age<0.83:
                active=i
                phase=age
        # Broken ground and heavy shadows establish each anchor before it charges.
        for i in range(3):
            var age=t-(0.08+i*0.18)
            if age<0: continue
            var show=clamp(age/0.20,0,1)*fade
            var p=anchors[i]
            draw_set_transform(p,0,Vector2(1,0.35))
            draw_circle(Vector2.ZERO,50,Color(0.035,0.03,0.06,show*0.3))
            draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
            for j in range(5):
                var a=float(j)*1.42+i*0.8
                var d=Vector2(cos(a),sin(a)*0.55)
                var mid=p+d*(18+j*2)+Vector2(3,-2)
                draw_polyline(PoolVector2Array([p+d*8,mid,p+d*(39+j*3)]),Color(0.15,0.13,0.17,show*0.7),2.0,false)
                if age<0.35: draw_circle(p+d*(30+age*45)+Vector2(0,-age*25),4+j%2,Color(0.35,0.31,0.32,show*(0.35-age)*0.38))
        # Exactly one directed lane is active, and there is an interval between lanes.
        if active>=0:
            var source=anchors[pairs[active][0]]
            var sink=anchors[pairs[active][1]]
            var dir=(sink-source).normalized()
            var normal=Vector2(-dir.y,dir.x)
            var opacity=clamp((0.83-phase)/0.16,0,1)*fade
            var reveal=clamp(phase/0.28,0,1)
            for j in range(20):
                var u=float(j)/20.0
                if u>reveal: continue
                var p=source.linear_interpolate(sink,u)
                var q=source.linear_interpolate(sink,min(u+0.030,reveal))
                var mix=Color(0.30,0.85,1.0,0.62*opacity).linear_interpolate(Color(0.74,0.36,1.0,0.62*opacity),u)
                draw_line(p,q,mix,5.0,false)
                if j%4==1:
                    draw_line(p-normal*8,p+dir*7,mix,1.5,false)
                    draw_line(p+normal*8,p+dir*7,mix,1.5,false)
            if phase>=0.30:
                var travel=clamp((phase-0.30)/0.34,0,1)
                var pulse=clamp((0.78-phase)/0.18,0,1)*opacity
                var reached=source.linear_interpolate(sink,travel)
                light_line(source,reached,Color(0.44,0.72,1.0,pulse*0.32),5.0)
                # A narrow traveling pulse with a segmented wake; the route stays straight.
                for j in range(9):
                    var u=travel-float(j)*0.055
                    if u<0 or u>1: continue
                    var v=max(0.0,u-0.042)
                    var c=Color(0.50,0.90,1.0,pulse*(1.0-float(j)/10.0)) .linear_interpolate(Color(0.75,0.55,1.0,pulse*(1.0-float(j)/10.0)),u)
                    var p=source.linear_interpolate(sink,u)+normal*sin(float(j)*2.1+float(int(t*25)))*4
                    var q=source.linear_interpolate(sink,v)-normal*sin(float(j)*1.7+float(int(t*25)))*4
                    light_line(p,q,c,7.0)
                if travel>0.30 and travel<0.72:
                    var p=source.linear_interpolate(sink,travel)
                    for side in [-1,1]:
                        var branch=PoolVector2Array([p,p+normal*side*20+dir*9,p+normal*side*28+dir*26])
                        draw_polyline(branch,Color(0.63,0.78,1.0,pulse*0.65),2.0,false)
        # Anchors retain their artwork; small core highlights encode polarity.
        for i in range(3):
            var age=t-(0.08+i*0.18)
            if age<0: continue
            var show=clamp(age/0.20,0,1)*fade
            var p=anchors[i]
            var lift=max(0.0,1.0-age/0.20)*24
            if stake_texture!=null:
                draw_texture_rect(stake_texture,Rect2(p+Vector2(-56,-104-lift),Vector2(112,112)),false,Color(1,1,1,show))
            var color=Color(1.0,0.63,0.18,0.75*show)
            if active>=0 and pairs[active][0]==i: color=Color(0.25,0.95,1.0,show)
            if active>=0 and pairs[active][1]==i: color=Color(0.78,0.40,1.0,show)
            var core=p+Vector2(0,-85-lift)
            draw_circle(core,11,Color(color.r,color.g,color.b,color.a*0.12))
            draw_circle(core,4.2,color)
            draw_circle(core+Vector2(-1,-1),1.5,Color(1,1,1,color.a*0.8))
            # Sequential battery marks, then sparks return along separate radial leads.
            var charge=t-(3.69+i*0.14)
            if charge>=0 and charge<0.62:
                for k in range(3):
                    if charge>k*0.09:
                        draw_line(p+Vector2(-12+k*8,-31),p+Vector2(-12+k*8,-24),Color(0.53,0.88,1.0,show*0.9),3.0,false)
            if t>=4.12 and t<4.62:
                var progress=clamp((t-4.12-i*0.05)/0.32,0,1)
                if progress>0 and progress<1:
                    var from=p.linear_interpolate(Vector2.ZERO,max(0,progress-0.16))
                    var to=p.linear_interpolate(Vector2.ZERO,progress)
                    light_line(from,to,Color(0.55,0.83,1.0,fade*0.75),2.5)
        # All radial leads converge on the actual center, not on a triangle edge.
        var burst=t-4.45
        if burst>=0 and burst<0.5:
            var alpha=clamp(1.0-burst/0.5,0,1)*fade
            draw_set_transform(Vector2.ZERO,0,Vector2(1,0.48))
            for r in [90,55,25]: draw_circle(Vector2.ZERO,r,Color(0.40,0.60,1.0,alpha*0.11))
            draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
            for i in range(7):
                var a=float(i)*2.399+0.2
                var dir=Vector2(cos(a),sin(a)*0.58)
                var n=Vector2(-dir.y,dir.x)
                var length=180+float((i*31)%64)+burst*35
                var pts=PoolVector2Array([Vector2.ZERO,dir*length*0.36+n*15,dir*length*0.62-n*13,dir*length])
                draw_polyline(pts,Color(0.39,0.65,1.0,alpha*0.22),16.0,false)
                draw_polyline(pts,Color(0.72,0.88,1.0,alpha*0.95),4.0,false)
                var fork=PoolVector2Array([pts[2],pts[2]+dir*24+n*24,pts[2]+dir*40+n*31])
                draw_polyline(fork,Color(0.58,0.78,1.0,alpha*0.8),2.5,false)
            draw_circle(Vector2.ZERO,13,Color(0.88,0.96,1.0,alpha))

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
    image.save_png("user://lightning-preview-v5/frame-%04d.png" % frame)
    frame += 1
    if frame >= 105:
        active = false
        var f = File.new()
        f.open("user://lightning-preview-v5-result.txt", File.WRITE)
        f.store_line("AUDIO_DRIVER_REQUESTED Dummy; command_line=" + str(OS.get_cmdline_args()))
        f.store_line("MASTER_MUTED " + str(AudioServer.is_bus_mute(0)))
        f.store_line("RESULT frames=%d duration=5.20 native_combat=true" % frame)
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
    if fx.stake_texture == null:
        get_tree().quit(3)
        return
    fx.global_position = player.global_position
    fx.z_index = 100
    Directory.new().make_dir_recursive("user://lightning-preview-v5")
    fx.update()
    yield(get_tree(), "idle_frame")
    active = true

