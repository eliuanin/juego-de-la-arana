"""Tarantula samurai (Brachypelma hamorii) con seis patas apoyadas y las dos de adelante en la katana. Malla para juego."""
import numpy as np
from math import pi
rng=np.random.default_rng(7)
A=lambda *a:np.array(a,float)
def nrm(v): return v/(np.linalg.norm(v,axis=-1,keepdims=True)+1e-9)
BLACK=A(.018,.014,.013); BROWN=A(.055,.034,.024); TAN=A(.55,.33,.17); RED=A(.78,.14,.02); ORANGE=A(.85,.30,.06); PALE=A(.80,.50,.24)
CLOTH=A(.42,.018,.022); LACQ=A(.03,.028,.035); GOLD=A(.75,.45,.12); STEEL=A(.62,.65,.70); WRAP=A(.05,.07,.11)
parts=[]
ABD=.17;IRIS=False
def add(name,V,F,C,mat='fur',flow=None,fur=0.,dens=1.):
    parts.append(dict(name=name,V=V,F=F,C=C,mat=mat,flow=flow,fur=fur,dens=dens))
def sweep(name,P,ra,rb,up,col,mat='fur',fur=0.,dens=1.,nseg=16,sq=1.,flowsign=1):
    P=np.asarray(P,float);n=len(P);T=nrm(np.gradient(P,axis=0))
    ra=np.broadcast_to(ra,n);rb=np.broadcast_to(rb,n)
    U=np.zeros((n,3));u=np.asarray(up,float)
    for i in range(n):
        u=nrm(u-T[i]*np.dot(u,T[i]));U[i]=u
    S=np.cross(T,U);a=np.linspace(0,2*pi,nseg,endpoint=False)
    ca,sa=np.cos(a),np.sin(a);ca=np.sign(ca)*abs(ca)**sq;sa=np.sign(sa)*abs(sa)**sq
    V=P[:,None]+S[:,None]*(ra[:,None]*ca)[...,None]+U[:,None]*(rb[:,None]*sa)[...,None]
    t=np.linspace(0,1,n)
    C=np.array([[col(tt,aa) for aa in a] for tt in t]) if callable(col) else np.broadcast_to(col,(n,nseg,3)).copy()
    F=[(i*nseg+j,(i+1)*nseg+j,(i+1)*nseg+(j+1)%nseg,i*nseg+(j+1)%nseg) for i in range(n-1) for j in range(nseg)]
    F+=[tuple(range(nseg)),tuple((n-1)*nseg+j for j in range(nseg))[::-1]]
    add(name,V.reshape(-1,3),F,C.reshape(-1,3),mat,np.repeat(T*flowsign,nseg,0),fur,dens)
    return P,T,U,S
def bez(pts,n):
    pts=[A(*p) for p in pts];out=[]
    # catmull-rom
    q=[2*pts[0]-pts[1]]+pts+[2*pts[-1]-pts[-2]]
    for s in np.linspace(0,len(pts)-1-1e-6,n):
        i=int(s);t=s-i;a,b,c,d=q[i:i+4]
        out.append(.5*((2*b)+(-a+c)*t+(2*a-5*b+4*c-d)*t*t+(-a+3*b-3*c+d)*t**3))
    return np.array(out)
def mix(a,b,t): t=min(max(t,0),1); return a*(1-t)+b*t
def ell(n): 
    th=np.linspace(.02,pi-.02,n); return -np.cos(th),np.sin(th)

def leg(name,J,R=.085,thin=1.,fur=.085):
    """J: cadera, trocanter, fin femur, fin patela, fin tibia, fin metatarso, punta"""
    J=[A(*p) for p in J];P=[];r=[];c=[]
    Rs=[1.1,1.12,1.02,.92,.72,.62]
    d=[np.linalg.norm(J[i+1]-J[i]) for i in range(len(J)-1)]
    for k in range(len(J)-1):
        m=max(8,int(d[k]/.022))
        for i in range(m):
            t=i/m;p=J[k]*(1-t)+J[k+1]*t
            P.append(p)
            e=min(t*d[k],(1-t)*d[k]);r0=R*Rs[k]
            bul=1+.10*np.sin(pi*t)
            r.append(r0*bul*(1-.30*np.exp(-(e/.028)**2)))
            # colores por segmento: rodilla roja, anillos claros
            if k in(0,1): col=mix(BLACK,BROWN,.3) if t<.93 or k==0 else TAN
            elif k==2: col=mix(RED,ORANGE,abs(t-.5)*1.6)
            elif k==3: col=mix(BLACK,ORANGE*.9,(t-.52)*5) if t<.8 else mix(ORANGE*.9,PALE,(t-.8)*5)
            elif k==4: col=mix(BLACK,PALE,(t-.62)*5)
            else: col=BLACK
            c.append(col)
    P.append(J[-1]);r.append(R*.35);c.append(BLACK)
    P=np.array(P);r=np.array(r);c=np.array(c)
    for i in range(1,6): r[-i]*=min(1,.45+.12*i)
    # suavizar esquinas
    for _ in range(6): P[1:-1]=.25*P[:-2]+.5*P[1:-1]+.25*P[2:]
    sweep(name,P,r*thin,r*thin,(0.1,1,.2),lambda t,a:c[int(round(t*(len(c)-1)))],'fur',fur,1.,14)
    # garritas
    tip=P[-1];dr=nrm(P[-1]-P[-8])
    return P

