"""Lo grande del interior de la pecera del escorpion: riscos, arbol seco, portal, faroles, espadas, medanos, plato de agua...
Uso: python adornos.py CARPETA_TERRARIO CARPETA_ESCORPION [pieza ...]   (sin piezas, las hace todas)
Mismas herramientas y ejes que modelos.py. Cada pieza lleva adentro sus choques (bulto), sacados de lo que se ve."""
import sys; from modelos import *
rng = np.random.default_rng(41)
AFINA = pi/8


def lerp(a, b, t): return a+(b-a)*t
def giro_y(P, a): c, s = cos(a), sin(a); return np.asarray(P, float)@np.array([[c, 0, -s], [0, 1, 0], [s, 0, c]])
def bola(m, c, r, mat, n=8, k=5):
    a = np.linspace(-1, 1, k+2); r = np.broadcast_to(r, 3); m.tubo([(c[0], c[1]+r[1]*q, c[2]) for q in a], lambda i, w: (r[0]*max(.04, 1-a[i]**2)**.5, r[2]*max(.04, 1-a[i]**2)**.5), mat, n)
def torno(m, perf, mat, n=8, giro=0., cuad=0.):
    """perfil (radio, alto) dando la vuelta; cuad acerca la vuelta a un cuadrado"""
    A = np.linspace(0, 2*pi, n, endpoint=False)+giro; e = lambda a: 1/max(abs(cos(a)), abs(sin(a)))**cuad
    V = [(r*cos(a)*e(a), y, r*sin(a)*e(a)) for r, y in perf for a in A]
    m.sumar(V, [(i*n+j, (i+1)*n+j, (i+1)*n+(j+1) % n, i*n+(j+1) % n) for i in range(len(perf)-1) for j in range(n)], mat)


# ---- la arena no es una tabla: se amontona contra los vidrios
_g, _g2 = ruidos(6.5, 31), ruidos(2.4, 33)
PLANOS_PISO = [(0, -17.5, 9.0, 6.0), (6.3, 17.6, 3.2, 3.2)]          # x, z, y medidas donde la arena queda lisa: la cueva y el agua
def alto_medano(x, z):
    x, z = np.asarray(x, float), np.asarray(z, float); d = np.minimum(X-np.abs(x), Z-np.abs(z))
    esq = np.hypot(np.maximum(X-np.abs(x), 0), np.maximum(Z-np.abs(z), 0)); n = _g(x, 0*x, z)*1.5; ancho = 2.6+1.1*n
    h = (.55+.75*n)*np.clip(1-d/np.maximum(ancho, .9), 0, 1)**1.6+1.0*np.clip(1-esq/8.5, 0, 1)**1.5+.05*_g2(x, 0*x, z)*(d < 2.5)
    for cx, cz, ax, az in PLANOS_PISO: h = h*np.clip((np.hypot((x-cx)/ax, (z-cz)/az)-.8)/.5, 0, 1)
    return np.maximum(h, 0)
def medanos():
    paso = .7; xs, zs = np.linspace(-X, X, int(2*X/paso)+1), np.linspace(-Z, Z, int(2*Z/paso)+1); G = np.array([(x, 0, z) for x in xs for z in zs]); H = alto_medano(G[:, 0], G[:, 2]); G[:, 1] = H-.035
    n = len(zs); F = [f for i in range(len(xs)-1) for j in range(n-1) for q in [(i*n+j, i*n+j+1, (i+1)*n+j+1, (i+1)*n+j)] if H[list(q)].max() > .04 for f in ((q[0], q[1], q[2]), (q[0], q[2], q[3]))]
    u = sorted({v for f in F for v in f}); r = {v: i for i, v in enumerate(u)}; F = [tuple(r[v] for v in f) for f in F]; V = G[u]
    m = Malla(); m.sumar(V, F, 'arena'); m.guardar(terr+'/medanos', choque_malla=(V, F))


# ---- riscos: columnas de roca en terrazas, con el rincon del vidrio en 0,0 hacia +X +Z
def risco(n, bloques, sem, caras=2600):
    m = Malla(); g = ruidos(1.8, sem); g2 = ruidos(.62, sem+2); mx = max(b[0]+b[2] for b in bloques)+.5; mz = max(b[1]+b[3] for b in bloques)+.5; al = max(b[4] for b in bloques)
    def uno(b, x, y, z):
        cx, cz, hx, hz, t, w = b; c, s = cos(w), sin(w); u, v = (x-cx)*c-(z-cz)*s, (x-cx)*s+(z-cz)*c; k = .10*np.clip(1-y/t, 0, 1)          # se abre un poco abajo
        return np.maximum(caja_r(u, y, v, (0, t/2-1, 0), (hx+k*2, t/2+1, hz+k*2), .3), np.maximum(np.abs(u+v*.55)-(hx+hz*.55)*.80, np.abs(v-u*.55)-(hz+hx*.55)*.82)*.88)
    def f(x, y, z):
        d = None
        for i, b in enumerate(bloques):
            e = np.maximum(uno(b, x, y, z)+.30*capas(y+.3*i, sem+i, .95)+.34*g(x, y*.8, z)+.09*g2(x, y, z)-.04, y-b[4]); d = e if d is None else np.minimum(d, e)
        return np.maximum(np.maximum(d, -.4-y), np.maximum(.02-x, .02-z))
    m.campo(f, (-.2, -.6, -.2), (mx, al+.2, mz), .17, 'roca', caras); V = m.V[0]
    D = np.array([uno(b, V[:, 0], V[:, 1], V[:, 2]) for b in bloques]); C = []
    for i, b in enumerate(bloques):
        k = (np.abs(D[i]) < .55) & (V[:, 1] < b[4]+.05); P = V[k]
        # lo que da al vidrio no tiene puntos propios: se completa
        P = np.r_[P, [(max(b[0]-b[2], .02), y, max(b[1]-b[3], .02)) for y in (0, b[4])]]
        Q = bulto(P, b[5], 90., piso=-.4); Q[:, 1] = np.where(Q[:, 1] > b[4]-.6, b[4], Q[:, 1]); C.append(Q)
    return m, C
