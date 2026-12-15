extends CanvasLayer

var w
var live := false
var point:=Vector2.ZERO
var heading:=0.0
var tilt:=0.0
var old_heat:=false
var phase:=0.0
var inertia:=Vector2.ZERO
var borders:PackedVector2Array
var blocks: Array=[]
var boxes: Array=[]
var doors: Array=[]
var close_id:=""
var head:Panel
var foot:Panel
var cross:Panel
var zone:Label
var info:Label
var signal_label:Label
var nav:Label
var tip:Label
var place:=0
var spots = [
	[-34.01,26.43,-42.41,21.28,"Bâtiment 15"],
	[-24.0,-26.0,-49.0,-15.0,"Bibliothèque"],
	[-81.82,8.73,-90.21,3.57,"Département de physique"],
	[-8.0,41.0,-48.0,22.0,"Cour centrale"],
	[-78.0,-34.0,-63.0,-58.0,"Parvis ouest"],
	[35.0,75.0,42.0,81.0,"Amphithéâtres"]]

func poly(a:Array)->PackedVector2Array:
	var p:=PackedVector2Array()
	for v in a: p.append(Vector2(v[0],v[1]))
	return p

func build(host):
	w=host
	borders=poly(w.campus.boundary)
	for b in w.campus.buildings:
		var p=poly(b.polygon)
		var rect:=Rect2(p[0],Vector2.ZERO)
		for v in p: rect=rect.expand(v)
		boxes.append(rect.grow(.65))
		blocks.append(p)
	var floors=JSON.parse_string(FileAccess.get_file_as_string("res://data/floors.json"))
	for f in floors:
		if int(f.level)!=0: continue
		for wall in f.walls:
			if wall[4]=="entrance":
				doors.append([Vector2(wall[0]+wall[2],wall[1]+wall[3])*.5, f.building])
	var ui=w.hud
	head=ui.box(self,26,24,347,101,"0d2534ee",14,true)
	ui.label(head,"FSB    /    ZARZOUNA     •     ÉTUDE 3D",19,11,309,21,13,ui.MINT,true)
	zone=ui.label(head,"",18,31,314,35,21,ui.PALE,true)
	signal_label=ui.label(head,"",19,66,313,23,14,"c4d9e3")
	foot=ui.box(self,0,0,916,56,"0d2534ee",14,true)
	nav=ui.label(foot,"",14,5,742,23,15,ui.PALE,true)
	tip=ui.label(foot,"",14,28,756,23,14,"c4d9e3")
	ui.button(foot,"Carte   G",786,9,119,38,stop,15)
	cross=ui.box(self,0,0,6,6,"ffffffed",3,true)
	cross.mouse_filter=Control.MOUSE_FILTER_IGNORE
	info=ui.label(self,"",0,0,330,33,15,ui.INK,true,true)
	info.add_theme_stylebox_override("normal",ui.style(ui.GOLD,9,true))
	layout()
	hide()

func layout():
	var s:=get_viewport().get_visible_rect().size
	foot.position=Vector2((s.x-foot.size.x)*.5,s.y-78)
	cross.position=s*.5-Vector2(3,3)
	info.position=Vector2(s.x*.5-165,s.y*.5+21)

func allowed(q:Vector2)->bool:
	if not Geometry2D.is_point_in_polygon(q,borders): return false
	for j in blocks.size():
		if not boxes[j].has_point(q): continue
		var p:PackedVector2Array=blocks[j]
		if Geometry2D.is_point_in_polygon(q,p): return false
		for i in p.size():
			if q.distance_squared_to(Geometry2D.get_closest_point_to_segment(q,p[i-1],p[i]))<.40: return false
	for item in w.solids.get_node("Furniture")._occupied:
		if q.distance_squared_to(Vector2(item.x,item.y))<item.z*item.z: return false
	for t in w.campus.trees:
		if q.distance_squared_to(Vector2(t.x,t.z))<.19: return false
	return true

func jump(i:int):
	w.field.reset_motion()
	place=posmod(i,spots.size())
	var a=spots[place]
	var q:=Vector2(a[0],a[1])
	point=q
	if not allowed(q):
		for k in range(1,120):
			point=q+Vector2.from_angle(2.4*k)*(.24*k)
			if allowed(point): break
	inertia=Vector2.ZERO
	heading=-atan2(a[2]-point.x,point.y-a[3])
	tilt=.085
	phase=0
	update_camera()

func start(i:=0):
	if w.inside: return
	w.links.off()
	w.tour=false
	old_heat=w.radio.overlay.visible
	w.radio.overlay.hide()
	w.hud.hide()
	w.camera.projection=Camera3D.PROJECTION_PERSPECTIVE
	w.camera.near=.055
	w.camera.far=1250
	w.camera.fov=64
	w.sun.directional_shadow_max_distance=156
	w.skyenv.fog_depth_begin=50
	w.skyenv.fog_depth_end=570
	live=true
	show()
	layout()
	jump(i)

