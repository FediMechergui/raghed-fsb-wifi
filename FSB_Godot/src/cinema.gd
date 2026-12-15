extends CanvasLayer
## Four art-directed sun positions. Real shadows, sky reflections and post effects.
var host
var look:=0
var marks:=["17 h 35", "19 h 12", "21 h 20", "11 h 40"]
var labels:=["Fin d’après-midi","Heure bleue","Nuit","Fin de matinée"]
var lens:=CameraAttributesPractical.new()
var fx:=ColorRect.new()
var grade:=ShaderMaterial.new()
var on:=false
var room:=false
var quality:=true
var flash:=0.
var screen_glint:=0.
var focus:=0.
var flares:=0.
var saved_light:=0
var portrait_light:=OmniLight3D.new()

func build(h):
	host=h
	layer=-1
	host.camera.attributes=lens
	host.camera.add_child(portrait_light)
	portrait_light.position=Vector3(.68,.55,-.15)
	portrait_light.light_color=Color("fff0db")
	portrait_light.light_energy=.0
	portrait_light.omni_range=5.
	portrait_light.omni_attenuation=1.25
	portrait_light.light_specular=.56
	var s:=Shader.new()
	s.code="""
shader_type canvas_item;
render_mode unshaded;
uniform sampler2D frame : hint_screen_texture, repeat_disable, filter_linear;
uniform float intensity;
uniform float exposure;
uniform float warm;
uniform float flare;
uniform vec2 light_pos;
uniform float instant;
uniform float soft_focus;
float disk(vec2 d,float size){
	return 1.-smoothstep(0.,size*size,dot(d,d));
}
void fragment(){
	vec2 uv=SCREEN_UV;
	vec3 src=textureLod(frame,uv,0.).rgb;
	if(soft_focus>.01){
		// Soft portrait diffusion. Reject differences at the silhouette.
		vec2 dx=SCREEN_PIXEL_SIZE*vec2(1.13,.43);
		vec2 dy=SCREEN_PIXEL_SIZE*vec2(-.43,1.13);
		vec3 sum=textureLod(frame,uv+dx,0.).rgb+textureLod(frame,uv-dx,0.).rgb;
		sum+=textureLod(frame,uv+dy,0.).rgb+textureLod(frame,uv-dy,0.).rgb;
		vec3 tap=sum*.25;
		vec3 delta=tap-src;
		float edge_stop=1.-smoothstep(.013,.082,dot(delta,delta));
		float skin=smoothstep(.02,.17,src.r-src.b);
		src=mix(src,tap,(.09+skin*.21)*soft_focus*edge_stop);
	}
	vec2 aspect=vec2(SCREEN_PIXEL_SIZE.y/SCREEN_PIXEL_SIZE.x,1.);
	vec2 p=uv-.5;
	float edge=dot(p,p);
	float luma=dot(src,vec3(.2126,.7152,.0722));
	vec3 grade=src*(1.+.036*warm);
	grade+=vec3(-.010,.008,.021)*smoothstep(.02,.28,luma)*(1.-smoothstep(.27,.63,luma));
	grade+=vec3(.044,.009,-.033)*warm*smoothstep(.25,.83,luma)*(1.-smoothstep(.79,1.,luma)*.76);
	grade=grade*.84+grade*grade*(3.-2.*grade)*.16;
	vec2 sun=(light_pos-.5);
	vec2 d=(uv-light_pos)*aspect;
	float offset=length(d);
	float ray=pow(max(0.,1.-offset*.85),4.);
	float bokeh=disk((p+sun*.71)*aspect,.084)*.015+disk((p+sun*.79)*aspect,.025)*.052+disk((p+sun*1.24)*aspect,.17)*.014;
	grade+=flare*(vec3(1.,.725,.335)*(.26*ray+.20*disk(d,.16)+.045*exp(-abs(d.y)*190.)*exp(-abs(d.x)*3.))+vec3(.41,.87,.94)*bokeh);
	grade*=1.-.31*smoothstep(.04,.54,edge);
	grade+=vec3(.014,.013,.012);
	grade+=.009*(fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711056,.00583715))+floor(TIME*24.)*.0012))-.5);
	COLOR=vec4(mix(src,grade,intensity)*exposure+instant,1.);
}
"""
	grade.shader=s
	fx.material=grade
	fx.mouse_filter=Control.MOUSE_FILTER_IGNORE
	fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fx)
	fx.hide()

