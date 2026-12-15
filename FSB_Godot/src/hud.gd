extends CanvasLayer
const INK="102635"
const DEEP="102432f8"
const SOFT="294251"
const DIM="a8c0cb"
const PALE="f2f8fa"
const MINT="67e4c8"
const GOLD="ffdc89"
var world
var r
var normal:=SystemFont.new()
var bold:=SystemFont.new()
var side:Panel
var pct:Label
var meter:Panel
var area:Label
var active_label:Label
var power:Label
var veg:Button
var layouts: Array
var bands: Array
var switches: Array
var pins: Array
var numbers: Array
var survey: Array
var location:Label
var detail:Label
var heat:Button
var codes:Button
var orbital:Button
var views:Panel
var footer:Panel
var credit:Label
var legend:Panel
var colorkey:Label
var about:Panel
var body:TextEdit
var show_codes:=false
var compass:Panel
var arrow:Label
var lock_pin:Label

func style(color:String,rad:=8,shadow:=false) -> StyleBoxFlat:
	var sb:=StyleBoxFlat.new()
	sb.bg_color=Color(color)
	sb.set_corner_radius_all(rad)
	sb.anti_aliasing=true
	if shadow:
		sb.shadow_size=10
		sb.shadow_color=Color("03172238")
		sb.shadow_offset=Vector2(0,4)
	return sb

func box(p:Node,x:float,y:float,w:float,h:float,c:=DEEP,rad:=12,sh:=false) -> Panel:
	var n:=Panel.new()
	p.add_child(n)
	n.position=Vector2(x,y)
	n.size=Vector2(w,h)
	n.add_theme_stylebox_override("panel",style(c,rad,sh))
	n.mouse_filter=Control.MOUSE_FILTER_STOP
	return n

func label(p:Node,t:String,x:float,y:float,w:float,h:float,sz:=16,c:=PALE,heavy:=false,center:=false) -> Label:
	var n:=Label.new()
	p.add_child(n)
	n.position=Vector2(x,y)
	n.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	n.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT
	n.add_theme_font_override("font",bold if heavy else normal)
	n.add_theme_font_size_override("font_size",sz)
	n.text=t
	n.size=Vector2(w,h)
	n.add_theme_color_override("font_color",Color(c))
	n.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return n

func color_button(n:Button,on:bool,other:=SOFT,highlight:=MINT) -> void:
	n.add_theme_stylebox_override("normal",style(highlight if on else other,7))
	n.add_theme_stylebox_override("hover",style("a2f5df" if on else "446577",7))
	n.add_theme_stylebox_override("pressed",style("4bc6b4",7))
	n.add_theme_color_override("font_color",Color(INK if on else PALE))
	n.add_theme_color_override("font_hover_color",Color(INK if on else "ffffff"))
	n.add_theme_color_override("font_pressed_color",Color(INK))

func button(p:Node,t:String,x:float,y:float,w:float,h:float,cb:Callable,sz:=15,tip:="") -> Button:
	var n:=Button.new()
	p.add_child(n)
	n.text=t
	n.position=Vector2(x,y)
	n.focus_mode=Control.FOCUS_NONE
	n.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	n.add_theme_font_override("font",bold)
	n.add_theme_font_size_override("font_size",sz)
	n.tooltip_text=tip
	n.pressed.connect(cb)
	color_button(n,false)
	n.size=Vector2(w,h)
	return n

