"""La madriguera que hay en el terrario de la arana y, adentro, la sala de los portales.
Uso: python cueva.py juego/terrarios/cueva [pieza ...]   (sin piezas, las hace todas)
Mismas herramientas y ejes (Godot, Y arriba) que ../escorpion/modelos.py. Cada .glb trae adentro su choque.
Las medidas de la sala estan repetidas en terrarios/cueva.gd (RADIO) y en "interior" de cueva.tscn."""
import os, sys
SALIDA, PIEZAS = os.path.abspath(sys.argv[1]), sys.argv[2:]
sys.argv[1:] = [SALIDA, SALIDA]
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'escorpion'))
from modelos import *
R, ALTO = 22., 11.                           # la sala: radio y alto
def bloque(a, b): return np.array([(x, y, z) for x in (a[0], b[0]) for y in (a[1], b[1]) for z in (a[2], b[2])], float)
def hilo(m, a, b, r=.045, cae=0., n=6, mat='seda'):
    a, b = np.asarray(a, float), np.asarray(b, float); t = np.linspace(0, 1, n)[:, None]
    m.tubo(a+(b-a)*t-np.array([0, 1, 0])*cae*4*t*(1-t), lambda i, w: r, mat, 5, cerrar=(True, True))


def cuello(m, boca, z, k, afuera=2.2, vueltas=4):
    """el borde de seda de una madriguera: aros alrededor de la boca y tirantes que se agarran de la piedra.
    boca(a, s): el punto del borde para el angulo a, agrandado s; z(p): a que z queda la piedra ahi"""
    A = np.linspace(-.12, pi+.12, 30)
    def p(a, s): q = boca(a, s); h = z(q); return None if h is None else np.array([q[0], max(q[1], .04), h+.07])
    def hebra(P, r):                                                          # hasta donde hay piedra de que agarrarse
        P = P[:next((i for i, q in enumerate(P) if q is None), len(P))]
        if len(P) > 2: m.tubo(P, r, 'seda', 6, cerrar=(True, True))
    for v in range(vueltas):
        s = 1.0+.13*v; f = k.uniform(-.03, .03, len(A))
        Q = [p(a, s+f[i]) for i, a in enumerate(A)]; g = lambda i, w: (.17, .075, .06, .05)[min(v, 3)]
        hebra(Q, g)
        if any(q is None for q in Q): hebra(Q[::-1], g)
    for a in np.linspace(.02, pi-.02, 17):
        s1 = 1+afuera*.22*k.uniform(.75, 1.3)
        hebra([p(a+k.normal(0, .015)+.02*q, 1+(s1-1)*q) for q in np.linspace(0, 1, 6)], lambda i, w: .055-.006*i)


