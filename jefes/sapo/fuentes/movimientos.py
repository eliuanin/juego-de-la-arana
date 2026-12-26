"""Los movimientos del sapo: cada animación es una lista de poses clave, y acá se convierten en huesos.
Lo usan animar.py (que arma el sapo desde cero) y reanimar.py (que solo rehace los movimientos).

Una pose es un diccionario con lo que se aparta de estar quieto (QUIETO). Los giros van en radianes sobre los ejes
del mundo: x positivo inclina hacia adelante, y ladea, z tuerce. Las distancias, en unidades del modelo.
El sapo mira a -Y y su izquierda es +X; en manos y pies, la primera distancia es siempre "hacia afuera"."""
import bpy, math
import numpy as np
from mathutils import Vector, Matrix

QUIETO=dict(
    cad=(0,0,0), cad_r=(0,0,0),          # la cadera, que lleva todo el cuerpo: cuánto se corre y cuánto gira
    pecho=(0,0,0), cab=(0,0,0),          # la cabeza es respecto del mundo: en 0 mira al frente aunque el pecho gire
    aire=0, boca=0, papada=0,            # panza llena, mandíbula abierta, garganta inflada
    lengua=(0,0),                        # cuánto asoma y cuánto cuelga
    mano_L=(0,0,0,0), mano_R=(0,0,0,0),  # afuera, atrás, arriba y cuánto se inclina la palma hacia abajo
    agarra=0,                            # 1 = las dos manos agarran el tambor de los costados, esté donde esté
    pie_L=(0,0,0,0), pie_R=(0,0,0,0),    # igual que las manos; inclinado = punta hacia abajo
    tambor=(0,0,0,0),                    # costado, atrás, arriba y cuánto se inclina hacia adelante
    aplasta=0,                           # el cuerpo aplastado contra el piso (más de 0) o estirado (menos de 0)
    tam=0,                               # cuánto cede el tambor
    alza=0)                              # cuánto se levantan los papeles
AGARRE=(1.42,.45,1.35)                   # de dónde agarra el tambor, desde el centro de su base
ATRASA={'cab':1.2,'papada':1.5,'alza':2.,'lengua':2.}   # cuadros que tarda en seguir al cuerpo


def _paso_rebote(k): return 1-math.exp(-5*k)*math.cos(8*k)*(1-k)

def _curva(T,V,modos):
    """La curva que pasa por todas las claves sin frenar en cada una (eso es lo que hacía ver duro al sapo): solo se
    detiene donde el movimiento cambia de lado, y nunca se pasa de una clave. Devuelve cuánto vale en cualquier cuadro."""
    T=np.array(T,float); V=np.array(V,float); n=len(T); h=np.diff(T); d=np.diff(V)/h; m=np.zeros(n)
    for i in range(1,n-1):
        if d[i-1]*d[i]>0: m[i]=3*(h[i-1]+h[i])/((2*h[i]+h[i-1])/d[i-1]+(h[i]+2*h[i-1])/d[i])
    entra,sale=m.copy(),m.copy()          # la velocidad con que llega a cada clave y con que se va
    for i,mo in enumerate(modos[1:]):
        if mo=='a': entra[i+1]=2.6*d[i]; sale[i]=min(abs(sale[i]),abs(.6*d[i]))*np.sign(d[i])
        if mo=='f': sale[i]=2.6*d[i]
    def f(t):
        if t<=T[0]: return V[0]
        if t>=T[-1]: return V[-1]
        i=int(np.searchsorted(T,t,side='right'))-1; k=(t-T[i])/h[i]
        if modos[i+1]=='r': return V[i]+(V[i+1]-V[i])*_paso_rebote(k)
        return (2*k**3-3*k*k+1)*V[i]+(k**3-2*k*k+k)*h[i]*sale[i]+(3*k*k-2*k**3)*V[i+1]+(k**3-k*k)*h[i]*entra[i+1]
    return f

def claves(*K):
    """De (cuadro, modo, pose) a una función que da la pose de cualquier cuadro. Lo que una pose no nombra está quieto.
    Modos, para llegar a esa pose: s fluye, a llega con toda la velocidad (un golpe), f sale de golpe y frena, r se pasa y vuelve."""
    T=[c for c,_,_ in K]; M=[m for _,m,_ in K]; C={}
    for n,q in QUIETO.items():
        P=[np.atleast_1d(np.array(p.get(n,q),float)) for _,_,p in K]
        C[n]=[_curva(T,[p[i] for p in P],M) for i in range(len(P[0]))]
    def f(t):
        e={}
        for n in QUIETO:
            u=max(T[0],t-ATRASA.get(n,0)) if t<T[-1] else t
            v=np.array([c(u) for c in C[n]]); e[n]=v if np.ndim(QUIETO[n]) else v[0]
        return e
    return f

def _resorte(X,hz,freno):
    """cuánto se queda atrás algo blando que cuelga de X (una lista, un valor por cuadro)"""
    w=2*math.pi*hz/30; x=X[0]; v=0; sale=[]
    for a,b in zip([X[0]]+list(X),X):
        for k in range(8): q=a+(b-a)*(k+1)/8; v+=(-w*w*(x-q)-2*freno*w*v)/8; x+=v/8
        sale.append(x-b)
    return np.array(sale)

