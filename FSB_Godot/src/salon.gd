extends RefCounted
## Head-local coiffure in metres. The part follows a sagittal arc. Each lock
## rolls out over the temples and falls separately at the cheek or the nape.
## One cached, indexed surface per hairstyle. Colour is independent of the cut.
static var _cuts:Dictionary={}
static var _materials:Dictionary={}
static var _fiber:Shader
const TINTS:=["2c1914","211918","593424","3e251c","2f1e17","452c22"]
const FIBER:="""
shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform vec4 hue:source_color;
varying vec3 strand;
varying float thread;
void vertex(){
    strand=normalize(MODELVIEW_NORMAL_MATRIX*(COLOR.rgb*2.-1.));
    float bend=COLOR.a*COLOR.a;
    VERTEX.x+=bend*(.0031*sin(TIME*2.17+VERTEX.z*20.)+.0015*sin(TIME*4.41+VERTEX.x*19.));
    VERTEX.z+=bend*.0024*sin(TIME*1.73+VERTEX.x*26.);
}
float fibre(float x){
    float p=fract(x*.1031);
    p*=p+33.33;
    return fract(p*(p+p));
}
void fragment(){
    float x=UV.x+sin(UV.y*7.+UV.x*.07)*.45;
    float aa=1.-smoothstep(.15,1.4,fwidth(x));
    float f=mix(fibre(floor(x)),fibre(floor(x)+1.),smoothstep(.0,1.,fract(x)));
    float band=sin(x*.47+.35*sin(UV.y*4.))*.10+sin(x*.88)*.07;
    thread=(1.+aa*(f-.5)*1.24+band)*UV2.x;
    ALBEDO=hue.rgb*thread*UV2.y;
    ROUGHNESS=.62;
}
void light(){
    vec3 t=normalize(strand);
    vec3 n=normalize(NORMAL);
    vec3 h=normalize(VIEW+LIGHT);
    float wrap=clamp((dot(n,LIGHT)+.25)*.80,0.,1.);
    float a=dot(normalize(t+n*.10),h);
    float b=dot(normalize(t-n*.15),h);
    float shine=.013*exp(-a*a*107.)+.006*exp(-b*b*49.);
    DIFFUSE_LIGHT+=ATTENUATION*LIGHT_COLOR*(wrap/PI);
    SPECULAR_LIGHT+=ATTENUATION*LIGHT_COLOR*wrap*shine*thread*vec3(1.,.87,.74);
}
"""

static func attach(anchor:Node3D,id:int,woman:bool,hero:bool) -> MeshInstance3D:
	var style:=0 if hero else (1+int(id/2)%4)
	var key:=style if woman else style+5
	if not _cuts.has(key):
		var maker=new()
		_cuts[key]=maker._cut(style,woman,hero)
	var shade:String=TINTS[id%TINTS.size()]
	if not _materials.has(shade):
		if not _fiber:
			_fiber=Shader.new()
			_fiber.code=FIBER
		var mat:=ShaderMaterial.new()
		mat.shader=_fiber
		mat.set_shader_parameter("hue",Color(shade))
		_materials[shade]=mat
	var hair:=MeshInstance3D.new()
	hair.name="Coiffure"
	hair.mesh=_cuts[key]
	hair.material_override=_materials[shade]
	anchor.add_child(hair)
	return hair

var _points:=PackedVector3Array()
var _normals:=PackedVector3Array()
var _dirs:=PackedColorArray()
var _uv:=PackedVector2Array()
var _occlusion:=PackedVector2Array()
var _tris:=PackedInt32Array()
var _rng:=RandomNumberGenerator.new()
var _part:=0.
var _length:=0.
var _wave:=0.
var _woman:=true
var _solo:=false
var _volume:=1.

func _cut(style:int,woman:bool,hero:bool) -> ArrayMesh:
	_rng.seed=9901+style*71
	_woman=woman
	_solo=hero
	_part=[-.012,-.024,.007,.024,-.004][style]
	_length=[.355,.243,.175,.313,.385][style]
	_wave=[.011,.016,.005,.009,.017][style]
	_volume=[1.,1.03,.95,1.08,1.][style]
	for side in [-1.,1.]:
		var count:=33 if hero else 21
		for i in count+1:
			var u:=float(i)/count
			_lock(side,u,0)
		# Smaller lifted locks break up the contour. The finest hairs trace
		# only the silhouette, avoiding layers of transparent overdraw.
		var wisps:=117 if hero else (21 if woman else 14)
		for i in wisps:
			var u:=_rng.randf()
			if i%4==0:u=pow(u,2.)*.17-.015
			_lock(side,u,1 if i%3==0 else 2)
		var tendrils:=37 if _solo else (11 if woman else 6)
		for idx in tendrils:
			_framing(side,idx)
	if hero:
		# Added after the base groom to keep the existing seed sequence.
		for side in [-1.,1.]:
			for idx in 35:
				_loose_lock(side,idx)
	var arr:=[]
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX]=_points
	arr[Mesh.ARRAY_NORMAL]=_normals
	arr[Mesh.ARRAY_COLOR]=_dirs
	arr[Mesh.ARRAY_TEX_UV]=_uv
	arr[Mesh.ARRAY_TEX_UV2]=_occlusion
	arr[Mesh.ARRAY_INDEX]=_tris
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
	return mesh

