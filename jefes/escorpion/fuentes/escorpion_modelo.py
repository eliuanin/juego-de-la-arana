"""Escorpion, primer jefe. Malla por piezas: cada pieza sabe a que hueso va. Mira a -Y, Z arriba, misma escala que la tarantula."""
import numpy as np
from math import pi
A=lambda *a:np.array(a,float)
def nrm(v): return v/(np.linalg.norm(v,axis=-1,keepdims=True)+1e-9)
def mix(a,b,t): t=min(max(t,0),1); return a*(1-t)+b*t
AZUL=A(.022,.085,.135);NOCHE=A(.010,.026,.050);CIAN=A(.06,.30,.36);OCRE=A(.74,.40,.07);MIEL=A(.90,.62,.20);TOSTADO=A(.30,.13,.03);HUESO=A(.88,.78,.52);NEGRO=A(.014,.013,.018)
VENENO=A(.42,.90,.06);AMBAR=A(.98,.62,.03);PANZA=A(.42,.30,.14);TELA=A(.42,.018,.022);ACERO=A(.62,.65,.70);ORO=A(.75,.45,.12);CUERO=A(.05,.07,.11)
parts=[]
def add(name,V,F,C,mat,bone): parts.append(dict(name=name,V=np.asarray(V,float),F=F,C=np.asarray(C,float),mat=mat,bone=bone))
def sweep(name,P,ra,rb,up,col,mat,bone,nseg=16,sq=1.):
    P=np.asarray(P,float);n=len(P);T=nrm(np.gradient(P,axis=0));ra=np.broadcast_to(ra,n);rb=np.broadcast_to(rb,n)
    U=np.zeros((n,3));u=np.asarray(up,float)
    for i in range(n): u=nrm(u-T[i]*np.dot(u,T[i]));U[i]=u
    S=np.cross(T,U);a=np.linspace(0,2*pi,nseg,endpoint=False);ca,sa=np.cos(a),np.sin(a);ca=np.sign(ca)*abs(ca)**sq;sa=np.sign(sa)*abs(sa)**sq
    V=P[:,None]+S[:,None]*(ra[:,None]*ca)[...,None]+U[:,None]*(rb[:,None]*sa)[...,None];t=np.linspace(0,1,n)
    C=np.array([[col(tt,aa) for aa in a] for tt in t]) if callable(col) else np.broadcast_to(col,(n,nseg,3)).copy()
    F=[(i*nseg+j,(i+1)*nseg+j,(i+1)*nseg+(j+1)%nseg,i*nseg+(j+1)%nseg) for i in range(n-1) for j in range(nseg)]+[tuple(range(nseg)),tuple((n-1)*nseg+j for j in range(nseg))[::-1]]
    add(name,V.reshape(-1,3),F,C.reshape(-1,3),mat,bone)
def bez(pts,n):
    pts=[A(*p) for p in pts];q=[2*pts[0]-pts[1]]+pts+[2*pts[-1]-pts[-2]];out=[]
    for s in np.linspace(0,len(pts)-1-1e-6,n):
        i=int(s);t=s-i;a,b,c,d=q[i:i+4];out.append(.5*((2*b)+(-a+c)*t+(2*a-5*b+4*c-d)*t*t+(-a+3*b-3*c+d)*t**3))
    return np.array(out)
def ell(n): th=np.linspace(.04,pi-.04,n);return -np.cos(th),np.sin(th)
def cap(t,k=.10): return np.sqrt(np.clip(1-np.clip(1-t/k,0,1)**2,.02,1)*np.clip(1-np.clip(1-(1-t)/k,0,1)**2,.02,1))
def perfil(t,x,y,s=2):
    w=np.interp(t,x,y)
    for _ in range(s): w[1:-1]=np.convolve(w,[.25,.5,.25],'valid')
    return w
