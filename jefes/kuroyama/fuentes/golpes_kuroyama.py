"""Los movimientos de pelea de Kuroyama. Cada uno es una lista de poses con su momento, en segundos: (cuándo, pose, cómo llega).
Una pose dice solo lo que se aparta de la guardia. Las manos y los pies van por lugar, en las medidas del boceto (1 = 0,70 en el juego):
mira a -Y, su izquierda es +X. El momento en que pega cada golpe está en juego/jefes/kuroyama/ataques_kuroyama.gd: si se mueve acá, se mueve allá.
Cómo llega: '' suave, 'g' acelera y pega, 'f' sale rápido y frena, 'l' parejo, 'r' se pasa y vuelve.
Entre pose y pose no se frena: cada canal pasa por la suya con velocidad y sigue de largo (pista). Las manos van en arco alrededor del
cuerpo, la cadera arranca antes que el pecho y la mano que no pega llega después. Solo lo que toca el piso para en seco."""
import math, os
from bisect import bisect_right
from mathutils import Vector, Quaternion
import piezas_kuroyama as Z
E = Z.ESCALA; FPS = 60
def eul(x=0., y=0., z=0.): return Quaternion((0, 0, 1), z) @ Quaternion((0, 1, 0), y) @ Quaternion((1, 0, 0), x)

ML, MR = (4.55, -4.10, 7.30), (-5.35, -2.45, 7.95)
GUARDIA = dict(rai=(0, 0, 0), raip=(0, 0, 0), cad=(0, 0, 0), cadp=(0, 0, 0), lom=(0, 0, 0), pec=(0, 0, 0), cab=(0, 0, 0), jaw=(0,), ali=(0,), tie=(0,),
               ml=ML, mlr=(0, 0, 0), mr=MR, mrr=(0, 0, 0), pl=(0, 0, 0), plr=(0, 0, 0), pr=(0, 0, 0), prr=(0, 0, 0), med=(0,), dela=(0,), nl=(4.4, -2.6, 3.6), nlr=(0, 0, 0), nr=(-4.4, -2.6, 3.6), nrr=(0, 0, 0),
               pol=(0,), eli=(0,), ala=(0,), zum=(0,))                         # la fase 2: rodillas para arriba, tapas abiertas, alas desplegadas y cuánto zumban
P = lambda **k: k
def mas(a, **k): return {**a, **k}

def llega(k, m):
    k = min(max(k, 0), 1)
    if m == 'g': return k ** 2.6
    if m == 'f': return 1 - (1 - k) ** 2.6
    if m == 'l': return k
    if m == 'r': return 1 + 2.4 * (k - 1) ** 3 + 1.4 * (k - 1) ** 2
    return k * k * (3 - 2 * k)

DUROS = ('rai', 'raip', 'pl', 'pr', 'plr', 'prr', 'med')                     # pies y caídas: llegan y paran, si no se hunden en el piso
MANOS = ('ml', 'mr', 'nl', 'nr')
SEIS = set()                                                                # los movimientos en seis patas: ahí las manos también pisan
PISA = 1.15                                                                 # más abajo que esto, la mano está apoyada
SIGUE = .19                                                                 # cuánto se pasa de largo después de un golpe, en partes de lo que recorrió
def en_arco(p): return (math.atan2(p[0], -p[1]), math.hypot(p[0], p[1]), p[2])
def de_arco(p): return (math.sin(p[0]) * p[1], -math.cos(p[0]) * p[1], p[2])
def duro(L, c, t):
    a = L[0]
    if t <= a[0]: return a[1].get(c, GUARDIA[c])
    for a, b in zip(L, L[1:]):
        if t <= b[0]: break
    else: a = b = L[-1]
    x, y = a[1].get(c, GUARDIA[c]), b[1].get(c, GUARDIA[c]); u = min(max((t - a[0]) / max(b[0] - a[0], 1e-6), 0), 1); m = b[2] if len(b) > 2 else ''
    pasa = c in ('pl', 'pr') and a is not b and max(x[2], y[2]) < .01        # el pie que cambia de lugar se levanta, y apoya un poco antes que el golpe
    if pasa: u = min(u / .82, 1); m = '' if m in ('g', 'f') else m
    k = llega(u, m); q = [i + (j - i) * k for i, j in zip(x, y)]
    if pasa: q[2] += .75 * math.sin(math.pi * u) * min(math.hypot(y[0] - x[0], y[1] - x[1]) / 2, 1)
    return tuple(q)

def pista(L, c, bucle, nombre=''):
    """los momentos, valores y velocidades (al llegar y al salir) de un canal"""
    K = [[k[0], tuple(k[1].get(c, GUARDIA[c])), k[2] if len(k) > 2 else ''] for k in L]
    if c[:2] in ('ml', 'mr'):                                                 # la mano que no pega llega un poco después
        otra = {'l': 'r', 'r': 'l'}[c[1]]
        for i in range(1, len(K) - 1):
            if K[i][2] != 'g': continue
            va = lambda m: math.dist(L[i][1].get('m' + m, GUARDIA['m' + m]), L[i - 1][1].get('m' + m, GUARDIA['m' + m]))
            if va(c[1]) < va(otra) * .8:
                K[i][0] += min(.06, (K[i + 1][0] - K[i][0]) * .4); K[i - 1][0] += min(.04, (K[i][0] - K[i - 1][0]) * .3) if i > 1 else 0
    apoya = [c in MANOS and nombre in SEIS and k[1][2] < PISA for k in K]
    if c in MANOS: K = [[t, en_arco(x), m] for t, x, m in K]
    n = len(K); X = [k[1] for k in K]
    for i in range(2, n - 1):                                                 # aguantar no es congelarse: sigue un poquito para donde venía
        if not apoya[i] and X[i] == X[i - 1] and X[i] != X[i - 2] and K[i][2] != 'l': K[i][1] = tuple(a + .08 * (a - b) for a, b in zip(X[i], X[i - 2]))
    d = len(K[0][1]); H = [K[i + 1][0] - K[i][0] or 1e-6 for i in range(n - 1)]; D = [[(K[i + 1][1][e] - K[i][1][e]) / H[i] for e in range(d)] for i in range(n - 1)]
    ent, sal = [[0.] * d for _ in K], [[0.] * d for _ in K]
    for i in range(n):
        for e in range(d):
            if i in (0, n - 1):
                if bucle: v = (D[0][e] * H[-1] + D[-1][e] * H[0]) / (H[0] + H[-1])
                else: v = 1.6 * D[0][e] if i == 0 and K[1][2] == 'f' else 0.
                ent[i][e] = sal[i][e] = v; continue
            a, b, h, g, m = D[i - 1][e], D[i][e], H[i - 1], H[i], K[i][2]; medio = (a * g + b * h) / (h + g)
            if m in 'gr' and m:
                ent[i][e] = (2.2 if m == 'g' else 1.) * a; tope = SIGUE * 6.75 * abs(a) * h / g; sal[i][e] = max(-tope, min(tope, ent[i][e] * .7))
            else:
                if m == 'l' and K[i + 1][2] == 'l': v = medio
                elif a * b <= 0: v = .25 * medio
                else: v = max(-3 * min(abs(a), abs(b)), min(3 * min(abs(a), abs(b)), medio))
                ent[i][e] = sal[i][e] = v
    for i in range(n):
        if apoya[i] and not bucle: ent[i] = sal[i] = [0.] * d                 # la que pisa, para en seco
    return [k[0] for k in K], [k[1] for k in K], ent, sal

