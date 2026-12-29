"""Las formas de Kuroyama, el escarabajo luchador de sumo. Acá se cambian las proporciones.
Frente = -Y, arriba = +Z, izquierda del jefe = +X. Las herramientas son las mismas de la mantis (formas.py).
Las medidas son las del boceto; al final armar_kuroyama.py achica todo por ESCALA para la medida del juego."""
import os, sys
import numpy as np
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'mantis', 'fuentes'))
from formas import *

ESCALA = .70
CAPA, ALA, PANZA, CUERNO, PATA, OJO, PELO, UNA = range(1, 9)            # partes de la piel, para pintura_kuroyama.py
V = lambda *a: np.array(a, float)
OJOS = V(.90, -2.96, 8.02); R_OJO = .40
MIRA = V(.42, -.90, -.02); MIRA = MIRA / np.linalg.norm(MIRA)
ANILLOS = [2.75, 3.55, 4.30, 5.02, 5.70, 6.30]                          # el borde de abajo de cada placa de la panza


def grilla(parte, P, cerrada=True, fino=None):
    """superficie de puntos [vuelta, alto, 3]"""
    a, b = P.shape[:2]; i = lambda x, y: (x % a) * b + y
    f = [(i(x, y), i(x + 1, y), i(x + 1, y + 1), i(x, y + 1)) for x in range(a if cerrada else a - 1) for y in range(b - 1)]
    x, y = np.meshgrid(np.linspace(0, 1, a), np.linspace(0, 1, b), indexing='ij')
    return Pieza(P.reshape(-1, 3), f, None, np.stack([np.full(a * b, parte), y.ravel(), (x if fino is None else fino).ravel()], 1))


def alisar(p, vueltas=8):
    """le saca los bultos a lo esculpido, sin achicarlo"""
    from scipy.sparse import coo_matrix, diags
    c = np.array(p.f); i = np.r_[c[:, 0], c[:, 1], c[:, 2]]; j = np.r_[c[:, 1], c[:, 2], c[:, 0]]; M = coo_matrix((np.ones(2 * len(i)), (np.r_[i, j], np.r_[j, i])), (len(p.v),) * 2).tocsr(); M.data[:] = 1; M = diags(1 / np.asarray(M.sum(1)).ravel()) @ M
    for _ in range(vueltas): p.v = p.v + .55 * (M @ p.v - p.v); p.v = p.v - .57 * (M @ p.v - p.v)
    return p


def bola(parte, c, r, n=16):
    t = np.linspace(0, np.pi, n); return barrido(parte, V(*c) + np.outer(-np.cos(t), [0, 0, 1]) * np.broadcast_to(r, 3)[2], np.broadcast_to(r, 3)[0] * np.sin(t) + .002, np.broadcast_to(r, 3)[1] * np.sin(t) + .002, (0, 1, 0), 2 * n)


# ---------- panza: placas que se montan una sobre otra, y la barriga cargada adelante ----------
def _placas(z, x):
    zz = z; k = np.zeros_like(z)
    for a, b in zip([1.2] + ANILLOS, ANILLOS + [7.4]): m = (zz >= a) & (zz < b); k[m] = (1 - (zz[m] - a) / (b - a)) ** 1.5
    return k

def panza():
    nu, nv = 176, 150; a = np.arange(nu) * 2 * np.pi / nu; t = np.linspace(.02, np.pi - .02, nv); A, T = np.meshgrid(a, t, indexing='ij')
    d = np.stack([np.sin(T) * np.sin(A), -np.sin(T) * np.cos(A), -np.cos(T)], -1); ade = np.clip(-d[..., 1], 0, 1)
    p = d * [3.05, 2.75, 3.15] + [0, -.05, 4.25]; k = _placas(p[..., 2], p[..., 0]); gor = np.exp(-((p[..., 2] - 3.9) / 1.35) ** 2)
    p = V(0, -.05, 4.25) + (p - V(0, -.05, 4.25)) * (1 + (.030 * k * suave(ade, .05, .35) + .085 * gor * ade ** 1.5)[..., None])
    p[..., 2] += .17 * (p[..., 0] / 3) ** 2 * suave(ade, 0, .3) * np.sin(T)
    o = grilla(PANZA, p, True, k); z = o.v[:, 2]; ba = 1 - suave(z, 2.6, 4.2); ar = suave(z, 5.2, 6.8); q = suave(-o.v[:, 1], .6, 2.4) * np.exp(-((z - 4.1) / 1.3) ** 2)
    o.w = {'cadera': ba * (1 - q), 'pecho': ar * (1 - q), 'lomo': (1 - ba) * (1 - ar) * (1 - q), 'panza': q}; return o


# ---------- las dos tapas de laca de la espalda ----------
def _ala(a, t, k=0.):
    r = np.sin(t) ** .85; est = 1 + .006 * np.cos((np.pi / 2 - a) * 44) * suave(np.sin(t), .35, .7)
    return np.stack([(3.32 * est + k) * r * np.cos(a), .25 + (3.05 * est + k) * r * np.sin(a), 4.55 + (3.55 + k) * np.cos(t)], -1)