def cono(name,b,d,L,r,col,mat,bone,n=5,curva=None,seg=8):
    t=np.linspace(0,1,n);P=b+np.outer(t*L,d)+(0 if curva is None else np.outer(t**2*L,curva));sweep(name,P,r*(1-t)+.002,r*(1-t)+.002,(.31,.2,.93),col,mat,bone,seg)
def bola(name,c,ax,r,col,mat,bone,up=(0,0,1),n=18,seg=20):
    x,y=ell(n);ax=nrm(A(*ax));sweep(name,c+np.outer(x*r[0],ax),y*r[1],y*r[2],up,col,mat,bone,seg)
def lado(p,q): return p*A(q,1,1)

# ---------- esqueleto (posicion de armado) ----------
HOM=A(.46,-1.22,.98);LB=(.80,.78);MANO={'R':1.62,'L':1.32} # la derecha es la pinza grande
ARMADO=(66,26,14,4,-14,-6,0,16)
def dir_(az,el): az,el=np.radians([az,el]);return A(np.sin(az)*np.cos(el),-np.cos(az)*np.cos(el),np.sin(el)),A(-np.sin(az)*np.sin(el),np.cos(az)*np.sin(el),np.cos(el))
def brazo_dirs(a1,e1,a2,e2,a3,e3,roll,abre):
    """(direccion, arriba) de brazo, antebrazo, mano y dedo movil. az 0 = al frente, + = hacia afuera. Brazo +X"""
    o=[dir_(a1,e1),dir_(a2,e2)];d,u=dir_(a3,e3);r=np.radians(roll);s=np.cross(d,u);u=u*np.cos(r)+s*np.sin(r);o.append((d,u))
    inn=np.cross(u,d);inn=inn if np.dot(inn,A(-1,0,0))>0 or abs(roll)>60 else -inn;g=np.radians(abre);o.append((d*np.cos(g)+inn*np.sin(g),u));return o
def dentro(d,u): return np.cross(u,d)
LCOLA=(.82,.84,.88,.92,.98,1.10);COLA=(24,56,92,126,160,206)
def cola_dir(th,az=0): # 0 = hacia atras, 90 = arriba, 180 = hacia adelante; az la vuelca de costado
    t,z=np.radians([th,az]);h=np.cos(t);d=A(np.sin(z)*h,np.cos(z)*h,np.sin(t));e=A(-np.sin(z)*np.sin(t),-np.cos(z)*np.sin(t),np.cos(t));return d,e # e = lado de adentro de la curva
C0=A(0,1.80,1.02)
def cola_pts():
    P=[C0]
    for L,t in zip(LCOLA,COLA): P.append(P[-1]+cola_dir(t)[0]*L)
    return P
PATAS={'1':[A(.50,-1.02,.80),A(1.12,-1.46,1.30),A(1.52,-1.86,.16),A(1.66,-2.02,.035)],'2':[A(.56,-.76,.80),A(1.30,-.90,1.42),A(1.90,-1.02,.16),A(2.08,-1.08,.035)],
       '3':[A(.58,-.48,.80),A(1.32,-.18,1.46),A(1.96,.06,.16),A(2.14,.14,.035)],'4':[A(.54,-.20,.80),A(1.24,.52,1.48),A(1.80,1.12,.16),A(1.94,1.30,.035)]}
