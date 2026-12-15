extends Node3D
## Mediterranean campus study. OSM controls footprint and the modeled roof envelope.
## All façades, entries, glazing, roof equipment and apparent storeys are illustrative.

const STUCCO := 0
const ROOF := 1
const TRIM := 2
const GLASS := 3
const STONE := 4
const WOOD := 5
const SLAB := 6
const STEELWORK := 7
const NAMES := ["Façades", "Toitures", "Menuiserie", "Vitrage", "Grès", "Bois", "Béton", "Inox"]
const ROOT := "res://assets/architecture/"
const UP := Vector3.UP
const IVORY := Color("#f7f1df")
const WARM := Color("#e2d5b9")
const CAST := Color("#c6bca8")
const SAND := Color("#ac967b")
const BLUE := Color("#185481")
const AQUA := Color("#288790")
const STEEL := Color("#43616b")
const DARK := Color("#173848")
const FRAME := Color("#89a5a2")
const GLAZING := [Color("#214659"), Color("#285764"), Color("#315e6c"), Color("#214e62")]
const PLASTERS := [Color("#fffdf5"), Color("#fff8df"), Color("#fcf7f0"), Color("#ffefd9")]
const BLUES := [Color("#146583"), Color("#145470"), Color("#1a6183"), Color("#237580")]

# One indexed surface per material for the entire site.
class Batch:
	var positions := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	var tangents := PackedFloat32Array()
	var indices := PackedInt32Array()

	func vertex(p: Vector3, normal: Vector3, color: Color, u: Vector3, v: Vector3, scale: float) -> void:
		positions.append(p)
		normals.append(normal)
		colors.append(color)
		uvs.append(Vector2(p.dot(u), p.dot(v)) * scale)
		tangents.append(u.x)
		tangents.append(u.y)
		tangents.append(u.z)
		tangents.append(1.0)

	func face(a: Vector3, b: Vector3, c: Vector3, d: Vector3, normal: Vector3, color: Color, scale: float) -> void:
		var base := positions.size()
		var u := Vector3.RIGHT if absf(normal.y) > .98 else normal.cross(Vector3.UP).normalized()
		var v := normal.cross(u)
		vertex(a, normal, color, u, v, scale)
		vertex(b, normal, color, u, v, scale)
		vertex(c, normal, color, u, v, scale)
		vertex(d, normal, color, u, v, scale)
		# Godot uses clockwise triangles for the visible side.
		if (b - a).cross(c - a).dot(normal) > 0.0:
			indices.append_array(PackedInt32Array([base, base+2, base+1, base, base+3, base+2]))
		else:
			indices.append_array(PackedInt32Array([base, base+1, base+2, base, base+2, base+3]))

	func cap(ring: PackedVector2Array, y: float, color: Color, scale: float) -> void:
		var tri := Geometry2D.triangulate_polygon(ring)
		if tri.is_empty():
			push_warning("Roof polygon could not be triangulated.")
			return
		var base := positions.size()
		for p in ring:
			vertex(Vector3(p.x,y,p.y), Vector3.UP, color, Vector3.RIGHT, Vector3.FORWARD, scale)
		for i in range(0,tri.size(),3):
			var a := tri[i]
			var b := tri[i+1]
			var c := tri[i+2]
			if (ring[b]-ring[a]).cross(ring[c]-ring[a]) < 0.0:
				indices.append_array(PackedInt32Array([base+a,base+c,base+b]))
			else:
				indices.append_array(PackedInt32Array([base+a,base+b,base+c]))

	func finish() -> ArrayMesh:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = positions
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_COLOR] = colors
		arrays[Mesh.ARRAY_TEX_UV] = uvs
		arrays[Mesh.ARRAY_TANGENT] = tangents
		arrays[Mesh.ARRAY_INDEX] = indices
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		return mesh

var _batches: Array[Batch] = []
var _origin := Vector3.ZERO
var _along := Vector3.RIGHT
var _out := Vector3.FORWARD
var _ink := BLUE
var _plaster := Color.WHITE


var _slots := {}
var _number := 0
var _label := ""
var _detail: Batch

