extends Node2D

const PLASMA = preload("res://mods-unpacked/Local-Starter/scenes/thunder_arc.gd")

var elapsed_time=0.0
var stake_texture=null
var rail_texture=null
var anchors=[Vector2(-220,-90),Vector2(220,-55),Vector2(-45,160)]
var pairs=[[0,1],[1,2],[2,0]]
var starts=[0.75,1.72,2.69]
func _ready():
    var img=Image.new()
    if img.load("res://mods-unpacked/Local-Starter/paths/lightning/assets/thunder_stake.png")==OK:
        stake_texture=ImageTexture.new()
        stake_texture.create_from_image(img,0)
    var electric=Image.new()
    if electric.load("res://mods-unpacked/Local-Starter/paths/lightning/assets/rail_discharge.png")==OK:
        rail_texture=ImageTexture.new()
        rail_texture.create_from_image(electric,0)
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
        var band_color=Color(tint.r,tint.g,tint.b,tint.a*(1.0-(float(band)+0.5)/4.0))
        draw_texture_rect_region(rail_texture,Rect2(length*x0,-width*0.5,length*dx,width),Rect2(size.x*x0,0,size.x*dx,size.y),band_color)
    draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
func light_line(angle,endpoint,color,width):
    draw_line(angle,endpoint,Color(color.r,color.g,color.b,color.a*0.07),width*4.0,false)
    draw_line(angle,endpoint,Color(color.r,color.g,color.b,color.a*0.20),width*2.0,false)
    draw_line(angle,endpoint,color,width,false)
