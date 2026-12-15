extends Control
var w
var live:=false
var data:Array=[]
var routes:Array=[]
var card:Panel
var line:Label
var nameplate:Label
var old_heat:=false
var old_layout:=0
var prev_codes:=false
var hover:=-1

func build(owner_world):
	w=owner_world
	mouse_filter=MOUSE_FILTER_IGNORE
	data=JSON.parse_string(FileAccess.get_file_as_string("res://data/Cables.json"))
	card=w.hud.box(self,0,0,531,109,"0d2534f2",13,true)
	w.hud.label(card,"B   /   20 LIENS FO",19,10,144,22,14,"65ebff",true)
	w.hud.label(card,"47 CUIVRES",171,10,123,22,14,"ffbd64",true)
	w.hud.label(card,"2 DAC",300,10,78,22,14,"efa3ff",true)
	w.hud.button(card,"Fermer    C",399,12,119,33,off,14)
	nameplate=w.hud.label(card,"",18,42,496,25,16,"f4f9fb",true)
	line=w.hud.label(card,"",18,69,503,26,14,"aec9d5")
	layout()
	hide()

func layout():
	var win:=get_viewport_rect().size
	size=win
	card.position=win-card.size-Vector2(24,76)

func off():
	if not live: return
	live=false
	hide()
	if w.radio.scenario!=old_layout: w.hud.choose_layout(old_layout)
	w.radio.overlay.visible=old_heat
	w.hud.show_codes=prev_codes
	w.hud.update_panel()

func toggle():
	if live:
		off()
		return
	old_layout=w.radio.scenario
	old_heat=w.radio.overlay.visible
	prev_codes=w.hud.show_codes
	w.hud.choose_layout(1)
	w.radio.overlay.hide()
	w.hud.show_codes=true
	w.home(true)
	live=true
	show()
	layout()
	tick()

func tick():
	if not live: return
	if w.inside or w.radio.overlay.visible or w.radio.scenario!=1:
		live=false
		hide()
		return
	var mouse:=get_viewport().get_mouse_position()
	var best:=11.0
	hover=-1
	routes.clear()
	for j in data.size():
		var pts:=PackedVector2Array()
		for p in data[j].points:
			var v:=Vector3(p[0],p[1],p[2])
			if w.camera.is_position_behind(v): continue
			var s:Vector2=w.camera.unproject_position(v)
			if pts.size()>0:
				if pts[-1].distance_to(s)<.15: continue
				var d:=mouse.distance_to(Geometry2D.get_closest_point_to_segment(mouse,pts[-1],s))
				if d<best:
					hover=j
					best=d
			pts.append(s)
		routes.append(pts)
	if hover>=0:
		var p=data[hover]
		nameplate.text="%s     %s / %s    →    %s / %s" % [p.id,p.from,p.port_from,p.to,p.port_to]
		line.text="Longueur proposée   %.1f m avec réserve    ·    Bâtiment %s" % [p.length,p.building]
	else:
		nameplate.text="Cœur en 09    /    21 commutateurs de desserte"
		line.text="Tracés projetés en transparence. Survoler une liaison pour le détail."
	queue_redraw()

func path(j:int,active:=false):
	var pts:PackedVector2Array=routes[j]
	if pts.size()==0: return
	var col:=Color("ffbd64") if data[j].type=="copper" else (Color("efa3ff") if data[j].type=="dac" else Color("65ebff"))
	if active: col=Color.WHITE
	if pts.size()>1:
		draw_polyline(pts,Color("102638d8"),7.0 if active else 4.4,true)
		draw_polyline(pts,col,4.0 if active else 2.15,true)
	for q in [pts[0],pts[-1]]:
		draw_circle(q,5,Color("102638"))
		draw_circle(q,3.25,col)

func _draw():
	if not live: return
	for i in routes.size(): path(i)
	if hover>=0: path(hover,true)

