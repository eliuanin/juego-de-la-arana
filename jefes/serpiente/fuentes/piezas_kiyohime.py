"""Las formas de Kiyohime. Todo en los ejes de Godot (Y arriba, mira hacia +Z), estirada en línea recta: el hocico en el
origen y la cola hacia -Z. En el juego la dobla juego/jefes/serpiente/cuerpo_serpiente.gd, hueso por hueso.
m es siempre la distancia al hocico, en metros."""
import math
import numpy as np
from scipy.interpolate import CubicSpline, PchipInterpolator as Pchip

LARGO = 80.0          # del hocico a la punta de la cola
CABEZA = 3.9          # hasta acá llega la malla de la cabeza
BOCA = 2.45           # la comisura
OJO = 1.22            # dónde está el ojo
VERTEBRA = 3.8        # la primera vértebra, y cada cuánto hay otra
PASO = 1.0
VERTEBRAS = int((LARGO - VERTEBRA) / PASO) + 1
FAJA = (36.0, 57.5)   # el tramo del cuerpo envuelto en el obi: con ella enroscada, la vuelta del medio
VUELTA = 2.5          # ancho de cada vuelta de tela
NUDO = 5.5            # dónde va el moño
RADIO = 1.15
# muestras de color liso, en la franja de abajo de la textura de piezas
LISOS = ['boca', 'garganta', 'diente', 'lengua', 'cordon', 'cobre', 'cobre_oscuro', 'negro']


def nz(v): return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)
def suave(x, a, b): q = np.clip((x - a) / (b - a), 0, 1); return q * q * (3 - 2 * q)
def campana(x, c, a): return np.exp(-((x - c) / a) ** 2)


class Pieza:
    """una malla con su textura y cuánto le toca de cada hueso"""
    def __init__(s, v, f, uv, w): s.v, s.f, s.uv, s.w = np.asarray(v, float).reshape(-1, 3), np.asarray(f, int).reshape(-1, 3), np.asarray(uv, float).reshape(-1, 2), w if isinstance(w, dict) else {w: 1.0}; s.w = {h: np.broadcast_to(np.asarray(x, float).ravel(), (len(s.v),)) for h, x in s.w.items()}

def juntar(P):
    n = sum(len(p.v) for p in P); w = {}; o = 0; F = []
    for p in P:
        for h, x in p.w.items(): w.setdefault(h, np.zeros(n))[o:o + len(p.v)] += x
        F.append(p.f + o); o += len(p.v)
    return Pieza(np.vstack([p.v for p in P]), np.vstack(F), np.vstack([p.uv for p in P]), w)

def grilla(n, k, vuelta=False):
    i, j = np.mgrid[0:n - 1, 0:k - 1]; a = (i * k + j).ravel(); q = np.stack([a, a + 1, a + k + 1, a, a + k + 1, a + k], 1).reshape(-1, 3)
    return q[:, ::-1] if vuelta else q

def liso(nombre, n):
    return np.tile([(LISOS.index(nombre) + .5) / len(LISOS), .05], (n, 1))

def curva(P, n):
    P = np.array(P, float); s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]; f = CubicSpline(s, P)(np.linspace(0, s[-1], 3000))
    L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(f, axis=0), axis=1))]; return np.stack([np.interp(np.linspace(0, L[-1], n), L, f[:, i]) for i in range(3)], 1), L[-1]

def tubo(C, U, w, h, k, nombre, hueso):
    """un caño liso de un solo color, con las puntas cerradas"""
    C = np.array(C, float); n = len(C); T = nz(np.gradient(C, axis=0)); U = np.broadcast_to(U, (n, 3)); U = nz(U - (U * T).sum(1, keepdims=True) * T); S = np.cross(U, T); a = np.linspace(0, 2 * np.pi, k); w, h = np.broadcast_to(w, n), np.broadcast_to(h, n)
    v = C[:, None] + S[:, None] * (np.cos(a) * w[:, None])[..., None] + U[:, None] * (np.sin(a) * h[:, None])[..., None]
    v = np.concatenate([np.repeat(C[:1, None], k, 1), v, np.repeat(C[-1:, None], k, 1)]); return Pieza(v, grilla(n + 2, k), liso(nombre, (n + 2) * k), hueso)

def bola(c, r, nombre, hueso, n=10, k=16):
    t, a = np.meshgrid(np.linspace(0, np.pi, n), np.linspace(0, 2 * np.pi, k), indexing='ij'); v = np.stack([np.sin(t) * np.cos(a), np.cos(t), np.sin(t) * np.sin(a)], -1) * r + c
    return Pieza(v, grilla(n, k), liso(nombre, n * k), hueso)


# ---------- el cuerpo ----------
def medidas(m):
    """medio ancho, y alto del lomo y de la panza, a esa distancia del hocico"""
    m = np.asarray(m, float)
    r = Pchip([3.2, 4.2, 6, 9, 14, 22, 50, 60, 68, 74, 78.2, 79.5, LARGO], [.98, .86, .82, .90, 1.04, RADIO, RADIO, 1.09, .92, .56, .22, .12, .02])(np.maximum(m, 3.2))
    r = r * (.90 + .10 * suave(m, CABEZA - .3, CABEZA + .3))                # la punta queda escondida adentro de la cabeza
    r = r * (1 + .13 * campana(m, 25.5, 3.2))                          # lo que comió
    return r * 1.03, r * .97, r * .90

