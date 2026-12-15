extends CanvasLayer
## Raghed · Après les cours
var host
var field
var intro:=true
var elapsed_intro:=0.
var cast_index:=0
var sound
var ui=preload("res://src/journal.gd").new()
var speaker:=""
var caption:=""
var subtitle_time:=0.
var peer:Dictionary={}
var near:Dictionary={}
var talking:=false
var queue:Array=[]
var cooldown:=4.
var pause_gap:=0.
var last_voice:=-2
var previous_topic:=-1
var mood:=0
var help:=false
var portrait:=false
var hidden:=false
var outfit:=0
var style:=0
var body:=Vector3.ZERO
var heading:=0.
var shot_distance:=1.75
var photo_angle:=.26
var photo_radius:=2.12
var photo_height:=1.53
var toast:=""
var ttl:=0.
var stage:=0
var goal:=Vector2.ZERO
var prompt:=""
var task:=""
var title:=""
var timer:=0.
var walk_clock:=0.
var last_area:=""
var area:=""
var hint_clock:=0.
var speech:=true
var route_visible:=true
var survey_a:Dictionary={}
var survey_b:Dictionary={}
var rng:=RandomNumberGenerator.new()
var qa:=false
var snapshotting:=false
var return_point:=Vector2.ZERO
var return_heading:=0.
var room_id:=""
var music_on:=true
var score:Array=[]
var drum_intensity:=0.
var level:=0.
var choice:=false
var last_side:=0
var friends:Dictionary={}
var circle:=MeshInstance3D.new()
var combo_clock:=0.
var start_case:=false
var indoor_time:=0
var flash_msg:=""
var flash_clock:=0.
var quest_chat:=false
var track:PackedVector2Array=[]
var lap:=-1
var elapsed:=0.
var record:=0.
var lap_valid:=true
var context:=""
var remember:="user://raghed.save"
var tone:AudioStreamPlayer
var old_mouse:=0
var locked_pose:=0.
var photo_kind:=0
var wait_result:=false
var mood_delay:=0.

func build(h,f):
	layer=7
	host=h
	field=f
	qa="--bench" in OS.get_cmdline_user_args() or "--episode" in OS.get_cmdline_user_args() or "--field" in OS.get_cmdline_user_args() or "--capture" in OS.get_cmdline_user_args()
	intro=not qa
	rng.randomize()
	if ResourceLoader.exists("res://src/soundscape.gd"):
		sound=load("res://src/soundscape.gd").new()
		host.add_child(sound)
		sound.build(host)
	for theme in ["sillage","sillage_pulse"]:
		var sound_track:=AudioStreamPlayer.new()
		var track_ogg:AudioStreamOggVorbis=load("res://assets/audio/"+theme+".ogg")
		track_ogg.loop=true
		sound_track.stream=track_ogg
		sound_track.volume_db=-80.
		add_child(sound_track)
		score.append(sound_track)
	var tor:=TorusMesh.new()
	tor.inner_radius=1.5
	tor.outer_radius=1.61
	var sign:=StandardMaterial3D.new()
	sign.emission_enabled=true
	sign.emission=Color("ffb948")
	sign.emission_energy_multiplier=1.1
	sign.albedo_color=Color("ff943e")
	tor.material=sign
	circle.mesh=tor
	circle.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(circle)
	circle.hide()
	tone=AudioStreamPlayer.new()
	add_child(tone)
	add_child(ui)
	ui.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ui.build(self)
	if not qa and FileAccess.file_exists(remember):
		var saved=JSON.parse_string(FileAccess.get_file_as_string(remember))
		if saved is Dictionary:
			stage=clampi(int(saved.get("stage",0)),0,4)
			outfit=posmod(int(saved.get("outfit",0)),6)
			style=posmod(int(saved.get("style",0)),3)
			record=float(saved.get("best",0.))
			music_on=saved.get("music",true)
			friends=saved.get("friends",{})
			survey_a=saved.get("first",{})
			survey_b=saved.get("second",{})
			speech=saved.get("audio",true)
			if field.people.has_method("customize"):field.people.customize(outfit,style)
			if sound:sound.set_enabled(speech)
	if stage in [1,2,3]:set_case()
	# Loop through six accessible locations around the courtyard.
	for p:Vector2 in [Vector2(-8,41),Vector2(-17,45),Vector2(-28,42),Vector2(-34,27),Vector2(-23,27),Vector2(-12,29)]:
		for i in 100:
			var found:=p+Vector2.from_angle(i*2.4)*(.13*i)
			if host.walk.allowed(found):
				track.append(found)
				break
	hide()

