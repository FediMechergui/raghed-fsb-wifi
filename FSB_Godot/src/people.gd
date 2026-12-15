extends Node3D
## Fictional adult students. The textured rigs come from Vinish.Dev,
## Casual People, CC BY 4.0. See assets/people/campus/CREDITS.txt.
const WOMEN := [
	preload("res://assets/people/campus/woman-in-denim-jacket.glb"),
	preload("res://assets/people/campus/woman-in-tracksuit.glb"),
	preload("res://assets/people/campus/woman-in-dungarees.glb"),
	preload("res://assets/people/campus/woman-in-oversized-sweater.glb"),
	preload("res://assets/people/campus/woman-in-puffer-jacket.glb")]
const MEN := [
	preload("res://assets/people/campus/man-in-hoodie.glb"),
	preload("res://assets/people/campus/man-in-polo-shirt.glb"),
	preload("res://assets/people/campus/man-with-backpack.glb"),
	preload("res://assets/people/campus/man-in-flannel-shirt.glb"),
	preload("res://assets/people/campus/man-in-shorts-and-cap.glb")]
const NAMES_F := ["Inès","Nour","Wissal","Lina","Emna","Dorra","Meriem","Rania","Marwa","Sabrine","Hela","Hana","Chaïma","Leïla","Sarra","Mouna","Sirine","Yosra","Nesrine","Asma","Nadia","Ons","Hiba","Farah","Maha","Cyrine","Najla","Amel","Malek","Nawel","Rawya","Aya"]
const NAMES_M := ["Aziz","Youssef","Wassim","Sami","Amine","Nader","Mohamed","Yassine","Bilel","Malek","Anis","Mehdi","Aymen","Khalil","Kais","Adam","Karim","Rayen","Omar","Mourad","Houssem","Seif","Skander","Taha","Firas","Wael","Nabil","Sofiane","Bassem","Iyed","Ahmed","Wissem"]
const COLOURS := ["1b756d","b56c2a","43578d","a03e55","708769","414753"]
const HAIR := ["352019","201c1c","744930","442a23","36241b","4e3426"]
var _visage=preload("res://src/visage.gd").new()
var holstered:=false
var _talk_id:=-1
var _speaking_id:=-2
var _outfit:=0
var _style:=0
var _clock:=0.
var _air:=false
var _air_time:=0.
var _fall:=0.
var _land:=0.
var _last_heading:=0.
var _stride_turn:=0.
var _packs:Dictionary={}

const BAGS := ["ba5429","214758","335154","945439","2c3947","605371"]
const MAX_WALKERS := 50
const WALK_RANGE := 82.0

var users: Array[Vector3] = []
var hand: Node3D
var _host
var _hero: Dictionary
var _actors: Array[Dictionary] = []
var _streets: Array[Dictionary] = []
var _halls: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()
var _materials: Dictionary = {}
var _key := ""
var _last := Vector3.ZERO
var _velocity := 0.0
var _inside := false
var _obstacles: Array[Vector3] = []
var _bounds: Array[Rect2] = []
var _blocks: Array[PackedVector2Array] = []
var _edge := PackedVector2Array()


func build(host) -> void:
	_host = host
	_rng.seed = 579102
	_hero = _character(0)
	hand = Node3D.new()
	hand.name = "Hand"
	_hero.body.add_child(hand)
	_meter()
	_routes()
	for i in range(maxi(6,_streets.size())):
		_actors.append(_character(i+1))
	visible = false


func _material(tint:String) -> StandardMaterial3D:
	if not _materials.has(tint):
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(tint)
		material.roughness = .83
		_materials[tint] = material
	return _materials[tint]


func _part(parent:Node3D, at:Vector3, size:Vector3, tint:String, radius:=0.0, rotation_x:=0.) -> MeshInstance3D:
	var obj := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = _material(tint)
	if radius <= .0:
		obj.mesh = mesh
	else:
		# Flat rectangular panels with individually rounded edges and seams.
		mesh.subdivide_width=5
		mesh.subdivide_height=5
		mesh.subdivide_depth=5
		var arrays := mesh.get_mesh_arrays()
		var vertices:PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals:PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var half := size*.5-Vector3.ONE*radius
		for j in vertices.size():
			var mid := vertices[j].clamp(-half,half)
			var normal := (vertices[j]-mid).normalized()
			vertices[j] = mid + normal*radius
			normals[j] = normal
		arrays[Mesh.ARRAY_VERTEX]=vertices
		arrays[Mesh.ARRAY_NORMAL]=normals
		var rounded := ArrayMesh.new()
		rounded.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		rounded.surface_set_material(0,mesh.material)
		obj.mesh = rounded
	obj.position = at
	obj.rotation.x = rotation_x
	parent.add_child(obj)
	return obj


func _meter() -> void:
	# Matching graphite field meter. Screen faces the operator.
	_part(hand,Vector3(0,.043,0),Vector3(.096,.207,.058),"263338",.014)
	_part(hand,Vector3(.0,.077,.002),Vector3(.101,.139,.058),"e79a32",.010)
	_part(hand,Vector3(.0,.082,.029),Vector3(.090,.112,.009),"1b272d",.003)
	_part(hand,Vector3(.0,.087,.034),Vector3(.076,.085,.003),"11665c")
	for i in 4:
		var h := .009*(i+1)
		_part(hand,Vector3(-.024+.016*i,.058+h*.5,.036),Vector3(.011,h,.003),"89ffce")
	_part(hand,Vector3(0,.114,.036),Vector3(.055,.006,.004),"e3ffe9")
	_part(hand,Vector3(-.025,.179,0),Vector3(.016,.071,.016),"263338",.004)
	_part(hand,Vector3(.0,.002,.029),Vector3(.046,.016,.007),"e79a32")
	_material("89ffce").emission_enabled=true
	_material("89ffce").emission=Color("6fdcc5")


