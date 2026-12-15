extends CanvasLayer
var host
var cinema=preload("res://src/cinema.gd").new()
var story=preload("res://src/story.gd").new()
var lift:=0.
var vv:=0.
var absorbed:=0.
var on_ground:=true
var arm:=3.05
var zoom:=3.05
var motion:=0.
var facing:=0.
var sprint:=0.
var trail:=Vector3.ZERO
var last:=Vector3.ZERO
var starting:=true
var right_side:=1.
var shoulder:=1.
var stride:=0.
var delta_time:=.016
var net
var people=preload("res://src/people.gd").new()
var instrument=preload("res://src/meter.gd").new()
var waves
var third:=true
var meter_on:=false
var mode:=0
var live:=false
var route:Panel
var tools:Panel
var details:=false
var lines:Array=[]
var note:Label
var actions:Array=[]
var oldpos:=Vector3.ZERO
var first_forced:=false
var record_path:=""
var record_count:=0
var saved_time:=0.
var notice:Label
var ap_rig:=Node3D.new()
var rig_key:=""

func part(center:Vector3,h:float,r1:float,r2:float,c:String,lit:=false):
	var obj:=MeshInstance3D.new()
	var cyl:=CylinderMesh.new()
	cyl.height=h
	cyl.top_radius=r1
	cyl.bottom_radius=r2
	cyl.radial_segments=40
	var surface:=StandardMaterial3D.new()
	surface.albedo_color=Color(c)
	surface.roughness=.43
	if lit:
		surface.emission_enabled=true
		surface.emission=Color(c)
		surface.emission_energy_multiplier=2.9
	cyl.material=surface
	obj.mesh=cyl
	obj.position=center
	ap_rig.add_child(obj)

func access_points():
	ap_rig.visible=host.inside
	if not host.inside or rig_key==net.model_key:return
	rig_key=net.model_key
	for obj in ap_rig.get_children():obj.queue_free()
	var mount:float=host.explorer.walker.height
	for p in host.explorer.rf.sources:
		var pt:=Vector3(p.x,2.,p.y)
		part(pt+Vector3.UP*((mount-2.)*.5+.02),maxf(.02,mount-2.),.012,.012,"aebbbe")
		part(pt+Vector3.UP*.025,.026,.079,.102,"dce4eb")
		part(pt,.026,.102,.091,"f9faf8")
		part(pt-Vector3.UP*.018,.012,.091,.068,"e5ecee")
		part(pt-Vector3.UP*.025,.005,.043,.043,"18b7ff",true)
		part(pt-Vector3.UP*.028,.004,.035,.035,"eeeeec")

func build(main):
	layer=3
	host=main
	host.add_child(ap_rig)
	net=host.network
	host.add_child(people)
	people.build(host)
	host.add_child(cinema)
	cinema.build(host)
	host.add_child(story)
	story.build(host,self)
	host.add_child(instrument)
	instrument.build(host)
	if ResourceLoader.exists("res://src/waves.gd"):
		waves=load("res://src/waves.gd").new()
		host.add_child(waves)
		waves.build(host)
	var ui=host.hud
	tools=ui.box(self,0,0,444,89,"0f2937f2",12,true)
	for i in 4:
		actions.append(ui.button(tools,"",9+107*i,9,102,32,control.bind([KEY_M,KEY_V,KEY_B,KEY_N][i]),13))
	note=ui.label(tools,"",15,47,415,34,13,"b6d7df",true)
	route=ui.box(self,24,140,352,350,"102836f5",14,true)
	ui.label(route,"DIAGNOSTIC    /    SIMULATION",17,11,318,20,14,ui.MINT,true)
	for i in 10:
		lines.append(ui.label(route,"",17,37+i*29,319,26,14,"f1f8fc" if i not in [3,6,9] else "fdd494",i in [0,3,6,9]))
	notice=ui.label(self,"",0,0,632,38,15,"152e3b",true,true)
	notice.add_theme_stylebox_override("normal",ui.style("b6f6e4",7,true))
	notice.hide()
	route.hide()
	hide()