def elitros():
    P = []; nu, nv = 60, 70; t = np.linspace(.03, .93, nv) * np.pi; T, U = np.meshgrid(t, np.linspace(0, 1, nu), indexing='ij'); A = np.pi * (.5 - .010) - U * np.pi * (.60 - .10 * (T / np.pi - .03) / .9)
    Q = _ala(A, T).transpose(1, 0, 2); e = tela(Q, Q * [0, 0, 1], (0, 0, 1, 1), (0, 0), (0, 0), .13); e.uv = None
    u = np.repeat(np.linspace(0, 1, nu), nv); w = np.tile(np.linspace(0, 1, nv), nu); e.datos = np.stack([np.full(2 * nu * nv, ALA), np.r_[w, w], np.r_[u, u - 2]], 1); P.append(e)       # adentro: el tercer dato es negativo
    P.append(barrido(CUERNO, _ala(A[:, 0], t, .015)[4:-1] + [.03, 0, 0], .055, .075, (0, 1, 0), 8)); P.append(barrido(CUERNO, _ala(A[:, -1], t, .0)[2:], .075, .075, (1, 0, 0), 8))         # el filo de la costura y el de afuera
    L = juntar(P).hueso('elitro_L'); return [L, L.espejo()]


# ---------- torax: la cupula de los hombros ----------
def _domo(d):
    k = 1 + .10 * np.abs(d[..., 0]) ** 3 - .05 * np.exp(-(d[..., 0] / .30) ** 2) * suave(-d[..., 1], 0, .8); return d * [2.75, 2.25, 1.45] * k[..., None]
def _inclina(p, r, c): return np.stack([p[..., 0], p[..., 1] * np.cos(r) - p[..., 2] * np.sin(r), p[..., 1] * np.sin(r) + p[..., 2] * np.cos(r)], -1) + c

def torax():
    nu, nv = 150, 70; a = np.arange(nu) * 2 * np.pi / nu; t = np.linspace(.02, np.pi - .02, nv); A, T = np.meshgrid(a, t, indexing='ij'); d = np.stack([np.sin(T) * np.sin(A), -np.sin(T) * np.cos(A), -np.cos(T)], -1)
    C = V(0, .1, 7.45); P = [grilla(CAPA, _inclina(_domo(d), .22, C), True)]
    a = np.linspace(0, 2 * np.pi, 121); d = np.stack([np.cos(.12) * np.sin(a), -np.cos(.12) * np.cos(a), 0 * a - np.sin(.12)], -1); c = _inclina(_domo(d) * 1.02, .22, C)      # reborde todo alrededor
    P.append(barrido(CUERNO, c, .085, .13, (0, 0, 1), 10))
    b = V(0, 3.02, 6.95); P.append(Pieza(*(lambda q: (q.v, q.f, None, q.datos))(barrido(CUERNO, np.stack([np.zeros(12), np.linspace(2.55, 3.25, 12), np.linspace(7.55, 6.25, 12)], 1), np.linspace(.55, .02, 12), .10, (0, 1, .4), 16))))       # escudete
    return [p.hueso('pecho') for p in P]


def pelusa():
    """el flequillo naranja que asoma por debajo del torax, como en el bicho real"""
    P = []; r = np.random.default_rng(4)
    for a in np.linspace(-1.75, 1.75, 74):
        for f in (0, 1):
            g = a + r.uniform(-.02, .02); b = V(2.54 * np.sin(g), .1 - 2.30 * np.cos(g) + .1 * f, 6.93 - .42 * np.cos(g) + .32 * np.sin(g) ** 2 * 0 - .05 * f); h = V(.55 * np.sin(g), -.50 * np.cos(g), -1 + r.uniform(-.15, .15))
            P.append(espina(PELO, b, h, r.uniform(.42, .66), .062, V(.0, .16 * np.cos(g), -.12), 5))
    return [juntar(P).hueso('pecho')]


# ---------- los dos cuernos ----------
def _cadena(p, P, R, k=.12):
    d = None
    for i in range(len(P) - 1): e = cap(p, P[i], P[i + 1], R[i], R[i + 1]); d = e if d is None else smin(d, e, k)
    return d
CUERNO_G = curva([(0, -2.62, 8.25), (0, -3.42, 9.05), (0, -4.02, 10.1), (0, -4.2, 11.25), (0, -4.0, 12.25)], 31); R_G = np.interp(np.linspace(0, 1, 31), [0, .2, .5, .8, 1], [.70, .48, .37, .345, .41])

def cuernos():
    def g(G):
        p = np.stack([np.abs(G[..., 0]), G[..., 1], G[..., 2]], -1); d = _cadena(p, CUERNO_G, R_G, .04)
        d = smin(d, _cadena(p, [c + [0, -.30 * r / .4, .10] for c, r in zip(CUERNO_G[6:], R_G[6:])], R_G[6:] * .34, .04), .16)              # la quilla de adelante
        for P, R in (([(0, -4.0, 12.1), (.62, -3.96, 12.74), (1.18, -3.95, 13.12)], [.37, .30, .27]), ([(1.14, -3.95, 13.09), (1.60, -3.99, 13.20), (1.90, -4.06, 13.12), (2.12, -4.16, 12.94)], [.26, .19, .115, .035]), ([(1.14, -3.95, 13.09), (1.32, -3.90, 13.52), (1.37, -3.92, 13.80), (1.34, -3.98, 14.08)], [.26, .19, .115, .035])): d = smin(d, _cadena(p, P, R), .16)
        return d
    G = esculpir(CUERNO, g, V(-2.3, -4.8, 7.7), V(2.3, -1.9, 14.3), .062); G = alisar(G, 14).hueso('cabeza')
    def c(G):
        p = np.stack([np.abs(G[..., 0]), G[..., 1], G[..., 2]], -1); d = _cadena(p, curva([(0, -.15, 8.45), (0, -.72, 9.25), (0, -1.42, 9.62)], 6), [.72, .52, .38, .31, .27, .26])
        return smin(d, _cadena(p, [(0, -1.32, 9.6), (.27, -1.78, 9.66), (.42, -2.08, 9.56), (.47, -2.3, 9.38)], [.25, .17, .10, .03]), .12)
    C = esculpir(CUERNO, c, V(-.9, -2.6, 7.8), V(.9, .7, 10.1), .05); C = alisar(C, 12).hueso('pecho')
    return [G, C]