func _lock(s:float,u:float,layer:int) -> void:
	var base:=layer==0
	var fringe:=u<.126
	var phase:=_rng.randf()*TAU
	var under:=_rng.randf_range(-.001,.001) if base else _rng.randf_range(.002,.012)
	var width:=_rng.randf_range(.0077,.0100) if _solo else _rng.randf_range(.010,.013)
	var depth:=_rng.randf_range(.0047,.0076)
	if layer==1:
		width=_rng.randf_range(.0011,.0025)
		depth=width*.66
	elif layer==2:
		width=_rng.randf_range(.00013,.00047)
		depth=width
	var shade:=_rng.randf_range(.73,1.34) if base else _rng.randf_range(.97,1.95)
	var phi:=lerpf(-1.022,1.12,u)
	var end:=lerpf(-.57 if _woman else -.42,PI*.504,u)
	# Different length for the two sides of a slanted part.
	var lift:=_volume*(1.-s*_part*9.)*(1. if _woman else .67)
	var length:=_length*(.93+.09*u)+_rng.randf_range(-.030,.018)
	if fringe:
		length*=.62+u*2.3+.05*s
		if _length<.27:length*=.94-.26*smoothstep(.13,.26,_length)
	if not _woman:
		length=.03+.066*smoothstep(.29,.64,u)-.025*exp(-pow((u-.29)/.086,2.))
		length+=_rng.randf_range(-.006,.007)
	if not base:length*=_rng.randf_range(.65,1.08)
	var crown:=22 if _solo else 12
	var fall:=(26 if _solo else 12) if _woman else 5
	var path:=PackedVector3Array()
	var outside:=PackedVector3Array()
	var n:=Vector3.ZERO
	var p:=Vector3.ZERO
	var drift:=_rng.randf_range(-1.,1.)
	for j in range(crown+1):
		var a:=float(j)/crown
		var t:=a*PI*.5
		var b:=lerpf(phi,end,smoothstep(.01,.91,a))
		n=Vector3(s*sin(t)*cos(end),cos(t)*cos(phi),sin(b)).normalized()
		var extra:=sin(PI*a)*lift*(.006+.011*pow(1.-u,2.))
		var volume:=.002*sin(a*6.+phase)*sin(t)+under*(.2+.8*sin(PI*a))
		if _solo:
			# Taper the crown volume gradually over the temples. Each root
			# shares the underlying part but follows its own shallow bend.
			extra*=1.-.54*smoothstep(.41,.99,a)
			volume+=.0017*sin(phase+3.4*a)*sin(a*PI)
		p=Vector3(0,.064,-.017)+n*Vector3(.082,.114,.102)
		p.x+=_part*pow(1.-a,2.)
		if not _woman:p.x*=.926
		p+=n*(extra+volume)
		p.y-=.006*pow(1.-a,3.)*absf(_part)*40.
		p.x+=s*.0025*sin(a*PI*3.+phase)*sin(a*PI)
		p.y+=.0025*sin(a*PI*2.+phase)*sin(a*PI)
		if u<.27:p.y-=sin(a*PI)*(.012 if _woman else .008)*(1.-u/.27)*lift
		if _solo:
			var fore:=1.-smoothstep(.0,.29,u)
			var curl:=sin(PI*a)
			var part_fade:=pow(1.-a,2.)
			p.x+=part_fade*(.004*sin(4.5*u)+.0011*sin(27.*u)+.0008*drift)
			p.x+=s*.003*curl*sin(4.8*a+7.*u+s)
			p.y+=fore*curl*(.003*sin(phase+4.*a)-.004*s)
			p.y+=.0038*sin(11.*u+phase*.4)*smoothstep(.63,1.,a)
			p.z-=fore*curl*(.0025+.002*s)
		path.append(p)
		outside.append(n)
	var edge:=p
	var radial:=n
	var length_ratio:=length/.333
	for j in range(1,fall+1):
		var f:=float(j)/fall
		var d:=f*length
		var a:=smoothstep(0.,.185,d)
		var wrap:=smoothstep(.0,.126,d)
		p=edge-Vector3.UP*d
		if _woman:
			var ripple:=sin(d*37.+u*12.+s*.8)
			var wave:=_wave*(ripple+.33*sin(d*52.+phase))*wrap
			var front:=fringe
			p.x+=s*((.023 if front else .009)*a+wave+.009*drift*f*f)
			p.z+=.012*wrap+.037*a+.009*sin(f*9.+u*13.)*a
			if front:
				p.z=edge.z-.036*a-.011*sin(d*39.+u*9.)*wrap
				p.x-=s*.008*sin(PI*clampf(d/.12,0.,1.))
			elif u<.36:
				p.z+=.047*wrap*(1.-u/.36)
			p+=radial*(sin(d*44.+phase)*under*wrap)
			if _solo:
				# Offset the waves slightly so the two sides settle independently.
				var loose:=1.-smoothstep(.04,.35,u)
				var w:=smoothstep(.0,.052,d)*loose
				p.x+=s*w*(.005*sin(d*48.+12.*u+s)+.003*sin(phase+d*61.))
				p.z+=w*(.005*sin(phase+d*31.)-.004*sin(d*40.+s))
		else:
			p-=radial*.013*f*f
		path.append(p)
		outside.append(radial)
	if _solo:
		# Smooth the tangent through the crown-to-temple junction. Blending
		# normals here avoids a straight specular seam at eye level.
		for pass_index in 3:
			var smoothed:=path.duplicate()
			var rounded:=outside.duplicate()
			for j in range(crown-5,crown+5):
				var w:=.28*(1.-smoothstep(1.,6.,absf(float(j-crown))))
				smoothed[j]=path[j].lerp((path[j-1]+path[j+1])*.5,w*2.)
				rounded[j]=outside[j].lerp((outside[j-1]+outside[j+1])*.5,w*2.).normalized()
			path=smoothed
			outside=rounded
		# Gently feather the heavy leading lock and lift narrow fibres.
		if fringe and base:
			width*=.88
			depth*=.78
		if not base:shade*=1.08
	var columns:=6 if base else (4 if layer==1 else 2)
	_strip(path,outside,crown,fall,columns,width,depth,shade,base)