func _strap(parent:Node3D,a:Vector3,b:Vector3) -> void:
	var part:=_part(parent,a.lerp(b,.5),Vector3(.033,.016,a.distance_to(b)+.009),"253743")
	var z:=(b-a).normalized()
	var y:=z.cross(Vector3.RIGHT).normalized()
	part.basis=Basis(y.cross(z),y,z)


func _satchel(body:Node3D, id:int) -> Node3D:
	var bag := Node3D.new()
	body.add_child(bag)
	bag.name="Sac"
	var tint:String=BAGS[0] if id==0 else BAGS[_rng.randi_range(1,BAGS.size()-1)]
	var trim := "242f39"
	_part(bag,Vector3(0,.039,.165),Vector3(.289,.385,.154),tint,.045)
	_part(bag,Vector3(0,-.041,.245),Vector3(.236,.16,.066),tint,.022)
	_part(bag,Vector3(0,.025,.277),Vector3(.198,.011,.009),trim)
	_part(bag,Vector3(.078,.015,.284),Vector3(.014,.036,.009),"d2ba81")
	_part(bag,Vector3(0,.129,.245),Vector3(.081,.061,.009),"edddbf")
	_part(bag,Vector3(0,.13,.25),Vector3(.067,.048,.006),"17434b")
	if id==0:
		var patch:=Label3D.new()
		patch.text="R A G H E D"
		patch.font_size=48
		patch.pixel_size=.00055
		patch.modulate=Color("e8d2a9")
		patch.outline_size=0
		patch.position=Vector3(0,-.058,.282)
		patch.shaded=true
		bag.add_child(patch)
		_part(bag,Vector3(.0,-.059,.278),Vector3(.168,.044,.004),"242a30")
		var tag:=_part(bag,Vector3(-.102,-.045,.247),Vector3(.022,.08,.013),"d1b589",.004)
		tag.rotation.z=-.24
		# Stitched radio symbol on the survey student's day pack.
		for r:float in [.014,.024,.034]:
			for j in 6:
				var theta:=-.78+(j+.5)*.26
				var p:=Vector3(r*sin(theta),.112+r*cos(theta),.255)
				var stitch:=_part(bag,p,Vector3(.27*r,.004,.002),"f2e4c8")
				stitch.rotation.z=-theta
		_part(bag,Vector3(0,.115,.255),Vector3(.008,.008,.002),"f2e4c8")
	_part(bag,Vector3(.0,.246,.165),Vector3(.087,.015,.022),trim)
	for side in [-1.,1.]:
		var dx:float=side*.106
		var points: Array[Vector3] = [
			Vector3(dx,.202,.139),Vector3(dx,.294,.077),
			Vector3(dx,.316,-.025),Vector3(dx,.275,-.081),
			Vector3(dx,.152,-.111),Vector3(dx,.059,-.102),
			Vector3(dx*1.24,-.046,-.051),Vector3(dx*1.31,-.087,.047),
			Vector3(dx*1.23,-.102,.131)]
		for i in range(1,points.size()):
			_strap(bag,points[i-1],points[i])
		if id==0:
			var buckle:=points[4].lerp(points[5],.51)
			_part(bag,buckle,Vector3(.039,.035,.023),"202e38",.004,.13)
			_part(bag,buckle-Vector3(0.,0.,.013),Vector3(.029,.019,.005),"9b8a62",0.,.13)
			_part(bag,buckle-Vector3(0.,0.,.016),Vector3(.022,.011,.003),"344855",0.,.13)
			for j in range(9):
				var stitch:=points[3].lerp(points[4],.1+.095*j)
				_part(bag,stitch+Vector3(.011*side,0.,-.009),Vector3(.0018,.007,.0015),"9da99c",0.,.23)
		_part(bag,Vector3(dx*.32,.228,.165),Vector3(.012,.038,.021),trim)
	return bag


const FABRIC := """
shader_type spatial;
uniform sampler2D fibres : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tint : source_color;
uniform bool jacket;
void fragment(){
	vec3 raw=texture(fibres,UV).rgb;
	float weave=clamp(dot(raw,vec3(.25,.6,.15))*4.8,.67,1.12);
	weave+=.075*sin(UV.y*18.+.5*sin(UV.x*11.))+.036*cos(UV.x*28.+UV.y*4.);
	vec2 centre=vec2(abs(UV.x-4.189),UV.y);
	float trim=1.-smoothstep(.018,.031,abs(centre.x-.399));
	float hem=1.-smoothstep(.019,.032,abs(centre.y-.82));
	float seam=1.-smoothstep(.007,.015,abs(centre.x-.487));
	float brass=1.-smoothstep(.039,.055,length(vec2(centre.x-.435,mod(centre.y+.18,.548)-.274)));
	float pocket=1.-smoothstep(.017,.031,abs(centre.y-3.26-.19*abs(centre.x-.811)));
	pocket*=smoothstep(.52,.54,centre.x)*(1.-smoothstep(1.07,1.11,centre.x));
	float edge=1.-smoothstep(.011,.022,abs(abs(centre.x-.811)-.275));
	edge*=smoothstep(2.68,2.72,centre.y)*(1.-smoothstep(3.34,3.36,centre.y));
	float stitch=smoothstep(.24,.49,sin(centre.y*130.));
	trim=max(trim,max(hem,edge*.52));
	float sheen=sin(UV.x*738.)*sin(UV.y*972.)*.021;
	ALBEDO=tint*(weave+sheen);
	if(jacket) {
		ALBEDO*=1.-.46*trim-.32*pocket;
		ALBEDO+=vec3(.17,.144,.088)*seam*stitch;
		ALBEDO=mix(ALBEDO,vec3(.44,.31,.14),brass);
	}
	ROUGHNESS=.86;
	SPECULAR=.20;
}
"""


