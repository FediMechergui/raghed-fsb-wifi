extends Node3D
## Original field receiver in front of a transparent camera, independent of the campus camera.
const STEEL:="788993"
const CASE:="263338"
const RUBBER:="111a1f"
const TRIM:="e79a32"
const SHADE:="10171b"
const BRIGHT:="efb958"
const SKIN:="b67853"
const SHIRT:="156f70"
var _materials:Dictionary
var _diode:StandardMaterial3D

func _mat(key:String)->StandardMaterial3D:
	if _materials.has(key):return _materials[key]
	var m:=StandardMaterial3D.new()
	m.albedo_color=Color(key)
	m.roughness=.55
	m.metallic=.08
	if key in [STEEL,"414e54"]:
		m.metallic=.72
		m.roughness=.34
	if key in [SKIN,"bc7c56","a16548","d49473"]:
		m.metallic=0.
		m.roughness=.78
	if key==TRIM:m.roughness=.44
	_materials[key]=m
	return m

func _piece(mesh:Mesh,p:Vector3,mat:Material)->MeshInstance3D:
	var node:=MeshInstance3D.new()
	node.mesh=mesh
	node.material_override=mat
	node.position=p
	add_child(node)
	return node

# Rounded mouldings use bevelled corner rings. The surface normals are shared
# round each corner, with planar cheeks between them.
func _tri(st:SurfaceTool,t:Vector3,v:Vector3,w:Vector3,n:Vector3,nv:Vector3,nw:Vector3)->void:
	st.set_normal(n);st.add_vertex(t)
	if (v-t).cross(w-t).dot(n+nv+nw)<0.:
		st.set_normal(nv);st.add_vertex(v)
		st.set_normal(nw);st.add_vertex(w)
	else:
		st.set_normal(nw);st.add_vertex(w)
		st.set_normal(nv);st.add_vertex(v)

func _rect(x:float,y:float,z:float,w:float,h:float,d:float,r:float,c:String)->MeshInstance3D:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bevel:=minf(d*.36,r*.62)
	r=minf(r,minf(h,w)*.495)
	var prev:=PackedVector3Array()
	var pnorm:=PackedVector3Array()
	for j in 6:
		var ring:=PackedVector3Array()
		var normals:=PackedVector3Array()
		var phi:float=[-PI*.5,-PI*.25,0.,0.,PI*.25,PI*.5][j]
		var delta:=bevel*(1.-cos(phi))
		var offset:=(d*.5-bevel)*(1. if j>=3 else -1.)+bevel*sin(phi)
		for k in 4:
			var mid:=Vector2(1 if k in [0,3] else -1,1 if k<2 else -1)*Vector2(w*.5-r,h*.5-r)
			for i in 6:
				var unit:=Vector2.from_angle(PI*.5*(k+i*.2))
				var pos:=mid+unit*(r-delta)
				ring.append(Vector3(pos.x,pos.y,offset))
				normals.append(Vector3(unit.x*cos(phi),unit.y*cos(phi),sin(phi)))
		for i in ring.size():
			var v:=(i+1)%ring.size()
			if j in [0,5]:
				var front:=Vector3.BACK if j==5 else Vector3.FORWARD
				_tri(st,Vector3(0,0,offset),ring[i],ring[v],front,front,front)
			if j>0:
				_tri(st,prev[i],prev[v],ring[v],pnorm[i],pnorm[v],normals[v])
				_tri(st,prev[i],ring[v],ring[i],pnorm[i],normals[v],normals[i])
		prev=ring
		pnorm=normals
	st.index()
	return _piece(st.commit(),Vector3(x,y,z),_mat(c))

func _drum(p:Vector3,r:float,h:float,tone:String,forward:=false,top:=-1.)->MeshInstance3D:
	var m:=CylinderMesh.new()
	m.top_radius=top if top>0 else r
	m.bottom_radius=r
	m.height=h
	m.radial_segments=24
	var node:=_piece(m,p,_mat(tone))
	if forward:node.rotation.x=PI*.5
	return node

func _soft(p:Vector3,size:Vector3,tone:String)->MeshInstance3D:
	var m:=SphereMesh.new()
	m.radius=.5
	m.height=1.
	m.radial_segments=24
	m.rings=12
	var part:=_piece(m,p,_mat(tone))
	part.scale=size
	return part

func _mark(caption:String,p:Vector3,height:float,tone:String)->void:
	var nameplate:=Label3D.new()
	nameplate.text=caption
	nameplate.font_size=72
	nameplate.pixel_size=height/72.
	nameplate.outline_size=0
	nameplate.shaded=false
	nameplate.modulate=Color(tone)
	nameplate.double_sided=false
	nameplate.position=p
	nameplate.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(nameplate)

