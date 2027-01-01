"""Las formas de los dos peces de Suigetsu. Acá se cambian las proporciones.
Se arman mirando hacia +X, con el agua en z = 0, y al final se giran: en el juego el frente es -Y y su izquierda +X (como los otros jefes).
Cada pieza guarda cuánto la mueve cada hueso. Las aletas son telas: varias cadenas de huesos a lo ancho, de la raíz a la punta."""
import math, os, sys
import numpy as np
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'mantis', 'fuentes'))
from formas import Pieza, juntar
import pintura_suigetsu as pintura
A = lambda *a: np.array(a, float)
ESCALA = 1.0
rad = math.radians

# espina: (x, alto, medio alto, medio ancho) de la cola a la boca. velos: nombre, lado (1 lomo, -1 panza, 0 cola), de dónde a dónde en la espina,
# ángulos, largos, rayos, cuánto se recorta el borde, cuánto se curva, ondas, cadenas de huesos
GETSU = dict(nombre='getsu', hs=.95, sube=1.0, medio=-1.6,
    s=[(-3.3, 4.7, .46, .24), (-2.4, 5.5, .68, .40), (-1.0, 6.9, 1.15, .70), (.8, 8.3, 1.45, .92), (2.6, 9.05, 1.36, .93), (4.0, 9.15, 1.02, .80), (5.0, 9.02, .60, .55), (5.55, 8.94, .30, .34)],
    velos=[('dorsal', 1, .55, .05, 118, 176, 4.2, 8.2, 20, .12, .62, .42, 5), ('falda', -1, .58, .05, -64, -112, 7.6, 8.4, 26, .12, -.14, .62, 5), ('cola', 0, 0, 0, 152, 262, 11.5, 8.0, 30, .12, .42, .75, 6)],
    capas=True, manga=3.6, pupila=.15)
SUI = dict(nombre='sui', hs=1.12, sube=1.9, medio=-.4,
    s=[(-2.6, 4.9, .62, .32), (-1.8, 5.5, .9, .52), (-.3, 6.5, 1.45, .9), (1.5, 7.4, 1.76, 1.14), (3.3, 7.75, 1.6, 1.14), (4.7, 7.7, 1.18, .95), (5.7, 7.55, .7, .66), (6.3, 7.45, .34, .42)],
    velos=[('dorsal', 1, .58, .20, 104, 146, 2.2, 3.6, 13, .12, .35, .22, 4), ('falda', -1, .52, .14, -66, -94, 3.4, 4.3, 18, .12, -.22, .34, 4)],
    capas=False, manga=3.0, pupila=.22)
RADIO_ABANICO, PLIEGUES, CADENAS_ABANICO = 6.4, 40, 13
ACUESTA_ABANICO = 14          # grados que la parte de arriba va para atrás
TIRAS = 6                     # cuántas aletas entran en la textura, una arriba de la otra
ABRE_VELOS = .24              # cuánto se separan las dos capas de velos de Getsu: de frente es un vestido, no una línea
LARGO_MIN = .25               # a esta altura del agua termina la tela más larga


