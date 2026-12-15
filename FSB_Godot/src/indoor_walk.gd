extends "res://src/interior.gd"
## Full-height walkthrough over the same floor polygons as the cutaway.
## Two-dimensional swept movement is resolved in short steps with wall sliding.
const RADIUS:=.204
const EYE:=1.62
var height:=3.1
var _spaces:Array[Dictionary]=[]
var _barriers:=PackedVector4Array()
var _openings:=PackedVector4Array()
var _leaves:=PackedVector4Array()
var _desks:Array[Transform3D]=[]
var _light:=OmniLight3D.new()
var driver
var _speed:=Vector2.ZERO
var _stride:=0.
var _yaw:=0.
var _pitch:=-.09
var _opened:=true
var pos:=Vector2.ZERO
var _cam:Camera3D
var _data:Dictionary

func _surface() -> StandardMaterial3D:
	var m:=super._surface()
	m.roughness=.63
	m.emission_enabled=true
	m.emission=Color("a1b7c0")
	m.emission_energy_multiplier=.054
	return m

func _wall(a:Vector2,b:Vector2,kind:String) -> void:
	var along:=(b-a).normalized()
	var span:=a.distance_to(b)
	var mid:=(a+b)*.5
	if kind!="door":
		_barriers.append(Vector4(a.x,a.y,b.x,b.y))
	else:
		_openings.append(Vector4(a.x,a.y,b.x,b.y))
	if kind in ["door","entrance"]:
		_rect(mid,along,span+.02,.175,2.178,height-2.17,CREAM)
		_rect(mid,along,span+.2,.235,2.117,.095,NAVY)
		var code:="Sortie" if kind=="entrance" else _code_for_door(mid,along)
		for side:float in [-1.,1.]:
			var n:=Vector2(-along.y,along.x)*side
			var plate:=mid+n*.099
			_rect(plate,along,minf(span*.92,1.39),.031,2.258,.234,NAVY)
			var tag:=Label3D.new()
			tag.font_size=64
			tag.text=code
			tag.pixel_size=minf(.00242,.020/float(maxi(1,code.length())))
			tag.outline_size=0
			tag.shaded=false
			tag.double_sided=false
			tag.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var normal:=_xyz(n)
			tag.transform=Transform3D(Basis(U.cross(normal),U,normal),_xyz(plate+n*.019,2.374))
			add_child(tag)
	if kind=="interior" or kind=="exterior":
		var wall_depth:=.178 if kind=="interior" else .285
		_rect(mid,along,span+.006,wall_depth,.876,.048,Color("629093"))
		_rect(mid,along,span+.006,wall_depth,2.557,.043,Color("8cb4b2"))
		_rect(mid,along,span+.006,wall_depth+.019,height-.084,.085,CREAM)
		if kind=="interior" and span>4.1 and absi(roundi(mid.x*5+mid.y*9))%4==2:
			for side:float in [-1.,1.]:
				var n:=Vector2(-along.y,along.x)*side
				_rect(mid+n*.09,along,1.38,.063,1.17,.81,TEAL)
				_rect(mid+n*.124,along,1.302,.019,1.21,.73,Color("ac8358"))
				for j in 5:
					var paper:=mid+n*.14+along*(j-2)*.244
					var elevation:=1.562+cos(j*20.)*.044
					_rect(paper,along,.209,.005,elevation,.286,Color("ede4cd") if j%2==1 else CREAM)
					_rect(paper+n*.004,along,.161,.003,elevation+.217,.034,TEAL)
					for k in 5:
						_rect(paper+n*.004,along,.142,.003,elevation+.169-k*.022,.007,Color("6f7978"))
					_rect(paper+n*.004,along,.026,.005,elevation+.259,.026,Color("812b20"))
	if kind=="window":
		_wall_h=2.46
		super._wall(a,b,kind)
		_rect(mid,along,span,.27,2.343,height-2.341,WALL)
		_rect(mid,along,span+.006,.285,2.557,.043,Color("8cb4b2"))
		_rect(mid,along,span+.006,.304,height-.084,.085,CREAM)
		_rect(mid,along,span,.175,1.98,.062,NAVY)
		_rect(mid,along,span,.323,.625,.048,WOOD)
		return
	_wall_h=(height-.026)/.86 if kind=="interior" else height-.026
	super._wall(a,b,kind)

func _code_for_door(p:Vector2,axis:Vector2) -> String:
	var n:=Vector2(-axis.y,axis.x)
	for room in _spaces:
		if room.kind=="hall":continue
		if Geometry2D.is_point_in_polygon(p+n*.28,room.poly) or Geometry2D.is_point_in_polygon(p-n*.28,room.poly):
			return room.code
	return "Passage"