func _material(key: int) -> Material:
	if key == GLASS or key == STUCCO:
		var dynamic := ShaderMaterial.new()
		dynamic.shader = load(ROOT + ("windows.gdshader" if key == GLASS else "chaux.gdshader"))
		if key == STUCCO:
			dynamic.set_shader_parameter("albedo_map",load("res://assets/materials/plaster.jpg"))
			dynamic.set_shader_parameter("bump_map",load("res://assets/materials/plaster_normal.jpg"))
			dynamic.set_shader_parameter("wear_map",load(ROOT+"beton.jpg"))
		return dynamic
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = .74
	if key in [ROOF,STONE,WOOD,SLAB]:
		var source := "res://assets/materials/roof"
		if key == STONE: source=ROOT+"gres"
		if key == WOOD: source=ROOT+"bois"
		if key == SLAB: source=ROOT+"beton"
		m.albedo_texture = load(source + ".jpg") as Texture2D
		m.normal_texture = load(source + "_normal.jpg") as Texture2D
		m.normal_enabled = true
		m.normal_scale = .54 if key == STONE else .34
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		if key==WOOD:
			m.roughness_texture=load(ROOT+"bois_rough.jpg") as Texture2D
			m.roughness=.75
	if key==STEELWORK:
		m.roughness=.32
		m.metallic=.65
		m.metallic_specular=.7
	return m

# Match each opening to its source edge by projection. The plan supplies
# horizontal geometry only. Sills, materials, signs and equipment are illustrative.
func _register_openings() -> void:
	_slots.clear()
	var raw: Array=JSON.parse_string(FileAccess.get_file_as_string("res://data/floors.json"))
	for f in raw:
		var perimeter: Array=f.outline
		var n:=int(f.building)
		var level:=int(f.level)
		for wall in f.walls:
			var door: bool=wall[4]=="entrance"
			if not door and wall[4]!="window": continue
			var a:=Vector2(wall[0],wall[1])
			var b:=Vector2(wall[2],wall[3])
			for i in perimeter.size():
				var start: Array=perimeter[i]
				var end: Array=perimeter[(i+1)%perimeter.size()]
				var p:=Vector2(start[0],start[1])
				var q:=Vector2(end[0],end[1])
				if a.distance_squared_to(Geometry2D.get_closest_point_to_segment(a,p,q))>.00001: continue
				if b.distance_squared_to(Geometry2D.get_closest_point_to_segment(b,p,q))>.00001: continue
				var key:=Vector3i(n,level,i)
				if not _slots.has(key): _slots[key]=[]
				var ax:=p.distance_to(a)
				var bx:=p.distance_to(b)
				_slots[key].append(Vector3(minf(ax,bx),maxf(ax,bx),float(door)))
				break
	for k in _slots:
		_slots[k].sort_custom(func(a:Vector3,b:Vector3)->bool: return a.x<b.x)

func build(buildings: Array) -> void:
	for old in get_children(): old.queue_free()
	_register_openings()
	_batches.clear()
	for i in range(NAMES.size()):
		_batches.append(Batch.new())
	var extra:=_material(TRIM)
	for item in buildings:
		_detail=Batch.new()
		_building(item)
		if not _detail.positions.is_empty():
			var local:=MeshInstance3D.new()
			local.name="Détails_%02d" % _number
			local.mesh=_detail.finish()
			local.material_override=extra
			local.visibility_range_end=116.0
			local.visibility_range_end_margin=8.0
			add_child(local)
	for i in range(_batches.size()):
		if _batches[i].positions.is_empty(): continue
		var inst:=MeshInstance3D.new()
		inst.name=NAMES[i]
		inst.mesh=_batches[i].finish()
		inst.material_override=_material(i)
		add_child(inst)
	_detail=null
	_slots.clear()
	_batches.clear()

# Local façade coordinates in metres. Positive depth points toward the street.
func _p(x: float,y: float,z: float) -> Vector3:
	return _origin + x * _along + y * UP + z * _out

