extends Control
const CREAM:=Color("f8f4e9")
const HONEY:=Color("ffcd75")
const DARK:=Color("0b1922")
const SEA:=Color("65e8c3")
const SILVER:=Color("c5d6dc")
var g
var h
var heavy:=SystemFont.new()
var sans:=SystemFont.new()
var accent:=SystemFont.new()
var roads:Array=[]
var black:=Color("0c1620db")
var fill:=Color("0c1821cf")
var pad:=StyleBoxFlat.new()
var vignette:GradientTexture2D
var dial_center:=Vector2.ZERO
const RAD:=76.
var delta:=Vector2.ZERO
var indoor:=false

func build(controller):
	g=controller
	h=g.host
	heavy.font_names=PackedStringArray(["Segoe UI","Arial"])
	heavy.font_weight=700
	sans.font_names=heavy.font_names
	accent.font_names=PackedStringArray(["Georgia","Times New Roman"])
	accent.font_italic=true
	vignette=GradientTexture2D.new()
	vignette.gradient=Gradient.new()
	vignette.gradient.colors=PackedColorArray([Color("06131dd2"),Color("06131d00")])
	vignette.fill_to=Vector2(0.,1.)
	pad.bg_color=black
	pad.set_corner_radius_all(4)
	for path in h.campus.paths:
		var ring:PackedVector2Array=h.walk.poly(path.points)
		for i in range(1,ring.size()):roads.append([ring[i-1],ring[i]])

func txt(value:String,pos:Vector2,sz:int,col:=CREAM,weight:=true,align:=0,font:Font=null,edge:=true):
	var family:Font=font if font else (heavy if weight else sans)
	var w:=family.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
	if align==1:pos.x-=w*.5
	elif align==2:pos.x-=w
	pos=pos.round()
	if edge:
		draw_string_outline(family,pos+Vector2.DOWN,value,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,4,Color("040d15ae"))
	draw_string(family,pos,value,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,col)

func band(r:Rect2,color:Color):
	draw_rect(r,color)

func diamond(p:Vector2,r:float,c:Color,inner:=true):
	var pts:=PackedVector2Array([p+Vector2.UP*r,p+Vector2.RIGHT*r,p+Vector2.DOWN*r,p+Vector2.LEFT*r,p+Vector2.UP*r])
	draw_colored_polygon(pts.slice(0,4),Color("10202ae6"))
	draw_polyline(pts,c,2.,true)
	if inner:draw_circle(p,r*.25,c,true,-1,true)

func map_point(p:Vector2)->Vector2:
	return (p-delta).rotated(g.heading)*(4.25 if indoor else 1.56)

func segment(a:Vector2,b:Vector2,color:Color,w:float):
	var dir:=b-a
	var k:=dir.length()
	if k<.001:return
	dir/=k
	var along:=-a.dot(dir)
	var d2:=a.length_squared()-along*along
	if d2>=RAD*RAD:return
	var reach:=sqrt(RAD*RAD-d2)
	var start:=maxf(0.,along-reach)
	var end:=minf(k,along+reach)
	if end>start:draw_line(dial_center+a+dir*start,dial_center+a+dir*end,color,w,true)

