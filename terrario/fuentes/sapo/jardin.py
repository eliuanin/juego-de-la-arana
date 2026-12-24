"""El jardin de templo donde pelea el sapo: penones, torii, faroles, troncos, bambu, arce, pino...
Uso: python jardin.py juego/terrarios/sapo [pieza ...]   (sin piezas, las hace todas)
Mismas herramientas y ejes (Godot, Y arriba) que ../escorpion/modelos.py. Cada .glb trae adentro su choque, sacado de
la misma forma que se ve; lo blando (hojas, helechos, sogas finas) no lleva. Donde va cada pieza: arena_estanque.tscn."""
import os, sys
SALIDA, PIEZAS = sys.argv[1], sys.argv[2:]
sys.argv[1:] = [SALIDA, SALIDA]
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'escorpion'))
from adornos import *
from adornos import lerp, giro_y, bola, torno, soga, papelitos, borla, tubo_choque
X, Z = 48., 32.                              # medio ancho y medio fondo de esta pecera
R2 = 2**.5
def guardar(m, n, *a, **k): m.guardar(SALIDA+'/'+n, *a, **k)
def prisma(r, y0, y1, n=8, giro=AFINA, c=(0, 0)): return np.array([(c[0]+r*cos(a), y, c[1]+r*sin(a)) for a in giro+np.arange(n)*2*pi/n for y in (y0, y1)])
def bloque(a, b): return np.array([(x, y, z) for x in (a[0], b[0]) for y in (a[1], b[1]) for z in (a[2], b[2])], float)


# ---- piedra
def flecos(m, P, k, largo=(.25, .7), paso=.17):
    """musgo que cuelga del borde P (linea de puntos)"""
    P = np.asarray(P, float); L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]; s = np.arange(0, L[-1], paso)
    Q = np.c_[[np.interp(s, L, P[:, i]) for i in range(3)]].T
    for a, b in zip(Q[:-1], Q[1:]):
        if k.random() < .72: m.sumar([a, b, lerp(a, b, k.uniform(.2, .8))-[0, largo[0]*.4+(largo[1]-largo[0]*.4)*k.random()**2, 0]], [(0, 1, 2)], 'musgo_fleco')
def rincones():
    """las cuatro rocas de las esquinas, en dos escalones; el rincon del vidrio en 0,0 hacia +X +Z"""
    for i, (L, H) in enumerate(((9.19, 3.), (8.49, 2.4), (10.6, 5.), (9.54, 3.8))):
        m = Malla(); g, g2, g3 = ruidos(2.1, 21+i), ruidos(.7, 31+i), ruidos(3.4, 41+i); atras, bajo = L*.70, H*.52
        def f(x, y, z):
            q = (x+z); n = .30*g(x, y*.7, z)+.10*g2(x, y, z)+.12*capas(y, 5+i, 1.3); ab = .16*np.clip(1-y/H, 0, 1)
            a = np.maximum((q-atras)/R2-ab+n*1.3, y-H); b = np.maximum((q-L)/R2-ab+n*1.3, y-bajo-.10*g3(x, 0*y, z))
            return np.maximum(np.maximum(np.minimum(a, b), -.4-y), np.maximum(.02-x, .02-z))
        m.campo(f, (-.2, -.6, -.2), (L+.8, H+.2, L+.8), .17, 'roca_musgo', 2400)
        t = lambda l, y1: np.array([(x, y, z) for x, z in ((.02, .02), (l, .02), (.02, l)) for y in (-.4, y1)])
        guardar(m, f'rincon_{i+1}', [t(atras, H), t(L, bajo)])
def penones():
    """las piedras para trepar: una sola pieza parada, con el techo plano y musgo. El centro en 0,0"""
    for n, H, r, sem in (('penon_i', 9., 2.85, 3), ('piedra_i', 4.4, 2.6, 8), ('penon_d', 7.4, 2.9, 14), ('piedra_d', 3.8, 2.3, 19)):
        m = Malla(); g, g2, g3 = ruidos(2.3, sem), ruidos(.8, sem+1), ruidos(5., sem+2); k = np.random.default_rng(sem); cara = np.sort(np.linspace(0, 2*pi, 7, endpoint=False)+k.uniform(-.28, .28, 7)); lejos = r*k.uniform(.90, 1.0, 7)
        def f(x, y, z):
            ab = .30*np.clip(1-y/H, 0, 1)**1.5-.45*np.clip((y-H+.9)/.9, 0, 1)**2+.12*capas(y, sem, 1.9)
            d = np.max(np.stack([x*cos(a)+z*sin(a)-l for a, l in zip(cara, lejos)]), 0)-ab
            grieta = np.minimum(np.abs(np.sin(np.arctan2(z, x)*1.5+g3(x, y*.5, z)*2+sem))*3, 1)
            d = d+.34*g(x, y*.55, z)+.12*g2(x, y, z)+.22*(1-grieta)
            return np.maximum(np.maximum(d, y-H), -.4-y)
        m.campo(f, (-r-1, -.6, -r-1), (r+1, H+.2, r+1), .17, 'roca_musgo', 3000 if H > 5 else 1900); V = m.V[0]
        k2 = np.random.default_rng(sem+5); A = V[(V[:, 1] > H-.9) & (V[:, 1] < H-.25)]; w = np.arctan2(A[:, 2], A[:, 0]); borde = []
        for a in np.linspace(0, 2*pi, 31):
            c = A[np.abs((w-a+pi) % (2*pi)-pi) < .22]
            if len(c): borde.append((cos(a)*(np.hypot(c[:, 0], c[:, 2]).max()+.03), H-.28, sin(a)*(np.hypot(c[:, 0], c[:, 2]).max()+.03)))
        flecos(m, borde, k2, (.3, 1.1))
        if n == 'penon_i':                                    # piedra sagrada: la soga trenzada y sus papeles
            y0 = 5.9; B = V[np.abs(V[:, 1]-y0) < .5]; w = np.arctan2(B[:, 2], B[:, 0]); rad = lambda a: np.percentile(np.hypot(B[:, 0], B[:, 2])[np.abs((w-a+pi) % (2*pi)-pi) < .35], 90)+.10
            A = np.linspace(0, 2*pi, 90); Rr = np.array([rad(a) for a in A]); Rr[-1] = Rr[0]; C = np.c_[Rr*np.cos(A), y0-.22*np.abs(np.sin(A*2)), Rr*np.sin(A)]; soga(m, C, .24, 1.1)
            for a in np.arange(6)*pi/3+.5: q = rad(a)+.16; papelitos(m, (q*cos(a), y0-.30, q*sin(a)), 1.25, (-sin(a), 0, cos(a)))
        guardar(m, n, [cuerpo(V, H)])