func _door(a:Vector2,b:Vector2,entrance:bool,opened:bool) -> void:
	_wall_h=2.542
	super._door(a,b,entrance,opened)

func _line(a:Vector2,b:Vector2,wide:float,y:float,h:float,color:Color) -> void:
	if is_equal_approx(wide,.065) and h>1. and _read_leaves:
		_leaves.append(Vector4(a.x,a.y,b.x,b.y))
	super._line(a,b,wide,y,h,color)

var _read_leaves:=true
func _flush(layer:String) -> void:
	if layer=="Doors_open": _read_leaves=false
	super._flush(layer)

func _box(x:float,z:float,w:float,d:float,y:float,h:float,colour:Color,tilt:float=0.) -> void:
	# Limit desk collisions to solid desktops and bookcases. Chairs can be moved past.
	if (w>.94 and d>.38 and y>.65 and y<.92) or (h>1.19 and w>.32 and d>.96):
		var c:=_world(x,z)
		var axes:=Basis(_xyz(_x),U,_xyz(_z))
		_desks.append(Transform3D(axes.scaled_local(Vector3(w*.5+.14,1,d*.5+.14)),_xyz(c)).affine_inverse())
	super._box(x,z,w,d,y,h,colour,tilt)


func _chair(x:float,z:float,face:float,colour:Color,y:float=0.) -> void:
	_box(x,z,.404,.403,y+.435,.051,colour)
	_box(x,z+face*.18,.406,.049,y+.567,.266,colour,face*.12)
	for i:float in [-1.,1.]:
		_box(x+i*.163,z-face*.154,.027,.028,y+.015,.427,METAL)
		_box(x+i*.163,z+face*.154,.027,.03,y+.015,.733,METAL)
		_box(x+i*.163,z,.029,.330,y+.402,.036,METAL)
		_box(x+i*.163,z-face*.154,.034,.036,y+.008,.03,NAVY)
		_box(x+i*.163,z+face*.154,.034,.036,y+.008,.03,NAVY)
	_box(x,z-.146,.366,.026,y+.397,.044,METAL)

func _desk(x:float,z:float,w:float,kind:String) -> void:
	if kind!="class":
		super._desk(x,z,w,kind)
		return
	_box(x,z,w,.547,.734,.048,OAK)
	_box(x,z-.26,w-.021,.024,.49,.241,Color("cd9d6a"))
	for i:float in [-1.,1.]:
		var sx:=x+i*(w*.5-.073)
		for j:float in [-1.,1.]:
			_box(sx,z+j*.208,.04,.035,.012,.725,METAL)
			_box(sx,z+j*.208,.046,.042,.008,.024,NAVY)
		_box(sx,z,.037,.431,.694,.046,METAL)
		_box(sx,z,.034,.437,.146,.03,METAL)
		_chair(x+i*w*.25,z+.47,1.,Color("266879"))
	# A few books and folders instead of identical desk rows.
	var variant:=absi(roundi(9.*x+17.*z))%13
	if variant<3:
		_box(x+.199,z,.227,.303,.758,.014,Color("c4b594") if variant==1 else TEAL)
		_box(x+.203,z,.219,.299,.772,.014,CREAM)
		_box(x+.199,z,.227,.306,.786,.004,Color("ad7a52") if variant==1 else NAVY)
		_box(x+.176,z-.033,.129,.042,.790,.002,CREAM)

func _interior_material() -> ShaderMaterial:
	var m:=ShaderMaterial.new()
	m.shader=Shader.new()
	m.shader.code="""
shader_type spatial;
render_mode diffuse_burley;
varying vec3 p;
varying vec3 n;
uniform sampler2D wood : source_color, filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D lime : source_color, filter_linear_mipmap_anisotropic,repeat_enable;
void vertex(){
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
	vec3 colour=COLOR.rgb;
	vec3 base=pow(colour,vec3(2.2));
	vec2 uv=abs(n.y)>.5?p.xz:vec2(dot(p.xz,vec2(n.z,-n.x)),p.y);
	ROUGHNESS=.64;
	if(colour.r>.63 && colour.r>colour.g+.095 && colour.b<.68){
		vec3 grain=texture(wood,uv*1.57).rgb;
		base*=mix(vec3(.74),grain*vec3(3.9,5.,6.8),.64);
		ROUGHNESS=.43;
	}else if(colour.r>.91 && colour.g>.86){
		base*=mix(vec3(.91),texture(lime,uv*.45).rgb,.72);
		ROUGHNESS=.87;
	}else if(colour.b>.75 && colour.g>.68 && colour.r<.62){
		float daylight=clamp((p.y-.5)*.75,0.,1.);
		float grain=texture(lime,uv*.98).g;
		EMISSION=vec3(.34,.48,.56)*(.51+.58*daylight)*grain;
		ROUGHNESS=.3;
	}
	ALBEDO=base;
}
"""
	m.set_shader_parameter("wood",load("res://assets/architecture/bois.jpg"))
	m.set_shader_parameter("lime",load("res://assets/materials/plaster.jpg"))
	return m

