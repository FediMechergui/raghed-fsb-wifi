"""Rebuild the outdoor grid and the survey CSV. Python 3.10+, numpy, shapely >=2."""
import sys, csv, json, math
from pathlib import Path
import numpy as np
from shapely import Polygon, contains_xy, Point

BASE = Path(__file__).resolve().parents[1] / 'data'
def read(name):
    return json.loads((BASE / (name+'.json')).read_text(encoding='utf8'))
ALT = '--alt' in sys.argv
campus, aps = read('campus'), read('alt' if ALT else 'aps')
H, W = 340, 400
Z, X = np.indices((H,W)) + 0.5
X -= W/2
Z -= H/2
outside = contains_xy(Polygon(campus['boundary']), X,Z)
walls = [Polygon(b['polygon']) for b in campus['buildings']]
for poly in walls:
    outside &= ~contains_xy(poly,X,Z)
x,z = X[outside],Z[outside]
# Sensitivity test only. A spectral class is not a measurement of radio path loss.
atten = np.zeros((34,40))
for r,c,cl,med in read('ndvi'):
    atten[r,c] = (0.0,0.07,0.22)[cl]
def compute(a,b):
    dx, dz = x-a, z-b
    dist = np.hypot(dx,dz)
    intersections = np.zeros_like(x)
    for p in walls:
        coords = list(p.exterior.coords)
        for (ox,oz),(tx,tz) in zip(coords,coords[1:]):
            ex,ez = tx-ox,tz-oz
            sx,sz = ox-a,oz-b
            det = dx*ez-dz*ex
            with np.errstate(divide='ignore',invalid='ignore'):
                t = (sx*ez-sz*ex)/det
                u = (sx*dz-sz*dx)/det
            intersections += ((t>0)&(t<1)&(u>=0)&(u<1))
    # Midpoint quadrature over steps no larger than 2 m, in the horizontal plane.
    n = int(math.ceil(dist.max()/2))
    vegetation = np.zeros_like(x)
    for j in range(n):
        fraction=(j+0.5)/n
        cell_x=((a+dx*fraction+200)/10).astype(int)
        cell_z=((b+dz*fraction+170)/10).astype(int)
        vegetation+=atten[cell_z,cell_x]
    veg = np.minimum(18.0,vegetation*dist/n)
    loss = 32.45+20*math.log10(5.2)+22*np.log10(np.hypot(dist,1.5))+15*intersections-20
    return np.rint(loss).clip(0,240).astype('uint8'),np.rint(veg).astype('uint8')
def stretch(line):
    raster = np.zeros((H,W),'uint8')
    raster[outside] = line
    return raster
layers = []
for ap in aps:
    pt=Point(ap['x'],ap['z'])
    assert Polygon(campus['boundary']).contains(pt) and not any(b.intersects(pt) for b in walls)
    layers.extend(map(stretch,compute(ap['x'],ap['z'])))
# Format u8 [mask, mag1, veg1, ..., mag8, veg8], row-major, north first.
np.stack([outside.astype('uint8'),*layers]).tofile(BASE / ('alt.bin' if ALT else 'radio.bin'))
rows=[]
print('Outdoor grid m²',outside.sum())
for band,correction in [('5 GHz',0),('2,4 GHz',7)]:
    for v in [1,0]:
        rssi = -np.stack(layers[0::2]).astype('int16')-v*np.stack(layers[1::2])+correction
        best = rssi.max(axis=0)
        ok = np.sum(best[outside]>=-67)
        print(band, v, ok, '%.2f'%(100*ok/outside.sum()), 'percent')
        for spot in campus['survey']:
            r,c = int(spot['z']+170),int(spot['x']+200)
            assert outside[r,c]
            ap=aps[np.argmax(rssi[:,r,c])]
            rows.append([spot['id'],spot['label'],spot['x'],spot['z'],band,'oui' if v else 'non',ap['id'],ap['unifi'],best[r,c],'à mesurer'])
        if v and not correction:
            print([i[6:9] for i in rows])
            for i,ap in enumerate(aps):
                no_one=np.delete(rssi,i,axis=0).max(axis=0)
                print(ap['id'],'loss if turned off',ok-np.sum(no_one[outside]>=-67))
with (BASE/('Releves_B.csv' if ALT else 'Releves.csv')).open('w',encoding='utf-8-sig',newline='') as f:
    w=csv.writer(f,delimiter=';')
    w.writerow(['Point','Secteur','Est local (m)','Sud local (m)','Bande','Atténuation végétale','AP du modèle','Repère UniFi initial','RSSI simulé (dBm)','RSSI terrain (dBm)'])
    w.writerows(rows)

