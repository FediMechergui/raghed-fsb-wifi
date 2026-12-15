extends Node3D
## Optional illustrative furnishings. None of these objects are surveyed
## features, Wi-Fi equipment or point lights. Placement is regenerated from
## plaza boundaries and walkways, leaving circulation and APs clear.

const BASE := 0.10
const STEEL := Color("244959")
const BLUE := Color("276a7e")
const STONE := Color("c5baa2")
const TIMBER := Color("b47545")
const DARK := Color("27383c")
const CLAY := Color("a65234")
var _st: SurfaceTool
var _mat: Material
var _boundary := PackedVector2Array()
var _blocks: Array[PackedVector2Array] = []
var _plants: Array[PackedVector2Array] = []
var _paths: Array[PackedVector3Array] = []
var _exclusions: Array[Vector3] = []
var _occupied: Array[Vector3] = []
var _positions: Dictionary = {}


func _point(a: Array) -> Vector2:
	return Vector2(a[0], a[1])


func _poly(points: Array) -> PackedVector2Array:
	var poly := PackedVector2Array()
	for point in points:
		poly.append(_point(point))
	return poly


func _conflict(p: Vector2, poly: PackedVector2Array, radius: float) -> bool:
	if Geometry2D.is_point_in_polygon(p, poly):
		return true
	for j in range(poly.size()):
		var nearest := Geometry2D.get_closest_point_to_segment(p, poly[j - 1], poly[j])
		if p.distance_squared_to(nearest) < radius * radius:
			return true
	return false


func _safe(p: Vector2, radius: float, lamp: bool = false) -> bool:
	if not Geometry2D.is_point_in_polygon(p, _boundary):
		return false
	for fixed in _exclusions:
		if p.distance_to(Vector2(fixed.x, fixed.y)) < fixed.z + radius:
			return false
	for occupied in _occupied:
		if p.distance_to(Vector2(occupied.x, occupied.y)) < occupied.z + radius + 0.35:
			return false
	for poly in _blocks:
		if _conflict(p, poly, radius + 0.80):
			return false
	for row in _paths:
		var a := Vector2(row[0].x, row[0].y)
		var b := Vector2(row[1].x, row[1].y)
		if p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b)) < row[0].z + radius:
			return false
	if not lamp:
		for poly in _plants:
			if Geometry2D.is_point_in_polygon(p, poly):
				return false
	return true


func _add(kind: String, p: Vector2, facing: Vector2, radius: float) -> void:
	var right := Vector3(facing.y, 0.0, -facing.x)
	var forward := Vector3(facing.x, 0.0, facing.y)
	var basis := Basis(right, Vector3.UP, forward)
	_positions[kind].append(Transform3D(basis, Vector3(p.x, BASE, p.y)))
	_occupied.append(Vector3(p.x, p.y, radius))


func _separate(kind: String, p: Vector2, min_distance: float) -> bool:
	for placement: Transform3D in _positions[kind]:
		var q := Vector2(placement.origin.x, placement.origin.z)
		if p.distance_to(q) < min_distance:
			return false
	return true


func _furnish_plaza(poly: PackedVector2Array) -> void:
	var placed := 0
	var quota := clampi(int(sqrt(absf(_area(poly))) / 6.5), 2, 4)
	for j in range(poly.size()):
		var a := poly[j-1]
		var b := poly[j]
		if a.distance_to(b) < 4.0:
			continue
		var direction := (b - a).normalized()
		var inward := direction.orthogonal()
		if not Geometry2D.is_point_in_polygon(a.lerp(b, 0.5) + inward * 0.72, poly):
			inward = -inward
		for offset: float in [0.50, 0.28, 0.72]:
			var p := a.lerp(b, offset) + inward * 0.93
			if not Geometry2D.is_point_in_polygon(p, poly):
				continue
			if not _separate("Benches", p, 5.4) or not _safe(p, 1.00):
				continue
			_add("Benches", p, inward, 1.00)
			if placed == 0:
				for side in [1.0, -1.0]:
					var q: Vector2 = p + direction * side * 2.05
					if not Geometry2D.is_point_in_polygon(q, poly) or not _safe(q, 0.57):
						continue
					var rare_bin: bool = _positions["Agaves"].size() > 1 and _positions["Agaves"].size() >= (_positions["Bins"].size() + 1) * 2
					_add("Bins" if rare_bin else "Agaves", q, inward, 0.57)
					break
			placed += 1
			if placed >= quota:
				return
			break


