from pathlib import Path
import sys
sys.path.insert(0,str(Path('work/voice/lib').resolve()))
import soundfile as sf,numpy as np
# A pair of original 8-bar themes, lead and drums on separate stems.
rate=24000
sec=60/96
beat=int(sec*rate)
length=beat*64
bed=np.zeros((length,2)); rhythm=bed.copy()
rng=np.random.default_rng(9175)
tau=2*np.pi
def add(track,part,x,pan):
 i=int(x*beat)%length
 n=len(part)
 chan=part[:,None]*np.sqrt([[1-pan,1+pan]])
 n0=min(n,length-i)
 track[i:i+n0]+=chan[:n0]
 track[:n-n0]+=chan[n0:]
def note(track,key,x,dur,gain,pan,kind):
 f=440*2**((key-69)/12)
 t=np.arange(int(dur*beat))/rate
 a=t*f*tau
 fl=np.minimum(1,(t[-1]-t)*8)
 if kind=='silk':
  # double-strung pluck, soft grace note and short soundboard resonance
  a=a-.17*f/120*np.exp(-t*58)+.018*np.sin(tau*4.6*t)
  u=(np.sin(a+.57*np.exp(-t*4.8)*np.sin(2*a))+.48*np.sin(1.003*a+.42)+.37*np.sin(2.002*a)*np.exp(-t*3.9)+.29*np.sin(a*3.004+.23)*np.exp(-t*3.1)+.19*np.sin(a*4.009+.5)*np.exp(-t*7))
  u*=np.exp(-t*2.64)*(1-np.exp(-t*590))
  u+=rng.normal(size=len(t))*.048*np.exp(-t*59)
 elif kind=='keys':
  u=(np.sin(a+.78*np.exp(-t*2.8)*np.sin(a*2.))+np.sin(1.003*a)*.61+.145*np.sin(a*.5))*np.exp(-t*.61)*(1-np.exp(-t*20))
 else:
  u=(np.sin(a+np.sin(a)*.32)+np.sin(a*2)*.22)*np.exp(-t*1.45)*(1-np.exp(-t*140))
 add(track,u*fl*gain,x,pan)
chords=[(38,[53,57,60,64]),(34,[53,57,62,65]),(31,[50,55,58,65]),(33,[52,55,58,61]),(38,[53,57,60,64]),(36,[52,55,60,62]),(34,[53,57,62,65]),(33,[52,55,58,61])]
for b in range(16):
 base=b*4
 lo,ch=chords[b%8]
 for j,n in enumerate(ch):
  note(bed,n,base+.095*j,5.6,.052,((j%2)*2-1)*.4,'keys')
  if b%2:note(bed,n,base+2.52+.026*j,2.1,.018,.2,'keys')
 for x,n,d in [(0,lo,2.42),(2.62,lo+12,.68),(3.45,lo+7,.55)]:
  note(bed,n,base+x,d,.13 if x==0 else .052,-.05,'bass')
 for x in range(8):
  start=base+x*.5+(.035 if x%2 else .005)
  t=np.arange(3600)/rate
  noise=rng.normal(size=len(t))
  u=np.diff(noise,prepend=0)*np.exp(-t*(35 if x in [3,7] else 82))
  add(rhythm,u*(.010 if x%2 else .006),start,.37 if x%2==0 else -.16)
  if x in [0,3,5]:
   u=np.sin(tau*(54*t-.85*np.exp(-t*46)))*np.exp(-t*21)
   add(rhythm,u*(.22 if x==0 else .12),start,0.)
  if x==4 or (x==7 and b%4==3):
   v=(np.sin(tau*204*t)+np.sin(tau*342*t)*.43)*np.exp(-t*26)+noise*np.exp(-t*34)*.63
   add(rhythm,v*(.070 if x==4 else .038),start,-.32)
phrase=[(0,62),(1.,65),(1.72,64),(2.,62),(3.45,57),(4.,58),(5.55,62),(6.55,65),(7.46,64),(8.,62),(9.55,58),(10.45,57),(11.,55),(12.,57),(13.5,61),(13.72,62),(14.,64),(15.52,61),(16.,62),(18.,69),(19.42,70),(20.,69),(21.,65),(22.5,64),(23.,62),(24.,65),(25.,62),(26.5,58),(27.,57),(28.,61),(28.47,64),(29.,67),(30.48,64),(31.,61)]
for i,(x,n) in enumerate(phrase):
 for bar in [0,32]:
  if bar==0 and (i<5 or 15<i<23):continue
  note(bed,n,x+bar+.014,2.8,.088*rng.uniform(.73,1.02),-.28 if bar==0 else .17,'silk')
  if bar==32 and i%3==1:note(bed,n+12,x+bar+.08,2.,.022,-.42,'silk')
p=Path('outputs/FSB_Godot/assets/audio')
for k,path,level in [(bed,'sillage',.117),(rhythm,'sillage_pulse',.093)]:
 stereo=k.copy()
 for d,g in [(.061,.091),(.089,.08),(.114,.06),(.23,.045),(.47,.10 if path=='sillage' else .011),(.939,.048 if path=='sillage' else .01)]:
  stereo+=np.roll(k[:,::-1],int(d*rate),axis=0)*g
 out=np.tanh(stereo*level/np.std(stereo))
 with sf.SoundFile(p/(path+'.ogg'),mode='w',samplerate=rate,channels=2,format='OGG',subtype='VORBIS') as s:
  for chunk in np.array_split(out,480):s.write(chunk)
 print(path,np.max(abs(out)),np.std(out),len(k)/rate)