func _front(x: float,xx: float,y: float,yy: float,z: float,c: Color,kind: int = TRIM) -> void:
	if xx-x < .001 or yy-y < .001:
		return
	_batches[kind].face(_p(x,y,z),_p(xx,y,z),_p(xx,yy,z),_p(x,yy,z),_out,c,.5)

func _box(x: float,xx: float,y: float,yy: float,z: float,zz: float,c: Color,kind: int=TRIM) -> void:
	var a := _p(x,y,z)
	var b := _p(xx,y,z)
	var h := (yy-y)*UP
	var v := (zz-z)*_out
	var batch: Batch = _batches[kind] if kind>=0 else _detail
	batch.face(a+v,b+v,b+v+h,a+v+h,_out,c,.5)
	batch.face(a,b,b+h,a+h,-_out,c,.5)
	batch.face(a,a+v,a+v+h,a+h,-_along,c,.5)
	batch.face(b,b+v,b+v+h,b+h,_along,c,.5)
	batch.face(a+h,b+h,b+h+v,a+h+v,UP,c,.5)
	batch.face(a,b,b+v,a+v,-UP,c,.5)


func _pane(x:float,xx:float,y:float,yy:float,d:float,variant:int) -> void:
	var batch:=_batches[GLASS]
	var size:=batch.positions.size()
	var tint:=Color(.07+float((variant*13)%19)*.042,float((variant*5)%13)/13.,float((variant*3)%11)/11.)
	batch.face(_p(x,y,d),_p(xx,y,d),_p(xx,yy,d),_p(x,yy,d),_out,tint,.5)
	batch.uvs[size]=Vector2(0,0)
	batch.uvs[size+1]=Vector2(1,0)
	batch.uvs[size+2]=Vector2(1,1)
	batch.uvs[size+3]=Vector2(0,1)

func _window(x:float,xx:float,y:float,yy:float,serial:int,door:bool,fin:bool) -> void:
	var batch:=_batches[TRIM]
	var d:=-.235 if not door else -.37
	var a:=_p(x,y,0)
	var b:=_p(xx,y,0)
	var h:=(yy-y)*UP
	var v:=d*_out
	batch.face(a,a+v,a+v+h,a+h,_along,WARM,.5)
	batch.face(b,b+v,b+v+h,b+h,-_along,WARM,.5)
	batch.face(a+h,b+h,b+h+v,a+h+v,-UP,CAST,.5)
	batch.face(a,b,b+v,a+v,UP,WARM,.5)
	_front(x,xx,y,yy,d,DARK)
	if door:
		_entrance(x,xx,y,yy,d,serial)
		return
	var panels:=2 if xx-x<2.24 else 3
	var split:=yy-minf(.40,(yy-y)*.245)
	var paint:=Color("#c5c2b3") if _number%3!=1 else Color("#6a8389")
	var tone:=paint.darkened(.21)
	_box(x,x+.055,y,yy,d,d+.076,tone)
	_box(xx-.055,xx,y,yy,d,d+.076,tone)
	_box(x+.055,xx-.055,split-.024,split+.024,d,d+.075,paint)
	for j in panels:
		var u:=lerpf(x+.055,xx-.055,float(j)/panels)
		var r:=lerpf(x+.055,xx-.055,float(j+1)/panels)
		_pane(u+.027,r-.027,y+.072,split-.032,d+.024,serial*5)
		_pane(u+.027,r-.027,split+.031,yy-.052,d+.024,serial*5+7)
		if j>0: _box(u-.022,u+.022,y+.02,yy-.035,d,d+.07,paint)
		if j==0:
			_box(r-.043,r-.014,y+.40,y+.51,d+.07,d+.094,DARK,-1)
			_box(r-.035,r+.063,y+.47,y+.49,d+.094,d+.113,FRAME,-1)
	_box(x-.10,xx+.10,y-.09,y+.009,d,.14,Color("#f6e7c9"),STONE)
	_box(x-.10,xx+.10,y-.036,y+.009,.14,.158,IVORY)
	var reach:=.46 if fin else .24
	_box(x-.115,xx+.115,yy,yy+.094,-.02,reach,IVORY)
	_front(x-.115,xx+.115,yy+.013,yy+.075,reach+.002,_ink)
	if fin:
		_box(x-.097,x+.01,y-.028,yy,-.04,.26,IVORY)
		_box(xx-.01,xx+.097,y-.028,yy,-.04,.26,IVORY)
	# Sparse exterior roller shades break long runs of glazing.
	if serial%9==0:
		var drop:=.34+.14*(serial%4)
		_box(x+.02,xx-.02,yy-drop,yy,d+.12,d+.157,Color("9eacaa"))
		for j in int(drop/.061):
			_front(x+.02,xx-.02,yy-drop+.061*j,yy-drop+.061*j+.012,d+.159,STEEL)
		_box(x,xx,yy-drop-.032,yy-drop,d+.106,d+.169,STEEL)