func _area(poly: PackedVector2Array) -> float:
	var result := 0.0
	for j in range(poly.size()):
		result += poly[j-1].cross(poly[j])
	return result * 0.5


func _furnish_path(path: Dictionary) -> void:
	var pp := _poly(path.points)
	for j in range(1, pp.size()):
		var a := pp[j-1]
		var b := pp[j]
		var length := a.distance_to(b)
		if length < 19.0:
			continue
		var along := (b - a).normalized()
		var side := along.orthogonal()
		var count := maxi(1, roundi(length / 24.0))
		for i in range(count):
			var centre := a.lerp(b, (i + 0.5) / count)
			for s in [1.0, -1.0]:
				var normal: Vector2 = side * s
				var p: Vector2 = centre + normal * (float(path.width) * 0.5 + 0.82)
				if not _separate("Lamps", p, 25.5) or not _safe(p, 0.59, true):
					continue
				_add("Lamps", p, -normal, 0.59)
				break
			if float(path.width) < 3.0 or not _separate("Benches", centre, 23.5):
				continue
			for s in [-1.0, 1.0]:
				var normal: Vector2 = side * s
				var q: Vector2 = centre + normal * (float(path.width) * 0.5 + 1.14)
				if _safe(q, 1.0):
					_add("Benches", q, -normal, 1.0)
					break


func build(data: Dictionary) -> void:
	for child in get_children():
		if child is MultiMeshInstance3D:
			remove_child(child)
			child.queue_free()
	_boundary = _poly(data.boundary)
	_blocks.clear()
	_plants.clear()
	_paths.clear()
	_occupied.clear()
	_exclusions.clear()
	_positions = {"Benches": [], "Lamps": [], "Bins": [], "Agaves": [], "Cycles": [], "Gutters": []}
	for building in data.buildings:
		_blocks.append(_poly(building.polygon))
	for field in data.get("fields", []):
		_blocks.append(_poly(field))
	for garden in data.get("planting", []):
		_plants.append(_poly(garden))
	for tree in data.trees:
		_exclusions.append(Vector3(tree.x, tree.z, 1.18))
	for marker in data.survey:
		_exclusions.append(Vector3(marker.x, marker.z, 2.6))
	var aps = JSON.parse_string(FileAccess.get_file_as_string("res://data/aps.json"))
	if aps is Array:
		for ap in aps:
			_exclusions.append(Vector3(ap.x, ap.z, 3.6))
	for ap in JSON.parse_string(FileAccess.get_file_as_string("res://data/alt.json")):
		_exclusions.append(Vector3(ap.x, ap.z, 2.6))
	for floor_data in JSON.parse_string(FileAccess.get_file_as_string("res://data/floors.json")):
		if int(floor_data.level)>0: continue
		for wall in floor_data.walls:
			if wall[4]=="entrance": _exclusions.append(Vector3((wall[0]+wall[2])*.5,(wall[1]+wall[3])*.5,4.25))
	for path in data.paths:
		var coords := _poly(path.points)
		var half_width := float(path.width) * 0.5
		for j in range(1, coords.size()):
			var first := Vector3(coords[j-1].x, coords[j-1].y, half_width)
			var last := Vector3(coords[j].x, coords[j].y, half_width)
			_paths.append(PackedVector3Array([first, last]))
	for plaza in data.plazas:
		_furnish_plaza(_poly(plaza))
	for path in data.paths:
		if path.kind == "path":
			_furnish_path(path)
	_props(data)
	_mat=_cabinet_finish()
	for kind: String in _positions:
		if _positions[kind].is_empty():
			continue
		_st = SurfaceTool.new()
		_st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_st.set_material(_mat)
		match kind:
			"Benches":
				_bench()
				_bench_details()
			"Cycles": _cycles()
			"Gutters": _grate()
			"Lamps": _lamp()
			"Bins": _bin()
			"Agaves": _planter()
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = _st.commit()
		batch.instance_count = _positions[kind].size()
		for k in range(batch.instance_count):
			batch.set_instance_transform(k, _positions[kind][k])
		var obj := MultiMeshInstance3D.new()
		obj.name = "Illustrative_" + kind
		obj.multimesh = batch
		add_child(obj)
	_st = null
	_contact()


