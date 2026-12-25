"""Tileable ground materials: colour in RGB with height in A, and a normal map for each."""
import numpy as np, sys
from PIL import Image
from scipy.ndimage import gaussian_filter
from scipy.spatial import cKDTree
N=1024
out=sys.argv[1]
def rng(s): return np.random.default_rng(s)
def noise(seed,scale):            # periodic band-limited noise, 0..1
    a=gaussian_filter(rng(seed).standard_normal((N,N)),scale,mode='wrap')
    a=(a-a.mean())/a.std(); return np.clip(a*.22+.5,0,1)
def fbm(seed,scale,o=5):
    t=0;w=0
    for i in range(o): k=.55**i; t=t+k*noise(seed+i,max(scale/2**i,.6)); w+=k
    return t/w
yy,xx=np.mgrid[0:N,0:N].astype(float)
def voronoi(seed,n,ax=1.,ay=1.,warp=0,ws=30):
    r=rng(seed); p=r.random((n,2))*N
    q=np.concatenate([p+[i*N,j*N] for i in(-1,0,1) for j in(-1,0,1)]); ids=np.tile(np.arange(n),9)
    wx=(fbm(seed+50,ws)-.5)*warp; wy=(fbm(seed+60,ws)-.5)*warp
    t=cKDTree(q*[ax,ay]); d,i=t.query(np.stack([(xx+wx)*ax,(yy+wy)*ay],-1),k=2,workers=-1)
    return d[...,0],d[...,1],ids[i[...,0]]
def pebbles(seed,n,rmin,rmax):    # scattered rounded stones: height and id
    r=rng(seed); h=np.zeros((N,N)); ident=np.zeros((N,N),int)-1
    for k in range(n):
        cx,cy=r.random(2)*N; R=r.uniform(rmin,rmax); a=r.random()*np.pi; e=r.uniform(.6,.95)
        dx=(xx-cx+N/2)%N-N/2; dy=(yy-cy+N/2)%N-N/2
        u=(dx*np.cos(a)+dy*np.sin(a))/R; v=(-dx*np.sin(a)+dy*np.cos(a))/(R*e)
        d=(np.abs(u)**2.5+np.abs(v)**2.5); z=np.sqrt(np.clip(1-d,0,1))*(R/rmax)
        m=z>h; h=np.where(m,z,h); ident=np.where(m,k,ident)
    return h,ident
def ramp(t,stops):
    p=[s[0] for s in stops]; return np.stack([np.interp(t,p,[int(s[1][i:i+2],16)/255 for s in stops]) for i in(0,2,4)],-1)
def save(name,col,h,strength):
    h=(h-h.min())/(h.max()-h.min())
    gx=(np.roll(h,-1,1)-np.roll(h,1,1))*strength; gy=(np.roll(h,-1,0)-np.roll(h,1,0))*strength
    n=np.stack([-gx,-gy,np.ones_like(h)],-1); n/=np.linalg.norm(n,axis=-1,keepdims=True)
    Image.fromarray((np.dstack([np.clip(col,0,1),h])*255).astype('u1'),'RGBA').save(f'{out}/{name}_c.png')
    Image.fromarray(((n*.5+.5)*255).astype('u1')).save(f'{out}/{name}_n.png')
def soil():
    base=fbm(1,42); fine=fbm(9,5,3); ph,pid=pebbles(3,150,7,30); tone=rng(4).random(150)
    h=base*.45+fine*.22+ph*.55
    c=ramp(np.clip(base*.6+fine*.4+(noise(30,90)-.5)*.5,0,1),[(0.2,'2f1a14'),(.45,'5a3323'),(.65,'7d4a2e'),(.85,'a56a3f')])
    pc=ramp(tone[pid],[(0,'5b4a44'),(.5,'86705f'),(1,'a89078')])*(.75+.35*fine[...,None])
    m=np.clip(ph*6,0,1)[...,None]; save('soil',c*(1-m)+pc*m,h,26)
def clay():
    warp=fbm(100,70)*150; band=(yy+warp)/N*9; t=.5+.5*np.sin(2*np.pi*np.round(band*0+band,3))
    crack=voronoi(110,46,1,1.7,60); e=np.clip((crack[1]-crack[0])/9,0,1); fine=fbm(120,6,3)
    h=.5*e+.25*t+.2*fine
    c=ramp(np.clip(t*.55+fine*.35+(noise(130,60)-.5)*.4+.08,0,1),[(0,'5a2417'),(.35,'8a3d24'),(.65,'b35a33'),(1,'d18552')])
    save('clay',c*(.45+.55*e[...,None]),h,24)
def stone(name,seed,cols,n):
    d1,d2,i=voronoi(seed,n,1,1.25,70); e=np.clip((d2-d1)/14,0,1); r=rng(seed+1); ax=r.uniform(-1,1,(n,2))
    lift=r.random(n)[i]; facet=(xx%N*0); fine=fbm(seed+10,4,3); mid=fbm(seed+20,26)
    h=.55*e**.6+.25*lift*e+.16*fine+.3*mid
    c=ramp(np.clip(lift*.5+mid*.4+fine*.2-.05,0,1),cols); save(name,c*(.35+.65*e[...,None]),h,34)
soil();clay()
stone('stone',200,[(0,'353a48'),(.4,'565d6d'),(.7,'7c8390'),(1,'a7aaad')],60)
stone('hard',300,[(0,'1b1a2c'),(.5,'35324f'),(.8,'554b78'),(1,'7f6da0')],34)
