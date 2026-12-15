extends Node3D
## One floor presented as a cutaway at local y=0. All equipment, finishes,
## furnishings and opening directions illustrate a possible fit-out only.
const U := Vector3.UP
const NAVY := Color("244d62")
const TEAL := Color("247b82")
const WALL := Color("f0e7d5")
const CREAM := Color("fffae9")
const WOOD := Color("c79058")
const OAK := Color("dca970")
const METAL := Color("435663")
const DOOR := Color("153a69")
const FLOOR_COLOURS := {
	"class": Color("e9d8b8"), "lab": Color("badad7"), "lecture": Color("e1bd98"),
	"stairs": Color("aab8c2"), "service": Color("bec9c9"), "hall": Color("ebe8df"),
	"library": Color("ccdbbe"), "dining": Color("e7c7b4")
}
var _boxes: Array[Transform3D] = []
var _tints := PackedColorArray()
var _doors: Array[Vector3] = []
var _windows: Array[Vector3] = []
var _rooms: Array[PackedVector2Array] = []
var _tiles: SurfaceTool
var _outline := PackedVector2Array()
var _local := PackedVector2Array()
var _o := Vector2.ZERO
var _x := Vector2.RIGHT
var _z := Vector2.DOWN
var _size := Vector2.ZERO
var _wall_h := 1.45


func _poly(raw: Array) -> PackedVector2Array:
	var ring := PackedVector2Array()
	for p in raw:
		ring.append(Vector2(p[0], p[1]))
	return ring


func _xyz(p: Vector2, y: float = 0.0) -> Vector3:
	return Vector3(p.x, y, p.y)


func _world(x: float, z: float) -> Vector2:
	return _o + x * _x + z * _z


func _rect(p: Vector2, along: Vector2, length: float, depth: float, y: float, h: float, tint: Color, tilt: float = 0.0) -> void:
	if minf(length, minf(depth, h)) <= 0.0001:
		return
	var axes := Basis(_xyz(along), U, _xyz(Vector2(-along.y, along.x)))
	if tilt != 0.0:
		axes = axes * Basis(Vector3.RIGHT, tilt)
	var basis_scaled := axes * Basis.from_scale(Vector3(length, h, depth))
	_boxes.append(Transform3D(basis_scaled, _xyz(p, y + h * 0.5)))
	_tints.append(tint)


func _box(x: float, z: float, w: float, d: float, y: float, h: float, colour: Color, tilt: float = 0.0) -> void:
	_rect(_world(x, z), _x, w, d, y, h, colour, tilt)


func _line(a: Vector2, b: Vector2, wide: float, y: float, h: float, color: Color) -> void:
	_rect(a.lerp(b, 0.5), (b-a).normalized(), a.distance_to(b), wide, y, h, color)


func _tile(poly: PackedVector2Array, h: float, colour: Color) -> void:
	if poly.size() < 3:
		return
	var tris := Geometry2D.triangulate_polygon(poly)
	for n in range(0, tris.size(), 3):
		var a := poly[tris[n]]
		var b := poly[tris[n+1]]
		var c := poly[tris[n+2]]
		if (b-a).cross(c-a) < 0.0:
			var swap := b
			b = c
			c = swap
		for p: Vector2 in [a,b,c]:
			_tiles.set_color(colour)
			_tiles.set_normal(U)
			_tiles.set_uv(p.rotated(0.605) * 1.38)
			_tiles.add_vertex(_xyz(p,h))


func _surface() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = 0.78
	return material


func _finish() -> void:
	var floor_mat := _surface()
	# A lightly grouted ceramic floor. Mipmaps preserve the overview.
	var grid := Image.create(128, 128, false, Image.FORMAT_RGB8)
	grid.fill(Color.WHITE)
	grid.fill_rect(Rect2i(0, 0, 128, 2), Color("c2c0bb"))
	grid.fill_rect(Rect2i(0, 0, 2, 128), Color("c2c0bb"))
	grid.generate_mipmaps()
	floor_mat.albedo_texture = ImageTexture.create_from_image(grid)
	floor_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_tiles.set_material(floor_mat)
	var surface := MeshInstance3D.new()
	surface.name = "Floor_finishes"
	surface.mesh = _tiles.commit()
	surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(surface)
	_tiles = null
	_flush("Cutaway_and_furniture")