def carne(f,N):
    """Lo que no se anima a mano: la panza y la papada siguen de largo cuando el cuerpo frena y quedan temblando,
    los papeles se quedan atrás, y la muñeca va floja (los dedos se arrastran detrás de la mano)."""
    E=[f(t) for t in range(N+1)]; alto=[float(e['cad'][2]) for e in E]; cabeceo=[float(e['cab'][0]) for e in E]
    panza=_resorte(alto,3.4,.16); garganta=_resorte(cabeceo,4.2,.18); papeles=_resorte(alto,2.2,.20)
    fin=np.clip((N-np.arange(N+1))/7,0,1)
    def dedos(l):
        z=np.array([float(e['mano_'+l][2]) for e in E]); v=np.zeros(N+1); v[1:-1]=(z[2:]-z[:-2])/2
        return np.clip(np.convolve(v,[.25,.5,.25],'same')*1.1,-.55,.55)*fin
    D={l:dedos(l) for l in'LR'}
    def g(t):
        i=int(round(t)); e=dict(f(t)); k=fin[i]
        e['aplasta']=e['aplasta']+k*float(np.clip(-.13*panza[i],-.09,.09)); e['papada']=max(0,float(e['papada'])+k*float(np.clip(.45*garganta[i],-.12,.16)))
        e['alza']=e['alza']+k*float(np.clip(.9*papeles[i],-.35,.9))
        for l in'LR':
            m=np.array(e['mano_'+l],float); m[3]+=D[l][i] if m[2]>.12 else 0; e['mano_'+l]=m
        return e
    return g

def espejo(f):
    """el mismo movimiento con el otro lado del cuerpo"""
    def g(t):
        e=f(t); r=dict(e)
        for a,b in(('mano_L','mano_R'),('pie_L','pie_R')): r[a],r[b]=e[b],e[a]
        for n in('cad_r','pecho','cab'): r[n]=e[n]*[1,-1,-1]
        r['cad']=e['cad']*[-1,1,1]; r['tambor']=e['tambor']*[-1,1,1,1]; return r
    return g

def suma(f,g):
    def h(t):
        e=f(t)
        for n,v in g(t).items(): e[n]=e[n]+np.array(v,float)
        return e
    return h

def tamborazo(cuadro,fuerza):
    """el tambor cede y rebota; los papeles vuelan"""
    def f(t):
        d=t-cuadro
        if d<0: return {}
        return dict(tam=fuerza*.09*math.exp(-d/4)*math.cos(d*1.25),
                    alza=fuerza*1.15*(1-math.exp(-(d+.6)/1.1))*math.exp(-d/8)*math.cos(d*.42))
    return f

def temblor(desde,hasta,cuanto):
    """el esfuerzo de aguantar: crece hasta el final"""
    def f(t):
        if not desde<t<hasta: return {}
        a=cuanto*((t-desde)/(hasta-desde)); return dict(cad=(a*math.sin(t*2.6),0,a*.5*math.sin(t*3.3)),pecho=(0,a*.4*math.sin(t*2.6+1),0))
    return f


# ---------- las animaciones: (cuadros, función, en bucle) ----------
def _reposo():
    N=180; w=lambda t,n=1: 2*math.pi*n*t/N
    def f(t):
        aire=.5-.5*math.cos(w(t,2)); lado=math.sin(w(t)); croa=max(0,math.sin(w(t)-2.2))**6
        toca=max(0,math.sin(w(t)+.6))**10*abs(math.sin(w(t,9)))      # los dedos sobre el parche, distraído
        return {**QUIETO,'aire':.04*aire+.02*croa,'cad':(.07*lado,0,.03*aire-.02*abs(lado)),'cad_r':(0,.018*lado,.012*lado),
                'pecho':(-.02*aire,-.012*lado,.02*lado),'cab':(-.02*aire-.04*croa,.02*lado,.03*math.sin(w(t)-.7)),
                'papada':.03*(.5-.5*math.cos(w(t,6)))+.16*croa,'boca':.02*aire,'mano_R':(0,0,.13*toca,-.28*toca)}
    return N,f,True

def _golpe():
    """hunde el peso, la mano sale para afuera y sube en círculo por atrás de la cabeza, todo el cuerpo se tuerce con ella,
    y baja con el hombro, el pecho y la panza. La mano rebota, flota y vuelve a apoyar la palma: calla el tambor."""
    f=claves((0,'s',{}),
        (6,'s',dict(cad=(.16,-.10,-.26),cad_r=(.03,.03,-.05),pecho=(.12,.05,-.16),mano_L=(.05,-.05,.06,.10),cab=(.08,.02,-.04),aplasta=.05)),
        (13,'s',dict(cad=(.02,.04,-.04),cad_r=(-.02,-.01,.06),pecho=(-.06,-.05,.16),cab=(.04,.04,.03),mano_L=(1.75,.70,1.30,-.15),mano_R=(.1,.05,0,.05),aire=.06)),
        (20,'s',dict(cad=(-.24,.18,.24),cad_r=(-.06,-.06,.13),pecho=(-.25,-.16,.40),cab=(.02,.07,.10),mano_L=(2.05,2.15,3.55,-.95),mano_R=(.14,.05,0,.06),aire=.13,papada=.12,aplasta=-.05)),
        (26,'s',dict(cad=(-.32,.26,.34),cad_r=(-.09,-.08,.17),pecho=(-.33,-.20,.52),cab=(.05,.10,.13),mano_L=(1.55,2.70,4.30,-1.45),mano_R=(.16,.05,0,.06),aire=.17,papada=.20,aplasta=-.08)),
        (30,'a',dict(cad=(.18,-.30,-.32),cad_r=(.05,.06,-.12),pecho=(.27,.17,-.36),cab=(.08,.02,-.08),mano_L=(-.45,-.3,-.05,.18),mano_R=(.18,.05,0,.05),boca=.46,aire=-.08,aplasta=.04)),
        (33,'f',dict(cad=(.19,-.32,-.34),cad_r=(.05,.06,-.12),pecho=(.28,.18,-.37),cab=(.06,.02,-.08),mano_L=(-.32,-.2,.42,-.25),mano_R=(.2,.05,.30,-.15),boca=.42,aire=-.08,aplasta=.03)),
        (40,'s',dict(cad=(.05,-.12,-.10),cad_r=(.02,.02,-.04),pecho=(.12,.05,-.10),cab=(.04,.02,-.03),mano_L=(.30,.28,1.55,-.75),mano_R=(.16,.05,.02,0),boca=.10,aplasta=-.03)),
        (50,'s',dict(cad=(-.04,.03,.05),pecho=(-.04,0,.03),cab=(-.04,0,.02),mano_L=(.22,.14,.85,-.40),papada=.06)),
        (58,'s',dict(cad=(0,-.03,-.07),pecho=(.04,0,0),cab=(.07,0,0),mano_L=(0,0,.0,.04))),(66,'s',{}))
    return 66,suma(suma(f,temblor(21,27,.035)),tamborazo(30,1.35)),False

