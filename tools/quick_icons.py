"""Rebuild ChatCat's Favorites icons. Use Python, Pillow and NumPy."""
import re,sys,math
from pathlib import Path
import numpy as np
from PIL import Image as I, ImageDraw as D, ImageFilter as F, ImageChops as C
out=Path(__file__).resolve().parents[1]/'Textures'
S=int(sys.argv[1]) if len(sys.argv)>1 else 5
N=128*S; dims=(N,N); BIC=I.Resampling.BICUBIC;LZ=I.Resampling.LANCZOS
rng=np.random.default_rng(807)
y,x=np.mgrid[0:N,0:N].astype('f')/S
def col(h):return np.array(tuple(bytes.fromhex(h.lstrip('#'))),dtype='f')
def noise(w,h=0,theta=0):
 a=I.fromarray(rng.normal(size=(int(128/(h or w)),int(128/w))).astype('f')).resize(dims,BIC)
 if theta:a=a.rotate(theta,resample=BIC)
 return np.asarray(a)
fine=noise(.27); paper=noise(.54); medium=noise(1.18); fleck=noise(.38,1.8,32);grain=noise(1.83,4.8,-42); wash=noise(4.45); wash2=noise(8.5)
texture=5*fine+7.2*paper+6.3*medium+5.8*fleck+5*grain+4.6*wash+2*wash2
jitter=.008*medium+.004*paper+.009*grain+.012*wash

def new(m='L'):return I.new(m,dims)
def points(path):
 seq=iter(re.findall(r'[A-Z]|-?[\d.]+',path));p=[]
 def pt(i=None):return np.array([float(next(seq) if i is None else i),float(next(seq))])
 for c in seq:
  if c=='C':
   a,b,d,e=p[-1],pt(),pt(),pt(); p.extend([(1-u)**3*a+3*u*(1-u)**2*b+3*u*u*(1-u)*d+u**3*e for u in np.linspace(.04,1,25)])
  elif c=='Q':
   a,b,d=p[-1],pt(),pt(); p.extend([(1-u)**2*a+2*u*(1-u)*b+u*u*d for u in np.linspace(.04,1,25)])
  else:p.append(pt(c))
 return [tuple(round(t*S) for t in v) for v in p]
def P(s):
 m=new();D.Draw(m).polygon(points(s),fill=255);return m
def E(a,b,r,t=None):
 t=t or r;m=new();D.Draw(m).ellipse(tuple(round(v*S) for v in (a-r,b-t,a+r,b+t)),fill=255);return m
def L(s,w):
 pts=points(s); m=new();d=D.Draw(m);d.line(pts,fill=255,width=max(1,round(w*S)),joint='curve');r=w*S*.47
 for a,b in (pts[0],pts[-1]):d.ellipse((a-r,b-r,a+r,b+r),fill=255)
 return m
def clip(m,k):return C.multiply(m,k)
def cut(m,k):return C.subtract(m,k)
def blur(m,v):return m.filter(F.GaussianBlur(v*S))
def grow(m,w):
 b=m.getbbox()
 if not b:return m
 k=round(abs(w)*S);a=max(0,b[0]-k-3);c=max(0,b[1]-k-3);d=min(N,b[2]+k+3);e=min(N,b[3]+k+3)
 if not k:return m
 q=m.crop((a,c,d,e));q=q.filter((F.MaxFilter if w>0 else F.MinFilter)(2*k+1));out=new();out.paste(q,(a,c));return out
def off(m,a=0,b=0):
 q=new();q.paste(m,(round(a*S),round(b*S)));return q
def turn(m,d,c=(64,52)):return m.rotate(d,center=(c[0]*S,c[1]*S),resample=BIC)
def paint(m,h,op=1):
 if isinstance(m,str):m=P(m)
 if isinstance(h,str):im=I.new('RGB',dims,'#'+h)
 else:im=I.fromarray(np.clip(h,0,255).astype('uint8'))
 im.putalpha(m if op==1 else m.point(lambda p:round(p*op)));art.alpha_composite(im)