func _flush(layer: String) -> void:
	if _boxes.is_empty():
		return
	var unit := BoxMesh.new()
	unit.size = Vector3.ONE
	unit.material = _surface()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = unit
	mm.use_colors = true
	mm.instance_count = _boxes.size()
	for n in range(_boxes.size()):
		mm.set_instance_transform(n, _boxes[n])
		mm.set_instance_color(n, _tints[n])
	var details := MultiMeshInstance3D.new()
	details.name = layer
	details.multimesh = mm
	add_child(details)
	_boxes.clear()
	_tints.clear()


func _wall(a: Vector2, b: Vector2, kind: String) -> void:
	var span := a.distance_to(b)
	if span < 0.005:
		return
	var along := (b-a)/span
	var centre := (a+b)*0.5
	var h := _wall_h
	if kind == "door" or kind == "entrance":
		_doors.append(Vector3(centre.x, centre.y, span))
		return
	if kind == "window":
		_windows.append(Vector3(centre.x, centre.y, span))
		_rect(centre, along, span, 0.27, -0.22, 0.80, WALL)
		_rect(centre, along, span, 0.32, 0.58, 0.062, CREAM)
		_rect(centre, along, span, 0.056, 0.642, h-0.75, Color("83bed0"))
		_rect(centre, along, span, 0.14, h-0.115, 0.067, NAVY)
		var units := maxi(1, ceili(span / 1.18))
		for n in range(units+1):
			_rect(a.lerp(b,float(n)/units), along, 0.057, 0.135, 0.636, h-0.682, TEAL)
		return
	var shell := kind == "exterior"
	var width := 0.27 if shell else 0.16
	h *= 1.0 if shell else 0.86
	_rect(centre, along, span+0.034, width, -0.22, h+0.22, WALL if shell else CREAM)
	_rect(centre, along, span+0.036, width+0.024, 0.0, 0.105, NAVY if shell else Color("6f8184"))
	_rect(centre, along, span+0.04, width+0.013, h, 0.065, NAVY if shell else Color("547880"))


func _door(a: Vector2, b: Vector2, entrance: bool, opened:bool) -> void:
	var span := a.distance_to(b)
	var centre := (a+b)*0.5
	var along := (b-a)/span
	var normal := Vector2(-along.y,along.x)
	var h := _wall_h * 0.84
	var tint := TEAL if entrance else DOOR
	for p: Vector2 in [a,b]:
		_rect(p, along, 0.097, 0.245, 0.0, h, tint)
		_rect(p, along, 0.116, 0.255, h, 0.05, NAVY)
	_rect(centre, along, span-0.07, 0.21, 0.012, 0.017, Color("dfa363"))
	var divide := span >= 1.55
	var width := span * (0.5 if divide else 1.0) - (0.068 if divide else 0.116)
	if width < 0.24:
		return
	# Open into a room when the available geometry allows it.
	var probe := maxf(0.36, width*0.8)
	var direction := normal
	if not Geometry2D.is_point_in_polygon(centre+normal*probe, _outline):
		direction = -normal
	for poly in _rooms:
		if Geometry2D.is_point_in_polygon(centre+normal*probe, poly):
			direction = normal
			break
		if Geometry2D.is_point_in_polygon(centre-normal*probe, poly):
			direction = -normal
			break
	for n in range(2 if divide else 1):
		var axis := along if n == 0 else -along
		var hinge := (a if n==0 else b) + axis*0.059
		var prev := hinge+axis*width
		var swing := 1.34
		for s in range(1,13 if opened else 1):
			var phi := swing*s/12.0
			var pt := hinge + (axis*cos(phi)+direction*sin(phi))*width
			_line(prev, pt, 0.025, 0.024, 0.012, Color("a66739"))
			prev=pt
		var end := prev
		var arm := (end-hinge).normalized()
		_line(hinge,end,0.065,0.037,h-0.08,tint)
		_line(hinge+arm*0.079,end-arm*0.079,0.075,h*0.44,h*0.43, Color("9dc9cf") if entrance else Color("325a8b"))
		_line(hinge,end,0.085,h-0.048,0.051,Color("0d2646") if not entrance else NAVY)
		_rect(end-arm*0.113,arm,0.135,0.154,0.62,0.042,METAL)