RISCOS = {'risco_a': ([(1.7, 1.7, 2.3, 2.2, 13., .3), (3.0, 2.6, 1.9, 1.7, 10.3, -.35), (4.9, 1.6, 1.8, 1.9, 7.6, .2), (1.6, 5.1, 1.9, 1.8, 5.2, -.2), (4.7, 4.5, 1.5, 1.4, 2.6, .6)], 71),
          'risco_b': ([(2.0, 2.0, 2.6, 2.6, 7.4, -.3), (5.1, 1.6, 1.7, 1.8, 4.9, .25), (1.6, 5.2, 1.8, 1.6, 3.0, -.25), (4.4, 4.2, 1.3, 1.3, 1.7, .5)], 83),
          'risco_c': ([(1.7, 1.7, 2.2, 2.2, 4.8, .3), (4.5, 1.5, 1.6, 1.7, 2.3, -.25), (3.6, 3.7, 1.1, 1.1, 1.3, .5)], 91),
          'risco_d': ([(1.5, 1.5, 2.1, 2.0, 3.4, -.3), (1.5, 4.2, 1.7, 1.4, 1.9, .3)], 97)}
def riscos():
    for n, (b, s) in RISCOS.items(): m, C = risco(n, b, s, 1900 if n in ('risco_c', 'risco_d') else 3000); m.guardar(terr+'/'+n, C)


def repisas():
    """las mismas lajas de siempre, ahora con la roca que las sostiene (caja de 5 x .4 x 2.8, el techo en y=.2, pared en -Z)"""
    for i, n in enumerate('abc'):
        m = Malla(); sem = 11+i; g = ruidos(1.1, sem); g2 = ruidos(.45, sem+3); k = np.random.default_rng(sem); cx = k.uniform(-.7, .7); prof = k.uniform(.9, 1.2)
        def f(x, y, z):
            borde = .11*g(x, 0*y, z)*1.6+.05*g2(x, y, z)+.10*np.where(y < -.02, 1, 0)
            d = caja_r(x, y*1., z, (0, -.01, -.5), (2.5, .22, 1.9), .07)+np.clip(borde, -.04, .2)
            t = np.clip(-y/prof, 0, 1); e = np.floor(t*3.2+.25*g(x, 0*y, 0*z))/3.2; q = np.maximum(np.abs(x-cx*t*1.3)-2.35*(1-.42*e)+.22*g(x, y, z), z+1.42-(.5*(1-np.clip(e, 0, 1))+.35+.12*g2(x, y, z)))      # mensula: capas de roca, cada vez mas metidas
            d = np.minimum(d, np.maximum(q*.7, -prof-y)); return np.maximum(np.maximum(d, y-.2), -1.42-z)
        m.campo(f, (-2.6, -2.4, -1.6), (2.6, .3, 1.6), .1, 'roca', 1100); V = m.V[0]
        a, b = V[(V[:, 1] < -.27) & (V[:, 1] > -prof*.6) & (V[:, 2] < .7)], V[V[:, 1] < -prof*.5]
        m.guardar(terr+f'/repisa_{n}', [bulto(p, pi/8*0, 93., lados=4) for p in (a, b)])


def tubo_choque(C, r, lados=8, giro=AFINA):
    """los puntos de un tubo derecho: el choque de un palo"""
    m = Malla(); m.tubo([C[0], lerp(np.array(C[0], float), np.array(C[1], float), .5), C[1]], lambda i, a: r if np.isscalar(r) else r[0]+(r[1]-r[0])*i/2, 'x', lados, giro=giro); return np.concatenate(m.V)
