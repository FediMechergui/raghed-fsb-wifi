extends CanvasLayer

const GOLD = "ffdc89"
const TEAL = "67e4c8"
const DIM = "b5cbd5"
const PALE = "f3f8f9"
var host
var ui
var fl:Dictionary
var storeys:Array
var ref:Dictionary
var room_list := {}
var lookup:Dictionary
var shell:Node3D
var room_scene:Node3D
var screen:Panel
var title:Label
var detail:Label
var flbtn:Array
var counts:Label
var totals:Label
var selection:Label
var note:Label
var location:Label
var sub:Label
var signal_btn:Button
var door_btn:Button
var band_btn:Button
var room_btn:Button
var search:LineEdit
var jump:Button
var legend:Panel
var tools:Panel
var help:Panel
var tip:Label
var tags:Array
var markers:Array=[]
var multi:Button
var rf_caption:Label
var showing:=true
var heat:=false
var current_code:=""
var active_room:Dictionary
var rf:=preload("res://src/indoor_signal.gd").new()


var walking:=false
var walker
var _walk_panel:Panel
var _walk_title:Label
var _walk_info:Label
var _walk_exit:Button
var _walk_tip:Panel
var _walk_keys:Label
var _old_fov:=37.
var _old_far:=650.
var _old_near:=.12
var _meter_elapsed:=0.

func _walk_interface() -> void:
	var go:Button=ui.button(tools,"G    Visiter",418,8,104,36,toggle_walk,15,"Marcher à hauteur des yeux")
	ui.color_button(go,true)
	_walk_panel=ui.box(self,20,20,356,84,"102432f0",12,true)
	_walk_title=ui.label(_walk_panel,"",15,8,327,25,17,PALE,true)
	_walk_info=ui.label(_walk_panel,"",15,34,327,21,14,TEAL,true)
	ui.label(_walk_panel,"Aménagement intérieur hypothétique",15,55,327,21,13,GOLD)
	_walk_exit=ui.button(self,"G    Vue en coupe",0,20,173,40,toggle_walk)
	ui.color_button(_walk_exit,true)
	_walk_tip=ui.box(self,0,0,839,53,"102432ed",10,true)
	_walk_keys=ui.label(_walk_tip,"",9,0,821,53,14,PALE,false,true)
	get_window().focus_exited.connect(_release_mouse)
	_walk_show(false)

func _release_mouse() -> void:
	if walking: Input.mouse_mode=Input.MOUSE_MODE_VISIBLE

func _walk_show(yes:bool) -> void:
	_walk_panel.visible=yes
	_walk_exit.visible=yes
	_walk_tip.visible=yes
	screen.visible=not yes
	help.visible=not yes
	tools.visible=not yes
	if yes:
		rf.hide()
		legend.hide()
		for mark in markers:mark.hide()
		for tag in tags:tag.hide()

func toggle_walk() -> void:
	if walking:
		stop_walk()
		return
	if not host.inside or not shell:return
	search.release_focus()
	_old_fov=host.camera.fov
	_old_far=host.camera.far
	_old_near=host.camera.near
	walking=true
	shell.hide()
	walker=preload("res://src/indoor_walk.gd").new()
	room_scene.add_child(walker)
	host.field.reset_motion()
	walker.driver=host.field
	walker.begin(fl,current_code,host.camera,rf.opened)
	_walk_show(true)
	_update_walk()

func stop_walk() -> void:
	if not walking:return
	_release_mouse()
	walking=false
	host.field.cinema.reset()
	room_scene.remove_child(walker)
	walker.queue_free()
	walker=null
	shell.show()
	host.camera.fov=_old_fov
	host.camera.far=_old_far
	host.camera.near=_old_near
	if shell.has_method("set_doors"):shell.set_doors(rf.opened)
	_walk_show(false)
	fit(false)
	refresh(true)

