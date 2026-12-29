"""El terrario de Kuroyama por dentro: el ring sobre una rodaja de tronco, el techito de palitos de helado, troncos parados,
ramas, hongos repisa, frutas en gelatina y lo que le puso el chico que lo cuida.
Uso: python ring.py juego/terrarios/kuroyama [pieza ...]   (sin piezas, las hace todas)
Mismas herramientas y ejes (Godot, Y arriba) que ../escorpion/modelos.py. Donde va cada pieza: arena_kuroyama.tscn.

La arcilla del ring esta en y = 0, y el piso de la pecera en y = PISO. Todo lo que se trepa tiene los costados a plomo, el
lomo chato y el choque de una sola pieza. RING y TRONCO son los mismos numeros que en arena_kuroyama.gd y piso_ring.gdshader."""
import os, sys
SALIDA, PIEZAS = sys.argv[1], sys.argv[2:]
sys.argv[1:] = [SALIDA, SALIDA]
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'escorpion'))
from adornos import *
from adornos import lerp, bola, torno
MX, MZ, PISO, TECHO = 36., 28., -4., 21.5           # medio ancho, medio fondo, piso y techo de la pecera
RING, TRONCO = 15., 18.5                              # hasta el borde de paja, y hasta el filo del tronco
def guardar(m, n, *a, **k): m.guardar(SALIDA+'/'+n, *a, **k)
def cuadro(m, x0, x1, y0, y1, z, mat, uv=(0, 1, 0, 1)):
    a, b, c, d = uv; m.sumar([(x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)], [(0, 1, 2, 3)], mat, [(a, d), (b, d), (b, c), (a, c)])
def prisma(c, r, y0, y1, n=12, giro=0.): return np.array([(c[0]+r*cos(a), y, c[1]+r*sin(a)) for a in giro+np.arange(n)*2*pi/n for y in (y0, y1)])


# ---- el ring
def corteza_parada(m, c, r, y0, y1, sem, lados=28, mat='sumo_corteza', surcos=.05, corte=True, uv=11.):
    """un tronco parado: la corteza con surcos a lo largo y el corte arriba"""
    g = ruidos(max(r*.5, .8), sem); alto = y1-y0; n = max(3, int(alto/2.2)+2); ys = np.r_[np.linspace(y0, y1-.12, n), y1]
    def R(i, a): return r*(1+surcos*(sin(a*9+sem)*.35+1.5*g(cos(a)*r, ys[i]*.25, sin(a)*r)))*(.985 if i == n else 1)
    m.tubo([(c[0], y, c[1]) for y in ys], R, mat, lados, (None, 'sumo_corte' if corte else None), (1/uv, max(1, round(r*2*pi/9))))
    return prisma(c, r*1.0, y0-.3, y1, 12 if r < 6 else 24)
def tronco():
    """la rodaja donde pelean. La tapa la pinta piso_ring.gdshader (material sumo_ring)"""
    m = Malla(); g = ruidos(5., 3); n = 96; A = np.arange(n)*2*pi/n
    # el choque es un cilindro de 24 lados: lo que se ve no se aparta mas de un palmo
    r = lambda a, y: TRONCO*(1+.007*sin(a*9)+.010*g(cos(a)*TRONCO, y*.4, sin(a)*TRONCO)+.004*sin(a*23+1))
    ys = [(PISO-.1, 1.02), (PISO+.8, 1.006), (-2.2, 1.), (-.7, 1.), (-.12, .998), (0, .990)]
    m.tubo([(0, y, 0) for y, _ in ys], lambda i, a: r(a, ys[i][0])*ys[i][1], 'sumo_corteza', n, None, (1/9, 9))
    B = [(r(a, 0)*.990*cos(a), 0, r(a, 0)*.990*sin(a)) for a in A]; m.sumar(B+[(0, 0, 0)], [(j, n, (j+1) % n) for j in range(n)], 'sumo_ring')
    guardar(m, 'tronco', [prisma((0, 0), TRONCO, PISO-.3, 0, 24)])
