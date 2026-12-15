extends Node3D
## Illustrative ground cover and wind motion. None of the plants below changes
## the foliage mask used by the Wi-Fi simulation.
const G:=2.39996323
const UP:=Vector3.UP
var rng:=RandomNumberGenerator.new()
var st:SurfaceTool
var _motion:=0.
var _birds:Array[Node3D]=[]
var _wings:Array[Node3D]=[]
var _field:Image
var _res:float
var _offset:float

func _dir(a:float)->Vector3:
	return Vector3(cos(a),0,sin(a))

func _tri(a:Vector3,b:Vector3,c:Vector3,col:Color,n:Vector3)->void:
	st.set_normal(n)
	st.set_color(col)
	st.add_vertex(a)
	st.add_vertex(b)
	st.set_color(col.lightened(.035))
	st.add_vertex(c)

func _batch(mesh:Mesh,items:Array,layer:String,visible_to:float,shadow:=false)->void:
	if items.is_empty(): return
	var mm:=MultiMesh.new()
	mm.mesh=mesh
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_colors=true
	mm.instance_count=items.size()
	for j in items.size():
		mm.set_instance_transform(j,items[j][0])
		mm.set_instance_color(j,items[j][1])
	var n:=MultiMeshInstance3D.new()
	n.name=layer
	n.multimesh=mm
	if not shadow:n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.visibility_range_end=visible_to
	n.visibility_range_end_margin=4.
	add_child(n)

func _bush(style:int)->Mesh:
	st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var m:=ShaderMaterial.new()
	m.shader=Shader.new()
	m.shader.code="""
shader_type spatial;
render_mode cull_disabled,diffuse_lambert_wrap;
void vertex(){
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	float t=TIME*1.72+p.x*.92+p.z*.54;
	float breeze=.036*sin(t)+.021*sin(t*.43);
	VERTEX.xz+=vec2(.84,.314)*breeze*VERTEX.y;
}
void fragment(){
	ALBEDO=COLOR.rgb*COLOR.rgb;
	ROUGHNESS=.81;
	SPECULAR=.16;
	BACKLIGHT=ALBEDO*.41;
}
"""
	st.set_material(m)
	var flower:Color=[Color("c33e6e"),Color("9571bb"),Color("f0cd65"),Color("f8f1de")][style]
	var green:=Color("527347") if style!=1 else Color("768459")
	for j in 14:
		var a:=j*G
		var dir:=_dir(a)
		var s:=_dir(a+.5*PI)
		var length:=rng.randf_range(.125,.383)
		var stem:=dir*length+UP*(rng.randf_range(.61,.79)-length*.74)
		var start:=dir*.062-UP*.02
		for axis:Vector3 in [s*.007,dir*.007]:
			_tri(start-axis,start+axis,stem,Color("68854c"),UP)
		for k in 10:
			var r:=k/10.
			var p:=start.lerp(stem,r*.78)
			var f:=_dir(a+k*G)
			var w:=_dir(a+k*G+1.571)*rng.randf_range(.022,.043)
			var blade:=p+f*rng.randf_range(.08,.19)+UP*rng.randf_range(.044,.129)
			var middle:=p.lerp(blade,.48)+UP*.024
			var tint:=green.lightened(.066*r).darkened(rng.randf_range(.01,.21))
			var normal:=(UP+f*.54).normalized()
			_tri(p,middle-w,blade,tint,normal)
			_tri(p,blade,middle+w,tint,normal)
		if j%4==2:continue
		if style==1:
			for k in 9:
				var r:=k/9.
				var at:=stem+UP*r*.143
				var pt:=_dir(k*G)*(.028-.012*r)
				var t:=flower.lightened(.17*r)
				_tri(at+pt,at-pt,at+UP*.036,t,UP)
				_tri(at+pt,at-pt,at-UP*.019,t,UP)
		else:
			for k in (3 if style==0 else 2):
				var center:=stem+_dir(a+k*G)*.034+UP*k*.014
				var normal:=(UP+_dir(a+k*G)*1.44).normalized()
				var u:=normal.cross(UP).normalized()
				var v:=u.cross(normal)
				var radius:=.039 if style==0 else .028
				for z in 5:
					var theta:=TAU*z/5.
					var tip:=center+(cos(theta)*u+sin(theta)*v)*radius+normal*.012
					var side:=(sin(theta)*u-cos(theta)*v)*radius*.54
					var col:=flower.lightened(rng.randf()*0.13)
					_tri(center,tip-side*.89,tip+side*.89,col,normal)
				_tri(center+u*.012+normal*.007,center-u*.011+normal*.007,center+v*.012+normal*.009,Color("ffbb35"),normal)
	return st.commit()