func _update_walk() -> void:
	_meter_elapsed=0.
	var level_name:String=["RDC","R+1","R+2"][int(fl.level)]
	var place:String=walker.current_room()
	_walk_title.text="%s   /   %s   /   %s" % [title.text,level_name,place]
	var db:=rf.sample(walker.pos)
	var band:="5 GHz" if rf.band else "2,4 GHz"
	_walk_info.text="%s   ·   %d dBm estimés   ·   %s" % [band,db,"Portes ouvertes" if rf.opened else "Portes fermées"]
	var camera_help:="Tab  libérer la souris" if Input.mouse_mode==Input.MOUSE_MODE_CAPTURED else "Clic  regarder autour"
	_walk_keys.text="ZQSD / WASD  marcher     Maj  accélérer     %s     P  portes     F  bande     Échap  coupe" % camera_help

func _walk_input(event:InputEvent) -> bool:
	if event is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
		walker.look(event.screen_relative)
	elif event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
		_update_walk()
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ESCAPE,KEY_G: stop_walk()
			KEY_TAB: _release_mouse()
			KEY_I: leave()
			KEY_P:
				rf.opened=not rf.opened
				walker.set_doors(rf.opened)
			KEY_F: rf.band=not rf.band
			KEY_F11: ui.full_screen()
			KEY_PAGEUP,KEY_PAGEDOWN:
				var next:=int(fl.level)+(1 if event.keycode==KEY_PAGEUP else -1)
				if next>=0 and next<3 and not flbtn[next].disabled:
					stop_walk()
					change_level(next)
					toggle_walk()
		if walking:_update_walk()
	return true

