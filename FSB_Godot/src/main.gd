extends Node3D

var radio := preload("res://src/radio.gd").new()
var hud = preload("res://src/hud.gd").new()
var campus: Dictionary
var inside := false
var solids := Node3D.new()
var explorer=preload("res://src/explorer.gd").new()
var camera := Camera3D.new()
var yaw := -.55
var elevation := .91
var distance := 520.0
var focus := Vector3(-10,0,-2)
var flat := false
var station := -1
var tour := false
var tour_t := 0.0
var ready_for_input := false
var network=preload("res://src/network.gd").new()
var field=preload("res://src/field.gd").new()
var walk=preload("res://src/walk.gd").new()
var links=preload("res://src/cables.gd").new()
var skyenv:=Environment.new()
var sun:=DirectionalLight3D.new()
var lamps:=Node3D.new()
var evening:=false
var glazing:ShaderMaterial
var panorama:=ShaderMaterial.new()

func _notification(what:int):
	if what==NOTIFICATION_WM_CLOSE_REQUEST and ready_for_input:
		ready_for_input=false
		field.story.stop()
		field.story.tone.stop()
		field.instrument.tick(.016,false,false,{})
		await get_tree().create_timer(.18).timeout
		get_tree().quit()

func _ready() -> void:
	DisplayServer.window_set_min_size(Vector2i(880,550))
	Engine.max_fps=60
	campus = JSON.parse_string(FileAccess.get_file_as_string("res://data/campus.json"))
	light_scene()
	add_child(solids)
	for dataset in ["terrain","buildings","trees","furniture"]:
		var part = load("res://src/"+dataset+".gd").new()
		part.name = dataset.capitalize()
		solids.add_child(part)
		match dataset:
			"buildings": part.build(campus.buildings)
			"trees": part.build(campus.trees)
			_: part.build(campus)
	build_lights()
	camera.fov=37
	camera.near=1.0
	camera.far=2400
	add_child(camera)
	camera.current=true
	add_child(radio)
	radio.name="Couverture"
	radio.build()
	add_child(hud)
	hud.build(self)
	add_child(explorer)
	explorer.build(self)
	hud.add_child(links)
	hud.move_child(links,0)
	links.build(self)
	add_child(walk)
	walk.build(self)
	add_child(network)
	network.build(self)
	add_child(field)
	field.build(self)
	get_viewport().size_changed.connect(resized)
	home()
	ready_for_input = true
	get_tree().auto_accept_quit=false
	print("FSB ",campus.buildings.size()," bâtiments, ",campus.trees.size()," arbres. Extérieur ",radio.total," m². Seuil ",radio.covered," m²")
	if "--bench" in OS.get_cmdline_user_args():
		benchmark()
	elif "--episode" in OS.get_cmdline_user_args():
		episode_test()
	elif "--field" in OS.get_cmdline_user_args():
		field_test()
	elif "--capture" in OS.get_cmdline_user_args():
		capture_tests()
	else:
		hud.choose_layout(1)
		walk.start(3)