func _wear(actor:Dictionary,hero:bool) -> void:
	if DisplayServer.get_name()=="headless":return
	var mesh:MeshInstance3D=actor.mesh
	for j in mesh.mesh.get_surface_count():
		var source:StandardMaterial3D=mesh.mesh.surface_get_material(j)
		var label:=source.resource_name
		if label.get_slice("_",0) in ["Face","Hair","Cap","Beanie"]:
			mesh.set_surface_override_material(j,_visage.hidden)
			continue
		var mat:StandardMaterial3D=source.duplicate()
		mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		if hero:
			if label.begins_with("Skin"):mat.albedo_color=_visage.tone(0)
			if label.begins_with("Hair"):mat.albedo_color=Color("342019")
			if label=="Jacket_Denim" or label=="Track_Purple" or label=="Tee_Red":
				if mat.albedo_texture!=null:
					var shader:=Shader.new()
					shader.code=FABRIC
					var weave:=ShaderMaterial.new()
					weave.shader=shader
					weave.set_shader_parameter("fibres",mat.albedo_texture)
					weave.set_shader_parameter("jacket",label=="Jacket_Denim")
					weave.set_shader_parameter("tint",Color(COLOURS[_outfit]))
					mesh.set_surface_override_material(j,weave)
					continue
				mat.albedo_color=Color(COLOURS[_outfit])
			if label=="Jeans_Black":mat.albedo_color=Color("274063")
		else:
			if label.begins_with("Hair"):mat.albedo_color=Color(HAIR[actor.id%HAIR.size()])
			if label.get_slice("_",0) in ["Jacket","Polo","Hoodie","Sweater","Puffer","Track","Tee","Cap","Beanie"]:
				if actor.id>10 and label!="Track_White":
					mat.albedo_color=Color(COLOURS[(actor.id+actor.id/7)%6]).lightened(.13)
				if label=="Jacket_Denim":mat.albedo_color=Color("6377af")
		if label.begins_with("Skin"):
			mat.albedo_color=_visage.tone(_visage.select(actor.id,actor.female)).darkened(.047)
			mat.albedo_texture=null
		mesh.set_surface_override_material(j,mat)


func _ornament(body:Node3D,hero:bool,id:int,female:bool) -> Node3D:
	var anchor:=Node3D.new()
	body.add_child(anchor)
	if female:
		for side in [-1.,1.]:
			var e:=MeshInstance3D.new()
			var ring:=TorusMesh.new()
			ring.inner_radius=.007
			ring.outer_radius=.009
			ring.rings=12
			ring.ring_segments=8
			ring.material=_material("bf8e37")
			e.mesh=ring
			e.position=Vector3(.078*side,.025,.004)
			e.rotation.z=PI*.5
			anchor.add_child(e)
	if (not hero and id%5==2) or hero and _style==2:
		for side in [-1.,1.]:
			var lens:=MeshInstance3D.new()
			var rim:=TorusMesh.new()
			rim.inner_radius=.023
			rim.outer_radius=.0255
			rim.rings=24
			rim.ring_segments=6
			rim.material=_material("342825")
			lens.mesh=rim
			lens.position=Vector3(side*.032,.061,-.123)
			lens.rotation=Vector3(PI*.5,-side*.18,0.)
			anchor.add_child(lens)
			var arm:=_part(anchor,Vector3(side*.068,.065,-.061),Vector3(.003,.004,.117),"352620")
			arm.rotation.y=side*.18
		_part(anchor,Vector3(0,.065,-.127),Vector3(.018,.003,.004),"352620")
	return anchor


func _device(parent:Node3D,notebook:bool) -> Node3D:
	var prop:=Node3D.new()
	parent.add_child(prop)
	prop.name="Cahier" if notebook else "Telephone"
	if notebook:
		_part(prop,Vector3.ZERO,Vector3(.171,.231,.021),"22475c",.006)
		_part(prop,Vector3(.002,.001,0),Vector3(.167,.225,.013),"f0e9da",.004)
		_part(prop,Vector3(0,0,.012),Vector3(.161,.221,.003),"fff5e8")
		for i in range(8):
			_part(prop,Vector3(0,.073-i*.018,.014),Vector3(.112,.002,.001),"889ea0")
	else:
		_part(prop,Vector3.ZERO,Vector3(.074,.146,.012),"162c38",.005)
		_part(prop,Vector3(0,.002,.0061),Vector3(.064,.126,.002),"a9cbc8")
		_part(prop,Vector3(.008,.031,.0073),Vector3(.039,.016,.001),"358478")
		_part(prop,Vector3(-.008,.003,.0073),Vector3(.041,.022,.001),"f0f4e8")
	prop.hide()
	return prop


