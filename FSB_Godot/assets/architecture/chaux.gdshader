shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D albedo_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bump_map : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wear_map : source_color, filter_linear_mipmap, repeat_enable;


void fragment(){
	vec3 base=texture(albedo_map,UV).rgb;
	float dirt=texture(wear_map,UV*.32).r;
	float run=texture(wear_map,UV*vec2(1.47,.146)+vec2(.1,.84)).r;
	float water=(1.-smoothstep(.3,1.36,-2.*UV.y+run*.53))*(1.-dirt*.8);
	float patch=clamp(.49-dirt,0.,.5);
	base*=mix(vec3(1.),vec3(.64,.54,.38),water*.94+patch*.44);
	base*=.774+.22*run;
	float seam=texture(wear_map,UV*vec2(2.3,.38)).r;
	base*=mix(vec3(1.),vec3(.75,.673,.49),smoothstep(.44,.75,seam)*smoothstep(.03,.44,patch));
	ALBEDO=base*pow(COLOR.rgb,vec3(2.2));
	NORMAL_MAP=texture(bump_map,UV).rgb;
	NORMAL_MAP_DEPTH=.66;
	ROUGHNESS=.91;
}