func _text(s:String,x:float,y:float,d:float,world_size:float,colour:Color) -> void:
	var label:=Label3D.new()
	label.text=s
	label.font_size=76
	label.pixel_size=world_size/76.0
	label.outline_size=0
	label.modulate=colour
	label.shaded=false
	label.double_sided=false
	label.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	label.visibility_range_end=54
	label.visibility_range_end_margin=6
	label.transform=Transform3D(Basis(-_along,UP,_out),_p(x,y,d))
	add_child(label)

func _entrance(x:float,xx:float,y:float,yy:float,d:float,serial:int) -> void:
	var m:=(x+xx)*.5
	var timber:=Color("ffe7bc")
	var silver:=Color("d5d2bc")
	var transom:=minf(yy-.12,2.36)
	for j in 2:
		var l:=x+.032 if j==0 else m+.009
		var r:=m-.009 if j==0 else xx-.032
		_box(l,r,y+.014,transom,d+.012,d+.10,timber,WOOD)
		_box(l+.068,r-.068,y+.53,transom-.105,d+.102,d+.116,Color("#191d20"))
		_pane(l+.087,r-.087,y+.55,transom-.128,d+.118,serial*3)
		_front(l+.09,r-.09,1.392,1.426,d+.119,Color("779799"))
		_front(l+.09,r-.09,1.375,1.384,d+.119,Color("91afaa"))
		_box(l+.087,r-.087,y+.11,y+.437,d+.101,d+.124,Color("d59e6b"),WOOD)
		_box(l+.017,r-.017,y+.022,y+.087,d+.101,d+.127,silver,STEELWORK)
		var cx:=m+(.145 if j==0 else -.145)
		for sy:float in [.84,1.3]:
			_box(cx-.018,cx+.018,sy,sy+.026,d+.117,d+.223,silver,STEELWORK)
		_box(cx-.017,cx+.017,.835,1.332,d+.205,d+.239,silver,STEELWORK)
		if yy-transom>.19: _pane(l+.035,r-.035,transom+.045,yy-.043,d+.05,serial+j)
	for col: float in [x-.127,xx+.127]:
		_box(col-.127,col+.127,0,yy+.04,-.025,.186,_ink)
		_box(col-.073,col+.073,.14,yy-.034,.185,.202,_ink.lightened(.16))
		_box(col-.151,col+.151,.058,.39,-.05,.23,WARM,STONE)
	_box(x-.275,xx+.275,yy,yy+.09,-.014,.2,_ink)
	# Stone threshold, ribbed welcome mat and two low steps.
	_box(x-.57,xx+.57,-.005,.133,-.34,1.87,IVORY,SLAB)
	_box(x-.63,xx+.63,.002,.079,1.87,2.24,WARM,SLAB)
	_box(x-.57,xx+.57,.10,.139,1.85,1.90,IVORY)
	_box(x-.63,xx+.63,.049,.081,2.22,2.26,IVORY)
	_box(x+.095,xx-.095,.134,.15,.073,.922,Color("494f48"))
	for j in 19:
		_box(x+.105,xx-.105,.15,.154,.097+.042*j,.112+.042*j,Color("282e2c"),-1)
	# Blue-edged canopy with stone pillars, slender handrails and a fascia sign.
	var top:=yy+.10
	_box(x-.62,xx+.62,top,top+.12,-.035,1.75,IVORY)
	_box(x-.665,xx+.665,top+.12,top+.18,-.035,1.78,_ink)
	_box(x-.61,xx+.61,top-.188,top+.113,1.72,1.785,Color("114165"))
	_box(x-.61,xx+.61,top-.204,top-.184,1.73,1.793,Color("ddbd7c"),STEELWORK)
	var headline:="BÂTIMENT  %02d" % _number
	if not _label.is_empty(): headline="%02d   /   %s" % [_number,_label.to_upper()]
	_text(headline,m,top-.034,1.795,minf(.185,4.11/float(headline.length())),Color("fff5dc"))
	for signum:float in [-1.,1.]:
		var cx:=m+signum*((xx-x)*.5+.39)
		_box(cx-.08,cx+.08,.133,top,1.35,1.51,Color.WHITE,STONE)
		_box(cx-.106,cx+.106,.133,.368,1.33,1.53,CAST,SLAB)
		_box(cx-.101,cx+.101,top-.115,top,1.33,1.53,_ink)
		_box(cx-.023,cx+.023,.99,1.034,.08,1.37,_ink)
		_box(cx-.015,cx+.015,.567,.601,.08,1.37,_ink)
		_box(cx-.019,cx+.019,.133,.99,.086,.127,_ink)
		_box(cx-.019,cx+.019,.133,.99,.72,.758,_ink)
		_box(cx-.08,cx+.08,.99,1.038,1.35,1.51,_ink)
	_box(m-.365,m+.365,top-.027,top,.44,.596,FRAME)
	_box(m-.33,m+.33,top-.033,top-.027,.458,.578,Color("ffecc0"))
	_box(x-.053,x+.007,1.31,1.515,.198,.236,DARK)
	_front(x-.046,x-.001,1.46,1.484,.238,Color("58cd93"))

