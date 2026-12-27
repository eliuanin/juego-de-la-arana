"""Las formas de Yamori: cuerpo esculpido, cola, armadura, casco y farol. Acá se cambian las proporciones.
Frente = -Y, arriba = +Z, izquierda del jefe = +X. Las herramientas son las mismas de la mantis (formas.py)."""
import os, sys
import numpy as np
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'mantis', 'fuentes'))
from formas import *

PIEL, OJO, CARNE, COLA = range(1, 5)        # partes del cuerpo, para pintura_gekko.py
LARGO = 1.15                                # cuánto se le estira el tronco, entre las patas de adelante y las de atrás
CORTE = 2.75                                # en qué y se corta la cola
PUNTA = np.array([0, 8.3, .95])             # la punta de la cola, estirada
OJOS = np.array([.60, -2.72, 1.44]); R_OJO = .36
MIRA = np.array([.74, -.67, .06]); MIRA = MIRA / np.linalg.norm(MIRA)      # hacia dónde mira cada ojo
# hombro, codo, muñeca y centro de la mano; lo mismo atrás
BRAZO = np.array([(.62, -1.20, .92), (1.58, -.86, 1.40), (2.02, -1.90, .38), (2.14, -2.22, .17)])
PATA = np.array([(.48, 1.45, .92), (1.62, .62, 1.50), (2.12, 1.86, .40), (2.32, 1.62, .17)])
DEDOS_MANO = [(-.52, -.10), (-.42, -.56), (-.02, -.76), (.44, -.60), (.66, -.12)]
DEDOS_PIE = [(-.36, -.56), (.08, -.78), (.52, -.62), (.76, -.14), (.52, .40)]      # abiertos para adelante y para afuera


# dónde se parte en dos cada tramo del lomo y del cuello, y qué tan de a poco pasa la piel de una vértebra a la otra
VERTEBRAS = dict(lomo=(.08, .30), pecho=(-.92, .28), cuello=(-1.74, .20))


def estirar(v):
    """alarga el lomo: se aplica al final, a las mallas y a los huesos, cuando ya está pintado"""
    v = np.array(v, float); v[..., 1] += LARGO * suave(v[..., 1], -.75, .75); return v


def _pata(d, p, P, dedos, gordo):
    d = smin(d, cap(p, P[0], P[1], .40 * gordo, .25 * gordo), .24)
    d = smin(d, cap(p, P[1], P[2], .235 * gordo, .145 * gordo), .10)
    d = smin(d, cap(p, P[2], P[3], .15, .15), .10)
    for x, y in dedos:
        q = P[3] + [x, y, -.06]; m = P[3] + np.array([x, y, 0]) * .55 + [0, 0, .03]
        d = smin(d, cap(p, P[3], m, .105, .075), .07); d = smin(d, cap(p, m, q + [0, 0, .03], .072, .07), .05)
        d = smin(d, elip(p, q + [0, 0, -.02], (.165, .165, .085)), .05)          # la yema ancha, lo que se pega
    return d


def _boca(p):
    """la línea de la boca: recta adelante y un poco caída atrás, sin sonrisa"""
    return p[..., 2] - (1.07 + .05 * (p[..., 1] + 3.7) - .10 * np.clip(p[..., 1] + 2.55, 0, 1))


