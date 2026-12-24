"""Las formas de la mantis: cuerpo, cabeza, patas y kimono. Acá se cambian las proporciones."""
import numpy as np
from scipy.interpolate import PchipInterpolator, CubicSpline
from formas import *

# partes del cuerpo (las usa pintura.py)
TORAX, ABDOMEN, CABEZA, OJO, ANTENA, MUSLO, CANILLA, PIE, COXA, FEMUR, HOJA, ESPINA, CUELLO, MANDIBULA, TRAPO = range(1, 16)
CAB = np.array([0, -.62, 7.2])                     # centro de la cabeza
HOMBRO = np.array([.80, -.12, 5.72]); CODO = np.array([1.62, -1.62, 4.75])
PUNTA_FEMUR = np.array([1.36, -2.72, 6.85]); PUNTA_HOJA = np.array([1.10, -3.30, 4.75])
MUNECA = np.array([1.13, -3.12, 5.0])
CADERA = {'M': [(.34, .02, 2.45), (2.75, -1.35, 3.0), (3.55, -2.25, .32), (4.0, -2.85, .07)],
          'T': [(.34, .95, 2.45), (2.6, 2.45, 3.25), (3.5, 3.95, .32), (3.95, 4.65, .07)]}
def eje(z): return .5 - (np.asarray(z, float) - 3.1) * .21      # el cuerpo sube apenas echado hacia adelante

# lugares de cada parte en la textura del kimono: x, y, ancho, alto (0 a 1)
R_FALDA, R_TORSO, R_MANGA = (0, 0, 1, .40), (0, .41, .5, .20), (.51, .41, .49, .30)
R_CUELLO, R_FAJA, R_BUF, R_COLA = (0, .62, .5, .05), (0, .68, .5, .12), (0, .81, .5, .18), (.51, .72, .24, .27)
LISOS = dict(forro=(.80, .75), ribete=(.88, .75), interior=(.96, .75), sombra=(.80, .85), cordon=(.88, .85), tela=(.96, .85))


def cuerpo():
    z = np.linspace(2.5, 6.35, 26); r = np.interp(z, [2.5, 3.1, 4, 5, 5.7, 6.35], [.40, .52, .42, .45, .50, .27])
    P = [barrido(TORAX, np.stack([0 * z, eje(z), z], 1), r * 1.08, r, (0, 1, 0), 24)]
    t = P[0].v[:, 2]; P[0].w = {'cadera': 1 - suave(t, 2.9, 4.1), 'pecho': suave(t, 2.9, 4.1)}
    c = np.array([[0, eje(6.2), 6.2], [0, -.28, 6.6], [0, -.46, 6.95]]); P.append(barrido(CUELLO, curva(c, 10), .25, .24, (0, 1, 0), 18).hueso('cuello'))
    # abdomen de siete anillos, tapado por la cola del kimono
    n = 92; c = curva([(0, .55, 2.75), (0, 2.0, 2.35), (0, 3.6, 1.62), (0, 5.25, 1.12)], n); t = np.linspace(0, 1, n)
    r = np.interp(t, [0, .15, .45, .8, 1], [.42, .60, .66, .46, .10]) * (1 + .05 * (1 - np.abs((t * 7) % 1 * 2 - 1)) - .05 * (((t * 7) % 1) < .06))
    a = barrido(ABDOMEN, c, puntas(r * 1.1, n, .05, .05), puntas(r * .92, n, .05, .05), (0, 0, 1), 26); q = a.datos[:, 1] * 3
    a.w = {f'abdomen_{k + 1}': np.clip(1 - np.abs(np.clip(q, .5, 2.5) - k - .5), 0, 1) for k in range(3)}; P.append(a)
    for s in (-1, 1): P.append(barrido(ABDOMEN, curva([(s * .1, 5.1, 1.14), (s * .28, 5.45, 1.18), (s * .38, 5.8, 1.32)], 7), .05 * (1.1 - np.linspace(0, 1, 7)), .05 * (1.1 - np.linspace(0, 1, 7)), lados=8).hueso('abdomen_3'))
    return P


OJO_A, OJO_B = np.array([.24, -.50, -.06]), np.array([1.02, -.02, .46])      # del lagrimal, abajo y adentro, a la punta de afuera, arriba
ANTENAS = [(.17, -.40, .56), (.36, -.55, 1.15), (.72, .15, 1.95), (1.05, 1.45, 2.35)]