def rama_seca(m, p, d, r, largo, k, choq, nivel=0):
    n = 7; P = [np.array(p, float)]; d = np.array(d, float); d /= np.linalg.norm(d)
    for i in range(n):
        d = d+k.normal(0, .16, 3)+[0, .05, 0]; d /= np.linalg.norm(d); P.append(P[-1]+d*largo/n)
    P = np.array(P); punta = .16 if nivel else .42
    m.tubo(P, lambda i, a: r*lerp(1, punta, i/n)*(1+.13*sin(a*3+i*.7)+.07*sin(a*5-i)), 'palo', 11 if nivel == 0 else 8 if nivel == 1 else 5, (None, 'corte' if nivel < 2 else 'palo'), (.16, .8 if nivel == 0 else .4))
    if r > .11:
        for i in (0, n//2): j = min(i+n//2+1, n); choq.append(tubo_choque((P[i], P[j]), (r*lerp(1, punta, i/n), r*lerp(1, punta, j/n))))
    return P
def arbol():
    """arbol seco retorcido, con la base en 0; tira hacia -X +Z"""
    m = Malla(); k = np.random.default_rng(5); ch = []
    for a in np.linspace(0, 6.28, 7)[:-1]+.3:                    # raices agarradas a la roca
        d = np.array([cos(a), 0, sin(a)]); L = k.uniform(1.0, 1.7); m.tubo([[0, .75, 0], d*.45*L+[0, .32, 0], d*.8*L+[0, .05, 0], d*L+[0, -.35, 0]], lambda i, w: (.36, .27, .19, .08)[i], 'palo', 7, uv=(.16, .4))
    T = rama_seca(m, (0, -.2, 0), (-.28, 1, .16), .72, 3.6, k, ch); top = T[-1]
    for d, r, L in (((-1, .55, .35), .40, 4.6), ((.10, 1, -.05), .36, 3.4), ((-.35, .7, 1), .34, 4.0)):
        B = rama_seca(m, top-[0, .15, 0], d, r, L, k, ch, 1)
        for i in (3, 5, 7):
            e = np.array(d, float)+k.normal(0, .55, 3)+[0, .35, 0]; S = rama_seca(m, B[i], e, r*.42, L*k.uniform(.28, .42), k, ch, 2)
            rama_seca(m, S[4], e+k.normal(0, .8, 3), r*.2, L*.16, k, ch, 2)
    m.guardar(terr+'/arbol', ch)


def tronco_hueco():
    """tronco caido y hueco, a lo largo de X, de 7.6 x 2.3"""
    m = Malla(); g = ruidos(2.2, 8); n = 26; xs = np.linspace(-3.8, 3.8, n); C = np.c_[xs, np.full(n, 1.02), .12*np.sin(xs*.6)]; L = 20
    def R(i, a): return 1.17*(1+.07*g(np.array(xs[i]), cos(a)*1.5, sin(a)*1.5)+.035*sin(a*6+xs[i]*.5)+.06*(i in (0, n-1)))
    m.tubo(C, R, 'corteza', L, (None, None), (1/11, .8))
    for s, e in ((-1, 0), (1, n-1)):                              # boca: borde claro y adentro negro
        A = [C[e]+[0, R(e, a)*sin(a), R(e, a)*cos(a)*-1] for a in np.linspace(0, 2*pi, L, endpoint=False)]; o = C[e]
        B = [o+(p-o)*(.74+.05*sin(j*2.1))+[-s*.05, 0, 0] for j, p in enumerate(A)]; D = [o+(p-o)*.66+[-s*.36, 0, 0] for p in A]
        q = lambda i, j, k: (i+j, i+(j+1) % L, k+(j+1) % L, k+j); m.sumar(A+B, [q(0, j, L) for j in range(L)], 'corte', [(.5+.46*cos(2*pi*w/L)*u, .5+.46*sin(2*pi*w/L)*u) for j in range(L) for w, u in ((j, 1), (j+1, 1), (j+1, .75), (j, .75))])
        m.sumar(B+D, [q(0, j, L) for j in range(L)], 'negro'); m.sumar(D, [tuple(range(L))], 'negro')
    for x, a, l, r in ((-1.6, .7, 1.0, .3), (1.9, 2.3, .8, .24)): d = np.array([.35, sin(a), cos(a)]); m.tubo([np.array([x, 1.02, 0])+d*(1+l*t) for t in (0, .35, .7, 1)], lambda i, w: r*(1.3-.17*i), 'corteza', 8, (None, 'corte'), (.12, .35))
    ch = tubo_choque((C[0], C[-1]), 1.2)                          # apoyado: abajo no queda panza donde enganchar la tela
    ch = np.concatenate([ch[ch[:, 1] > .95], [(x, y, z) for x in (-3.8, 3.8) for y, w in ((1.02, 1.2), (.3, .95), (-.1, .75)) for z in (-w, w)]]); m.guardar(terr+'/tronco_hueco', [ch])


# ---- lo que quedo de otros: un portal, faroles, espadas y un estandarte, como adornos de pecera
def soga(m, P, r, vueltas=2.2):
    """soga retorcida de dos cabos"""
    P = np.asarray(P, float); T = np.gradient(P, axis=0); T /= np.linalg.norm(T, axis=1)[:, None]; L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]
    up = np.array([0, 1., 0]) if abs(T[0][1]) < .9 else np.array([1., 0, 0]); B = np.cross(T, up); B /= np.linalg.norm(B, axis=1)[:, None]; N = np.cross(B, T)
    for f in (0, pi): a = L*vueltas+f; m.tubo(P+(B*np.cos(a)[:, None]+N*np.sin(a)[:, None])*(np.broadcast_to(r, len(P))*.5)[:, None], lambda i, w: np.broadcast_to(r, len(P))[i]*.62, 'soga', 6, cerrar=(True, True))