def cuerpo_sdf(G):
    p = np.stack([np.abs(G[..., 0]), G[..., 1], G[..., 2]], -1)
    d = elip(p, (0, -.35, 1.02), (.98, 1.45, .62)); d = smin(d, elip(p, (0, .85, .98), (.84, 1.15, .56)), .5)
    d = smin(d, cap(p, (0, 1.4, .95), (0, CORTE + .25, .93), .60, .42), .4)
    d = smax(d, p[..., 1] - CORTE, .05)                                            # acá termina: el muñón
    d = smin(d, cap(p, (0, -1.2, 1.05), (0, -2.1, 1.18), .66, .56), .35)
    # cabeza: ancha atrás de los ojos, hocico largo y chato
    c = elip(p, (0, -2.35, 1.22), (.88, .72, .50)); c = smin(c, elip(p, (0, -3.15, 1.12), (.56, .85, .34)), .35)
    c = smin(c, elip(p, (.42, -2.25, 1.02), (.46, .52, .34)), .2)                  # cachetes
    c = smin(c, elip(p, (0, -3.72, 1.10), (.36, .42, .215)), .22)
    d = smin(d, c, .22)
    d = _pata(d, p, BRAZO, DEDOS_MANO, .92); d = _pata(d, p, PATA, DEDOS_PIE, 1.05)
    e = np.linalg.norm(p - OJOS, axis=-1)
    d = smin(d, e - R_OJO - .08, .22)
    # boca: una ranura honda que se abre con la mandíbula
    b = np.maximum(np.maximum(np.abs(_boca(p)) - .018, p[..., 1] + 2.35), -(c + 10)); d = smax(d, -b, .03)
    d = smax(d, -(np.linalg.norm(p - [.15, -4.0, 1.21], axis=-1) - .042), .04)    # narices
    # cuenca y párpado cansado, caído hacia afuera
    d = smax(d, -(e - R_OJO - .012), .03)
    m = p - OJOS; q = m - .1 * MIRA; pl = (-.33 * q[..., 0] - .30 * q[..., 1] + q[..., 2]) / 1.10         # el párpado de arriba, más bajo del lado del hocico: enojado
    d = smax(d, -np.maximum(np.maximum(e - R_OJO - .16, R_OJO * .30 - m @ MIRA), np.maximum(pl - .12, -m[..., 2] - .25)), .06)
    # tubérculos: hileras de bolitas en el lomo
    for y in np.arange(-1.9, 2.5, .30):
        for a in (.35, .85, 1.35):
            w = np.interp(y, [-2, -.4, 1, 2.6], [.60, .98, .84, .44]); h = np.interp(y, [-2, -.4, 1, 2.6], [.56, .62, .57, .44])
            q = np.array([w * np.sin(a + .1 * np.sin(y * 9)) * .985, y + .12 * (a > .6) * (a < 1), 1.02 + h * np.cos(a) * .97]); d = smin(d, np.linalg.norm(p - q, axis=-1) - .055, .04)
    return smax(d, -G[..., 2] + .012, .02)


def _caps():
    """los huesos como cápsulas (nombre, a, b, radio) para repartir el peso de la piel"""
    H = [('cadera', (0, 1.0, .98), (0, 2.0, .95), .60), ('cola0', (0, 2.25, .95), (0, CORTE, .93), .42), ('lomo', (0, -.25, 1.0), (0, .7, 1.0), .85), ('pecho', (0, -1.25, 1.03), (0, -.5, 1.02), .80), ('cuello', (0, -1.55, 1.1), (0, -1.95, 1.15), .58), ('cabeza', (0, -2.35, 1.25), (0, -3.5, 1.15), .50)]
    for l, s in (('L', 1), ('R', -1)):
        for n, P in ((('brazo', 'antebrazo', 'mano'), BRAZO), (('muslo', 'canilla', 'pie'), PATA)):
            Q = P * [s, 1, 1]; H += [(f"{'hombro' if n[0] == 'brazo' else 'anca'}_{l}", Q[0] * [.55, 1, 1] + [0, 0, .06], Q[0], .40), (f'{n[0]}_{l}', Q[0] * .75 + Q[1] * .25, Q[1], .27), (f'{n[1]}_{l}', Q[1], Q[2], .19), (f'{n[2]}_{l}', Q[2] * .4 + Q[3] * .6, Q[3] + [0, 0, 0], .16)]
    return H


def vertebras(p):
    """reparte cada tramo del lomo entre sus dos vértebras: la de atrás y la de adelante (lomo y lomo2)"""
    for n, (y, r) in VERTEBRAS.items():
        if n in p.w: k = suave(-p.v[:, 1], -y - r, -y + r); p.w[n + '2'] = p.w[n] * k; p.w[n] = p.w[n] * (1 - k)
    return p