func build(w) -> void:
	host=w
	ui=w.hud
	storeys=JSON.parse_string(FileAccess.get_file_as_string("res://data/floors.json"))
	ref=JSON.parse_string(FileAccess.get_file_as_string("res://data/phy.json"))
	lookup=JSON.parse_string(FileAccess.get_file_as_string("res://data/codes.json"))
	for f in storeys:
		for rm in f.rooms:
			if lookup.has(rm.code):
				room_list[key(rm.code)]=[f.building,int(f.level),rm.code]
	room_list["PHY08"]=["PHY",0,"PHY 08"]
	room_scene=Node3D.new()
	host.add_child(room_scene)
	room_scene.add_child(rf)
	var desk:=MeshInstance3D.new()
	var plane:=PlaneMesh.new()
	plane.size=Vector2(2400,2400)
	desk.mesh=plane
	var m:=StandardMaterial3D.new()
	m.albedo_color=Color("a0b8c3")
	desk.material_override=m
	desk.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	desk.position.y=-.29
	room_scene.add_child(desk)
	room_scene.hide()
	for i in 5:
		var mark:Label=ui.label(self,"AP"+str(i+1),0,0,42,23,13,"102635",true,true)
		mark.add_theme_stylebox_override("normal",ui.style(TEAL,7,true))
		markers.append(mark)
	screen=ui.box(self,24,20,300,826,"102432fb",16,true)
	ui.button(screen,"‹     Retour au campus",20,18,260,35,leave)
	ui.label(screen,"INTÉRIEURS    /    HYPOTHÈSE",20,65,265,25,14,GOLD,true)
	title=ui.label(screen,"",20,93,260,36,25,PALE,true)
	detail=ui.label(screen,"",20,133,260,25,15,DIM)
	ui.button(screen,"‹",20,168,48,34,change_building.bind(-1),24)
	ui.button(screen,"Bâtiment suivant   ›",76,168,204,34,change_building.bind(1))
	for i in 3:
		flbtn.append(ui.button(screen,["RDC","Étage 1","Étage 2"][i],20+89*i,215,82,34,change_level.bind(i)))
	counts=ui.label(screen,"",20,261,270,23,15,PALE,true)
	totals=ui.label(screen,"",20,285,270,21,14,DIM)
	ui.box(screen,20,319,260,1,"36505e",0)
	ui.label(screen,"RECHERCHE DANS LE CAMPUS",20,331,260,24,13,DIM,true)
	search=LineEdit.new()
	screen.add_child(search)
	search.placeholder_text="E012, PH08, 201, A…"
	search.add_theme_font_override("font",ui.normal)
	search.add_theme_font_size_override("font_size",16)
	search.add_theme_color_override("font_color",Color(PALE))
	search.add_theme_color_override("font_placeholder_color",Color(DIM))
	var base:StyleBoxFlat=ui.style("254152",6)
	base.content_margin_left=9
	search.add_theme_stylebox_override("normal",base)
	search.position=Vector2(20,363)
	search.size=Vector2(189,36)
	search.text_submitted.connect(find_room)
	jump=ui.button(screen,"Voir",216,363,64,36,submit)
	ui.color_button(jump,true)
	selection=ui.label(screen,"",20,410,260,24,15,TEAL,true)
	note=ui.label(screen,"",20,438,257,59,14,DIM)
	note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	note.vertical_alignment=VERTICAL_ALIGNMENT_TOP
	var refbtn:Button=ui.button(screen,"Étude de la salle PHY 08",20,505,260,32,enter.bind("PHY",0,"PHY 08"),14)
	ui.color_button(refbtn,true,"294251",GOLD)
	ui.box(screen,20,552,260,1,"36505e",0)
	rf_caption=ui.label(screen,"ESSAI RADIO",20,566,260,21,13,DIM,true)
	signal_btn=ui.button(screen,"",20,599,162,35,toggle_signal)
	band_btn=ui.button(screen,"",190,599,90,35,band_change)
	door_btn=ui.button(screen,"",20,643,158,35,door_change)
	multi=ui.button(screen,"3 AP",186,643,94,35,toggle_many,15,"Comparer un point central à trois points répartis")
	location=ui.label(screen,"",20,692,265,24,16,PALE,true)
	sub=ui.label(screen,"",20,718,265,23,14,DIM)
	var extra:Label=ui.label(screen,"Implantation et ouvertures\nà vérifier sur place.",20,752,260,59,15,GOLD)
	extra.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	extra.size=Vector2(260,59)
	tools=ui.box(self,0,24,530,52,"102432f8",12,true)
	ui.button(tools,"Coupe 3D",8,8,100,36,fit.bind(false))
	ui.button(tools,"Plan",115,8,70,36,fit.bind(true))
	room_btn=ui.button(tools,"Noms",192,8,87,36,toggle_names)
	ui.button(tools,"Plein écran",286,8,124,36,ui.full_screen)
	help=ui.box(self,0,0,790,48,"102432f8",10,true)
	tip=ui.label(help,"",0,0,790,48,15,PALE,false,true)
	legend=ui.box(self,0,0,434,61,"102432f8",10,true)
	for i in 5:
		ui.box(legend,14+i*82,14,78,7,host.radio.COLORS[i],2)
		ui.label(legend,["< −80","−80 à −74","−73 à −68","−67 à −56","≥ −55"][i],14+i*82,24,78,26,13,PALE,false,true)
	_walk_interface()
	layout()
	hide()

func layout() -> void:
	var win:=get_viewport().get_visible_rect().size
	tools.position.x=win.x-554
	_walk_exit.position.x=win.x-195
	_walk_tip.position=Vector2((win.x-_walk_tip.size.x)*.5,win.y-74)
	help.position=win-Vector2(814,73)
	legend.position=win-Vector2(458,145)

func key(s:String) -> String:
	return s.to_upper().replace(" ","").replace("É","E").replace("-","").strip_edges()

func typing() -> bool: return search.has_focus()

func pick(q:Vector3) -> bool:
	for item in storeys:
		if item.level!=0: continue
		var ring:=PackedVector2Array()
		for pt in item.outline: ring.append(Vector2(pt[0],pt[1]))
		if Geometry2D.is_point_in_polygon(Vector2(q.x,q.z),ring):
			enter(item.building,0)
			return true
	return false