func save():
	if qa:return
	var file:=FileAccess.open(remember,FileAccess.WRITE)
	if file:file.store_string(JSON.stringify({"stage":stage,"style":style,"outfit":outfit,"best":record,"first":survey_a,"second":survey_b,"audio":speech,"music":music_on,"friends":friends}))

func chime(complete:=false):
	if not speech:return
	var wav:=AudioStreamWAV.new()
	var raw:=PackedByteArray()
	var notes:=[493.88,659.26,739.99,987.77] if complete else [554.37,830.61]
	raw.resize(25200 if complete else 15840)
	for t in raw.size()>>1:
		var v:=0.
		for i in notes.size():
			var x:=t/22050.-i*.083
			if x>0.:
				v+=(sin(x*notes[i]*TAU)+sin(x*notes[i]*TAU*2.003)*.18)*exp(-x*12.)*minf(x*180.,1.)
		raw.encode_s16(t*2,roundi(v*3100.))
	wav.format=AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate=22050
	wav.data=raw
	tone.stream=wav
	tone.play()

func announce(t:String,d:=2.6):
	toast=t
	ttl=d

func cinematic()->bool:
	return intro or talking or portrait

func still()->bool:
	return intro or talking or portrait or help or wait_result

func clear_voice():
	if sound:sound.stop_voice()
	if last_voice!=-2 and field.people.has_method("speaking"):field.people.speaking(last_voice,false)
	last_voice=-2
	subtitle_time=0.
	caption=""
	speaker=""

func end_chat(accept:=false):
	if not talking:return
	clear_voice()
	talking=false
	queue.clear()
	if field.people.has_method("talk_to"):field.people.talk_to(-1)
	if accept and peer.has("name"):
		friends[peer.name]=1+int(friends.get(peer.name,0))
		if not quest_chat:announce("Conversation terminée    /    "+str(peer.name))
		save()
	if quest_chat and accept:
		stage=1
		route_visible=true
		set_case()
		announce("Dossier ouvert    /    420 connexions simulées",3.5)
		chime()
		save()
	quest_chat=false
	choice=false
	cooldown=5.
	peer={}

func set_case():
	field.net.load_id=2
	field.net.provider_index=2
	field.net.peer_timer=0.
	field.net.sample_timer=0.
	field.net.locked=""

func stop():
	intro=false
	hide()
	circle.hide()
	for player in score:player.stop()
	if sound:sound.tick(0.,false,false,Vector3.ZERO)
	end_chat()
	clear_voice()
	portrait=false
	help=false
	wait_result=false
	hidden=false
	if lap>=0:lap=-1

func begin_chat(ask:=false):
	if lap>=0:return
	if near.is_empty():
		announce("Approchez-vous d’une personne pour lui parler.")
		return
	clear_voice()
	peer=near.duplicate()
	talking=true
	quest_chat=stage==0 and route_visible and not ask and lap<0
	choice=ask
	if field.people.has_method("talk_to"):field.people.talk_to(int(peer.id))
	if choice:queue=[]
	elif quest_chat:queue=["hero_scan","scan","hero_find"]
	else:
		var choices:=["measure","class","library","wifi"]
		var i:=rng.randi_range(0,3)
		if i==previous_topic:i=(i+1)%4
		previous_topic=i
		queue=["hero_"+choices[i],choices[i],"hero_thanks","bye"]
	pause_gap=.08
	chime()

func line(id:String):
	var hero:=id.begins_with("hero_")
	var pos:Vector3=body if hero else peer.position
	var female:bool=hero or peer.female
	var length:=2.55
	if sound:
		sound.voice_shift=1.0 if hero else .963+.014*posmod(int(peer.id)*3,7)
		length=sound.say(id,pos,female) if speech else sound.duration_for(id,female)
		caption=sound.text_for(id)
	else:
		caption={"hero_scan":"Je peux vous aider ?","scan":"On perd la connexion en E012. Tu peux vérifier le réseau ?","hero_find":"Je vais comparer avec la cour.","hero_done":"Voilà, j’ai les deux relevés !"}.get(id,"Bonjour !")
	speaker="Raghed" if hero else peer.name
	last_voice=-1 if hero else int(peer.id)
	if field.people.has_method("speaking"):field.people.speaking(last_voice,true)
	subtitle_time=maxf(1.35,length+.12)
	pause_gap=.19