def cabeza():
    """Cara angosta y hundida, tapada con trapo negro: solo asoman los ojos, el ceño y los colmillos."""
    def lados(G): p = G - CAB; return np.stack([np.abs(p[..., 0]), p[..., 1], p[..., 2]], -1)
    def craneo(p):
        d = elip(p, (0, .04, .28), (.80, .44, .36)); d = smin(d, elip(p, (0, -.06, -.05), (.42, .38, .52)), .22)
        d = smin(d, cap(p, (0, -.18, -.15), (0, -.36, -1.02), .31, .10), .18)                 # hocico largo, en punta
        d = smin(d, elip(p, (0, .10, .60), (.26, .30, .22)), .2)
        return smax(d, -cap(p, OJO_A + [0, -.16, .02], OJO_B + [.04, -.16, 0], .13, .20), .06)    # cuencas hundidas
    def ceno(p):
        d = cap(p, (.03, -.56, .06), (.74, -.40, .52), .085, .125); d = smin(d, cap(p, (.74, -.40, .52), (1.14, -.02, .86), .125, .075), .06)
        return smin(d, cap(p, (1.14, -.02, .86), (1.42, .50, 1.30), .078, .012), .04)          # termina en cuerno
    piel = lambda G: (lambda p: smin(craneo(p), ceno(p), .07))(lados(G))
    def trapo(G):
        p = lados(G); x, y, z = p[..., 0], p[..., 1], p[..., 2]; plieg = .012 * np.sin(z * 26 + x * 14 - y * 6)
        d = craneo(p) - .075 - plieg
        raja = np.maximum(np.maximum(-.24 + .46 * x - z, z - (.30 + .62 * x)), y - .0)          # la abertura de los ojos
        d = smax(d, -raja, .03); return smax(d, -(z + 1.16), .03)
    a, b = CAB - [1.6, .95, 1.35], CAB + [1.6, .95, 1.45]
    P = [esculpir(CABEZA, piel, a, b, .048).hueso('cabeza'), esculpir(TRAPO, trapo, a, b, .046).hueso('cabeza')]
    for s in (-1, 1):
        L = 'L' if s > 0 else 'R'; A, B = CAB + OJO_A * [s, 1, 1], CAB + OJO_B * [s, 1, 1]; n = 26; t = np.linspace(0, 1, n)
        # ojo rasgado: una almendra negra que sube hacia afuera
        P.append(barrido(OJO, curva([A, (A + B) / 2 + [s * .06, -.10, -.03], B], n), puntas(.21 * np.sin(np.pi * t ** .85) ** .6 + .02, n), puntas(.17 * np.sin(np.pi * t ** .85) ** .6 + .02, n), (-s * .35, -.25, .9), 20).hueso('cabeza'))
        c = curva(CAB + np.array(ANTENAS) * [s, 1, 1], 46); t = np.linspace(0, 1, 46)
        r = np.interp(t, [0, .06, .1, 1], [.075, .075, .045, .010]) * (1 + .16 * (np.arange(46) % 3 == 0)); a = barrido(ANTENA, c, r, r, (0, 1, 0), 8); q = a.datos[:, 1] * 3
        a.w = {f'antena{k + 1}_{L}': np.clip(1 - np.abs(np.clip(q, .5, 2.5) - k - .5), 0, 1) for k in range(3)}; P.append(a)
        # colmillos: salen por abajo del trapo, dos grandes por fuera y dos chicos por dentro
        n = 14; t = np.linspace(0, 1, n)
        P.append(barrido(MANDIBULA, curva(CAB + np.array([(s * .20, -.22, -.80), (s * .40, -.42, -1.08), (s * .30, -.62, -1.42), (s * .07, -.68, -1.62)]), n), .115 * (1 - t) ** .7 + .006, .10 * (1 - t) ** .7 + .006, (0, -1, 0), 10).hueso('mandibula_' + L))
        P.append(barrido(MANDIBULA, curva(CAB + np.array([(s * .10, -.36, -.92), (s * .15, -.48, -1.12), (s * .05, -.55, -1.32)]), n), .07 * (1 - t) ** .7 + .005, .06 * (1 - t) ** .7 + .005, (0, -1, 0), 8).hueso('mandibula_' + L))
    return P


