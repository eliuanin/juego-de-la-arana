"""Cuerpo del sapo: volumen esculpido por fórmulas -> malla. Frente = -Y, arriba = +Z.
Uso: python3 cuerpo.py salida.npz"""
import numpy as np, sys
from scipy.ndimage import map_coordinates
from scipy.spatial import cKDTree
from skimage.measure import marching_cubes
PASO=.035; O=np.array([-4.5,-5.2,-.14],np.float32); N=(258,246,180)
ax=[O[i]+PASO*np.arange(N[i],dtype=np.float32) for i in range(3)]
X,Y,Z=ax[0][:,None,None],ax[1][None,:,None],ax[2][None,None,:]
def smin(a,b,k): h=np.maximum(k-np.abs(a-b),0)/k; return np.minimum(a,b)-h*h*k*.25
def smax(a,b,k): return -smin(-a,-b,k)
def elip(c,r):
    q=[(X-c[0])/r[0],(Y-c[1])/r[1],(Z-c[2])/r[2]]; k0=np.sqrt(q[0]**2+q[1]**2+q[2]**2)
    k1=np.sqrt((q[0]/r[0])**2+(q[1]/r[1])**2+(q[2]/r[2])**2); return k0*(k0-1)/np.maximum(k1,1e-4)
def cap(a,b,ra,rb):
    a,b=np.array(a,float),np.array(b,float); u=b-a
    t=np.clip(((X-a[0])*u[0]+(Y-a[1])*u[1]+(Z-a[2])*u[2])/(u@u),0,1).astype(np.float32)
    return np.sqrt((X-a[0]-t*u[0])**2+(Y-a[1]-t*u[1])**2+(Z-a[2]-t*u[2])**2)-(ra+(rb-ra)*t)
def esf(c,r): return np.sqrt((X-c[0])**2+(Y-c[1])**2+(Z-c[2])**2)-r
_R=np.random.default_rng(7).standard_normal((40,40,40)).astype(np.float32)
def ruido(p,esc,des=0):
    q=(np.asarray(p)/esc+des+11).T; return map_coordinates(_R,q,order=1 if q.shape[1]>10**6 else 3,mode='wrap')
OJO=np.array([1.12,-1.22,5.02]); ROJO=.47
def torso():
    d=elip((0,.2,1.7),(3.0,2.5,1.85)); d=smin(d,elip((0,.75,3.05),(2.15,1.75,1.45)),.8)
    d=smin(d,elip((0,-.35,2.35),(2.5,2.1,1.55)),.6)
    return d
def cabeza():
    c=elip((0,-.6,4.4),(1.95,1.5,.82)); c=smin(c,elip((0,-1.2,4.25),(1.5,1.1,.6)),.4)
    return smin(c,elip((0,-.8,3.75),(1.85,1.42,.72)),.12)