func _character(id:int) -> Dictionary:
	var hero:=id==0
	var woman:=hero or id%2==1
	var idx:=id/2 if woman else id/2-1
	var type:=_style if hero else posmod(idx+int(woman)*2,5)
	var body:=Node3D.new()
	body.name="Raghed" if hero else "Usager_%02d"%id
	add_child(body)
	var model:Node3D=(WOMEN[type] if woman else MEN[type]).instantiate()
	body.add_child(model)
	model.rotation.y=PI
	var height:=1.69 if hero else _rng.randf_range(1.59,1.76)+(0. if woman else .10)
	var skin:MeshInstance3D=model.find_children("*","MeshInstance3D",true,false)[0]
	var sk:Skeleton3D=model.find_children("*","Skeleton3D",true,false)[0]
	var anim:AnimationPlayer=model.find_children("*","AnimationPlayer",true,false)[0]
	var factor:=height/skin.get_aabb().size.y
	model.scale=Vector3.ONE*factor
	anim.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for clip in ["Idle","Walk","Run"]:anim.get_animation(clip).loop_mode=Animation.LOOP_LINEAR
	anim.play("Idle")
	anim.advance(_rng.randf()*3.)
	var pack:Node3D
	if hero or id%5==1 and woman and type!=4:
		pack=_satchel(body,id)
	var ornament:=_ornament(body,hero,id,woman)
	var bones:Dictionary={}
	for n in ["Head","Chest","Hips","Neck","Spine","UpperLeg_L","LowerLeg_L","UpperLeg_R","LowerLeg_R","UpperArm_R","LowerArm_R","UpperArm_L","LowerArm_L","Hand_R","Hand_L"]:
		bones[n]=sk.find_bone(n)
	var info:Dictionary={"body":body,"id":id,"female":woman,"name":"Raghed" if hero else (NAMES_F[idx] if woman else NAMES_M[idx]),"model":model,"rig":sk,"anim":anim,"bag":pack,"bones":bones,"height":height,"mesh":skin,"face":null,"gaze":0.,"ornament":ornament,"seed":_rng.randf()*TAU,"action":0.,"speech":0.,"hold":1. if hero else 0.,"gesture":0.,"clip":"Idle","phase":0.,"prop":null,"near":false}
	if not hero and id%4==1:info.prop=_device(body,id%8==1)
	_wear(info,hero)
	_retouch(info,skin,sk,woman)
	_visage.attach(info)
	body.hide()
	return info


func _turn_joint(sk:Skeleton3D,b:int,axis:Vector3,angle:float) -> void:
	sk.set_bone_pose_rotation(b,sk.get_bone_pose_rotation(b)*Quaternion(axis,angle))


func _direct(sk:Skeleton3D,b:int,target:Vector3,strength:float) -> void:
	if strength<.001:return
	var parent:=sk.get_bone_global_pose(sk.get_bone_parent(b)).basis
	var axis:=sk.get_bone_rest(b+1).origin.normalized() if not sk.get_bone_name(b).begins_with("Hand") else sk.get_bone_rest(b).origin.normalized()
	var from:=sk.get_bone_pose_rotation(b)
	var aim:=parent.inverse()*Vector3(-target.x,target.y,-target.z).normalized()
	var q:=Quaternion(from*axis,aim)*from
	sk.set_bone_pose_rotation(b,from.slerp(q.normalized(),strength))


func _pose(actor:Dictionary,dt:float,speed:float,hero:bool) -> void:
	var anim:AnimationPlayer=actor.anim
	var sk:Skeleton3D=actor.rig
	var bones:Dictionary=actor.bones
	var standing:=hero and (_air or absf(_stride_turn)>.4)
	var clip:="Idle" if speed<.14 and not standing else ("Run" if speed>2.95 else "Walk")
	if anim.current_animation!=clip:anim.play(clip,.19)
	anim.speed_scale=1.0 if clip=="Idle" else clampf(speed/(3.17 if clip=="Run" else 1.27),.67,1.65)
	if hero and _air:anim.speed_scale=.31
	# Reset unkeyed rotations before applying layered gestures.
	sk.reset_bone_poses()
	anim.advance(dt)
	var voice:=_speaking_id==(-1 if hero else int(actor.id))
	var t:float=_clock+actor.seed
	var engaged:=hero and _talk_id>=0 or not hero and _talk_id==int(actor.id)
	var reading:bool=not hero and actor.prop!=null and not engaged and speed<.14 and not actor.near
	actor.hold=move_toward(actor.hold,1. if (hero and not holstered and not engaged or reading) else 0.,dt*4.7)
	actor.gesture=move_toward(actor.gesture,1. if voice else (.55 if actor.near and sin(t*1.7)>.42 and not engaged else 0.),dt*3.1)
	actor.speech=move_toward(actor.speech,1. if voice else 0.,dt*8.)
	var speech:float=actor.speech
	var grip:float=actor.hold
	var gesture:float=actor.gesture
	var blink:=1.-smoothstep(.01,.087,absf(fposmod(t,4.16)-.105))
	if actor.face!=null:
		actor.face.set_shader_parameter("blink",blink)
		actor.face.set_shader_parameter("speech",speech*(.43+.36*sin(24.*t)+.16*sin(11.3*t)))
		actor.face.set_shader_parameter("smile",.61 if engaged else (.39 if hero else .17))
		actor.teeth.visible=speech>.66 and sin(24.*t)>.08
	_turn_joint(sk,bones.Head,Vector3.RIGHT,grip*(.11 if hero else .31)+speech*(.055*sin(5.6*t)))
	_turn_joint(sk,bones.Head,Vector3.UP,sin(t*1.14)*.067+actor.gaze)
	_turn_joint(sk,bones.Spine,Vector3.UP,.05*gesture*sin(t*3.7))
	if hero:
		var air:=clampf(_air_time*7.,0.,1.)*(.82+.18*clampf(_fall/3.,-1.,1.))
		var crouch:=sin(PI*clampf(_land/.34,0.,1.))
		_turn_joint(sk,bones.Spine,Vector3.FORWARD,_stride_turn*.049)
		_turn_joint(sk,bones.Chest,Vector3.RIGHT,.136*crouch+air*.08+clampf((speed-3.)*.039,0.,.125))
		_turn_joint(sk,bones.UpperLeg_R,Vector3.RIGHT,-.55*crouch-.82*air)
		_turn_joint(sk,bones.UpperLeg_L,Vector3.RIGHT,-.48*crouch-.27*air)
		_turn_joint(sk,bones.LowerLeg_L,Vector3.RIGHT,.96*crouch+1.02*air)
		_turn_joint(sk,bones.LowerLeg_R,Vector3.RIGHT,1.08*crouch+.61*air)
		_turn_joint(sk,bones.UpperArm_L,Vector3.RIGHT,.51*air)
		actor.model.position.y=-.097*crouch
	if grip>.0:
		_direct(sk,bones.UpperArm_R,Vector3(.22,-.96,-.28),grip)
		_direct(sk,bones.LowerArm_R,Vector3(-.14,.57,-.81),grip)
		_direct(sk,bones.Hand_R,Vector3(-.24,.6,-.77),grip)
	if gesture>.0:
		_direct(sk,bones.UpperArm_L,Vector3(-.30,-.9,-.24),gesture)
		_direct(sk,bones.LowerArm_L,Vector3(-.46*sin(3.*t),.33+.29*sin(t*4.1),-.83),gesture)
		_direct(sk,bones.Hand_L,Vector3(-.16,.52+.29*sin(t*5.),-.76),gesture)
	var local:Transform3D=actor.model.transform
	var wrist:=local*sk.get_bone_global_pose(bones.Hand_R)
	actor.hands[0].transform=local*sk.get_bone_global_pose(bones.Hand_L)
	actor.hands[1].transform=wrist
	var prop:Node3D=hand if hero else actor.prop
	if prop:
		prop.visible=grip>.10 if hero else grip>.45
		prop.position=wrist.origin+Vector3(-.037,.069,-.042)
		prop.rotation=Vector3(-.51,-.31,0.)
	var head:=local*sk.get_bone_global_pose(bones.Head)
	var face:Node3D=actor.ornament
	face.position=head.origin
	face.basis=head.basis*Basis(Vector3.UP,PI)
	if actor.bag:
		var chest:=local*sk.get_bone_global_pose(bones.Chest)
		var pack:Node3D=actor.bag
		pack.position=chest.origin+Vector3(0,-.081,-.008)
		pack.basis=chest.basis*Basis(Vector3.UP,PI)