def paja():
    """el borde: veinte fardos medio enterrados, y los cuatro del medio corridos para afuera. Sin choque: se pisa"""
    m = Malla(); n = 20
    for k in range(n):
        a = (k+.5)*2*pi/n; w = 2*pi/n*.478; corre = .62 if k % 5 == 2 else 0; rr = RING+.55+corre
        C = [(rr*cos(a+t), .04, rr*sin(a+t)) for t in np.linspace(-w, w, 9)]
        m.tubo(C, lambda i, q: .50*(1-.30*(abs(i-4)/4)**4)*(1+.03*sin(q*7+i)), 'sumo_paja', 9, ('sumo_paja_punta', 'sumo_paja_punta'), (.10, .5))
        for i in (1, 3, 5, 7):
            t = np.linspace(-w, w, 9)[i]; e = np.array([cos(a+t), 0, sin(a+t)]); m.tubo([e*rr+np.array([0, .04, 0])+(e*cos(b)+np.array([0, 1., 0])*sin(b))*.53 for b in np.linspace(-.3, pi+.3, 7)], lambda i, q: .065, 'sumo_soga', 4)
    guardar(m, 'paja')
def saleros():
    """atras, fuera del ring: la sal en una tapita, y el agua de la fuerza en otra, con su palito"""
    m = Malla(); C = []
    for a, que in ((-2.02, 'sal'), (-1.12, 'agua')):
        x, z = 17.0*cos(a), 17.0*sin(a); tapita(m, (x, 0, z), 1.15, .62); C.append(prisma((x, z), 1.2, 0, .62, 8))
        if que == 'sal': bola(m, (x, .55, z), (.95, .62, .95), 'sumo_sal', 11, 4)
        else: torno_en(m, (x, 0, z), [(.98, .46), (.02, .46)], 'agua', 14); palito(m, (x-.9, .75, z+.2), (x+1.7, .98, z-.5), .17)
    guardar(m, 'saleros', C)
def torno_en(m, c, perf, mat, n=8):
    t = Malla(); torno(t, perf, mat, n); m.sumar(t.V[0]+np.array(c, float), t.F, mat)
def tapita(m, c, r, h, mat='sumo_chapa'):
    """una tapita de gaseosa dada vuelta, con su borde ondulado"""
    n = 42; A = np.arange(n)*2*pi/n; o = lambda a: 1+.055*(1 if int(round(a/(2*pi/n))) % 2 else -1); V = []
    for k, y in ((.86, 0), (1.0, h*.55), (1.05, h), (.95, h), (.88, h*.35)): V += [(c[0]+r*k*(o(a) if k > .95 else 1)*cos(a), c[1]+y, c[2]+r*k*(o(a) if k > .95 else 1)*sin(a)) for a in A]
    F = [(i*n+j, (i+1)*n+j, (i+1)*n+(j+1) % n, i*n+(j+1) % n) for i in range(4) for j in range(n)]; F.append(tuple(range(4*n, 5*n))[::-1]); m.sumar(V, F, mat)
def palito(m, a, b, w=.45, mat='sumo_palito', g=.10, plano=(0, 1, 0)):
    """un palito de helado: chato y con las puntas redondas; plano: para donde mira la cara ancha"""
    a, b = np.array(a, float), np.array(b, float); d = (b-a)/np.linalg.norm(b-a); L = np.linalg.norm(b-a); u = np.cross(plano, d); u /= np.linalg.norm(u); v = np.cross(d, u)
    T = np.linspace(-pi/2, pi/2, 5); P = [(L-w+w*cos(t), w*sin(t)) for t in T]+[(w-w*cos(t), -w*sin(t)) for t in T]; n = len(P)
    V = [a+d*x+u*y+v*s*g for s in (-1, 1) for x, y in P]; k = rng.random()
    m.sumar(V, [tuple(range(n))[::-1], tuple(range(n, 2*n))]+[(j, (j+1) % n, n+(j+1) % n, n+j) for j in range(n)], mat, [(P[i][0]*.12+k, P[i][1]*.2+k) for i in range(n)][::-1]+[(P[i][0]*.12+k, P[i][1]*.2+k) for i in range(n)]+[(0, 0)]*(4*n))