def cuerpo(V, H):
    """el prisma derecho de ocho lados que mejor copia la piedra, de abajo del piso hasta el techo: cada lado va a la
    altura media de la cara que mira para ahi"""
    from scipy.spatial import HalfspaceIntersection
    P = V[(V[:, 1] > .7) & (V[:, 1] < H-.7)][:, [0, 2]]; w = np.arctan2(P[:, 1], P[:, 0]); mejor = None
    for giro in np.linspace(0, pi/4, 13)[:-1]:
        A = giro+np.arange(8)*pi/4; N = np.c_[np.cos(A), np.sin(A)]; D = np.array([np.percentile(P[np.abs((w-a+pi) % (2*pi)-pi) < pi/7]@n, 55) for a, n in zip(A, N)])
        borde = np.min(D/np.maximum(np.cos((w[:, None]-A+pi) % (2*pi)-pi), 1e-3)+1e3*(np.cos(w[:, None]-A) <= .01), 1); e = np.percentile(np.abs(np.hypot(*P.T)-borde), 80)
        if mejor is None or e < mejor[0]: mejor = (e, N, D)
    e, N, D = mejor; Q = HalfspaceIntersection(np.c_[N, -D], np.zeros(2)).intersections; return np.array([(x, y, z) for x, z in Q for y in (-.4, H)])


def repisas_musgo():
    """salientes de los vidrios (caja de 5 x .4 x 2.8, el techo en y=.2, la pared en -Z)"""
    for i, n in enumerate('abc'):
        m = Malla(); sem = 51+i; g, g2 = ruidos(1.2, sem), ruidos(.5, sem+3); k = np.random.default_rng(sem); cx = k.uniform(-.6, .6); prof = k.uniform(.9, 1.2)
        def f(x, y, z):
            d = caja_r(x, y, z, (0, -.01, -.5), (2.5, .22, 1.9), .07)+np.clip(.17*g(x, 0*y, z)+.05*g2(x, y, z)+.10*(y < -.02), -.04, .2)
            t = np.clip(-y/prof, 0, 1); q = np.maximum(np.abs(x-cx*t*1.3)-2.3*(1-.5*t)+.2*g(x, y, z), z+1.42-(1.5*(1-t)+.3+.12*g2(x, y, z)))
            return np.maximum(np.maximum(np.minimum(d, np.maximum(q*.7, -prof-y)), y-.2), -1.42-z)
        m.campo(f, (-2.6, -2.4, -1.6), (2.6, .3, 1.6), .1, 'roca_musgo', 1000); V = m.V[0]
        flecos(m, [(-2.42, .1, -1.3), (-2.42, .1, 1.3), (2.42, .1, 1.3), (2.42, .1, -1.3)], k)
        a, b = V[(V[:, 1] < -.27) & (V[:, 1] > -prof*.6) & (V[:, 2] < .7)], V[V[:, 1] < -prof*.5]
        guardar(m, f'repisa_{n}', [bulto(p, 0, 93., lados=4) for p in (a, b)])


# ---- madera
def manto(m, xs, z0, z1, alto, k, eje, sem):
    """alfombra de musgo sobre un tronco: contorno desparejo que cuelga de los costados. eje(x, z, y) -> punto"""
    n = len(xs); M = 7; g = ruidos(.9, sem); V = []
    for i, x in enumerate(xs):
        s = sin(pi*i/(n-1))**.35; a, b = z0*s*(1+.28*float(g(x, 0., 1.))), z1*s*(1+.28*float(g(x, 3., 5.)))
        for j in range(M): z = lerp(a, b, j/(M-1)); V.append(eje(x, z, alto(z)+.055*(0 < i < n-1 and 0 < j < M-1)-.03*(j in (0, M-1))))
    F = [(i*M+j, i*M+j+1, (i+1)*M+j+1, (i+1)*M+j) for i in range(n-1) for j in range(M-1)]
    q = np.cross(np.array(V[M+3])-V[3], np.array(V[4])-V[3]); m.sumar(V, F if q[1] < 0 else [f[::-1] for f in F], 'musgo_manto', [(V[v][0]*.16, V[v][2]*.16) for f in F for v in f])
    for j in (0, M-1): flecos(m, V[j::M], k, (.2, .75))
def rama():
    """tronco caido que cruza un rincon, a lo largo de X: 24.13 x .9 x 2.6, el centro en 0"""
    m = Malla(); L = 24.1274/2; g, g2 = ruidos(3., 61), ruidos(.8, 62); k = np.random.default_rng(61); xs = np.linspace(-L, L, 60)
    def R(i, a):
        c, s = cos(a), sin(a); e = (abs(c)**3.2+abs(s)**3.2)**(-1/3.2); b = 1+.05*g(np.array(xs[i]), c*2, s*2)+.02*sin(a*7+xs[i]*.6)
        return 1.3*e*b, .45*e*(b if s < .3 else 1)
    m.tubo(np.c_[xs, 0*xs, 0*xs], R, 'corteza_humeda', 22, ('corte', 'corte'), (1/11, 1))
    for x, l, al, w, r in ((-7.5, 1, -.5, 1.4, .30), (-1.5, -1, -.35, 1.1, .24), (5.5, 1, -.6, 1.5, .32), (9, -1, -.4, 1.1, .25)):
        t = np.linspace(0, 1, 6)[:, None]; P = np.array([x, -.1, l*.95])+t*np.array([.5*w, al*w, l*w])+t**2*np.array([.25, .1, 0]); m.tubo(P, lambda i, a: r*(1.3-.6*i/5)*(1+.1*sin(a*3)), 'corteza_humeda', 8, (None, 'corte'), (.12, .35))
    for a, b, s in ((-10.6, -5.6, 1), (-3.4, 3.0, 2), (5.4, 11, 3)): manto(m, np.linspace(a, b, 16), -1.12, 1.18, lambda z: .45*(1-max(0, abs(z)/1.32-.72)**2*4.2), k, lambda x, z, y: (x, y, z), s)
    hongos(m, k, [(x, -.05, l*1.26, l) for x, l in ((-4.6, 1), (-4.1, 1), (-3.8, 1), (3.9, -1), (4.4, -1), (7.4, 1), (7.9, 1))])
    a = np.linspace(0, 2*pi, 12, endpoint=False)+pi/12; guardar(m, 'rama', [np.array([(x, .45*np.sign(sin(w))*min(1, abs(sin(w))*1.35), 1.3*np.sign(cos(w))*min(1, abs(cos(w))*1.12)) for x in (-L, L) for w in a])])