func _screw(x:float,y:float,z:float)->void:
	_drum(Vector3(x,y,z),.050,.015,SHADE,true)
	_drum(Vector3(x,y,z+.012),.037,.022,STEEL,true,.032)
	for i in 2:
		_rect(x,y,z+.024,.047,.009,.005,.004,SHADE).rotation.z=.38+PI*.5*i

func _antenna()->void:
	var x:=-.82
	_drum(Vector3(x,1.847,.014),.159,.14,"414e54")
	_drum(Vector3(x,1.92,.014),.141,.065,TRIM)
	_drum(Vector3(x,2.03,.014),.156,.157,RUBBER)
	for i in 4:_drum(Vector3(x,1.969+.042*i,.014),.164,.023,CASE)
	_drum(Vector3(x,2.20,.014),.141,.207,RUBBER,false,.089)
	_drum(Vector3(x,2.472,.014),.089,.347,CASE,false,.077)
	_soft(Vector3(x,2.644,.014),Vector3(.154,.123,.154),CASE)
	var knob:=Vector3(.714,1.925,0)
	_drum(knob,.183,.243,RUBBER)
	_drum(knob+Vector3.UP*.083,.187,.032,TRIM)
	for i in 20:
		var a:=TAU*i/20.
		_drum(knob+Vector3(.178*cos(a),-.026,.178*sin(a)),.013,.16,CASE)
	_drum(knob+Vector3.UP*.125,.144,.013,"414e54")
	_rect(.716,2.058,.07,.027,.014,.115,.004,BRIGHT)

func _skin_curve(knots:Array,across:Vector3,ratio:float)->void:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prev:=PackedVector3Array()
	var old:=PackedVector3Array()
	var count:=knots.size()
	var centers:=PackedVector3Array()
	for p:Vector4 in knots:centers.append(Vector3(p.x,p.y,p.z))
	for i in count:
		var centre:=centers[i]
		var left:=maxi(0,i-1)
		var right:=mini(count-1,i+1)
		var step:=centers[right]-centers[left]
		var dr:float=knots[right].w-knots[left].w
		var axis:=step.normalized()
		var second:=across.cross(axis).normalized()
		var first:=axis.cross(second).normalized()
		var ring:=PackedVector3Array()
		var normal:=PackedVector3Array()
		for j in 20:
			var a:=TAU*j/20.
			var direction:=first*cos(a)+second*sin(a)*ratio
			ring.append(centre+direction*knots[i].w)
			normal.append((first*cos(a)+second*sin(a)/ratio-axis*dr/maxf(.012,step.length())).normalized())
		if i>0:
			for j in 20:
				var next:=(j+1)%20
				_tri(st,prev[j],ring[j],ring[next],old[j],normal[j],normal[next])
				_tri(st,ring[next],prev[next],prev[j],normal[next],old[next],old[j])
		prev=ring
		old=normal
	st.index()
	_piece(st.commit(),Vector3.ZERO,_mat(SKIN))

