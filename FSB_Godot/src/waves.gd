extends Node3D
## RF locator. The 5 m fronts move at an illustrative 2.5 m/s, never at radio
## propagation speed. Directional samples approximate received power, not phase.
const STEP:=5.
const FRONTS:=7
const AZIMUTH:=16
const MAX_TX:=4
const AMBER:=Color("ffcb74")
const AQUA:=Color("5bffe2")
const CORAL:=Color("ff8869")
const BASE:=Color("0a2131")
const COLORS:=[AQUA,Color("91ccff"),Color("f4b2ff"),Color("ffd780")]
const SHADER_CODE:="""
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, depth_draw_never, depth_test_disabled, blend_mix;
uniform sampler2D field : filter_linear, repeat_enable;
uniform vec3 tone:source_color;
uniform float elapsed;
uniform float spacing = 5.;
uniform float priority;
uniform vec3 listening;
varying float brightness;
varying float db;
varying float style;
varying float fade;
varying float angle;
void vertex(){
	// Node origin is the 3D emitter. Input vertices carry only direction and ribbon side.
	vec3 dir=VERTEX;
	float n=UV2.x;
	style=UV2.y;
	float range=spacing*(n+fract(elapsed*.5));
	vec3 tangent=NORMAL;
	if(style>.5 && style<1.5){
		float yaw=atan(listening.z,listening.x)+.49;
		mat2 orbit=mat2(vec2(cos(yaw),sin(yaw)),vec2(-sin(yaw),cos(yaw)));
		dir.xz=orbit*dir.xz;
		tangent.xz=orbit*tangent.xz;
	}
	float ang=atan(dir.z,dir.x)/6.2831853;
	vec2 sample_pos=vec2(fract(ang)+.03125,clamp(range/30.-.083333,.08334,.91666));
	db=textureLod(field,sample_pos,0.).r;
	float visible_power=smoothstep(.08,.82,db);
	fade=(.10+.90*visible_power)*smoothstep(.0,min(.8,spacing*.65),range)*(1.-smoothstep(mix(2.,9.,priority),mix(14.,26.,priority),range));
	angle=UV.x*6.2831853;
	vec3 p=dir*range;
	vec3 world=(MODEL_MATRIX*vec4(p,1.)).xyz;
	vec4 camera=VIEW_MATRIX*vec4(world,1.);
	vec4 clip=PROJECTION_MATRIX*camera;
	float depth=-camera.z;
	fade*=spacing<.2 ? smoothstep(.05,.62,depth)*(1.-smoothstep(5.,7.,range/spacing)) : smoothstep(.91,3.9,depth);
	float close=length(listening);
	vec3 target=listening/max(close,.01);
	float towards=dot(target,dir);
	float emphasis=clamp(1.-abs(close-range)/12.,0.,1.);
	vec2 side=vec2(0.);
	if(style<1.5){
		vec4 next=PROJECTION_MATRIX*(VIEW_MATRIX*vec4(world+tangent*.2,1.));
		vec2 span=(next.xy*clip.w-clip.xy*next.w)*VIEWPORT_SIZE;
		side=vec2(-span.y,span.x)/max(length(span),.000001);
		float thickness=(spacing<.2?.51:1.)*mix(2.03,3.38,priority)*mix(.79,1.10,emphasis);
		clip.xy+=side*UV.y*thickness*2.*clip.w/VIEWPORT_SIZE;
		float arc=.5+.5*cos(angle*3.+.61*n+style*2.7);
		float front=.42+.58*smoothstep(-.4,.82,towards);
		brightness=(.15+.85*smoothstep(.21,.9,arc))*front;
		if(style>.5){
			brightness*=.79;
			brightness*=smoothstep(.01,.21,abs(dir.y));
		}
	}else{
		float flicker=.56+.44*sin(elapsed*5.3+n*2.4+dir.x*87.+dir.z*6.);
		float dot_size=(spacing<.2?.35:1.)*mix(2.,4.4,priority)*mix(.76,1.14,flicker);
		clip.xy+=UV*dot_size*2.*clip.w/VIEWPORT_SIZE;
		brightness=.42+.57*flicker;
	}
	brightness*=mix(.69,1.,priority);
	POSITION=clip;
}
void fragment(){
	float l=style<1.5 ? abs(UV.y) : length(UV);
	float center=1.-smoothstep(.15,.49,l);
	float halo=(1.-smoothstep(.31,1.,l));
	float sat=smoothstep(.28,.78,db);
	vec3 signal=mix(vec3(.96,.27,.07),tone,sat);
	if(priority<.5)signal=mix(tone*.64,tone,sat);
	float dash=.92+.08*sin(angle*17.+elapsed*2.6);
	if(style>1.5){
		ALBEDO=mix(signal*1.42,vec3(1.35),center*.64);
		ALPHA=clamp((.36*halo+center)*fade*brightness,0.,.94);
	}else{
		ALBEDO=mix(vec3(.002,.024,.047),signal*1.47,center);
		ALPHA=clamp((.50*halo+.47*center)*fade*brightness*dash,0.,.90);
	}
}
"""

