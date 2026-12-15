from pathlib import Path
from PIL import Image
import numpy as np
import mediapipe as mp
import json
p=Path('work/heads')
d=Path('outputs/FSB_Godot/assets/visages')
options=mp.tasks.vision.FaceLandmarkerOptions(base_options=mp.tasks.BaseOptions(model_asset_path=str(p/'landmarks.task')),num_faces=1,min_face_detection_confidence=.25,min_face_presence_confidence=.35)
data=[]
with mp.tasks.vision.FaceLandmarker.create_from_options(options) as lm:
 for name,nx,ny in [('raghed',1,1),('portrait',2,2),('campus',3,2)]:
  cells=np.asarray(Image.open(d/(name+'.png')).convert("RGB"))
  h,w=cells.shape[:2]
  for row in range(ny):
   for col in range(nx):
    if name=='portrait' and not (row or col):continue
    frame=np.ascontiguousarray(cells[h*row//ny:h*(row+1)//ny,w*col//nx:w*(col+1)//nx,:])
    result=lm.detect(mp.Image(image_format=mp.ImageFormat.SRGB,data=frame))
    assert result.face_landmarks
    pts=np.array([(t.x,t.y) for t in result.face_landmarks[0]])
    complexion=[]
    for q in [205,425,101,330,50,280,187,411,151]:
     x,y=(pts[q]*[frame.shape[1],frame.shape[0]]).astype(int)
     complexion.append(np.median(frame[y-5:y+6,x-5:x+6],axis=(0,1)))
    data.append(dict(sheet=name,row=row,col=col,nx=nx,ny=ny,color=np.median(complexion,axis=0).tolist(),points=pts.tolist()))
    print(name,row,col,np.round(pts[[468,473,13,152]].ravel(),3),data[-1]['color'])
(p/'scanned.json').write_text(json.dumps(data))

