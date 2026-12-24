"""Las formas de la mantis: cuerpo, cabeza, patas y kimono. Acá se cambian las proporciones."""
import numpy as np
from scipy.interpolate import PchipInterpolator, CubicSpline
from formas import *

# partes del cuerpo (las usa pintura.py)
TORAX, ABDOMEN, CABEZA, OJO, ANTENA, MUSLO, CANILLA, PIE, COXA, FEMUR, HOJA, ESPINA, CUELLO, MANDIBULA, OCELO = range(1, 16)
CAB = np.array([0, -.62, 7.2])                     # centro de la cabeza
HOMBRO = np.array([.80, -.12, 5.72]); CODO = np.array([1.62, -1.62, 4.75])
PUNTA_FEMUR = np.array([1.36, -2.72, 6.85]); PUNTA_HOJA = np.array([1.10, -3.30, 4.75])
MUNECA = np.array([1.13, -3.12, 5.0])
CADERA = {'M': [(.34, .02, 2.45), (2.75, -1.35, 3.0), (3.55, -2.25, .32), (4.0, -2.85, .07)],
          'T': [(.34, .95, 2.45), (2.6, 2.45, 3.25), (3.5, 3.95, .32), (3.95, 4.65, .07)]}
def eje(z): return .5 - (np.asarray(z, float) - 3.1) * .21      # el cuerpo sube apenas echado hacia adelante

# lugares de cada parte en la textura del kimono: x, y, ancho, alto (0 a 1)
R_FALDA, R_TORSO, R_MANGA = (0, 0, 1, .40), (0, .41, .5, .20), (.51, .41, .49, .30)
R_CUELLO, R_FAJA, R_MONO, R_COLA = (0, .62, .5, .05), (0, .68, .5, .12), (0, .81, .5, .18), (.51, .72, .24, .27)
LISOS = dict(rosa=(.80, .75), fuerte=(.88, .75), blanco=(.96, .75), oscuro=(.80, .85), crema=(.88, .85), palido=(.96, .85))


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


