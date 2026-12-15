extends Node3D

# Each byte of the mask corresponds to the centre of a 1 m outdoor cell.
const W = 400
const H = 340
const N = W*H
const COLORS = ["ab4566","eb8764","f8ce6d","74d7a2","16b8ae"]
const LEVELS = [-1000,-80,-73,-67,-55]
var layers: PackedByteArray
var cells := PackedInt32Array()
var best := PackedInt32Array()
var source_id := PackedInt32Array()
var active := [true,true,true,true,true,true,true,true]
var aps: Array
var scenario := 0
var foliage := true
var ghz5 := true
var eirp := 20
var total := 0
var pct := 0.0
var covered := 0
var overlay := MeshInstance3D.new()
var texture: ImageTexture
var paint := PackedByteArray()
var poles := Node3D.new()

func build() -> void:
	add_child(poles)
	var surface := PlaneMesh.new()
	surface.size = Vector2(W,H)
	overlay.mesh = surface
	overlay.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	overlay.position.y = .16
	add_child(overlay)
	var mat := ShaderMaterial.new()
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform sampler2D result : source_color, filter_linear, repeat_disable;
varying vec2 coord;
void vertex(){
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
	coord = wp.xz / vec2(400.,340.) + vec2(0.5);
}
void fragment(){
	vec4 sample0=texture(result,coord);
	ALBEDO=sample0.rgb;
	ALPHA=sample0.a * 0.72;
}"""
	mat.shader = shader
	overlay.material_override = mat
	paint.resize(N*4)
	best.resize(N)
	source_id.resize(N)
	reset_layout(0)

func reset_layout(variant_id: int) -> void:
	scenario = variant_id
	var f := "alt" if scenario == 1 else "aps"
	aps = JSON.parse_string(FileAccess.get_file_as_string("res://data/"+f+".json"))
	var binary := "alt" if scenario == 1 else "radio"
	layers = FileAccess.get_file_as_bytes("res://data/"+binary+".bin")
	assert(layers.size() == (1+aps.size()*2)*N)
	cells.clear()
	for i in N:
		if layers[i]: cells.append(i)
	total = cells.size()
	for old in poles.get_children():
		poles.remove_child(old)
		old.queue_free()
	for ap in aps:
		var pivot := Node3D.new()
		poles.add_child(pivot)
		pivot.position = Vector3(ap.x,0,ap.z)
		cylinder(pivot,.19,.30,.35,"58646b")
		cylinder(pivot,1.56,.083,2.9,"445469")
		cylinder(pivot,3.0,.14,.68,"fafafa")
		cylinder(pivot,3.23,.149,.08,"00aca5")
	recompute()

func cylinder(parent: Node3D, y:float, r:float, h:float, col:String) -> void:
	var obj := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.height=h
	mesh.top_radius=r
	mesh.bottom_radius=r
	mesh.radial_segments=14
	mesh.rings=1
	var mat:=StandardMaterial3D.new()
	mat.albedo_color = Color(col)
	mesh.material = mat
	obj.mesh=mesh
	obj.position.y=y
	parent.add_child(obj)

func recompute() -> void:
	var live := PackedInt32Array()
	for i in aps.size():
		poles.get_child(i).visible = active[i]
		if active[i]: live.append(i)
	var offset := eirp - 20 + (0 if ghz5 else 7)
	covered=0
	var colors := PackedColorArray()
	for col in COLORS: colors.append(Color(col))
	for k in cells:
		var signal_db := -1000
		var winner := -1
		for i in live:
			var pos := (i*2+1)*N+k
			var db := offset-layers[pos]
			if foliage: db -= layers[pos+N]
			if db>signal_db:
				signal_db=db
				winner=i
		if signal_db>=-67: covered+=1
		best[k]=signal_db
		source_id[k]=winner
		var rank := 0
		while rank<4 and signal_db>=LEVELS[rank+1]: rank+=1
		var c := colors[rank]
		paint[4*k]=c.r8
		paint[4*k+1]=c.g8
		paint[4*k+2]=c.b8
		paint[4*k+3]=255 if winner != -1 else 0
	pct = 100.0*covered/total
	var img := Image.create_from_data(W,H,false,Image.FORMAT_RGBA8,paint)
	if texture: texture.update(img)
	else:
		texture = ImageTexture.create_from_image(img)
		overlay.material_override.set_shader_parameter("result",texture)

func probe(x:float,z:float) -> String:
	var u := floori(x+W*.5)
	var v := floori(z+H*.5)
	if u<0 or v<0 or u>=W or v>=H: return ""
	var k := u+W*v
	if not layers[k]: return ""
	if source_id[k]==-1: return "Tous les AP sont coupés"
	return "%s   ·   %d dBm" % [aps[source_id[k]].id,best[k]]