def papelitos(m, p, al, d=(1, 0, 0)):
    """zigzag de papel que cuelga"""
    d = np.array(d, float); p = np.array(p, float); h = al/3.2; a = h*.42
    for i in range(3): q = p+d*(a*.55*(1 if i % 2 else -1))*(i > 0)+[0, -i*h*.86, .012*i]; m.sumar([q-d*a, q+d*a, q+d*a*1.25+[0, -h, 0], q-d*a*.75+[0, -h, 0]], [(0, 1, 2, 3)], 'papel')
def borla(m, p, al): m.tubo([np.array(p)+[0, -al*t, 0] for t in (0, .12, .3, .8, 1)], lambda i, w: al*(.07, .15, .10, .19, .21)[i]*(1+.12*sin(w*6)), 'soga', 10, cerrar=(True, True))
def portal():
    """torii viejo de 8.8 de alto; los postes en x = -5.4 y 5.4. Se vino un poco abajo de un lado"""
    m = Malla(); X0, H = 5.4, 7.7; ch = []
    for s in (-1, 1):
        a, b = np.array([s*(X0+.35), -.4, 0]), np.array([s*X0*.985, H, 0]); m.tubo([lerp(a, b, t) for t in np.linspace(0, 1, 9)], lambda i, w: .47-.05*i/8, 'laca', 14, uv=(.12, .5)); ch.append(tubo_choque((np.array([s*(X0+.15), -.4, 0]), np.array([s*(X0+.15), H, 0])), .55))      # derecho: inclinado, la arana apretada contra el poste se iba para arriba
        m.tubo([lerp(a, b, t) for t in (.0, .06, .115, .13)], lambda i, w: (.62, .62, .60, .5)[i], 'negro_laca', 14); m.tubo([b-[0, .28, 0], b-[0, .1, 0], b+[0, .02, 0]], lambda i, w: (.5, .62, .62)[i], 'negro_laca', 14)
    m.caja((-X0-1.25, 6.05, -.24), (X0+1.0, 6.75, .24), 'laca', 8., .05); ch.append(np.array([(x, y, z) for x in (-X0-1.25, X0+1.0) for y in (6.05, 6.75) for z in (-.24, .24)]))
    for s in (-1, 1): m.caja((s*(X0+.45), 6.62, -.3), (s*(X0+.95), 6.95, .3), 'negro_laca', bis=.03)
    m.caja((-.5, 6.7, -.16), (.5, 7.8, .16), 'laca'); m.caja((-.62, 6.55, .2), (.62, 7.95, .32), 'tabla', 3.); m.sumar([(-.5, 6.68, .335), (.5, 6.68, .335), (.5, 7.82, .335), (-.5, 7.82, .335)], [(0, 1, 2, 3)], 'emblema', [(0, 1), (1, 1), (1, 0), (0, 0)])
    n = 24; xs = np.linspace(-X0-2.1, X0+2.1, n); cur = lambda x: H+.02+.62*np.abs(x/(X0+2.1))**2.6                          # los dos travesanos de arriba, curvados
    for mat, y0, y1, g0, g1, e in (('laca', 0, .42, .34, .38, .0), ('negro_laca', .42, .86, .52, .60, .25)):
        V = [(x*(1+e*.04), cur(x)+y, z) for x in xs for y, z in ((y0, -g0), (y0, g0), (y1, g1), (y1+.10*(e > 0), 0), (y1, -g1))]; q = 5; F = [(i*q+j, i*q+(j+1) % q, (i+1)*q+(j+1) % q, (i+1)*q+j)[::-1] for i in range(n-1) for j in range(q)]
        u = [(x_/8+j_*.0, j_/5) for i in range(n-1) for j in range(q) for x_, j_ in ((xs[i], j), (xs[i], j+1), (xs[i+1], j+1), (xs[i+1], j))][::1]; UV = [p for k in range(0, len(u), 4) for p in u[k:k+4][::-1]]
        m.sumar(V, F+[tuple(range(q)), tuple(range((n-1)*q, n*q))[::-1]], mat, UV+[(0, 0)]*2*q)
    for a, b in ((0, 5), (5, 18), (18, 23)): ch.append(np.array([(xs[i], cur(xs[i])+y, z) for i in (a, b) for y, z in ((0, -.4), (0, .4), (.9, .55), (.9, -.55))]))
    t = np.linspace(-1, 1, 40); C = np.c_[t*4.75, 5.95-.85*(1-t**2), np.full(40, .42)]; soga(m, C, .10+.17*(1-t**2)); 
    for x in (-3.3, -1.15, 1.15, 3.3): papelitos(m, (x, 5.75-.85*(1-(x/4.75)**2), .5), 1.35)
    for x in (-2.2, 0, 2.2): borla(m, (x, 5.75-.85*(1-(x/4.75)**2), .42), .8)
    m.guardar(terr+'/portal', ch)