PISTAS = {}
def valor(nombre, c, t):
    L = G[nombre]; bucle = nombre in EN_BUCLE
    if bucle: t %= L[-1][0]
    if c in DUROS and not (c == 'rai' and nombre == 'molinete'): x = duro(L, c, t)
    else:
        if (nombre, c) not in PISTAS: PISTAS[nombre, c] = pista(L, c, bucle, nombre)
        T_, X, ent, sal = PISTAS[nombre, c]; i = min(max(bisect_right(T_, t) - 1, 0), len(T_) - 2); h = T_[i + 1] - T_[i]; k = min(max((t - T_[i]) / max(h, 1e-6), 0), 1); q = k * k; w = q * k
        x = tuple((2 * w - 3 * q + 1) * a + (w - 2 * q + k) * h * u + (3 * q - 2 * w) * b + (w - q) * h * v for a, b, u, v in zip(X[i], X[i + 1], sal[i], ent[i + 1]))
        if c in MANOS:
            x = de_arco(x); a, b = [de_arco(q_) for q_ in (X[i], X[i + 1])]; lejos = math.dist(a, b)
            alza_ = .8 * math.sin(math.pi * k) * min(lejos / 2, 1) if nombre in SEIS and not bucle and max(a[2], b[2]) < PISA and lejos > .15 else 0
            x = (x[0], x[1], max(x[2], .9) + alza_)
    return Vector(x) if len(x) == 3 else x[0]


# ---------- poses ----------
# la palma: la derecha pega con el abanico de plano, como un matamoscas
PALMA_ATRAS = P(cad=(-.06, 0, .26), lom=(-.06, 0, .20), pec=(-.06, 0, .28), cab=(.05, 0, -.62), cadp=(0, .7, -.35), ml=(4.1, 1.0, 6.3), mlr=(-.35, 0, .3), mr=(-4.2, -4.8, 7.4), mrr=(.2, 0, .1))
PALMA = P(cad=(.22, 0, -.24), lom=(.20, 0, -.16), pec=(.24, 0, -.30), cab=(-.42, 0, .58), jaw=(.3,), cadp=(0, -1.8, -.8), ml=(.3, -9.6, 3.5), mlr=(.12, 0, -.05), mr=(-5.0, -1.2, 6.6), mrr=(.1, 0, -.3), pl=(-.4, -2.4, 0))
ABAN_ATRAS = P(cad=(-.06, 0, -.24), lom=(-.08, 0, -.18), pec=(-.10, 0, -.26), cab=(.05, 0, .58), cadp=(0, .6, -.3), mr=(-4.4, .2, 10.2), mrr=(-.75, 0, -.2), ml=(4.0, -5.0, 6.4), mlr=(.2, 0, -.1))
ABAN = P(cad=(.22, 0, .22), lom=(.20, 0, .14), pec=(.24, 0, .28), cab=(-.42, 0, -.55), jaw=(.3,), cadp=(0, -1.8, -.8), mr=(-.9, -8.2, 4.4), mrr=(1.62, 0, .08), ml=(4.9, -1.4, 6.2), mlr=(0, 0, .2), pr=(.4, -2.4, 0))
# el abanicazo: cruza todo de derecha a izquierda
TAJO_ATRAS = P(cad=(.05, 0, -.34), lom=(.02, 0, -.22), pec=(.02, 0, -.40), cab=(-.05, 0, .84), cadp=(-.3, .4, -.8), mr=(-6.0, 1.3, 5.0), mrr=(1.50, 0, -2.0), ml=(2.8, -6.2, 5.6), mlr=(.3, 0, -.5))
TAJO = P(cad=(.20, 0, -.02), lom=(.18, 0, 0), pec=(.22, 0, .04), cab=(-.35, 0, .0), jaw=(.35,), cadp=(0, -1.6, -1.1), mr=(-1.8, -8.0, 3.0), mrr=(1.52, 0, .05), ml=(5.4, -1.0, 5.8), mlr=(0, 0, .5), pr=(.2, -1.9, 0))
TAJO_FIN = P(cad=(.14, 0, .34), lom=(.12, 0, .20), pec=(.12, 0, .42), cab=(-.25, 0, -.80), cadp=(.3, -1.3, -.9), mr=(3.6, -5.8, 4.0), mrr=(1.45, 0, 1.75), ml=(6.0, .6, 5.6), mlr=(0, 0, .8), pr=(.2, -1.9, 0))
# el levante: los cuatro brazos abiertos, bien bajo
LEV_ATRAS = P(cad=(.30, 0, 0), lom=(.12, 0, 0), pec=(-.10, 0, 0), cab=(-.38, 0, 0), jaw=(.5,), cadp=(0, .7, -1.5), ml=(6.3, -3.2, 4.2), mlr=(.5, 0, .7), mr=(-6.3, -3.2, 4.2), mrr=(.9, 0, -.9), med=(1,), nl=(6.0, -2.6, 1.9), nlr=(0, 0, .3), nr=(-6.0, -2.6, 1.9), nrr=(0, 0, -.3), pl=(.6, 0, 0), pr=(-.6, 0, 0))
LEV = P(cad=(.42, 0, 0), lom=(.22, 0, 0), pec=(.22, 0, 0), cab=(-.60, 0, 0), jaw=(.5,), cadp=(0, -2.0, -1.6), ml=(1.7, -8.0, 2.7), mlr=(1.2, 0, -1.0), mr=(-1.9, -8.0, 2.9), mrr=(1.4, 0, 1.0), med=(1,), nl=(1.3, -6.8, 1.6), nlr=(0, 0, -1.1), nr=(-1.3, -6.8, 1.6), nrr=(0, 0, 1.1), pl=(.6, -2.4, 0), pr=(-.6, -1.4, 0))
ARRIBA = P(cad=(-.12, 0, 0), lom=(-.10, 0, 0), pec=(-.14, 0, 0), cab=(-.15, 0, 0), jaw=(.6,), cadp=(0, -.5, .35), ml=(2.0, -3.0, 11.3), mlr=(-.2, 0, -.2), mr=(-2.3, -3.0, 11.3), mrr=(-.5, 0, .2), med=(1,), nl=(2.3, -3.6, 8.2), nlr=(-.8, 0, 0), nr=(-2.3, -3.6, 8.2), nrr=(-.8, 0, 0), pl=(.6, -1.4, 0), pr=(-.6, -1.0, 0))
TIRA = P(cad=(.30, 0, 0), lom=(.25, 0, 0), pec=(.30, 0, 0), cab=(-.35, 0, 0), jaw=(.6,), cadp=(0, -1.8, -.6), ml=(1.6, -8.4, 7.4), mlr=(.9, 0, 0), mr=(-1.8, -8.4, 7.4), mrr=(1.3, 0, 0), med=(1,), nl=(1.8, -6.8, 5.6), nlr=(.5, 0, 0), nr=(-1.8, -6.8, 5.6), nrr=(.5, 0, 0), pl=(.6, -2.6, 0), pr=(-.6, -1.0, 0))
# el aplauso (la palma contra el abanico) y el empujón con las dos
ABRE = P(cad=(-.05, 0, 0), pec=(-.18, 0, 0), cab=(.12, 0, 0), cadp=(0, .3, -.4), ml=(6.2, -3.6, 6.6), mlr=(0, 0, -.6), mr=(-6.2, -3.6, 6.6), mrr=(.3, 0, .6))
APLAUSO = P(cad=(.16, 0, 0), lom=(.14, 0, 0), pec=(.16, 0, 0), cab=(-.35, 0, 0), jaw=(.4,), cadp=(0, -1.0, -.6), ml=(.55, -7.8, 5.2), mlr=(.2, 0, -1.45), mr=(-.75, -7.8, 4.8), mrr=(.5, 0, 1.3))
JUNTA = P(cad=(-.14, 0, 0), lom=(-.14, 0, 0), pec=(-.18, 0, 0), cab=(.22, 0, 0), cadp=(0, 1.3, -1.1), ml=(3.1, -1.6, 5.9), mlr=(-.2, 0, -.2), mr=(-3.3, -1.6, 5.9), mrr=(-.15, 0, .2), pl=(.2, .3, 0), pr=(-.2, .3, 0))
EMPUJON = P(cad=(.30, 0, 0), lom=(.24, 0, 0), pec=(.28, 0, 0), cab=(-.60, 0, 0), jaw=(.5,), cadp=(0, -2.5, -1.1), ml=(1.5, -10.2, 3.8), mlr=(.1, 0, -.1), mr=(-1.7, -9.6, 3.4), mrr=(.45, 0, .1), pl=(.2, -3.2, 0), pr=(-.2, -.4, 0))
# el pisotón de costado: la pierna estirada bien alto
def alza(l, alto=1.):
    d = 1 if l == 'R' else -1; k = 'pr' if l == 'R' else 'pl'
    return {**P(cad=(0, .40 * d, .05 * d), lom=(0, .10 * d, 0), pec=(-.06, -.14 * d, 0), cab=(.05, -.30 * d, -.10 * d), cadp=(1.55 * d, 0, .42), ml=(4.6 + 1.0 * d, -3.4, 6.7 - .9 * d), mlr=(.1, .3 * d, .2), mr=(-5.2 + 1.0 * d, -2.6, 7.6 + .9 * d), mrr=(0, .25 * d, 0)), k: (-2.5 * d * alto, -.3, 4.3 * alto), k + 'r': (-.25, .95 * d, 0)}