func control(k:int)->bool:
	match k:
		KEY_M:
			third=not third
			meter_on=not third
		KEY_V: mode=(mode+1)%4
		KEY_B: net.change_access()
		KEY_N: net.change_load()
		KEY_K:
			instrument.sound=not instrument.sound
			if instrument.sound: meter_on=true
		KEY_R: net.lock()
		KEY_J: details=not details
		KEY_SPACE:
			if on_ground and absorbed<.027:
				vv=3.05 if host.inside else 3.72
				on_ground=false
		KEY_L:
			if not host.inside:cinema.time_of_day(cinema.look+1)
		KEY_Q: return false
		KEY_CAPSLOCK:right_side*=-1.
		KEY_H: meter_on=not meter_on
		KEY_X:
			record()
			story.sample()
		KEY_F:
			if host.inside:
				host.explorer.rf.band=not host.explorer.rf.band
				host.hud.choose_band(host.explorer.rf.band)
			else:
				host.hud.toggle_band()
				host.explorer.rf.band=host.radio.ghz5
		_: return false
	return true

func record():
	if net.stats.is_empty():return
	var s:Dictionary=net.stats
	var file:FileAccess
	var where:="Campus"
	var lv:="sol"
	if host.inside:
		where=str(host.explorer.fl.building)+" / "+str(host.explorer.walker.current_room())
		lv=str(int(host.explorer.fl.level))
	if record_path=="":
		record_path="user://FSB_"+Time.get_datetime_string_from_system().replace(":","-")+".csv"
		file=FileAccess.open(record_path,FileAccess.WRITE)
		if file:
			file.store_csv_line(["Heure","Emplacement simulé","Niveau","x_m","y_local_m","z_m","AP","Canal","Bande","dBm","Distance_m","Accès","Clients AP","Clients actifs","Desc_Mbps","Mont_Mbps","RTT_ms","Câble","État"],";")
	else:
		file=FileAccess.open(record_path,FileAccess.READ_WRITE)
		if file:file.seek_end()
	if not file:return
	var p:Vector3=net.receiver
	var row:=[Time.get_datetime_string_from_system(),where,lv,snappedf(p.x,.01),snappedf(p.y,.01),snappedf(p.z,.01),s.ap,s.channel,s.band,roundi(s.db),snappedf(s.distance,.1),s.provider,s.clients,net.total_active,snappedf(s.down,.001),snappedf(s.up,.001),snappedf(s.ping,.1),s.profile.cable,s.bottleneck]
	var result:=PackedStringArray()
	for v in row:result.append(str(v))
	file.store_csv_line(result,";")
	file.close()
	record_count+=1
	saved_time=3.
	notice.text="Relevé simulé %d    /    %%APPDATA%%\\FSB Signal\\%s" % [record_count,record_path.get_file()]

func hud_update(dt:float,perspective:bool):
	var d:Dictionary=net.stats
	if d.is_empty():return
	var screen:=get_viewport().get_visible_rect().size
	var indoor:bool=host.inside
	tools.position=Vector2(screen.x-466,72 if indoor else 23)
	route.position=Vector2(22,117 if indoor else 138)
	if indoor:
		host.explorer._walk_info.text="%s    ·    %s    ·    %d dBm    ·    %s" % [d.band,d.ap,roundi(d.db),"Ouvert" if host.explorer.rf.opened else "Fermé"]
	else:
		host.walk.signal_label.text="%s   /   %s    ·    %d dBm   ·   %s" % [d.band,d.ap,roundi(d.db),"verrouillé" if net.locked!="" else "estimé"]
	actions[0].text="M   "+("En main" if third else "Avatar")
	actions[1].text=["V   Ondes","V   Source","V   Réseau","V   Onde λ"][mode]
	actions[2].text="B   Accès"
	actions[3].text="N   Charge"
	host.hud.color_button(actions[1],mode!=0)
	note.text="J   Détails     K   Clics "+("on" if instrument.sound else "off")+"     R   "+("Libérer" if net.locked!="" else "Fixer")+"     X   Relevé     H   Sonde\n"+net.loads[net.load_id]+"    ·    "+str(net.total_active)+" actifs    ·    "+str(d.provider)+"    /    simulation"
	route.visible=details
	notice.position=Vector2((screen.x-632.)*.5,screen.y-141.)
	saved_time-=dt
	notice.visible=saved_time>0
	if details:
		var q:Dictionary=d.profile
		var isp:Dictionary=net.providers[net.provider_index]
		var values=[
			d.ap+"    ·    canal "+str(d.channel)+"    ·    20 MHz",
			"PIRE %d dBm    /    retour %.0f dBm" % [d.tx,d.up_db],
			"%s    /    %s    /    VLAN %d" % [q.ip,q.cable,q.vlan],
			"%s   p.%d    →    AGG-09    →    GW-09" % [q.sw,q.port] if q.port!=0 else "Essai virtuel sans port attribué",
			"%d clients sur cet AP    ·    %d bascules" % [d.clients,net.handovers],
			"Charge co-canal   %.2f    ·    %d clients WAN" % [d.busy,net.total_active],
			"%s   ·   %.1f / %.1f Mbit/s" % [isp.name,isp.down,isp.up],
			"↓ %.3f    ↑ %.3f Mbit/s    ·    %.0f ms" % [d.down,d.up,d.ping] if d.live else "Aucun flux de données",
			"Accès simulé    ·    "+("nPerf TN 2025" if net.provider_index>=2 and net.provider_index<9 else "scénario indicatif"),
			"Limite    /    "+d.bottleneck]
		for j in values.size():lines[j].text=values[j]