def farol():
    """farol de piedra de 3.5 de alto, prendido"""
    m = Malla(); g = pi/6
    torno(m, [(.02, 1.35+.01), (.36, 1.36), (.30, 1.0), (.27, .62), (.42, .42), (.84, .34), (.95, .16), (.98, -.3)], 'granito', 6, g)
    torno(m, [(.02, 1.70), (.80, 1.70), (.92, 1.58), (.86, 1.46), (.36, 1.30)], 'granito', 6, g)
    for a in np.arange(6)*pi/3+g: d = np.array([cos(a), 0, sin(a)]); m.tubo([d*.60+[0, 1.66, 0], d*.60+[0, 2.45, 0]], lambda i, w: .10, 'granito', 5)
    torno(m, [(.44, 2.46), (.46, 1.70)], 'lumbre', 6, g)
    torno(m, [(.02, 3.02), (.20, 2.98), (.62, 2.70), (1.18, 2.50), (1.22, 2.60), (1.16, 2.38), (.5, 2.44), (.02, 2.44)], 'granito', 6, g)
    torno(m, [(.02, 3.58), (.10, 3.46), (.24, 3.26), (.22, 3.10), (.12, 3.0), (.2, 2.9)], 'granito', 6, g)
    a = lambda r, y0, y1: np.array([(r*cos(w), y, r*sin(w)) for w in np.arange(6)*pi/3+g for y in (y0, y1)]); m.guardar(terr+'/farol', [a(.92, -.3, .4), np.r_[a(.74, .4, 2.4)], np.r_[a(1.16, 2.38, 2.62), a(.3, 3.0, 3.4)]])
def espada(m, p, giro, inc, largo=2.3, trapo=True, k=rng):
    """katana clavada: p es donde entra la hoja"""
    n = 9; t = np.linspace(0, 1, n); e = largo/2.3; R = giro_y(np.eye(3), giro); I = np.array([[1, 0, 0], [0, cos(inc), sin(inc)], [0, -sin(inc), cos(inc)]])
    def w(P): return np.asarray(P, float)@I@R+p
    y = -.35+t*(largo+.35); x = .10*e*np.sin(t*1.5); V = [w([(x[i]+a, y[i], b)])[0] for i in range(n) for a, b in ((-.105*e, 0), (.02*e, .026*e), (.105*e, .02*e), (.105*e, -.02*e), (.02*e, -.026*e))]
    m.sumar(V, [(i*5+j, i*5+(j+1) % 5, (i+1)*5+(j+1) % 5, (i+1)*5+j)[::-1] for i in range(n-1) for j in range(5)], 'acero')
    x0, y0 = x[-1], y[-1]; q = lambda r, a, b, mat, l=8: m.tubo(w([(x0, y0+a, 0), (x0+.01, y0+(a+b)/2, 0), (x0+.02, y0+b, 0)]), lambda i, u: r, mat, l, cerrar=(True, True))
    q((.25*e, .22*e), -.02*e, .05*e, 'laton', 12); q((.085*e, .065*e), .05*e, .90*e, 'mango'); q((.10*e, .08*e), .90*e, .98*e, 'laton')
    if trapo:
        L = k.uniform(.6, 1.1)*e; s = np.linspace(0, 1, 7); C = [np.array((x0+.05+L*q*.8, y0-.02-.55*L*q-.12*L*sin(q*5), .05+.10*sin(q*7))) for q in s]
        m.sumar(w([c+[0, h, 0] for c, q in zip(C, s) for h in (-.11*e*(1+.4*q), .11*e*(1+.2*q))]), [(2*i, 2*i+1, 2*i+3, 2*i+2) for i in range(6)], 'faja')
def espadas():
    """tres grupos sueltos, para clavar pegados al vidrio. El techo de la cueva lleva el suyo en estandarte"""
    m = Malla()
    for x, z, g, i, l in ((-.75, .0, .4, .16, 2.5), (.15, -.2, -.5, -.10, 3.0), (.95, .1, 1.1, .22, 2.1)): espada(m, (x, 0, z), g, i, l)
    m.guardar(terr+'/espadas_a'); m = Malla()
    for x, z, g, i, l in ((-.45, 0, 2.4, .2, 2.7), (.5, -.1, .2, -.16, 2.2)): espada(m, (x, 0, z), g, i, l, x < 0)
    m.guardar(terr+'/espadas_b')