def _dedos(p):
    """la yema y la mitad de adelante de cada dedo van con su propio hueso"""
    for l, s in (('L', 1), ('R', -1)):
        for n, P, D in (('mano', BRAZO, DEDOS_MANO), ('pie', PATA, DEDOS_PIE)):
            q = p.v[:, :2] * [s, 1] - P[3][:2]; d = np.array(D); largo = np.linalg.norm(d, axis=1); u = d / largo[:, None]
            va = q @ u.T; lejos = np.linalg.norm(q[:, None] - np.clip(va, 0, largo)[..., None] * u, axis=2); cual = lejos.argmin(1); w = p.w[f'{n}_{l}']
            k = suave(va[np.arange(len(q)), cual] / largo[cual], .34, .62)
            for i in range(5): p.w[f'dedo{i + 1}_{n}_{l}'] = w * k * (cual == i)
            p.w[f'{n}_{l}'] = w * (1 - k)


def cuerpo():
    p = esculpir(PIEL, cuerpo_sdf, np.array([-3.25, -4.35, -.06]), np.array([3.25, 3.25, 2.25]), .033)
    v = p.v; C = _caps(); D = np.stack([cap(v, a, b, r, r) for _, a, b, r in C])
    for i, (n, *_r) in enumerate(C):                                    # las patas no se llevan piel del otro lado
        if n.endswith('_L'): D[i] += 9 * (v[:, 0] < 0)
        if n.endswith('_R'): D[i] += 9 * (v[:, 0] > 0)
    W = np.exp(-(D - D.min(0)) / .085); W /= W.sum(0); p.w = {n: W[i] for i, (n, *_r) in enumerate(C)}
    _dedos(p)
    ab = (_boca(v) < 0) & (v[:, 1] < -2.3); k = ab * suave(-v[:, 1], 2.28, 2.62); p.w['mandibula'] = p.w['cabeza'] * k; p.w['cabeza'] = p.w['cabeza'] * (1 - k)
    P = [p]
    for s in (-1, 1): P.append(ojo(s))
    return P


def ojo(s):
    a, b = np.linspace(0, np.pi, 26), np.arange(40) * 2 * np.pi / 40; c = OJOS * [s, 1, 1]
    v = [c + R_OJO * np.array([np.sin(x) * np.cos(y), np.sin(x) * np.sin(y), np.cos(x)]) for x in a for y in b]
    f = [(i * 40 + j, i * 40 + (j + 1) % 40, (i + 1) * 40 + (j + 1) % 40, (i + 1) * 40 + j) for i in range(25) for j in range(40)]
    v = np.array(v); return Pieza(v, f, None, np.stack([np.full(len(v), OJO), np.zeros(len(v)), np.zeros(len(v))], 1)).hueso('cabeza')


N_COLA = 7
R_BOLA = .25
def cola():
    """gorda en la base, con anillos, y fina en la punta"""
    n = 150; t = np.linspace(0, 1, n); c = curva([(0, CORTE + .01, .93), (0, 4.6, .93), (0, 6.6, .94), PUNTA], n)
    r = np.interp(t, [0, .10, .30, .60, .85, 1], [.41, .47, .43, .27, .16, .11]); r = r * (1 + .06 * (1 - np.abs((t * 15) % 1 * 2 - 1)))
    r = puntas(r, n, .006, .02); a = barrido(COLA, c, r * 1.06, r * .94, (0, 0, 1), 28); q = np.clip(a.datos[:, 1] * N_COLA, .5, N_COLA - .5)
    a.w = {f'cola{k + 1}': np.clip(1 - np.abs(q - k - .5), 0, 1) for k in range(N_COLA)}
    # la bolita de la punta: el tope para que el nudo del farol no se salga
    b = barrido(COLA, PUNTA + np.outer(-np.cos(np.linspace(0, np.pi, 19)), [0, R_BOLA, 0]) + [0, .20, 0], R_BOLA * np.sin(np.linspace(0, np.pi, 19)) + .002, R_BOLA * np.sin(np.linspace(0, np.pi, 19)) + .002, (0, 0, 1), 24)
    b.datos[:, 1] = 1.; b.datos[:, 2] = 2.; return juntar([a, b.hueso(f'cola{N_COLA}')])


# ---------- lo que lleva puesto: x, y, ancho, alto en su textura (0 a 1) ----------
R_BANDA, R_SODE, R_CASCO, R_NUCA = (0, 0, 1, .22), (0, .23, .5, .22), (0, .46, .5, .22), (0, .69, 1, .13)
R_FAROL = (.51, .23, .49, .45)
LISOS = dict(negro=(.05, .90), oro=(.15, .90), soga=(.25, .90), forro=(.35, .90), roto=(.45, .90), papel=(.55, .90), hierro=(.65, .90))


