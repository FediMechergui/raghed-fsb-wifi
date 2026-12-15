extends Node3D
## Illustrative Mediterranean vegetation. Each record provides a world position
## and a height in metres. Species, crown shape and branch detail are synthetic.

const GROUND := 0.07
const GOLDEN_ANGLE := 2.39996323
const UP := Vector3.UP
var _rng := RandomNumberGenerator.new()
var _st: SurfaceTool
var _leaves: SurfaceTool
var _bark: Material
var _palm_bark: Material
var _foliage: Dictionary = {}
var _kind := ""
var _scale := 5.0

const FOLIAGE_SHADER := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D foliage : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D cutout : filter_linear_mipmap_anisotropic, repeat_disable;
uniform float sway;
uniform float gain;
uniform vec3 tint;
uniform float unmask;
uniform bool grass;
varying float fade;
void vertex() {
	vec3 world = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	float flutter = sin(TIME*1.75+dot(world.xz,vec2(.92,.48)) + world.y*.38);
	float gust = .56+.32*sin(TIME*.64 + dot(world.xz,vec2(.26,.14)));
	// UV2.x is stiffness from the base of a branch to its outer leaf tips.
	VERTEX.xz += vec2(1.,.48) * (UV2.x * sway * flutter * gust);
	VERTEX.y+=.27*sway*UV2.x*sin(TIME*3.08+world.y*2.1+world.x);
	VERTEX.xz+=world.y*.00063*gust*vec2(sin(TIME*.91+world.z*.2),cos(TIME*.79+world.x*.31));
	fade = smoothstep(11.,85.,distance(world,CAMERA_POSITION_WORLD));
}
void fragment(){
	float coverage=texture(cutout,UV).r;
	ALPHA = coverage;
	ALPHA_SCISSOR_THRESHOLD = mix(.42,.215,fade);
	// The source JPEG atlases have black cutout backgrounds except fir.
	// Correct the dark halo where filtered mip levels blend in that padding.
	vec3 tex = texture(foliage,UV).rgb / pow(max(coverage,.21),unmask);
	if (grass) {
		tex = mix(tex, vec3(.101,.141,.048),.36);
		ALPHA_SCISSOR_THRESHOLD += fade*.62;
	}
	vec3 col = min(tex,vec3(.47)) * COLOR.rgb * gain * tint;
	float sunlit=clamp(dot(NORMAL,vec3(.23,.70,.35)),0.,1.);
	col*=.94+.17*sunlit;
	col+=vec3(.014,.026,.007)*(.45+.54*UV2.x);
	ALBEDO=col;
	ROUGHNESS=.83;
	SPECULAR=.105;
	BACKLIGHT = col * vec3(.79,.84,.36);
}
"""


func _leaves_material(id:String) -> Material:
	if _foliage.has(id):
		return _foliage[id]
	var shader := Shader.new()
	shader.code = FOLIAGE_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = shader
	var base := "res://assets/enhanced/"+id
	mat.set_shader_parameter("foliage",load(base+".jpg"))
	mat.set_shader_parameter("cutout",load(base+"_alpha.jpg"))
	mat.set_shader_parameter("unmask",0.0 if id=="fir" else 1.58)
	mat.set_shader_parameter("grass",id=="bermuda")
	mat.set_shader_parameter("sway",0.050 if id=="bermuda" else 0.018)
	mat.set_shader_parameter("gain",{"jacaranda":.79,"fir":.92,"island":.97,"bermuda":1.1}[id])
	mat.set_shader_parameter("tint",Vector3(1.0,1.02,0.92))
	_foliage[id] = mat
	return mat


func _trunk(id:String) -> Material:
	var bark := StandardMaterial3D.new()
	bark.vertex_color_use_as_albedo = true
	bark.vertex_color_is_srgb = true
	bark.albedo_texture = load("res://assets/enhanced/"+id+".jpg")
	bark.albedo_color = Color("bdaf9e")
	bark.normal_enabled = true
	bark.normal_texture = load("res://assets/enhanced/"+id+"_normal.jpg")
	bark.normal_scale = 1.14
	bark.roughness = .91
	bark.cull_mode = BaseMaterial3D.CULL_DISABLED
	bark.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return bark


func build(trees: Array) -> void:
	for child in get_children():
		if child is MultiMeshInstance3D:
			remove_child(child)
			child.queue_free()
	_bark = _trunk("willow")
	_palm_bark = _trunk("palm")
	var scatter := RandomNumberGenerator.new()
	scatter.seed = 240921
	var groups: Dictionary = {}
	for tree in trees:
		var species := str(tree.get("type", "broadleaf"))
		var variants := 4 if species == "broadleaf" else 2
		var variant := scatter.randi_range(0, variants - 1)
		var key := species + "_" + str(variant)
		if not groups.has(key):
			groups[key] = []
		groups[key].append(tree)
	for key: String in groups:
		var mesh := _generate(key.get_slice("_", 0), int(key.get_slice("_", 1)))
		var height := maxf(0.01, mesh.get_aabb().end.y)
		var zones:Dictionary={}
		# Partition each species into neighbourhoods for independent frustum culling.
		for j in groups[key].size():
			var record: Dictionary = groups[key][j]
			var scale_y := float(record.h) / height
			var scale_xz := scale_y * scatter.randf_range(0.85, 1.10)
			var basis_yaw := Basis(UP, scatter.randf() * TAU)
			var basis_size := Basis.from_scale(Vector3(scale_xz, scale_y, scale_xz))
			var centre := Vector3(float(record.x), GROUND, float(record.z))
			var cell:=Vector2i(floori(centre.x/78.),floori(centre.z/78.))
			if not zones.has(cell): zones[cell]=[]
			var palette:=Color(scatter.randf_range(.79,1.),scatter.randf_range(.87,1.),scatter.randf_range(.82,1.))
			zones[cell].append([Transform3D(basis_yaw*basis_size,centre),palette])
		for cell:Vector2i in zones:
			_cluster(key,mesh,zones[cell])

func _cluster(key:String,mesh:Mesh,records:Array)->void:
	var batch := MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.use_colors=true
	batch.mesh=mesh
	batch.instance_count=records.size()
	for j in records.size():
		batch.set_instance_transform(j,records[j][0])
		batch.set_instance_color(j,records[j][1])
	var node := MultiMeshInstance3D.new()
	node.multimesh = batch
	node.name = "Canopy_" + key
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	add_child(node)


func _generate(species: String, variant: int) -> ArrayMesh:
	_rng.seed = 240921 + variant
	_kind = "fir" if species=="cypress" else ("island" if (species=="palm" or species=="shrub" or variant%2==1) else "jacaranda")
	_scale = 8.4 if species=="palm" else 5.6
	_st = SurfaceTool.new()
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_st.set_material(_palm_bark if species=="palm" else _bark)
	_leaves = SurfaceTool.new()
	_leaves.begin(Mesh.PRIMITIVE_TRIANGLES)
	_leaves.set_material(_leaves_material(_kind))
	match species:
		"palm": _palm(variant)
		"cypress": _cypress(variant)
		"shrub": _shrub(variant)
		_: _broadleaf(variant)
	var mesh := _st.commit()
	_leaves.commit(mesh)
	_st = null
	_leaves = null
	return mesh


func _r(low: float, high: float) -> float:
	return _rng.randf_range(low, high)


func _rad(a: float) -> Vector3:
	return Vector3(cos(a), 0.0, sin(a))


func _tone(colour: Color, light: float) -> Color:
	return Color(colour.r * light, colour.g * light, colour.b * light, 1.0)


func _bark_point(p:Vector3, n:Vector3, uv:Vector2, tint:Color, tangent:Vector3) -> void:
	_st.set_color(tint)
	_st.set_normal(n)
	_st.set_tangent(Plane(tangent,1.0))
	_st.set_uv(uv)
	_st.add_vertex(p)


func _wood(a: Vector3, b: Vector3, r_a: float, r_b: float, colour: Color, sides: int = 7) -> void:
	var axis := (b - a).normalized()
	var u := axis.cross(Vector3.RIGHT if absf(axis.x) < 0.90 else Vector3.FORWARD).normalized()
	var v := axis.cross(u)
	for j in range(sides):
		var t0 := TAU * j / sides
		var t1 := TAU * (j + 1) / sides
		var n0 := u * cos(t0) + v * sin(t0)
		var n1 := u * cos(t1) + v * sin(t1)
		var shade := Color.WHITE.lerp(colour,0.15) * _r(.90,1.03)
		var angle := (t0+t1)*.5
		var tangent := v*cos(angle)-u*sin(angle)
		var x0 := (float(j)/sides)*maxf(.15,TAU*r_a*_scale*.68)
		var x1 := (float(j+1)/sides)*maxf(.15,TAU*r_a*_scale*.68)
		var y0 := -a.y*_scale
		var y1 := y0-a.distance_to(b)*_scale
		_bark_point(a+n0*r_a,n0,Vector2(x0,y0),shade,tangent)
		_bark_point(b+n0*r_b,n0,Vector2(x0,y1),shade,tangent)
		_bark_point(b+n1*r_b,n1,Vector2(x1,y1),shade,tangent)
		_bark_point(a+n0*r_a,n0,Vector2(x0,y0),shade,tangent)
		_bark_point(b+n1*r_b,n1,Vector2(x1,y1),shade,tangent)
		_bark_point(a+n1*r_a,n1,Vector2(x1,y0),shade,tangent)


func _leaf_point(p:Vector3,n:Vector3,uv:Vector2,shade:Color,flex:float) -> void:
	_leaves.set_color(shade)
	_leaves.set_normal(n)
	_leaves.set_uv(uv)
	_leaves.set_uv2(Vector2(flex,0))
	_leaves.add_vertex(p)


func _panel(a:Vector3, b:Vector3, c:Vector3, d:Vector3, normal:Vector3, shade:Color, atlas:Rect2, horizontal:=false, lo:=0., hi:=1.) -> void:
	# One atlas fragment follows the branch. Endpoints c,d are at its tip.
	var uv_a := atlas.position if horizontal else Vector2(atlas.position.x,atlas.end.y)
	var uv_b := Vector2(atlas.position.x,atlas.end.y) if horizontal else atlas.end
	var uv_c := atlas.end if horizontal else Vector2(atlas.end.x,atlas.position.y)
	var uv_d := Vector2(atlas.end.x,atlas.position.y) if horizontal else atlas.position
	var tip := shade*1.06
	_leaf_point(a,normal,uv_a,shade,lo)
	_leaf_point(b,normal,uv_b,shade,lo)
	_leaf_point(d,normal,uv_d,tip,hi)
	_leaf_point(d,normal,uv_d,tip,hi)
	_leaf_point(b,normal,uv_b,shade,lo)
	_leaf_point(c,normal,uv_c,tip,hi)


func _leaf(p:Vector3, axis:Vector3, half:Vector3, norm:Vector3, shade:Color) -> void:
	var x := _rng.randi_range(0,3)
	var uv:Rect2 = [Rect2(.008,.012,.144,.394),Rect2(.158,.012,.186,.388),Rect2(.348,.021,.145,.351),Rect2(.509,.038,.150,.337)][x]
	_panel(p-half,p+half,p+axis+half,p+axis-half,norm,shade,uv)


func _tuft(origin:Vector3, extent:Vector3, hue:Color, _tips:=true) -> void:
	var tint := Color.WHITE.lerp(hue,0.29)
	if _kind=="fir":
		for j in range(42):
			var a := j*GOLDEN_ANGLE
			var dir := _rad(a)
			var h := _r(-.86,.53)
			var pt := origin+extent*(dir*_r(.1,.55)+UP*h)
			var axis := extent*(dir*_r(.51,.94)+UP*_r(.55,1.16))
			var side := _rad(a+PI*.5)*extent.x*_r(.41,.89)
			var uv := Rect2(.289,.402,.353,.381) if j%2==0 else Rect2(.64,.023,.318,.358)
			_panel(pt-side,pt+side,pt+axis+side,pt+axis-side,(dir+UP*.5).normalized(),_tone(tint,_r(.72,1.2)),uv)
		return
	var amount := 26 if _kind=="jacaranda" else 15
	for j in range(amount):
		var a := GOLDEN_ANGLE*j+_r(-.16,.16)
		var dir := _rad(a)
		var h := _r(-.72,1.)
		var axis := (dir*sqrt(1.-h*h)+UP*h)*extent*_r(.78,1.26)
		var radial := axis.normalized()
		var side := _rad(a+PI*.5)
		var norm := (radial+UP*1.25).normalized()
		var tone := _tone(tint,_r(.68,1.18)*(.99+h*.045))
		var elbow := origin+axis*.39+UP*extent.y*.155
		var tip := origin+axis
		if j%2==0 or _kind=="island":
			_wood(origin,elbow,.0038,.0021,Color("967759"),4)
			_wood(elbow,tip,.0022,.0008,Color("ae906d"),3)
		if _kind=="jacaranda":
			for k in range(4):
				var p := origin.lerp(elbow,_r(.38,1.0))
				var stem := (tip-p)*_r(.81,1.26)+side*extent.x*_r(-.51,.53)+UP*extent.y*_r(-.34,.47)
				var wing := side.rotated(stem.normalized(),_r(-1.17,1.17))*stem.length()*.31
				var join := p+stem*.38+UP*extent.y*.09
				_panel(p-wing*.53,p+wing*.53,join+wing,join-wing,norm,tone,Rect2(.154,.122,.322,.241),true,.0,.38)
				_panel(join-wing,join+wing,p+stem+wing,p+stem-wing,norm,tone,Rect2(.476,.016,.518,.464),true,.38,1.)
		else:
			for k in range(15):
				var t := _r(.07,1.02)
				var p := elbow.lerp(tip,t)
				var sprig := (radial*.65+side*_r(-1.07,1.07)+UP*_r(-.62,.79)).normalized()*extent.x*_r(.228,.42)
				var wing := side.rotated(sprig.normalized(),_r(-1.45,1.45))*sprig.length()*.22
				_leaf(p,sprig,wing,norm,_tone(tone,_r(.70,1.29)))


func _shrub(variant:int) -> void:
	for j in range(4):
		var p := _rad(j*GOLDEN_ANGLE)*.29 + UP*_r(.24,.44)
		_wood(-UP*.08,p,.036,.009,Color("73513c"),5)
		_tuft(p,Vector3(.41,.34,.41),Color("789659") if variant==0 else Color("b1a664"))


func _broadleaf(variant: int) -> void:
	var hues := [Color("769150"), Color("6b8c55"), Color("879968"), Color("527944")]
	var hue: Color = hues[variant]
	var wood := Color("89694e")
	var spread := _r(0.93, 1.19)
	var base := Vector3(0.0, -0.022, 0.0)
	for k in 6:
		var root:=_rad(k*GOLDEN_ANGLE+.29*variant)
		_wood(UP*.052+root*.015,root*(.088+.018*sin(k*1.2))-UP*.009,.019,.008,wood,5)
	var crotch := _rad(_r(0.0, TAU)) * 0.022 + UP * _r(0.28, 0.36)
	_wood(base, UP * 0.08, 0.047, 0.031, wood, 9)
	_wood(UP * 0.08, crotch, 0.031, 0.025, wood, 9)
	_wood(crotch, UP * 0.78, 0.028, 0.013, wood)
	for i in range(6):
		var angle := GOLDEN_ANGLE * i
		var radial := _rad(angle)
		var elbow := crotch + radial * 0.111 + UP * _r(0.068, 0.157)
		var tip := radial * _r(0.21, 0.28) * spread + UP * _r(0.52, 0.70)
		_wood(crotch - UP * _r(0.0, 0.039), elbow, 0.020, 0.014, wood, 6)
		_wood(elbow, tip, 0.015, 0.006, wood, 5)
		var size := Vector3(_r(0.14, 0.21) * spread, _r(0.15, 0.21), _r(0.15, 0.21) * spread)
		_tuft(tip, size, _tone(hue, _r(0.83, 1.02)))
		var high := _rad(angle + 0.57) * _r(0.11, 0.19) * spread + UP * _r(0.715, 0.82)
		_wood(elbow, high, 0.012, 0.006, wood, 5)
		_tuft(high, Vector3(0.201 * spread, _r(0.149, 0.204), 0.187 * spread), _tone(hue, _r(0.95, 1.10)))
	_tuft(UP * 0.86, Vector3(0.175, 0.162, 0.175), _tone(hue, 1.07))


func _cypress(variant: int) -> void:
	var hue := Color("436e4d") if variant == 0 else Color("547746")
	var girth := 0.103 if variant == 0 else 0.126
	_wood(-UP * 0.015, UP * 0.78, 0.025, 0.008, Color("73513c"), 8)
	_tuft(UP * 0.43, Vector3(girth, 0.32, girth), _tone(hue, 0.82), false)
	_tuft(UP * 0.694, Vector3(girth * 0.73, 0.245, girth * 0.73), hue, false)
	_tuft(UP * 0.881, Vector3(girth * 0.35, 0.137, girth * 0.35), _tone(hue, 1.10), false)
	for i in range(13):
		var t := float(i) / 13.0
		var angle := i * GOLDEN_ANGLE
		var f := 1.0 - 0.61 * t * t
		var centre := UP * (0.267 + 0.58 * t) + _rad(angle) * girth * 0.65 * f
		var r := f * girth * _r(0.40, 0.61)
		_tuft(centre, Vector3(r, _r(0.132, 0.201) * (1.06 - t * 0.39), r), _tone(hue, _r(0.80, 1.14)), false)


func _rachis(radial: Vector3, length: float, rise: float, bow: float, t: float) -> Vector3:
	return radial * length * t + UP * length * (rise - bow * t) * t


func _palm(variant: int) -> void:
	var wood := Color("a77a51")
	var bend := _rad(0.74) * (0.034 if variant == 0 else 0.058)
	var root := -UP * 0.015
	var trunk_radius := 0.024
	var crown_height := 0.777
	for j in range(21):
		var u := (j + 1) / 21.0
		var tip := UP * (u * crown_height) + bend * (u * u)
		var radius := 0.021 + 0.006 * pow(1.0 - u, 6.0) + 0.011 * pow(u, 10.0)
		_wood(root, tip, trunk_radius * 1.09, radius, _tone(wood, _r(0.81, 1.11)), 13)
		root = tip
		trunk_radius = radius
	var crown := root
	for j in range(9):
		var base := crown - UP * _r(0.028, 0.067)
		_wood(base, crown + _rad(j * GOLDEN_ANGLE) * 0.055, 0.017, 0.006, _tone(wood, 0.85), 4)
	# Dry leaf bases and older, pendent stems at the lower edge of the crown.
	for j in 17:
		var radial:=_rad(j*GOLDEN_ANGLE)
		var base:=crown-UP*(.032+.006*(j%9))
		var cut:=base+radial*(.032+.0037*(j%4))+UP*.025
		_wood(base,cut,.013,.009,Color("ab8154"),5)
		if j%3==0:
			var loose:=cut+radial*.026-UP*(.055+.016*(j%5))
			_wood(cut,loose,.0053,.0018,Color("795436"),4)
	const STEPS := 33
	for j in range(25):
		var u := j / 24.0
		var angle := j * GOLDEN_ANGLE + _r(-0.16, 0.16)
		var radial := _rad(angle)
		var side := _rad(angle + PI * 0.5)
		var length := (0.382 - 0.249 * u * u) * _r(0.91, 1.08)
		var rise := 0.36 + u * 1.56
		var bow := 1.078 - 0.762 * u
		var tint := Color("65733b").lerp(Color("87ac4b"), u)
		if j < 3:
			tint = Color("947634")
		tint = _tone(tint, _r(0.91, 1.09))
		var origin := crown + UP * (u * 0.034 - 0.016)
		for i in range(STEPS):
			var t0 := float(i) / STEPS
			var t1 := float(i + 1) / STEPS
			var p0 := origin + _rachis(radial, length, rise, bow, t0)
			var p1 := origin + _rachis(radial, length, rise, bow, t1)
			var upper := (UP+radial*(2.*bow*t0-rise)).normalized()
			if i%3==0:
				var next := origin+_rachis(radial,length,rise,bow,minf(t0+3./STEPS,1.))
				_wood(p0,next,.0031-.002*t0,.0029-.002*t0,Color("c3ae66"),4)
			if i<2:
				continue
			for side_index in [-1.,1.]:
				var span := _r(.056,.088)*(.47+.64*sin(PI*t0))*(1.-.29*u)
				var stem:Vector3 = side*side_index*span+(p1-p0).normalized()*_r(.021,.050)-UP*_r(.014,.046)
				var across := (p1-p0).normalized()*_r(.0047,.0078)
				var end := p0+stem
				var shade := Color.WHITE.lerp(tint,.43)*_r(1.14,1.95)
				_panel(p0-across,p0+across,end+across,end-across,upper,shade,Rect2(.156,.012,.185,.388),false,t0,minf(1.,t0+.32))

func _grass() -> ArrayMesh:
	# Actual blades carry a bent silhouette all the way down to eye level.
	var m:=ShaderMaterial.new()
	m.shader=Shader.new()
	m.shader.code="""
shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
varying float light;
void vertex(){
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	float close=1.-smoothstep(25.,51.,length(CAMERA_POSITION_WORLD-p));
	float bend=sin(dot(p.xz,vec2(.73,.85))+TIME*2.7)*(.06+.10*sin(p.z*.32+TIME*.76));
	VERTEX.xz+=vec2(.29+bend,.1)*UV.x*UV.x;
	VERTEX.y*=close;
	light=.56+.42*UV.x;
}
void fragment(){
	ALBEDO=COLOR.rgb*light;
	ROUGHNESS=.96;
	SPECULAR=.075;
	BACKLIGHT=ALBEDO*.36;
}
"""
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(m)
	for j in 22:
		var side:=_rad(j*GOLDEN_ANGLE)*_r(.031,.064)
		var root:=_rad(j*GOLDEN_ANGLE+.71)*_r(.04,.97)-UP*.064
		var tip:=root+UP*_r(.49,1.08)+_rad(j*GOLDEN_ANGLE+.9)*_r(.19,.65)
		var colour:=Color(.075,.141,.032).lerp(Color(.26,.248,.048),_r(.0,.79))
		st.set_normal((UP+_rad(j*GOLDEN_ANGLE)*.53).normalized())
		st.set_color(colour)
		st.set_uv(Vector2.ZERO)
		st.add_vertex(root-side)
		st.add_vertex(root+side)
		st.set_color(colour*1.27)
		st.set_uv(Vector2.RIGHT)
		st.add_vertex(tip)
	return st.commit()


func _scatter(mesh:Mesh, plants:Array[Transform3D], name_tag:String, shadows:bool) -> void:
	if plants.is_empty():
		return
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.mesh = mesh
	batch.instance_count = plants.size()
	for j in range(plants.size()):
		batch.set_instance_transform(j,plants[j])
		var v := _r(.64,1.)
		batch.set_instance_color(j,Color(v,_r(.84,1.),v*.89))
	var node := MultiMeshInstance3D.new()
	node.multimesh = batch
	node.name = name_tag
	if not shadows:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.visibility_range_end = 68.
	add_child(node)


func plant_beds(areas:Array, mask:Image, step:float, extent:float) -> void:
	_rng.seed = 731014
	_bark = _trunk("willow")
	var grass := _grass()
	var shrub := _generate("shrub",0)
	var bushes:Array[Transform3D] = []
	for row in range(areas.size()):
		var poly:PackedVector2Array = areas[row]
		var bounds := Rect2(poly[0],Vector2.ZERO)
		for v in poly:
			bounds = bounds.expand(v)
		var tufts:Array[Transform3D] = []
		var plot := 0
		for i in range(ceili(bounds.get_area()*8.5)):
			var p := bounds.position + bounds.size*Vector2(_rng.randf(),_rng.randf())
			if not Geometry2D.is_point_in_polygon(p,poly):
				continue
			var uv := Vector2i((p + Vector2.ONE*extent)*step)
			if mask.get_pixelv(uv).b < .98:
				continue
			var is_shrub := plot==0 or _rng.randf()<.005
			if is_shrub:
				var edge := 1.e6
				for k in range(poly.size()):
					edge = minf(edge,p.distance_to(Geometry2D.get_closest_point_to_segment(p,poly[k-1],poly[k])))
				is_shrub = edge>.58 and plot%3==0
			var h := _r(.52,.99) if is_shrub else _r(.076,.171)*(.94+.21*sin(p.x*1.81+p.y*.37)+.17*cos(p.y*2.65))
			var wide := h*_r(1.06,1.45) if is_shrub else h*_r(1.31,2.33)
			var growth := Basis(UP,_r(.0,TAU))*Basis.from_scale(Vector3(wide,h,wide))
			var t := Transform3D(growth,Vector3(p.x,.042,p.y))
			if is_shrub:
				bushes.append(t)
			else:
				tufts.append(t)
			plot += 1
		_scatter(grass,tufts,"Pelouse_"+str(row+1),false)
		if not bushes.is_empty():
			_scatter(shrub,bushes,"Bosquets_"+str(row+1),true)
			bushes.clear()