# ---- el techito del ring: palitos de helado, con las cuatro borlas. Cuelga de la tapa
TX, TZ, ALERO, CUMBRE = 11., 8.6, 14.2, 17.0          # de la cumbre a la tapa la araña pasa caminando: le hacen falta mas de 2,4
def techito():
    m = Malla(); f = lambda t: ALERO+.45+(CUMBRE-ALERO-.5)*(1-t)**1.25                         # la caida: para afuera se acuesta
    for s in (-1, 1):                                                                              # las dos aguas
        for x in np.linspace(-TX-.2, TX+.2, 20):
            Q = [np.array([x, f(t), s*(TZ+.9)*t]) for t in (0, .36, .70, 1.)]
            for i in range(3): palito(m, Q[i]-(Q[i+1]-Q[i])*.06, Q[i+1]+(Q[i+1]-Q[i])*.05, .56, ('sumo_palito', 'sumo_palito_b')[int(rng.random() < .35)], .09, np.cross(Q[i+1]-Q[i], (1, 0, 0))*-s)
        for x in np.linspace(-TX, TX, 5): m.tubo([(x, f(t)-.22, s*(TZ+.6)*t) for t in (0, .36, .7, 1.)], lambda i, a: .16, 'sumo_palito_osc', 5)
    m.tubo([(-TX-1.0, CUMBRE+.10, 0), (0, CUMBRE-.02, 0), (TX+1.0, CUMBRE+.10, 0)], lambda i, a: .42, 'sumo_palito_osc', 8, cerrar=(True, True))
    for x in np.linspace(-8, 8, 5): m.tubo([(x-.55, CUMBRE+.25, 0), (x+.55, CUMBRE+.25, 0)], lambda i, a: .42, 'sumo_palito', 8, cerrar=(True, True))
    for s in (-1, 1):                                                                              # los costados: tabique y cruz de palitos
        m.sumar([(s*(TX-.3), ALERO, -TZ), (s*(TX-.3), ALERO, TZ), (s*(TX-.3), CUMBRE-.2, 0)], [(0, 1, 2), (2, 1, 0)], 'sumo_palito_osc')
        for l in (-1, 1): palito(m, (s*(TX+.45), CUMBRE+.75, -l*.9), (s*(TX+.45), f(1)+.05, l*(TZ+1.)), .50, 'sumo_palito', .10, (1, 0, 0))
        cuadro_x(m, s*(TX+.0), 'sumo_emblema')
    for s in (-1, 1):                                                                              # la viga de abajo, y la cortina violeta con el emblema
        m.caja((-TX, ALERO, s*TZ-.28), (TX, ALERO+.62, s*TZ+.28), 'sumo_palito_osc', bis=.08); m.caja((s*TX-.28, ALERO, -TZ), (s*TX+.28, ALERO+.62, TZ), 'sumo_palito_osc', bis=.08)
        cortina(m, (-TX+.2, TX-.2), lambda x: (x, s*(TZ+.32))); cortina(m, (-TZ+.2, TZ-.2), lambda x: (s*(TX+.32), x))
    m.sumar([(-TX, ALERO+.3, -TZ), (TX, ALERO+.3, -TZ), (TX, ALERO+.3, TZ), (-TX, ALERO+.3, TZ)], [(0, 1, 2, 3), (3, 2, 1, 0)], 'sumo_palito_osc')
    for x in np.linspace(-TX, TX, 7)[1:-1]: m.caja((x-.22, ALERO+.02, -TZ), (x+.22, ALERO+.34, TZ), 'sumo_palito', bis=.05)      # el armazon, visto de abajo
    for z in (-TZ/3, TZ/3): m.caja((-TX, ALERO-.02, z-.22), (TX, ALERO+.30, z+.22), 'sumo_palito_b', bis=.05)
    for x in (-7, 7): m.tubo([(x, CUMBRE-.2, 0), (x, TECHO+.3, 0)], lambda i, a: .15, 'sumo_soga', 6)
    guardar(m, 'techito', [np.array([(sx*(TX+.3), y, sz*(TZ+.3)) for sx in (-1, 1) for sz in (-1, 1) for y in (ALERO, ALERO+.7)]+[(sx*(TX+.3), CUMBRE+.2, z) for sx in (-1, 1) for z in (-.5, .5)])])
def cuadro_x(m, x, mat):
    """el emblema en el triangulo del costado"""
    s = 1 if x > 0 else -1; y = ALERO+1.6; V = [(x, y+1.0*sin(a), 1.0*cos(a)) for a in np.linspace(0, 2*pi, 16, endpoint=False)]; f = tuple(range(16)); m.sumar(V, [f, f[::-1]], mat)
def cortina(m, L, donde):
    """la tela que cuelga de la viga, recogida en gajos"""
    n = 41; t = np.linspace(L[0], L[1], n); alto = [ALERO-.15-.75*abs(sin((q-L[0])/(L[1]-L[0])*pi*4))**.6 for q in t]; V = []
    for q, y in zip(t, alto): x, z = donde(q); V += [(x, ALERO+.55, z), (x, y, z)]
    F = [(2*i, 2*i+1, 2*i+3, 2*i+2) for i in range(n-1)]; m.sumar(V, F+[f[::-1] for f in F], 'sumo_cortina')