def liso(p, n): p.uv = [(LISOS[n],) * len(c) for c in p.f]; return p


def _seccion(y): return np.interp(y, [-1.9, -1.2, -.4, .6, 1.4, 2.2], [.62, .80, 1.02, .95, .76, .58]), np.interp(y, [-1.9, -1.2, -.4, .6, 1.4, 2.2], [.60, .64, .66, .62, .60, .52])


def armadura():
    P = []; ys = np.linspace(-1.42, 1.62, 6)
    for i in range(5):
        a, b = ys[i] - .02, ys[i + 1] + .16; nu, nv = 37, 7; Q = np.zeros((nu, nv, 3)); C = Q.copy()
        ab = np.linspace(-1.42, 1.42, nu) * (.92 if i in (0, 4) else 1.0)
        for j, y in enumerate(np.linspace(a, b, nv)):
            w, h = _seccion(y); k = .075 + .10 * j / (nv - 1)
            Q[:, j] = np.stack([(w + k) * np.sin(ab), np.full(nu, y) - .10 * np.cos(ab * 1.1) * 0, 1.01 + (h + k) * np.cos(ab)], 1); C[:, j] = [0, y, .9]
        t = tela(Q, C, (R_BANDA[0], R_BANDA[1] + R_BANDA[3] * i / 5, R_BANDA[2], R_BANDA[3] / 5), LISOS['negro'], LISOS['negro'], .05)
        t.w = [{'pecho': 1.}, {'pecho': .75, 'lomo': .25}, {'lomo': 1.}, {'lomo': .55, 'cadera': .45}, {'cadera': 1.}][i]; t.w = {k: np.full(len(t.v), x) for k, x in t.w.items()}; P.append(t)
    for y, h in ((-.62, 'pecho'), (.75, 'lomo')):                      # cordones que la atan por la panza
        w, z = _seccion(y); a = np.linspace(1.3, 2 * np.pi - 1.3, 40); c = np.stack([(w + .05) * np.sin(a), 0 * a + y, 1.01 + (z + .02) * np.cos(a)], 1)
        P.append(liso(barrido(0, c, .05, .05, (0, 1, 0), 8).hueso(h), 'soga'))
    P.append(liso(barrido(0, curva([(0, -1.38, 1.80), (0, -.4, 1.90), (0, .7, 1.86), (0, 1.7, 1.72)], 24), .055, .055, (1, 0, 0), 8), 'soga')); q = P[-1].v[:, 1]
    P[-1].w = {'pecho': 1 - suave(q, -.8, .1), 'lomo': suave(q, -.8, .1) * (1 - suave(q, .5, 1.3)), 'cadera': suave(q, .5, 1.3)}
    return P


def hombreras():
    """dos placas largas atadas al hombro, que caen sobre el brazo"""
    P = []
    nu, nv = 9, 13; u, v = np.linspace(-1, 1, nu), np.linspace(0, 1, nv)
    a, b = BRAZO[0] + [.02, .02, .50], BRAZO[1] + [.24, .0, .12]; Q = np.zeros((nu, nv, 3)); C = Q.copy()
    for j, t in enumerate(v):
        c = a + (b - a) * t + [.10 * np.sin(t * np.pi), 0, .15 * np.sin(t * np.pi)]; an = .50 + .08 * t; esc = .025 * ((t * 4) % 1)
        Q[:, j] = np.stack([c[0] - .10 * u ** 2 + esc, c[1] - .06 + an * u, c[2] - .10 * u ** 2 + esc], 1); C[:, j] = c - [.3, 0, .6]
    t = tela(Q, C, R_SODE, LISOS['negro'], LISOS['negro'], .05); t.w = {'hombrera_L': np.ones(len(t.v))}; P += [t, t.espejo()]
    return P


CASCO = np.array([0, -2.12, 1.62]); INCL = -.16
def _pone_casco(p):
    c, s = np.cos(INCL), np.sin(INCL); v = p.v; p.v = np.stack([v[:, 0], v[:, 1] * c - v[:, 2] * s, v[:, 1] * s + v[:, 2] * c], 1) + CASCO; return p.hueso('yelmo')