func _on_grass(p:Vector2)->bool:
	return _field.get_pixelv(Vector2i((p+Vector2.ONE*_offset)*_res)).b>.96

func _plant(areas:Array)->void:
	var forms:=[_bush(0),_bush(1),_bush(2),_bush(3)]
	var beds:Dictionary={}
	for row in areas.size():
		var poly:PackedVector2Array=areas[row]
		for j in poly.size():
			var a:=poly[j-1]
			var b:=poly[j]
			var len:=a.distance_to(b)
			if len<2.75: continue
			var norm:=(b-a).normalized().orthogonal()
			if not Geometry2D.is_point_in_polygon((a+b)*.5+norm*.25,poly):norm=-norm
			var courtyard:=row in [7,8,9,10]
			if not courtyard and rng.randf()<.55:continue
			var style:=(row*3+j)%4
			var n:=maxi(1,floori(len/5.1))
			for patch in n:
				var centre:=a.lerp(b,(patch+.5)/n)
				var hue:=style if patch%2==0 else (style+1)%4
				var amount:=rng.randi_range(5,8) if courtyard else rng.randi_range(3,5)
				for i in amount:
					var q:=centre+norm*rng.randf_range(.45,.82)+norm.orthogonal()*(i-amount*.5)*.37
					if not _on_grass(q) or not _on_grass(q+norm*.2):continue
					var h:=(.87 if courtyard else .64)*rng.randf_range(.64,1.17)
					if hue==0: h*=1.13
					var t:=Transform3D(Basis(UP,rng.randf()*TAU).scaled_local(Vector3(h*.91,h,h*.91)),Vector3(q.x,.043,q.y))
					var sector:=Vector3i(floori(q.x/75.),floori(q.y/75.),hue)
					if not beds.has(sector):beds[sector]=[]
					beds[sector].append([t,Color(1.,rng.randf_range(.89,1.),rng.randf_range(.8,1.))])
	for sector:Vector3i in beds:
		_batch(forms[sector.z],beds[sector],"Massifs",88.,true)

func _leaf(fall:bool)->Mesh:
	st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var m:=ShaderMaterial.new()
	m.shader=Shader.new()
	m.shader.code="""
shader_type spatial;
render_mode cull_disabled,diffuse_lambert_wrap;
uniform bool airborne;
varying float lit;
void vertex(){
	vec3 origin=MODEL_MATRIX[3].xyz;
	float phase=fract(dot(origin.xy+origin.zy,vec2(.2387,.117))+TIME*.098);
	float turn=6.28318*phase;
	lit=.95;
	if(airborne){
		float a=sin(turn*6.1+origin.x)*1.26;
		VERTEX.xy=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*VERTEX.xy;
		float size=smoothstep(.0,.09,phase)*(1.-smoothstep(.87,.996,phase));
		VERTEX*=size;
		VERTEX.xz+=vec2(sin(turn*2.3+origin.z)*.48,cos(turn*3.1)*.32);
		VERTEX.y-=phase*3.43+.078*sin(turn*6.8);
		lit=1.12;
	}
}
void fragment(){ALBEDO=COLOR.rgb*COLOR.rgb*lit;ROUGHNESS=.85;SPECULAR=.16;}
"""
	m.set_shader_parameter("airborne",fall)
	st.set_material(m)
	var start:=Vector3(-.062,.002,0)
	var tip:=Vector3(.067,.011,0)
	for signum:float in [-1.,1.]:
		var edge:=Vector3(.0,.004,.024*signum)
		var middle:=Vector3(.007,.012,0)
		_tri(start,edge,middle,Color.WHITE,UP)
		_tri(tip,edge,middle,Color("c9c2b1"),UP)
	return st.commit()