func clear_line(p:Vector2,q:Vector2)->bool:
	if host.inside:
		var walker=host.explorer.walker
		if not Geometry2D.is_point_in_polygon(q,walker._outline):return false
		for b in walker._barriers:
			if Geometry2D.segment_intersects_segment(p,q,Vector2(b.x,b.y),Vector2(b.z,b.w))!=null:return false
		if not walker._opened:
			for b in walker._openings:
				if Geometry2D.segment_intersects_segment(p,q,Vector2(b.x,b.y),Vector2(b.z,b.w))!=null:return false
		return true
	return host.walk.allowed(q)

func reset_motion():
	starting=true
	absorbed=0.
	vv=0.
	lift=0.
	motion=0.
	on_ground=true
	trail=Vector3.ZERO

func hits_person(q:Vector2)->bool:
	if not live or starting or not people.has_method("blocked"):return false
	if not people.blocked(q,.48 if not host.inside else .36):return false
	var current:Vector2=host.explorer.walker.pos if host.inside else host.walk.point
	var best:=1.
	for pt in people.users:
		var person:=Vector2(pt.x,pt.z)
		if q.distance_squared_to(person)<.32 and q.distance_squared_to(person)<current.distance_squared_to(person):return true
	return false

func follow_camera(body:Vector3,heading:float,pitch:float)->bool:
	var cam:Camera3D=host.camera
	var indoor:bool=host.inside
	var behind:=Vector3(sin(heading),0,cos(heading))
	var side:=Vector3(cos(heading),0,-sin(heading))
	var dt:=delta_time
	var forced:bool=story.cinematic()
	if forced:
		story.frame_camera(body,facing)
		return true
	if not third:
		cam.position.y+=lift-absorbed
		cam.fov=lerpf(cam.fov,67.+sprint*5.,1.-exp(-dt*8.))
		return false
	var p:=Vector2(body.x,body.z)
	var desired:=minf(zoom,2.04) if indoor else zoom+sprint*.58
	var available:=0.
	shoulder=lerpf(shoulder,right_side,1.-exp(-dt*8.))
	var off:=behind*desired+side*shoulder*(.28 if indoor else .47)
	for i in range(1,13):
		var t:=float(i)/12.
		if not clear_line(p,p+Vector2(off.x,off.z)*t):break
		available=t
	arm=minf(lerpf(arm,desired*available,1.-exp(-dt*8.)),desired*available)
	if arm<.66:
		cam.position.y+=lift-absorbed
		cam.fov=66.
		return false
	var reach:=arm/desired
	var breath:=sin(stride*.5)*.013*minf(1.,motion)
	var eye:=body+Vector3.UP*(1.35-.24*lift-absorbed+breath)
	var vertical:=clampf(.48-pitch*1.72,-.67,1.06 if indoor else 1.7)
	var target:=eye+off*reach+Vector3.UP*vertical*reach
	var ripple:=trail.limit_length(.22)*reach
	if reach>.98 and clear_line(p,Vector2(target.x+ripple.x,target.z+ripple.z)):target+=ripple
	target.y=clampf(target.y,.36,host.explorer.walker.height-.18 if indoor else 5.)
	cam.position=target
	cam.look_at(eye-behind*1.45+Vector3.UP*(pitch*2.-.46)+side*.48*shoulder)
	cam.rotate_object_local(Vector3.BACK,clampf(trail.dot(side)*.065,-.019,.019))
	cam.fov=lerpf(cam.fov,(61. if indoor else 52.)+sprint*9.,1.-exp(-dt*7.))
	return true