def cuerpo():
    d=smin(torso(),cabeza(),.38)
    for s in(-1,1):
        # patas de atrás plegadas
        d=smin(d,cap((s*1.95,1.05,1.2),(s*3.3,-.75,1.3),1.15,.82),.4)
        d=smin(d,cap((s*3.35,-.7,1.25),(s*3.2,.75,.45),.66,.42),.18)
        d=smin(d,cap((s*3.2,.75,.42),(s*3.45,-1.1,.26),.42,.3),.2)
        for k,(dx,dy) in enumerate([(-.55,-1.25),(-.2,-1.65),(.2,-1.75),(.58,-1.4)]):
            p=(s*(3.45+dx),-1.0+dy,.13); d=smin(d,cap((s*3.45,-1.0,.24),p,.26,.13),.2); d=smin(d,esf(p,.155),.14)
        # brazos apoyados en el tambor
        kh=.04+.4*np.clip((Z-2.55)/.6,0,1)
        d=smin(d,cap((s*2.0,-.45,3.3),(s*2.65,-2.05,2.55),.86,.52),kh)   # se funde solo en el hombro: más abajo queda suelto para poder levantarlo
        d=smin(d,cap((s*2.65,-2.05,2.55),(s*1.3,-3.15,1.98),.5,.32),.16)
        d=smin(d,elip((s*1.18,-3.3,1.88),(.36,.4,.23)),.2)
        for dx,dy in [(.42,-.32),(.18,-.68),(-.2,-.74),(-.52,-.42)]:
            p=(s*(1.15+dx),-3.3+dy,1.73); d=smin(d,cap((s*1.18,-3.3,1.86),p,.19,.105),.12); d=smin(d,esf(p,.125),.12)
        # glándulas detrás del ojo, bulto del ojo, ceja
        d=smin(d,elip((s*1.6,-.05,4.72),(.52,.95,.42)),.2)
        d=smin(d,esf((s*1.0,-.95,4.95),.58),.3)
        d=smin(d,cap((s*.45,-1.7,5.03),(s*1.42,-1.2,5.5),.18,.17),.2)   # ceja de guardián
    # boca ancha, recta, entreabierta como por tirar la lengua
    zb=4.0+.035*X**2
    cuerpo.antes=d.astype(np.float32); g=np.maximum(np.abs(Z-zb)-(.03+.085*np.clip(1-(X/1.7)**2,0,1)),Y-.05); g=np.maximum(g,-(d+.5)); g=np.maximum(g,np.abs(X)-1.75); d=smax(d,-g,.07)
    for s in(-1,1):
        d=smax(d,-esf((s*.3,-2.27,4.62),.085),.06)
        o=OJO*[s,1,1]; e=esf(o,ROJO)
        d=smax(d,-(e-.02),.05)
        # párpados inclinados: bajos adentro, altos afuera (mirada severa, no triste)
        n=np.array([s*.42,-.42,-1.0]); n/=np.linalg.norm(n); pl=(X-o[0])*n[0]+(Y-o[1])*n[1]+(Z-o[2])*n[2]
        c=np.abs(e-.05)-.055
        d=smin(d,smax(c,pl+.15,.05),.07); p2=(-.4*(Y-o[1])-(Z-o[2]))/1.077; d=smin(d,smax(c,-p2+.32,.05),.07)
    return smax(d,-Z,.05)
def grad(D,p):
    q=((p-O)/PASO).T; f=lambda e:map_coordinates(D,q+np.array(e)[:,None],order=1,mode='nearest')
    g=np.stack([f(e)-f([-i for i in e]) for e in([1,0,0],[0,1,0],[0,0,1])],1); return g/np.maximum(np.linalg.norm(g,axis=1,keepdims=True),1e-6)
def piedra(p):
    """>0 = piedra: lomo entero y el costado izquierdo del sapo (+X), con borde irregular"""
    x,y,z=p.T; s=.62*(y-.75)+.36*(x-1.15)+.16*(z-3)+.25*ruido(p,.9)+.16*ruido(p,.3)
    s=np.maximum(s,.75*(x-1.2)+.2*ruido(p,.8,5)+.13*ruido(p,.3))   # media cara, brazo y pata petrificados
    s=np.where((z<2.6)&(y<-2.7),np.minimum(s,.42*(x-1.5)+.1*ruido(p,.3)),s)   # manos libres de placas
    o=np.linalg.norm(np.abs(p*[1,0,0])+p*[0,1,1]-OJO,axis=1); return np.minimum(s,(o-.76)*1.2)
SEM=np.random.default_rng(3).uniform([-4.6,-5,-.3],[4.6,3.2,6],(620,3)); ARB=cKDTree(SEM)
ALT=np.random.default_rng(4).uniform(-.05,.07,620)
def grieta(p):
    q=p+.1*np.stack([ruido(p,.35,i*5) for i in range(3)],1); d,i=ARB.query(q,k=2,workers=-1); return d[:,1]-d[:,0],i[:,0]
def musgo(p,n):
    return .95*n[:,2]-.82+.4*ruido(p,.75,3)+.13*ruido(p,.17,9)+.2*np.clip(p[:,1]-.2,-1,1.2)+.12*np.clip(piedra(p),-1.5,1)