# ---------- cabeza ----------
def cabeza():
    def f(G):
        p = np.stack([np.abs(G[..., 0]), G[..., 1], G[..., 2]], -1); e = np.linalg.norm(p - OJOS, axis=-1)
        d = elip(p, (0, -2.35, 7.95), (1.26, 1.15, .98)); d = smin(d, elip(p, (.70, -2.75, 7.58), (.52, .55, .40)), .25)                       # cachetes
        d = smin(d, elip(p, (0, -3.20, 7.52), (.74, .62, .36)), .16); d = smin(d, _cadena(p, [(0, -3.74, 7.60), (.40, -3.66, 7.60), (.66, -3.38, 7.58)], [.13, .12, .08], .06), .08)     # hocico chato, con labio levantado
        d = smin(d, e - R_OJO - .06, .16); d = smax(d, -(e - R_OJO - .012), .03)
        d = smax(d, -np.maximum(np.maximum(e - R_OJO - .17, .06 - (p - OJOS) @ MIRA), np.maximum((p - OJOS)[..., 2] - .30 + .5 * (p[..., 0] - .9) * -1, -.26 - (p - OJOS)[..., 2])), .05)
        d = smin(d, _cadena(p, [(.16, -3.30, 8.16), (.52, -3.40, 8.24), (.95, -3.36, 8.43), (1.36, -2.98, 8.62), (1.70, -2.42, 8.74)], [.12, .20, .235, .19, .03]), .07)      # la ceja pesada
        s = np.abs(np.linalg.norm((p - V(0, -2.9, 7.62)) / V(1.0, .62, .62), axis=-1) - 1); d = smax(d, -np.maximum(s * .5 - .022, p[..., 2] - 7.95), .03)                        # la sutura del hocico
        for x in (.20,): d = smax(d, -(np.linalg.norm(p - V(x, -3.80, 7.66), axis=-1) - .05), .03)
        return d
    c = esculpir(CAPA, f, V(-1.9, -4.0, 6.8), V(1.9, -1.0, 9.1), .042); c = alisar(c, 5).hueso('cabeza')
    m = juntar([barrido(CAPA, curva([(-.52, -3.12, 7.20), (-.25, -3.42, 7.13), (0, -3.50, 7.11), (.25, -3.42, 7.13), (.52, -3.12, 7.20)], 19), puntas(np.full(19, .13), 19, .1, .1), puntas(np.full(19, .11), 19, .1, .1), (0, 0, 1), 12)]).hueso('mandibula')
    return [c, m]

def ojo(s):
    a, b = np.linspace(.001, np.pi - .001, 28), np.arange(48) * 2 * np.pi / 48; B, A = np.meshgrid(b, a, indexing='ij'); c = OJOS * [s, 1, 1]
    return grilla(OJO, c + R_OJO * np.stack([np.sin(A) * np.cos(B), np.sin(A) * np.sin(B), np.cos(A)], -1)).hueso('cabeza')

def bigote():
    """dos mechones pesados que caen y se levantan en la punta"""
    P = []; r = np.random.default_rng(8)
    for k in range(34):
        u = r.random() if k > 9 else k / 9; x = .06 + .62 * u; la = r.uniform(-.05, .05); f = r.uniform(0, .13)
        c = curva([(x * .92, -3.52 + .10 * u + f, 7.38), (x + .16 + .10 * u, -3.84 + .16 * u + f, 7.13 + la), (x + .44 + .26 * u, -3.86 + .30 * u + f, 6.80 + .13 * u + la), (x + .74 + .62 * u, -3.66 + .42 * u + f, 6.68 + .34 * u + la * 2)], 12); t = np.linspace(0, 1, 12)
        g = .085 * (.55 + .75 * np.sin(np.pi * np.clip(t * .8 + .12, 0, 1))) * (1 - t ** 3) + .006; P.append(barrido(PELO, c, g * 1.05, g * .85, (0, 0, 1), 7))
    L = juntar(P); q = suave(L.v[:, 0], .55, 1.25); L.w = {'bigote1_L': 1 - q, 'bigote2_L': q}; return [L, L.espejo()]

def antena():
    c = curva([(1.02, -3.02, 7.56), (1.42, -3.36, 7.42), (1.80, -3.50, 7.56), (1.98, -3.50, 7.80)], 22); P = [barrido(UNA, c, .055 * (1 + .35 * np.abs(np.sin(np.linspace(0, np.pi * 6, 22)))), .055 * (1 + .35 * np.abs(np.sin(np.linspace(0, np.pi * 6, 22)))), (0, 1, 0), 10).hueso('antena_L')]
    for k in (-1, 0, 1):                                                 # la maza de tres hojas
        d = V(.42 * k, -.05 * abs(k), 1); d /= np.linalg.norm(d); t = np.linspace(0, 1, 14); P.append(barrido(PELO, c[-1] + np.outer(t, d) * .50 - [0, 0, .04], puntas(.05 + .10 * t, 14, .1, .35), puntas(.085 + .06 * t, 14, .1, .35), (0, 1, 0), 12).hueso('antena_L'))
    L = juntar(P); return [L, L.espejo()]