def patas_de_andar():
    P = []
    for k, (a, b, c, d) in CADERA.items():
        a, b, c, d = map(np.array, (a, b, c, d)); medio = (a + b) / 2 + [0, 0, .12]; n = 26; t = np.linspace(0, 1, n)
        P.append(barrido(MUSLO, curva([a, medio, b], n), puntas(np.interp(t, [0, .12, .4, .85, 1], [.20, .24, .22, .13, .17]), n, .05, .06), puntas(np.interp(t, [0, .12, .4, .85, 1], [.20, .27, .25, .14, .18]), n, .05, .06), lados=16).hueso(f'muslo{k}_L'))
        m = (b + c) / 2 + (c - a) * [.05, .05, 0]; P.append(barrido(CANILLA, curva([b, m, c], n), puntas(np.interp(t, [0, .1, .6, 1], [.15, .11, .085, .10]), n, .04, .05), puntas(np.interp(t, [0, .1, .6, 1], [.16, .12, .09, .10]), n, .04, .05), (0, 1, .2), 14).hueso(f'canilla{k}_L'))
        eje_ = (c - b) / np.linalg.norm(c - b); fuera = np.cross(eje_, [0, 0, 1.]); fuera /= np.linalg.norm(fuera)
        for q in np.linspace(.35, .92, 6):
            for s in (-1, 1): P.append(espina(ESPINA, b + (c - b) * q + (m - (b + c) / 2) * 4 * q * (1 - q), fuera * s + eje_ * .9, .24, .035, lados=6).hueso(f'canilla{k}_L'))
        u = (d - c) * [1, 1, 0]; u /= np.linalg.norm(u); n = 22; t = np.linspace(0, 1, n)
        P.append(barrido(PIE, curva([c, c + u * .3 - [0, 0, .20], d], n), puntas(.085 * (1 + .25 * np.abs(np.sin(t * np.pi * 4))), n), puntas(.075 * (1 + .25 * np.abs(np.sin(t * np.pi * 4))), n), lados=10).hueso(f'pie{k}_L'))
        l = np.array([-u[1], u[0], 0])
        for s in (-1, 1): P.append(espina(ESPINA, d - u * .05, u + l * s * .6, .30, .05, (0, 0, -.12), 7).hueso(f'pie{k}_L'))
    return P + [p.espejo() for p in P]


def patas_de_caza():
    """Las dos de adelante, plegadas como rezando. Van en una malla aparte: en la fase 2 se le caen."""
    P = []; n = 34; t = np.linspace(0, 1, n)
    c = curva([HOMBRO + [-.1, .1, .05], (HOMBRO + CODO) / 2 + [.06, 0, -.03], CODO], n)
    P.append(barrido(COXA, c, puntas(np.interp(t, [0, .5, 1], [.11, .14, .20]), n), puntas(np.interp(t, [0, .5, 1], [.12, .16, .23]), n), lados=18).hueso('coxa_L'))
    # fémur: grueso, chato de costado, con el filo de espinas mirando al frente
    d = PUNTA_FEMUR - CODO; largo = np.linalg.norm(d); d /= largo; lomo = np.array([0, 1., 0]); lomo -= lomo @ d * d; lomo /= np.linalg.norm(lomo); lado = np.cross(d, lomo)
    n = 44; t = np.linspace(0, 1, n); c = CODO + np.outer(t, d) * largo + np.outer(np.sin(np.pi * t), lomo) * .10
    a = np.interp(t, [0, .10, .38, .75, .93, 1], [.17, .22, .27, .19, .17, .14]); h = np.interp(t, [0, .10, .36, .75, .93, 1], [.19, .30, .47, .27, .21, .16])
    P.append(barrido(FEMUR, c, puntas(a, n, .05, .06), puntas(h, n, .05, .06), lomo, 24).hueso('femur_L'))
    for k, q in enumerate(np.linspace(.22, .86, 9)):
        b = CODO + d * q * largo - lomo * (np.interp(q, t, h) * .86 - .10 * np.sin(np.pi * q)); g = (.62 if k % 2 == 0 else .38) * (1.1 - .45 * q)
        for s in (-1, 1): P.append(espina(ESPINA, b + lado * s * .12, -lomo + lado * s * .30 + d * .35, g, .055 if k % 2 == 0 else .042, d * .15).hueso('femur_L'))
    # hoja: tibia curva, con dientes adentro y gancho en la punta
    e = PUNTA_HOJA - PUNTA_FEMUR; L = np.linalg.norm(e); e /= L; af = -(lomo - lomo @ e * e); af /= np.linalg.norm(af)
    n = 46; t = np.linspace(0, 1, n); c = PUNTA_FEMUR + np.outer(t, e) * L + np.outer(np.sin(np.pi * t ** .9), af) * .26
    c = c - np.outer(suave(t, .82, 1) ** 1.5, af) * .24                                        # el gancho vuelve hacia el fémur
    P.append(barrido(HOJA, c, puntas(np.interp(t, [0, .08, .5, .85, 1], [.15, .14, .115, .075, .012]), n, .05, .01), puntas(np.interp(t, [0, .08, .4, .8, 1], [.17, .17, .20, .13, .014]), n, .05, .01), af, 18).hueso('hoja_L'))
    for q in np.linspace(.16, .80, 11):
        i = int(q * (n - 1)); P.append(espina(ESPINA, c[i] - af * .13, -af + e * .55, .25 * (1.15 - .4 * q), .04, e * .2, 6).hueso('hoja_L'))
    # pie finito que sale del costado de la hoja
    b = c[int(.80 * (n - 1))]; m = 18; P.append(barrido(PIE, curva([b, b + lado * .16 + af * .22 + e * .15, b + lado * .26 + af * .34 + e * .75], m), puntas(.052 * (1 + .25 * np.abs(np.sin(np.linspace(0, 1, m) * 13))), m), puntas(.052 * np.ones(m), m), af, 8).hueso('hoja_L'))
    return P + [p.espejo() for p in P]