def esqueleto():
    z=A(0,0,1);B=[('raiz',A(0,0,0),A(0,-.5,0),z,None),('cuerpo',A(0,-.20,1.0),A(0,-1.4,1.0),z,'raiz'),('abdomen1',A(0,-.15,1.0),A(0,.85,1.02),z,'cuerpo'),('abdomen2',A(0,.85,1.02),A(0,1.80,1.02),z,'abdomen1')]
    P=cola_pts();pa='abdomen2'
    for i in range(6): nm='aguijon' if i==5 else 'cola%d'%(i+1);B.append((nm,P[i],P[i+1],cola_dir(COLA[i])[1],pa));pa=nm
    for q,s in((1,'L'),(-1,'R')):
        D=brazo_dirs(*ARMADO);p=HOM;pa='cuerpo'
        for n,L,(d,u) in zip(('brazo','antebrazo','pinza'),LB+(MANO[s],),D[:3]): B.append((n+'_'+s,lado(p,q),lado(p+d*L,q),lado(u,q),pa));pa=n+'_'+s;p0=p;p=p+d*L
        k=MANO[s];d,u=D[2];b=p0+d*.50*k+dentro(d,u)*.16*k;B.append(('dedo_'+s,lado(b,q),lado(b+D[3][0]*.52*k,q),lado(u,q),pa))
        c=A(q*.13,-1.52,.86);B.append(('quelicero_'+s,c,c+A(0,-.34,-.10),z,'cuerpo'))
        for k,J in PATAS.items():
            J=[lado(j,q) for j in J];pa='cuerpo'
            for n,i in(('muslo',0),('tibia',1),('pie',2)): B.append((n+'_'+k+'_'+s,J[i],J[i+1],z if n!='tibia' else A(q,0,.2),pa));pa=n+'_'+k+'_'+s
    return B
g01=lambda x:np.clip(x,0,1)
def w_tronco(V):
    y=V[:,1];a=g01((y+.15)/.3+.5);b=g01((y-.85)/.4+.5);return {'cuerpo':1-a,'abdomen1':a*(1-b),'abdomen2':b}