func _tri(a: Vector3, b: Vector3, c: Vector3, outward: Vector3, color: Color) -> void:
	var normal := (c - a).cross(b - a)
	if normal.length_squared() < 1e-15:
		return
	if normal.dot(outward) < 0.0:
		var swap := b
		b = c
		c = swap
		normal = -normal
	_st.set_color(color)
	_st.set_normal(normal.normalized())
	_st.add_vertex(a)
	_st.add_vertex(b)
	_st.add_vertex(c)


func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, normal: Vector3, col: Color) -> void:
	_tri(a, b, c, normal, col)
	_tri(a, c, d, normal, col)


func _box(centre: Vector3, size: Vector3, color: Color, pitch: float = 0.0) -> void:
	var axes := Basis(Vector3.RIGHT, pitch)
	var half := [axes.x * size.x * 0.5, axes.y * size.y * 0.5, axes.z * size.z * 0.5]
	for j in range(3):
		var u: Vector3 = half[(j+1)%3]
		var v: Vector3 = half[(j+2)%3]
		for side in [-1.0, 1.0]:
			var normal: Vector3 = half[j] * side
			var p := centre + normal
			_quad(p-u-v, p+u-v, p+u+v, p-u+v, normal, color)


func _round(y0: float, y1: float, r0: float, r1: float, color: Color, cap: bool = false) -> void:
	var p := Vector3.UP * y0
	var q := Vector3.UP * y1
	for j in range(12):
		var u := Vector3.RIGHT.rotated(Vector3.UP, TAU * j / 12.0)
		var v := Vector3.RIGHT.rotated(Vector3.UP, TAU * (j+1) / 12.0)
		_quad(p + u*r0, p + v*r0, q + v*r1, q + u*r1, u+v, color)
		if cap:
			_tri(q, q+u*r1, q+v*r1, Vector3.UP, color)


func _bench() -> void:
	for x in [-0.71, 0.71]:
		_box(Vector3(x, 0.14, 0), Vector3(0.19, 0.43, 0.46), STONE)
		_box(Vector3(x, 0.38, 0), Vector3(0.18, 0.06, 0.54), BLUE)
		_box(Vector3(x, 0.61, -0.256), Vector3(0.067, 0.54, 0.058), STEEL, -0.14)
	for i in range(5):
		_box(Vector3(0, 0.44, (i-2)*0.115), Vector3(1.94, 0.061, 0.10), TIMBER.lightened(0.042 * (i%3)))
	for i in range(3):
		_box(Vector3(0, 0.592 + i*0.122, -0.20 - i*0.017), Vector3(1.94, 0.105, 0.052), TIMBER.lightened(0.05 * i), -0.14)
	_box(Vector3(0, 0.285, 0), Vector3(1.44, 0.082, 0.075), STEEL)


func _lamp() -> void:
	_round(-0.10, 0.11, 0.20, 0.20, STONE, true)
	_round(0.11, 0.33, 0.136, 0.090, STEEL, true)
	_round(0.33, 3.82, 0.076, 0.043, STEEL, true)
	_round(0.34, 0.40, 0.083, 0.083, BLUE, true)
	_box(Vector3(0, 3.74, 0.18), Vector3(0.095, 0.092, 0.45), STEEL, -0.23)
	_box(Vector3(0, 3.81, 0.475), Vector3(0.26, 0.102, 0.51), BLUE, -0.09)
	_box(Vector3(0, 3.754, 0.48), Vector3(0.205, 0.024, 0.44), Color("fff2c9"), -0.09)


func _bin() -> void:
	_round(-0.06, 0.10, 0.20, 0.23, STEEL, true)
	_round(0.10, 0.72, 0.23, 0.26, BLUE, true)
	_round(0.72, 0.76, 0.274, 0.274, STEEL, true)
	_round(0.76, 0.765, 0.184, 0.184, DARK, true)
	for x in [-0.211, 0.211]:
		_box(Vector3(x, 0.827, 0), Vector3(0.037, 0.16, 0.077), STEEL)
	_round(0.90, 0.97, 0.29, 0.205, BLUE, true)