def pisa(l):
    d = 1 if l == 'R' else -1; k = 'pr' if l == 'R' else 'pl'
    return {**P(cad=(.20, -.05 * d, 0), lom=(.12, 0, 0), pec=(.14, .05 * d, 0), cab=(-.36, 0, 0), jaw=(.5,), cadp=(-.3 * d, -.4, -1.15), ml=(4.9, -4.0, 5.4), mlr=(.2, 0, 0), mr=(-5.4, -3.2, 6.2), mrr=(.25, 0, 0)), k: (-.4 * d, -.6, 0)}
# el remolino: el abanico gira como una hélice, primero arriba de la cabeza y después adelante
def gira(a, alto=False, x=0.):
    if alto: return P(cad=(-.05, 0, 0), pec=(-.10, 0, .08 * math.sin(a)), cab=(-.05, 0, 0), cadp=(.3 * math.sin(a), 0, -.3), mr=(-1.6, -2.6, 11.0), mrr=(1.50, 0, a), ml=(5.0, -3.6, 6.0), mlr=(0, 0, .4))
    return P(cad=(.18, 0, .22 * math.sin(a)), lom=(.14, 0, .1 * math.sin(a)), pec=(.18, 0, .25 * math.sin(a)), cab=(-.38, 0, -.45 * math.sin(a)), cadp=(0, -1.2 - x, -.8), mr=(-1.2 + .9 * math.sin(a), -7.3 - x, 3.6), mrr=(1.52, 0, a), ml=(5.4, -1.6, 6.2), mlr=(0, 0, .5), pl=(0, -.6 - x, 0), pr=(0, -.2 - x, 0))