# Wall mounted outdoor cooling unit. Grille and spun fan blades are
# drawn only in the nearby detail batch, with no separate scene nodes.
func _condenser(cx:float,y:float) -> void:
	var enamel:=Color("dcded3")
	_box(cx-.41,cx+.41,y,y+.51,.07,.373,enamel,-1)
	_box(cx-.418,cx+.418,y+.51,y+.538,.065,.38,Color("eee9dc"),-1)
	_box(cx+.15,cx+.17,y+.02,y+.51,.371,.379,Color("a9a99d"),-1)
	_box(cx+.202,cx+.335,y+.33,y+.397,.374,.38,_ink,-1)
	_box(cx+.212,cx+.305,y+.289,y+.303,.374,.381,STEEL,-1)
	for dx:float in [-.295,.295]:
		_box(cx+dx-.023,cx+dx+.023,y-.042,y,.004,.39,STEEL,-1)
		_box(cx+dx-.023,cx+dx+.023,y-.238,y+.044,.002,.036,STEEL,-1)
	var m:=cx-.124
	var t:=y+.263
	for i in 20:
		var a:=TAU*i/20.0
		var b:=TAU*(i+1)/20.0
		var c:=DARK if i%5<3 else STEEL
		_detail.face(_p(m,t,.376),_p(m+.21*cos(a),t+.21*sin(a),.376),_p(m+.21*cos(b),t+.21*sin(b),.376),_p(m,t,.376),_out,c,.5)
		_detail.face(_p(m+.202*cos(a),t+.202*sin(a),.39),_p(m+.214*cos(a),t+.214*sin(a),.39),_p(m+.214*cos(b),t+.214*sin(b),.39),_p(m+.202*cos(b),t+.202*sin(b),.39),_out,CAST,.5)
	for i in range(-7,8):
		var z:=i*.026
		var radius:=sqrt(.202*.202-z*z)
		_detail.face(_p(m-radius,t+z,.386),_p(m+radius,t+z,.386),_p(m+radius,t+z+.006,.386),_p(m-radius,t+z+.006,.386),_out,enamel,.5)
	_box(cx+.418,cx+.547,y+.16,y+.198,.099,.142,CAST,-1)
	_box(cx+.513,cx+.546,y-.37,y+.161,.10,.135,CAST,-1)
	_box(cx+.507,cx+.552,y-.41,y-.37,.005,.142,CAST,-1)