func _planter() -> void:
	_round(-0.05, 0.075, 0.235, 0.235, CLAY, true)
	_round(0.075, 0.477, 0.235, 0.37, CLAY, true)
	_round(0.45, 0.52, 0.392, 0.392, CLAY.lightened(0.12), true)
	_round(0.52, 0.525, 0.337, 0.337, Color("534036"), true)
	var centre := Vector3.UP * 0.526
	for k in range(18):
		var f := k / 18.0
		var dir := Vector3.RIGHT.rotated(Vector3.UP, k * 2.39996)
		var across := dir.cross(Vector3.UP) * 0.063
		var elbow := centre + dir * (0.205 - f * 0.16) + Vector3.UP * (0.132 + f * 0.089)
		var tip := centre + dir * (0.467 - 0.39 * f) + Vector3.UP * (0.121 + 0.47 * f)
		var crease := elbow - Vector3.UP * 0.03
		var hue := Color("548460").lerp(Color("a8b85a"), f * 0.77)
		for signum in [1.0, -1.0]:
			var edge: Vector3 = elbow + across * signum
			var side := hue if signum > 0.0 else hue.darkened(0.18)
			_quad(centre, edge, tip, crease, Vector3.UP - dir, side)
			_quad(centre, edge, tip, crease, dir - Vector3.UP, hue.darkened(0.23))



# Street fixtures are illustrations. Long objects use the same circular
# clearance checked by the walking system and by the placement solver.
func _props(data:Dictionary)->void:
	var courtyard:=Vector2(-13.82,39.42)
	if _safe(courtyard,1.18):
		_add("Cycles",courtyard,Vector2(.927,.376).normalized(),1.18)
	for number in [1,2,3,6,8,11]:
		if number>=data.plazas.size():continue
		var ring:=_poly(data.plazas[number])
		var found:=false
		for i in ring.size():
			var edge:=ring[i]-ring[i-1]
			if edge.length()<7.:continue
			var v:=edge.normalized().orthogonal()
			var mid:=ring[i-1]+edge*.5
			if not Geometry2D.is_point_in_polygon(mid+v*.6,ring):v=-v
			for u:float in [.25,.75,.46]:
				var pos:=ring[i-1]+edge*u+v*1.55
				if not Geometry2D.is_point_in_polygon(pos,ring):continue
				if not _safe(pos,1.21) or not _separate("Cycles",pos,36.):continue
				_add("Cycles",pos,v,1.21)
				found=true
				break
			if found:break
	for path in data.paths:
		if path.kind!="path":continue
		var points:=_poly(path.points)
		for i in range(1,points.size()):
			var a:=points[i-1]
			var b:=points[i]
			if a.distance_to(b)<17.:continue
			var v:=(b-a).normalized()
			var offset:=v.orthogonal()*(float(path.width)*.5-.32)
			for u:float in [.239,.742]:
				var pos:=a.lerp(b,u)+offset
				if not Geometry2D.is_point_in_polygon(pos,_boundary):continue
				if not _separate("Gutters",pos,12.):continue
				var axis:=Basis(Vector3(v.x,0,v.y),Vector3.UP,Vector3(-v.y,0,v.x))
				_positions.Gutters.append(Transform3D(axis,Vector3(pos.x,.04,pos.y)))

func _pipe(a:Vector3,b:Vector3,r:float,col:Color,sides:=8)->void:
	var axis:=(b-a).normalized()
	var u:=axis.cross(Vector3.UP if absf(axis.y)<.9 else Vector3.FORWARD).normalized()
	var v:=axis.cross(u)
	for i in sides:
		var a0:=TAU*i/sides
		var a1:=TAU*(i+1)/sides
		var x:=(u*cos(a0)+v*sin(a0))*r
		var y:=(u*cos(a1)+v*sin(a1))*r
		_quad(a+x,a+y,b+y,b+x,(x+y).normalized(),col)

func _ring(center:Vector3,r:float,width:float,col:Color)->void:
	for i in 26:
		var a:=i*TAU/26.
		var b:=(i+1)*TAU/26.
		_pipe(center+Vector3(cos(a),sin(a),0)*r,center+Vector3(cos(b),sin(b),0)*r,width,col,6)

