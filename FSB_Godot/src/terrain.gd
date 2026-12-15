extends Node3D
## A single terrain draw, with four world-scaled materials and a generated
## coverage texture. No duplicate ground faces at the distant survey camera.

const PIXELS := 4096
const EXTENT := 256.0
const STEP := float(PIXELS) / (2.0 * EXTENT)
const PLAIN := Color(1.0,0,0,0)
const PAVERS := Color(0,1.0,0,0)
const GREEN := Color(0,0,1.0,0)
const ROAD := Color(0,0,0,1.0)
const KERB := Color(.0,.75,0,.25)
const COURT := Color(.26,.08,.66,0)
const OUTSIDE := Color(0,0,0,0)

const GROUND_SHADER := """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D weights : filter_linear_mipmap, repeat_disable;
uniform sampler2D soil_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D paving_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D asphalt_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D soil_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D paving_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D asphalt_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D soil_rough : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_rough : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D paving_rough : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D asphalt_rough : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec2 ground;
void vertex() {
	ground = VERTEX.xz;
}
void fragment() {
	vec2 q = ground / 512.0 + vec2(0.5);
	vec4 w = texture(weights,q);
	float coverage = clamp(dot(w,vec4(1.0)),0.0,1.0);
	vec2 soil_uv = ground / 2.45;
	vec2 grass_uv = ground / 1.74;
	vec2 paving_uv = mat2(vec2(0.822,0.569),vec2(-0.569,0.822)) * ground / 1.95;
	vec2 asphalt_uv = ground / 2.38;
	vec3 soil = texture(soil_color,soil_uv).rgb;
	vec3 grass = texture(grass_color,grass_uv).rgb;
	vec3 pave = texture(paving_color,paving_uv).rgb;
	vec3 asphalt = texture(asphalt_color,asphalt_uv).rgb;
	float shade = dot(texture(soil_color, ground / 39.0).rgb,vec3(.23,.65,.12));
	vec3 lawn = mix(grass * vec3(.88,1.11,1.12),vec3(.105,.16,.043),.12);
	lawn*=mix(.81,1.09,texture(grass_color,ground/4.75).g);
	lawn *= mix(.66,1.4,shade) * mix(vec3(1.08,0.95,.87),vec3(.84,1.06,.92),smoothstep(.10,.4,texture(grass_color,ground/19.).g));
	// Slight variation from slab to slab, dressed concrete expansion joints,
	// and sheltered grime around the seams in the paving.
	vec2 cell=floor(paving_uv*6.);
	float tone=fract(sin(dot(cell,vec2(37.63,73.17)))*1732.47);
	vec2 seam_uv=abs(fract(paving_uv*.5+.5)-.5);
	float footprint=max(.0005,max(fwidth(paving_uv.x),fwidth(paving_uv.y)));
	float joint=1.-smoothstep(.001,.002+footprint*.5,min(seam_uv.x,seam_uv.y));
	float detail=1.-smoothstep(.006,.045,footprint);
	float patches=texture(soil_color,paving_uv*.18).r;
	float wear=texture(soil_color,paving_uv*2.81).g;
	vec3 tiles=mix(pave*vec3(1.16,1.60,2.14),vec3(.31,.304,.285),.34);
	tiles*=mix(.928,1.091,tone)*mix(.74,1.18,patches)*mix(.78,1.18,wear);
	tiles*=1.-.34*joint*detail;
	vec3 surface = w.r * mix(soil * vec3(1.12,1.10,.99),vec3(.38,.326,.217),.12);
	surface += w.g * tiles;
	surface += w.b * lawn;
	surface += w.a * mix(asphalt,vec3(.124,.136,.157),.19);
	float macro = texture(soil_color,(ground+vec2(1.5,-8.1))/25.).g;
	surface *= mix(.37,.67,smoothstep(.04,.64,macro));
	vec3 backdrop = mix(vec3(.21,.24,.29),vec3(.34,.38,.46),smoothstep(165.0,320.0,length(ground)));
	backdrop += .071 * (soil - vec3(.4,.37,.316));
	ALBEDO = mix(surface + (1.0-coverage) * backdrop,backdrop, smoothstep(163.,238.,max(abs(ground.x),abs(ground.y)*1.07))*.99);
	vec3 n = w.r * texture(soil_n,soil_uv).rgb + w.g * texture(paving_n,paving_uv).rgb;
	n += w.b * texture(grass_n,grass_uv).rgb + w.a * texture(asphalt_n,asphalt_uv).rgb;
	NORMAL_MAP = n + (1.0-coverage) * vec3(.5,.5,1.);
	NORMAL_MAP_DEPTH = .82;
	float rough = dot(w,vec4(texture(soil_rough,soil_uv).r,texture(paving_rough,paving_uv).r,texture(grass_rough,grass_uv).r,texture(asphalt_rough,asphalt_uv).r));
	ROUGHNESS=clamp(rough + (1.0-coverage),.58,1.);
	SPECULAR=mix(.24,.07,w.b);
}
"""