func _strip(path:PackedVector3Array,outside:PackedVector3Array,crown:int,fall:int,columns:int,width:float,depth:float,shade:float,base:bool)->void:
	var start:=_points.size()
	var offset:=_rng.randf()*500.
	var prev:=Vector3.ZERO
	for j in path.size():
		var along:=(path[mini(j+1,path.size()-1)]-path[maxi(0,j-1)]).normalized()
		var across:=along.cross(outside[j]).normalized()
		if j>0 and across.dot(prev)<0.:across=-across
		prev=across
		var out:=across.cross(along)
		var f:=maxf(0.,float(j-crown)/fall)
		var v:=float(j)/(path.size()-1)
		var r:=(.69+.31*smoothstep(0.,.16,v))*(1.-.995*pow(f,3.))
		if not _woman:r=1.-.94*f*f
		if not base:r*=.34+.66*sin(PI*v)
		for k in columns:
			var q:=float(k)/(columns-1)
			var angle:=(q-.5)*PI*1.23
			var h:=cos(angle)
			var w:=sin(angle)
			if columns==2:
				h=.85
				w=signf(w)
			_points.append(path[j]+(across*w*width+out*h*depth)*r)
			_normals.append((out*maxf(.23,h)+across*w*.58).normalized())
			_dirs.append(Color(along.x*.5+.5,along.y*.5+.5,along.z*.5+.5,f))
			_uv.append(Vector2(offset+q*width*2230.,v))
			_occlusion.append(Vector2(shade*(.74+.26*maxf(h,.0)),.47+.53*smoothstep(0.,.115,v)))
			if j>0 and k>0:
				var i:=start+j*columns+k
				_tris.append_array(PackedInt32Array([i-columns-1,i-1,i,i-columns-1,i,i-columns]))