func time_of_day(idx:int):
	look=posmod(idx,4)
	var env:Environment=host.skyenv
	host.evening=look in [1,2]
	var light:DirectionalLight3D=host.sun
	light.rotation_degrees=[Vector3(-23,-119,0),Vector3(-12,-112,0),Vector3(-39,-32,0),Vector3(-54,-24,0)][look]
	light.light_angular_distance=[1.18,1.62,1.8,.68][look]
	light.light_energy=[1.69,.82,.25,1.78][look]
	light.light_color=Color(["ffdeb2","ffa270","b4d2ff","fff1dd"][look])
	env.ambient_light_color=Color(["d5e9ff","a1c6ff","85a8f2","d9eaff"][look])
	env.ambient_light_energy=[.43,.35,.21,.55][look]
	env.fog_light_color=Color(["ffe5bf","e8adc9","344f81","c5d8e2"][look])
	env.fog_sun_scatter=.35
	env.fog_density=[.64,.61,.57,.47][look]
	env.fog_depth_begin=[21.,13.,12.,28.][look]
	env.fog_depth_end=[290.,249.,192.,380.][look]
	env.tonemap_exposure=[1.02,1.12,1.22,1.0][look]
	env.glow_intensity=[.46,.69,.80,.34][look]
	env.glow_bloom=[.042,.091,.104,.028][look]
	env.glow_hdr_threshold=1.18
	env.ssao_radius=1.16
	env.ssao_intensity=3.4
	env.ssao_power=1.68
	env.ssil_intensity=.67
	env.adjustment_saturation=1.035
	env.adjustment_contrast=1.035
	host.panorama.set_shader_parameter("dusk",[0.,.67,1.,0.][look])
	host.panorama.set_shader_parameter("gold",[1.,.84,0.,.12][look])
	host.lamps.visible=host.evening
	if host.glazing:host.glazing.set_shader_parameter("dusk",[.064,.58,1.,0.][look])
	grade.set_shader_parameter("warm",[.82,.54,.025,.27][look])

func reset():
	on=false
	if room:look=saved_light
	room=false
	fx.hide()
	portrait_light.light_energy=0.
	lens.dof_blur_far_enabled=false
	lens.dof_blur_near_enabled=false
	host.panorama.set_shader_parameter("gold",0.)
	host.sun.rotation_degrees=Vector3(-40,-35,0)
	host.sun.light_angular_distance=.65
	host.dusk(false)
	var env=host.skyenv
	env.fog_depth_begin=640
	env.fog_depth_end=1380
	env.fog_sun_scatter=0.
	env.fog_density=.53
	env.glow_bloom=0.
	env.glow_hdr_threshold=1.6
	env.adjustment_contrast=1.
	env.adjustment_saturation=1.055
	env.ssil_intensity=.46
	env.ssao_intensity=2.8

func set_quality():
	quality=not quality
	host.skyenv.ssil_enabled=quality
	host.skyenv.ssao_enabled=quality
	get_viewport().msaa_3d=Viewport.MSAA_2X if quality else Viewport.MSAA_DISABLED
	get_viewport().scaling_3d_scale=1. if quality else .76

func tick(dt:float,indoor:bool,detail:bool,range_m:float):
	if not on or room!=indoor:
		on=true
		if room and not indoor:look=saved_light
		if not room and indoor:saved_light=look
		room=indoor
		time_of_day(look if not indoor else 3)
		if indoor:
			host.skyenv.ambient_light_energy=.33
			host.skyenv.fog_depth_begin=22.
			host.skyenv.fog_depth_end=155.
			host.skyenv.fog_density=.24
			grade.set_shader_parameter("warm",.36)
		fx.show()
	focus=lerpf(focus,1. if detail else 0.,1.-exp(-dt*11.))
	grade.set_shader_parameter("soft_focus",focus if quality else 0.)
	host.sun.light_angular_distance=lerpf([1.18,1.62,1.8,.68][look],.18,focus)
	host.sun.directional_shadow_split_1=lerpf(.055,.006,focus)
	host.sun.light_energy=[1.69,.82,.25,1.78][look]*(1.-.61*focus)
	portrait_light.light_energy=(.29 if look!=2 else .54)*focus+.05
	lens.dof_blur_amount=lerpf(.018,.090,focus)
	lens.dof_blur_far_enabled=quality
	lens.dof_blur_far_distance=lerpf(20. if indoor else 48.,maxf(.5,range_m+.23),focus)
	lens.dof_blur_far_transition=lerpf(73.,3.6,focus)
	lens.dof_blur_near_enabled=quality and detail
	lens.dof_blur_near_distance=maxf(.21,range_m-.5)
	lens.dof_blur_near_transition=.65
	var cam:Camera3D=host.camera
	var sky_dir:Vector3=host.sun.global_basis.z
	var p:=cam.global_position+sky_dir*100.
	var uv:=Vector2(-3.,0.)
	var amount:=0.
	if not indoor and look!=2 and not cam.is_position_behind(p):
		uv=cam.unproject_position(p)/get_viewport().get_visible_rect().size
		var strength:=1.-smoothstep(.42,1.01,uv.distance_to(Vector2(.5,.5)))
		if strength>0.:
			var origin:=Vector2(cam.position.x,cam.position.z)
			var axis:=Vector2(sky_dir.x,sky_dir.z)
			for b in host.campus.buildings.size():
				var poly:PackedVector2Array=host.walk.blocks[b]
				var height:float=host.campus.buildings[b].get("height",8.)
				if height<cam.position.y:continue
				var dest:=origin+axis*((height-cam.position.y)/maxf(.01,sky_dir.y))
				if not Rect2(origin,Vector2.ZERO).expand(dest).grow(.02).intersects(host.walk.boxes[b]):continue
				for i in poly.size():
					if Geometry2D.segment_intersects_segment(origin,dest,poly[i-1],poly[i])!=null:
						strength=0.
						break
				if strength==0.:break
		amount=strength
	screen_glint=lerpf(screen_glint,amount,1.-exp(-dt*8.))
	flash=move_toward(flash,0.,dt*2.5)
	grade.set_shader_parameter("intensity",1.)
	grade.set_shader_parameter("exposure",1.-focus*.032)
	grade.set_shader_parameter("instant",flash)
	grade.set_shader_parameter("flare",screen_glint)
	grade.set_shader_parameter("light_pos",uv)