def tronco():
    # escudo de la cabeza
    t=np.linspace(0,1,34);P=np.outer(1-t,A(0,-1.62,.93))+np.outer(t,A(0,-.12,1.04));w=perfil(t,[0,.06,.35,.8,1],[.30,.44,.62,.76,.74]);h=perfil(t,[0,.08,.35,.8,1],[.12,.24,.36,.40,.36])
    def ce(t,a):
        d=np.sin(a);l=abs(np.cos(a))
        if d<-.30: return PANZA
        if l>.94: return OCRE
        if l<.10 and t>.30: return NOCHE
        return mix(AZUL,CIAN,.5*max(0,1-t*2.2)) if (np.sin(l*9+t*7)>-.55) else NOCHE*1.4
    sweep('escudo',P,w*cap(t,.05),h*cap(t,.05),(0,0,1),ce,'quitina','cuerpo',40,.78)
    for q in(-1,1):
        for i,y in enumerate((-1.25,-.95,-.65,-.38)):
            k=(y+1.62)/1.5;cono('borde%d%d'%(q,i),A(q*np.interp(k,t,w)*.93,y,.98),nrm(A(q,-.25,.28)),.15,.055,lambda t,a:mix(OCRE,HUESO,t),'quitina','cuerpo')
            x=.26+.05*i;cono('gran%d%d'%(q,i),A(q*x,y+.05,1.0+np.interp(k,t,h)*.86),A(q*.2,.35,.9),.10,.045,CIAN,'quitina','cuerpo')
    # siete placas del lomo, montadas una sobre otra
    ys=np.linspace(-.20,1.86,8);W=[.80,.86,.88,.86,.80,.70,.56,.40];H=[.42,.45,.46,.45,.42,.38,.33,.28]
    for i in range(7):
        t=np.linspace(0,1,9);y=ys[i]-.10+t*(ys[i+1]-ys[i]+.13);P=np.stack([0*t,y,1.02+0*t],1)
        w=(W[i]*(1-t)+W[i+1]*t)*(.88+.14*t**.6)*np.array([.90,1,1,1,1,1,1,1,.90]);h=(H[i]*(1-t)+H[i+1]*t)*(.86+.16*t**.6)*np.array([.86,1,1,1,1,1,1,1,.84])
        def cp(t,a):
            d=np.sin(a);l=abs(np.cos(a))
            if d<-.28: return PANZA*(1 if t<.7 else .6)
            if t>.74: return OCRE if t<.95 else TOSTADO
            if l<.13: return CIAN
            return mix(NOCHE*1.3,AZUL*1.2,t*1.3)
        sweep('placa%d'%i,P,w,h,(0,0,1),cp,'quitina',w_tronco,40,.80)
        for q in(-1,0,1):
            cono('quilla%d%d'%(i,q),A(q*w[6]*.52,y[6],1.02+h[6]*(.99 if q==0 else .90)),nrm(A(q*.3,.75,.62)),.17 if q==0 else .13,.055,lambda t,a:mix(CIAN,HUESO,t*1.2),'quitina',w_tronco)
        for q in(-1,1): cono('flanco%d%d'%(i,q),A(q*w[6]*.95,y[6],1.02),nrm(A(q,.55,.10)),.15,.055,lambda t,a:mix(OCRE,HUESO,t),'quitina',w_tronco)
    # cara
    for q in(-1,1):
        s='L' if q>0 else 'R'
        c=A(q*.20,-1.47,1.18);F=nrm(A(q*.10,-1,.10))
        def co(t,a,F=F):
            x=-np.cos(.04+t*(pi-.08));y=np.sin(.04+t*(pi-.08));U=nrm(A(0,0,1)-F*F[2]);S=np.cross(F,U);p=F*x+S*y*np.cos(a)+U*y*np.sin(a);v=nrm(A(-q*.12,-1,-.02));n=p-v*np.dot(p,v)
            return NEGRO if np.dot(p,v)>0 and abs(n[0])<.24*(1-abs(n[2])/.95) else mix(A(.85,.28,.01),AMBAR,.7+.7*p[2])
        bola('ojo_'+s,c,F,(.15,.165,.165),co,'ojos','cuerpo',(0,0,1),34,44)
        P=bez([(q*.03,-1.66,1.20),(q*.16,-1.665,1.265),(q*.30,-1.60,1.36),(q*.47,-1.42,1.46)],16);t=np.linspace(0,1,16)
        sweep('ceno_'+s,P,.085*(1-t)**.55+.008,.055*(1-t)**.55+.006,(0,-.5,1),lambda t,a:mix(NOCHE*1.5,OCRE,t*1.2-.2),'quitina','cuerpo',12)
        for i,(x,y,z) in enumerate(((.40,-1.45,1.08),(.47,-1.35,1.08),(.44,-1.42,.97))): bola('ojito%d_%s'%(i,s),A(q*x,y,z),(q*.6,-.8,.1),(.045,.05,.05),AMBAR,'ojos','cuerpo',(0,0,1),10,14)
        # queliceros
        b=A(q*.15,-1.48,.86);P=b+np.outer(np.linspace(0,1,16),A(q*.02,-.36,-.10));t=np.linspace(0,1,16)
        sweep('quel_'+s,P,.135*cap(t,.25)*(1-.15*t),.15*cap(t,.25)*(1-.15*t),(0,0,1),lambda t,a:mix(OCRE,MIEL,t),'quitina','quelicero_'+s,16)
        for z,x in((.045,.07),(-.055,-.05)):
            P=bez([b+A(q*(.02+x),-.30,-.08+z),b+A(q*(.03+x*1.2),-.44,-.16+z),b+A(q*(.0+x*.3),-.56,-.27+z*1.3)],12);t=np.linspace(0,1,12)
            sweep('colm%.2f_%s'%(z,s),P,.055*(1-t)**.6+.003,.055*(1-t)**.6+.003,(1,0,0),lambda t,a:mix(TOSTADO,NEGRO,t*1.6),'brillo','quelicero_'+s,10)