func light_scene() -> void:
	var skybox := WorldEnvironment.new()
	var env := skyenv
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := panorama
	var sky_shader:=Shader.new()
	sky_shader.code="""
shader_type sky;
uniform float dusk = 0.0;
uniform float gold = 0.0;
uniform sampler2D pano : source_color, filter_linear, repeat_enable;
void sky() {
	vec2 uv=SKY_COORDS;
	float v=max(EYEDIR.y,0.0);
	uv.y=0.206 * (1.0-asin(min(v,1.0))*0.63662);
	vec3 base=textureLod(pano,uv,0.0).rgb * 0.72;
	vec3 haze=vec3(0.72,0.825,0.94);
	vec3 high=mix(vec3(.10,.36,.71),vec3(.019,.095,.27),smoothstep(.0,1.,v));
	vec3 cloud=mix(high,base,.48);
	haze=mix(haze,vec3(1.36,.9,.50),gold*.76);
	vec3 c=mix(haze,cloud,smoothstep(0.0,0.48,v));
	c+=gold*vec3(1.24,.56,.22)*pow(max(dot(EYEDIR,LIGHT0_DIRECTION),0.),4.)*exp(-3.*v);
	float disk=distance(EYEDIR,LIGHT0_DIRECTION);
	c+=vec3(1.0,0.9,0.7)*(0.012/(0.004+disk*disk)+1.5*(1.0-smoothstep(0.006,0.009,disk)));
	vec3 blue=mix(vec3(0.03,0.058,0.15),vec3(0.003,0.013,0.048),smoothstep(0.0,0.6,v));
	blue+=vec3(0.42,0.144,0.047)*pow(max(0.0,dot(EYEDIR,normalize(vec3(-0.7,0.04,0.6)))),4.0)*exp(-7.0*v);
	blue+=vec3(.7,.25,.13)*smoothstep(.12,.19,v)*(1.-smoothstep(.15,.41,v))*gold;
	COLOR=mix(mix(vec3(0.22,0.18,0.13),c,smoothstep(-0.18,0.0,EYEDIR.y)),blue,dusk);
}
"""
	sky_mat.shader=sky_shader
	sky_mat.set_shader_parameter("pano",load("res://assets/sundowner_overlook_2k.hdr"))
	sky.radiance_size=Sky.RADIANCE_SIZE_256
	sky.sky_material=sky_mat
	env.sky=sky
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("d9ebff")
	env.ambient_light_energy=.62
	env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode=Environment.TONE_MAPPER_ACES
	env.ssao_enabled=true
	env.ssao_radius=1.28
	env.ssao_intensity=2.8
	env.ssao_power=1.6
	env.ssil_enabled=true
	env.ssil_radius=2.7
	env.ssil_intensity=.46
	env.glow_enabled=true
	env.glow_intensity=.28
	env.glow_hdr_threshold=1.6
	env.adjustment_enabled=true
	env.adjustment_saturation=1.055
	env.tonemap_exposure=1.0
	env.tonemap_white=5.0
	env.fog_enabled=true
	env.fog_mode=Environment.FOG_MODE_DEPTH
	env.fog_depth_begin=640
	env.fog_depth_end=1380
	env.fog_light_color=Color("c9deeb")
	env.fog_density=.53
	env.fog_sky_affect=.09
	skybox.environment=env
	add_child(skybox)
	sun.light_angular_distance=.65
	sun.rotation_degrees=Vector3(-40,-35,0)
	sun.light_color=Color("fff1db")
	sun.light_energy=1.75
	sun.shadow_enabled=true
	sun.shadow_bias=.032
	sun.shadow_normal_bias=.65
	sun.directional_shadow_max_distance=870
	sun.directional_shadow_blend_splits=true
	sun.directional_shadow_split_1=.055
	sun.directional_shadow_split_2=.18
	sun.directional_shadow_split_3=.48
	add_child(sun)

func build_lights():
	for obj in solids.get_node("Buildings").get_children():
		if obj is MeshInstance3D and obj.material_override is ShaderMaterial:
			var mat:ShaderMaterial=obj.material_override
			if mat.shader.resource_path.ends_with("windows.gdshader"): glazing=mat
	solids.add_child(lamps)
	lamps.hide()
	var bulb:=StandardMaterial3D.new()
	bulb.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	bulb.albedo_color=Color(5.0,3.5,1.7)
	var box:=BoxMesh.new()
	box.size=Vector3(.206,.036,.437)
	box.material=bulb
	for base:Transform3D in solids.get_node("Furniture")._positions["Lamps"]:
		var lens:=MeshInstance3D.new()
		lens.mesh=box
		lens.transform=base.translated_local(Vector3(0,3.74,.48)).rotated_local(Vector3.RIGHT,-.09)
		lamps.add_child(lens)
		var spot:=OmniLight3D.new()
		spot.position=base*Vector3(0,3.51,.48)
		spot.omni_range=10.3
		spot.omni_attenuation=1.5
		spot.light_energy=5.5
		spot.light_color=Color("ffdc9e")
		spot.distance_fade_enabled=true
		spot.distance_fade_begin=80
		spot.distance_fade_length=22
		lamps.add_child(spot)

func dusk(on:bool):
	evening=on
	lamps.visible=on
	if glazing: glazing.set_shader_parameter("dusk",float(on))
	panorama.set_shader_parameter("dusk",float(on))
	sun.light_energy=.105 if on else 1.75
	sun.light_color=Color("92b7ff" if on else "fff1db")
	skyenv.ambient_light_color=Color("a4bffe" if on else "d9ebff")
	skyenv.ambient_light_energy=.15 if on else .62
	skyenv.fog_light_color=Color("32446b" if on else "c9deeb")
	skyenv.tonemap_exposure=1.14 if on else 1.0
	skyenv.glow_intensity=.72 if on else .28