def de_vertebras(m, corta=None):
    """el cuerpo entre dos vértebras se reparte entre las dos"""
    q = np.clip((np.asarray(m, float) - VERTEBRA) / PASO, 0, VERTEBRAS - 1); i = np.minimum(q.astype(int), VERTEBRAS - 2); t = q - i; w = {}
    t = t * t * (3 - 2 * t)
    for k in np.unique(i): w[f'v{k:02d}'] = np.where(i == k, 1 - t, 0) + np.where(i == k - 1, t, 0); w[f'v{k + 1:02d}'] = np.where(i == k + 1, 1 - t, 0) + np.where(i == k, t, 0)
    return w

def seccion(a, w, hu, hd, e=2.15):
    c = np.sign(np.cos(a)) * np.abs(np.cos(a)) ** (2 / e); s = np.sign(np.sin(a)) * np.abs(np.sin(a)) ** (2 / e); return w * c, np.where(s >= 0, hu, hd) * s

def cuerpo():
    m = np.r_[np.arange(CABEZA - .35, 72, .32), np.linspace(72, LARGO, 34)]; k = 49; a = np.linspace(0, 2 * np.pi, k); w, hu, hd = (x[:, None] for x in medidas(m)); x, y = seccion(a[None], w, hu, hd)
    M = np.broadcast_to(m[:, None], x.shape); return Pieza(np.stack([x, y, -M], -1), grilla(len(m), k, True), np.stack([np.broadcast_to(a / (2 * np.pi), x.shape), 1 - M / LARGO], -1), de_vertebras(M.ravel()))


# ---------- la cabeza ----------
KX = [0, .03, .12, .32, .75, 1.25, 1.85, 2.4, 3.0, 3.4, CABEZA]
ANCHO = Pchip(KX, [.002, .30, .54, .70, .84, 1.06, 1.42, 1.56, 1.24, 1.02, .885])
ALTO = Pchip(KX, [.002, .20, .37, .50, .66, .80, .90, .92, .90, .87, .835])
BAJO = Pchip(KX, [.002, .16, .27, .34, .41, .50, .62, .70, .74, .76, .775])
LABIO = Pchip([0, .5, 1.2, 1.9, BOCA, CABEZA], [-.10, -.13, -.07, -.10, -.27, -.27])      # el ángulo de la boca: apenas caída atrás

def abre(m, arriba):
    """cuánto acompaña a la mandíbula: todo hasta la comisura, y el cachete se estira"""
    return (0 if arriba else 1) * (1 - suave(m, BOCA - .15, BOCA + .75))

def piel_cabeza(a, m):
    """un punto de la cabeza: a es el ángulo (0 su izquierda, pi/2 lomo, pi derecha), con todo el relieve"""
    x, y = seccion(a, ANCHO(m), ALTO(m), BAJO(m), 2.35); p = np.stack([x, y, -m + 0 * a], -1); n = nz(np.stack([x / ANCHO(m) ** 2, y / ALTO(m) ** 2, 0 * x], -1)); L = LABIO(m)
    for lado in (0, 1):
        b = a if lado == 0 else np.pi - a; b = (b + np.pi / 2) % (2 * np.pi) - np.pi / 2; s = 1 - 2 * lado; g = lambda c, an, cm, am: campana(b, c, an) * campana(m, cm, am)
        boca = suave(m, .05, .35) * (1 - suave(m, 2.2, 2.8))
        d = -.085 * campana(b, L, .05) * boca + .055 * campana(b, L + .17, .11) * boca + .04 * campana(b, L - .20, .13) * boca       # la raya y los labios
        d = d - .17 * g(.50, .20, OJO, .30) - .10 * g(.45, .20, .62, .30)                    # la cuenca, y el surco hacia el hocico
        d = d + .12 * g(.15, .38, 2.30, .48) + .05 * g(1.05, .25, 2.35, .6)                  # el músculo de la mandíbula
        d = d - .05 * g(.62, .055, .16, .075)                                                # la nariz
        for c in (.34, .52, .70): d = d - .055 * g(L + .22, .05, c, .05)                     # las fosetas de calor
        p = p + n * d[..., None]
        # la ceja: un filo que baja hacia el hocico, tapa el tercio de arriba del ojo y sigue hasta la nariz
        cen = .83 + .16 * (m - OJO); fu = campana(b, cen, .13) * (.23 * campana(m, OJO + .08, .50) + .055 * campana(m, .55, .45)) * suave(m, 0, .2)
        p = p + (np.array([.80 * s, .45, .10]) * fu[..., None]) - np.array([0, .10, 0]) * (campana(b, cen - .10, .12) * campana(m, OJO - .12, .40))[..., None]
    lomo = campana(a, np.pi / 2, .30); return p - np.array([0, 1., 0]) * (lomo * (.09 * campana(m, 1.2, .7)) - .05 * lomo * campana(m, 2.5, .6))[..., None]

