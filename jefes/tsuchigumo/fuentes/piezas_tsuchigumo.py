"""Las formas de la tsuchigumo y su esqueleto. Salen del boceto que aprobó DrSaper.
Medidas del boceto; armar_tsuchigumo.py achica todo por ESCALA. Frente = -Y, arriba = +Z, izquierda del jefe = +X."""
import math, random
import numpy as np
import bpy  # noqa: trae mathutils
from mathutils import Matrix

ESCALA = .68
A = lambda *a: np.array(a, float)
def uni(v): return v / (np.linalg.norm(v) + 1e-9)
def esc(s, p): return A(p[0] * s, p[1], p[2])

# ---------- colores: cada uno es un cuadradito de la textura (pintura_tsuchigumo.py) ----------
COLORES = dict(piel='2c1f22', piel2='4a3232', ocre='b8863a', pelo='553629', peloc='c9b184', colm='120b10', placa='9a8760', placa2='c3b08a', borde='140c12',
               mblanca='efeade', mblanca2='b7ad9c', traza='4a1f33', cuerno_osc='2a1c1c', mnegra='17121a', mnegra2='2c232f', oro='d9a531', cuerno_cla='e8dcc0',
               cuenca='070406', f0='5a0a1e', f1='d8341a', f2='ff8a14', f3='ffe9a0', luz='ffffff', diente='f3eedd',
               carne='741828', carne2='3d0812', hondo='0d0205', sangre='5c0c1a', costra='b9a882', cuenta='7a4a24', borla='f3eedd', seda='e8e4da')
NOMBRES = list(COLORES)


class P:
    """v: vértices; f: caras; uv: por esquina; w: {hueso: peso por vértice}"""
    def __init__(s, v, f, uv, w=None): s.v, s.f, s.uv, s.w = np.asarray(v, float), [tuple(int(i) for i in c) for c in f], uv, w or {}
    def hueso(s, n): s.w = {n: np.ones(len(s.v))}; return s