func build(host) -> void:
	world=host
	r=world.radio
	normal.font_names=PackedStringArray(["Segoe UI","Arial","Noto Sans"])
	bold.font_names=normal.font_names
	bold.font_weight=700
	for i in 8:
		var pin:=button(self,"AP0"+str(i+1),0,0,52,26,toggle_ap.bind(i),13)
		pin.add_theme_constant_override("outline_size",0)
		pins.append(pin)
	for b in world.campus.buildings:
		var id:=label(self,b.id,0,0,28,24,13,PALE,true,true)
		id.add_theme_stylebox_override("normal",style("18384ae0",7))
		id.mouse_filter=Control.MOUSE_FILTER_PASS
		id.tooltip_text="Bâtiment "+b.id+"  ·  "+str(int(b.area))+" m² au sol\n"+(b.label+"  ·  attribution indicative" if b.label else "Usage à confirmer")+"\nHauteur estimée  "+str(b.height)+" m"
		numbers.append(id)
	lock_pin=label(self,"",0,0,38,27,15,INK,true,true)
	lock_pin.add_theme_stylebox_override("normal",style(GOLD,8,true))
	side=box(self,24,20,300,825,DEEP,17,true)
	var doors=button(side,"Explorer les intérieurs     ›",22,778,256,34,world.open_first,15,"I   Étages, salles et portes projetés")
	color_button(doors,true,SOFT,GOLD)
	label(side,"FSB     /     BIZERTE",22,19,250,21,14,MINT,true)
	label(side,"Campus de Zarzouna",21,43,265,40,25,PALE,true)
	label(side,"Simulation Wi-Fi extérieure",22,81,260,24,16,DIM)
	box(side,22,118,256,1,"395463",0)
	pct=label(side,"",20,126,250,59,43,PALE,true)
	area=label(side,"",22,185,266,21,14,DIM)
	box(side,22,217,256,6,SOFT,3)
	meter=box(side,22,217,110,6,MINT,3)
	label(side,"IMPLANTATION",22,240,256,20,13,DIM,true)
	layouts=[button(side,"A   Initiale",22,265,124,35,choose_layout.bind(0),15,"Positions du plan initial"),button(side,"B   Variante",154,265,124,35,choose_layout.bind(1),15,"Cinq déplacements proposés. Tab pour comparer.")]
	label(side,"BANDE DE FRÉQUENCES",22,316,256,20,13,DIM,true)
	bands=[button(side,"2,4 GHz",22,341,124,35,choose_band.bind(false)),button(side,"5 GHz",154,341,124,35,choose_band.bind(true))]
	label(side,"PIRE",22,393,54,31,15,PALE,true)
	button(side,"−",97,391,34,34,change_power.bind(-1),19,"Diminuer la puissance simulée")
	power=label(side,"",131,391,111,34,16,PALE,true,true)
	button(side,"+",244,391,34,34,change_power.bind(1),18,"Augmenter la puissance simulée")
	veg=button(side,"",22,439,256,35,toggle_vegetation,15,"V   Simuler les pertes liées à la végétation")
	active_label=label(side,"",22,491,256,21,13,DIM,true)
	for i in 8:
		switches.append(button(side,"AP0"+str(i+1),22+(i%4)*66,519+int(i/4.0)*40,58,33,toggle_ap.bind(i),14))
	label(side,"POINTS DE RELEVÉ",22,611,256,20,13,DIM,true)
	for i in 6:
		var s: Dictionary=world.campus.survey[i]
		survey.append(button(side,s.id,22+i*44,637,36,32,world.select_station.bind(i),14,s.label))
	location=label(side,"",22,680,265,24,15,PALE,true)
	detail=label(side,"",22,704,265,22,14,DIM)
	button(side,"Réinitialiser",22,738,119,30,reset_all,14)
	button(side,"Méthode",149,738,129,30,open_info,14,"Hypothèses, sources et licences")

	views=box(self,0,24,732,53,DEEP,12,true)
	var go=button(views,"Marche   G",502,8,107,37,world.walk.start.bind(0),15)
	color_button(go,true)
	button(views,"Câbles   C",615,8,108,37,world.links.toggle,15)
	button(views,"Vue 3D",8,8,78,37,world.home.bind(false),15,"R   Recentrer le campus")
	button(views,"Plan",92,8,62,37,world.home.bind(true),15,"T   Plan orienté au nord")
	heat=button(views,"Signal",160,8,83,37,toggle_heat,15,"H   Afficher la carte de couverture")
	codes=button(views,"Bâtiments",249,8,106,37,toggle_codes,15,"B   Repères 01 à 21")
	orbital=button(views,"Survol",361,8,75,37,world.toggle_tour,15,"O   Lancer ou arrêter le survol")
	button(views,"F11",442,8,54,37,full_screen,14,"Plein écran")
	compass=box(self,0,97,57,66,DEEP,14,true)
	label(compass,"N",0,3,57,20,13,MINT,true,true)
	arrow=label(compass,"↑",5,15,47,42,30,PALE,true,true)
	arrow.pivot_offset=Vector2(23.5,21)
	legend=box(self,0,0,482,84,DEEP,13,true)
	colorkey=label(legend,"Meilleur signal estimé    ·    dBm",17,8,455,22,15,PALE,true)
	for i in 5:
		box(legend,17+90*i,38,87,8,r.COLORS[i],2)
		label(legend,["< −80","−80 à −74","−73 à −68","−67 à −56","≥ −55"][i],17+90*i,48,87,26,13,PALE,false,true)
	footer=box(self,0,0,675,38,DEEP,10,true)
	label(footer,"Gauche   déplacer     /     Droit   pivoter     /     Molette   zoom     /     1–6   relevés     /     R   vue 3D",0,0,675,38,14,PALE,false,true)
	credit=label(self,"© OpenStreetMap contributors   ·   Google Open Buildings   ·   Copernicus Sentinel modifié 2026",0,0,720,23,13,"ffffff",true)
	credit.add_theme_constant_override("outline_size",4)
	credit.add_theme_color_override("font_outline_color",Color("18313caa"))
	about=box(self,0,0,880,690,"102635",16,true)
	label(about,"Méthode et crédits",28,15,600,54,26,PALE,true)
	button(about,"Fermer",746,23,106,35,about.hide,15)
	body=TextEdit.new()
	about.add_child(body)
	body.position=Vector2(26,80)
	body.size=Vector2(828,580)
	body.wrap_mode=TextEdit.LINE_WRAPPING_BOUNDARY
	body.editable=false
	body.add_theme_font_override("font",normal)
	body.add_theme_font_size_override("font_size",17)
	body.add_theme_constant_override("line_spacing",5)
	body.add_theme_color_override("font_readonly_color",Color(PALE))
	body.add_theme_stylebox_override("read_only",style("193545",8))
	about.hide()
	layout()
	update_panel()

