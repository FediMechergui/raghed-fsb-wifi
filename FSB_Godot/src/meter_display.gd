extends Control
## The same readings drive a viewport texture and the smaller follow-camera overlay.
const FACE:=Color("f5f3e9")
const INK:=Color("202d31")
const NIGHT:=Color("081820")
const DEEP:=Color("112b35")
const DIV:=Color("2c4855")
const MINT:=Color("62efcb")
const SUB:=Color("afcbd2")
const WHITE:=Color("f6faf5")
const AMBER:=Color("ffbb54")
const CORAL:=Color("ff8165")
const DIAL_MIN:=-1.146
const DIAL_MAX:=1.146
var stats:Dictionary
var small:=false
var signal_db:=-100.
var bearing:=0.
var charge:=0.
var valid:=false
var _regular:=SystemFont.new()
var _bold:=SystemFont.new()

func _ready()->void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	_regular.font_names=PackedStringArray(["Segoe UI","Arial","sans-serif"])
	_bold.font_names=_regular.font_names
	_bold.font_weight=700

func update_data(s:Dictionary,needle:float,dir:float,pulse:float,ok:bool)->void:
	stats=s
	signal_db=needle
	bearing=dir
	charge=pulse
	valid=ok
	queue_redraw()

func _text(s:String,x:float,y:float,pt:int,color:Color,weight:=false,align:=0,max_w:=0.)->void:
	var font:=_bold if weight else _regular
	var w:=font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x
	while max_w>0. and w>max_w and pt>10:
		pt-=1
		w=font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x
	if max_w>0. and w>max_w:
		while s.length()>1 and w>max_w:
			s=s.left(-1)
			w=font.get_string_size(s+"…",HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x
		s+="…"
	var h:=float(align)*w*.5
	draw_string(font,Vector2(x-h,y),s,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,color)

func _box(x:float,y:float,w:float,h:float,c:Color)->void:
	draw_rect(Rect2(x,y,w,h),c)

func _line(x:float,y:float,u:float,v:float,c:Color,w:=1.)->void:
	draw_line(Vector2(x,y),Vector2(u,v),c,w,true)

func _dial_point(center:Vector2,angle:float,radius:float)->Vector2:
	return center+Vector2(sin(angle),-cos(angle))*radius

func _dial()->void:
	_box(0,0,280,134,FACE)
	for j in 13:
		var a:=.105*pow(1.-j/13.,2.)
		_box(0,0,280,j+1,Color(.14,.17,.17,a))
	var c:=Vector2(140,120)
	for band in [[0.,.25,Color("c85836")],[.25,.4125,Color("db9a26")],[.4125,1.,Color("198975")]]:
		draw_arc(c,101,lerpf(DIAL_MIN,DIAL_MAX,band[0])-PI*.5,lerpf(DIAL_MIN,DIAL_MAX,band[1])-PI*.5,32,band[2],5.,true)
	for i in range(41):
		var a:=lerpf(DIAL_MIN,DIAL_MAX,i/40.)
		var length:=15. if i%5==0 else 7.
		draw_line(_dial_point(c,a,97.),_dial_point(c,a,97.-length),INK,2.45 if i%5==0 else 1.1,true)
		if i%10==0:
			var v:=_dial_point(c,a,68.)
			_text(str(-100+i*2),v.x,v.y+4,14,INK,true,1)
	# A small triangular witness at the study's -67 dBm reference.
	var n:=lerpf(DIAL_MIN,DIAL_MAX,.4125)
	draw_colored_polygon(PackedVector2Array([_dial_point(c,n,104.),_dial_point(c,n-.044,113.),_dial_point(c,n+.044,113.)]),INK)
	_text("RSSI",18,24,12,INK,true)
	_text("dBm",261,24,12,INK,true,2)
	_text("−67",16,119,13,Color("147466"),true)
	_text("SEUIL",49,119,11,Color("50666a"),true)
	for i in 5:
		var h:=4.+i*3.4
		_box(226+8*i,120-h,5,h,Color("258171") if valid and signal_db>=-100+i*12 else Color("c3ccc6"))
	var angle:=lerpf(DIAL_MIN,DIAL_MAX,clampf((signal_db+100.)/80.,0.,1.))
	var d:=Vector2(sin(angle),-cos(angle))
	var perp:=Vector2(-d.y,d.x)
	for k in 2:
		var mid:=c+Vector2(2.6,2.4) if k==0 else c
		var col:=Color(.1,.1,.1,.23) if k==0 else Color("cd352c")
		draw_colored_polygon(PackedVector2Array([mid-perp*2.2-d*5.,mid+perp*2.2-d*5.,mid+d*100.]),col)
		draw_line(mid,mid+d*100.,col,1.25,true)
	draw_circle(c,8.5,INK,true,-1,true)
	draw_circle(c,5.,Color("89908a"),true,-1,true)
	draw_circle(c,2.6,INK,true,-1,true)
	_box(0,132,280,4,Color("435157"))

func _target(pos:Vector2,r:float,col:Color)->void:
	draw_circle(pos,r+1.,DIV,true,-1,true)
	draw_circle(pos,r,NIGHT,true,-1,true)
	for i in 12:
		var a:=TAU*i/12.
		draw_line(_dial_point(pos,a,r-2.),_dial_point(pos,a,r-(6. if i%3==0 else 4.)),SUB if i==0 else DIV,1.5,true)
	if not valid:
		_text("?",pos.x,pos.y+5,18,SUB,true,1)
		return
	var vec:=Vector2(sin(bearing),-cos(bearing))
	var right:=Vector2(-vec.y,vec.x)
	draw_colored_polygon(PackedVector2Array([pos+vec*r*.74,pos+right*r*.39-vec*r*.50,pos-vec*r*.27,pos-right*r*.39-vec*r*.50]),col)
	draw_colored_polygon(PackedVector2Array([pos+vec*r*.74,pos+right*r*.39-vec*r*.50,pos-vec*r*.27]),col.darkened(.26))

func _speed(k:String)->String:
	if not valid or not stats.get("live",true):return "—"
	var v:=float(stats.get(k,0.))
	if k=="ping":return str(roundi(v))
	if v<.1:return ("%.3f"%v).replace(".",",")
	return ("%.1f"%v).replace(".",",") if v<10 else str(roundi(v))

func _rates(y:float,total:float)->void:
	var step:=total/3.
	for i in 3:
		var mid:=step*(i+.5)
		var key:String=["down","up","ping"][i]
		var tint:=MINT if i==0 else (Color("82ccfc") if i==1 else AMBER)
		if i!=0:_line(step*i,y+5.,step*i,y+43.,DIV)
		var value:=_speed(key)
		_text(value,mid+(6 if i<2 else 0),y+23.,21,WHITE,true,1,step-27.)
		if i<2:
			var x:=mid-26.
			var v:=y+14.
			var signum:=1 if i==0 else -1
			_line(x,v-signum*7,x,v+signum*6,tint,2.2)
			_line(x,v+signum*6,x-4.1,v+signum*2,tint,2.1)
			_line(x,v+signum*6,x+4.1,v+signum*2,tint,2.1)
		var unit:="Mbit/s" if i<2 else "Ping · ms"
		_text(unit,mid,y+40.,12,SUB,true,1)

func _draw()->void:
	if stats.is_empty():return
	var db:=float(stats.get("db",-110))
	var colour:=MINT if db>=-67 else (AMBER if db>=-80 else CORAL)
	var id:=str(stats.get("ap","—")) if valid else "Aucun AP"
	var distance:="%.1f m"%float(stats.get("distance",0)) if valid else "— m"
	distance=distance.replace(".",",")
	var band:=str(stats.get("band","5 GHz"))
	var ch:="Canal %d" % int(stats.get("channel",0)) if valid else "Recherche"
	var provider:=str(stats.get("provider","FSB"))
	var db_text:=str(roundi(db)) if valid else "—"
	if small:
		var background:=StyleBoxFlat.new()
		background.bg_color=Color("0c222ff5")
		background.set_corner_radius_all(13)
		background.shadow_size=7
		background.shadow_color=Color("081d2b55")
		draw_style_box(background,Rect2(0,0,318,171))
		_text(id,16,26,16,WHITE,true,0,112)
		_text(band,139,25,14,SUB,true)
		_text(ch,301,25,14,SUB,true,2)
		_text(db_text,16,67,37,colour,true)
		_text("dBm",103,66,14,SUB,true)
		for i in 14:
			_box(17+i*9,78,6,5,colour if valid and signal_db>=-100+i*5.4 else DIV)
		_text(distance,193,63,17,WHITE,true,1)
		_target(Vector2(274,62),24.,colour)
		_line(14,91,304,91,DIV)
		_rates(95,318.)
		_line(14,143,304,143,DIV)
		_text(provider,16,162,13,SUB,true,0,177)
		var count:=int(stats.get("clients",0))
		_text((str(count)+" client"+("s" if count!=1 else "")) if valid else "—",301,162,13,WHITE,true,2,95)
		return
	draw_set_transform(Vector2.ZERO,0.,Vector2(2,2))
	_box(0,0,280,350,NIGHT)
	_dial()
	_box(0,136,280,33,DEEP)
	draw_circle(Vector2(16,153),4.+charge*2.,Color(colour,.22+charge*.15),true,-1,true)
	draw_circle(Vector2(16,153),3.,colour,true,-1,true)
	_text(id,27,158,16,WHITE,true,0,91)
	_text(band,150,158,14,SUB,true,1)
	_text(ch,267,158,14,WHITE,true,2,82)
	_text(db_text,13,220,53,colour,true,0,115)
	_text("dBm",127,216,17,WHITE,true)
	for i in 23:
		_box(16+i*7,231,5,9,colour if valid and signal_db>=-100+i*3.4 else DIV)
	_target(Vector2(224,205),31,colour)
	_text(distance,224,256,15,WHITE,true,1)
	_text("Vers la borne" if valid else "Hors de portée",16,258,14,SUB,true)
	_line(15,266,265,266,DIV)
	_rates(269,280.)
	_box(0,317,280,33,DEEP)
	_text(provider,13,339,15,WHITE,true,0,148)
	var clients:=int(stats.get("clients",0))
	_text((str(clients)+" client"+("s" if clients!=1 else "")) if valid else "—",266,339,15,SUB,true,2,96)