def casco():
    """kabuto que le queda grande: bacinete con costillas, visera, cubrenuca de tres láminas y una media luna rota"""
    P = []; nu, nv = 65, 13; g = np.linspace(0, 2 * np.pi, nu)[:-1]; Q = np.zeros((nu - 1, nv, 3))
    for j, t in enumerate(np.linspace(0, 1, nv)):
        a = t * np.pi / 2; k = 1 + .028 * np.abs(np.sin(g * 8)) * np.sin(a); Q[:, j] = np.stack([.76 * np.sin(a) * k * np.sin(g), -.74 * np.sin(a) * k * np.cos(g), .74 * np.cos(a) ** .9 * np.ones_like(g) + .0], 1)
    P.append(tela(Q, Q * .3, R_CASCO, LISOS['negro'], LISOS['oro'], .05, True))
    P.append(liso(barrido(0, np.stack([.775 * np.sin(np.linspace(0, 2 * np.pi, 49)), -.755 * np.cos(np.linspace(0, 2 * np.pi, 49)), np.full(49, .01)], 1), .035, .05, (0, 0, 1), 8), 'oro'))
    P.append(liso(barrido(0, np.array([(0, 0, .70), (0, 0, .77), (0, 0, .80), (0, 0, .86)]), np.array([.12, .13, .07, .03]), np.array([.12, .13, .07, .03]), (0, 1, 0), 14), 'oro'))
    # visera
    a = np.linspace(-.95, .95, 21); r = np.linspace(0, 1, 5); Q = np.stack([np.stack([(.77 + .02 * r) * np.sin(x), -(.75 + .26 * r * np.cos(x * 1.4)) * np.cos(x), .02 - .07 * r], 1) for x in a]); P.append(liso(tela(Q, Q - [0, 0, 1], (0, 0, 1, 1), (0, 0), (0, 0), .045), 'negro'))
    # cubrenuca
    for i in range(3):
        a = np.linspace(1.12, 2 * np.pi - 1.12, 41); r = np.linspace(0, 1, 5); k0, k1 = .78 + .16 * i, .78 + .16 * (i + 1) + .06; z0, z1 = .03 - .19 * i, .03 - .19 * (i + 1) - .05
        Q = np.stack([np.stack([(k0 + (k1 - k0) * r) * np.sin(x), -(k0 + (k1 - k0) * r) * .97 * np.cos(x), z0 + (z1 - z0) * r], 1) for x in a]); P.append(tela(Q, Q - Q * [1, 1, 0] * .5, (R_NUCA[0], R_NUCA[1] + R_NUCA[3] * i / 3, R_NUCA[2], R_NUCA[3] / 3), LISOS['negro'], LISOS['negro'], .045))
    for s in (-1, 1):                                                 # aletas dobladas a los costados
        u, w = np.meshgrid(np.linspace(0, 1, 7), np.linspace(0, 1, 7), indexing='ij'); b = np.array([s * .74, -.36, .02])
        Q = b + np.stack([s * (.05 + .34 * u), -.02 - .10 * u - .03 * np.sin(u * 3), .02 + (.30 - .10 * u) * w + .06 * u], -1); P.append(tela(Q, Q + [0, 1, 0], (R_NUCA[0], R_NUCA[1], .10, R_NUCA[3] / 3), LISOS['negro'], LISOS['oro'], .035))
    # media luna: la punta derecha está quebrada
    n = 44; R = .62; a = np.linspace(-2.25, 1.0, n); an = .115 * np.sin(np.pi * (a + 2.25) / 4.5) ** .7 + .004
    c = np.stack([R * np.sin(a), 0 * a - .84, .78 - R * np.cos(a)], 1); P.append(liso(barrido(0, c, .028, an, (0, 0, 1), 8), 'oro')); m = P[-1]
    # el lomo del barrido tiene que apuntar al centro del aro
    cen = np.array([0, -.84, .78]); k = len(c)
    for i in range(k):
        ra = cen - c[i]; ra /= np.linalg.norm(ra); g = np.arange(8) * 2 * np.pi / 8; m.v[i * 8:i * 8 + 8] = c[i] + np.outer(np.cos(g) * an[i], ra) + np.outer(np.sin(g) * .028, [0, 1, 0])
    m.v[(k - 1) * 8:(k - 1) * 8 + 8] += np.outer([.05, -.04, .06, -.03, .05, 0, .04, -.05], [.7, 0, .7])          # el quiebre
    P.append(liso(barrido(0, np.array([(0, -.74, .10), (0, -.86, .19)]), .07, .05, (0, 0, 1), 8), 'oro'))
    # cordón bajo la mandíbula
    a = np.linspace(-1.75, 1.75, 30); c = np.stack([.80 * np.sin(a), 0 * a - .28, -.12 - .82 * np.cos(a) + .10], 1); P.append(liso(barrido(0, c, .04, .04, (0, 1, 0), 8), 'soga'))
    return [_pone_casco(p) for p in P]