# ---------- patas: muslo gordo, canilla con dientes, y el pie en cuentas con dos uñas ----------
def pata(nombres, a, b, c, pie, ga, gc, fuera, agarra=None):
    """nombres de los huesos (muslo, canilla, pie, garra); a, b, c: cadera, rodilla, tobillo; pie: por dónde van las cuentas"""
    a, b, c = V(*a), V(*b), V(*c); H = lambda p, i: p.hueso(nombres[i]); P = []; L = b - a; f = V(*fuera); f /= np.linalg.norm(f); t = np.linspace(0, 1, 26); arr = V(0, -.05, .14)
    ej = a + np.outer(t, L) + np.outer(np.sin(np.pi * t), arr); r = np.interp(t, [0, .12, .42, .80, 1], [.74, .90, 1.0, .72, .56]) * ga; r = puntas(r, 26, .10, .07); up = np.cross(L, f); up /= np.linalg.norm(up); up *= 1 if up[2] >= 0 else -1
    P.append(H(barrido(PATA, ej, r * .93, r * 1.05, up, 30), 0))
    for s in (-1, 1): k = slice(4, 23); P.append(H(barrido(CUERNO, ej[k] - up * (r[k] * .93)[:, None] + np.outer(np.full(19, s * ga * .26), np.cross(L, up) / np.linalg.norm(L)), puntas(np.full(19, ga * .09), 19), puntas(np.full(19, ga * .10), 19), up, 8), 0))    # el canal donde se pliega la canilla
    P.append(H(bola(UNA, b, ga * .60), 0)); D = c - b; l = np.linalg.norm(D); d = D / l; f2 = f - d * f.dot(d); f2 /= np.linalg.norm(f2); la = np.cross(d, f2)
    r = np.interp(t, [0, .08, .35, .75, .93, 1], [.70, .92, .80, .98, 1.25, 1.05]) * gc; P.append(H(barrido(PATA, b + np.outer(t, D), puntas(r, 26, .03, .03) * .86, puntas(r, 26, .03, .03) * 1.08, f2, 24), 1))
    for i, u in enumerate((.34, .52, .70, .90)):                         # dientes de la canilla, cada vez más grandes
        g = gc * (.36 + .07 * i); q = b + D * u + f2 * gc * .72; n = 8; k = np.linspace(0, 1, n); e = q + np.outer(k, f2) * gc * (1.0 + .18 * i) + np.outer(k ** 2, d) * gc * .55; P.append(H(barrido(UNA, e, g * (1 - k) ** .7 + .008, g * 1.25 * (1 - k) ** .7 + .008, d, 12), 1))
    for s in (-1, 1): P.append(H(espina(UNA, c + la * s * gc * .55 - f2 * gc * .4, d * 1.0 - f2 * .35 + la * s * .25, gc * 1.35, gc * .24, tuple(-f2 * .2), 10), 1))       # espolones
    for i in range(16):                                                 # pelos en el canto de adentro
        u = .16 + .72 * i / 15; P.append(H(espina(PELO, b + D * u - f2 * gc * .72, -f2 + d * .8, gc * .62, gc * .085, tuple(d * .2), 5), 1))
    pts = [V(*p) for p in pie]; q = curva([c - d * gc * .1] + pts, 61)
    for i in range(5):
        k = q[i * 12:i * 12 + 13]; t = np.linspace(0, 1, 13); g = gc * (.50 if i < 4 else .44) * np.interp(t, [0, .15, .7, 1], [.55, .72, 1.0, .80]); P.append(H(barrido(UNA, k, puntas(g, 13, .12, .10), puntas(g, 13, .12, .10) * 1.05, (0, 0, 1) if abs((k[-1] - k[0])[2]) < .85 * np.linalg.norm(k[-1] - k[0]) else (0, 1, 0), 14), 2))
        if i < 4: w = k[-1] - k[-3]; w /= np.linalg.norm(w); n_ = np.cross(w, (0, .3, 1)); n_ /= np.linalg.norm(n_); P += [H(espina(UNA, k[-2] + n_ * s * gc * .32, w + n_ * s * .8, gc * .42, gc * .085, (0, 0, 0), 6), 2) for s in (-1, 1)]
    e = q[-1]; w = q[-1] - q[-4]; w /= np.linalg.norm(w); n_ = np.cross(w, (0, 0, 1.) if abs(w[2]) < .8 else (0, 1., 0)); n_ /= np.linalg.norm(n_); u = np.cross(n_, w); n = 16; t = np.linspace(0, 1, n)
    for s in (-1, 1):
        c_ = [e - w * gc * .15, e + w * gc * .75 + n_ * s * gc * .72, e + w * gc * 1.5 + n_ * s * gc * .86 - u * gc * .10, e + w * gc * 2.05 + n_ * s * gc * .55 - u * gc * .42] if agarra is None else [e] + [V(*p) * [s, 1, 1] + agarra * [1, 1, 1] for p in ((.24, .16, 0), (.33, -.10, .02), (.24, -.32, .02), (.05, -.40, .0))]
        g = gc * .34 * (1 - t ** 1.6) + .012; P.append(H(barrido(UNA, curva(c_, n), g, g * 1.15, u, 12), 3))
    return P

MANO_AB = V(-5.30, -3.15, 8.80)                                         # por dónde agarra el abanico
ATRAS = ((1.5, -.2, 2.5), (3.95, -1.35, 3.0), (3.7, -.9, .78)), [(3.74, -1.10, .46), (3.84, -1.55, .30), (3.98, -2.25, .24)]
MEDIO = ((2.6, -.4, 5.2), (4.75, -.55, 5.3), (4.55, -1.35, 4.12)), [(4.46, -1.48, 3.92), (4.32, -1.75, 3.76), (4.02, -2.15, 3.62)]
PALMA = ((2.3, -.9, 6.9), (4.35, -2.3, 6.5), (4.55, -4.1, 7.3)), [(4.52, -4.38, 7.50), (4.40, -4.62, 7.85), (4.24, -4.72, 8.35)]
AGARRE = ((-2.3, -.7, 7.0), (-4.6, -1.5, 6.7), (-5.35, -2.45, 7.95)), [(-5.40, -2.62, 8.16), (-5.40, -2.76, 8.40), (-5.32, -2.86, 8.72)]
def nombres(n, l): return [f'{x}_{l}' for x in {'atras': ('muslo', 'canilla', 'pie', 'garra'), 'medio': ('brazo2', 'antebrazo2', 'mano2', 'garra2'), 'adelante': ('brazo', 'antebrazo', 'mano', 'garra1')}[n]]