# ---------- kimono ----------
def cintura(a, extra=0.):
    """borde de la cintura; a en radianes, 0 = adelante, positivo = izquierda del jefe"""
    return np.stack([np.sin(a) * (.80 + extra), eje(3.55) - np.cos(a) * (.66 + extra), np.full_like(a, 3.6)], -1)
_G = [0, 30, 55, 80, 105, 125, 150, 180]
_FIN = [(0, -1.62, 1.0), (.80, -1.42, 1.45), (1.34, -.80, 3.12), (1.42, .1, 3.2), (1.42, 1.05, 3.22), (1.40, 2.0, 3.16), (1.18, 3.6, 1.6), (0, 5.2, 1.5)]
_CON = [(0, -.92, 2.75), (.62, -.80, 2.95), (1.08, -.45, 3.45), (1.18, .22, 3.6), (1.20, .95, 3.65), (1.25, 1.7, 3.7), (.95, 2.6, 3.65), (0, 3.0, 4.0)]
def _vuelta(tab):
    a = np.radians(_G); T = np.array(tab, float); aa = np.r_[a, 2 * np.pi - a[-2::-1]]; TT = np.r_[T, (T * [-1, 1, 1])[-2::-1]]; return PchipInterpolator(aa, TT)
FIN, CON = _vuelta(_FIN), _vuelta(_CON)


def falda(capa=0):
    """Se cruza adelante, izquierda sobre derecha. Se abre a los costados para dejar salir las patas y sigue atrás como cola."""
    nu, nv = (140, 22) if not capa else (100, 14); a = np.linspace(np.radians(-26), np.radians(360 + 14), nu); t = np.linspace(0, 1, nv)[None, :, None]; A = a % (2 * np.pi)
    ini, con, fin = cintura(a), CON(A), FIN(A); cen = np.array([0, .4, 0])
    if capa: fin = fin + np.array([0, 0, -.20]); fin[:, :2] = (fin[:, :2] - cen[:2]) * .955 + cen[:2]; con = (con - [0, .4, 3.2]) * .93 + [0, .4, 3.2]; ini = cintura(a, -.03)
    # ruedo gastado: puntas rotas, distintas en cada capa
    g = np.random.default_rng(3 + capa).uniform(-1, 1, 400); k = np.arange(nu); roto = np.interp(k * .62, np.arange(400), g) * .5 + np.interp(k * .23, np.arange(400), g[::-1]) * .5
    fin = fin + (fin - con) * (roto * .16)[:, None]
    P = (1 - t) ** 2 * ini[:, None] + 2 * t * (1 - t) * con[:, None] + t ** 2 * fin[:, None]
    rad = np.stack([np.sin(a), -np.cos(a), 0 * a], -1)[:, None]
    fr = suave(np.linspace(0, 1, nv), .10, 1)[None, :, None]; pl = (np.cos(a * 17 + .6) * .6 + np.cos(a * 11 + 2) * .4)[:, None, None]
    sube = np.abs(np.sin(a))[:, None, None]; dirr = rad * (.35 + .65 * sube) + np.array([0, 0, 1.]) * (1 - np.cos(a - np.pi).clip(0, 1))[:, None, None] * 0
    P = P + dirr * pl * fr * .085
    cola = np.clip(-np.cos(a), 0, 1)[:, None, None]; P = P + np.array([0, 0, 1.]) * pl * fr * cola * .07
    P = P + rad * (np.linspace(1, -1, nu) * -.035)[:, None, None]                                   # el cruce: un borde pasa por arriba del otro
    C = np.stack([0 * P[..., 0], np.clip(P[..., 1], -.2, 3.6), P[..., 2] - .8 * suave(P[..., 1], .5, 2.5)], -1)
    p = tela(P, C, R_FALDA if not capa else (*LISOS['forro'], 0, 0), LISOS['forro' if not capa else 'ribete'], LISOS['ribete'], .045)
    T = np.tile(np.broadcast_to(t[..., 0], (nu, nv)).ravel(), 2); ad = np.tile(np.repeat(np.cos(a).clip(0, 1) ** 1.3, nv), 2) * suave(T, .12, .6); at = np.tile(np.repeat(np.clip(-np.cos(a) + .25, 0, 1), nv), 2); at = np.minimum(at * 1.4, 1) * suave(T, .15, .55)
    y = p.v[:, 1]; c2, c3 = suave(y, 1.9, 3.1), suave(y, 3.3, 4.5); f2 = suave(T, .5, .9)
    p.P = P; p.w = {'cadera': 1 - ad - at, 'falda1': ad * (1 - f2), 'falda2': ad * f2, 'cola1': at * (1 - c2), 'cola2': at * c2 * (1 - c3), 'cola3': at * c2 * c3}
    return p