def estandarte():
    """nobori del Viejo Rey: tela gastada con su emblema, y dos espadas al pie"""
    m = Malla(); m.tubo([(0, y, 0) for y in np.linspace(-.5, 6.2, 5)], lambda i, w: .085, 'mango', 7, cerrar=(True, True)); m.tubo([(-.12, 6.0, 0), (.9, 6.02, .02), (1.75, 6.0, .04)], lambda i, w: .05, 'mango', 6, cerrar=(True, True)); bola(m, (0, 6.3, 0), .15, 'laton')
    nx, ny = 6, 14; k = np.random.default_rng(9); V, UV = [], []
    for j in range(ny+1):
        for i in range(nx+1):
            u, v = i/nx, j/ny; y = 5.93-v*4.3-(k.uniform(0, .55) if j == ny else 0); V.append((.10+1.55*u*(1-.05*sin(v*9))-.06*v*u, y, .10*sin(v*6+u*2)*(.3+v)+.05*sin(u*5+v*3))); UV.append((u, min((5.93-y)/4.6, .995)))
    F = [(j*(nx+1)+i, j*(nx+1)+i+1, (j+1)*(nx+1)+i+1, (j+1)*(nx+1)+i) for j in range(ny) for i in range(nx)]; m.sumar(V, F, 'estandarte', [UV[v] for f in F for v in f])
    espada(m, (-1.2, 0, .1), .5, -.2, 2.6); espada(m, (-2.3, 0, 0), -.3, .14, 2.1, False); espada(m, (3.0, 0, 0), .2, .18, 2.8); m.guardar(terr+'/estandarte')


def plato():
    """plato de agua: piedra tallada con el agua quieta. Radio 2.1, alto .6"""
    m = Malla(); g = ruidos(1.2, 14); n = 26; P = [(1.55, .30), (1.68, .52), (1.86, .60), (2.05, .50), (2.16, .2), (2.2, -.2)]
    V = [(r*(1+.06*g(np.array(cos(a)*2), 0., sin(a)*2))*cos(a)*1.1, y+.04*g(np.array(cos(a)*3), 1., sin(a)*3), r*(1+.06*g(np.array(cos(a)*2), 0., sin(a)*2))*sin(a)) for r, y in P for a in np.linspace(0, 2*pi, n, endpoint=False)]
    m.sumar(V, [(i*n+j, i*n+(j+1) % n, (i+1)*n+(j+1) % n, (i+1)*n+j) for i in range(len(P)-1) for j in range(n)], 'laja')
    A = [(1.72*1.1*cos(a), .40, 1.72*sin(a)) for a in np.linspace(0, 2*pi, n, endpoint=False)]; m.sumar(A, [tuple(range(n))[::-1]], 'agua')
    W = np.concatenate(m.V); m.guardar(terr+'/plato', [bulto(W[:-n], 0, 96, lados=8)])
def vasija():
    """tinaja de barro volcada y rota, medio enterrada; la boca mira a -X"""
    m = Malla(); n = 26; k = np.random.default_rng(3); perf = [(.62, -1.72), (.80, -1.74), (.82, -1.52), (.60, -1.36), (.66, -1.15), (1.12, -.72), (1.36, -.1), (1.30, .5), (1.02, 1.05), (.66, 1.38)]; q = len(perf)
    falta = lambda i, j: i in (5, 6, 7) and (j % n) in ((3, 4, 5, 6), (2, 3, 4, 5, 6, 7), (4, 5, 6))[i-5]          # el pedazo que le falta, arriba
    for inv, d in ((False, 0), (True, .09)):
        V = [(y, .78+(r-d)*sin(a)*.98, (r-d)*cos(a)) for r, y in perf for a in np.linspace(0, 2*pi, n, endpoint=False)]; F = [(i*n+j, i*n+(j+1) % n, (i+1)*n+(j+1) % n, (i+1)*n+j)[::-1 if inv else 1] for i in range(q-1) for j in range(n) if not falta(i, j)]
        m.sumar(V, F, 'barro' if not inv else 'barro_adentro')
    m.sumar(V[-n:], [tuple(range(n))], 'barro_adentro'); V = [(y, .78+r*sin(a)*.98, r*cos(a)) for r, y in ((1.375, -.18), (1.385, .08)) for a in np.linspace(0, 2*pi, n, endpoint=False) if not 2 <= round(a/(2*pi)*n) <= 8]; L = len(V)//2
    m.sumar(V, [(j, j+1, L+j+1, L+j) for j in range(L-1) if j != 1], 'barro_claro')
    for x, z, g, s in ((.5, 1.75, .4, .5), (-.6, 1.9, 2., .34), (1.7, .9, 1.2, .3)): P = giro_y(np.array([(-.5, 0, -.3), (.4, .10, -.45), (.6, .02, .3), (-.2, .16, .4)])*s*1.5, g)+[x, .1, z]; m.sumar(np.r_[P, P-[0, .09, 0]], [(3, 2, 1, 0), (4, 5, 6, 7)]+[(i, (i+1) % 4, 4+(i+1) % 4, 4+i) for i in range(4)], 'barro')
    a = np.linspace(0, 2*pi, 8, endpoint=False)+AFINA; m.guardar(terr+'/vasija', [np.array([(y, .78+r*sin(w), r*cos(w)) for r, y in ((.8, -1.7), (1.34, -.6), (1.34, .5), (.7, 1.38)) for w in a])])
