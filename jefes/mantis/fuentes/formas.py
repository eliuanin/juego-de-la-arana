"""Herramientas para armar la mantis: barridos (patas, espinas), telas con espesor y volúmenes esculpidos.
Cada función devuelve una Pieza. Frente = -Y, arriba = +Z, izquierda del jefe = +X."""
import numpy as np
from skimage.measure import marching_cubes


class Pieza:
    """v: vértices; f: caras; uv: por esquina de cada cara (o None); datos: (parte, largo 0-1, lomo -1 a 1) por vértice;
    w: {hueso: peso por vértice}"""
    def __init__(s, v, f, uv=None, datos=None, w=None):
        s.v = np.asarray(v, float); s.f = [tuple(int(i) for i in c) for c in f]; s.uv = uv; s.datos = datos; s.w = w or {}

    def hueso(s, n): s.w = {n: np.ones(len(s.v))}; return s

    def espejo(s):
        cambia = lambda n: n[:-1] + {'L': 'R', 'R': 'L'}[n[-1]] if n[-2:] in ('_L', '_R') else n
        return Pieza(s.v * [-1, 1, 1], [c[::-1] for c in s.f], None if s.uv is None else [c[::-1] for c in s.uv],
                     s.datos, {cambia(k): x for k, x in s.w.items()})


def juntar(P):
    V, F, U, D, W, n = [], [], [], [], {}, 0
    total = sum(len(p.v) for p in P)
    for p in P:
        k = len(p.v); V.append(p.v); F += [tuple(i + n for i in c) for c in p.f]
        if p.uv is not None: U += p.uv
        D.append(p.datos if p.datos is not None else np.zeros((k, 3)))
        for h, x in p.w.items(): W.setdefault(h, np.zeros(total))[n:n + k] = x
        n += k
    return Pieza(np.concatenate(V), F, U or None, np.concatenate(D), W)


def suave(x, a, b): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)


def curva(P, n):
    """n puntos sobre una curva suave que pasa por los de P, parejos a lo largo"""
    from scipy.interpolate import CubicSpline
    P = np.array(P, float)
    if len(P) == 2: return P[0] + np.linspace(0, 1, n)[:, None] * (P[1] - P[0])
    t = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]
    q = CubicSpline(t, P)(np.linspace(0, t[-1], 400)); s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=1))]
    return np.stack([np.interp(np.linspace(0, s[-1], n), s, q[:, i]) for i in range(3)], 1)


def barrido(parte, puntos, ancho, alto, lomo=(0, 0, 1), lados=16):
    """tubo cerrado a lo largo de una curva. ancho y alto: radios; lomo: hacia dónde queda la espalda"""
    P = np.asarray(puntos, float); k = len(P); a = np.broadcast_to(ancho, (k,)); h = np.broadcast_to(alto, (k,))
    t = np.gradient(P, axis=0); t /= np.linalg.norm(t, axis=1)[:, None]
    up = np.asarray(lomo, float) - (t @ np.asarray(lomo, float))[:, None] * t; up /= np.linalg.norm(up, axis=1)[:, None]
    la = np.cross(t, up); g = np.arange(lados) * 2 * np.pi / lados
    v = (P[:, None] + (a[:, None] * np.sin(g))[..., None] * la[:, None] + (h[:, None] * np.cos(g))[..., None] * up[:, None]).reshape(-1, 3)
    f = [(i * lados + j, i * lados + (j + 1) % lados, (i + 1) * lados + (j + 1) % lados, (i + 1) * lados + j) for i in range(k - 1) for j in range(lados)]
    v = np.concatenate([v, P[:1], P[-1:]]); n = k * lados
    f += [(n, (j + 1) % lados, j) for j in range(lados)] + [(n + 1, (k - 1) * lados + j, (k - 1) * lados + (j + 1) % lados) for j in range(lados)]
    T = np.linspace(0, 1, k); d = np.stack([np.full(n + 2, parte), np.r_[np.repeat(T, lados), 0, 1], np.r_[np.tile(np.cos(g), k), 0, 0]], 1)
    return Pieza(v, f, None, d)


def puntas(r, n, ini=.08, fin=.08):
    """redondea los extremos de una lista de radios"""
    t = np.linspace(0, 1, n); e = np.sqrt(np.clip(1 - np.clip(1 - t / ini, 0, 1) ** 2, 0, 1)) * np.sqrt(np.clip(1 - np.clip(1 - (1 - t) / fin, 0, 1) ** 2, 0, 1))
    return np.asarray(r) * np.maximum(e, .04)