CAVA_ATRAS = P(cad=(.22, .10, -.30), lom=(.14, 0, -.15), pec=(.14, 0, -.30), cab=(-.30, 0, .72), cadp=(-.4, .2, -1.5), mr=(-5.4, .8, 2.6), mrr=(2.3, 0, -.9), ml=(3.4, -5.6, 5.6), mlr=(.2, 0, -.3))
CAVA = P(cad=(.26, 0, 0), lom=(.20, 0, 0), pec=(.20, 0, .05), cab=(-.50, 0, 0), jaw=(.4,), cadp=(0, -1.6, -1.6), mr=(-1.3, -8.0, 1.8), mrr=(1.62, 0, 0), ml=(5.4, -1.4, 5.2), mlr=(0, 0, .4), pr=(.2, -1.9, 0))
CAVA_FIN = P(cad=(-.16, 0, .16), lom=(-.14, 0, .1), pec=(-.20, 0, .20), cab=(-.10, 0, -.3), jaw=(.4,), cadp=(.2, -1.2, .2), mr=(-1.2, -4.0, 11.4), mrr=(-.4, 0, .2), ml=(5.6, .2, 6.0), mlr=(0, 0, .5), pr=(.2, -1.9, 0))
# la salida del sumo: los puños en el piso
PUNOS = P(cad=(.55, 0, 0), lom=(.30, 0, 0), pec=(.25, 0, 0), cab=(-.85, 0, 0), cadp=(0, .5, -1.7), ml=(2.7, -6.0, 1.0), mlr=(1.45, 0, -.2), mr=(-2.9, -6.0, 1.3), mrr=(1.55, 0, -.5), pl=(.4, .8, 0), pr=(-.4, .8, 0))
PUNOS_2 = mas(PUNOS, cad=(.62, 0, 0), cadp=(0, 1.1, -1.95), tie=(.6,))
def corre(a): z = math.sin(a); return P(cad=(.60, .06 * z, .10 * z), lom=(.24, 0, 0), pec=(.18, 0, -.10 * z), cab=(-.62, 0, 0), jaw=(.5,), cadp=(.25 * z, -1.4, -1.0 + .25 * abs(z)), ml=(2.6, -7.0, 4.2), mlr=(.1, 0, -.2), mr=(-2.8, -6.6, 4.4), mrr=(.9, 0, -.2), pl=(0, -1.4 - 1.9 * z, max(0, math.cos(a)) * 1.2), pr=(0, -1.4 + 1.9 * z, max(0, -math.cos(a)) * 1.2))
FRENA = P(cad=(-.14, 0, 0), lom=(-.05, 0, 0), pec=(.05, 0, 0), cab=(-.05, 0, 0), cadp=(0, .9, -1.2), ml=(5.8, -2.6, 6.6), mr=(-6.2, -2.0, 7.4), mrr=(.2, 0, -.3), pl=(.3, -1.6, 0), pr=(-.3, -1.0, 0))
UN_PIE = mas(PUNOS_2, cad=(.58, -.20, 0), cadp=(-1.4, .8, -1.7), pl=(.4, .6, .55), plr=(.5, 0, 0))            # la falsa: todo el peso en un pie
SALTITO = P(cad=(.18, .22, 0), lom=(.1, 0, .1), pec=(.05, 0, .35), cab=(-.2, 0, -.55), cadp=(-.4, 0, -.3), ml=(4.4, .8, 6.0), mlr=(-.3, 0, .3), mr=(-5.0, -3.6, 7.0), pl=(-.4, 0, 1.3), pr=(-.6, 0, .5))
# el molinete: gira entero con el abanico estirado
def vuelta(a): return P(rai=(0, 0, a), cad=(.12, 0, .15), lom=(.08, 0, .10), pec=(.05, 0, .20), cab=(-.10, 0, .30), cadp=(0, -.3, -.9), mr=(-5.6, -4.4, 3.8), mrr=(1.50, 0, -.7), ml=(6.2, -.6, 5.6), mlr=(0, 0, .8), pr=(0, -.8, 0), pl=(0, .5, 0))
CUERNO_ATRAS = P(cad=(.10, 0, 0), lom=(.10, 0, 0), pec=(.10, 0, 0), cab=(.45, 0, 0), cadp=(0, 1.0, -1.7), ml=(5.0, -.6, 5.0), mr=(-5.6, -.4, 5.6), mrr=(.3, 0, -.4))
CUERNO = P(cad=(.62, 0, 0), lom=(.34, 0, 0), pec=(.34, 0, 0), cab=(-.10, 0, 0), jaw=(.5,), cadp=(0, -2.8, -.9), ml=(5.4, -1.4, 4.6), mr=(-6.0, -1.0, 5.0), mrr=(.2, 0, -.8), pl=(.2, -3.0, 0), pr=(-.2, -.8, 0))
CUERNO_FIN = P(cad=(.10, 0, 0), lom=(-.05, 0, 0), pec=(-.10, 0, 0), cab=(-.65, 0, 0), jaw=(.5,), cadp=(0, -2.0, .1), ml=(5.4, -2.4, 5.6), mr=(-6.0, -2.0, 6.4), mrr=(0, 0, -.5), pl=(.2, -3.0, 0), pr=(-.2, -.8, 0))
# la sal
SAL_MANO = P(cad=(.10, -.10, .15), lom=(.05, 0, .1), pec=(.08, .16, .15), cab=(-.05, .1, -.35), cadp=(.3, .3, -.7), ml=(4.3, -1.8, 3.2), mlr=(1.8, 0, .4), mr=(-5.2, -3.2, 7.6))
SAL_ATRAS = P(cad=(-.08, 0, .24), lom=(-.10, 0, .15), pec=(-.14, 0, .25), cab=(.05, 0, -.55), cadp=(0, .7, -.2), ml=(4.6, 1.2, 9.0), mlr=(-.9, 0, .3), mr=(-4.4, -4.6, 7.4))
SAL_TIRA = P(cad=(.12, 0, -.22), lom=(.12, 0, -.12), pec=(.16, 0, -.25), cab=(-.25, 0, .5), cadp=(0, -1.0, -.5), ml=(.8, -8.0, 7.0), mlr=(.7, 0, -.2), mr=(-5.4, -1.4, 7.0), pl=(0, -1.6, 0))
# la onda de viento: el abanico hasta el piso con las dos manos, y barre para arriba
ONDA_ABAJO = P(cad=(.34, 0, -.12), lom=(.24, 0, -.08), pec=(.20, 0, -.10), cab=(-1.05, 0, .25), cadp=(0, .2, -1.7), mr=(-2.4, -5.4, 2.3), mrr=(1.95, 0, -.4), ml=(-.4, -5.6, 3.0), mlr=(1.2, 0, -.8), pl=(.5, 0, 0), pr=(-.5, 0, 0))
ONDA_HONDA = mas(ONDA_ABAJO, cadp=(0, .7, -2.0), mr=(-2.8, -4.8, 1.9), ml=(-.8, -5.0, 2.6), tie=(1,))
ONDA = P(cad=(-.18, 0, .14), lom=(-.18, 0, .10), pec=(-.26, 0, .14), cab=(-.42, 0, -.2), jaw=(.6,), cadp=(0, -.6, .55), mr=(-.8, -3.4, 11.4), mrr=(.1, 0, .1), ml=(1.4, -3.6, 11.0), mlr=(0, 0, 0), pl=(.5, 0, 0), pr=(-.5, 0, 0))
ONDA_FIN = mas(ONDA, mr=(-.6, -.8, 11.2), mrr=(-.7, 0, .1), ml=(1.6, -1.2, 10.8), cadp=(0, -.3, .2))
# el viento al revés: estira el abanico hacia ella, lo revuelve juntando aire, y se lo trae de un tirón
def chupa(a, k=1.): return P(cad=(.12, 0, -.10 + .06 * math.sin(a)), lom=(.10, 0, -.08), pec=(.14, .05 * math.cos(a), -.12 + .08 * math.sin(a)), cab=(-.28, 0, .28), cadp=(.15 * math.sin(a), -.9 - .4 * k, -.7), mr=(-1.5 + 1.2 * k * math.sin(a), -8.0, 6.6 + 1.1 * k * math.cos(a)), mrr=(.95 + .25 * k * math.cos(a), 0, .45 * k * math.sin(a)), ml=(2.2, -5.8, 5.8), mlr=(.4, 0, -.5), pr=(-.2, -1.8, 0), pl=(.4, .3, 0))
CHUPA_TRAE = P(cad=(-.14, 0, -.32), lom=(-.10, 0, -.20), pec=(-.12, 0, -.34), cab=(-.02, 0, .78), jaw=(.5,), cadp=(-.2, 1.2, -1.1), mr=(-5.8, .4, 5.2), mrr=(1.2, 0, -1.5), ml=(1.6, -5.0, 6.4), mlr=(.3, 0, -.6), pr=(-.4, .5, 0), pl=(.4, -.6, 0))
# agarra el hilo y la trae de un tirón
AGARRA = P(cad=(.10, 0, -.15), lom=(.08, 0, -.1), pec=(.10, 0, -.2), cab=(-.15, 0, .4), cadp=(0, -.8, -.5), ml=(1.6, -7.2, 6.4), mlr=(.5, 0, -.9), mr=(-5.4, -1.6, 7.0), pl=(0, -1.4, 0))
TRAE = P(cad=(-.12, 0, .32), lom=(-.10, 0, .22), pec=(-.10, 0, .34), cab=(.0, 0, -.78), jaw=(.3,), cadp=(.2, 1.1, -.9), ml=(4.8, 2.0, 5.6), mlr=(.3, 0, .6), mr=(-4.4, -4.6, 6.8), mrr=(.2, 0, .1))
# perder pie, panza arriba, y levantarse
TROPIEZA = P(cad=(-.30, 0, 0), lom=(-.14, 0, 0), pec=(-.10, 0, 0), cab=(.45, 0, 0), jaw=(.7,), cadp=(0, 1.6, -.2), ml=(6.4, -2.4, 9.8), mlr=(-.3, .5, 0), mr=(-6.6, -1.8, 10.0), mrr=(-.3, -.7, 0), pl=(.4, -1.8, 1.0), plr=(-.6, 0, 0), med=(1,), nl=(6.2, -2.4, 6.0), nr=(-6.2, -2.4, 6.0))
def panza(a, k=1.):
    s, c = math.sin(a), math.cos(a)
    return P(rai=(-1.52, .05 * s * k, 0), raip=(0, -4.2, 3.55), cad=(.10, 0, .08 * s * k), lom=(.10, .06 * s * k, 0), pec=(.12, .08 * c * k, 0), cab=(.50 + .12 * s * k, 0, .25 * c * k), jaw=(.5 + .2 * s * k,), ml=(6.2 + .6 * s * k, -3.6 - 1.4 * c * k, 8.2 + 1.0 * s * k), mlr=(.3 * s * k, .5, 0), mr=(-6.4 - .5 * c * k, -3.0 - 1.4 * s * k, 8.6 + 1.0 * c * k), mrr=(.3 * c * k, -.9, 0),
             pl=(.7, -2.0 - 1.3 * s * k, 1.7 + .8 * c * k), plr=(-.5 + .4 * s * k, 0, 0), pr=(-.7, -2.0 + 1.3 * s * k, 1.7 - .8 * c * k), prr=(-.5 - .4 * s * k, 0, 0), med=(1,), nl=(5.4, -4.6 + 1.2 * c * k, 5.2 + .8 * s * k), nlr=(0, .4, 0), nr=(-5.4, -4.6 - 1.2 * c * k, 5.2 - .8 * s * k), nrr=(0, -.4, 0))