func _ring(points:Array) -> PackedVector2Array:
	var out:=PackedVector2Array()
	for p in points:out.append(Vector2(p[0],p[1]))
	return out


func _clear(p:Vector2,poly:PackedVector2Array,r:float) -> bool:
	for j in poly.size():
		var q:=Geometry2D.get_closest_point_to_segment(p,poly[j-1],poly[j])
		if q.distance_squared_to(p)<r*r:return false
	return true


func _outside_ok(p:Vector2) -> bool:
	if not Geometry2D.is_point_in_polygon(p,_edge):return false
	for j in _blocks.size():
		if _bounds[j].has_point(p):
			if Geometry2D.is_point_in_polygon(p,_blocks[j]) or not _clear(p,_blocks[j],.83):
				return false
	for v in _obstacles:
		var dx:=v.x-p.x
		if absf(dx)>v.z:continue
		var dz:=v.y-p.y
		if dx*dx+dz*dz<v.z*v.z:return false
	return true


func _route(a:Vector2,b:Vector2,t:float) -> Dictionary:
	var direction:=1. if _rng.randf()<.5 else -1.
	var axis:=(b-a).normalized()
	return {"a":a,"b":b,"axis":axis,"p":a.lerp(b,t),"length":a.distance_to(b),"dir":direction,
		"distance":a.distance_to(b)*t,"speed":_rng.randf_range(.93,1.48),"timer":0.,
		"angle":atan2(-axis.x*direction,-axis.y*direction),"wait":0.}


func _routes() -> void:
	var data:Dictionary=_host.campus
	_edge=_ring(data.boundary)
	for building in data.buildings:
		var poly:=_ring(building.polygon)
		var box:=Rect2(poly[0],Vector2.ZERO)
		for p in poly:box=box.expand(p)
		_blocks.append(poly)
		_bounds.append(box.grow(1.0))
	for t in data.trees:
		_obstacles.append(Vector3(t.x,t.z,.74))
	var furniture=_host.solids.get_node_or_null("Furniture")
	if furniture!=null and furniture.get("_occupied")!=null:
		for v:Vector3 in furniture._occupied:
			_obstacles.append(Vector3(v.x,v.y,v.z+.45))
	_groups()
	var tracks:Array[Dictionary]=[]
	# The route follows an actual path segment. Split at blocked samples
	# instead of connecting distant waypoints through architecture.
	for item in data.paths:
		if item.kind!="path":continue
		var ring:=_ring(item.points)
		for j in range(1,ring.size()):
			var a:=ring[j-1]
			var b:=ring[j]
			var length:=a.distance_to(b)
			if length<6.:continue
			var axis:=(b-a)/length
			var n:=ceili(length/.37)
			var start:=-1
			for k in range(n+2):
				var p:=a.lerp(b,float(k)/n)
				if k<=n and _outside_ok(p):
					if start<0:start=k
				elif start>=0:
					if k-start>=17:
						var left:=a+axis*(length*(start+1)/n)
						var right:=a+axis*(length*(k-2)/n)
						var rank:=minf(50.,left.distance_to(right))+_rng.randf_range(0.,29.)
						if left.lerp(right,.5).distance_to(Vector2(-30,27))<40.:rank+=22.
						tracks.append({"a":left,"b":right,"rank":rank})
					start=-1
	tracks.sort_custom(func(x,y):return x.rank>y.rank)
	for track in tracks:
		if _streets.size()>=MAX_WALKERS:break
		for attempt in 4:
			var candidate:=_route(track.a,track.b,_rng.randf_range(.12,.88))
			var spaced:=true
			for old in _streets:
				if old.p.distance_to(candidate.p)<6.:
					spaced=false
					break
			if spaced:
				_streets.append(candidate)
				break