func _skirt(x:float,xx:float) -> void:
	if xx-x<.015: return
	_box(x,xx,-.02,.51,-.008,.052,Color("e8d6bd"),STONE)
	_box(x,xx,.51,.554,-.009,.076,CAST)
	_box(x,xx,-.015,.054,.03,.265,Color("e9dcca"),SLAB)
	_box(x,xx,.038,.057,.265,.29,SAND)


func _pot(cx:float,depth:float,serial:int) -> void:
	# Turned terracotta lip, recessed soil and a rosette of curved agave leaves.
	var terracotta:=Color("be6944").lerp(Color("b97e5d"),(serial%4)*.24)
	var profile:=[Vector2(.211,.014),Vector2(.204,.052),Vector2(.239,.083),Vector2(.302,.42),Vector2(.282,.493),Vector2(.321,.50),Vector2(.321,.56),Vector2(.265,.56),Vector2(.258,.471),Vector2(.001,.47)]
	for i in 20:
		var a:=i*TAU/20.
		var b:=(i+1)*TAU/20.
		var front:=_along*cos((a+b)*.5)+_out*sin((a+b)*.5)
		for j in range(1,profile.size()):
			var p:Vector2=profile[j-1]
			var q:Vector2=profile[j]
			var col:=terracotta
			if j in [2,4,6]: col=terracotta.darkened(.11)
			if j==7: col=terracotta.lightened(.10)
			if j==9: col=Color("543e32")
			var normal:=(front*(q.y-p.y)-UP*(q.x-p.x)).normalized()
			_detail.face(_p(cx+p.x*cos(a),p.y,depth+p.x*sin(a)),_p(cx+p.x*cos(b),p.y,depth+p.x*sin(b)),_p(cx+q.x*cos(b),q.y,depth+q.x*sin(b)),_p(cx+q.x*cos(a),q.y,depth+q.x*sin(a)),normal,col,1.)
	for i in 25:
		var ang:=i*2.399963+serial*.713
		var dir:=_along*cos(ang)+_out*sin(ang)
		var side:=UP.cross(dir)
		var m:=_p(cx,.485,depth)+dir*(.018+i*.0045)
		var reach:=.085+.014*i
		var h:=.81-.023*i+.04*cos(ang*3)
		var col:=Color("678965").lerp(Color("8cad78"),.45+.45*sin(i*12.86))
		for segment in 4:
			var t:=segment*.25
			var u:=t+.25
			var wa:=.009+.062*sin(pow(t,1.4)*PI+.15)
			var wb:=.009+.062*sin(pow(u,1.4)*PI+.15)
			var pa:=m+dir*reach*t+UP*(h*t+.16*sin(PI*t))
			var pb:=m+dir*reach*u+UP*(h*u+.16*sin(PI*u))
			var normal:=side.cross(pb-pa).normalized()
			if normal.y<0: normal*=-1
			for signum:float in [-1.,1.]:
				var normal2:=(normal-signum*side*.34).normalized()
				var p1:=pa+side*signum*wa+UP*wa*.37
				var p2:=pb+side*signum*wb+UP*wb*.37
				_detail.face(pa,pb,p2,p1,normal2,col.lightened(.044 if signum<0 else .0),1.)
				_detail.face(pa,pb,p2,p1,-normal2,col.darkened(.16),1.)

func _sun_brise(u:float,v:float,y:float) -> void:
	# Horizontal sun louvres in two or three groups with cornice supports.
	var pieces:=ceili((v-u)/2.1)
	for i in pieces+1:
		var cx:=lerpf(u,v,i/float(pieces))
		_box(cx-.023,cx+.023,y-.045,y+.036,.018,.73,_ink)
	for i in 6:
		var d:=.084+i*.113
		_box(u-.064,v+.064,y+.032,y+.073,d,d+.08,Color("e8e1c6"))
	_box(u-.07,v+.07,y-.044,y+.061,.71,.774,_ink)

