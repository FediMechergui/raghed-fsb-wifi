extends Node
## Multi-storey handheld propagation and airtime estimate. All geometry in m.
## One shared set of 47 logical ports. Edited floor tests are local overrides.
var host
var providers:Array
var profiles:Dictionary
var provider_index:=0
var load_id:=1
var loads:=["Seule en ligne", "Passants", "Cours · 420", "Pointe · 2 768"]
var emitters:Array=[]
var stats:Dictionary={}
var base:=0.0
var indoors:=false
var ghz5:=true
var model_key:=""
var floors:Array=[]
var sources:Array=[]
var lookup:Dictionary={}
var sectors:Array=[]
var assoc:=""
var locked:=""
var active_count:=0
var previous_band:=true
var peer_timer:=0.0
var sample_timer:=0.0
var users_per_ap:Dictionary={}
var links:Array=[]
var handovers:=0
var switch_delay:=0.0
var receiver:=Vector3.ZERO
var total_active:=1
var wall_test:=false
var previous_building:=""
const CUTOFF=-88.0

func build(home):
	host=home
	providers=JSON.parse_string(FileAccess.get_file_as_string("res://data/providers.json"))
	profiles=JSON.parse_string(FileAccess.get_file_as_string("res://data/profiles.json"))
	var data=JSON.parse_string(FileAccess.get_file_as_string("res://data/floors.json"))
	for f in data:
		var p:=PackedVector2Array()
		for q in f.outline:p.append(Vector2(q[0],q[1]))
		var b:=Rect2(p[0],Vector2.ZERO)
		for q in p:b=b.expand(q)
		var edges:=PackedVector4Array()
		var weight:=PackedFloat32Array()
		for wall in f.walls:
			edges.append(Vector4(wall[0],wall[1],wall[2]-wall[0],wall[3]-wall[1]))
			weight.append({"exterior":15.,"window":3.,"door":-1.,"entrance":-1.,"interior":5.}.get(wall[4],5.))
		var h:=float(f.height)*float(f.level)
		floors.append({"rect":b,"poly":p,"height":h,"top":h+float(f.height),"walls":edges,"weight":weight,"building":f.building,"level":int(f.level)})
	print("RF · ",profiles.size()," profils, ",providers.size()," accès, ",floors.size()," plateaux")

func change_access():
	provider_index=(provider_index+1)%providers.size()
	sample_timer=0.
func change_load():
	load_id=(load_id+1)%loads.size()
	peer_timer=0.
	sample_timer=0.
func lock():
	locked=assoc if locked=="" else ""
	sample_timer=0.

func add_source(id:String,pt:Vector3,profile:Dictionary,ext:bool):
	var a={"id":id,"pos":pt-Vector3.UP*base,"channel":int(profile.channel5 if ghz5 else profile.channel24),"ext":ext,"profile":profile,"db":-110.}
	lookup[id]=a
	sources.append(a)

func prepare():
	var r=host.radio
	var ex=host.explorer
	var nextband:bool=ex.rf.band if indoors else r.ghz5
	var key:String=str(r.active)+str(r.foliage)+str(r.eirp)+str(r.scenario)+str(nextband)+str(indoors)
	if indoors:key+=str(ex.fl.building)+"/"+str(ex.fl.level)+str(ex.rf.sources)+str(ex.rf.opened)
	if model_key==key: return
	model_key=key
	ghz5=nextband
	base=0.
	lookup.clear()
	sources.clear()
	wall_test=indoors and ex.fl.building=="PHY"
	var prefix:=""
	if indoors:
		base=float(ex.fl.height)*float(ex.fl.level)
		prefix="IN-"+str(ex.fl.building)+"-"+str(int(ex.fl.level))
	if not wall_test:
		for id in profiles:
			if not id.begins_with("IN-") or id==prefix:continue
			var p=profiles[id].pt
			add_source(id,Vector3(p[0],p[1],p[2]),profiles[id],false)
		for i in r.aps.size():
			if not r.active[i]:continue
			var a=r.aps[i]
			add_source(a.id,Vector3(a.x,3.,a.z),profiles[a.id],true)
	if indoors:
		var parent:Dictionary=profiles.get(prefix,{"channel24":1,"channel5":36,"sw":"Hors pilote","port":0,"cable":"Essai","ip":"—","vlan":0})
		for i in ex.rf.sources.size():
			var q:Vector2=ex.rf.sources[i]
			var id:String=prefix if i==0 and not wall_test else "TEST-"+str(i+1)
			var v=parent if id==prefix else {"channel24":[1,6,11][i%3],"channel5":[36,40,44,48][i%4],"sw":"Hors pilote","port":0,"cable":"Essai","ip":"—","vlan":0}
			add_source(id,Vector3(q.x,2.+base,q.y),v,false)
	active_count=sources.size()
	if not lookup.has(locked):locked=""
	if not lookup.has(assoc):assoc=""
	users_per_ap.clear()
	peer_timer=0.
	sample_timer=0.