def _doble():
    """abre los brazos como un gong, los junta arriba, se estira hasta la punta y se tira encima con todo el peso"""
    dos=lambda *m: dict(mano_L=m,mano_R=m)
    f=claves((0,'s',{}),
        (8,'s',dict(cad=(0,-.14,-.40),pecho=(.24,0,0),cab=(.14,0,0),aire=-.06,aplasta=.07,**dos(.02,-.05,.05,.10))),
        (18,'s',dict(cad=(0,.08,.10),cad_r=(-.04,0,0),pecho=(-.12,0,0),cab=(-.02,0,0),aire=.10,papada=.08,**dos(2.15,1.00,1.55,-.15))),
        (28,'s',dict(cad=(0,.26,.50),cad_r=(-.11,0,0),pecho=(-.32,0,0),cab=(-.08,0,0),aire=.17,papada=.18,aplasta=-.07,**dos(2.00,2.40,3.95,-1.10))),
        (38,'s',dict(cad=(0,.34,.64),cad_r=(-.15,0,0),pecho=(-.41,0,0),cab=(-.14,0,0),aire=.22,papada=.28,boca=.05,aplasta=-.11,**dos(1.35,2.75,4.45,-1.55))),
        (42,'a',dict(cad=(0,-.38,-.42),cad_r=(.06,0,0),pecho=(.32,0,0),cab=(.08,0,0),boca=.72,aire=-.09,aplasta=.06,**dos(-.2,-.25,-.05,.18))),
        (45,'f',dict(cad=(0,-.40,-.44),cad_r=(.06,0,0),pecho=(.33,0,0),cab=(.05,0,0),boca=.68,aire=-.09,aplasta=.04,**dos(-.05,-.15,.50,-.30))),
        (54,'s',dict(cad=(0,-.14,-.12),pecho=(.14,0,0),cab=(.05,0,0),boca=.22,aplasta=-.05,**dos(1.10,.45,1.85,-.75))),
        (66,'s',dict(cad=(0,.05,.08),pecho=(-.05,0,0),cab=(-.06,0,0),boca=.05,papada=.08,**dos(.85,.30,1.00,-.40))),
        (77,'s',dict(cad=(0,-.03,-.10),pecho=(.05,0,0),cab=(.08,0,0),**dos(0,0,0,.04))),(86,'s',{}))
    return 86,suma(suma(f,temblor(26,39,.06)),tamborazo(42,1.8)),False

def _manotazo():
    """contra quien se le pegó: levanta la mano al costado del tambor, se ladea entero hacia ese lado y la baja abierta contra
    el piso, con todo el peso. La otra mano se apoya en el tambor. La mano queda clavada un instante y se despega pesada."""
    f=claves((0,'s',{}),
        (5,'s',dict(cad=(.10,-.06,-.18),cad_r=(.02,.03,-.03),pecho=(.08,.05,-.10),mano_L=(.25,.05,.30,.05),cab=(.06,-.02,.10),aplasta=.04)),
        (12,'s',dict(cad=(-.30,.16,.22),cad_r=(-.05,-.08,.10),pecho=(-.20,-.20,.34),cab=(.02,.04,.22),mano_L=(2.50,1.70,3.40,-.80),mano_R=(.10,.05,0,.06),aire=.13,papada=.14,aplasta=-.05)),
        (17,'s',dict(cad=(-.40,.22,.30),cad_r=(-.07,-.11,.13),pecho=(-.26,-.26,.42),cab=(.04,.06,.26),mano_L=(2.30,2.10,4.10,-1.25),mano_R=(.12,.05,0,.06),aire=.17,papada=.20,aplasta=-.08)),
        (21,'a',dict(cad=(.50,-.22,-.40),cad_r=(.05,.12,-.04),pecho=(.24,.26,-.04),cab=(.08,.06,.24),mano_L=(2.95,1.25,-1.72,.10),mano_R=(.10,.05,0,.05),boca=.55,aire=-.08,aplasta=.05)),
        (27,'f',dict(cad=(.50,-.22,-.38),cad_r=(.05,.12,-.04),pecho=(.24,.25,-.04),cab=(.06,.06,.22),mano_L=(2.90,1.22,-1.60,.06),mano_R=(.10,.05,0,.05),boca=.40,aire=-.06,aplasta=.04)),
        (36,'s',dict(cad=(.10,-.06,-.06),cad_r=(.01,.02,0),pecho=(.06,.05,0),cab=(.02,.01,.08),mano_L=(1.60,.50,.30,-.45),mano_R=(.05,0,0,.04),boca=.08,aplasta=-.03)),
        (44,'s',dict(cad=(-.03,0,.02),cab=(.03,0,0),mano_L=(.15,.05,.12,-.05),papada=.05)),(50,'s',{}))
    return 50,suma(f,temblor(12,18,.03)),False

# El salto se hace con el tambor: lo abraza, lo sube sobre la cabeza y cae clavándolo en el piso.
AGACHADO=dict(cad=(0,-.05,-.66),cad_r=(.10,0,0),pecho=(.32,0,0),cab=(-.18,0,0),agarra=1,tambor=(0,.35,.05,-.06),aire=.06,papada=.12,aplasta=.10)
HUNDIDO={**AGACHADO,'cad':(0,.04,-.82),'pecho':(.38,0,0),'cab':(-.26,0,0),'papada':.22,'aplasta':.17}
CLAVADO=dict(cad=(0,-.12,-.50),cad_r=(.05,0,0),pecho=(.32,0,0),cab=(.02,0,0),agarra=1,tambor=(0,.2,0,0),boca=.62,aire=.10,aplasta=.10,
    pie_L=(.45,.1,0,0),pie_R=(.45,.1,0,0))