func smalltalk(dt:float):
	if subtitle_time>0.:
		subtitle_time-=dt
		if subtitle_time<=0:clear_voice()
		return
	if talking:
		if choice:return
		pause_gap-=dt
		if pause_gap<=0.:
			if queue.is_empty():end_chat(true)
			else:line(queue.pop_front())
		return
	cooldown-=dt
	if not sound or not speech or cooldown>0 or still() or not field.people.has_method("nearest_npc"):return
	var p:Dictionary=field.people.nearest_npc(body,6.6)
	if p.is_empty() or not can_see(p.position):return
	sound.voice_shift=.963+.014*posmod(int(p.id)*3,7)
	var id:String=sound.chatter(p.position,p.female)
	if id!="":
		last_voice=int(p.id)
		if field.people.has_method("speaking"):field.people.speaking(last_voice,true)
		speaker=p.name
		caption=sound.text_for(id)
		subtitle_time=maxf(1.25,sound.duration_for(id,p.female)+.14)
		cooldown=rng.randf_range(11.,24.)

func can_see(pt:Vector3)->bool:
	var p:=Vector2(body.x,body.z)
	var q:=Vector2(pt.x,pt.z)
	if host.inside:return field.clear_line(p,q)
	for i in range(1,5):
		var v:=p.lerp(q,i*.2)
		for j in host.walk.blocks.size():
			if host.walk.boxes[j].has_point(v) and Geometry2D.is_point_in_polygon(v,host.walk.blocks[j]):return false
	return true

func frame_camera(pos:Vector3,facing:float):
	var cam:Camera3D=host.camera
	var front:=Vector3(-sin(facing),0.,-cos(facing))
	var target:=pos+Vector3.UP*lerpf(1.55,.94,smoothstep(1.,3.1,photo_radius))
	var aim:=target
	var location:=pos+front.rotated(Vector3.UP,photo_angle)*photo_radius+Vector3.UP*photo_height
	var fov:=32.
	if intro:
		var f:=smoothstep(2.45,5.84,elapsed_intro)
		var home:=smoothstep(3.8,5.84,elapsed_intro)
		var reveal:=smoothstep(.0,3.,elapsed_intro)
		var angle:=lerpf(.39,.072,reveal)+PI*f
		var r:=lerpf(1.06+reveal*.58,3.05,f)
		var lateral:=Vector3(cos(facing),0.,-sin(facing))
		location=pos+front.rotated(Vector3.UP,angle)*r+Vector3.UP*lerpf(1.60,1.69,f)+lateral*.47*home
		var center:=pos+Vector3.UP*lerpf(1.535,.98,f)+front*1.45*home
		var right:Vector3=(center-location).cross(Vector3.UP).normalized()
		aim=center+right*lerpf(-.175*r,.48,home)
		fov=lerpf(32.,52.,f)
		shot_distance=location.distance_to(pos+Vector3.UP*1.54)
		cam.position=location
		cam.fov=fov
		cam.look_at(aim)
		return
	if talking and not peer.is_empty():
		var other:Vector3=peer.position
		var delta:Vector3=other-pos
		var forward:=Vector3(delta.x,0.,delta.z).normalized()
		var side:=forward.cross(Vector3.UP)
		var hero:=last_voice==-1
		var eyes:Vector3=other+Vector3.UP*float(peer.height)*.84
		var me:=pos+Vector3.UP*1.39
		aim=me.lerp(eyes,.09 if hero else .91)
		var distance:=clampf(delta.length()*.39,.96,1.29)
		var between:=me.lerp(eyes,.59 if hero else .41)
		location=between+side*distance+Vector3.UP*.115
		fov=clampf(29.+(2.8-delta.length())*6.,27.,43.)
		if not field.clear_line(Vector2(pos.x,pos.z),Vector2(location.x,location.z)):
			location=between-side*distance+Vector3.UP*.115
		if not field.clear_line(Vector2(pos.x,pos.z),Vector2(location.x,location.z)):
			location=between+side*.36+Vector3.UP*.22
			fov=56.
	else:
		if not field.clear_line(Vector2(pos.x,pos.z),Vector2(location.x,location.z)):
			for i in range(9,0,-1):
				var v:=pos.lerp(location,i*.1)
				if field.clear_line(Vector2(pos.x,pos.z),Vector2(v.x,v.z)):
					location=Vector3(v.x,location.y,v.z)
					break
		var right:Vector3=(aim-location).cross(Vector3.UP).normalized()
		if not hidden:aim-=right*(location.distance_to(aim)*.119)
	cam.position=location
	cam.fov=fov
	if aim.distance_squared_to(location)>.001:cam.look_at(aim)
	shot_distance=location.distance_to(target if portrait else aim)

