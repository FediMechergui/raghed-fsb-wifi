shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
uniform float dusk = 0.0;
varying vec3 pane;
void vertex(){
	pane=COLOR.rgb;
}
void fragment(){
	// A shallow second plane behind the glass gives the blinds a small
	// parallax shift. The sky and nearby reflection probes are sampled by Godot.
	vec2 sight=vec2(dot(TANGENT,VIEW),dot(BINORMAL,VIEW))/max(.32,dot(NORMAL,VIEW));
	vec2 inside=UV+sight*vec2(.135,.102);
	float shade=pane.r;
	float warm=step(.76,pane.g);
	float room=step(.5,pane.b);
	float edge=clamp(min(min(UV.x,1.-UV.x),min(UV.y,1.-UV.y))*12.,0.,1.);
	vec3 dark=mix(vec3(.012,.026,.034),vec3(.040,.032,.021),warm);
	vec3 base=dark*(.65+room*.42+inside.y*.3);
	float v=inside.y*28.;
	float aa=1.-smoothstep(.28,.9,fwidth(v));
	float slat=.5+.5*cos(v*6.283185);
	float blinds=smoothstep(.98-shade,.99-shade,inside.y);
	base+=mix(vec3(.04,.055,.06),vec3(.080,.061,.037),warm)*blinds*(.56+.44*slat*aa);
	float mullion=1.-smoothstep(.005,.014,abs(inside.x-.34));
	base*=1.-mullion*.2;
	float strip=smoothstep(.10,.15,inside.x)*smoothstep(.18,.24,1.-inside.x)*(1.-smoothstep(.008,.021,abs(inside.y-.887)));
	vec3 interior_light=mix(vec3(.33,.49,.54),vec3(1.,.72,.39),warm)*room*strip;
	ALBEDO=base*(.46+.54*edge);
	vec3 tint=mix(vec3(.55,.75,1.0),vec3(1.0,.65,.33),step(.29,pane.g));
	EMISSION=base*mix(.41,.06,dusk)+interior_light*.28
		+dusk*room*tint*(.90+.10*slat*aa)*(.42+strip*1.3-.17*blinds)*(.36+.64*edge)*(1.0-.76*mullion);
	SPECULAR=.92;
	METALLIC=.2;
	ROUGHNESS=.135+.05*(1.-edge)+.031*pane.r;
}