func _ceiling() -> void:
	var mesh:=SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tr:=Geometry2D.triangulate_polygon(_outline)
	for i in tr:
		var pt:=_outline[i]
		mesh.set_normal(Vector3.DOWN)
		mesh.set_uv(pt.rotated(-_bearing())/.62)
		mesh.add_vertex(_xyz(pt,height))
	var mat:=StandardMaterial3D.new()
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.albedo_color=Color("bfc0bb")
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	var tile:=Image.create(128,128,false,Image.FORMAT_RGB8)
	tile.fill(Color.WHITE)
	tile.fill_rect(Rect2i(0,0,2,128),Color("bfc1bb"))
	tile.fill_rect(Rect2i(0,0,128,2),Color("bfc1bb"))
	tile.generate_mipmaps()
	mat.albedo_texture=ImageTexture.create_from_image(tile)
	mesh.set_material(mat)
	var node:=MeshInstance3D.new()
	node.mesh=mesh.commit()
	add_child(node)
	var lamp:=StandardMaterial3D.new()
	lamp.emission_enabled=true
	lamp.emission=Color("fff4df")
	lamp.emission_energy_multiplier=1.45
	var panel:=BoxMesh.new()
	panel.size=Vector3(1.16,.081,.33)
	panel.material=lamp
	for space in _spaces:
		var ring:PackedVector2Array=space.poly
		var axis:=_longest(ring)
		var angle:=axis.angle()
		var b:=Rect2(ring[0].rotated(-angle),Vector2.ZERO)
		for v in ring:b=b.expand(v.rotated(-angle))
		var nx:=maxi(1,roundi(b.size.x/4.6))
		var nz:=maxi(1,roundi(b.size.y/4.6))
		if space.kind=="hall" and nz%2==0:nz+=1
		for ix in nx:
			for iz in nz:
				var centre:=(b.position+Vector2((ix+.5)/nx,(iz+.5)/nz)*b.size).rotated(angle)
				if not Geometry2D.is_point_in_polygon(centre,ring):continue
				var fixture:=MeshInstance3D.new()
				fixture.mesh=panel
				fixture.position=_xyz(centre,height-.052)
				fixture.rotation.y=-angle
				fixture.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(fixture)
				if space.kind=="hall" or (ix==nx/2 and iz==nz/2):
					var light:=OmniLight3D.new()
					light.position=_xyz(centre,height-.27)
					light.light_color=Color("ffebca" if (ix+iz)%3==0 else "e4f2ff")
					light.light_energy=.98
					light.omni_range=5.85
					light.omni_attenuation=1.38
					light.distance_fade_enabled=true
					light.distance_fade_begin=13.
					light.distance_fade_length=8.
					add_child(light)
	_light.light_color=Color("fff6dd")
	_light.light_energy=.79
	_light.omni_attenuation=.72
	_light.omni_range=10.
	_light.shadow_enabled=true
	_light.shadow_bias=.022
	add_child(_light)

func _longest(ring:PackedVector2Array) -> Vector2:
	var axis:=Vector2.ZERO
	for i in ring.size():
		var d:=ring[i]-ring[i-1]
		if d.length_squared()>axis.length_squared():axis=d
	return axis.normalized()

func _bearing() -> float:
	return _longest(_outline).angle()

func set_doors(open:bool) -> void:
	_opened=open
	super.set_doors(open)

func begin(f:Dictionary,code:String,camera:Camera3D,open:bool) -> void:
	_data=f
	_cam=camera
	height=clampf(float(f.height)-.16,2.73,3.24)
	for room in f.rooms:
		_spaces.append({"kind":room.kind,"code":room.code,"poly":_poly(room.polygon),"center":Vector2(room.center[0],room.center[1])})
	super.build(f)
	var surface_material:=_interior_material()
	for child in get_children():
		if child is MultiMeshInstance3D:child.material_override=surface_material
	set_doors(open)
	_ceiling()
	_spawn(code)
	_cam.projection=Camera3D.PROJECTION_PERSPECTIVE
	_cam.fov=69
	_cam.near=.048
	_cam.far=230
	_view()