def cabeza():
    m = np.r_[0, np.geomspace(.006, .12, 9), np.linspace(.15, CABEZA, 150)]; P = []
    for arriba in (True, False):
        k = 97 if arriba else 61; t = np.linspace(0, 1, k)[None]; L = LABIO(m)[:, None]; M = np.repeat(m[:, None], k, 1)
        a = L + (np.pi - 2 * L) * t if arriba else np.pi - L + (np.pi + 2 * L) * t
        v = piel_cabeza(a, M)
        if not arriba: v = v * np.stack([1 - .05 * (1 - suave(M, 1.8, BOCA)), 0 * M + 1, 0 * M + 1], -1) - np.array([0, 0, .07]) * (suave(M, 0, .3) * (1 - suave(M, .3, 1.4)))[..., None]      # la mandíbula queda un poco adentro
        man = abre(M, arriba) * (1 if arriba else 1); ve = suave(M, 2.95, CABEZA - .15).ravel(); W = de_vertebras(M.ravel()); W = {h: x * ve for h, x in W.items()}
        W['mandibula'] = man.ravel() * (1 - ve); W['cabeza'] = (1 - man.ravel()) * (1 - ve); P.append(Pieza(v, grilla(len(m), k, True), np.stack([(a / (2 * np.pi)) % 2, 1 - M / CABEZA], -1), W))
    return P

def boca():
    """paladar, piso de la boca, garganta, dientes curvos y la lengua. Cerrada no se ve nada."""
    P = []; m = np.linspace(.20, 3.1, 40); k = 25; t = np.linspace(-1, 1, k)[None]
    for arriba in (True, False):
        L = LABIO(m)[:, None]; bo = piel_cabeza(L, m[:, None])[:, 0]; x0, y0 = bo[:, 0] * (.95 if arriba else .90) - .02, bo[:, 1]; fon = suave(m, 2.3, 3.1)
        x = np.maximum(x0, .02)[:, None] * (1 - .55 * fon[:, None]) * np.sign(t) * np.abs(t) ** .85; h = np.minimum(.34, .6 * x0)[:, None] * (1 - t ** 4) * (1 - fon[:, None] * .75); y = y0[:, None] + (h if arriba else -h * .8)
        q = Pieza(np.stack([x, y, np.broadcast_to(-m[:, None], x.shape) - (0 if arriba else .07)], -1), grilla(len(m), k, arriba), liso('boca', x.size), {}); man = np.repeat(abre(m, arriba) * (1 - suave(m, 2.0, 2.9) * .5), k); q.w = {'mandibula': man, 'cabeza': 1 - man}
        q.uv[np.repeat(m, k) > 2.25] = liso('garganta', 1)[0]; P.append(q)
        for md in np.arange(.40, 1.95, .25):                    # más largos adelante, y todos apuntan para atrás
            b = piel_cabeza(LABIO(np.array([md])), np.array([md]))[0]; la = (.27 if md < .75 else .21) * (1 if arriba else .8); s = -1 if arriba else 1
            for l in (1, -1):
                c = np.array([l * (b[0] * (.76 if arriba else .70)), b[1] - s * .07, -md]); C, _ = curva([c - [0, s * .05, 0], c + [0, s * la * .55, 0], c + [-l * .02, s * la, -la * .30]], 7); P.append(tubo(C, [0, 0, 1.], .045 * (1 - np.linspace(0, .95, 7)) ** .8, .055 * (1 - np.linspace(0, .95, 7)) ** .8, 7, 'diente', 'cabeza' if arriba else 'mandibula'))
    y = piel_cabeza(LABIO(np.array([.5])), np.array([.5]))[0][1] - .02      # la lengua, afuera; el juego la guarda corriendo su hueso
    zs = np.linspace(-1.6, .62, 26); C = np.stack([0 * zs, y + 0 * zs, zs], 1); L = [tubo(C, [0, 1., 0], np.interp(zs, [-1.6, .3, .62], [.13, .085, .07]), .035, 9, 'lengua', 'lengua1')]
    for l in (1, -1): D, _ = curva([(l * .03, y, .58), (l * .10, y + .02, .85), (l * .26, y + .07, 1.12), (l * .40, y + .16, 1.30)], 12); L.append(tubo(D, [0, 1., 0], .05 * (1 - np.linspace(0, .85, 12)), .03 * (1 - np.linspace(0, .7, 12)), 7, 'lengua', 'lengua1'))
    for q in L: z = q.v[:, 2]; b, c = suave(z, -.25, .15), suave(z, .4, .8); q.w = {'lengua1': 1 - b, 'lengua2': b * (1 - c), 'lengua3': b * c}
    return P + L

def ojos():
    P = []
    for l in (1, -1):
        a = np.array([.50 if l > 0 else np.pi - .50]); p = piel_cabeza(a, np.array([OJO]))[0]; z = nz(np.array([l * .80, .20, .52])); x = nz(np.cross([0, 1., 0], z)); y = np.cross(z, x); o = p - nz(np.array([l, .35, 0])) * .10; n, k = 14, 36
        r, b = np.meshgrid(np.linspace(0, 1, n), np.linspace(0, 2 * np.pi, k), indexing='ij'); X, Y = r * np.cos(b), r * np.sin(b); v = np.stack([X, Y, .80 * np.sqrt(np.clip(1 - r * r, 0, 1))], -1)
        P.append(Pieza(v @ np.stack([x, y, z]) * .345 + o, grilla(n, k, True), np.stack([X * .5 + .5, Y * .5 + .5], -1), 'cabeza'))
    return P