def _salto_carga():
    f=claves((0,'s',{}),(5,'s',dict(cad=(0,.10,.26),cad_r=(-.05,0,0),pecho=(-.14,0,0),cab=(-.10,0,0),mano_L=(.8,.4,1.1,-.3),mano_R=(.8,.4,1.1,-.3),aire=.10,aplasta=-.06)),
        (12,'s',AGACHADO),(16,'s',{**AGACHADO,'cad':(.10,0,-.66),'cad_r':(.10,.03,.03)}),(19,'s',{**AGACHADO,'cad':(-.08,.02,-.74),'cad_r':(.10,-.03,-.02),'aplasta':.14}),(23,'s',HUNDIDO))
    return 23,suma(f,temblor(12,23,.05)),False
def _salto_vuelo():
    """las patas empujan hasta el final y quedan colgando; arriba se hace una bola con el tambor en alto; y se tira de cabeza"""
    estira=dict(pie_L=(-.9,2.2,-1.35,1.35),pie_R=(-.9,2.2,-1.35,1.35))
    cuelga=dict(pie_L=(-.5,1.5,-.75,1.05),pie_R=(-.5,1.5,-.75,1.05))
    junta=dict(pie_L=(.35,-.45,.95,-.35),pie_R=(.35,-.45,.95,-.35))
    f=claves((0,'s',HUNDIDO),
        (4,'f',dict(cad=(0,-.35,.62),cad_r=(.26,0,0),pecho=(.02,0,0),cab=(-.28,0,0),agarra=1,tambor=(0,.9,1.0,-.15),alza=-.35,aplasta=-.17,**estira)),
        (11,'s',dict(cad=(0,-.22,.60),cad_r=(.08,0,0),pecho=(-.12,0,0),cab=(-.14,0,0),agarra=1,tambor=(0,.05,3.7,-.35),alza=-.1,aplasta=-.10,**cuelga)),
        (20,'s',dict(cad=(0,.10,.45),cad_r=(-.20,0,0),pecho=(-.30,0,0),cab=(.16,0,0),agarra=1,tambor=(0,2.3,5.6,-.3),aire=.12,papada=.18,alza=.3,aplasta=.05,**junta)),
        (31,'s',dict(cad=(0,.24,.55),cad_r=(-.30,0,0),pecho=(-.38,0,0),cab=(.26,0,0),agarra=1,tambor=(0,2.8,5.8,-.55),aire=.16,papada=.24,boca=.15,alza=.9,aplasta=-.05,**junta)),
        (35,'s',dict(cad=(0,-.1,.40),cad_r=(.02,0,0),pecho=(.10,0,0),cab=(.20,0,0),agarra=1,tambor=(0,.3,3.6,.12),boca=.6,alza=1.2,aplasta=-.12,pie_L=(.35,.1,.1,-.1),pie_R=(.35,.1,.1,-.1))),
        (39,'a',{**CLAVADO,'aplasta':-.02}))
    return 39,f,False
def _salto_cae():
    """se aplasta entero, rebota, queda temblando y recién ahí se acomoda, una pata por vez"""
    f=claves((0,'s',{**CLAVADO,'aplasta':-.02}),(3,'f',{**CLAVADO,'cad':(0,-.12,-.66),'pecho':(.33,0,0),'cab':(-.04,0,0),'aire':.28,'boca':.50,'aplasta':.11}),
        (10,'s',{**CLAVADO,'cad':(0,-.12,-.24),'pecho':(.34,0,0),'cab':(-.02,0,0),'aire':-.04,'boca':.14,'aplasta':-.07}),
        (17,'s',{**CLAVADO,'cad':(0,-.12,-.52),'pecho':(.36,0,0),'cab':(.08,0,0),'aire':.06,'boca':.10,'aplasta':.07}),
        (24,'s',{**CLAVADO,'cad':(-.16,-.06,-.34),'cad_r':(.05,-.03,0),'pecho':(.26,0,0),'cab':(.0,0,0),'boca':.05}),
        (31,'s',dict(cad=(-.22,0,-.06),cad_r=(0,-.05,0),pecho=(.08,0,.04),cab=(-.04,.03,0),mano_L=(.5,.25,.75,-.35),mano_R=(.25,.1,.30,-.15),pie_L=(.15,.05,.34,-.1),pie_R=(.45,.1,0,0))),
        (38,'s',dict(cad=(.16,0,-.04),cad_r=(0,.04,0),pecho=(.02,0,-.02),mano_L=(0,0,.0,.05),mano_R=(.1,.05,.2,-.1),pie_R=(.15,.05,.30,-.1))),(44,'s',{}))
    return 44,suma(f,tamborazo(0,2.0)),False

# La lengua: toma aire con la garganta, tira la cabeza atrás y la lanza con todo el cuerpo.
LANZADA=dict(cad=(0,-.46,-.10),cad_r=(.13,0,0),pecho=(.32,0,0),cab=(-.02,0,0),boca=.92,papada=.05,mano_L=(.35,.15,0,.05),mano_R=(.35,.15,0,.05),aire=-.08,aplasta=-.05)
def _lengua():
    """la mide con la cabeza de costado, se echa atrás inflando la garganta y se dispara de golpe"""
    f=claves((0,'s',{}),(6,'s',dict(cad=(.05,-.16,-.22),pecho=(.14,0,0),cab=(.16,.16,.05),papada=.06,aplasta=.04)),
        (14,'s',dict(cad=(0,.40,.02),cad_r=(-.14,0,0),pecho=(-.24,0,0),cab=(-.16,.03,0),papada=.50,aire=.18,boca=0,aplasta=.06,mano_L=(.30,.12,0,.05),mano_R=(.30,.12,0,.05))),
        (18,'s',dict(cad=(0,.50,-.04),cad_r=(-.17,0,0),pecho=(-.28,0,0),cab=(-.22,0,0),papada=.58,aire=.20,boca=.08,aplasta=.10,mano_L=(.35,.15,0,.05),mano_R=(.35,.15,0,.05))),
        (21,'a',{**LANZADA,'cad':(0,-.62,-.12),'cab':(.04,0,0),'boca':1.0,'aplasta':-.12}),(26,'f',LANZADA))
    return 26,suma(f,temblor(11,19,.04)),False