func _cycles()->void:
	var bright:=Color("9ba7a8")
	var graphite:=Color("273536")
	var tire:=Color("242425")
	var frame:=Color("b54429")
	var front:=Vector3(.535,.293,.172)
	var rear:=Vector3(-.53,.293,.172)
	for hub:Vector3 in [front,rear]:
		_ring(hub,.325,.026,tire)
		_ring(hub,.296,.009,bright)
		_pipe(hub-Vector3.BACK*.069,hub+Vector3.BACK*.069,.032,graphite)
		for i in 19:
			var a:=i*TAU/19.
			_pipe(hub+Vector3(0,0,(-1 if i%2 else 1)*.02),hub+Vector3(cos(a),sin(a),0)*.293,.0021,bright,4)
		_box(hub+Vector3(.18,.117,0),Vector3(.079,.026,.018),Color("ec9a23"))
	var seat:=Vector3(-.214,.759,.172)
	var fork:=Vector3(.336,.707,.172)
	var chain:=Vector3(-.05,.225,.172)
	for pair in [[seat,rear],[rear,chain],[seat,chain],[chain,fork],[seat,fork]]:
		_pipe(pair[0],pair[1],.022,frame)
	for signum:float in [-1.,1.]:
		var spread:=Vector3(0,0,.052*signum)
		_pipe(front+spread,fork+spread*.58,.015,graphite)
		_pipe(rear+spread,seat,.011,frame)
		_pipe(rear+spread,chain+spread,.013,frame)
		_pipe(rear+spread,Vector3(-.573,.676,.172)+spread,.009,graphite)
		var cog:=chain+spread*1.23
		var crank:=cog+Vector3(.129,.047,0)*signum
		_pipe(cog,crank,.009,bright)
		_box(crank+spread*.66,Vector3(.087,.017,.074),graphite)
	_ring(chain+Vector3.BACK*.057,.083,.008,graphite)
	for signum:float in [-1.,1.]:
		_pipe(chain+Vector3(0,.079*signum,.058),rear+Vector3(0,.028*signum,.058),.005,graphite,4)
	_pipe(chain,seat+Vector3(-.035,.122,0),.016,bright)
	_pipe(seat+Vector3(-.125,.122,0),seat+Vector3(.085,.119,0),.039,graphite)
	_box(seat+Vector3(-.084,.124,0),Vector3(.149,.051,.131),graphite)
	_box(seat+Vector3(-.117,.07,0),Vector3(.023,.036,.072),Color("c82e20"))
	_box(Vector3(-.531,.676,.172),Vector3(.361,.026,.134),graphite)
	_pipe(fork,Vector3(.292,.931,.172),.018,bright)
	_pipe(Vector3(.295,.925,.172),Vector3(.393,.953,.172),.017,graphite)
	for signum:float in [-1.,1.]:
		var bar:=Vector3(.393,.953,.172)
		var elbow:=bar+Vector3(.0,.0,.148*signum)
		var grip:=elbow+Vector3(-.066,.039,.124*signum)
		_pipe(bar,elbow,.013,bright)
		_pipe(elbow,grip,.018,graphite)
		_pipe(elbow,grip+Vector3(.035,-.046,0),.007,bright)
	_box(Vector3(.417,.893,.172),Vector3(.041,.052,.057),Color("ede3cd"))
	# Bent galvanised rails and their foot plates.
	for z:float in [-.418,.034]:
		var left:=Vector3(-.391,.69,z)
		var right:=Vector3(.391,.69,z)
		_pipe(left-Vector3(.032,0,0),right+Vector3(.032,0,0),.036,bright,12)
		for leg:Vector3 in [left,right]:
			_pipe(leg-Vector3.UP*.75,leg+Vector3.UP*.014,.034,bright,12)
			_box(leg-Vector3.UP*.73,Vector3(.138,.036,.158),STEEL)
			_pipe(leg-Vector3.UP*.118,leg-Vector3.UP*.046,.035,BLUE,12)
	_pipe(Vector3(-.044,.71,.035),Vector3(-.129,.747,.171),.009,DARK)
	_box(Vector3(-.048,.724,.045),Vector3(.039,.039,.066),Color("2d3f46"))