SE_DA = P(rai=(.35, 0, 0), raip=(0, 1.6, .3), cad=(.55, 0, 0), lom=(.25, 0, 0), pec=(.2, 0, 0), cab=(-.5, 0, 0), cadp=(0, 0, -.2), ml=(2.9, -5.2, 3.3), mlr=(1.4, 0, -.2), mr=(-3.1, -5.2, 3.3), mrr=(1.5, 0, -.5))
SENALA = mas(panza(0, 0), cab=(.95, 0, 0), mr=(-3.6, -6.4, 5.2), mrr=(2.85, 0, .1))
TAMBALEA = P(cad=(.40, .12, .1), lom=(.25, .05, 0), pec=(.25, .05, 0), cab=(.10, .15, 0), jaw=(.6,), cadp=(.6, -1.4, -.8), ml=(3.6, -6.0, 3.0), mlr=(1.3, 0, 0), mr=(-4.0, -5.6, 3.2), mrr=(1.7, 0, 0), pl=(.4, -2.2, 0))
TAMBALEA_2 = mas(TAMBALEA, cad=(.36, -.14, -.1), pec=(.28, -.05, 0), cab=(.18, -.15, 0), cadp=(-.6, -1.1, -.9), ml=(3.0, -6.2, 2.8), mr=(-4.6, -5.4, 3.4), pr=(-.4, -1.8, 0))
VENIA = P(cad=(.45, 0, 0), lom=(.28, 0, 0), pec=(.22, 0, 0), cab=(.25, 0, 0), cadp=(0, .9, -.4), ml=(3.0, -3.6, 3.6), mlr=(1.2, 0, -.4), mr=(-2.6, -5.0, 5.0), mrr=(.4, 0, .8))

# la entrada: se planta hondo después de cada pisotón, se junta, saluda bien abajo, y se arranca el delantal con la izquierda
def planta(l): return {**mas(pisa(l), cad=(.12, 0, 0), lom=(.12, 0, 0), pec=(.10, 0, 0), cab=(-.28, 0, 0), jaw=(.15,), cadp=(0, .1, -.85), dela=(.95,), ml=(5.6, -3.4, 5.6), mlr=(.1, 0, .3), mr=(-6.0, -2.8, 6.2), mrr=(.1, 0, -.3)), 'pl': (.7, -.2, 0), 'pr': (-.7, -.2, 0)}
def sube(l, alto=1.): return {**alza(l, alto), ('pl' if l == 'R' else 'pr'): (.7 if l == 'R' else -.7, -.2, 0)}
def cae_pie(l): return {**pisa(l), 'cad': (.14, 0, 0), 'cadp': (0, 0, -.95), 'dela': (1.05,), 'pl': (.7, -.2, 0), 'pr': (-.7, -.2, 0)}
JUNTO = P(cad=(-.06, 0, 0), lom=(-.06, 0, 0), pec=(-.12, 0, 0), cab=(.06, 0, 0), cadp=(0, .1, .1), ml=(2.6, -4.6, 6.2), mlr=(.3, 0, -.5), mr=(-2.6, -4.8, 6.4), mrr=(.1, 0, .5))
VENIA_HONDA = P(cad=(.28, 0, 0), lom=(.38, 0, 0), pec=(.36, 0, 0), cab=(.12, 0, 0), cadp=(0, 1.2, 0), dela=(.95,), ml=(3.2, -4.4, 2.9), mlr=(1.2, 0, -.4), mr=(-2.9, -5.6, 3.9), mrr=(.5, 0, .7))
TOMA_DELANTAL = P(cad=(.12, 0, -.14), lom=(.08, 0, -.10), pec=(.12, 0, -.20), cab=(-.12, 0, .32), cadp=(0, .2, -.3), dela=(.5,), ml=(1.0, -4.9, 3.6), mlr=(1.3, 0, -.7), mr=(-5.6, -2.2, 7.2), mrr=(0, 0, -.2), pl=(.4, 0, 0), pr=(-.4, 0, 0))
LO_ARRANCA = P(cad=(-.04, 0, .26), lom=(-.06, 0, .18), pec=(-.10, 0, .34), cab=(-.10, 0, -.60), jaw=(.6,), cadp=(.2, .1, -.7), ml=(7.0, -.4, 8.2), mlr=(-.2, 0, .8), mr=(-4.6, -4.8, 7.6), mrr=(.1, 0, .1), pl=(.4, 0, 0), pr=(-.4, 0, 0))