BORLAS = {'verde': (1, 1), 'blanca': (-1, -1), 'bordo': (1, -1), 'negra': (-1, 1)}                   # los cuatro espiritus que cuidan el ring
def borlas():
    """cuatro borlas gordas, enganchables. El origen de cada una es el nudo de arriba"""
    for n in BORLAS:
        m = Malla(); mat = 'sumo_borla_'+n
        m.tubo([(0, .5, 0), (0, -.55, 0)], lambda i, a: .13, 'sumo_soga', 6); bola(m, (0, -.75, 0), .52, mat, 10, 4)
        torno(m, [(.60, -1.02), (.66, -1.18), (.60, -1.34)], 'sumo_soga', 12)
        A = np.arange(20)*2*pi/20; V = []
        for r, y in ((.50, -1.2), (.86, -1.75), (.95, -2.8), (.90, -3.75)): V += [(r*(1+(.10 if j % 2 else -.06))*cos(a), y-(.16 if j % 2 and y < -3 else 0), r*(1+(.10 if j % 2 else -.06))*sin(a)) for j, a in enumerate(A)]
        V.append((0, -3.5, 0)); m.sumar(V, [(i*20+j, i*20+(j+1) % 20, (i+1)*20+(j+1) % 20, (i+1)*20+j) for i in range(3) for j in range(20)]+[(60+j, 60+(j+1) % 20, 80) for j in range(20)], mat)
        guardar(m, 'borla_'+n, [prisma((0, 0), .92, -3.8, -.4, 8, pi/8)])


# ---- para trepar
def hongo(m, c, a, r, g=.55):
    """un hongo repisa: medio plato chato que sale para el lado a. Devuelve su choque"""
    c = np.array(c, float); n = 13; T = np.linspace(-pi/2-.25, pi/2+.25, n); V = []; k = ruidos(1.2, r*7)
    for f, y in ((1., 0), (1.03, -g*.35), (.80, -g*.8), (.25, -g*1.5)): V += [(c[0]+f*r*(1+.05*k(cos(t)*2, 0, sin(t)*2))*cos(a+t), c[1]+y, c[2]+f*r*(1+.05*k(cos(t)*2, 0, sin(t)*2))*sin(a+t)) for t in T]
    V.append(tuple(c)); q = 4*n; m.sumar(V, [(j, q, j+1) for j in range(n-1)], 'sumo_hongo')
    m.sumar(V, [(j, j+1, n+j+1, n+j) for j in range(n-1)], 'sumo_hongo_borde'); m.sumar(V, [(i*n+j, i*n+j+1, (i+1)*n+j+1, (i+1)*n+j) for i in (1, 2) for j in range(n-1)], 'sumo_hongo_abajo')
    for f in (.40, .70): m.tubo([(c[0]+f*r*cos(a+t), c[1]+.01, c[2]+f*r*sin(a+t)) for t in T[1:-1]], lambda i, w: .07, 'sumo_hongo_borde', 4)
    return np.array([(c[0]+r*cos(a+t), c[1]+y, c[2]+r*sin(a+t)) for t in np.linspace(-pi/2, pi/2, 7) for y in (0, -g)])
def grupo(n, troncos, hongos, sem):
    """un monton de troncos parados, de distinto alto, con sus hongos"""
    m = Malla(); C = []
    for i, (x, z, r, y) in enumerate(troncos): C.append(corteza_parada(m, (x, z), r, PISO-.1, y, sem+i, 22, 'sumo_corteza' if i % 2 else 'sumo_corteza_b'))
    for x, z, y, a, r in hongos: C.append(hongo(m, (x, y, z), a, r))
    guardar(m, n, C)
def rincon_izquierda(): grupo('rincon_izquierda', ((-32.2, -24.3, 3.6, 13.), (-26.0, -25.0, 2.7, 8.), (-33.0, -17.8, 2.8, 5.), (-27.6, -19.6, 2.1, 1.)), ((-29.4, -22.0, 9.6, .75, 2.5), (-31.0, -15.6, .6, .9, 2.0)), 11)
def rincon_derecha(): grupo('rincon_derecha', ((32.0, -24.0, 3.8, 10.), (25.4, -25.2, 2.5, 4.), (32.9, -17.2, 2.7, 1.5)), ((29.6, -21.4, 6.2, 2.3, 2.4), (23.9, -23.2, .4, 2.4, 1.8)), 23)
def rincon_frente(): grupo('rincon_frente', ((-32.6, 24.6, 3.2, 1.), (-27.2, 25.3, 2.4, -1.4)), ((-30.4, 22.2, -1.2, -.8, 1.9),), 37)
def tronco_pared():
    """una rama gruesa parada contra el vidrio de la derecha, con tres hongos en escalera"""
    m = Malla(); C = [corteza_parada(m, (34.0, 3.), 1.9, PISO-.1, TECHO-.2, 51, 18, 'sumo_corteza_b', corte=False)]
    for y, a, r in ((1.5, pi-.7, 2.9), (6.0, pi+.75, 2.8), (10.5, pi-.35, 3.0)): C.append(hongo(m, (34.0+1.5*cos(a), y, 3.+1.5*sin(a)), a, r, .6))
    guardar(m, 'tronco_pared', C)
