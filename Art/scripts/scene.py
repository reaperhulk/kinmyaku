"""Look test: composes the first scene the way the game's renderer will, one buffer at a time."""
import numpy as np, sys
from PIL import Image
from scipy.ndimage import gaussian_filter as G, distance_transform_edt as EDT, map_coordinates, zoom
A=sys.argv[1]; dst=sys.argv[2]; scale=float(sys.argv[3]); W,H=int(1320*scale),int(2868*scale)
T=1320*scale/9.4; X0,Y0=5.3,-5.3
f=np.float32
def img(n): return np.asarray(Image.open(f'{A}/{n}.png')).astype(f)/255
py,px=np.mgrid[0:H,0:W].astype(f); wx=px/T+X0; wy=py/T+Y0
def noise(seed,s,shape=(H,W)):
    q=max(1,int(s/3)); sh=(shape[0]//q+2,shape[1]//q+2); a=G(np.random.default_rng(seed).standard_normal(sh).astype(f),s/q); a/=a.std(); return zoom(a,q,order=1)[:shape[0],:shape[1]]
def fbm(seed,s): return sum(noise(seed+i,max(s/2**i,1))*.5**i for i in range(4))/1.4
rows='''
........................
sssssssss..sssssssssssss
sssccssss..ssccsssssscss
sscccccss..scccsscccccss
stccccccc..cccccccctttcc
cttccc.......cccccctttcc
ccccc.........ccBccctccc
ccctc.........ccccc....c
cccttccc...cccccc.......
cccctttc..ccccccc......c
tccccctc..............cc
ttccccctc............ccc
tttchhcttcccc..cccccccct
tthhhhcctttcc..cchhccctt
thhhhhhctttt....hhhhcttt
tthhhhtttt.......hhhhttt
ttthhttttt......tthhhttt
tttttthhhtttttttttthhhtt'''.split()
grid=np.array([list(r) for r in rows]); GH,GW=grid.shape
n1=fbm(1,T*.35); n2=fbm(7,T*.9)
gx=np.clip(np.floor(wx+n1*.10).astype(int),0,GW-1); gy=np.clip(np.floor(wy+1+noise(5,T*.3)*.09).astype(int),0,GH-1)
mat=np.where(grid=='.',0,np.where(grid=='s',0,np.where(grid=='c',1,np.where(grid=='t',2,np.where(grid=='h',3,2)))))
solid0=(grid!='.')[np.clip(np.floor(wy+1).astype(int),0,GH-1),np.clip(np.floor(wx).astype(int),0,GW-1)]&(wy>0)
soft=G(solid0.astype(f),T*.13)+n1*.055+noise(9,T*.05)*.02
solid=soft>.5
sd=(EDT(solid)-EDT(~solid)).astype(f)/T; sds=G(sd,T*.05)
under=(wy>.02)
# ---- ground textures
tex=[(img(n+'_c'),img(n+'_n')) for n in('soil','clay','stone','hard')]
def samp(k,sc=1.,ox=0,oy=0):
    u=((wx*sc+ox)*150)%1024; v=((wy*sc+oy)*150)%1024; c,n=tex[k]
    if scale<.9: c,n=(np.stack([G(a[...,i],.45/scale,mode='wrap') for i in range(a.shape[-1])],-1) for a in(c,n))
    i,j=v.astype(int)%1024,u.astype(int)%1024; return c[i,j],n[i,j]*2-1
def ground(m,**k):
    alb=np.zeros((H,W,3),f); nor=np.zeros((H,W,3),f)
    for i in range(4):
        w=G((m==i).astype(f),T*.025)[...,None]; c,n=samp(i,**k); alb+=c[...,:3]*w; nor+=n*w
    return alb,nor
m=mat[gy,gx]; alb,nor=ground(m)
alb*=1+.16*n2[...,None]
gyv,gxv=np.gradient(sds*T); edge=np.clip(1-sds/.24,0,1)*solid
nor[...,0]-=gxv*edge*1.5; nor[...,1]-=gyv*edge*1.5
alb*=(1+.30*edge*np.clip(-(-gyv),0,1)*1)[...,None]
# back wall
bm=np.where(wy+n2*.5<6,1,2); balb,bn=ground(bm,sc=.8,ox=3.3,oy=1.7)
lum=balb.mean(-1,keepdims=True); balb=(balb*.55+lum*np.array([.42,.44,.62],f)*.7)*.55
ao=np.clip(-sds/1.1,0,1)**.6*.8+.2
balb*=ao[...,None]; bn[...,2]*=1.4
a=solid[...,None].astype(f); a=G(solid.astype(f),.6*max(scale,.5))[...,None]
alb=balb*(1-a)+alb*a; nor=bn*(1-a)+nor*a; emi=np.zeros((H,W,3),f); hgt=a[...,0]*.35
# gold seam running through the rock
def seam(d,slope,along,on): 
    d=np.abs(d)/np.sqrt(1+slope**2); w=np.clip(.036+.026*np.sin(along*3.1+1)+.03*noise(88,T*.12),.008,.12)*on; return d,w
d1,w1=seam(wy-(12.45+.42*np.sin(wx*.95+.4)+.13*np.sin(wx*2.9)+n1*.05),.4*np.cos(wx*.95+.4)+.38*np.cos(wx*2.9),wx,1)
d2,w2=seam(wx-(10.6+.5*np.sin(wy*1.1)+.12*np.sin(wy*3.7)+n1*.05),.55*np.cos(wy*1.1)+.44*np.cos(wy*3.7),wy,np.clip((wy-12.5)*3,0,1)*.8)
d3,w3=seam(wx-(14.75+.35*np.sin(wy*1.5+1)+n1*.05),.5*np.cos(wy*1.5+1),wy,np.clip((wy-3.4)/1.5,0,1)*np.clip((8.2-wy)*2,0,1)*.7)
sm=np.maximum.reduce([np.clip((w-d)*T/1.5+.5,0,1)*(w>.01) for d,w in((d1,w1),(d2,w2),(d3,w3))])*a[...,0]; dseam=np.minimum(d1,np.where(wy>12.4,d2,9))
gold=np.array([1.,.60,.16],f)
# Metal in rock: a dark crack, broken lumps with their own relief, and flecks scattered beside it
ln=noise(88,T*.075)+.6*noise(89,T*.03); wm=np.where(w1-d1>w2-d2,w1-d1,w2-d2); wm=np.maximum(wm,w3-d3)
body=wm+.022*ln; sm=np.clip(body*T/2.2+.5,0,1)*a[...,0]*np.clip((wm+.09)*30,0,1); crack=np.clip((wm+.10)*14,0,1)*a[...,0]
fl=np.clip((noise(93,T*.028)-1.75)*4,0,1)*np.exp(-np.clip(-wm,0,9)*5.5)*a[...,0]; sm=np.maximum(sm,fl)
hh=np.clip(body*9,0,1)**.5*.9+.42*ln*.35; hy,hx=np.gradient(hh*T*.16); gn=np.stack([-hx,-hy,np.full_like(hx,.62)],-1); gn/=np.linalg.norm(gn,axis=-1,keepdims=True)
alb*=(1-.62*crack*(1-sm))[...,None]; alb=alb*(1-sm[...,None])+(gold*(.72+.22*np.clip(ln*.5+.5,0,1))[...,None])*sm[...,None]; nor=nor*(1-sm[...,None])+gn*sm[...,None]
emi+=np.array([1.,.42,.06],f)*(sm*(.05+.10*np.clip(hh,0,1))+.045*np.exp(-np.clip(-wm,0,9)*4)*a[...,0])[...,None]
# ---- sprites
def put(name,cx,cy,w,emit=0,flip=False,rot=0,tint=1.,h=.5,glow=None):
    global alb,nor,emi,hgt
    c,n=Image.open(f'{A}/{name}_c.png').convert('RGBA'),Image.open(f'{A}/{name}_n.png').convert('RGBA')
    s=(int(w*T),int(w*T*c.height/c.width))
    c=np.asarray(c.convert('RGBa').resize(s,Image.LANCZOS).rotate(rot,Image.BICUBIC)).astype(f)/255; n=np.asarray(n.resize(s,Image.BILINEAR).rotate(rot,Image.BICUBIC)).astype(f)/255*2-1
    if flip: c=c[:,::-1]; n=n[:,::-1]*np.array([-1,1,1,1],f)
    x=int((cx-X0)*T-s[0]/2); y=int((cy-Y0)*T-s[1]/2); x0,y0,x1,y1=max(x,0),max(y,0),min(x+s[0],W),min(y+s[1],H)
    if x1<=x0 or y1<=y0: return
    sl=np.s_[y0:y1,x0:x1]; c=c[y0-y:y1-y,x0-x:x1-x]; n=n[y0-y:y1-y,x0-x:x1-x]; al=c[...,3:]; rgb=c[...,:3]
    alb[sl]=alb[sl]*(1-al)+rgb*tint; nor[sl]=nor[sl]*(1-al)+n[...,:3]*al; hgt[sl]=hgt[sl]*(1-al[...,0])+h*al[...,0]; emi[sl]*=1-al
    if emit: emi[sl]+=rgb**2*emit*(np.clip(glow(rgb),0,1)[...,None] if glow else 1)
r=np.random.default_rng(12)
for n,x,y in [('copper',7.4,2.5),('copper',6.45,2.6),('copper',12.6,2.5),('silver',14.0,4.4),('copper',13.5,1.6),('gold',5.8,3.5),('silver',6.5,7.5),('copper',7.5,8.5),('gold',6.5,10.5),('silver',11.5,8.45),('silver',12.4,11.5),('copper',10.5,11.4),('amethyst',7.55,13.5),('amethyst',8.45,14.4),('gold',12.45,13.5)]:
    put(n,x,y,.92 if n!='amethyst' else 1.05,.20 if n in('gold','amethyst') else .03,rot=r.uniform(-35,35))
put('house',10.55-4.0,-2.02,5.7,.62,glow=lambda c:(c[...,0]-c[...,2]-.22)*8*(c[...,1]>.62)); put('house',14.6,-1.60,4.4,.62,flip=True,glow=lambda c:(c[...,0]-c[...,2]-.22)*8*(c[...,1]>.62))
put('lantern',9.35,5.35,.95,.9); put('lantern',14.1,9.85,.8,.85)
HX,HY=11.25,7.0; put('hero',HX,HY-.80,2.15,1.5,glow=lambda c:np.where((np.arange(c.shape[0])[:,None]>c.shape[0]*.55)&(np.arange(c.shape[1])>c.shape[1]*.66),(c[...,1]-.8)*9,0))
put('cat',13.35,10.55-.0,.98,2.5,flip=True,glow=lambda c:(c[...,2]-c[...,0]-.12)*6)
# grass and hanging roots
for i in range(int(520)):
    gx0=r.uniform(X0,X0+9.4); 
    if 8.85<gx0<11.1: continue
    L=r.uniform(.08,.30); b=r.uniform(-.16,.16); t=np.linspace(0,1,int(L*T*1.6)+2); 
    for tt in t:
        xx=int((gx0+b*tt**2-X0)*T); yy=int((.05-L*tt-Y0)*T); ww=max(1,int(T*.018*(1-tt)))
        if 0<=yy<H and 0<=xx<W-ww: alb[yy,xx:xx+ww]=np.array([.20,.36,.17])*(.55+.9*tt)*r.uniform(.85,1.15); nor[yy,xx:xx+ww]=[b*2,-.7,.7]; 
for i in range(26):
    rx=r.uniform(X0,X0+9.4); ry=r.uniform(.3,5); L=r.uniform(.8,2.6); ph=r.random()*6; t=np.linspace(0,1,int(L*T*1.3))
    for tt in t:
        xx=int((rx+.22*np.sin(tt*5+ph)*tt+.10*np.sin(tt*13+ph)-X0)*T); yy=int((ry+L*tt-Y0)*T); w=max(1,int(T*.050*(1-tt*.85)))
        if 0<=yy<H and w<xx<W-w:
            k=np.arange(-w,w+1)/w; alb[yy,xx-w:xx+w+1]=np.array([.42,.27,.17])*(.75+.25*np.sin(tt*60))*1; nor[yy,xx-w:xx+w+1]=np.stack([k,0*k,np.sqrt(1-k*k*.95)],-1)
nor/=np.linalg.norm(nor,axis=-1,keepdims=True)+1e-5
# ---- light, computed at reduced size for the shadows
q=max(1,int(T/16)); occ=zoom(np.asarray(solid[::q,::q],f),1); oh,ow=occ.shape
def shadow(lx,ly):
    cx,cy=(lx-X0)*T/q,(ly-Y0)*T/q; yy,xx=np.mgrid[0:oh,0:ow].astype(f); acc=np.zeros_like(occ); N=36; dist=np.hypot(xx-cx,yy-cy)*q/T
    for i in range(N): t=(i+.5)/N; acc+=map_coordinates(occ,[cy+(yy-cy)*t,cx+(xx-cx)*t],order=1,mode='nearest')
    s=np.exp(-np.maximum(acc/N*dist-.22,0)*2.3); s=G(s,1.3); return map_coordinates(s,[py/q,px/q],order=1,mode='nearest')
ambient=np.where(wy[...,None]>0,np.array([.050,.052,.10],f)*np.exp(-np.clip(wy,0,9)*.10)[...,None],np.array([.36,.34,.60],f)); day=np.clip(1-wy*.8,0,1)*np.exp(-np.clip(wy,0,9)*1.1)
light=ambient+day[...,None]*np.array([.20,.19,.34],f); spec=np.zeros((H,W,3),f); vol=np.zeros((H,W,3),f); rough=.35+.65*(1-sm)
lights=[(HX+.62,HY-.80,.85,(1.,.66,.33),6.2,3.1),(9.35,5.4,.5,(1.,.42,.17),3.6,1.5),(14.1,9.9,.5,(1.,.42,.17),3.6,1.3),(8.0,13.8,.45,(.58,.26,1.),3.4,1.6),(6.6,12.6,.5,(1.,.62,.2),2.6,1.0),(10.9,12.7,.5,(1.,.62,.2),3.0,1.1),(6.55,-1.0,1.3,(1.,.60,.28),4,.55),(14.6,-.8,1.3,(1.,.60,.28),3.6,.5),(13.35,10.2,.6,(.35,.62,1.),1.5,.7)]
for lx,ly,lz,col,R,I in lights:
    dx,dy=lx-wx,ly-wy; dz=lz-hgt*.6; d=np.sqrt(dx*dx+dy*dy+dz*dz); s=shadow(lx,ly) if ly>0 else np.where(wy>0,np.exp(-np.clip(wy,0,9)*2),1)
    att=np.clip(1-(d/R)**2,0,1)**2/(.80+d*d*.34)*s; nl=np.clip((nor[...,0]*dx+nor[...,1]*dy+nor[...,2]*dz)/d,0,1); col=np.array(col,f)
    light+=(att*(nl*.88+.12)*I)[...,None]*col
    hz=dz/d+1; hn=np.sqrt((dx/d)**2+(dy/d)**2+hz**2); nh=np.clip((nor[...,0]*dx/d+nor[...,1]*dy/d+nor[...,2]*hz)/hn,0,1)
    spec+=((att*nh**38*I*.20*(1-sm)+att*nh**14*I*1.5*sm)*(1-.75*np.clip((hgt-.4)*9,0,1)))[...,None]*(col*(1-sm[...,None])+col*gold*1.5*sm[...,None]); vol+=(np.clip(1-d/R,0,1)**2.2*s*I*(1-a[...,0]*.75)*.085)[...,None]*col
steam=np.clip(.55+.42*fbm(40,T*.9),0,1.6); light=light*1.5/(1+light.max(-1,keepdims=True)*.42); sp2=np.clip((hgt-.4)*9,0,1)[...,None]; light=light*(1-.18*sp2)+sp2*np.array([.05,.06,.12],f); alb=alb*(1-.10*sp2); light*=1-.30*sp2; col=alb**(2.0+.35*sp2)*light*1.75+spec+emi*1.5+vol*steam[...,None]*(1-.8*np.clip((hgt-.4)*9,0,1))[...,None]*1.0
# ---- sky and far mountains
t=np.clip((wy-Y0)/(-Y0),0,1)[...,None]; sky=np.where(t<.55,np.array([.035,.035,.13])*(1-t/.55)+np.array([.26,.13,.36])*(t/.55),np.array([.26,.13,.36])*(1-(t-.55)/.45)+np.array([1.0,.43,.27])*((t-.55)/.45)).astype(f)
sy=r.integers(0,int(3*T),240); sxx=r.integers(0,W,240); sky[sy,sxx]+=r.random((240,1))*.9
md=np.hypot(wx-12.75,wy+4.25); sky+=np.clip((.42-md)*T/2,0,1)[...,None]*np.array([1.,.93,.78])*1.1+np.exp(-md*1.6)[...,None]*np.array([.22,.17,.20])
rv=(wx-10.9)/np.maximum(wy+3.9,.25); rid=np.clip(np.sin(rv*9+1.2*noise(78,T*.25))*.6+.5*noise(79,T*.07)+np.sign(wx-10.9)*.55,-1.2,1.2); fx=np.abs(wx-10.9); fy=-3.55+np.clip(fx-.38,0,9)**.82*1.02+.03*noise(77,T*.1); mk=np.clip((wy-fy)*T/1.5,0,1)[...,None]; snow=np.clip((-2.75+.16*np.sin(wx*9)+.1*np.sin(wx*23)-wy)*T/3,0,1)[...,None]
sky=sky*(1-mk)+mk*((1-snow)*np.array([.115,.10,.235])*(1+.45*rid)[...,None]+snow*np.array([.60,.50,.68])*(1+.22*rid)[...,None]+np.clip((wy+2.6)/2.6,0,1)[...,None]*np.array([.36,.16,.17]))
for b,sd0,c,sc in((-1.45,31,[.135,.10,.225],.55),(-.95,33,[.085,.068,.155],.8),(-.35,35,[.045,.040,.085],1.15)):
    # A ridge line crowded with cedar silhouettes, hazier with distance
    q=np.random.default_rng(sd0); base=b+.26*np.sin(wx[0]*.9+sd0)+.10*np.sin(wx[0]*2.3+sd0*2); top=base.copy(); cover=np.zeros((H,W),bool)|(wy>base)
    for cx in np.arange(X0-.3,X0+9.8,.17*sc):
        cx+=q.uniform(-.06,.06); ht=q.uniform(.42,.85)*sc; bx=b+.26*np.sin(cx*.9+sd0)+.10*np.sin(cx*2.3+sd0*2)+.06; y0=bx-ht
        ix0,ix1=max(0,int((cx-.3*sc-X0)*T)),min(W,int((cx+.3*sc-X0)*T)); iy0,iy1=max(0,int((y0-Y0)*T)),min(H,int((bx-Y0)*T))
        if ix1<=ix0 or iy1<=iy0: continue
        z=np.s_[iy0:iy1,ix0:ix1]; tt=(wy[z]-y0)/ht; tier=(tt*6)%1; cover[z]|=np.abs(wx[z]-cx)<sc*(.025+.20*tt)*(.55+.45*tier)
    k=G(cover.astype(f),.7*max(scale,.5))[...,None]; haze=np.clip((wy-b)/1.6,0,1)[...,None]*np.array([.17,.08,.10]); sky=sky*(1-k)+(np.array(c)+haze)*k
sp=(np.abs(alb-balb).sum(-1)>1e-3)|(hgt>.4); sprite=np.clip(hgt/.5,0,1)[...,None]; skym=(wy<.0)[...,None]*(1-np.maximum(sprite,((alb-balb*(1-a)-0).sum(-1,keepdims=True)*0)))
gr=((alb[...,1]>alb[...,0]*1.3)&(wy<.06)&(hgt<.4))[...,None]; skym=skym*(1-a)*(1-gr); shaft=(wy>=0)[...,None]*(1-a)*np.exp(-np.clip(wy,0,9)*3.2)[...,None]
col=col*(1-skym)+sky*skym+shaft*np.array([.18,.08,.10])
# ---- bloom, drifting motes, grade
br=np.clip(col-.9,0,1.6); bl=sum(np.stack([G(br[...,i],T*s) for i in range(3)],-1)*k for s,k in((.06,.35),(.25,.45),(.8,.5))); col=col+bl
for i in range(150):
    x,y=r.uniform(X0,X0+9.4),r.uniform(1,14); xx,yy=int((x-X0)*T),int((y-Y0)*T)
    if 2<yy<H-3 and 2<xx<W-3 and not solid[yy,xx]: s=max(1,int(T*.012*r.uniform(.6,1.6))); col[yy-s:yy+s,xx-s:xx+s]+=light[yy,xx]*.28*r.random()
v=1-.33*np.clip(np.hypot((px/W-.5)*1.25,(py/H-.5)*1.15)*1.35-.35,0,1)**1.5; col*=v[...,None]
x=col*1.12; x=(x*(2.51*x+.03))/(x*(2.43*x+.59)+.14); x=np.clip(x,0,1)**(1/2.2*1.06)
Image.fromarray((np.clip(x,0,1)*255).astype('u1')).save(dst)