_Z = [3.5, 4.0, 4.5, 5.0, 5.4, 5.75, 6.0, 6.2, 6.42]
_RX = PchipInterpolator(_Z, [.80, .78, .82, .94, 1.08, 1.12, .98, .74, .46]); _RY = PchipInterpolator(_Z, [.65, .62, .64, .68, .68, .62, .53, .45, .40])
_BORDE = PchipInterpolator(np.radians([0, 12, 30, 55, 90, 130, 180]), [4.75, 5.15, 5.72, 6.14, 6.27, 6.36, 6.42])
def _torso(a, z, extra=0.):
    return np.stack([np.sin(a) * (_RX(z) + extra), eje(z) - np.cos(a) * (_RY(z) + extra), z], -1)

def torso():
    nu, nv = 72, 20; a = np.linspace(0, 2 * np.pi, nu, endpoint=False); top = _BORDE(np.minimum(a, 2 * np.pi - a)); t = np.linspace(0, 1, nv)
    z = 3.5 + (top[:, None] - 3.5) * t[None]; A = np.broadcast_to(a[:, None], z.shape); arr = 1 + .022 * np.sin(A * 13 + z * 2) * suave(z, 4.5, 5.2) * (1 - suave(z, 5.7, 6.1))
    P = _torso(A, z); c = np.stack([0 * z, eje(z), z], -1); P = c + (P - c) * arr[..., None]
    p = tela(P, c, R_TORSO, LISOS['forro'], LISOS['ribete'], .05, True); p.P = P; zz = suave(p.v[:, 2], 3.6, 4.6); p.w = {'cadera': 1 - zz, 'pecho': zz}; return p


Q_ = []
def _cinta(camino, normal, ancho, region, grosor=.05, nv=5, lomo=.0, dentro='ribete', borde='ribete'):
    """banda a lo largo de un camino; normal: hacia dónde mira la cara de afuera"""
    P = np.asarray(camino, float); T = np.gradient(P, axis=0); T /= np.linalg.norm(T, axis=1)[:, None]; N = np.asarray(normal, float); N = N - (N * T).sum(1)[:, None] * T; N /= np.linalg.norm(N, axis=1)[:, None]
    B = np.cross(T, N); s = np.linspace(-.5, .5, nv); w = np.broadcast_to(ancho, (len(P),))
    Q = P[:, None] + B[:, None] * (s[None, :] * w[:, None])[..., None] + N[:, None] * (lomo * (1 - (2 * s) ** 2))[None, :, None]
    Q_[:] = [Q]; return tela(Q, Q - N[:, None], region, LISOS[dentro], LISOS[borde], grosor)