func _grate()->void:
	var steel:=Color("555859")
	_box(Vector3(0,.003,0),Vector3(.53,.006,.354),Color("363734"))
	for j in 11:
		_box(Vector3((j-5)*.046,.0085,0),Vector3(.025,.006,.297),steel)
	for i:float in [-1.,1.]:
		_box(Vector3(i*.253,.008,0),Vector3(.021,.011,.343),steel)
		_box(Vector3(0,.008,.161*i),Vector3(.51,.01,.025),steel)
	_box(Vector3(0,.01,0),Vector3(.49,.009,.027),Color("6c6c6a"))

func _bench_details()->void:
	var bolt:=Color("929790")
	for side:float in [-1.,1.]:
		var x:=side*.798
		_pipe(Vector3(x,.46,.186),Vector3(x,.69,.158),.017,STEEL)
		_pipe(Vector3(x,.676,.176),Vector3(x,.676,-.206),.021,STEEL)
		_pipe(Vector3(x,.666,-.18),Vector3(x,.441,-.147),.017,STEEL)
		_box(Vector3(x,.69,-.018),Vector3(.065,.032,.392),TIMBER.darkened(.17))
		for i in 5:
			var p:=Vector3(side*.71,.471,(i-2)*.115)
			_pipe(p,p+Vector3.UP*.005,.012,bolt)
			_box(p+Vector3.UP*.005,Vector3(.017,.002,.014),bolt)
		for i in 3:
			var p:=Vector3(side*.71,.592+i*.122,-.171-i*.017)
			_box(p,Vector3(.019,.021,.008),bolt)
		_box(Vector3(side*.71,-.027,0),Vector3(.215,.062,.488),Color("7c827e"))

func _cabinet_finish()->Material:
	var mat:=ShaderMaterial.new()
	mat.shader=Shader.new()
	mat.shader.code="""
shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
uniform sampler2D oak:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D masonry:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
varying vec3 p;
void vertex(){p=VERTEX;}
void fragment(){
	vec3 paint=COLOR.rgb;
	vec3 tint=pow(paint,vec3(2.2));
	float grains=texture(masonry,p.xy+p.z*.27).g;
	ROUGHNESS=.57;
	if(paint.r>.53 && paint.r>paint.g+.105){
		vec3 surface=texture(oak,vec2(p.x*.54,p.y*1.76+p.z*1.77)).rgb;
		tint*=clamp(surface*vec3(3.8,5.1,6.6)+.26,vec3(.32),vec3(1.44));
		ROUGHNESS=.61;
	}else if(paint.r>.72 && paint.g>.65){
		tint*=grains*.85+.46;
		ROUGHNESS=.84;
	}else{
		METALLIC=.30;
		ROUGHNESS=.34+.21*grains;
		tint*=grains*.41+.77;
	}
	ALBEDO=tint;
}
"""
	mat.set_shader_parameter("oak",load("res://assets/architecture/bois.jpg"))
	mat.set_shader_parameter("masonry",load("res://assets/architecture/beton.jpg"))
	return mat

func _contact()->void:
	# A diffuse contact term stays in place when the long sun shadows move.
	var patches:Array[Transform3D]=[]
	for kind:String in ["Benches","Cycles","Bins","Lamps","Agaves"]:
		for pose:Transform3D in _positions[kind]:
			var width:=2.35 if kind in ["Cycles","Benches"] else 1.05
			var depth:=1.18 if kind in ["Cycles","Benches"] else 1.05
			var p:=pose.origin
			p.y=.046
			patches.append(Transform3D(pose.basis.scaled_local(Vector3(width,1,depth)),p))
	if patches.is_empty():return
	var mat:=ShaderMaterial.new()
	mat.shader=Shader.new()
	mat.shader.code="""
shader_type spatial;
render_mode blend_mix,unshaded,cull_disabled,depth_draw_never;
void fragment(){
	vec2 p=(UV-.5)*2.;
	float radius=dot(p,p);
	ALBEDO=vec3(.013,.008,.003);
	ALPHA=.27*(1.-smoothstep(.07,1.,radius));
}
"""
	var plane:=PlaneMesh.new()
	plane.size=Vector2.ONE
	plane.material=mat
	var batch:=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.mesh=plane
	batch.instance_count=patches.size()
	for i in patches.size():batch.set_instance_transform(i,patches[i])
	var obj:=MultiMeshInstance3D.new()
	obj.multimesh=batch
	obj.name="Ombres_diffuses"
	obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(obj)

