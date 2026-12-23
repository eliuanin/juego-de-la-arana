"""Entinta una pasada en estilo grabado, con la paleta del sapo.
Uso: python3 tinta.py capas.exr salida.png haloX haloY haloR (fracción del cuadro; R=0 sin halo) [simple]"""
import numpy as np, cv2, sys, os
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); from leer import leer
a=leer(sys.argv[1]); hx,hy,hr=map(float,sys.argv[3:6]); simple=len(sys.argv)>6
I=np.rint(a['Object Index.X']).astype(np.uint8); H,W=I.shape; K=H/2160
z=np.minimum(a['Depth.Z'],200).astype(np.float32); n=np.dstack([a['Normal.'+k] for k in'XYZ']).astype(np.float32); P=np.dstack([a['Position.'+k] for k in'XYZ']).astype(np.float32); luz=a['Diffuse Direct'][...,0].astype(np.float32)
pi,ma,mu=[a['campos'][...,k].astype(np.float32) for k in range(3)]; pa,gr,al=[a['campos2'][...,k].astype(np.float32) for k in range(3)]
ve,bc=[a['campos3'][...,k].astype(np.float32) for k in(0,1)]
hexc=lambda s:np.array([int(s[i:i+2],16) for i in(0,2,4)],np.float32)
dif=lambda m,o:cv2.GaussianBlur(m,(0,0),max(o*K,.3))
def gros(m,r): r=max(1,round(r*K)); return cv2.dilate(m,cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(2*r+1,2*r+1)))
def mez(a,b,t): t=np.clip(t,0,1)[...,None]; return a*(1-t)+b*t
def ruido(esc,sem,octa=4,ax=1.,ay=1.):
    r=np.random.default_rng(sem); o=np.zeros((H,W),np.float32); amp=1; esc=esc*K
    for k in range(octa): o+=amp*cv2.resize(r.standard_normal((min(max(2,int(H/esc*2**k/ay)),H),min(max(2,int(W/esc*2**k/ax)),W))).astype(np.float32),(W,H),interpolation=cv2.INTER_CUBIC); amp*=.5
    return o/1.2
yy=np.linspace(0,1,H,dtype=np.float32)[:,None]*np.ones((1,W),np.float32); xx=np.linspace(0,1,W,dtype=np.float32)[None]*np.ones((H,1),np.float32)
n1=ruido(500,1); veta=ruido(26,2,3,ax=26); var=np.clip(.5+.5*ruido(300,7,3),0,1); fino=ruido(22,9,3)
img=np.zeros((H,W,3),np.float32); tinta=np.zeros((H,W),np.float32)
def iso(f,p,w):
    d=np.abs((f/p+.5)%1-.5)*p; g=np.abs(cv2.Sobel(f,cv2.CV_32F,1,0))/8+np.abs(cv2.Sobel(f,cv2.CV_32F,0,1))/8; return d<w*K*np.maximum(g,1e-5)
# fondo: vidrio verdoso con bokashi y halo de templo
c=mez(hexc('2d4a45'),hexc('6f9184'),(yy+.03*n1)/.3); c=mez(c,hexc('c9cfa8'),(yy+.02*n1-.24)/.22); c=mez(c,hexc('ecdcb0'),(yy-.42)/.16); img[:]=c; F=I==0
if hr>0:
    R=np.hypot((xx-hx)*W/H,yy-hy); m=F&(R<hr); img[m]=mez(hexc('f4e8c6'),hexc('e3c987'),(yy-hy+.1)/.5)[m]; tinta[F&(np.abs(R-hr)<2.2*K/H)]=1; tinta[F&(np.abs(R-hr*1.045)<1.2*K/H)]=.8
    ref=F&(R>hr*1.05)