def espina(parte, base, hacia, largo, radio, curva_=(0, 0, 0), lados=7):
    d = np.asarray(hacia, float); d = d / np.linalg.norm(d); t = np.linspace(0, 1, 5)
    P = np.asarray(base) + np.outer(t, d) * largo + np.outer(t ** 2, curva_) * largo
    lomo = (0, 0, 1) if abs(d[2]) < .9 else (0, 1, 0)
    return barrido(parte, P, radio * (1 - t) ** .8 + .006, radio * (1 - t) ** .8 + .006, lomo, lados)


def tela(P, centro, fuera, dentro, borde, grosor=.045, cerrada=False, vuelta=(0, 1)):
    """Tela con espesor. P: puntos [u, v, 3]; centro: puntos hacia los que mira el forro (mismo tamaño o compatible).
    fuera: (x, y, ancho, alto) en la textura; dentro y borde: un punto de color liso (x, y)."""
    nu, nv = P.shape[:2]
    if cerrada: du = np.roll(P, -1, 0) - np.roll(P, 1, 0)
    else: du = np.gradient(P, axis=0)
    N = np.cross(du, np.gradient(P, axis=1)); N /= np.maximum(np.linalg.norm(N, axis=2, keepdims=True), 1e-9)
    N *= np.where((N * (P - centro)).sum(2).mean() < 0, -1, 1)
    v = np.concatenate([P.reshape(-1, 3), (P - N * grosor).reshape(-1, 3)]); K = nu * nv; i = lambda a, b: (a % nu) * nv + b
    f, uv = [], []; U = lambda a, b: (fuera[0] + fuera[2] * (vuelta[0] + (vuelta[1] - vuelta[0]) * a / (nu - (not cerrada))), fuera[1] + fuera[3] * b / (nv - 1))
    for a in range(nu if cerrada else nu - 1):
        for b in range(nv - 1):
            f.append((i(a, b), i(a + 1, b), i(a + 1, b + 1), i(a, b + 1))); uv.append((U(a, b), U(a + 1, b), U(a + 1, b + 1), U(a, b + 1)))
            f.append(tuple(K + x for x in f[-1][::-1])); uv.append((dentro,) * 4)
        for b, o in ((0, 1), (nv - 1, -1)):
            c = (i(a, b), K + i(a, b), K + i(a + 1, b), i(a + 1, b)); f.append(c[::o]); uv.append((borde,) * 4)
    if not cerrada:
        for a, o in ((0, -1), (nu - 1, 1)):
            for b in range(nv - 1): c = (i(a, b), K + i(a, b), K + i(a, b + 1), i(a, b + 1)); f.append(c[::o]); uv.append((borde,) * 4)
    return Pieza(v, f, uv)


# ---------- volúmenes esculpidos ----------
def smin(a, b, k): h = np.maximum(k - np.abs(a - b), 0) / k; return np.minimum(a, b) - h * h * k * .25
def smax(a, b, k): return -smin(-a, -b, k)
def elip(p, c, r):
    q = (p - np.asarray(c)) / np.asarray(r); k0 = np.linalg.norm(q, axis=-1); k1 = np.linalg.norm(q / np.asarray(r), axis=-1)
    return k0 * (k0 - 1) / np.maximum(k1, 1e-4)
def cap(p, a, b, ra, rb):
    a, b = np.array(a, float), np.array(b, float); u = b - a; t = np.clip((p - a) @ u / (u @ u), 0, 1)
    return np.linalg.norm(p - a - t[..., None] * u, axis=-1) - (ra + (rb - ra) * t)
def esculpir(parte, f, mi, ma, paso):
    ej = [np.arange(mi[i], ma[i] + paso, paso) for i in range(3)]; G = np.stack(np.meshgrid(*ej, indexing='ij'), -1)
    v, c, _, _ = marching_cubes(f(G), 0, spacing=(paso,) * 3); v = v + mi
    # se queda con el pedazo más grande: en las puntas finas quedan migas sueltas
    from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import connected_components
    _, g = connected_components(coo_matrix((np.ones(len(c) * 2), (np.r_[c[:, 0], c[:, 1]], np.r_[c[:, 1], c[:, 2]])), (len(v),) * 2), False)
    ok = g == np.bincount(g).argmax(); c = c[ok[c[:, 0]]]; v = v[ok]; c = (np.cumsum(ok) - 1)[c]
    return Pieza(v, c[:, ::-1], None, np.stack([np.full(len(v), parte), np.zeros(len(v)), np.zeros(len(v))], 1))