func _inside_routes(f:Dictionary) -> void:
	_halls.clear()
	for room in f.rooms:
		if room.kind!="hall":continue
		var poly:=_ring(room.polygon)
		if poly.size()<3:continue
		# Project a family of lines along the circulation axis and keep the
		# longest walkable line. A concavity stops the line at the first wall.
		var axis:=Vector2.ZERO
		for j in poly.size():
			var edge:=poly[j]-poly[j-1]
			if edge.length_squared()>axis.length_squared():axis=edge
		axis=axis.normalized()
		var cross:=axis.orthogonal()
		var ext:=Rect2(Vector2(poly[0].dot(axis),poly[0].dot(cross)),Vector2.ZERO)
		for p in poly:ext=ext.expand(Vector2(p.dot(axis),p.dot(cross)))
		var left:=Vector2.ZERO
		var right:=Vector2.ZERO
		var longest:=0.
		var n:=ceili(ext.size.x/.32)
		var widths:=maxi(4,ceili(ext.size.y/.36))
		for j in range(1,widths):
			var v:=ext.position.y+ext.size.y*float(j)/widths
			var origin:=axis*ext.position.x+cross*v
			var start:=-1
			for k in range(n+2):
				var p:=origin+axis*(k*.32)
				if k<=n and Geometry2D.is_point_in_polygon(p,poly) and _clear(p,poly,.66):
					if start<0:start=k
				elif start>=0:
					var length:=(k-1-start)*.32
					if length>longest:
						longest=length
						left=origin+axis*(start*.32)
						right=p-axis*.32
					start=-1
		if longest<2.4:continue
		# One lane per side with a clear centreline for the visitor.
		var count:=clampi(floori(longest/15.)+1,1,5)
		for i in count:
			if _halls.size()>=_actors.size():return
			var off:=cross*(.22 if i%2==0 else -.22)
			var a:=left.lerp(right,float(i)/count)+off+axis*.38
			var b:=left.lerp(right,float(i+1)/count)+off-axis*.38
			var r:=_route(a,b,_rng.randf_range(.25,.75))
			r.speed=_rng.randf_range(.86,1.17)
			_halls.append(r)


func _turn(route:Dictionary) -> void:
	route.dir=-route.dir
	route.timer=_rng.randf_range(.82,2.51)
	route.wait=0.


func _step(route:Dictionary,others:Array[Dictionary],body:Vector2,dt:float) -> float:
	if route.timer>0.:
		route.timer-=dt
		return 0.
	var direction:Vector2=route.axis*route.dir
	var travel:float=route.distance+route.speed*dt*route.dir
	if travel<0. or travel>route.length:
		_turn(route)
		return 0.
	var next:Vector2=route.a+route.axis*travel
	var blocked:=body.distance_squared_to(next)<1.01 and (body-next).dot(direction)>0.
	if not blocked:
		for other in others:
			var off:Vector2=other.p-next
			if off.length_squared()<.68 and off.dot(direction)>0.:
				if other.a==route.a and other.b==route.b:continue
				blocked=true
				break
	if blocked:
		route.wait+=dt
		if route.wait>1.35:_turn(route)
		return 0.
	route.wait=0.
	route.distance=travel
	route.p=next
	return route.speed


func _rest(p:Vector2,aim:Vector2,group:int) -> void:
	var r:=_route(p,p+Vector2(.001,0.),0.)
	r["rest"]=true
	r["group"]=group
	r["look"]=aim
	r.angle=atan2(-aim.x,-aim.y)
	_streets.append(r)


func _groups() -> void:
	var first:=Vector2(-10.79,40.67)
	if not _outside_ok(first):
		for i in 40:
			var q:=first+Vector2.from_angle(i*2.4)*(.04*i)
			if _outside_ok(q):
				first=q
				break
	_rest(first,Vector2(1.,.1),0)
	var count:=0
	for plaza in _host.campus.plazas:
		var border:=_ring(plaza)
		var p:=Vector2.ZERO
		for v in border:p+=v
		p/=border.size()
		if not _outside_ok(p) or p.distance_to(first)<6.:continue
		for i in 8:
			var d:=Vector2.from_angle(i*PI*.25)
			var q:=p+d*1.65
			if not _outside_ok(q):continue
			count+=1
			_rest(p,d,count)
			_rest(q,-d,count)
			break
		if count>=5:break


func nearest_npc(pos:Vector3,distance:=3.) -> Dictionary:
	var found:Dictionary={}
	if not visible:return found
	var here:=Vector2(pos.x,pos.z)
	for person in _actors:
		var node:Node3D=person.body
		if not node.visible:continue
		var target:=Vector2(node.position.x,node.position.z)
		var gap:=here.distance_to(target)
		if gap>distance:continue
		if _inside:
			var hidden:=false
			for w in _host.explorer.fl.walls:
				if w[4] in ["entrance","door"]:continue
				if Geometry2D.segment_intersects_segment(here,target,Vector2(w[0],w[1]),Vector2(w[2],w[3]))!=null:
					hidden=true
					break
			if hidden:continue
		distance=gap
		found={"id":person.id,"female":person.female,"gender":"female" if person.female else "male","name":person.name,"position":node.global_position,"distance":gap,"height":person.height}
	return found