def sogas():
    """soga ritual atada a la rama (en los ejes de la rama), con papeles y borlas"""
    m = Malla()
    for x0, gir in ((-11, 3), (8.5, 4)):
        t = np.linspace(0, 1, 17*gir); a = t*2*pi*gir; soga(m, np.c_[x0+t*.42*gir, -.13+.72*np.sin(a), 1.62*np.cos(a)], .17, 3.)
        for s in (-1, 1):
            for x, al in ((x0+.2, .95), (x0+gir*.42-.1, .8)): papelitos(m, (x, -.45, s*1.72), al)
            borla(m, (x0+gir*.21, -.55, s*1.70), .75)
    m.guardar(terr+'/sogas')
def reloj():
    """termometro de terrario, pegado al vidrio; mira a +Z"""
    m = Malla(); n = 28; A = np.linspace(0, 2*pi, n, endpoint=False); a = lambda r, z: [(r*cos(w), r*sin(w), z) for w in A]
    m.sumar(a(1.3, 0)+a(1.3, .22)+a(1.16, .30)+a(1.08, .20), [(i*n+j, i*n+(j+1) % n, (i+1)*n+(j+1) % n, (i+1)*n+j) for i in range(3) for j in range(n)], 'chapa'); m.sumar(a(1.1, .2), [tuple(range(n))], 'dial', [(.5+.5*cos(w), .5-.5*sin(w)) for w in A])
    d = np.array([-.55, .83, 0]); s = np.array([.83, .55, 0])*.05; m.sumar([s-d*.2+[0, 0, .25], d*.9+[0, 0, .25], -s-d*.2+[0, 0, .25]], [(0, 1, 2)], 'faja'); m.guardar(terr+'/reloj')


def cueva_choque():
    """la cueva de siempre. Es muy despareja para prismas: el choque es su misma malla con menos caras, y la boca, maciza donde empieza lo negro"""
    cap = {}; g0 = Malla.guardar; Malla.guardar = lambda s, r, *a, **k: cap.update(m=s); cueva(); Malla.guardar = g0; m = cap['m']
    me = bpy.data.meshes.new('t'); nv = len(m.V[0]); me.from_pydata(m.V[0].tolist(), [], [f for f in m.F if max(f) < nv]); o = bpy.data.objects.new('t', me); bpy.context.scene.collection.objects.link(o); d = o.modifiers.new('d', 'DECIMATE'); d.ratio = 620/len(me.polygons)
    q = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get())); V, F = [tuple(v.co) for v in q.vertices], [tuple(p.vertices) for p in q.polygons]; bpy.data.objects.remove(o)
    m.caja((-3.1, -4.2, -1.41), (3.1, -.3, .5), 'negro', bis=.01); m.guardar(terr+'/cueva', [np.array([(x, y, z) for x in (-3.1, 3.1) for y in (-4.2, -.3) for z in (-1.4, .5)])], (V, F))
def cactus_choque():
    """los tres cactus chicos con su choque, y un cardon grande"""
    cap = {}; g0 = Malla.guardar; Malla.guardar = lambda s, r, *a, **k: cap.update({r.split('/')[-1]: s}); cactus(); Malla.guardar = g0; c = lambda x, z, r, y0, y1: np.array([(x+r*cos(a), y, z+r*sin(a)) for a in np.arange(8)*pi/4+AFINA for y in (y0, y1)])
    cap['cactus_alto'].guardar(terr+'/cactus_alto', [c(0, 0, .43, -.1, 2.85), np.array([(s*x, y, z) for s in (-1, 1) for x, y in ((0, 1.0), (1.1, 1.3), (1.1, 2.4), (0, 2.7)) for z in (-.24, .24)])])
    cap['cactus_bola'].guardar(terr+'/cactus_bola', [c(0, 0, .66, -.1, 1.05)]); cap['nopal'].guardar(terr+'/nopal', [bulto(V, .3, 96) for V in cap['nopal'].V if len(V) > 60])
    m = Malla(); costillas(m, [(.04*sin(y), y, 0) for y in np.linspace(-.3, 6.2, 9)], .62, 11, vuelta=4.); ch = [c(0, 0, .62, -.3, 6.6)]
    for w, y, al, r in ((.5, 2.1, 2.3, .38), (2.9, 2.9, 1.7, .35), (4.6, 1.6, 1.5, .34)):
        d = np.array([cos(w), 0, sin(w)]); a = np.linspace(-pi/2, 0, 6); C = [d*.45+[0, y, 0]]+[d*(.8+.55*cos(q))+[0, y+.55+.55*sin(q), 0] for q in a]+[d*1.35+[0, y+.55+al, 0]]; costillas(m, C, r, 8); p = d*1.35; ch.append(np.r_[c(p[0], p[2], r, y+.1, y+.8+al), c(d[0]*.5, d[2]*.5, .3, y-.1, y+.4)]); flor(m, p+[0, y+.92+al, 0], .24)
    for w in (0, 2, 4): flor(m, np.array([.3*cos(w), 6.72, .3*sin(w)]), .24)
    m.guardar(terr+'/cardon', ch)
def lampara_choque():
    cap = {}; g0 = Malla.guardar; Malla.guardar = lambda s, r, *a, **k: cap.update(m=s); lampara(); Malla.guardar = g0
    cap['m'].guardar(terr+'/lampara', [np.array([(r*cos(a), y, r*sin(a)) for r, y in ((1.70, -.8), (1.62, -.55), (1.0, .32), (.33, .62), (.30, 1.0)) for a in np.arange(12)*pi/6])])