def celda(color):       # el medio del cuadradito del color, en la mitad de arriba de la textura
    i = NOMBRES.index(color); return ((i % 8 + .5) / 8, 1 - (i // 8 + .5) / 16)


def junta_(v, f, color, h): q = celda(color); return P(v, f, [(q,) * len(c) for c in f]).hueso(h)


def rejilla(G, color, h, cu=False, cv=False, uv=None):
    G = np.asarray(G, float); a, b = G.shape[:2]; i = lambda x, y: (x % a) * b + (y % b)
    f = [(i(x, y), i(x + 1, y), i(x + 1, y + 1), i(x, y + 1)) for x in range(a if cu else a - 1) for y in range(b if cv else b - 1)]
    p = junta_(G.reshape(-1, 3), f, color, h)
    if uv is not None: p.uv = [tuple(uv[k] for k in c) for c in p.f]
    return p


def curva(p, n=4, cerr=False):
    p = np.array(p, float); m = len(p); o = []
    for i in range(m if cerr else m - 1):
        g = lambda k: p[k % m] if cerr else p[min(max(k, 0), m - 1)]
        a, b, c, d = g(i - 1), g(i), g(i + 1), g(i + 2)
        for t in np.linspace(0, 1, n, endpoint=False): o.append(.5 * ((2 * b) + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    if not cerr: o.append(p[-1])
    return np.array(o)


def tubo(p, r, color, h, n=10, k=4, cerr=False, recto=False):
    q = np.array([list(a) + [b] for a, b in zip(p, r)], float); c = q if recto else curva(q, k, cerr); X = c[:, :3]; R = np.maximum(c[:, 3], .004)
    T = np.roll(X, -1, 0) - np.roll(X, 1, 0) if cerr else np.gradient(X, axis=0); T /= np.linalg.norm(T, axis=1)[:, None] + 1e-9
    u = uni(np.cross(T[0], [.13, .2, 1.])); G = []
    for i in range(len(X)):
        u = uni(u - T[i] * u.dot(T[i])); w = np.cross(T[i], u); G.append([X[i] + R[i] * (math.cos(a) * u + math.sin(a) * w) for a in np.linspace(0, 2 * math.pi, n, endpoint=False)])
    if not cerr: G = [[X[0]] * n] + G + [[X[-1]] * n]
    return rejilla(G, color, h, cu=cerr, cv=True)


def huevo(c, r, color, h, rot=(0, 0, 0), f=None, n=10):
    R = np.array((Matrix.Rotation(rot[2], 3, 'Z') @ Matrix.Rotation(rot[1], 3, 'Y') @ Matrix.Rotation(rot[0], 3, 'X'))); G = []
    for i in range(n + 1):
        t = math.pi * min(max(i / n, .004), .996); l = []
        for j in range(int(n * 1.6)):
            a = 2 * math.pi * j / int(n * 1.6); p = A(math.sin(t) * math.cos(a), math.sin(t) * math.sin(a), math.cos(t))
            if f: p = p * f(p)
            l.append(R @ (p * np.array(r)) + np.array(c))
        G.append(l)
    return rejilla(G, color, h, cv=True)


def pua(a, b, r, color, h):          # un pelo: tres caras
    d = uni(b - a); u = uni(np.cross(d, [.3, .5, .8])); w = np.cross(d, u)
    v = [a + r * u, a - r * .5 * u + r * .87 * w, a - r * .5 * u - r * .87 * w, b]
    return junta_(v, [(0, 1, 3), (1, 2, 3), (2, 0, 3)], color, h)


# ---------- esqueleto: los puntos de cada cadena en reposo (la pose del boceto, con la katana en el lomo) ----------
PATAS = {  # de adelante hacia atrás; x para la izquierda del jefe (+X), la derecha es el espejo
    'pata1': [(2.0, -1.2, 4.5), (4.4, -2.6, 9.0), (5.7, -3.6, 12.2), (6.6, -5.0, 11.6), (7.0, -5.9, 10.2)],
    'pata2': [(2.25, -.2, 4.4), (5.7, -1.3, 7.5), (7.9, -2.3, 4.6), (8.8, -3.0, 1.2), (9.3, -3.4, .15)],
    'pata3': [(2.2, .9, 4.4), (5.6, 2.0, 7.4), (7.9, 3.0, 4.4), (8.7, 3.9, 1.2), (9.2, 4.4, .15)],
    'pata4': [(1.7, 1.8, 4.4), (4.2, 4.9, 8.2), (5.9, 7.5, 5.4), (6.8, 9.0, 1.5), (7.3, 9.7, .15)],
    'palpo': [(1.6, -1.8, 4.3), (2.5, -3.4, 4.9), (2.75, -4.7, 3.2), (2.7, -5.4, 1.5)]}
RADIOS = {'pata1': [.72, .66, .5, .36, .17], 'pata2': [.72, .66, .5, .36, .17], 'pata3': [.7, .64, .5, .36, .17], 'pata4': [.75, .7, .55, .4, .18], 'palpo': [.48, .46, .36, .2]}
LETRA = 'abcd'

# la herida y la katana: dónde están en el lomo
AC, AR, AT = A(0, 5.9, 6.7), A(3.9, 4.4, 3.4), .34
RAB = np.array(Matrix.Rotation(AT, 3, 'X'))
def cascara(th, ph, e):      # un punto de la panza. th: 0 adelante, pi atrás; ph: ángulo desde arriba
    p = A(math.sin(th) * math.sin(ph), -math.cos(th), math.sin(th) * math.cos(ph)); return RAB @ (p * (AR + e)) + AC

TH0, PH0 = 1.28, .62
ENTRA = cascara(TH0, PH0, .12)
EJE = uni(A(.34, .06, .94)); LADO = uni(A(.94, 0, -.34)); FRENTE = uni(np.cross(EJE, LADO))
if FRENTE[1] > 0: FRENTE = -FRENTE
def comba(t): return .014 * (t - 3.4) ** 2 - .16
ENTRA_T = .15           # a qué altura de la katana entra en el lomo: de la punta hasta acá está ADENTRO
BASE_ESPADA = ENTRA - EJE * ENTRA_T - LADO * comba(ENTRA_T)
def E(t, o=0, f=0): return BASE_ESPADA + EJE * t + LADO * (o + comba(t)) + FRENTE * f
AGARRE = 7.7            # a qué altura de la katana va el medio de las dos patas
PUNTA_T = -2.6


def hundido(v):
    """el lomo se hunde alrededor de donde entra la hoja"""
    d2 = ((v - ENTRA) ** 2).sum(-1); n = (v - AC) / AR ** 2; n = n / (np.linalg.norm(n, axis=-1)[..., None] + 1e-9)
    return v - n * (.42 * np.exp(-d2 / 1.5))[..., None]


def huesos():
    """(nombre, cabeza, cola, padre)"""
    H = [('raiz', (0, 0, 0), (0, 0, 1.5), None), ('torax', (0, .8, 4.6), (0, -1.6, 5.0), 'raiz'), ('cabeza', (0, -2.0, 5.9), (0, -3.4, 6.4), 'torax'),
         ('abdomen', (0, 2.4, 4.8), (0, 7.5, 7.3), 'torax'), ('sable', tuple(E(AGARRE)), tuple(E(AGARRE - 3)), 'raiz')]
    for s, l in ((1, 'L'), (-1, 'R')):
        H += [(f'quelicero_{l}', tuple(esc(s, (.75, -2.2, 4.35))), tuple(esc(s, (1.05, -4.45, 4.05))), 'torax'),
              (f'colmillo_{l}', tuple(esc(s, (1.02, -4.7, 3.3))), tuple(esc(s, (.22, -4.55, 1.15))), f'quelicero_{l}')]
        for n, pts in PATAS.items():
            padre = 'torax'
            for i in range(len(pts) - 1):
                H.append((f'{n}{LETRA[i]}_{l}', tuple(esc(s, pts[i])), tuple(esc(s, pts[i + 1])), padre)); padre = f'{n}{LETRA[i]}_{l}'
    return H


# ---------- las mallas ----------
def cuerpo():
    random.seed(3); C, PELO = [], []
    def pelos(a, b, r, cuantos, color, largo, h, ancho=.055):
        d = uni(b - a)
        for _ in range(cuantos):
            v = A(*[random.uniform(-1, 1) for _ in range(3)]); v = uni(v - d * v.dot(d)); p = a + (b - a) * random.random() + v * r * .85
            PELO.append(pua(p, p + (v + d * .7) * largo * random.uniform(.5, 1.1), ancho, color, h))
    # patas y palpos
    for s, l in ((1, 'L'), (-1, 'R')):
        for n, pts in PATAS.items():
            p, R = [esc(s, q) for q in pts], RADIOS[n]
            for i in range(len(p) - 1):
                h = f'{n}{LETRA[i]}_{l}'; a, b, r0, r1 = p[i], p[i + 1], R[i], R[i + 1]
                C.append(tubo([a, a + (b - a) * .35, b], [r0 * .8, r0 * 1.15, r1], 'piel', h, n=12, k=3))
                for t in ([.72] if i < 2 else [.42, .78]):
                    c = a + (b - a) * t; d = (b - a) * .055; r = np.interp(t, [0, .35, 1], [r0 * .8, r0 * 1.15, r1]) * 1.06
                    C.append(tubo([c - d, c + d], [r, r * .97], 'ocre', h, n=12, recto=True))
                largo = np.linalg.norm(b - a)
                pelos(a, b, (r0 + r1) / 2, int(9 * largo) + 6, 'pelo', .48, h); pelos(a, b, (r0 + r1) / 2, int(largo) + 1, 'peloc', .7, h)
                C.append(huevo(b, (r1 * 1.08,) * 3, 'piel2', h, n=8))
            u, d = p[-1], uni(p[-1] - p[-2])
            for k in (-1, 1): C.append(tubo([u, u + d * .5 + A(k * .2, 0, .05), u + d * .75 + A(k * .34, 0, -.3)], [.14, .09, .005], 'colm', h, n=6, k=3))
    # cefalotórax
    C.append(huevo((0, 0, 4.7), (2.45, 2.9, 1.55), 'piel', 'torax', rot=(-.12, 0, 0), f=lambda p: 1 + .05 * abs(p[0]) ** 2, n=22))
    def lomo(x, y, e=0): k = 1 - (x / 2.45) ** 2 - (y / 2.9) ** 2; return A(x, y, 4.7 + 1.55 * math.sqrt(max(k, 0)) + e - .108 * y)
    for s in (-1, 1):
        for ang in (-.9, -.3, .3, .9):
            C.append(tubo([lomo(s * t * 2.2 * math.cos(ang), .5 + t * 2.5 * math.sin(ang), .01) for t in np.linspace(.12, .88, 6)], [.01] + [.07] * 4 + [.01], 'piel2', 'torax', n=6, k=3))
    for _ in range(420):
        x, y = random.uniform(-2.3, 2.3), random.uniform(-1.2, 2.6)
        if (x / 2.45) ** 2 + (y / 2.9) ** 2 < .95: p = lomo(x, y, -.05); PELO.append(pua(p, p + A(x * .08, .18, random.uniform(.2, .45)), .045, 'pelo', 'torax'))
    C.append(huevo((0, -2.1, 5.6), (1.5, 1.0, 1.0), 'piel2', 'cabeza', rot=(-.3, 0, 0), n=16))
    # quelíceros, colmillos
    for s, l in ((1, 'L'), (-1, 'R')):
        b = lambda p: esc(s, p) - A(0, -.15, .6)
        C.append(tubo([b(p) for p in [(.75, -2.2, 4.95), (.95, -3.45, 5.2), (1.05, -4.45, 4.65), (1.02, -4.75, 3.85)]], [.6, .92, .72, .4], 'piel', f'quelicero_{l}', n=16, k=5))
        C.append(tubo([b(p) for p in [(1.02, -4.7, 3.9), (1.05, -4.95, 2.85), (.72, -4.85, 2.0), (.22, -4.55, 1.75)]], [.38, .29, .17, .01], 'colm', f'colmillo_{l}', n=12, k=5))
        pelos(b((.9, -3.0, 5.3)), b((1.05, -4.5, 4.5)), .8, 70, 'peloc', .55, f'quelicero_{l}'); pelos(b((1.05, -4.5, 3.9)), b((1.05, -4.7, 3.3)), .38, 20, 'peloc', .8, f'quelicero_{l}')
    # panza, con las placas y la herida
    C.append(huevo(AC, AR, 'piel', 'abdomen', rot=(AT, 0, 0), n=26))
    C.append(huevo((0, 2.6, 4.7), (.9, 1.0, .75), 'piel2', 'abdomen'))
    for i in range(6):
        a0 = .36 + i * .37; G = []; ancho = .62 - .045 * abs(i - 1.6)
        for u in np.linspace(0, 1, 6):
            G.append([cascara(a0 + u * (.37 * (1 - .45 * (abs(v) / ancho) ** 3)) + .09 * (v / ancho) ** 2, v, .06 + .2 * u) for v in np.linspace(-ancho, ancho, 17)])
        C.append(rejilla(G, 'placa', 'abdomen'))
        C.append(tubo([G[-1][j] for j in range(0, 17)], [.04] + [.11] * 15 + [.04], 'borde', 'abdomen', n=6, recto=True))
        C.append(tubo([G[3][j] for j in range(2, 15)], [.01] + [.055] * 11 + [.01], 'placa2', 'abdomen', n=5, recto=True))
    for s in (-1, 1):
        C.append(tubo([cascara(math.pi * .93, s * .5, 0), cascara(math.pi * .97, s * .6, .6), cascara(math.pi * .99, s * .7, 1.3)], [.34, .22, .06], 'piel2', 'abdomen', n=8))
    for _ in range(2900):
        th, ph = random.uniform(.2, 3.0), random.choice((-1, 1)) * random.uniform(.68, 3.14)
        if abs(th - TH0) < .45 and abs(ph - PH0) < .45: continue
        p = cascara(th, ph, 0); n = uni((p - AC) / AR ** 2)
        PELO.append(pua(p, p + n * random.uniform(.25, .6) + A(0, .25, 0), .075, 'pelo' if random.random() < .8 else 'ocre', 'abdomen'))
    herida(C, PELO)
    # el collar de cuentas, por detrás de las pinzas
    def collar(t): a = math.pi * t; return A(-3.35 * math.cos(a), -1.5 - 1.7 * math.sin(a), 5.0 - 3.3 * math.sin(a) ** 1.5)
    for i in range(25): C.append(huevo(collar(i / 24), (.36,) * 3, 'cuenta', 'torax', n=8))
    c = collar(.5); C.append(huevo(c + A(0, -.1, -.45), (.4, .36, .4), 'cuenta', 'torax'))
    C.append(tubo([c + A(0, -.15, -.8), c + A(0, -.2, -1.2), c + A(0, -.2, -1.6)], [.1, .3, .1], 'borla', 'torax', n=8))
    return C, PELO


def herida(C, PELO):
    """la katana está CLAVADA: el lomo se hunde, las placas se rompen y la carne hinchada se cierra y sube abrazando la hoja"""
    rng = random.Random(11); R = rng.uniform
    for q in C + PELO:
        if 'abdomen' not in q.w: continue
        q.v = hundido(q.v)
        # lo que quedaba justo encima del tajo (placas, pelos, grietas) se rompe
        placa = q.uv[0][0] in (celda('placa'), celda('placa2'), celda('borde'), celda('pelo'), celda('ocre'))
        if placa:
            quedan = [i for i, c in enumerate(q.f) if np.linalg.norm(q.v[list(c)].mean(0) - ENTRA) > 1.25 + .3 * math.sin(7 * i)]
            q.uv = [q.uv[i] for i in quedan]; q.f = [q.f[i] for i in quedan]
    C[:] = [q for q in C if q.f]; PELO[:] = [q for q in PELO if q.f]
    n_sup = uni((ENTRA - AC) / AR ** 2)
    def sobre(p, e):                                        # el punto del lomo (ya hundido) más cerca de p, levantado e
        u = (RAB.T @ (p - AC)) / AR; u = uni(u); q = hundido(AC + RAB @ (u * AR)); return q + n_sup * e
    AN = np.linspace(0, 2 * math.pi, 40, endpoint=False)
    onda = [1 + .16 * math.sin(3 * a + 1) + .09 * math.sin(7 * a) + R(-.05, .05) for a in AN]
    def boca(a, ra, rb, h, k):                              # un anillo alrededor de la hoja, a la altura h sobre la entrada
        t = ENTRA_T + h
        return E(t, ra * k * math.cos(a), rb * k * math.sin(a))
    def falda(k_, e): return [sobre(ENTRA + (LADO * math.cos(a) * 1.9 + FRENTE * math.sin(a) * 1.65) * k * k_, e) for a, k in zip(AN, onda)]
    def boca_(ra, rb, h, parejo=False): return [boca(a, ra, rb, h, 1 if parejo else k) for a, k in zip(AN, onda)]
    anillos = [('piel2', falda(1.0, -.08)), ('piel2', falda(.72, .3)),
               ('carne2', boca_(1.08, .9, .28)), ('carne2', boca_(.86, .66, .66)), ('carne', boca_(.66, .45, .9)),
               ('carne', boca_(.5, .29, .98)),                                          # el labio
               ('carne2', boca_(.36, .15, .92, True)), ('hondo', boca_(.31, .085, .74, True)),     # se cierra contra la hoja
               ('hondo', boca_(.02, .01, .1, True))]
    for (_, ra), (col, rb) in zip(anillos, anillos[1:]):
        C.append(rejilla([ra, rb], col, 'abdomen', cv=True))
    # la sangre que trepó por la hoja
    sube = [1.2 + .22 * max(0, math.sin(5 * a)) + .35 * max(0, math.sin(2 * a + .7)) ** 6 for a in AN]
    C.append(rejilla([[boca(a, .325, .095, .82, 1) for a in AN], [boca(a, .315 - .02 * abs(math.cos(a)), .085, h, 1) for a, h in zip(AN, sube)]], 'sangre', 'abdomen', cv=True))
    # pliegues de la carne que tiran hacia la hoja
    for i in range(2, 40, 7):
        pts = [anillos[k][1][i] + n_sup * e for k, e in ((0, .04), (1, .06), (2, .05), (3, .04), (4, .03), (5, .0))]
        C.append(tubo(pts, [.01, .035, .045, .04, .025, .005], 'carne2', 'abdomen', n=5, k=3))
    # pedazos de placa partidos, levantados alrededor
    for k in range(9):
        a = math.tau * k / 9 + R(-.2, .2); d = LADO * math.cos(a) + FRENTE * math.sin(a); t = uni(np.cross(d, n_sup)); w = R(.28, .45)
        pie = sobre(ENTRA + d * R(1.75, 2.0), .07); alto = n_sup * R(.25, .6)
        v = [pie - t * w, pie + t * w, pie - d * R(.25, .5) + t * w * R(.3, .8) + alto, pie - d * R(.05, .2) + alto * .6, pie - d * R(.3, .55) - t * w * R(.3, .8) + alto * .8]
        v += [q - n_sup * .11 for q in v]
        caras = [(0, 1, 2, 3, 4), (9, 8, 7, 6, 5)] + [(i, i + 5, (i + 1) % 5 + 5, (i + 1) % 5) for i in range(5)]
        C.append(junta_(v, caras, 'placa' if k % 3 else 'costra', 'abdomen'))
    # grietas y venas oscuras
    for k in range(10):
        a = math.tau * k / 10 + R(-.2, .2); pts = []
        for q, j in ((1.3, 0), (1.75, .16), (2.2, -.08), (2.8, .1)):
            pts.append(sobre(ENTRA + (LADO * math.cos(a + j) + FRENTE * math.sin(a + j)) * q, .09))
        C.append(tubo(pts, [.09, .065, .045, .008], 'hondo', 'abdomen', n=5, k=3))
    # la sangre que chorrea desde la boca
    ph_e, th_e = PH0, TH0
    for da, largo, sale in ((-.25, 1.25, 0), (.05, 1.7, 1), (.4, 1.0, 2)):
        pts = [anillos[5][1][int(((math.pi * .1 + sale * .9) / math.tau) * 40) % 40], anillos[3][1][int(((math.pi * .1 + sale * .9) / math.tau) * 40) % 40] + n_sup * .08, anillos[1][1][int(((math.pi * .1 + sale * .9) / math.tau) * 40) % 40] + n_sup * .1]
        for q in np.linspace(.35, 1, 6): pts.append(hundido(cascara(th_e + da * q + .06 * math.sin(9 * q), ph_e + q * largo, 0)) + n_sup * .1)
        C.append(tubo(pts, [.08, .14, .16, .13, .11, .1, .09, .085, .12], 'sangre', 'abdomen', n=6, k=3))
        C.append(huevo(pts[-1], (.15, .15, .2), 'sangre', 'abdomen', n=6))


def mascara(negra):
    """la media máscara de demonio: blanca en la fase 1, negra con oro en la 2. Devuelve (la máscara y sus cuernos, lo pintado encima, los ojos)"""
    MK, TRA, CUE = ('mnegra', 'oro', 'cuerno_cla') if negra else ('mblanca', 'traza', 'cuerno_osc'); H = 'cabeza'
    base, pint, ojos = [], [], []
    # como en el boceto: agrandada 1.45 alrededor de (0, -2.3, 5.4) y corrida adelante y arriba
    K, c0, corre = 1.0, A(0, -2.3, 5.4), A(0, 0, 0)
    ym = lambda x, z: -3.5 + .2 * x * x + .06 * (z - 5.9) ** 2
    def M(x, z, e=0): return A(x, ym(x, z) - e, z)
    BORDE = [(4.72, .62), (5.05, 1.05), (5.35, 1.12), (5.55, 1.75), (5.95, 1.55), (6.35, 1.62), (6.7, 1.42), (6.95, .95), (7.05, .45)]
    G = []
    for z in np.linspace(4.72, 7.05, 30):
        w = np.interp(z, [p[0] for p in BORDE], [p[1] for p in BORDE])
        G.append([M(u * w, z, .16 * math.exp(-(u * w / .17) ** 2) * max(0, min(1, (z - 5.25) * 2, (6.6 - z) * 2))) for u in np.linspace(-1, 1, 33)])
    G = np.array(G); det = G + A(0, .22, 0)
    base.append(rejilla(G, MK, H)); base.append(rejilla(det[:, ::-1], MK, H))
    canto = [G[0], G[:, -1], G[-1][::-1], G[::-1, 0]]; atras = [det[0], det[:, -1], det[-1][::-1], det[::-1, 0]]
    for a, b in zip(canto, atras): base.append(rejilla([a, b], MK, H))
    def linea(s, pts, r, color=TRA, e=.14): pint.append(tubo([M(s * x, z, e) for x, z in pts], [.006] + [r] * (len(pts) - 2) + [.004], color, H, n=6, k=4))
    def placa(s, pts, color, e):
        p = curva([(x, z, 0) for x, z in pts], 4, True)[:, :2]; c = p.mean(0)
        ojos.append(rejilla([[M(s * (c[0] + (q[0] - c[0]) * t), c[1] + (q[1] - c[1]) * t, e) for q in p] for t in np.linspace(.02, 1, 5)], color, H, cv=True))
    for s in (-1, 1):
        placa(s, [(.1, 5.75), (.62, 5.56), (1.2, 5.82), (1.74, 6.56), (.95, 6.4), (.34, 6.14)], 'cuenca', .15)
        placa(s, [(.2, 5.78), (.62, 5.72), (1.05, 5.92), (1.5, 6.38), (.92, 6.24), (.42, 6.04)], 'f0', .17)
        cx, cz = .74, 5.99
        for m, rx, rz, e in (('f1', .33, .235, .19), ('f2', .23, .185, .21), ('f3', .11, .12, .23)):
            placa(s, [(cx + rx * math.cos(t), cz + rz * math.sin(t)) for t in np.linspace(0, 2 * math.pi, 9)[:-1]], m, e)
        placa(s, [(cx, cz + .22), (cx + .045, cz), (cx, cz - .22), (cx - .045, cz)], 'cuenca', .25)
        ojos.append(huevo(M(s * (cx + .14), cz + .09, .28), (.045,) * 3, 'luz', H, n=5))
        linea(s, [(.1, 6.02), (.45, 6.27), (1.0, 6.5), (1.55, 6.7), (1.62, 6.72)], .07)
        linea(s, [(.07, 6.25), (.2, 6.55), (.5, 6.8), (.95, 6.88), (1.1, 6.78)], .05)
        linea(s, [(.5, 5.5), (.85, 5.42), (1.25, 5.55), (1.62, 5.62), (1.66, 5.65)], .065)
        linea(s, [(.6, 5.22), (.85, 5.2), (1.05, 5.32), (1.1, 5.36)], .045)
        for x, z, r in [(.27, 6.74, .115), (.62, 6.66, .09), (.92, 6.62, .07)]:
            for m, k, e in (('cuenca', 1.45, .15), ('f1', 1, .18), ('f3', .4, .21)):
                placa(s, [(x, z + r * 1.25 * k), (x + r * .75 * k, z), (x, z - r * 1.25 * k), (x - r * .75 * k, z)], m, e)
        base.append(tubo([esc(s, p) for p in [(.62, -3.1, 6.85), (1.15, -3.2, 7.7), (1.75, -3.0, 8.35), (2.45, -2.5, 8.7)]], [.27, .2, .11, .005], CUE, H, n=9))
        base.append(tubo([esc(s, p) for p in [(1.45, -2.9, 6.55), (2.0, -2.85, 6.9), (2.45, -2.6, 7.4)]], [.15, .09, .005], CUE, H, n=7))
        base.append(tubo([M(s * .55, 4.9, .1), M(s * .63, 4.5, .35), M(s * .52, 4.1, .3)], [.14, .09, .005], 'diente', H, n=7))
    pint.append(tubo([M(x, 4.98 + .09 * math.cos(7 * x), .13) for x in np.linspace(-.9, .9, 15)], [.01] + [.085] * 13 + [.01], 'cuenca', H, n=6, k=3))
    linea(1, [(0, 6.55), (0, 6.8), (0, 7.02), (0, 7.05)], .05)
    K = 1.45; corre = A(0, -.35, .85)
    for q in base + pint + ojos: q.v = c0 + (q.v - c0) * K + corre
    return base, pint, ojos


def katana():
    """la Kumokiri, en su lugar del lomo. Todo cuelga del hueso 'katana'. La textura de la mitad de abajo es suya (pintura)."""
    C = []; T = np.linspace(PUNTA_T, 5.72, 110); H = .27; K = 'sable'
    def perfil(t):
        u = min(1, max(0, (t - PUNTA_T) / .95)); w = H * (1.0 + .14 * (t - PUNTA_T) / 8.3); return -w + 2 * w * (1 - u) ** 1.9 * .98, w * (1 - .06 * (1 - u) ** 2), w
    # a lo ancho, del filo (0) al lomo (1): la v de la textura es el ancho y la u el largo
    ANCHO = ((0, 0), (.16, .5), (.3, .75), (.45, .8), (.66, 1.0), (.69, 1.0), (.96, .7), (1, 0))
    # las dos caras en un solo tubo cerrado, para que las normales queden hacia afuera de los dos lados
    G, uv = [], []
    vuelta = [(k, z, 1) for k, z in ANCHO] + [(k, z, -1) for k, z in ANCHO[-2:0:-1]]
    for t in T:
        e, s_, w = perfil(t); g = .075 * min(1, (t - PUNTA_T) / 1.2 + .15)
        G.append([E(t, e + (s_ - e) * k, f_ * z * g) for k, z, f_ in vuelta]); uv += [((t - PUNTA_T) / (5.72 - PUNTA_T) * .996 + .002, .02 + .46 * k) for k, z, f_ in vuelta]
    C.append(rejilla(G, 'luz', K, cv=True, uv=uv))
    def pieza(ts, ra, rb, color, n=16):
        G = [[E(t, a * math.cos(g), b_ * math.sin(g)) for g in np.linspace(0, 2 * math.pi, n, endpoint=False)] for t, a, b_ in zip(ts, ra, rb)]
        C.append(rejilla([[E(ts[0])] * n] + G + [[E(ts[-1])] * n], color, K, cv=True))
    def tinte(n, x, y): pass
    pieza((5.42, 5.74), (.315, .32), (.095, .1), 'cuenta'); pieza((5.74, 5.80), (.36, .36), (.27, .27), 'cuenta')
    tg = uni(E(5.87) - E(5.79)); U = uni(LADO - tg * LADO.dot(tg)); W = np.cross(tg, U)
    D = lambda a, r, h: E(5.86) + U * (r * math.cos(a)) + W * (r * .92 * math.sin(a)) + tg * h
    AN = np.linspace(0, 2 * math.pi, 32, endpoint=False)
    C.append(rejilla([[D(a, r, h) for a in AN] for r, h in ((.01, -.05), (.52, -.05), (.57, -.065), (.6, 0), (.57, .065), (.52, .05), (.01, .05))], 'mnegra', K, cv=True))
    for h in (-.057, .057):
        for r in (.47, .33): C.append(tubo([D(a, r, h) for a in AN], [.01] * 32, 'placa2', K, n=4, cerr=True, k=1))
        for k in range(8): C.append(tubo([D(math.tau * k / 8, .22, h), D(math.tau * k / 8, .5, h)], [.01, .01], 'placa2', K, n=4, recto=True))
    pieza((5.92, 5.98), (.34, .34), (.25, .25), 'cuenta')
    # el mango: su propia franja de textura (la trenza)
    TS = np.linspace(5.98, 8.95, 40); N = 28; G, uv = [], []
    for t in TS:
        u = (t - 5.98) / 2.97; r = .25 - .028 * math.sin(math.pi * u)
        G.append([E(t, r * math.cos(a), r * .74 * math.sin(a)) for a in np.linspace(0, 2 * math.pi, N + 1)])
        uv += [(u * .996 + .002, .52 + .23 * k / N) for k in range(N + 1)]
    C.append(rejilla(G, 'luz', K, uv=uv))
    pieza((5.98, 6.16), (.275, .27), (.205, .2), 'mnegra2'); pieza((8.9, 9.1, 9.22), (.25, .25, .17), (.19, .19, .12), 'mnegra2')
    return C