def rama(n, L, alto, r0, r1, ganchos, sem):
    """una rama acostada en diagonal: sale del origen para +X y sube "alto" en L. Va sesgada, no girada, asi los costados quedan a plomo"""
    m = Malla(); g = ruidos(6., sem); g2 = ruidos(1.5, sem+2); k = 34; xs = np.linspace(0, L, k); r = lambda x: lerp(r0, r1, x/L); esc = lambda a: (abs(cos(a))**3+abs(sin(a))**3)**(-1/3)
    V = Malla(); V.tubo(np.c_[xs, 0*xs, 0*xs], lambda i, a: esc(a)*r(xs[i])*(1+.07*g(xs[i], cos(a), sin(a))+.05*g2(xs[i], cos(a), sin(a))), 'sumo_corteza', 14, ('sumo_corte', 'sumo_corte'), (1/11, 1))
    for x, d, l, q in ganchos:
        d = np.array(d, float); V.tubo([np.array([x, 0, 0])+d*t*l for t in np.linspace(0, 1, 4)], lambda i, a: q*(1.25-.18*i), 'sumo_corteza', 8, (None, 'sumo_corte'), (.12, .4))
    for i in range(len(V.V)): V.V[i] = V.V[i]+np.c_[0*V.V[i][:, 0], V.V[i][:, 0]*alto/L, 0*V.V[i][:, 0]]
    q = .95; guardar(V, n, [np.array([(x, x*alto/L+s*q*r(x), t*q*r(x)) for x in (0, L) for s in (-1, 1) for t in (-1, 1)])])
def ramas():
    rama('rama_larga', 41., 13.5, 1.7, 1.05, ((9, (.4, .8, .7), 2.4, .45), (20, (.5, .5, -1), 2.6, .45), (31, (.6, .8, .6), 2.2, .36)), 5)
    rama('rama_alta', 27., 5.0, 1.25, .85, ((8, (.5, .7, .8), 2.2, .36), (18, (.6, -.6, .8), 2.0, .32)), 9)
def tronquito():
    """el pedazo de tronco donde le dan de comer: tres pocitos con gelatina de fruta. Tres escalones para subir al ring"""
    m = Malla(); C = []
    for i, (x, z, r, y) in enumerate(((23.6, 17.0, 3.4, -1.6), (28.8, 20.4, 2.6, -2.7))): C.append(corteza_parada(m, (x, z), r, PISO-.1, y, 61+i, 22))
    for (x, z), c in zip(((22.6, 18.6), (25.3, 17.6), (23.0, 15.4)), ('ambar', 'uva', 'melon')): torno_en(m, (x, -1.6, z), [(.98, .02), (1.02, .16), (.88, .20), (.84, .06)], 'sumo_chapa', 14); torno_en(m, (x, -1.6, z), [(.86, .10), (.62, .26), (.02, .30)], 'sumo_gelatina_'+c, 14)
    guardar(m, 'tronquito', C)
def gelatinas():
    """los potecitos de gelatina de fruta que comen los escarabajos: uno entero, uno volcado y uno por la mitad"""
    m = Malla(); C = []
    def pote(c, r, h, color, lleno, gira=0.):
        t = Malla(); torno(t, [(.05, 0), (r*.78, 0), (r*.92, h*.88)], 'sumo_gelatina_'+color, 14); torno(t, [(r*.92*lleno, h*.88*lleno), (.03, h*.86*lleno)], 'sumo_gelatina_'+color, 14); torno(t, [(r*.93, h*.86), (r*1.12, h*.90), (r*1.12, h), (r*.93, h)], 'sumo_pote', 14)
        for V, k in zip(t.V, range(len(t.V))):
            if gira: V = np.c_[V[:, 0], V[:, 1]*cos(gira)-V[:, 2]*sin(gira)+r*.95, V[:, 1]*sin(gira)+V[:, 2]*cos(gira)]
            t.V[k] = V+np.array(c, float)
        V = np.concatenate(t.V); [m.sumar(V, [f for f, q in zip(t.F, t.M) if q == i], mat) for i, mat in enumerate(t.mats)]; C.append(bulto(V, aprieta=99.5))
    pote((-20.5, PISO, 21.8), 2.0, 2.3, 'uva', 1.); pote((-15.6, PISO, 24.2), 2.0, 2.3, 'ambar', .98); pote((28.6, PISO, -9.8), 2.0, 2.3, 'melon', 1., 1.5)
    guardar(m, 'gelatinas', C)