func photo():
	if snapshotting:return
	snapshotting=true
	ui.hide()
	await RenderingServer.frame_post_draw
	var p:="user://Raghed_"+Time.get_datetime_string_from_system().replace(":","-")+"_"+str(Time.get_ticks_msec())+".png"
	if qa:p=OS.get_environment("FSB_CAPTURE_DIR").path_join("Souvenir.png")
	var ok:=get_viewport().get_texture().get_image().save_png(p)
	snapshotting=false
	ui.show()
	if ok==OK:
		announce("Photo    /    "+p.get_file(),2.8)
		field.cinema.flash=.63
		chime()
	else:announce("Impossible d’enregistrer la photo.")

func enter_photo():
	portrait=not portrait
	hidden=false
	if portrait:
		clear_voice()
		old_mouse=Input.mouse_mode
		Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
		photo_angle=.26
		photo_radius=1.44
		photo_height=1.54
	else:Input.mouse_mode=old_mouse
	cooldown=4.

func input_event(event:InputEvent)->bool:
	if intro:
		if (event is InputEventKey and event.pressed) or (event is InputEventMouseButton and event.pressed):
			intro=false
			if event is InputEventKey and event.keycode in [KEY_ENTER,KEY_SPACE,KEY_ESCAPE]:return true
		else:return true
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_UP]:
		var step:=1. if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1.
		if portrait:photo_radius=clampf(photo_radius+step*.19,1.03,4.85)
		else:field.zoom=clampf(field.zoom+step*.23,1.26,4.92)
		return true
	if portrait and event is InputEventMouseMotion and event.button_mask&MOUSE_BUTTON_MASK_LEFT:
		photo_angle+=event.relative.x*.009
		photo_height=clampf(photo_height+event.relative.y*.006,.31,2.55)
		return true
	if not (event is InputEventKey and event.pressed and not event.echo):return still()
	var k:int=event.keycode
	if k==KEY_F11:host.hud.full_screen();return true
	if talking:
		if choice and (k in [KEY_1,KEY_2,KEY_3,KEY_4] or k in [KEY_KP_1,KEY_KP_2,KEY_KP_3,KEY_KP_4]):
			var opt:=k-KEY_1 if k<=KEY_4 else k-KEY_KP_1
			var subject:String=["class","library","wifi","measure"][opt]
			queue=["hero_"+subject,subject,"hero_thanks","bye"]
			choice=false
			return true
		if k==KEY_ESCAPE:end_chat()
		elif k in [KEY_T,KEY_SPACE,KEY_ENTER]:
			clear_voice()
			pause_gap=0.
		return true
	if wait_result:
		if k==KEY_ESCAPE:wait_result=false
		if k in [KEY_1,KEY_2,KEY_KP_1,KEY_KP_2]:
			if k==KEY_KP_1:k=KEY_1
			if k==KEY_KP_2:k=KEY_2
			var right:=1 if survey_b.get("limit","")=="Radio / partage" else 2
			if k==(KEY_1 if right==1 else KEY_2):
				wait_result=false
				stage=4
				chime(true)
				save()
				announce("Mission accomplie    /    Le réseau de la cour",5.)
			else:announce("Comparez la part Internet par personne au débit reçu.",3.)
		return true
	if portrait:
		match k:
			KEY_U,KEY_ESCAPE:enter_photo()
			KEY_H:hidden=not hidden
			KEY_SPACE,KEY_ENTER:photo()
			KEY_C,KEY_Y:
				if k==KEY_C:outfit=(outfit+1)%6
				else:style=(style+1)%3
				if field.people.has_method("customize"):field.people.customize(outfit,style)
				save()
			KEY_L:
				if not host.inside:field.cinema.time_of_day(field.cinema.look+1)
		return true
	if help:
		match k:
			KEY_F1,KEY_ESCAPE,KEY_ENTER:help=false
			KEY_DELETE:
				stage=0
				survey_a={}
				survey_b={}
				help=false
				route_visible=true
				save()
				announce("Mission relancée")
			KEY_F2:toggle_sound()
			KEY_F3:field.cinema.set_quality()
			KEY_F4:toggle_music()
		return true
	match k:
		KEY_F1:help=true
		KEY_F4:toggle_music()
		KEY_Y:
			if field.on_ground:begin_chat(true)
		KEY_F2:toggle_sound()
		KEY_F3:
			field.cinema.set_quality()
			announce("Qualité cinéma" if field.cinema.quality else "Mode fluidité")
		KEY_U:
			if field.on_ground:enter_photo()
		KEY_T:
			if stage==3 and route_visible:wait_result=true
			elif field.on_ground:begin_chat()
		KEY_O:
			route_visible=not route_visible
			if lap>=0:lap=-1
			announce("Mission affichée" if route_visible else "Promenade libre")
		KEY_F5:
			if host.inside:announce("Le parcours commence dans la cour.");return true
			if lap>=0:lap=-1;announce("Parcours interrompu")
			else:
				lap=0
				elapsed=0.
				lap_valid=true
				chime()
				announce("Rejoignez la cour pour lancer le chrono.")
		KEY_E:
			if host.inside:
				host.explorer.leave()
				host.walk.start(3)
				if return_point!=Vector2.ZERO:
					host.walk.point=return_point
					host.walk.heading=return_heading+PI
					host.walk.update_camera()
				return_point=Vector2.ZERO
			else:
				return_point=host.walk.point
				return_heading=host.walk.heading
				return false
		_:
			if lap>0 and k>=KEY_1 and k<=KEY_6:lap=-1;announce("Parcours interrompu")
			return false
	return true