func map_display():
	var o:=Vector2(115,size.y-119)
	dial_center=o
	draw_circle(o,84.,Color("07131cd0"),true,-1,true)
	draw_circle(o,78.,Color("263b41db"),true,-1,true)
	if indoor:
		for wall in h.explorer.fl.walls:
			var a:=map_point(Vector2(wall[0],wall[1]))
			var b:=map_point(Vector2(wall[2],wall[3]))
			if wall[4] not in ["door","entrance"]:segment(a,b,Color("adc3c3"),2.1)
	else:
		for path in roads:segment(map_point(path[0]),map_point(path[1]),Color("749093"),3.3)
		for i in h.walk.blocks.size():
			if not h.walk.boxes[i].grow(52.).has_point(delta):continue
			var poly:PackedVector2Array=h.walk.blocks[i]
			for j in poly.size():
				segment(map_point(poly[j-1]),map_point(poly[j]),Color("b0beba"),2.6)
		for p in h.walk.doors:
			var pt:=map_point(p[0])
			if pt.length()<72.:draw_circle(o+pt,2.9,SEA,true,-1,true)
	for person in g.field.people.users:
		var pt:=map_point(Vector2(person.x,person.z))
		if pt.length()<73.:draw_circle(o+pt,2.1,Color("fcf2d8"),true,-1,true)
	draw_arc(o,79.,0.,TAU,128,Color("fcf0d6c9"),1.3,true)
	var n:=o+Vector2.UP.rotated(g.heading)*79.
	draw_circle(n,10.,DARK,true,-1,true)
	txt("N",n+Vector2(0,4),12,CREAM,true,1)
	draw_colored_polygon(PackedVector2Array([o,o+Vector2(-24,-52),o+Vector2(24,-52)]),Color("fcfadc23"))
	draw_colored_polygon(PackedVector2Array([o+Vector2(0,-10),o+Vector2(6,7),o+Vector2(0,4),o+Vector2(-6,7)]),CREAM)
	if g.goal.is_finite():diamond(o+map_point(g.goal).limit_length(70.),6.2,HONEY)
	if g.record>0. and g.lap>=0:txt("Record   %.2f s"%g.record,o+Vector2(100,58),15)

func prompt(line:String,y:float,c:=CREAM):
	if line=="":return
	var x:=size.x*.5
	var w:=heavy.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+39.
	draw_style_box(pad,Rect2(x-w*.5,y-24.,w,37.))
	txt(line,Vector2(x,y+1),17,c,true,1,null,false)

func marker():
	if not g.goal.is_finite():return
	var distance:float=g.goal.distance_to(delta)
	var pos:=Vector3(g.goal.x,1.1 if g.stage!=0 or g.lap>=0 else 2.12,g.goal.y)
	var cam:Camera3D=h.camera
	if cam.is_position_behind(pos):return
	var xy:=cam.unproject_position(pos)
	if not Rect2(38,120,size.x-76,size.y-235).has_point(xy):return
	xy.y+=sin(g.timer*2.4)*2.
	if distance<1.8:return
	if g.lap>=0 or distance>4.75:
		diamond(xy,10.,HONEY)
		txt("%d m"%roundi(distance),xy+Vector2(0,32),15,CREAM,true,1)
	else:diamond(xy,8.,HONEY)

func help_page():
	band(Rect2(Vector2.ZERO,size),Color("061014bf"))
	var center:=size*.5
	var top:=center-Vector2(477,314)
	band(Rect2(top,Vector2(954,628)),Color("0c1d27fa"))
	band(Rect2(top,Vector2(954,3)),HONEY)
	txt("Z A R Z O U N A      /      A P R È S   L E S   C O U R S",top+Vector2(43,48),14,HONEY)
	txt("Raghed",top+Vector2(41,110),50,CREAM,false,0,accent)
	txt("F1    Reprendre",top+Vector2(912,66),17,SILVER,true,2)
	var left:=[["ZQSD · WASD","Marcher"],["Maj · Espace","Courir ou sauter"],["Clic · Échap","Orienter la vue ou libérer la souris"],["Molette","Rapprocher la caméra"],["T","Discuter ou avancer le dialogue"],["U","Portrait, tenue et photo"],["O · F5","Mission libre ou course chronométrée"],["L","Changer de lumière à l’extérieur"],["E · P","Entrer, sortir ou ouvrir les portes"],["Page ↑ · ↓","Changer d’étage"],["1 à 6","Voyage rapide en extérieur"]]
	var right:=[["M · H","Vue en main ou sonde discrète"],["V · K","Ondes et clics du détecteur"],["F · R","Bande et verrouillage de la cible"],["B · N","Fournisseur et charge simulée"],["J · X","Diagnostic et relevé CSV"],["G · I","Carte et coupe du bâtiment"],["C","Câblage depuis l’extérieur"],["F2","Son du campus     "+("Actif" if g.speech else "Coupé")],["F3","Rendu     "+("Cinéma" if g.field.cinema.quality else "Fluidité")],["F11","Plein écran"],["Suppr","Recommencer la mission"]]
	for j in 2:
		var rows:Array=left if j==0 else right
		for i in rows.size():
			var p:=top+Vector2(43.+j*448.,163.+i*35.)
			txt(rows[i][0],p,16,HONEY)
			txt(rows[i][1],p+Vector2(132,0),16,CREAM,false)
	txt("F4   Musique   "+("active" if g.music_on else "coupée")+"        Y   Choisir un dialogue        "+str(g.friends.size())+" rencontres        /        Maquette FSB simulée",top+Vector2(43,590),15,SILVER,false)