# ---------- la máscara, enganchada al costado ----------
def mascara():
    """de cobre batido: una cara lisa de teatro, con párpados, nariz y labios en relieve. Pintura: pintura_kiyohime.mascara"""
    n, k = 60, 120; r, a = np.meshgrid(np.linspace(0, 1, n), np.linspace(0, 2 * np.pi, k), indexing='ij'); y = np.sin(a); an = np.where(y > 0, .74 * (1 - .06 * y ** 4), .74 * (1 - .32 * np.abs(y) ** 2.2)); X, Y = r * np.cos(a) * an, r * y * 1.06; ax = np.abs(X)
    z = .40 * np.sqrt(np.clip(1.02 - r ** 2.6, 0, 1)); g = lambda x0, sx, y0, sy: campana(ax, x0, sx) * campana(Y, y0, sy)
    z += .17 * campana(X, 0, .065 + .055 * suave(Y, .15, -.22)) * suave(Y, .34, -.12) * (1 - suave(-Y, .15, .25)) + .035 * g(.085, .045, -.15, .05)       # nariz y aletas
    z += .055 * g(.30, .22, .33, .07) - .10 * g(.30, .17, .16, .085) + .055 * campana(np.hypot((ax - .31) / 1.9, Y - .135), 0, .07) + .06 * g(.36, .17, -.13, .17)    # arco, cuenca, párpado, pómulo
    z += .055 * campana(X, 0, .20) * campana(Y, -.42, .035) + .065 * campana(X, 0, .16) * campana(Y, -.505, .04) - .05 * campana(X, 0, .24) * campana(Y, -.46, .014) - .03 * campana(X, 0, .05) * campana(Y, -.33, .06) + .07 * campana(X, 0, .17) * campana(Y, -.78, .13)
    v = np.stack([X, Y, z], -1); u = np.stack([X / 2.4 + .5, .1 + .9 * (Y / 2.4 + .5)], -1); D = v.copy(); D[..., 2] -= .09
    D[..., :2] *= .97; bo = np.stack([v[-1], D[-1]]); ub = np.tile(liso('cobre_oscuro', 1), (2 * k, 1))
    P = [Pieza(v, grilla(n, k, True), u, 'mascara'), Pieza(D, grilla(n, k), np.tile(liso('negro', 1), (n * k, 1)), 'mascara'), Pieza(bo, grilla(2, k, True), ub, 'mascara')]
    z_, y_ = nz(np.array([.86, .16, .48])), np.array([-.12, 1., .05]); y_ = nz(y_ - (y_ @ z_) * z_); x_ = np.cross(y_, z_); t = .16; x2, y2 = x_ * math.cos(t) + y_ * math.sin(t), y_ * math.cos(t) - x_ * math.sin(t); R = np.stack([x2, y2, z_])
    for p in P: p.v = p.v * 1.12 @ R + MASCARA
    return P
MASCARA = np.array([1.60, .42, -2.62])

def vuelta(m0, inc, sale, n=72):
    """un aro que abraza la cabeza o el cuello, inclinado"""
    b = np.linspace(0, 2 * np.pi, n); P = []
    for q in b:
        m = m0 + inc * math.sin(q)
        if m < CABEZA: p = piel_cabeza(np.array([q]), np.array([m]))[0]; c = np.array([0, 0, -m])
        else: w, u, d = medidas(m); x, y = seccion(q, w, u, d); p = np.array([x, y, -m]); c = np.array([0, 0, -m])
        P.append(p + nz(p - c) * sale)
    P = np.array(P); P[:, :2] = np.stack([np.convolve(np.r_[P[-5:-1, i], P[:, i], P[1:5, i]], np.ones(9) / 9, 'valid') for i in (0, 1)], 1); P[-1] = P[0]; return P

def cordones():
    P = [tubo(vuelta(m, .30, .07), [0, 0, 1.], .05, .05, 9, 'cordon', 'cabeza') for m in (2.72, 2.86)]
    c = vuelta(2.79, .30, .10)[10]; P.append(bola(c, .12, 'cobre', 'cabeza'))
    return P
def atadura(m, h):
    """un cordón que ata la tela al cuerpo"""
    q = tubo(vuelta(m, 0, h), [0, 0, 1.], .085, .085, 9, 'cordon', 'x'); q.w = de_vertebras(-q.v[:, 2]); return q
def cordones_faja(): return [atadura(m, .20) for m in (FAJA[0] + .12, FAJA[1] - .12)] + [atadura(m, .155) for m in (NUDO + .55, NUDO - .75)]


# ---------- el obi ----------
def faja():
    """la tela dando vueltas al cuerpo: cada vuelta monta sobre la anterior, y los pliegues corren a lo largo"""
    m = np.arange(FAJA[0], FAJA[1] + .01, .095); k = 65; a = np.linspace(0, 2 * np.pi, k); A, M = np.meshgrid(a, m); fase = M / VUELTA - A / (2 * np.pi); q = fase - np.floor(fase); w, hu, hd = (x[:, None] for x in medidas(m)); x, y = seccion(A, w, hu, hd)
    bordes = suave(M, FAJA[0], FAJA[0] + .35) * (1 - suave(M, FAJA[1] - .35, FAJA[1])); hh = np.floor(fase)
    sale = .075 + .10 * q * (1 - suave(q, .955, 1.0)) + .032 * np.sin(q * 19 + 2.2 * np.sin(A * 2 + hh * 1.7)) * np.sin(np.pi * q) * (.4 + .6 * np.sin(A * 1.5 + hh) ** 2)
    sale = .02 + sale * bordes; d = nz(np.stack([x / w ** 2, y / hu ** 2], -1)); v = np.stack([x + d[..., 0] * sale, y + d[..., 1] * sale, -M], -1)
    return Pieza(v, grilla(len(m), k, True), np.stack([A / (2 * np.pi) * 6, fase], -1), de_vertebras(M.ravel()))