def _lengua_tira():
    N=20
    def f(t):
        s=math.sin(2*math.pi*t/N); e={**QUIETO,**LANZADA}; e.update(cad=(.05*s,-.34+.10*s,-.12),pecho=(.24+.07*s,0,.03*s),cab=(-.02-.05*s,.05*s,0),boca=.80); return e
    return N,f,True
def _lengua_fin():
    """la boca se cierra de un latigazo, la garganta traga dos veces y se relame"""
    f=claves((0,'s',LANZADA),(4,'a',dict(cad=(0,.30,.08),cad_r=(-.10,0,0),pecho=(-.18,0,0),cab=(-.22,0,0),boca=-.02,papada=.36,aplasta=-.05)),
        (9,'s',dict(cad=(0,.02,-.14),pecho=(.08,0,0),cab=(.16,0,0),papada=.10,aplasta=.05)),(13,'s',dict(cad=(0,.05,-.02),cab=(-.06,0,0),papada=.30)),
        (18,'s',dict(cab=(-.10,.05,.06),papada=.04,lengua=(.42,.1),boca=.16)),(22,'s',dict(cab=(-.02,-.03,-.04),lengua=(.15,.05),boca=.05)),(26,'s',{}))
    return 26,f,False
def _postura_rota():
    f=claves((0,'s',LANZADA),(4,'f',dict(cad=(-.25,.50,.10),cad_r=(-.22,.10,.1),pecho=(-.36,.12,.2),cab=(-.45,.25,.35),boca=.6,lengua=(.7,-.1),mano_L=(.8,.5,1.7,-.7),mano_R=(.6,.4,1.2,-.5),alza=.6)),
        (12,'s',dict(cad=(.2,.1,-.25),pecho=(.12,-.12,-.1),cab=(.25,-.25,-.2),boca=.35,lengua=(.95,.25),mano_L=(.5,.2,.2,0),mano_R=(.5,.2,.1,0))),(18,'s',_mareado()[1](0)))
    return 18,f,False
def _mareado():
    N=48
    def f(t):
        w=2*math.pi*t/N; s,c=math.sin(w),math.cos(w)
        return {**QUIETO,'cad':np.array((.20*s,.05*c,-.28)),'cad_r':np.array((.03*c,.05*s,0)),'pecho':np.array((.14+.09*c,.09*s,.06*s)),'cab':np.array((.24+.22*math.cos(w-.7),.26*math.sin(w-.7),.12*s)),
                'boca':.34+.05*c,'lengua':np.array((.95,.22+.12*math.sin(w-1.2))),'papada':.05,'mano_L':np.array((.35,.1,0,.1)),'mano_R':np.array((.35,.1,0,.1)),'alza':.12*s}
    return N,f,True

def _traga():
    f=claves((0,'s',LANZADA),(5,'f',dict(cad=(0,.05,-.10),pecho=(-.10,0,0),cab=(-.34,0,0),boca=.95,mano_L=(.2,.4,1.2,-.5),mano_R=(.2,.4,1.2,-.5))),
        (10,'a',dict(cad=(0,.2,.1),pecho=(-.22,0,0),cab=(-.48,0,0),boca=.98,mano_L=(.0,.5,1.6,-.6),mano_R=(.0,.5,1.6,-.6))),
        (14,'a',dict(cad=(0,-.1,-.25),pecho=(.16,0,0),cab=(.16,0,0),boca=-.02,papada=.42,mano_L=(-.2,.4,.9,-.3),mano_R=(-.2,.4,.9,-.3))),
        (26,'s',dict(cad=(0,.05,.1),pecho=(-.10,0,0),cab=(-.18,0,0),papada=.10,aire=.35)),(36,'r',dict(aire=.22)))
    return 36,f,False
def _escupe():
    f=claves((0,'s',dict(cad=(0,.3,.1),pecho=(-.3,0,0),cab=(-.2,0,0),boca=.3,papada=.45,aire=.3)),
        (3,'a',dict(cad=(0,-.5,-.3),cad_r=(.08,0,0),pecho=(.36,0,0),cab=(.14,0,0),boca=1.0,lengua=(.9,.1),mano_L=(.4,.1,0,.1),mano_R=(.4,.1,0,.1),aire=-.15,alza=.8)),
        (11,'f',dict(cad=(0,-.5,-.45),cad_r=(.08,0,0),pecho=(.38,0,0),cab=(.36,0,0),boca=.85,lengua=(.95,.25),mano_L=(.4,.1,0,.1),mano_R=(.4,.1,0,.1),aire=-.12)),
        (18,'s',dict(cad=(0,-.25,-.2),pecho=(.25,0,0),cab=(.10,0,0),boca=.55,lengua=(.95,.25),aire=.1)),(28,'s',_mareado()[1](0)))
    return 28,f,False

# Inflarse: traga aire a bocanadas, queda redondo con los brazos corridos, y después lo larga todo.
INFLADO=dict(cad=(0,.10,.22),cad_r=(-.05,0,0),pecho=(-.18,0,0),cab=(-.10,0,0),aire=.50,papada=.42,mano_L=(1.35,.75,1.0,-.35),mano_R=(1.35,.75,1.0,-.35),alza=.45)
def _inflar():
    f=claves((0,'s',{}),(5,'f',dict(cad=(0,-.05,-.30),pecho=(.18,0,0),cab=(-.06,0,0),boca=.55,aire=-.14,aplasta=.08,mano_L=(.2,.1,.2,0),mano_R=(.2,.1,.2,0))),
        (9,'s',dict(cad=(0,.05,.05),pecho=(-.10,0,0),cab=(-.16,0,0),aire=.20,papada=.25,mano_L=(.7,.4,.6,-.2),mano_R=(.7,.4,.6,-.2))),
        (12,'s',dict(cad=(0,.04,-.02),pecho=(-.06,0,0),cab=(-.06,0,0),boca=.25,aire=.18,papada=.15,mano_L=(.8,.45,.6,-.2),mano_R=(.8,.45,.6,-.2))),(17,'s',INFLADO))
    return 17,f,False