func toggle_music():
	music_on=not music_on
	announce("Musique activée" if music_on else "Musique coupée")
	save()

func music(dt:float):
	var goal_gain:=.25 if music_on else 0.
	if lap>=0:goal_gain*=1.54
	if portrait:goal_gain*=1.21
	if host.inside:goal_gain*=.48
	if caption!="" or talking:goal_gain*=.20
	if field.instrument.sound:goal_gain*=.54
	level=lerpf(level,goal_gain,1.-exp(-dt*(5. if goal_gain<level else 1.7)))
	drum_intensity=lerpf(drum_intensity,.98 if lap>=0 else (.47*field.sprint if not portrait else .16),1.-exp(-dt*1.2))
	for i in score.size():
		var track_node:AudioStreamPlayer=score[i]
		if not track_node.playing:track_node.play()
		track_node.volume_db=linear_to_db(maxf(.00001,level*(1. if i==0 else drum_intensity)))

func toggle_sound():
	speech=not speech
	if sound:sound.set_enabled(speech)
	if not speech:clear_voice()
	announce("Ambiance et voix activées" if speech else "Ambiance et voix coupées")
	save()

func sample():
	if lap>=0 or not route_visible:return
	var d:Dictionary=field.net.stats
	if d.is_empty():return
	if stage in [1,2] and correct_place():
		if field.net.provider_index!=2 or field.net.load_id!=2:
			announce("Pour comparer, choisissez Ooredoo fixe et 420 utilisateurs avec B et N.")
			return
		if not d.live:
			announce("Signal perdu. Déplacez-vous et réessayez.")
			return
		var result:={"db":roundi(d.db),"ap":d.ap,"down":d.down,"up":d.up,"limit":d.bottleneck}
		if stage==1:
			survey_a=result
			stage=2
			announce("Cour mesurée    /    Prochain arrêt, salle E012",3.2)
			chime()
		else:
			survey_b=result
			stage=3
			clear_voice()
			line("hero_done")
			chime()
		save()