LARGO_SOGA, ALTO_FAROL, R_F = 1.75, 1.35, .60
def farol():
    """farol de papel con costillas, colgado de la punta de la cola. El papel va aparte: es lo que se enciende."""
    P0 = PUNTA + [0, -.06, 0]; z1 = P0[2] - LARGO_SOGA; nu, nv = 41, 45; g = np.linspace(0, 2 * np.pi, nu)[:-1]; Q = np.zeros((nu - 1, nv, 3))
    for j, t in enumerate(np.linspace(0, 1, nv)):
        r = R_F * (1 - abs(2 * t - 1) ** 2.6 * .48) * (1 + .035 * np.abs(np.sin(t * np.pi * 11))); Q[:, j] = np.stack([P0[0] + r * np.sin(g), P0[1] - r * np.cos(g), z1 - .14 - ALTO_FAROL * t * np.ones_like(g)], 1)
    C = Q.copy(); C[..., 0], C[..., 1] = P0[0], P0[1]; papel = tela(Q, C, R_FAROL, LISOS['papel'], LISOS['papel'], .02, True).hueso('cuelga')
    P = []; vu = np.linspace(0, 2 * np.pi, 33)
    for z, h in ((z1 - .06, .17), (z1 - .14 - ALTO_FAROL, .15)):
        P.append(liso(barrido(0, np.array([(0, P0[1], z + h * k) for k in (-.5, -.49, .49, .5)]), np.array([.02, .35, .35, .02]), np.array([.02, .35, .35, .02]), (0, 1, 0), 24).hueso('cuelga'), 'negro'))
        P.append(liso(barrido(0, np.stack([.36 * np.sin(vu), P0[1] - .36 * np.cos(vu), 0 * vu + z], 1), .025, .03, (0, 0, 1), 6).hueso('cuelga'), 'oro'))
    a = np.linspace(-1.5, 1.5, 15); P.append(liso(barrido(0, np.stack([.24 * np.sin(a), 0 * a + P0[1], z1 + .26 * np.cos(a)], 1), .025, .025, (0, 1, 0), 6).hueso('cuelga'), 'oro'))
    # la argolla de hierro: dos bandas ceñidas antes de la bolita, y abajo el aro donde engancha la cadena
    for k in range(2): P.append(liso(barrido(0, PUNTA + np.stack([.145 * np.sin(vu), -.12 + .10 * k + 0 * vu, .14 * np.cos(vu)], 1), .05, .05, (0, 1, 0), 8).hueso(f'cola{N_COLA}'), 'hierro'))
    P.append(liso(barrido(0, P0 + np.stack([.10 * np.sin(vu), 0 * vu, -.16 + .10 * np.cos(vu)], 1), .038, .038, (0, 1, 0), 8).hueso(f'cola{N_COLA}'), 'hierro'))
    z = z1 - .14 - ALTO_FAROL - .10; P.append(liso(barrido(0, np.array([(0, P0[1], z), (0, P0[1], z - .10), (0, P0[1], z - .16), (0, P0[1], z - .22), (0, P0[1], z - .62)]), np.array([.03, .03, .09, .065, .12]), np.array([.03, .03, .09, .065, .12]), (0, 1, 0), 12).hueso('cuelga'), 'soga'))
    return papel, P