var _mask: Image
var _markings: Array[Transform3D] = []

func _vec(p: Array) -> Vector2:
	return Vector2(float(p[0]),float(p[1]))

func _points(coords: Array) -> PackedVector2Array:
	var points := PackedVector2Array()
	for a in coords:
		points.append(_vec(a))
	return points

# Scan-convert a simple ring in metres into horizontal spans in the material mask.
func _fill(poly: PackedVector2Array, color: Color) -> void:
	var n := poly.size()
	if n < 3:
		return
	var points := PackedVector2Array()
	var ymin := PIXELS
	var ymax := 0
	for v in poly:
		var p := (v + Vector2(EXTENT,EXTENT))*STEP
		points.append(p)
		ymin = mini(ymin,floori(p.y))
		ymax = maxi(ymax,ceili(p.y))
	var cuts := PackedFloat32Array()
	for row in range(maxi(0,ymin),mini(PIXELS,ymax)):
		cuts.clear()
		var z := float(row)+.5
		var prev := points[n-1]
		for cur in points:
			if (prev.y > z) != (cur.y > z):
				cuts.append(prev.x + (z-prev.y)*(cur.x-prev.x)/(cur.y-prev.y))
			prev = cur
		cuts.sort()
		for i in range(0,cuts.size()-1,2):
			var a := maxi(0,ceili(cuts[i]-.5))
			var b := mini(PIXELS,ceili(cuts[i+1]-.5))
			if b > a:
				_mask.fill_rect(Rect2i(a,row,b-a,1),color)

func _disk(p: Vector2, r: float, color: Color) -> void:
	var center := (p+Vector2(EXTENT,EXTENT))*STEP
	var radius := r*STEP
	for row in range(maxi(0,floori(center.y-radius)),mini(PIXELS,ceili(center.y+radius))):
		var d := row+.5-center.y
		var half := sqrt(maxf(0.0,radius*radius-d*d))
		var a := maxi(0,ceili(center.x-half-.5))
		var b := mini(PIXELS,ceili(center.x+half-.5))
		if b>a:
			_mask.fill_rect(Rect2i(a,row,b-a,1),color)

func _segment(a: Vector2,b: Vector2,width: float,color: Color) -> void:
	var offset := (b-a).normalized().orthogonal()*width*.5
	_fill(PackedVector2Array([a+offset,b+offset,b-offset,a-offset]),color)

func _stroke(pts: PackedVector2Array,width: float,color: Color,closed := false) -> void:
	if pts.size() < 2:
		return
	var start := 0 if closed else 1
	for i in range(start,pts.size()):
		_segment(pts[i-1],pts[i],width,color)
	for p in pts:
		_disk(p,width*.5,color)

# Continuous cadence over bends. Thin marking geometry avoids jagged 12 cm paint.
func _centerline(pts: PackedVector2Array) -> void:
	var chain := 0.0
	for j in range(1,pts.size()):
		var a := pts[j-1]
		var b := pts[j]
		var delta := (b-a).normalized()
		var length := a.distance_to(b)
		var distance := fposmod(-chain+2.6,7.5)-2.6
		while distance < length:
			var lo := maxf(distance,0.)
			var hi := minf(distance+2.6,length)
			if hi>lo+0.02:
				var p := a+delta*(lo+hi)*.5
				var axis := Basis(Vector3(delta.x,0,delta.y),Vector3.UP,Vector3(-delta.y,0,delta.x))
				var size := Basis.from_scale(Vector3(hi-lo,.004,.134))
				_markings.append(Transform3D(axis*size,Vector3(p.x,.049,p.y)))
			distance+=7.5
		chain+=length


# Raised, jointed concrete edge on planted beds. The painted mask avoids steps
# where the simplified garden polygons overlap paths and roads.
func _kerbs(areas:Array) -> void:
	var corners:Array[Transform3D]=[]
	for poly:PackedVector2Array in areas:
		for i in range(poly.size()):
			var a := poly[i-1]
			var b := poly[i]
			var delta := (b-a).normalized()
			var length := a.distance_to(b)
			var count := maxi(1,roundi(length/1.04))
			var side := delta.orthogonal()*.21
			var interval := length/count
			for j in range(count):
				var p := a+delta*interval*(j+.5)
				var l := Vector2i((p+side+Vector2.ONE*EXTENT)*STEP)
				var r := Vector2i((p-side+Vector2.ONE*EXTENT)*STEP)
				if maxf(_mask.get_pixelv(l).b,_mask.get_pixelv(r).b)<.98:
					continue
				var axis := Basis(Vector3(delta.x,0,delta.y),Vector3.UP,Vector3(-delta.y,0,delta.x))
				var size := Basis.from_scale(Vector3(interval-.011,.129,.146))
				corners.append(Transform3D(axis*size,Vector3(p.x,.093,p.y)))
	if corners.is_empty():
		return
	var curb := StandardMaterial3D.new()
	curb.albedo_color = Color("948774")
	curb.albedo_texture = load("res://assets/materials/roof.jpg")
	curb.normal_enabled = true
	curb.normal_texture = load("res://assets/materials/roof_normal.jpg")
	curb.normal_scale=.74
	curb.roughness=.89
	curb.uv1_triplanar=true
	curb.uv1_world_triplanar=true
	curb.uv1_scale=Vector3.ONE*1.59
	var mesh:=BoxMesh.new()
	mesh.size=Vector3.ONE
	mesh.material=curb
	var mm:=MultiMesh.new()
	mm.mesh=mesh
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.instance_count=corners.size()
	for k in range(corners.size()):
		mm.set_instance_transform(k,corners[k])
	var node:=MultiMeshInstance3D.new()
	node.name="Bordures"
	node.multimesh=mm
	add_child(node)


