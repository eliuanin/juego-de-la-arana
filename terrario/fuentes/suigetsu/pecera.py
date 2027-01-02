"""Lo que hay adentro de la pecera de Suigetsu: piedras, tronco hundido, torii de piedra, plantas y lo que flota.
Uso: python3 pecera.py juego/terrarios/suigetsu [pieza ...]   (sin piezas, las hace todas)
Mismas herramientas y ejes (Godot, Y arriba) que ../escorpion/modelos.py. El agua es y = 0 y la arena, y = FONDO: los mismos
numeros que en arena_suigetsu.gd. Solo chocan las plataformas (roca y lotos); lo hundido no pasa de y = -1, y el anillo por
donde nada el pez (nado_suigetsu.gd, VUELTA) queda libre: ahi solo pasan por arriba las hojas chicas."""
import os, sys
SALIDA, PIEZAS = sys.argv[1], sys.argv[2:]
sys.argv[1:] = [SALIDA, SALIDA]
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'escorpion'))
from adornos import *
from adornos import lerp, bola
MX, MZ, FONDO = 34., 27., -20.
k = np.random.default_rng(12)


def piedra(m, c, r, sem, mat):
    g, g2 = ruidos(1.0, sem), ruidos(.38, sem+5); r = np.array(r, float)
    f = lambda x, y, z: np.sqrt((x/r[0])**2+(y/r[1])**2+(z/r[2])**2)-1+.34*g(x/r[0]*1.3, y/r[1]*1.3, z/r[2]*1.3)+.07*g2(x/r[0], y/r[1], z/r[2])
    t = Malla(); t.campo(f, -r*1.35, r*1.35, r.max()/9, mat, 420); m.sumar(t.V[0]+np.array(c, float), t.F, mat)
def piedras():
    m = Malla()
    for i, (x, z, a, b, c, h) in enumerate(((-28, -22, 5.5, 8.5, 4.2, 3), (-20.5, -24.5, 3.6, 4.2, 2.4, 1.2), (-31.5, -14, 2.4, 3.6, 3.2, .8), (27.5, -23, 4.6, 6, 3.6, 2), (31.5, -15.5, 2.3, 3.2, 3, .8), (-30.5, 14, 2.8, 3.4, 3, 1), (28, 22, 4.4, 5, 3.6, 1.4), (20.5, 24.5, 2.6, 2.4, 2, .5))):
        piedra(m, (x, FONDO+h, z), (a, b, c), i+3, ('pecera_piedra', 'pecera_piedra_b')[i % 2])
    for i in range(70):                                                     # cantos, cerca de los bordes
        a = k.uniform(0, 2*pi); q = k.uniform(.72, .98); x, z = np.clip([1.25*MX*q*cos(a), 1.25*MZ*q*sin(a)], [-MX+1.5, -MZ+1.5], [MX-1.5, MZ-1.5]); r = k.uniform(.4, 1.2)
        bola(m, (x, FONDO+r*.15, z), (r, r*.55, r*k.uniform(.7, 1)), ('pecera_canto', 'pecera_canto_b')[i % 2], 8, 4)
    m.guardar(SALIDA+'/piedras')


def tronco():
    """madera hundida: sale del rincon de atras a la derecha y se abre en ramas, toda abajo del agua"""
    m = Malla()
    def rama(P, r0, r1, sem, lados=10):
        P = np.array(P, float); t = np.linspace(0, 1, len(P)); T = np.linspace(0, 1, 18); q = np.array([np.interp(T, t, P[:, i]) for i in range(3)]).T
        for _ in range(3): q[1:-1] = (q[:-2]+2*q[1:-1]+q[2:])/4
        q[1:-1] += k.normal(0, .12*r0, (16, 3)); m.tubo(q, lambda i, a: lerp(r0, r1, T[i])*(1+.13*sin(a*3+i*.5+sem)+.07*sin(a*5-i*.9)), 'pecera_madera', lados, (True, True), (.1, 1)); return q
    a = rama([(21, FONDO, -24.5), (26, -15.5, -23.5), (30.5, -11, -20), (31.5, -7, -13), (31, -4.5, -7)], 1.9, .4, 1, 13)
    b = rama([a[8], (29, -6, -23), (25, -3.4, -24.8), (21, -2.4, -25.2)], 1.0, .24, 2); rama([b[9], (24.5, -6.5, -24.6), (22, -8, -24)], .45, .13, 5, 7)
    rama([a[12], (31.8, -3, -16), (31, -1.6, -19)], .8, .2, 3); rama([a[14], (29.5, -9, -9.5), (30, -11.5, -6)], .55, .14, 4, 7)
    m.guardar(SALIDA+'/tronco')