func outfit_view():
	var p:=Vector2(42.,size.y*.5-134.)
	band(Rect2(p-Vector2(22.,43.),Vector2(285,366)),Color("091721da"))
	txt("P O R T R A I T     /     F S B",p,13,HONEY)
	txt("Raghed",p+Vector2(-1,54),46,CREAM,false,0,accent)
	var colors:=["Sarcelle","Ocre","Indigo","Framboise","Sauge","Graphite"]
	var kits:=["Veste en jean","Jogging","Salopette"]
	txt("Y     "+kits[g.style],p+Vector2(0,104),18)
	txt("C     "+colors[g.outfit],p+Vector2(0,143),18)
	for j in 6:
		var pt:=p+Vector2(12.+35.*j,174.)
		if j==g.outfit:draw_circle(pt,13.,Color.WHITE,false,1.8,true)
		draw_circle(pt,9.,Color(["197f7a","d89841","535fa1","bb415d","86a080","41434b"][j]),true,-1,true)
	txt("Glisser ou flèches    Tourner",p+Vector2(0,219),15,CREAM,false)
	txt("Molette    Zoom      L    Lumière",p+Vector2(0,245),15,CREAM,false)
	txt("H    Masquer        U    Quitter",p+Vector2(0,271),15,CREAM,false)
	txt("Espace    Prendre une photo",p+Vector2(0,302),16,HONEY)

func results():
	band(Rect2(Vector2.ZERO,size),Color("08131ec9"))
	var a:=size*.5-Vector2(380,202)
	band(Rect2(a,Vector2(760,404)),DARK)
	txt("03    /    LE DIAGNOSTIC",a+Vector2(34,45),16,HONEY)
	txt("Qu’est-ce qui limite le débit en E012 ?",a+Vector2(34,98),29)
	txt("Hypothèse Ooredoo fixe    ·    27,74 Mbit/s pour 420 personnes",a+Vector2(34,137),18,SILVER,false)
	for i in 2:
		var data:Dictionary=g.survey_a if not i else g.survey_b
		var p:=a+Vector2(34.,196.+i*38.)
		txt("Cour" if not i else "Salle E012",p,18)
		txt(data.ap,p+Vector2(147,0),18,SEA)
		txt("%d dBm"%data.db,p+Vector2(320,0),18)
		txt(("↓ %.3f Mbit/s"%data.down).replace(".",","),p+Vector2(475,0),18)
	draw_line(a+Vector2(34,266),a+Vector2(724,266),Color("4a5a6a"))
	txt("1    La liaison Wi-Fi",a+Vector2(34,309),19,HONEY)
	txt("2    Le partage de l’accès Internet",a+Vector2(336,309),19,HONEY)
	txt("Échap    Revenir à la visite",a+Vector2(34,371),15,SILVER,false)