func talk_to(id:int,active:=true) -> void:
	_talk_id=id if active and id>=1 and id<=_actors.size() else -1
	if _talk_id<0:_speaking_id=-2


func speaking(id:int,enabled:bool) -> void:
	if enabled:_speaking_id=id
	elif _speaking_id==id:_speaking_id=-2


func player_motion(airborne:bool,vertical_speed:float) -> void:
	if _air and not airborne:_land=.34
	_air=airborne
	_fall=vertical_speed


func blocked(p:Vector2,radius:=.32) -> bool:
	if not visible:return false
	for v in users:
		var dst:=p.distance_squared_to(Vector2(v.x,v.z))
		if dst<(radius+.255)*(radius+.255) and dst<Vector2(_last.x,_last.z).distance_squared_to(Vector2(v.x,v.z)):
			return true
	return false


func customize(outfit:int,style:=0) -> void:
	_outfit=posmod(outfit,COLOURS.size())
	_style=posmod(style,3)
	if _hero.is_empty():return
	var old:Node3D=_hero.body
	_hero=_character(0)
	hand.reparent(_hero.body,false)
	_hero.body.transform=old.transform
	_hero.body.visible=old.visible
	old.hide()
	old.queue_free()
	_pose(_hero,.001,_velocity,true)


func portrait(id:int=-1) -> Dictionary:
	var actor:Dictionary=_hero if id<=0 else _actors[clampi(id-1,0,_actors.size()-1)]
	var root:Node3D=actor.body
	var anchor:Node3D=actor.ornament
	var eyes:=anchor.global_position-anchor.global_basis.z*.097+anchor.global_basis.y*.064
	return {"eyes":eyes,"forward":-root.global_basis.z,"height":actor.height,"position":root.global_position,"body":root,"name":actor.name,"female":actor.female}


func tick(delta:float,active:bool,indoor:bool,bodypos:Vector3,heading:float,third:bool) -> void:
	users.clear()
	if not active:
		visible=false
		_velocity=0.
		_last=bodypos
		return
	var dt:=clampf(delta,.00001,.10)
	_clock+=dt
	var moved:=Vector2(bodypos.x-_last.x,bodypos.z-_last.z).length()
	if not visible or _inside!=indoor or moved>1.2:
		_velocity=0.
		_last_heading=heading
		_stride_turn=0.
	else:
		_velocity=move_toward(_velocity,moved/dt,dt*15.)
	_stride_turn=lerpf(_stride_turn,clampf(angle_difference(_last_heading,heading)/dt,-2.7,2.7),1.-exp(-dt*8.))
	_air_time=clampf(_air_time+(dt if _air else -dt),0.,.18)
	_land=maxf(0.,_land-dt)
	_last_heading=heading
	_last=bodypos
	_inside=indoor
	visible=true
	var actor:Node3D=_hero.body
	actor.visible=third
	var ground:=.014 if indoor else .055
	actor.position=Vector3(bodypos.x,maxf(bodypos.y,ground),bodypos.z)
	actor.rotation.y=heading
	if third or _talk_id>=0:_pose(_hero,dt,_velocity,true)
	if indoor:
		var f:Dictionary=_host.explorer.fl
		var key:=str(f.building)+"/"+str(f.level)
		if key!=_key:
			_key=key
			_inside_routes(f)
	var routes:=_halls if indoor else _streets
	var visitor:=Vector2(bodypos.x,bodypos.z)
	for i in _actors.size():
		var walker:Dictionary=_actors[i]
		var node:Node3D=walker.body
		if i>=routes.size():
			node.hide()
			continue
		var track:Dictionary=routes[i]
		var talking:bool=walker.id==_talk_id
		var rest:bool=track.get("rest",false)
		var speed:=0. if talking or rest else _step(track,routes,visitor,dt)
		var p:Vector2=track.p
		var distance:=p.distance_squared_to(visitor)
		node.visible=distance>.13 and distance<WALK_RANGE*WALK_RANGE
		var dir:Vector2=track.look if rest else track.axis*track.dir
		if talking or rest and (distance<5.5 or walker.id==1 and fposmod(_clock,8.)>5.):
			dir=visitor-p
		track.angle=rotate_toward(track.angle,atan2(-dir.x,-dir.y),dt*4.6)
		if not node.visible:continue
		node.position=Vector3(p.x,ground,p.y)
		node.rotation.y=track.angle
		users.append(node.position)
		walker.phase+=dt
		if distance>36.*36. and walker.phase<.06:continue
		var look:=angle_difference(node.rotation.y,atan2(p.x-visitor.x,p.y-visitor.y))
		var head_yaw:=clampf(look,-.6,.6) if distance<14. and absf(look)<1.58 else 0.
		walker.gaze=lerpf(walker.gaze,head_yaw,1.-exp(-dt*4.))
		walker.near=rest and track.get("group",0)>0
		_pose(walker,walker.phase,speed,false)
		walker.phase=0.



var _retouched:Dictionary={}
var _fingers:Dictionary={}