func set_doors(open: bool) -> void:
	for child in get_children():
		if child.name == "Doors_open":
			child.visible = open
		if child.name == "Doors_closed":
			child.visible = not open


func _orient(poly: PackedVector2Array) -> void:
	_local = poly
	var longest := Vector2.ZERO
	for i in range(poly.size()):
		var d := poly[i] - poly[i-1]
		if d.length_squared() > longest.length_squared():
			longest = d
	_z = longest.normalized()
	_x = Vector2(_z.y, -_z.x)
	var bounds := Rect2(Vector2(poly[0].dot(_x),poly[0].dot(_z)), Vector2.ZERO)
	for p in poly:
		bounds = bounds.expand(Vector2(p.dot(_x),p.dot(_z)))
	_size = bounds.size
	_o = bounds.position.x*_x + bounds.position.y*_z
	if _size.x > _size.y:
		_o += _z*_size.y
		var t := _x
		_x = -_z
		_z = t
		_size = Vector2(_size.y,_size.x)


func _fits(x:float,z:float,w:float,d:float) -> bool:
	var c := _world(x,z)
	var a := _x * (w*0.5+0.15)
	var b := _z * (d*0.5+0.15)
	for p:Vector2 in [c-a-b,c+a-b,c-a+b,c+a+b,c]:
		if not Geometry2D.is_point_in_polygon(p,_local):
			return false
	for door in _doors:
		var delta := c-Vector2(door.x,door.y)
		var u := maxf(0,absf(delta.dot(_x))-0.5*w)
		var v := maxf(0,absf(delta.dot(_z))-0.5*d)
		if u*u + v*v < pow(minf(1.58,door.z+0.13),2):
			return false
	return true


func _chair(x: float, z: float, face: float, colour: Color, y: float = 0.0) -> void:
	_box(x,z,0.41,0.39,y+0.42,0.074,colour)
	_box(x,z,0.37,0.058,y+0.03,0.40,METAL)
	_box(x,z,0.39,0.31,y+0.012,0.045,METAL)
	_box(x,z+face*0.18,0.406,0.067,y+0.486,0.34,colour,face*0.10)


func _desk(x:float,z:float,w:float,kind:String) -> void:
	var lab := kind=="lab"
	var computer := kind=="computer"
	_box(x,z,w,0.61 if lab else 0.52,0.72,0.073,CREAM if (lab or computer) else OAK)
	if lab:
		# Teaching bench with storage, an inset sink and a raised tap.
		_box(x,z-0.145,w-0.092,0.272,0.09,0.63,TEAL)
		_box(x,z-0.046,0.366,0.267,0.793,0.022,METAL)
		_box(x,z-0.046,0.295,0.20,0.815,0.012,Color("8ba4aa"))
		_box(x,z-0.22,0.037,0.037,0.793,0.205,METAL)
		_box(x,z-0.15,0.037,0.16,0.981,0.032,METAL)
		_box(x,z-0.081,0.037,0.037,0.944,0.05,METAL)
		_box(x+w*0.305,z-0.104,0.246,0.188,0.793,0.075,TEAL)
		_box(x-w*0.305,z-0.104,0.213,0.115,0.793,0.044,WOOD)
	for sign_x in [-1.0,1.0]:
		_box(x+sign_x*(w*0.5-0.071),z,0.045,0.397,0.012,0.708,METAL)
		var sx:float = x+sign_x*w*0.25
		_chair(sx,z+0.435,1.0,TEAL if (lab or computer) else NAVY)
		if computer:
			_box(sx,z-0.1,0.084,0.061,0.79,0.199,METAL)
			_box(sx,z-0.10,0.485,0.054,0.909,0.317,METAL)
			_box(sx,z-0.069,0.438,0.016,0.927,0.269,Color("80bbd2"))
			_box(sx,z+0.135,0.368,0.128,0.794,0.024,METAL)