def cabeza():
    def f(G):
        p = (G - CAB) * [1, 1, 1]; x = np.abs(p[..., 0]); p = np.stack([x, p[..., 1], p[..., 2]], -1)
        d = elip(p, (0, .02, .30), (.86, .42, .36)); d = smin(d, elip(p, (0, -.10, -.02), (.40, .38, .52)), .25)
        d = smin(d, cap(p, (0, -.16, -.1), (0, -.28, -.92), .33, .13), .20)                 # hocico
        d = smin(d, elip(p, (.19, -.12, -.40), (.15, .24, .28)), .14)                       # mejillas
        d = smin(d, cap(p, (.12, -.46, .14), (.84, -.36, .72), .10, .15), .08)             # ceño: baja hacia el medio
        d = smin(d, elip(p, (0, .05, .66), (.20, .18, .20)), .18)                           # coronilla
        d = smax(d, -cap(p, (.0, -.58, -.45), (.0, -.50, -.72), .07, .07), .05)             # canaleta
        d = smax(d, -cap(p, (.15, -.62, .0), (.20, -.54, -.40), .05, .04), .05)
        d = smin(d, cap(p, (.17, -.40, .44), (.19, -.52, .52), .11, .085), .04)             # base de las antenas
        return smax(d, -(elip(p, (.90, -.10, .30), (.40, .44, .55))), .05)                  # hueco del ojo
    P = [esculpir(CABEZA, f, CAB - [1.25, .85, 1.25], CAB + [1.25, .75, 1.15], .048).hueso('cabeza')]
    # ojos grandes, inclinados
    for s in (-1, 1):
        g = lambda G, s=s: (lambda p: elip(np.stack([p[..., 0] * .95 + p[..., 2] * .31 * s, p[..., 1], p[..., 2] * .95 - p[..., 0] * .31 * s], -1), (0, 0, 0), (.34, .40, .52)))(G - (CAB + [s * .90, -.10, .32]))
        P.append(esculpir(OJO, g, CAB + [s * .9 - .65, -.7, -.4], CAB + [s * .9 + .65, .5, 1.05], .055).hueso('cabeza'))
        c = curva(CAB + np.array([(s * .19, -.50, .50), (s * .42, -.95, 1.25), (s * 1.15, -1.05, 2.15), (s * 2.05, -.55, 2.55)]), 46); t = np.linspace(0, 1, 46)
        r = np.interp(t, [0, .06, .1, 1], [.07, .07, .042, .012]) * (1 + .16 * (np.arange(46) % 3 == 0)); a = barrido(ANTENA, c, r, r, (0, 1, 0), 8); L = 'L' if s > 0 else 'R'; q = a.datos[:, 1] * 3
        a.w = {f'antena{k + 1}_{L}': np.clip(1 - np.abs(np.clip(q, .5, 2.5) - k - .5), 0, 1) for k in range(3)}; P.append(a)
        # mandíbulas como tenazas chicas
        P.append(barrido(MANDIBULA, curva(CAB + np.array([(s * .19, -.28, -.74), (s * .22, -.42, -.95), (s * .04, -.50, -1.10)]), 9), puntas(.10 * np.linspace(1, .3, 9), 9), puntas(.09 * np.linspace(1, .3, 9), 9), (0, -1, 0), 10).hueso('mandibula_' + L))
        P.append(barrido(MANDIBULA, curva(CAB + np.array([(s * .27, -.18, -.66), (s * .42, -.34, -.92), (s * .30, -.44, -1.18)]), 9), .042, .042, (0, -1, 0), 7).hueso('mandibula_' + L))
    for x, z in ((0, .56), (-.11, .42), (.11, .42)):
        P.append(esculpir(OCELO, lambda G: elip(G, CAB + [x, -.36 if z > .5 else -.41, z], (.055, .06, .055)), CAB + [x - .1, -.55, z - .1], CAB + [x + .1, -.25, z + .1], .018).hueso('cabeza'))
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
    P.append(barrido(COXA, c, puntas(np.interp(t, [0, .5, 1], [.27, .25, .22]), n), puntas(np.interp(t, [0, .5, 1], [.32, .29, .24]), n), lados=18).hueso('coxa_L'))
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
_FIN = [(0, -1.95, .95), (1.02, -1.72, 1.45), (1.60, -.95, 2.95), (1.66, .1, 3.02), (1.66, 1.05, 3.05), (1.62, 2.0, 3.02), (1.32, 3.6, 1.6), (0, 5.2, 1.5)]
_CON = [(0, -1.10, 2.85), (.70, -.95, 3.0), (1.2, -.55, 3.45), (1.32, .22, 3.6), (1.32, .95, 3.65), (1.25, 1.7, 3.7), (.95, 2.6, 3.65), (0, 3.0, 4.0)]
def _vuelta(tab):
    a = np.radians(_G); T = np.array(tab, float); aa = np.r_[a, 2 * np.pi - a[-2::-1]]; TT = np.r_[T, (T * [-1, 1, 1])[-2::-1]]; return PchipInterpolator(aa, TT)
FIN, CON = _vuelta(_FIN), _vuelta(_CON)