func _retouch(actor:Dictionary,skin:MeshInstance3D,sk:Skeleton3D,gender:bool) -> void:
	# The source meshes use a continuous hand silhouette. Keep the palm and
	# the existing wrist skinning; construct four independent fingers on it.
	var key:=skin.mesh.get_instance_id()
	var hands:Array[MeshInstance3D]=[]
	if not _retouched.has(key):
		var dst:=ArrayMesh.new()
		var left:=sk.get_bone_global_rest(sk.find_bone("Hand_L")).origin
		var head_h:=sk.get_bone_global_rest(sk.find_bone("Head")).origin.y
		for i in skin.mesh.get_surface_count():
			var a:=skin.mesh.surface_get_arrays(i)
			var mat:=skin.mesh.surface_get_material(i)
			if mat.resource_name.begins_with("Skin"):
				var verts:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
				for k in verts.size():
					var v:=verts[k]
					if v.y>head_h-.073 and absf(v.x)<.14:
						var fade:=smoothstep(head_h-.074,head_h+.007,v.y)
						verts[k].x*=1.-fade*(.87 if absf(v.x)>.055 else .49)
						verts[k].z*=1.-fade*.33
						continue
					var sign_x:=signf(v.x)
					if absf(v.x)<left.x-.014:continue
					var wrist:=left*Vector3(sign_x,1.,1.)
					var axis:=Vector3(.643*sign_x,-.766,0)
					var d:=(v-wrist).dot(axis)
					var stop:=.086 if gender else .093
					if d>stop and d<.24:
						verts[k]-=axis*(d-stop)*.91
				a[Mesh.ARRAY_VERTEX]=verts
			dst.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
			dst.surface_set_material(i,mat)
		_retouched[key]=dst
	skin.mesh=_retouched[key]
	for side in ["L","R"]:
		var bone:=sk.find_bone("Hand_"+side)
		var idx:String=str(gender)+side
		if not _fingers.has(idx):
			_fingers[idx]=_hand_mesh(sk.get_bone_rest(bone).origin.normalized(),side=="L",gender)
		var hand_mesh:=MeshInstance3D.new()
		hand_mesh.mesh=_fingers[idx]
		var mat:StandardMaterial3D=skin.get_active_material(0).duplicate()
		mat.vertex_color_use_as_albedo=true
		mat.roughness=.76
		mat.cull_mode=BaseMaterial3D.CULL_DISABLED
		hand_mesh.material_override=mat
		actor.body.add_child(hand_mesh)
		hands.append(hand_mesh)
	actor["hands"]=hands


func _hand_mesh(axis:Vector3,left:bool,female:bool) -> ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var outside:=Vector3(.766 if left else -.766,.643,0)
	var factor:=1.0 if female else 1.078
	for i in range(5):
		var length:float=[.079,.089,.082,.065,.037][i]
		var radius:float=[.0089,.0091,.00835,.0074,.0096][i]
		var root:=axis*.079+Vector3.BACK*(.028-.0184*i)
		if i==4:root=axis*.057+Vector3.BACK*.044
		var positions:=PackedVector3Array()
		var normals:=PackedVector3Array()
		for j in range(11):
			var t:=j/10.
			var point:=root+axis*length*t+Vector3.BACK*(1.5-i)*.0041*t-outside*(.002+.023*t*t*(1.+.10*i))
			var forward:=Vector3.BACK
			if i==4:
				point=root+axis*length*t+Vector3.BACK*.021*t-outside*.024*t
				forward=(Vector3.BACK-axis*.42).normalized()
			var r:=radius*(1.-.24*t+.044*cos(t*TAU*2.))
			if j>=9:r*=.82 if j==9 else .08
			for k in range(10):
				var n:=outside*cos(k*TAU/10.)+forward*sin(k*TAU/10.)
				positions.append((point+n*r)*factor)
				normals.append(n.normalized())
		for j in range(10):
			for k in range(10):
				var a:=j*10+k
				var b:=j*10+(k+1)%10
				var tri:=[a,b,a+10,b,b+10,a+10] if not left else [a,a+10,b,b,a+10,b+10]
				var nail:=j>=7 and j<9 and (k==0 or k==9)
				for n in tri:
					st.set_color(Color(1.0,1.16,1.25) if nail else Color.WHITE)
					st.set_normal(normals[n])
					st.add_vertex(positions[n])
	return st.commit()


func _locks(anchor:Node3D) -> void:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [-1.,1.]:
		for j in range(9):
			var f:=float(j)/8.
			var a:=Vector3(-.014+side*.003,.129+f*.036,-.087+f*.026)
			var b:=Vector3(side*.042,.078+f*.094,-.134+f*.025)
			var c:=Vector3(side*.079,.116+f*.011,-.073+f*.055)
			var d:=Vector3(side*.077,.037+f*.041,-.02+f*.051)
			var lock:=j==0 or j==1
			if lock:
				a=Vector3(side*.061,.114,-.055)
				b=Vector3(side*(.094+j*.006),.063,-.061)
				c=Vector3(side*.061,.035,-.05)
				d=Vector3(side*(.082-j*.009),-.026-j*.026,-.038+j*.014)
			var verts:=PackedVector3Array()
			var norms:=PackedVector3Array()
			var shade:=Color("241914").lerp(Color("52362a"),fmod(float(j)*.63,1.))
			for i in 17:
				var t:=i/16.
				var r:=(.004 if lock else .009)*(.41+.83*sin(PI*pow(t,.82)))*(1.-.75*t*t)
				var p:=a.bezier_interpolate(b,c,d,t)
				var dir:=a.bezier_derivative(b,c,d,t).normalized()
				var right:=dir.cross(Vector3.FORWARD).normalized()
				var up:=right.cross(dir)
				for k in 8:
					var ang:=k*PI/4.
					var normal:=right*cos(ang)+up*sin(ang)
					norms.append(normal.normalized())
					verts.append(p+normal*r)
			for i in 16:
				for k in 8:
					var m:=i*8+k
					var n:=i*8+(k+1)%8
					for index in [m,n,m+8,n,n+8,m+8]:
						st.set_color(shade)
						st.set_normal(norms[index])
						st.add_vertex(verts[index])
	var hair:=MeshInstance3D.new()
	hair.mesh=st.commit()
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.vertex_color_is_srgb=true
	mat.roughness=.55
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	hair.material_override=mat
	anchor.add_child(hair)