def madriguera():
    """piedras encastradas: 9.6 de ancho, 4.7 de alto y 6.2 de fondo; la boca mira a +Z.
    La arana trepa bien solo por costados derechos y techos planos, y de un choque a otro se traba. Por eso el bloque es un
    prisma de ocho lados con la piedra labrada apenas, y los cuatro choques son ese mismo prisma cortado: por afuera no hay uniones"""
    m = Malla(); g, g2 = ruidos(1.9, 13), ruidos(.6, 17); k = np.random.default_rng(4); H, W, Z0, Z1, C = 4.7, 4.8, -3.2, 3.0, 1.8; B = 2.35
    planos = [(1, 0, W), (-1, 0, W), (0, 1, Z1), (0, -1, -Z0)]+[(sx/2**.5, sz/2**.5, (W-C+(Z1 if sz > 0 else -Z0))/2**.5) for sx in (-1, 1) for sz in (-1, 1)]
    S = np.array([(x+k.uniform(-.4, .4), y+k.uniform(-.3, .3), z+k.uniform(-.4, .4)) for y in (.5, 2.1, 3.7) for x in np.linspace(-4.4, 4.4, 5) for z in np.linspace(-2.9, 2.7, 4)]); sale = k.uniform(-.13, .07, len(S)); tono = k.integers(0, 3, len(S))
    def f(x, y, z):
        x, y, z = np.broadcast_arrays(*(np.asarray(v, float) for v in (x, y, z)))
        q = [np.maximum(a*x+b*z-c+.45, 0) for a, b, c in planos]+[np.maximum(y-H+.45, 0)]; lleno = np.maximum.reduce([a*x+b*z-c for a, b, c in planos]+[y-H])
        d = np.where(lleno > -.45, np.sqrt(np.maximum.reduce(q[:-1])**2+q[-1]**2)-.45, lleno)     # el canto de arriba, redondeado
        f1, f2, cual = np.full(x.shape, 99.), np.full(x.shape, 99.), np.zeros(x.shape, int)            # cada piedra, y la junta entre dos
        for i, (a, b, c) in enumerate(S):
            e = np.sqrt((x-a)**2+((y-b)*1.15)**2+(z-c)**2); cerca = e < f1; f2 = np.where(cerca, f1, np.minimum(f2, e)); cual = np.where(cerca, i, cual); f1 = np.where(cerca, e, f1)
        d = d+sale[cual]*np.clip((f2-f1)/.4, 0, 1)+.40*np.clip(1-(f2-f1)/.55, 0, 1)**1.6+.05*g(x, y, z)+.03*g2(x, y, z)
        hueco = np.sqrt((x/2.35)**2+(np.maximum(y, 0)/3.45)**2.4)-1
        d = np.maximum(d, -np.maximum(hueco*1.9+.10*np.clip(1.2-z, 0, 3), -2.3-z))
        return np.maximum(d, -.25-y)
    m.campo(f, (-5.1, -.4, -3.5), (5.1, 5., 3.3), .13, 'roca_cueva', 7000)
    # cada piedra, de su tono
    m.mats += ['roca_cueva_clara', 'roca_cueva_oscura']; c = np.array([m.V[0][list(q)].mean(0) for q in m.F])
    m.M = tono[np.argmin((((c[:, None]-S)*[1, 1.15, 1])**2).sum(2), 1)].tolist()
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=1, radius=1); I = np.array([v.co for v in bm.verts]); T = [tuple(v.index for v in q.verts) for q in bm.faces]; bm.free()
    for x, z0, q in ((-3.7, 3.2, .5), (-4.6, 2.4, .36), (3.5, 3.3, .42), (4.5, 2.5, .55), (5.0, -.6, .4), (-5.0, .3, .48), (-4.2, -2.6, .5), (1.2, -3.4, .4), (-1.4, -3.5, .5), (4.0, -2.7, .42), (-2.9, 3.6, .24), (4.2, 3.4, .2)):   # piedras sueltas al pie, sin choque
        m.sumar(I*(1+k.uniform(-.17, .17, (12, 1)))*[q*1.25, q*.8, q]+[x, q*.3, z0], T, k.choice(['roca_cueva', 'roca_cueva_clara', 'roca_cueva_oscura']))
    m.caja((-2.2, -.05, -2.36), (2.2, 3.3, -2.2), 'negro', bis=.01)
    def z(q):
        """hasta donde sale la piedra en ese lugar"""
        s = np.arange(3.9, -2., -.05); v = f(np.full(len(s), q[0]), np.full(len(s), max(q[1], .05)), s); i = np.argmax(v < 0); return s[i] if v[i] < 0 else None
    cuello(m, lambda a, s: (2.42*s*cos(a), 3.5*s*max(sin(a), 0)**.85), z, k)
    for a, b in (((-2.5, 2.6, 2.9), (-3.9, .03, 4.6)), ((2.6, 2.4, 2.9), (4.2, .03, 4.3)), ((-3.6, 3.2, 2.1), (-5.7, .03, 2.9)), ((3.6, 3.1, 2.1), (5.8, .03, 2.4))): hilo(m, a, b, .04, .25)
    def corte(xs, y0, y1): return np.array([(x, y, z) for x, z in xs for y in (y0, y1)])
    lado = lambda s: [(s*B, Z1), (s*(W-C), Z1), (s*W, Z1-C), (s*W, Z0+C), (s*(W-C), Z0), (s*B, Z0)]
    m.guardar(SALIDA+'/madriguera', [corte(lado(-1), -.5, H), corte(lado(1), -.5, H), corte([(-B, Z0), (B, Z0), (-B, -2.3), (B, -2.3)], -.5, H), corte([(-B, Z1), (B, Z1), (-B, -2.3), (B, -2.3)], 3.5, H)])