func _teaching(kind: String, code: String) -> void:
	if kind=="lab" and (code.begins_with("Info") or code.begins_with("EAD") or code=="PH Num"):
		kind="computer"
	# Pick a solid teaching wall with a clear strip in front of the board.
	var best := -INF
	var origin := _o
	var right := _x
	var extent := _size
	for turn in range(4):
		var bw := minf(_size.x*0.70,4.6)
		var score := 2.0 if _size.y >= _size.x else 0.0
		if not _fits(_size.x*0.5,0.27,bw,0.144):
			score -= 12.0
		if _size.y<4.0 or _size.y*1.8<_size.x:
			score -= 20.0
		for window in _windows:
			var dist := Vector2(window.x,window.y) - _world(_size.x*0.5,0.0)
			if absf(dist.dot(_z))<0.41 and absf(dist.dot(_x))<(window.z+bw)*0.5:
				score -= 4.0
		if score > best:
			best = score
			origin = _o
			right = _x
			extent = _size
		_o += _x*_size.x
		var axis := _x
		_x = _z
		_z = -axis
		_size = Vector2(_size.y,_size.x)
	_o = origin
	_size = extent
	_x = right
	_z = Vector2(-right.y,right.x)
	var w := _size.x
	var d := _size.y
	var board := minf(w*0.70,4.6)
	if _fits(w*0.5,0.27,board,0.144):
		_box(w*0.5,0.27,board,0.081,0.59,0.82,Color("1c5856"))
		_box(w*0.5,0.277,board+0.068,0.116,1.41,0.054,METAL)
		_box(w*0.5,0.304,board,0.185,0.55,0.063,WOOD)
		_box(w*0.65,0.351,0.155,0.063,0.619,0.052,CREAM)
	if _fits(w*0.5,1.23,1.28,0.56):
		_box(w*0.5,1.23,1.28,0.56,0.824,0.069,WOOD)
		_box(w*0.5,1.25,1.099,0.414,0.01,0.814,NAVY)
		_box(w*0.5,1.46,0.957,0.049,0.09,0.682,OAK)
		_box(w*0.46,1.22,0.33,0.254,0.893,0.036,CREAM)
	if kind == "lecture":
		var seats := maxi(1,floori((w-1.5)/1.23))
		var lines := maxi(0,floori((d-2.18)/0.93))
		for n in range(lines):
			var z := 2.54+n*0.93
			var base := minf(n*0.071,0.59)
			for j in range(seats):
				for s in [-1.0,1.0]:
					var x:float = w*0.5+s*(0.84+j*0.615)
					if _fits(x,z,0.603,0.84):
						_box(x,z,0.615,0.93,0.009,base,Color("c1ac97"))
						_chair(x,z+0.13,1.0,Color("9c5139"),base)
						_box(x,z-0.21,0.595,0.239,base+0.702,0.059,OAK)
						_box(x,z-0.224,0.543,0.039,base,0.71,WOOD)
		return
	var bench := kind=="lab"
	var cols := maxi(1,floori((w-0.55)/(2.07 if bench else 1.765)))
	var rows := maxi(0,floori((d-2.1)/(1.54 if bench else 1.255)))
	var desktop := 1.50 if bench else 1.284
	var stride := minf(2.08,(w-0.55)/cols)
	for i in range(cols):
		for j in range(rows):
			var x := w*0.5+(i-(cols-1)*0.5)*stride
			var z := 2.416+j*minf(1.56,(d-2.1)/rows)
			if _fits(x,z+0.18,desktop,1.00):
				_desk(x,z,desktop,kind)