T = 2 * math.pi
APOYA = .60                                                                 # qué parte de la vuelta está cada pie en el piso: ahí va parejo, así no patina
def pie(u, largo, alto):
    """cuánto adelantado (de largo a -largo) y cuánto levantado está un pie en ese momento de la vuelta"""
    u %= 1
    if u < APOYA: return largo * (1 - 2 * u / APOYA), 0.
    k = (u - APOYA) / (1 - APOYA); v = -2 * largo / APOYA * (1 - APOYA); q, w = k * k, k ** 3
    return (2 * w - 3 * q + 1) * -largo + (w - 2 * q + k) * v + (3 * q - 2 * w) * largo + (w - q) * v, alto * math.sin(math.pi * k) ** 1.3
def paseo(a, largo=1.25, lado=0., alto=.95):
    """camina para adelante; con lado, para su izquierda; con largo 0, en el lugar. Se hamaca de un pie al otro con todo el peso"""
    u = a / T; fl, zl = pie(u, max(largo, abs(lado)), alto); fr, zr = pie(u + .5, max(largo, abs(lado)), alto); w = a - (APOYA / 2) * T    # con w = 0, el izquierdo está en la mitad del apoyo
    c, z, hondo = math.cos(w), math.sin(w), .5 - .5 * math.cos(2 * w - .5); ad = 1. if largo else 0.; f = lambda x, h: (lado and x or -.0, 0 if lado else -x * ad, h)
    lev = lambda h: h / alto
    return P(cad=(.10 * ad + .04, .13 * c, -.09 * z * ad), lom=(.03, -.05 * math.cos(w - .35), .03 * z * ad), pec=(.03 + .03 * hondo, -.07 * math.cos(w - .5), .12 * math.sin(w - .4) * ad), cab=(-.12 + .03 * hondo, -.05 * math.cos(w - .8), -.05 * math.sin(w - .6) * ad),
             cadp=(.62 * c + (.25 if lado else 0), -.2 * ad, -.62 + .20 * hondo), ml=(4.7 + .2 * math.cos(w - .9), -4.0 - .45 * math.sin(w - .5) * ad, 6.9 + .28 * math.cos(2 * w - 1.6)), mr=(-5.35 + .2 * math.cos(w - .9), -2.6 + .45 * math.sin(w - .5) * ad, 7.7 + .28 * math.cos(2 * w - 1.9)), mlr=(.10 * math.cos(2 * w - 2.2), 0, 0), mrr=(.12 * math.cos(2 * w - 2.4), .08 * math.cos(w - 1.1), 0),
             pl=(f(fl, 0)[0] + .15, f(fl, 0)[1], zl), plr=((.30 * lev(zl) * ad), -.16 * lev(zl), 0), pr=(f(fr, 0)[0] - .15, f(fr, 0)[1], zr), prr=((.30 * lev(zr) * ad), .16 * lev(zr), 0))
def serie(f, a, b, t0, t1, n): return [(t0 + (t1 - t0) * i / n, f(a + (b - a) * i / n), 'l') for i in range(n + 1)]

G = {}                                                                      # nombre: la lista de poses
G['saludo'] = [(0, G_ := P()), (.42, PALMA_ATRAS), (.60, PALMA, 'g'), (.74, mas(PALMA, ml=(.1, -9.9, 3.3)), 'f'), (1.06, ABAN_ATRAS), (1.24, ABAN, 'g'), (1.38, mas(ABAN, mr=(-.8, -8.3, 3.6), mrr=(1.85, 0, .08)), 'f'), (1.86, TAJO_ATRAS), (1.94, TAJO_ATRAS), (2.10, TAJO, 'g'), (2.30, TAJO_FIN, 'f'), (2.60, TAJO_FIN), (3.05, G_)]
G['gran_levante'] = [(0, G_), (.42, PALMA_ATRAS), (.60, PALMA, 'g'), (.74, mas(PALMA, ml=(.1, -9.9, 3.3)), 'f'), (1.06, ABAN_ATRAS), (1.24, ABAN, 'g'), (1.38, mas(ABAN, mr=(-.8, -8.3, 3.6), mrr=(1.85, 0, .08)), 'f'), (1.80, LEV_ATRAS), (2.22, mas(LEV_ATRAS, cadp=(0, 1.1, -1.8), tie=(.8,))), (2.40, LEV, 'g'), (2.62, mas(LEV, cadp=(0, -2.6, -1.5)), 'f'), (2.8, LEV), (3.2, G_)]
G['alza'] = [(0, LEV), (.30, ARRIBA, 'r'), (.72, mas(ARRIBA, cad=(-.2, 0, 0), cadp=(0, .1, .2), tie=(.5,))), (.90, TIRA, 'g'), (1.15, mas(TIRA, ml=(1.6, -8.0, 5.6), mr=(-1.8, -8.0, 5.6)), 'f'), (1.6, G_)]
LL = [(0, G_), (.36, PALMA_ATRAS)]
for i in range(4):
    a, b = (PALMA, ABAN) if i % 2 == 0 else (ABAN, PALMA); t0 = .52 + .38 * i; at = ABAN_ATRAS if i % 2 == 0 else PALMA_ATRAS; LL += [(t0, a, 'g'), (t0 + .22, {c: tuple(.65 * u + .35 * v for u, v in zip(at.get(c, GUARDIA[c]), a.get(c, GUARDIA[c]))) for c in {*at, *a}})]