func leave() -> void:
	if walking:stop_walk()
	search.release_focus()
	room_scene.hide()
	hide()
	host.inside=false
	host.solids.show()
	host.radio.show()
	host.hud.show()
	host.home()

func change_building(v:int) -> void:
	var i:=int(fl.building) if fl.building!="PHY" else 0
	enter("%02d"%(posmod(i-1+v,21)+1),0)

func change_level(i:int) -> void:
	enter(fl.building,i)

func submit() -> void: find_room(search.text)

func find_room(text:String) -> void:
	search.release_focus()
	var q:=key(text)
	if q.begins_with("AMPHI"): q=q.trim_prefix("AMPHI")
	if q.begins_with("BAT"): q="B"+q.trim_prefix("BAT")
	if q.begins_with("B") and q.substr(1).is_valid_int() and int(q.substr(1)) in range(1,22):
		enter("%02d"%int(q.substr(1)),0)
		return
	if room_list.has(q):
		var dest:Array=room_list[q]
		enter(dest[0],dest[1],dest[2])
		return
	selection.text="Code introuvable"
	note.text="Essayez E012, Géo 101, PH08 ou B15 pour le bâtiment 15."

func enter(number:String,level:int,code:="") -> void:
	var chosen:Dictionary={}
	var levels:=0
	if number=="PHY": chosen=ref
	else:
		for item in storeys:
			if item.building==number:
				levels+=1
				if int(item.level)==level: chosen=item
	if chosen.is_empty(): return
	if walking:stop_walk()
	fl=chosen
	current_code=code
	host.links.off()
	host.inside=true
	host.tour=false
	host.station=-1
	host.solids.hide()
	host.radio.hide()
	host.hud.hide()
	room_scene.show()
	show()
	search.release_focus()
	if shell:
		room_scene.remove_child(shell)
		shell.queue_free()
	shell=load("res://src/interior.gd").new()
	room_scene.add_child(shell)
	shell.build(fl)
	if shell.has_method("set_doors"): shell.set_doors(rf.opened)
	rf.setup(fl)
	var record=host.network.profiles.get("IN-"+fl.building+"-"+str(int(fl.level)))
	if record!=null:
		rf.origin=Vector2(record.pt[0],record.pt[2])
		rf.sources[0]=rf.origin
	rf.band=host.radio.ghz5
	for tag in tags: tag.queue_free()
	tags.clear()
	active_room={}
	var nb:=0
	var doors:=0
	var windows:=0
	for ed in fl.walls:
		if ed[4] in ["door","entrance"]: doors+=1
		if ed[4]=="window": windows+=1
	for rm in fl.rooms:
		if rm.kind not in ["hall","stairs"]: nb+=1
		var hit:bool=rm.code==code and code!=""
		if hit: active_room=rm
		var bg:=GOLD if hit else ("315763ee" if rm.kind in ["hall","stairs"] else "122f41ef")
		var t:String=rm.code
		if t.length()>15: t=t.left(14)+"…"
		var sz:=13 if t.length()>7 else 14
		var dim:Vector2=ui.bold.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,sz)
		var tag:Label=ui.label(self,t,0,0,dim.x+13,24,sz,"102635" if hit else PALE,true,true)
		tag.add_theme_stylebox_override("normal",ui.style(bg,5,true))
		move_child(tag,0)
		tags.append(tag)
	title.text="Salle PHY 08" if number=="PHY" else "Bâtiment "+number
	if number=="PHY":
		detail.text="Cas isolé   ·   44,56 m²"
	else:
		var meta:Dictionary=host.campus.buildings[int(number)-1]
		detail.text=meta.label+"   ?" if meta.label else "Usage du bâtiment à confirmer"
	for i in 3:
		flbtn[i].disabled=i>=levels
		flbtn[i].modulate=Color(1,1,1,.33 if i>=levels else 1.0)
		ui.color_button(flbtn[i],i==level and levels>0)
	counts.text="%d locaux    ·    %d portes" % [nb,doors] if number!="PHY" else "5 fenêtres côté sud-est"
	totals.text="%d fenêtres    ·    %.1f m par niveau" % [windows,fl.height] if number!="PHY" else "Porte en bois bleu   ·   couloir"
	if number=="PHY":
		selection.text="Étude thermique 2021–2022"
		note.text="Surface et cinq baies documentées. Lien avec PH08 à confirmer."
	elif code!="":
		selection.text="Code publié   /   "+code
		note.text="Vu dans "+str(lookup.get(code,{}).get("example","un emploi du temps"))+". La position et le niveau sont hypothétiques."
	else:
		selection.text="Repères proposés"
		note.text="Cherchez un code ou un bâtiment (B01 à B21). Noms indicatifs."
	fit(false)
	refresh(true)