def grilla(m, P, mat, hacia):
    """una tela de puntos P[i][j] que mira para el punto "hacia" """
    P = np.asarray(P, float); a, b = P.shape[:2]; V = P.reshape(-1, 3); F = []
    for i in range(a-1):
        for j in range(b-1):
            for t in (((i, j), (i+1, j), (i+1, j+1)), ((i, j), (i+1, j+1), (i, j+1))) if (i+j) % 2 else (((i, j), (i+1, j), (i, j+1)), ((i+1, j), (i+1, j+1), (i, j+1))):
                t = [u*b+v for u, v in t]; p = V[t]; n = np.cross(p[1]-p[0], p[2]-p[0])
                if np.linalg.norm(n) < 1e-6: continue
                F.append(t if n@(np.asarray(hacia)-p.mean(0)) > 0 else t[::-1])
    m.sumar(V, F, mat)


def sala():
    """redonda, con el centro en 0,0. El material "cascara" se ve solo desde adentro"""
    m = Malla(); g, g2 = ruidos(3.2, 23), ruidos(1.1, 29); ojo = (0, 4., 0)
    bulto_en = lambda x, y, z: .22+.30*float(g(x, y, z))+.13*float(g2(x, y, z))     # para afuera, asi el choque queda apenas adelante
    ys = np.r_[np.linspace(0, ALTO-1.7, 14), [ALTO-1.0, ALTO-.45, ALTO-.1]]; entra = np.r_[np.zeros(14), [.3, .8, 1.5]]; A = np.linspace(0, 2*pi, 181)
    def pared(a, y, e): q = R-e+bulto_en(R*cos(a), y, R*sin(a)); return (q*cos(a), y-(.3 if y == 0 else 0), q*sin(a))
    curva = [[pared(a, y, e) for y, e in zip(ys, entra)] for a in A[:-1]]; curva.append(curva[0]); grilla(m, curva, 'cascara', ojo)
    def techo(a, r): x, z = r*cos(a), r*sin(a); return (x, ALTO+.12+max(-.1, .5*float(g(x, 3, z))+.16*float(g2(x, 1, z))), z)
    T = [[c[-1]]+[techo(a, r) for r in np.linspace(R-2.4, .01, 18)] for a, c in zip(A[:-1:2], curva[:-1:2])]; T.append(T[0]); grilla(m, T, 'cascara', ojo)
    # el piso: tierra apisonada
    grilla(m, [[(x, -.03+.03*float(g2(x, 0, z)), z) for z in np.linspace(-R-1, R+1, 45)] for x in np.linspace(-R-1, R+1, 45)], 'piso_cueva', (0, 500, 0))
    # estalactitas contra la pared, donde no molestan
    k = np.random.default_rng(31)
    for _ in range(54):
        a, r = k.uniform(0, 2*pi), k.uniform(R-5.5, R-1.2); L, q = k.uniform(.7, 2.3), k.uniform(.2, .45); x, z = r*cos(a), r*sin(a); dx, dz = k.uniform(-.1, .1, 2)
        m.tubo([(x+dx*t, ALTO+.35-(L+.35)*t, z+dz*t) for t in (0, .25, .55, .8, 1)], lambda i, w: q*(1.5, 1., .62, .34, .04)[i], 'cascara', 6)
    n = 36; b = np.linspace(0, 2*pi, n+1); f = 1/cos(pi/n)
    # cada pared sigue medio metro por atras de la vecina: si terminan justo juntas queda un pelo de luz, y la arana se trepa al canto y sale
    sigue = lambda i, s: .5*s*np.array([-sin(b[i]+pi/n), 0, cos(b[i]+pi/n)])
    choques = [np.array([np.array([r*cos(b[i+j]), y, r*sin(b[i+j])])+sigue(i, 2*j-1) for j in (0, 1) for r in (R*f, R*f+2) for y in (-1, ALTO+1)]) for i in range(n)]
    choques += [bloque((-R-2, ALTO, -R-2), (R+2, ALTO+2, R+2)), bloque((-R-2, -2, -R-2), (R+2, 0, R+2))]
    m.guardar(SALIDA+'/sala', choques)