# ---- las paredes: el vidrio, la tierra que se ve de canto y el marco
def pared(n, L, sem, largos=False, extra=None):
    m = Malla(); M = L/2; k = np.random.default_rng(sem); g = ruidos(7., sem); g2 = ruidos(2., sem+1); A = TECHO-PISO; cuadro(m, -M, M, 0, A-.5, -.90, 'vidrio')
    m.caja((-M, A-.6, -1.0), (M, A, 0), 'sumo_marco', bis=.08); m.caja((-M, 0, -1.0), (M, .35, -.02), 'sumo_marco', bis=.06)
    if largos:
        for l in (-1, 1): m.caja((l*M, 0, -1.0), (l*(M+1.), A, -.01), 'sumo_marco', bis=.10)
    x = np.linspace(-M, M, 50); h = np.clip(1.5+.8*g(x, 0*x, 0*x)*2+.2*g2(x, 0*x, 0*x), .5, 3.2)          # la tierra amontonada
    V = [p for a, b in zip(x, h) for p in ((a, 0, -.02), (a, b*.62, -.10), (a, b, -.75))]; F = [(3*i+j, 3*i+3+j, 3*i+4+j, 3*i+1+j) for i in range(49) for j in (0, 1)]; m.sumar(V, F, 'sumo_tierra')
    for _ in range(int(L*.8)):                                                                             # musgo y pasto en lo alto del monton
        q = k.uniform(-M+.5, M-.5); y = np.interp(q, x, h); r = k.uniform(.35, .8); m.tubo([(q, y-.25, -.45), (q+k.uniform(-.2, .2), y+r*.5, -.45)], lambda i, a: ((r, .34), (r*.45, .16))[i], ('sumo_musgo', 'sumo_musgo_b')[int(k.integers(2))], 7, cerrar=(False, True))
    if extra: extra(m)
    guardar(m, n)