func _facade(w:float,height:float,levels:int,number:int,side:int) -> void:
	var roof:=height-.58
	var storey:=roof/float(levels)
	var glazed:=number in [4,9,18]
	var fins:=_out.z>.4 or _out.x<-.6 or glazed
	var entry:=-1.
	var skirt:=0.
	var entrance_serial:=0
	for k in levels:
		var base:=storey*k
		var top:=base+storey
		var sill:=base+minf(storey*.30,1.05)
		var head:=minf(top-.38,sill+(2.7 if glazed or levels==1 else 1.93))
		var left:=0.
		var slots:Array=_slots.get(Vector3i(number,k,side),[])
		for j in slots.size():
			var opening:Vector3=slots[j]
			var door:=opening.z>.5
			var x:=opening.x
			var xx:=opening.y
			var y:=.133 if door else sill
			var yy:=minf(2.83,top-.43) if door else head
			var serial:=number*17+side*13+k*31+j*3
			_front(left,x,base,top,0,_plaster,STUCCO)
			_front(x,xx,base,y,0,_plaster,STUCCO)
			_front(x,xx,yy,top,0,_plaster,STUCCO)
			_window(x,xx,y,yy,serial,door,fins)
			if door:
				entry=(x+xx)*.5
				entrance_serial=serial
				_skirt(skirt,x)
				skirt=xx
			elif x-left>1.5 and (j==0 or slots[j-1].z<.5) and serial%4==1:
				_condenser((left+x)*.5,minf(top-.78,base+2.12))
			left=xx
		_front(left,w,base,top,0,_plaster,STUCCO)
		if k>0:
			_box(-.05,w+.05,base-.102,base+.032,-.006,.099,IVORY)
			_front(0,w,base-.097,base-.06,.101,_ink)
		if k==1 and entry>4.1 and w-entry>4.1 and w>=22.0:
			var u:=entry-3.78
			var v:=entry+3.78
			_box(u,v,base-.07,base+.086,.01,.955,IVORY)
			_box(u,v,base+.92,base+.98,.875,.936,_ink)
			_box(u,v,base+.28,base+.316,.899,.922,_ink)
			for i in 35:
				var mid:=lerpf(u,v,i/34.)
				_box(mid-.015,mid+.015,base+.085,base+.92,.9,.931,_ink)
			for mid:float in [u,v]:
				_box(mid-.02,mid+.02,base+.92,base+.98,0,.925,_ink)
				_box(mid-.016,mid+.016,base+.07,base+.92,.45,.48,_ink)
	_skirt(skirt,w)
	if entry>2.74 and w-entry>2.74:
		if number%3!=2 or number==8: _pot(entry-1.976,.72,entrance_serial)
		if number%3!=1: _pot(entry+1.976,.72,entrance_serial+8)
	if number in [1,4,9,16,18] and w>4.6 and (fins or entry>0):
		_sun_brise(.22,w-.22,roof-.275)
	# External drain with collars and an offset shoe landing in the splash strip.
	if w>6 and side%2==0:
		_box(.275,.365,.18,roof+.124,.068,.16,Color("b5b9aa"))
		for i in ceili(roof/1.65):
			_box(.26,.38,.39+1.65*i,.446+1.65*i,.01,.17,STEEL,-1)
		_box(.267,.373,.106,.22,.066,.269,Color("adad9c"))
		_box(.279,.361,.121,.203,.268,.272,DARK,-1)
	_box(-.08,w+.08,roof-.085,roof+.052,-.01,.16,IVORY)
	_box(-.085,w+.085,roof+.052,height-.082,-.21,.02,WARM)
	_box(-.112,w+.112,height-.082,height,-.25,.075,IVORY)
	if number in [8,9,11,13] and w>=4.3:
		_front(.04,.19,.559,roof-.115,.018,_ink)
		_front(.199,.222,.559,roof-.115,.018,AQUA)
		_front(w-.196,w-.044,.559,roof-.115,.018,_ink)
		_front(w-.234,w-.207,.559,roof-.115,.018,AQUA)
	if number%4!=2 or entry>=0: _frieze(w,roof+.14)
	else: _front(0,w,roof+.15,roof+.23,.034,_ink)