func _ancillary(kind:String) -> void:
	var w := _size.x
	var d := _size.y
	if kind == "stairs":
		# Keep the landing opposite the closest entrance.
		var start := _world(w*0.5,0.0)
		var end := _world(w*0.5,d)
		var front := INF
		var back := INF
		for door in _doors:
			var p := Vector2(door.x,door.y)
			front = minf(front,start.distance_to(p))
			back = minf(back,end.distance_to(p))
		if back < front:
			_o = _world(w,d)
			_x = -_x
			_z = -_z
		var pitch := minf(0.31,(d-1.53)/9)
		var flight := minf(1.39,(w-0.59)*0.5)
		if pitch < 0.09 or flight < 0.41:
			return
		for i in range(9):
			var z := d-1.071-pitch*(i+0.5)
			for side in [-1,1]:
				var x:float = w*0.5+side*(flight+0.16)*0.5
				if _fits(x,z,flight,pitch):
					var h:float = 0.079*(9+side*(i-8))
					_box(x,z,flight,pitch,0.008,h,Color("e1d8cb"))
					_box(x,z+pitch*0.42,flight,pitch*0.16,h+0.008,0.018,NAVY)
		if _fits(w*0.5,d-0.62,flight*2+0.16,0.858):
			_box(w*0.5,d-0.62,flight*2+0.16,0.858,0.008,0.712,Color("e1d8cb"))
		return
	if kind == "library" or kind == "service":
		var stacks := kind == "library"
		var books := [NAVY,WOOD,Color("a04f38"),OAK,TEAL,CREAM]
		var cols := maxi(1, floori((w-0.37)/1.34))
		for i in range(cols):
			var x := w*0.5+(i-(cols-1)*0.5)*1.34
			for j in range(maxi(1,floori((d-0.6)/1.16))):
				if not stacks and i>0:
					break
				var z := 1.02+j*1.16
				if _fits(x,z,0.489,1.144):
					_box(x,z,0.406,1.14,0.012,1.23,WOOD if stacks else METAL)
					_box(x,z,0.47,1.15,1.24,0.058,CREAM)
					if stacks:
						for r in range(3):
							for k in range(7):
								_box(x,z-0.457+k*0.148,0.445,0.137,0.17+0.35*r,0.285,books[(k+r+i)%6])
		return
	if kind == "dining":
		for i in range(maxi(1,floori((w-0.45)/2.14))):
			for j in range(maxi(1,floori((d-0.44)/2.35))):
				var x := 1.26+i*2.14
				var z := 1.28+j*2.35
				if _fits(x,z,1.515,1.745):
					_box(x,z,1.515,0.827,0.717,0.081,OAK)
					_box(x,z,0.847,0.254,0.012,0.706,METAL)
					for s in [-1,1]:
						_chair(x-0.37,z+s*0.61,s,TEAL)
						_chair(x+0.37,z+s*0.61,s,TEAL)


func build(floor_data: Dictionary) -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_rooms.clear()
	_doors.clear()
	_windows.clear()
	_wall_h = clampf(float(floor_data.get("height",3.5))*0.43,1.3,1.68)
	_outline = _poly(floor_data.outline)
	if _outline.size()<3:
		return
	_tiles = SurfaceTool.new()
	_tiles.begin(Mesh.PRIMITIVE_TRIANGLES)
	_tile(_outline,0.0,FLOOR_COLOURS.hall)
	for i in range(_outline.size()):
		_line(_outline[i-1],_outline[i],0.089,-0.29,0.29,NAVY)
	for room in floor_data.rooms:
		var poly := _poly(room.polygon)
		if room.kind!="hall" and poly.size()>2:
			_rooms.append(poly)
			_tile(poly,0.008,FLOOR_COLOURS.get(room.kind, WALL))
	for wall in floor_data.walls:
		_wall(Vector2(wall[0],wall[1]),Vector2(wall[2],wall[3]),wall[4])
	for room in floor_data.rooms:
		if room.kind=="hall" or room.polygon.size()<3:
			continue
		_orient(_poly(room.polygon))
		if room.kind in ["class","lab","lecture"]:
			_teaching(room.kind,room.code)
		else:
			_ancillary(room.kind)
	_finish()
	for opened in [true,false]:
		for wall in floor_data.walls:
			if wall[4] in ["door","entrance"]:
				_door(Vector2(wall[0],wall[1]),Vector2(wall[2],wall[3]),wall[4]=="entrance",opened)
		_flush("Doors_open" if opened else "Doors_closed")
	set_doors(true)