def cola():
    P=cola_pts();R=(.35,.325,.305,.29,.28)
    for i in range(5):
        nm='cola%d'%(i+1);d,e=cola_dir(COLA[i]);L=LCOLA[i];t=np.linspace(0,1,26);r=R[i]*perfil(t,[0,.12,.55,.85,1],[.70,.96,1.04,1.12,.80])*cap(t,.08)
        def cc(t,a,i=i):
            z=np.sin(a);l=abs(np.cos(a))
            if t>.84: return OCRE
            if z>.35: return mix(NOCHE,AZUL,.3)       # por dentro de la curva
            return CIAN if l<.16 else mix(AZUL*1.25,NOCHE,.5+.5*np.sin(t*16))
        sweep(nm,P[i]+np.outer(t*L*1.05-.03,d),r,r*.95,e,cc,'quitina',nm,22,.80)
        s=A(1,0,0)
        for k,tt in enumerate((.22,.44,.66,.88)):
            rr=np.interp(tt,t,r)
            for q in(-1,1): cono('cr%d%d%d'%(i,k,q),P[i]+d*tt*L-e*rr*.86+s*q*rr*.50,nrm(-e+s*q*.35+d*.55),.12+.10*(k==3),.05,lambda t,a:mix(OCRE,HUESO,t),'quitina',nm)
    d,e=cola_dir(COLA[5]);b=P[5];t=np.linspace(0,1,30)
    sweep('bulbo',b+np.outer(t*.64-.03,d)-np.outer(np.sin(pi*t)*.05,e),perfil(t,[0,.15,.5,.85,1],[.15,.26,.33,.22,.12])*cap(t,.08),perfil(t,[0,.15,.5,.85,1],[.15,.27,.35,.22,.12])*cap(t,.08),e,lambda t,a:mix(OCRE,VENENO,(t-.25)*2.2) if (np.sin(a*5)>-.75 or t<.3) else VENENO*.45,'brillo','aguijon',26)
    Q=bez([b+d*.54-e*.0,b+d*.74-e*.06,b+d*.94+e*.03,b+d*1.10+e*.26],26);t=np.linspace(0,1,26)
    sweep('pua',Q,.115*(1-t)**.75+.004,.115*(1-t)**.75+.004,e,lambda t,a:mix(VENENO*.8,NEGRO,t*3.2) if t<.80 else VENENO*1.1,'brillo','aguijon',14)
    cono('diente_cola',b+d*.50+e*.20,nrm(e+d*.5),.17,.06,OCRE,'quitina','aguijon')