func resized() -> void:
	hud.layout()
	explorer.layout()
	walk.layout()
	links.layout()
	orient()

func home(overhead := false) -> void:
	station=-1
	tour=false
	flat=overhead
	yaw=0.0 if flat else -.55
	elevation=1.5706 if flat else .91
	focus=Vector3(-10,0,-7) if flat else Vector3(-10,0,10)
	distance=596.0 if flat else 539.0
	orient()
	hud.update_panel()

func orient() -> void:
	if walk.live or (inside and explorer.get("walking")): return
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL if flat else Camera3D.PROJECTION_PERSPECTIVE
	var right := Vector3(cos(yaw),0,-sin(yaw))
	var axis := Vector3(sin(yaw),0,cos(yaw))
	var span := 2.0*distance*tan(deg_to_rad(camera.fov*.5))
	var screen := get_viewport().get_visible_rect().size
	var centre := focus - right*span*(147.0/screen.y) + axis*span*(17.0/screen.y)
	camera.size=span
	camera.near=clampf(distance*.004,.12,2.0)
	camera.far=650.0 if inside else 2400.0
	camera.position=centre+(axis*cos(elevation)+Vector3.UP*sin(elevation))*distance
	camera.look_at(centre)
	if inside: explorer.reproject()
	else: hud.reproject()

func select_station(i:int) -> void:
	station=i
	tour=false
	flat=false
	var s: Dictionary=campus.survey[i]
	focus=Vector3(s.x,1.0,s.z)
	yaw=[-.55,.95,-1.75,2.45,-.73,.9][i]
	elevation=.65
	distance=80
	orient()
	hud.update_panel()

func toggle_tour() -> void:
	if tour:
		tour=false
	else:
		home(false)
		radio.overlay.visible=false
		tour=true
		tour_t=0
		distance=402
		elevation=.68
	hud.update_panel()

func _process(delta:float) -> void:
	if not ready_for_input: return
	if walk.live:
		walk.tick(0. if field.story.still() else delta)
		field.tick(delta)
		return
	if links.live: links.tick()
	if inside and explorer.get("walking"):
		explorer.inspect()
		field.tick(delta)
		return
	field.tick(delta)
	if inside and explorer.typing(): return
	if tour:
		tour_t+=delta
		yaw+=delta*.12
		distance=350+52*cos(tour_t*.3)
		elevation=.63+.12*sin(tour_t*.23)
		orient()
	var step := Vector2(float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_Q) or Input.is_key_pressed(KEY_LEFT)),float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))-float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_Z) or Input.is_key_pressed(KEY_UP)))
	if not step.is_zero_approx(): pan(step.normalized()*delta*distance*.42)
	if inside: explorer.inspect()
	else: hud.inspect_point()

func pan(step:Vector2) -> void:
	tour=false
	var v := Vector3(step.x,0,step.y).rotated(Vector3.UP,yaw)
	focus+=v
	focus.x=clampf(focus.x,-200,200)
	focus.z=clampf(focus.z,-170,170)
	orient()

func mouse_ground():
	var m := get_viewport().get_mouse_position()
	return Plane(Vector3.UP,.16).intersects_ray(camera.project_ray_origin(m),camera.project_ray_normal(m))