def patas():
    A = pata(nombres('atras', 'L'), *ATRAS[0], ATRAS[1], 1.12, .52, (1, .25, 0)); M = pata(nombres('medio', 'L'), *MEDIO[0], MEDIO[1], .56, .33, (1, .2, .1))
    return A + [p.espejo() for p in A] + M + [p.espejo() for p in M] + pata(nombres('adelante', 'L'), *PALMA[0], PALMA[1], .68, .39, (.6, 0, -1)) + pata(nombres('adelante', 'R'), *AGARRE[0], AGARRE[1], .68, .39, (-1, 0, -.5), MANO_AB)


# ---------- lo que lleva puesto: x, y, ancho, alto en su textura (0 a 1) ----------
R_FAJA, R_SOGA, R_DELANTAL, R_ABANICO = (0, 0, 1, .14), (0, .15, 1, .10), (.0, .27, .60, .66), (.61, .27, .39, .39)
LISOS = dict(faja=(.05, .96), sombra=(.13, .96), soga=(.21, .96), papel=(.29, .96), laca=(.37, .96), oro=(.45, .96), forro=(.53, .96), azul=(.61, .96))
def liso(p, n): p.uv = [(LISOS[n],) * len(c) for c in p.f]; return p
def enrollar(p, R, largo, ancho=1.):
    """la textura de R a lo largo del tubo: datos trae el largo y el lomo"""
    u, v = R[0] + R[2] * (p.datos[:, 1] * largo % 1.0001) , R[1] + R[3] * (.5 + .46 * p.datos[:, 2] * ancho); p.uv = [tuple((float(u[i]), float(v[i])) for i in c) for c in p.f]
    for i, c in enumerate(p.uv):                                         # el salto de la vuelta
        x = [q[0] for q in c]
        if max(x) - min(x) > .5 * R[2]: p.uv[i] = tuple((max(x), q[1]) for q in c)
    return p

def _cint(a, z): k = np.sqrt(np.maximum(.05, 1 - ((z - 4.35) / 3.45) ** 2)); return 3.28 * k + .2, 3.12 * k + .2
def faja():
    nu, nv = 112, 33; a = np.arange(nu) * 2 * np.pi / nu; Q = np.zeros((nu, nv, 3))
    for j, u in enumerate(np.linspace(0, 1, nv)):
        z = 1.62 + 1.75 * u; q = (u * 4) % 1; b = .13 * np.sin(np.pi * q) ** .5 + .05 * (1 - q); rx, ry = _cint(a, z); on = .018 * np.sin(a * 23 + 9 * int(u * 4)); Q[:, j] = np.stack([(rx + b + on) * np.sin(a), .22 - (ry + b + on) * np.cos(a), z - .12 * np.cos(a)], 1)
    P = [tela(Q, Q * [0, 0, 1], R_FAJA, LISOS['sombra'], LISOS['faja'], .10, True)]; P[0].w = {'cadera': np.ones(len(P[0].v))}
    c = curva([(0, -3.02, 2.75), (0, -3.10, 1.9), (0, -2.35, 1.10), (0, -.6, .80), (0, 1.3, 1.12), (0, 2.85, 2.0), (0, 3.52, 3.0)], 40); P.append(enrollar(barrido(0, c, puntas(np.full(40, .66), 40, .03, .03), puntas(np.interp(np.linspace(0, 1, 40), [0, .5, 1], [.17, .30, .20]), 40, .03, .03), (0, -1, .2), 24), R_FAJA, 1).hueso('cadera'))
    for z in (2.35, 2.95): t = np.linspace(-1, 1, 24); P.append(enrollar(barrido(0, np.stack([1.0 * t, 3.62 - .16 * t ** 2, z + .10 * np.cos(t * 2)], 1), puntas(np.full(24, .24), 24, .12, .12), puntas(np.full(24, .20), 24, .12, .12), (0, 1, 0), 16), R_FAJA, .3).hueso('cadera'))       # el nudo de atrás
    return P

yf = lambda x: .1 - 3.05 * np.sqrt(np.maximum(.05, 1 - (np.asarray(x) / 3.5) ** 2))
N_FLECOS = 11
def flecos():
    P = []
    for i in range(N_FLECOS):
        x = (i - (N_FLECOS - 1) / 2) * .33; y = float(yf(x)); n = 16; t = np.linspace(0, 1, n); c = np.stack([x * (1 + .10 * t), y - .20 - .32 * t ** .6, 2.35 - 1.78 * t + .02 * abs(i - 5)], 1); g = np.interp(t, [0, .06, .10, .93, 1], [.10, .115, .085, .115, .10]); p = barrido(0, c, puntas(g, n, .03, .03), puntas(g, n, .03, .03) * .8, (0, 1, 0), 10)
        P.append((enrollar(p, R_FAJA, .4) if i % 2 == 0 else liso(p, 'sombra')).hueso(f'fleco{i + 1}'))
    return P