def build(eye=1.,chunk=1.):
    parts.clear()
    C=A(0,0,.98);D=A(0,0,-.64);f=A(0,-.89,.455);u=A(0,.455,.89);s=A(1,0,0)
    # prosoma
    x,y=ell(30)
    wid=y**.8*(.40+.05*-x)*1.0
    def cp(t,a):
        up=np.sin(a);lat=abs(np.cos(a))
        fx=-np.cos(t*pi)
        edge=np.exp(-((up-.05)/.20)**2)
        g=.5+.5*np.cos(a*10+fx*2)
        base=mix(BLACK,BROWN,.35+.35*g*(abs(fx)<.75))
        if up<-.25: return BROWN*.8
        return mix(base,TAN,1.0*edge+.25*max(0,abs(fx)-.86)*7)
    hb=y**.7*(.255+.05*np.exp(-((x-.45)/.35)**2)-.05*np.exp(-((x+.15)/.10)**2))
    sweep('prosoma',C+np.outer(x*.50,f),wid,hb,u,cp,'fur',.05,1.1,36)
    # opistosoma (abdomen), cuelga como panza
    ax=nrm(A(0,.99,-.10));Ac=A(0,1.0,.78);x,y=ell(60)
    rr=y**.85*(.40+.07*x)*chunk
    def ca(t,a): return mix(BLACK,BROWN,.5*(np.sin(a*3+t*9)*.5+.5))
    aP=Ac+np.outer(x*.56,ax)
    sweep('abdomen',aP,rr,rr*.95,(0,.2,1),ca,'fur',ABD,1.0,30)
    sweep('pediculo',bez([(0,.30,.86),(0,.42,.82),(0,.56,.80)],8),.15,.13,(0,0,1),BLACK,'fur',.04)
    for q in(-1,1):
        sweep('hilera%d'%q,bez([Ac+ax*.5+s*q*.08,Ac+ax*.62+s*q*.12+A(0,.03,.03),Ac+ax*.70+s*q*.13+A(0,.05,.09)],16),np.linspace(.045,.018,16),np.linspace(.045,.018,16),(1,0,0),BROWN,'fur',.03)
    # queliceros y colmillos
    for q in(-1,1):
        P=bez([(q*.115,-.28,1.64),(q*.135,-.50,1.655),(q*.135,-.66,1.56),(q*.125,-.70,1.42)],36)+D
        t=np.linspace(0,1,36);r=(.125+.025*np.sin(pi*t))*np.sqrt(np.clip(1-((t-.6)/.43).clip(0)**4,0.05,1))
        sweep('quelicero%d'%q,P,r*.92,r,(0,0,1),lambda t,a:mix(BROWN*.8,TAN*.55,max(0,np.sin(a))*.35*(1-t)),'fur',.07,1.3)
        P=bez([(q*.125,-.70,1.44),(q*.13,-.76,1.33),(q*.105,-.74,1.22),(q*.07,-.66,1.15)],24)+D;t=np.linspace(0,1,24)
        sweep('colmillo%d'%q,P,.042*(1-t)**.7+.002,.042*(1-t)**.7+.002,(1,0,0),lambda t,a:mix(A(.10,.012,.01),A(.01,.008,.01),t*1.5),'gloss')
        leg('palpo%d'%q,[A(*p)+D for p in [(q*.20,-.33,1.56),(q*.25,-.42,1.54),(q*.36,-.62,1.62),(q*.375,-.72,1.57),(q*.35,-.80,1.42),(q*.31,-.83,1.31),(q*.28,-.83,1.22)]],.062,1,.06)
    # ojos sobre el tuberculo
    tc=C+f*.445+u*.135
    x,y=ell(20);sweep('tuberculo',tc+np.outer(x*.075,f),y*.125*eye**.7,y*.075*eye**.6,u,mix(BROWN,TAN,.45),'fur',.0)
    fw=nrm(A(0,-1,.12))
    spec=[(.043,.012,.034),(.090,.030,.024),(.098,-.022,.026),(.055,-.045,.020)]
    for i,(ex,ez,er) in enumerate(spec):
        for q in(-1,1):
            o=tc+s*q*ex*eye**.95+fw*(.068-.35*ex*.4)*eye**.4+u*(ez+.022)*eye**.9
            x,y=ell(20);sweep('ojo%d%d'%(i,q),o+np.outer(x*er*eye,fw),y*er*eye,y*er*eye,u,(lambda t,a:A(.004,.003,.004) if t>.70 or t<.42 else mix(A(.95,.42,.05),A(.45,.10,.02),(.70-t)*3.5)) if IRIS else (A(.012,.008,.006) if i==0 else A(.05,.035,.03)),'eye',nseg=24)
    # patas
    G0=A(.14,-1.06,.66);gd=nrm(A(.50,-.12,.86));up_b=nrm(np.cross(gd,A(0,1,0)))
    g1=G0+gd*.09;g2=G0+gd*.29
    def P1(q,g,o):
        e=A(q*.74,-.62,1.14)
        return [(q*.26,-.22,.94),(q*.36,-.29,.95),(q*.66,-.48,1.17),tuple(e),tuple(mix(e,g,.60)+A(q*.05,-.07,.05)),tuple(mix(e,g,.90)+A(0,-.05,.02)),tuple(g+o)]
    leg('p1i',P1(-1,g1,A(.05,-.045,0)),.085);leg('p1d',P1(1,g2,A(-.05,-.045,.0)),.085)
    for q in(-1,1):
        w=q*.05
        leg('p2%d'%q,[(q*.33,-.04,.91),(q*.43,-.05,.94),(q*.87,-.20,1.28),(q*1.00,-.26,1.27),(q*1.28,-.44+w,.70),(q*1.41,-.54+w,.21),(q*1.51,-.61+w,.04)],.09)
        leg('p3%d'%q,[(q*.33,.10,.86),(q*.44,.13,.89),(q*.88,.27,1.21),(q*1.01,.31,1.19),(q*1.31,.42-w,.64),(q*1.44,.47-w,.19),(q*1.54,.50-w,.04)],.09)
        leg('p4%d'%q,[(q*.25,.22,.82),(q*.36,.29,.85),(q*.74,.68,1.24),(q*.84,.80,1.23),(q*1.08,1.18+w,.68),(q*1.18,1.40+w,.21),(q*1.25,1.52+w,.04)],.095)
    # katana
    L=1.42;t=np.linspace(0,1,34);cur=lambda t:gd*(t*L)[:,None]+up_b*(.10*t**2)[:,None]
    hb=G0+gd*.40
    w=.040*(1-.25*t)*np.clip((1-t)/.055,.03,1)**.6
    def cb(t,a): 
        e=np.sin(a); return mix(STEEL*.45,A(.93,.95,1.),(-e-.25+.12*np.sin(t*60))*3)
    sweep('hoja',hb+cur(t),.0105,w,up_b,cb,'steel',nseg=12)
    tk=np.linspace(0,1,48)
    sweep('empunadura',G0-gd*.06+np.outer(tk*.44,gd),.026,.034,up_b,lambda t,a:mix(WRAP,A(.75,.68,.52),((np.sin(t*40+a*2)*np.sin(t*40-a*2))>.45)*1.),'cloth',nseg=24)
    sweep('pomo',G0-gd*.06+np.outer(np.linspace(-.02,.025,8),gd),.031,.040,up_b,GOLD,'gold')
    sweep('tsuba',hb+np.outer(np.linspace(-.012,.012,6),gd)-gd*.01,A(.075,.085,.085,.085,.085,.075),A(.08,.09,.09,.09,.09,.08),up_b,GOLD*.55,'gold',nseg=20,sq=.75)
    # obi
    ti=np.linspace(.17,.37,16);i=ti*(len(aP)-1);P=np.array([aP[int(v)]*(1-v%1)+aP[int(v)+1]*(v%1) for v in i]);R=np.interp(i,range(60),rr)
    bump=.045+.02*abs(np.sin(np.linspace(0,3*pi,16)));bump[0]=bump[-1]=.0
    sweep('obi',P,R+bump,R*.95+bump,(0,.2,1),CLOTH,'cloth',nseg=30)
    m=P[8];bk=nrm(A(0,-.12,1));kb=m+bk*(R[8]*.95+.10)
    x,y=ell(20);sweep('nudo',kb+np.outer(x*.085,s),y*.075,y*.075,(0,1,0),CLOTH*.9,'cloth')
    for q in(-1,1):
        dl=nrm(A(q*.9,-.10,.38));x,y=ell(30);tt=np.linspace(0,1,30)
        sweep('mono%d'%q,kb+np.outer(tt*.27,dl)+bk*(.05*np.sin(pi*tt))[:,None],y**.7*(.03+.085*tt),y**.7*.04,bk,lambda t,a:CLOTH*(.62 if abs(np.cos(a))<.28 and t<.75 else 1),'cloth')
        P=bez([kb,kb+A(q*.08,.13,.06),kb+A(q*.15,.32,.075),kb+A(q*.20,.52+.06*q,.07)],30)
        sweep('cinta%d'%q,P,np.linspace(.045,.075,30),.010,bk,CLOTH,'cloth',sq=.5)
    # vaina
    sd=nrm(A(.10,.97,.10));o=A(.37,.16,1.10);t=np.linspace(0,1,50)
    P=o+np.outer(t*1.28,sd)+np.outer(.12*t**2,A(0,0,1))
    sweep('vaina',P,.030,.045,(0,.4,.9),lambda t,a:GOLD if t<.04 or t>.955 else LACQ,'lacquer')
    for k in(.36,.42): sweep('sageo%d'%(k*100),P[int(k*50)-1:int(k*50)+2],.037,.052,(0,.4,.9),CLOTH,'cloth')
    # hombreras (sode)
    for q in(-1,1):
        T=A(q*.40,-.30,1.30);n=nrm(A(q*.52,-.38,.76));wv=nrm(np.cross(A(0,0,1),n));d=-nrm(np.cross(n,wv));d=d if d[2]<0 else -d
        for k in range(4):
            gx=np.linspace(-1,1,12);gy=np.linspace(0,1,4);V=[]
            for yy in gy:
                for xx in gx: V.append(T+wv*xx*(.21+.008*k)+d*(k*.078+yy*.092)+n*(-.075*xx*xx+.012*k+yy*.020+.03*np.sin(k*.5)))
            F=[(j*12+i,j*12+i+1,j*12+i+13,j*12+i+12) for j in range(3) for i in range(11)]
            V=np.array(V);c=np.tile(LACQ if k else CLOTH*.6,(len(V),1));c[-12:]=GOLD*.6
            add('sode%d%d'%(q,k),V,F,c,'plate')
            if k<3:
                for xx in np.linspace(-.82,.82,8):
                    b=T+wv*xx*.21+d*(k*.078+.05)+n*(-.075*xx*xx+.012*k+.028+.03*np.sin(k*.5))
                    sweep('lazo%d%d%.2f'%(q,k,xx),b+np.outer(np.linspace(0,.045,6),d)+n*.004,.011,.006,n,CLOTH*1.3,'lace',nseg=6)
        P=bez([T-n*.03,T+A(-q*.06,.03,.04),T+A(-q*.14,.06,-.02),T+A(-q*.20,.08,-.12)],12)
        sweep('cordon%d'%q,P,.016,.016,(0,1,0),CLOTH*1.2,'cloth',nseg=8)
    return parts
def surface(p,N):
    V=p['V'];tri=[];
    for F in p['F']:
        if len(F)==4: tri+=[(F[0],F[1],F[2]),(F[0],F[2],F[3])]
    tri=np.array(tri);a,b,c=V[tri[:,0]],V[tri[:,1]],V[tri[:,2]];n=np.cross(b-a,c-a);ar=np.linalg.norm(n,axis=1)
    k=rng.choice(len(tri),N,p=ar/ar.sum());r1,r2=np.sqrt(rng.random(N)),rng.random(N)
    w=np.stack([1-r1,r1*(1-r2),r1*r2],1)[...,None]
    I=tri[k];pos=(V[I]*w).sum(1);col=(p['C'][I]*w).sum(1);fl=nrm((p['flow'][I]*w).sum(1));nn=nrm(n[k])
    cen=V.reshape(-1,3).mean(0)
    return pos,nn,fl,col,ar.sum()/2