def panza(p):
    x,y,z=p.T; w=1.55-.12*(z-2)**2; return np.where(z<4.02,(w-np.abs(x))*.9+(-y-1.1)*.55+.1*ruido(p,.4,2),-1)*np.where((z<2.75)&(y<-2.35),0,1)-np.where((z<2.75)&(y<-2.35)|(z<2.9)&(np.abs(x)>1.75),1,.02)
def boca(p,antes):
    x,y,z=p.T; q=map_coordinates(antes,((p-O)/PASO).T,order=1,mode='nearest'); return np.where((np.abs(z-4.0-.035*x**2)<.22)&(y<.1),-q-.09,-1)
def mancha(p):
    x,y,z=p.T; return ruido(p*[1,1,1],.62,17)+.25*ruido(p,.2,4)-.72
def main(sal):
    D=cuerpo().astype(np.float32); base=D.copy()
    v,f,_,_=marching_cubes(D[::3,::3,::3],0,spacing=(PASO*3,)*3); v=v+O
    n=grad(D,v); r=np.random.default_rng(12)
    ojo=np.min([np.linalg.norm(v-OJO*[s,1,1],axis=1) for s in(-1,1)],0)
    w=np.clip(.25+.6*n[:,2]+.45*n[:,1]+.4*np.abs(n[:,0]),0,None)
    w*=(panza(v)<-.15)&(ojo>.8)&(v[:,2]>.35)&~((v[:,1]<-2.75)&(v[:,2]<2.6))&(np.abs(v[:,2]-(4.0+.035*v[:,0]**2))>.22)
    orden=r.choice(len(v),6000,p=w/w.sum()); pos=[]; rad=[]
    for i in orden:
        R=min(.075+.2*r.random()**2.2+(.05 if v[i,1]>0 else 0),.27)
        if v[i,1]<-1.2 and v[i,2]>3.9: R*=.6
        if pos and np.min(np.linalg.norm(np.array(pos)-v[i],axis=1)-np.array(rad))<R*1.25: continue
        pos.append(v[i]); rad.append(R)
        if len(pos)>=330: break
    for c,R,nn in zip(pos,rad,grad(D,np.array(pos))):
        c=c-nn*R*.25; a=((c-R*2.2-O)/PASO).astype(int); b=((c+R*2.2-O)/PASO).astype(int)+2
        s=tuple(slice(max(a[i],0),min(b[i],N[i])) for i in range(3)); L=[ax[i][s[i]] for i in range(3)]
        e=np.sqrt((L[0][:,None,None]-c[0])**2+(L[1][None,:,None]-c[1])**2+(L[2][None,None,:]-c[2])**2)-R; D[s]=smin(D[s],e.astype(np.float32),R*.55)
    print('verrugas',len(pos))
    # placas de piedra y musgo: desplazan solo cerca de la superficie
    I=np.nonzero(np.abs(D)<.24); p=np.stack([ax[i][I[i]] for i in range(3)],1).astype(np.float32); d=D[I]; nn=grad(D,p)
    s=np.clip(piedra(p)*7,0,1); gr,ce=grieta(p); d=d+s*(.085*np.clip(1-gr/.085,0,1)**.7-ALT[ce]*np.clip(gr/.1,0,1))
    m=np.clip(musgo(p,nn)*5,0,1)*np.clip((np.linalg.norm(np.abs(p*[1,0,0])+p*[0,1,1]-OJO,axis=1)-.6)*6,0,1); d=d-m*(.06+.035*ruido(p,.085,1)); D[I]=np.where(p[:,2]<.03,np.maximum(d,-p[:,2]),d)
    v,f,_,_=marching_cubes(D,0,spacing=(PASO,)*3); v=v+O; print(len(f),'caras')
    np.savez(sal,v=v.astype(np.float32),f=f[:,::-1].astype(np.int32),verr=np.c_[np.array(pos),rad],D=D,H=cuerpo.antes,T=torso().astype(np.float32))
if __name__=='__main__': main(sys.argv[1])