N_COL, N_FIL = 3, 3
def delantal():
    nu, nv = 46, 29; Q = np.zeros((nu, nv, 3)); u = np.linspace(0, 1, nu); x = (u - .5) * 4.6
    for j, v in enumerate(np.linspace(0, 1, nv)): b = 1 - v; Q[:, j] = np.stack([x * (1 + .08 * b), yf(x) - .42 - .55 * np.sin(b * 1.5) + .055 * np.sin(u * 19) * b, np.full(nu, .22 + 2.95 * v)], 1)
    p = tela(Q, Q + [0, 5, 0], R_DELANTAL, LISOS['forro'], LISOS['azul'], .06); U = np.clip((p.v[:, 0] / 4.8 + .5) * N_COL - .5, 0, N_COL - 1); H = np.clip((3.17 - p.v[:, 2]) / 2.95 * (N_FIL + .5) - .5, 0, N_FIL); p.w = {'cadera': np.clip(1 - H, 0, 1)}
    for c in range(N_COL):
        for f in range(N_FIL): p.w[f'pano{f + 1}{c + 1}'] = np.clip(1 - np.abs(U - c), 0, 1) * np.clip(1 - np.abs(H - f - 1), 0, 1)
    return [p]


# ---------- el cordón trenzado (tsuna) ----------
def trenza(cam, gro, vueltas, largo):
    n = len(cam); T = np.gradient(cam, axis=0); T /= np.linalg.norm(T, axis=1)[:, None]; u = np.cross(T[0], [.1, .1, 1.]); A = []
    for t in T: u = u - t * u.dot(t); u /= np.linalg.norm(u); A.append((u, np.cross(t, u)))
    A = np.array(A); P = []
    for k in range(3):
        g = 2 * np.pi * (vueltas * np.linspace(0, 1, n) + k / 3); c = cam + (gro * .52)[:, None] * (np.cos(g)[:, None] * A[:, 0] + np.sin(g)[:, None] * A[:, 1]); P.append(enrollar(barrido(0, c, gro * .60, gro * .60, A[0, 0], 14), R_SOGA, largo))
    return P

def soga():
    a = np.pi / 2 + np.linspace(0, 2 * np.pi, 190); de = np.maximum(0, -np.sin(a)); P = [p.hueso('cadera') for p in trenza(np.stack([3.72 * np.cos(a), .22 + 3.62 * np.sin(a), 3.62 - .38 * de + .12 * (1 - de) * 0], 1), .27 + .24 * de, 15, 6)]
    c = curva([(0, 3.95, 3.7), (1.0, 4.35, 4.9), (2.1, 4.4, 5.9), (2.7, 4.35, 5.2), (1.9, 4.3, 4.2), (0, 4.1, 3.6)], 80); L = trenza(c, np.full(80, .30), 6, 3)
    for p in L: q = suave(np.hypot(p.v[:, 0], p.v[:, 2] - 3.7), .9, 2.2); p.w = {'lazo1_L': 1 - q, 'lazo2_L': q}
    c = curva([(0, 4.1, 3.6), (.7, 4.4, 2.7), (1.0, 4.45, 1.7)], 50); M = trenza(c, np.full(50, .26), 3, 1.4)
    t = np.linspace(0, 1, 12); M.append(enrollar(barrido(0, V(1.02, 4.45, 1.86) + np.outer(t, [.05, 0, -.62]), puntas(.20 + .16 * t, 12, .1, .06), puntas(.20 + .16 * t, 12, .1, .06), (0, 1, 0), 16), R_SOGA, .4)); M.append(liso(barrido(0, V(1.02, 4.45, 1.74) + .29 * np.stack([np.sin(np.linspace(0, 6.284, 25)), np.cos(np.linspace(0, 6.284, 25)), 0 * np.linspace(0, 1, 25)], 1), .06, .06, (0, 0, 1), 8), 'oro'))       # borla de la punta
    for p in M: q = 1 - suave(p.v[:, 2], 2.0, 3.1); p.w = {'punta1_L': 1 - q, 'punta2_L': q}
    for k in range(3): g = np.linspace(0, 2 * np.pi, 30); P.append(enrollar(barrido(0, np.stack([-.22 + .22 * k + .03 * np.sin(g), 4.02 + .50 * np.cos(g), 3.7 + .48 * np.sin(g)], 1), .17, .15, (1, 0, 0), 12), R_SOGA, 1).hueso('cadera'))
    return P + L + M + [p.espejo() for p in L + M]

LUGAR_PAPEL = (-2.35, -1.2, 0, 1.2, 2.35)
def papeles():
    """shide: el papel doblado en rayo que cuelga del cordón"""
    P = []
    for i, x in enumerate(LUGAR_PAPEL):
        y = .22 - 3.62 * np.sqrt(1 - (x / 3.72) ** 2) - .52; w, h = .34, .40
        for k in range(4):
            dx = (0, .19, -.03, .16)[k]; a = V(x - .05 + dx, y - .07 * k, 2.98 - k * h * .88); Q = np.stack([np.stack([a + [s * w / 2 + .06 * t, -.05 * t, -h * t] for t in (0, .5, 1)]) for s in (-1, 1)]); t = liso(tela(Q, Q + [0, 1, 0], (0, 0, 1, 1), (0, 0), (0, 0), .028), 'papel'); P.append(t.hueso(f'papel{i + 1}{"a" if k < 2 else "b"}'))
        P.append(liso(barrido(0, np.array([(x, y + .15, 3.3), (x, y - .02, 3.1), (x, y, 2.9)]), .03, .03, (1, 0, 0), 6), 'soga').hueso(f'papel{i + 1}a'))
    return P


# ---------- el abanico del árbitro (gunbai) ----------
def _gira(v):
    c, s = np.cos(-.22), np.sin(-.22); v = v @ np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]]).T; c, s = np.cos(.25), np.sin(.25); return v @ np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]]).T + MANO_AB