var _host
var _network
var _shader:=Shader.new()
var _geometry:ArrayMesh
var _nodes:Array[MeshInstance3D]=[]
var _sweeps:Array[ShaderMaterial]=[]
var _cache:Dictionary={}
var _time:=0.
var _layout:=CanvasLayer.new()
var _hud:=Locator.new()
var _enabled:=false
var _main_id:=""
var _flash:=0.

func build(host)->void:
	_host=host
	_network=host.get("network")
	_shader.code=SHADER_CODE
	_geometry=_front_mesh()
	for i in MAX_TX:
		var node:=MeshInstance3D.new()
		var m:=ShaderMaterial.new()
		m.shader=_shader
		m.set_shader_parameter("priority",1. if i==0 else 0.)
		m.set_shader_parameter("tone",COLORS[i])
		m.render_priority=38-i
		node.mesh=_geometry
		node.custom_aabb=AABB(Vector3(-36,-36,-36),Vector3(72,72,72))
		node.material_override=m
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.ignore_occlusion_culling=true
		node.hide()
		add_child(node)
		_nodes.append(node)
		_sweeps.append(m)
	_layout.layer=3
	add_child(_layout)
	_hud.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_layout.add_child(_hud)
	_layout.hide()
	hide()

func _front_mesh()->ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base:=0
	for n in FRONTS:
		for k in 3:
			var u:=Vector3.RIGHT if k!=2 else Vector3.BACK
			var v:=Vector3.BACK if k==0 else Vector3.UP
			for j in 113:
				var t:=j/112.
				var a:=t*TAU
				var point:=u*cos(a)+v*sin(a)
				var tangent:=v*cos(a)-u*sin(a)
				for signum:float in [-1.,1.]:
					st.set_normal(tangent)
					st.set_uv(Vector2(t,signum))
					st.set_uv2(Vector2(n,0 if k==0 else 1))
					st.add_vertex(point)
				if j>0:
					for off in [-2,-1,0,0,-1,1]:st.add_index(base+off)
				base+=2
		for j in 18:
			var z:=1.-2.*(j+.5)/18.
			var r:=sqrt(1.-z*z)
			var a:=j*2.39996322972865+n*1.02
			var point:=Vector3(r*cos(a),z,r*sin(a))
			for corner:Vector2 in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
				st.set_normal(Vector3.UP)
				st.set_uv(corner)
				st.set_uv2(Vector2(n,2))
				st.add_vertex(point)
			for off in [0,1,2,2,3,0]:st.add_index(base+off)
			base+=4
	return st.commit()

func _table(ap:Dictionary,listener:Vector3,sig:String)->Dictionary:
	var key:=str(ap.id)
	if _cache.has(key) and _cache[key].sig==sig and _cache[key].pos.distance_squared_to(ap.pos)<.01:
		return _cache[key]
	var image:=Image.create(AZIMUTH,FRONTS-1,false,Image.FORMAT_RF)
	for r in FRONTS-1:
		var fallback:=float(ap.db)-22.*log(STEP*(r+1)/maxf(listener.distance_to(ap.pos),1.))/log(10.)
		image.fill_rect(Rect2i(0,r,AZIMUTH,1),Color(clampf((fallback+97.)/46.,0.,1.),0,0))
	var table:={"image":image,"pos":ap.pos,"sig":sig,"cursor":0,"refresh":0.,"used":_time,"texture":ImageTexture.create_from_image(image)}
	_cache[key]=table
	return table

func _sample(table:Dictionary,id:String,budget:int)->void:
	if _network==null or not _network.has_method("at_point") or _time<float(table.refresh):return
	var img:Image=table.image
	for i in budget:
		var cursor:=int(table.cursor)
		var j:=cursor%AZIMUTH
		var r:=floori(float(cursor)/AZIMUTH)
		var n:=TAU*j/AZIMUTH
		var p:Vector3=table.pos+Vector3(cos(n),0,sin(n))*STEP*(r+1)
		var power:=float(_network.at_point(p,id))
		img.set_pixel(j,r,Color(clampf((power+97.)/46.,0.,1.),0,0))
		table.cursor=cursor+1
		if table.cursor>=AZIMUTH*(FRONTS-1):
			table.cursor=0
			table.refresh=_time+1.52
			break
	table.texture.update(img)