def brazo(q,s):
    D=brazo_dirs(*ARMADO);k=MANO[s]/1.35;J=[HOM];gr=1.12 if s=='R' else .95
    for (d,u),L in zip(D,LB): J.append(J[-1]+d*L)
    M=lambda P:P*A(q,1,1)
    bola('hombro_'+s,lado(J[0],q),lado(D[0][0],q),(.22,.20,.20),TOSTADO,'quitina','brazo_'+s)
    for i,nm in enumerate(('brazo','antebrazo')):
        d,u=D[i];L=LB[i];t=np.linspace(0,1,26);w=gr*perfil(t,[0,.2,.6,.9,1],([.13,.165,.18,.19,.14],[.13,.20,.235,.20,.14])[i])*cap(t,.09)
        def cb(t,a): z=np.sin(a);return OCRE if t>.86 or abs(z)<.12 else TOSTADO if z<-.3 else mix(AZUL*1.2,CIAN,.6*max(0,z-.6)*2)
        sweep(nm+'_'+s,M(J[i]+np.outer(t*L*1.05-.02,d)),w,w*.95,lado(u,q),cb,'quitina',nm+'_'+s,20,.80)
        inn=dentro(d,u)
        for m,tt in enumerate((.25,.45,.65,.85)):
            W=np.interp(tt,t,w)
            for z,v in((1,u*.8-inn*.45),(2,-inn+u*.1)): cono('pb%d%d%d_%s'%(i,m,z,s),lado(J[i]+d*tt*L+nrm(v)*W*.90,q),lado(nrm(v+d*.3),q),.13,.048,lambda t,a:mix(OCRE,HUESO,t),'quitina',nm+'_'+s)
    d,u=D[2];inn=dentro(d,u);o=J[2];bola('muneca_'+s,lado(o,q),lado(d,q),(.17*gr,.155*gr,.155*gr),TOSTADO,'quitina','pinza_'+s)
    # palma gorda + dedo fijo (afuera)
    t=np.linspace(0,1,34);P=o+np.outer((t*.74-.01)*k,d)+np.outer(-.02*k*np.sin(pi*t),inn);g=1.18 if s=='R' else 1.
    a_=perfil(t,[0,.12,.45,.8,1],[.12,.26,.36,.33,.20])*k*g*cap(t,.08);b_=perfil(t,[0,.12,.45,.8,1],[.11,.22,.29,.24,.14])*k*g*cap(t,.08)
    def cm(t,a):
        z=np.sin(a);r=np.sin(a*8)
        if t<.10: return OCRE
        if z<-.45: return TOSTADO*1.3
        if t>.90: return CIAN
        return NOCHE*1.5 if r>.72 else mix(AZUL*1.25,CIAN,.25+.55*(z>.80))
    sweep('palma_'+s,M(P),a_,b_,lado(u,q),cm,'quitina','pinza_'+s,48,.90)
    for m,tt in enumerate((.22,.42,.62,.82)):
        for v,l in((u-inn*.55,.13),(-inn+u*.10,.16),(u+inn*.5,.10)):
            v=nrm(v);c=o+d*tt*.74*k;aa,bb=np.interp(tt,t,a_),np.interp(tt,t,b_);rad=1/np.sqrt((np.dot(v,inn)/aa)**2+(np.dot(v,u)/bb)**2);cono('pm%d%.2f_%s'%(m,l,s),lado(c+v*rad*.93,q),lado(nrm(v+d*.35),q),l*k,.05*k,lambda t,a:mix(OCRE,HUESO,t),'quitina','pinza_'+s)
    def dedo(nm,pts,r0,filo,bone):
        Q=bez(pts,34);t=np.linspace(0,1,34);T=nrm(np.gradient(Q,axis=0));r=r0*(1-t**1.7)**.75+.006
        sweep(nm,M(Q),r*.95,r*1.05,lado(u,q),lambda t,a:mix(mix(AZUL*1.2,TOSTADO,t*1.6),NEGRO,(t-.62)*3),'quitina',bone,18)
        for m,tt in enumerate(np.linspace(.12,.84,8)):
            i=int(tt*33);v=filo-T[i]*np.dot(filo,T[i]);v=nrm(v);cono('d%s%d'%(nm,m),lado(Q[i]+v*r[i]*.82,q),lado(v,q),(.075+.05*(m%3==1))*k,.045*k,HUESO,'brillo',bone,4)
    f0=o-inn*.17*k*g;dedo('fijo_'+s,[f0+d*.60*k,f0+d*.86*k-inn*.055*k,f0+d*1.12*k-inn*.02*k,f0+d*1.36*k+inn*.07*k],.150*k*g,inn,'pinza_'+s)
    b=o+d*.50*k+inn*.16*k;d2=D[3][0];i2=dentro(d2,u);bola('nudillo_'+s,lado(b+d*.05*k,q),lado(u,q),(.19*k,.16*k*g,.16*k*g),OCRE,'quitina','dedo_'+s)
    dedo('movil_'+s,[b,b+d2*.30*k+i2*.08*k,b+d2*.58*k+i2*.06*k,b+d2*.86*k-i2*.04*k],.135*k*g,-i2,'dedo_'+s)