def craneo_choque():
    cap = {}; g0 = Malla.guardar; Malla.guardar = lambda s, r, *a, **k: cap.update(m=s); craneo(); Malla.guardar = g0; m = cap['m']; V = m.V[0]
    m.guardar(terr+'/craneo', [bulto(V, 0, 94), np.array([(x, y, z) for x, y in ((.75, 0), (.85, .35), (1.45, .35), (1.55, 0)) for z in (-.55, .6)])])
def agave():
    """mata de hojas carnosas con puas"""
    m = Malla(); k = np.random.default_rng(6)
    for c, (n, al, ab) in enumerate(((9, 1.5, .95), (8, 1.7, .6), (5, 1.75, .25))):
        for i in range(n):
            a = 2*pi*(i+.5*c)/n+k.uniform(-.15, .15); d = np.array([cos(a), 0, sin(a)]); s = np.array([-sin(a), 0, cos(a)]); t = np.linspace(0, 1, 7); L = al*k.uniform(.85, 1.1); C = [d*(.12+ab*L*(q**.8))+[0, L*(1.05*q-.35*ab*q*q), 0] for q in t]; an = [.17, .21, .22, .19, .14, .08, .005]
            V = [c_+o for c_, w in zip(C, an) for o in (-s*w, d*w*.3-np.array([0, w*.35, 0]), s*w)]; m.sumar(V, [(i_*3+j, i_*3+j+1, (i_+1)*3+j+1, (i_+1)*3+j) for i_ in range(6) for j in range(2)], 'agave', [(q, u) for i_ in range(6) for j in range(2) for q, u in ((t[i_], j/2), (t[i_], (j+1)/2), (t[i_+1], (j+1)/2), (t[i_+1], j/2))])
    m.guardar(terr+'/agave')                                             # sin choque: son hojas, y una mata maciza contra el vidrio deja a la arana encerrada con la cola


def detalles_nuevos():
    """canto rodado, pastos secos y huesitos apoyados en los medanos: el centro queda libre para pelear"""
    m = Malla(); bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=1, radius=1); B = np.array([v.co for v in bm.verts]); T = [tuple(v.index for v in f.verts) for f in bm.faces]; bm.free(); k = np.random.default_rng(17)
    libre = lambda x, z: not (abs(x) < 6.5 and z < -Z+6) and np.hypot(x-6.3, z-17.6) > 2.5 and np.hypot(x-18, z-14) > 2.6
    def borde(f):
        t = k.random()**1.6*f+.3; return (k.uniform(-X, X)*.96, k.choice([-1, 1])*(Z-t)) if k.random() < .56 else (k.choice([-1, 1])*(X-t), k.uniform(-Z, Z)*.96)
    for _ in range(46):
        gx, gz = borde(3.6)
        for _ in range(int(k.integers(3, 10))):
            x, z = gx+k.normal(0, .8), gz+k.normal(0, .55)
            if not libre(x, z) or abs(x) > X-.2 or abs(z) > Z-.2: continue
            r = min(k.gamma(2.2, .08)+.06, .5); V = B*(1+k.uniform(-.17, .17, (12, 1)))*[r*k.uniform(.9, 1.4), r*.7, r]; m.sumar(giro_y(V, k.uniform(0, 6.28))+[x, r*.28+float(alto_medano(x, z)), z], T, k.choice(['canto', 'canto_claro', 'canto_oscuro'], p=[.5, .2, .3]))
    for _ in range(44):                                                    # matas de pasto seco
        x, z = borde(3.0)
        if not libre(x, z): continue
        e = k.uniform(.8, 1.5); y = float(alto_medano(x, z))-.08
        for _ in range(int(k.integers(8, 14))):
            a = k.uniform(0, 6.28); al = k.uniform(.5, 1.25)*e; d = np.array([cos(a), 0, sin(a)]); s = np.array([-sin(a), 0, cos(a)])*.05*e; p = np.array([x, y, z])+d*k.uniform(0, .16); ab = k.uniform(.2, .65); q = p+d*ab*.35*al+[0, al*.62, 0]; u = p+d*ab*al+[0, al*.92, 0]
            m.sumar([p-s, p+s, q+s*.8, q-s*.8, u], [(0, 1, 2, 3), (3, 2, 4)], 'pasto')
    m.guardar(terr+'/detalles')


TODO = dict(medanos=medanos, riscos=riscos, repisas=repisas, arbol=arbol, tronco_hueco=tronco_hueco, portal=portal, farol=farol, espadas=espadas, estandarte=estandarte, plato=plato, vasija=vasija, sogas=sogas, reloj=reloj, cueva=cueva_choque, cactus=cactus_choque, craneo=craneo_choque, lampara=lampara_choque, agave=agave, detalles=detalles_nuevos)
if __name__ == '__main__':
    for n in sys.argv[3:] or TODO: TODO[n]()
