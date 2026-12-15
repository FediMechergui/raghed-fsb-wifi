extends RefCounted
## CC0 MakeHuman topology and ocular geometry. See assets/visages/SOURCES.md.
const BASE:="res://assets/visages/"
const SKIN:="""
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 skin_tone : source_color;
uniform float blink;
uniform float speech;
uniform float smile;
uniform float eye_y;
uniform float lip_y;
uniform float phase;
uniform float shade;
uniform bool is_raghed;
varying vec3 loc;
varying float mask;
varying float ocular;
varying float arch;

void vertex(){
	loc=VERTEX;
	mask=UV2.x;
	ocular=step(.5,UV2.y);
	vec2 eye=vec2(abs(loc.x)-.029,loc.y-eye_y);
	float upper=clamp(-UV2.y,0.,1.)*(1.-ocular);
	float inner=smoothstep(.078,.091,-loc.z);
	float corner=smoothstep(.004,.022,abs(loc.x))*(1.-smoothstep(.02,.036,abs(loc.x)));
	float side=corner*(1.-smoothstep(.0,.022,abs(loc.y-lip_y)));
	float low=(1.-smoothstep(lip_y-.002,lip_y+.001,loc.y))*(1.-smoothstep(.007,.032,abs(loc.x)))*inner;
	float upper_lip=(1.-smoothstep(.0,.009,abs(loc.y-lip_y-.006)))*(1.-smoothstep(.008,.023,abs(loc.x)))*inner;
	float jaw=(1.-smoothstep(lip_y-.029,lip_y-.009,loc.y))*(1.-smoothstep(.01,.057,abs(loc.x)))*inner;
	VERTEX.y+=smile*(is_raghed ? .0086 : .006)*side*inner+speech*(upper_lip*.0017-.007*low-.0015*jaw);
	VERTEX.z+=speech*.002*(low+jaw);
	VERTEX.x+=sign(loc.x)*side*smile*.002*inner;
	VERTEX.y-=blink*upper*.009;
	VERTEX.z-=blink*upper*.0016;
	VERTEX.y+=blink*ocular*.00055;
	arch=sin(TIME*2.5+phase)*.0006+.0008*smile;
	float ear=smoothstep(.060,.075,abs(loc.x))*(1.-smoothstep(.015,.054,abs(loc.y-.045)))*(1.-smoothstep(.02,.064,abs(loc.z)));
	VERTEX.x-=sign(loc.x)*ear*.009;
	VERTEX.y+=arch*inner*(1.-smoothstep(.002,.014,abs(loc.y-eye_y-.018)))*(1.-ocular);
}
void fragment(){
	vec2 eye=vec2(abs(loc.x)-.029,loc.y-eye_y);
	vec2 uv=UV;
	float saccade=(sin(TIME*1.08+phase)+.22*sin(TIME*2.01+phase))*.00137;
	uv.x+=(is_raghed ? saccade*1.45 : saccade*.70+sign(loc.x)*.00185)*ocular;
	vec3 sample_rgb=texture(albedo_tex,uv,is_raghed ? -1.25 : 0.).rgb;
	float lids=1.-smoothstep(.006,.015,length(eye*vec2(.61,1.0)));
	float lidmask=(1.0-smoothstep(.011,.015,abs(eye.x)))*(1.0-smoothstep(.003,.008,abs(eye.y)));
	vec3 col=mix(skin_tone,sample_rgb,mask);
	float nose=exp(-pow(abs(loc.x)/.011,2.)-pow(abs(loc.y-.033)/.025,2.));
	float mouth=(1.-smoothstep(.018,.024,abs(loc.x)))*(1.-smoothstep(.005,.012,abs(loc.y-lip_y)));
	float throat=1.-smoothstep(.001,.004,abs(loc.y-lip_y));
	vec3 shut=skin_tone*(.88-.58*(1.-smoothstep(.00045,.0011,abs(eye.y+.003))));
	col=mix(col,shut,blink*max(ocular,lidmask));
	float grain=fract(52.982*fract(dot(floor(uv*vec2(8200.,6400.)),vec2(.06711056,.00583715))))-.5;
	col*=1.+grain*.031*(1.-ocular);
	col=mix(col,col*vec3(1.03,.899,.91),mouth);
	col=mix(col,col*vec3(1.02,.88,.91),mouth*.67);
	float wet=ocular*(1.-blink);
	ALBEDO=col*shade*vec3(.986,1.,1.022);
	ROUGHNESS=mix(.64+grain*.072-.102*mouth-.082*nose,.25,wet);
	SPECULAR=.29+.255*wet+.066*mouth;
	EMISSION=col*(.098+.047*wet);
	if(is_raghed){
		// Keep portrait detail in shadow and a restrained satin highlight on the lips.
		float cheeks = exp(-pow(abs(abs(loc.x)-.038)/.018,2.)-pow(abs(loc.y-.036)/.016,2.))*mask;
		float gloss=mouth*smoothstep(.05,.20,sample_rgb.r-sample_rgb.g);
		vec3 blush=mix(vec3(1.),vec3(1.04,.93,.965),cheeks);
		vec3 rose=mix(vec3(1.),vec3(1.,1.13,1.22),gloss);
		float temple=1.-smoothstep(.102,.140,loc.y+.24*abs(loc.x));
		vec3 hairline=mix(vec3(.59,.53,.52),vec3(1.),temple);
		ALBEDO*=blush*rose*vec3(.913,.987,1.09)*hairline;
		ROUGHNESS=.61+grain*.042-.155*gloss-.037*nose;
		ROUGHNESS=mix(ROUGHNESS,.32,wet);
		SPECULAR=.24-.07*wet+.047*gloss;
		EMISSION=col*(.112+.055*wet)*vec3(.94,1.,1.055);
		float roots=smoothstep(.123,.137,loc.y+.28*abs(loc.x));
		ALBEDO=mix(ALBEDO,vec3(.021,.010,.008),roots);
		EMISSION*=1.-roots;
	}

}
"""
var shapes:Dictionary={}
var shader:=Shader.new()
var hidden:=ShaderMaterial.new()
var palette:Array
var textures:Dictionary={}