def ramp(h,v):
 colors=np.array([col(a) for a in h.split()]);t=np.clip(v,0,1)*(len(colors)-1);i=np.minimum(t.astype('i'),len(colors)-2);f=(t-i).astype('f')[...,None]
 return colors[i]*(1-f)+colors[i+1]*f
def shade(m,h,axis=None,b=0,light=1,op=1):
 if isinstance(m,str):m=P(m)
 a,c,d,e=np.array(m.getbbox())/S
 if axis is None:axis=.78*(y-c)/(e-c)+.22*(x-a)/(d-a)
 rgb=ramp(h,axis+jitter)
 if b:
  dy,dx=np.gradient(np.asarray(blur(m,b*.55),dtype='f')/255.);n=(dx*.65+dy*.86)*b*S*1.5
  rgb+=np.maximum(n,0)[:,:,None]*np.array([82,78,62])*light;rgb*=np.maximum(.32,1+np.minimum(n,0)*.63*light)[:,:,None]
 paint(m,rgb,op)
def edge(m,d=1.4,c='180f14'):
 paint(grow(m,d),c)
def line(s,w,h,op=1):paint(L(s,w),h,op)

ink='110c13';brown='352018'
metal='e1e1cf 94a3b0 58697b 293442 171821'
brass='ffdf94 e6aa54 9e5927 522b16';bronze='e9b165 a5672e 75401e 35201a'
parchment='ffedba e8c182 c09558 7c4d30'
def finish(name,extent,tilt):
    pic=turn(art,tilt,(64,64))
    alpha=pic.getchannel('A');v=np.array(pic,dtype='f')[:,:,:3]*.949;v+=1.18*texture[:,:,None]*np.clip(v.mean(2)/76,.26,1.2)[:,:,None]*np.array([1,.97,.90]);v+=np.maximum(0,fine+paper-1.25)[:,:,None]*10
    pic=I.fromarray(np.uint8(np.clip(v,0,255)));pic.putalpha(alpha)
    ix=np.clip(np.rint((x+.5/S+.14*paper+.16*medium+.165*grain)*S).astype(int),0,N-1)
    iy=np.clip(np.rint((y+.5/S+.13*fleck+.13*wash+.17*medium)*S).astype(int),0,N-1)
    pic=I.fromarray(np.asarray(pic)[iy,ix]).filter(F.GaussianBlur(S*.18))
    a,b,c,d=pic.getchannel('A').point(lambda z:255 if z>=110 else 0).getbbox()
    diam=2*round(max(c-a,d-b)*64/extent);cx=(a+c)//2;cy=(b+d)//2+S
    pic=pic.crop((cx-diam//2,cy-diam//2,cx+diam//2,cy+diam//2));shadow=I.new('RGBA',pic.size,'#06050d');mask=I.new('L',pic.size)
    mask.paste(blur(pic.getchannel('A'),2.25),(0,3*S));shadow.putalpha(mask.point(lambda a:round(a*.94)));shadow.alpha_composite(pic)
    im=shadow.resize((128,128),LZ);im.save(out/(name+'.tga'),format='TGA')

def stud(u,v,r=2.6):
    paint(E(u+.3,v+.6,r+.8),ink);shade(E(u,v,r),brass,b=.9);paint(E(u-.6,v-.8,r*.41,r*.3),'ffebae')

def die():
    global art
    art=new('RGBA')
    shell=P('16 39 Q 16 34 21 32 61 13 Q 65 11 71 14 108 33 Q 113 35 113 40 111 84 Q 111 91 105 94 65 115 Q 60 117 55 114 20 93 Q 16 91 16 86')
    edge(shell,3,ink);shade(shell,'f8da9c c4904c 975321 643415 261411',b=2.6)
    # A heavy, hand-carved bone die with the same warm ivory as Say.
    left=P('19 40 Q 20 37 23 39 59 57 Q 62 58 62 62 60 109 Q 59 112 55 110 22 91 Q 19 89 19 84')
    right=P('65 61 Q 65 58 69 56 107 38 Q 110 37 110 41 108 84 Q 108 89 102 92 66 111 Q 63 112 63 107')
    top=P('22 34 61 16 Q 65 14 69 16 106 35 67 54 Q 64 56 59 53')
    edge(left,.95,'563824');shade(left,'f3d99e e5c38d c59e6e 956740 70442a',(y-39)/74+.12*(x-26)/44,b=2.15,light=.77)
    edge(right,1.12,'362016');shade(right,'cca976 b78a5d 986944 724229 482518',(y-36)/80+.14*(x-65)/50,b=2.4,light=.73)
    edge(top,.93,'85552d');shade(top,'fff7cf f5e3b6 e6c796 c09a6b',.2+.52*(x-18)/96+.11*(y-18)/40,b=1.6,light=.65)
    # The pip sockets follow the oblique faces rather than circular screen dots.
    def pip(u,v,deg):
        m=turn(E(u,v,5.05,6.72),deg,(u,v));paint(off(m,-.5,1.35),'f6ca88',.86 if deg>0 else .54);paint(grow(m,.64),'462411');shade(m,'130d15 231619 4c291a 794326',(y-v+6)/14,b=.62,light=.38)
        paint(clip(m,off(m,1.5,2)),'1f1213',.45)
    for a,b in [(31,57),(51,67),(41,75),(30,84),(50,95)]:pip(a,b,25)
    for a,b in [(97,58),(86,76),(75,94)]:pip(a,b,-24)
    paint(E(64,35,10,6),'ffedc1');paint(E(64,33.5,10.2,6.2),'572218');shade(E(64,34.5,8.75,4.7),'581b16 a53023 d54828 e7793b',b=.6,light=.42)
    line('27 35 45 26',1.7,'fff5c8',.85);line('39 44 56 52',1.12,'fff7cd',.9)
    paint('62 60 64 59 63 93 61 100','f4ce88',.83)
    for stroke in ['25 41 29 43 27 46 28 48','82 50 86 50 83 54','35 95 40 99 37 93','91 98 95 90 91 93','20 71 24 74 19 77','72 19 70 24 74 21','51 23 47 28 51 27']:
        paint(stroke,'7e5435',.83)
    # Hammered bronze corner shoes and a narrow worn leading edge.
    for plate in ['16 44 17 36 21 32 31 28 24 36 23 41 19 51','49 110 56 109 62 101 68 109 76 109 63 116 58 116','99 33 105 31 111 34 113 41 111 50 106 40','100 94 109 81 111 89 107 92']:
        shape=clip(shell,P(plate));edge(shape,.76,'462816');shade(shape,bronze,b=1.1)
    stud(21,37,2.1);stud(108,37,2.1);stud(62,111,2.1)
    finish('commands_roll',101,10)

def favorite():
    global art
    art=new('RGBA')
    paper=P('22 25 Q 22 17 33 17 87 21 Q 96 22 93 33 84 98 Q 84 110 73 111 16 104 Q 11 101 15 91 Q 24 65 22 25')
    edge(paper,2.8,ink);shade(paper,bronze,b=2.1)
    inner=P('26 26 90 29 87 48 84 51 86 53 81 93 19 91 23 75 26 73 24 71')
    edge(inner,.9,brown);shade(inner,'b07c48 e6c088 f2d59c deb579 9e6639',b=2.2,light=.7)
    line('29 40 26 83 58 85',1,'a47645');line('30 40 28 83 57 86',.8,'fff1bc',.8)
    for i,end in enumerate((71,63,53,48)):
        y0=43+i*9; line(f'35 {y0} {end} {y0+2}',2.25,'755131',.9);line(f'34 {y0+1.7} {end-4} {y0+3.7}',.86,'fff1ad',.63)
    # Rolled lips of the parchment.
    for shape in ['18 30 Q 16 15 27 15 92 20 Q 82 22 84 35 24 32 Q 19 32 18 30','12 94 Q 13 87 19 87 74 92 Q 70 103 77 110 20 105 Q 11 104 12 94']:
        m=P(shape);edge(m,1.8,'211316');shade(m,'865631 e4ae68 fce0a2 d8a264 754320 44241c',b=1.55)
    for u,v in [(23,24),(18,96)]:
        m=E(u,v,5.4,8.7);edge(m,1.1,'371b11');shade(m,parchment,b=1.3);shade(E(u,v+.35,3.15,5.42),'33191a 74471f ac7345',b=.6)
    # Cold-steel blue quill over warm ochre like the reload panel.
    feather=P('55 79 60 60 67 47 71 51 73 40 87 26 88 33 93 22 Q 101 14 117 11 115 26 111 41 102 55 94 55 97 58 85 68 74 70 78 73 65 79')
    paint(off(blur(grow(feather,2),1.5),-.4,3),'20141b',.72);edge(feather,2.45,ink);shade(feather,'c7d6d0 91adc0 65859f 38546d 24384b',b=1.9,light=.84)
    vane=clip(feather,P('53 82 Q 83 54 115 14 120 51 92 79 64 87'))
    shade(vane,'7495ad 42627b 284157 172133',b=1,light=.64)
    for stroke in ['68 62 66 53 72 60','74 55 74 45 79 52','82 45 82 34 87 42','94 31 95 25 98 30','78 63 91 60 83 66','86 54 101 48 94 55','99 38 112 31 107 37']:
        paint(clip(feather,P(stroke)),'c2d0d0',.75)
    line('49 87 Q 92 48 114 16',3.15,'231b20');line('49 87 Q 92 48 114 16',1.48,'f5d89c')
    nib=P('41 94 46 82 57 75 61 79 53 88');edge(nib,1.17,ink);shade(nib,brass,b=1.45);line('42 94 49 88',.86,'36201b')
    # Small wax stamp seals the lower right.
    ribbon=P('65 91 85 94 86 116 76 110 66 116');edge(ribbon,1.56,ink);shade(ribbon,'b54029 82211d 50171a',b=1.5)
    seal=E(76,91,13.5,13);edge(seal,1.7,'321718');shade(seal,'e8653b b33124 722122 45191d',b=2.1)
    shade(E(76,91,9),'86261e c0482e 9e3424',b=1.3);star=P('76 83 78 89 84 91 78 93 76 99 74 93 68 91 74 89');edge(star,.85,'67231b');shade(star,brass,b=1)
    finish('commands_favorite',107,-4)

def links():
    global art
    art=new('RGBA')
    # A brass-rimmed chat bubble with two interlocking links.
    bubble=P('31 20 96 20 Q 114 20 115 38 115 77 Q 114 95 95 96 62 96 32 116 35 96 Q 12 96 12 77 12 39 Q 12 20 31 20')
    edge(bubble,3,ink);shade(bubble,brass,b=3)
    inset=P('32 26 95 26 Q 109 26 109 39 109 76 Q 109 89 94 89 59 89 40 103 42 89 32 89 Q 18 89 18 76 18 40 Q 18 26 32 26')
    edge(inset,1.6);shade(inset,'4a9cbd 246387 163360 121a30',b=3)
    for stroke in ('65 44 50 44 C 31 44 31 71 50 71 65 71', '63 44 78 44 C 97 44 97 71 78 71 63 71', '54 57 74 57'):
        m=turn(L(stroke,8.6),34,(64,57))
        edge(m,2.2,ink);shade(m,'ffffdb ffd582 e49038 bd6422',b=2.1)
    finish('commands_links',106,-4)

if __name__=='__main__':
    die();favorite();links()