func _mulch(trees:Array)->void:
	var mesh:=_leaf(false)
	var airborne:=_leaf(true)
	var batches:Dictionary={}
	var floating:Dictionary={}
	for tree in trees:
		if tree.type!="broadleaf":continue
		var sector:=Vector2i(floori(tree.x/65.),floori(tree.z/65.))
		if not batches.has(sector):
			batches[sector]=[]
			floating[sector]=[]
		for i in 94:
			var xy:=Vector2(tree.x,tree.z)+Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(.4,4.65)
			var toss:=Basis(UP,rng.randf()*TAU)
			var size:=rng.randf_range(.39,1.02)
			var t:=Transform3D(toss.scaled_local(Vector3.ONE*size),Vector3(xy.x,.043+rng.randf()*.007,xy.y))
			batches[sector].append([t,Color("885534").lerp(Color("cea95d"),rng.randf())])
			if i<4:
				var air:=Transform3D(toss,Vector3(xy.x,3.67+rng.randf()*.64,xy.y))
				floating[sector].append([air,Color("8a9e43").lerp(Color("d19d4e"),rng.randf())])
	for k in batches:
		_batch(mesh,batches[k],"Litière",79.)
		_batch(airborne,floating[k],"Brise",82.)

func _bird_mesh(wings:bool)->Mesh:
	st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mat:=StandardMaterial3D.new()
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo=true
	mat.vertex_color_is_srgb=true
	mat.roughness=.87
	st.set_material(mat)
	var grey:=Color("7e8895")
	var ivory:=Color("eadfcd")
	var black:=Color("222735")
	if wings:
		var root:=Vector3(-.106,0,0)
		var front:=Vector3(.13,.01,0)
		var elbow:=Vector3(.095,.067,.36)
		var heel:=Vector3(-.13,.035,.352)
		var end:=Vector3(-.088,-.052,.609)
		_tri(root,front,elbow,grey,UP)
		_tri(root,heel,elbow,ivory,UP)
		_tri(elbow,heel,end,grey,UP)
		_tri(elbow,end,Vector3(-.155,-.12,.73),black,UP)
		_tri(heel,end,Vector3(-.222,-.109,.689),black,UP)
	else:
		for side:float in [-1.,1.]:
			var head:=Vector3(.196,.065,0)
			var neck:=Vector3(.146,.033,.044*side)
			var flank:=Vector3(-.018,-.033,.078*side)
			var top:=Vector3(-.059,.049,0)
			var bottom:=Vector3(.078,-.064,0)
			var tail:=Vector3(-.264,-.011,.039*side)
			_tri(head,neck,top,ivory,UP)
			_tri(head,bottom,neck,ivory,UP)
			_tri(bottom,neck,flank,ivory,-UP)
			_tri(top,flank,neck,grey,UP)
			_tri(bottom,flank,tail,ivory,-UP)
			_tri(flank,tail,top,grey,UP)
			_tri(top,tail,Vector3(-.394,-.026,side*.076),grey,UP)
			_tri(top,Vector3(-.394,-.026,side*.076),Vector3(-.393,-.025,0),ivory,UP)
			_tri(head,neck,Vector3(.294,.026,0),Color("d5963f"),UP)
	return st.commit()

func _flock()->void:
	var body:=_bird_mesh(false)
	var wing:=_bird_mesh(true)
	for i in 12:
		var parent:=MeshInstance3D.new()
		parent.mesh=body
		parent.scale=Vector3.ONE*(1.01+.17*sin(i*2.65))
		parent.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(parent)
		_birds.append(parent)
		for signum:float in [-1.,1.]:
			var part:=MeshInstance3D.new()
			part.mesh=wing
			part.scale.z=signum
			part.position.z=signum*.018
			part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			parent.add_child(part)
			_wings.append(part)

func _process(dt:float)->void:
	if not is_visible_in_tree():return
	_motion+=dt
	for i in _birds.size():
		var group:=floori(i/4.)
		var k:=i%4
		var offset:=float(group)*2.04+sin(i*1.73)*.099
		var angle:=_motion*(.159+group*.027)+offset
		var center:Vector2=[Vector2(-18,20),Vector2(-37,-32),Vector2(40,68)][group]
		var radius:=35.4+k*2.75
		var pt:=center+Vector2(-cos(angle),sin(angle))*radius
		var wave:=sin(i*2.44+_motion*.72)
		var h:=15.28+group*3.24+sin(k*2.13)*1.71+wave*.85
		_birds[i].position=Vector3(pt.x,h,pt.y)
		_birds[i].rotation=Vector3(.156*wave,angle-PI*.5,.042*wave)
		var beat:=.122+.48*sin(_motion*18.4+i*4.1)*smoothstep(-.26,.66,wave)
		_wings[i*2].rotation.x=beat
		_wings[i*2+1].rotation.x=-beat

func build(data:Dictionary,areas:Array,field:Image,res:float,offset:float)->void:
	_field=field
	_res=res
	_offset=offset
	rng.seed=6170303
	_plant(areas)
	_mulch(data.trees)
	_flock()
	_field=null
	st=null