def salida():
    """el tunel que vuelve al terrario: rocas contra la pared y la luz del dia al fondo. La pared en z=0, mira a -Z"""
    m = Malla(); g, g2 = ruidos(1.5, 3), ruidos(.55, 9); k = np.random.default_rng(8)
    rocas = [(k.uniform(-.3, .3), k.uniform(-.3, .3), *r) for r in ((-2.9, .7, 1.1), (2.9, .8, 1.15), (-2.9, 2.3, .95), (2.85, 2.5, .9), (-1.9, 3.7, .9), (1.8, 3.75, .95), (0, 4.2, .95), (-3.7, .3, .6), (3.8, .35, .65))]
    def f(x, y, z):
        d = np.full(np.shape(x), 9.)
        for q0, q1, bx, by, r in rocas:
            u, w = x-bx+q0*(y-by), y-by+q1*(x-bx); d = suave(d, np.maximum(np.maximum(np.abs(u)*.92, np.abs(w)*1.1), np.maximum(np.abs(z)*1.05, (np.abs(u)+np.abs(w)+np.abs(z))*.62))-r*.9, .3)
        d = d+.08*g(x, y, z)+.05*g2(x, y, z); hueco = np.sqrt((x/2.0)**2+(np.maximum(y, 0)/3.2)**2.4)-1
        return np.maximum(np.maximum(np.maximum(d, -hueco*1.8), -.25-y), z-.6)
    m.campo(f, (-5, -.4, -1.6), (5, 5.6, .8), .14, 'roca_cueva', 2600)
    A = np.linspace(0, pi, 20); m.sumar([(0, 0, .02)]+[(2.3*cos(a), 3.5*sin(a)**.85 if sin(a) > 0 else 0, .02) for a in A], [(0, i+1, i+2) for i in range(19)], 'lumbre')
    def z(q):
        s = np.arange(-1.5, .6, .05); v = f(np.full(len(s), q[0]), np.full(len(s), max(q[1], .05)), s); i = np.argmax(v < 0); return -s[i] if v[i] < 0 else None
    n0 = len(m.V); cuello(m, lambda a, s: (2.06*s*cos(a), 3.25*s*max(sin(a), 0)**.85), z, k, 1.6, 3)
    for i in range(n0, len(m.V)): m.V[i] = m.V[i]*[1, 1, -1]
    ini = sum(1 for x in m.M if m.mats[x] != 'seda'); m.F[ini:] = [t[::-1] for t in m.F[ini:]]
    m.guardar(SALIDA+'/salida', [bloque((-4, 0, -.95), (-2.1, 3.3, 0)), bloque((2.1, 0, -.95), (4, 3.3, 0)), bloque((-3, 3.4, -.8), (3, 5, 0))])


