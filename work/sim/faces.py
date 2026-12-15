import numpy as np,json,struct
from scipy.interpolate import RBFInterpolator
from pathlib import Path
P=Path('work/heads')
D=Path('outputs/FSB_Godot/assets/visages')
tiles=json.loads((P/'scanned.json').read_text())
anchors=json.loads((P/'landmarks.json').read_text())
def geom(file):
 v,n,t=[],[],[]
 for l in (P/(file+'.obj')).read_text().splitlines():
  if l.startswith('v '):v.append(list(map(float,l.split()[1:4])))
  if l.startswith('vn '):n.append(list(map(float,l.split()[1:4])))
  if l.startswith('f '):t.append([int(x.split('/')[0])-1 for x in l.split()[1:]][::-1])
 return np.array(v),np.array(n),np.array(t,dtype=np.int32)
def smooth(a,b,x):
 r=np.clip((x-a)/(b-a),0,1)
 return r*r*(3-2*r)
meta=[]
for key,tile in enumerate(tiles):
 fem=tile['row']==0
 sex='female' if fem else 'male'
 m=anchors[sex];q=np.array(tile['points'])
 src=[];dst=[]
 def add(pos,uv):
  src.append(np.array(pos[:2])*1000)
  dst.append(uv)
 def pair(coords,indices):
  for s,p in zip(coords[::-1],indices):add(s,q[p] if isinstance(p,int) else p)
 pair(m['eye_inner'],(133,362))
 pair(m['eye_outer'],(33,263))
 pair(m['lid_upper'],(159,386))
 pair(m['lid_lower'],(145,374))
 pair(m['nostrils'],(q[1]*.15+q[2]*.85+np.array([-.047,0]),q[1]*.15+q[2]*.85+np.array([.047,0])))
 pair(m['nose_alar'],(98,327))
 add(m['nose_tip'],q[1]*.79+q[4]*.21)
 pair(m['mouth_corners'],(61,291))
 add(m['mouth_seam'],q[13])
 add(m['upper_lip_border'],q[0])
 add(m['lower_lip_border'],q[17])
 add(m['chin'],q[152]*.96+q[17]*.04)
 add(m['chin_front'],q[17]*.54+q[152]*.46)
 for pair0,ii in zip(m['brow'],[(107,336),(66,296),(105,334),(70,300)]):pair(pair0,ii)
 if key==0:
  # Eyes, lips and nose sit on curved surfaces. Register the eyelid rims to
  # the lash roots and the corners to the actual crease instead of the liner.
  dst[:8]=[[.430,.472],[.599,.472],[.269,.456],[.759,.456],
           [.352,.427],[.675,.427],[.352,.479],[.675,.479]]
  dst[8:10]=[[.474,.675],[.570,.675]]
  dst[12]=[.520,.641]
  dst[13:16]=[[.388,.782],[.657,.782],[.523,.800]]
  # A softly arched brow, with room above the outer lid.
  for i in range(20,28):src[i][1]+=3.4 if i in (20,21) else 2.6
 for a in [-1,1]:
  add([a*.062,.03],q[127 if a>0 else 356]*.85+q[1]*.15)
  add([a*.064,-.004],q[234 if a>0 else 454]*.87+q[2]*.13)
  add([a*.049,-.043],q[172 if a>0 else 397]*.93+q[13]*.07)
  add([a*.036,-.057],q[150 if a>0 else 379]*.94+q[17]*.06)
  add([a*.049,.074 if fem else .086],np.array([.525-a*.196,.211]))
  add([a*.012,.054 if fem else .065],.52*q[107 if a>0 else 336]+.48*q[10])
 add([0,.093 if fem else .104],(q[10][0],.122 if key<4 else .069))
 fx=RBFInterpolator(np.asarray(src),np.array(dst),kernel='thin_plate_spline',smoothing=1.3)
 scale=1. if fem else .925
 origin=np.array([0,.0356,-.009] if fem else [0,.027,-.002])
 segments=[]
 for part in [0,1]:
  v,n,faces=geom(sex+('_eyes' if part else ''))
  uv=fx(v[:,:2]*1000)
  uv[:,0]=np.clip(uv[:,0],.188,.836)
  uv[:,1]=np.clip(uv[:,1],.094,.984)
  if key==0 and part:
   # Register the corneas separately from the lids, to keep the gaze parallel.
   uv[:,0]=np.where(v[:,0]>0,.352,.675)-(v[:,0]-np.sign(v[:,0])*.02875)*5.45
   uv[:,1]=.450-(v[:,1]-.0283)*5.30
  uv=(uv+[tile['col'],tile['row']])/[tile['nx'],tile.get('ny',2)]
  v=v*scale+origin
  x,y,z=v.T
  # Blend outskirts of the face on the temples, neck and ears.
  mask=smooth(-.013,-.072,z)*smooth(.078,.052,abs(x))*smooth(-.039,-.012,y)*smooth(.148,.105,y)
  if part:mask[:]=1
  # Small structural changes to jaw width, cheekbones and nose on individual characters.
  # Keep orbital shape, the neck seam and hairline fixed.
  deep=smooth(-.041,-.082,z)
  cheeks=smooth(.021,.062,abs(x))*np.exp(-((y-.037)/.029)**2)
  v[:,0]*=1.+[.009,.052,.028,.075,-.024,.087,-.026,-.015,.034,.02][key]*deep*np.exp(-((y+.001)/.042)**2)
  v[:,2]+=.004*np.exp(-(x/.021)**2-((y-.037)/.024)**2)*deep
  v[:,2]-=[.003,.001,.001,.004,.001,.001,.003,.004,.005,.003][key]*cheeks*deep
  if key==0:
   x,y,z=v.copy().T
   wide=abs(x)
   # Blend shape deltas in metres. Shared orbital motion keeps the lid
   # edges on the cornea. Only move the skin in front of the ear plane.
   orbit=np.exp(-((wide-.028)/.023)**4-((y-.063)/.019)**4)*smooth(-.060,-.081,z)
   v[:,0]+=np.sign(x)*orbit*(.0013+.046*(wide-.028))
   v[:,1]+=orbit*(.052*(wide-.028)+.105*(y-.063))
   if not part:
    front=smooth(-.014,-.065,z)
    taper=np.exp(-((y+.017)/.032)**2)*smooth(.004,.043,wide)
    v[:,0]*=1.-.091*taper*front
    v[:,1]+=.0019*front*np.exp(-((y+.029)/.016)**2)
    nose=np.exp(-(wide/.018)**2-((y-.033)/.017)**2)*deep
    v[:,0]-=.106*x*nose
    v[:,1]+=.00086*nose
    v[:,2]+=.0028*nose
    # Smile through both cheeks, with a shallow dimple at the corners.
    corner=np.exp(-((wide-.025)/.013)**2-((y-.003)/.014)**2)*deep
    cheek=np.exp(-((wide-.036)/.019)**2-((y-.033)/.021)**2)*deep
    v[:,1]+=.00345*corner+.0012*cheek
    v[:,0]+=np.sign(x)*.0013*corner
    v[:,2]+=.00115*corner-.0015*cheek
   # Refit the normals after reshaping so the highlights follow the smile.
   tri=v[faces]
   area=np.cross(tri[:,1]-tri[:,0],tri[:,2]-tri[:,0])
   if (area*n[faces[:,0]]).sum()<0:area*=-1
   nn=np.zeros_like(v)
   for idx in faces.T:np.add.at(nn,idx,area)
   normals=nn/np.maximum(np.linalg.norm(nn,axis=1,keepdims=True),1e-12)
   n=np.where((normals*n).sum(axis=1,keepdims=True)>.35,normals,n)
  eye=np.full(len(v),float(part))
  if not part:
   # Individual per-vertex weight for skin immediately above the eye opening.
   eyelid=smooth(.016,.010,abs(abs(x)-.029))*smooth(.010,.003,abs(y-.067))*smooth(-.080,-.091,z)
   eye=-eyelid
  segments.append((v,n,uv,np.stack([mask,eye],axis=1),faces))
 with (D/('face%d.bin'%key)).open('wb') as f:
  for v,n,uv,factors,faces in segments:
   f.write(struct.pack('<II',len(v),faces.size))
   for mat in [v,n,uv,factors]:f.write(mat.astype('<f4').tobytes())
   f.write(faces.astype('<i4').tobytes())
 meta.append(dict(sheet=tile['sheet'],color=tile['color'],eye=float(m['lid_upper'][0][1]*scale+origin[1]-.0045),lip=float(m['mouth_seam'][1]*scale+origin[1]),brow=float(m['brow'][0][0][1]*scale+origin[1])))
(D/'identity.json').write_text(json.dumps(meta,indent=2))
print('Head geometry',len(meta),[(len(a[0]),len(a[-1])) for a in segments])