func attenuation(a:Vector3,b:Vector3)->float:
	var p:=Vector2(a.x,a.z)
	var d:=Vector2(b.x-a.x,b.z-a.z)
	var area:=Rect2(p,Vector2.ZERO).expand(p+d).grow(.02)
	var low:=minf(a.y,b.y)
	var high:=maxf(a.y,b.y)
	var dy:=b.y-a.y
	var loss:=0.
	for s in floors:
		if high<s.height or low>=s.top or not area.intersects(s.rect):continue
		if low<s.height and high>=s.height and s.height>.01:
			if Geometry2D.is_point_in_polygon(p+d*((s.height-a.y)/dy),s.poly):loss+=20.
		var lines:PackedVector4Array=s.walls
		var weights:PackedFloat32Array=s.weight
		for j in lines.size():
			var e:=lines[j]
			var det:=d.x*e.w-d.y*e.z
			if absf(det)<.000001:continue
			var dx:=e.x-p.x
			var dz:=e.y-p.y
			var t:=(dx*e.w-dz*e.z)/det
			if t<=.00001 or t>=.99999:continue
			var y:=a.y+dy*t
			if y<s.height or y>=s.top:continue
			var v:=(dx*d.y-dz*d.x)/det
			if v<0 or v>=1:continue
			var w:=weights[j]
			if w<0:
				w=0. if indoors and host.explorer.rf.opened and host.explorer.fl.building==s.building and host.explorer.fl.level==s.level else 5.
			loss+=w
			if loss>78.:return loss
	return loss

func at_point(pt:Vector3,ap_id:String)->float:
	if not lookup.has(ap_id):return -120.
	var a:Dictionary=lookup[ap_id]
	var r=host.radio
	var tx:float=float(r.eirp) if ghz5 else float(r.eirp)-7.
	if wall_test:
		var ia:int=maxi(0,int(ap_id.get_slice("-",1))-1)
		return host.explorer.rf.ray_db(Vector2(pt.x,pt.z),host.explorer.rf.sources[ia])+tx-20.
	var source:Vector3=a.pos
	var distance:=maxf(1.,pt.distance_to(source))
	var path:=32.45+20.*log(5.2 if ghz5 else 2.4)/log(10.)+22.*log(distance)/log(10.)
	if a.ext and not indoors and pt.y>=0. and pt.y<=3.5:
		var x:=floori(pt.x+r.W*.5)
		var z:=floori(pt.z+r.H*.5)
		if x>=0 and z>=0 and x<r.W and z<r.H:
			var k:int=x+r.W*z
			if r.layers[k]:
				var idx:=int(ap_id.right(2))-1
				var pos:int=(idx*2+1)*r.N+k
				return tx-20.+(0. if ghz5 else 7.)-float(r.layers[pos])-(float(r.layers[pos+r.N]) if r.foliage else 0.)
	var shift:=Vector3.UP*base
	return tx-path-attenuation(source+shift,pt+shift)

func peer_update(peers:Array):
	users_per_ap.clear()
	links.clear()
	total_active=1
	if load_id==0:return
	for idx in peers.size():
		var p:Vector3=peers[idx]
		var best:float=CUTOFF
		var winner:=""
		var top:Array=[]
		for a in sources:
			var dist:float=a.pos.distance_squared_to(p+Vector3.UP*1.4)
			if dist>4900.:continue
			var n=0
			while n<top.size() and dist>top[n][0]:n+=1
			if n>=5:continue
			top.insert(n,[dist,a.id])
			if top.size()>5:top.pop_back()
		for item in top:
			var val:=at_point(p+Vector3.UP*1.4,item[1])
			if val>best:
				best=val
				winner=item[1]
		if winner!="":
			links.append([idx,p,winner])
			users_per_ap[winner]=int(users_per_ap.get(winner,0))+1
			total_active+=1
	if load_id>=2:
		var goal:=420 if load_id==2 else 2768
		var add:=maxi(0,goal-total_active)
		for i in sources.size():
			var id=sources[i].id
			users_per_ap[id]=int(users_per_ap.get(id,0))+floori(float(add)/sources.size())+int(i<add%sources.size())
		total_active+=add