func stop():
	if not live: return
	live=false
	w.field.cinema.reset()
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	w.sun.directional_shadow_max_distance=870
	w.skyenv.fog_depth_begin=640
	w.skyenv.fog_depth_end=1380
	w.camera.fov=37
	w.radio.overlay.visible=old_heat
	hide()
	w.hud.show()
	w.home()

func update_camera():
	var sway:=sin(phase)*minf(1,inertia.length()*.5)*.024
	w.camera.position=Vector3(point.x,1.69+sway,point.y)
	w.camera.rotation=Vector3(tilt,heading,0)
	var d:=INF
	var id:=""
	for e in doors:
		var dist:=point.distance_to(e[0])
		if dist<d:
			id=e[1]
			d=dist
	close_id=id
	var b=w.campus.buildings[int(id)-1] if id!="" else null
	var name_here:String=spots[place][4]
	if point.distance_to(Vector2(spots[place][0],spots[place][1]))>9.0 and b!=null:
		name_here="Bâtiment "+id+("  /  "+str(b.label).left(15) if b.label!="" else "")
	zone.text=name_here
	var v:String=w.radio.probe(point.x,point.y)
	signal_label.text=("B" if w.radio.scenario==1 else "A")+("   /   5 GHz" if w.radio.ghz5 else "   /   2,4 GHz")+"   ·   "+(v if v!="" else "Hors grille")+"   (estim.)"
	info.visible=d<4
	info.text="E    /    Entrer dans le bâtiment "+id
	var grab:=Input.mouse_mode==Input.MOUSE_MODE_CAPTURED
	nav.text=("Souris   regarder    •    Échap   libérer" if grab else "Clic   regarder    •    Flèches   orienter")+"    /    ZQSD ou WASD   marcher    /    Maj   courir"
	tip.text="1–6   lieux     ·     E   intérieur "+id+"     ·     L   jour / soir     ·     F   bande     ·     C   câbles     ·     F11"

func tick(dt:float):
	var a:=Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_Q)
	var z:=Input.is_key_pressed(KEY_Z) or Input.is_key_pressed(KEY_W)
	var axis:=Vector2(float(Input.is_key_pressed(KEY_D))-float(a),float(Input.is_key_pressed(KEY_S))-float(z))
	heading+=(float(Input.is_key_pressed(KEY_LEFT))-float(Input.is_key_pressed(KEY_RIGHT)))*dt*1.85
	tilt=clampf(tilt+(float(Input.is_key_pressed(KEY_UP))-float(Input.is_key_pressed(KEY_DOWN)))*dt,-1.37,1.4)
	var target:=axis.normalized().rotated(-heading)*(5.45 if Input.is_key_pressed(KEY_SHIFT) else 1.85)
	if w.field.story.still():target=Vector2.ZERO
	inertia=inertia.move_toward(target,dt*((3.6 if w.field.lift>.05 else 12.5) if not target.is_zero_approx() else 16.))
	var off:=inertia*minf(dt,.06)
	if off.length_squared()>.000001:
		var origin:=point
		var steps:=maxi(1,ceili(off.length()/.081))
		off/=steps
		for i in steps:
			if can_move(point+off):point+=off
			elif can_move(point+Vector2(off.x,0)):point.x+=off.x
			elif can_move(point+Vector2(0,off.y)):point.y+=off.y
		phase+=point.distance_to(origin)*4.7
	update_camera()

func can_move(q:Vector2)->bool:
	return allowed(q) and not w.field.hits_person(q)

func handle(e:InputEvent):
	if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	if e is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
		heading-=e.screen_relative.x*.0021
		tilt=clampf(tilt-e.screen_relative.y*.0021,-1.37,1.4)
	if not (e is InputEventKey and e.pressed and not e.echo): return
	if e.keycode>=KEY_1 and e.keycode<=KEY_6: jump(e.keycode-KEY_1)
	match e.keycode:
		KEY_ESCAPE:
			if Input.mouse_mode==Input.MOUSE_MODE_CAPTURED: Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
			else: stop()
		KEY_G,KEY_R: stop()
		KEY_L: w.dusk(not w.evening)
		KEY_F: w.hud.toggle_band()
		KEY_F11: w.hud.full_screen()
		KEY_C:
			stop()
			w.links.toggle()
		KEY_E,KEY_I:
			var id:=close_id
			stop()
			w.explorer.enter(id if id!="" else "15",0)
			if e.keycode==KEY_E: w.explorer.toggle_walk()