def _inflado():
    N=36
    def f(t):
        w=2*math.pi*t/N; s=math.sin(w); e={**QUIETO,**INFLADO}
        e.update(cad=(.07*s,.10,.22+.03*math.sin(2*w)),cad_r=(-.05,.035*s,0),aire=.50+.03*math.sin(2*w),papada=.42+.04*math.sin(3*w),
            mano_L=(1.35,.75,1.0+.12*s,-.35),mano_R=(1.35,.75,1.0-.12*s,-.35)); return e
    return N,f,True
def _desinflar():
    f=claves((0,'s',INFLADO),(4,'f',{**INFLADO,'cab':(.05,0,0),'boca':.45,'papada':.25}),
        (14,'s',dict(cad=(0,-.2,-.30),cad_r=(.05,0,0),pecho=(.30,0,0),cab=(.18,0,0),aire=-.05,boca=.38,mano_L=(.4,.1,0,.1),mano_R=(.4,.1,0,.1),alza=.9)),
        (24,'s',dict(cad=(0,-.2,-.42),pecho=(.36,0,0),cab=(.34,0,0),aire=-.12,boca=.15,mano_L=(.3,.1,0,.1),mano_R=(.3,.1,0,.1))),
        (32,'s',dict(cad=(0,-.05,-.1),pecho=(.12,0,0),cab=(.05,0,0),aire=.10,boca=.12)),(42,'s',{}))
    return 42,suma(f,lambda t:dict(cad=(.05*math.sin(t*2.4),0,0),papada=.05*math.sin(t*3.)) if 4<t<15 else {}),False

def _girar():
    """dos pasos pesados: agarra el tambor de los costados, lo levanta con cada paso y lo apoya junto con la pata. Las patas
    van quietas: las mueve el juego (modelo_sapo.gd), que sabe cuánto gira. Primero la izquierda; cada paso, 13 cuadros"""
    N=26
    def f(t):
        w=2*math.pi*t/N; s=math.sin(w); sube=s*s; cae=max(0,math.cos(2*w))**3
        return {**QUIETO,'cad':(-.26*s,-.05*sube,.10*sube-.12*cae),'cad_r':(.02*cae,.07*s,0),'pecho':(.07+.05*cae-.03*sube,-.04*s,0),'cab':(.02+.04*cae,-.02*s,0),
                'agarra':1,'tambor':(0,.10*sube,.30*sube,-.05*sube),'aplasta':.05*cae-.03*sube,'papada':.06*cae,'aire':.04*sube,'alza':.22*sube}
    return N,f,True

def _furia():
    alto=(1.7,1.5,3.0,-.9)
    f=claves((0,'s',{}),(7,'s',dict(cad=(0,0,-.55),pecho=(.38,0,0),cab=(.34,0,0),mano_L=(.1,.4,0,.1),mano_R=(.1,.4,0,.1),papada=.12)),
        (13,'f',dict(cad=(0,.1,.62),cad_r=(-.12,0,0),pecho=(-.36,0,0),cab=(-.30,0,0),boca=.95,papada=.12,mano_L=alto,mano_R=alto,aire=.25,alza=1.0)),
        (30,'s',dict(cad=(0,.1,.66),cad_r=(-.12,0,0),pecho=(-.38,0,0),cab=(-.26,0,0),boca=.90,papada=.16,mano_L=alto,mano_R=alto,aire=.20,alza=.7)),
        (35,'a',dict(cad=(0,-.2,-.40),pecho=(.30,0,0),cab=(.06,0,0),boca=.2,mano_L=(.5,.2,0,.1),mano_R=(.5,.2,0,.1),alza=.9)),(48,'s',{}))
    return 48,suma(f,lambda t:dict(cab=(0,.10*math.sin(t*1.5),.14*math.sin(t*1.5)),boca=.05*math.sin(t*2.8)) if 13<t<30 else {}),False

JUNTAS=(-.95,.55,1.15,-1.15)   # las palmas juntas delante del pecho
def _reverencia():
    baja=dict(cad=(0,-.05,-.42),pecho=(.32,0,0),cab=(.62,0,0),mano_L=(-.95,-.1,.72,-.8),mano_R=(-.95,-.1,.72,-.8))
    f=claves((0,'s',{}),(12,'s',dict(cad=(0,.05,.08),pecho=(-.08,0,0),cab=(-.02,0,0),mano_L=JUNTAS,mano_R=JUNTAS,aire=.08)),(16,'s',dict(cad=(0,.05,.08),pecho=(-.08,0,0),mano_L=JUNTAS,mano_R=JUNTAS,aire=.08)),
        (30,'s',baja),(40,'s',baja),(52,'s',dict(cad=(0,.02,.03),pecho=(-.03,0,0),mano_L=JUNTAS,mano_R=JUNTAS)),(60,'s',{}))
    return 60,f,False