func _draw():
	if g.snapshotting:return
	indoor=h.inside
	delta=Vector2(g.body.x,g.body.z)
	var lab:bool=g.field.meter_on or g.field.details or g.field.mode!=0
	var width:=size.x
	var height:=size.y
	if g.intro:
		var fade:=1.-smoothstep(2.32,3.88,g.elapsed_intro)
		var center:=Vector2(size.x*.087,size.y*.545)
		draw_texture_rect(vignette,Rect2(0,0,width,98.),false,Color(1.,1.,1.,fade))
		if fade>.05:
			var gold:=Color(HONEY,fade)
			var light:=Color(CREAM,fade)
			band(Rect2(center+Vector2(0,27),Vector2(104,3)),gold)
			txt("Z A R Z O U N A       /       F S B",center+Vector2(0,-114),18,gold,true,0,null,false)
			txt("Raghed",center,107,light,false,0,accent,false)
			txt("A P R È S    L E S    C O U R S",center+Vector2(0,76),19,light,true,0,null,false)
			txt("Espace     Passer",Vector2(width-48,height-49),17,light,true,2)
		return
	if g.talking:
		band(Rect2(0,0,width,height*.085),Color("090e12"))
		band(Rect2(0,height*.895,width,height*.105),Color("090e12"))
		txt("T    Suite       Échap    Quitter",Vector2(width-37,42),16,SILVER,true,2)
		if g.choice:
			prompt("1   Les cours       2   La bibliothèque       3   Le Wi-Fi       4   Les relevés",height-38.,HONEY)
		if g.quest_chat:txt("A P R È S   L E S   C O U R S",Vector2(36,42),15,HONEY)
	elif g.help:help_page()
	elif g.wait_result:results()
	elif g.portrait:
		if not g.hidden:outfit_view()
	elif not lab:
		draw_texture_rect(vignette,Rect2(0,0,width,133.),false)
		draw_texture_rect(vignette,Rect2(0,height,width,-85.),false)
		map_display()
		marker()
		if g.task!="":
			diamond(Vector2(45,49),10,HONEY)
			txt(g.title.to_upper(),Vector2(68,45),16,HONEY)
			txt(g.task,Vector2(68,74),21)
		var c:=Vector2(width-38,44)
		txt(g.field.cinema.marks[g.field.cinema.look] if not indoor else "FSB    /    INTÉRIEUR",c,17,CREAM,true,2)
		txt(g.area,c+Vector2(0,29),19,CREAM,true,2)
		txt("F1    Commandes",Vector2(width-38,height-43),16,CREAM,true,2)
		if g.walk_clock<16.:
			txt("Clic   Regarder     ZQSD / WASD   Marcher     Maj   Courir     Espace   Sauter",Vector2(width*.5,height-45.),16,CREAM,true,1)
		else:
			txt("U   Portrait      M   Sonde      O   Mission",Vector2(219,height-44),15,CREAM)
		if g.walk_clock<6. and g.stage==0 and g.lap<0 and not indoor and g.elapsed_intro<1.:
			var opacity:=smoothstep(.05,1.,g.walk_clock)*(1.-smoothstep(4.1,6.,g.walk_clock))
			if opacity>.09:
				txt("Z  A  R  Z  O  U  N  A",Vector2(width-46.,height-164.),15,Color(HONEY,opacity),true,2,null,false)
				txt("Raghed",Vector2(width-45.,height-104.),58,Color(CREAM,opacity),false,2,accent,false)
		if g.caption=="":
			var caption:String=g.prompt if g.prompt!="" else g.context
			if caption!="":
				var line_width:=heavy.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+32.
				var x:=width*.5
				if not indoor and width>1250.:x=width*.64
				draw_style_box(pad,Rect2(x-line_width*.5,height-126.,line_width,35.))
				txt(caption,Vector2(x,height-103.),16,HONEY,true,1,null,false)
	if lab and not g.still() and g.caption=="":
		prompt(g.prompt if g.prompt!="" else g.task,height-46.,HONEY)
	if not g.help and not g.wait_result and g.caption!="" and not g.portrait:
		var y:=height-24. if g.talking else height-92.
		txt(g.speaker.to_upper(),Vector2(width*.5,y-33),15,HONEY,true,1)
		prompt(g.caption,y)
	if g.ttl>0. and not g.help and not g.talking and not g.hidden:
		prompt(g.toast,156. if not g.wait_result else height-92.,SEA)

