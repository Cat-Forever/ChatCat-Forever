"""Deterministic ChatCat centre in the same polar space as the 8/9 sector dials."""
from pathlib import Path
import numpy as np
from PIL import Image
T=Path(__file__).resolve().parents[1]/'Textures'
N=1024
v=(np.arange(N,dtype='f')+.5)*160/N-80
x,y=np.meshgrid(v,v);r=np.hypot(x,y);ax=np.abs(x);ay=np.abs(y)
rng=np.random.default_rng(342)
n=rng.normal(0,1,(256,256)).astype('f').repeat(4,0).repeat(4,1)
shine=(-.45*x-.85*y)/np.maximum(r,1)
def rgb(h):return np.array(list(bytes.fromhex(h)),dtype='f')
def ramp(t, stops):
    pts,col=zip(*stops)
    return np.stack([np.interp(t,pts,ch) for ch in np.array([rgb(h) for h in col]).T],axis=2).astype('f')
def soft(d,w):return np.exp(-(d/w)**2)
def paint(pic,ink,m):
    if isinstance(ink,str):ink=rgb(ink)
    pic+=np.clip(m,0,1)[:,:,None]*(ink-pic)
def save(key,pic,alpha):
    raw=np.dstack([np.clip(pic,0,255),np.clip(alpha*255,0,255)])
    im=Image.fromarray((raw+.5).astype('uint8')).resize((256,256),Image.Resampling.LANCZOS)
    im.putalpha(im.getchannel('A').point(lambda a:0 if a<=7 else a))
    dest=T/('edit_'+key+'.tga');im.save(dest,'TGA');assert Image.open(dest).tobytes()==im.tobytes()
# Twin concave fields meet under a raised eight-sided exit key. The inner
# brass band ends before the gold rim of the dial (r=77.2 in UI units).
metal=ramp(r,[(0,'171f2b'),(27,'212833'),(46,'28323f'),(63,'1d2532'),(71,'121823'),(73,'0b0f15'),(74,'282328'),(74.7,'aa773d'),(75.2,'e2b463'),(75.85,'5e3e1d'),(76.5,'171418')]);metal+=(n*1.45+shine*3.5)[:,:,None]
# ornamented wings of the central badge
rail=np.maximum(ay-11.2,ax+ay*.96-45)
rail=np.minimum(rail, np.maximum(ay-1.1,ax-72))
paint(metal,'070b14',.85*soft(np.maximum(rail,0),4))
paint(metal,'0b0b0f',rail<2.1)
trim=ramp(y,[(-13,'4a301d'),(-11,'f6d389'),(-10,'b28744'),(-1,'bc8b4e'),(0,'ffe39a'),(.8,'b78444'),(4,'714722'),(10,'ad7937'),(12,'73421b')]);trim+=(n*4)[:,:,None]
paint(metal,trim,rail<1)
paint(metal,'21191b',rail<-.4)
paint(metal,ramp(y,[(-11,'3e4149'),(-9,'202636'),(7,'10141d'),(11,'27252a')]),rail<-1.4)
for xx,size in [(54,2.5),(69,3.8)]:
    jewel=abs(ax-xx)+ay
    for d,color in [(1.6,'100d0b'),(.55,'966839'),(-.3,'ffda7d'),(-1.4,'8a5022')]:paint(metal,color,jewel<size+d)
    paint(metal,'fff1b0',(jewel<size-.5)&(y<-.45))
# Small cat paw and gold strokes engraved at either pole, clear of text.
def stamp(pic,hot):
    h=ay-59
    pad=np.minimum.reduce([np.hypot(x,h+.5)-2.65,np.hypot(ax-1.98,h+1.85)-2.23,
                    np.hypot((ax-1.99)*1.17,(h-4.25)*.88)-1.58,np.hypot((ax-5.34)*1.11,h-1.9)-1.54])
    sweep=(ax>9.2)&(ax<35)&(abs(r-59)<(.77-.018*(ax-9)))
    paint(pic,'0e1016',.73*(pad<.65));paint(pic,'ffe7a0' if hot else 'c49451',pad<0)
    paint(pic,'fff0ad' if hot else 'f6d284',(pad<0)&(pad>-.52)&(h>0))
    paint(pic,'ffe8a7' if hot else 'ad8746',sweep)
    d=abs(ax-11.5)+abs(r-59);paint(pic,'f8dc8a' if hot else 'c9a563',d<1.7)
stamp(metal,False)
save('plate',metal,(r<76.7).astype('f'))
# Ember inset stops inside both rails: an unlit half never receives the glow.
room=np.minimum.reduce([72.8-r,rail-2.2,abs(ax-69)+ay-5.6,abs(ax-54)+ay-4.1])
for key,upper in [('erase',True),('clear',False)]:
    gold=ramp(r,[(0,'68330e'),(17,'895118'),(38,'a45d15'),(58,'b66d16'),(70,'de912d'),(74,'ffdc88')]);gold+=(n*1.8+soft(room,6)*40)[:,:,None]
    paint(gold,'ffe089',soft(room-.95,.8)*.93)
    stamp(gold,True)
    alpha=np.clip(room*2.6,0,1)*(.71+.22*soft(room,3.5))*(y<0 if upper else y>0)
    save(key,gold,alpha)