func tick(delta:float,mode:int,bodypos:Vector3,emitters:Array,stats:Dictionary)->void:
	_time+=delta
	var count:=mini(emitters.size(),MAX_TX if mode==2 else 1) if mode>0 else 0
	if count==0:
		if _enabled:
			_layout.hide()
			hide()
			_enabled=false
		return
	if not _enabled:
		_layout.show()
		show()
		_enabled=true
	if _main_id!=str(emitters[0].id):
		_main_id=str(emitters[0].id)
		_flash=1.
	_flash=maxf(0.,_flash-delta*1.5)
	var budget:=floori(16./count)
	var ch:=int(emitters[0].channel)
	var mhz:=5000.+5.*ch if _network.ghz5 else 2407.+5.*ch
	var spacing:=299.792458/mhz if mode==3 else STEP
	_hud.wave_length=spacing
	_hud.details=_host.field.details
	_hud.paths=[]
	if mode==2:
		var users:Array=_host.field.people.users
		for pair in _network.links:
			if pair[0]>=users.size():continue
			var person:Vector3=users[pair[0]]
			if person.distance_squared_to(pair[1])>15.:continue
			for i in count:
				if emitters[i].id==pair[2]:
					_hud.paths.append([person+Vector3.UP*1.78,emitters[i].pos,i])
	for i in MAX_TX:
		_nodes[i].visible=i<count
		if i>=count:continue
		var ap:Dictionary=emitters[i]
		var spot:Vector3=ap.pos
		var sig:=str(stats.get("band",""))+"-"+str(ap.channel)
		var table:=_table(ap,bodypos,sig)
		_sample(table,str(ap.id),budget)
		table.used=_time
		_nodes[i].position=spot
		var mat:=_sweeps[i]
		mat.set_shader_parameter("elapsed",_time+i*.45)
		mat.set_shader_parameter("spacing",spacing)
		mat.set_shader_parameter("field",table.texture)
		mat.set_shader_parameter("listening",bodypos-spot)
	for k in _cache.keys():
		if _time-float(_cache[k].used)>4.:_cache.erase(k)
	_hud.size=get_viewport().get_visible_rect().size
	_hud.camera=_host.camera
	_hud.body=bodypos
	_hud.tx=emitters.slice(0,count)
	_hud.time=_time
	_hud.flash=_flash
	_hud.queue_redraw()