def cinta(P, ancho, n, pliegue, hueso, largo_uv=.62):
    """una tira de tela que sigue P. ancho: hacia dónde y cuánto se abre, en cada punto. Se frunce cerca del nudo."""
    C, L = curva(P, n); an = np.array(ancho, float); t = np.linspace(0, 1, n); W = np.stack([np.interp(t, np.linspace(0, 1, len(an)), an[:, i]) for i in range(3)], 1); T = nz(np.gradient(C, axis=0)); N = nz(np.cross(T, W)); k = 21; b = np.linspace(-1, 1, k)
    fr = pliegue(t)[:, None] * (np.sin(b * 7.5 + .6) + .4 * np.sin(b * 15 + t[:, None] * 5)); g = .055 * (1 - b ** 8) + .012; V = []
    for s in (1, -1): V.append(C[:, None] + W[:, None] * b[None, :, None] + N[:, None] * (fr + s * g[None])[..., None])
    u = np.stack(np.broadcast_arrays((L * t / largo_uv / 2)[:, None], (b * .5 + .5)[None]), -1); w = hueso(t); w = {h: np.repeat(x, k) for h, x in w.items()}
    P = [Pieza(V[0], grilla(n, k, True), u, w), Pieza(V[1], grilla(n, k), u, w)]
    for j in (0, -1): P.append(Pieza(np.stack([V[0][:, j], V[1][:, j]], 1), grilla(n, 2, j == -1), np.tile([.1, .02], (2 * n, 1)), {h: x.reshape(n, k)[:, :2] for h, x in w.items()}))
    for i in (0, -1): P.append(Pieza(np.stack([V[0][i], V[1][i]], 0), grilla(2, k, i == 0), np.tile([.1, .02], (2 * k, 1)), {h: np.tile(x.reshape(n, k)[i], 2) for h, x in w.items()}))
    return P

# de cada par de tiras: cuántas hileras de huesos, cada cuánto, cómo se llaman, y la mitad del ancho (fruncida en el nudo, suelta en el borde)
TIRAS = {'punta': (20, .80, 'orilla', [.30, .52, .74, .84, .92, 1.04]), 'cinta': (9, .60, 'borde', [.24, .40, .54, .60, .66, .74])}
def media_tira(que, t): return np.interp(t, [0, .06, .16, .35, .7, 1], TIRAS[que][3])
def base_tira(que, s): return np.array([s * .35, medidas(LAZO)[1] + .16, -LAZO]) if que == 'punta' else base_mono() + [s * .20, -.10, -.22]
def tela(que, s, l):
    """una tira del obi, estirada para el costado. Tres hileras de huesos: el medio y las dos orillas, que el juego deja caer y flamear"""
    N, tramo, orilla, _ = TIRAS[que]; n, k = 6 * N + 1, 17; t = np.linspace(0, 1, n); b = np.linspace(-1, 1, k); T, B = np.meshgrid(t, b, indexing='ij'); an = media_tira(que, T); L = N * tramo
    x = L * T + .60 * B * suave(T, .86, 1); z = an * B                                                  # el borde, cortado al sesgo
    y = (.12 * campana(T, 0, .08) + .045 * (1 - .6 * T)) * np.sin(B * 8.5 + .6 + .9 * np.sin(L * T * .7)) * (1 - B ** 4) + .10 * np.abs(B) ** 3 * np.sin(L * T * 2.5 + B * 1.8) * suave(T, .06, .25)
    g = .030 * (1 - B ** 8) + .010; o = base_tira(que, s); pone = lambda y: np.stack([s * x, y, z], -1) + o; V = [pone(y + g), pone(y - g)]; uv = np.stack([L * T / 1.6, B * .5 + .5], -1)
    q = np.clip(T * N - .5, 0, N - 1); i = np.minimum(q.astype(int), N - 2); f = suave(q - i, 0, 1); e = suave(np.abs(B), .08, 1); W = {}
    for j in range(N):
        w = np.where(i == j, 1 - f, 0) + np.where(i == j - 1, f, 0); W[f'{que}{j:02d}_{l}'] = w * (1 - e)
        for c, sg in (('a', 1), ('b', -1)): W[f'{orilla}{j:02d}_{l}{c}'] = np.where(B * sg > 0, w * e, 0)
    R = [Pieza(V[0], grilla(n, k, s < 0), uv, {h: w.ravel() for h, w in W.items()}), Pieza(V[1], grilla(n, k, s > 0), uv, {h: w.ravel() for h, w in W.items()})]
    for c in (0, -1): R.append(Pieza(np.stack([V[0][:, c], V[1][:, c]], 1), grilla(n, 2, (c == 0) == (s > 0)), np.tile([.1, .02], (2 * n, 1)), {h: np.repeat(w[:, c], 2) for h, w in W.items()}))
    for c in (0, -1): R.append(Pieza(np.stack([V[0][c], V[1][c]], 0), grilla(2, k, (c == -1) == (s > 0)), np.tile([.1, .02], (2 * k, 1)), {h: np.tile(w[c], 2) for h, w in W.items()}))
    return R