else: ref=F
d=(xx*W/H+yy*.8); q=(d%.62); re=ref&(((q>.1)&(q<.17))|((q>.19)&(q<.205)))&(yy<.62); img[re]=img[re]*.8+hexc('f4eed8')*.2
# suelo: tierra y musgo
su=I==30; X,Y,Z=[P[...,k] for k in range(3)]
prof=np.clip((z-14)/18,0,1); t=mez(hexc('a98a58'),hexc('8b7a50'),prof); img[su]=t[su]
mg=np.sin(X*.9+1.3*np.sin(Y*.7))+np.sin(Y*1.3+.8*X)*.6+.35*fino+.8*np.clip(np.hypot(X/4.6,(Y+.8)/4.4)-1.1,-1,.7)
mm=su&(mg>.15); img[mm]=mez(hexc('8a9c4a'),hexc('6d8456'),prof)[mm]; img[su&(luz<.02)]*=hexc('7c8a86')/255*1.05
bor=(cv2.morphologyEx(mm.astype(np.uint8),cv2.MORPH_GRADIENT,np.ones((3,3),np.uint8))>0)&su; 
ag=I==33; 
if ag.any():
    r=np.hypot((X-5.6)/2.9,(Y+2.6)/1.9)*2.2; img[ag]=mez(hexc('6f9da0'),hexc('3f6d78'),r/2.2)[ag]; tinta[ag&iso(r+.05*np.sin(X*3),.36,1.6)&(var>.3)]=.8
def plano(m,l,s,um=.36):
    L=cv2.medianBlur(((luz>um)*255).astype(np.uint8),9)>0; img[m]=np.where(L[m][:,None],hexc(l),hexc(s)); return L
L=plano(I==32,'aeaca0','6d7275'); plano(I==31,'3d4c4c','28343a'); plano(I==2,'f4bb35','b87a22',.12); plano(I==3,'17151c','17151c')
plano(I==4,'824a30','482a24'); plano(I==5,'f3e5bf','c2a878'); plano(I==6,'4b4a55','24232c'); plano(I==7,'e6c878','a1804a'); plano(I==8,'fdf7e6','b9bfba',.2); plano(I==9,'e0bd68','96733f'); plano(I==11,'c25a52','8a3438',.1); plano(I==10,'22202a','22202a')
# sapo
s=I==1; med=cv2.medianBlur(((luz>.02)*255).astype(np.uint8),9)>0; N=n
kp=pi+.03*fino>0; km=mu+.05*fino>0; kb=(pa+.05*fino>0)&~kp; ko=(ma+.04*fino>0)&~kp&~kb
clase=np.select([km,kp,kb,ko],[4,3,2,1],0).astype(np.uint8); clase=cv2.medianBlur(clase,9); clase[~s]=0
lz=np.array([hexc(x) for x in('7d7f42','c98f35','e6d3a0','b3b1a4','8da44a')]); so=np.array([hexc(x) for x in('434a30','85582a','a88f62','686c70','4d6536')])
sf=s.astype(np.float32); l2=np.where(clase==3,luz,dif(luz*sf,7)/np.maximum(dif(sf,7),1e-3)); L=cv2.medianBlur(((l2>.34)*255).astype(np.uint8),9)>0; img[s]=np.where(L[s][:,None],lz[clase[s]],so[clase[s]])
pd=s&(clase==3); img[pd]*=(1+.12*np.clip(al,-.5,.6))[pd][:,None]
vk=s&(clase<3)&(ve>.42); img[vk]=img[vk]*.8+hexc('f2e2a8')*.2*np.where(L[vk],1,.45)[:,None]
img[s&(bc>0)]=hexc('43191f')
hond=s&(luz<.004); img[hond]*=.86
g2=dif(np.where(s,gr,1),1); cr=pd&(g2<.03+.02*var)&(gr<.08); tinta[cr]=1
# tallado: rayas en la sombra de la piedra, puntos en musgo, rayado curvo en piel
eros=cv2.erode(s.astype(np.uint8),np.ones((7,7)))>0
tr=pd&eros&~L&iso(Z*.8+X*.35+Y*.35+.03*np.sin(X*5),.085,1.5); tinta[tr]=np.maximum(tinta[tr],.75)
tr=s&eros&(clase<3)&~L&iso(dif(N[...,2]*.9+N[...,0]*.35,3),.17,1.4)&(var>.25); tinta[tr]=np.maximum(tinta[tr],.6)
rg=np.random.default_rng(8); pt=np.zeros((H,W),np.uint8); cel=int(26*K)
for gy in range(0,H,cel):
    for gx in range(0,W,cel):
        x,y=int(gx+rg.random()*cel),int(gy+rg.random()*cel)
        if x<W and y<H and ((clase[y,x]==4 and s[y,x]) or (mm[y,x] and rg.random()<.4*(1-prof[y,x]))): l=int((4+5*rg.random())*K); cv2.line(pt,(x,y),(x+int(3*K*(rg.random()-.5)),y-l),255,max(1,round(2.4*K)),cv2.LINE_AA)