func _init():
	shader.code=SKIN
	hidden.shader=Shader.new()
	hidden.shader.code="shader_type spatial;void vertex(){VERTEX=vec3(0.);}void fragment(){discard;}"
	palette=JSON.parse_string(FileAccess.get_file_as_string(BASE+"identity.json"))
	for sheet in ["campus","portrait","raghed"]:textures[sheet]=load(BASE+sheet+".png")

func select(id:int,woman:bool)->int:
	if id==0:return 0
	if woman:return [1,4,5,6][posmod((id-1)/2,4)]
	return [2,3,7,8,9][posmod(id/2-1,5)]

func tone(idx:int)->Color:
	var v:Array=palette[idx].color
	return Color(v[0]/255.,v[1]/255.,v[2]/255.)

func geometry(idx:int)->ArrayMesh:
	if shapes.has(idx):return shapes[idx]
	var f:=FileAccess.open(BASE+"face%d.bin"%idx,FileAccess.READ)
	var model:=ArrayMesh.new()
	for part in 2:
		var n:=f.get_32()
		var ntri:=f.get_32()
		var a:=[]
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX]=f.get_buffer(n*12).to_vector3_array()
		a[Mesh.ARRAY_NORMAL]=f.get_buffer(n*12).to_vector3_array()
		a[Mesh.ARRAY_TEX_UV]=f.get_buffer(n*8).to_vector2_array()
		a[Mesh.ARRAY_TEX_UV2]=f.get_buffer(n*8).to_vector2_array()
		a[Mesh.ARRAY_INDEX]=f.get_buffer(ntri*4).to_int32_array()
		model.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	f.close()
	shapes[idx]=model
	return model

func attach(actor:Dictionary):
	var idx:=select(actor.id,actor.female)
	var d:Dictionary=palette[idx]
	var skin:=ShaderMaterial.new()
	skin.shader=shader
	skin.set_shader_parameter("albedo_tex",textures[d.sheet])
	skin.set_shader_parameter("is_raghed",idx==0)
	skin.set_shader_parameter("skin_tone",tone(idx))
	skin.set_shader_parameter("eye_y",d.eye)
	skin.set_shader_parameter("lip_y",d.lip)
	skin.set_shader_parameter("shade",.88 if actor.id<10 else .87+.044*(int(actor.id)%5))
	skin.set_shader_parameter("phase",float(actor.id)*.854)
	var face:=MeshInstance3D.new()
	face.mesh=geometry(idx)
	face.material_override=skin
	if actor.id>9:face.scale.x=.97+.011*(int(actor.id)%7)
	actor.ornament.add_child(face)
	actor.face=skin
	actor["face_mesh"]=face
	# The mouth interior sits behind the moving jaw.
	var cavity:=MeshInstance3D.new()
	var mesh:=SphereMesh.new()
	mesh.radius=.016
	mesh.height=.022
	mesh.radial_segments=20
	mesh.rings=10
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color("39141c")
	mat.roughness=.81
	mesh.material=mat
	cavity.mesh=mesh
	cavity.scale.z=.32
	cavity.position=Vector3(0,float(d.lip)-.003,-.097)
	actor.ornament.add_child(cavity)
	var teeth:=MeshInstance3D.new()
	var tooth:=BoxMesh.new()
	tooth.size=Vector3(.019,.0022,.002)
	var enamel:=StandardMaterial3D.new()
	enamel.albedo_color=Color("dfcdbc")
	enamel.roughness=.51
	tooth.material=enamel
	teeth.mesh=tooth
	teeth.position=Vector3(0,float(d.lip)-.001,-.101)
	teeth.hide()
	actor["teeth"]=teeth
	actor.ornament.add_child(teeth)
	if ResourceLoader.exists("res://src/salon.gd"):
		var salon=preload("res://src/salon.gd")
		salon.attach(actor.ornament,actor.id,actor.female,int(actor.id)==0)