def base_mono(): return np.array([0, medidas(NUDO)[1] + .42, -NUDO - .15])
def mono():
    B = base_mono(); P = []; Y = np.array([0, .98, -.20]); Z = np.array([0, .20, .98]); X = np.array([1., 0, 0]); en = lambda q: [B + X * p[0] + Y * p[1] + Z * p[2] for p in q]
    m = np.linspace(NUDO - .75, NUDO + .55, 16); k = 57; a = np.linspace(0, 2 * np.pi, k); A, M = np.meshgrid(a, m); w, hu, hd = (x[:, None] for x in medidas(m)); x, y = seccion(A, w, hu, hd); q = (M - m[0]) / (m[-1] - m[0]); sale = .10 + .03 * np.sin(q * 16 + 1.5 * np.sin(2 * A)); d = nz(np.stack([x, y], -1))
    P.append(Pieza(np.stack([x + d[..., 0] * sale, y + d[..., 1] * sale, -M], -1), grilla(len(m), k, True), np.stack([A / (2 * np.pi) * 5, q], -1), de_vertebras(M.ravel())))
    for s, l in ((1, 'L'), (-1, 'R')):
        def h(t, l=l): f = 1 - np.abs(2 * t - 1); a1, a2 = suave(f, .05, .30), suave(f, .45, .85); return {'nudo': 1 - a1, f'ala1_{l}': a1 * (1 - a2), f'ala2_{l}': a1 * a2}
        P += cinta(en([(s * .15, .10, .16), (1.35 * s, .82, .52), (2.65 * s, 1.42, .44), (3.28 * s, 1.02, .02), (2.72 * s, .44, -.40), (1.35 * s, .16, -.42), (s * .15, -.06, -.12)]), [Y * .46 - X * .10 * s, Y * .80 - X * .22 * s, Y * .98 - X * .30 * s, Y * 1.0 - X * .28 * s, Y * .94 - X * .22 * s, Y * .74 - X * .15 * s, Y * .44], 72, lambda t: .10 * campana(t, 0, .16) + .10 * campana(t, 1, .16) + .018, h)
        P += tela('cinta', s, l)
    n, k = 18, 30; t, a = np.meshgrid(np.linspace(0, np.pi, n), np.linspace(0, 2 * np.pi, k), indexing='ij'); c = lambda x: np.sign(x) * np.abs(x) ** .75; pl = 1 + .05 * np.sin(np.cos(a) * 9)
    v = np.stack([c(np.sin(t) * np.cos(a)) * .50 * pl, c(np.cos(t)) * .66, c(np.sin(t) * np.sin(a)) * .48 * pl], -1).reshape(-1, 3); P.append(Pieza(B + v[:, :1] * X + v[:, 1:2] * Y + v[:, 2:] * Z + Z * .05, grilla(n, k), np.stack([a / np.pi, t / np.pi], -1), 'nudo'))
    return P