func fit(top:bool) -> void:
	host.flat=top
	var longest:=0.0
	var axis:=Vector2.RIGHT
	for i in rf.poly.size():
		var seg:Vector2=rf.poly[i]-rf.poly[i-1]
		if seg.length()>longest:
			longest=seg.length()
			axis=seg.normalized()
	if axis.x<0: axis=-axis
	host.yaw=-axis.angle()+(.0 if top else .17)
	host.elevation=1.5706 if top else 1.05
	var angle:float=host.yaw
	var b:=Rect2(rf.poly[0].rotated(angle),Vector2.ZERO)
	for point in rf.poly: b=b.expand(point.rotated(angle))
	var centre:=b.get_center().rotated(-angle)
	host.focus=Vector3(centre.x,.25,centre.y)
	host.distance=maxf(12.0,maxf(b.size.x*1.5,b.size.y*2.15)+3.8)
	host.orient()

func reproject() -> void:
	if not host.inside or walking: return
	var occupied:Array[Rect2]=[]
	for j in markers.size():
		var mark:Label=markers[j]
		mark.visible=heat and j<rf.sources.size()
		if mark.visible:
			var spot:=rf.sources[j]
			ui.follow(mark,Vector3(spot.x,.35,spot.y))
			occupied.append(mark.get_rect())
	var priority: Array=[]
	for i in tags.size():
		var room_info:Dictionary=fl.rooms[i]
		if room_info.code==current_code: priority.push_front(i)
		elif room_info.kind!="hall": priority.append(i)
	for i in tags.size():
		if fl.rooms[i].kind=="hall": priority.append(i)
	for i in priority:
		var rm:Dictionary=fl.rooms[i]
		var tag:Label=tags[i]
		if not showing:
			tag.hide()
			continue
		var pos:=Vector3(rm.center[0],.9,rm.center[1])
		ui.follow(tag,pos)
		if not tag.visible: continue
		var rect:=tag.get_rect().grow(2)
		for other in occupied:
			if other.intersects(rect):
				tag.hide()
				break
		if tag.visible: occupied.append(rect)

func refresh(calc:=false) -> void:
	if heat and calc: rf.compute(host.radio.COLORS)
	rf_caption.text="ESSAI RADIO    /    %d AP    /    dBm" % rf.sources.size()
	multi.text="3 AP" if rf.sources.size()==1 else "1 AP"
	signal_btn.text="Signal visible" if heat else "Simuler le signal"
	door_btn.text="Portes ouvertes" if rf.opened else "Portes fermées"
	band_btn.text="5 GHz" if rf.band else "2,4 GHz"
	rf.visible=heat
	legend.visible=heat
	ui.color_button(door_btn,rf.opened)
	ui.color_button(signal_btn,heat)
	ui.color_button(room_btn,showing)
	tip.text="Clic   déplacer l’AP le plus proche    /    Maj + clic   ajouter    /    Retour arrière   retirer    /    R   recadrer" if heat else "Clic gauche   déplacer    /    Clic droit   pivoter    /    Molette   zoom    /    R   recadrer    /    Échap   sortir"
	reproject()