func _unhandled_input(event:InputEvent) -> void:
	if not ready_for_input: return
	if event is InputEventKey and event.physical_keycode>=KEY_1 and event.physical_keycode<=KEY_6 and (walk.live or (inside and explorer.walking)):
		event=event.duplicate()
		event.keycode=event.physical_keycode
	if (walk.live or (inside and explorer.walking)) and field.story.input_event(event):return
	if (walk.live or (inside and explorer.walking)) and event is InputEventKey and event.pressed and not event.echo:
		if field.control(event.keycode):return
	if walk.live:
		walk.handle(event)
		return
	if inside and explorer.handle(event): return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			tour=false
			var before=mouse_ground()
			distance=clampf(distance*(.885 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1.13),5 if inside else 12,320 if inside else 840)
			orient()
			var after=mouse_ground()
			if before!=null and after!=null: pan(Vector2(before.x-after.x,before.z-after.z))
		elif event.double_click and event.button_index==MOUSE_BUTTON_LEFT:
			var q=mouse_ground()
			if q!=null and abs(q.x)<205 and abs(q.z)<175:
				if not inside and explorer.pick(q): return
				tour=false
				focus=q
				distance=clampf(distance*.45,22,125)
				orient()
	elif event is InputEventMouseMotion:
		if event.button_mask & MOUSE_BUTTON_MASK_RIGHT:
			tour=false
			if flat: flat=false
			yaw -= event.relative.x*.006
			elevation=clampf(elevation+event.relative.y*.006,.125,1.565)
			orient()
		elif event.button_mask & (MOUSE_BUTTON_MASK_MIDDLE|MOUSE_BUTTON_MASK_LEFT):
			pan(-Vector2(event.relative.x,event.relative.y/maxf(.26,sin(elevation)))*distance*.669/get_viewport().get_visible_rect().size.y)
	elif event is InputEventKey and event.pressed and not event.echo:
		var k:int=event.keycode
		if inside: return
		if k>=KEY_1 and k<=KEY_6: select_station(k-KEY_1)
		match k:
			KEY_ESCAPE:
				if hud.about.visible: hud.about.hide()
				else: home()
			KEY_G: walk.start()
			KEY_C: links.toggle()
			KEY_I: open_first()
			KEY_H,KEY_SPACE: hud.toggle_heat()
			KEY_R,KEY_HOME: home()
			KEY_T: home(true)
			KEY_F: hud.toggle_band()
			KEY_B: hud.toggle_codes()
			KEY_V: hud.toggle_vegetation()
			KEY_O: toggle_tour()
			KEY_TAB: hud.choose_layout(1-radio.scenario)
			KEY_F11:
				var win := get_window()
				win.mode=Window.MODE_WINDOWED if win.mode==Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN

func open_first() -> void:
	links.off()
	explorer.enter("15",0)

func screenshot(suffix:String) -> void:
	for i in 5: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var path := OS.get_environment("FSB_CAPTURE_DIR").path_join(suffix+".png")
	var outcome:=get_viewport().get_texture().get_image().save_png(path)
	print("Capture ",path,": ",outcome)