# ---------- la fase 2: la capucha de cobra y las puntas del obi ----------
CAPUCHA = (3.8, 12.6)  # de dónde a dónde, en metros desde el hocico
BISAGRA = 1.0                                                           # desde qué distancia del medio es ala
def capucha():
    """devuelve la malla cerrada, pegada al cuello, y dónde va cada punto cuando está abierta. La vuelta arranca en el medio de la panza;
    en la textura el dorso es la mitad izquierda y la panza la derecha"""
    n, k = 56, 41; q = np.linspace(0, 1, n); m = CAPUCHA[0] + q * (CAPUCHA[1] - CAPUCHA[0]); u = np.linspace(0, 1, k // 2 + 1); u = 1 - (1 - u) ** 1.35
    U = np.r_[u, u[::-1][1:], -u[1:], -u[::-1][1:]]; lomo = np.r_[np.zeros(len(u)), np.ones(2 * len(u) - 2), np.zeros(len(u) - 1)] > 0      # panza, dorso de lado a lado, panza
    w0, hu, hd = (x[:, None] for x in medidas(m)); an = .80 + 3.1 * np.sin(np.pi * q ** .62).clip(0) ** .85; an = an[:, None]; au = np.abs(U)[None]
    bulto = np.sqrt(np.clip(1 - np.minimum(au * an / w0, 1) ** 2, 0, None)); fino = .15 * np.sqrt(np.clip(1 - au ** 2, 0, None))
    y = -.26 * an * au ** 2 + np.where(lomo, hu * bulto + fino + .07, -hd * bulto - fino - .07); abierta = np.stack([U * an, y, np.broadcast_to(-m[:, None], y.shape)], -1)
    a = np.where(lomo, np.pi / 2 - U * np.pi / 2, -np.pi / 2 + U * np.pi / 2); x, y = seccion(a[None], w0 + .05, hu + .05, hd + .05); cerrada = np.stack([x, y, np.broadcast_to(-m[:, None], x.shape)], -1)
    uv = np.stack(np.broadcast_arrays(np.where(lomo, U * .25 + .25, U * .25 + .75)[None], 1 - q[:, None]), -1); x = abierta[..., 0].ravel(); W = {}
    for h, w in de_vertebras(np.repeat(m, len(U))).items():                # las alas llevan huesos propios: el juego las pliega cuando el cuello dobla
        W[h] = np.where(abs(x) <= BISAGRA, w, 0)
        for s, l in ((1, 'L'), (-1, 'R')): W[f'capa{h[1:]}_{l}'] = np.where(x * s > BISAGRA, w, 0)
    return Pieza(cerrada, grilla(n, len(U), True), uv, W), abierta

LAZO = 12.35                                                            # dónde está atada
def puntas():
    P = [atadura(LAZO + q, .17) for q in (-.42, .42)]; P[0].uv[:] = P[1].uv[:] = [.1, .02]
    m = np.linspace(LAZO - .42, LAZO + .42, 10); k = 57; a = np.linspace(0, 2 * np.pi, k); A, M = np.meshgrid(a, m); w, hu, hd = (x[:, None] for x in medidas(m)); x, y = seccion(A, w, hu, hd); q = (M - m[0]) / (m[-1] - m[0]); d = nz(np.stack([x, y], -1)); sale = .13 + .03 * np.sin(q * 12 + 2 * np.sin(A * 2))
    P.append(Pieza(np.stack([x + d[..., 0] * sale, y + d[..., 1] * sale, -M], -1), grilla(len(m), k, True), np.stack([A / (2 * np.pi) * 6, q], -1), de_vertebras(M.ravel())))
    for s, l in ((1, 'L'), (-1, 'R')): P += tela('punta', s, l)
    n, k = 14, 24; t, a = np.meshgrid(np.linspace(0, np.pi, n), np.linspace(0, 2 * np.pi, k), indexing='ij'); v = np.stack([np.sin(t) * np.cos(a) * .55, np.cos(t) * .34, np.sin(t) * np.sin(a) * .52], -1).reshape(-1, 3) + [0, medidas(LAZO)[1] + .22, -LAZO]
    P.append(Pieza(v, grilla(n, k), np.stack([a / np.pi, t / np.pi], -1), de_vertebras(-v[:, 2]))); return P


# ---------- los huesos: nombre, cabeza, punta, padre ----------
def huesos():
    H = [('raiz', (0, 0, 0), (0, 1, 0), None), ('cabeza', (0, 0, -3.2), (0, 0, -.2), 'raiz'), ('mandibula', (0, -.25, -BOCA - .1), (0, -.35, -.2), 'cabeza'), ('lengua1', (0, -.12, -1.6), (0, -.12, -.1), 'cabeza'), ('lengua2', (0, -.12, -.1), (0, -.12, .6), 'lengua1'), ('lengua3', (0, -.12, .6), (0, .02, 1.3), 'lengua2')]
    c = MASCARA + np.array([-.35, 1.0, -.1]); H.append(('mascara', c, MASCARA - [0, .9, 0], 'cabeza'))
    for i in range(VERTEBRAS): m = VERTEBRA + i * PASO; H.append((f'v{i:02d}', (0, 0, -m), (0, 0, -m + .8), 'raiz'))
    B = base_mono(); H.append(('nudo', B, B + [0, .6, 0], f'v{round((NUDO - VERTEBRA) / PASO):02d}'))
    for s, l in ((1, 'L'), (-1, 'R')):
        H += [(f'ala1_{l}', B + [.15 * s, 0, 0], B + [1.7 * s, .75, -.1], 'nudo'), (f'ala2_{l}', B + [1.7 * s, .75, -.1], B + [3.2 * s, 1.0, -.2], f'ala1_{l}')]
        for i in range(10): b = np.array([s * BISAGRA, 0, -(VERTEBRA + i)]); H.append((f'capa{i:02d}_{l}', b, b + [s * 1.5, 0, 0], 'raiz'))
        for que, (N, tramo, orilla, _) in TIRAS.items():
            for i in range(N):
                b = base_tira(que, s) + [s * tramo * i, 0, 0]; H.append((f'{que}{i:02d}_{l}', b, b + [s * tramo * .9, 0, 0], 'raiz'))
                for c, sg in (('a', 1), ('b', -1)): q = b + [0, 0, sg * media_tira(que, i / N)]; H.append((f'{orilla}{i:02d}_{l}{c}', q, q + [s * tramo * .9, 0, 0], 'raiz'))
    return [(n, np.array(a, float), np.array(b, float), p) for n, a, b, p in H]


# ---------- la campana (modelo aparte) ----------
def torno(p, n=96):
    p = np.array(p, float); a = np.linspace(0, 2 * np.pi, n); r, y = p[:, :1], p[:, 1:]; return Pieza(np.stack(np.broadcast_arrays(r * np.cos(a), y, r * np.sin(a)), -1), grilla(len(p), n, True), np.stack(np.broadcast_arrays(a / (2 * np.pi), .1 + .9 * y / 8.0), -1), 'x')
# en la textura de la campana, la franja de lisos tiene otros colores (pintura_kiyohime.bronce)
ORO, SOGA, JADE = 'cordon', 'diente', 'lengua'
HOMBRO = [(1.92, 4.62), (1.95, 5.2), (1.92, 5.75), (1.80, 6.2), (1.52, 6.62), (1.08, 6.88), (.5, 7.0), (0, 7.02)]
PARED = [(1.72, .12), (1.74, 0), (2.02, 0), (2.10, .10), (2.10, .40), (2.02, .52), (1.90, .66), (1.80, .95), (1.76, 1.6), (1.76, 3.2), (1.79, 4.1), (1.86, 4.45)] + HOMBRO
def radio_campana(y): return np.interp(y, [q[1] for q in PARED[3:]], [q[0] for q in PARED[3:]])
def en_pared(a, y, afuera=0.):
    """el punto de la pared a ese ángulo y altura"""
    r = radio_campana(y) + afuera; return np.stack(np.broadcast_arrays(np.cos(a) * r, y, np.sin(a) * r), -1)
# las ventanas: triángulos, como las escamas del obi. (cuántas, base, punta, medio ancho en radianes, corrida)
VENTANAS = [(9, 4.92, 5.92, .25, 0.), (9, 5.92, 5.02, .14, .5), (9, 1.35, 3.55, .22, .5)]
def ventanas():
    for n, y0, y1, an, corre in VENTANAS:
        for i in range(n): yield (i + corre) * 2 * np.pi / n + np.pi / 2, y0, y1, an
def campana_templo():
    P = [torno(PARED), torno([(1.72, .12), (1.62, 3), (1.5, 6), (0, 6.6)][::-1])]; P[1].uv = liso('negro', len(P[1].v))
    vuelta = np.linspace(0, 2 * np.pi, 73); aro = lambda y, w, h, c, af=.02: P.append(tubo(en_pared(vuelta, y, af), [0, 1., 0], w, h, 9, c, 'x'))
    aro(.46, .09, .10, ORO); aro(.92, .06, .07, ORO); aro(4.62, .08, .10, ORO); aro(6.16, .07, .08, ORO)
    for a, y0, y1, an in ventanas():                                  # el marco de cada ventana
        q = np.linspace(0, 1, 7)[:-1]; A = np.r_[a - an + an * q, a + an * q, a + an - 2 * an * q, a - an]; Y = np.r_[y0 + (y1 - y0) * q, y1 + (y0 - y1) * q, np.full(6, y0), y0]; P.append(tubo(en_pared(A, Y, .03), nz(np.stack([np.cos(A), 0 * A, np.sin(A)], 1)), .055, .07, 7, ORO, 'x'))
    # la soga sagrada, retorcida, con borlas de jade
    t = np.linspace(0, 2 * np.pi, 217)
    for f in (0, np.pi):
        w = t * 18 + f; C = en_pared(t, 4.12, .13 + .085 * np.cos(w)); C[:, 1] += .085 * np.sin(w); P.append(tubo(C, [0, 1., 0], .105, .105, 8, SOGA, 'x'))
    for i in range(5):
        a = np.pi / 2 + (i + .5) * 2 * np.pi / 5; c = en_pared(a, 4.0, .20); P.append(bola(c, .17, ORO, 'x', 8, 12))
        C = c + np.array([0, -1., 0]) * np.linspace(.08, 1.05, 7)[:, None]; P.append(tubo(C, [np.cos(a), 0, np.sin(a)], [.10, .15, .14, .16, .18, .20, .20], [.08, .11, .10, .10, .10, .10, .10], 11, JADE, 'x'))
        P.append(tubo(C[1:3] + [0, .03, 0], [np.cos(a), 0, np.sin(a)], .165, .125, 11, ORO, 'x'))
    # el asa: dos serpientes trenzadas que muerden una bola de jade
    P.append(tubo(np.array([[0, 6.95, 0], [0, 7.05, 0], [0, 7.14, 0]]), [0, 0, 1.], [.98, .92, .70], [.62, .58, .44], 25, ORO, 'x'))
    for f in (0, np.pi):
        C, _ = curva([(-.66, 7.0, 0), (-.84, 7.45, 0), (-.66, 7.95, 0), (0, 8.22, 0), (.66, 7.95, 0), (.84, 7.45, 0), (.66, 7.0, 0)], 90); T = nz(np.gradient(C, axis=0)); w = np.linspace(0, 4 * np.pi, 90) + f; U = np.array([0, 0, 1.]); C = C + (np.cos(w)[:, None] * U + np.sin(w)[:, None] * np.cross(T, U)) * .115; P.append(tubo(C, U, .145, .145, 11, ORO if f else 'cobre', 'x'))
    P.append(bola([0, 7.56, 0], .36, JADE, 'x', 14, 20)); P.append(tubo(np.array([[0, 7.56 + .37 * np.sin(q), .37 * np.cos(q)] for q in np.linspace(0, 2 * np.pi, 33)]), [1., 0, 0], .05, .06, 7, ORO, 'x'))
    return P
def lumbre():
    """la luz de adentro: lo que se ve por las ventanas y por la boca. Va en una malla aparte, que brilla sola"""
    P = []
    for a, y0, y1, an in ventanas():
        u, v = np.meshgrid(np.linspace(-1, 1, 9), np.linspace(0, 1, 9), indexing='ij'); f = grilla(9, 9); V = en_pared(a + u * an * (1 - v), y0 + (y1 - y0) * v, .025)
        P.append(Pieza(V, f, np.stack([(u * (1 - v) + 1) / 2, v], -1), 'x'))
    t = np.linspace(0, 2 * np.pi, 49); V = np.stack([np.stack([r * np.cos(t), np.full(49, y), r * np.sin(t)], -1) for r, y in ((0, .3), (1.70, .3))]); P.append(Pieza(V, grilla(2, 49), np.full((98, 2), .5), 'x'))
    return P