# Sparse layered edges around the temples, intentionally asymmetric. These
# curves tuck into the main volume at both ends of the fringe.
func _framing(s:float,idx:int) -> void:
	var path:=PackedVector3Array()
	var outside:=PackedVector3Array()
	var spread:=_rng.randf_range(-1.,1.)
	var lift:=_rng.randf_range(-.010,.005)
	var width:=_rng.randf_range(.00015,.00047)
	if idx%8==0:width=.00125
	var root:=Vector3(_part+.003*spread,.124+lift*.30,-.106)
	var c1:=Vector3(_part+.033*s,.116+lift,-.114+spread*.005)
	var c2:=Vector3(s*(.073+.009*spread),.099+lift,-.085+spread*.004)
	var temple:=Vector3(s*(.064+spread*.006),.059+lift,-.074+spread*.012)
	if not _woman:
		temple.z+=.010
		c2.y+=.009
	var count:=19 if _solo else 11
	var length:=_rng.randf_range(.058,minf(_length*.61,.196)) if _woman else _rng.randf_range(.005,.023)
	var fall:=14 if _solo else 7
	for i in count+1:
		var f:=float(i)/count
		var p:=root.bezier_interpolate(c1,c2,temple,f)
		p.y+=.0024*sin(f*TAU+spread*3.)*sin(PI*f)
		path.append(p)
		outside.append(Vector3(s*f*.84,.25*(1.-f),-1.).normalized())
	for i in range(1,fall+1):
		var f:=float(i)/fall
		var d:=length*f
		var p:=temple-Vector3.UP*d
		p.x+=s*(.006*sin(d*36.+.33*spread)*smoothstep(.0,.02,d)+.013*f*f) if _woman else s*.005*f
		p.z+=.012*sin(d*32.+spread*.73)*smoothstep(0.,.033,d)-.017*f*f if _woman else .011*f
		path.append(p)
		outside.append(Vector3(s*.7,0,-1.).normalized())
	_strip(path,outside,count,fall,4,width,width*.62,_rng.randf_range(.82,1.64),false)

# A few families of wisps follow the same loose S-shaped curve, with
# individual flyaways. Coordinates are in head space, in metres. The
# cheek and forehead tangents match at the temple to avoid a visible kink.
func _loose_lock(s:float,idx:int) -> void:
	var group:=idx%5
	var loose:=group==0
	var wide:=s>0.
	var drift:=_rng.randf_range(-1.,1.)
	var strand:=_rng.randf_range(-1.,1.)
	var fanned:=float(group)*.25
	var jitter:=.0036*drift
	var phase:=_rng.randf()*TAU
	var root:=Vector3(_part+.0016*strand,.124+.003*fanned,-.105+.0014*drift)
	var c1:=Vector3(_part+s*.034,.12+.011*fanned+jitter,-.117+jitter)
	var c2:=Vector3(s*(.054+.022*fanned+jitter),.100+.009*fanned+jitter,-.098+.011*fanned)
	var temple:=Vector3(s*(.059+.017*fanned+jitter),.067+.004*strand,-.088+.021*fanned+.002*drift)
	if wide:
		c1.y-=.008
		c2.y-=.009
		c2.x-=s*.004
	else:
		c2.x+=s*.002
		c2.y+=.004
	if loose:
		c1.y-=.006
		c2.y-=.006
		temple.x+=s*.001
	var length:=.129+.049*fanned+.018*strand+.011*s
	if loose:length*=.71
	var heel:=temple+(temple-c2)*.85
	var bend:=Vector3(s*(.048+.027*fanned+jitter),temple.y-length*.6,-.089+.016*fanned+jitter)
	var tip:=Vector3(s*(.077+.017*fanned+.009*strand),temple.y-length,-.084-.013*fanned+.005*drift)
	var path:=PackedVector3Array()
	var normals:=PackedVector3Array()
	var top:=21
	var tail:=23
	for i in range(top+1):
		var t:=float(i)/top
		var p:=root.bezier_interpolate(c1,c2,temple,t)
		p.y+=.0019*sin(phase+t*5.)*sin(PI*t)
		path.append(p)
		normals.append(Vector3(.68*t*s,.24*(1.-t),-1.).normalized())
	for i in range(1,tail+1):
		var t:=float(i)/tail
		var p:=temple.bezier_interpolate(heel,bend,tip,t)
		var curl:=sin(PI*t)*smoothstep(.0,.24,t)
		p.x+=s*curl*(.004*sin(t*7.+.51*s+fanned)+.002*sin(phase+t*6.))
		p.z+=curl*(.006*sin(t*7.+s)-.0025)
		path.append(p)
		normals.append(Vector3(s*(.68-.32*t),.0,-1.).normalized())
	var width:=_rng.randf_range(.00016,.00043)
	if idx<5:width=.00062 if loose else .00155
	elif idx<10 and not loose:width=.00078
	_strip(path,normals,top,tail,4,width,width*.59,_rng.randf_range(1.09,1.83),false)