tinta=np.maximum(tinta,pt/255*.75)
# registro corrido y contornos
img=np.roll(img,(round(3*K),round(-4*K)),(0,1))
def d2(a,f):
    o=np.zeros((H,W),np.float32); d=f(a[:,1:],a[:,:-1]); o[:,1:]=d; o[:,:-1]=np.maximum(o[:,:-1],d); d=f(a[1:],a[:-1]); o[1:]=np.maximum(o[1:],d); o[:-1]=np.maximum(o[:-1],d); return o
ei=d2(I,lambda a,b:(a!=b)*1.); ez=d2(np.log(z),lambda a,b:(np.abs(a-b)>.022)*1.)*(z<60); en=d2(n,lambda a,b:((a*b).sum(-1)<(.72))*1.)*np.isin(I,(1,2,4,5,6,7,9,32))
vb=d2(((ve>.12)&(clase<3)&s).astype(np.float32),lambda a,b:(a!=b)*1.)*s
cl=d2(clase.astype(np.float32),lambda a,b:(a!=b)*1.)*s*(np.maximum(clase,0)>=0)
fig=((I>0)&(I<12)).astype(np.uint8); ext=cv2.morphologyEx(fig,cv2.MORPH_GRADIENT,np.ones((3,3),np.uint8))
def linea(m,r,o,a,b): return (dif(gros((m>0).astype(np.uint8)*255,r).astype(np.float32),o)/255>a+b*var)
ti=linea(ext,6,3,.35,.4)|linea((ei+ez)>0,2.6,1.6,.3,.45)|linea(en,1.8,1.3,.35,.45)
tinta=np.maximum(tinta,ti); fl=linea(cl,1.2,1,.35,.4)|linea(vb,1.8,1.2,.3,.5)|linea(bor,1.2,1,.4,.4); tinta=np.maximum(tinta,fl*.7)
tinta=dif(tinta,.9); 
img=mez(img,np.broadcast_to(hexc('1b1d24'),img.shape),tinta*(1-.15*np.clip(veta-.7,0,1)))
# papel
pap=dif(cv2.resize(np.random.default_rng(3).standard_normal((H//2,W//2)).astype(np.float32),(W,H)),2)
img*=(1+.045*pap+.022*veta*(1-fig)+.02*n1)[...,None]; img=img*.96+hexc('f0e2c2')*.04
B=int((60 if simple else 88)*K); mar=np.ones((H,W),bool); mar[B:H-B,B:W-B]=False; img[mar]=(hexc('efe1c1')*(1+.05*pap+.02*n1)[...,None])[mar]
bx=np.zeros((H,W),np.uint8); cv2.rectangle(bx,(B,B),(W-B,H-B),255,max(2,round(7*K))); img[bx>0]=hexc('1b1d24')
cv2.imwrite(sys.argv[2],cv2.resize(np.clip(img,0,255).astype(np.uint8),(W//2,H//2),interpolation=cv2.INTER_AREA)[...,::-1])