def _saludo():
    """la presentación, larga y solemne: se yergue y la mira, junta las palmas, se inclina hondo y se queda abajo,
    vuelve sin apuro y apoya las dos manos en el tambor, que suena una vez (a los 6 s: Sapo.SALUDO_TAMBOR)"""
    alto=dict(cad=(0,.05,.12),pecho=(-.10,0,0),cab=(-.04,0,0),aire=.12)
    juntas=dict(alto,mano_L=JUNTAS,mano_R=JUNTAS)
    hondo=dict(cad=(0,-.06,-.46),pecho=(.36,0,0),cab=(.68,0,0),mano_L=(-.95,-.12,.68,-.8),mano_R=(-.95,-.12,.68,-.8),aire=-.08)
    f=claves((0,'s',{}),(18,'s',alto),(42,'s',juntas),(60,'s',dict(juntas,aire=.16)),
        (90,'s',hondo),(122,'s',dict(hondo,cad=(0,-.06,-.48),aire=-.14)),
        (150,'s',juntas),(164,'s',dict(juntas,aire=.16,mano_L=(-.6,.2,1.3,-.5),mano_R=(-.6,.2,1.3,-.5))),
        (180,'a',dict(cad=(0,-.03,-.10),pecho=(.06,0,0),cab=(.02,0,0))),(192,'s',dict(cad=(0,0,.02),pecho=(-.02,0,0))),(204,'s',{}))
    return 204,suma(f,tamborazo(180,.7)),False

def _vencido():
    """tambalea, se le caen los brazos y se sienta; junta las manos sobre el tambor y baja la cabeza"""
    fin=dict(cad=(0,-.10,-.80),cad_r=(.08,0,0),pecho=(.40,0,0),cab=(.62,0,0),mano_L=(-.55,.1,.02,.1),mano_R=(-.55,.1,.02,.1),aire=-.12,pie_L=(.35,-.1,0,0),pie_R=(.35,-.1,0,0))
    f=claves((0,'s',{}),(6,'f',dict(cad=(-.2,.35,.1),cad_r=(-.16,.05,0),pecho=(-.30,.1,.1),cab=(-.40,.15,.1),boca=.65,mano_L=(.9,.7,1.9,-.6),mano_R=(.7,.6,1.4,-.5),alza=.7)),
        (20,'s',dict(cad=(.42,0,-.15),cad_r=(0,.10,0),pecho=(.10,.12,-.1),cab=(.20,.2,-.1),boca=.4,mano_L=(.6,.4,.3,.1),mano_R=(.5,.4,.8,-.2),pie_R=(.1,0,.3,0))),
        (34,'s',dict(cad=(-.35,0,-.25),cad_r=(0,-.09,0),pecho=(.16,-.10,.1),cab=(.26,-.16,.1),boca=.3,mano_L=(.5,.4,.6,-.1),mano_R=(.4,.4,.2,.1),pie_L=(.35,-.1,.15,0),pie_R=(.35,-.1,0,0))),
        (46,'a',{**fin,'cad':(0,-.05,-.92),'pecho':(.30,0,0),'cab':(.30,0,0),'boca':.25,'aire':.2,'mano_L':(.5,.3,.2,.1),'mano_R':(.5,.3,.2,.1),'alza':.5}),
        (54,'s',{**fin,'cad':(0,-.05,-.72),'pecho':(.26,0,0),'cab':(.24,0,0),'boca':.1,'mano_L':(.2,.4,.6,-.2),'mano_R':(.2,.4,.6,-.2)}),
        (72,'s',{**fin,'aire':.06,'pecho':(.32,0,0),'cab':(.36,0,0)}),(96,'s',fin))
    return 96,f,False

ANIMACIONES={'reposo':_reposo,'golpe_tambor':_golpe,'golpe_doble':_doble,
    'golpe_tambor_R':lambda:(66,espejo(_golpe()[1]),False),
    'manotazo':_manotazo,'manotazo_R':lambda:(50,espejo(_manotazo()[1]),False),
    'salto_carga':_salto_carga,'salto_vuelo':_salto_vuelo,'salto_cae':_salto_cae,
    'lengua':_lengua,'lengua_tira':_lengua_tira,'lengua_fin':_lengua_fin,'postura_rota':_postura_rota,'mareado':_mareado,
    'traga':_traga,'escupe':_escupe,'inflar':_inflar,'inflado':_inflado,'desinflar':_desinflar,
    'girar':_girar,'furia':_furia,'reverencia':_reverencia,'saludo':_saludo,'vencido':_vencido}


# ---------- de la pose a los huesos ----------
def giro(M,rx=0,ry=0,rz=0,mov=(0,0,0)):
    """gira en ejes del mundo alrededor del nacimiento del hueso"""
    c=M.translation.copy(); return Matrix.Translation(c+Vector(mov))@Matrix.Rotation(rz,4,'Z')@Matrix.Rotation(ry,4,'Y')@Matrix.Rotation(rx,4,'X')@Matrix.Translation(-c)@M
def apuntar(M,cab,dirr):
    y=(M.to_3x3()@Vector((0,1,0))).normalized(); R=y.rotation_difference(Vector(dirr).normalized()).to_matrix()@M.to_3x3(); N=R.to_4x4(); N.translation=cab; return N