func correct_place()->bool:
	if stage==1:return not host.inside and Vector2(body.x,body.z).distance_to(Vector2(-32.,28.))<6.2
	if stage==2:return host.inside and host.explorer.walker.current_room()=="E012" and host.explorer.fl.building=="15"
	return false

func objectives(dt:float):
	var p:=Vector2(body.x,body.z)
	var inside:bool=host.inside
	context=("E   Sortir    ·    P   Portes" if inside else "E   Entrer") if inside or p.distance_to(Vector2(-42.4,21.3))<5. else ""
	goal=Vector2.INF
	title="Après les cours"
	task=""
	prompt=""
	if not near.is_empty():prompt="T    Parler à "+str(near.name)+"      ·      Y    Choisir un sujet"
	if lap>=0:
		if inside:lap=-1;return
		if lap>0:elapsed+=dt
		goal=track[lap%track.size()]
		if p.distance_to(goal)<2.25:
			if lap==track.size():
				chime(true)
				if record<=0. or elapsed<record:record=elapsed;save()
				announce("Boucle terminée    /    %.2f s       Record   %.2f s"%[elapsed,record],5.)
				lap=-1
				return
			chime()
			lap+=1
			goal=track[lap%track.size()]
		title="Le tour de la cour"
		task="Point %d sur %d      /      %.2f s"%[lap,track.size(),elapsed] if lap>0 else "Rendez-vous au départ"
		prompt="F5    Quitter le parcours"
		return
	if not route_visible:return
	match stage:
		0:
			task="Parlez à un étudiant"
			if not near.is_empty():goal=Vector2(near.position.x,near.position.z)
			elif not inside:goal=Vector2(-11.22,40.67)
		1:
			title="01    /    La cour"
			task="Relevez le signal près d’AP06"
			if inside:task="Retournez dehors avec E"
			else:goal=Vector2(-32.,28.)
			if correct_place():prompt="X    Mesurer le signal"
		2:
			title="02    /    Bâtiment 15"
			if not inside:
				task="Entrez au rez-de-chaussée"
				goal=Vector2(-42.41,21.28)
				if host.walk.close_id=="15" and p.distance_to(goal)<13.:prompt="E    Entrer au bâtiment 15"
			elif host.explorer.fl.building=="15" and int(host.explorer.fl.level)==0:
				task="Trouvez la salle E012"
				goal=Vector2(-37.97,13.96)
				if correct_place():prompt="X    Mesurer le signal"
			else:task="Revenez au RDC du bâtiment 15"
		3:
			title="03    /    Le diagnostic"
			task="Comparez vos deux mesures"
			prompt="T    Voir les mesures"
		4:
			title="Dossier résolu"
			task="F5    Défi chronométré"

func tick(dt:float,pos:Vector3,yaw:float):
	show()
	body=pos
	heading=yaw
	timer+=dt
	if intro:
		elapsed_intro+=dt
		if elapsed_intro>=5.84:intro=false
	ttl-=dt
	if not still():walk_clock+=dt
	if portrait:
		photo_angle+=dt*(float(Input.is_key_pressed(KEY_RIGHT))-float(Input.is_key_pressed(KEY_LEFT)))*1.35
		photo_height=clampf(photo_height+dt*(float(Input.is_key_pressed(KEY_UP))-float(Input.is_key_pressed(KEY_DOWN))),.31,2.6)
	if field.people.has_method("nearest_npc"):
		near=field.people.nearest_npc(body,4.65)
		if not near.is_empty() and not can_see(near.position):near={}
	if sound:sound.tick(dt,true,host.inside,pos,field.on_ground,field.motion>2.8)
	smalltalk(dt)
	area=host.walk.zone.text
	if host.inside:
		area="Bloc "+str(host.explorer.fl.building)+"   /   "+str(host.explorer.walker.current_room())
	if area!=last_area:
		last_area=area
		hint_clock=4.
	hint_clock-=dt
	music(dt)
	objectives(0. if still() else dt)
	circle.visible=lap>=0 and not host.inside and goal.is_finite()
	if circle.visible:
		circle.position=Vector3(goal.x,.153,goal.y)
		circle.scale=Vector3.ONE*(1.+.06*sin(timer*4.))
	ui.size=get_viewport().get_visible_rect().size
	ui.queue_redraw()