def cuellos():
    """dos cuellos cruzados: el de afuera rosa fuerte y uno blanco finito que asoma por adentro"""
    P = []
    for ex, ancho, reg, tapa in ((.075, .30, R_CUELLO, 'ribete'), (.02, .24, (*LISOS['interior'], 0, 0), 'tela')):
        a = np.linspace(0, 2 * np.pi, 80); z = _BORDE(np.minimum(a, 2 * np.pi - a)) - (.02 if ex > .05 else -.09); C = _torso(a, z, ex)
        cr = np.stack([-np.sin(a), 0 * a, 0 * a], -1)
        # cada punta baja cruzada hasta meterse en la faja: la izquierda por arriba
        for k, (cual, s) in enumerate(((slice(None), 1),)):
            m = 16; q = np.linspace(1, 0, m, endpoint=False); za = 4.75 - q * .55; aa = -q * .55
            A1 = _torso(aa, za, ex + .05); B1 = _torso(-aa[::-1], za[::-1], ex - .01 + .012)
        path = np.concatenate([A1, C[3:-3], B1]); path = np.stack([np.convolve(np.pad(path[:, i], 3, mode='edge'), np.ones(7) / 7, 'valid') for i in range(3)], 1)
        cen = np.stack([0 * path[:, 0], eje(path[:, 2]), path[:, 2] - .45 * suave(path[:, 2], 5.6, 6.3)], 1)
        c = _cinta(path, path - cen, ancho, reg, .055, 5, .02, tapa, tapa); zz = suave(c.v[:, 2], 3.6, 4.6); c.w = {'cadera': 1 - zz, 'pecho': zz}; P.append(c)
    return P