def torii():
    """el adorno de pecera: un torii de piedra, chico y medio enterrado"""
    m = Malla(); q = 'pecera_piedra_b'
    for x in (-3.6, 3.6): m.tubo([(x*1.06, -1.5, 0), (x, 5, 0), (x*.95, 9.6, 0)], lambda i, a: (.72, .64, .56)[i], q, 10); m.tubo([(x*1.05, -.6, 0), (x*1.05, .9, 0)], lambda i, a: .98, 'pecera_piedra', 10, (True, True))
    m.caja((-4.9, 6.7, -.32), (4.9, 7.6, .32), q); m.caja((-.55, 7.6, -.3), (.55, 9.5, .3), q)
    n = 15; X1 = np.linspace(-6.2, 6.2, n); V = [(x, 9.5+.9*(abs(x)/6.2)**2.4+y, z) for x in X1 for y, z in ((0, -.55), (.75, -.62), (1.35, -.98), (1.35, .98), (.75, .62), (0, .55))]
    m.sumar(V, [(i*6+j, i*6+(j+1) % 6, i*6+6+(j+1) % 6, i*6+6+j) for i in range(n-1) for j in range(6)]+[tuple(range(6))[::-1], tuple(range(6*n-6, 6*n))], 'pecera_piedra')
    V = np.concatenate(m.V); c, s = cos(2.45), sin(2.45); V = V@np.array([[c, 0, -s], [0, 1, 0], [s, 0, c]]); V = V@np.array([[cos(.06), sin(.06), 0], [-sin(.06), cos(.06), 0], [0, 0, 1]])+[-25.5, FONDO-.2, 20.5]
    o = Malla(); i = 0
    for w in m.V: o.V.append(V[i:i+len(w)]); i += len(w)
    o.F, o.UV, o.M, o.mats, o.n = m.F, m.UV, m.M, m.mats, m.n; o.guardar(SALIDA+'/torii')


