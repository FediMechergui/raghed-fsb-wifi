extends CanvasLayer
## The instrument is drawn in a small separate world. It does not modify the
## campus camera, input capture, game lighting, physics or radio estimates.
var sound:=false
var _host
var _model
var _lcd
var _compact
var _view:=SubViewport.new()
var _panel:=SubViewport.new()
var _display:=TextureRect.new()
var _audio:=AudioStreamPlayer.new()
var _time:=0.
var _walk:=0.
var _needle:=-100.
var _speed:=0.
var _bearing:=0.
var _pulse:=0.
var _until_click:=0.
var _was_active:=false
var _was_third:=false
var _last_position:=Vector3.ZERO
var _sway:=0.

func build(host)->void:
	_host=host
	layer=4
	_panel.size=Vector2i(560,700)
	_panel.disable_3d=true
	_panel.render_target_update_mode=SubViewport.UPDATE_DISABLED
	_panel.canvas_item_default_texture_filter=Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR
	add_child(_panel)
	_lcd=preload("res://src/meter_display.gd").new()
	_lcd.size=Vector2(_panel.size)
	_panel.add_child(_lcd)
	_view.size=Vector2i(730,846)
	_view.own_world_3d=true
	_view.transparent_bg=true
	_view.msaa_3d=Viewport.MSAA_4X
	_view.screen_space_aa=Viewport.SCREEN_SPACE_AA_DISABLED
	_view.render_target_update_mode=SubViewport.UPDATE_DISABLED
	add_child(_view)
	var world:=WorldEnvironment.new()
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color(0,0,0,0)
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("d2e2e9")
	env.ambient_light_energy=.62
	env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode=Environment.TONE_MAPPER_LINEAR
	env.ssao_enabled=true
	env.ssao_intensity=2.2
	env.ssao_radius=.19
	env.ssao_detail=.65
	world.environment=env
	_view.add_child(world)
	var cam:=Camera3D.new()
	cam.position=Vector3(.417,.353,9.)
	cam.fov=30
	cam.near=.1
	cam.far=15.
	_view.add_child(cam)
	cam.current=true
	_light(Vector3(-47,-38,0),"fff5dd",.90)
	_light(Vector3(-20,135,0),"b7e4ff",1.42)
	_light(Vector3(18,23,0),"f0edff",.21)
	_model=preload("res://src/meter_case.gd").new()
	_view.add_child(_model)
	_model.assemble(_panel.get_texture())
	_display.texture=_view.get_texture()
	_display.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	_display.stretch_mode=TextureRect.STRETCH_SCALE
	_display.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(_display)
	_compact=preload("res://src/meter_display.gd").new()
	_compact.small=true
	_compact.size=Vector2(318,171)
	add_child(_compact)
	_audio.stream=_make_tick()
	_audio.volume_db=-16.
	_audio.max_polyphony=2
	add_child(_audio)
	hide()

func _light(direction:Vector3,color:String,energy:float)->void:
	var l:=DirectionalLight3D.new()
	l.rotation_degrees=direction
	l.light_color=Color(color)
	l.light_energy=energy
	l.shadow_enabled=false
	_view.add_child(l)

func _make_tick()->AudioStreamWAV:
	var wave:=AudioStreamWAV.new()
	wave.format=AudioStreamWAV.FORMAT_16_BITS
	wave.mix_rate=44100
	var data:=PackedByteArray()
	data.resize(2700)
	var rng:=RandomNumberGenerator.new()
	rng.seed=8751
	for i in 1350:
		var t:=float(i)/wave.mix_rate
		var pulse:=sin(TAU*t*(1960.-19300.*t))*.48+sin(TAU*t*2850.)*.18
		pulse+=rng.randf_range(-.31,.31)
		pulse*=exp(-210.*t)*minf(1.,i/10.)
		data.encode_s16(i*2,roundi(28000.*pulse))
	wave.data=data
	return wave

func _mode(active:bool,third:bool)->void:
	visible=active
	_compact.visible=third
	_display.visible=not third
	var state:=SubViewport.UPDATE_ALWAYS if active and not third else SubViewport.UPDATE_DISABLED
	_panel.render_target_update_mode=state
	_view.render_target_update_mode=state
	if not active:_audio.stop()
	_was_active=active
	_was_third=third

func tick(delta:float,active:bool,third:bool,stats:Dictionary)->void:
	if not active:
		if _was_active:_mode(false,third)
		return
	var dt:=minf(delta,.067)
	var db:=float(stats.get("db",-110.))
	var ok:=str(stats.get("ap","—")) not in ["—","","-"] and float(stats.get("distance",-1.))>=0 and db> -110.
	var strength:=clampf((db+100.)/75.,0.,1.)
	if not _was_active:
		_needle=-100.
		_speed=0.
		_bearing=float(stats.get("bearing",0.))
		_until_click=0.
		_sway=0.
		_last_position=_host.camera.position if _host!=null and _host.get("camera") else Vector3.ZERO
	if not _was_active or third!=_was_third:_mode(true,third)
	var win:=get_viewport().get_visible_rect().size
	_time+=dt
	_pulse=maxf(0.,_pulse-dt*5.55)
	_until_click-=dt
	if not ok:_pulse=0.
	if ok and _until_click<=0:
		_pulse=1.
		_until_click=1./(.58+10.0*pow(strength,1.92))
		if sound:
			_audio.pitch_scale=.83+strength*.24
			_audio.play()
	if (not sound or not ok) and _audio.playing:_audio.stop()
	var target:=-100.
	if ok:target=clampf(db+.57*sin(_time*13.)+.25*sin(_time*31.)+.48*_pulse,-100.,-20.)
	var steps:=maxi(1,ceili(dt/.009))
	for i in steps:
		var substep:=dt/steps
		_speed+=((target-_needle)*184.-_speed*21.)*substep
		_needle+=_speed*substep
	var dir:=float(stats.get("bearing",0.))
	_bearing=lerp_angle(_bearing,dir,1.-exp(-17.*dt))
	if third:
		_compact.position=win-Vector2(338,275)
		_compact.update_data(stats,_needle,_bearing,_pulse,ok)
		return
	_lcd.update_data(stats,_needle,_bearing,_pulse,ok)
	_model.flash(_pulse,ok and db>=-67.)
	var prev:Vector3=_host.camera.position if _host!=null and _host.get("camera") else Vector3.ZERO
	var change:=minf(.3,prev.distance_to(_last_position))
	_last_position=prev
	_sway=lerpf(_sway,clampf(change/maxf(dt,.001)*.36,0.,1.),1.-exp(-6.*dt))
	_walk+=change*3.1
	_model.position=Vector3(sin(_time*1.55)*.012+sin(_walk)*_sway*.023,sin(_time*2.23)*.012+sin(_walk*2.)*_sway*.027,0.)
	_model.rotation_degrees=Vector3(-2.6+sin(_time*2.3)*.48,-5.5+sin(_time*1.23)*.78,4.9+sin(_time*1.61)*.37+_sway*sin(_walk)*1.12)
	var h:=minf(clampf(win.y*.562,372.,660.),win.y-235.)
	_display.size=Vector2(h*_view.size.x/_view.size.y,h)
	_display.position=Vector2(win.x-_display.size.x,win.y-100.-h).round()