G['lluvia'] = LL[:-1] + [(2.05, ABRE), (2.20, APLAUSO, 'g'), (2.42, APLAUSO), (2.85, JUNTA), (3.02, mas(JUNTA, cadp=(0, 1.6, -1.3), tie=(.6,))), (3.18, EMPUJON, 'g'), (3.36, EMPUJON), (3.55, EMPUJON), (4.0, G_)]
G['tiembla'] = [(0, G_), (.30, mas(alza('R', .3))), (.75, alza('R')), (.95, alza('R', 1.04)), (1.10, pisa('R'), 'g'), (1.36, pisa('R')), (1.60, alza('L', .3)), (2.05, alza('L')), (2.55, alza('L', 1.05)), (2.70, pisa('L'), 'g'), (2.92, pisa('L')), (3.15, PALMA_ATRAS), (3.32, PALMA, 'g'), (3.50, mas(PALMA, ml=(.1, -9.9, 3.3)), 'f'), (3.75, PALMA), (4.15, G_)]
G['danza'] = [(0, G_), (.22, gira(-1.8, True))] + serie(lambda a: gira(a, True), -1.8, T - 1.8, .22, .82, 12)[1:] + [(1.02, gira(T - .9))] + serie(lambda a: gira(a, False, .25 * (a - T) / T), T - .9, 3 * T + 1.2, 1.02, 2.40, 24)[1:] + [(2.78, CAVA_ATRAS), (2.92, CAVA_ATRAS), (3.08, CAVA, 'g'), (3.26, CAVA_FIN, 'f'), (3.42, CAVA_FIN), (3.90, alza('R')), (4.12, alza('R', 1.04)), (4.26, pisa('R'), 'g'), (4.62, pisa('R')), (5.0, G_)]
G['salida'] = [(0, G_), (.42, PUNOS), (.90, PUNOS_2), (.98, corre(.6), 'g')] + serie(corre, .6, .6 + 3 * T, .98, 1.94, 24)[1:] + [(2.10, FRENA, 'f'), (2.40, FRENA), (2.70, G_)]
G['media_vuelta'] = [(0, FRENA), (.34, TAJO_ATRAS), (.46, TAJO_ATRAS), (.62, TAJO, 'g'), (.82, TAJO_FIN, 'f'), (1.10, TAJO_FIN), (1.5, G_)]
G['salida_falsa'] = [(0, G_), (.42, PUNOS), (.66, PUNOS_2), (.92, UN_PIE), (1.14, SALTITO, 'f'), (1.34, PALMA_ATRAS), (1.46, PALMA_ATRAS), (1.62, PALMA, 'g'), (1.80, mas(PALMA, ml=(.1, -9.9, 3.3)), 'f'), (2.05, PALMA), (2.45, G_)]
G['molinete'] = [(0, G_), (.36, TAJO_ATRAS), (.46, mas(TAJO_ATRAS, tie=(.4,)))] + [(.46 + .74 * i / 18, vuelta(T * llega((i / 18) ** .77, '')), 'l') for i in range(1, 19)] + [ (1.62, mas(CUERNO_ATRAS, rai=(0, 0, T))), (1.78, mas(CUERNO_ATRAS, rai=(0, 0, T), tie=(.5,))), (1.94, mas(CUERNO, rai=(0, 0, T)), 'g'), (2.10, mas(CUERNO_FIN, rai=(0, 0, T)), 'f'), (2.40, mas(CUERNO_FIN, rai=(0, 0, T))), (2.8, P(rai=(0, 0, T)))]
G['sal'] = [(0, G_), (.30, SAL_MANO), (.44, SAL_MANO), (.66, SAL_ATRAS), (.80, SAL_TIRA, 'g'), (.94, SAL_TIRA), (1.20, SAL_MANO), (1.32, SAL_MANO), (1.54, SAL_ATRAS), (1.68, SAL_TIRA, 'g'), (1.86, SAL_TIRA), (2.1, G_)]
G['onda'] = [(0, G_), (.40, ONDA_ABAJO), (1.26, ONDA_HONDA), (1.40, ONDA, 'g'), (1.58, ONDA_FIN, 'f'), (1.85, ONDA_FIN), (2.3, G_)]
G['chupa'] = [(0, G_), (.34, chupa(-1.2, .6))] + serie(lambda a: chupa(a, .6 + .05 * a), -1.2, 2 * T - .4, .34, 1.08, 18)[1:] + [(1.16, mas(chupa(-.4), cadp=(0, -1.6, -.9), tie=(.4,))), (1.32, CHUPA_TRAE, 'g'), (1.52, mas(CHUPA_TRAE, mr=(-5.9, 1.1, 4.7), cadp=(-.3, 1.4, -1.25)), 'f'), (2.0, mas(CHUPA_TRAE, cadp=(-.1, .9, -.9), jaw=(.2,))), (2.45, G_)]
G['tiron'] = [(0, G_), (.16, AGARRA, 'f'), (.28, AGARRA), (.48, TRAE, 'f'), (.72, PALMA_ATRAS), (.92, PALMA_ATRAS), (1.08, PALMA, 'g'), (1.24, mas(PALMA, ml=(.1, -9.9, 3.3)), 'f'), (1.5, PALMA), (1.9, G_)]
G['cae'] = [(0, G_), (.20, TROPIEZA, 'f'), (.36, mas(TROPIEZA, ml=(6.0, .4, 9.0), mr=(-6.2, .6, 9.2))), (.62, panza(0), 'g'), (.74, mas(panza(0), raip=(0, -4.2, 4.0)), 'f'), (.88, panza(0), 'g')]
G['patalea'] = serie(panza, 0, T, 0, .72, 12)
G['se_levanta'] = [(0, panza(0)), (.22, mas(panza(0, .3), rai=(-1.75, 0, 0))), (.58, SE_DA, 'g'), (.78, SE_DA), (1.2, G_)]
G['vencido'] = [(0, panza(0))] + serie(lambda a: panza(a, 1 - .16 * a), 0, T, 0, 1.0, 12)[1:] + [(1.5, SENALA), (2.7, mas(SENALA, cab=(1.0, 0, .05))), (3.2, mas(panza(0, 0), cab=(.2, 0, .3), jaw=(.1,), mr=(-7.4, -1.6, 7.6), mrr=(.2, -1.5, 0), ml=(7.0, -1.8, 7.4), mlr=(0, 1.2, 0)), 'g')]
G['tambalea'] = [(0, G_), (.22, TAMBALEA, 'f'), (.75, TAMBALEA_2), (1.25, TAMBALEA), (1.75, G_)]
G['venia'] = [(0, G_), (.45, VENIA), (.80, VENIA), (1.2, G_)]
G['presenta'] = [(0, G_), (.40, sube('R', .3)), (1.00, sube('R')), (1.32, mas(sube('R', 1.06), tie=(.4,))), (1.48, cae_pie('R'), 'g'), (1.72, planta('R')), (1.98, planta('R')),
                 (2.28, sube('L', .3)), (2.86, sube('L')), (3.26, mas(sube('L', 1.08), tie=(.6,))), (3.42, cae_pie('L'), 'g'), (3.68, planta('L')), (4.00, planta('L')),
                 (4.60, JUNTO), (4.80, JUNTO), (5.50, VENIA_HONDA), (6.25, VENIA_HONDA), (6.85, JUNTO), (7.20, TOMA_DELANTAL), (7.40, mas(TOMA_DELANTAL, tie=(.5,))), (7.60, LO_ARRANCA, 'g'), (7.82, mas(LO_ARRANCA, ml=(7.2, .6, 7.8)), 'f'), (8.10, LO_ARRANCA), (8.6, G_)]   # los momentos, también en juego/jefes/kuroyama/entrada_kuroyama.gd