func _grip()->void:
	_soft(Vector3(1.985,-1.541,-.55),Vector3(2.18,.99,.82),SKIN).rotation.z=-.314
	_soft(Vector3(1.07,-1.04,-.38),Vector3(1.236,1.74,.65),SKIN).rotation.z=.21
	_soft(Vector3(.14,-1.08,-.436),Vector3(2.17,1.09,.53),SKIN)
	for i in 4:
		var y:=-.375-i*.302
		var k:float=[.922,1.,.945,.796][i]
		var dx:float=[.0,.022,.015,-.033][i]
		_skin_curve([
			Vector4(-.73,y,-.46,.107*k),Vector4(-1.18,y-.025,-.41,.145*k),
			Vector4(-1.37,y-.01,-.23,.151*k),Vector4(-1.404,y,.085,.158*k),
			Vector4(-1.372,y,.255,.153*k),Vector4(-1.298,y-.012,.358,.156*k),
			Vector4(-1.211+dx,y-.025,.405,.141*k),Vector4(-1.148+dx,y-.033,.405,.11*k),
			Vector4(-1.109+dx,y-.041,.40,.068*k),Vector4(-1.093+dx,y-.046,.396,.002)
		],Vector3.UP,.83)
		var finger:=_soft(Vector3(-1.248+dx,y-.014,.4+.107*k),Vector3(.177*k,.188*k,.047),"d89479")
		finger.rotation=Vector3(-.04,-.28,-.125)
		var edge:=_soft(Vector3(-1.219+dx,y-.028,.402+.122*k),Vector3(.018,.084*k,.018),"d89479")
		edge.rotation=Vector3(.01,-.412,-.13)
	_soft(Vector3(1.39,-1.021,-.142),Vector3(.601,1.161,.63),SKIN).rotation.z=-.10
	_skin_curve([
		Vector4(1.35,-1.313,-.124,.257),Vector4(1.427,-1.083,.053,.259),
		Vector4(1.441,-.904,.166,.235),Vector4(1.418,-.779,.263,.207),
		Vector4(1.373,-.638,.327,.192),Vector4(1.33,-.530,.385,.205),
		Vector4(1.279,-.397,.435,.193),Vector4(1.235,-.305,.455,.175),
		Vector4(1.202,-.245,.448,.159),Vector4(1.175,-.194,.424,.117),
		Vector4(1.154,-.156,.401,.066),Vector4(1.143,-.139,.391,.002)
	],Vector3.RIGHT,.907)
	var nail:=_soft(Vector3(1.231,-.334,.610),Vector3(.255,.294,.064),"dd987c")
	nail.rotation=Vector3(-.11,-.15,.443)
	var glint:=_soft(Vector3(1.187,-.299,.642),Vector3(.031,.094,.008),"eeb9a2")
	glint.rotation=Vector3(.059,-.067,.40)
	# Petrol-blue fabric wristband over a short-sleeved forearm.
	var joint:=Vector3(1.93,-1.536,-.423)
	var axis:=Vector3(.943,-.332,.021).normalized()
	var band:=_drum(joint,.513,.267,SHIRT)
	band.quaternion=Quaternion(Vector3.UP,axis)
	for off:float in [-.111,.111]:
		var welt:=_drum(joint+axis*off,.518,.028,"358c8a")
		welt.quaternion=band.quaternion
	var sleeve:=_drum(joint+axis*.754,.479,1.49,SKIN,false,.569)
	sleeve.quaternion=band.quaternion
	var seam:=_drum(joint+axis*.047,.521,.022,"0e5354")
	seam.quaternion=band.quaternion

func assemble(screen:ViewportTexture)->void:
	_grip()
	_rect(0,0,-.075,2.53,3.74,.536,.192,RUBBER)
	_rect(0,0,.154,2.503,3.697,.23,.158,TRIM)
	_rect(0,0,.26,2.387,3.58,.112,.136,CASE)
	# Recessed glass is bounded by a brushed inner lip.
	_rect(0,.031,.312,2.249,2.858,.062,.078,"414e54")
	_rect(0,.031,.341,2.198,2.803,.037,.069,SHADE)
	var lcd:=QuadMesh.new()
	lcd.size=Vector2(2.127,2.659)
	var glass:=StandardMaterial3D.new()
	glass.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	glass.albedo_texture=screen
	glass.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR
	glass.disable_fog=true
	var view:=_piece(lcd,Vector3(0,.031,.368),glass)
	view.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for side:float in [-1.,1.]:
		_rect(1.233*side,0,.077,.122,1.07,.471,.043,RUBBER)
		for i in 8:
			_rect(1.266*side,-.424+.12*i,.083,.119,.059,.474,.027,CASE)
		for dir:float in [-1.,1.]:
			_rect(1.159*side,1.624*dir,.011,.284,.511,.643,.095,RUBBER)
			_screw(1.041*side,1.61*dir,.337)
	_antenna()
	_mark("FSB",Vector3(-.766,1.601,.33),.173,"edf5f2")
	_rect(-.525,1.603,.333,.018,.15,.011,.009,TRIM)
	_mark("RF   •   02",Vector3(-.139,1.601,.331),.118,"e6eceb")
	for i in 3:_rect(.353+.083*i,1.601,.321,.042,.146,.018,.02,SHADE)
	_drum(Vector3(.817,1.602,.325),.078,.035,SHADE,true)
	_diode=StandardMaterial3D.new()
	_diode.emission_enabled=true
	var light:=_soft(Vector3(.817,1.602,.344),Vector3(.093,.093,.032),CASE)
	light.material_override=_diode
	for i in 6:
		_rect(-.67,-1.459-.042*i,.325,.473,.023,.016,.011,SHADE)
	_rect(.013,-1.557,.335,.416,.217,.05,.097,SHADE)
	_rect(.013,-1.549,.376,.355,.168,.053,.069,TRIM)
	_mark("RF",Vector3(.013,-1.55,.41),.108,SHADE)
	_rect(.69,-1.552,.329,.473,.218,.052,.069,RUBBER)
	_mark("SCAN",Vector3(.691,-1.549,.365),.10,"e8ebe9")

func flash(pulse:float,good:bool)->void:
	var c:=Color("4ff4bb") if good else Color("e38c39")
	_diode.albedo_color=c.darkened(.30)
	_diode.emission=c
	_diode.emission_energy_multiplier=.28+1.8*pulse