def pared_fondo():
    def papeles(m):                                                                                        # pegados del lado de adentro, con cinta
        for x0, x1, y0, y1, mat, t in ((-5.6, 5.6, 9.2, 16.6, 'sumo_victorias', .03), (12.6, 20.4, 8.6, 16.4, 'sumo_dibujo', -.05)):
            c, d = (x0+x1)/2, (y0+y1)/2; q = lambda x, y, z: (c+(x-c)*cos(t)-(y-d)*sin(t), d+(x-c)*sin(t)+(y-d)*cos(t), z); V = [q(x0, y0, -.66), q(x1, y0, -.62), q(x1, y1, -.80), q(x0, y1, -.80)]; m.sumar(V, [(0, 1, 2, 3)], mat, [(0, 1), (1, 1), (1, 0), (0, 0)])
            for x, s in ((x0+.2, 1), (x1-.2, -1)): m.sumar([q(x-.8, y1-.2-.5*s, -.60), q(x+.6, y1-.9+.5*s, -.60), q(x+.8, y1-.2+.5*s, -.60), q(x-.6, y1+.5-.5*s, -.60)], [(0, 1, 2, 3)], 'sumo_cinta')
        # las medallas: una tapita por torneo ganado, enhebradas de punta a punta
        for a, b in ((-31, -7), (7, 31)):
            P = [(lerp(a, b, t), 19.6-2.*sin(pi*t), -.45) for t in np.linspace(0, 1, 15)]; m.tubo(P, lambda i, w: .07, 'sumo_soga', 5)
            for i in range(1, 14, 2): medalla(m, P[i], ('sumo_oro', 'sumo_chapa', 'sumo_chapa_azul')[i//2 % 3])
    pared('pared_fondo', 2*MX, 41, True, papeles)
def medalla(m, p, mat):
    n = 24; c = np.array(p)+[0, -1.15, .06]; V = [(c[0]+r*(1+(.06 if j % 2 and r > .8 else 0))*cos(j*2*pi/n), c[1]+r*(1+(.06 if j % 2 and r > .8 else 0))*sin(j*2*pi/n), c[2]+z) for r, z in ((.86, -.05), (.86, .10), (.62, .22)) for j in range(n)]
    m.sumar(V, [(i*n+j, i*n+(j+1) % n, (i+1)*n+(j+1) % n, (i+1)*n+j) for i in range(2) for j in range(n)]+[tuple(range(2*n, 3*n))], mat); m.tubo([p, (p[0], p[1]-.4, p[2]+.05)], lambda i, w: .09, 'sumo_soga', 5)
def pared_izquierda(): pared('pared_izquierda', 2*MZ, 42)
def pared_derecha(): pared('pared_derecha', 2*MZ, 43)
def pared_frente():
    def rieles(m):                                                                                         # las puertas corredizas
        for a, b, z in ((-MX+.3, .7, -.55), (-.7, MX-.3, -.75)):
            for x in (a, b-.4): m.caja((x, .35, z-.12), (x+.4, TECHO-PISO-.6, z+.12), 'sumo_marco', bis=.04)
        m.caja((-.30, 10.2, -.42), (.30, 12.6, -.20), 'laton', bis=.08)
    pared('pared_frente', 2*MX, 44, True, rieles)
def tapa():
    m = Malla()
    for x in (-MX+.4, -12, 12, MX-.4): m.caja((x-.4, .02, -MZ), (x+.4, .6, MZ), 'sumo_marco', bis=.08)
    for z in (-MZ+.4, 0, MZ-.4): m.caja((-MX, .04, z-.4), (MX, .58, z+.4), 'sumo_marco', bis=.08)
    guardar(m, 'tapa')


# ---- adornos, sin choque
def banderas():
    """los estandartes del torneo: papel y palitos de brochet, clavados en la tierra atras del ring. Origen al pie, 14 de alto"""
    for i in range(4):
        m = Malla(); m.tubo([(0, -.3, 0), (0, 13.6, 0), (0, 14.4, 0)], lambda j, a: (.17, .17, .02)[j], 'sumo_palito', 7); m.tubo([(-.3, 13.2, 0), (2.9, 13.2, 0)], lambda j, a: .11, 'sumo_palito', 6, cerrar=(True, True)); n = 9; V = []; UV = []; F = []
        for j in range(n): t = j/(n-1); z = .28*sin(t*5+i)*t; V += [(.2, 13.0-9.*t, z), (2.75, 13.0-9.*t, z+.22*sin(t*6+i*2))]
        for j in range(n-1): F.append((2*j, 2*j+2, 2*j+3, 2*j+1)); a, b = i/4+.002, (i+1)/4-.002; UV += [(a, j/(n-1)), (a, (j+1)/(n-1)), (b, (j+1)/(n-1)), (b, j/(n-1))]
        m.sumar(V, F, 'sumo_bandera', UV)
        for y in (12.6, 10.4, 8.2, 6., 4.4): m.tubo([(-.12, y, 0), (.28, y+.05, .02)], lambda j, a: .11, 'sumo_soga', 5)
        guardar(m, f'bandera_{i+1}')
def suelo():
    """hojas de roble, ramitas, bellotas y viruta por el piso de la pecera. Una sola malla baja"""
    m = Malla(); k = np.random.default_rng(5)
    def libre(d):
        while True:
            x, z = k.uniform(-MX+1, MX-1), k.uniform(-MZ+1, MZ-1)
            if np.hypot(x, z) > TRONCO+d: return x, z
    for _ in range(120):                                                                                   # hojas
        x, z = libre(.8); a = k.uniform(0, 6.28); L = k.uniform(1.1, 2.0); n = 9; T = np.linspace(0, 1, n); w = lambda t: L*.30*sin(pi*min(1, t*1.02))**.7*(1+.30*sin(t*22)); P = [(t*L, .03+.16*L*(t-.5)**2, 0) for t in T]
        V = P+[(t*L, .03+.18*L*(t-.5)**2+.07, w(t)) for t in T]+[(t*L, .03+.18*L*(t-.5)**2+.07, -w(t)) for t in T]; V = giro_y(np.array(V)-[L/2, 0, 0], a)+[x, PISO, z]
        m.sumar(V, [(j, n+j, n+j+1, j+1) for j in range(n-1)]+[(j, j+1, 2*n+j+1, 2*n+j) for j in range(n-1)], ('sumo_hoja', 'sumo_hoja_b', 'sumo_hoja_c')[int(k.integers(3))])
    for _ in range(26): x, z = libre(1.5); a = k.uniform(0, 6.28); L = k.uniform(.8, 1.7); d = np.array([cos(a), 0, sin(a)])*L; c = np.array([x, PISO+.14, z]); m.tubo([c-d, c+[0, .1, .1], c+d], lambda i, w: (.10, .13, .07)[i], 'sumo_ramita', 5, cerrar=(True, True))
    for _ in range(9):                                                                                     # bellotas
        x, z = libre(1.); bola(m, (x, PISO+.42, z), (.42, .55, .42), 'sumo_bellota', 9, 4); torno_en(m, (x, PISO+.72, z), [(.50, 0), (.46, .24), (.10, .36)], 'sumo_ramita', 9)
    for _ in range(170): x, z = libre(.4); V = giro_y([(-.28, .05, -.09), (.28, .10, -.09), (.28, .10, .09), (-.28, .05, .09)], k.uniform(0, 6.28))*k.uniform(.7, 1.3)+[x, PISO, z]; m.sumar(V, [(3, 2, 1, 0)], 'sumo_viruta')
    for a in np.arange(46)*2*pi/46+k.uniform(-.05, .05, 46):                                               # musgo al pie del tronco
        r = k.uniform(.4, 1.0); m.tubo([((TRONCO+.35)*cos(a), PISO-.2, (TRONCO+.35)*sin(a)), ((TRONCO+.15)*cos(a), PISO+r*.7, (TRONCO+.15)*sin(a))], lambda i, w: (r, r*.35)[i], ('sumo_musgo', 'sumo_musgo_b')[int(k.integers(2))], 7, cerrar=(False, True))
    guardar(m, 'suelo')
def afuera():
    """la galeria: el paisaje alrededor, y la red y la jaulita con que lo trajeron"""
    m = Malla(); n = 48; R = 165.; V = [(R*sin(a), y, -R*cos(a)) for a in np.linspace(-pi, pi, n+1) for y in (-34, 62)]
    m.sumar(V, [(2*j, 2*j+2, 2*j+3, 2*j+1) for j in range(n)], 'sumo_paisaje', [q for j in range(n) for q in ((j/n, 1), ((j+1)/n, 1), ((j+1)/n, 0), (j/n, 0))])
    m.sumar([(R*1.01*sin(a), -34, -R*1.01*cos(a)) for a in np.arange(n)*2*pi/n], [tuple(range(n))[::-1]], 'sumo_jardin'); guardar(m, 'paisaje')
    m = Malla(); y = -6.3                                                                                  # jaulita de plastico verde
    m.caja((-9, y, -6), (9, y+1.6, 6), 'sumo_plastico', bis=.3); m.caja((-9, y+11, -6), (9, y+12.4, 6), 'sumo_plastico', bis=.3)
    for x in np.linspace(-8.4, 8.4, 9):
        for z in (-5.5, 5.5): m.tubo([(x, y+1.4, z), (x, y+11.2, z)], lambda i, w: .28, 'sumo_plastico', 6)
    for z in np.linspace(-3.4, 3.4, 4):
        for x in (-8.4, 8.4): m.tubo([(x, y+1.4, z), (x, y+11.2, z)], lambda i, w: .28, 'sumo_plastico', 6)
    m.tubo([(-6, y+12.2, 0), (-5, y+15.5, 0), (0, y+17, 0), (5, y+15.5, 0), (6, y+12.2, 0)], lambda i, w: .5, 'sumo_oro_liso', 7); guardar(m, 'jaulita')
    m = Malla(); m.tubo([(-34, y+.9, 0), (22, y+.9, 0)], lambda i, w: .9, 'bambu', 8, cerrar=(True, True), uv=(.1, 1)); a = np.linspace(0, 2*pi, 25); m.tubo(np.c_[32+10*np.cos(a), 0*a+y+.9, 10*np.sin(a)], lambda i, w: .4, 'sumo_oro_liso', 6)
    A = np.arange(20)*2*pi/20; V = [(32+r*cos(q)+dx, y+h, r*sin(q)) for r, h, dx in ((10, .9, 0), (8.6, 4, 1), (5, 6, 3), (.5, 6.4, 4)) for q in A]; m.sumar(V, [(i*20+j, (i+1)*20+j, (i+1)*20+(j+1) % 20, i*20+(j+1) % 20) for i in range(3) for j in range(20)], 'sumo_red'); guardar(m, 'red')


TODAS = [tronco, paja, saleros, techito, borlas, rincon_izquierda, rincon_derecha, rincon_frente, tronco_pared, ramas, tronquito, gelatinas, pared_fondo, pared_frente, pared_izquierda, pared_derecha, tapa, banderas, suelo, afuera]
for f in TODAS:
    if not PIEZAS or f.__name__ in PIEZAS: f()