func layout() -> void:
	var win:=get_viewport().get_visible_rect().size
	views.position.x=win.x-views.size.x-24
	compass.position.x=win.x-81
	legend.position=win-legend.size-Vector2(24,72)
	footer.position=Vector2(win.x-699,win.y-62)
	credit.position=Vector2(24,win.y-35)
	about.position=(win-about.size)*.5

func update_panel() -> void:
	pct.text=("%.1f %%" % r.pct).replace(".",",")
	area.text="%s m² à −67 dBm ou mieux" % grouped(r.covered)
	meter.size.x=2.56*r.pct
	meter.visible=r.pct>0
	power.text=str(r.eirp)+" dBm"
	active_label.text="POINTS D’ACCÈS     ·     %d / 8" % r.active.count(true)
	veg.text="Végétation     "+("avec pertes" if r.foliage else "sans pertes")
	color_button(veg,r.foliage,SOFT,"b8e2c6")
	for j in 2:
		color_button(layouts[j],r.scenario==j)
		color_button(bands[j],int(r.ghz5)==j)
	for i in 8:
		var a: Dictionary=r.aps[i]
		var tip:String=a.id+"   /   "+a.label+("\nUniFi   "+a.unifi if a.unifi!="-" else "\nVariante de l’étude")+"\nCliquer pour "+("désactiver" if r.active[i] else "activer")
		pins[i].tooltip_text=tip
		switches[i].tooltip_text=tip
		color_button(switches[i],r.active[i],"4b3c4b","b2eadd")
		color_button(pins[i],r.active[i],"81455b",INK)
		pins[i].add_theme_color_override("font_color",Color(MINT if r.active[i] else "ffe2e4"))
		pins[i].add_theme_stylebox_override("normal",style(INK if r.active[i] else "81455b",8,true))
	for j in 6:
		var p:Dictionary=world.campus.survey[j]
		color_button(survey[j],world.station==j,SOFT,GOLD)
		survey[j].tooltip_text=p.label+"\n"+r.probe(p.x,p.z)
	color_button(heat,r.overlay.visible)
	color_button(codes,show_codes)
	color_button(orbital,world.tour)
	legend.visible=r.overlay.visible
	colorkey.text="Meilleur signal estimé    ·    "+("5 GHz" if r.ghz5 else "2,4 GHz")+"    ·    dBm"
	reproject()