def manga():
    """furisode: la bolsa cuelga del brazo casi hasta la rodilla"""
    ns, nt = 24, 44; s = np.linspace(0, 1, ns); ini = np.array([.42, .02, 5.62]); fin = HOMBRO + (CODO - HOMBRO) * .93
    c = curva([ini, HOMBRO, fin], ns); h = (fin - ini) * [1, 1, 0]; h /= np.linalg.norm(h); n = np.array([-h[1], h[0], 0]); r = np.interp(s, [0, .3, 1], [.46, .47, .42])
    L = .50 + 1.70 * suave(s, .26, .60) - .25 * s + .16 * np.sin(s * 31) * suave(s, .4, .6) + .10 * np.sin(s * 53 + 1) * suave(s, .4, .6); q = np.linspace(0, 1, nt // 2 + 1)
    P = np.zeros((nt, ns, 3))
    for j in range(ns):
        dep = -r[j] + (r[j] + L[j]) * (1 - np.cos(np.pi * q)) / 2                          # de arriba hacia abajo por un lado, y vuelve por el otro
        e = np.clip(dep / r[j], -1, 0); w = np.where(dep < 0, r[j] * np.sqrt(np.clip(1 - e * e, 0, 1)), r[j] * (1 - .72 * suave(dep / L[j], 0, .75)))
        w = w * np.sqrt(np.clip((L[j] - dep) / .10, 0, 1)); pl = .05 * np.sin(s[j] * 15 + dep * .8) * suave(dep, .2, 1.4)
        for lado, idx in ((1, range(0, nt // 2 + 1)), (-1, range(nt // 2 + 1, nt))):
            for i in idx:
                k = i if lado > 0 else nt - i; P[i, j] = c[j] + np.array([0, 0, -dep[k]]) + n * (w[k] * lado + pl[k] * (1 if w[k] > .02 else 1)) + h * (.10 * s[j] * suave(dep[k], 0, 2.5))
    C = P.mean(0, keepdims=True); C = np.stack([np.broadcast_to(c[None, :, 0], P.shape[:2]), np.broadcast_to(c[None, :, 1], P.shape[:2]), P[..., 2]], -1)
    p = tela(P, C, R_MANGA, LISOS['forro'], LISOS['ribete'], .045, True); p.P = P
    zc = np.tile(np.broadcast_to(c[None, :, 2], (nt, ns)).ravel(), 2); S = np.tile(np.tile(s, nt), 2); d = zc - p.v[:, 2]; m1, m2 = suave(d, .3, 1.1), suave(d, 1.2, 2.2); hb = suave(S, .05, .4)
    p.w = {'pecho': (1 - hb) * (1 - m1), 'coxa_L': hb * (1 - m1), 'manga1_L': m1 * (1 - m2), 'manga2_L': m1 * m2}
    return [p, p.espejo()]


def faja():
    nu = 96; a = np.linspace(0, 2 * np.pi, nu, endpoint=False); z = np.r_[3.44, np.linspace(3.48, 4.52, 9), 4.56]; pan = np.r_[.02, .085 + .035 * np.sin(np.linspace(0, np.pi, 9)), .02]
    A, Z = np.broadcast_to(a[:, None], (nu, 11)), np.broadcast_to(z[None], (nu, 11)); E = np.broadcast_to(pan[None], (nu, 11)) + .012 * np.cos(Z * 23)
    P = np.stack([np.sin(A) * (_RX(Z) + E), eje(Z) - np.cos(A) * (_RY(Z) + E), Z], -1); c = np.stack([0 * Z, eje(Z), Z], -1)
    o = [tela(P, c, R_FAJA, LISOS['ribete'], LISOS['sombra'], .05, True)]; o[0].w = (lambda q: {'cadera': 1 - q, 'pecho': q})(suave(o[0].v[:, 2], 3.6, 4.6))
    # cordón con nudo adelante
    b = np.linspace(0, 2 * np.pi, 90); cz = 4.0 + 0 * b; q = np.stack([np.sin(b) * (_RX(cz) + .15), eje(cz) - np.cos(b) * (_RY(cz) + .15), cz], -1); med = {'cadera': .5, 'pecho': .5}
    def liso(p, col): p.uv = [(LISOS[col],) * len(c) for c in p.f]; p.w = {k: np.full(len(p.v), x) for k, x in med.items()}; return p
    fr = np.array([0, eje(4.0) - _RY(4.0) - .17, 4.0])
    o += [liso(barrido(0, q, .06, .075, lados=8), 'cordon'), liso(esculpir(0, lambda G: elip(G, fr, (.17, .10, .13)), fr - .22, fr + .22, .03), 'cordon')]
    for s in (-1, 1): o.append(liso(barrido(0, curva([fr + [s * .05, -.02, -.05], fr + [s * .16, -.10, -.3], fr + [s * .13, -.12, -.62]], 10), np.interp(np.linspace(0, 1, 10), [0, .7, .75, 1], [.045, .045, .075, .06]), .045, (0, -1, 0), 8), 'cordon'))
    return o


def nudo():
    """nudo chato atrás, con dos puntas largas"""
    P = []; o = np.array([0, eje(4.1) + _RY(4.1) + .14, 4.12])
    k = _cinta(o + np.stack([0 * (q := np.linspace(0, 2 * np.pi * .98, 26)), .17 * np.cos(q) + .02, .36 * np.sin(q) + .02], 1), np.stack([0 * q, np.cos(q), np.sin(q)], 1), .44, (*LISOS['ribete'], 0, 0), .05, 5, .06, 'ribete', 'sombra').hueso('pecho'); P.append(k)
    c = curva([(.12, 0, -.15), (.34, .42, -.55), (.55, 1.05, -.62), (.74, 1.75, -.95), (.86, 2.25, -1.55)], 34) + o; T = np.linspace(0, 1, 34)
    p = _cinta(c, np.tile([.15, .7, 1.], (34, 1)), .34 + .34 * T, R_COLA, .05, 7, .03, 'forro', 'sombra'); p.P = Q_[-1]; y = suave(p.v[:, 1], 1.9, 2.9); p.w = {'punta1_L': 1 - y, 'punta2_L': y}; P += [p, p.espejo()]
    return P


def bufanda():
    """trapo enrollado al cuello, con dos puntas deshilachadas que vuelan hacia atrás"""
    P = []; g = np.linspace(0, 2 * np.pi, 48, endpoint=False)
    for z, r_, inc, gr in ((6.34, .56, .10, .17), (6.56, .50, -.08, .16)):
        nv = 12; f = np.linspace(0, 2 * np.pi, nv, endpoint=False); R = r_ + gr * np.cos(f)[None] * .8 + .02 * np.sin(g * 7 + z * 5)[:, None]; H = z + gr * np.sin(f)[None] + inc * np.cos(g)[:, None] + .03 * np.sin(g * 5 + z)[:, None]
        Q = np.stack([np.sin(g)[:, None] * R, eje(z) - .10 - np.cos(g)[:, None] * R * .92, H + 0 * R], -1); i = lambda a, b: (a % 48) * nv + b % nv
        p = Pieza(Q.reshape(-1, 3), [(i(a, b), i(a + 1, b), i(a + 1, b + 1), i(a, b + 1)) for a in range(48) for b in range(nv)]); p.uv = [(LISOS['tela'],) * 4] * len(p.f); p.w = {'pecho': np.full(len(p.v), .5), 'cuello': np.full(len(p.v), .5)}; P.append(p)
    for s, largo, alto in ((1, 1., 0.), (-1, .72, -.35)):
        n = 34; T = np.linspace(0, 1, n); o = np.array([s * .16, eje(6.4) + .36, 6.42])
        c = curva(np.array([(0, 0, 0), (s * .22, .55, .12), (s * .45, 1.5, .02 + alto * .5), (s * .80, 2.5, .22 + alto), (s * 1.0, 3.6, -.10 + alto)]) * [1, largo, 1], n) + o; m = 9
        p = _cinta(c, np.tile([s * .55, .1, 1.], (n, 1)), .30 + .40 * T, R_BUF, .04, m, .05 , 'tela', 'ribete')
        fila = np.tile(np.repeat(np.arange(n), m), 2); col = np.tile(np.tile(np.arange(m), n), 2); dien = np.array([.0, .55, .1, .75, .2, .9, .05, .6, .15])[col]     # punta rota
        p.v[:, 1] -= dien * .55 * suave(fila, n - 6, n - 1); y = np.repeat(T[None], 1, 0)[0][fila]; b1, b2 = suave(y, .22, .45), suave(y, .55, .8)
        p.w = {'bufanda1': 1 - b1, 'bufanda2': b1 * (1 - b2), 'bufanda3': b1 * b2}; P.append(p)
    return P


# ---------- esqueleto: nombre, nacimiento, punta, padre ----------
def huesos():
    H = [('raiz', (0, 0, 0), (0, 0, .8), None), ('cadera', (0, .55, 2.9), (0, .4, 3.6), 'raiz'), ('pecho', (0, .4, 3.7), (0, 0, 5.7), 'cadera'), ('cuello', (0, -.12, 6.15), (0, -.46, 6.9), 'pecho'),
         ('cabeza', (0, -.46, 6.9), (0, -.5, 8.0), 'cuello'), ('abdomen_1', (0, .55, 2.75), (0, 2.1, 2.3), 'cadera'), ('abdomen_2', (0, 2.1, 2.3), (0, 3.7, 1.58), 'abdomen_1'), ('abdomen_3', (0, 3.7, 1.58), (0, 5.25, 1.12), 'abdomen_2'),
         ('bufanda1', (0, .20, 6.42), (0, 1.3, 6.5), 'pecho'), ('bufanda2', (0, 1.3, 6.5), (0, 2.6, 6.5), 'bufanda1'), ('bufanda3', (0, 2.6, 6.5), (0, 3.9, 6.3), 'bufanda2'),
         ('falda1', (0, -.35, 3.4), (0, -1.35, 2.3), 'cadera'), ('falda2', (0, -1.35, 2.3), (0, -1.95, .95), 'falda1'), ('cola1', (0, 1.0, 3.6), (0, 2.6, 3.3), 'cadera'), ('cola2', (0, 2.6, 3.3), (0, 4.0, 2.4), 'cola1'), ('cola3', (0, 4.0, 2.4), (0, 5.2, 1.5), 'cola2')]
    A = CAB + np.array(ANTENAS); md = (HOMBRO + CODO) / 2
    L = [(f'antena{k + 1}', A[k], A[k + 1], 'cabeza' if k == 0 else f'antena{k}_L') for k in range(3)] + [('mandibula', CAB + [.18, -.22, -.80], CAB + [.1, -.68, -1.6], 'cabeza'),
         ('coxa', HOMBRO, CODO, 'pecho'), ('femur', CODO, PUNTA_FEMUR, 'coxa_L'), ('hoja', PUNTA_FEMUR, PUNTA_HOJA, 'femur_L'), ('manga1', md + [0, 0, -.3], md + [0, 0, -1.5], 'coxa_L'), ('manga2', md + [0, 0, -1.5], md + [0, 0, -2.6], 'manga1_L'),
         ('punta1', (.12, 1.1, 4.0), (.5, 2.1, 3.5), 'pecho'), ('punta2', (.5, 2.1, 3.5), (.85, 3.3, 2.6), 'punta1_L')]
    for k, (a, b, c, d) in CADERA.items(): L += [('muslo' + k, a, b, 'cadera'), ('canilla' + k, b, c, f'muslo{k}_L'), ('pie' + k, c, d, f'canilla{k}_L')]
    for n, a, b, p in L:
        H.append((n + '_L', tuple(a), tuple(b), p)); e = np.array([-1, 1, 1]); H.append((n + '_R', tuple(np.array(a) * e), tuple(np.array(b) * e), p[:-1] + 'R' if p.endswith('_L') else p))
    return H