def cadena():
    """la cadena quieta, para verla en Blender. En el juego se esconde y la hace cadena_gekko.gd, que se mueve sola"""
    P0 = PUNTA + [0, -.06, 0]; a = P0[2] - .22; b = P0[2] - LARGO_SOGA + .24; n = round((a - b) / .244); g = np.linspace(0, 2 * np.pi, 25); P = []
    for k in range(n):
        u, h = .067 * np.sin(g), .067 * np.cos(g) + .055 * np.sign(np.round(np.cos(g), 6)); z = a + (b - a) * (k + .5) / n; o = 0 * g
        P.append(liso(barrido(0, np.stack([u, P0[1] + o, z + h] if k % 2 else [o, P0[1] + u, z + h], 1), .048, .048, (0, 1, 0) if k % 2 else (1, 0, 0), 8).hueso('soga'), 'hierro'))
    return P


def anillo():
    """la soga atada justo donde se corta la cola"""
    a = np.linspace(0, 2 * np.pi, 41); P = []
    for k in range(3): r = .475 - .01 * abs(k - 1); P.append(liso(barrido(0, np.stack([r * np.sin(a), 0 * a + CORTE - .13 + .12 * k, .93 + r * .97 * np.cos(a)], 1), .07, .07, (0, 1, 0), 10).hueso('cola0' if k < 1 else 'cola1'), 'soga'))
    return P


def huesos():
    H = [('raiz', (0, 1.4, 0), (0, .6, 0), None), ('cadera', (0, 1.45, .98), (0, .60, 1.0), 'raiz'), ('lomo', (0, .60, 1.0), (0, .08, 1.01), 'cadera'), ('lomo2', (0, .08, 1.01), (0, -.45, 1.02), 'lomo'),
         ('pecho', (0, -.45, 1.02), (0, -.92, 1.035), 'lomo2'), ('pecho2', (0, -.92, 1.035), (0, -1.45, 1.05), 'pecho'),
         ('cuello', (0, -1.45, 1.05), (0, -1.74, 1.10), 'pecho2'), ('cuello2', (0, -1.74, 1.10), (0, -2.02, 1.15), 'cuello'), ('cabeza', (0, -2.02, 1.15), (0, -3.2, 1.2), 'cuello2'), ('mandibula', (0, -2.35, 1.02), (0, -3.6, .98), 'cabeza'), ('yelmo', tuple(CASCO), tuple(CASCO + [0, 0, .7]), 'cabeza'),
         ('cola0', (0, 1.9, .95), (0, CORTE, .93), 'cadera')]
    y = np.linspace(CORTE, PUNTA[1], N_COLA + 1)
    for k in range(N_COLA): H.append((f'cola{k + 1}', (0, y[k], .93), (0, y[k + 1], .94), f'cola{k}'))
    z = PUNTA[2]; f = PUNTA[1] - .06; H += [('soga', (0, f, z - .22), (0, f, z - LARGO_SOGA + .24), f'cola{N_COLA}'), ('cuelga', (0, f, z - LARGO_SOGA + .24), (0, f, z - LARGO_SOGA - 1.4), 'soga')]
    for l, s in (('L', 1), ('R', -1)):
        for n, P, pa in ((('brazo', 'antebrazo', 'mano'), BRAZO, 'pecho2'), (('muslo', 'canilla', 'pie'), PATA, 'cadera')):
            Q = P * [s, 1, 1]; fin = Q[3] + (Q[3] - Q[2]) * [1, 1, 0]; h = f"{'hombro' if n[0] == 'brazo' else 'anca'}_{l}"; H.append((h, tuple(Q[0] * [.25, 1, 1] + [0, 0, .12]), tuple(Q[0]), pa))
            for i in range(3): H.append((f'{n[i]}_{l}', tuple(Q[i]), tuple(Q[i + 1] if i < 2 else fin), h if i == 0 else f'{n[i - 1]}_{l}'))
            for i, (x, y) in enumerate(DEDOS_MANO if n[2] == 'mano' else DEDOS_PIE):
                H.append((f'dedo{i + 1}_{n[2]}_{l}', tuple(Q[3] + [s * x * .42, y * .42, -.03]), tuple(Q[3] + [s * x, y, -.06]), f'{n[2]}_{l}'))
        H.append((f'hombrera_{l}', tuple(BRAZO[0] * [s, 1, 1] + [0, 0, .5]), tuple(BRAZO[1] * [s, 1, 1] + [0, 0, .2]), f'hombro_{l}'))
    return H