func estimate(db:float,peers:int,ch_load:float)->float:
	# Illustrative two-stream, 20 MHz client. This estimates one direction at a time.
	var snr:=db+94.0
	var phy:=clampf((pow(2.,minf(snr/12.,3.2))-1.)*37.,1.,287.)
	return phy*.56/(1.+ch_load)/maxi(1,peers)

func refresh():
	var all:Array=[]
	for a in sources:
		if a.pos.distance_squared_to(receiver)>16900. and a.id!=locked and not a.ext:continue
		a.db=at_point(receiver,a.id)
		all.append(a)
	all.sort_custom(func(a,b):return a.db>b.db)
	if all.is_empty():
		for a in sources:
			a.db=at_point(receiver,a.id)
			all.append(a)
		if all.is_empty():return
	var top=all[0]
	var old:=assoc
	if locked!="":top=lookup[locked]
	elif assoc!="" and lookup.has(assoc):
		var prev=lookup[assoc]
		if all.has(prev) and prev.db>=CUTOFF and prev.db>top.db-4.:top=prev
	if old!="" and top.id!=old:
		handovers+=1
		switch_delay=.19
	assoc=top.id
	emitters=[top]
	var stress:=0.
	for a in all:
		if a.id==assoc:continue
		if emitters.size()<4 and a.db> -94.:emitters.append(a)
		if a.channel==top.channel and a.db> -82.:
			var u:=int(users_per_ap.get(a.id,0))
			stress+=clampf((float(a.db)+82.)/21.,.0,1.)*(.03+.65*float(u)/(u+3.))
	var rssi:=float(top.db)
	var win=providers[provider_index]
	var count:=1+int(users_per_ap.get(top.id,0))
	var updb:=rssi-(5. if ghz5 else 1.)-float(host.radio.eirp-20)
	var good:=rssi>=CUTOFF and updb>=CUTOFF-3.
	var local_down:=estimate(rssi,count,stress)
	var local_up:=estimate(updb,count,stress)*.93
	var wand:=minf(940.,win.down)/maxi(total_active,1)
	var wanu:=minf(940.,win.up)/maxi(total_active,1)
	var ping:=float(win.rtt)+2.+clampf((-62.-rssi)*1.18,0.,45.)+minf(140.,(count-1)*1.45+stress*8.+(total_active-1)*.13)
	var bottleneck:="Accès Internet" if wand<local_down else "Radio / partage"
	var service:=good and switch_delay<=0.
	stats={"db":maxf(-110.,rssi),"ap":top.id,"channel":int(top.channel),"distance":receiver.distance_to(top.pos),
	"band":"5 GHz" if ghz5 else "2,4 GHz","provider":win.name,"clients":count,"bearing":0.,
	"down":minf(wand,local_down) if service else 0.,"up":minf(wanu,local_up) if service else 0.,
	"ping":ping if service else 0.,"profile":top.profile,"bottleneck":bottleneck if service else ("Itinérance" if good else "Hors liaison"),
	"up_db":updb,"busy":stress,"live":service,"tx":host.radio.eirp-(0 if ghz5 else 7)}

func tick(delta:float,indoor:bool,body:Vector3,heading:float,peers:Array):
	indoors=indoor
	receiver=body+Vector3.UP*1.45
	prepare()
	peer_timer-=delta
	sample_timer-=delta
	switch_delay=maxf(0.,switch_delay-delta)
	if peer_timer<=0.:
		peer_update(peers)
		peer_timer=1.3
		sample_timer=0.
	if sample_timer<=0.:
		refresh()
		sample_timer=.14
	if not emitters.is_empty():
		var v:Vector3=emitters[0].pos-receiver
		stats.bearing=wrapf(atan2(v.x,-v.z)+heading,-PI,PI)
		stats.distance=v.length()