func grouped(value:int) -> String:
	return str(int(value/1000.0))+" %03d" % (value%1000) if value>=1000 else str(value)

func follow(n:Control,point:Vector3) -> void:
	n.visible=false
	if world.camera.is_position_behind(point): return
	var view:Vector2=world.camera.unproject_position(point)
	n.position=(view-n.size*.5).round()
	n.visible=get_viewport().get_visible_rect().has_point(view)

func reproject() -> void:
	if not side: return
	arrow.rotation=world.yaw
	for i in 8:
		var a:Dictionary=r.aps[i]
		if r.overlay.visible:
			follow(pins[i],Vector3(a.x,4.5,a.z))
		else: pins[i].hide()
	for i in numbers.size():
		if show_codes:
			var b:Dictionary=world.campus.buildings[i]
			follow(numbers[i],Vector3(b.center[0],b.height+1,b.center[1]))
			if r.overlay.visible:
				for mark in pins:
					if mark.visible and mark.get_rect().intersects(numbers[i].get_rect()):
						numbers[i].position.y+=23
						break
		else: numbers[i].hide()
	if world.station>=0:
		var spot:Dictionary=world.campus.survey[world.station]
		lock_pin.text=spot.id
		follow(lock_pin,Vector3(spot.x,1.5,spot.z))
	else: lock_pin.hide()
	orbital.text="Pause" if world.tour else "Survol"

func inspect_point() -> void:
	if world.station>=0:
		var p:Dictionary=world.campus.survey[world.station]
		location.text=p.id+"   ·   "+p.label
		detail.text=r.probe(p.x,p.z)
		return
	var q=world.mouse_ground()
	var s:String="" if q==null or get_viewport().gui_get_hovered_control()!=null else r.probe(q.x,q.z)
	location.text="Signal sous le curseur" if s!="" else "Vue du campus"
	detail.text=s if s!="" else "Survolez un point extérieur"

func reset_all() -> void:
	r.active.fill(true)
	r.eirp=20
	r.ghz5=true
	r.foliage=true
	r.overlay.visible=true
	show_codes=false
	r.reset_layout(0)
	world.home()

func choose_layout(i:int) -> void:
	if not FileAccess.file_exists("res://data/alt.bin") and i==1: return
	r.reset_layout(i)
	update_panel()

func toggle_ap(i:int) -> void:
	r.active[i]=not r.active[i]
	r.recompute()
	update_panel()

func toggle_vegetation() -> void:
	r.foliage=not r.foliage
	r.recompute()
	update_panel()

func toggle_band() -> void: choose_band(not r.ghz5)
func choose_band(b:bool) -> void:
	r.ghz5=b
	r.recompute()
	update_panel()

func change_power(v:int) -> void:
	r.eirp=clampi(r.eirp+v,10,26)
	r.recompute()
	update_panel()

func toggle_heat() -> void:
	r.overlay.visible=not r.overlay.visible
	update_panel()

func toggle_codes() -> void:
	show_codes=not show_codes
	update_panel()

func full_screen() -> void:
	var win:=get_window()
	win.mode=Window.MODE_WINDOWED if win.mode==Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN

func open_info() -> void:
	body.text=""
	for file in ["res://LISEZMOI.md","res://assets/materials/SOURCES.md","res://assets/architecture/SOURCES.md","res://assets/enhanced/SOURCES.md","res://assets/visages/SOURCES.md","res://assets/people/campus/CREDITS.txt","res://assets/audio/CREDITS.md","res://assets/people/SOURCES.md","res://LICENCES_GODOT.txt"]:
		if FileAccess.file_exists(file): body.text+=FileAccess.get_file_as_string(file)+"\n\n"
	body.scroll_vertical=0
	about.show()

