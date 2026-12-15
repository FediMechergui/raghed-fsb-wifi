extends MeshInstance3D
# One test transmitter on the selected floor. No floor-to-floor propagation.
var walls: Array
var poly:=PackedVector2Array()
var bounds:Rect2
var origin:Vector2
var sources:=PackedVector2Array()
var trio:=PackedVector2Array()
var band:=true
var opened:=true
var power:=20
var coverage:=0.0
var model_ap:MeshInstance3D
var tile:=.45
var points:=PackedVector2Array()
var uvs:=PackedInt32Array()
var w:int
var h:int
var static_walls:=PackedVector4Array()
var weight:=PackedInt32Array()

func setup(f:Dictionary) -> void:
	poly.clear()
	static_walls.clear()
	weight.clear()
	for p in f.outline: poly.append(Vector2(p[0],p[1]))
	bounds=Rect2(poly[0],Vector2.ZERO)
	for p in poly: bounds=bounds.expand(p)
	bounds=bounds.grow(.35)
	tile=maxf(.18,sqrt(bounds.get_area()/17500.0))
	w=ceili(bounds.size.x/tile)
	h=ceili(bounds.size.y/tile)
	points.clear()
	uvs.clear()
	for j in h:
		for i in w:
			var pt:=bounds.position+Vector2((i+.5)/w,(j+.5)/h)*bounds.size
			if Geometry2D.is_point_in_polygon(pt,poly):
				points.append(pt)
				uvs.append(i+j*w)
	var best:=INF
	origin=points[points.size()>>1]
	for room in f.rooms:
		if room.kind=="hall":
			var cand:=Vector2(room.center[0],room.center[1])
			if cand.distance_to(bounds.get_center())<best and Geometry2D.is_point_in_polygon(cand,poly):
				best=cand.distance_to(bounds.get_center())
				origin=cand
	sources=PackedVector2Array([origin])
	trio=PackedVector2Array()
	var axis:=Vector2.RIGHT
	var size_x:=0.0
	for i in poly.size():
		var diff:=poly[i]-poly[i-1]
		if diff.length()>size_x:
			size_x=diff.length()
			axis=diff.normalized()
	if axis.x<0: axis=-axis
	var c:=bounds.get_center()
	for idx in [-1,0,1]:
		var target:Vector2=c+axis*size_x*float(idx)/3.0
		var nearest:=origin
		var dist:=INF
		for pt in points:
			var d:=pt.distance_squared_to(target)
			if d<dist:
				dist=d
				nearest=pt
		trio.append(nearest)
	if f.building=="15":
		origin=trio[1]
		sources[0]=origin
	walls=f.walls
	for edge in walls:
		static_walls.append(Vector4(edge[0],edge[1],edge[2]-edge[0],edge[3]-edge[1]))
		weight.append({"door":-1,"entrance":-1,"exterior":15,"interior":5,"window":3}.get(edge[4],5))
	var plane:=PlaneMesh.new()
	plane.size=bounds.size
	mesh=plane
	position=Vector3(bounds.get_center().x,.021,bounds.get_center().y)
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat:=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color=Color(1,1,1,.70)
	mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR
	material_override=mat

func sample(point:Vector2) -> int:
	var result:=-1000
	for source in sources:
		result=maxi(result,ray_db(point,source))
	return result

func ray_db(point:Vector2,src:Vector2) -> int:
	var v:=point-src
	var distance:=sqrt(v.length_squared()+1.5*1.5)
	var path:=32.45+20.0*log(5.2 if band else 2.4)/log(10.0)+22.0*log(distance)/log(10.0)
	for i in static_walls.size():
		var a:=static_walls[i]
		var det:=v.x*a.w-v.y*a.z
		if absf(det)<.000001: continue
		var ax:=a.x-src.x
		var ay:=a.y-src.y
		var t:=(ax*a.w-ay*a.z)/det
		if t<=0 or t>=1: continue
		var u:=(ax*v.y-ay*v.x)/det
		if u>=0 and u<1:
			path+=weight[i] if weight[i]>=0 else (0 if opened else 5)
	return roundi(power-path)

func compute(palette:Array) -> void:
	var colors:=PackedColorArray()
	for s in palette: colors.append(Color(s))
	var pixels:=PackedByteArray()
	pixels.resize(w*h*4)
	var n:=0
	for i in points.size():
		var db:=sample(points[i])
		if db>=-67: n+=1
		var col:=colors[4 if db>=-55 else (3 if db>=-67 else (2 if db>=-73 else (1 if db>=-80 else 0)))]
		var j:=uvs[i]*4
		pixels[j]=col.r8
		pixels[j+1]=col.g8
		pixels[j+2]=col.b8
		pixels[j+3]=255
	coverage=100.0*n/points.size()
	material_override.albedo_texture=ImageTexture.create_from_image(Image.create_from_data(w,h,false,Image.FORMAT_RGBA8,pixels))