func _frieze(width: float,y: float) -> void:
	_box(-.045,width+.045,y,y+.17,-.025,.060,_ink)
	_front(0,width,y+.012,y+.046,.067,AQUA)
	var count := maxi(1,roundi(width/.68))
	for k in range(count):
		var x := (k+.5) * width/count
		var z := .070
		_batches[TRIM].face(_p(x-.074,y+.102,z),_p(x,y+.157,z),_p(x+.074,y+.102,z),_p(x,y+.052,z),_out,IVORY,.5)

func _roof_detail(point: Vector2,angle: Vector3,deck: float,number: int,ring: PackedVector2Array) -> void:
	_origin = Vector3(point.x,deck,point.y)
	_along = angle
	_out = UP.cross(angle)
	var clearance := 100000.0
	for i in ring.size():
		clearance = minf(clearance,point.distance_to(Geometry2D.get_closest_point_to_segment(point,ring[i],ring[(i+1)%ring.size()])))
	if clearance < 2.1:
		return
	if number == 4:
		for stage in range(3):
			var rim := PackedVector2Array()
			var r := minf(clearance*.72,8.2)-float(stage)*.67
			var y := deck+.155*(stage+1)
			for i in 8:
				var theta := (i+.5)*PI*.25
				rim.append(point+Vector2(cos(theta),sin(theta))*r)
			_batches[TRIM].cap(rim,y,IVORY if stage < 2 else STEEL,1.0)
			for i in 8:
				var p := rim[i]
				var q := rim[(i+1)%8]
				var a := Vector3(p.x,y,p.y)
				var b := Vector3(q.x,y,q.y)
				_batches[TRIM].face(a,b,b-UP*.156,a-UP*.156,UP.cross((b-a).normalized()),_ink,.5)
		return
	if number in [9,15,16,18,1,3]:
		var half := clampf(clearance*.63,1.5,5.6)
		_box(-half,half,0,.22,-1.12,1.12,CAST)
		_box(-half-.05,half+.05,.22,.26,-1.16,1.16,IVORY)
		_box(-half+.05,half-.05,.26,.34,-1.035,1.035,STEEL)
		var strips := maxi(2,roundi(2.0*half/1.2))
		for j in range(strips+1):
			var sx := lerpf(-half+.06,half-.06,float(j)/strips)
			_box(sx-.038,sx+.038,.30,.405,-1.07,1.07,FRAME)
		_box(-half,half,.34,.416,-.042,.042,IVORY)
	else:
		for j in range(1+number%3):
			var x := (j-number%3*.5)*1.32
			_box(x-.55,x+.55,0,.09,-.53,.53,CAST)
			_box(x-.50,x+.50,.09,.48,-.45,.45,WARM)
			_box(x-.46,x+.46,.48,.50,-.39,.39,STEEL)
			for i in range(5):
				var u := x-.36+i*.18
				_box(u-.018,u+.018,.50,.518,-.39,.39,CAST)

func _building(item: Dictionary) -> void:
	var ring := PackedVector2Array()
	for v in item["polygon"]:
		ring.append(Vector2(float(v[0]),float(v[1])))
	var h := float(item["height"])
	var n := int(item["id"])
	var levels := int(item["levels"])
	var center := Vector2(float(item["center"][0]),float(item["center"][1]))
	_number=n
	_label=str(item.get("label",""))
	_ink = BLUES[n%4]
	_plaster = PLASTERS[n%4]
	_batches[ROOF].cap(ring,h-.58,Color("#fff9ec") if n % 2 == 0 else Color("#f5f0e6"),.185)
	var longest := 0.0
	
	var axis := Vector3.RIGHT
	for i in ring.size():
		var delta := ring[(i+1)%ring.size()] - ring[i]
		if delta.length() > longest:
			longest = delta.length()
			axis = Vector3(delta.x,0,delta.y).normalized()
	_roof_detail(center,axis,h-.58,n,ring)
	for i in ring.size():
		var start := ring[i]
		var delta := ring[(i+1)%ring.size()] - start
		_origin = Vector3(start.x,0,start.y)
		_along = Vector3(delta.x,0,delta.y).normalized()
		_out = UP.cross(_along)
		_facade(delta.length(),h,levels,n,i)