func _draw():
    var fade=clamp((5.2-elapsed_time)/0.45,0,1)
    var active=-1
    var phase=0.0
    for lane_index in range(3):
        var age=elapsed_time-starts[lane_index]
        if age>=0.0 and age<0.83:
            active=lane_index
            phase=age
    for lane_index in range(3):
        var age=elapsed_time-(0.08+lane_index*0.18)
        if age<0: continue
        var show=clamp(age/0.20,0,1)*fade
        var point=anchors[lane_index]
        draw_set_transform(point,0,Vector2(1,0.35))
        draw_circle(Vector2.ZERO,50,Color(0.035,0.03,0.06,show*0.3))
        var receiving = lane_index % 2 == 1
        if active >= 0 and lane_index in pairs[active]:
            receiving = pairs[active][1] == lane_index
        var field = Color(0.46,0.31,1.0,show) if receiving else Color(1.0,0.58,0.17,show)
        var edge = Color(0.66,0.49,1.0,show) if receiving else Color(0.38,0.97,1.0,show)
        var wave = 0.5 + 0.5 * sin(elapsed_time * 8.0 + lane_index * 2.1)
        draw_circle(Vector2.ZERO,44.0 + wave * 4.0,Color(field.r,field.g,field.b,show*0.22))
        draw_arc(Vector2.ZERO,46.0,0.0,TAU,40,field,3.0,true)
        for sector in range(4):
            var phase_angle = elapsed_time * (1.5 if receiving else -1.5) + sector * TAU / 4.0
            draw_arc(Vector2.ZERO,34.0 + wave * 6.0,phase_angle,phase_angle + 0.88,12,edge,3.0,true)
        draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
        for detail_index in range(5):
            var angle=float(detail_index)*1.42+lane_index*0.8
            var direction=Vector2(cos(angle),sin(angle)*0.55)
            var mid=point+direction*(18+detail_index*2)+Vector2(3,-2)
            draw_polyline(PoolVector2Array([point+direction*8,mid,point+direction*(39+detail_index*3)]),Color(0.15,0.13,0.17,show*0.7),2.0,false)
            if age<0.35: draw_circle(point+direction*(30+age*45)+Vector2(0,-age*25),4+detail_index%2,Color(0.35,0.31,0.32,show*(0.35-age)*0.38))
    if active>=0:
        var source=anchors[pairs[active][0]]
        var sink=anchors[pairs[active][1]]
        var heading_delta = sink - source
        var dir = heading_delta.normalized() if heading_delta.length_squared() > 0.01 else Vector2.RIGHT
        var normal=Vector2(-dir.y,dir.x)
        var opacity=clamp((0.83-phase)/0.16,0,1)*fade
        var reveal=clamp(phase/0.28,0,1)
        for detail_index in range(20):
            var fraction=float(detail_index)/20.0
            if fraction>reveal: continue
            var point=source.linear_interpolate(sink,fraction)
            var next_point=source.linear_interpolate(sink,min(fraction+0.030,reveal))
            var mix=Color(0.30,0.85,1.0,0.62*opacity).linear_interpolate(Color(0.74,0.36,1.0,0.62*opacity),fraction)
            draw_line(point,next_point,mix,5.0,false)
            if detail_index%4==1:
                draw_line(point-normal*8,point+dir*7,mix,1.5,false)
                draw_line(point+normal*8,point+dir*7,mix,1.5,false)
        var ribbon_tip = source.linear_interpolate(sink,reveal)
        var frame = int(elapsed_time * 31.0)
        PLASMA.draw_plasma(self,PLASMA.jagged_path(source,ribbon_tip,12,11.0,frame),0.43*opacity,4.5)
        if phase>=0.30:
            var travel=clamp((phase-0.30)/0.34,0,1)
            var pulse=clamp((0.83-phase)/0.20,0,1)*opacity
            var length=source.distance_to(sink)
            var heading=dir.angle()
            var reached=source.linear_interpolate(sink,travel)
            PLASMA.draw_plasma(self,PLASMA.jagged_path(source,reached,15,17.0,frame),pulse,8.0)
            if travel>0.06:
                _draw_discharge_sparks(reached,dir,pulse,frame)
            for width in [58.0,42.0,25.0]:
                draw_line(source,reached,Color(0.30,0.52,1.0,pulse*0.035),width,false)
            var flicker=0.82+0.18*sin(elapsed_time*45.0)
            var flip=int(elapsed_time*25.0)%2==0
            arc_strip(source,heading,length,110,travel,Color(0.80,0.92,1.0,pulse*flicker),flip)
            arc_strip(source,heading,length,90,travel,Color(0.80,0.90,1.0,pulse*0.64),flip)
            arc_strip(source+normal*4,heading,length,110,travel,Color(0.62,0.46,1.0,pulse*0.30),not flip)
            var from=max(0.0,travel-0.27)
            var packet_length=length*(travel-from)
            if packet_length>1:
                arc_strip(source+dir*length*from,heading,packet_length,65,1.0,Color(0.88,0.95,1.0,pulse),not flip)
            if travel>0.06:
                for side in [-1,1]:
                    arc_strip(source,heading+side*0.6,70,42,1.0,Color(0.48,0.87,1.0,pulse*0.48),side<0)
            if travel>0.78:
                for side in [-1,1]:
                    arc_strip(sink,heading+PI+side*0.55,70,42,1.0,Color(0.76,0.58,1.0,pulse*0.50),side>0)
    for lane_index in range(3):
        var age=elapsed_time-(0.08+lane_index*0.18)
        if age<0: continue
        var show=clamp(age/0.20,0,1)*fade
        var point=anchors[lane_index]
        var lift=max(0.0,1.0-age/0.20)*24
        if stake_texture!=null:
            draw_texture_rect(stake_texture,Rect2(point+Vector2(-56,-104-lift),Vector2(112,112)),false,Color(1,1,1,show))
        var color=Color(1.0,0.63,0.18,0.75*show)
        if active>=0 and pairs[active][0]==lane_index: color=Color(0.25,0.95,1.0,show)
        if active>=0 and pairs[active][1]==lane_index: color=Color(0.78,0.40,1.0,show)
        var core=point+Vector2(0,-85-lift)
        draw_circle(core,11,Color(color.r,color.g,color.b,color.a*0.12))
        draw_circle(core,4.2,color)
        draw_circle(core+Vector2(-1,-1),1.5,Color(1,1,1,color.a*0.8))
        if active>=0 and pairs[active][1]==lane_index and phase>=0.64 and phase<0.76:
            var capflash=(1.0-(phase-0.64)/0.12)*show
            draw_circle(core,15,Color(0.70,0.84,1.0,capflash*0.15))
            draw_circle(core,6,Color(0.96,0.98,1.0,capflash*0.95))
            _draw_discharge_sparks(core,Vector2.UP,capflash,int(elapsed_time * 37.0))
        var charge=elapsed_time-(3.69+lane_index*0.14)
        if charge>=0 and charge<0.62:
            for mark_index in range(3):
                if charge>mark_index*0.09:
                    draw_line(point+Vector2(-12+mark_index*8,-31),point+Vector2(-12+mark_index*8,-24),Color(0.53,0.88,1.0,show*0.9),3.0,false)
        if elapsed_time>=4.12 and elapsed_time<4.62:
            var progress=clamp((elapsed_time-4.12-lane_index*0.05)/0.32,0,1)
            if progress>0 and progress<1:
                var from=point.linear_interpolate(Vector2.ZERO,max(0,progress-0.16))
                var to=point.linear_interpolate(Vector2.ZERO,progress)
                light_line(from,to,Color(0.55,0.83,1.0,fade*0.75),2.5)
    var burst=elapsed_time-4.45
    if burst>=0 and burst<0.52:
        var alpha=clamp(1.0-burst/0.52,0,1)*fade
        var expansion=clamp(burst/0.12,0.0,1.0)
        if burst<0.12:
            var flash=(1.0-burst/0.12)*fade
            draw_set_transform(Vector2.ZERO,0,Vector2(1,0.45))
            draw_circle(Vector2.ZERO,55,Color(0.62,0.78,1.0,flash*0.12))
            draw_circle(Vector2.ZERO,18,Color(0.91,0.96,1.0,flash*0.85))
            draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
        for lane_index in range(7):
            var angle=float(lane_index)*2.399+0.2
            var length=(180+float((lane_index*31)%55))*expansion
            var point=Vector2(cos(angle)*5,sin(angle)*3)
            arc_strip(point,angle,length,115,1.0,Color(0.75,0.88,1.0,alpha*0.95),lane_index%2==0)
            arc_strip(point,angle+0.07,length*0.8,90,1.0,Color(0.90,0.96,1.0,alpha*0.78),lane_index%2!=0)


func _draw_discharge_sparks(origin: Vector2, direction: Vector2, opacity: float, frame: int) -> void:
    for index in range(6):
        var spoke = direction.rotated((index - 2.5) * 0.42 + sin(frame + index) * 0.18)
        var endpoint = origin + spoke * (9.0 + index % 3 * 5.0)
        PLASMA.draw_plasma(self,PLASMA.jagged_path(origin,endpoint,3,3.5,frame + index),opacity,3.2)
        draw_circle(endpoint,1.3,Color(0.91,0.98,1.0,opacity))