func _spawn(code:String) -> void:
	var target:Dictionary=_spaces[0]
	for space in _spaces:
		if code!="" and space.code==code:
			target=space
			break
		if space.kind=="hall":target=space
	var ring:PackedVector2Array=target.poly
	var centre:Vector2=target.center
	var face:=_longest(ring)
	if target.kind!="hall":
		for segment in _openings:
			var a:=Vector2(segment.x,segment.y)
			var b:=Vector2(segment.z,segment.w)
			var dir:=(b-a).normalized()
			for s:float in [-1.,1.]:
				var inside:=Vector2(-dir.y,dir.x)*s
				var p:=(a+b)*.5+inside*.86
				if Geometry2D.is_point_in_polygon(p,ring) and _valid(p):
					pos=p
					face=(centre-p).normalized()
					_yaw=atan2(-face.x,-face.y)
					return
	pos=centre
	if not Geometry2D.is_point_in_polygon(pos,ring) or not _valid(pos):
		var score:=INF
		for i in ring.size():
			var dir:=(ring[i]-ring[i-1]).normalized()
			for j in 7:
				for s:float in [-1.,1.]:
					var p:=ring[i-1].lerp(ring[i],(j+.5)/7.)+Vector2(-dir.y,dir.x)*s*.85
					if p.distance_squared_to(centre)>=score:continue
					if Geometry2D.is_point_in_polygon(p,ring) and _valid(p):
						pos=p
						score=p.distance_squared_to(centre)
	var longest:=0.
	for i in ring.size():
		var a:=(ring[i]-ring[i-1]).normalized()
		for s:float in [-1.,1.]:
			var limit:=0.
			for j in 65:
				var p:Vector2=pos+a*s*((j+1)*.48)
				if not Geometry2D.is_point_in_polygon(p,ring):break
				limit+=.48
			if limit>longest:
				face=a*s
				longest=limit
	_yaw=atan2(-face.x,-face.y)

func _project(p:Vector2,line:Vector4,r:float) -> Vector2:
	var a:=Vector2(line.x,line.y)
	var b:=Vector2(line.z,line.w)
	var nearest:=Geometry2D.get_closest_point_to_segment(p,a,b)
	var offset:=p-nearest
	if offset.length_squared()<r*r:
		return nearest+offset.normalized()*r
	return p

func _slide(p:Vector2) -> Vector2:
	for line in _barriers:p=_project(p,line,RADIUS+.116)
	if _opened:
		for line in _leaves:p=_project(p,line,RADIUS+.034)
	else:
		for line in _openings:p=_project(p,line,RADIUS+.047)
	return p

func _free(p:Vector2) -> bool:
	if not Geometry2D.is_point_in_polygon(p,_outline): return false
	for inv in _desks:
		var distance:=inv*_xyz(p)
		if absf(distance.x)<1. and absf(distance.z)<1.:return false
	return true

func _valid(p:Vector2) -> bool:
	return _free(p) and _slide(p).distance_squared_to(p)<.000001

func current_room() -> String:
	for room in _spaces:
		if Geometry2D.is_point_in_polygon(pos,room.poly):return room.code
	return "Passage"

func look(v:Vector2) -> void:
	_yaw-=v.x*.00225
	_pitch=clampf(_pitch-v.y*.00225,-1.25,1.25)
	_view()

func _view() -> void:
	var lift:=sin(_stride)*.015*minf(1.,_speed.length()*.55)
	_cam.position=_xyz(pos,EYE+lift)
	_cam.rotation=Vector3(_pitch,_yaw,0)
	_light.position=_xyz(pos,height-.28)

func move_by(offset:Vector2) -> void:
	var n:=maxi(1,ceili(offset.length()/.087))
	var delta:=offset/n
	for i in n:
		var dest:=_slide(pos+delta)
		if _free(dest) and (not driver or not driver.hits_person(dest)):
			pos=dest
		else:
			for side:Vector2 in [Vector2(delta.x,0),Vector2(0,delta.y)]:
				dest=_slide(pos+side)
				if _free(dest) and (not driver or not driver.hits_person(dest)):pos=dest

func tick(dt:float) -> void:
	dt=minf(.08,dt)
	var turn:=float(Input.is_key_pressed(KEY_RIGHT))-float(Input.is_key_pressed(KEY_LEFT))
	var pitch:=float(Input.is_key_pressed(KEY_UP))-float(Input.is_key_pressed(KEY_DOWN))
	_yaw-=turn*dt*1.9
	_pitch=clampf(_pitch+pitch*dt*1.55,-1.25,1.25)
	var side:=float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_Q) or Input.is_key_pressed(KEY_A))
	var fwd:=float(Input.is_key_pressed(KEY_Z) or Input.is_key_pressed(KEY_W))-float(Input.is_key_pressed(KEY_S))
	var speed:=3.76 if Input.is_key_pressed(KEY_SHIFT) else 1.72
	var target:=Vector2(side,-fwd).normalized().rotated(-_yaw)*speed
	_speed=_speed.move_toward(target,dt*19.)
	if _speed.length_squared()>.000001:
		var past:=pos
		move_by(_speed*dt)
		_stride+=past.distance_to(pos)*6.
	_view()