def pata(k,q,s):
    J=[lado(j,q) for j in PATAS[k]]
    for i,nm in enumerate(('muslo','tibia','pie')):
        t=np.linspace(0,1,(24,30,12)[i]);d=J[i+1]-J[i];L=np.linalg.norm(d);u=d/L;P=J[i]+np.outer(t*(L+.04)-.02,u)
        w=perfil(t,*(([0,.25,.7,1],[.11,.150,.125,.095]),([0,.12,.6,1],[.085,.105,.068,.058]),([0,.3,1],[.058,.055,.034]))[i])*cap(t,.10 if i<2 else .2)
        def cl(t,a,i=i): return TOSTADO if i==2 else (TOSTADO if t>.86 or .40<t<.50 else mix(MIEL,OCRE,t)) if i==1 else (OCRE if t>.80 else mix(AZUL,NOCHE,.3) if np.sin(a)>-.2 else TOSTADO)
        sweep('%s%s_%s'%(nm,k,s),P,w*.72,w*1.15,nrm(A(q,0,.6)),cl,'quitina','%s_%s_%s'%(nm,k,s),14)
        if i==1:
            for m,tt in enumerate((.30,.52,.74)): cono('esp%s%d%s'%(k,m,s),J[1]+u*L*tt+A(q*.05,0,.02),nrm(u*.7+A(q*.8,0,.35)),.13,.026,NEGRO,'brillo','tibia_%s_%s'%(k,s),4)
        if i==2:
            for z in(-1,1): cono('una%s%d%s'%(k,z,s),J[3]-u*.03,nrm(u+nrm(np.cross(u,A(0,0,1)))*z*.6),.14,.030,NEGRO,'brillo','pie_%s_%s'%(k,s),4)
    o=nrm(J[1]-(J[0]+J[2])/2);bola('rod%s_%s'%(k,s),J[1],o,(.125,.10,.10),OCRE,'quitina','tibia_%s_%s'%(k,s),(0,1,0),12,14);cono('rp%s_%s'%(k,s),J[1]+o*.07,o,.17,.06,HUESO,'quitina','tibia_%s_%s'%(k,s))
    bola('cad%s_%s'%(k,s),J[0],J[1]-J[0],(.17,.14,.14),NOCHE*1.4,'quitina','muslo_%s_%s'%(k,s))
def trofeo():
    # katana rota clavada en el lomo: alguien ya lo intento
    b=A(.34,.42,1.25);d=nrm(A(.34,.30,.88));up=nrm(np.cross(d,A(1,0,0)));t=np.linspace(0,1,10)
    sweep('kat_hoja',b+np.outer(t*.62-.05,d),.014,.055,up,lambda t,a:A(.93,.95,1.) if np.sin(a)<-.1 else ACERO*.55,'acero','abdomen1',12)
    sweep('kat_tsuba',b+np.outer(np.linspace(.555,.595,6),d),A(.10,.115,.115,.115,.115,.10),A(.11,.125,.125,.125,.125,.11),up,ORO*.7,'filo','abdomen1',20,.75)
    t=np.linspace(0,1,40);sweep('kat_mango',b+np.outer(.59+t*.56,d),.036,.046,up,lambda t,a:mix(CUERO,A(.75,.68,.52),((np.sin(t*34+a*2)*np.sin(t*34-a*2))>.45)*1.),'tela','abdomen1',20)
    sweep('kat_pomo',b+np.outer(np.linspace(1.14,1.19,6),d),.044,.054,up,ORO,'filo','abdomen1',14)
    for k in(0,1):
        P=bez([b+d*.62,b+d*.60+A(.10+.06*k,.14,.02),b+d*.50+A(.16+.10*k,.34+.1*k,-.02),b+d*.36+A(.18+.16*k,.56+.1*k,-.02)],16);t=np.linspace(0,1,16)
        sweep('kat_cinta%d'%k,P,.05+.045*t,.012,(0,-.3,1),TELA,'tela','abdomen1',10,.5)
def build():
    parts.clear();tronco();cola();trofeo()
    for q,s in((1,'L'),(-1,'R')):
        brazo(q,s)
        for k in PATAS: pata(k,q,s)
    return parts