func inspect() -> void:
	if walking:
		var dt:=get_process_delta_time()
		walker.tick(0. if host.field.story.still() else dt)
		_meter_elapsed+=dt
		if _meter_elapsed>.125:_update_walk()
		return
	if heat:
		location.text=("%.1f %%   ≥   −67 dBm" % rf.coverage).replace(".",",")
		var q=host.mouse_ground()
		var s:int=0
		if q!=null and Geometry2D.is_point_in_polygon(Vector2(q.x,q.z),rf.poly) and get_viewport().gui_get_hovered_control()==null:
			s=rf.sample(Vector2(q.x,q.z))
		sub.text="Au curseur    %d dBm" % s if s<0 else "Simulation   ·   20 dBm par AP"
	else:
		location.text="Vue en coupe" if not host.flat else "Plan du niveau"
		sub.text="Les portes bleues sont mobiles."

func toggle_many() -> void:
	heat=true
	if rf.sources.size()==1: rf.sources=rf.trio.duplicate()
	else: rf.sources=PackedVector2Array([rf.origin])
	refresh(true)

func toggle_names() -> void:
	showing=not showing
	refresh()

func door_change() -> void:
	rf.opened=not rf.opened
	if shell.has_method("set_doors"): shell.set_doors(rf.opened)
	refresh(true)

func band_change() -> void:
	rf.band=not rf.band
	refresh(true)

func toggle_signal() -> void:
	heat=not heat
	refresh(true)

func handle(event:InputEvent) -> bool:
	if walking:return _walk_input(event)
	if event is InputEventKey and event.pressed and not event.echo:
		if typing(): 
			if event.keycode==KEY_ESCAPE: search.release_focus()
			return true
		match event.keycode:
			KEY_ESCAPE,KEY_I: leave()
			KEY_G: toggle_walk()
			KEY_H,KEY_SPACE: toggle_signal()
			KEY_F: band_change()
			KEY_P: door_change()
			KEY_BACKSPACE:
				if heat and rf.sources.size()>1:
					rf.sources.remove_at(rf.sources.size()-1)
					refresh(true)
			KEY_B: toggle_names()
			KEY_T: fit(true)
			KEY_R,KEY_HOME: fit(false)
			KEY_F11: ui.full_screen()
			KEY_PAGEUP: change_level(int(fl.level)+1)
			KEY_PAGEDOWN: change_level(int(fl.level)-1)
		return true
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		if typing(): search.release_focus()
		if heat:
			var q=host.mouse_ground()
			if q!=null:
				var pt:=Vector2(q.x,q.z)
				if Geometry2D.is_point_in_polygon(pt,rf.poly):
					if event.shift_pressed and rf.sources.size()<5: rf.sources.append(pt)
					else:
						var nearest:=0
						for j in rf.sources.size():
							if pt.distance_squared_to(rf.sources[j])<pt.distance_squared_to(rf.sources[nearest]): nearest=j
						rf.sources[nearest]=pt
					refresh(true)
			return true
	return false

func capture_tests() -> void:
	print("Modèles intérieurs ",storeys.size(),"   Codes et référence ",room_list.size())
	enter("15",0)
	if not host.inside: return
	await host.screenshot("Interieur")
	find_room("E012")
	toggle_walk()
	await host.screenshot("Visite_interieure")
	stop_walk()
	toggle_signal()
	door_change()
	fit(true)
	print("Signal dans le bâtiment 15 ",rf.coverage)
	await host.screenshot("Interieur_signal")
	toggle_many()
	print("3 AP dans le bâtiment 15 ",rf.coverage)
	await host.screenshot("Interieur_trois")
	toggle_many()
	toggle_signal()
	door_change()
	find_room("PHY08")
	await host.screenshot("Etude")
	enter("16",0)
	await host.screenshot("Amphis")
	if OS.get_cmdline_user_args().has("--all-floors"):
		for f in storeys:
			enter(f.building,int(f.level))
			await get_tree().process_frame
			if not shell or not shell.get_child_count(): push_error("Missing floor "+str(f.building))
		print("Tous les niveaux contrôlés.")
	leave()