class Locator extends Control:
	var camera:Camera3D
	var body:Vector3
	var tx:Array
	var time:=0.
	var flash:=0.
	var details:=false
	var paths:Array=[]
	var wave_length:=5.
	var font:=SystemFont.new()
	var heavy:=SystemFont.new()
	var accepted:Array[Rect2]=[]
	var dark:=Color("0b2130ed")
	var cream:=Color("f7fbf8")
	var low:=Color("b9d0dc")
	var plate:=StyleBoxFlat.new()
	var linebox:=StyleBoxFlat.new()
	func _ready()->void:
		font.font_names=PackedStringArray(["Segoe UI","Arial","sans-serif"])
		heavy.font_names=font.font_names
		heavy.font_weight=700
		plate.bg_color=dark
		plate.set_corner_radius_all(8)
		plate.shadow_color=Color("07191f55")
		plate.shadow_size=5
		linebox.bg_color=Color("0c2432e6")
		linebox.set_corner_radius_all(8)

	func _text(s:String,x:float,y:float,sz:int,col:Color,bold:=true,align:=0,maxw:=0.)->void:
		var f:=heavy if bold else font
		var width:=f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
		while maxw>0 and width>maxw and sz>10:
			sz-=1
			width=f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
		draw_string(f,Vector2(x-align*width*.5,y),s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,col)

	func _free(r:Rect2)->bool:
		if not Rect2(10,10,size.x-20,size.y-112).encloses(r):return false
		for used in accepted:
			if r.intersects(used.grow(5)):return false
		return true

	func _locator(p:Vector2,index:int,colour:Color)->void:
		var phase:=fposmod(time*.89-index*.33,1.)
		var outer:=(17.+phase*16.) if index==0 else 13.+phase*8.
		draw_arc(p,outer,0,TAU,56,Color(colour,(1.-phase)*.58),1.95,true)
		var r:=12. if index==0 else 7.
		for j in 4:
			var a:=TAU*j/4.+time*.34
			draw_arc(p,r,a+.15,a+1.28,12,Color("0a2332c8"),4.4,true)
			draw_arc(p,r,a+.15,a+1.28,12,colour,2.15,true)
		draw_circle(p,r*.50,BASE,true,-1,true)
		draw_circle(p,r*.34,colour,true,-1,true)

	func _beacon_trace(point:Vector2,colour:Color)->void:
		var near:=body-camera.position
		var first:=near.length()<1.5
		var a:=Vector2(size.x*.416,size.y*.86)
		if not first and not camera.is_position_behind(body):a=camera.unproject_position(body)
		var length:=a.distance_to(point)
		if length<70.:return
		var normal:=(point-a).normalized().orthogonal()
		var path:=PackedVector2Array()
		for j in 49:
			var t:=j/48.
			path.append(a.lerp(point,t)+normal*sin(PI*t)*minf(48.,length*.17))
		for j in 48:
			var f:=j/48.
			var glow:=smoothstep(.015,.28,f)*smoothstep(.02,.10,1.-f)
			var flow:=fposmod(f+time*.41,1.)
			var lum:=pow(maxf(0.,1.-flow*8.),2.)
			if j%4==3 and lum<.15:continue
			draw_line(path[j],path[j+1],Color(BASE,.54*glow),4.,true)
			draw_line(path[j],path[j+1],Color(colour,(.60+.40*lum)*glow),1.52+lum*1.0,true)
		for j in 3:
			var t:=1.-fposmod(.37*time+j/3.,1.)
			var pt:=a.lerp(point,t)+normal*sin(PI*t)*minf(48.,length*.17)
			var k:=smoothstep(.0,.18,t)*smoothstep(.0,.12,1.-t)
			draw_circle(pt,6.4,Color(colour,.22*k),true,-1,true)
			draw_circle(pt,2.31,Color(cream,k),true,-1,true)

	func _tag(point:Vector2,index:int,colour:Color,offscreen:bool,direction:Vector2)->void:
		var data:Dictionary=tx[index]
		var measured:=body.distance_to(data.pos)
		var tag_size:=Vector2(196,59) if index==0 else Vector2(141,34)
		var offsets:=[Vector2(30,-91),Vector2(-tag_size.x-32,-91),Vector2(30,32),Vector2(-tag_size.x-32,32),Vector2(-tag_size.x*.5,-141),Vector2(-tag_size.x*.5,96)]
		if offscreen:
			var pt:=Vector2(48.,size.y*.44) if direction.x<0 else Vector2(size.x-48.,size.y*.29)
			if direction.x<0 and details:pt=Vector2(45.,minf(size.y-160.,529.))
			if direction.y<-.8:pt=Vector2(size.x*.5,191. if wave_length<.2 else 103.)
			elif direction.y>.8:pt=Vector2(size.x*.5,size.y-136.)
			point=pt
			offsets=[Vector2(19.,-29.) if direction.x<=0 else Vector2(-tag_size.x-19.,-29.),Vector2(-tag_size.x*.5,23.),Vector2(-tag_size.x*.5,-85.)]
		var box:=Rect2()
		for uv:Vector2 in offsets:
			var test:=Rect2((point+uv).round(),tag_size)
			if _free(test):
				box=test
				break
		if box.size.x<1.:
			if index!=0:return
			box=Rect2(Vector2(size.x*.5-tag_size.x*.5,159 if wave_length<.2 else 82),tag_size)
		accepted.append(box)
		var x:=box.position.x
		var y:=box.position.y
		var end:=point.clamp(box.position+Vector2(9,8),box.end-Vector2(9,8))
		if offscreen:
			var dir:=direction.normalized()
			var side:=dir.orthogonal()
			draw_circle(point,18.,dark,true,-1,true)
			draw_colored_polygon(PackedVector2Array([point+dir*12.,point+side*7.-dir*7.,point-dir*4.,point-side*7.-dir*7.]),colour)
		elif point.distance_to(end)>14.:
			var start:=point+(end-point).normalized()*(16 if index==0 else 10)
			draw_line(start,end,Color(BASE,.57),3.,true)
			draw_line(start,end,Color(colour,.93),1.3,true)
		draw_style_box(plate,box)
		if index==0:
			draw_circle(Vector2(x+14,y+16),3.4+flash*1.5,colour,true,-1,true)
			_text(str(data.id),x+25,y+21,16,cream,true,0,85.)
			_text(("%.1f m"%measured).replace(".",","),x+182,y+21,15,colour,true,2)
			var msg:="Canal "+str(data.channel)
			if offscreen:msg="Hors champ"
			_text("%d dBm"%int(roundf(data.db)),x+12,y+45,14,low,true)
			_text(msg,x+182,y+45,14,low,false,2)
		else:
			_text(str(data.id),x+11,y+22,14,colour,true,0,74.)
			_text("%.0f m"%measured,x+129,y+22,14,cream,true,2)

	func _paths()->void:
		var count:=0
		for parcel in paths:
			if camera.is_position_behind(parcel[0]) or camera.is_position_behind(parcel[1]):continue
			var a:=camera.unproject_position(parcel[0])
			var b:=camera.unproject_position(parcel[1])
			if not Rect2(13.,130.,size.x-26.,size.y-231.).has_point(a):continue
			if not Rect2(Vector2.ZERO,size).has_point(b) or a.distance_to(b)<26.:continue
			var color:Color=COLORS[parcel[2]]
			draw_dashed_line(a,b,Color(BASE,.5),2.5,5.,true,true)
			draw_dashed_line(a,b,Color(color,.86),1.15,5.,true,true)
			draw_circle(a,6.,BASE,true,-1,true)
			draw_circle(a,3.,color,true,-1,true)
			for j in 2:
				var dotpos:=a.lerp(b,fposmod(time*.67+.31*count+.5*j,1.))
				draw_circle(dotpos,4.4,Color(BASE,.65),true,-1,true)
				draw_circle(dotpos,2.7,color,true,-1,true)
			count+=1
			if count>=4:break

	func _ruler()->void:
		var base:=Vector2(size.x*.5-146.,63.)
		var bounds:=Rect2(base,Vector2(292.,72.))
		draw_style_box(linebox,bounds)
		accepted.append(bounds)
		var pts:=PackedVector2Array()
		for i in 261:
			var v:=float(i)/260.
			pts.append(base+Vector2(16.+i,24.+sin((v/wave_length-time*.5)*TAU)*13.))
		for j in 11:
			var z:=base+Vector2(16.+j*26.,44.)
			draw_line(z,z+Vector2(0.,-38.),Color(low,.18),1.)
		draw_polyline(pts,AQUA,1.55,true)
		draw_line(base+Vector2(16.,44.),base+Vector2(276.,44.),low,1.)
		_text("0",base.x+15,base.y+61,12,low)
		_text("Coupe sur un mètre",base.x+146,base.y+61,12,cream,false,1)
		_text("1 m",base.x+278,base.y+61,12,low,true,2)

	func _draw()->void:
		if not camera or tx.is_empty():return
		accepted=[Rect2(0,0,398,139),Rect2(size.x-460,0,460,153),Rect2(size.x-427,size.y*.316,427,size.y*.68),Rect2(size.x*.5-176,size.y*.5-17,352,87)]
		if details:accepted.append(Rect2(0,108,396,388))
		if not paths.is_empty():_paths()
		var head:=Rect2(size.x*.5-146.,24,292.,36)
		draw_style_box(linebox,head)
		accepted.append(head)
		draw_circle(head.position+Vector2(18,18),2.42,AQUA,true,-1,true)
		for r:float in [6.,10.]:draw_arc(head.position+Vector2(18,18),r,-.85,.85,12,AQUA,1.38,true)
		var title:="Fronts espacés de 5 m   ·   Vue ralentie"
		if wave_length<.2:
			title=("λ  %.2f cm   ·   Temps ralenti" % (100.*wave_length)).replace(".",",")
			_ruler()
		elif not paths.is_empty(): title="Fronts 5 m   ·   Liaisons des passants"
		_text(title,head.position.x+34,47,14,cream,true,0,247)
		for index in tx.size():
			var spot:Vector3=tx[index].pos
			var colour:Color=COLORS[index]
			if index==0 and float(tx[index].db)<-67.:colour=AMBER
			var v:=camera.to_local(spot)
			if v.length_squared()<.002:continue
			var outside:=v.z>=-.15
			var p:=Vector2.ZERO
			if not outside:
				p=camera.unproject_position(spot)
				outside=not Rect2(22,25,size.x-44,size.y-135).has_point(p)
				if p.x>size.x-384. and p.y>size.y*.373: outside=true
			if outside and index>0:continue
			var arrow:=Vector2(v.x,-v.y)
			if v.z>=-.15:arrow=Vector2(-1. if v.x<0 else 1.,0.)
			if not outside:
				if index==0:_beacon_trace(p,colour)
				_locator(p,index,colour)
			_tag(p,index,colour,outside,arrow.normalized())