class Esqueleto:
    def __init__(s,arm):
        s.arm=arm; B=arm.data.bones; s.RE={b.name:b.matrix_local.copy() for b in B}; s.PA={b.name:(b.parent.name if b.parent else None) for b in B}
        s.ORD=[b.name for b in B]; s.LAR={b.name:b.length for b in B}; s.cuelgan=[n for n in s.ORD if n.startswith(('papel','borla'))]

    def dos_huesos(s,P,a,b,desde,meta,polo):
        la,lb=s.LAR[a],s.LAR[b]; d=Vector(meta)-desde; L=max(min(d.length,(la+lb)*.995),abs(la-lb)*1.05); u=d.normalized(); c=(la*la+L*L-lb*lb)/(2*la*L); h=la*math.sqrt(max(0,1-c*c))
        pl=Vector(polo)-Vector(polo).dot(u)*u; codo=desde+u*la*c+pl.normalized()*h
        P[a]=apuntar(P[a],desde,codo-desde); P[b]=apuntar(P[b],codo,desde+u*L-codo); return desde+u*L

    def pose(s,e,t,T):
        """la matriz de cada hueso; el viento de los papeles da la vuelta justa en T cuadros"""
        RE,PA,P=s.RE,s.PA,{}
        def hijo(n): P[n]=P[PA[n]]@RE[PA[n]].inverted()@RE[n]; return P[n]
        cr,pe,ca=[np.array(e[n],float) for n in('cad_r','pecho','cab')]; aire,papada,tam=float(e['aire']),float(e['papada']),float(e['tam'])
        P['raiz']=RE['raiz'].copy()
        ap=float(e['aplasta'])
        P['cadera']=giro(hijo('cadera'),*cr,mov=e['cad'])@Matrix.Diagonal((1+aire*.3+ap*.7,1-ap,1+aire*.3+ap*.7,1))
        P['pecho']=giro(hijo('pecho'),*pe)
        P['cabeza']=giro(hijo('cabeza'),*(ca-pe-cr))
        P['mandibula']=giro(hijo('mandibula'),rx=float(e['boca']))@Matrix.Diagonal((1+papada,1+papada*.5,1+papada,1))
        asoma,cuelga=e['lengua']; asoma=float(asoma); P['lengua']=giro(hijo('lengua'),rx=float(cuelga),mov=(0,-.35*asoma,.30*asoma))@Matrix.Diagonal((1,1+asoma,1,1))   # sube para pasar por encima del labio
        x,y,z,inc=[float(v) for v in e['tambor']]; P['tambor']=giro(hijo('tambor'),rx=inc,mov=(x,y,z)); suelto=P['tambor']@RE['tambor'].inverted()
        P['tambor']=P['tambor']@Matrix.Diagonal((1+tam*.4,1-tam,1+tam*.4,1))
        for l,k in(('L',1),('R',-1)):
            hijo('ojo_'+l)
            dx,dy,dz,inc=[float(v) for v in e['mano_'+l]]; m=Vector(RE['mano_'+l].translation)+Vector((dx*k,dy,dz-tam*1.6*(dz<.05)))
            g=float(e['agarra']); m=m.lerp(suelto@(RE['tambor'].translation+Vector((AGARRE[0]*k,AGARRE[1],AGARRE[2]))),g)
            for n in('brazo_','antebrazo_'): hijo(n+l)
            f=s.dos_huesos(P,'brazo_'+l,'antebrazo_'+l,P['brazo_'+l].translation.copy(),m,(k*.9,.25,-.35))
            # agarrando, la palma mira al tambor
            P['mano_'+l]=RE['mano_'+l].copy(); P['mano_'+l].translation=f; P['mano_'+l]=giro(P['mano_'+l],rx=inc*(1-g)+float(e['tambor'][3])*g,ry=k*1.1*g)
            dx,dy,dz,inc=[float(v) for v in e['pie_'+l]]; P['pie_'+l]=giro(RE['pie_'+l].copy(),rx=inc,mov=(dx*k,dy,dz))
            hijo('muslo_'+l); hijo('pantorrilla_'+l); r=RE['pantorrilla_'+l].translation-(RE['muslo_'+l].translation+RE['pie_'+l].translation)/2
            alcanza=s.dos_huesos(P,'muslo_'+l,'pantorrilla_'+l,P['muslo_'+l].translation.copy(),P['pie_'+l].translation,r); P['pie_'+l].translation=alcanza
        w=2*math.pi*t/T
        for i,n in enumerate(s.cuelgan):
            c=RE[n].translation; o=(c-Vector((0,-3.95 if PA[n]=='tambor' else .35,c.z))).normalized()
            a=.05*math.sin(w+i*1.7)+.025*math.sin(2*w+i)+float(e['alza'])*(1 if i<8 else .5)*(.85+.15*math.sin(i*2.3))
            M=hijo(n); q=M.translation.copy(); P[n]=Matrix.Translation(q)@Matrix.Rotation(-a,4,Vector((0,0,1)).cross(o))@Matrix.Translation(-q)@M
        return P


def animar(arm,S):
    """Pone todas las animaciones en el esqueleto; si ya estaban, las reemplaza."""
    E=Esqueleto(arm); arm.animation_data_create(); d=arm.animation_data; d.action=None
    for tr in list(d.nla_tracks): d.nla_tracks.remove(tr)
    for ac in list(bpy.data.actions): bpy.data.actions.remove(ac)
    for pb in arm.pose.bones: pb.rotation_mode='QUATERNION'
    for nom,hacer in ANIMACIONES.items():
        n,f,bucle=hacer(); f=f if bucle else carne(f,n); ac=bpy.data.actions.new(nom); ac.use_fake_user=True; d.action=ac; ant={}
        for t in range(n+1):
            P=E.pose(f(t),t,n)
            for b in E.ORD:
                pa=E.PA[b]; r=E.RE[pa].inverted()@E.RE[b] if pa else E.RE[b]; B=r.inverted()@((P[pa].inverted()@P[b]) if pa else P[b]); l,q,s=B.decompose()
                if b in ant and ant[b].dot(q)<0: q=-q
                ant[b]=q; pb=arm.pose.bones[b]; pb.location,pb.rotation_quaternion,pb.scale=l,q,s
                for c in('location','rotation_quaternion','scale'): pb.keyframe_insert(c,frame=t,group=b)
        tr=d.nla_tracks.new(); tr.name=nom; tr.strips.new(nom,0,ac); tr.mute=True
    d.action=bpy.data.actions['reposo']; S.frame_set(0); S.frame_end=ANIMACIONES['reposo']()[0]

def exportar(sal):
    """Guarda sapo.blend y sapo.glb en la carpeta."""
    bpy.context.preferences.filepaths.save_version=0
    bpy.ops.wm.save_as_mainfile(filepath=sal+'/sapo.blend',compress=True)
    bpy.ops.export_scene.gltf(filepath=sal+'/sapo.glb',export_format='GLB',export_animation_mode='ACTIONS',export_force_sampling=True,export_image_format='JPEG',export_jpeg_quality=92,export_optimize_animation_size=True,export_def_bones=False,export_yup=True)