def falda(capa=0):
    """Se cruza adelante, izquierda sobre derecha. Se abre a los costados para dejar salir las patas y sigue atrás como cola."""
    nu, nv = (140, 22) if not capa else (100, 14); a = np.linspace(np.radians(-26), np.radians(360 + 14), nu); t = np.linspace(0, 1, nv)[None, :, None]; A = a % (2 * np.pi)
    ini, con, fin = cintura(a), CON(A), FIN(A); cen = np.array([0, .4, 0])
    if capa: fin = fin + np.array([0, 0, -.20]); fin[:, :2] = (fin[:, :2] - cen[:2]) * .955 + cen[:2]; con = (con - [0, .4, 3.2]) * .93 + [0, .4, 3.2]; ini = cintura(a, -.03)
    P = (1 - t) ** 2 * ini[:, None] + 2 * t * (1 - t) * con[:, None] + t ** 2 * fin[:, None]
    rad = np.stack([np.sin(a), -np.cos(a), 0 * a], -1)[:, None]
    fr = suave(np.linspace(0, 1, nv), .10, 1)[None, :, None]; pl = (np.cos(a * 17 + .6) * .6 + np.cos(a * 11 + 2) * .4)[:, None, None]
    sube = np.abs(np.sin(a))[:, None, None]; dirr = rad * (.35 + .65 * sube) + np.array([0, 0, 1.]) * (1 - np.cos(a - np.pi).clip(0, 1))[:, None, None] * 0
    P = P + dirr * pl * fr * .085
    cola = np.clip(-np.cos(a), 0, 1)[:, None, None]; P = P + np.array([0, 0, 1.]) * pl * fr * cola * .07
    P = P + rad * (np.linspace(1, -1, nu) * -.035)[:, None, None]                                   # el cruce: un borde pasa por arriba del otro
    C = np.stack([0 * P[..., 0], np.clip(P[..., 1], -.2, 3.6), P[..., 2] - .8 * suave(P[..., 1], .5, 2.5)], -1)
    p = tela(P, C, R_FALDA if not capa else (*LISOS['rosa'], 0, 0), LISOS['rosa' if not capa else 'fuerte'], LISOS['fuerte'], .045)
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
    p = tela(P, c, R_TORSO, LISOS['rosa'], LISOS['fuerte'], .05, True); p.P = P; zz = suave(p.v[:, 2], 3.6, 4.6); p.w = {'cadera': 1 - zz, 'pecho': zz}; return p


Q_ = []
def _cinta(camino, normal, ancho, region, grosor=.05, nv=5, lomo=.0, dentro='fuerte', borde='fuerte'):
    """banda a lo largo de un camino; normal: hacia dónde mira la cara de afuera"""
    P = np.asarray(camino, float); T = np.gradient(P, axis=0); T /= np.linalg.norm(T, axis=1)[:, None]; N = np.asarray(normal, float); N = N - (N * T).sum(1)[:, None] * T; N /= np.linalg.norm(N, axis=1)[:, None]
    B = np.cross(T, N); s = np.linspace(-.5, .5, nv); w = np.broadcast_to(ancho, (len(P),))
    Q = P[:, None] + B[:, None] * (s[None, :] * w[:, None])[..., None] + N[:, None] * (lomo * (1 - (2 * s) ** 2))[None, :, None]
    Q_[:] = [Q]; return tela(Q, Q - N[:, None], region, LISOS[dentro], LISOS[borde], grosor)