def adornos():
    """telas en los rincones de arriba, bichos envueltos que cuelgan, piedritas y la tela del piso. No chocan"""
    m = Malla(); k = np.random.default_rng(12); lugar = lambda a, r, y: np.array([r*cos(a), y, -r*sin(a)])
    for a0, an, y0, y1 in ((.10, .42, 5.2, 10.2), (.98, .36, 6.8, 10.4), (1.82, .36, 6.6, 10.4), (2.64, .42, 5.0, 10.2), (3.6, .4, 5.6, 10.3), (4.15, .3, 6.8, 10.2), (5.02, .3, 6.6, 10.2), (5.6, .42, 5.2, 10.2)):   # telas de rincon, tirantes y aros
        c = lugar(a0+an/2, R-2.1, (y0+y1)/2+.5); B = [lugar(a0+an/2+an*.62*cos(t), R-.25, (y0+y1)/2+(y1-y0)/2*sin(t)) for t in np.linspace(0, 2*pi, 11)[:-1]]
        for b in B: hilo(m, c, b, .035)
        for v in (.22, .4, .58, .77):
            for i in range(10): hilo(m, c+(B[i]-c)*v, c+(B[(i+1) % 10]-c)*v, .026, -.02 if v < .3 else .10*v, 4)
    for a, r, L, e in ((.30, 17.4, 4.2, 1.), (.42, 18.8, 5.4, .75), (2.78, 17.8, 4.6, .95), (2.62, 18.9, 3.4, .7), (1.13, 19.2, 3.0, .62), (3.5, 18.2, 4.4, .9), (4.0, 18.9, 3.2, .65), (5.4, 18.4, 5., .8), (5.95, 18.8, 3.4, 1.)):         # bichos envueltos
        p = lugar(a, r, ALTO-L); hilo(m, p+[0, .8*e, 0], p+[0, L+.2, 0], .05); C = [p+[0, (.95-1.9*t)*e, 0] for t in np.linspace(0, 1, 10)]
        m.tubo(C, lambda i, w: max(.05, sin(pi*(i+.25)/9.6)**.7*.62*e*(1.08-.03*i)), 'seda_vieja', 12, cerrar=(True, True))
        for j in range(5):
            y = (.6-1.15*j/4)*e; q = .62*e*(sin(pi*((.95*e-y)/(1.9*e)*9+.25)/9.6)**.7)*1.04
            m.tubo([p+[q*cos(w), y+.16*e*sin(w+j*2), q*sin(w)] for w in np.linspace(0, 2*pi, 15)], lambda i, w: .035, 'seda', 5)
    # la tela del piso: rayos desde el medio de la sala y vueltas
    c = np.array([0, .035, 0]); A = np.linspace(0, 2*pi, 21); D = [np.array([cos(a), 0, -sin(a)]) for a in A]; an = .05
    def cinta(a, b): t = b-a; s = np.array([-t[2], 0, t[0]]); s *= an/np.linalg.norm(s); m.sumar([a-s, a+s, b+s, b-s], [(0, 1, 2, 3) if np.cross(2*s, b-a)[1] > 0 else (3, 2, 1, 0)], 'seda_piso')
    for d in D[:-1]: cinta(c, c+d*k.uniform(10.2, 12.2))
    for r in (1.8, 3.5, 5.3, 7.4, 9.8):
        for d, e in zip(D[:-1], D[1:]): q = (d+e)/2*r*.955; cinta(c+d*r, c+q); cinta(c+q, c+e*r)
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=1, radius=1); I = np.array([v.co for v in bm.verts]); T = [tuple(v.index for v in f.verts) for f in bm.faces]; bm.free()
    for _ in range(170):                                                      # piedritas contra la pared
        r0 = min(k.gamma(2.2, .09)+.07, .55); a = k.uniform(0, 2*pi); p = lugar(a, R-.3-abs(k.normal(0, .8)), r0*.25)
        if abs(p[0]) < 3 and p[2] > 0: continue
        m.sumar(I*(1+k.uniform(-.17, .17, (12, 1)))*[r0*k.uniform(.9, 1.4), r0*.7, r0]+p, T, k.choice(['canto_gris', 'canto_gris_oscuro']))
    m.guardar(SALIDA+'/adornos')


for p in PIEZAS or ('madriguera', 'sala', 'salida', 'adornos'): globals()[p]()