func benchmark():
	hud.choose_layout(1)
	walk.start(3)
	for n in 40:await get_tree().process_frame
	for k in 2:
		var start:=Time.get_ticks_msec()
		var timings:=[]
		for i in 125:
			var a:=Time.get_ticks_msec()
			walk.heading+=.003*sin(float(i)*.06)
			await get_tree().process_frame
			timings.append(Time.get_ticks_msec()-a)
		timings.sort()
		print("BENCH ",k," FPS ",125000./(Time.get_ticks_msec()-start)," frame time median ",timings[62]," p95 ",timings[118]," draw ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		field.cinema.set_quality()
		for i in 12:await get_tree().process_frame
	walk.stop()
	await get_tree().create_timer(.32).timeout
	get_tree().quit()

func episode_test():
	hud.choose_layout(1)
	walk.start(3)
	var story=field.story
	if "--intro" in OS.get_cmdline_user_args():
		story.intro=true
		for k in 12:await get_tree().process_frame
		await screenshot("Prologue")
		story.intro=false
	for i in 22:await get_tree().process_frame
	await screenshot("Raghed")
	print("GFX ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)," primitives ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," draws")
	print("STORY close ",story.near," actors ",field.people.users.size()," fps ",Engine.get_frames_per_second())
	story.enter_photo()
	for k in 12:await get_tree().process_frame
	await screenshot("Portrait")
	story.hidden=true
	story.photo_radius=1.075
	story.photo_height=1.56
	for angle in [0.,-.73,1.53]:
		story.photo_angle=angle
		await screenshot("Detail"+str(roundi(absf(angle)*100)))
	if "--cast" in OS.get_cmdline_user_args():
		story.photo_angle=-.17
		story.photo_height=1.54
		for index in [1,2,3,4,5,6,7,8,10]:
			story.cast_index=index
			await screenshot("Face"+str(index))
		story.cast_index=0
		print("CAST COMPLETE")
	if "--portrait" in OS.get_cmdline_user_args():
		walk.stop()
		await get_tree().create_timer(.4).timeout
		get_tree().quit()
		return
	story.hidden=false
	story.photo_radius=1.69
	story.photo_angle=.29
	story.photo_radius=1.31
	for i in 4:await get_tree().process_frame
	story.photo()
	for k in 4:await get_tree().process_frame
	story.style=2
	story.outfit=1
	field.people.customize(1,2)
	story.photo_radius=3.85
	story.photo_angle=-.36
	for k in 15:await get_tree().process_frame
	await screenshot("Style")
	field.people.customize(0,0)
	story.enter_photo()
	await screenshot("Meeting")
	story.begin_chat()
	for i in 17:await get_tree().process_frame
	await screenshot("Talk")
	if story.talking:
		story.clear_voice()
		story.pause_gap=0.
		for n in 14:await get_tree().process_frame
		await screenshot("Talk2")
		story.end_chat(true)
	else:push_error("No one available for the introductory conversation")
	await screenshot("Quest")
	field.control(KEY_SPACE)
	for i in 6:await get_tree().process_frame
	print("JUMP ",field.lift)
	await screenshot("Leap")
	for i in 3:
		field.control(KEY_L)
		await screenshot("Light"+str(i))
	field.control(KEY_L)
	story.help=true
	await screenshot("Help")
	story.help=false
	walk.jump(0)
	for i in 16:await get_tree().process_frame
	await screenshot("Forecourt")
	story.sample()
	print("AP ENTRY ",story.stage," ",story.survey_a)
	walk.stop()
	explorer.enter("15",0)
	explorer.toggle_walk()
	await screenshot("Block")
	explorer.stop_walk()
	explorer.find_room("E012")
	explorer.toggle_walk()
	for n in 18:await get_tree().process_frame
	await screenshot("E012")
	story.sample()
	print("ROOM ENTRY ",story.stage," ",story.survey_b)
	if story.stage==3:
		story.wait_result=true
		await screenshot("Case")
		var answer:=InputEventKey.new()
		answer.keycode=KEY_2
		answer.pressed=true
		story.input_event(answer)
		print("STORY FINISH ",story.stage)
		if story.stage!=4:push_error("Case could not be solved")
	else:push_error("Missing samples")
	explorer.stop_walk()
	explorer.leave()
	walk.start(3)
	field.control(KEY_M)
	field.control(KEY_V)
	story.ttl=0.
	story.clear_voice()
	await screenshot("Scanner")
	field.control(KEY_M)
	field.mode=0
	story.lap=0
	await screenshot("Challenge")
	print("TRANSIT ",story.track)
	for point in story.track.size()+1:
		walk.point=story.track[point%story.track.size()]
		for k in 2:await get_tree().process_frame
	if story.lap!=-1:push_error("Course not completed")
	print("ROUTE FINISH ",story.lap," fps ",Engine.get_frames_per_second())
	for k in 5:await get_tree().process_frame
	story.begin_chat(true)
	if story.talking:
		await screenshot("Choice")
		var choose:=InputEventKey.new()
		choose.keycode=KEY_3
		choose.pressed=true
		story.input_event(choose)
		for i in 12:await get_tree().process_frame
		if story.choice or not story.talking:push_error("Dialogue failed")
		print("CHOICE ",story.speaker," ",story.caption)
		story.end_chat()
	print("AUDIO ",story.sound!=null," / ",story.score.size())
	if story.sound:story.sound.set_enabled(false)
	story.tone.stop()
	for tr in story.score:tr.stop()
	for i in 7:await get_tree().process_frame
	walk.stop()
	await get_tree().create_timer(.31).timeout
	if "--all-floors" in OS.get_cmdline_user_args():
		await explorer.capture_tests()
	get_tree().quit()

func field_test():
	hud.choose_layout(1)
	walk.start(3)
	for n in 18:await get_tree().process_frame
	if network.sources.size()!=47: push_error("Missing transmitter")
	for source in network.sources:
		var coords:Array=source.profile.pt
		if source.pos.distance_to(Vector3(coords[0],coords[1],coords[2]))>.1:push_error("Wrong AP placement "+source.id)
	var close_reading:float=network.at_point(Vector3(-34.01,1.45,26.43),"AP06")
	var v3:Vector3=network.lookup["IN-03-0"].pos
	var slab:float=network.attenuation(v3,v3+Vector3.UP*7.67)
	print("RF TEST AP06 ",close_reading," dBm at 3 m, slab loss ",slab)
	if close_reading< -43. or close_reading> -34. or slab!=40.:push_error("Propagation test failed")
	await screenshot("Avatar")
	field.mode=1
	print("START ",network.stats, " NPC ",field.people.users.size())
	field.control(KEY_M)
	field.control(KEY_K)
	field.control(KEY_B)
	field.control(KEY_B)
	for n in 7:await get_tree().process_frame
	await screenshot("Meter")
	field.control(KEY_J)
	field.control(KEY_N)
	field.control(KEY_R)
	field.control(KEY_V)
	await screenshot("Network")
	print("DIAG ",network.stats)
	field.control(KEY_R)
	field.control(KEY_J)
	field.control(KEY_M)
	walk.jump(3)
	await screenshot("Garden")
	dusk(true)
	await screenshot("Night")
	field.control(KEY_V)
	await screenshot("Lambda")
	field.control(KEY_V)
	await screenshot("Evening")
	dusk(false)
	walk.jump(0)
	walk.stop()
	explorer.enter("15",0)
	explorer.toggle_walk()
	field.control(KEY_V)
	await screenshot("Hall")
	field.control(KEY_M)
	await screenshot("Hand")
	print("INDOOR ",network.stats)
	explorer.stop_walk()
	explorer.find_room("E012")
	explorer.toggle_walk()
	field.control(KEY_M)
	await screenshot("Class")
	if "--quick" in OS.get_cmdline_user_args():
		get_tree().quit()
		return
	field.control(KEY_F)
	field.control(KEY_N)
	field.control(KEY_J)
	for n in 14:await get_tree().process_frame
	await screenshot("Load")
	print("LOAD ",network.stats)
	if network.ghz5 or network.total_active!=2768:push_error("Band or crowd did not change")
	field.record_path=OS.get_environment("FSB_CAPTURE_DIR").path_join("test_meter.csv")
	var empty:=FileAccess.open(field.record_path,FileAccess.WRITE)
	empty.close()
	field.control(KEY_X)
	if field.record_count!=1:push_error("CSV output failed")
	field.saved_time=0.
	for n in network.providers.size():
		network.change_access()
		network.refresh()
		print("ISP ",network.stats.provider," ",network.stats.down," / ",network.stats.up)
		if network.stats.up<0. or network.stats.down>940. or network.stats.down*2768>network.providers[network.provider_index].down+.001:push_error("Wan capacity")
	field.control(KEY_K)
	field.control(KEY_F)
	field.control(KEY_J)
	explorer.stop_walk()
	explorer.leave()
	network.load_id=1
	network.provider_index=0
	await screenshot("Desk")
	await capture_tests()

func capture_tests() -> void:
	hud.choose_layout(1)
	walk.start()
	for i in 6:
		walk.jump(i)
		await screenshot("Marche"+str(i+1))
	walk.jump(0)
	var step_in:=InputEventKey.new()
	step_in.keycode=KEY_E
	step_in.pressed=true
	walk.handle(step_in)
	if not inside or not explorer.walking: push_error("Entry failed")
	await screenshot("Couloir")
	explorer.leave()
	walk.start(3)
	dusk(true)
	await screenshot("Soir")
	walk.stop()
	links.toggle()
	await screenshot("Cablage")
	links.off()
	home()
	if "--fast" in OS.get_cmdline_user_args():
		get_tree().quit()
		return
	hud.choose_layout(0)
	await screenshot("Campus")
	hud.toggle_heat()
	await screenshot("Maquette")
	select_station(0)
	await screenshot("Cour")
	home(true)
	hud.toggle_heat()
	hud.toggle_codes()
	await screenshot("Plan")
	hud.toggle_band()
	print("2.4 ",radio.covered)
	hud.toggle_vegetation()
	print("Without vegetation ",radio.covered)
	hud.toggle_band()
	hud.toggle_vegetation()
	hud.toggle_ap(4)
	print("AP05 off ",radio.covered)
	hud.toggle_ap(4)
	if FileAccess.file_exists("res://data/alt.bin"):
		hud.choose_layout(1)
		print("Layout B ",radio.covered)
		hud.toggle_band()
		print("Layout B 2.4 ",radio.covered)
		hud.toggle_band()
		await screenshot("Variante")
	for i in 8: hud.toggle_ap(i)
	print("All AP off ",radio.covered)
	await explorer.capture_tests()
	get_tree().quit()