def cuellos():
    """dos cuellos cruzados: el de afuera rosa fuerte y uno blanco finito que asoma por adentro"""
    P = []
    for ex, ancho, reg, tapa in ((.075, .30, R_CUELLO, 'fuerte'), (.02, .24, (*LISOS['blanco'], 0, 0), 'palido')):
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
    c = curva([ini, HOMBRO, fin], ns); h = (fin - ini) * [1, 1, 0]; h /= np.linalg.norm(h); n = np.array([-h[1], h[0], 0]); r = np.interp(s, [0, .3, 1], [.50, .54, .50])
    L = .50 + 2.35 * suave(s, .22, .52) - .25 * s; q = np.linspace(0, 1, nt // 2 + 1)
    P = np.zeros((nt, ns, 3))
    for j in range(ns):
        dep = -r[j] + (r[j] + L[j]) * (1 - np.cos(np.pi * q)) / 2                          # de arriba hacia abajo por un lado, y vuelve por el otro
        e = np.clip(dep / r[j], -1, 0); w = np.where(dep < 0, r[j] * np.sqrt(np.clip(1 - e * e, 0, 1)), r[j] * (1 - .72 * suave(dep / L[j], 0, .75)))
        w = w * np.sqrt(np.clip((L[j] - dep) / .10, 0, 1)); pl = .05 * np.sin(s[j] * 15 + dep * .8) * suave(dep, .2, 1.4)
        for lado, idx in ((1, range(0, nt // 2 + 1)), (-1, range(nt // 2 + 1, nt))):
            for i in idx:
                k = i if lado > 0 else nt - i; P[i, j] = c[j] + np.array([0, 0, -dep[k]]) + n * (w[k] * lado + pl[k] * (1 if w[k] > .02 else 1)) + h * (.10 * s[j] * suave(dep[k], 0, 2.5))
    C = P.mean(0, keepdims=True); C = np.stack([np.broadcast_to(c[None, :, 0], P.shape[:2]), np.broadcast_to(c[None, :, 1], P.shape[:2]), P[..., 2]], -1)
    p = tela(P, C, R_MANGA, LISOS['rosa'], LISOS['fuerte'], .045, True); p.P = P
    zc = np.tile(np.broadcast_to(c[None, :, 2], (nt, ns)).ravel(), 2); S = np.tile(np.tile(s, nt), 2); d = zc - p.v[:, 2]; m1, m2 = suave(d, .3, 1.1), suave(d, 1.2, 2.2); hb = suave(S, .05, .4)
    p.w = {'pecho': (1 - hb) * (1 - m1), 'coxa_L': hb * (1 - m1), 'manga1_L': m1 * (1 - m2), 'manga2_L': m1 * m2}
    return [p, p.espejo()]


def faja():
    nu = 96; a = np.linspace(0, 2 * np.pi, nu, endpoint=False); z = np.r_[3.44, np.linspace(3.48, 4.52, 9), 4.56]; pan = np.r_[.02, .085 + .035 * np.sin(np.linspace(0, np.pi, 9)), .02]
    A, Z = np.broadcast_to(a[:, None], (nu, 11)), np.broadcast_to(z[None], (nu, 11)); E = np.broadcast_to(pan[None], (nu, 11)) + .012 * np.cos(Z * 23)
    P = np.stack([np.sin(A) * (_RX(Z) + E), eje(Z) - np.cos(A) * (_RY(Z) + E), Z], -1); c = np.stack([0 * Z, eje(Z), Z], -1)
    o = [tela(P, c, R_FAJA, LISOS['fuerte'], LISOS['oscuro'], .05, True)]; o[0].w = (lambda q: {'cadera': 1 - q, 'pecho': q})(suave(o[0].v[:, 2], 3.6, 4.6))
    # cordón con nudo adelante
    b = np.linspace(0, 2 * np.pi, 90); cz = 4.0 + 0 * b; q = np.stack([np.sin(b) * (_RX(cz) + .15), eje(cz) - np.cos(b) * (_RY(cz) + .15), cz], -1); med = {'cadera': .5, 'pecho': .5}
    def liso(p, col): p.uv = [(LISOS[col],) * len(c) for c in p.f]; p.w = {k: np.full(len(p.v), x) for k, x in med.items()}; return p
    fr = np.array([0, eje(4.0) - _RY(4.0) - .17, 4.0])
    o += [liso(barrido(0, q, .06, .075, lados=8), 'crema'), liso(esculpir(0, lambda G: elip(G, fr, (.17, .10, .13)), fr - .22, fr + .22, .03), 'crema')]
    for s in (-1, 1): o.append(liso(barrido(0, curva([fr + [s * .05, -.02, -.05], fr + [s * .16, -.10, -.3], fr + [s * .13, -.12, -.62]], 10), np.interp(np.linspace(0, 1, 10), [0, .7, .75, 1], [.045, .045, .075, .06]), .045, (0, -1, 0), 8), 'crema'))
    return o


def mono():
    """moño grande atrás, como dos pétalos, con dos puntas largas"""
    P = []; o = np.array([0, eje(4.1) + _RY(4.1) + .24, 4.12]); m = 32
    for alto, esc, sube in ((0, 1., .0), (1, .74, .42)):
        g = np.linspace(.04, 2 * np.pi - .04, m); x = (1 - np.cos(g)) * .5 * 1.62 * esc; y = np.sin(g) * .30 * (.35 + .65 * x / (1.62 * esc)) * esc
        path = np.stack([x, y + .12 * x, sube * .5 + (.10 + sube) * x], 1); W = (.34 + .92 * suave(x, .1, 1.5)) * esc; cen = np.array([[.9 * esc, .1, 0]])
        nn = np.stack([x - .85 * esc, (y) * 3, 0 * x], 1); p = _cinta(path + o, nn, W, R_MONO, .05, 7, .05, 'rosa', 'oscuro'); p.w = {'mono_L': np.ones(len(p.v))}; P += [p, p.espejo()]
    k = _cinta(o + np.stack([0 * (q := np.linspace(0, 2 * np.pi * .98, 26)), .30 * np.cos(q) + .02, .36 * np.sin(q) + .06], 1), np.stack([0 * q, np.cos(q), np.sin(q)], 1), .44, (*LISOS['fuerte'], 0, 0), .05, 5, .06, 'fuerte', 'oscuro').hueso('pecho'); P.append(k)
    c = curva([(.12, 0, -.15), (.34, .42, -.55), (.55, 1.05, -.62), (.74, 1.75, -.95), (.86, 2.25, -1.55)], 34) + o; T = np.linspace(0, 1, 34)
    p = _cinta(c, np.tile([.15, .7, 1.], (34, 1)), .34 + .34 * T, R_COLA, .05, 7, .03, 'rosa', 'oscuro'); p.P = Q_[-1]; y = suave(p.v[:, 1], 1.9, 2.9); p.w = {'punta1_L': 1 - y, 'punta2_L': y}; P += [p, p.espejo()]
    return P


# ---------- esqueleto: nombre, nacimiento, punta, padre ----------
def huesos():
    H = [('raiz', (0, 0, 0), (0, 0, .8), None), ('cadera', (0, .55, 2.9), (0, .4, 3.6), 'raiz'), ('pecho', (0, .4, 3.7), (0, 0, 5.7), 'cadera'), ('cuello', (0, -.12, 6.15), (0, -.46, 6.9), 'pecho'),
         ('cabeza', (0, -.46, 6.9), (0, -.5, 8.0), 'cuello'), ('abdomen_1', (0, .55, 2.75), (0, 2.1, 2.3), 'cadera'), ('abdomen_2', (0, 2.1, 2.3), (0, 3.7, 1.58), 'abdomen_1'), ('abdomen_3', (0, 3.7, 1.58), (0, 5.25, 1.12), 'abdomen_2'),
         ('falda1', (0, -.35, 3.4), (0, -1.35, 2.3), 'cadera'), ('falda2', (0, -1.35, 2.3), (0, -1.95, .95), 'falda1'), ('cola1', (0, 1.0, 3.6), (0, 2.6, 3.3), 'cadera'), ('cola2', (0, 2.6, 3.3), (0, 4.0, 2.4), 'cola1'), ('cola3', (0, 4.0, 2.4), (0, 5.2, 1.5), 'cola2')]
    A = CAB + np.array([(.19, -.50, .50), (.42, -.95, 1.25), (1.15, -1.05, 2.15), (2.05, -.55, 2.55)]); md = (HOMBRO + CODO) / 2
    L = [(f'antena{k + 1}', A[k], A[k + 1], 'cabeza' if k == 0 else f'antena{k}_L') for k in range(3)] + [('mandibula', CAB + [.19, -.28, -.70], CAB + [.1, -.48, -1.1], 'cabeza'),
         ('coxa', HOMBRO, CODO, 'pecho'), ('femur', CODO, PUNTA_FEMUR, 'coxa_L'), ('hoja', PUNTA_FEMUR, PUNTA_HOJA, 'femur_L'), ('manga1', md + [0, 0, -.3], md + [0, 0, -1.5], 'coxa_L'), ('manga2', md + [0, 0, -1.5], md + [0, 0, -2.6], 'manga1_L'),
         ('mono', (.1, 1.1, 4.12), (1.5, 1.2, 4.3), 'pecho'), ('punta1', (.12, 1.1, 4.0), (.5, 2.1, 3.5), 'pecho'), ('punta2', (.5, 2.1, 3.5), (.85, 3.3, 2.6), 'punta1_L')]
    for k, (a, b, c, d) in CADERA.items(): L += [('muslo' + k, a, b, 'cadera'), ('canilla' + k, b, c, f'muslo{k}_L'), ('pie' + k, c, d, f'canilla{k}_L')]
    for n, a, b, p in L:
        H.append((n + '_L', tuple(a), tuple(b), p)); e = np.array([-1, 1, 1]); H.append((n + '_R', tuple(np.array(a) * e), tuple(np.array(b) * e), p[:-1] + 'R' if p.endswith('_L') else p))
    return H
