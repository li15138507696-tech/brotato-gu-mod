extends Node

class LightningFX:
    extends Node2D
    var t=0.0
    var stake_texture=null
    var rail_texture=null
    var anchors=[Vector2(-220,-90),Vector2(220,-55),Vector2(-45,160)]
    var pairs=[[0,1],[1,2],[2,0]]
    var starts=[0.75,1.72,2.69]
    func _ready():
        var img=Image.new()
        if img.load("res://mods-unpacked/Local-Starter/preview-assets/thunder_stake.png")==OK:
            stake_texture=ImageTexture.new()
            stake_texture.create_from_image(img,0)
        var electric=Image.new()
        if electric.load("res://mods-unpacked/Local-Starter/preview-assets/rail_discharge.png")==OK:
            rail_texture=ImageTexture.new()
            rail_texture.create_from_image(electric,0)
    # Cropped source pixels reveal the same route from source to sink.
    func arc_strip(origin,heading,length,width,progress,tint,flip=false):
        if rail_texture==null or progress<=0.0: return
        var size=rail_texture.get_size()
        var portion=clamp(progress,0.001,1.0)
        draw_set_transform(origin,heading,Vector2(1,-1) if flip else Vector2.ONE)
        var feather=min(0.10,portion)
        var base=portion-feather
        if base>0.001:
            draw_texture_rect_region(rail_texture,Rect2(0,-width*0.5,length*base,width),Rect2(0,0,size.x*base,size.y),tint)
        for band in range(4):
            var x0=base+feather*float(band)/4.0
            var dx=feather/4.0
            var c=Color(tint.r,tint.g,tint.b,tint.a*(1.0-(float(band)+0.5)/4.0))
            draw_texture_rect_region(rail_texture,Rect2(length*x0,-width*0.5,length*dx,width),Rect2(size.x*x0,0,size.x*dx,size.y),c)
        draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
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
                var pulse=clamp((0.83-phase)/0.20,0,1)*opacity
                var length=source.distance_to(sink)
                var heading=dir.angle()
                var reached=source.linear_interpolate(sink,travel)
                # Low, wide overlapping washes give the ground reflected light.
                for width in [58.0,42.0,25.0]:
                    draw_line(source,reached,Color(0.30,0.52,1.0,pulse*0.035),width,false)
                var flicker=0.82+0.18*sin(t*45.0)
                var flip=int(t*25.0)%2==0
                arc_strip(source,heading,length,110,travel,Color(0.80,0.92,1.0,pulse*flicker),flip)
                arc_strip(source,heading,length,90,travel,Color(0.80,0.90,1.0,pulse*0.64),flip)
                arc_strip(source+normal*4,heading,length,110,travel,Color(0.62,0.46,1.0,pulse*0.30),not flip)
                # A shorter brighter packet moves independently over the branch veil.
                var from=max(0.0,travel-0.27)
                var packet_length=length*(travel-from)
                if packet_length>1:
                    arc_strip(source+dir*length*from,heading,packet_length,65,1.0,Color(0.88,0.95,1.0,pulse),not flip)
                # Organic branch fans flare only at energized contacts.
                if travel>0.06:
                    for side in [-1,1]:
                        arc_strip(source,heading+side*0.6,70,42,1.0,Color(0.48,0.87,1.0,pulse*0.48),side<0)
                if travel>0.78:
                    for side in [-1,1]:
                        arc_strip(sink,heading+PI+side*0.55,70,42,1.0,Color(0.76,0.58,1.0,pulse*0.50),side>0)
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
            if active>=0 and pairs[active][1]==i and phase>=0.64 and phase<0.76:
                var capflash=(1.0-(phase-0.64)/0.12)*show
                draw_circle(core,15,Color(0.70,0.84,1.0,capflash*0.15))
                draw_circle(core,6,Color(0.96,0.98,1.0,capflash*0.95))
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
        # Branch-texture overflow radiates briefly from the true convergence.
        var burst=t-4.45
        if burst>=0 and burst<0.52:
            var alpha=clamp(1.0-burst/0.52,0,1)*fade
            var expansion=clamp(burst/0.12,0.0,1.0)
            if burst<0.12:
                var flash=(1.0-burst/0.12)*fade
                draw_set_transform(Vector2.ZERO,0,Vector2(1,0.45))
                draw_circle(Vector2.ZERO,55,Color(0.62,0.78,1.0,flash*0.12))
                draw_circle(Vector2.ZERO,18,Color(0.91,0.96,1.0,flash*0.85))
                draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
            for i in range(7):
                var a=float(i)*2.399+0.2
                var length=(180+float((i*31)%55))*expansion
                var p=Vector2(cos(a)*5,sin(a)*3)
                arc_strip(p,a,length,115,1.0,Color(0.75,0.88,1.0,alpha*0.95),i%2==0)
                arc_strip(p,a+0.07,length*0.8,90,1.0,Color(0.90,0.96,1.0,alpha*0.78),i%2!=0)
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
    image.save_png("user://lightning-preview-v6/frame-%04d.png" % frame)
    frame += 1
    if frame >= 105:
        active = false
        var f = File.new()
        f.open("user://lightning-preview-v6-result.txt", File.WRITE)
        f.store_line("AUDIO_DRIVER_REQUESTED Dummy; command_line=" + str(OS.get_cmdline_args()))
        f.store_line("MASTER_MUTED " + str(AudioServer.is_bus_mute(0)))
        f.store_line("TEXTURES_OK preview-assets/thunder_stake.png preview-assets/rail_discharge.png")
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
    if fx.stake_texture == null or fx.rail_texture == null:
        get_tree().quit(3)
        return
    fx.global_position = player.global_position
    fx.z_index = 100
    Directory.new().make_dir_recursive("user://lightning-preview-v6")
    fx.update()
    yield(get_tree(), "idle_frame")
    active = true