func _details(data:Dictionary) -> void:
	if not _markings.is_empty():
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color("e6e0cf")
		mat.roughness=.85
		var mesh := BoxMesh.new()
		mesh.size = Vector3.ONE
		mesh.material=mat
		var mm := MultiMesh.new()
		mm.mesh = mesh
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.instance_count = _markings.size()
		for n in range(_markings.size()):
			mm.set_instance_transform(n,_markings[n])
		var node := MultiMeshInstance3D.new()
		node.name = "Marquage"
		node.multimesh = mm
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
	var areas:Array = []
	for polygon in data["planting"]:
		areas.append(_points(polygon))
	_kerbs(areas)
	var vegetation = preload("res://src/trees.gd").new()
	vegetation.name = "Parterres"
	add_child(vegetation)
	vegetation.plant_beds(areas,_mask,STEP,EXTENT)
	var ecosystem:=preload("res://src/ecology.gd").new()
	ecosystem.name="Jardins"
	add_child(ecosystem)
	ecosystem.build(data,areas,_mask,STEP,EXTENT)


func _draw_map(data: Dictionary) -> void:
	_mask = Image.create(PIXELS,PIXELS,false,Image.FORMAT_RGBA8)
	_mask.fill(OUTSIDE)
	var boundary := _points(data["boundary"])
	_fill(boundary,PLAIN)
	_stroke(boundary,.6,KERB,true)
	for item in data["buildings"]:
		var polygon := _points(item["polygon"])
		_stroke(polygon,1.20,PAVERS,true)
	for polygon in data["plazas"]:
		_fill(_points(polygon),PAVERS)
	for polygon in data["fields"]:
		var area := _points(polygon)
		_fill(area,COURT)
		_stroke(area,.45,KERB,true)
	for polygon in data["planting"]:
		var patch := _points(polygon)
		_stroke(patch,.48,PAVERS,true)
		_fill(patch,GREEN)
	# Draw the broader underlayer first, so crossings stay seamless.
	for pass_id in range(4):
		for item in data["paths"]:
			var road: bool = item["kind"] == "road"
			var width := float(item["width"])
			var pts := _points(item["points"])
			match pass_id:
				0:
					if road:
						_stroke(pts,width+.83,KERB)
				1:
					if not road:
						_stroke(pts,width,PAVERS)
				2:
					if road:
						_stroke(pts,width,ROAD)
				3:
					if road and width>=9.0:
						_centerline(pts)
	# Bare soil and a soft edge around trunks, only where the bed is present.
	for t in data.trees:
		var p:=Vector2(t.x,t.z)
		var radius:=clampf(t.h*.124,.49,1.03)
		var center:=(p+Vector2.ONE*EXTENT)*STEP
		var first:=Vector2i(center)-Vector2i(10,10)
		for y in 21:
			for x in 21:
				var px:=first+Vector2i(x,y)
				if _mask.get_pixelv(px).b<.975:continue
				var radial:=Vector2(px)+Vector2(.5,.5)-center
				var edge:=radial.length()/STEP+sin(radial.angle()*4.)*.074
				var fade:=smoothstep(radius*.36,radius,edge)
				_mask.set_pixelv(px,Color(.42,.0,.0,.58).lerp(GREEN,fade))
	_mask.generate_mipmaps()

func build(data: Dictionary) -> void:
	for old in get_children():
		old.queue_free()
	_markings.clear()
	_draw_map(data)
	_details(data)
	var shader := Shader.new()
	shader.code = GROUND_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("weights",ImageTexture.create_from_image(_mask))
	_mask = null
	for name_key in ["soil","grass","paving","asphalt"]:
		var base: String = "res://assets/materials/" + name_key
		mat.set_shader_parameter(name_key+"_color",load(base+".jpg"))
		mat.set_shader_parameter(name_key+"_n",load(base+"_normal.jpg"))
		mat.set_shader_parameter(name_key+"_rough",load("res://assets/enhanced/"+name_key+"_rough.jpg"))
	var plane := PlaneMesh.new()
	plane.size = Vector2(1810.0,1810.0)
	plane.subdivide_width = 7
	plane.subdivide_depth = 7
	var ground := MeshInstance3D.new()
	ground.name = "SolCampus"
	ground.mesh = plane
	ground.material_override = mat
	ground.position.y = .04
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ground)