def _contorno(n): a = np.linspace(0, 2 * np.pi, n + 1)[:-1]; r = 1.45 - .40 * np.abs(np.cos(a)) ** 9 - .10 * np.abs(np.sin(a)) ** 12; return np.stack([r * np.cos(a) * 1.04, r * np.sin(a) * 1.10], 1)
def abanico():
    P = []; n = 96; B = _contorno(n); ks = np.array([.001, .35, .7, 1.]); R = R_ABANICO
    v, f, uv = [], [], []                                              # las dos caras, cerradas por el canto
    for s in (-1, 1):
        o = len(v); v += [(x * k, s * (.10 - .05 * k ** 2), z * k + 2.7) for k in ks for x, z in B]; g = [(o + i * n + j, o + i * n + (j + 1) % n, o + (i + 1) * n + (j + 1) % n, o + (i + 1) * n + j) for i in range(3) for j in range(n)] + [tuple(o + j for j in range(n))]; U = [(R[0] + R[2] * (.5 - s * x * k / 3.3), R[1] + R[3] * (.5 + z * k / 3.3)) for k in ks for x, z in B]; f += g; uv += [tuple(U[i - o] for i in c) for c in g]
    m = 4 * n
    for j in range(n): f.append((3 * n + j, 3 * n + (j + 1) % n, m + 3 * n + (j + 1) % n, m + 3 * n + j)); uv.append((LISOS['laca'],) * 4)
    P.append(Pieza(np.array(v), f, uv))
    c = np.stack([B[:, 0], 0 * B[:, 0], B[:, 1] + 2.7], 1); c = np.concatenate([c, c[:2]]); P.append(liso(barrido(0, c, .13, .10, (0, 1, 0), 10), 'laca')); P.append(liso(barrido(0, c * [.90, 1, 1] - [0, 0, 0] + (np.array([0, 0, 2.7]) - c * [0, 0, 1]) * .09, .035, .125, (0, 1, 0), 8), 'oro'))
    z = np.linspace(-1.05, 4.05, 40); g = np.interp(z, [-1.05, -.95, -.6, .9, 1.2, 1.3, 4.0, 4.05], [.10, .19, .165, .165, .21, .13, .085, .03]); P.append(liso(barrido(0, np.stack([0 * z, 0 * z, z], 1), g, np.maximum(g * 1.15, .15 * (z > 1.2) * (z < 4)), (0, 1, 0), 14), 'laca'))
    for q in (-.95, 1.16): t = np.linspace(0, 6.284, 25); P.append(liso(barrido(0, np.stack([.20 * np.sin(t), .22 * np.cos(t), 0 * t + q], 1), .05, .06, (0, 0, 1), 8), 'oro'))
    for i in range(9): t = np.linspace(0, 6.284, 19); P.append(liso(barrido(0, np.stack([.168 * np.sin(t), .19 * np.cos(t), .06 * np.sin(t) * (-1) ** i - .5 + .16 * i], 1), .035, .045, (0, 0, 1), 6), 'azul'))    # el mango forrado
    P = [p.hueso('abanico') for p in P]
    c = curva([(0, 0, -1.05), (.10, -.12, -1.5), (0, 0, -2.0)], 14); P.append(liso(barrido(0, c, .05, .05, (0, 1, 0), 8), 'soga').hueso('borla1')); P.append(liso(bola(0, (0, 0, -2.08), .15, 10), 'oro').hueso('borla1'))
    for i in range(12): g = i * np.pi / 6; P.append(liso(espina(0, (.05 * np.cos(g), .05 * np.sin(g), -2.15), (.16 * np.cos(g), .16 * np.sin(g), -1), 1.0, .075, (0, 0, 0), 6), 'faja').hueso('borla2')); P[-1].v[-1] += [0, 0, 0]
    for p in P: p.v = _gira(p.v)
    return P


# ---------- las alas de la fase 2: van guardadas abajo de las tapas. Se modelan desplegadas; las pliega y las bate modelo_kuroyama.gd ----------
BISAGRA, CODO_ALA, PUNTA_ALA = (1.0, 2.35, 6.8), (4.6, 2.75, 7.0), (9.2, 2.9, 6.2)
def _borde_ala(u): return .75 * np.sin(np.pi * u ** .7) - .9 * u ** 3, -(.35 + 3.0 * np.sin(np.pi * np.clip(u, 0, 1) ** .62) ** .75 * (1 - .15 * u)) * (1 - u ** 7) - .9 * u ** 3      # adelante y atrás
def _en_ala(u, v):
    a, b = _borde_ala(u); return np.stack([BISAGRA[0] + 8.2 * u, BISAGRA[1] + .55 * np.sin(np.pi * u * .6) + .22 * np.sin(np.pi * v) + .05 * np.cos(v * 34) * u ** .5, BISAGRA[2] + a + (b - a) * v], -1)
def _huesos_ala(p, n):
    q = suave(p.v[:, 0], 3.6, 5.6); p.w = {f'{n}1_L': 1 - q, f'{n}2_L': q}; return p
def alas(n='ala'):
    U, W = np.meshgrid(np.linspace(0, 1, 46), np.linspace(0, 1, 18), indexing='ij'); Q = _en_ala(U, W); L = _huesos_ala(liso(tela(Q, Q - [0, 5, 0], (0, 0, 1, 1), (0, 0), (0, 0), .02), 'oro'), n); return [L, L.espejo()]
def venas():
    P = []; t = np.linspace(0, 1, 30)
    def v(u, w, g): P.append(liso(barrido(0, _en_ala(np.asarray(u), np.broadcast_to(w, np.shape(u))), puntas(np.full(len(u), g), len(u), .05, .3), puntas(np.full(len(u), g), len(u), .05, .3), (0, 1, 0), 6), 'laca'))
    v(t, 0., .13)
    for w0, w1, u1, g in ((.10, .16, .97, .08), (.22, .40, .93, .07), (.40, .66, .82, .06), (.62, .92, .62, .055)): u = .02 + (u1 - .02) * t; v(u, w0 + (w1 - w0) * t ** .8, g)
    for u0, a, b in ((.30, .0, .12), (.52, .0, .15), (.42, .13, .29), (.66, .15, .35), (.34, .30, .50), (.58, .35, .60), (.74, .37, .64)): v(np.linspace(u0, u0 + .04, 10), np.linspace(a, b, 10), .04)
    L = _huesos_ala(juntar(P), 'ala'); return [L, L.espejo()]