def cur(p, n=10):
    p = np.array(p, float); m = len(p); o = []; g = lambda k: p[min(max(k, 0), m - 1)]
    for i in range(m - 1):
        a, b, c, d = g(i - 1), g(i), g(i + 1), g(i + 2)
        for t in np.linspace(0, 1, n, endpoint=False): o.append(.5 * ((2 * b) + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return np.array(o + [p[-1]])


class Pez:
    def __init__(s, C):
        s.C = C; s.n = C['nombre']; s.hs = C['hs']; s.H = []; s.EJES = {}; s.M = {k: [] for k in ('cuerpo', 'ojos', 'agallas', 'branquias', 'aletas', 'adorno')}
        s.S = cur([(x, 0, z + C['sube'], h, w) for x, z, h, w in C['s']], 16); s.NS = len(s.S); T = np.gradient(s.S[:, :3], axis=0); s.T = T / np.linalg.norm(T, axis=1)[:, None]; s.UP = np.stack([-s.T[:, 2], 0 * s.T[:, 0], s.T[:, 0]], 1)
        s.IO = s.NS - 1 - 32 - 6; s.O = s.S[s.IO, :3]; F = s.S[-1, :3] - s.O; s.F = F / np.linalg.norm(F); s.U = A(-s.F[2], 0, s.F[0]); s.ws = s.S[s.IO, 4] / 1.04
        # la espina: "centro" es el medio del cuerpo; de ahí la cabeza para adelante y la cola para atrás
        s.ESP = [('cola4', .0), ('cola3', .12), ('cola2', .25), ('cola1', .39), ('centro', .55), ('cabeza', s.IO / (s.NS - 1))]
        en = lambda u: s.en(u)[0][:3]; c = en(.55); s.hueso('raiz', c, c + A(0, 0, 1), None); s.hueso('centro', c, en(.66), 'raiz'); s.hueso('cabeza', en(s.ESP[-1][1]), s.S[-1, :3], 'centro')
        for k, (a, b) in enumerate(((.55, .39), (.39, .25), (.25, .12), (.12, .0))): s.hueso(f'cola{k + 1}', en(a), en(b), 'centro' if k == 0 else f'cola{k}')
        s.cuerpo(); s.cara(); s.velos(); s.halo() if s.n == 'getsu' else (s.corona(), s.abanico())

    def hueso(s, n, a, b, padre, aletea=None, abre=None):
        """aletea: el eje con que va de costado; abre: el eje con que se despliega"""
        s.H.append((n, A(*a), A(*b), padre)); s.EJES[n] = (aletea, abre)
    def en(s, u): i = min(max(u, 0), 1) * (s.NS - 1); j = int(min(i, s.NS - 2)); f = i - j; g = lambda M: M[j] * (1 - f) + M[j + 1] * f; return g(s.S), g(s.T), g(s.UP)
    def h(s, l, y, z): return s.O + s.F * l * s.hs + A(0, y * s.ws, 0) + s.U * z * s.hs
    def espina(s, u):
        """qué huesos mueven un punto del cuerpo según dónde cae en la espina"""
        u = np.asarray(u, float); P = [('cola4', .06), ('cola3', .185), ('cola2', .32), ('cola1', .47), ('centro', .60), ('cabeza', s.IO / (s.NS - 1) - .03)]; w = {}
        for k, (n, c) in enumerate(P):
            x = np.ones_like(u)
            if k: a = P[k - 1][1]; x = np.minimum(x, np.clip((u - a) / (c - a), 0, 1))
            if k < len(P) - 1: b = P[k + 1][1]; x = np.minimum(x, np.clip((b - u) / (b - c), 0, 1))
            w[n] = x
        t = sum(w.values()); return {n: x / t for n, x in w.items()}
    def cerca(s, u): w = s.espina([u]); return max(w, key=lambda n: w[n][0])

    # ---------- herramientas ----------
    def rej(s, P, uv, cierra=False):
        """grilla de puntos [a, b, 3] con su lugar en la textura: uv(i, j)"""
        P = np.asarray(P, float); a, b = P.shape[:2]; f, q = [], []
        for i in range(a - 1):
            for j in range(b if cierra else b - 1): c = ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)); f.append(tuple(x * b + y % b for x, y in c)); q.append(tuple(uv(x, y) for x, y in c))
        return Pieza(P.reshape(-1, 3), f, q)
    def liso(s, c): p = pintura.lugar(s.n, c); return lambda *_: p
    def tubo(s, p, r, color, lados=8, k=4, hueso='cabeza', recto=False, aplasta=1):
        q = np.array([list(a) + [b] for a, b in zip(p, r)], float); c = q if recto else cur(q, k); P = c[:, :3]; R = np.maximum(c[:, 3], .006); T = np.gradient(P, axis=0); T /= np.linalg.norm(T, axis=1)[:, None] + 1e-9
        u = np.cross(T[0], [.13, .2, 1.]); u /= np.linalg.norm(u); G = []
        for i in range(len(P)): u = u - T[i] * u.dot(T[i]); u /= np.linalg.norm(u); w = np.cross(T[i], u); G.append([P[i] + R[i] * (math.cos(a) * u + aplasta * math.sin(a) * w) for a in np.linspace(0, 2 * math.pi, lados, endpoint=False)])
        x = s.rej([[P[0]] * lados] + G + [[P[-1]] * lados], s.liso(color), True); return x.hueso(hueso) if hueso else x
    def huevo(s, c, r, color, n=8, hueso='cabeza'):
        P = [[A(*c) + A(*r) * A(math.sin(t) * math.cos(a), math.sin(t) * math.sin(a), math.cos(t)) for a in np.linspace(0, 2 * math.pi, 2 * n, endpoint=False)] for t in np.linspace(.01, math.pi - .01, n + 1)]
        return s.rej(P, s.liso(color), True).hueso(hueso)
    def tela(s, P, uv, pesos, filo, g=.05):
        """tela con espesor. pesos: {hueso: [nu, nv]}"""
        P = np.asarray(P, float); a, b = P.shape[:2]; N = np.cross(np.gradient(P, axis=0), np.gradient(P, axis=1)); N /= np.maximum(np.linalg.norm(N, axis=2, keepdims=True), 1e-9); K = a * b; i = lambda x, y: x * b + y; f, q = [], []
        v = np.concatenate([(P + N * g / 2).reshape(-1, 3), (P - N * g / 2).reshape(-1, 3)])
        for x in range(a - 1):
            for y in range(b - 1): c = ((x, y), (x + 1, y), (x + 1, y + 1), (x, y + 1)); t = tuple(uv(*k) for k in c); f += [tuple(i(*k) for k in c), tuple(K + i(*k) for k in c[::-1])]; q += [t, t[::-1]]
        bordes = [((x, y), (x + 1, y)) for y in (0, b - 1) for x in range(a - 1)] + [((x, y), (x, y + 1)) for x in (0, a - 1) for y in range(b - 1)]
        for c, d in bordes: f.append((i(*c), K + i(*c), K + i(*d), i(*d))); q.append((filo,) * 4)
        return Pieza(v, f, q, None, {n: np.r_[np.ravel(w), np.ravel(w)] for n, w in pesos.items()})
    def cadenas(s, nombre, P, k, juntas, padre, medio, lado='', vert=None):
        """pone k cadenas de huesos a lo ancho de una tela y devuelve cuánto mueve cada una"""
        P = np.asarray(P, float); a, b = P.shape[:2]; U = np.linspace(0, 1, a)[:, None] * np.ones((1, b)); V_ = np.linspace(0, 1, b)[None] * np.ones((a, 1)); w = {}
        for c in range(k):
            uc = c / (k - 1) if k > 1 else .5; i = int(round(uc * (a - 1))); cu = np.clip(1 - np.abs(U - uc) * (k - 1), 0, 1) if k > 1 else np.ones_like(U); largo = P[i]; tira_ = largo[-1] - largo[0]; ancho = P[min(i + a // 8 + 1, a - 1)][b // 2] - P[max(i - a // 8 - 1, 0)][b // 2]
            nor = np.cross(tira_, ancho); nor /= np.linalg.norm(nor) + 1e-9; nor = nor if nor[1] >= 0 else -nor
            for j in range(juntas):
                p0, p1 = largo[int(round(j / juntas * (b - 1)))], largo[int(round((j + 1) / juntas * (b - 1)))]; d = (p1 - p0) / (np.linalg.norm(p1 - p0) + 1e-9); n = f'{nombre}{c + 1}{"abcdef"[j]}{lado}'
                s.hueso(n, p0, p1, padre(uc) if j == 0 else f'{nombre}{c + 1}{"abcdef"[j - 1]}{lado}', np.cross(d, medio if medio is not None else nor), nor)
                # entre una junta y la otra dobla de a poco
                x = np.ones_like(V_)
                if j: x = np.minimum(x, np.clip((V_ * juntas - j) * 1.0 + .5, 0, 1))
                if j < juntas - 1: x = np.minimum(x, np.clip((j + 1 - V_ * juntas) * 1.0 + .5, 0, 1))
                w[n] = cu * x
        return w

    # ---------- cuerpo y cara ----------
    def cuerpo(s):
        n = 32; paso = 2; idx = list(range(0, s.NS - 1, paso)) + [s.NS - 1]; y0, y1 = pintura.CUERPO; c0, c1 = pintura.CABEZA
        ani = lambda i, g=0.: [s.S[i, :3] + A(0, 1, 0) * (s.S[i, 4] + g) * math.cos(a) * abs(math.cos(a)) ** .12 + s.UP[i] * (s.S[i, 3] + g) * math.sin(a) for a in np.linspace(0, 2 * math.pi, n, endpoint=False)]
        def pesa(p, us): w = s.espina(np.repeat(us, n)); p.w = w; return p
        cuerpo = [i for i in idx if i <= s.IO]; us = [i / (s.NS - 1) for i in cuerpo]
        p = s.rej([[s.S[0, :3]] * n] + [ani(i) for i in cuerpo], lambda i, j: (max(i - 1, 0) / (len(idx) - 1), y0 + .001 + (y1 - y0 - .002) * j / n), True); s.M['cuerpo'].append(pesa(p, [0] + us))
        cab = [i for i in idx if i >= s.IO - 10]; us = [i / (s.NS - 1) for i in cab]; G = [ani(i, .05) for i in cab]; G.append([s.S[-1, :3] + s.F * .05] * n)
        p = s.rej([ani(cab[0], -.1)] + G, lambda i, j: (.5, c0 + .002 + (c1 - c0 - .004) * j / n), True); pesa(p, [us[0]] + us + [1.])
        # el mentón baja un poco con la boca
        q = (p.v - s.O) @ s.F / s.hs; z = (p.v - s.O) @ s.U / s.hs; m = np.clip((q - .9) / .6, 0, 1) * np.clip((-.02 - z) / .25, 0, 1); p.w = {k: x * (1 - m) for k, x in p.w.items()}; p.w['mandibula'] = m; s.M['cuerpo'].append(p)
        s.hueso('mandibula', s.h(.5, 0, -.3), s.h(1.9, 0, -.1), 'cabeza', A(0, 1, 0))

    def cara(s):
        M, h = s.M['cuerpo'], s.h; bo = ((.95, .66, -.52), (1.35, .55, -.36), (1.68, .34, -.14), (1.80, .16, -.02), (1.83, 0, .01)); pts = [(l, -y, z) for l, y, z in bo] + [(l, y, z) for l, y, z in bo[-2::-1]]; pts = [(l * 1.17 + .02, y * 1.16, z) for l, y, z in pts]
        M.append(s.tubo([h(l, y, z - .07) for l, y, z in pts], [.02, .05, .08, .10, .11, .10, .08, .05, .02], 'labio', 8, 3, 'mandibula')); M.append(s.tubo([h(l - .03, y * .95, z + .08) for l, y, z in pts], [.02, .05, .07, .09, .09, .09, .07, .05, .02], 'placa', 8, 3))
        M.append(s.huevo(h(*((.95, 0, 1.02) if s.n == 'getsu' else (1.28, 0, .80))), (.17, .13, .20), 'gota', 7))
        for l, t in ((-1, '_R'), (1, '_L')):
            g = lambda a, y, z, l=l: h(a, l * y, z); k = s.hs
            M.append(s.tubo([g(1.02, .86, .02), g(.92, .95, -.30), g(.70, 1.02, -.62)], [.10, .07, .005], 'lagrima', 6))
            M.append(s.tubo([g(1.5, .52, .38), g(1.2, .95, .55), g(.72, 1.10, .74), g(.15, 1.12, .96), g(-.4, 1.02, 1.16)], [.05, .17 * k, .24 * k, .19 * k, .03], 'ceja', 8))
            s.M['ojos'] += [s.huevo(g(.75, .86, .27), (.50 * k, .26 * k, .44 * k), 'ojo', 11), s.huevo(g(.83, 1.06, .25), (s.C['pupila'] * k, .10 * k, (.34 if s.n == 'getsu' else .31) * k), 'pupila', 8), s.huevo(g(.92, 1.16, .36), (.06, .05, .06), 'luz', 4)]
            # la tapa de la agalla abre como una puerta: bisagra adelante
            op = rad(7); b0 = g(.15, 1.02, -.28); s.hueso('agalla' + t, b0, b0 - s.F * 1.4 * k, 'cabeza', s.U * l); s.hueso('branquia' + t, b0 - s.F * .1, b0 - s.F * 1.2, 'cabeza', s.U * l)
            q = []
            for i in range(9):
                f = i / 8; fila = []
                for j in range(13): bb = (j / 12 - .5) * 2; w = 1.55 * f * (1 - .18 * bb * bb); fila.append(g(.15 - w * math.cos(op), 1.02 + w * math.sin(op) + .18 * math.sin(f * math.pi) - .22 * bb * bb, -.28 + bb * 1.35 * (.42 + .58 * math.sin(min(1, f * 1.15) * math.pi / 2))))
                q.append(fila)
            s.M['agallas'].append(s.tela(q, s.liso('placa'), {'agalla' + t: np.ones((9, 13))}, pintura.lugar(s.n, 'placa'), .1))
            s.M['agallas'].append(s.tubo([g(.15 - 1.58 * (1 - .18 * bb * bb) * math.cos(op), 1.04 + 1.58 * (1 - .18 * bb * bb) * math.sin(op) - .22 * bb * bb, -.28 + bb * 1.35) for bb in np.linspace(-.96, .96, 11)], [.03] + [.07] * 9 + [.03], 'filo', 6, 2, 'agalla' + t))
            # branquias: cuatro hojas rojas que con la agalla cerrada quedan metidas adentro del cuerpo (en el juego ni se dibujan)
            for kk in range(4):
                e = .3 + kk * .27; s.M['branquias'].append(s.tubo([g(.05 - e, .88 - .02 * kk - .2 * bb * bb, -.28 + bb * (1.25 - .1 * kk)) for bb in np.linspace(-1, 1, 9)], [.03] + [.13] * 7 + [.03], 'rojo' if kk % 2 else 'rojo_oscuro', 7, 2, 'branquia' + t))
            s.manga(l, t, g)

    # ---------- aletas ----------
    def tira(s, u, v): k = s.fila; return (.002 + .996 * u, (k + .012 + .97 * v) / TIRAS)
    def pinta(s, rayos, otra=False): s.T_ = getattr(s, 'T_', []); s.T_.append((rayos, otra)); s.fila = len(s.T_) - 1
    def manga(s, l, t, g):
        L0 = s.C['manga']; nr = 9; nu = nr * 4; nv = 9; bs = g(-1.45, 1.12, -.55); P = []
        if l < 0: s.pinta(nr); s.fila_manga = s.fila; s.pinta(3); s.fila_cinta = s.fila
        s.fila = s.fila_manga
        for i in range(nu + 1):
            u = i / nu; a = rad(-155 + u * 105); L = L0 * (.72 + .28 * math.sin(u * math.pi)) * (1 - .08 * (1 - abs(math.cos(math.pi * nr * u))))
            P.append([bs + A(math.cos(a) * L * v * .95, l * (.95 * L * v * (.7 - .25 * v) + .1 * v * math.sin(u * 24)), math.sin(a) * L * v * .8 + .2 * (u - .5)) for v in np.linspace(0, 1, nv)])
        w = s.cadenas('manga', P, 3, 2, lambda u: 'cabeza', None, t); s.M['aletas'].append(s.tela(P, lambda i, j, k=s.fila: ((.002 + .996 * i / nu), (k + .012 + .97 * j / (nv - 1)) / TIRAS), w, s.filo))
        # cinta que cuelga de la garganta
        s.fila = s.fila_cinta; z0 = g(-1.6, .42, -1.5); al = z0[2] - .5; c0 = cur([z0, z0 + A(.15, .5 * l, -al * .3), z0 + A(.3, .9 * l, -al * .62), z0 + A(-.1, 1.15 * l, -al * .88), z0 + A(-1.0, 1.3 * l, -al)], 5); nl = len(c0)
        P = [[A(p[0] + w_ * .30 * math.sin(math.pi * min(1, .18 + .9 * i / nl)) ** .6, p[1] + .1 * w_, p[2]) for i, p in enumerate(c0)] for w_ in np.linspace(-1, 1, 7)]
        w = s.cadenas('cinta', P, 1, 5, lambda u: 'cabeza', A(0, 1, 0), t); s.M['aletas'].append(s.tela(P, lambda i, j, k=s.fila: (.002 + .996 * i / 6, (k + .012 + .97 * j / (nl - 1)) / TIRAS), w, s.filo))
    @property
    def filo(s): return (.5, (s.fila + .975) / TIRAS)
    def aleta(s, base, ang, lar, nr, borde, curva, onda, fase, nv=13, por=5, lado=0.):
        nu = nr * por; P = []
        for i in range(nu + 1):
            u = i / nu; L = lar(u) * (1 - borde * (1 - abs(math.cos(math.pi * nr * u))) ** 1.5); a = rad(ang(u)); p0 = np.array(base(u), float)
            baja = sum(math.sin(a + curva * (k + 1) / (nv - 1)) for k in range(nv - 1)) / (nv - 1)
            if baja < 0: L = min(L, (p0[2] - LARGO_MIN - .25 * abs(math.cos(math.pi * nr * u))) / -baja)
            p = p0.copy(); fila = []
            for j in range(nv):
                v = j / (nv - 1)
                if j: aa = a + curva * v; p = p + L / (nv - 1) * A(math.cos(aa), 0, math.sin(aa))
                q = p.copy(); q[1] += onda * v ** 1.2 * (math.sin(u * nr * .42 * math.pi + fase + v * 2.4) + .45 * math.sin(u * nr + v * 3.6 + fase * 2)); q[1] += lado * L * v; fila.append(q)
            P.append(fila)
        return np.array(P)
    def velos(s):
        pone = lambda P, w: s.M['aletas'].append(s.tela(P, lambda i, j, k=s.fila, a=len(P) - 1, b=P.shape[1] - 1: (.002 + .996 * i / a, (k + .012 + .97 * j / b) / TIRAS), w, s.filo))
        for k, (n, sg, u0, u1, a0, a1, l0, l1, nr, bo, cu, on, ca) in enumerate(s.C['velos']):
            if sg: B = lambda u: (lambda e: e[0][:3] + e[2] * sg * (e[0][3] - .12))(s.en(u0 + (u1 - u0) * u)); pad = lambda u: s.cerca(u0 + (u1 - u0) * u)
            else: B = lambda u: s.S[0, :3] + A(.1, 0, 0) + s.UP[0] * s.S[0, 3] * .8 * (1 - 2 * u); pad = lambda u: 'cola4'
            P = s.aleta(B, lambda u: a0 + (a1 - a0) * u, lambda u: l0 + (l1 - l0) * u, nr, bo, cu, on, k * .9, lado=-ABRE_VELOS * (s.C['capas'] and n != 'dorsal')); s.pinta(nr); w = s.cadenas(n, P, ca, 3, pad, A(0, 1, 0)); pone(P, w); s.__dict__['w_' + n] = (w, ca)
        if s.C['capas']:          # segunda capa de velos, con los huesos de la primera
            s.pinta(18, True)
            P = s.aleta(lambda u: s.S[0, :3] + A(.1, .12, 0) + s.UP[0] * s.S[0, 3] * .6 * (1 - 2 * u), lambda u: 168 + 86 * u, lambda u: 9.6 - 2.4 * u, 18, .12, .38, .55, 2.1, 12, 5, ABRE_VELOS); pone(P, s.de_otra('cola', 6, P, .95))
            P = s.aleta(lambda u: (lambda e: e[0][:3] - e[2] * (e[0][3] - .12) + A(0, .15, 0))(s.en(.62 - .40 * u)), lambda u: -58 - 46 * u, lambda u: 6.2 + 1.2 * u, 18, .12, -.1, .5, .7, 11, 5, ABRE_VELOS); pone(P, s.de_otra('falda', 5, P, .8))
    def de_otra(s, n, k, P, hasta):
        a, b = P.shape[:2]; U = np.linspace(0, 1, a)[:, None] * np.ones((1, b)) * (.95 if n == 'cola' else .62); V_ = np.linspace(0, hasta, b)[None] * np.ones((a, 1)); w = {}
        for c in range(k):
            for j in range(3):
                x = np.ones_like(V_)
                if j: x = np.minimum(x, np.clip(V_ * 3 - j + .5, 0, 1))
                if j < 2: x = np.minimum(x, np.clip(j + 1 - V_ * 3 + .5, 0, 1))
                w[f'{n}{c + 1}{"abc"[j]}'] = np.clip(1 - np.abs(U * (k - 1) - c), 0, 1) * x
        return w

    # ---------- lo que lleva puesto ----------
    def halo(s):
        M = s.M['adorno']; C0 = s.h(-.55, 0, 1.05); arr = s.U * .96 - s.F * .28; an = lambda R, a: C0 + R * (A(0, 1, 0) * math.cos(a) + arr * math.sin(a)); s.hueso('halo', C0, C0 + arr * 2.7, 'cabeza', A(0, 1, 0)); a0, a1 = -.16, math.pi + .16
        for R, g in ((2.75, .13), (2.25, .06), (1.60, .05)): M.append(s.tubo([an(R, a) for a in np.linspace(a0, a1, 32)], [g] * 32, 'oro', 7, 1, 'halo'))
        for q in range(21):
            a = a0 + (a1 - a0) * q / 20; L = (1.5 if q == 10 else 1.15) if q % 5 == 0 else .6 if q % 2 == 0 else .35; M.append(s.tubo([an(2.8, a), an(2.8 + L * .5, a), an(2.8 + L, a)], [.12, .10, .01], 'oro', 6, 1, 'halo'))
            if q % 2: M.append(s.huevo(an(2.5, a), (.11,) * 3, 'perla', 5, 'halo'))
        for l, a in ((1, a0), (-1, a1)):          # hilos de cuentas en las dos puntas
            for k in range(2):
                p = an(2.68 - .36 * k, a); n = f'hilo{k + 1}{"_L" if l > 0 else "_R"}'; s.hueso(n, p, p - A(0, 0, 1.5), 'halo', A(0, 1, 0)); c = 7 - 2 * k
                for i in range(c): M.append(s.huevo(p - A(0, 0, .22 + .2 * i), ((.085 if i < c - 1 else .14),) * 3, 'perla' if i < c - 1 else 'celeste', 4, n))
    def corona(s):
        M = s.M['adorno']; h = lambda l, y, z: s.h(l - .1, y * 1.1, z + .22); s.hueso('corona', h(-.25, 0, 1.0), h(-.25, 0, 1.7), 'cabeza', A(0, 1, 0))
        M.append(s.tubo([h(-.25, 0, .9), h(-.25, 0, 1.5)], [.66, .54], 'negro', 14, 1, 'corona')); M.append(s.tubo([h(-.25 + .64 * math.cos(a), .64 * math.sin(a), 1.12) for a in np.linspace(0, 2 * math.pi, 21)], [.09] * 21, 'oro', 7, 1, 'corona'))
        q = [h(l, y, 1.58) for l, y in ((-1.5, -.72), (1.15, -.72), (1.15, .72), (-1.5, .72))]; q += [p + s.U * .14 for p in q]; c = [(0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]; M.append(Pieza(q, c, [(pintura.lugar(s.n, 'negro'),) * 4 for _ in c]).hueso('corona'))
        e = ((-1.52, -.75), (1.18, -.75), (1.18, .75), (-1.52, .75)); 
        for a, b in zip(e, e[1:] + e[:1]): M.append(s.tubo([h(*a, 1.66), h(*b, 1.66)], [.085] * 2, 'oro', 7, 1, 'corona', True))
        for l, n in ((1.16, 'cuentas1'), (-1.5, 'cuentas2')):
            s.hueso(n, h(l, 0, 1.58), h(l, 0, .7), 'corona', A(0, 1, 0))
            for y in np.linspace(-.6, .6, 5):
                for k in range(5): M.append(s.huevo(h(l, y, 1.46 - k * .17), (.082,) * 3, 'oro' if k == 4 else 'hueso', 4, n))
    def abanico(s):
        """el disco de la cola: 13 cadenas de la base para arriba, así se cierra de verdad"""
        R, be = RADIO_ABANICO, rad(ACUESTA_ABANICO); ady = A(-math.sin(be), 0, math.cos(be)); nor = A(math.cos(be), 0, math.sin(be)); C = s.S[0, :3] + A(-.1, 0, .05); por = 4; nu = PLIEGUES * por; nv = 11; s.C_ABANICO = C; s.NOR_ABANICO = nor
        s.hueso('abanico', C, C + ady * 1.5, 'cola4', A(0, 1, 0), A(0, 0, 1)); hondo = lambda q, a: -.9 * q * q + .12 * q * q * math.sin(a * 2 + .6); dir_ = lambda a: A(0, math.cos(a), 0) + ady * math.sin(a); P, D = [], []; ang = np.linspace(-90, 270, nu + 1)
        for i, g in enumerate(ang):
            a = rad(g + (.15 if i == 0 else -.15 if i == nu else 0)); pl = abs(((i / por) % 1) * 2 - 1); L = R * (1 - .035 * (1 - pl)); Q = np.linspace(.02, 1, nv)
            P.append([C + dir_(a) * L * q + nor * (.30 * q * (pl - .5) + hondo(q, a)) for q in Q]); D.append([(.5 + .4975 * q * math.cos(a), .5 + .4975 * q * math.sin(a)) for q in Q])
        w = {}; U = np.linspace(0, CADENAS_ABANICO - 1, nu + 1)[:, None] * np.ones((1, nv)); V_ = np.linspace(.02, 1, nv)[None] * np.ones((nu + 1, 1)); pesa = lambda U, V_: {f'vara{c + 1}{"ab"[j]}': np.clip(1 - np.abs(U - c), 0, 1) * (np.clip((.55 - V_) / .2 + .5, 0, 1) if j == 0 else np.clip((V_ - .55) / .2 + .5, 0, 1)) for c in range(CADENAS_ABANICO) for j in range(2)}
        for c in range(CADENAS_ABANICO):
            a = rad(-90 + 360 * c / (CADENAS_ABANICO - 1)); p = [C + dir_(a) * R * q + nor * hondo(q, a) for q in (0, .55, 1)]
            for j in range(2): d = p[j + 1] - p[j]; s.hueso(f'vara{c + 1}{"ab"[j]}', p[j], p[j + 1], 'abanico' if j == 0 else f'vara{c + 1}a', np.cross(d / np.linalg.norm(d), nor), nor)
        M = [s.tela(P, lambda i, j: D[i][j], pesa(U, V_), (.99, .01), .06)]
        for k in range(0, PLIEGUES, 2):          # varillas doradas
            g = -90 + 360 * (k + .5) / PLIEGUES; a = rad(g); Q = np.linspace(.03, .55, 5); t = s.tubo([C + dir_(a) * R * q + nor * (hondo(q, a) + .15 * q + .07) for q in Q], [.075] * 4 + [.02], 'varilla', 6, 1, None, True); n = len(t.v) // 6; t.uv = [((.01, .01),) * 4 for _ in t.f]
            v = np.repeat(np.r_[Q[0], Q, Q[-1]], 6); t.w = {h: x.ravel() for h, x in pesa(np.full((len(v), 1), (g + 90) / 360 * (CADENAS_ABANICO - 1)), v[:, None]).items()}; M.append(t)
        s.M['abanico'] = M

    # ---------- a los ejes del juego ----------
    def listo(s):
        g = lambda p: np.stack([p[..., 1], -(p[..., 0] - s.C['medio']), p[..., 2]], -1) * ESCALA; e = lambda v: None if v is None else A(v[1], -v[0], v[2]) / np.linalg.norm(v); mallas = {}
        for n, P in s.M.items():
            q = juntar(P); q.v = g(q.v); q.w = {h: x for h, x in q.w.items() if x.max() > .004}; mallas[n] = q
        return mallas, [(n, g(a), g(b), p) for n, a, b, p in s.H], {n: (e(a), e(b)) for n, (a, b) in s.EJES.items()}