def cinta(m, x, z, alto, ancho, mat, giro, dobla):
    """una hoja larga; la UV lleva el alto (0 abajo, 1 arriba) para que planta.gdshader la mueva. Al llegar a la superficie se acuesta"""
    n = 14; t = np.linspace(0, 1, n); tope = -FONDO-.45; L = t*alto; y = np.minimum(L, tope); pasa = np.maximum(L-tope, 0); d = np.array([cos(giro), sin(giro)]); u = np.array([-d[1], d[0]]); f = k.uniform(0, 6)
    V = []
    for i in range(n):
        o = d*(dobla*t[i]**2*3+pasa[i])+u*.5*sin(t[i]*7+f)*t[i]; w = ancho*(1-t[i]**4)*.5+.03; g = .5*sin(t[i]*4+f); e = u*cos(g)+d*sin(g)
        for s in (-1, 1): V.append((x+o[0]+e[0]*w*s, FONDO-.2+y[i]-pasa[i]*.02, z+o[1]+e[1]*w*s))
    F = [(2*i, 2*i+1, 2*i+3, 2*i+2) for i in range(n-1)]; m.sumar(V, F, mat, [((v % 2), t[v//2]) for q in F for v in q])
def plantas():
    m = Malla(); P = 'pecera_planta', 'pecera_planta_b', 'pecera_planta_c'
    for cx, cz, r, n, h in ((-31, -24, 2.5, 22, 23), (-22.5, -25, 2.2, 16, 20), (-12, -25, 2, 13, 17), (16, -25.3, 2.4, 18, 22), (31.5, -24.5, 2, 16, 24), (-32, 2, 1.6, 12, 17), (-31.5, 24, 2.4, 18, 22), (32, 4, 1.5, 11, 18), (31.5, 24.5, 2.2, 17, 23), (14, 25, 2, 10, 13), (-15, 25.2, 1.8, 9, 11)):
        for i in range(n):
            x, z = np.clip([cx+k.normal(0, r), cz+k.normal(0, r*.5)], [-MX+.8, -MZ+.8], [MX-.8, MZ-.8]); cinta(m, x, z, h*k.uniform(.55, 1.05), k.uniform(.5, .95), P[int(k.integers(3))], np.arctan2(-z, -x)+k.normal(0, .8), k.uniform(.2, 1.1))
    for _ in range(26):                                                     # matas bajas, adelante de las piedras
        a = k.uniform(0, 2*pi); x, z = np.clip([44*cos(a), 35*sin(a)], [-MX+3, -MZ+3], [MX-3, MZ-3])+k.normal(0, 1.2, 2)
        for j in range(7): cinta(m, x+k.normal(0, .3), z+k.normal(0, .3), k.uniform(1.6, 4), .5, P[j % 3], k.uniform(0, 6.28), .6)
    m.guardar(SALIDA+'/plantas')


def flotan():
    """hojas de loto y dos flores contra los vidrios, y el nido de burbujas de un betta, con una bolita de vidrio en el medio"""
    m = Malla()
    def hoja(x, z, r, y, giro, mat):
        n = 26; A = giro+np.linspace(.20, 2*pi-.20, n); g = k.uniform(0, 6); R = r*(1+.03*np.sin(A*5+g))
        V = [(x, y, z)]+[(x+R[i]*f*cos(a), y+b, z+R[i]*f*sin(a)) for f, b in ((.55, .03), (.93, .05), (1., .20)) for i, a in enumerate(A)]; e = lambda q, i: 1+q*n+i
        m.sumar(V, [(0, e(0, i+1), e(0, i)) for i in range(n-1)], mat); m.sumar(V, [(e(0, i), e(0, i+1), e(1, i+1), e(1, i)) for i in range(n-1)], mat); m.sumar(V, [(e(1, i), e(1, i+1), e(2, i+1), e(2, i)) for i in range(n-1)], 'pecera_hoja_canto')
        for a in np.linspace(giro+.35, giro+2*pi-.35, 9): d = np.array([cos(a), 0, sin(a)]); u = np.array([-d[2], 0, d[0]])*r*.018; p = np.array([x, y+.06, z]); m.sumar([p+u, p-u, p+d*r*.86+[0, .03, 0]], [(0, 1, 2)], 'pecera_hoja_canto')
    def flor(x, z, r):
        for cuantos, ab, al, l in ((9, .95, .25, 1.), (8, .68, .62, .92), (6, .36, .9, .78)):
            for i in range(cuantos):
                a = 2*pi*i/cuantos+al; d = np.array([cos(a), 0, sin(a)]); u = np.array([-d[2], 0, d[0]]); P = [(0, 0), (.5*l*ab+.08, .22+al*.28*l), (.92*l*ab+.08, .30+al*.95*l)]; w = .25*l
                V = [d*P[0][0]+[0, .1, 0], d*P[1][0]-u*w+[0, P[1][1]+.06, 0], d*P[1][0]+[0, P[1][1]-.04, 0], d*P[1][0]+u*w+[0, P[1][1]+.06, 0], d*P[2][0]+[0, P[2][1], 0]]; V = np.array(V)*r+[x, .15, z]
                m.sumar(V, [(0, 1, 2), (0, 2, 3), (1, 4, 2), (2, 4, 3)], 'pecera_petalo' if al < .8 else 'pecera_petalo_b')
        bola(m, (x, .15+r*.35, z), (r*.2, r*.24, r*.2), 'pecera_polen', 9, 4)
    H = ((-31.5, -6, 2.0), (-30.6, 1.2, 1.5), (31.8, 8.5, 1.8), (11.5, -25, 1.7), (-10.5, 25, 1.9), (-15, 24.2, 1.3), (12.4, 25.2, 1.5), (-31.6, 9.5, 1.3))
    for i, (x, z, r) in enumerate(H): hoja(x, z, r, .04+.02*(i % 2), k.uniform(0, 6.28), ('pecera_hoja', 'pecera_hoja_b')[i % 2])
    flor(-30.2, -10, 1.9); flor(8.4, 25, 1.7); flor(-16.2, -23.6, 2.1); nx, nz = 30.6, -3.5      # el nido
    for i in range(150):
        a, q = k.uniform(0, 2*pi), abs(k.normal(0, .55)); r = k.uniform(.16, .5)*(1.1-.4*min(q, 1)); bola(m, (np.clip(nx+3.2*q*cos(a), None, MX-.5), .1+max(0, .75-q*.7)*k.uniform(.2, 1.3), nz+3.2*q*sin(a)), r, ('pecera_burbuja', 'pecera_burbuja_b')[i % 3 == 0], 7, 3)
    bola(m, (nx-.2, 1.5, nz+.3), .95, 'pecera_bolita', 18, 10)
    m.guardar(SALIDA+'/flotan')


# ---- donde se pisa. Los mismos lugares y medidas que PLATAFORMAS, en arena_suigetsu.gd
ROCA = (12., 9.5, 1.2)                                                       # medio ancho, medio fondo, alto
HOJAS = [(sx*x, sz*z, r, .35) for x, z, r in ((15.2, 11.4, 3.6), (25.5, 19, 6.)) for sx in (-1, 1) for sz in (-1, 1)]
def roca():
    """una laja enorme sobre una pila de piedra, con su soga de santuario. El choque es la laja: costados a plomo y lomo chato"""
    m = Malla(); A, B, Y = ROCA; g, g2, g3 = ruidos(3.2, 5), ruidos(1.1, 8), ruidos(5.5, 9); lomo = 1.6
    def f(x, y, z):
        q = np.sqrt((x/A)**2+(z/B)**2); R = np.where(y > -lomo, 1., np.clip(.80-.16*np.sin((y+20)*.16)+.10*capas(y, 4, 2.4)*2, .45, .92)); b = (.045*g(x, y*.3, z)+.018*g2(x, y*.6, z))*np.where(y > Y-.5, .8, 1.4)
        return np.maximum((q-R-b)*B, y-Y)
    m.campo(f, (-A-1, FONDO-.5, -B-1), (A+1, Y+.1, B+1), .42, 'pecera_roca', 5200)
    V = m.V[0]; V[:, 1] = np.where(V[:, 1] > Y-.22, Y, V[:, 1])
    n = 90; T = np.linspace(0, 2*pi, n+1)
    for w in (0, pi): m.tubo([((A*1.055+.20*cos(t*22+w))*cos(t), .35+.20*sin(t*22+w), (B*1.065+.20*cos(t*22+w))*sin(t)) for t in T], lambda i, a: .24, 'pecera_soga', 6)
    for t in np.linspace(0, 2*pi, 13)[:-1]+.2:                                # los papelitos en zigzag
        c = np.array([A*1.095*cos(t), .25, B*1.11*sin(t)]); u = np.array([-A*sin(t), 0, B*cos(t)]); u /= np.linalg.norm(u); e = np.array([0, -1., 0]); P = []
        for j in range(3): o = c+u*.34*(j % 2)+e*.36*j; P += [o-u*.30, o+u*.30, o+u*.30+e*.42, o-u*.30+e*.42]
        m.sumar(P, [(4*j, 4*j+1, 4*j+2, 4*j+3) for j in range(3)], 'pecera_papel')
    m.guardar(SALIDA+'/roca', [np.array([(A*cos(a), y, B*sin(a)) for a in np.arange(28)*2*pi/28 for y in (-1.6, Y)])])
def lotos():
    """ocho hojas gigantes que aguantan a la arana: el plato con el borde levantado, las nervaduras y el tallo hasta la arena"""
    m = Malla(); C = []
    for x, z, r, y in HOJAS:
        n = 40; T = np.arange(n)*2*pi/n; f = k.uniform(0, 6); R = lambda a: r*(1+.018*np.sin(5*a+f)+.01*np.sin(11*a)); anillo = [(.30, 0, 0), (.62, 0, 0), (.93, 0, 0), (.99, .10, 0), (1.01, .55, 0), (1.05, .55, 0), (1.04, -.25, 0), (.92, -.42, 0), (.1, -.5, 0)]
        V = [(x, y, z)]+[(x+R(a)*q*cos(a), y+h, z+R(a)*q*sin(a)) for q, h, _ in anillo for a in T]; e = lambda i, j: 1+i*n+j % n
        m.sumar(V, [(0, e(0, j+1), e(0, j)) for j in range(n)]+[(e(i, j), e(i, j+1), e(i+1, j+1), e(i+1, j)) for i in (0, 1) for j in range(n)], 'pecera_loto')
        m.sumar(V, [(e(i, j), e(i, j+1), e(i+1, j+1), e(i+1, j)) for i in (2, 3) for j in range(n)], 'pecera_loto_claro'); m.sumar(V, [(e(i, j), e(i, j+1), e(i+1, j+1), e(i+1, j)) for i in (4, 5, 6, 7) for j in range(n)], 'pecera_loto_abajo')
        for a in np.arange(14)*2*pi/14+f:
            d = np.array([cos(a), 0, sin(a)]); u = np.array([-d[2], 0, d[0]]); w = .035*r**.6; c = np.array([x, y+.012, z]); p = c+d*r*.52; q = [p+(d*cos(s)+u*sin(s))*r*.44 for s in (-.42, .42)]
            m.sumar([c-u*w*1.5, c+u*w*1.5, p+u*w, p-u*w], [(0, 1, 2, 3)[::-1]], 'pecera_loto_claro')
            for s, t in zip((-.42, .42), q): v = np.cross([0, 1, 0], (t-p)/np.linalg.norm(t-p)); m.sumar([p-v*w, p+v*w, t+v*w*.3, t-v*w*.3], [(0, 1, 2, 3)], 'pecera_loto_claro')
        g = np.array([np.sign(x)*1.5, 0, np.sign(z)*1.2]); m.tubo([(x, y-.45, z), np.array([x, -7, z])+g, np.array([x, -14, z])+g*1.6, np.array([x, FONDO-.3, z])+g], lambda i, a: .34 if r > 5 else .24, 'pecera_loto_abajo', 7)
        C.append(np.array([(x+r*cos(a), h, z+r*sin(a)) for a in np.arange(18)*2*pi/18 for h in (y-.5, y)]))
    m.guardar(SALIDA+'/lotos', C)


for f in (piedras, tronco, torii, plantas, flotan, roca, lotos):
    if not PIEZAS or f.__name__ in PIEZAS: f()