def hongos(m, k, donde):
    """repisitas de hongo en un costado de madera"""
    for x, y, z, l in donde:
        r = k.uniform(.22, .40); y += k.uniform(-.18, .18); a = np.linspace(0, pi, 8); V = [(x+r*cos(w), y, z+l*r*.9*sin(w)-l*.06) for w in a]+[(x+r*.5*cos(w), y+.13, z+l*r*.45*sin(w)-l*.06) for w in a]+[(x, y-.09, z-l*.06)]
        F = [(i, i+1, 9+i, 8+i) for i in range(7)]+[(i+1, i, 16) for i in range(7)]+[tuple(range(8, 16))]; m.sumar(V, F if l > 0 else [f[::-1] for f in F], 'hongo')
def medio(m, L, k, sem, tapas=True):
    """medio tronco con la cara plana arriba (y=0), a lo largo de Z: 3 de ancho, 1.2 de hondo. Devuelve el choque"""
    n = max(8, int(L/1.1)); zs = np.linspace(-L/2, L/2, n); N = 13; g = ruidos(1.6, sem); per = lambda a, b: (1.5*cos(a), -.22*(1 if 0 < a < pi else 0)-.98*sin(a)*b)
    V = [((per(a, 1+.07*g(np.array(z), cos(a)*1.5, sin(a)*1.5))[0]), per(a, 1+.07*float(g(z, cos(a)*1.5, sin(a)*1.5)))[1] if 0 < j < N-1 else 0, z) for z in zs for j, a in enumerate(np.linspace(0, pi, N))]
    F = [(i*N+j, i*N+j+1, (i+1)*N+j+1, (i+1)*N+j)[::-1] for i in range(n-1) for j in range(N-1)]; UV = [(zs[v//N]/11, (v % N)/(N-1)*.5) for f in F for v in f]; m.sumar(V, F, 'corteza_humeda', UV); V = np.array(V)
    m.sumar(np.r_[V[::N], V[N-1::N]], [(i, i+1, n+i+1, n+i) for i in range(n-1)], 'tabla_vieja', [p for i in range(n-1) for p in ((zs[i]/5, 0), (zs[i+1]/5, 0), (zs[i+1]/5, .9), (zs[i]/5, .9))])
    for i0, d in ((0, 0), ((n-1)*N, 1)): f = tuple(range(N)); u = [(.5+p[0]/1.5*.46, .5-p[1]/1.2*.46) for p in V[i0:i0+N]]; m.sumar(V[i0:i0+N], [f[::-1] if d else f], 'corte', u[::-1] if d else u)
    return np.array([(*per(a, 1), z) if 0 < j < 8 else (1.5*cos(a), 0, z) for z in (-L/2, L/2) for j, a in enumerate(np.linspace(0, pi, 9))])
def puentes():
    """los dos troncos partidos que van de cada penon a la pared"""
    for n, L, sem in (('puente_i', 14.893, 71), ('puente_d', 22.2623, 75)):
        m = Malla(); k = np.random.default_rng(sem); c = medio(m, L, k, sem); q = 2 if L < 16 else 3
        for i in range(q): z = lerp(-L/2, L/2, (i+.5)/q)+k.uniform(-.5, .5); l = L/q*k.uniform(.30, .38); s = k.choice([-1, 1]); manto(m, np.linspace(z-l, z+l, 12), -1.52 if s > 0 else -.7, 1.52 if s < 0 else .7, lambda x: 0, k, lambda a, b, y: (b, y, a), sem+i)
        hongos_z = Malla(); hongos(hongos_z, k, [(k.uniform(-L*.4, L*.4), -.55, l*1.32, l) for l in (1, -1, 1, 1)])
        for V in hongos_z.V: V[:, [0, 2]] = V[:, [2, 0]]
        m.sumar(np.concatenate(hongos_z.V), [f[::-1] for f in hongos_z.F], 'hongo'); guardar(m, n, [c])
def colgante():
    """medio tronco de 10 colgado del techo por dos sogas de 4.2. Las sogas frenan solo al sapo: su choque va en la escena"""
    m = Malla(); k = np.random.default_rng(81); c = medio(m, 10., k, 81)
    for z0, z1, a, b in ((-3.2, .4, -1.52, .5), (.6, 3.3, -.6, 1.52)): manto(m, np.linspace(z0, z1, 9), a, b, lambda x: 0, k, lambda p, q, y: (q, y, p), 82)
    for z in (-4.2, 4.2):
        for d in (-.2, 0, .2): t = np.linspace(0, pi, 14); soga(m, np.c_[1.58*np.cos(t), -.2-1.05*np.sin(t), 0*t+z+d+.001*t], .13, 1.8); soga(m, [(x, .06, z+d) for x in np.linspace(-1.55, 1.55, 8)], .13, 1.8)
        soga(m, [(0, y, z) for y in np.linspace(0, 4.25, 16)], .15, 1.2); bola(m, (0, .16, z), (.34, .22, .34), 'soga'); papelitos(m, (1.62, -.3, z), .9, (0, 0, 1)); papelitos(m, (-1.62, -.3, z), .9, (0, 0, 1))
    guardar(m, 'colgante', [c])


# ---- lo del templo
def torii():
    m = Malla()                                               # un poste, con el pie negro. La base en 0
    m.tubo([(0, y, 0) for y in np.linspace(-.3, 12.2, 9)], lambda i, w: .83-.05*i/8, 'laca_torii', 16, uv=(.10, .5)); torno(m, [(.86, 1.75), (1.0, 1.62), (1.0, 1.24), (1.15, 1.16), (1.18, -.3)], 'negro_laca', 16)
    m.tubo([(0, y, 0) for y in (11.5, 11.65, 12.1)], lambda i, w: .98, 'negro_laca', 16, cerrar=(True, True)); guardar(m, 'torii_poste', [prisma(.83, -.3, 12.2, 12, 0), prisma(1.16, -.3, 1.2, 12, 0)])
    m = Malla(); m.caja((-10, -.5, -.5), (10, .5, .5), 'laca_torii', 8., .06)                      # la viga de abajo, el centro en 0
    for s in (-1, 1):
        m.caja((s*9.35, -.53, -.53), (s*10.04, .53, .53), 'negro_laca', bis=.04)
        for l in (-1, 1): m.sumar([(s*8.4-1.0, .5, l*.45), (s*8.4+1.0, .5, l*.45), (s*8.4+.86, .86, l*.45), (s*8.4-.86, .86, l*.45)], [(0, 1, 2, 3)], 'negro_laca')
    m.caja((-.75, .4, -.30), (.75, 2.35, .30), 'laca_torii')
    for l in (-1, 1): m.caja((-1.0, .1, l*.55), (1.0, 2.2, l*.72), 'negro_laca', bis=.04); m.caja((-.82, .26, l*.70), (.82, 2.04, l*.76), 'laton', bis=.02); tomoe(m, (0, 1.15, l*.775), .66, l)
    t = np.linspace(-1, 1, 60); gr = .13+.30*(1-t**2)**.8; C = np.c_[t*7.5, -.65-1.25*(1-t**2), 0*t+.1]; soga(m, C, gr, .8)
    for x in (-5, -1.75, 1.75, 5): papelitos(m, (x, -.95-1.25*(1-(x/7.5)**2), .32), 2.1)
    for x in (-3.4, 0, 3.4): borla(m, (x, -.95-1.25*(1-(x/7.5)**2), .1), 1.25)
    guardar(m, 'torii_viga', [bloque((-10, -.5, -.5), (10, .5, .5)), bloque((-1.0, .5, -.7), (1.0, 2.2, .7))])
    m = Malla(); n = 25; W = 12.0; xs = np.linspace(-W, W, n); cur = lambda x: 1.05*np.abs(x/W)**2.6; ch = []       # los dos travesanos de arriba, curvados. y=0 donde apoyan los postes
    for mat, y0, y1, g0, g1, e in (('laca_torii', 0, .78, .95, 1.05, .93), ('laca_oscura', .78, 1.06, 1.35, 1.45, .97), ('negro_laca', 1.06, 1.45, 1.70, 1.85, 1.0)):
        q = 5; V = [(x*e+np.sign(x)*(y-y0)*.25*(abs(x) > W-.1), cur(x)+y, z) for x in xs for y, z in ((y0, -g0), (y0, g0), (y1, g1), (y1+.16*(e == 1), 0), (y1, -g1))]; F = [(i*q+j, i*q+(j+1) % q, (i+1)*q+(j+1) % q, (i+1)*q+j)[::-1] for i in range(n-1) for j in range(q)]
        UV = [p for i in range(n-1) for j in range(q) for p in ((xs[i]/8, j/5), (xs[i], (j+1)/5), (xs[i+1]/8, (j+1)/5), (xs[i+1]/8, j/5))]; UV = [(xs[v//q]/8, (v % q)/5) for f in F for v in f]
        m.sumar(V, F+[tuple(range(q)), tuple(range((n-1)*q, n*q))[::-1]], mat, UV+[(0, 0)]*2*q)
    for a, b in ((0, 3), (3, 7), (7, 17), (17, 21), (21, 24)): ch.append(np.array([(xs[i], cur(xs[i])+y, z) for i in (a, b) for y, z in ((1.0, -1.78), (1.0, 1.78), (1.48, 1.78), (1.48, -1.78))])); ch.append(np.array([(xs[i]*.93, cur(xs[i])+y, z) for i in (a, b) for y in (0, 1.0) for z in (-1., 1.)]))
    guardar(m, 'torii_techo', ch)
def tomoe(m, c, r, l):
    """el remolino de tres gotas del tambor del sapo, en dorado contra negro"""
    n = 24; c = np.array(c); m.sumar([c+[r*1.15*cos(w), r*1.15*sin(w), 0] for w in np.linspace(0, 2*pi, n, endpoint=False)], [tuple(range(n))[::l]], 'negro_laca')
    for g in np.arange(3)*2*pi/3:
        t = np.linspace(0, 1, 9); A = [(cos(g+q*2.6)*r*(.50+.42*q), sin(g+q*2.6)*r*(.50+.42*q)) for q in t]; an = .30*r*(1-t)**.7; V = []
        for (x, y), w, q in zip(A, an, t): d = np.array([cos(g+q*2.6), sin(g+q*2.6)]); V += [c+[x-d[0]*w, y-d[1]*w, .01*l], c+[x+d[0]*w*.5, y+d[1]*w*.5, .01*l]]
        F = [(2*i, 2*i+1, 2*i+3, 2*i+2) for i in range(8)]; m.sumar(V, F, 'laton_plano')
def farol_sapo():
    """farol de piedra de templo, de 3.6, prendido: pie, columna, caja de luz y techo con puntas"""
    m = Malla(); g = pi/6; p = 'piedra_clara'
    torno(m, [(.02, .56), (.44, .54), (.52, .44), (.86, .36), (.95, .22), (.98, -.3)], p, 6, g); torno(m, [(.36, 1.72), (.32, 1.1), (.36, .5)], p, 12); torno(m, [(.44, 1.18), (.46, 1.1), (.44, 1.02)], p, 12)
    torno(m, [(.02, 2.04), (.84, 2.04), (.88, 1.94), (.80, 1.82), (.36, 1.62)], p, 6, g)
    for a in np.arange(6)*pi/3+g: d = np.array([cos(a), 0, sin(a)]); m.tubo([d*.62+[0, 2.0, 0], d*.62+[0, 2.80, 0]], lambda i, w: .10, p, 5)
    torno(m, [(.60, 2.84), (.60, 2.70)], p, 6, g); torno(m, [(.60, 2.16), (.60, 2.02)], p, 6, g); torno(m, [(.46, 2.80), (.48, 2.04)], 'lumbre', 6, g)
    A = np.arange(12)*pi/6; V = []                                      # techo de seis aguas: las puntas se levantan
    for r, y, u in ((.02, 3.42, 0), (.30, 3.34, 0), (.80, 3.02, .02), (1.24, 2.86, .16), (1.22, 2.74, .16), (.6, 2.80, 0)):
        for j, a in enumerate(A): e = j % 2 == 1; V.append((r*(1 if e else .866)*cos(a), y+(u if e else 0), r*(1 if e else .866)*sin(a)))
    m.sumar(V, [(i*12+j, (i+1)*12+j, (i+1)*12+(j+1) % 12, i*12+(j+1) % 12) for i in range(5) for j in range(12)], p); torno(m, [(.02, 3.86), (.09, 3.74), (.21, 3.56), (.19, 3.44), (.12, 3.36), (.2, 3.28)], p, 8)
    guardar(m, 'farol', [prisma(.95, -.3, .40, 6, g), prisma(.44, .40, 1.75, 6, g), prisma(.78, 1.75, 2.76, 6, g), np.r_[prisma(1.24, 2.76, 2.98, 6, g), prisma(.3, 3.3, 3.42, 6, g)]])
def altarcito():
    """altar de madera al pie del fondo: arriba se para la arana (6.5 x 2.8, el techo en y=.2, la pared en -Z, el piso en -2.6); adentro, una rana de piedra"""
    m = Malla(); c = 'laca_torii'; m.caja((-3.25, -.2, -1.4), (3.25, .2, 1.4), 'negro_laca', bis=.05); m.caja((-3.05, -.42, -1.4), (3.05, -.2, 1.2), 'laca_oscura', bis=.04); m.caja((-3.2, -2.9, -1.4), (3.2, -2.18, 1.35), 'laja_musgo', bis=.10)
    for x in (-2.75, -1.55, 1.55, 2.75): m.caja((x-.16, -2.2, .82), (x+.16, -.4, 1.12), c, bis=.03)
    m.caja((-3.0, -2.2, -1.41), (3.0, -.4, -.35), 'negro', bis=.01); m.caja((-2.9, -.78, .86), (2.9, -.52, 1.08), c, bis=.03)
    for s in (-1, 1): m.caja((s*2.9, -2.2, -.4), (s*2.7, -.4, .9), 'laca_oscura', bis=.02); reja(m, s*2.15)
    t = np.linspace(-1, 1, 26); soga(m, np.c_[t*1.5, -.62-.30*(1-t**2), 0*t+1.2], .07+.10*(1-t**2), 1.6)
    for x in (-.8, 0, .8): papelitos(m, (x, -.95, 1.26), .55)
    rana(m, (0, -2.2, .25), .72); k = np.random.default_rng(4); manto(m, np.linspace(-3.2, .6, 10), -1.35, .9, lambda z: .2, k, lambda x, z, y: (x, y, z), 9)
    guardar(m, 'altarcito', [bloque((-3.2, -2.9, -1.4), (3.2, -.2, 1.3))])
def reja(m, x):
    for d in (-.3, 0, .3): m.caja((x+d-.05, -2.2, .90), (x+d+.05, -.7, 1.0), 'laca_torii', bis=.01)
    for y in (-1.8, -1.3): m.caja((x-.5, y-.05, .92), (x+.5, y+.05, 1.0), 'laca_torii', bis=.01)
def rana(m, p, e):
    """rana de piedra sentada, mirando a +Z"""
    B = [((0, .62, -.1), (.66, .60, .72)), ((0, 1.12, .28), (.52, .36, .48)), ((-.28, 1.44, .36), (.19, .19, .19)), ((.28, 1.44, .36), (.19, .19, .19)), ((-.56, .32, -.1), (.30, .32, .52)), ((.56, .32, -.1), (.30, .32, .52)), ((-.40, .38, .52), (.16, .42, .18)), ((.40, .38, .52), (.16, .42, .18)), ((-.42, .06, .72), (.24, .08, .26)), ((.42, .06, .72), (.24, .08, .26))]
    def f(x, y, z):
        d = None
        for c, r in B: q = (np.sqrt(((x-c[0])/r[0])**2+((y-c[1])/r[1])**2+((z-c[2])/r[2])**2)-1)*min(r); d = q if d is None else suave(d, q, .10)
        return np.maximum(d, -y)
    q = Malla(); q.campo(f, (-1, -.1, -1), (1, 1.8, 1.1), .06, 'piedra_clara', 1100); m.sumar(q.V[0]*e+np.array(p), q.F, 'piedra_clara')
    for s in (-1, 1): bola(m, np.array(p)+np.array([s*.29, 1.46, .50])*e, .09*e, 'negro', 6, 3)
    a = np.linspace(-1.2, 1.2, 9); m.sumar([np.array(p)+np.array([.50*sin(w), 1.02+.04*cos(w*2)-h, .30+.50*cos(w)])*e for h in (0, .05) for w in a], [(i, i+1, 10+i, 9+i) for i in range(8)], 'negro')
    V = [np.array(p)+np.array([r*sin(w)*.62, .92-.62*q, .60+.24*cos(w)*1.05-.10*q*0+.05*q])*e for q in (0, .5, 1) for r in (1-.45*q,) for w in np.linspace(-1.1, 1.1, 7)]; m.sumar(V, [(i*7+j, i*7+j+1, i*7+j+8, i*7+j+7) for i in range(2) for j in range(6)], 'faja')
def puentecito():
    """puente rojo en arco sobre el arroyo, a lo largo de X: 6.4 x 3, un metro de alto en el medio"""
    m = Malla(); n = 13; xs = np.linspace(-3.2, 3.2, n); y = lambda x: .98*np.maximum(1-(x/3.25)**2, 0)
    for i in range(n-1): a, b = xs[i]+.02, xs[i+1]-.02; V = [(x, y(x)+h, z) for h in (0, -.14) for x, z in ((a, -1.42), (b, -1.42), (b, 1.42), (a, 1.42))]; m.sumar(V, [(3, 2, 1, 0), (4, 5, 6, 7)]+[(q, (q+1) % 4, 4+(q+1) % 4, 4+q) for q in range(4)], 'tabla_vieja', [((p[2])/5, (p[0]+3.2)/3) for f in [(3, 2, 1, 0), (4, 5, 6, 7)]+[(q, (q+1) % 4, 4+(q+1) % 4, 4+q) for q in range(4)] for p in [V[v] for v in f]])
    for s in (-1, 1):
        V = [(x, max(y(x)+h, -.1), s*z) for x in xs for h, z in ((.16, 1.36), (.16, 1.58), (-.34, 1.58), (-.34, 1.36))]; m.sumar(V, [(i*4+j, i*4+(j+1) % 4, (i+1)*4+(j+1) % 4, (i+1)*4+j)[::-s] for i in range(n-1) for j in range(4)], 'laca_torii', [(xs[v//4]/8, (v % 4)/4) for i in range(n-1) for j in range(4) for v in (i*4+j, i*4+(j+1) % 4, (i+1)*4+(j+1) % 4, (i+1)*4+j)[::-s]])
    ch = [np.array([(x, h, z) for x, h in ((a, -.2), (b, -.2), (a, float(y(a))), (b, float(y(b)))) for z in (-1.55, 1.55)]) for a, b in zip(xs[:-1:2], xs[2::2])]; guardar(m, 'puentecito', ch)


# ---- plantas
def bambues():
    """mata de bambu para un rincon del vidrio (0,0 hacia +X +Z). Las canas chocan juntas, como un solo poste; las hojas no"""
    for n, sem, H in (('bambu_a', 5, 14.2), ('bambu_b', 9, 11.8)):
        m = Malla(); k = np.random.default_rng(sem); P = []
        while len(P) < 9:
            p = k.uniform(.28, 1.95, 2)
            if p.sum() < 3.1 and all(np.hypot(*(p-q)) > .42 for q in P): P.append(p)
        for x, z in P:
            al = H*k.uniform(.68, 1); r = k.uniform(.13, .19); inc = k.uniform(-.012, .03, 2); nud = 1.5; q = int(al/nud); C = lambda y: np.array([x+inc[0]*y*y*.12, y, z+inc[1]*y*y*.12])
            ini = len(m.UV); m.tubo([C(y) for y in np.linspace(-.3, al, q+1)], lambda i, a: r*(1-.45*(i/q)**2), 'bambu', 7); m.UV[ini:] = [(j/7, 1-t) for i in range(q) for J in range(7) for t, j in ((0, J), (1, J), (1, J+1), (0, J+1))]
            for y in np.linspace(al*.42, al, 9):
                a = k.uniform(-.5, 2.07); d = np.array([cos(a), k.uniform(.0, .4), sin(a)]); b = C(y); L = k.uniform(.5, 1.3); m.tubo([b, b+d*L*.6, b+d*L], lambda i, w: .035, 'bambu_rama', 4)
                for _ in range(5):
                    e = b+d*L*k.uniform(.45, 1); w = a+k.uniform(-1.1, 1.1); h = np.array([cos(w), k.uniform(-.75, .1), sin(w)]); s = np.array([-sin(w), 0, cos(w)])*.10; l = k.uniform(.7, 1.15); m.sumar(np.maximum([e, e+h*l*.4+s, e+h*l, e+h*l*.4-s], [.03, -9, .03]), [(0, 1, 2, 3)], 'hoja_bambu' if k.random() < .7 else 'hoja_bambu_clara')
        guardar(m, n, [np.array([(x, y, z) for x, z in ((.02, .02), (2.05, .02), (2.05, 1.0), (1.0, 2.05), (.02, 2.05)) for y in (-.3, H*.86)])])
def copa(m, c, r, mat, sem, caras=420):
    """almohadon de hojas"""
    g, g2 = ruidos(r[0]*.55, sem), ruidos(r[0]*.22, sem+1); c = np.array(c, float); q = Malla()
    f = lambda x, y, z: (np.sqrt((x/r[0])**2+((y-.15*r[1])/np.where(y > 0, r[1], r[1]*.55))**2+(z/r[2])**2)-1)*min(r)+.30*r[1]*g(x, y, z)+.20*r[1]*g2(x, y, z)
    q.campo(f, [-v*1.25 for v in r], [v*1.25 for v in r], max(r)/11, mat, caras); m.sumar(q.V[0]+c, q.F, mat); return q.V[0]+c
def tronco_vivo(m, P, r0, r1, ch, mat='corteza_humeda'):
    P = np.array(P, float); n = len(P)-1; t = np.linspace(0, n, n*3+1); C = gaussian(np.c_[[np.interp(t, range(n+1), P[:, i]) for i in range(3)]].T); m.tubo(C, lambda i, a: lerp(r0, r1, i/(len(C)-1))*(1+.10*sin(a*3+i*.6)+.06*sin(a*5-i)), mat, 10, uv=(.14, .6))
    for i in range(n): a, b = C[i*3], C[min(i*3+3, len(C)-1)]; ch.append(tubo_choque((a, b), (lerp(r0, r1, i/n), lerp(r0, r1, (i+1)/n)), 6))
    return C
def gaussian(C):
    from scipy.ndimage import gaussian_filter1d
    return gaussian_filter1d(C, 1.1, axis=0, mode='nearest')
def raices(m, k, r, n=6):
    for a in np.linspace(0, 2*pi, n, endpoint=False)+k.uniform(0, .5, n): d = np.array([cos(a), 0, sin(a)]); L = r*k.uniform(1.7, 2.5); m.tubo([[0, r*1.1, 0], d*.45*L+[0, r*.45, 0], d*.8*L+[0, .05, 0], d*L+[0, -.3, 0]], lambda i, w: r*(.55, .42, .28, .1)[i], 'corteza_humeda', 7, uv=(.16, .4))
def arce():
    """arce rojo de 11 de alto. Chocan el tronco y las ramas gruesas; el follaje se atraviesa"""
    m = Malla(); k = np.random.default_rng(15); ch = []; raices(m, k, .85); T = tronco_vivo(m, [(0, -.3, 0), (.35, 1.6, .1), (-.15, 3.4, .35), (.25, 5.0, .1)], .80, .52, ch)
    for i, (p, r, c) in enumerate((([(.2, 4.6, .1), (1.7, 6.2, .3), (3.3, 7.2, .5)], .36, (3.0, 8.0, .4)), ([(.1, 4.7, .1), (-1.6, 6.0, .6), (-3.0, 7.3, 1.0)], .36, (-2.9, 7.9, .9)), ([(.2, 4.8, .1), (.3, 7.0, -.9), (.1, 9.0, -1.0)], .34, (.1, 9.8, -.8)), ([(.2, 4.5, .2), (.6, 5.9, 1.8), (.5, 6.6, 3.0)], .28, (.6, 7.0, 3.0)))):
        tronco_vivo(m, p, r, r*.45, ch); V = copa(m, c, ((2.7, 1.35, 2.4), (2.6, 1.3, 2.3), (2.9, 1.45, 2.5), (2.0, 1.0, 1.8))[i], 'arce', 90+i, 520); copa(m, np.array(c)+[k.uniform(-1.2, 1.2), -1.0, k.uniform(-1, 1)], (1.8, .7, 1.6), 'arce_oscuro', 95+i, 260)
        for v in V[k.integers(0, len(V), 46)]: hojita(m, v, k, .42, 'arce_hoja')
    guardar(m, 'arce', ch)
def hojita(m, p, k, r, mat, acostada=False):
    """hoja de arce de cinco puntas"""
    d = np.array([0, 1., 0]) if acostada else k.normal(0, 1, 3)+[0, .4, 0]; d /= np.linalg.norm(d); a = np.cross(d, [.3, .1, .9]); a /= np.linalg.norm(a); b = np.cross(d, a); g = k.uniform(0, 6.28)
    m.sumar([np.array(p)+(a*cos(g+w)+b*sin(g+w))*r*q for w, q in ((0, 1), (.42, .42), (.95, .86), (1.45, .36), (2.1, .6), (3.14, .3), (-2.1, .6), (-1.45, .36), (-.95, .86), (-.42, .42))], [tuple(range(10))], mat)
def pino():
    """pino de jardin podado en nubes, inclinado"""
    m = Malla(); k = np.random.default_rng(25); ch = []; raices(m, k, .8); tronco_vivo(m, [(0, -.3, 0), (.9, 1.7, .2), (.5, 3.4, .0), (-.9, 4.9, .2), (-.6, 6.6, .3), (.3, 8.2, .1)], .78, .24, ch)
    for i, (p, r, c, q) in enumerate((([(.8, 2.6, .1), (2.2, 3.5, .5), (3.2, 3.8, .6)], .24, (3.3, 4.2, .6), (1.9, .62, 1.5)), ([(-.5, 4.6, .1), (-2.0, 5.0, .7), (-3.1, 5.2, 1.0)], .24, (-3.1, 5.6, 1.0), (2.0, .66, 1.6)), ([(-.8, 5.2, .2), (.6, 5.9, 1.2), (1.4, 6.2, 1.9)], .2, (1.6, 6.5, 1.9), (1.7, .56, 1.4)), ([(-.6, 5.6, .2), (-.9, 6.2, -1.1), (-1.0, 6.6, -1.9)], .2, (-1.0, 7.0, -1.8), (1.6, .56, 1.4)), ([(0, 7.6, .1), (.3, 8.2, .1)], .2, (.3, 8.7, .1), (1.9, .80, 1.7)))):
        tronco_vivo(m, p, r, r*.5, ch); copa(m, c, q, 'pino', 110+i, 480); copa(m, np.array(c)-[0, q[1]*.55, 0], (q[0]*.86, q[1]*.5, q[2]*.86), 'pino_oscuro', 120+i, 200)
    guardar(m, 'pino', ch)
def helecho():
    """mata de helecho. Sin choque: son hojas"""
    m = Malla(); k = np.random.default_rng(33); n = 11
    for i in range(n):
        a = 2*pi*i/n+k.uniform(-.2, .2); d = np.array([cos(a), 0, sin(a)]); s = np.array([-sin(a), 0, cos(a)]); L = k.uniform(1.3, 1.9); al = k.uniform(.75, 1.15); t = np.linspace(0, 1, 9); C = [d*L*q+[0, al*L*(1.5*q-1.45*q*q), 0] for q in t]; w = .40*np.sin(pi*np.clip(t*.88+.10, 0, 1))
        for j in range(8):
            u = (C[j+1]-C[j]); c = 'helecho' if (i+j//4) % 3 else 'helecho_claro'
            for l in (-1, 1): m.sumar([C[j], C[j+1], C[j]+u*1.1+s*l*w[j]-[0, .06, 0], C[j]+u*.55+s*l*w[j]*.9-[0, .05, 0]], [(0, 1, 2, 3)], c)
    guardar(m, 'helecho')


# ---- el piso: lomas contra los vidrios, lajas y lo suelto
_g, _g2 = ruidos(6.5, 131), ruidos(2.4, 133)
def alto_loma(x, z):
    x, z = np.asarray(x, float), np.asarray(z, float); d = np.minimum(X-np.abs(x), Z-np.abs(z)); n = _g(x, 0*x, z)*1.5
    h = (.55+.7*n)*np.clip(1-d/np.maximum(2.8+1.1*n, .9), 0, 1)**1.6+.05*_g2(x, 0*x, z)*(d < 2.4)
    h = h*np.clip((np.hypot(x/5, (z+31)/4)-.8)/.5, 0, 1)*np.clip((np.hypot((x-42)/4, (z+26.5)/4.5)-.8)/.5, 0, 1); return np.maximum(h, 0)
def lomas():
    paso = .8; xs, zs = np.linspace(-X, X, int(2*X/paso)+1), np.linspace(-Z, Z, int(2*Z/paso)+1); G = np.array([(x, 0, z) for x in xs for z in zs]); H = alto_loma(G[:, 0], G[:, 2]); G[:, 1] = H-.035; n = len(zs)
    F = [f for i in range(len(xs)-1) for j in range(n-1) for q in [(i*n+j, i*n+j+1, (i+1)*n+j+1, (i+1)*n+j)] if H[list(q)].max() > .04 for f in ((q[0], q[1], q[2]), (q[0], q[2], q[3]))]
    u = sorted({v for f in F for v in f}); r = {v: i for i, v in enumerate(u)}; F = [tuple(r[v] for v in f) for f in F]; m = Malla(); m.sumar(G[u], F, 'jardin'); guardar(m, 'lomas', choque_malla=(G[u], F))
PASOS = [(-.4, 21), (.9, 18.2), (-.6, 15.6), (18, -25), (14.5, -22.6), (10.8, -20.6), (7, -18.4), (-34.5, -4), (-37.6, -1.2), (-35.6, 1.8), (-38.2, 4.6), (34.6, -20.6), (31.6, -21.8), (28.4, -22.4)]
def lajas():
    """piedras planas para pisar, al ras del piso (sobresalen .06: no hacen falta choques)"""
    m = Malla(); k = np.random.default_rng(44)
    for x, z in PASOS:
        n = 9; r = k.uniform(1.1, 1.5)*(1+k.uniform(-.13, .13, n)); a = np.linspace(0, 2*pi, n, endpoint=False)+k.uniform(0, 1); an = k.uniform(.8, 1.2); V = [(x+q*w*cos(b)*an, y, z+q*w*sin(b)/an) for w, y in ((1.05, -.02), (.98, .05), (.90, .07)) for q, b in zip(r, a)]
        m.sumar(V, [(i*n+j, i*n+(j+1) % n, (i+1)*n+(j+1) % n, (i+1)*n+j)[::-1] for i in range(2) for j in range(n)]+[tuple(range(2*n, 3*n))[::-1]], 'piedra_paso')
    guardar(m, 'lajas')
def orilla():
    """los puntos del borde del agua, leidos del mapa del piso"""
    from PIL import Image
    from skimage.measure import find_contours
    A = np.asarray(Image.open(SALIDA+'/piso.png'))[:, :, 0].astype(float); e = A.shape[1]/(2*X); return [c[:, ::-1]/e-[X, Z] for c in find_contours(A, 127.5) if len(c) > 40]
def estanque():
    """canto rodado en la orilla, camalotes y juncos. Todo mas bajo que un paso de la arana, o blando"""
    m = Malla(); bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=1, radius=1); B = np.array([v.co for v in bm.verts]); T = [tuple(v.index for v in f.verts) for f in bm.faces]; bm.free(); k = np.random.default_rng(57)
    for c in orilla():
        L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(c, axis=0), axis=1))]; s = 0
        while s < L[-1]:
            r = k.uniform(.16, .42); s += r*k.uniform(1.6, 2.6); x, z = np.interp(s, L, c[:, 0])+k.normal(0, .12), np.interp(s, L, c[:, 1])+k.normal(0, .12)
            if abs(x) > X-1 or abs(z) > Z-1 or (x-39)**2+(z+20)**2 < 5: continue
            m.sumar(giro_y(B*(1+k.uniform(-.15, .15, (12, 1)))*[r*k.uniform(1, 1.5), r*.5, r], k.uniform(0, 6.28))+[x, r*.12, z], T, k.choice(['canto_gris', 'canto_gris_claro', 'canto_gris_oscuro'], p=[.5, .2, .3]))
    for x, z, r in ((21.2, 5.2, .95), (22.6, 6.0, .6), (20.4, 3.6, .55), (27.4, -.8, .85), (28.6, .3, .55), (26.6, 5.6, .7), (19.6, -.6, .6)):    # camalotes
        g = k.uniform(0, 6.28); a = np.linspace(.22, 2*pi-.22, 15)+g; m.sumar([(x, .045, z)]+[(x+r*cos(w), .05+.02*sin(w*3), z+r*sin(w)) for w in a], [(0, i+1, i)[::1] for i in range(1, 15)], 'camalote')
        if r > .8:
            for c_, (q, h, l) in enumerate(((.42, .10, .10), (.28, .22, .20))):
                for w in np.arange(7)*2*pi/7+c_*.4: d = np.array([cos(w), 0, sin(w)]); t = np.array([-sin(w), 0, cos(w)])*.10; p = np.array([x+.2, .07, z-.1]); m.sumar([p, p+d*q*.6+t+[0, h*.6, 0], p+d*q+[0, h, 0], p+d*q*.6-t+[0, h*.6, 0]], [(0, 1, 2, 3)], 'loto' if c_ == 0 else 'loto_claro')
    for x, z in ((33.4, 3.2), (33.0, 5.4), (31.6, 8.2), (36.4, -11.0), (31.2, -13.2), (41.8, -19.4), (36.2, -21.6)):                         # lirios
        for _ in range(12):
            a = k.uniform(0, 6.28); al = k.uniform(.9, 1.9); d = np.array([cos(a), 0, sin(a)]); s = np.array([-sin(a), 0, cos(a)])*.07; p = np.array([x, -.05, z])+d*k.uniform(0, .5); ab = k.uniform(.1, .3); m.sumar([p-s, p+s, p+d*ab*al*.5+[0, al*.65, 0]+s*.8, p+d*ab*al*.5+[0, al*.65, 0]-s*.8, p+d*ab*al*1.3+[0, al, 0]], [(0, 1, 2, 3), (3, 2, 4)], 'junco')
        for _ in range(2): p = np.array([x+k.normal(0, .3), 1.75+k.uniform(-.2, .2), z+k.normal(0, .3)]); m.tubo([p-[0, 1.8, 0], p-[0, .1, 0]], lambda i, w: .03, 'junco', 4); [m.sumar([p, p+[.24*cos(w)-.09*sin(w), .06, .24*sin(w)+.09*cos(w)], p+[.40*cos(w), -.10, .40*sin(w)], p+[.24*cos(w)+.09*sin(w), .06, .24*sin(w)-.09*cos(w)]], [(0, 1, 2, 3)], 'lirio') for w in np.arange(3)*2*pi/3]
    guardar(m, 'estanque')
def detalles_jardin():
    """matas de pasto, hojas de arce caidas y honguitos: solo contra los bordes, el patio queda limpio"""
    m = Malla(); k = np.random.default_rng(66)
    def borde(f):
        t = k.random()**1.5*f+.3; return (k.uniform(-X, X)*.95, k.choice([-1, 1])*(Z-t)) if k.random() < .6 else (k.choice([-1, 1])*(X-t), k.uniform(-Z, Z)*.95)
    for _ in range(120):
        x, z = borde(6.5)
        if abs(x) < 4.5 and (z < -28 or z > 10) or np.hypot(x-42, z+25) < 4 or (X-abs(x))+(Z-abs(z)) < 11: continue
        y = float(alto_loma(x, z))-.08; e = k.uniform(.6, 1.1)
        for _ in range(int(k.integers(7, 12))): a = k.uniform(0, 6.28); al = k.uniform(.5, 1.1)*e; d = np.array([cos(a), 0, sin(a)]); s = np.array([-sin(a), 0, cos(a)])*.06*e; p = np.array([x, y, z])+d*k.uniform(0, .2); ab = k.uniform(.25, .7); m.sumar([p-s, p+s, p+d*ab*.4*al+[0, al*.6, 0]+s*.7, p+d*ab*.4*al+[0, al*.6, 0]-s*.7, p+d*ab*al+[0, al*.85, 0]], [(0, 1, 2, 3), (3, 2, 4)], 'pasto_verde')
    for _ in range(150):
        r = abs(k.normal(0, 5.5)); a = k.uniform(0, 6.28); x, z = 39.5+r*cos(a), 23.5+r*sin(a)
        if abs(x) < X-.4 and abs(z) < Z-.4 and (X-abs(x))+(Z-abs(z)) > 9.5: hojita(m, (x, float(alto_loma(x, z))+.03+k.uniform(0, .02), z), k, k.uniform(.22, .36), k.choice(['arce_hoja', 'arce_suelta']), True)
    guardar(m, 'detalles')
def cascada():
    """la cortina de agua del rincon 4 (el rincon del vidrio en 0,0 hacia +X +Z). La pinta cascada.gdshader: v = 0 arriba, 1 abajo"""
    m = Malla(); e = np.array([1, 0, -1.])/R2; o = np.array([1, 0, 1.])/R2; perf = [(1.7, 3.86), (3.2, 3.88), (4.75, 3.88), (5.25, 3.6), (5.42, 2.9), (5.45, 2.12), (6.4, 2.08), (6.95, 1.95), (7.2, 1.4), (7.25, .6), (7.3, .06)]; n = 7; P = np.array(perf)
    L = np.r_[0, np.cumsum(np.hypot(*np.diff(P, axis=0).T))]; L /= L[-1]; V = [o*r+e*(1.0+.35*L[i])*w+[0, y+.03*sin(w*7+i), 0]+o*.12*(1-w*w) for i, (r, y) in enumerate(perf) for w in np.linspace(-1, 1, n)]
    F = [(i*n+j, i*n+j+1, (i+1)*n+j+1, (i+1)*n+j) for i in range(len(perf)-1) for j in range(n-1)]; m.sumar(V, F, 'cascada', [((v % n)/(n-1), L[v//n]) for f in F for v in f]); guardar(m, 'cascada')


TODAS = dict(rincones=rincones, penones=penones, repisas=repisas_musgo, rama=rama, puentes=puentes, colgante=colgante, torii=torii, farol=farol_sapo, altarcito=altarcito, puentecito=puentecito, bambues=bambues, arce=arce, pino=pino, helecho=helecho, lomas=lomas, lajas=lajas, estanque=estanque, detalles=detalles_jardin, cascada=cascada)
if __name__ == '__main__':
    for n in PIEZAS or TODAS: TODAS[n]()