G['camina'] = serie(paseo, 0, T, 0, 1.0, 40)                                 # las tres vueltas duran lo mismo y empiezan con el mismo pie: se pasa de una a otra sin saltar
G['costado'] = serie(lambda a: paseo(a, 0., .85, .7), 0, T, 0, 1.0, 40)       # para su izquierda; al revés, para la derecha
G['pivota'] = serie(lambda a: paseo(a, 0., 0., .7), 0, T, 0, 1.0, 40)
G['frena'] = [(0, corre(.6 + 3 * T))] + [(t - 1.94, *k) for t, *k in G['salida'] if t > 1.95]
EN_BUCLE = ('camina', 'costado', 'pivota', 'patalea', 'reposo6', 'camina6', 'costado6', 'pivota6')
import golpes_fase2_kuroyama                                                # suma a G los movimientos en seis patas


def resorte(meta, n, bucle, fuerza=150., freno=8.5):
    """lo blando: persigue la meta (una tupla por momento), se pasa y vuelve. Devuelve un valor por cuadro"""
    x, v, sale = None, None, []; vueltas = 4 if bucle else 1; dt = 1 / FPS / 4
    for g in range(vueltas):
        sale = []
        for f in range(n + 1):
            m = meta(f / FPS)
            if x is None: x, v = [0.] * len(m), [0.] * len(m)
            sale.append(tuple(x))
            if f < n:
                for _ in range(4):
                    for e in range(len(m)): v[e] += ((m[e] - x[e]) * fuerza - v[e] * freno) * dt; x[e] += v[e] * dt
    return sale


ABRE_ELI = (.95, -.80, -.12)                                                # cómo se abren las tapas de la espalda
def armar(accion, telas, CAB):
    solo = [n for n in os.environ.get('SOLO', '').split(',') if n]           # SOLO=arado,cambio: rehace nada más que esos, para mirarlos rápido
    lim = lambda x, m: m * math.tanh(x / m)
    for nombre, L in G.items():
        if solo and nombre not in solo: continue
        fin = L[-1][0]; bucle = nombre in EN_BUCLE; n = round(fin * FPS); v = lambda c, t, N=nombre: valor(N, c, t)
        def cuerpo(t): return v('cadp', t) + (v('pec', t) + v('lom', t) + v('cad', t)).yxz * Vector((1, -1, 0)) * 3 + v('raip', t)
        def tira(t):                                                         # para dónde tira lo que cuelga: contra lo que se mueve el cuerpo, y la mano del abanico
            d = .035; ve = (cuerpo(t + d) - cuerpo(t - d)) / (2 * d); gz = (v('pec', t + d) + v('cad', t + d) - v('pec', t - d) - v('cad', t - d)).z / (2 * d); mf = (v('mr', t + d) - v('mr', t - d)) / (2 * d)
            return lim(ve.y * .035, .55), lim(-ve.x * .035 + gz * .05, .5), lim(ve.z * .05, .5), lim(mf.y * .013, .9), lim(-mf.x * .013, .9), lim(-ve.y * .02, .3), lim(-ve.z * .04, .35)
        suelto = resorte(tira, n, bucle); tardio = resorte(tira, n, bucle, 80., 6.)
        def como(f, v=v, suelto=suelto, tardio=tardio, fin=fin, bucle=bucle):
            t = f / FPS; vive = 1. if bucle else min(1, t / .3, max(0, fin - t) / .3)
            tie = v('tie', t) * .035; tm = Vector((math.sin(t * 71), math.sin(t * 83 + 1), math.sin(t * 77 + 2))) * tie
            re = 0. if bucle else .018 * vive * math.sin(t * 4.2)             # respira también en medio de los golpes
            # la cadera arranca, después el lomo y el pecho, y la cabeza y las muñecas llegan al final
            q = dict(raiz=eul(*v('rai', t)), cadera=eul(*(v('cad', t + .055) + tm * .6)), lomo=eul(*v('lom', t + .035)), pecho=eul(*(v('pec', t + .015) + tm + Vector((-re, 0, 0)))), cabeza=eul(*(v('cab', t - .03) - tm + Vector((re, 0, 0)))), mandibula=eul(v('jaw', t)))
            ax, ay, vz, mx, my, py, pz = suelto[f]; bx, by, bz, nx, ny, _, _ = tardio[f]
            pol, eli = v('pol', t), v('eli', t)
            for l, d in (('L', 1), ('R', -1)):
                q[f'bigote1_{l}'] = eul(0, vz * d * .6, -ay * .5 + ax * .25 * d); q[f'bigote2_{l}'] = eul(0, bz * d * .9 + .05 * math.sin(t * 2 * math.pi + d), -by * .7); q[f'antena_{l}'] = eul(-bx * .8 - bz, -by * .8, 0); q[f'elitro_{l}'] = eul(.03 * abs(vz) + ABRE_ELI[0] * eli, ABRE_ELI[1] * eli * d, (.02 + .16 * abs(vz) + ABRE_ELI[2] * eli) * d)
                q[f'garra1_{l}'] = eul(.12 * math.sin(t * 2 * math.pi + d))
            telas(q, ax + 1.15 * min(max(v('rai', t).x + v('cad', t).x - .3, 0), .8) * pol, ay, t * 2 * math.pi, .7); de = v('dela', t)         # dela: el delantal se abre para adelante, para no hundirse al agacharse
            if de:
                for c in range(Z.N_COL):
                    q[f'pano1{c + 1}'] = eul(-de) @ q[f'pano1{c + 1}']; q[f'pano2{c + 1}'] = eul(-de * .5) @ q[f'pano2{c + 1}']
            q['borla1'] = eul(mx + .1 * math.sin(t * 2 * math.pi), my); q['borla2'] = eul(nx * 1.3, ny * 1.3)
            mu = dict(raiz=v('raip', t) * E, cadera=v('cadp', t + .045) * E, panza=Vector((0, py, pz)) * E, pecho=Vector((0, 0, pz * .35)) * E, zumbido=Vector((v('ala', t), 0, v('zum', t))))
            pies = {l: (v('p' + l.lower(), t) * E, eul(*v(f'p{l.lower()}r', t))) for l in 'LR'}
            manos = {l: ((v('m' + l.lower(), t) + Vector((0, 0, re * 5))) * E, eul(*v(f'm{l.lower()}r', t - .015))) for l in 'LR'}; med = v('med', t)
            return q, mu, pies, manos, {l: (med, v('n' + l.lower(), t - .04) * E, eul(*v(f'n{l.lower()}r', t - .05))) for l in 'LR'}, pol
        accion(nombre, n, como, 1, 1, bucle)