func integrate(dt:float,body:Vector3,heading:float)->Vector3:
	if starting or last.distance_squared_to(body)>3.:
		reset_motion()
		starting=false
		facing=heading
		last=body
	var velocity:Vector3=(body-last)/maxf(dt,.001)
	last=body
	var vel:=velocity.length()
	motion=lerpf(motion,vel,1.-exp(-dt*15.))
	stride+=motion*dt*5.6
	trail=trail.lerp(-velocity*.053,1.-exp(-dt*9.))
	sprint=lerpf(sprint,clampf((motion-2.)*.4,0.,1.),1.-exp(-dt*7.))
	if vel>.17:
		facing=rotate_toward(facing,atan2(-velocity.x,-velocity.z),dt*(9. if on_ground else 4.))
	elif meter_on or not third:facing=rotate_toward(facing,heading,dt*4.)
	if story.talking and not story.peer.is_empty():
		var v:Vector3=story.peer.position-body
		facing=rotate_toward(facing,atan2(-v.x,-v.z),dt*6.)
	absorbed=move_toward(absorbed,0.,dt*.51)
	if not on_ground:
		var gravity:=10.65
		lift+=vv*dt-.5*gravity*dt*dt
		vv-=gravity*dt
		if lift<=0 and vv<0:
			absorbed=.083
			lift=0.
			vv=0.
			on_ground=true
	body.y=lift
	return body

func tick(dt:float):
	var playing:bool=host.walk.live or (host.inside and host.explorer.walking)
	if not playing:
		if live:
			hide()
			ap_rig.hide()
			people.tick(dt,false,false,Vector3.ZERO,0.,false)
			instrument.tick(dt,false,false,{})
			if waves:waves.tick(dt,0,Vector3.ZERO,[],{})
			net.locked=""
			net.assoc=""
			net.model_key=""
			story.stop()
			cinema.reset()
			live=false
		return
	if not live:
		live=true
		show()
	dt=clampf(dt,.0001,.08)
	delta_time=dt
	var cam:Camera3D=host.camera
	var heading:=cam.rotation.y
	var pitch:=cam.rotation.x
	var body:=integrate(dt,Vector3(cam.position.x,0.,cam.position.z),heading)
	var was_third:=follow_camera(body,heading,pitch)
	first_forced=third and not was_third
	var featured:bool=story.cinematic() or story.help
	if people.has_method("player_motion"):
		people.player_motion(not on_ground,vv)
		people.holstered=featured or not meter_on
	people.tick(dt,true,host.inside,body,facing,was_third)
	if story.cast_index>0 and story.qa:
		var person:Dictionary=people._actors[story.cast_index-1]
		person.body.visible=true
		person.body.position=people._hero.body.position
		person.body.rotation=people._hero.body.rotation
		people._hero.body.hide()
		person.gaze=0.
		people._pose(person,dt,0.,false)
		cam.position.y+=float(person.height)-1.69
	net.tick(dt,host.inside,body,heading,people.users)
	access_points()
	cinema.tick(dt,host.inside,story.cinematic(),story.shot_distance)
	story.tick(dt,body,heading)
	var lab:bool=(meter_on or details or mode!=0) and not featured
	if waves:waves.tick(dt,mode if not featured else 0,net.receiver,net.emitters,net.stats)
	instrument.tick(dt,meter_on and not featured,was_third,net.stats)
	hud_update(dt,was_third)
	tools.visible=lab
	route.visible=lab and details
	if host.inside:
		host.explorer._walk_panel.visible=lab
		host.explorer._walk_tip.hide()
		host.explorer._walk_exit.visible=lab
	else:
		host.walk.head.visible=lab
		host.walk.cross.visible=lab and not third
		host.walk.foot.hide()
		host.walk.info.hide()