def huesos():
    H = [('raiz', (0, .5, 0), (0, -.3, 0), None), ('cadera', (0, .2, 2.5), (0, .2, 3.8), 'raiz'), ('panza', (0, -.6, 4.0), (0, -2.6, 4.0), 'cadera'), ('lomo', (0, .2, 3.8), (0, .2, 5.6), 'cadera'), ('pecho', (0, .2, 5.6), (0, .1, 7.7), 'lomo'), ('cabeza', (0, -1.35, 7.85), (0, -3.0, 7.95), 'pecho'), ('mandibula', (0, -2.7, 7.2), (0, -3.5, 7.1), 'cabeza')]
    for l, s in (('L', 1), ('R', -1)):
        E = lambda *p: tuple(V(*p) * [s, 1, 1])
        H += [(f'bigote1_{l}', E(.12, -3.5, 7.35), E(.8, -3.8, 6.95), 'cabeza'), (f'bigote2_{l}', E(.8, -3.8, 6.95), E(1.9, -3.3, 7.0), f'bigote1_{l}'), (f'antena_{l}', E(1.02, -3.02, 7.56), E(1.98, -3.5, 7.8), 'cabeza'), (f'elitro_{l}', E(.7, 1.6, 7.7), E(1.6, 3.0, 4.2), 'lomo'),
              (f'lazo1_{l}', E(.2, 4.05, 3.7), E(1.2, 4.35, 5.0), 'cadera'), (f'lazo2_{l}', E(1.2, 4.35, 5.0), E(2.4, 4.4, 5.8), f'lazo1_{l}'), (f'punta1_{l}', E(.1, 4.1, 3.55), E(.8, 4.4, 2.5), 'cadera'), (f'punta2_{l}', E(.8, 4.4, 2.5), E(1.05, 4.45, 1.2), f'punta1_{l}')]
        for n, (P, pie), pa in (('atras', ATRAS, 'cadera'), ('medio', MEDIO, 'lomo'), ('adelante', PALMA if l == 'L' else AGARRE, 'pecho')):
            Q = [V(*p) * ([1, 1, 1] if n == 'adelante' else [s, 1, 1]) for p in list(P) + pie]; N = nombres(n, l); fin = Q[-1] + (Q[-1] - Q[-2]) * 1.0
            H += [(N[0], tuple(Q[0]), tuple(Q[1]), pa), (N[1], tuple(Q[1]), tuple(Q[2]), N[0]), (N[2], tuple(Q[2]), tuple(Q[-1]), N[1]), (N[3], tuple(Q[-1]), tuple(fin), N[2])]
    for l, s in (('L', 1), ('R', -1)):
        for n in ('ala', 'estela'): a, b, c = [tuple(V(*p) * [s, 1, 1]) for p in (BISAGRA, CODO_ALA, PUNTA_ALA)]; H += [(f'{n}1_{l}', a, b, 'lomo'), (f'{n}2_{l}', b, c, f'{n}1_{l}')]
    H.append(('zumbido', (0, 0, 0), (0, 0, 1), None))                       # no mueve nada: lleva cuánto están desplegadas las alas (x) y cuánto zumban (z)
    for i in range(N_FLECOS): x = (i - (N_FLECOS - 1) / 2) * .33; y = float(yf(x)); H.append((f'fleco{i + 1}', (x, y - .2, 2.3), (x * 1.1, y - .5, .6), 'cadera'))
    for i, x in enumerate(LUGAR_PAPEL): y = .22 - 3.62 * np.sqrt(1 - (x / 3.72) ** 2) - .52; H += [(f'papel{i + 1}a', (x, y, 3.05), (x + .1, y - .1, 2.3), 'cadera'), (f'papel{i + 1}b', (x + .1, y - .1, 2.3), (x + .15, y - .25, 1.55), f'papel{i + 1}a')]
    for c in range(N_COL):
        x = ((c + .5) / N_COL - .5) * 4.8; y = float(yf(x)) - .5
        for f in range(N_FIL): z = 3.17 - (f + .5) / (N_FIL + .5) * 2.95; H.append((f'pano{f + 1}{c + 1}', (x, y - .12 * f, z), (x, y - .12 * f - .1, z - .8), f'pano{f}{c + 1}' if f else 'cadera'))
    g = lambda *p: tuple(_gira(V(*p)[None])[0]); H += [('abanico', g(0, 0, 0), g(0, 0, 2.7), 'mano_R'), ('borla1', g(0, 0, -1.05), g(0, 0, -2.1), 'abanico'), ('borla2', g(0, 0, -2.1), g(0, 0, -3.1), 'borla1')]
    return H


MALLAS = {CAPA: 'cuerpo', CUERNO: 'cuerpo', PATA: 'cuerpo', UNA: 'cuerpo', ALA: 'elitros', PANZA: 'vientre', OJO: 'ojos', PELO: 'pelos'}
def piel(): return [panza()] + elitros() + torax() + pelusa() + cuernos() + cabeza() + [ojo(1), ojo(-1)] + bigote() + antena() + patas()
def puesto(): return dict(faja=faja(), soga=soga(), papeles=papeles(), flecos=flecos(), delantal=delantal(), gunbai=abanico(), alas=alas(), venas=venas(), estela=alas('estela'))
